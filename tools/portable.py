"""Build an offline Windows play folder and zip using a local Godot editor."""
from pathlib import Path
import argparse
import shutil
import subprocess
from zipfile import ZIP_DEFLATED, ZipFile

root = Path(__file__).resolve().parents[1]


def build(godot: Path, out: Path):
    out.mkdir(parents=True, exist_ok=True)
    for name in ("yard.gd", "yard.tscn", "play.gd", "wallet.gd", "art.gd",
                 "town.gd", "project.godot", "PLAY.md"):
        shutil.copy2(root / name, out / name)
    shutil.copy2(godot, out / "Godot.exe")
    subprocess.run([str(godot), "--headless", "--path", str(root),
                    "--log-file", str(root / "build.log"),
                    "--script", "res://tools/notices.gd", "--",
                    str(out / "Godot-LICENSE.txt")], check=True, cwd=root)
    (out / "Play.cmd").write_text(
        '@echo off\ncd /d "%~dp0"\nstart "" "%~dp0Godot.exe" --path .\n',
        encoding="ascii")
    with ZipFile(out.with_suffix(".zip"), "w", ZIP_DEFLATED, compresslevel=4) as z:
        for name in ("Godot.exe", "Godot-LICENSE.txt", "Play.cmd", "PLAY.md",
                     "yard.gd", "yard.tscn", "play.gd", "wallet.gd", "art.gd",
                     "town.gd", "project.godot"):
            z.write(out / name, out.name + "/" + name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("godot", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    build(args.godot.resolve(), args.out.resolve())
