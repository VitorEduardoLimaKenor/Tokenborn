"""Installs only the Web export templates of Godot, without downloading the whole
(~1 GB) templates package: reads the .tpz (a zip) over HTTP range requests and extracts
just the web_* files.

Usage:  python3 tools/fetch_web_templates.py [version]     (default 4.7.2)
Installs into ~/.local/share/godot/export_templates/<version>.stable/
"""
import io
import sys
import urllib.request
import zipfile
from pathlib import Path


class HttpRangeFile(io.RawIOBase):
    """Read-only, seekable file over HTTP (Range requests), enough for zipfile."""

    def __init__(self, url):
        self.url = url
        req = urllib.request.Request(url, method="HEAD")
        with urllib.request.urlopen(req) as r:
            self.url = r.url  # follow redirects once
            self.size = int(r.headers["Content-Length"])
        self.pos = 0

    def seekable(self):
        return True

    def readable(self):
        return True

    def tell(self):
        return self.pos

    def seek(self, offset, whence=0):
        self.pos = {0: offset, 1: self.pos + offset, 2: self.size + offset}[whence]
        return self.pos

    def read(self, n=-1):
        if n is None or n < 0:
            n = self.size - self.pos
        if n == 0 or self.pos >= self.size:
            return b""
        end = min(self.pos + n, self.size) - 1
        req = urllib.request.Request(self.url, headers={"Range": f"bytes={self.pos}-{end}"})
        with urllib.request.urlopen(req) as r:
            data = r.read()
        self.pos += len(data)
        return data

    def readinto(self, b):
        data = self.read(len(b))
        b[: len(data)] = data
        return len(data)


def main():
    version = sys.argv[1] if len(sys.argv) > 1 else "4.7.2"
    url = f"https://github.com/godotengine/godot/releases/download/{version}-stable/Godot_v{version}-stable_export_templates.tpz"
    dest = Path.home() / ".local" / "share" / "godot" / "export_templates" / f"{version}.stable"
    dest.mkdir(parents=True, exist_ok=True)
    remote = io.BufferedReader(HttpRangeFile(url), buffer_size=1 << 20)
    with zipfile.ZipFile(remote) as z:
        wanted = [n for n in z.namelist() if n.split("/")[-1].startswith("web_") or n.endswith("version.txt")]
        print("arquivos:", wanted)
        for name in wanted:
            out = dest / name.split("/")[-1]
            with z.open(name) as src, open(out, "wb") as dst:
                while chunk := src.read(1 << 20):
                    dst.write(chunk)
            print("ok", out, out.stat().st_size)


if __name__ == "__main__":
    main()
