"""Visit one offline test album from clean alternating 2.1 and 3.0 installations."""
import argparse
import os
from pathlib import Path
import secrets
import subprocess
import tempfile

from local_store import HIDDEN, audit, endpoint, postgres, sql
from upgrade_pair import prepare

ROOT = Path(__file__).resolve().parents[1]


def replay(old, current):
    if not __debug__:
        raise RuntimeError("Run with assertions enabled")
    handle = "qa_" + secrets.token_hex(6)
    secret = secrets.token_hex(16)
    original = None
    runs = (("legacy-shot", old, "2.1.0", 1), ("new-sticker", current, "3.0.0", 3),
            ("legacy-edit", old, "2.1.0", 4), ("new-read", current, "3.0.0", 4))
    with tempfile.TemporaryDirectory(prefix="ch-album-") as tmp, postgres() as db:
        audit(db)
        with endpoint(db, False) as server:
            for phase, source, version, revision in runs:
                print("Opening", phase, version, flush=True)
                stage = prepare(source, Path(tmp) / phase, server, version)
                log = stage / "album.log"
                env = dict(os.environ, CH_TEST_HANDLE=handle, CH_TEST_PASSWORD=secret, CH_ALBUM_PHASE=phase,
                           NO_PROXY="127.0.0.1,localhost")
                cmd = [str(stage / "Godot.exe"), "--path", str(stage), "--disable-vsync", "--audio-driver",
                       "Dummy", "--resolution", "1280x720", "--position", "-4000,-2150", "--log-file", str(log),
                       "--script", str(ROOT / "tests" / "album_upgrade.gd"), "--", "--test-accounts"]
                result = subprocess.run(cmd, cwd=stage, capture_output=True, timeout=165, creationflags=HIDDEN, env=env)
                lines = log.read_text("utf8", errors="replace").splitlines()
                faults = [s for s in lines if s.startswith(("ERROR:", "SCRIPT ERROR:", "WARNING:", "FAIL "))]
                if faults or result.returncode or "PASS album migration " + phase not in lines:
                    for s in faults[:6]:
                        print(s[:180])
                    raise RuntimeError(f"Could not verify {phase} (code {result.returncode})")
                # Never export a photo or a session. Inspect the identity, original
                # timestamp, exact source bytes and revision of this disposable row.
                row = sql(db, """select picture, captured, encode(sha256(source_image),'hex'),
                    info->>'captured_at', info->>'captured_unix',revision from hunny.memories;""")
                identity, version_text = row.rsplit("|", 1)
                assert "\n" not in identity and version_text == str(revision), (phase, "unexpected edit count")
                if original is None:
                    original = identity
                assert original == identity, "Photo or its capture time changed"
                assert sql(db, "select count(*) from hunny.sessions;") == "0", "session not cleared"
                print("PASS", phase, "revision", revision, "original intact, signed out", flush=True)
        audit(db)
    print("PASS 2.1 capture, 3.0 favourite, sticker and date, 2.1 memo, 3.0 on fresh profile", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("previous", type=Path)
    parser.add_argument("current", type=Path)
    opt = parser.parse_args()
    replay(opt.previous.resolve(), opt.current.resolve())
