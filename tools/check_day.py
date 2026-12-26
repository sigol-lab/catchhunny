"""Check real-time room stability using an isolated save and two headless Godot clients."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]


def main(exe, project, quick=False, internet=False, rehearse=False, marathon=False, braking=False, inspect_art=False):
    run = "trial" if quick else "rehearse" if rehearse else "marathon" if marathon else "wall"
    duration = dict(trial=7, rehearse=66, marathon=10802, wall=2402)[run]
    if braking:
        run = "braking_" + run
    logs = ROOT / ".tests"
    logs.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="ch-check-day-") as temp:
        folder = Path(temp)
        invite = folder / "invite"
        env = dict(os.environ, CH_TEST_INVITE=str(invite))
        children = {}
        try:
            for role in ["host", "guest"]:
                log = logs / f"{run}_day_{role}.log"
                args = [str(exe), "--headless", "--max-fps", "60",
                        "--path", str(project), "--log-file", str(log), "--script",
                        str(ROOT / "tests" / "wall_day.gd"),
                        "--", "--smoke", "--scenario=village", "--" + role]
                if inspect_art:
                    args.append("--inspect-art")
                if quick:
                    args.append("--quick")
                if rehearse or marathon:
                    args.append("--rehearse" if rehearse else "--marathon")
                if braking:
                    args.append("--braking")
                if internet:
                    args.append("--internet")
                p = subprocess.Popen(args, cwd=project, env=env,
                                     creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
                                     stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT)
                children[role] = (p, log)
                if role == "host":
                    deadline = time.monotonic() + 38
                    while not invite.exists() or invite.stat().st_size < 29:
                        if p.poll() is not None or time.monotonic() > deadline:
                            raise RuntimeError(f"Host failed to start, see {log}")
                        time.sleep(0.1)
            deadline = time.monotonic() + duration + 65
            while any(p.poll() is None for p, _ in children.values()):
                if time.monotonic() > deadline:
                    raise RuntimeError("Room test timed out")
                if any(p.poll() not in (None, 0) for p, _ in children.values()):
                    raise RuntimeError("Unexpected exit, see room logs")
                time.sleep(1 if marathon else 0.25)
            for role, (p, log) in children.items():
                text = log.read_text(encoding="utf-8")
                if (p.returncode != 0 or "PASS realtime room" not in text
                        or "ERROR:" in text or "WARNING:" in text or "FAIL" in text):
                    raise RuntimeError(role + " failed, see " + str(log))
            [file] = folder.glob("test_*.json")
            data = json.loads(file.read_text(encoding="utf-8"))
            if not duration-1 <= data["village_seconds"] <= duration+6 or data["rows"]:
                raise RuntimeError("Incorrect host calendar or ledger")
            print("PASS saved", data["village_seconds"], "seconds with an untouched ledger")
        finally:
            for role, (p, log) in children.items():
                if p.poll() is None:
                    p.terminate()
                    p.wait(timeout=8)
                if log.exists():
                    print(role, *log.read_text(encoding="utf-8", errors="replace").splitlines()[-16:],
                          sep="\n")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("godot", type=Path)
    cli.add_argument("--project", default=ROOT, type=Path)
    mode = cli.add_mutually_exclusive_group()
    mode.add_argument("--marathon", action="store_true", help="three hours and 1000 two-player boarding cycles")
    mode.add_argument("--rehearse", action="store_true", help="one minute and 15 two-player boarding cycles")
    mode.add_argument("--quick", action="store_true", help="only check startup and first save")
    cli.add_argument("--internet", action="store_true", help="use automatic room connection")
    cli.add_argument("--braking", action="store_true", help="repeat a guest drive, brake, handoff and exit for one day")
    cli.add_argument("--inspect-art", action="store_true", help="Load the full village in both headless clients")
    opt = cli.parse_args()
    if opt.braking and (opt.quick or opt.marathon):
        cli.error("--braking supports --rehearse or a full 40-minute day")
    main(opt.godot.resolve(), opt.project.resolve(), opt.quick, opt.internet, opt.rehearse, opt.marathon, opt.braking, opt.inspect_art)
