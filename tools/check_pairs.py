"""Audit the 15 completed rooms of room_matrix.py --contracts.

Given the directory with results.jsonl, independently read the per-process
receipts, guest interruption, transport counters and final item positions.
Do not accept partial, combined or restarted result directories. Only public
job data and measured counts are exported. Invite codes are never copied.
"""
import argparse
import csv
import json
import math
from pathlib import Path
import re

import check_rounds
import fieldbook
import room_matrix
import walk_shifts


def require(valid, name):
    if not valid:
        raise ValueError(name)


def audit_plates(raw):
    """Each plate must be the same on both screens after assembly.

    The four top tiers have physically moved from their delivery pads onto
    the centres of the corresponding cakes, above their bottom tiers.
    """
    final = []
    for side in (0, 1):
        marks = re.findall(rf"^Plated (\d+) side {side} at \(([^)]+)\)$", raw, re.M)
        require(sorted(int(j) for j, _ in marks) == list(range(12)), f"Missing cake tier for {side}")
        layout = {int(j): tuple(map(float, xyz.split(","))) for j, xyz in marks}
        require(all(len(q) == 3 and all(map(math.isfinite, q)) for q in layout.values()), "Invalid cake point")
        for base in range(0, 12, 3):
            x, y, z = layout[base]
            u, v, w = layout[base+2]
            require(math.hypot(u-x, w-z) < .02 and 1 < v-y < 1.1, f"Unstacked cake {base} for {side}")
        final.append(layout)
    gap = max(math.dist(final[0][j], final[1][j]) for j in range(12))
    shown = float(check_rounds.one(r"^Plated position gap 54 12 peak metres ([\d.]+)$", raw))
    require(gap <= .075 and shown == round(gap, 4), "Assembled cakes differ")
    return gap


def audit(row, file, record, stress=False):
    num, street, title, who, base = record[:5]
    job = num - 1
    count = walk_shifts.COUNTS[job - 50]
    name = f"chapterjob{job}" if job != 64 else "chapter20shift"
    profile = room_matrix.STRESS if stress else room_matrix.SCENARIOS[name]
    require((row["ok"] is True and row["scenario"] == name and row["mode"] == "delayed"
             and row["automatic"] is False and tuple(row["profile"]) == profile
             and row["log"] == file.name and file.name == f"delayed_{name}.log"), f"Wrong profile for {title}")
    raw = file.read_text(encoding="utf-8")
    require(not re.search(r"^(?:FAIL|WARNING:|SCRIPT ERROR:|ERROR:|Traceback|Leaked instance:)", raw, re.M),
            f"Diagnostics in {name}")
    earned = int(check_rounds.one(rf"^PASS paid co-op {job} {count} different loads, earned (\d+)$", raw))
    # Wall time includes boot, a power outage, a new guest process and
    # clean shutdown. Infer the tier from the shared receipt, never from
    # this wall time. It is not the in-game clock used to calculate pay.
    tiers = {base + (base * r + 50) // 100: r for r in (0, 5, 15, 25)}
    require(earned in tiers and len(tiers) == 4, f"Impossible salary in {name}")
    duration = row.get("seconds")
    require(type(duration) in (int, float) and math.isfinite(duration) and duration > 0,
            f"Invalid test duration for {name}")
    # The fuse event used to start every chapter is a separate, earlier 130-coin transfer.
    balance = earned + 130
    check_rounds.one(r"^PASS shared balance, signed receipts 2$", raw)
    _, data = raw.split(f"PASS 2PC {name} manual\nhost.log\n")
    host, guests = data.split("\nguest.log\n")
    first, second = guests.split("\nreturning.log\n")
    stop = "with first fridge in both hands" if job == 64 else f"at an empty gate {job}"
    check_rounds.one(rf"^PASS 2PC {name} interrupted {stop} role=1 cash=130(?:\.0+)? sent_W_bytes=0$", first)
    require("Receipt " not in first, f"Unexpected payment to interrupted worker in {name}")
    total = lost = peak = 0
    for side, text in ((0, host), (1, first), (1, second)):
        matches = room_matrix.METRIC.findall(text)
        require(len(matches) == 1, f"Missing or repeated network counters for {name} worker {side}")
        role, target, average, high, frames, reports, dropped = map(float, matches[0])
        require(role == side and target * 2 == profile[0] and high >= average > 0 and frames > 1
                and reports > dropped >= 0, f"Wrong time or loss profile for {name} worker {side}")
        total += int(reports)
        lost += int(dropped)
        peak = max(peak, int(high))
    require(0 < lost < total, f"Missing loss exercise in {name}")
    positions = []
    for side, text in enumerate((host, second)):
        check_rounds.one(rf"^PASS 2PC {name} reconnected role={side} cash={balance}(?:\.0+)? sent_W_bytes=\d+$", text)
        require(len(re.findall(r"^Receipt ", text, re.M)) == 1, f"Expected one receipt in {name} worker {side}")
        if job == 64:
            check_rounds.one(rf"^Receipt harbour side {side} steps \d+ max lead [\d.]+ rejoined true coins {balance}(?:\.0+)?$", text)
            marks = re.findall(rf"^Harbour fixed (\d+) client {side} slot (\d+) at \(([^)]+)\)$", text, re.M)
            require(sorted(int(s) for _, s, _ in marks) == list(range(count)), f"Repeated slot in {name}")
        else:
            check_rounds.one(rf"^Checkpoint gate again {job} role {side} .* hands \[-1, -1\]$", text)
            clicks, both = check_rounds.one(
                rf"^Receipt co-op {job} side {side} legs {count} clicks (\d+) joint (\d+) .*"
                rf" earned {earned}(?:\.0+)? balance {balance}(?:\.0+)?$", text)
            require(int(clicks) >= 2 and int(both) >= 500, f"Missing player inputs in {name}")
            if job == 54:
                stops = re.findall(rf"^Delivered \d+ client {side} ticks \d+ target .* done (\d+)$", text, re.M)
                require(list(map(int, stops)) == list(range(1, 13)), f"Pre-chill cake reading on {side}")
            marks = re.findall(rf"^Delivered (\d+) client {side} ticks (\d+) target \(([^)]+)\) done \d+$", text, re.M)
        require(sorted(int(i) for i, _, _ in marks) == list(range(count)), f"Missing or repeated load in {name}")
        points = {int(i): (int(s), tuple(map(float, xyz.split(",")))) for i, s, xyz in marks}
        require(all(len(p) == 3 and all(map(math.isfinite, p)) for _, p in points.values()), f"Bad position in {name}")
        positions.append(points)
    a, b = positions
    if job == 54:
        audit_plates(raw)
    if job == 64:
        require(all(a[i][0] == b[i][0] for i in a), "Island slots differ")
    gap = max(math.dist(a[i][1], b[i][1]) for i in a)
    shown = float(check_rounds.one(rf"^Landing position gap {job} {count} peak metres ([\d.]+)$", raw))
    require(gap <= .075 and shown == round(gap, 4), f"Placement mismatch in {name}")
    return (f"{street} {num:02d}번지", title, who, *profile, "첫 냉장고 공동 운반" if job == 64 else "현장 입구",
            count, earned, balance, total, lost, peak, round(gap, 5), "통과", base, tiers[earned], duration)


def report(folder, out=None, stress=False):
    jobs = {r[0]-1: r for r in fieldbook.catalogue() if r[0]-1 in walk_shifts.ALL}
    data = (folder / "results.jsonl").read_text(encoding="utf-8")
    rooms = [json.loads(line) for line in data.splitlines()]
    require(len(rooms) == len(jobs) == 15 and len({r["loopback_port"] for r in rooms}) == 1, "Incomplete room run")
    rows = []
    for job, row in zip(walk_shifts.ALL, rooms):
        name = f"chapterjob{job}" if job != 64 else "chapter20shift"
        rows.append(audit(row, folder / f"delayed_{name}.log", jobs[job], stress))
    require(sum(r[7] for r in rows) == 210, "Missing deliveries")
    if out:
        out.parent.mkdir(parents=True, exist_ok=True)
        with out.open("w", encoding="utf-8-sig", newline="") as fh:
            writer = csv.writer(fh, lineterminator="\n")
            writer.writerow(["의뢰지", "의뢰", "주민", "목표 왕복(ms)", "편도 흔들림(±ms)", "목표 위치 유실(%)",
                             "손님 종료 시점", "양쪽 인도 수", "의뢰 수입", "정전 보상 포함 잔액", "위치 보고 수",
                             "유실 수", "최장 대기(ms)", "최대 배치 차이(m)", "정산 대조", "기본 보수",
                             "완료 보너스(%)", "프로그램 시작부터 종료까지(초)"])
            writer.writerows(rows)
    print("PASS 15 rejoined pairs, 210 distinct placements, coins / reports / dropped / peak ms / max gap m",
          *(sum(r[i] for r in rows) for i in (8, 10, 11)), *(max(r[i] for r in rows) for i in (12, 13)))


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("folder", type=Path)
    cli.add_argument("--stress", action="store_true", help="expect the extra 1000 ms stress profile in all rooms")
    cli.add_argument("--csv", type=Path)
    args = cli.parse_args()
    report(args.folder, args.csv, args.stress)
