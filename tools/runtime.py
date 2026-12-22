"""Prepare the pinned Windows helper runtime. No pip or admin privileges needed."""
from hashlib import sha256
from pathlib import Path
from shutil import copyfileobj
from urllib.request import urlopen
from zipfile import ZipFile
import argparse

ROOT = Path(__file__).resolve().parents[1]
ASSETS = {
    "python-3.14.11-embed-amd64.zip": (
        "https://www.python.org/ftp/python/3.14.11/",
        "52b9775fe08eb7344068fb2ea161482cd78fdccbbe921603271cd60aaaec5964"),
    "iroh-2.0.0-py3-none-win_amd64.whl": (
        "https://files.pythonhosted.org/packages/c9/77/e03239294454376d40a42df636c7da2b6a281b1e99d3f6f7570ed37715a8/",
        "91c3bd322c344b1b348243749bbee4345cbd1c34d8638936647774b10bc80fe2")
}


def prepare(out, cache):
    out.mkdir(exist_ok=True, parents=True)
    cache.mkdir(exist_ok=True, parents=True)
    files = []
    for name, (url, expected) in ASSETS.items():
        path = cache / name
        if not path.is_file():
            with urlopen(url + name, timeout=60) as src, path.open("wb") as dst:
                copyfileobj(src, dst)
        if sha256(path.read_bytes()).hexdigest() != expected:
            raise ValueError(f"Checksum mismatch: {name}")
        with ZipFile(path) as z:
            for entry in z.infolist():
                if not entry.is_dir():
                    files.append(Path(z.extract(entry, out)))
    return files


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--cache", type=Path, default=ROOT / ".packages")
    args = p.parse_args()
    print("Runtime files:", len(prepare(ROOT / "runtime", args.cache)))
