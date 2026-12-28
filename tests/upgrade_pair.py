"""Open an earlier town or profile on disposable local PostgreSQL.

Use unpacked Windows packages. Each session runs the same build on both
peers. The two project copies share only a loopback test endpoint. No
online credentials or pre-existing town are needed.
"""
from __future__ import annotations

import argparse
import os
import re
from pathlib import Path
import secrets
import shutil
import tempfile
from unittest.mock import patch

from cloud_pair import pair
from local_store import audit, configure, endpoint, postgres


def prepare(source: Path, folder: Path, server, expected: str) -> Path:
    config = (source / "project.godot").read_text("utf8")
    if f'config/version="{expected}"' not in config or 'config/name="Catch hunny"' not in config:
        raise ValueError(f"Expected Catch hunny {expected}")
    if not all((source / path).is_file() for path in ("Godot.exe", "runtime/pythonw.exe", "net/service.gd")):
        raise ValueError("Expected an unpacked Windows game")
    shutil.copytree(source, folder)
    title = "QA upgrade " + secrets.token_hex(10)
    (folder / "project.godot").write_text(
        config.replace('config/name="Catch hunny"', f'config/name="{title}"'), "utf8")
    url = configure(folder, server)
    if not url.startswith("http://127.0.0.1:"):
        raise ValueError("Expected disposable loopback endpoint")
    return folder


def check(old: Path, current: Path, scenario: str, internet: bool) -> None:
    versions = tuple(re.search(r'(?m)^config/version="([^"]+)"', (p / "project.godot").read_text("utf8"))[1]
                     for p in (old, current))
    if versions not in {("1.0.0-rc5", "1.0.0"), ("1.0.0", "1.1.0"), ("1.0.0-rc5", "1.1.0"),
                        ("1.1.0", "1.2.0"), ("2.0.0", "2.1.0"), ("2.1.0", "3.0.0")}:
        raise ValueError(f"Unexpected upgrade pair {versions}")
    if scenario == "wardrobe" and versions != ("1.1.0", "1.2.0"):
        raise ValueError("Wardrobe upgrade requires 1.1 followed by 1.2")
    handles = ["qa_" + secrets.token_hex(5) for _ in range(2)]
    password = secrets.token_hex(14)
    with tempfile.TemporaryDirectory(prefix="ch-upgrade-") as tmp, postgres() as db:
        audit(db)
        with endpoint(db, False) as server:
            before = prepare(old, Path(tmp) / "before", server, versions[0])
            after = prepare(current, Path(tmp) / "after", server, versions[1])
            if (before / "net/service.gd").read_bytes() != (after / "net/service.gd").read_bytes():
                raise ValueError("Endpoint mismatch")
            extra = [] if scenario == "basic" else ["--" + scenario]
            steps = [(before, False, True, extra), (after, True, False, extra)]
            if scenario == "wardrobe":
                # First set different private keys and frames in the old game.
                # Reopen 1.1 after a 1.2 save, then check looks with seats swapped.
                keys, looks = ["--preferences-only"], ["--wardrobe"]
                steps = [(before, False, True, keys), (after, False, False, looks),
                         (before, True, False, keys), (after, True, False, looks),
                         (after, True, False, keys)]
            if scenario == "dealer":
                steps.append((after, False, False, [*extra, "--check-colors"]))
            for stage, swap, create, flags in steps:
                print("Open", stage.name, "swap", swap, "create", create, flush=True)
                with patch.dict(os.environ, CH_TEST_PROJECT=str(stage), NO_PROXY="127.0.0.1,localhost"):
                    pair(stage / "Godot.exe", handles, password, swap, create, internet, flags)
                audit(db)
            assert server.calls["open"] >= len(steps)
        print("PASS", versions[0], "to", versions[1], scenario, "with new host and fresh invitation", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("previous", type=Path)
    parser.add_argument("current", type=Path)
    parser.add_argument("scenario", choices=("basic", "parallel", "delivery", "dealer", "living", "props", "wardrobe"))
    parser.add_argument("--internet", action="store_true", help="Iroh invitations only. SQL remains local.")
    args = parser.parse_args()
    if not __debug__:
        parser.error("Enable assertions")
    check(args.previous, args.current, args.scenario, args.internet)
