"""Run the original 46 paid jobs on foot. For 50 to 64 see walk_shifts.py."""
import argparse
import re
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TRADES = (
    "foot_tow demo foot_delivery assemble foot_window camp foot_salvage "
    "foot_snow ranch garden park boat restore repair"
).split()
SCRIPTS = {
    0: "foot_sofa", 1: "errands", 3: "removal", 4: "wash", 5: "cleanup",
    7: "garage", 8: "garage", 9: "inn", 10: "removal", 11: "removal",
    **{12 + n: TRADES[n // 2] for n in range(2 * len(TRADES))},
    43: "foot_recycle", 44: "foot_depot", 45: "foot_lights",
    46: "foot_civil", 47: "foot_civil", 48: "foot_brigade", 49: "foot_brigade",
}


def run(engine, job, detour, from_town=False, resume=False, round_trip=False, inspect_art=False, full_route=False):
    flags = {8: ["--restore"], 10: ["--ivy"], 11: ["--hill"]}.get(job, [])
    if (12 <= job < 40 or job >= 46) and job % 2:
        flags.append("--alt")
    if detour:
        flags.append("--detour")
    if inspect_art:
        flags.append("--inspect-art")
    prefix = "detour" if detour else "foot"
    if from_town:
        flags.append("--from-town")
        prefix = "town_" + prefix
    if round_trip:
        flags.append("--round-trip")
        prefix = "round_" + prefix
    if full_route:
        flags.append("--full-route")
        prefix = "full_" + prefix
    if resume:
        flags.append("--resume")
        if job in (7, 8, 9):
            flags.append("--overnight")
        prefix = "resume_" + prefix
    log = ROOT / ".tests" / f"{prefix}_{job}.log"
    cmd = [
        engine, "--headless", "--path", str(ROOT), "--log-file", str(log),
        "--fixed-fps", "60", "--quit-after", "350000" if from_town else "305000", "--script",
        f"res://tests/{SCRIPTS[job]}.gd", "--", "--foot", *flags,
    ]
    try:
        result = subprocess.run(cmd, capture_output=True, timeout=950 if from_town else 500, cwd=ROOT)
    except subprocess.TimeoutExpired:
        print(job, "TIMEOUT", flush=True)
        return False
    out = log.read_text(encoding="utf8", errors="replace") if log.exists() else ""
    lines = re.findall(r"^PASS .+$", out, re.M)
    ok = (result.returncode == 0 and bool(lines)
          and not re.search(r"^FAIL|ERROR:|WARNING:", out, re.M))
    if from_town:
        walked = re.findall(r"^WALKED (\d+) ", out, re.M)
        ok = ok and walked == (["1", "2"] if job == 1 else [str(job)])
    if round_trip:
        exits = re.findall(r"^HOMEWARD (\d+) ", out, re.M)
        ok = ok and exits == (["1", "2"] if job == 1 else [str(job)])
    if full_route:
        people = re.findall(r"^GREETED (\d+) (start|return) via ([01]) npc ", out, re.M)
        ok = ok and people == [(str(n), when, str(n % 2 if when == "start" else 1 - n % 2))
                               for n in ([1, 2] if job == 1 else [job]) for when in ("start", "return")]
    if resume:
        ok = ok and bool(re.search(rf"^RESUMED {job} [1-9]\d* ", out, re.M))
    detail = lines[-1] if ok else out[-1200:] or result.stderr[-600:].decode(errors="replace")
    print("1+2" if job == 1 else job, "OK" if ok else "BAD", detail, flush=True)
    return ok


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("engine", type=Path)
    parser.add_argument("jobs", nargs="*", type=int, help="Optional contract IDs")
    parser.add_argument("--workers", type=int, default=3)
    parser.add_argument("--detour", action="store_true", help="Alternate tow, mill and fire routes")
    parser.add_argument("--from-town", action="store_true",
                        help="Accept each offer at its NPC and walk both characters to the gate first")
    parser.add_argument("--resume", action="store_true",
                        help="interrupt each of the 43 long jobs, reload the wallet and finish on foot")
    parser.add_argument("--round-trip", action="store_true",
                        help="Also walk out, close, reread payment and retake the same offer")
    parser.add_argument("--inspect-art", action="store_true", help="Load the full village model set in headless runs")
    parser.add_argument("--full-route", action="store_true",
                        help="walk to the resident from spawn, then let the partner walk back to rebook")
    args = parser.parse_args()
    args.round_trip |= args.full_route
    if args.round_trip:
        args.from_town = True
    if args.workers < 1 or not args.engine.is_file():
        parser.error("Supply a Godot console executable and a positive worker count.")
    # The wash and sorting tutorial share one continuous save and ledger.
    jobs = list(dict.fromkeys(1 if i == 2 else i for i in args.jobs)) or ([12, 13, 44, 48, 49] if args.detour else list(SCRIPTS))
    if args.resume:
        if args.from_town or args.detour or (args.jobs and any(i < 3 for i in args.jobs)):
            parser.error("--resume starts at the site and requires long contracts")
        jobs = [i for i in jobs if i >= 3]
    if args.detour and not set(jobs).issubset({12, 13, 44, 48, 49}):
        parser.error("No detour for that job")
    if not set(jobs).issubset(SCRIPTS):
        parser.error("Unknown or unpaid contract ID")
    (ROOT / ".tests").mkdir(exist_ok=True)
    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        results = list(pool.map(lambda job: run(args.engine.resolve(), job, args.detour, args.from_town, args.resume,
                                               args.round_trip, args.inspect_art, args.full_route), jobs))
    passed = sum(2 if i == 1 else 1 for i, ok in zip(jobs, results) if ok)
    print(f"Passed {passed}/{len(jobs) + int(1 in jobs)} contracts")
    return int(not all(results))


if __name__ == "__main__":
    raise SystemExit(main())
