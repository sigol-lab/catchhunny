"""Finish two independently resumed trades on the exact same physics step.

Generate the two saves through a full playthrough to avoid relying on a codec
fixture. With --prepare, keep those files under .tests and resume with --use.
"""
from argparse import ArgumentParser
from pathlib import Path
import re
import subprocess
import tempfile

from walk_shifts import BASE, validate


def godot(engine, root, script, tag, *args):
    logfile = root / (tag + ".log")
    cmd = [str(engine), "--headless", "--path", str(BASE), "--fixed-fps", "60",
           "--log-file", str(logfile), "--quit-after", "110000", "--script",
           f"res://tests/{script}.gd", "--", "--tour", "--inspect-art",
           "--prepare-last=" + root.name[5:], *args]
    result = subprocess.run(cmd, cwd=BASE, capture_output=True, timeout=820)
    output = (result.stdout + result.stderr).decode("utf-8", errors="replace")
    text = logfile.read_text(encoding="utf-8", errors="replace") if logfile.exists() else ""
    if result.returncode or re.search(r"ERROR:|^FAIL|^WARNING:", output + "\n" + text, re.M) or not re.search(r"^PASS ", text, re.M):
        raise RuntimeError(f"{logfile}\n{output[-1700:]}")
    return text


def generate(engine, root):
    for n, name, marks in [(60, "through_outdoors", 15), (64, "pier_shift", 17)]:
        text = godot(engine, root, name, f"load{n}", f"--job{n}")
        count, ticks, _ = validate(n, text, continuous=True)
        if (text.count(f"Prepared last {n} {marks}/18") != 1
                or not (root / f"{n}.json").is_file() or count != 15):
            raise ValueError(f"Incomplete actual playthrough of {n}")
        print(f"PASS {n} unloaded {count} in {ticks} steps, saved before last control", flush=True)


def inspect(engine, root):
    for mode in ("direct", "swapped", "restart", "swapped-restart"):
        text = godot(engine, root, "coincident", mode, "--order=" + mode)
        if not re.search(r"^PASS two receipts in one step " + mode + r" \d+ \d+ total \d+$", text, re.M):
            raise ValueError(f"Missing checked paired settlement in {mode}")
        print(next(t for t in text.splitlines() if t.startswith("PASS two receipts")), flush=True)


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("godot", type=Path)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--prepare", metavar="ID")
    group.add_argument("--use", metavar="ID")
    args = parser.parse_args()
    engine = args.godot.resolve(strict=True)
    folder = BASE / ".tests"
    folder.mkdir(exist_ok=True)
    token = args.prepare or args.use
    if token is None:
        with tempfile.TemporaryDirectory(dir=folder, prefix="last-") as d:
            generate(engine, Path(d))
            inspect(engine, Path(d))
    else:
        if not re.fullmatch("[a-z0-9_]{8,32}", token):
            parser.error("Use 8–32 lowercase letters, underscores or digits")
        root = folder / ("last-" + token)
        if args.prepare:
            root.mkdir()
            generate(engine, root)
        else:
            inspect(engine, root)


if __name__ == "__main__":
    main()
