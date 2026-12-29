"""Exercise a local Windows candidate against the checkout, without production accounts."""
from argparse import ArgumentParser
from pathlib import Path
import re
import subprocess
import sys

from verify import BASE, SUITE, run
from verify_models import EXPECTED
from verify_village import GROUPS, MAPS, verify

CASES = """
valley_landing valley_salvage valley_salvage_b valley_salvage_assist valley_helper valley_market valley_axles valley_hitch valley_drive valley_cabin valley_delivery valley_rescue valley_arms valley_joint valley_trails valley_stairs valley_garage valley_blueprint valley_offers valley_through valley_overtime valley_overtime_b valley_pacing valley_avenues valley_neighbours valley_patrons valley_gather valley_chronicle valley_town_save
team_radio haul_panel crew_finish ground_light outdoor_tracks physical_finish roll_guard postcards neighbours commuting porch interior display_cost frontdoor view_settings
outfits wardrobe mainstreet road_clearance village_board roadmap walk_routes lag_walk lag_walk_b cliff_stride bridge_stride pair_stride paw_order brake_echo rig_motion ride_links twins lag_roof lag_roof_drive lag_platform rig_dynamics winch lag_winch flatbed tray_limits lag_deck solo_deck bed_freight freight_view moving_view bed_resume bed_limits solo_bed lag_bed rollover roll_resume roll_codec solo_roll lag_roll rescue_gear solo_rescue physics_tour crests crest_hits lag_crest solo_crest tool_order solo_rigs solo_winch rig_panel solo_entry solo_gate solo_gate_play solo_space solo_trades trade_assist late_grip handoff offers find_job book_layout rebuild controls click case_unload tow_exit parallel_all
motion_playback host_motion arrival_order depot_turn split_shift seat_order latency lag_ivy lag_hill fleet machines rural_drive road_trip
cloud_queue large_commit receipt_order history_order gallery_order memories album_edit frame_order lag_lift burst wake town_carry visit_cycles house_cache early_home doorway home_sync home_limit jet_order effects_soak fire_view water_view first_frame solo_cycle solo_path solo_angles stream_swap house_preview field_preview field_preview_b loaded_gate lag_gate gate_return gate_wall tow_gate tow_gate_b wallet rounds two_jobs shifts job_shuffle job_shuffle_b independent long_save unusual_routes
""".split()
PAIRS = (("return", "--rejoin"), ("gate", "--rejoin"), ("walk", "--rejoin"), ("parallel", "--rejoin"), ("unload",), ("machines",), ("platform",), ("platform_guest",), ("roof",), ("sprayer",), ("lift",), ("winch",), ("deck",), ("crest",), ("bed",), ("roll",), ("rescue",), ("pool",), ("contacts",), ("drive", "--deliver"))


def check_package(folder):
    engine = folder / "Godot.exe"
    if not engine.is_file():
        raise SystemExit(f"Missing {engine}")
    # Compare gameplay scripts, including new dependencies in subdirectories.
    # board.tscn is a separate prototype, not the release entry scene.
    scripts = [p for p in BASE.glob("*.gd") if p.name != "board.gd"]
    scripts.extend([BASE / "yard.tscn", BASE / "net/room.py", BASE / "net/vault.py"])
    for name in ("home", "jobs", "net", "village", "valley"):
        for pattern in ("*.gd", "*.gdshader", "*.gdshaderinc"):
            scripts.extend((BASE / name).glob(pattern))
    # The built-in smoke command loads some scripts at runtime. External
    # two-process drivers are staged only in the temporary QA copy. Audit
    # the transitively reachable files independently of the packer list.
    drivers = set()
    todo = [p for p in scripts if p.suffix==".gd"]
    while todo:
        source = todo.pop()
        for rel in re.findall(r'"res://(tests/[A-Za-z0-9_]+\.gd)"', source.read_text("utf8")):
            if rel not in drivers:
                todo.append(BASE / rel)
                drivers.add(rel)
    shipped = {p.relative_to(folder).as_posix() for p in (folder / "tests").rglob("*.gd")}
    if drivers!=shipped:
        raise SystemExit(f"Missing or unexpected game drivers: {drivers ^ shipped}")
    scripts.extend(BASE / rel for rel in sorted(drivers))
    scripts.extend(BASE / name for name in ("docs/road20.md", "docs/road30.md", "docs/road40.md", "docs/qa-2.0.md", "docs/duck-cove-20.jpg", "docs/crossing-20.jpg", "PLAY.md",
                                             "FIRST_DAY.html", "ROADBOOK.md", "village/highlands.dat",
                                             "assets/vehicles/pickup.glb", "assets/vehicles/fittings.glb",
                                             "assets/vehicles/day.webp", "assets/vehicles/night.webp"))
    scripts.extend((BASE / "sounds").glob("*.wav"))
    scripts.extend(BASE / p for p in ("assets/village/catalog.json", "assets/moving/moving.glb", "assets/moving/catalog.json",
              "assets/homestead/homestead.glb", "assets/homestead/catalog.json",
              "assets/living/living.glb", "assets/living/catalog.json", "assets/living/previews.webp", "assets/living/start.png",
              "assets/neighbours/neighbours.glb", "assets/neighbours/catalog.json",
              "assets/outfits/outfits.glb", "assets/outfits/catalog.json", "assets/outfits/cards.webp"))
    scripts.extend(BASE / f"assets/village/{name}.glb" for name in GROUPS)
    scripts.extend(BASE / "assets/village" / name for name in MAPS)
    scripts.extend(BASE / f"assets/vehicles/fleet/{name}.glb" for name in EXPECTED if name!="pickup")
    expected = {p.relative_to(BASE) for p in scripts if p.suffix==".glb"}
    actual = {p.relative_to(folder) for p in (folder / "assets").rglob("*.glb")}
    if actual != expected:
        raise SystemExit(f"Wrong asset inventory: {expected ^ actual}")
    verify(folder)
    for source in [BASE / "project.godot", *scripts]:
        packaged = folder / source.relative_to(BASE)
        if not packaged.is_file() or source.read_bytes() != packaged.read_bytes():
            raise SystemExit(f"Missing or stale file: {packaged}")
    # A successful guide test in the source tree cannot detect an omitted
    # illustration in the portable archive. Audit local links in this copy.
    for guide in ("FIRST_DAY.html", "PLAY.md", "ROADBOOK.md", "docs/road30.md", "docs/road40.md"):
        src = folder / guide
        for rel in re.findall(r'(?:src="|href="|\]\()([^#")\s]+)', src.read_text("utf8")):
            if "://" not in rel and not (src.parent / rel).is_file():
                raise SystemExit(f"Broken portable guide link in {guide}: {rel}")
    if not set(CASES).issubset(SUITE):
        raise SystemExit("A regression test is no longer registered")
    return engine


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path, help="extracted Windows game directory")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check-only", action="store_true", help="only compare files and suite names")
    mode.add_argument("--pairs-only", action="store_true", help="compare files, then test the packaged pairs only")
    parser.add_argument("--inspect-art", action="store_true", help="exercise production models in both clients")
    args = parser.parse_args()
    folder = args.folder.resolve()
    engine = check_package(folder)
    print("PASS matching candidate scripts", flush=True)
    if args.check_only:
        return 0
    if not args.pairs_only and run(engine, CASES, inspect_art=args.inspect_art):
        return 1
    for case in PAIRS:
        print("Running packaged pair", *case, flush=True)
        subprocess.run([sys.executable, "-X", "utf8", "-B", str(BASE / "tests/two_pcs.py"),
                        str(engine), "--project", str(folder), "--wardrobe", *(["--inspect-art"] if args.inspect_art else []), "--scenario", *case],
                       cwd=BASE, check=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
