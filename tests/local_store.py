"""Opt-in integration check. No Supabase URL, service credentials or user saves.

A temporary PostgreSQL 17 container has no network adapter or host mounts.
An ephemeral local-only HTTP endpoint forwards eight typed game RPCs over
docker exec to the SQL functions with role anon. PostgREST and remote hosting
are outside this test. Only the disposable package gets a different URL.
"""
from __future__ import annotations

import argparse
import base64
import contextlib
from collections import Counter
import http.server
import json
import os
from pathlib import Path
import re
import runpy
import secrets
import shutil
import subprocess
import sys
import tempfile
import threading
import time

BASE = Path(__file__).resolve().parents[1]
IMAGE = "postgres:17-alpine"
RPC = {
    "account": "handle password create",
    "session": "token logout",
    "offer": "token",
    "accept": "token challenge",
    "open": "token challenge ticket lease existing",
    "history": "token town before",
    "commit": "token town lease revision request state event close",
    "album": "token action id info version image",
}
TYPES = dict(create="boolean", logout="boolean", close="boolean", town="uuid",
             before="bigint", request="uuid", revision="bigint", id="uuid",
             state="jsonb", event="jsonb", info="jsonb", version="integer")
HIDDEN = getattr(subprocess, "CREATE_NO_WINDOW", 0)


def sql(container, statement):
    proc = subprocess.run(
        ["docker", "exec", "-i", "--user", "postgres", container, "psql",
         "-X", "-qAt", "-v", "ON_ERROR_STOP=1", "-v", "VERBOSITY=terse", "-U", "postgres"],
        input=statement.encode("utf-8"), capture_output=True, timeout=45, creationflags=HIDDEN)
    if proc.returncode:
        # Do not print individual RPC parameters, tokens or pictures.
        msg = proc.stderr.decode("utf-8", "replace")
        line = next((s for s in msg.splitlines() if "ERROR:" in s), "psql error")
        raise RuntimeError(line.split('"')[0][:165])
    return proc.stdout.decode("utf-8").strip()


@contextlib.contextmanager
def postgres(schema=None):
    schema = BASE / "database" if schema is None else Path(schema)
    name = "ch-check-" + secrets.token_hex(8)
    env = dict(os.environ, POSTGRES_PASSWORD=secrets.token_hex(32))
    command = ["docker", "run", "--detach", "--pull=never", "--rm", "--name", name,
               "--network", "none", "--tmpfs", "/var/lib/postgresql/data:rw,size=512m",
               "-e", "POSTGRES_PASSWORD", "-e", "POSTGRES_INITDB_ARGS=--encoding=UTF8", IMAGE]
    ident = subprocess.check_output(command, env=env, timeout=45, creationflags=HIDDEN).decode().strip()
    if not re.fullmatch("[0-9a-f]{64}", ident):
        raise RuntimeError("Missing disposable container ID")
    try:
        deadline = time.monotonic() + 40
        while time.monotonic() < deadline:
            probe = subprocess.run(["docker", "exec", ident, "pg_isready", "-U", "postgres",
                                    "-h", "127.0.0.1"], capture_output=True, timeout=8, creationflags=HIDDEN)
            if probe.returncode == 0:
                break
            time.sleep(.25)
        else:
            raise RuntimeError("Temporary server did not start")
        sources = ["game.sql", "prices.sql", "album.sql"]
        body = "\n".join((schema / name).read_text("utf-8") for name in sources)
        sql(ident, "begin; create role anon; create role authenticated; create schema extensions;\n"
            + body + "\ncommit;\n")
        print("PASS clean PostgreSQL bootstrap", flush=True)
        yield ident
    finally:
        subprocess.run(["docker", "stop", "--time", "5", ident], check=True, stdout=subprocess.DEVNULL,
                       timeout=25, creationflags=HIDDEN)


def audit(container):
    statement = (BASE / "database" / "verify.sql").read_text("utf-8")
    rls, views, exposed, helpers, apis, prices, bad, drift, lost = [
        int(x) for x in sql(container, statement).split("|")]
    assert rls > 0 and views >= 2 and prices > 0 and apis == len(RPC)
    assert not any((exposed, helpers, bad, drift, lost))
    counts = sql(container, "select (select count(*) from hunny.towns),"
                 "(select count(*) from hunny.ledger),(select count(*) from hunny.daily);")
    print("PASS schema", rls, "RLS tables,", views, "views,", apis, "RPCs,", prices, "prices,",
          "no exposed relations/helpers or ledger errors; towns|entries|daily", counts, flush=True)


def call(container, method, params):
    allowed = {"p_" + name for name in RPC[method].split()}
    if not isinstance(params, dict) or not set(params) <= allowed:
        raise ValueError("unknown field")
    args = []
    for name in sorted(params):
        kind = TYPES.get(name[2:], "text")
        if kind == "jsonb":
            args.append(f"{name} => (payload->'{name}')")
        else:
            args.append(f"{name} => (payload->>'{name}')::{kind}")
    packed = base64.b64encode(json.dumps(params, ensure_ascii=False).encode()).decode()
    # Only constant names and types above, never a user string as SQL.
    statement = ("set role anon; select public.ch_" + method + "(" + ",".join(args)
                 + ") from (select convert_from(decode('" + packed
                 + "','base64'),'UTF8')::jsonb as payload) as j;\n")
    return json.loads(sql(container, statement))


class Gateway(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_POST(self):
        server = self.server
        path = "/rest/v1/rpc/ch_"
        method = self.path.removeprefix(path)
        if not self.path.startswith(path) or method not in RPC or self.headers.get("apikey") != server.key:
            self.send_error(404)
            return
        try:
            size = int(self.headers.get("Content-Length", "-1"))
            if not 2 <= size <= 4000000:
                self.send_error(413)
                return
            self.connection.settimeout(14)
            params = json.loads(self.rfile.read(size))
            result = call(server.container, method, params)
            body = json.dumps(result, ensure_ascii=False).encode()
            status = 200
            with server.guard:
                server.calls[method] += 1
                if method == "commit" and "revision" in result:
                    if server.drop and not server.pending and (params.get("p_event") or {}).get("kind") in ("item", "valley"):
                        server.pending = (params["p_request"], result)
                        status, body = 503, b"{}"
                    elif server.pending and server.pending[0] == params["p_request"]:
                        assert server.pending[1] == result
                        server.replayed = True
        except Exception as e:
            server.errors.append(method)
            print("RPC test failed", method, type(e).__name__, str(e)[:144], flush=True)
            self.send_error(500)
            return
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        try:
            self.wfile.write(body)
        except (ConnectionResetError, BrokenPipeError, ConnectionAbortedError):
            pass


@contextlib.contextmanager
def endpoint(container, drop):
    with http.server.ThreadingHTTPServer(("127.0.0.1", 0), Gateway) as server:
        server.container = container
        server.key = secrets.token_hex(24)
        server.drop, server.pending, server.replayed = drop, None, False
        server.calls, server.errors, server.guard = Counter(), [], threading.Lock()
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            yield server
            print("RPC counts", dict(server.calls), flush=True)
            if server.errors:
                raise RuntimeError("An RPC failed in the temporary gateway")
            if drop:
                assert server.replayed, "Purchase did not survive a lost confirmation"
                print("PASS same receipt after committed purchase lost its first confirmation", flush=True)
        finally:
            server.shutdown()
            thread.join(5)


def configure(stage, server):
    url = "http://127.0.0.1:" + str(server.server_port)
    (stage / "net").mkdir(exist_ok=True)
    service = 'extends RefCounted\nconst URL := "' + url + '"\nconst PUBLISHABLE := "' + server.key + '"\n'
    (stage / "net" / "service.gd").write_text(service, encoding="utf-8")
    return url


def gallery(stage, server, name, password):
    # Only the random temporary program and this disposable account can
    # address this session. Never read, alter or delete a player's entry.
    vault = stage / "net" / "vault.py"
    src = vault.read_text("utf-8")
    original = 'TARGET = "CatchHunny/Online/0.20"'
    if src.count(original) != 1 or "--isolated-test" not in src:
        raise RuntimeError("Unrecognized credential adapter")
    target = 'TARGET = "CatchHunny/QA/' + secrets.token_hex(16) + '"'
    vault.write_text(src.replace(original, target), encoding="utf-8")
    logs = stage / ".tests"
    logs.mkdir(exist_ok=True)
    cmd = [str(stage / "Godot.exe"), "--path", str(stage), "--resolution", "1280x720",
           "--audio-driver", "Dummy", "--verbose", "--log-file", str(logs / "gpu.log"), "--script",
           str(BASE / "tests" / "online_album.gd"), "--", "--test-accounts"]
    env = dict(os.environ, CH_TEST_HANDLE=name, CH_TEST_PASSWORD=password, NO_PROXY="127.0.0.1,localhost")
    try:
        result = subprocess.run(cmd, env=env, cwd=stage, timeout=220, capture_output=True,
                                encoding="utf-8", errors="replace", creationflags=HIDDEN)
        log = (logs / "gpu.log").read_text("utf-8", errors="replace")
        for line in log.splitlines():
            if line.startswith(("PASS ", "FAIL ", "ERROR:", "SCRIPT ERROR:", "WARNING:", "Leaked instance:")):
                print(line[:280], flush=True)
        result.check_returncode()
        assert "PASS online GPU" in log and not any(t in log for t in ["ERROR:", "FAIL ", "WARNING:"])
        assert server.calls["album"] >= 8 and server.calls["session"] >= 2
    finally:
        clear = subprocess.run([str(stage / "runtime" / "python.exe"), "-I", "-B", str(vault),
                                "--isolated-test"], input=b"clear\n", capture_output=True, timeout=12,
                               cwd=stage, creationflags=HIDDEN, check=True)
        assert clear.stdout.strip() == b"ok", "Cannot clear disposable test token"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scenario", choices=["api", "rejoin", "basic", "parallel", "delivery",
                                            "dealer", "living", "props", "album", "wardrobe", "island", "valley", "starlight"])
    parser.add_argument("--package", type=Path)
    parser.add_argument("--internet", action="store_true", help="Use Iroh for the room. SQL stays local.")
    parser.add_argument("--lost-receipt", action="store_true")
    args = parser.parse_args()
    if not __debug__:
        parser.error("Run with assertions enabled")
    if args.lost_receipt and args.scenario not in ("basic", "rejoin", "valley", "starlight"):
        parser.error("Use --lost-receipt with basic, rejoin, valley or starlight")
    if args.scenario in ("valley", "starlight") and args.internet:
        parser.error("The town test is local only")
    if args.scenario != "api" and (not args.package or not (args.package / "Godot.exe").is_file()):
        parser.error("Supply the unpacked Windows build with --package")
    with tempfile.TemporaryDirectory(prefix="ch-isolated-") as tmp, postgres() as db:
        stage = Path(tmp) / "game"
        stage.mkdir()
        if args.package:
            if not (args.package / "runtime/pythonw.exe").is_file():
                raise RuntimeError("Expected a Windows game package")
            shutil.copytree(args.package, stage, dirs_exist_ok=True)
        audit(db)
        with endpoint(db, args.lost_receipt) as server:
            url = configure(stage, server)
            if args.package:
                project = stage / "project.godot"
                source = project.read_text("utf-8")
                source = source.replace('config/name="Catch hunny"', 'config/name="Catch hunny QA (' + secrets.token_hex(8) + ')"')
                project.write_text(source, encoding="utf-8")
            names = ["qa_" + secrets.token_hex(4) for _ in range(3)]
            password = secrets.token_hex(13)
            if args.scenario == "api":
                scripts = stage / "tests"
                scripts.mkdir(exist_ok=True)
                script = scripts / "cloud_api.py"
                shutil.copyfile(BASE / "tests" / script.name, script)
                api = runpy.run_path(str(script))
                assert api["URL"] == url and api["KEY"] == server.key
                api["exercise"](names, password, True)
            elif args.scenario == "album":
                gallery(stage, server, names[0], password)
            else:
                opts = [] if args.scenario == "basic" else ["--" + args.scenario]
                if args.scenario == "wardrobe":
                    result = sql(db, (BASE / "tests" / "outfit_account.sql").read_text("utf-8"))
                    assert result.startswith("PASS outfit validation")
                    print(result, flush=True)
                    opts.append("--rejoin")
                if args.scenario in ("valley", "starlight"):
                    (stage / "tests").mkdir(exist_ok=True)
                    driver = args.scenario + "_cloud.gd"
                    shutil.copy2(BASE / "tests" / driver,stage / "tests" / driver)
                if args.internet:
                    opts.append("--internet")
                env = dict(os.environ, CH_TEST_CREW=",".join(names[:2]), CH_TEST_PASSWORD=password,
                           CH_TEST_WALL="loopback" if args.scenario in {"wardrobe", "island", "valley", "starlight"} else "",
                           CH_TEST_PROJECT=str(stage), NO_PROXY="127.0.0.1,localhost")
                cmd = [sys.executable, "-B", "-X", "utf8", str(BASE / "tests" / "cloud_pair.py"),
                       str(stage / "Godot.exe"), "--create", *opts]
                report = subprocess.run(cmd, env=env, cwd=stage, timeout=680, capture_output=True,
                                        encoding="utf-8", errors="replace", creationflags=HIDDEN)
                for line in (report.stdout + "\n" + report.stderr).splitlines():
                    if line.startswith(("PASS ", "FAIL ", "ERROR:", "SCRIPT ERROR:", "RuntimeError:", "Driver trace ", "QA stack ")):
                        print(line[:280], flush=True)
                report.check_returncode()
                if report.stdout.count("PASS cloud client clean shutdown") < 4:
                    raise RuntimeError("Missing guest or host result after switching accounts")
                if args.scenario == "starlight":
                    assert report.stdout.count("PASS starlight stored ") == 6
                    assert report.stdout.count("PASS cloud client clean shutdown") == 6
                    assert sql(db,"select count(*),sum(coins),sum(entries) from hunny.wallets;") == "1|235|1"
                    assert sql(db,"select state#>>'{life,journey,ticket}',state#>>'{life,journey,trips,0}',"
                               "state#>>'{life,journey,trips,3}',state#>>'{life,carriage,at}',"
                               "state#>>'{life,journey,live}' from hunny.towns;") == "둘만의 은하수|1|1|0|0"
                    assert sql(db,"select count(*) from hunny.sessions;") == "0"
                    print("PASS train arrival, interrupted post, host swap and durable ticket after cold restart",flush=True)
                if args.scenario == "valley":
                    assert report.stdout.count("PASS district saved by") == 6
                    assert report.stdout.count("PASS cloud client clean shutdown") == 6
                    assert sql(db,"select count(*),sum(coins),sum(entries) from hunny.wallets;") == "1|2536|3"
                    assert sql(db,"select state#>>'{life,commons,shops,0,5}',state#>>'{life,commons,party,3}',"
                               "state#>>'{life,commons,date,1}',state#>>'{life,routes,runs,0,0}' from hunny.towns;") == "1|1|1|4"
                    assert sql(db,"select count(*) from hunny.sessions;") == "0"
                    print("PASS district restoration, active generated ticket, host reversal, one partnership and one guest sale", flush=True)
                if args.scenario == "island":
                    assert report.stdout.count("PASS cloud client clean shutdown") == 6
                    assert report.stdout.count("PASS cottage validation") == 6
                    assert sql(db, "select count(*), sum(coins), sum(entries) from hunny.wallets;") == "1|7100|1"
                    assert sql(db, "select state#>>'{life,isle,v}', state#>>'{life,isle,flags}', "
                               "jsonb_array_length(state#>'{life,isle,r}') from hunny.towns;") == "6|2144|12"
                    assert sql(db, "select count(*) from hunny.sessions;") == "0"
                    print("PASS first settlement, 12 furnishings, 2 shores, 1 wage, no extra receipt", flush=True)
                if args.scenario == "wardrobe":
                    assert report.stdout.count("PASS cloud client clean shutdown") == 6
                    assert report.stdout.count("PASS wardrobe reconnect") == 4
                    assert report.stdout.count("PASS personal wardrobe and peer meshes") == 6
                    assert sql(db, "select count(*), count(distinct outfit), min(outfit_revision), "
                               "max(outfit_revision) from hunny.preferences;") == "2|2|1|1"
                    assert report.stdout.count("PASS one private closet slot revision") == 6
                    assert report.stdout.count("PASS room print") == 6
                    assert sql(db, "select count(distinct closet), min(closet_revision), "
                               "max(closet_revision) from hunny.preferences;") == "2|1|1"
                    assert sql(db, "select count(*), sum(coins), sum(entries) from hunny.wallets;") == "1|0|0"
                    assert sql(db, "select count(*) from hunny.sessions;") == "0"
                    print("PASS two distinct looks, one write each, no transactions or active sessions")
        audit(db)
    print("PASS isolated", args.scenario, "clean shutdown", flush=True)


if __name__ == "__main__":
    main()
