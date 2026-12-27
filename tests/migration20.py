"""Exercise the SQL upgrade and actual 1.2 and 2.0 Windows clients in isolation.

Use the unmodified 1.2 source tree as the old schema and driver. Both clients
are copied to temporary folders before changing their loopback settings.
"""
from __future__ import annotations

import argparse
import os
from pathlib import Path
import secrets
import tempfile
from unittest.mock import patch

import cloud_pair
from local_store import BASE, audit, endpoint, postgres, sql
from upgrade_pair import prepare


def snapshot(db):
    # No user material leaves this private session. Compare only the complete
    # list of persistent values that must survive a schema installation.
    return sql(db, """
select jsonb_build_object(
 'towns',(select jsonb_agg(jsonb_build_array(id,state,version,revision) order by id) from hunny.towns),
 'wallets',(select jsonb_agg(to_jsonb(w) order by town) from hunny.wallets w),
 'ledger',(select jsonb_agg(to_jsonb(e) order by to_jsonb(e)) from hunny.ledger e),
 'clothes',(select jsonb_agg(jsonb_build_array(outfit,outfit_revision) order by outfit) from hunny.preferences),
 'backups',(select count(*) from hunny.backups), 'days',(select count(*) from hunny.daily),
 'jobs',(select count(*) from hunny.jobs));
""")


def run(earlier: Path, old: Path, current: Path, cases):
    if 'config/version="1.2.0"' not in (earlier / "project.godot").read_text("utf8"):
        raise ValueError("Supply the 1.2.0 source directory")
    if "edition" in (earlier / "database/game.sql").read_text("utf8"):
        raise ValueError("Unmodified previous server expected")
    password = secrets.token_hex(15)
    people = {case: ["qa_" + secrets.token_hex(6) for _ in range(2)] for case in cases}
    script = "\n".join((BASE / "database" / path).read_text("utf8")
                       for path in ("game.sql", "prices.sql", "album.sql"))
    with tempfile.TemporaryDirectory(prefix="ch-migration-") as tmp, postgres(earlier / "database") as db:
        audit(db)
        with endpoint(db, False) as server:
            before = prepare(old, Path(tmp) / "before", server, "1.2.0")
            after = prepare(current, Path(tmp) / "after", server, "2.0.0")

            def enter(case, first, declined=False):
                flags = [] if case == "basic" else ["--" + case]
                if not first and case == "dealer":
                    flags.append("--old-pair")
                if declined:
                    flags = ["--old-backend"]
                src = earlier if first else BASE
                stage = before if first else after
                print("Opening", case, "1.2" if first else "2.0", "before update" if declined else "", flush=True)
                with patch.object(cloud_pair, "ROOT", src), patch.dict(os.environ, CH_TEST_PROJECT=str(stage),
                        CH_TEST_WALL="", NO_PROXY="127.0.0.1,localhost"):
                    cloud_pair.pair(stage / "Godot.exe", people[case], password,
                                    not first, first, False, flags)
                audit(db)

            for case in cases:
                enter(case, True)
            baseline = snapshot(db)
            calls = (server.calls["open"], server.calls["commit"])
            enter(cases[0], False, True)
            assert snapshot(db) == baseline and calls == (server.calls["open"], server.calls["commit"])
            for i in range(2):
                sql(db, "begin;\n" + script + "\ncommit;\n")
                assert snapshot(db) == baseline
                audit(db)
                print("PASS idempotent migration without changing prior save or wallet", i + 1, flush=True)
            for case in cases:
                enter(case, False)
            # A second old install on both PCs must not downgrade the save.
            # Use real 1.2 room code, login, ticket and UI against the new SQL.
            updated = snapshot(db)
            opens, saves = server.calls["open"], server.calls["commit"]
            with patch.dict(os.environ, CH_TEST_PROJECT=str(before), CH_TEST_WALL="",
                            NO_PROXY="127.0.0.1,localhost"):
                cloud_pair.pair(before / "Godot.exe", people[cases[-1]], password,
                                False, False, False, ["--old-client"])
            assert server.calls["open"] == opens + 1 and server.calls["commit"] == saves
            assert snapshot(db) == updated
            assert sql(db, "select count(*) from hunny.towns where expires > now()") == "0"
            assert sql(db, "select count(*) from hunny.sessions") == "0"
            assert sql(db, "select count(*) from hunny.towns") == str(len(cases))
            print("PASS 1.2 then 2.0 with new hosts", ", ".join(cases), flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("previous", type=Path)
    parser.add_argument("current", type=Path)
    parser.add_argument("--cases", nargs="+", choices=("basic", "parallel", "wardrobe", "dealer", "living"),
                        default=["basic", "parallel", "wardrobe", "dealer", "living"])
    args = parser.parse_args()
    if not __debug__ or len(args.cases) != len(set(args.cases)):
        parser.error("Enable assertions and name each scenario only once")
    run(args.source.resolve(), args.previous.resolve(), args.current.resolve(), args.cases)
