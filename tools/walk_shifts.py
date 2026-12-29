"""Longer profession checks. Run each paid delivery in a fresh Godot process.

The fast suite also exercises alternate states and invalid drops with fixtures.
The default tests stage players at the start of each carry. --continuous
starts them together at the gate following the NPC and never repositions
them during the job. --from-square also walks from spawn to the NPC and site.
--pickup includes an F-key trip together from the plaza to each paid job.
--follower also asks F3 to handle returns, using F2 to operate separated stations.
--one-stick starts at each practice site and uses F2 and F4 with only one stick.
--mirror checks the host frames consumed by a separate guest viewport.
--full-route also walks back to the resident to rebook with the other worker.
--round-trip walks out, rebooks and cancels the same contract after earning it.
--reload rebuilds the game from serialized state in mid-grip and after eight trips.
--in-transit rebuilds the game once for *each* delivery during active motion.
Demand distinct loads, a movement audit and a single
receipt. A preview or short placement-only run cannot pass.
"""
from argparse import ArgumentParser
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import re
import subprocess
import time

BASE = Path(__file__).resolve().parents[1]
SCRIPTS = (["cargo_couple"] * 2 + ["events"] * 3 + ["rescues"] * 2
           + ["motors"] * 2 + ["outdoors"] * 3 + ["skyline"] * 2 + ["voyage"])
COUNTS = (10, 12, 14, 12, 12) + (15,) * 10
# Expected identity sets are independent of the actual placement loop.
SUPPLIED = (
    (3,4,5,9), (9,10,11), (4,6,8,9), (2,6,10), (1,4,7,10), (5,6,7,8,9),
    (7,9,11,12,13), (4,6,8,10,12,14), (3,6,9,10,11,12), (2,5,8,9,11,13),
    (6,7,8,12,13,14), (6,7,8,9,10,11), (0,1,2,8,9), (1,4,7,9,10,11), (1,3,6,8,11,13),
)
SHORT_LEGS = sum(c-len(s) for c,s in zip(COUNTS,SUPPLIED))
ALL = list(range(50, 65))
TREKS = (["through_move"] * 2 + ["through_events"] * 3 + ["through_rescue"] * 2
         + ["through_motors"] * 2 + ["through_outdoors"] * 3
         + ["through_sky"] * 2 + ["pier_shift"])


def validate(job: int, text: str, continuous=False, from_square=False, pickup=False, reload=False, mirror=False, one_stick=False, follower=False, post=False, round_trip=False, in_transit=False):
    reduced = (continuous or from_square or mirror or reload or in_transit or round_trip) and not (one_stick and job == 64)
    expected_ids = [i for i in range(COUNTS[job-50]) if not reduced or i not in SUPPLIED[job-50]]
    if re.search(r"^(?:FAIL|PASS rendered|WARNING:)|ERROR:", text, re.M):
        raise ValueError("unexpected message or preview")
    if not re.search(r"^PASS .+", text, re.M):
        raise ValueError("no success marker")
    if round_trip:
        from_square = True
    if mirror:
        continuous = True
        echo = re.findall(rf"^Echo {job} samples (\d+) sent (\d+) lost (\d+) stale (\d+) bytes (\d+) grips 1 done true", text, re.M)
        if len(echo) != 1 or int(echo[0][0]) < 2000 or int(echo[0][-1]) > 1076:
            raise ValueError("missing guest frame checks")
    if reload:
        continuous = True
        marks = re.findall(rf"^Rebuilt {job} (lift|placed) item \d+ hands \[(-?\d+), (-?\d+)\] tally \d+ rows 0 shift ", text, re.M)
        if (len(marks) != 2 or marks[0][0] != "lift" or int(marks[0][1]) < 0
                or marks[1] != ("placed", "-1", "-1")):
            raise ValueError("missing fresh wallet or carried object after reload")
    if in_transit:
        continuous = True
        loads = re.findall(rf"^Transit {job} object (\d+) moved ([\d.]+) remaining ([\d.]+) progress ([\d.]+)$", text, re.M)
        marks = re.findall(rf"^Rebuilt {job} motion item (\d+) hands \[(\d+), (-?\d+)\] tally \d+ rows 0 "
                           r"shift ([\d.]+) drift ([\d.]+) load ([\d.]+)$", text, re.M)
        ids = [int(n) for n, *_ in loads]
        times = [float(t) for _, _, _, t, _, _ in marks]
        if (sorted(ids) != expected_ids or ids != [int(n) for n, *_ in marks]
                or not all(float(d) >= 2 and float(r) > 1 and float(v) > .012 for _, d, r, v in loads)
                or text.count("Transit ") != len(loads) or text.count(f"Rebuilt {job} motion ") != len(marks)
                or not all(t > prev for t, prev in zip(times, [0.0] + times))
                or not all(a == n and b in ("-1", n) and float(d) <= .052 and float(m) <= .267
                           for n, a, b, _, d, m in marks)):
            raise ValueError("missing unique mid-motion saves or changed grips")
    if pickup:
        if text.count(f"Search by street {job+1} resident ") != 1:
            raise ValueError("missing resident lookup")
        from_square = True
        drives = re.findall(
            rf"^Pickup parked {job} by ([01]) distance ([\d.]+) ticks (\d+) peak ([\d.]+) fuel "
            r"([\d.]+) -> ([\d.]+) seats \[false, false\] at ", text, re.M)
        if len(drives) != 1 or len(re.findall(r"^Boarded from ", text, re.M)) != 2:
            raise ValueError("missing both door events, drive or disembarkation")
        driver, distance, count, jump, initial, remaining = drives[0]
        if (text.count(f"pilot {driver} rider {1-int(driver)}") != 1 or float(distance) < 100
                or int(count) < 400 or not 0 < float(jump) <= .54 or float(initial) <= float(remaining)):
            raise ValueError("incomplete car trip")
    if from_square:
        continuous = True
        if (len(re.findall(r"^Neighbour \d+ by [01] path [\d.]+ m from ", text, re.M)) != 1
                or text.count(f"Both entered {job} from starting plaza") != 1):
            raise ValueError("missing NPC encounter or actual walk to the gate")
        travel = re.findall(rf"^WALKED {job} total \[([\d.]+), ([\d.]+)\].*?frames (\d+) scene {job} ", text, re.M)
        length, ticks = (6, 40) if pickup else (20, 120)
        if len(travel) != 1 or min(map(float, travel[0][:2])) < length or int(travel[0][2]) < ticks:
            raise ValueError("partial village journey")
    if one_stick:
        if job == 64:
            words = "Solo dock"
            motion = re.findall(r"^Single controller (\d+) peak ([\d.]+) travel \[([\d.]+), ([\d.]+)\] auto (\d+) pieces 15", text, re.M)
            if len(motion) != 1 or "PASS single stick, F3 following, F4 joint carries and paid island shift" not in text:
                raise ValueError("missing single actor island audit")
            ticks, peak, a, b, coupled = map(float, motion[0])
            if ticks < 10000 or min(a, b) < 1810 or not 0 < peak < .40 or coupled < 12000:
                raise ValueError("incomplete one stick crossing")
        else:
            words = "Carried"
            audit = re.findall(rf"^Controller {job} changes (\d+) assists (\d+) singles (\d+) distance "
                               r"\[([\d.]+), ([\d.]+)\] peak ([\d.]+) joint (\d+)", text, re.M)
            if len(audit) != 1 or f"PASS one controller practice shift {job}" not in text:
                raise ValueError("no one stick receipt")
            switches, assisted, light, a, b, peak, both = map(float, audit[0])
            if post:
                expected = {52: 1, 53: 3, 54: 2, 60: 1, 61: 1}.get(job, 0)
                if switches or f"Stayed as leader {job} posts {expected}" not in text:
                    raise ValueError("unexpected pilot change or wrong number of handovers")
            if follower and not re.search(r" joint \d+ follow (?:1[1-9]|[2-9]\d|\d{3,})$", text, re.M):
                raise ValueError("one stick follow trial is missing")
            if ((assisted < 1 or (switches < 1 and not follower)) or assisted + light != len(expected_ids) or min(a, b) < 210
                    or not 0 < peak <= .65 or both <= 500):
                raise ValueError("incomplete F2/F4 trial")
    else:
        words = ("Dock" if job == 64 else "Carried") if continuous else "(?:Carried|Transport)"
    legs = [int(i) for i in re.findall(rf"^{words} (\d+)\b", text, re.M)]
    if sorted(legs) != expected_ids:
        raise ValueError(f"expected {expected_ids} distinct loads, saw {legs}")
    if continuous and not one_stick:
        if job == 64:
            start, done = "Starting both at ", "PASS two characters from gate"
            movement = r"^Distance \[([\d.]+), ([\d.]+)\] peak step ([\d.]+) clicks \[(\d+), (\d+)\] legs (\d+)"
        else:
            start, done = f"From gate {job} both ", f"PASS continuous paid walk {job}"
            movement = (rf"^Audit {job} distance \[([\d.]+), ([\d.]+)\] peak ([\d.]+) "
                        r"clicks \[(\d+), (\d+)\] joint \d+ alone \d+ legs (\d+)")
        audits = re.findall(movement, text, re.M)
        if text.count(start) != 1 or text.count(done) != 1 or len(audits) != 1:
            raise ValueError("missing single gate, continuity audit or finished walk")
        a, b, peak, p, q, n = audits[0]
        if (min(float(a), float(b)) < 210 or not 0 < float(peak) <= .65
                or min(int(p), int(q)) < 2 or int(n) != len(legs)):
            raise ValueError("short or discontinuous trek")
    elif not one_stick and job >= 52 and re.findall(r"^Walked complete legs (\d+)", text, re.M) != [str(len(legs))]:
        raise ValueError("incomplete carry count")
    receipts = re.findall(r"^Job (\d+) physics=(\d+) paid=(\d+)", text, re.M)
    if len(receipts) != 1 or receipts[0][0] != str(job):
        raise ValueError("missing, extra or unrelated receipt")
    ticks, coins = map(int, receipts[0][1:])
    # Every full walk currently exceeds 20k ticks. Keep headroom to allow
    # route improvements but prohibit the fast placement branch (~1k).
    if ticks < 10000 or coins <= 0:
        raise ValueError(f"short walk or unpaid shift: {ticks} ticks {coins} coins")
    if round_trip:
        closing = re.findall(rf"^HOMEWARD {job} frames ([1-9]\d*) travel \[([\d.]+), ([\d.]+)\] paid (\d+) rows 1 ", text, re.M)
        wallet = re.findall(rf"^Returned {job} starting (\d+) final (\d+)$", text, re.M)
        if len(closing) != 1 or len(wallet) != 1:
            raise ValueError("missing walk out or second offer cancellation")
        steps, left, right, after = closing[0]
        if (int(steps) < 20 or min(float(left), float(right)) <= 1 or int(after) != int(wallet[0][1])
                or int(after) != int(wallet[0][0]) + coins):
            raise ValueError("discontinuous exit or changed ledger")
    return len(legs), ticks, coins


def run(godot: Path, job: int, folder: Path, continuous: bool, from_square: bool, pickup: bool, reload=False, mirror=False, one_stick=False, follower=False, post=False, round_trip=False, full_route=False, in_transit=False):
    log = folder / f"shift{job}.log"
    script = (TREKS if continuous else SCRIPTS)[job-50]
    if one_stick and job == 64:
        script = "solo_harbour"
    command = [str(godot), "--headless", "--path", str(BASE), "--fixed-fps", "60",
               "--log-file", str(log), "--quit-after", "110000", "--script",
               "res://tests/" + script + ".gd", "--", "--tour", "--inspect-art", f"--job{job}"]
    # The discontinuous fixtures and the solo harbour endurance route
    # intentionally exercise all original IDs, including pre-4.0 slots.
    if not continuous or (one_stick and job == 64):
        command.append("--full-orders")
    if round_trip:
        command.append("--round-trip")
    if full_route:
        command.append("--full-route")
    if post:
        command.append("--post")
    if follower:
        command.append("--follower")
    if one_stick:
        command.append("--one-stick")
    if from_square:
        command.append("--from-square")
    if not continuous:
        command.extend(["--full-walk", "--one"])
    if mirror:
        command.append("--mirror")
    if reload:
        command.append("--reload")
    if in_transit:
        command.append("--in-transit")
    if pickup:
        command.append("--pickup")
    if not continuous and job < 52:
        command.append("--fish" if job == 50 else "--piano")
    start = time.monotonic()
    try:
        result = subprocess.run(command, cwd=BASE, capture_output=True, timeout=820, check=True)
        output = result.stdout.decode("utf-8", errors="replace")
        if re.search(r"ERROR:|^FAIL|^WARNING:", output + result.stderr.decode("utf-8", errors="replace"), re.M):
            raise ValueError("error or warning in console")
        first_actor = 1 if job == 64 else job % 2
        evidence = log.read_text(encoding="utf-8", errors="replace")
        if full_route and (len(re.findall(rf"^GREETED {job} return via {1 - first_actor} npc ", evidence, re.M)) != 1
                           or len(re.findall(rf"^Neighbour \d+ by {first_actor} path ", evidence, re.M)) != 1):
            raise ValueError("missing meeting or return to the resident")
        count, ticks, coins = validate(job, evidence, continuous, from_square, pickup, reload, mirror, one_stick, follower, post, round_trip, in_transit)
        print(f"PASS {job}  {count} legs  {ticks:5} ticks  {ticks / 60:5.1f}s sim  "
              f"{coins:4} coins  {time.monotonic() - start:5.1f}s elapsed", flush=True)
        return count, ticks, coins
    except (ValueError, OSError, subprocess.SubprocessError) as err:
        print(f"FAIL {job}  {err}  {log}", flush=True)
        return None


def main():
    p = ArgumentParser(description=__doc__)
    p.add_argument("godot", type=Path)
    p.add_argument("jobs", nargs="*", type=int)
    p.add_argument("--pickup", action="store_true", help="from spawn, travel together in the public pickup without renting gear")
    p.add_argument("--round-trip", action="store_true", help="start at the plaza, finish, leave on foot together, rebook and cancel")
    p.add_argument("--full-route", action="store_true", help="also walk back to the NPC after closing the job")
    p.add_argument("--from-square", action="store_true", help="walk from fresh spawn through the NPC offer, village and entire shift")
    p.add_argument("--mirror", action="store_true", help="receive delayed host updates in a second world and reconnect in mid-carry")
    p.add_argument("--reload", action="store_true", help="recreate the entire session twice per job, once while carrying")
    p.add_argument("--in-transit", action="store_true", help="restore a moving load once on every trip")
    p.add_argument("--post", action="store_true", help="follow and hand off foot switches, no F2 at all")
    p.add_argument("--follower", action="store_true", help="also use F3 for all shared return paths")
    p.add_argument("--one-stick", action="store_true", help="select a solo practice site, F2 switching and F4 joint carry")
    p.add_argument("--continuous", action="store_true", help="walk the full site including every return trip")
    p.add_argument("--workers", type=int, choices=range(1, 9), default=2)
    args = p.parse_intermixed_args()
    args.round_trip |= args.full_route
    args.from_square |= args.pickup or args.round_trip
    args.follower |= args.post
    args.one_stick |= args.follower
    if args.in_transit and (args.mirror or args.one_stick):
        p.error("use --in-transit with a local two-stick simulation")
    if args.one_stick and (args.from_square or args.reload or args.mirror):
        p.error("--one-stick begins at a solo practice site, without village or guest")
    args.continuous |= args.from_square or args.reload or args.mirror or args.one_stick or args.in_transit
    jobs = list(dict.fromkeys(args.jobs)) or ALL
    if not set(jobs).issubset(ALL):
        p.error("job numbers must be 50 to 64")
    folder = BASE / ".tests" / "walks" / str(time.time_ns())
    folder.mkdir(parents=True)
    start = "From spawn" if args.from_square else "Continuous from gate" if args.continuous else "Staged approaches"
    print("One stick from practice" if args.one_stick else "Pickup from spawn" if args.pickup else start, "logging to", folder, flush=True)
    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        results = list(pool.map(lambda j: run(args.godot.resolve(), j, folder, args.continuous, args.from_square, args.pickup, args.reload, args.mirror, args.one_stick, args.follower, args.post, args.round_trip, args.full_route, args.in_transit), jobs))
    ok = [r for r in results if r]
    print(f"Passed {len(ok)}/{len(jobs)} paid shifts, {sum(r[0] for r in ok)} legs, "
          f"{sum(r[1] for r in ok)} physics ticks")
    return int(len(ok) != len(jobs))


if __name__ == "__main__":
    raise SystemExit(main())
