"""Real 2.0 game + isolated PostgreSQL. Lose both same-frame receipts.

Use the prepared files from tools/finish_together.py --prepare ID.
Two account pairs exercise both orders of the receiver's two jobs.
"""
from argparse import ArgumentParser
import json
import os
from pathlib import Path
import re
import runpy
import secrets
import shutil
import subprocess
import tempfile
import uuid

from local_store import BASE, HIDDEN, audit, configure, endpoint, postgres, sql


def trial(stage: Path, server, api, key, mode):
    users = [api["session"]("last_" + secrets.token_hex(5), secrets.token_hex(16), True) for _ in range(2)]
    connect = api["connect"]
    room = connect(*users)
    assert room["count"] == room["cash"] == 0
    tests = stage / ".tests"
    (tests / "initial.json").write_text(json.dumps(room["state"]), encoding="utf-8")
    log = tests / (mode + ".log")
    cmd = [str(stage / "Godot.exe"), "--headless", "--path", str(stage), "--max-fps", "180",
           "--log-file", str(log), "--quit-after", "19000", "--script", "res://tests/last_store.gd",
           "--", "--tour", "--inspect-art", "--prepare-last=" + key, "--order=" + mode]
    env = dict(os.environ, CH_QA_PORT=str(server.server_port), CH_QA_TOKEN=room["token"],
               CH_QA_TOWN=room["town"], CH_QA_LEASE=room["lease"], CH_QA_REVISION=str(room["revision"]),
               NO_PROXY="127.0.0.1,localhost")
    proc = subprocess.run(cmd, cwd=stage, env=env, capture_output=True, timeout=190, creationflags=HIDDEN)
    output = (proc.stdout + proc.stderr).decode("utf-8", "replace")
    text = log.read_text(encoding="utf-8", errors="replace") if log.exists() else ""
    if (proc.returncode or re.search(r"ERROR:|^FAIL|^WARNING:", output + "\n" + text, re.M)
            or "PASS delayed SQL receipts " + mode not in text
            or "PASS two receipts in one step " + mode not in text):
        # No secrets are printed or persisted by the game.
        raise RuntimeError(output[-1410:])
    print(*[line for line in text.splitlines() if line.startswith("PASS ")], sep="\n", flush=True)
    # With a live lease, rejoining must only rebind the guest. No body
    # is sent to an active host. Release it before requesting the save.
    active = connect(*users, lease=room["lease"], existing=room["town"])
    assert active["resumed"] and "state" not in active
    revision = int(re.search(r"confirmed 2 revision (\d+)", text)[1])
    released = api["request"]("commit", token=room["token"], town=room["town"], lease=room["lease"],
                              revision=revision, request=str(uuid.uuid4()), state=None,
                              event={"kind": "release"}, close=True)
    assert released == {"ok": True}
    resumed = connect(*users)
    assert resumed["town"] == room["town"] and resumed["count"] == len(resumed["rows"]) == 2
    assert not resumed["state"].get("shifts") and "visit" not in resumed["state"]
    assert "side" not in resumed["state"] and "crew" not in resumed["state"]
    amounts = [5313, 7100] if mode == "direct" else [7100, 5313]
    first, second = reversed(resumed["rows"])
    assert first[1] == 0 and first[3:] == [amounts[0], amounts[0]]
    assert second[1] == 1 and second[3:] == [amounts[1], sum(amounts)]
    api["submit"](resumed, {}, close=True)
    after = connect(*reversed(users))
    assert after["town"] == room["town"] and after["state"] == resumed["state"]
    assert after["cash"] == sum(amounts) and after["count"] == 2
    assert all(a[1] != b[1] and a[2:] == b[2:] for a, b in zip(after["rows"], resumed["rows"]))
    api["submit"](after, {}, close=True)
    print(f"PASS {mode} rejoin, host swap, 2 job payments, cash {after['cash']}", flush=True)


def run(package, key):
    if not __debug__ or not re.fullmatch("[0-9a-z_]{8,32}", key) or not (package / "Godot.exe").is_file():
        raise ValueError("Use assertions, a packaged Windows build and the prepared ID")
    saves = BASE / ".tests" / ("last-" + key)
    if not all((saves / f"{n}.json").is_file() for n in (60, 64)):
        raise ValueError("Run tools/finish_together.py with --prepare first")
    with tempfile.TemporaryDirectory(prefix="last-pair-") as directory, postgres() as db:
        stage = Path(directory) / "play"
        shutil.copytree(package, stage)
        for script in ("coincident.gd", "two_jobs.gd", "last_store.gd", "cloud_api.py"):
            shutil.copyfile(BASE / "tests" / script, stage / "tests" / script)
        fixture = stage / ".tests" / saves.name
        fixture.mkdir(parents=True)
        for n in ("60.json", "64.json"):
            shutil.copyfile(saves / n, fixture / n)
        with endpoint(db, False) as server:
            url = configure(stage, server)
            api = runpy.run_path(str(stage / "tests/cloud_api.py"))
            assert api["URL"] == url and url.startswith("http://127.0.0.1:") and api["KEY"] == server.key
            trial(stage, server, api, key, "direct")
            trial(stage, server, api, key, "swapped")
        remaining = sql(db, "select code, count(*) from hunny.jobs group by code order by code;")
        assert not remaining, "open job codes and counts " + remaining
        assert sql(db, "select count(*) from hunny.ledger;") == "4"
        audit(db)


if __name__ == "__main__":
    p = ArgumentParser(description=__doc__)
    p.add_argument("package", type=Path)
    p.add_argument("id")
    a = p.parse_args()
    run(a.package.resolve(), a.id)
