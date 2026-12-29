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
# Chapter scripts always include a disconnect followed by a new process.
# They use the delayed protocol even when invoked by name. Keep the normal
# 30 room set unchanged for compatibility with older build exercises.
BASE_ROOMS = tuple(SCENARIOS)
CHAPTERS = {
    "chapter13": (600, 50, 10),
    "chapter14": (700, 60, 10),
    "chapter15": (600, 50, 10),
    "chapter16": (500, 50, 10),
    "chapter17": (700, 60, 10),
    "chapter18": (700, 60, 10),
    "chapter19": (500, 50, 10),
    "chapter20": (700, 60, 10),
    "chapter20boat": (500, 95, 20),
    "chapter20shift": (700, 60, 10),
}
TWO_WORKERS = {f"chapterjob{n}": ((500, 45, 10) if n%2==0 else (700, 60, 10))
               for n in range(50, 64)}
STRESS = (1000, 115, 20)
STAR_PROFILES = ((500, 58, 12), (700, 80, 12), (1000, 115, 12))
STARLIGHT = {f"chapter{key}": STAR_PROFILES[1]
             for key in (*range(41, 51), "50line", "50move", "50sale", "50window")}
EXPANSIONS = {**CHAPTERS, **TWO_WORKERS, **STARLIGHT}
SCENARIOS.update(EXPANSIONS)
REJOIN.update(EXPANSIONS)
DELIVER = {"split", "drive"}
AUTO = {"gate", "sprayer", "platform", "platform_guest", "roof"}
METRIC = re.compile(r"^Delayed pair role=(\d) target_ms=(\d+) actual_mean_ms=([\d.]+) "
                    r"peak_ms=(\d+) frames=(\d+) reports=(\d+) dropped=(\d+)$", re.M)


def build_command(package, name, delayed, network, inspect_art=False, profile=None):
    cmd = [sys.executable, "-u", "-X", "utf8", "-B", str(ROOT / "tests/two_pcs.py"),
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
        rtt, jitter, loss = profile or SCENARIOS[name]
        cmd += ["--rtt", str(rtt), "--jitter", str(jitter), "--loss", str(loss)]
    return cmd


def run_pair(folder, package, name, delayed, network, inspect_art=False, loopback_port=0, profile=None):
    cmd = build_command(package, name, delayed, network, inspect_art, profile)
    measured = (profile or SCENARIOS[name]) if delayed else (0, 0, 0)
    if loopback_port:
        cmd += ["--loopback-port", str(loopback_port)]
    mode = "delayed" if delayed else "standard"
    start = time.monotonic()
    # A single complete contract can run for many minutes. Keep its log
    # visible while both players are working, including timeout diagnostics.
    suffix = f"_{measured[0]}" if profile else ""
    file = folder / f"{mode}_{name}{suffix}.log"
    with file.open("wb") as stream:
        child = subprocess.run(cmd, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT)
    out = file.read_text(encoding="utf8", errors="replace")
    metrics = METRIC.findall(out)
    ok = (child.returncode == 0 and f"PASS 2PC {name} " in out
          and not re.search(r"^(FAIL|SCRIPT ERROR:|ERROR:|WARNING:)", out, re.M))
    if delayed:
        expected = [0, 1, 1] if name in REJOIN else [0, 1]
        ok = ok and [int(row[0]) for row in metrics] == expected
        ok = ok and all(int(row[1]) * 2 == measured[0] and int(row[5]) > int(row[6]) >= 0
                        and int(row[4]) > 1 for row in metrics)
    if name in STARLIGHT:
        receipts = re.findall(rf"^PASS 2PC {name} reconnected role=([01]) cash=(\d+)(?:\.0+)? ", out, re.M)
        ok = (ok and [s for s, _ in receipts] == ["0", "1"]
              and receipts[0][1] == receipts[1][1] and sum(int(m[6]) for m in metrics)>0)
    elapsed = round(time.monotonic() - start, 2)
    record = dict(scenario=name, mode=mode, loopback_port=loopback_port, automatic="--internet" in cmd, seconds=elapsed,
                  profile=measured, ok=ok, log=file.name)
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
    cli.add_argument("--stress", action="store_true",
                     help="extra delayed run with RTT 1 s, each way +/-115 ms and 20 percent transient loss")
    cli.add_argument("--contracts", action="store_true",
                     help="Real two-process shifts from job 50 to 64. Allows several hours.")
    cli.add_argument("--starlight", action="store_true",
                     help="Run 4.1–5.0 with rejoin at 500, 700 and 1000 ms. Optional chapter names select a subset.")
    cli.add_argument("--chapters", action="store_true",
                     help="Run the 1.3–2.0 tests including the crossing and a complete island shift")
    cli.add_argument("--loopback-port", type=int, default=0, choices=range(27610, 27640), metavar="PORT",
                     help="Isolate an additional suite of chapters in a private loopback copy")
    args = cli.parse_intermixed_args()
    if args.starlight:
        if args.contracts or args.chapters or args.stress or args.mode == "standard" or args.network != "direct":
            cli.error("--starlight uses its own delayed profiles in direct local rooms")
        if not set(args.names).issubset(STARLIGHT):
            cli.error("Choose a 4.1–5.0 scenario or list them with --starlight --list")
        args.names = args.names or list(STARLIGHT)
        args.loopback_port = args.loopback_port or 27610
        args.mode = "delayed"
    if args.contracts:
        if args.names or args.chapters or args.network=="auto":
            cli.error("--contracts runs the 15 local delayed jobs, without other suites")
        args.names = [*TWO_WORKERS, "chapter20shift"]
        args.network = "direct"
    if args.chapters and args.names:
        cli.error("Use --chapters for all expansion tests or specify individual names")
    names = list(dict.fromkeys(args.names or (CHAPTERS if args.chapters else BASE_ROOMS)))
    if args.loopback_port and (args.network != "direct" or not set(names).issubset(EXPANSIONS)):
        cli.error("Isolated loopback copies are for direct chapter/contract checks only")
    if args.mode == "standard" and any(name in EXPANSIONS for name in names):
        cli.error("Expansion checks require the delayed room protocol")
    if not set(names).issubset(SCENARIOS):
        cli.error("Unknown scenario. Use --list for choices.")
    if args.stress:
        if args.mode == "standard" or args.network != "direct":
            cli.error("--stress requires --network direct and a delayed room")
        args.mode = "delayed"
        SCENARIOS.update({name: STRESS for name in names})
    if args.list:
        for name in names:
            for profile in (STAR_PROFILES if args.starlight else (SCENARIOS[name],)):
                print(name, *profile)
        return 0
    package = args.package.resolve()
    if not all((package / item).is_file() for item in ("Godot.exe", "project.godot", "net/room.py")):
        cli.error("Supply the extracted game directory")
    base = ROOT / ".tests"
    base.mkdir(exist_ok=True)
    folder = Path(tempfile.mkdtemp(prefix="rooms_", dir=base))
    print("Room results", folder, flush=True)
    flags = [False, True] if args.mode == "both" else [args.mode == "delayed"]
    checks = [run_pair(folder, package, name, delayed, args.network, args.inspect_art, args.loopback_port, profile)
              for delayed in flags for name in names if delayed or name not in EXPANSIONS
              for profile in (STAR_PROFILES if args.starlight else (None,))]
    print(f"Passed {sum(checks)}/{len(checks)} room scenarios")
    return int(not all(checks))


if __name__ == "__main__":
    raise SystemExit(main())
