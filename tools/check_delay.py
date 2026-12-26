"""Run the three moving routes under delayed, lossy input. Each case owns a Godot process."""
import argparse
import concurrent.futures
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
PROFILES = {
    "original": [],
    "reverse": [],
    "retry": ["--intent", "--repeat-intent"],
    "careful": ["--intent", "--careful"],
    "both": ["--intent", "--both-doors"],
}


def probe(engine, profile, route, lag, loss=0):
    flags = [] if route == "base" else ["--" + route]
    guest = (route == "base") != (profile == "reverse")
    if guest:
        flags.append("--guest-driver")
    case = f"{profile}-{route}-{lag}"
    if loss:
        case += f"-loss{loss}"
        flags.append(f"--loss={loss}")
    log = ROOT / ".tests" / ("delay-" + case + ".log")
    command = [str(engine), "--headless", "--path", str(ROOT), "--log-file", str(log),
               "--fixed-fps", "60", "--quit-after", "6500", "--script", "res://tests/latency.gd",
               "--", *flags, f"--frames={lag}", *PROFILES[profile]]
    try:
        result = subprocess.run(command, cwd=ROOT, capture_output=True, timeout=190)
        output = log.read_text(encoding="utf-8", errors="replace")
        ok = not result.returncode and "PASS delayed two-player delivery, driver "+str(1+guest) in output
        ok = ok and not re.search(r"ERROR:|^FAIL|^WARNING:", output, re.M)
        print(case, "PASS" if ok else "FAIL", output.strip().splitlines()[-1], flush=True)
        return ok
    except (OSError, IndexError, subprocess.TimeoutExpired) as error:
        print(case, "FAIL", error, flush=True)
        return False


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("godot", type=Path)
    parser.add_argument("--profiles", nargs="+", choices=PROFILES, default=list(PROFILES))
    parser.add_argument("--frames", type=int, nargs="+", choices=range(1,31), default=[15,18,21])
    parser.add_argument("--loss", type=int, choices=range(1,11), help="percent of each state/input channel, plus the existing gap")
    parser.add_argument("--workers", type=int, default=3)
    args = parser.parse_args()
    (ROOT / ".tests").mkdir(exist_ok=True)
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
        jobs = [pool.submit(probe, args.godot.resolve(), mode, route, lag, args.loss)
                for mode in dict.fromkeys(args.profiles) for lag in dict.fromkeys(args.frames)
                for route in ("base","hill","ivy")]
        passed = sum(job.result() for job in jobs)
    print(f"Passed {passed}/{len(jobs)}")
    return int(passed != len(jobs))


if __name__ == "__main__":
    sys.exit(main())
