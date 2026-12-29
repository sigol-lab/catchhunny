"""Run an isolated real Godot pair, exchanging the invite without printing it."""
from contextlib import contextmanager
from pathlib import Path
import argparse
import json
import math
import os
import re
import shutil
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]


def compare_landings(job, count, landings, plated=False, drawn=False):
    for who, points in enumerate(landings):
        if (set(points) != set(range(count))
                or not all(len(v) == 3 and all(map(math.isfinite, v)) for v in points.values())):
            raise RuntimeError(f"Incomplete landing positions for worker {who}")
    peak = max(math.dist(landings[0][k], v) for k, v in landings[1].items())
    label = "Rendered position gap" if drawn else ("Plated position gap" if plated else "Landing position gap")
    print(label, job, count, "peak metres", round(peak, 4))
    if peak > .075:
        raise RuntimeError("Host and guest delivery positions disagree")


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


def run(godot, project, internet=False, scenario="move", render=False, rejoin=False, deliver=False, caps=None, rtt=0, jitter=0, loss=0, complete=False, inspect_art=False, wardrobe=False, loopback_port=0, capture_crossing=False, capture_shift=False, resolution="1280x720", background=False, stall_carry=False):
    # The walk is a complete sofa delivery too. Its normal 23 s
    # per-phase watchdog stays active. Allow the same startup, restart
    # and crossing budget as the truck delivery before killing the room.
    deliver = deliver or scenario == "walk"
    job = 0
    if scenario.startswith("chapterjob"):
        if not re.fullmatch(r"chapterjob(?:5[0-9]|6[0-3])", scenario):
            raise ValueError("Choose job 50 to 63, or chapter20shift for 64")
        job = int(scenario[-2:])
        # Reuse the exact same route as tools/walk_shifts.py. Only the
        # receivers for sticks, clicks and meeting points are different.
        from_shift = ROOT / "tools"
        import sys
        sys.path.insert(0, str(from_shift))
        try:
            from walk_shifts import TREKS, COUNTS
        finally:
            sys.path.pop(0)
        if not (rtt and rejoin) or internet or render:
            raise ValueError("Automated shift checks require local reconnecting peers")
    watch_shift = bool(caps and job)
    if watch_shift and (job not in (50, 54, 58, 62) or not inspect_art or project == ROOT or not loopback_port):
        raise ValueError("Rendered shifts need an extracted local build, --inspect-art and --loopback-port")
    if loopback_port and (not 27610 <= loopback_port <= 27639 or internet or project == ROOT
                          or not scenario.startswith("chapter") or not rejoin or not rtt):
        raise ValueError("An isolated port is only for a local chapter replay in a private build copy")
    watch_deck = bool(caps and scenario in ("chapter47", "chapter49"))
    if watch_deck and (not rejoin or not rtt or render or internet or project == ROOT or not loopback_port or not inspect_art):
        raise ValueError("Rendered deck checks require an isolated local copy, --rejoin, --rtt, --loopback-port and --inspect-art")
    watch = bool(caps and scenario == "chapter20boat")
    if watch and (not rejoin or not rtt or render or internet or project == ROOT):
        raise ValueError("Use a packaged local crossing with delay and reconnect")
    if capture_crossing and not watch:
        raise ValueError("Only an isolated two-view ferry crossing can be recorded")
    if capture_shift and not (watch_shift and job==58 and not capture_crossing):
        raise ValueError("Only a packaged local two-view cliff recovery can be recorded")
    if stall_carry and not (watch_shift and job == 58 and not capture_shift and not capture_crossing):
        raise ValueError("Carry stalls need an isolated, unrecorded chapterjob58 with --caps")
    recording = capture_crossing or capture_shift
    with private_room() as temp:
        ticket = Path(temp) / "invite"
        if complete or scenario.startswith("chapter"):
            # Stage a private copy of the extracted build, adding only missing
            # test drivers. Default runs leave all runtime files byte-for-byte.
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
                if loopback_port:
                    # Only the private copy is changed, never the package or
                    # checkout. Confine this additional room to 127.0.0.1.
                    # The usual pass on port 27561 exercises the shipped helper.
                    helper = work / "net/room.py"
                    body = helper.read_bytes()
                    placeholders = [b"DIRECT_PORT = 27561", b'bind_addr=f"0.0.0.0:{DIRECT_PORT}"']
                    if not all(body.count(p) == 1 for p in placeholders):
                        raise RuntimeError("Unrecognized room helper")
                    body = body.replace(placeholders[0], f"DIRECT_PORT = {loopback_port}".encode("ascii"))
                    helper.write_bytes(body.replace(placeholders[1], b'bind_addr=f"127.0.0.1:{DIRECT_PORT}"'))
                    print("Isolated local room at", loopback_port, flush=True)
                godot, project = work / godot.name, work
        if recording:
            shots = project / ".tests" / "watch"
            shots.mkdir(parents=True)
        procs = []
        logs = []
        def start(role, returning=False):
            log = Path(temp) / ("returning.log" if returning else role + ".log")
            cmd = [str(godot), "--path", str(project), "--log-file", str(log)]
            if caps:
                fps = caps[0 if role == "host" else 1]
                cmd += ["--disable-vsync", "--max-fps", str(fps), "--resolution", resolution,
                        "--audio-driver", "Dummy"]
                if watch_shift:
                    cmd += ["--position", "-4200,-3000", "--script", f"res://tests/{TREKS[job-50]}.gd"]
                elif watch_deck:
                    cmd += ["--position", "-4200,-3000", "--script", "res://tests/drawn_decks.gd"]
                elif watch:
                    cmd += ["--position", "-4200,-3000", "--script", "res://tests/drawn_crossing.gd"]
                else:
                    if background:
                        cmd += ["--position", "-4200,-3000"]
                    cmd += ["--verbose", "--script", str(ROOT / "tests" / "display_pair.gd")]
            elif not render:
                cmd += ["--headless"]
                if complete:
                    cmd += ["--script", "res://tests/full_move.gd"]
                if job:
                    cmd += ["--script", f"res://tests/{TREKS[job-50]}.gd"]
                elif scenario.startswith("chapter"):
                    cmd += ["--script", "res://tests/road_pair.gd"]
                elif rtt or wardrobe:
                    cmd += ["--script", str(ROOT / "tests" / "delay_pair.gd")]
            cmd += ["--", "--smoke", "--" + role, "--scenario=" + scenario]
            if scenario.startswith("chapter"):
                # The same ordinary street startup as the home-return check.
                cmd += ["--scenario=return"]
                if job:
                    cmd += ["--crew-shift", "--full-orders", f"--job{job}"]
                    if watch_shift:
                        cmd.append("--draw-shift")
            if capture_crossing:
                cmd.append("--capture-crossing")
            if capture_shift:
                cmd.append("--capture-shift")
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
                if stall_carry:
                    cmd.append("--stall-carry")
            startup = None
            if (watch or watch_shift or watch_deck or background) and os.name == "nt":
                startup = subprocess.STARTUPINFO()
                startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
                startup.wShowWindow = subprocess.SW_HIDE
            procs.append(subprocess.Popen(cmd, cwd=project, startupinfo=startup,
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
            limit = time.monotonic() + (2750 if complete or job else 180 if watch_deck else 1930 if scenario == "chapter20shift" else 303 if scenario == "split" else 195 if deliver else 112)
            progress = [0, 0, 0]
            show_at = time.monotonic()
            while any(p.poll() is None for p in procs):
                if scenario.startswith("chapter"):
                    for check_log in logs:
                        if check_log.exists() and "ERROR:" in check_log.read_text(encoding="utf-8", errors="replace"):
                            raise RuntimeError("Engine reported an error in " + check_log.name)
                if (complete or job or scenario == "chapter20shift") and time.monotonic() >= show_at:
                    show_at = time.monotonic() + 9
                    for i, log in enumerate(logs):
                        if log.exists():
                            recent = log.read_text(encoding="utf8", errors="replace").splitlines()
                            for line in recent[progress[i]:]:
                                if line.startswith(("Shift pilot ", "Checkpoint ", "Set stool ", "Settling ", "Settled ", "Removal", "Loaded ", "Inventory ", "Delivered ", "Receipt ", "FAIL")):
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
                if job:
                    if (len(amounts) != 2 or amounts[1] != 130
                            or f"interrupted at an empty gate {job}" not in logs[1].read_text(encoding="utf-8")):
                        raise RuntimeError("Did not disconnect on entry and finish one paid job")
                    count = COUNTS[job-50]
                    landings = []
                    plates = []
                    drawings = []
                    for who, logfile in enumerate((logs[0], logs[-1])):
                        text = logfile.read_text(encoding="utf-8")
                        moved = re.findall(rf"^Delivered (\d+) client {who} ticks ", text, re.M)
                        receipt = re.findall(rf"^Receipt co-op {job} side {who} legs {count} clicks (\d+) "
                                             rf"joint (\d+) .* earned {amounts[0]}(?:\.0+)? balance {saved['cash']}(?:\.0+)?$", text, re.M)
                        if (f"Checkpoint gate again {job} role {who}" not in text
                                or sorted(map(int, moved)) != list(range(count)) or len(receipt) != 1
                                or int(receipt[0][0]) < 2 or int(receipt[0][1]) < 500):
                            raise RuntimeError(f"Incomplete history for worker {who}")
                        snapshots = re.findall(rf"^Delivered (\d+) client {who} ticks \d+ target \(([^)]+)\) done ", text, re.M)
                        points = {int(k): tuple(map(float, s.split(","))) for k, s in snapshots}
                        landings.append(points)
                        if job == 54:
                            end = re.findall(rf"^Plated (\d+) side {who} at \(([^)]+)\)$", text, re.M)
                            if sorted(int(j) for j,_ in end) != list(range(count)):
                                raise RuntimeError("Incomplete plated cake on one screen")
                            plates.append({int(j): tuple(map(float, pos.split(","))) for j,pos in end})
                        if watch_shift:
                            end = re.findall(rf"^Rendered item (\d+) side {who} at \(([^)]+)\)$", text, re.M)
                            summary = rf"^Rendered summary {who} job {job} count {count} confirmations \d+ peak .* bad 0$"
                            if (sorted(int(j) for j,_ in end) != list(range(count))
                                    or not re.search(summary, text, re.M)
                                    or f"Joint carry role={who} cap={caps[who]} " not in text):
                                raise RuntimeError("Unverified render or clock in shift")
                            if ([int(p) for p in re.findall(rf"^Rendered pace {who} part ([012]) ", text, re.M)] != [0, 1, 2]
                                    or [int(p) for p in re.findall(rf"^Simulated pace {who} part ([01]) ", text, re.M)] != [0, 1]):
                                raise RuntimeError("Missing paired movement samples")
                            if stall_carry and who == 1 and not re.search(r"^Resume replay 1 pauses_us .* recovered 3 steps ", text, re.M):
                                raise RuntimeError("Did not observe the three injected pauses")
                            if job in (58, 62) and f"Rendered walk {who} frames " not in text:
                                raise RuntimeError("Missing rendered strides over a crest")
                            if job == 62 and f"Rendered bridge {who} planks 1023 " not in text:
                                raise RuntimeError("Missing flexible deck crossing")
                            drawings.append({int(j): tuple(map(float, pos.split(","))) for j,pos in end})
                    compare_landings(job, count, landings)
                    if watch_shift:
                        compare_landings(job, count, drawings, drawn=True)
                    if job == 54:
                        compare_landings(job, count, plates, plated=True)
                    print("PASS paid co-op", job, count, "different loads, earned", amounts[0])
                if scenario == "chapter20shift":
                    if (len(amounts) != 2 or amounts[1] != 130 or amounts[0] < 5680
                            or "interrupted with first fridge" not in logs[1].read_text(encoding="utf-8")):
                        raise RuntimeError("Incomplete island move after rejoin")
                    landings, slots = [], []
                    for who, logfile in enumerate((logs[0], logs[-1])):
                        text = logfile.read_text(encoding="utf-8")
                        fixed = re.findall(rf"^Harbour fixed (\d+) client {who} slot (\d+) at \(([^)]+)\)$", text, re.M)
                        slots.append({int(k): int(s) for k, s, _ in fixed})
                        if len(fixed) != 15 or sorted(slots[-1].values()) != list(range(15)):
                            raise RuntimeError(f"Missing final island placement for {who}")
                        landings.append({int(k): tuple(map(float, pos.split(","))) for k, _, pos in fixed})
                        if f"Receipt harbour side {who}" not in text or f"coins {saved['cash']}" not in text:
                            raise RuntimeError("Movement receipts differ")
                    if slots[0] != slots[1]:
                        raise RuntimeError("Different island placement after rejoining")
                    compare_landings(64, 15, landings)
                    print("PASS paid co-op", 64, 15, "different loads, earned", amounts[0])
                    print("PASS interrupted first grip, 15 deliveries, all three beacons, shared receipt")
                if scenario == "chapter31lift":
                    if (amounts != [130] or saved["life"]["finds"]["rows"][0][:4] != [1, 0, 0, 0]
                            or "exit while sharing 300kg" not in logs[1].read_text(encoding="utf-8")
                            or any(f"Receipt lift side {i} safe back at pad" not in log.read_text(encoding="utf-8")
                                   for i, log in enumerate((logs[0], logs[-1])))):
                        raise RuntimeError("Unconfirmed safe transfer after one helper left")
                    print("PASS disconnected during two-person lift, fresh hands, one 300 kg safe in workshop")
                if scenario == "chapter31":
                    if (len(amounts) != 2 or amounts != [971, 130] or saved["life"]["finds"]["rows"][1][:4] != [4, 27, 0, 5]
                            or any(f"Receipt 31 side {i} price 971 tally 1101" not in log.read_text(encoding="utf-8")
                                   for i, log in enumerate((logs[0], logs[-1])))):
                        raise RuntimeError("Salvage duplicate or different accepted bid")
                    print("PASS restored freight, four tools, one buyer, two receipts")
                if scenario == "chapter20boat":
                    if saved["life"]["isle"]["flags"] != 1 or amounts != [130]:
                        raise RuntimeError("Crossing after a disconnection did not settle")
                    print("PASS ferry interrupted, cabin and manifest after restart")
                if scenario == "chapter20":
                    if saved["life"]["isle"]["flags"] != 2113 or amounts != [130]:
                        raise RuntimeError("Island record missing or changed the wallet")
                    print("PASS voyage, concurrent shells, unchanged balance")
                if scenario == "chapter32":
                    if (amounts != [130] or saved["life"]["axles"]["t"][0] >= 59900
                            or any(f"Receipt 32 side {i} truck ticks " not in log.read_text(encoding="utf-8")
                                   for i, log in enumerate((logs[0], logs[-1])))):
                        raise RuntimeError("Suspension operation or moving drawbar missing on rejoin")
                    print("PASS puncture resumed, jack / swap, delayed driver, latched trailer, 300kg load")
                if scenario == "chapter33":
                    doc = saved["life"]["campers"]
                    room = doc["rooms"][0]
                    if (amounts != [130] or doc["active"] != 0 or len(room) != 3
                            or room[0][1:3] != [-58, 110] or room[1][2] > -43 or not saved["garage"][0] & 4):
                        raise RuntimeError("Rolled back camper " + str(doc))
                    print("PASS parked furniture, duplicate remote edit, driver brake and loose passenger")
                if scenario == "chapter34":
                    stores = saved["life"]["shops"]["stores"]
                    if (sorted(amounts) != [83,106,130] or stores[0][4] != 0 or stores[3][4:6] != [0,5]
                            or saved["life"]["shops"]["names"][0] != "우리 오후" or stores[0][9] != 1):
                        raise RuntimeError("Duplicate customer or lost sign " + str(stores))
                    print("PASS two simultaneous stores, one cashier, one staff, renamed sign, exact sales")
                if scenario == "chapter35":
                    d = saved["life"]["rescue"]
                    if amounts != [810,130] or d["id"] != -1 or d["won"] != 1 or d["loads"]:
                        raise RuntimeError("Final crossing reward " + str(d))
                    print("PASS one panel before reconnect, late spans, remote crossing, one payment")
                if scenario == "chapter36":
                    if (amounts != [130] or "team" in saved["life"]
                            or any(f"Receipt 36 side {i} first and second true catches 1" not in log.read_text(encoding="utf-8")
                                   for i, log in enumerate((logs[0],logs[-1])))):
                        raise RuntimeError("Lost partner grip or stored an ephemeral pair gesture")
                    print("PASS first throw received by other hand, repeated drop, carried on guest shoulders")
                if scenario == "chapter37":
                    if amounts != [130] or saved["life"]["trails"]["visits"] != 96:
                        raise RuntimeError("Cable ledger or stamps changed")
                    print("PASS both terminals, duplicate boarding and terrain from earlier connection")
                if scenario == "chapter38":
                    room = saved["life"]["studio"]
                    if amounts != [130] or room["v"] != 4 or len(room["rows"]) != 11 or any(len(slot) != n for slot, n in zip(room["plans"], (11, 240, 240))):
                        raise RuntimeError("Blueprint or inventory changed twice")
                    print("PASS concurrent studio, delayed double edit, lift, couch, full plans and single wallet")
                if scenario == "chapter39":
                    q = saved["life"]["routes"]
                    if q["runs"][0][9:12] != [3, -1, 1] or q["wins"] or amounts != [130]:
                        raise RuntimeError("Rejoin lost progress or paid base early")
                    print("PASS outage in transit, carrier transform, late unstrap, both deliveries, no early pay")
                if scenario == "chapter40":
                    c = saved["life"]["commons"]
                    if (amounts != [96,130] or c["work"][0] != -1 or c["shops"][0][5]!=1 or c["shops"][1][0:3]!=[127,4,3]
                            or c["party"][:7]!=[-1,1,0,1,1,0,1] or c["date"][:6]!=[1,1,1,1,2,1] or
                            any(f"Receipt 40 side {i} held true guest 3" not in log.read_text(encoding="utf-8")
                                for i,log in enumerate((logs[0],logs[-1])))):
                        raise RuntimeError("Duplicate festival or lost district pallet " + str(c))
                    print("PASS partially repaired shop, no inherited votes, two-host launch, one guest sale and two wishes")
                if scenario == "chapter41":
                    if amounts != [130] or any("Receipt 41 role " not in f.read_text(encoding="utf-8") for f in (logs[0], logs[-1])):
                        raise RuntimeError("Call receipt did not reach both peers")
                    print("PASS radio ACK, remote cancellation, wait and prior route")
                if scenario == "chapter42":
                    if amounts != [610, 130] or saved["life"]["heirloom"]["won"] != 1:
                        raise RuntimeError("Double or missing clock delivery")
                    print("PASS clock carried, repaired and paid once")
                if scenario == "chapter43":
                    if amounts != [130] or any("Receipt 43 role " not in f.read_text(encoding="utf-8") for f in (logs[0], logs[-1])) or saved["life"]["works"]["v"] != 4 or saved["life"]["works"]["wing"] != 1 or saved["life"]["works"]["lock"] != 1 or "Receipt 43 blocked swing" not in logs[0].read_text(encoding="utf-8"):
                        raise RuntimeError("Wrong chapter 43 receipt or client state")
                    print("PASS synchronized works, persistent book and disconnect recovery")
                if scenario == "chapter44":
                    if amounts != [130] or any("Receipt 44 role " not in f.read_text(encoding="utf-8") for f in (logs[0], logs[-1])) or saved["life"]["film"]["bits"] != 531:
                        raise RuntimeError("Wrong chapter 44 receipt or client state")
                    print("PASS synchronized film, persistent book and disconnect recovery")
                if scenario == "chapter45":
                    if amounts != [130] or any("Receipt 45 role " not in f.read_text(encoding="utf-8") for f in (logs[0], logs[-1])) or saved["life"]["cinema"] != {"v":4,"cloth":2,"focus":2}:
                        raise RuntimeError("Wrong chapter 45 receipt or client state")
                    print("PASS synchronized cinema, persistent book and disconnect recovery")
                if scenario == "chapter46":
                    if amounts != [45,-30,130] or any("Receipt 46 role " not in f.read_text(encoding="utf-8") for f in (logs[0], logs[-1])) or saved["life"]["snacks"]["left"] != 2:
                        raise RuntimeError("Wrong chapter 46 receipt or client state")
                    print("PASS synchronized snacks, persistent book and disconnect recovery")
                if scenario == "chapter47":
                    if amounts != [130] or any("Receipt 47 role " not in f.read_text(encoding="utf-8") for f in (logs[0], logs[-1])) or saved["life"]["barge"]["job"] != 0:
                        raise RuntimeError("Wrong chapter 47 receipt or client state")
                    print("PASS synchronized barge, persistent book and disconnect recovery")
                if scenario == "chapter48":
                    if amounts != [130] or any("Receipt 48 role " not in f.read_text(encoding="utf-8") for f in (logs[0], logs[-1])) or saved["life"]["rail"] != {"v":6,"switch0":2,"bar":3,"jack":3}:
                        raise RuntimeError("Wrong chapter 48 receipt or client state")
                    print("PASS synchronized rail, persistent book and disconnect recovery")
                if scenario == "chapter49":
                    if amounts != [130] or any("Receipt 49 role " not in f.read_text(encoding="utf-8") for f in (logs[0], logs[-1])) or saved["life"]["carriage"]["bag"] != 2 or len(saved["life"]["carriage"]["rows"])!=1:
                        raise RuntimeError("Wrong chapter 49 receipt or client state")
                    print("PASS synchronized carriage, persistent book and disconnect recovery")
                if scenario == "chapter50":
                    if amounts != [235,130] or any("Receipt 50 role " not in f.read_text(encoding="utf-8") for f in (logs[0], logs[-1])) or saved["life"]["journey"]["trips"] != [1,0,0,1] or saved["life"]["carriage"]["at"] != 0:
                        raise RuntimeError("Wrong chapter 50 receipt or client state")
                    print("PASS synchronized journey, persistent book and disconnect recovery")
                if scenario == "chapter50sale":
                    if amounts != [45,130] or any("Receipt 50sale role " not in f.read_text(encoding="utf-8") for f in (logs[0], logs[-1])) or saved["life"]["journey"]["trips"] != [1,0,1,0] or saved["life"]["carriage"]["at"] != 0:
                        raise RuntimeError("Wrong chapter 50sale receipt or client state")
                    print("PASS guest meal, delayed walking, double sale and guest reseat")
                if scenario == "chapter50line":
                    if amounts != [130] or any("Receipt 50line role " not in f.read_text(encoding="utf-8") for f in (logs[0], logs[-1])) or saved["life"]["barge"]["job"] != 0:
                        raise RuntimeError("Wrong river handline receipt or guest state")
                    print("PASS synchronized river handline, one recovered sign, no early payout")
                if scenario == "chapter50window":
                    if amounts != [130] or any("Receipt 50window role " not in f.read_text(encoding="utf-8") for f in (logs[0], logs[-1])):
                        raise RuntimeError("Courtyard window mismatch or duplicate payment")
                    print("PASS synchronized courtyard, two duplicate requests and late replacement after shatter")
                if scenario == "chapter50move":
                    if amounts != [130] or any("Receipt 50move role " not in f.read_text(encoding="utf-8") for f in (logs[0], logs[-1])):
                        raise RuntimeError("Wrong chapter 50move receipt or client state")
                    print("PASS synchronized repack, persistent book and disconnect recovery")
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
                if caps and not scenario.startswith("chapter") and f" size={resolution} " not in data:
                    raise RuntimeError("Unexpected rendered viewport size in " + str(log))
                if "PASS 2PC" not in data or "ERROR:" in data or "FAIL" in data:
                    raise RuntimeError("Playthrough failed")
            if watch_deck:
                for who, logfile in enumerate((logs[0], logs[-1])):
                    data = logfile.read_text(encoding="utf-8")
                    if f"Rendered deck role={who} cap={caps[who]} " not in data or f"Rendered drift role={who} " not in data:
                        raise RuntimeError("Missing independent display timing and deck drift after rejoin")
            if watch:
                for logfile in (logs[0], logs[-1]):
                    if "Crossing steady role=" not in logfile.read_text(encoding="utf-8"):
                        raise RuntimeError("No live measurements after rejoin")
            if recording:
                for role in (0, 1):
                    if len(list(shots.glob(f"{role}_*.jpg"))) < 80:
                        raise RuntimeError("Short view sequence")
                root = ROOT / ".tests"
                root.mkdir(exist_ok=True)
                dest = Path(tempfile.mkdtemp(prefix="passage_" if capture_crossing else "hillside_", dir=root))
                for frame in shots.glob("*.jpg"):
                    if re.fullmatch(r"[01]_\d{13}\.jpg", frame.name):
                        shutil.copyfile(frame, dest / frame.name)
                print("Crossing frames" if capture_crossing else "Recovery frames", dest)
            print("PASS 2PC", scenario, "automatic" if internet else "manual")
        finally:
            for p in procs:
                if p.poll() is None:
                    p.terminate()
                    p.wait(timeout=5)
            for path in logs:
                if path.exists():
                    data = path.read_text(encoding="utf-8", errors="replace").splitlines()
                    lines = [s for s in data if s.startswith(("Receipt 3","Receipt 4","Receipt 5","Field QA ","freight ","Wardrobe both looks received","Crossing ","Rural ","Verified remote relief ","walker yielded on ","Pet out of reach, ","pet contact and lift on ","pet released on ","car brake and player reaction on ","Rendered pair","Rendered deck","Rendered drift","Rendered transition","Received application bodies","Delayed pair","Walk clock","Doto progress","Split clock","Retry bridge approach","WARNING:","SCRIPT ERROR:","ERROR:","Leaked instance:", "FAIL", "PASS 2PC"))]
                    if scenario in ("drive", "split") and any(child.returncode for child in procs):
                        phases = [s for s in data if s.startswith(("split  side ", "delivery "))]
                        if phases:
                            print(path.name, *phases[-4:], sep="\n")
                    if job:
                        print(path.name, *[s for s in data if s.startswith(("Checkpoint ", "Delivered ", "Receipt co-op ", "Waited on delivery ", "Cooling ", "Plated ", "Walking around partner ", "Rendered item ", "Rendered pace ", "Simulated pace ", "Rendered walk ", "Rendered bridge ", "Rendered summary ", "Joint carry ", "Draw drift ", "Draw pause "))], *lines, sep="\n")
                        if any(s.startswith("FAIL") for s in lines):
                            print(*data[-10:], sep="\n")
                    elif scenario == "chapter20shift":
                        print(path.name, *[s for s in data if s.startswith(("Checkpoint ", "Harbour fixed ", "Receipt harbour "))], *lines, sep="\n")
                    elif complete:
                        print(path.name, *data[-14:], sep="\n")
                    elif caps or rtt or (scenario=='rural' and any(s.startswith('Rural empty side ') for s in lines)):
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
    p.add_argument("--rtt", type=int, default=0, help="add 2 to 1000 ms round-trip delivery delay in two clients")
    p.add_argument("--jitter", type=int, default=0, help="vary each one-way wait by up to this many ms")
    p.add_argument("--loss", type=int, default=0, help="discard this percent of transient reports, never reliable actions")
    p.add_argument("--inspect-art", action="store_true", help="Load full village packs in headless mode")
    p.add_argument("--wardrobe", action="store_true", help="wear two distinct looks before playing and on reconnect")
    p.add_argument("--loopback-port", type=int, default=0, choices=range(27610, 27640), metavar="PORT",
                   help="In the temporary chapter copy only, use a distinct loopback port (27610..27639)")
    p.add_argument("--capture-crossing", action="store_true",
                   help="also save post-reconnection frames of a local chapter20boat --caps pair under .tests")
    p.add_argument("--stall-carry", action="store_true",
                   help="pause the returning guest for 135/435/165 ms during a shared chapterjob58 load")
    p.add_argument("--capture-shift", action="store_true",
                   help="save both in-game views carrying the first vehicle in chapterjob58")
    p.add_argument("--resolution", choices=("1280x720", "1920x1080"), default="1280x720",
                   help="Window size for a live --caps test")
    p.add_argument("--background", action="store_true", help="Keep --caps windows off screen")
    a = p.parse_args()
    if (a.background or a.resolution!="1280x720") and not a.caps:
        p.error("--background and --resolution need --caps")
    # The return pilot records each indoor crossing independently of
    # packet timing, including the restarted guest's first walk outside.
    can_draw = a.scenario in ("return", "chapter20boat", "chapter47", "chapter49", "chapterjob50", "chapterjob54", "chapterjob58", "chapterjob62")
    if a.caps and a.scenario.startswith("chapter") and not can_draw:
        p.error("Rendered chapters support the ferry, workboat, carriage, aquarium, cake delivery, cliff recovery or footbridge")
    if a.wardrobe and (a.caps or a.render or a.complete):
        p.error("--wardrobe requires a headless pair and a normal-length scenario")
    if (a.rtt or a.jitter or a.loss) and (a.render or (a.caps and not can_draw) or not 2 <= a.rtt <= 1000
            or a.rtt % 2 or not 0 <= a.jitter <= a.rtt // 2 or not 0 <= a.loss <= 20):
        p.error("delayed pair needs even --rtt 2..1000, --jitter 0..rtt/2 and --loss 0..20")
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
    run(a.godot.resolve(), a.project.resolve(), a.internet, a.scenario, a.render, a.rejoin, a.deliver, a.caps, a.rtt, a.jitter, a.loss, a.complete, a.inspect_art, a.wardrobe, a.loopback_port, a.capture_crossing, a.capture_shift, a.resolution, a.background, a.stall_carry)
