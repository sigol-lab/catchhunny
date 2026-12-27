"""Pair two copies of the Windows two-player practice launcher on loopback.

The invitation stays in a temporary directory. The copy has its own project
name and a disabled data endpoint. No test credentials or user data are used.
"""
import argparse
import os
from pathlib import Path
import secrets
import shutil
import subprocess
import tempfile
import time
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
HIDDEN = getattr(subprocess, "CREATE_NO_WINDOW", 0)
FLAGS = ("ERROR:", "WARNING:", "FAIL ")


def run(stage, folder, fresh):
    ticket = folder / ("room2" if fresh else "room")
    processes, logs = [], []
    game = stage / "Godot.exe"

    def launch(which):
        role = "host" if which == "host" else "guest"
        log = folder / (which + ("2" if fresh else "") + ".log")
        argv = [str(game), "--path", str(stage), "--log-file", str(log), "--headless", "--script",
                str(ROOT / "tests" / "practice_pair.gd"), "--", "--duo-practice",
                "--test-accounts", "--qa-duo", "--" + role]
        if which == "return":
            argv.append("--returning")
        if fresh:
            argv.append("--new-town")
        processes.append(subprocess.Popen(argv, cwd=stage, env=dict(os.environ, CH_TEST_INVITE=str(ticket)),
                                          creationflags=HIDDEN, stdout=subprocess.DEVNULL,
                                          stderr=subprocess.DEVNULL))
        logs.append(log)

    def read(p):
        return p.read_text("utf8", errors="replace") if p.exists() else ""

    try:
        launch("host")
        start = time.monotonic()
        issued = 0
        while any(p.poll() is None for p in processes):
            if (time.monotonic() - start > 120 or any(p.poll() not in (None, 0) for p in processes)
                    or any(any(flag in read(log) for flag in FLAGS) for log in logs)):
                raise RuntimeError("Practice room failure")
            if len(processes) == 1 and read(ticket).startswith("DUO-") and len(read(ticket)) > 32:
                invitation = read(ticket)
                issued = ticket.stat().st_mtime_ns
                launch("guest")
            if (len(processes) == 2 and not fresh and processes[1].poll() == 0
                    and ticket.exists() and ticket.stat().st_mtime_ns != issued and read(ticket) == invitation):
                launch("return")
            time.sleep(.13)
        if len(logs) != (2 if fresh else 3):
            raise RuntimeError("Practice verification incomplete")
        for i, log in enumerate(logs):
            report = read(log)
            end = ("PASS duo fresh town" if fresh else
                   "PASS duo guest first" if i == 1 else "PASS duo simultaneous")
            if (processes[i].returncode or any(s in report for s in FLAGS) or end not in report
                    or "PASS duo return to empty lobby" not in report):
                raise RuntimeError("Practice verification failed")
    finally:
        for p in processes:
            if p.poll() is None:
                p.terminate()
                p.wait(9)
        for log in logs:
            report = read(log)
            for line in report.splitlines():
                if line.startswith(("PASS ", "FAIL ", "ERROR:", "WARNING:", "SCRIPT ERROR:")):
                    print(log.name, line[:250], flush=True)
        if list(folder.glob("*.json")):
            raise RuntimeError("Unexpected local wallet")


def main(source):
    with tempfile.TemporaryDirectory(prefix="catch-duo-tests-") as tmp:
        folder = Path(tmp)
        if source.is_file():
            with ZipFile(source) as z:
                if z.testzip():
                    raise RuntimeError("Damaged game package")
                z.extractall(folder)
            [stage] = [p for p in folder.iterdir() if p.is_dir()]
        else:
            stage = folder / "Catch hunny"
            shutil.copytree(source, stage)
        if "-- --duo-practice" not in (stage / "DuoTest.cmd").read_text("ascii"):
            raise RuntimeError("Expected duo launcher")
        project = stage / "project.godot"
        title = "Catch Duo QA " + secrets.token_hex(8)
        text = project.read_text("utf8").replace('config/name="Catch hunny"', f'config/name="{title}"')
        if title not in text:
            raise RuntimeError("Unrecognised project")
        project.write_text(text, encoding="utf8")
        (stage / "net" / "service.gd").write_text(
            'extends RefCounted\nconst URL := "http://127.0.0.1:1"\nconst PUBLISHABLE := "disabled"\n',
            encoding="utf8")
        run(stage, folder, False)
        run(stage, folder, True)
        print("PASS five practice processes, no accounts or persistent town")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("package", type=Path)
    main(parser.parse_args().package.resolve())
