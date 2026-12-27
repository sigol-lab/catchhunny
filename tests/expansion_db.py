"""Check the expansion against volatile local data only. No hosted requests."""
from __future__ import annotations

import base64
import json
import runpy
import secrets
import shutil
import tempfile
import uuid
from copy import deepcopy
from pathlib import Path

from local_store import BASE, audit, configure, endpoint, postgres, sql
from store_race import together


def exercise(server, stage):
    url = configure(stage, server)
    folder = stage / "tests"
    folder.mkdir()
    script = folder / "cloud_api.py"
    shutil.copyfile(BASE / "tests" / script.name, script)
    api = runpy.run_path(str(script))
    assert api["URL"] == url and api["KEY"] == server.key
    request, submit = api["request"], api["submit"]
    a, b = [api["session"]("town_" + secrets.token_hex(5), secrets.token_hex(12), True)
            for _ in range(2)]
    # 1.2 ignores the offer edition. The old pair must not take a lease.
    challenge = request("offer", token=a)["challenge"]
    ticket = request("accept", token=b, challenge=challenge)["ticket"]
    for tag in ("", "19:", "21:"):
        assert request("open", token=a, challenge=challenge, ticket=tag+ticket,
                       lease=secrets.token_hex(32), existing="") == {"error":"version"}
    print("PASS obsolete and unknown clients cannot open a shared save", flush=True)
    g = api["connect"](a, b)
    assert g["edition"] >= 18 and not g["cash"] and "life" not in g["state"]
    s = g["state"]
    seed = {"seen": 1, "rev": 1}
    s.update(life=seed)
    submit(g, {})
    for k in (None, [], {"rev": -1}, {"rev": 2, "seen": 0}, dict(seed, last=0),
              dict(seed, aids=[1] * 10), dict(seed, aids="bad")):
        submit(g, {}, state=dict(s, life=k), fail="inventory")
    names = json.loads(next(x.split(":=", 1)[1] for x in
           (BASE / "village/helping.gd").read_text("utf-8").splitlines() if x.startswith("const NAMES ")))
    for k in range(10):
        ev = dict(kind="help", by=k%2, id=k, slot=k, amount=999999)
        s.update(village_seconds=k*320+31+(429 if k == 6 else 155))
        # Claiming an unrelated slot, editing progress without payment, and
        # replaying it after a successful response are all different failures.
        submit(g, ev, fail="inventory")
        s["life"].update(last=k, rev=k+2, aids=[int(j <= k) for j in range(10)])
        submit(g, {}, fail="inventory")
        submit(g, dict(ev, slot=k+1), fail="window")
        submit(g, ev, state=dict(s, village_seconds=31+320*k+433), fail="window")
        if k == 2:
            args = dict(token=a, lease=g["lease"], town=g["town"], revision=g["revision"],
                        close=False, state=deepcopy(s), event=ev)
            entries = [dict(args, request=str(uuid.uuid4())) for _ in range(4)]
            receipts = together([lambda e=e: request("commit", **e) for e in entries])
            assert [r.get("error") for r in receipts].count("stale") == 3
            r, = [r for r in receipts if "revision" in r]
            g.update(revision=r["revision"], cash=r["cash"], count=r["count"])
            g["rows"][:0] = r["rows"]
        else:
            submit(g, ev, duplicate=True)
        assert g["count"] == k+1 and g["rows"][0][1:4] == [k%2, "이웃 돕기 · "+names[k], 90+10*k]
        submit(g, ev, fail="inventory")
    assert g["cash"] == 1350
    assert g["edition"] >= 15
    floors = [[-1, 4, 6, 7, 1, 6], [0, 1, 3, 7, 0, 2], [1, 3, 2, 0, 1, 1]]
    world = dict(s["life"], rev=15, fish=65, dishes=4, datebook=8256,
                 camp=[[], [-447, 1960]], house={"v": 1, "r": floors})
    s.update(life=world)
    submit(g, {}, duplicate=True)
    for wrong in ({"fish": 1}, {"dishes": -1}, {"dishes": 64}, {"datebook": 1.19},
                  {"camp": [[], [2988, -43]]}, {"camp": [None, [1, 2]]},
                  {"house": {}}, {"house": {"v": 1, "r": []}},
                  {"house": {"v": 2, "r": floors+[floors[0]]}},
                  {"house": {"v": 2, "r": [[1, 1, 3, 7, 0, 1]]}},
                  {"house": {"v": 2, "r": [[0, 2, 1, 3, 2, 0], [0, 2, 2, 4, 0, 3]]}}):
        submit(g, {}, state=dict(s, life=dict(world, **wrong)), fail="inventory")
    world.update(rev=16, house={"v": 2, "r": floors+[[0, 6, 3, 8, 0, 2]]})
    submit(g, {})
    print("PASS fish, recipes, camps, connected levels and conflicting wall keys", flush=True)
    assert g["edition"] >= 16
    pets = [[3, "보리", 7, 3], [1, "가을 2", 4, 2], [14, "밤", 2, 2], [15, "토리", 1, 2], [16, "Row 4", 0, 0]]
    world.update(rev=17, pets={"v": 1, "r": pets})
    submit(g, {}, duplicate=True)
    for broken in ([], [1, "보리", 7, 3], [6, "보리", 7, 3], [3, "", 7, 3], [3, "시/도", 7, 3],
                   [3, "LongLongLong", 7, 3], [3, "콩", 8, 0], [3, "간식", 0, 4], [3, 3, 2, 1]):
        other = dict(world, pets={"v": 2, "r": [broken, *pets[1:]]})
        submit(g, {}, state=dict(s, life=other), fail="inventory")
    submit(g, {}, state=dict(s, life=dict(world, pets={"v": 1, "r": [[3,"보리",1,1], *pets[1:]]})), fail="inventory")
    world.update(rev=18, pets={"v": 2, "r": [[3,"밤톨",2,0], *pets[1:]]})
    submit(g, {})
    print("PASS 5 pet identities, UTF-8 names, outfits, beds and stale updates", flush=True)
    assert g["edition"] >= 17
    stock = [0]*8
    market = dict(v=0, n=0, w=[], s=stock, sold=0)
    world["market"] = market
    submit(g, {}, fail="market")
    def transaction(cmd, code, amount=0, both=False):
        market["v"] += 1
        world["rev"] += 1
        evt = dict(kind="register" if cmd=="keep" else "motor", id=code, by=market["v"] % 2, cmd=cmd, amount=999999)
        before = g["cash"]
        submit(g, {}, fail="market")
        receipt = submit(g, evt, duplicate=both)
        assert receipt["cash"] == before+amount, (evt, receipt, before, amount)
        if amount:
            assert receipt["rows"][0][3:] == [amount, before+amount]
        else:
            assert receipt["rows"] == []
        submit(g, evt, fail="market")
    market.update(n=1, w=[0,158,85,0])
    submit(g, dict(kind="motor",cmd="buy",id=1),fail="market")
    transaction("buy",0,-158,True)
    market.update(w=[])
    stock[:] = [0,1,0,1,0,1,0,1]
    transaction("strip",0)
    market.update(n=2, w=[3,376,181,0])
    transaction("buy",3,-376)
    market["w"][3] = 1
    transaction("peek",0)
    for j, fee in ((0,41),(2,23),(4,27),(5,0),(7,0)):
        market["w"][2] &= ~(1<<j)
        if not fee:
            stock[j] -= 1
        transaction("fix",j,-fee)
    market.update(w=[],sold=1)
    transaction("sell",0,793,True)
    market.update(n=3,w=[6,436,125,0])
    transaction("buy",6,-436)
    market["w"][3]=1
    transaction("peek",0)
    for j, fee in ((0,41),(2,23),(3,0),(4,27),(5,12),(6,36)):
        market["w"][2] &= ~(1<<j)
        if not fee:
            stock[j] -= 1
        transaction("fix",j,-fee)
    market.update(w=[])
    s["garage"][0] |= (1<<16)
    transaction("keep",16,0,True)
    row = [3,2,2,1,3,2,1,1,3,2,0,"바다17"]
    for wrong in ({"17": row}, {"16":row[:-1]}, {"16":row[:-1]+["!!"]}, {"16":row[:10]+[1,""]}):
        submit(g, {}, state=dict(s,life=dict(world,trims=wrong,tune_v=1)),fail="inventory")
    world.update(tune_v=1,trims={"16":row})
    submit(g, {})
    submit(g, {}, state=dict(s,life=dict(world,trims={})),fail="inventory")
    print("PASS lot reserve, donor parts transfer, repeated sale receipt, ownership and fittings", flush=True)
    world["travel"] = (1 << 6) | (1 << 20)
    submit(g, {})
    for mask in (0,1,-1,1 << 21,"64",False,[1],None,104.6):
        submit(g, {}, state=dict(s,life=dict(world,travel=mask)), fail="inventory")
    world["travel"] = (1 << 21)-1
    submit(g, {})
    print("PASS 21 shared passport stamps, monotonic restoration", flush=True)
    assert g["edition"]>=20
    bare = dict(flags=15,v=0,r=[],skin=[2,0,6,4,1])
    world["isle"] = bare
    submit(g, {}, duplicate=True)
    def check_invalid(why="inventory", **bad):
        submit(g, {}, state=dict(s,life=dict(world,isle=bad)),fail=why)
    for wrong in ({"flags":31},{"flags":3},{"flags":-1},{"flags":4096},{"flags":4093},{"v":1},
                  {"r":[[0,1,1,0]]},{"r":None},{"skin":[1]*5},{"flags":"15"},{"q":1}):
        check_invalid(**dict(bare,**wrong))
    plan = dict(bare,flags=47,v=1)
    check_invalid("cottage",**plan)
    cash = g["cash"]
    submit(g, dict(kind="begin",id=64))
    check_invalid("cottage",**plan)
    submit(g, dict(kind="job",id=64,by=1,seconds=970),duplicate=True)
    assert g["cash"]==cash+7100 and g["rows"][0][2].startswith("달조개섬 첫 입주")
    world["isle"]=plan
    submit(g, {}, duplicate=True)
    full = [[i,35-i,i%4,i%7] for i in range(36)]
    for wrong in ({"v":0},{"v":True},{"v":-1},{"v":2,"flags":63},{"flags":15},
                  {"v":2,"r":[[0,36,0,0]]},{"v":2,"skin":[0,1,2,3,7]},
                  {"v":2,"skin":[0,1,2,3,"1"]},{"v":2,"skin":None},{"v":2,"r":[[0,1,2,3.1]]},
                  {"v":2,"r":[full[35],full[35]]},{"v":2,"r":full+[full[0]]},{"r":full},
                  {"v":2,"r":[[0,0,4,6]]},{"v":2,"r":[[0,1,1,0,1]]},{"v":2,"r":[[0,0,1,None]]}):
        check_invalid(**dict(plan,**wrong))
    plan.update(v=2,r=full,flags=4095,skin=[0,2,4,6,1])
    submit(g, {},duplicate=True)
    submit(g, dict(kind="job",id=64,by=0,seconds=0),fail="job")
    submit(g, {},state=dict(s,life={k:v for k,v in world.items() if k!="isle"}),fail="inventory")
    check_invalid(**dict(plan,flags=2047))
    print("PASS island salary, locked cottage, 36 distinct cells, stale edit and 12 memory bits",flush=True)
    def album(owner, action, **kw):
        return request("album", token=owner, action=action, **kw)
    c = api["session"]("wall_" + secrets.token_hex(5), secrets.token_hex(12), True)
    assert album(c,"board").get("error")=="room"
    assert album(a,"index")["automatic"] is False
    board = album(a, "board")
    assert not board["own"] and not board["peer"]
    tag = {"room":board["room"]}
    assert album(b,"board")["left"]!=board["left"]
    ids = [str(uuid.uuid4()) for _ in range(3)]
    frames = []
    for i, who in enumerate([a,b,a]):
        # Opaque byte fixtures. The packaged GPU test verifies real WebP.
        frames.append(base64.b64encode(b"RIFF"+bytes(4)+b"WEBP"+bytes([i])*24).decode("ascii"))
        rec = dict(date="2026-12-27 12:30:00",unix=5,memo="private",job="walk",captured_at="now",
                   captured_unix=5,frame="day")
        assert album(who,"capture",id=ids[i],info=rec,image=frames[i])=={"version":1}
    assert album(a,"print",id=ids[1],info=tag,version=0)["error"]=="missing"
    assert album(a,"print",id=ids[0],info={"room":str(uuid.uuid4())},version=0)["error"]=="room"
    assert album(b,"viewprint",version=0,info=dict(tag,mine=False))["error"]=="changed"
    assert album(a,"print",id=ids[0],info=tag,version=0)["mine_v"]==1
    assert album(a,"print",id=ids[2],info=tag,version=0)["error"]=="conflict"
    assert album(b,"print",id=ids[1],info=tag,version=0)["mine_v"]==1
    assert album(b,"fetch",id=ids[0])["error"]=="missing"
    assert ids[0] not in str(album(b,"board"))
    assert album(b,"viewprint",version=1,id=ids[2],info=dict(tag,mine=False))["error"]=="invalid"
    assert album(b,"viewprint",version=1,info=dict(tag,mine=False))=={"version":1,"image":frames[0]}
    assert album(c,"viewprint",version=1,info=dict(tag,mine=False))["error"]=="room"
    assert album(b,"print",info=tag,version=1)["own"] is None
    assert album(a,"viewprint",version=1,info=dict(tag,mine=False))["error"]=="changed"
    assert not album(a,"board")["peer"]
    print("PASS revocable single-photo share, no gallery ID/notes, uninvited account and stale view rejected",flush=True)
    assert g["edition"]>=19
    diary = {"n":[2,3,1,291,4,1], "f":[1]*7+[0]*3, "m":[0,5961]+[0]*23, "g":1}
    world["diary"] = diary
    submit(g, {}, duplicate=True)
    for wrong in ({"n":[2,3,1,291,3,1]}, {"f":[0]*10}, {"g":0}, {"g":63}, {"m":[1]*25},
                 {"m":[2]*26}, {"m":None}, {"n":[2,3,1,291,25,1]}, {"f":[4000]*10},
                 {"g":"1"}, {"n":[2.2,3,1,291,4,1]}, {"i":1}, {"f":[1]*7+[True]*3}):
        submit(g, {}, state=dict(s,life=dict(world,diary=dict(diary,**wrong))),fail="inventory")
    diary["m"][1] += 11
    diary["n"][3:] = [297,2,1]
    submit(g, {})
    print("PASS diary monotone mileage, estimate, earned gifts, immutable first day",flush=True)
    submit(g, {}, close=True)
    assert album(a,"board")["error"]=="room"
    back = api["connect"](b, a)
    reverse = album(b,"board")
    assert reverse["room"]!=tag["room"] and reverse["peer"] and not reverse["own"]
    assert album(a,"print",info=tag,version=1)["error"]=="room"
    assert album(b,"viewprint",version=1,info={"room":reverse["room"],"mine":False})["image"]==frames[0]
    assert album(a,"remove",id=ids[0],version=1)["ok"]
    assert not album(b,"board")["peer"]
    assert album(b,"viewprint",version=1,info={"room":reverse["room"],"mine":False})["error"]=="changed"
    print("PASS swapped seats and removal cascade to hanging print",flush=True)
    assert back["state"] == s and back["cash"] == g["cash"] and back["count"] == g["count"]
    assert all(r[1] != prev[1] and r[2:] == prev[2:] for r, prev in zip(back["rows"], g["rows"]))
    print("PASS 10 roadside incidents, concurrent award, late delivery, stale replays, role reversal", flush=True)
    submit(back, {}, close=True)


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Enable assertions")
    with tempfile.TemporaryDirectory(prefix="ch-town-") as tmp, postgres() as db:
        assert sql(db,(BASE / "tests" / "outfit_account.sql").read_text("utf-8")).startswith("PASS outfit validation")
        print("PASS six wardrobe slots, no peer edits, fresh automatic photo choice, malformed controls",flush=True)
        with endpoint(db, False) as server:
            exercise(server, Path(tmp))
        audit(db)
