"""Run an isolated real Godot pair, exchanging the invite without printing it."""
from pathlib import Path
import argparse
import json
import os
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]


def run(godot, project, internet=False, scenario="move", render=False, rejoin=False, deliver=False, caps=None):
    with tempfile.TemporaryDirectory(prefix="ch-room-") as temp:
        ticket = Path(temp) / "invite"
        procs = []
        logs = []
        def start(role, returning=False):
            log = Path(temp) / ("returning.log" if returning else role + ".log")
            cmd = [str(godot), "--path", str(project), "--log-file", str(log)]
            if caps:
                fps = caps[0 if role == "host" else 1]
                cmd += ["--verbose", "--disable-vsync", "--max-fps", str(fps), "--resolution", "1280x720",
                        "--audio-driver", "Dummy", "--script", str(ROOT / "tests" / "display_pair.gd")]
            elif not render:
                cmd += ["--headless"]
            cmd += ["--", "--smoke", "--" + role, "--scenario=" + scenario]
            if internet:
                cmd.append("--internet")
            if rejoin:
                cmd.append("--rejoin")
            if deliver:
                cmd.append("--deliver")
            if returning:
                cmd.append("--returning")
            procs.append(subprocess.Popen(cmd, cwd=project,
                env=dict(os.environ, CH_TEST_INVITE=str(ticket)),
                creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0)))
            logs.append(log)
        try:
            start("host")
            limit = time.monotonic() + 32
            while not ticket.exists() or ticket.stat().st_size < 29:
                if procs[0].poll() is not None or time.monotonic() > limit:
                    raise RuntimeError("Could not create invitation")
                time.sleep(.08)
            original = ticket.read_bytes()
            issued = ticket.stat().st_mtime_ns
            start("guest")
            limit = time.monotonic() + (270 if scenario == "split" else 195 if deliver else 112)
            while any(p.poll() is None for p in procs):
                if any(p.poll() not in (None, 0) for p in procs):
                    raise RuntimeError("Child failed")
                if time.monotonic() > limit:
                    raise RuntimeError("Playthrough timed out")
                if (rejoin and len(procs) == 2 and procs[1].poll() == 0
                        and ticket.stat().st_mtime_ns != issued and ticket.stat().st_size >= 29):
                    if ticket.read_bytes() != original:
                        raise RuntimeError("Reconnection invitation changed")
                    start("guest", returning=True)
                time.sleep(.2)
            if rejoin and len(procs) != 3:
                raise RuntimeError("The guest never returned")
            if deliver or scenario in ("split", "walk"):
                [save_file] = Path(temp).glob("test_*.json")
                saved = json.loads(save_file.read_text(encoding="utf-8"))
                if ("outbound" in saved or "visit" in saved or saved["cash"] not in (378, 414, 450) or len(saved["rows"]) != 1
                        or saved["rows"][0][3] != saved["cash"] or "빠른 완료" not in saved["rows"][0][2]):
                    raise RuntimeError("Delivery payment or street state mismatch")
                print("PASS 2PC single payment of", saved["cash"], "coins including bonus in shared host save")
            if scenario == "parallel":
                [save_file] = Path(temp).glob("test_*.json")
                saved = json.loads(save_file.read_text(encoding="utf-8"))
                if saved["visit"]["job"] != 3 or saved["side"]["visit"]["job"] != 4:
                    raise RuntimeError("Missing active contract")
                print("PASS 2PC both jobs persisted independently")
            if scenario == "pool":
                [save_file] = Path(temp).glob("test_*.json")
                saved = json.loads(save_file.read_text(encoding="utf-8"))
                entries = {r[2]: (r[1], r[3]) for r in saved["rows"]}
                if not 1800 <= saved.get("village_seconds", -1) < 2400:
                    raise RuntimeError("Night clock missing from host save")
                if (saved.get("garage") != [10 | (1 << 4) | (1 << 13), 4, 13] or saved["cash"] != 900
                        or len(saved["rows"]) != 4 or entries.get("차고 · 사다리차") != (0, -1950)
                        or entries.get("차고 · 굴삭기") != (1, -1400)
                        or saved.get("vehicle_colors") != {"4": 6, "13": 7}):
                    raise RuntimeError("Garage ownership, balance or purchaser mismatch")
            if scenario == "gate":
                if rejoin and "PASS 2PC returned to occupied lift" not in logs[-1].read_text(encoding="utf-8"):
                    raise RuntimeError("Missing loaded guest after rejoining")
                for logfile in (logs[0], logs[-1]):
                    if "PASS 2PC lift through gate, release and single guard" not in logfile.read_text(encoding="utf-8"):
                        raise RuntimeError("No completed handoff for both players")
            if scenario == "unload":
                [save_file] = Path(temp).glob("test_*.json")
                saved = json.loads(save_file.read_text(encoding="utf-8"))
                if (saved["rows"] or saved["cash"] or "outbound" in saved or "visit" in saved
                        or "36" not in saved["shifts"]):
                    raise RuntimeError("Unloading paid early or failed to preserve the closed job")
                print("PASS 2PC second case retained, shift closed once without payment")
            if scenario == "village":
                [save_file] = Path(temp).glob("test_*.json")
                saved = json.loads(save_file.read_text(encoding="utf-8"))
                rows, village = saved["rows"], saved["village"]
                if (village["rev"] != 6 or not village["night"] or len(village["rows"]) != 5
                        or not all(r[1] == 1 for r in rows[:-1])
                        or saved["cash"] != sum(r[3] for r in rows)):
                    raise RuntimeError("Village or wallet diverged")
                if rejoin and (saved["owned"] != [0] or rows[0][2:4] != ["트럭 살구색 도장", -120]):
                    raise RuntimeError("Reconnected guest purchase failed")
                for title in ("사다리", "룰렛", "홀짝"):
                    debits = [r[3] for r in rows if r[2] == title + " 참가"]
                    prizes = [r[3] for r in rows if r[2] == title + " 당첨"]
                    if debits != [-10] or prizes not in ([], [20]):
                        raise RuntimeError("Wrong stake or double payout")
            if scenario == "return":
                [save_file] = Path(temp).glob("test_*.json")
                saved = json.loads(save_file.read_text(encoding="utf-8"))
                if (saved["cash"] != 1915 or saved["plot"]["rev"] != 1 or len(saved["rows"]) != 2
                        or saved["rows"][0][1] != 1 or saved["rows"][0][3] != -185):
                    raise RuntimeError("Return visit changed the receipt")
                for logfile in (logs[0], logs[-1]):
                    if "PASS 2PC Doto twice" not in logfile.read_text(encoding="utf-8"):
                        raise RuntimeError("Missing boxes on return")
                if rejoin and "PASS 2PC guest rejoined indoors" not in logs[-1].read_text(encoding="utf-8"):
                    raise RuntimeError("Missing indoor rejoin")
            if scenario == "home":
                [save_file] = Path(temp).glob("test_*.json")
                saved = json.loads(save_file.read_text(encoding="utf-8"))
                plot = saved["plot"]
                print("Saved home on host", plot["rev"], saved["cash"], plot["wings"], plot["rows"][-1][2:4])
                if (plot["rev"] != 5 or saved["cash"] != 480 or plot["wings"] != 1
                        or plot["rows"][-1][2:4] != [200, -1300] or len(saved["rows"]) != 4
                        or saved["rows"][1][1] != 1 or saved["rows"][1][3] != -1250):
                    raise RuntimeError("Host save does not match the guest's confirmed purchase")
            for log in logs:
                data = log.read_text(encoding="utf-8", errors="replace")
                if caps and ("Rendered pair role=" not in data or "WARNING:" in data):
                    raise RuntimeError("Incomplete rendered check or engine warning in " + str(log))
                if "PASS 2PC" not in data or "ERROR:" in data or "FAIL" in data:
                    raise RuntimeError("Playthrough failed")
            print("PASS 2PC", scenario, "automatic" if internet else "manual")
        finally:
            for p in procs:
                if p.poll() is None:
                    p.terminate()
                    p.wait(timeout=5)
            for path in logs:
                if path.exists():
                    data = path.read_text(encoding="utf-8", errors="replace").splitlines()
                    lines = [s for s in data if s.startswith(("Rendered pair","WARNING:","ERROR:","Leaked instance:", "FAIL", "PASS 2PC"))]
                    if caps:
                        print(path.name, *lines[:24], sep="\n")
                    else:
                        print(path.name, *data[:6], *data[-4:], sep="\n")


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("godot", type=Path)
    p.add_argument("--project", type=Path, default=ROOT)
    p.add_argument("--internet", action="store_true")
    p.add_argument("--scenario", default="move")
    p.add_argument("--deliver", action="store_true", help="finish the sofa contract after a drive and check the shared ledger")
    p.add_argument("--render", action="store_true")
    p.add_argument("--caps", metavar=("HOST","GUEST"), type=int, nargs=2, help="render and time both clients with independent frame caps")
    p.add_argument("--rejoin", action="store_true", help="restart a village or active work-site guest on the same invitation")
    a = p.parse_args()
    if a.rejoin and a.scenario not in ("village", "drive", "split", "parallel", "walk", "gate", "return"):
        p.error("--rejoin needs --scenario village, drive, split, parallel, walk, gate or return")
    if a.deliver and a.scenario not in ("drive", "split"):
        p.error("--deliver needs --scenario drive")
    if a.caps and any(x < 10 or x > 480 for x in a.caps):
        p.error("frame caps must be between 10 and 480")
    run(a.godot.resolve(), a.project.resolve(), a.internet, a.scenario, a.render, a.rejoin, a.deliver, a.caps)
