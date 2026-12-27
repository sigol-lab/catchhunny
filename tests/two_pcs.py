"""Run an isolated real Godot pair, exchanging the invite without printing it."""
from contextlib import contextmanager
from pathlib import Path
import argparse
import json
import os
import shutil
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]


@contextmanager
def private_room():
    # Windows can keep the helper's loaded DLL open after Godot exits.
    # Retry only cleanup of the directory we allocated, never the test.
    storage = tempfile.TemporaryDirectory(prefix="ch-room-")
    folder = Path(storage.name)
    parent = Path(tempfile.gettempdir()).resolve()
    try:
        yield storage.name
    finally:
        deadline = time.monotonic() + 12
        while True:
            if folder.resolve().parent != parent or not folder.name.startswith("ch-room-"):
                raise RuntimeError("Unexpected test directory")
            try:
                storage.cleanup()
                break
            except OSError as exc:
                if getattr(exc, "winerror", None) not in (5, 32, 145, 267) or time.monotonic() >= deadline:
                    raise
                time.sleep(.2)


def run(godot, project, internet=False, scenario="move", render=False, rejoin=False, deliver=False, caps=None, rtt=0, jitter=0, loss=0, complete=False, inspect_art=False, wardrobe=False):
    # The walk is a complete sofa delivery too. Its normal 23 s
    # per-phase watchdog stays active. Allow the same startup, restart
    # and crossing budget as the truck delivery before killing the room.
    deliver = deliver or scenario == "walk"
    with private_room() as temp:
        ticket = Path(temp) / "invite"
        if complete:
            # Stage a private copy of the extracted build, adding only missing
            # test drivers. Leave all original runtime files byte-for-byte.
            if project != ROOT:
                work = Path(temp) / "scene"
                if not (project / "runtime" / "pythonw.exe").is_file():
                    raise RuntimeError("Need a packaged game directory")
                shutil.copytree(project, work)
                for src in (ROOT / "tests").glob("*.gd"):
                    dest = work / "tests" / src.name
                    if not dest.exists():
                        dest.parent.mkdir(exist_ok=True)
                        shutil.copyfile(src, dest)
                godot, project = work / godot.name, work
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
                if complete:
                    cmd += ["--script", "res://tests/full_move.gd"]
                if scenario.startswith("chapter"):
                    cmd += ["--script", str(ROOT / "tests" / "road_pair.gd")]
                elif rtt or wardrobe:
                    cmd += ["--script", str(ROOT / "tests" / "delay_pair.gd")]
            cmd += ["--", "--smoke", "--" + role, "--scenario=" + scenario]
            if scenario.startswith("chapter"):
                # The same ordinary street startup as the home-return check.
                cmd += ["--scenario=return"]
            if inspect_art:
                cmd.append("--inspect-art")
            if wardrobe:
                cmd.append("--wardrobe")
            if rtt:
                cmd += [f"--rtt={rtt}", f"--jitter={jitter}", f"--loss={loss}"]
            if complete:
                cmd.append("--full-move")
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
            # The split pilot checks payment within 252 s. Its separate
            # return walk can use up to 33 s. Leave the same 18 s for boot.
            limit = time.monotonic() + (2750 if complete else 303 if scenario == "split" else 195 if deliver else 112)
            progress = [0, 0, 0]
            show_at = time.monotonic()
            while any(p.poll() is None for p in procs):
                if scenario.startswith("chapter"):
                    for check_log in logs:
                        if check_log.exists() and "ERROR:" in check_log.read_text(encoding="utf-8", errors="replace"):
                            raise RuntimeError("Engine reported an error in " + check_log.name)
                if complete and time.monotonic() >= show_at:
                    show_at = time.monotonic() + 9
                    for i, log in enumerate(logs):
                        if log.exists():
                            recent = log.read_text(encoding="utf8", errors="replace").splitlines()
                            for line in recent[progress[i]:]:
                                if line.startswith(("Checkpoint ", "Set stool ", "Settling ", "Settled ", "Removal", "Loaded ", "Inventory ", "Delivered ", "Receipt ", "FAIL")):
                                    print(line, flush=True)
                            progress[i] = len(recent)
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
            if complete:
                for log in logs:
                    if "FAIL" in log.read_text(encoding="utf-8", errors="replace"):
                        raise RuntimeError("Removal input replay failed in " + log.name)
                [file] = Path(temp).glob("test_*.json")
                state = json.loads(file.read_text(encoding="utf-8"))
                if (len(state["rows"]) != 1 or state["rows"][0][3] != state["cash"]
                        or state.get("shifts") or state["cash"] <= 0):
                    raise RuntimeError("Bad completed removal in the ledger")
                if rejoin:
                    inventories = []
                    for label, log in zip(("host", "guest", "return"), logs):
                        prefix = "Checkpoint " + label + " "
                        text = log.read_text(encoding="utf-8", errors="replace")
                        [bays] = [s[len(prefix):] for s in text.splitlines() if s.startswith(prefix)]
                        if "WARNING:" in text or len(json.loads(bays)) != 20:
                            raise RuntimeError("Invalid checkpoint in " + log.name)
                        inventories.append(bays)
                    if len(set(inventories)) != 1:
                        raise RuntimeError("Different loads on reconnect")
                    print("PASS guest restart with matching cargo in all three logs")
                for log in (logs[0], logs[-1]):
                    text = log.read_text(encoding="utf-8", errors="replace")
                    if (f'entries=1 cash={state["cash"]} ' not in text
                            or "PASS 2PC 20 deliveries" not in text or "WARNING:" in text):
                        raise RuntimeError("Client receipt mismatch")
                print("PASS two clients and disk agree", state["cash"])
            if scenario == "walk":
                for log in (logs[0], logs[-1]):
                    data = log.read_text(encoding="utf-8", errors="replace")
                    if "PASS 2PC walked, carried without truck, paid once and exited town site" not in data:
                        raise RuntimeError("Missing street exit in " + log.name)
            if deliver or scenario == "split":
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
            if scenario.startswith("chapter"):
                [save_file] = Path(temp).glob("test_*.json")
                saved = json.loads(save_file.read_text(encoding="utf-8"))
                amounts = [row[3] for row in saved["rows"]]
                if (saved["life"]["aids"][4] != 1 or amounts.count(130) < 1
                        or saved["cash"] != sum(amounts)):
                    raise RuntimeError("Shared receipt diverged")
                for logfile in (logs[0], logs[-1]):
                    if "PASS 2PC " + scenario not in logfile.read_text(encoding="utf-8"):
                        raise RuntimeError("Missing road test result")
                print("PASS shared balance, signed receipts", len(amounts))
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
                if wardrobe and ("Wardrobe both looks received" not in data
                                 or "WARNING:" in data
                                 or (rejoin and log != logs[1] and "resumed=true" not in data)):
                    raise RuntimeError("Missing outfit acknowledgement in " + log.name)
                if rtt and ("Delayed pair role=" not in data or "WARNING:" in data):
                    raise RuntimeError("Incomplete delayed room or engine warning in " + str(log))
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
                    lines = [s for s in data if s.startswith(("Wardrobe both looks received","Rendered pair","Delayed pair","Walk clock","Split clock","Retry bridge approach","WARNING:","SCRIPT ERROR:","ERROR:","Leaked instance:", "FAIL", "PASS 2PC"))]
                    if scenario in ("drive", "split") and any(child.returncode for child in procs):
                        phases = [s for s in data if s.startswith(("split  side ", "delivery "))]
                        if phases:
                            print(path.name, *phases[-4:], sep="\n")
                    if complete:
                        print(path.name, *data[-14:], sep="\n")
                    elif caps or rtt:
                        print(path.name, *lines[:24], sep="\n")
                    else:
                        print(path.name, *data[:6], *data[-4:], sep="\n")


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("godot", type=Path)
    p.add_argument("--project", type=Path, default=ROOT)
    p.add_argument("--internet", action="store_true")
    p.add_argument("--scenario", default="move")
    p.add_argument("--complete", action="store_true", help="run all seven truck journeys in a 20-item removal")
    p.add_argument("--deliver", action="store_true", help="finish the sofa contract after a drive and check the shared ledger")
    p.add_argument("--render", action="store_true")
    p.add_argument("--caps", metavar=("HOST","GUEST"), type=int, nargs=2, help="render and time both clients with independent frame caps")
    p.add_argument("--rejoin", action="store_true", help="restart a village or active work-site guest on the same invitation")
    p.add_argument("--rtt", type=int, default=0, help="add 2 to 1000 ms round-trip delivery delay in two headless clients")
    p.add_argument("--jitter", type=int, default=0, help="vary each one-way wait by up to this many ms")
    p.add_argument("--loss", type=int, default=0, help="discard this percent of transient reports, never reliable actions")
    p.add_argument("--inspect-art", action="store_true", help="Load full village packs in headless mode")
    p.add_argument("--wardrobe", action="store_true", help="wear two distinct looks before playing and on reconnect")
    a = p.parse_args()
    if a.wardrobe and (a.caps or a.render or a.complete):
        p.error("--wardrobe requires a headless pair and a normal-length scenario")
    if (a.rtt or a.jitter or a.loss) and (a.render or a.caps or not 2 <= a.rtt <= 1000
            or a.rtt % 2 or not 0 <= a.jitter <= a.rtt // 2 or not 0 <= a.loss <= 20):
        p.error("delayed headless pair needs even --rtt 2..1000, --jitter 0..rtt/2 and --loss 0..20")
    if a.complete and (a.scenario not in ("move20", "ivy", "hill") or a.rtt or a.deliver
                       or a.render or a.caps):
        p.error("--complete needs a headless move20, ivy or hill without render, delay or delivery options")
    if a.scenario.startswith("chapter") and (not a.rejoin or a.complete or not a.rtt or a.wardrobe):
        p.error("chapter checks expect --rejoin and --rtt")
    if a.rejoin and not a.complete and not a.scenario.startswith("chapter") and a.scenario not in ("village", "drive", "split", "parallel", "walk", "gate", "return"):
        p.error("--rejoin needs --scenario village, drive, split, parallel, walk, gate or return")
    if a.deliver and a.scenario not in ("drive", "split", "walk"):
        p.error("--deliver needs --scenario drive, walk or split")
    if a.caps and any(x < 10 or x > 480 for x in a.caps):
        p.error("frame caps must be between 10 and 480")
    run(a.godot.resolve(), a.project.resolve(), a.internet, a.scenario, a.render, a.rejoin, a.deliver, a.caps, a.rtt, a.jitter, a.loss, a.complete, a.inspect_art, a.wardrobe)
