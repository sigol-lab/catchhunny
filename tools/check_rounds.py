"""Audit a complete, isolated set of on-foot round trips with one final receipt per job.

First run foot.py --round-trip and walk_shifts.py --round-trip --reload.
Supply the .tests and the logged walks/<run> directory respectively. The
optional UTF-8 CSV contains only public catalogue names and test metrics.
"""
import argparse
import csv
from pathlib import Path
import re
import statistics

import fieldbook
import foot
import walk_shifts


def one(pattern, text):
    marks = re.findall(pattern, text, re.M)
    if len(marks) != 1:
        raise ValueError(f"Expected one match for {pattern}, got {len(marks)}")
    return marks[0]


def route(book, logs: Path, walks: Path, full=False):
    num, street, name, who, base, cap, goal = book[:7]
    job = num - 1
    modern = job in walk_shifts.ALL
    if modern:
        source = walks / f"shift{job}.log"
    else:
        prefix = "full_" if full else ""
        source = logs / f"{prefix}round_town_foot_{1 if job == 2 else job}.log"
    text = source.read_text("utf-8", errors="strict")
    if not re.search(r"^PASS ", text, re.M) or re.search(r"^(?:FAIL|WARNING:)|ERROR:", text, re.M):
        raise ValueError(f"Unclean result in {source}")
    # One shared wallet for the introductory wash and recycling tasks.
    codes = ["1", "2"] if job in (1, 2) else [str(job)]
    for stage in ("WALKED", "HOMEWARD"):
        if re.findall(rf"^{stage} (\d+) ", text, re.M) != codes:
            raise ValueError(f"Missing, repeated or unexpected {stage} for {name}")
    outward = one(rf"^WALKED {job} total \[([\d.]+), ([\d.]+)\] .*?frames (\d+) scene {job} ", text)
    home = one(rf"^HOMEWARD {job} frames (\d+) travel \[([\d.]+), ([\d.]+)\] paid (\d+) rows (\d+) ", text)
    if (min(map(float, outward[:2] + home[1:3])) <= 1 or min(int(outward[-1]), int(home[0])) < 12
            or int(home[-1]) != (2 if job == 2 else 1)):
        raise ValueError(f"Partial movement or wrong entry count for {name}")
    paid = int(home[3])
    loads = ""
    if modern:
        loads, _, coins = walk_shifts.validate(job, text, continuous=True, from_square=True, reload=True, round_trip=True)
        paid -= int(one(rf"^Returned {job} starting (\d+) final ", text))
        seconds = int(float(one(rf"^Receipt {job} counted ([\d.]+) limit {goal} base {base} ", text)))
        bonus = 25 if seconds <= goal else 15 if 2*seconds <= 3*goal else 5 if seconds <= 2*goal else 0
        if paid != coins or paid != base + (base * bonus + 50) // 100 or "Pickup parked " in text:
            raise ValueError(f"Wrong time tier or unexpected vehicle for {name}")
    elif job == 2:
        paid -= int(one(r"^HOMEWARD 1 .*? paid (\d+) rows 1 ", text))
    if not base <= paid <= cap or paid not in (base + (base * rate + 50)//100 for rate in (0, 5, 15, 25)):
        raise ValueError(f"Incorrect amount {paid} for {name}")
    details = ()
    if full:
        invite = 1 if job == 64 else job % 2
        if modern:
            npc, greet = one(rf"^Neighbour (\d+) by {invite} path ([\d.]+) m from ", text)
        else:
            npc, greet = one(rf"^GREETED {job} start via {invite} npc (\d+) metres ([\d.]+) frames ", text)
        back, length, peak = one(rf"^GREETED {job} return via {1 - invite} npc {npc} metres ([\d.]+)"
                                 r" frames (\d+) peak ([\d.]+) start ", text)
        if float(greet) < 0 or float(back) < 20 or int(length) < 60 or not 0 < float(peak) <= .56:
            raise ValueError(f"Partial trip to {name}")
        details = (f"{invite+1}P", round(float(greet), 1), f"{2-invite}P", round(float(back), 1))
    return (f"{street} {num:02d}번지", name, who, "세차 후" if full and job==2 else "광장" if modern or full else "주민 앞",
            *(round(float(m), 1) for m in outward[:2]), *(round(float(m), 1) for m in home[1:3]),
            base, paid, cap, loads, 1, "통과", *details)


def report(legacy, expansion, out=None, full=False):
    records = fieldbook.catalogue()
    expected = set(foot.SCRIPTS) | {2} | set(walk_shifts.ALL)
    if {r[0]-1 for r in records} != expected or len(expected)!=61:
        raise ValueError("Check the set of 61 contracts against the road book")
    rows = [route(r, legacy, expansion, full) for r in records]
    pieces = sum(r[11] or 0 for r in rows)
    if sum(r[12] for r in rows) != 61 or pieces != 210:
        raise ValueError("Incomplete payment or delivery count")
    if out:
        out.parent.mkdir(exist_ok=True, parents=True)
        with out.open("w", encoding="utf-8-sig", newline="") as fh:
            w = csv.writer(fh, lineterminator="\n")
            extra = ["첫 방문", "첫 주민 접근(m)", "재방문", "거리에서 주민까지(m)"] if full else []
            w.writerow(["의뢰지", "의뢰", "주민", "시작", "1P 현장 접근(m)", "2P 현장 접근(m)", "1P 퇴장(m)", "2P 퇴장(m)",
                        "기본 보수", "실제 보수", "최대 보수", "신규 직업 운반 수", "입금 횟수", "퇴장 후 재수락과 취소", *extra])
            w.writerows(rows)
    print("PASS 61 paid walks and exits, 61 rebooked then cancelled, 210 new deliveries")
    print("Old / new / total coins", *(sum(r[9] for r in part) for part in (rows[:46], rows[46:], rows)))
    if full:
        print("Approach to 61 residents, outward / return", *(round(sum(r[i] for r in rows), 1) for i in (15, 17)))
    print("Median approach metres", *(statistics.median(r[i] for r in rows) for i in (4, 5)))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("legacy", type=Path)
    parser.add_argument("new_walks", type=Path)
    parser.add_argument("--csv", type=Path)
    parser.add_argument("--full-route", action="store_true", help="also require logs for both walks to the resident")
    args = parser.parse_args()
    report(args.legacy, args.new_walks, args.csv, args.full_route)
