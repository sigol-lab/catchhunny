"""Exercise every paid contract under eight disruptions, stopping before payout."""
import argparse
import re
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROFILES = "retry handoff carry abandon jump stale disconnect mixed".split()


def run(engine, profile, inspect_art=False):
    log = ROOT / ".tests" / ("interrupt-" + profile + ".log")
    cmd = [str(engine), "--headless", "--path", str(ROOT), "--log-file", str(log),
           "--fixed-fps", "60", "--quit-after", "16000", "--script", "res://tests/paid_variants.gd",
           "--", "--profile=" + profile]
    if inspect_art:
        cmd.append("--inspect-art")
    try:
        result = subprocess.run(cmd, capture_output=True, cwd=ROOT, timeout=720 if inspect_art else 390)
    except subprocess.TimeoutExpired:
        print(profile, "TIMEOUT", flush=True)
        return False
    data = log.read_text(encoding="utf8", errors="replace") if log.exists() else ""
    summary = re.search(r"^PASS " + profile + r" 61 contracts, [1-9]\d* commands, "
                        r"427 replica checks, 58 resumes, 3 short restarts$", data, re.M)
    ok = result.returncode == 0 and bool(summary) and not re.search(r"^FAIL|ERROR:|WARNING:", data, re.M)
    print(summary[0] if ok else f"FAIL {profile}\n{data[:800]}", flush=True)
    return ok


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("godot", type=Path)
    cli.add_argument("--profiles", nargs="+", choices=PROFILES, default=PROFILES)
    cli.add_argument("--workers", type=int, default=2)
    cli.add_argument("--inspect-art", action="store_true", help="Load normal scene assets on both sides")
    args = cli.parse_args()
    if args.workers < 1 or not args.godot.is_file():
        cli.error("Supply the Godot console executable and a positive worker count")
    names = list(dict.fromkeys(args.profiles))
    (ROOT / ".tests").mkdir(exist_ok=True)
    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        results = list(pool.map(lambda mode: run(args.godot.resolve(), mode, args.inspect_art), names))
    print(f"Passed {sum(results)}/{len(names)} profiles across 61 contracts")
    return int(not all(results))


if __name__ == "__main__":
    raise SystemExit(main())
