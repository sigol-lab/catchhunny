"""Play consecutive full shifts on a disposable pair's one shared SQL save.

Supply the extracted Windows package. Uses ordinary village walking and
deliveries, including the exit, with a fresh game process and the other
account hosting each subsequent visit. No saved routes or paid fixtures.
The two input streams run inside one game. Use tools/room_matrix.py for
the complementary two-process transport and reconnect checks. With
--drive, take the shared pickup to every job and make a separate stop
at the plaza gas station halfway through, with one lost payment reply.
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
import sys
import tempfile

from local_store import BASE, HIDDEN, audit, configure, endpoint, postgres, sql

sys.path.insert(0, str(BASE / "tools"))
import walk_shifts as walks

# Inherit the existing unmodified walking scripts. Interpose just at the
# beginning and end of their run in a disposable copy of the package.
HARNESS = '''extends "res://tests/{driver}.gd"
var trial = preload("res://tests/career.gd").new()

func town(entry:=41):
    await super.town(entry)
    if not trial.ready_for_work(self,{job}):
        check(false,"load prior SQL state and wardrobe")
        quit(1)

func paid_return():
    if not errors: check(await trial.settle(self),"shared SQL close, walk and outfit history")
'''
REVIEW = '''
func start():
    await town()
    await paid_return()
    await end("previous uniforms after final swap")
'''
RECORD = re.compile(r"^Career (-?\d+) closed (\d+) entries (\d+) cash (\d+) level (\d+) "
                    r"requests (\d+) snapshots (\d+) peak (\d+) retry (true|false)$", re.M)


def play(folder, stage, pair, port, job, done, drive):
    driver = walks.TREKS[job-50] if job >= 50 else "contract_play"
    wrapper = stage / "tests" / "career_entry.gd"
    wrapper.write_text(HARNESS.format(driver=driver, job=job) + (REVIEW if job < 0 else ""),
                       encoding="utf-8")
    data = dict(wallet=dict(pair["state"], rows=pair["rows"], cash=pair["cash"]),
                done=done, edition=pair["edition"])
    (stage / ".tests/initial.json").write_text(json.dumps(data), encoding="utf-8")
    env = dict(os.environ, CH_QA_PORT=str(port), CH_QA_TOKEN=pair["token"], CH_QA_TOWN=pair["town"],
               CH_QA_LEASE=pair["lease"], CH_QA_REVISION=str(pair["revision"]),
               NO_PROXY="127.0.0.1,localhost")
    log = folder / (f"shift{job}.log" if job >= 50 else ("pump.log" if job == -2 else "review.log"))
    cmd = [str(stage / "Godot.exe"), "--headless", "--path", str(stage),
           "--log-file", str(log), "--fixed-fps", "60", "--quit-after", "138000",
           "--script", "res://tests/career_entry.gd", "--", "--tour", "--inspect-art",
           "--career", "--from-square", f"--job{job}"]
    if drive and job >= 50:
        cmd.append("--pickup")
    proc = subprocess.run(cmd, cwd=stage, env=env, capture_output=True, timeout=970, creationflags=HIDDEN)
    output = (proc.stdout + proc.stderr).decode("utf-8", "replace")
    text = log.read_text(encoding="utf-8", errors="replace") if log.exists() else ""
    if proc.returncode or re.search(r"ERROR:|^FAIL|^WARNING:", text + "\n" + output, re.M):
        raise RuntimeError(output[-1600:])
    assert not (stage / ".tests/unexpected_local_save").exists()
    assert f"Wardrobe {job} ready {len(done)} locked {15-len(done)} cash {pair['cash']} " in text
    [values] = RECORD.findall(text)
    n, revision, count, cash, level, requests, snapshots, peak = map(int, values[:-1])
    assert n == job and revision > pair["revision"] and peak > 0
    [tank] = re.findall(r"^Opening tank (road-\d+-\d+) ([\d.]+)$", text, re.M)
    name, start = tank[0], float(tank[1])
    assert abs(pair["state"].get("tanks", {}).get(name, 100) - start) < 0.001
    end = start
    distance = 0.
    if job >= 50:
        legs, ticks, pay = walks.validate(job, text, True, True, drive)
        if drive:
            [trip] = re.findall(r"^Pickup parked \d+ by [01] distance ([\d.]+) .*? fuel "
                                r"([\d.]+) -> ([\d.]+) seats \[false, false\]", text, re.M)
            distance, fuel, end = map(float, trip)
            assert abs(start - fuel) < 0.01 and end < fuel
        [left] = re.findall(rf"^CLOSED {job} frames (\d+) travel \[([\d.]+), ([\d.]+)\] "
                            rf"paid {cash} rows {count}$", text, re.M)
        assert int(left[0]) > 20 and min(map(float, left[1:])) > 1
        assert snapshots > 0 and values[-1] == "true" and count == pair["count"] + 1
    elif job == -2:
        assert drive and not snapshots and values[-1] == "true" and count == pair["count"] + 1
        [fuel] = re.findall(rf"^Fuel receipt (\d+) from ([\d.]+) to ([\d.]+) metres ([\d.]+) tag {name}$", text, re.M)
        due, arrival, end, distance = map(float, fuel)
        assert end == 100 > start > arrival and 0 < due <= 100 and distance > 20
        legs, ticks, pay = 0, 0, -int(due)
    else:
        assert "PASS previous uniforms after final swap" in text and values[-1] == "false"
        assert count == pair["count"] and not snapshots
        legs, ticks, pay = 0, 0, 0
    work = len(done) + int(job >= 50)
    assert cash == pair["cash"] + pay and level == 1 + sum(work >= i for i in (3, 8, 15))
    return dict(job=job, revision=revision, cash=cash, count=count, level=level, legs=legs,
                ticks=ticks, pay=pay, requests=requests, snapshots=snapshots, peak=peak,
                distance=distance, tank=name, opening=start, remaining=end)


def play_all(folder, stage, gateway, api, jobs, drive):
    users = [api["session"]("career_" + secrets.token_hex(5), secrets.token_hex(20), True)
             for _ in range(2)]
    room = api["connect"](*users)
    assert room["cash"] == room["count"] == 0 and not room["rows"]
    results, done = [], []
    schedule = list(jobs)
    if drive:
        schedule.insert(max(1, len(jobs)//2), -2)
    for job in [*schedule, -1]:
        row = play(folder, stage, room, gateway.server_port, job, done, drive)
        users.reverse()
        after = api["connect"](*users)
        assert after["town"] == room["town"] and after["revision"] == row["revision"]
        assert after["count"] == len(after["rows"]) == row["count"] and after["cash"] == row["cash"]
        state = after["state"]
        assert not any(state.get(k) for k in ("visit", "outbound", "side", "crew", "shifts"))
        assert not sql(gateway.container, "select code from hunny.jobs;")
        assert all(a[0] == b[0] and a[1] != b[1] and a[2:] == b[2:]
                   for a, b in zip(after["rows"][int(job != -1):], room["rows"]))
        fuel = state.get("tanks", {}).get(row["tank"], 100)
        assert abs(fuel - row["remaining"]) < .05, (fuel, row["remaining"])
        elapsed = state["village_seconds"]
        prior = room["state"]["village_seconds"]
        if job >= 50:
            done.append(job)
            assert after["rows"][0][3:] == [row["pay"], row["cash"]]
            assert elapsed - prior >= row["ticks"] / 60 - 0.1
        elif job == -2:
            assert after["rows"][0][3:] == [row["pay"], row["cash"]] and elapsed > prior
        else:
            assert elapsed >= prior
        first = state["life"]["diary"]["f"]
        assert 1 <= first[0] <= 1 + int(elapsed/2400) and bool(first[7]) == (len(done) >= 10)
        if results:
            old = results[-1]["first"]
            assert all(a == b for a, b in zip(old, first) if a)
        row.update(elapsed=elapsed, first=first)
        with (folder / "results.jsonl").open("a", encoding="utf-8") as out:
            out.write(json.dumps(row) + "\n")
        results.append(row)
        print("PASS", job, "after swap", row["count"], "cash", row["cash"], "level", row["level"],
              "requests", row["requests"], "snapshots", row["snapshots"], "time", round(elapsed, 2),
              flush=True)
        room = after
    api["submit"](room, {}, close=True)
    net = sum(r["pay"] for r in results)
    if drive:
        assert len([r for r in results if r["pay"] < 0]) == 1
        print("PASS continuous tank, refill, distance", round(sum(r["distance"] for r in results), 2),
              "debit", -sum(min(0, r["pay"]) for r in results), "balance", net, flush=True)
    assert sql(gateway.container, "select count(*), sum(coins), sum(entries) from hunny.wallets;") == (
        f"1|{net}|{len(schedule)}")
    assert sql(gateway.container, "select count(*) from hunny.ledger;") == str(len(schedule))
    assert sum(r["requests"] for r in results) + 1 == gateway.calls["commit"]
    print("PASS career", len(jobs), "jobs", sum(r["legs"] for r in results), "loads", net, "coins",
          sum(r["snapshots"] for r in results), "saves with work", max(r["peak"] for r in results),
          "max JSON bytes", flush=True)


def run(package, jobs, drive=False):
    if not __debug__ or not (package / "Godot.exe").is_file():
        raise ValueError("Use assertions and the extracted Windows build")
    if len(jobs) != len(set(jobs)) or not set(jobs).issubset(walks.ALL):
        raise ValueError("Supply unique job IDs from 50 to 64")
    (BASE / ".tests").mkdir(exist_ok=True)
    folder = Path(tempfile.mkdtemp(prefix="career_", dir=BASE / ".tests"))
    print("Career results", folder, flush=True)
    with tempfile.TemporaryDirectory(prefix="career-play-") as directory, postgres() as db:
        stage = Path(directory) / "game"
        shutil.copytree(package, stage)
        (stage / ".tests").mkdir(exist_ok=True)
        for source in [*(BASE / "tests").glob("*.gd"), BASE / "tests/cloud_api.py"]:
            target = stage / "tests" / source.name
            if not target.exists():
                shutil.copyfile(source, target)
        with endpoint(db, False) as gateway:
            url = configure(stage, gateway)
            api = runpy.run_path(str(stage / "tests/cloud_api.py"))
            assert url == api["URL"] == f"http://127.0.0.1:{gateway.server_port}" and api["KEY"] == gateway.key
            play_all(folder, stage, gateway, api, jobs, drive)
        audit(db)


if __name__ == "__main__":
    cli = ArgumentParser(description=__doc__)
    cli.add_argument("package", type=Path)
    cli.add_argument("jobs", nargs="*", type=int, default=walks.ALL)
    cli.add_argument("--drive", action="store_true", help="Shared pickup, persisted tank and paid fuel")
    args = cli.parse_intermixed_args()
    run(args.package.resolve(), args.jobs, args.drive)
