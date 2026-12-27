"""Concurrent, ordinary gameplay events against a fresh, isolated database."""
from concurrent.futures import ThreadPoolExecutor
from copy import deepcopy
from pathlib import Path
from threading import Barrier
import json
import runpy
import secrets
import shutil
import tempfile
import uuid

from local_store import BASE, audit, configure, endpoint, postgres, sql


def together(jobs):
    barrier = Barrier(len(jobs))

    def run(job):
        barrier.wait(timeout=8)
        return job()

    with ThreadPoolExecutor(len(jobs)) as pool:
        return list(pool.map(run, jobs))


def wardrobe_race(request, a, b):
    def read(token):
        return request("album", token=token, action="index")

    blank = [0] * 11
    first = [1, 2, 11, 1, 2, 0, 11, 0, 0, 0, 7]
    second = [8, 4, 8, 3, 4, 0, 6, 0, 0, 0, 2]
    plain = read(a)
    assert plain["outfit"] == blank and plain["outfit_revision"] == 0

    def save(token, look):
        return request("album", token=token, action="outfit", info=look, version=0)

    # Two windows changing one profile plus an edit by its partner. A
    # concurrent key change must not overwrite either player's clothing.
    x, y, other, keys = together([
        lambda: save(a, first), lambda: save(a, second), lambda: save(b, second),
        lambda: request("album", token=a, action="controls", info={"photo": 77}),
    ])
    assert keys == {"ok": True}
    assert other == {"ok": True, "outfit": second, "outfit_revision": 1}
    assert sum(reply.get("ok") is True for reply in (x, y)) == 1
    winner, stale = (x, y) if x.get("ok") else (y, x)
    expected = first if x.get("ok") else second
    assert winner == {"ok": True, "outfit": expected, "outfit_revision": 1}
    assert stale == {"error": "conflict", "outfit": expected, "outfit_revision": 1}
    assert read(a) == dict(plain, outfit=expected, outfit_revision=1, controls={"photo": 77})
    assert read(b) == dict(plain, outfit=second, outfit_revision=1)
    print("PASS two competing outfits, partner save and hotkey update, no lost edits")
    return read(a), read(b)


def exercise(server, stage):
    url = configure(stage, server)
    folder = stage / "tests"
    folder.mkdir()
    script = folder / "cloud_api.py"
    shutil.copyfile(BASE / "tests" / script.name, script)
    api = runpy.run_path(str(script))
    assert api["URL"] == url and api["KEY"] == server.key
    request, submit = api["request"], api["submit"]
    a, b = [api["session"]("race_" + secrets.token_hex(4), secrets.token_hex(10), True)
            for _ in range(2)]
    town = api["connect"](a, b)
    assert town["cash"] == town["count"] == 0

    looks = wardrobe_race(request, a, b)

    def entry(event, state=None, close=False):
        return dict(token=town["token"], lease=town["lease"], town=town["town"],
                    request=str(uuid.uuid4()), revision=town["revision"], close=close,
                    state=deepcopy(town["state"] if state is None else state), event=event)

    def post(args):
        return request("commit", **args)

    def duplicate(args):
        receipts = together([lambda: post(args)] * 6)
        assert "error" not in receipts[0] and receipts == [receipts[0]] * 6
        return receipts[0]

    def save(receipt, args):
        assert receipt["revision"] == town["revision"] + 1
        assert receipt["count"] == town["count"] + len(receipt["rows"])
        town.update(state=args["state"], revision=receipt["revision"],
                    count=receipt["count"], cash=receipt["cash"])
        town["rows"][:0] = receipt["rows"]

    submit(town, dict(kind="begin", id=3))
    payout = entry(dict(kind="job", id=3, by=1, seconds=660))
    save(duplicate(payout), payout)
    assert (town["cash"], town["count"]) == (2625, 1)

    def purchase(index):
        state = deepcopy(town["state"])
        if index:
            state["plot"].update(wings=2, rev=1)
            return entry(dict(kind="wing", by=1, id=2), state)
        state.update(garage=[26, 4, 1], vehicle_colors={"4": 6, "1": 10})
        return entry(dict(kind="vehicle", by=0, id=4), state)

    # Each fits, but the two would cost 3,200 coins out of 2,625.
    orders = [purchase(0), purchase(1)]
    replies = together([lambda: post(orders[0]), lambda: post(orders[1])])
    winners = [i for i, x in enumerate(replies) if "error" not in x]
    assert len(winners) == 1
    winner = winners[0]
    assert replies[1-winner] == {"error": "stale"}
    save(replies[winner], orders[winner])
    assert post(purchase(1-winner)) == {"error": "funds"}
    assert post(orders[winner]) == replies[winner]
    assert town["cash"] == 2625 - [1400, 1800][winner] and town["count"] == 2
    assert town["rows"][0][1] == winner and post(payout) == {"error": "stale"}
    print("PASS contested 1400 and 1800 purchase, one approval, one stale and insufficient funds on retry")
    for mode in (0, 1, 2):
        before = town["cash"]
        wager = entry(dict(kind="fair", id=mode, choice=0, stake=10, by=mode % 2))
        save(duplicate(wager), wager)
        assert abs(before - town["cash"]) == 10
    for i in range(16):
        town["state"]["village_seconds"] = 1799.5 + i * 100
        submit(town, {})
    closing = entry({}, close=True)
    save(duplicate(closing), closing)
    assert post(dict(closing, request=str(uuid.uuid4()))) == {"error": "stale"}
    reverse = api["connect"](b, a)
    assert reverse["state"] == town["state"] and reverse["cash"] == town["cash"]
    assert len(reverse["rows"]) == town["count"]
    for x, y in zip(reverse["rows"], town["rows"]):
        assert x[1] != y[1] and x[2:] == y[2:]
    assert tuple(request("album", token=t, action="index") for t in (a, b)) == looks
    submit(reverse, {}, close=True)
    history = sql(server.container, "select count(*),count(distinct revision) from hunny.backups;")
    assert history == "12|12", history
    remaining = sql(server.container, "select count(*) from hunny.daily d join hunny.wallets w "
                    "using(town) where d.entries=w.entries and d.coins=w.coins;")
    assert remaining == "1"
    print("PASS 6-way submissions of payout, 3 arcade games and exit, swapped roles, 12 snapshots and daily balance")


def main():
    if not __debug__:
        raise RuntimeError("Enable assertions")
    with tempfile.TemporaryDirectory(prefix="ch-race-") as tmp, postgres() as db:
        with endpoint(db, False) as server:
            exercise(server, Path(tmp))
        audit(db)
    print("PASS clean isolated race")


if __name__ == "__main__":
    main()
