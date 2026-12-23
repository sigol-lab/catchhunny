"""Compare a proposed vehicle skin with a known working GLB, without importing it.

This deliberately checks for exact rig and mesh compatibility. Different exports
of equivalent geometry may require review. Neither file is ever written.
"""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import sys

VEHICLES = Path(__file__).resolve().parents[1] / "assets" / "vehicles"


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def part(items, index):
    require(type(index) is int and 0 <= index < len(items), "GLB 참조 번호를 확인해 주세요.")
    return items[index]


def read_vehicle(path):
    require(28 <= path.stat().st_size <= 256 * 1024**2, "검사 가능한 GLB 크기는 256 MiB 이하입니다.")
    raw = path.read_bytes()
    sig, version, total, size, tag = struct.unpack_from("<4sIII4s", raw)
    require((sig, version, total, tag) == (b"glTF", 2, len(raw), b"JSON") and size <= total-28,
            "단일 GLB 2.0 파일이 필요합니다.")
    data = json.loads(raw[20:20+size])
    span, tag = struct.unpack_from("<I4s", raw, 20+size)
    blob = memoryview(raw)[28+size:]
    require(tag == b"BIN\0" and len(blob) == span and len(data["buffers"]) == 1
            and "uri" not in data["buffers"][0], "외부 버퍼를 GLB에 포함하세요.")
    require(not data.get("skins") and not data.get("animations"), "골격 또는 별도 애니메이션이 있습니다.")
    require(not data.get("extensionsRequired"), "추가 확장 기능은 직접 확인이 필요합니다.")

    def view(index):
        item = part(data["bufferViews"], index)
        start = item.get("byteOffset", 0)
        end = start + item["byteLength"]
        require(item["buffer"] == 0 and 0 <= start < end <= len(blob), "내부 데이터 범위가 맞지 않습니다.")
        return item, blob[start:end]

    images = data.get("images", [])
    for image in images:
        require("uri" not in image and "bufferView" in image, "외부 이미지를 GLB 안에 포함하세요.")
        _, pixels = view(image["bufferView"])
        require((image.get("mimeType") == "image/png" and pixels[:8] == b"\x89PNG\r\n\x1a\n")
                or (image.get("mimeType") == "image/jpeg" and pixels[:3] == b"\xff\xd8\xff"),
                "PNG 또는 JPEG 내장 이미지인지 확인하세요.")
    textures = data.get("textures", [])
    for texture in textures:
        part(images, texture.get("source"))

    def texture_slots(obj):
        if not isinstance(obj, dict):
            return 0
        used = 0
        for k, v in obj.items():
            if k.endswith("Texture"):
                part(textures, v["index"])
                require(v.get("texCoord", 0) == 0, "원본 차량은 첫 번째 UV 채널만 사용합니다.")
                used += 1
            elif isinstance(v, dict):
                used += texture_slots(v)
        return used

    def channel(index):
        a = part(data["accessors"], index)
        item, block = view(a["bufferView"])
        require("sparse" not in a and "byteStride" not in item, "새 버퍼 형식은 수동 검사가 필요합니다.")
        width = {5121: 1, 5123: 2, 5125: 4, 5126: 4}[a["componentType"]]
        width *= {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        start = a.get("byteOffset", 0)
        end = start + a["count"] * width
        require(0 <= start < end <= len(block), "잘못된 정점 데이터 길이입니다.")
        return (a["componentType"], a["type"], a.get("normalized", False),
                hashlib.sha256(block[start:end]).digest())

    nodes = data["nodes"]
    names = [n["name"] for n in nodes]
    require(len(set(names)) == len(names) and all(names), "부품 이름이 비었거나 중복됩니다.")
    state = {}
    selected = part(data["scenes"], data.get("scene", 0))
    state["장면 최상위 부품"] = sorted(part(names, i) for i in selected["nodes"])
    mapped = set()
    for n in nodes:
        name = n["name"]
        state[name+" / 하위 부품"] = sorted(part(names, i) for i in n.get("children", []))
        for key, default in (("matrix", None), ("translation", [0, 0, 0]),
                             ("rotation", [0, 0, 0, 1]), ("scale", [1, 1, 1])):
            state[name+" / "+key] = n.get(key, default)
        if "mesh" not in n:
            continue
        mesh = part(data["meshes"], n["mesh"])
        for j, p in enumerate(mesh["primitives"]):
            require(not p.get("targets") and p.get("mode", 4) == 4, "메시의 변형 또는 면 형식이 다릅니다.")
            key = f"{name} / 면 {j} / "
            mat = part(data["materials"], p["material"])
            state[key+"재질"] = mat["name"]
            if texture_slots(mat):
                mapped.add(mat["name"])
            state[key+"인덱스"] = channel(p["indices"])
            for attr, ref in p["attributes"].items():
                state[key+attr] = channel(ref)
    require(not images or mapped, "이미지가 메시의 재질과 연결되지 않았습니다.")
    return state, len(names), len(images), sorted(mapped)


def compare(original, candidate):
    require(not candidate.samefile(original), "교체 전 원본과 별도의 수정 파일을 선택하세요.")
    old, _, _, _ = read_vehicle(original)
    new, count, images, mapped = read_vehicle(candidate)
    changes = sorted(key for key in old.keys() | new.keys() if key not in old or key not in new or old[key] != new[key])
    if changes:
        raise ValueError(f"원본과 다른 항목 {len(changes)}개\n" + "\n".join(changes[:10]))
    print(f"PASS  {original.name}  부품 {count}개 · 내장 이미지 {images}개")
    print("부품 이름, 계층, 축, 크기, 메시, UV, 재질 슬롯이 원본과 일치합니다.")
    if mapped:
        print("텍스처가 연결된 재질   " + ", ".join(mapped))
    else:
        print("내장 이미지가 없습니다. 단색 재질인지 확인하세요.")
    print("실제 색감, 화질과 투명도는 게임에서 확인하세요.")


def main():
    cli = argparse.ArgumentParser(description="원본을 덮어쓰기 전에 외형 변경용 GLB를 읽기 전용으로 비교합니다.")
    cli.add_argument("candidate", type=Path, help="수정본 GLB")
    cli.add_argument("--original", type=Path, help="모델명이 다르면 원본 GLB를 직접 지정하세요.")
    args = cli.parse_args()
    ref = args.original
    if not ref:
        ref = VEHICLES / ("." if args.candidate.name.lower()=="pickup.glb" else "fleet") / args.candidate.name
    try:
        require(ref.is_file() and ref.suffix.lower()==".glb", "원본을 찾지 못했습니다. --original로 교체 전 GLB를 지정하세요.")
        compare(ref, args.candidate)
    except (ValueError, TypeError, KeyError, OSError, struct.error, AttributeError, RecursionError) as err:
        print("확인 필요  " + str(err))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
