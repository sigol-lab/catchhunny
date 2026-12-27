"""Run isolated fixed-timestep Godot playthroughs from the source tree."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import re
import subprocess
import sys
import time

BASE = Path(__file__).resolve().parents[1]
SUITE = {
    "physics": (),
    "motion_playback": (),
    "host_motion": ("--tour",),
    "attachment_hits": (),
    "rig_dynamics": (),
    "rig_motion": (),
    "ride_links": (),
    "twins": (),
    "lag_roof": (),
    "lag_roof_drive": (),
    "lag_platform": (),
    "lag_lift": (),
    "lag_ladder": (),
    "lag_cart": (),
    "preview_safety": (),
    "braking_exit": (),
    "winch": (),
    "flatbed": (),
    "tray_limits": (),
    "lag_deck": (),
    "solo_deck": (),
    "lag_winch": (),
    "tool_order": (),
    "solo_winch": (),
    "step_cost": (),
    "peer_cost": (),
    "active_cost": (),
    "driving_hud": ("--tour",),
    "rig_panel": ("--tour",),
    "quest_marks": (),
    "roadmap": (),
    "walk_routes": (),
    "lag_walk": (),
    "lag_walk_b": ("--at-gate",),
    "rebuild": ("--tour",),
    "dual_resume": (),
    "seat_order": (),
    "alternate_move": (),
    "walking_relay": (),
    "walking_relay_b": ("--alt",),
    "result_landing": (),
    "lost_cargo": ("--foot",),
    "grip_retry": ("--foot",),
    "parcel_physics": (),
    "parcel_physics_b": ("--alt",),
    **{"creative_"+case: ("--creative", *flags)
       for task in ("tow", "assemble", "delivery", "brigade")
       for case, flags in ((task, ()), (task+"_b", ("--alt",)))},
    "balance": (),
    "elevation": (),
    "drop": (),
    "fridge": (),
    "washer": (),
    "vehicle": (),
    "freight": (),
    "bed_freight": (),
    "freight_view": (),
    "moving_view": (),
    "bed_resume": (),
    "bed_limits": (),
    "solo_bed": (),
    "lag_bed": (),
    "rollover": (),
    "roll_resume": (),
    "roll_codec": (),
    "solo_roll": (),
    "lag_roll": (),
    "rescue_gear": (),
    "solo_rescue": (),
    "physics_tour": (),
    "wallet": (),
    "cloud_queue": (),
    "large_commit": (),
    "receipt_order": (),
    "history_order": (),
    "frame_order": (),
    "rounds": (),
    "shifts": (),
    "home": (),
    "home_sync": (),
    "home_limit": (),
    "collection": (),
    "props": (),
    "tabletop": (),
    "fire_view": (),
    "effects_soak": (),
    "jet_order": (),
    "traffic": (),
    "street_contacts": (),
    "street_junction": (),
    "footpath": (),
    "turn_pickup": (),
    "street_day": (),
    "pair_day": (),
    "visit_cycles": ("--short",),
    "house_cache": (),
    "first_frame": (),
    "solo_cycle": (),
    "solo_path": (),
    "solo_homeward": (),
    "solo_repair_route": (),
    "finish_prompt": (),
    "solo_angles": (),
    "burst": (),
    "wake": (),
    "town_carry": (),
    "house_preview": (),
    "stream_swap": (),
    "field_preview": (),
    "field_preview_b": ("--stream",),
    "loaded_gate": (),
    "lag_gate": (),
    "gate_return": (),
    "gate_wall": (),
    "tow_gate": (),
    "tow_gate_b": ("--hired",),
    "menu": (),
    "catalog": (),
    "village_board": ("--inspect-art",),
    "addresses": (),
    "motor_gates": (),
    "road_trip": (),
    "split_shift": (),
    "open_contracts": (),
    "hand_work": (),
    "case_unload": (),
    "unusual_routes": (),
    "free_trip": (),
    "independent": (),
    "two_jobs": (),
    "side_contacts": (),
    "parallel_all": (),
    "parallel_foot": ("--foot",),
    "manifest": (),
    "convoy": (),
    "road_return": (),
    "road_clearance": ("--inspect-art",),
    "mainstreet": ("--solo","--inspect-art"),
    "field_review": ("--inspect-art",),
    "household": ("--inspect-art",),
    "homestead": ("--inspect-art",),
    "coast_drive": (),
    "highlands": (),
    "rural_drive": (),
    "crests": (),
    "crest_hits": (),
    "lag_crest": (),
    "solo_crest": (),
    "fair": (),
    "click": (),
    "sofa_controls": (),
    "solo": (),
    "solo_rigs": (),
    "solo_entry": ("--test-accounts",),
    "solo_gate": (),
    "solo_gate_play": (),
    "controls": (),
    "wardrobe": ("--tour",),
    "neighbours": ("--tour",),
    "cargo_couple": ("--tour",),
    "events": ("--tour",),
    "dates": ("--tour",),
    "annex": ("--tour",),
    "rescues": ("--tour",),
    "companions": (),
    "adoption": ("--tour",),
    "view_settings": ("--tour",),
    "rigging": ("--tour",),
    "unbolt": ("--tour", "--parts"),
    "outfits": ("--tour",),
    "dashboard": (),
    "fuel": (),
    "fuel_drive": (),
    "motor_pool": (),
    "long_save": (),
    "poses": (),
    "critters": (),
    "tumble": (),
    "pickup": (),
    "memories": (),
    "album_edit": (),
    "gallery_order": (),
    "calendar": (),
    "expansion": (),
    "dividers": (),
    "latency": (),
    "lag_ivy": ("--ivy", "--guest-driver", "--frames=12"),
    "lag_hill": ("--hill", "--guest-driver", "--frames=7"),
    "site_rules": (),
    "trade_detours": (),
    "paid_variants": ("--profile=retry",),
    "job_shuffle": (),
    "job_shuffle_b": ("--extra",),
    "brigade": (),
    "brigade_b": ("--alt",),
    "civil": (),
    "civil_b": ("--alt",),
    "recycle": (),
    "depot": (),
    "lights": (),
    "repair": (),
    "repair_b": ("--alt",),
    "polish": (),
    "polish_b": ("--alt",),
    "fleet_film": (),
    "life_film": ("--inspect-art",),
    "island_film": (),
    "night_drive": (),
    "boat": (),
    "boat_b": ("--alt",),
    "park": (),
    "park_b": ("--alt",),
    "garden": (),
    "garden_b": ("--alt",),
    "ranch": (),
    "ranch_b": ("--alt",),
    "snow": (),
    "snow_b": ("--alt",),
    "salvage": (),
    "salvage_b": ("--alt",),
    "camp": (),
    "camp_b": ("--alt",),
    "window": (),
    "window_b": ("--alt",),
    "assemble": (),
    "assemble_b": ("--alt",),
    "delivery": (),
    "delivery_b": ("--alt",),
    "demo": (),
    "demo_b": ("--alt",),
    "fleet": (),
    "machines": (),
    "tow_exit": (),
    "tow": (),
    "tow_b": ("--alt",),
    "removal": ("--overnight",),
    "ivy": ("--ivy", "--overnight"),
    "hill": ("--hill", "--overnight"),
    "wash": (),
    "water_view": (),
    "cleanup": (),
    "garage": ("--overnight",),
    "restore": ("--restore", "--overnight"),
    "inn": ("--overnight",),
    "repaint": (),
    "errands": (),
}


def run(godot: Path, names, workers=1, *, inspect_art=False):
    # Every job owns a headless process, a log and an isolated save file.
    # Keep one process by default for timing and slower machines.
    if workers > 1:
        unique = list(dict.fromkeys(names or SUITE))
        with ThreadPoolExecutor(max_workers=workers) as pool:
            statuses = list(pool.map(lambda name: run(godot, [name], inspect_art=inspect_art), unique))
        print(f"Passed {len(statuses) - sum(statuses)}/{len(statuses)} independent checks")
        return int(any(statuses))
    (BASE / ".tests").mkdir(exist_ok=True)
    failed = []
    for name in names or SUITE:
        program = {"unbolt": "rigging", "polish": "restore", "polish_b": "restore",
                   "restore": "garage", "ivy": "removal", "hill": "removal",
                   "parallel_foot": "parallel_all", "lag_ivy": "latency", "lag_hill": "latency"}.get(name, name.removeprefix("creative_").removesuffix("_b"))
        log = BASE / ".tests" / ("verify_" + name + ".log")
        start = time.monotonic()
        full_day = name in ("street_day", "pair_day")
        args = SUITE[name]
        if inspect_art and "--inspect-art" not in args:
            args = (*args, "--inspect-art")
        command = [str(godot), "--headless", "--path", str(BASE),
                   "--log-file", str(log), "--fixed-fps", "144" if name=="host_motion" else "60",
                   "--quit-after", "155000" if full_day else "120000", "--script", f"res://tests/{program}.gd",
                   "--", *args]
        try:
            result = subprocess.run(command, cwd=BASE, capture_output=True, timeout=1500 if name=="pair_day" else 600 if full_day else 230)
            output = log.read_text(encoding="utf-8", errors="replace") if log.exists() else ""
            success = re.findall(r"^PASS .+$", output, flags=re.MULTILINE)
            if result.returncode or not success or re.search(r"ERROR:|^FAIL|^WARNING:", output, re.M):
                failed.append(name)
                print("FAIL", name, result.returncode, file=sys.stderr)
                print(output[-1100:] or result.stderr[-1100:].decode("utf-8", "replace"), file=sys.stderr)
            else:
                print(f"{name:12s} {time.monotonic()-start:5.1f}s   {success[-1]}", flush=True)
        except subprocess.TimeoutExpired:
            failed.append(name)
            print("Timed out", name, file=sys.stderr)
    return 1 if failed else 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("godot", type=Path)
    parser.add_argument("--workers", type=int, choices=range(1,9), default=1, help="Independent headless game processes")
    parser.add_argument("--inspect-art", action="store_true",
                        help="Load the real meshes in every headless scenario")
    parser.add_argument("tests", nargs="*", metavar="TEST")
    opt = parser.parse_intermixed_args()
    if not opt.godot.is_file() or any(name not in SUITE for name in opt.tests):
        parser.error("Supply a Godot executable and optional test names from " + ", ".join(SUITE))
    sys.exit(run(opt.godot.resolve(), opt.tests, opt.workers, inspect_art=opt.inspect_art))
