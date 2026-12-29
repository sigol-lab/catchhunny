"""Compare a complete walking career and a separate shared pickup career.

Read only the two results folders produced by tests/career.py. The CSV
includes no tokens, session identifiers, personal photos, names or invites.
"""
from argparse import ArgumentParser
import csv
import json
import math
from pathlib import Path
import re

from check_rounds import one
from fieldbook import catalogue
import walk_shifts as walks


def ensure(ok, message):
    if not ok:
        raise ValueError(message)


def sequence(folder, drive):
    jobs = {r[0]-1: r for r in catalogue() if r[0]-1 in walks.ALL}
    data = [json.loads(line) for line in (folder / "results.jsonl").read_text("utf8").splitlines()]
    expected = walks.ALL + [-1] + ([-2] if drive else [])
    ensure(sorted(item["job"] for item in data) == sorted(expected) and data[-1]["job"] == -1,
           "Missing or duplicated work, fuel stop or review")
    steps = []
    prior = count = cash = revision = 0
    time = 0.
    tank = 100.
    for row in data:
        job = row["job"]
        name = "pump" if job == -2 else "review" if job == -1 else f"shift{job}"
        source = folder / f"{name}.log"
        text = source.read_text("utf8")
        ensure(not re.search(r"^(FAIL|WARNING:|SCRIPT ERROR:|ERROR:|Traceback|Leaked instance:)", text, re.M),
               f"Diagnostics in {source}")
        clock = float(one(rf"^Wardrobe {job} ready {prior} locked {15-prior} cash {cash} seconds ([\d.]+)$", text))
        ensure(abs(clock-time) < .01, f"Calendar restarted in {source}")
        if drive:
            opened = float(one(r"^Opening tank road-2-1 ([\d.]+)$", text))
            ensure(abs(opened - tank) < .05 and abs(row["opening"] - opened) < .001,
                   f"Unexpected tank on rejoin in {source}")
        else:
            ensure("Pickup parked " not in text and not row.get("distance"), "Unexpected truck")
        trucks = None
        if job >= 50:
            num, street, title, _, base, _, goal = jobs[job][:7]
            label = f"{street} {num}번지"
            legs, ticks, delta = walks.validate(job, text, True, True, drive)
            sec = int(float(one(rf"^Receipt {job} counted ([\d.]+) limit {goal} base {base} ", text)))
            tier = 25 if sec <= goal else 15 if 2*sec <= 3*goal else 5 if sec <= 2*goal else 0
            ensure(delta == base + (base*tier+50)//100 and row["elapsed"]-clock >= ticks/60-.1,
                   f"Wrong tier or clock in {source}")
            one(rf"^CLOSED {job} frames \d+ .* paid {cash+delta} rows {count+1}$", text)
            if drive:
                trucks, before, tank = map(float, one(
                    rf"^Pickup parked {job} by [01] distance ([\d.]+) .*?fuel ([\d.]+) -> ([\d.]+) seats ", text))
                ensure(abs(before-opened) < .01 and before > tank > 0, f"No spend in {source}")
            prior += 1
        else:
            one(r"^PASS previous uniforms after final swap$", text)
            legs = ticks = delta = 0
            label, title = "", "마지막 작업복 확인"
            if job == -2:
                label, title = "광장 주유소", "공용 픽업 주유"
                due, before, tank, trucks = map(float, one(
                    r"^Fuel receipt (\d+) from ([\d.]+) to ([\d.]+) metres ([\d.]+) tag road-2-1$", text))
                ensure(0 < due <= 100 and opened > before and tank == 100 and trucks > 20, "No paid stop")
                delta = -int(due)
        if drive:
            ensure(abs(row["remaining"]-tank) < .05 and math.isclose(row["distance"], trucks or 0, abs_tol=.01),
                   f"Bad road statistics in {source}")
        count += int(job != -1)
        cash += delta
        level = 1 + sum(prior >= n for n in (3, 8, 15))
        ensure((row["legs"], row["ticks"], row["pay"], row["count"], row["cash"], row["level"]) ==
               (legs, ticks, delta, count, cash, level), f"Incorrect cumulative data in {source}")
        ensure(revision < row["revision"] <= revision + row["requests"] - int(job != -1),
               f"Invalid revision in {source}")
        revision = row["revision"]
        retry = "false" if job == -1 else "true"
        one(rf"^Career {job} closed {revision} entries {count} cash {cash} level {level} "
            rf"requests {row['requests']} snapshots {row['snapshots']} peak {row['peak']} retry {retry}$", text)
        time = row["elapsed"]
        ensure(row["first"][0] == 1 and bool(row["first"][7]) == (prior >= 10), "Missing diary mark")
        steps.append(["동승" if drive else "도보", len(steps)+1, label, title, legs, delta, cash, count,
                      level, prior, 1 + int(time/2400), round(time, 2), round(trucks, 2) if trucks else "",
                      round(tank, 3) if drive else "", row["requests"], row["snapshots"],
                      "재시도 후 1회" if job != -1 else "변동 없음"])
    ensure(sum(row[4] for row in steps) == walks.SHORT_LEGS and steps[-1][9] == 15, "Incomplete career")
    print("PASS", steps[0][0], "legs / income / spent / net / level / elapsed / metres / commits / work frames",
          walks.SHORT_LEGS, sum(max(0,r[5]) for r in steps), -sum(min(0,r[5]) for r in steps), cash, level, round(time,2),
          round(sum(r["distance"] for r in data), 2) if drive else 0,
          sum(r["requests"] for r in data), sum(r["snapshots"] for r in data))
    return steps


def report(foot, drive, out=None):
    rows = sequence(foot, False) + sequence(drive, True)
    if out:
        out.parent.mkdir(exist_ok=True, parents=True)
        with out.open("w", encoding="utf-8-sig", newline="") as handle:
            writer = csv.writer(handle, lineterminator="\n")
            writer.writerow(["경로", "접속 순서", "현장", "내역", "운반 수", "증감(코인)", "잔액(코인)", "가계부 행",
                             "회사 레벨", "누적 직업 수", "마을 일차", "누적 마을 시간(초)", "주행 거리(m)",
                             "남은 연료(%)", "게임 저장 요청", "현장을 포함한 요청", "정산"])
            writer.writerows(rows)


if __name__ == "__main__":
    cli = ArgumentParser(description=__doc__)
    cli.add_argument("foot", type=Path)
    cli.add_argument("drive", type=Path)
    cli.add_argument("--csv", type=Path)
    args = cli.parse_args()
    report(args.foot, args.drive, args.csv)
