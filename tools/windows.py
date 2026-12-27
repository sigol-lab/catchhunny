"""Build a one-click Windows x64 executable from a verified portable release."""
import argparse
import hashlib
import os
from pathlib import Path
import re
import struct
import subprocess
import tempfile
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent


def digest(path):
    with path.open("rb") as f:
        sha = hashlib.sha256()
        for block in iter(lambda: f.read(1024 * 1024), b""):
            sha.update(block)
        return sha.hexdigest()


def icon(art):
    """Use the two hood colours from the game bundled in this executable."""
    def swatch(key, fallback):
        found = re.search(r"^const " + key + r" := (.+)$", art, re.M)
        pair = re.findall(r'"([0-9a-fA-F]{6})"', found[1]) if found else []
        return pair if len(pair) == 2 else fallback

    hoods = swatch("COATS", ("398fdd", "ffcb32"))
    trims = swatch("TRIMS", ("255586", "cf7723"))

    def pixel(x, y):
        tint = None
        # The taller rabbit ears rise above the bear in the foreground.
        for i, cx, cy in [(1, 43, 26.5), (0, 20.5, 44.5)]:
            def oval(dx, dy, w, h):
                return ((x - cx - dx) / w)**2 + ((y - cy - dy) / h)**2 <= 1
            ear_x, ear_y, ear_h = (11, -15.5, 8.5) if i else (9.75, -12.6, 5.3)
            for pad, ink in [(1.65, "42303a"), (0, hoods[i])]:
                if (oval(0, 0, 19 + pad, 17 + pad)
                        or any(oval(k, ear_y, 5.5 + pad, ear_h + pad) for k in (-ear_x, ear_x))):
                    tint = ink
            for side in (-1, 1):
                if oval(ear_x * side, ear_y - 1, 2.7, ear_h * 0.59) and not oval(0, 0, 19, 17):
                    tint = trims[i]
            cx += 1.75 * i
            if oval(0, 2, 15.1, 12.1):
                tint = "ffdab0"
            if (oval(0, 4.5, 1.65, 1.2) or oval(0, 7.6, 1.95, 0.7)
                    or any(oval(k, 0.8, 1.55, 2.25) for k in (-6, 6))):
                tint = "42303a"
            if any(oval(k, 4.5, 2.5, 1.3) for k in (-10, 10)):
                tint = "ff8c75"
        return bytes.fromhex(tint) if tint else None

    size = 64
    rgba = bytearray()
    for y in reversed(range(size)):
        for x in range(size):
            colors = [pixel(x + dx, y + dy) for dx in (0.25, 0.75) for dy in (0.25, 0.75)]
            visible = [c for c in colors if c]
            for channel in (2, 1, 0):
                rgba.append(sum(c[channel] for c in visible) // max(1, len(visible)))
            rgba.append(round(255 * len(visible) / 4))
    bmp = struct.pack("<IIIHHIIIIII", 40, size, size * 2, 1, 32, 0, len(rgba), 0, 0, 0, 0)
    bmp += rgba + bytes(size * size // 8)
    return struct.pack("<HHHBBBBHHII", 0, 1, 1, size, size, 0, 0, 1, 32, len(bmp), 22) + bmp


def build(archive, verify, solo=False, duo=False):
    if duo and solo:
        raise ValueError("Choose either solo or duo practice")
    match = re.fullmatch(r"Catch-hunny-(\d+\.\d+(?:\.\d+)?(?:-RC\d+|-Wardrobe)?)-Windows\.zip", archive.name)
    if not match:
        raise ValueError(archive.name)
    ver = match[1]
    output = archive.with_name("Catch-hunny-" + ver + ("-Solo.exe" if solo else "-DuoTest.exe" if duo else ".exe"))
    compiler = Path(os.environ["WINDIR"]) / "Microsoft.NET/Framework64/v4.0.30319/csc.exe"
    with tempfile.TemporaryDirectory(prefix="ch-exe-") as tmp:
        d = Path(tmp)
        base, _, rc = ver.removesuffix("-Wardrobe").partition("-RC")
        version = (base.split(".") + ["0", "0"])[:4]
        if rc:
            version[3] = rc
        (d / "Build.cs").write_text(
            '[assembly:System.Reflection.AssemblyVersion("' + ".".join(version) + '")]\n'
            'static class Build { public const string Folder = "' + archive.stem + '";'
            'public const string Digest = "' + digest(archive) + '"; }\n', encoding="ascii")
        with ZipFile(archive) as data:
            if duo and archive.stem + "/DuoTest.cmd" not in data.namelist():
                raise ValueError("The archive does not support disposable two-player rooms")
            art = data.read(archive.stem + "/art.gd").decode("utf-8")
        (d / "pair.ico").write_bytes(icon(art))
        subprocess.run([str(compiler), "/nologo", "/codepage:65001", "/optimize+",
                        *(["/define:SOLO"] if solo else ["/define:DUO"] if duo else []),
                        "/target:winexe", "/platform:x64", "/win32icon:pair.ico",
                        "/reference:System.IO.Compression.dll",
                        "/reference:System.IO.Compression.FileSystem.dll",
                        "/resource:" + str(archive) + ",Windows.zip",
                        "/out:" + str(output), "Build.cs", str(HERE / "launcher.cs")],
                       cwd=d, check=True)
        if verify:
            extracted = d / "두 사람의 작업장"
            subprocess.run([str(output), "--extract-only", str(extracted)],
                           check=True, timeout=120, cwd=d)
            with ZipFile(archive) as data:
                entries = {p.relative_to(extracted).as_posix() for p in extracted.rglob("*") if p.is_file()}
                for entry in data.infolist():
                    rel = entry.filename[len(archive.stem) + 1:]
                    entries.remove(rel)
                    if digest(extracted / rel) != hashlib.sha256(data.read(entry)).hexdigest():
                        raise ValueError(rel)
                if entries:
                    raise ValueError(entries)
                print("PASS extracted", len(data.infolist()), "files and verified all bytes")
    print(output.name, output.stat().st_size, digest(output))


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("archive", type=Path)
    cli.add_argument("--verify", action="store_true")
    practice = cli.add_mutually_exclusive_group()
    practice.add_argument("--solo", action="store_true", help="Launch isolated practice directly")
    practice.add_argument("--duo", action="store_true", help="Launch a disposable two-player room")
    args = cli.parse_args()
    build(args.archive.resolve(), args.verify, args.solo, args.duo)
