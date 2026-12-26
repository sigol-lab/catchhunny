"""Repeat connected playthroughs against a packaged Windows game.

Run from a checkout matching the build. Every invocation gets fresh rooms,
isolated test wallets and its own result directory. Does not use account
credentials. Run one manual pair at a time.
"""
import argparse
import json
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
# Additional round-trip wait in ms, jitter in each direction, transient loss %.
SCENARIOS = {
    "gate": (700, 25, 10),
    "walk": (600, 40, 5),
    "rescue": (500, 25, 5),
    "roll": (600, 35, 10),
    "bed": (500, 50, 5),
    "crest": (600, 40, 1),
    "deck": (700, 30, 10),
    "winch": (700, 35, 5),
    "lift": (1000, 40, 10),
    "unload": (500, 25, 5),
    "machines": (600, 40, 5),
    "parallel": (700, 50, 10),
    "contacts": (700, 30, 1),
    "pool": (500, 25, 10),
    "drive": (500, 25, 5),
    "split": (600, 40, 5),
    "village": (700, 30, 5),
    "move20": (500, 25, 1),
    "ivy": (600, 40, 10),
    "hill": (700, 30, 5),
    "garage": (500, 25, 5),
    "inn": (600, 40, 1),
    "home": (700, 30, 10),
    "rural": (500, 25, 5),
    "move": (600, 40, 5),
    "return": (700, 30, 1),
    "sprayer": (500, 25, 10),
    "platform_guest": (700, 25, 10),
    "platform": (600, 40, 5),
    "roof": (500, 30, 5),
}
REJOIN = {"walk", "split", "parallel", "village", "return", "gate"}
DELIVER = {"split", "drive"}
AUTO = {"gate", "sprayer", "platform", "platform_guest", "roof"}
METRIC = re.compile(r"^Delayed pair role=(\d) target_ms=(\d+) actual_mean_ms=([\d.]+) "
                    r"peak_ms=(\d+) frames=(\d+) reports=(\d+) dropped=(\d+)$", re.M)


def build_command(package, name, delayed, network, inspect_art=False):
    cmd = [sys.executable, "-X", "utf8", "-B", str(ROOT / "tests/two_pcs.py"),
           str(package / "Godot.exe"), "--project", str(package), "--scenario", name]
    if inspect_art:
        cmd.append("--inspect-art")
    if name in DELIVER:
        cmd.append("--deliver")
    if name in REJOIN:
        cmd.append("--rejoin")
    if network == "auto" or (network == "mixed" and (delayed or name in AUTO)):
        cmd.append("--internet")
    if delayed:
        rtt, jitter, loss = SCENARIOS[name]
        cmd += ["--rtt", str(rtt), "--jitter", str(jitter), "--loss", str(loss)]
    return cmd


def run_pair(folder, package, name, delayed, network, inspect_art=False):
    cmd = build_command(package, name, delayed, network, inspect_art)
    mode = "delayed" if delayed else "standard"
    start = time.monotonic()
    child = subprocess.run(cmd, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                           encoding="utf8", errors="replace")
    out = child.stdout
    file = folder / f"{mode}_{name}.log"
    file.write_text(out, encoding="utf8")
    metrics = METRIC.findall(out)
    ok = (child.returncode == 0 and f"PASS 2PC {name} " in out
          and not re.search(r"^(FAIL|SCRIPT ERROR:|ERROR:|WARNING:)", out, re.M))
    if delayed:
        expected = [0, 1, 1] if name in REJOIN else [0, 1]
        ok = ok and [int(row[0]) for row in metrics] == expected
        ok = ok and all(int(row[1]) * 2 == SCENARIOS[name][0] and int(row[5]) > int(row[6]) >= 0
                        and int(row[4]) > 1 for row in metrics)
    elapsed = round(time.monotonic() - start, 2)
    record = dict(scenario=name, mode=mode, automatic="--internet" in cmd, seconds=elapsed,
                  profile=SCENARIOS[name] if delayed else (0, 0, 0), ok=ok, log=file.name)
    with (folder / "results.jsonl").open("a", encoding="utf8") as stream:
        stream.write(json.dumps(record) + "\n")
    print("PASS" if ok else "FAIL", mode, name, elapsed, file.name, flush=True)
    return ok


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("package", type=Path, help="Folder containing Godot.exe and project.godot")
    cli.add_argument("names", nargs="*", help="Default all 30 scenarios")
    cli.add_argument("--mode", choices=("both", "standard", "delayed"), default="both")
    cli.add_argument("--network", choices=("direct", "auto", "mixed"), default="direct",
                     help="mixed runs 5 auto and 25 manual rooms, then every delayed room in auto")
    cli.add_argument("--list", action="store_true", help="Print profiles without starting games")
    cli.add_argument("--inspect-art", action="store_true", help="Load the full village in both headless clients")
    args = cli.parse_args()
    names = list(dict.fromkeys(args.names or SCENARIOS))
    if not set(names).issubset(SCENARIOS):
        cli.error("Unknown scenario. Use --list for choices.")
    if args.list:
        for name in names:
            print(name, *SCENARIOS[name])
        return 0
    package = args.package.resolve()
    if not all((package / item).is_file() for item in ("Godot.exe", "project.godot", "net/room.py")):
        cli.error("Supply the extracted game directory")
    base = ROOT / ".tests"
    base.mkdir(exist_ok=True)
    folder = Path(tempfile.mkdtemp(prefix="rooms_", dir=base))
    print("Room results", folder, flush=True)
    flags = [False, True] if args.mode == "both" else [args.mode == "delayed"]
    checks = [run_pair(folder, package, name, delayed, args.network, args.inspect_art)
              for delayed in flags for name in names]
    print(f"Passed {sum(checks)}/{len(checks)} room scenarios")
    return int(not all(checks))


if __name__ == "__main__":
    raise SystemExit(main())
