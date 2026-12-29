"""Treasury, version compatibility, lost replies and restored towns. Only use
the temporary PostgreSQL instance, local RPC stub and generated accounts."""
import json
import runpy
import secrets
import shutil
import tempfile
from copy import deepcopy
from pathlib import Path

from local_store import BASE, audit, configure, endpoint, postgres, sql


def find(i, n=0):
    return [0, 0, (i+n) % 8, 0, n, -4420, -15700, 0, 0, 57]


def exercise(api):
    a, b = [api["session"]("valley_" + secrets.token_hex(5), secrets.token_hex(12), True) for _ in range(2)]
    join, send = api["connect"], api["submit"]
    g = join(a, b)
    assert g.get("valley") == 40 and g.get("edition") == 20 and g["cash"] == 0
    state = g["state"]
    life = state["life"] = dict(rev=0, seen=1)
    send(g, {})
    doc = life["finds"] = dict(seen=2, broken=0, rows=[find(i) for i in range(12)], v=0)
    item = doc["rows"][1]
    sale = dict(kind="valley", cmd="finds.sale", id=1, by=1)

    def save(event=None, dup=False):
        doc["v"] += 1
        life["rev"] += 1
        return send(g, event or {}, duplicate=dup)

    def reject(data, event=None):
        bad = deepcopy(state)
        bad["life"]["finds"] = dict(v=doc["v"]+1, rows=deepcopy(doc["rows"]), broken=doc["broken"], seen=doc["seen"])
        bad["life"]["finds"]["rows"][1] = data
        send(g, event or {}, state=bad, fail="valley")

    reject([4, 27, 1, 6]+item[4:], sale)
    reject([2, 27, 1, 0]+item[4:])
    save()
    send(g, {}, state=dict(state, life=dict(rev=3, seen=1)), fail="valley")
    reject([0, 0, 1, 0, 0, [], 0, 0, 0, 0])
    item[0] = 1
    save()
    reject([2, 27]+item[2:])
    for flag in (1, 2, 8, 16):
        item[1] |= flag
        if flag == 8:
            item[2] = 4
        if item[1] == 27:
            item[0] = 2
        save(dup=flag == 16)
    item[0] = 3
    item[5:7] = [107, -41]
    save()
    reject([4]+item[1:], sale)
    item[0] = 2
    save()
    reject(item[:3]+[6]+item[4:])
    for offer in (1, 2, 3, 5):
        item[3] = offer
        save()
    reject([4]+item[1:], dict(sale, id=3))
    reject([4]+item[1:])
    item[0] = 4
    save(dict(sale, price=9999999), dup=True)
    assert g["cash"] == 971 and g["rows"][0][1:] == [1, "고물상 · 나팔 축음기", 971, 971]
    send(g, sale, fail="valley")
    reject(find(1, 1))
    state["village_seconds"] = 2400
    item[:] = find(1, 1)
    save()
    send(g, {}, close=True)
    g = join(b, a)
    assert g["state"]["life"] == life and g["cash"] == 971 and g["rows"][0][1] == 0
    send(g, {}, close=True)
    print("PASS 3.1 previous save, 4 repairs, home, bid check, sale, retry, restock gate, wallet + host change", flush=True)


def axles(api):
    a, b = [api["session"]("atlas_" + secrets.token_hex(5), secrets.token_hex(12), True) for _ in range(2)]
    join, send = api["connect"], api["submit"]
    g = join(a, b)
    car = [11, 1, 8, 1 << 8, 2, 926, 810, 2, 228, 0, 187, 247, 228, 228]
    state = g["state"]
    life = state["life"] = {"rev": 1, "axles": {"v": 1, "t": [60600, -1200, 1571], "c": [car]}}
    send(g, {}, duplicate=True)
    for wrong in ([car, car], [car[:9]+[200]+car[10:]], [[1, 2]], None):
        doc = deepcopy(state)
        doc["life"]["axles"].update(v=2, c=wrong)
        send(g, {}, fail="valley", state=doc)
    send(g, {}, close=True)
    g = join(b, a)
    assert g["state"]["life"] == life and not g["cash"]
    send(g, {}, close=True)
    print("PASS 3.2 trailer, lost panel, pressure masks, ignition, malformed and duplicate cars, changed owner", flush=True)


def fresh(api, label, jobs=1):
    a, b = [api["session"](label + "_" + secrets.token_hex(5), secrets.token_hex(12), True) for _ in range(2)]
    g = api["connect"](a, b)
    for _ in range(jobs):
        api["submit"](g, dict(kind="begin", id=3))
        api["submit"](g, dict(kind="job", by=1, id=3, seconds=660))
    return g, a, b, api["submit"]


def campers(api):
    g, a, b, send = fresh(api, "homevan")
    state = g["state"]
    rows = [[0, 0, 0, 0, 0, 3, 0] for _ in range(3)]
    doc = dict(v=1, owned=2, active=-1, bay=-1, rooms=[[],[],[]], cars=rows, stay=-1)
    life = state["life"] = dict(rev=1, campers=doc)
    rows[1][0] = 1
    purchase = dict(kind="valley", cmd="campers.buy", id=1, by=0, price=-2000000)
    send(g, purchase, fail="inventory")
    state["garage"][0] |= 4
    send(g, dict(purchase, id=2), fail="valley")
    send(g, purchase, duplicate=True)
    assert g["cash"] == 1465 and g["rows"][0][1:] == [0, "캠핑카 · 염전 화물 밴", -1160, 1465]
    send(g, purchase, fail="valley")
    doc["v"] += 1
    rows[1][0] = 3
    send(g, {}, fail="valley")
    rows[1][0] = 2
    send(g, {})
    doc.update(v=3, active=1, bay=0)
    state["garage"][1] = 2
    rows[1] = [3, -600, 198, 24, 2, 0, 15]
    doc["rooms"][1] = [[1, 48, 115, 0, 0], [0, 43, 120, 0, 1]]
    send(g, {}, fail="valley")
    doc["rooms"][1][1][1:3] = [-62,5]
    send(g, {}, duplicate=True)
    send(g, {}, close=True)
    g = api["connect"](b, a)
    assert g["cash"] == 1465 and g["state"]["life"] == life and g["state"]["garage"] == state["garage"]
    send(g, {}, close=True)
    print("PASS 3.3 shell + chassis atomic purchase, invalid geometry, unpaid upgrade, switched host", flush=True)


def shops(api):
    g, a, b, send = fresh(api, "booth", 2)
    state = g["state"]
    stores = [[0,j,6,18,0,0,0,0,0,0,0,0] for j in range(4)]
    doc = dict(v=0, stores=stores, names=["볕 드는 오후","앵두의 가구점","농로 모터스","물빛 세차"], rooms=[[],[],[],[]])
    life = state["life"] = dict(rev=1, shops=doc)
    row = stores[1]

    def commit(verb="", k=1, failure=None):
        event = dict(kind="valley", cmd="shops."+verb, id=k, by=1, price=99999) if verb else {}
        doc["v"] += 1
        send(g, event, duplicate=not failure, fail=failure)
        if failure:
            doc["v"] -= 1

    row[0] = row[4] = 1
    commit(failure="valley")
    commit("buy")
    assert g["cash"] == 3600
    doc["names"][1] = "둘만의 나무"
    doc["rooms"][1] = [[3,100,110,0,1],[5,100,123,1,1]]
    commit(failure="valley")
    doc["rooms"][1].pop()
    row[2:4] = [20,4]
    row[10] = 1
    commit()
    row[5], row[11] = 6, 1
    commit("hire")
    commit("hire", failure="valley")
    row[6:9] = [1,-100,16540]
    commit("order")
    row[6:9] = [0,0,0]
    row[4] += 5
    commit(failure="valley")
    row[4] -= 1
    commit()
    row[4] -= 1
    row[9] += 1
    commit("sale",5,"valley")
    row[5] -= 1
    commit("sale",5)
    assert g["cash"] == 3600-153-235+151
    assert [r[3] for r in g["rows"][:4]] == [151,-235,-153,-1650]
    f = life["finds"] = dict(seen=2, broken=0, rows=[find(i) for i in range(12)], v=1)
    item = f["rows"][1]
    item[0] = 1
    send(g, {})
    for j, bits in enumerate([1, 3, 11, 27]):
        f["v"] += 1
        item[:2] = [2 if j==3 else 1, bits]
        send(g, {})
    f["v"] += 1
    item[0] = 5
    send(g, {})
    f["v"] += 1
    item[0] = 4
    send(g, dict(kind="valley",cmd="finds.sale",id=1,by=0), fail="valley")
    event = dict(kind="valley",cmd="finds.counter",id=1,by=0)
    send(g, event, duplicate=True)
    send(g, event, fail="valley")
    assert g["rows"][0][2:4] == ["가구점 · 나팔 축음기",979]
    send(g, {}, close=True)
    reopened = api["connect"](b, a)
    assert reopened["state"]["life"] == life and g["cash"] == reopened["cash"]
    send(reopened, {}, close=True)
    print("PASS 3.4 buy, Korean name, night, salary, one paid delivery, cash, staff, consignment, duplicate sale, host reversal", flush=True)


def rescue(api):
    g, a, b, send = fresh(api, "mend", 0)
    state = g["state"]
    life = state["life"] = {"rev": 1}
    doc = life["rescue"] = dict(v=1, event=1, won=0, rate=1, next=3600, id=7, lot=1, bits=0, loads=[[0,0,0] for _ in range(3)])
    prize = dict(kind="valley",cmd="rescue.clear",id=7,by=1,price=400000)
    send(g, {})
    copy = deepcopy(state)
    copy["life"]["rescue"].update(bits=15, v=2)
    send(g, {}, state=copy,fail="valley")
    copy["life"]["rescue"].update(id=-1,lot=-1,loads=[],won=1,bits=0)
    send(g, prize, state=copy,fail="valley")
    doc.update(v=2,bits=4)
    send(g, {})
    send(g, {}, close=True)
    g = api["connect"](b,a)
    assert g["state"]["life"] == life
    for mask in [6,7,15]:
        doc.update(v=doc["v"]+1,bits=mask)
        send(g, {},state=state)
    doc.update(v=6, id=-1,lot=-1,loads=[],won=1,bits=0)
    send(g, dict(prize,id=0),state=state,fail="valley")
    send(g, prize,state=state,duplicate=True)
    assert g["cash"] == 810 and g["rows"][0][2] == "긴급 복구 · 끊어진 도하교"
    send(g, prize,state=state,fail="valley")
    doc.update(v=7,event=2,lot=2,id=5,loads=[[1,0,1]]*3)
    send(g, {},state=state)
    doc.update(v=8,id=-1,lot=-1,loads=[],rate=0)
    send(g, {},state=state,close=True)
    assert g["cash"]==810
    print("PASS 3.5 partial bridge after switch, out-of-order boards, no skipped crossing, single receipt, cancellation",flush=True)


def trails(api):
    g, a, b, send = fresh(api, "ridge", 0)
    state = g["state"]
    doc = dict(v=1, visits=0, power=0, keys=0)
    life = state["life"] = dict(rev=1, trails=doc)
    for change in (dict(keys=1), dict(visits=512), dict(power=5), dict(power=8,visits=512), dict(visits=0.4)):
        send(g, {}, state=dict(state, life=dict(life, trails=dict(doc, **change))), fail="valley")
    for k in (1,0):
        claim = dict(kind="valley", cmd="trails.claim", id=k, by=k)
        doc["keys"] |= 1 << k
        send(g, claim, fail="valley")
        doc["keys"] ^= 1 << k
        doc["power"] |= 4 << k
        send(g, {}, duplicate=True)
        doc["v"] += 1
        doc["visits"] |= 1 << (9 if k else 4)
        send(g, {})
        doc["v"] += 1
        doc["keys"] |= 1 << k
        send(g, {}, fail="valley")
        send(g, claim, fail="inventory")
        state["garage"][0] |= 1 << (7 if k else 8)
        send(g, dict(claim,id=1-k), fail="valley")
        send(g, claim, duplicate=True)
        send(g, claim, fail="valley")
        doc["v"] += 1
    doc["visits"] |= 1
    send(g, {}, close=True)
    g = api["connect"](b, a)
    assert g["state"]["life"] == life and g["cash"] == 0 and g["state"]["garage"] == state["garage"]
    send(g, {}, close=True)
    print("PASS 3.7 hidden garage keys, double claim + switches, swapped host", flush=True)


def studio(api):
    import re
    g, a, b, send = fresh(api, "studio", 0)
    state = g["state"]
    text = (BASE / "valley" / "build_kit.gd").read_text(encoding="utf-8")
    sizes = re.findall(r'\["[^"]+",(\d+),(\d+),(\d+),"[0-9a-f]+"\]', text)
    assert len(sizes) == 160
    def row(i,k):
        return [i,k,0,-1050+110*(i%20),-920+151*(i//20),0,*map(int,sizes[k]),0]
    sheet = [row(i+1,i if i<160 else 63) for i in range(240)]
    doc = dict(v=1, next=241, rows=sheet, plans=[[],[],[]])
    life = state["life"] = dict(rev=1, studio=doc)
    send(g, {}, duplicate=True)
    doc["v"] += 1
    for bad in [sheet+[row(239,1)], sheet[:2]+[row(1,52)], [row(4,40),row(8,40)], [row(241,38)], [row(50,156)[:-1]]]:
        send(g, {}, state=dict(state, life=dict(life, studio=dict(doc, rows=bad))), fail="valley")
    for index,model,val in ((1,10,160),(2,40,1),(5,40,21),(6,11,961),(7,61,99),(8,6,5),(9,1,11),(4,42,0.1)):
        item = row(29,model)
        item[index] = val
        send(g, {}, state=dict(state, life=dict(life, studio=dict(doc,plans=[[],[item],[]]))), fail="valley")
    for i in range(3):
        another = [r[:-1]+[(r[0]+i)%11] for r in sheet]
        doc["plans"][i] = another
        send(g, {}, duplicate=True)
        doc["v"] += 1
    doc["rows"] = doc["plans"][1]
    send(g, dict(kind="valley", cmd="studio.load", by=1, id=1), fail="valley")
    send(g, {}, close=True)
    h = api["connect"](b, a)
    assert h["state"]["life"] == life and h["cash"] == 0
    send(h, {}, close=True)
    print("PASS 3.8 all 160 dimensions, 240 rows x four plans, duplicate IDs, host swap")


def routes(api):
    g, a, b, send = fresh(api, "route", 0)
    state = g["state"]
    life = state["life"] = dict(rev=1)
    r = [3,1,2,5,1,0,3,338,-1,0,-1,0,[[2,-109,418,-135,3142],[0,127,34,301,1]]]
    doc = life["routes"] = dict(v=1,n=1,wins=0,runs=[r,[]])
    send(g, {"kind":"save"})
    send(g, {"kind":"begin","id":3})
    done = {"kind":"job", "id":3, "by":1, "seconds":660}

    def update():
        doc["v"] += 1
        life["rev"] += 1

    def bad(row, event=None):
        data = dict(doc,runs=[row,doc["runs"][1]])
        send(g,event or {},state=dict(state,life=dict(life,routes=data)),fail="valley")

    send(g, done, fail="valley")
    update()
    bad([],done)
    for key, value in ((0,41),(1,2),(2,11),(3,1),(7,3),(8,0),(9,32),(12,[[16,0,0,0,0]]*2)):
        temp = deepcopy(r)
        temp[key] = value
        bad(temp)
    for col in range(5):
        temp = deepcopy(r)
        temp[12][0][col] = 1 if not col else 900000
        bad(temp)
    r[10] = 0
    r[11] = 2
    send(g, {}, duplicate=True)
    update()
    bad([],done)
    r[9] = 1
    send(g, {})
    update()
    bad(r[:9]+[0]+r[10:])
    doc["n"] = 2
    doc["runs"][1] = [4,2,3,1,2,1,3,344,1,0,-1,0,[[7,412,74,316,1012]]]
    send(g,{})
    update()
    r[9] = 3
    send(g, {}, close=True)
    g = api["connect"](b,a)
    assert g["state"]["life"]==life and g["cash"]==0
    g["state"] = state
    update()
    doc["wins"] = 1
    doc["runs"][0] = []
    send(g,{},fail="valley")
    send(g,dict(kind="job", id=4, by=0, seconds=60), fail="valley")
    send(g, done, duplicate=True)
    send(g,done,fail="job")
    assert g["cash"]==2625 and g["count"]==1
    update()
    doc["runs"][1] = []
    send(g, {}, close=True)
    print("PASS 3.9 separate tickets, altered cargo, early and duplicate settlement, host swap, other slot retained")


def commons(api):
    g, a, b, send = fresh(api, "commons", 1)
    state = g["state"]
    shops = [[0, i]+[0]*10 for i in range(6)]
    doc = dict(v=1, shops=shops, work=[0, 1], plots=[0,-1,-1],
               party=[-1,0,0,0,0,-1,0,-1], date=[0,0,0,0,0,0,-1],
               loads=[[630,32,916,3142] for i in range(3)], log=[], snap=[0]*16)
    life = state["life"] = dict(rev=1, commons=doc)
    r = shops[0]
    r[2] = 1
    sale = dict(kind="valley", cmd="commons.serve", id=0, by=1, price=77777)
    licence = dict(sale, cmd="commons.license", by=0)
    base = g["cash"]

    def save(event=None, **options):
        send(g, event or {}, **options)
        doc["v"] += 1
        life["rev"] += 1

    def bad(change, event=None):
        trial = deepcopy(state)
        change(trial["life"]["commons"])
        send(g, event or {}, state=trial, fail="valley")

    for key, value in (("log", [[2,0,0,0,0,0,0]]), ("log", [[1]*7]*97), ("plots", [5,0,-1]),
                       ("date", [366,1,1,0,1,1,0]), ("snap", [0]*15), ("x", 1),
                       ("party", [-1,0,0,1,1,0,0,74]), ("loads", [[0,0,0,3143]]*3)):
        bad(lambda rec: rec.update({key:value}))
    save()
    bad(lambda rec: rec["shops"][0].__setitem__(0,63))
    bad(lambda rec: rec["shops"][0].__setitem__(4,1), licence)
    for bit in (1,32,2,4,24):
        r[0] |= bit
        r[2] = 3
        save(duplicate=bit==1)
    doc["work"] = [-1,2]
    doc["log"] = [[1,0,0,0,2,1,2]]
    r[0] = 127
    r[3] = r[7] = 1
    save()
    bad(lambda rec: rec.update(plots=[1,-1,-1]))
    bad(lambda rec: rec["shops"][0].__setitem__(0,63))
    bad(lambda rec: rec["shops"][0].__setitem__(7,99))
    bad(lambda rec: rec.update(date=[1,1,1,0,1,1,0]))
    bad(lambda rec: rec.update(party=[0,2,7,0,0,-1,0,-1]))
    r[7:9] = [2,1]
    save()
    for ch, choice in enumerate([1,0], start=1):
        r[7] += 1
        r[9] = ch
        r[10] |= choice << (ch-1)
        save()
    bad(lambda rec: rec["shops"][0].__setitem__(slice(9,None),[3,5,1]))
    bad(lambda rec: rec["shops"][0].__setitem__(slice(5,8),[1,1,6]), sale)
    r[4] = 1
    r[7] = 5
    send(g,{},fail="valley")
    send(g,dict(licence,id=1),fail="valley")
    save(licence,duplicate=True)
    assert g["cash"] == base-185 and g["rows"][0][1:] == [0,"중고책 위탁 · 제휴",-185,base-185]
    send(g,licence,fail="valley")
    r[5:8] = [1,1,7]
    send(g,{},fail="valley")
    send(g,dict(sale,id=5),fail="valley")
    save(sale,duplicate=True)
    assert g["cash"] == base-89 and g["rows"][0][1:] == [1,"중고책 위탁 · 매출",96,base-89]
    bad(lambda rec: rec["shops"][0].__setitem__(slice(5,8),[2,1,9]),sale)
    bad(lambda rec: rec["shops"][0].__setitem__(slice(5,8),[0,0,7]))
    r[9:] = [3,5,1]
    r[7] = 8
    save()
    doc["party"] = [0,2,0,0,0,-1,0,-1]
    save()
    for mask in (2,6,7):
        doc["party"][2] = mask
        save()
    doc["party"] = [-1,2,0,1,1,0,2,0]
    r[7] += 1
    save()
    bad(lambda rec: rec.update(party=[-1,2,0,2,1,0,2,0]))
    doc["date"][0] = 1
    save()
    doc["date"] = [1,1,1,1,2,1,0]
    doc["log"].insert(0,[1,0,5,1,2,1,2])
    save(duplicate=True)
    bad(lambda rec: rec.update(date=[1,2,1,1,2,1,0]))
    doc["plots"][1] = 4
    doc["work"] = [3,3]
    shops[3][2] = 1
    send(g,{},close=True)
    g = api["connect"](b,a)
    assert g["state"]["life"]==life and g["cash"]==base-89
    g["state"] = state
    doc["v"] += 1
    life["rev"] += 1
    state["village_seconds"] = 2400
    r[5:8] = [2,2,11]
    save(sale,duplicate=True,close=True)
    assert g["cash"] == base+7
    print("PASS 4.0 district progression, 3 chapters, paid partner, daily sales, party, date and pending pallets after host swap")


def sample(cases):
    with tempfile.TemporaryDirectory(prefix="ch-field-") as tmp, postgres() as db:
        stage = Path(tmp)
        with endpoint(db, False) as server:
            url = configure(stage, server)
            (stage / "tests").mkdir()
            dest = stage / "tests" / "cloud_api.py"
            shutil.copyfile(BASE / "tests" / dest.name, dest)
            api = runpy.run_path(str(dest))
            assert api["URL"] == url and api["KEY"] == server.key
            for case in cases:
                case(api)
        audit(db)


def test():
    # Separate temporary clusters keep each sample within the unmodified
    # sign-up window without sharing an account, world or lease.
    sample((exercise, axles, campers, shops, rescue, trails))
    sample((studio, commons, routes,))


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Enable assertions")
    test()
