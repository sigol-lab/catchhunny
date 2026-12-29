"""4.0 town, two photos and a paid purchase, then 5.0 clients on both schemas.
Only uses the disposable PostgreSQL and the loopback fixture from local_store.
"""
import argparse
from pathlib import Path
import os
import runpy
import secrets
import shutil
import tempfile
import uuid
from unittest.mock import patch
from local_store import BASE, audit, configure, endpoint, postgres, sql
from valley_upgrade import snapshot


def archive(db):
    return sql(db, """
        select jsonb_build_array(
            (select jsonb_agg(to_jsonb(m) order by picture) from hunny.memories m),
            (select jsonb_agg(to_jsonb(p) order by owner_id) from hunny.preferences p),
            (select jsonb_agg(to_jsonb(l) order by to_jsonb(l)) from hunny.ledger l));
    """)


def photos(db, stage, server, names, secret):
    script = stage / "tests" / "cloud_api.py"
    shutil.copyfile(BASE / "tests" / script.name, script)
    api = runpy.run_path(str(script))
    assert api["URL"].startswith("http://127.0.0.1:") and api["KEY"] == server.key
    for i, who in enumerate(names):
        token = api["session"](who, secret)
        photo = str(uuid.uuid4())
        info = dict(job="함께 여행", date="2028-02-29 13:07:40", unix=1, memo="강가"+str(i), frame="햇살",
                    captured_at="2028-02-29 13:07:40", captured_unix=1, location="마을 광장",
                    season=2, sticker=2+i, favorite=bool(i))
        # One pixel offline fixture also used by database/verify_album.sql.
        img = "UklGRiIAAABXRUJQVlA4IBYAAAAwAQCdASoBAAEAAUAmJaQAA3AA/v89WAAAAA=="
        assert api["request"]("album", token=token, action="capture", id=photo,
                              info=info, version=None, image=img) == {"version":1}
        assert api["request"]("session", token=token, logout=True) == {"ok":True}
    assert sql(db,"select count(*),count(distinct owner_id) from hunny.memories;") == "2|2"


def run(previous, package):
    assert 'config/version="4.0.' in (previous / "project.godot").read_text("utf-8")
    assert 'config/version="5.0.' in (package / "project.godot").read_text("utf-8")
    names = ["qa_" + secrets.token_hex(5) for _ in range(2)]
    secret = secrets.token_hex(18)
    with tempfile.TemporaryDirectory(prefix="ch-star-upgrade-") as tmp, postgres(previous / "database") as db:
        with endpoint(db, False) as local:
            old, new = Path(tmp)/"before", Path(tmp)/"after"
            shutil.copytree(package, new)
            old.mkdir()
            for f in previous.iterdir():
                if f.suffix in {".gd", ".tscn", ".godot"} and f.is_file():
                    shutil.copy2(f, old/f.name)
            for folder in ("assets","home","village","valley","jobs","net","tools","sounds","tests"):
                shutil.copytree(previous/folder, old/folder)
            shutil.copytree(new/"runtime",old/"runtime")
            shutil.copy2(new/"Godot.exe", old/"Godot.exe")
            for stage in (old, new):
                project = stage/"project.godot"
                src = project.read_text("utf8")
                assert 'config/name="Catch hunny"' in src
                project.write_text(src.replace('config/name="Catch hunny"',
                    'config/name="Catch hunny QA ('+secrets.token_hex(8)+')"'),"utf8")
                assert configure(stage,local).startswith("http://127.0.0.1:")

            def room(stage,swap,create,*opts):
                source = old if stage==old else BASE
                pair = runpy.run_path(str(source/"tests/cloud_pair.py"))["pair"]
                with patch.dict(os.environ, CH_TEST_PROJECT=str(stage), CH_TEST_WALL="loopback",
                                NO_PROXY="127.0.0.1,localhost"):
                    pair(stage/"Godot.exe",names,secret,swap,create=create,extra=opts)
                assert sql(db,"select count(*) from hunny.sessions;") == "0"
                assert sql(db,"select coins,entries from hunny.wallets;") == "2535|2"

            room(old,False,True)
            photos(db,new,local,names,secret)
            prior = archive(db)
            room(new,True,False,"--before-star")
            assert archive(db)==prior
            original = snapshot(db)
            for _ in range(2):
                sql(db,"begin;\n"+(BASE/"database/game.sql").read_text("utf-8")+"\ncommit;")
                assert snapshot(db)==original and archive(db)==prior
                audit(db)
            print("PASS 4.0 repeated upgrade retained towns, wallets, backups, daily, ledger, two albums and preferences")
            room(new,True,False,"--after-star")
            assert sql(db,"select state#>>'{life,rail,bar}' from hunny.towns;") == "1"
            room(new,False,False,"--read-star")
            assert archive(db)==prior
            audit(db)
            print("PASS 5.0 rail change restored after switching back, no login leases or changed photographs")


if __name__=="__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("previous",type=Path)
    p.add_argument("package",type=Path)
    a = p.parse_args()
    if not __debug__: p.error("enable assertions")
    run(a.previous.resolve(),a.package.resolve())
