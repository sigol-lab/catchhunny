"""Catch hunny offline contract catalogue and review board API."""
import argparse
import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "data/jobs.psv"
OUTPUT = ROOT / "data/boards.json"


def catalogue(source=SOURCE):
    with source.open(encoding="utf-8-sig") as f:
        rows = list(csv.DictReader(f, delimiter="|"))
    if len(rows) != 19 or len({r["id"] for r in rows}) != len(rows):
        raise ValueError("Expected 19 distinct jobs")
    cards = []
    for r in rows:
        if None in r or not all(r.values()) or int(r["pay"]) <= 0:
            raise ValueError(r)
        for field in ("task", "site", "twist"):
            if r[field+"1"] == r[field+"2"]:
                raise ValueError(field)
        for site in "12":
            for twist in "12":
                cards.append(dict(id=f'{r["id"]}-{site}{twist}', job=r["job"],
                                  gear=r["gear"], pay=int(r["pay"]),
                                  site=r["site"+site], task=r["task"+site],
                                  twist=r["twist"+twist]))
    return cards


def board(index, cards=None):
    """Three jobs per page. Repeat a job only after cycling through the roster."""
    if cards is None:
        cards = catalogue()
    count = len(cards) // 4
    result = []
    for i in range(3 * index, 3 * index + 3):
        cycle, job = divmod(i, count)
        result.append(cards[job * 4 + (cycle % 4 * 3) % 4])
    return result


def build():
    cards = catalogue()
    pages = [board(i, cards) for i in range((len(cards)+2)//3)]
    ids = [c["id"] for page in pages for c in page]
    if len(set(ids[:len(cards)])) != len(cards):
        raise ValueError("Missing combination")
    if any(len({c["job"] for c in page}) != 3 for page in pages):
        raise ValueError("Repeated job")
    return json.dumps(pages, ensure_ascii=False, indent=2) + "\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    check = parser.parse_args().check
    data = build()
    if check:
        if OUTPUT.read_text(encoding="utf-8") != data:
            raise SystemExit("Regenerate boards.json")
    else:
        OUTPUT.write_text(data, encoding="utf-8")
    print("19 jobs / 76 combinations / 26 boards OK")
