"""Build a portable Windows play folder and zip using a local Godot editor."""
from pathlib import Path
import argparse
import shutil
import subprocess
from zipfile import ZIP_DEFLATED, ZipFile
from runtime import prepare
from verify_models import EXPECTED
from verify_village import GROUPS, MAPS, verify

root = Path(__file__).resolve().parents[1]


def build(godot: Path, out: Path, cache: Path):
    out.mkdir(parents=True, exist_ok=True)
    files = ["assets/vehicles/fittings.glb", "assets/vehicles/day.webp", "assets/vehicles/night.webp",
             "assets/vehicles/pickup.glb", "yard.gd", "controls.gd", "yard.tscn", "play.gd", "wallet.gd", "art.gd",
             "town.gd", "project.godot", "FIRST_DAY.html", "PLAY.md", "ROADBOOK.md", "docs/road20.md", "docs/road30.md", "docs/road40.md", "docs/road50.md", "docs/duck-cove-20.jpg", "docs/crossing-20.jpg",
             "docs/qa-2.0.md", "net/room.py", "net/vault.py",
             "camera_rig.gd", "work.gd", "shifts.gd", "album.gd", "audio.gd",
             "moving.gd", "route.gd", "furniture.gd", "map.gd", "depot.gd", "festival.gd", "tests/pilot.gd", "tests/live_jobs.gd", "tests/live_home.gd", "tests/live_garage.gd", "tests/live_inn.gd", "tests/live_village.gd", "tests/live_drive.gd", "tests/live_walk.gd", "tests/live_gate.gd", "tests/live_return.gd", "tests/live_delivery.gd", "tests/live_split.gd", "tests/live_parallel.gd", "tests/drive_steps.gd", "tests/live_machines.gd", "tests/live_lift.gd", "tests/live_winch.gd", "tests/live_deck.gd", "tests/live_pool.gd", "tests/live_contacts.gd", "tests/live_unload.gd", "tests/live_rural.gd", "tests/live_crest.gd", "tests/live_bed.gd", "tests/live_roll.gd", "tests/live_sprayer.gd", "tests/live_platform.gd", "tests/live_roof.gd"]
    # Export only the in-game models, not artist backups or experiments.
    files += [f"assets/vehicles/fleet/{name}.glb" for name in sorted(EXPECTED) if name != "pickup"]
    for ext in ("*.gd", "*.gdshader"):
        files += [p.relative_to(root).as_posix() for p in sorted((root / "jobs").glob(ext))]
    verify(root)
    files += ["assets/village/catalog.json", "assets/moving/moving.glb", "assets/moving/catalog.json",
              "assets/homestead/homestead.glb", "assets/homestead/catalog.json",
              "assets/living/living.glb", "assets/living/catalog.json", "assets/living/previews.webp", "assets/living/start.png",
              "assets/neighbours/neighbours.glb", "assets/neighbours/catalog.json",
              "assets/outfits/outfits.glb", "assets/outfits/catalog.json", "assets/outfits/cards.webp"]
    files.extend(f"assets/village/{name}.glb" for name in GROUPS)
    files.extend(f"assets/village/{name}" for name in MAPS)
    files += [p.relative_to(root).as_posix() for p in sorted((root / "valley").glob("*.gdshader"))]
    for folder in ("home", "net", "valley"):
        files += [p.relative_to(root).as_posix() for p in sorted((root / folder).glob("*.gd"))]
    for ext in ("*.gd", "*.gdshader", "*.gdshaderinc"):
        files += [p.relative_to(root).as_posix() for p in sorted((root / "village").glob(ext))]
    files += ["village/highlands.dat", "tools/check_reskin.cmd", "tools/check_reskin.py"]
    files += [p.relative_to(root).as_posix() for p in sorted((root / "sounds").glob("*.wav"))]
    for name in files:
        (out / name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(root / name, out / name)
    runtime = prepare(out / "runtime", cache)
    files += [p.relative_to(out).as_posix() for p in runtime]
    shutil.copy2(godot, out / "Godot.exe")
    subprocess.run([str(godot), "--headless", "--path", str(root),
                    "--log-file", str(root / "build.log"),
                    "--script", "res://tools/notices.gd", "--",
                    str(out / "Godot-LICENSE.txt")], check=True, cwd=root)
    (out / "Play.cmd").write_text(
        '@echo off\ncd /d "%~dp0"\nstart "" "%~dp0Godot.exe" --path .\n',
        encoding="ascii")
    (out / "Solo.cmd").write_text(
        '@echo off\ncd /d "%~dp0"\nstart "" "%~dp0Godot.exe" --path . -- --solo\n',
        encoding="ascii")
    (out / "DuoTest.cmd").write_text(
        '@echo off\ncd /d "%~dp0"\nstart "" "%~dp0Godot.exe" --path . -- --duo-practice\n',
        encoding="ascii")
    files.extend(["Solo.cmd", "DuoTest.cmd"])
    with ZipFile(out.parent / (out.name + ".zip"), "w", ZIP_DEFLATED, compresslevel=5) as z:
        for name in files + ["Godot.exe", "Godot-LICENSE.txt", "Play.cmd"]:
            z.write(out / name, out.name + "/" + name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("godot", type=Path)
    parser.add_argument("out", type=Path)
    parser.add_argument("--cache", type=Path, default=root / ".packages")
    args = parser.parse_args()
    build(args.godot.resolve(), args.out.resolve(), args.cache)
