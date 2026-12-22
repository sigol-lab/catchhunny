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


def icon():
    """A pair of honey-yellow and blue bears on the taskbar."""
    size = 64
    rgba = bytearray()
    for y in reversed(range(size)):
        for x in range(size):
            color = "00000000"
            for px, py, fur in [(42, 23, "53b4ed"), (22, 40, "ffb627")]:
                def disc(dx, dy, w, h):
                    return ((x-px-dx)/w)**2 + ((y-py-dy)/h)**2 <= 1
                for delta, ink in [(1.1, "533e45"), (0, fur)]:
                    if (disc(0, 0, 19+delta, 17+delta)
                            or any(disc(k, -13, 5+delta, 5+delta) for k in [-11, 11])):
                        color = ink + "ff"
                if disc(0, 3, 14.7, 11):
                    color = "fff2caff"
                if any(disc(k, 1, 2, 2.9) for k in [-6, 6]) or disc(0, 4, 1.6, 1.4):
                    color = "513337ff"
                if any(disc(k, 5, 2.7, 1.6) for k in [-10, 10]):
                    color = "fc9782ff"
            r, g, b, a = bytes.fromhex(color)
            rgba.extend((b, g, r, a))
    bmp = struct.pack("<IIIHHIIIIII", 40, size, size * 2, 1, 32, 0, len(rgba), 0, 0, 0, 0)
    bmp += rgba + bytes(size * size // 8)
    return struct.pack("<HHHBBBBHHII", 0, 1, 1, size, size, 0, 0, 1, 32, len(bmp), 22) + bmp


def build(archive, verify):
    match = re.fullmatch(r"Catch-hunny-(\d+\.\d+(?:\.\d+)?)-Windows\.zip", archive.name)
    if not match:
        raise ValueError(archive.name)
    ver = match[1]
    output = archive.with_name("Catch-hunny-" + ver + ".exe")
    compiler = Path(os.environ["WINDIR"]) / "Microsoft.NET/Framework64/v4.0.30319/csc.exe"
    with tempfile.TemporaryDirectory(prefix="ch-exe-") as tmp:
        d = Path(tmp)
        version = (ver.split(".") + ["0", "0"])[:4]
        (d / "Build.cs").write_text(
            '[assembly:System.Reflection.AssemblyVersion("' + ".".join(version) + '")]\n'
            'static class Build { public const string Folder = "' + archive.stem + '";'
            'public const string Digest = "' + digest(archive) + '"; }\n', encoding="ascii")
        (d / "pair.ico").write_bytes(icon())
        subprocess.run([str(compiler), "/nologo", "/codepage:65001", "/optimize+",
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
    args = cli.parse_args()
    build(args.archive.resolve(), args.verify)
