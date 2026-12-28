"""Compare two unpacked Windows games using the same isolated GPU tour."""
from pathlib import Path
import argparse
import csv
import json
import math
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SIZES = ((1280, 720), (1920, 1080), (2560, 1440))
STOPS = {"square": "광장", "road": "시내 도로", "wheel": "대관람차 위치", "market": "섬 시장 위치"}
GRADES = ("가볍게", "균형", "세밀하게")
HEADERS = ("실행판", "가로", "세로", "설정", "위치", "프레임 수", "중앙값(ms)", "95백분위(ms)",
           "99백분위(ms)", "최장(ms)", "16.667ms 초과", "33.333ms 초과", "그리기 호출 중앙값", "기본 도형 중앙값")


def samples(raw, x, y, previous):
    if (re.search(r"^(?:FAIL|ERROR:|SCRIPT ERROR:|WARNING:|Leaked instance:|Traceback)", raw, re.M)
            or raw.count("PASS unthrottled 3D frame samples") != 1
            or not re.search(rf"^Start us \d+ pixels \({x}, {y}\) msaa \d+ physics 60$", raw, re.M)):
        raise ValueError("Unexpected engine state, dimensions or incomplete tour")
    values = [json.loads(s[9:]) for s in raw.splitlines() if s.startswith("Viewport ")]
    wanted = {(mode, spot) for mode in ([1] if previous else range(3)) for spot in STOPS}
    if len(wanted) != len(values) or {(v["grade"], v["spot"]) for v in values} != wanted:
        raise ValueError("Missing or repeated location/grade")
    for item in values:
        for field in ("n", "grade", "median_us", "p95_us", "p99_us", "max_us",
                      "over16", "over33", "calls", "primitives"):
            if type(item[field]) is not int:
                raise ValueError(f"Invalid reading {field}")
        n = item["n"]
        times = tuple(item[key] for key in ("median_us", "p95_us", "p99_us", "max_us"))
        if (n != 440 or item["calls"] < 50 or item["primitives"] < 10000
                or not 0 <= item["over33"] <= item["over16"] <= n
                or not math.isfinite(item["avg_us"]) or not 0 < item["avg_us"] <= times[-1]
                or min(times) < 1 or times != tuple(sorted(times))):
            raise ValueError("Invalid frame distribution")
        for limit, key in ((16667, "over16"), (33333, "over33")):
            for index, elapsed in zip((n // 2, n * 95 // 100, n * 99 // 100, n - 1), times):
                if (elapsed > limit) != (index >= n - item[key]):
                    raise ValueError(f"Inconsistent {key} count")
    return values


def measure(package, path, previous):
    package = package.resolve()
    if package in path.resolve().parents or not all((package / name).is_file() for name in
                                                     ("Godot.exe", "project.godot", "yard.gd", "Solo.cmd")):
        raise ValueError(f"Supply a separate unpacked game directory: {package}")
    with tempfile.TemporaryDirectory(dir=path, prefix="copy_") as temp:
        base = Path(temp) / "game"
        shutil.copytree(package, base)
        probe = base / "tools" / "view_sample.gd"
        probe.parent.mkdir(exist_ok=True)
        shutil.copyfile(ROOT / "tools" / probe.name, probe)
        startup = subprocess.STARTUPINFO()
        startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
        startup.wShowWindow = subprocess.SW_HIDE
        for x, y in SIZES:
            name = ("before" if previous else "new") + str(x)
            log = path / f"{name}.log"
            cmd = [str(base / "Godot.exe"), "--path", str(base), "--audio-driver", "Dummy",
                   "--fixed-fps", "60", "--disable-vsync", "--resolution", f"{x}x{y}",
                   "--log-file", str(log), "--quit-after", "9400",
                   "--script", "res://tools/view_sample.gd", "--", "--tour", "--inspect-art"]
            if previous:
                cmd.append("--previous")
            process = subprocess.run(cmd, cwd=base, capture_output=True, timeout=420,
                                     startupinfo=startup, creationflags=subprocess.CREATE_NO_WINDOW)
            if process.returncode:
                raise RuntimeError(f"Failed GPU tour. See {log}")
            values = samples(log.read_text(encoding="utf8"), x, y, previous)
            print(name, sum(v["n"] for v in values), "frames, over 16.667 and 33.333 ms",
                  sum(v["over16"] for v in values), sum(v["over33"] for v in values), flush=True)


def report(path, output=None):
    rows = []
    readings = {}
    for x, y in SIZES:
        for previous in (True, False):
            name = ("before" if previous else "new") + str(x)
            values = samples((path / f"{name}.log").read_text(encoding="utf8"), x, y, previous)
            readings[name] = values
            for v in values:
                rows.append(["1.2" if previous else "2.0", x, y,
                             "기본" if previous else GRADES[v["grade"]], STOPS[v["spot"]], v["n"],
                             *(f"{v[key]/1000:.3f}" for key in ("median_us", "p95_us", "p99_us", "max_us")),
                             v["over16"], v["over33"], v["calls"], v["primitives"]])
    if output:
        with output.open("x", encoding="utf-8-sig", newline="") as stream:
            writer = csv.writer(stream, lineterminator="\n")
            writer.writerow(HEADERS)
            writer.writerows(rows)
    print("PASS", len(rows), "location/grade results and", sum(row[5] for row in rows), "measured frames")
    return readings


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("current", type=Path, nargs="?")
    parser.add_argument("previous", type=Path, nargs="?")
    parser.add_argument("--read", type=Path, help="Validate saved logs without running either game")
    parser.add_argument("--csv", type=Path, help="Write a new comparison table")
    args = parser.parse_args()
    if args.csv and args.csv.exists():
        parser.error("Use a fresh CSV filename")
    if args.read:
        if args.current or args.previous:
            parser.error("Use only --read to validate existing logs")
        report(args.read, args.csv)
    else:
        if not args.current or not args.previous:
            parser.error("Supply both current and previous extracted games")
        root = ROOT / ".tests"
        root.mkdir(exist_ok=True)
        dest = Path(tempfile.mkdtemp(dir=root, prefix="frame_report_"))
        print("GPU results", dest, flush=True)
        measure(args.current, dest, False)
        measure(args.previous, dest, True)
        obs = report(dest, args.csv)
        (dest / "readings.json").write_text(json.dumps(obs, indent=2), encoding="utf8")
