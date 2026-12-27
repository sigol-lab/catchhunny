"""Refresh the read-only Korean quick guide from the published road book.

Run tools/roadbook.gd first. All data is embedded to work from a file: URL.
No network, account, local-storage API or player file is involved.
"""
import argparse
import html
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / "FIRST_DAY.html"
SLOT = re.compile(r'(<script id="lots" type="application/json">).*?(</script>)', re.S)
TRADE_TIPS = [
    "유리 수조가 기울면 안의 물도 움직여요. 먼저 둘이 같은 박자로 멈춰 보세요.",
    "피아노의 긴 쪽이 계단을 어떻게 돌아갈지 살펴보세요. 앞뒤 역할을 바꿔도 좋아요.",
    "하객을 맞을 야외 식장을 꾸며요. 두 사람의 손이 모두 필요한 장식부터 찾아보세요.",
    "카메라 앞에서 소품과 효과를 맞춰요. 한 명이 무대 전체를 보는 것도 좋은 방법이에요.",
    "네 가지 맛의 케이크를 배달해요. 서둘러 멈추면 윗단이 밀릴 수 있어요.",
    "겁먹은 동물 다섯 마리를 만나요. 가까이 가기 전에 주변을 조용히 해 보세요.",
    "물이 찬 길에서는 구조선과 나무가 떠요. 다가갈 때 물살을 살펴보세요.",
    "꽃장식과 수레를 준비해요. 아치를 지날 때는 수레 뒤쪽도 봐 주세요.",
    "고갯길의 고장 차가 굴러가지 않게 경사를 살펴보세요. 밧줄을 써도 좋아요.",
    "미는 방향에 따라 나무가 다른 쪽으로 쓰러져요. 두 사람이 설 자리를 먼저 정해요.",
    "동물 풍선에 바람이 들어가면 몸집이 커져요. 밧줄이 어디에 걸리는지 살펴보세요.",
    "편지와 연료, 바구니에 탄 사람의 무게가 모두 비행에 영향을 줘요.",
    "두 사람이 한꺼번에 건널 때와 한 명씩 건널 때 다리가 어떻게 흔들리는지 살펴보세요.",
    "풍력 발전기의 날개를 맞춰요. 각도를 바꿔 가며 발전량을 살펴보세요.",
    "파란 집, 빵집, 등대가 첫 손님이에요. 이사를 마치면 섬에 두 사람의 별장 터가 열려요.",
]


def number(value):
    clean = value.replace(",", "").removesuffix("코인")
    if not clean.isdecimal():
        raise ValueError("Invalid ROADBOOK amount")
    return int(clean)


def catalogue():
    result = []
    finder = (ROOT / "village/job_finder.gd").read_text("utf8")
    extras = finder.split("const EXTRAS := {", 1)[1].split("}", 1)[0]
    aliases = {int(key) + 1: value for key, value in re.findall(r'(\d+):"([^"]+)"', extras)}
    assert aliases[52].startswith("피아노") and aliases[65].startswith("섬")
    source = (ROOT / "ROADBOOK.md").read_text("utf8")
    for line in source.splitlines():
        if not line.startswith("|") or "번지|" not in line:
            continue
        addr, title, person, car, kit, base, goal, bonus = line.strip("|").split("|")
        street, suffix = addr.rsplit(" ", 1)
        n = int(suffix.removesuffix("번지"))
        if base == "무료 시승":
            assert n in (41, 43) and bonus == "—"
            continue
        minutes, seconds = map(int, goal.split(":"))
        own, extra = number(base), number(bonus)
        assert extra == (5 * own + 2) // 4 and minutes >= 0 and 0 <= seconds < 60
        result.append([n, street, title, person.split(" ", 1)[-1], own, extra,
                       minutes * 60 + seconds, car, kit, TRADE_TIPS[n-51] if n >= 51 else "", aliases.get(n, "")])
    result.sort()
    assert len(result) == 61 and len({r[0] for r in result}) == 61
    assert [r[0] for r in result if r[-2]] == list(range(51, 66))
    return result


def refresh(check):
    if not __debug__:
        raise ValueError("Assertions must be enabled")
    page = TARGET.read_text("utf8")
    rows = catalogue()
    values = json.dumps(rows, ensure_ascii=False, separators=(",", ":")).replace("<", "\\u003c")
    body, count = SLOT.subn(lambda m: m[1] + values + m[2], page)
    assert count == 1 and json.loads(SLOT.search(body)[0].split(">", 1)[1].split("<")[0]) == rows
    for link in re.findall(r'(?:src|href)="([^"]+)"', body):
        if not link.startswith("#"):
            path = (ROOT / html.unescape(link)).resolve()
            assert ROOT in path.parents and path.is_file(), link
        else:
            assert f'id="{link[1:]}"' in body
    if page != body:
        if check:
            raise SystemExit("Refresh FIRST_DAY.html with python tools/fieldbook.py")
        TARGET.write_text(body, "utf8", newline="\n")
    print("PASS 61 offers including 15 new occupations, amounts and local links")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    refresh(parser.parse_args().check)
