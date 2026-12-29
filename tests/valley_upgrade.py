"""Upgrade rehearsal for an archived 3.0 source tree and a packaged 4.0 client.
Requires local postgres:17-alpine. The pair and HTTP gateway stay on localhost.
All project mutations land inside a new temporary directory.
"""
import argparse
import os
from pathlib import Path
import runpy
import secrets
import shutil
import tempfile
from unittest.mock import patch

from local_store import BASE, audit, configure, endpoint, postgres, sql


def snapshot(db):
    # Include full ledger and gameplay columns, not a row count only.
    return sql(db, """
        select jsonb_build_array(
            (select jsonb_agg(to_jsonb(t)) from hunny.towns t),
            (select jsonb_agg(to_jsonb(w)) from hunny.wallets w),
            (select jsonb_agg(to_jsonb(l) order by to_jsonb(l)) from hunny.ledger l),
            (select jsonb_agg(to_jsonb(b) order by to_jsonb(b)) from hunny.backups b),
            (select jsonb_agg(to_jsonb(d) order by to_jsonb(d)) from hunny.daily d));
    """)


def run(previous, package):
    assert 'config/version="3.0' in (previous / "project.godot").read_text("utf-8")
    assert 'config/version="4.0' in (package / "project.godot").read_text("utf-8")
    assert (package / "runtime/python.exe").is_file()
    names = ["qa_" + secrets.token_hex(5) for _ in range(2)]
    secret = secrets.token_hex(18)
    with tempfile.TemporaryDirectory(prefix="ch-transition-") as root, postgres(previous / "database") as db:
        with endpoint(db, False) as local:
            old, new = Path(root) / "before", Path(root) / "after"
            shutil.copytree(package, new)
            # Copy only the archived game directories, never player data.
            old.mkdir()
            for f in previous.iterdir():
                if f.suffix in {".gd", ".tscn", ".godot"} and f.is_file():
                    shutil.copy2(f, old / f.name)
            for folder in ("assets", "home", "village", "jobs", "net", "tools", "sounds", "tests"):
                shutil.copytree(previous / folder, old / folder)
            shutil.copytree(new / "runtime", old / "runtime")
            shutil.copy2(new / "Godot.exe", old / "Godot.exe")
            for stage in (old, new):
                project = stage / "project.godot"
                src = project.read_text("utf-8")
                assert 'config/name="Catch hunny"' in src
                project.write_text(src.replace('config/name="Catch hunny"',
                                   'config/name="Catch hunny QA (' + secrets.token_hex(8) + ')"'), "utf-8")
                assert configure(stage, local).startswith("http://127.0.0.1:")

            def open_room(stage, swap, create, *opts):
                source = old if stage == old else BASE
                pair = runpy.run_path(str(source / "tests/cloud_pair.py"))["pair"]
                with patch.dict(os.environ, CH_TEST_PROJECT=str(stage), CH_TEST_WALL="loopback",
                                NO_PROXY="127.0.0.1,localhost"):
                    pair(stage / "Godot.exe", names, secret, swap, create=create, extra=opts)
                assert sql(db, "select count(*) from hunny.sessions;") == "0"
                assert sql(db, "select coins,entries from hunny.wallets;") == "2535|2"

            open_room(old, False, True)
            open_room(new, True, False, "--before-upgrade")
            print("PASS 3.0 town to new clients before schema update, both hosts and two ledger entries")
            audit(db)
            original = snapshot(db)
            # Apply the same schema twice, as after a deployment retry.
            for _ in range(2):
                sql(db, "begin;\n" + (BASE / "database/game.sql").read_text("utf-8") + "\ncommit;")
                assert snapshot(db) == original
                audit(db)
            print("PASS upgrade replay kept town, wallet, ledger, backups and daily saves byte-identical")
            open_room(new, True, False, "--after-upgrade")
            assert sql(db, "select state#>>'{life,commons,v}' from hunny.towns;") == "1"
            open_room(new, False, False, "--read-upgrade")
            audit(db)
            print("PASS new activity persisted on migrated town and original seats, coins and calendar preserved")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("previous", type=Path)
    p.add_argument("package", type=Path)
    a = p.parse_args()
    if not __debug__:
        p.error("enable assertions")
    run(a.previous.resolve(), a.package.resolve())
