"""Hand off a real held load and its street through temporary PostgreSQL 17.

Two independent Godot runs exchange narrow test fixtures with the per-account
store. Only the synthetic jobs' frames and ledger rows go into the fixture,
never any identity, lease, invitation, token or password. Salary tier examples
below are transactions on purpose. Movement to real payouts is exercised by
tools/walk_shifts.py.
"""
import argparse
from copy import deepcopy
import json
import os
from pathlib import Path
import runpy
import secrets
import shutil
import subprocess
import tempfile

from local_store import BASE, HIDDEN, audit, configure, endpoint, postgres, sql


def run_engine(game, directory, restoring=False):
    mode = "restore" if restoring else "take"
    args = [str(game), "--headless", "--path", str(BASE), "--log-file", str(directory / (mode+".log")),
            "--fixed-fps", "60", "--quit-after", "30000", "--script", "res://tests/trade_store.gd",
            "--", "--tour", "--inspect-art"]
    if restoring:
        args += ["--restore"]
    env = dict(os.environ, CH_QA_SHIFT_ID=directory.name.removeprefix("store-"))
    proc = subprocess.run(args, cwd=BASE, env=env, capture_output=True, timeout=480, creationflags=HIDDEN)
    output = (proc.stdout + proc.stderr).decode("utf8", "replace")
    if proc.returncode or any(x in output for x in ("FAIL", "WARNING:", "ERROR:")) or "PASS 15 " not in output:
        raise RuntimeError(mode + " " + output[-1210:])
    print(output.strip().splitlines()[-1], flush=True)


def transfer(server, game, stage):
    url = configure(stage, server)
    (stage / "tests").mkdir()
    script = stage / "tests/cloud_api.py"
    shutil.copyfile(BASE / "tests/cloud_api.py", script)
    api = runpy.run_path(str(script))
    assert api["URL"] == url and url.startswith("http://127.0.0.1:") and api["KEY"] == server.key
    users = [api["session"]("store_" + secrets.token_hex(6), secrets.token_hex(16), True) for _ in range(2)]
    connect, save = api["connect"], api["submit"]
    room = connect(*users)
    assert room["cash"] == 0 and room["count"] == 0
    initial = dict(room["state"], cash=0, rows=[])
    (stage / "initial.json").write_text(json.dumps(dict(data=initial)), "utf8")
    run_engine(game, stage)
    holds = json.loads((stage / "holds.json").read_text("utf8"))
    restored, total, tiers = {}, 0, set()
    for n in range(50, 65):
        rec = holds[str(n)]
        assert rec["visit"]["job"] == n and list(rec["shifts"]) == [str(n)]
        save(room, dict(kind="begin", id=n))
        room["state"].update(visit=rec["visit"], shifts=rec["shifts"])
        save(room, {}, close=True)
        users.reverse()
        now = connect(*users)
        assert room["town"] == now["town"] and now["state"] == room["state"]
        assert now["cash"] == total and now["count"] == n-50
        assert all(int(a[1]) != int(b[1]) and a[2:] == b[2:] for a,b in zip(now["rows"],room["rows"]))
        # submit() prepends to the client ledger in place. Keep the exact
        # pre-payment view the new host received, including the earlier rows.
        restored[str(n)] = dict(data=deepcopy(dict(now["state"], cash=total, rows=now["rows"])), balance=total,
                                item=rec["item"], grips=rec["grips"], at=rec["at"])
        room = now
        del room["state"]["visit"], room["state"]["shifts"]
        # Check the exact clock boundaries using the real game's prices and
        # ranking function. Re-send both the original and a fresh request.
        event = dict(kind="job", id=n, by=n%2, seconds=rec["seconds"])
        save(room, event, duplicate=True)
        save(room, event, fail="job")
        total += rec["amount"]
        assert room["cash"] == total and room["count"] == n-49
        row = room["rows"][0]
        assert row[1]==n%2 and row[2].startswith(rec["label"]) and row[3:]==[rec["amount"],total]
        tiers.add((n-50)%7)
        print("PASS host swap", n, "time", rec["seconds"], "paid", rec["amount"], flush=True)
    assert len(tiers) == 7 and len(restored) == 15
    save(room, {}, close=True)
    assert sql(server.container, "select count(*) from hunny.jobs;") == "0"
    assert sql(server.container, "select count(*) from hunny.ledger;") == "15"
    assert all(len(row["data"]["rows"]) == int(n)-50 for n, row in restored.items())
    (stage / "return.json").write_text(json.dumps(restored), "utf8")
    run_engine(game, stage, True)
    print("PASS 15 different held jobs through SQL, half-time boundaries, 15 payments", total, flush=True)


def main(game):
    if not __debug__ or not game.is_file():
        raise ValueError("Enable assertions and choose a Godot console executable")
    tests = BASE / ".tests"
    tests.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=tests, prefix="store-") as folder, postgres() as db:
        with endpoint(db, False) as server:
            transfer(server, game, Path(folder))
        audit(db)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("godot", type=Path)
    main(parser.parse_args().godot.resolve())
