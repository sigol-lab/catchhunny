"""Check the expansion against volatile local data only. No hosted requests."""
from __future__ import annotations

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
    g = api["connect"](a, b)
    assert g["edition"] >= 13 and not g["cash"] and "life" not in g["state"]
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
    submit(g, {}, close=True)
    back = api["connect"](b, a)
    assert back["state"] == s and back["cash"] == g["cash"] and back["count"] == g["count"]
    assert all(r[1] != prev[1] and r[2:] == prev[2:] for r, prev in zip(back["rows"], g["rows"]))
    print("PASS 10 roadside incidents, concurrent award, late delivery, stale replays, role reversal", flush=True)
    submit(back, {}, close=True)


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Enable assertions")
    with tempfile.TemporaryDirectory(prefix="ch-town-") as tmp, postgres() as db:
        with endpoint(db, False) as server:
            exercise(server, Path(tmp))
        audit(db)
