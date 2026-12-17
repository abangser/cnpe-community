#!/usr/bin/env python3
"""Render one tab of a `.drawio` file using the draw.io desktop CLI.

`export.sh` runs this for every figure. To look at a single one:

    python3 render.py figures.drawio --page 7 --border 0 --output flow.png

PNGs and PDFs have a transparent background and the same margin on all four sides.
`--border` is that margin in diagram pixels; 0 crops to the artwork. `--scale`
does not apply to PDFs, which are vector.

Requires the draw.io desktop app (`brew install --cask drawio`). The binary is
located automatically; override with the DRAWIO_BIN environment variable.
"""

from __future__ import annotations

import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path

CANDIDATES = [
    "/Applications/draw.io.app/Contents/MacOS/draw.io",
    "/Applications/drawio.app/Contents/MacOS/drawio",
]


def find_binary() -> str | None:
    env = os.environ.get("DRAWIO_BIN")
    if env and Path(env).exists():
        return env
    for c in CANDIDATES:
        if Path(c).exists():
            return c
    return shutil.which("drawio") or shutil.which("draw.io")


PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
# Alpha to ink / no ink: the faint fringe of anti-aliasing is not an edge.
INK = bytes(a >= 24 for a in range(256))


def read_rgba(path: Path) -> tuple[int, int, list[bytearray]]:
    """Decode the 8-bit RGBA PNG that draw.io writes into rows of pixels."""
    data, pos, idat = path.read_bytes(), len(PNG_SIGNATURE), b""
    width = height = 0
    while pos < len(data):
        size, kind = struct.unpack(">I4s", data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + size]
        if kind == b"IHDR":
            width, height, *layout = struct.unpack(">IIBBBBB", body)
            if layout != [8, 6, 0, 0, 0]:
                raise ValueError(f"{path}: expected an 8-bit RGBA PNG")
        elif kind == b"IDAT":
            idat += body
        pos += size + 12
    raw, stride = zlib.decompress(idat), width * 4
    rows, above = [], bytearray(stride)
    for y in range(height):
        start = y * (stride + 1)
        method, row = raw[start], bytearray(raw[start + 1:start + 1 + stride])
        if method == 1:
            for i in range(4, stride):
                row[i] = (row[i] + row[i - 4]) & 255
        elif method == 2:
            row = bytearray((a + b) & 255 for a, b in zip(row, above))
        elif method == 3:
            for i in range(stride):
                left = row[i - 4] if i > 3 else 0
                row[i] = (row[i] + (left + above[i]) // 2) & 255
        elif method == 4:
            for i in range(stride):
                a, c = (row[i - 4], above[i - 4]) if i > 3 else (0, 0)
                b = above[i]
                pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                best = a if pa <= pb and pa <= pc else b if pb <= pc else c
                row[i] = (row[i] + best) & 255
        rows.append(row)
        above = row
    return width, height, rows


def artwork(width: int, rows: list[bytearray]) -> tuple[int, int, int, int]:
    """Left, top, right and bottom edge of everything that is drawn."""
    ink = [row[3::4].translate(INK) for row in rows]
    inked = [y for y, line in enumerate(ink) if any(line)]
    if not inked:
        raise ValueError("the page is empty")
    return (min(width - len(line.lstrip(b"\0")) for line in ink), inked[0],
            max(len(line.rstrip(b"\0")) for line in ink), inked[-1] + 1)


def crop_png(path: Path, margin: int) -> None:
    """Crop a transparent PNG to its artwork, then pad every side equally."""
    width, _, rows = read_rgba(path)
    left, top, right, bottom = artwork(width, rows)
    rows = rows[top:bottom]
    side = bytes(margin * 4)
    out_width = right - left + 2 * margin
    blank = [bytes(out_width * 4)] * margin
    body = [side + bytes(row[left * 4:right * 4]) + side for row in rows]
    lines = blank + body + blank

    def chunk(kind: bytes, payload: bytes) -> bytes:
        return (struct.pack(">I", len(payload)) + kind + payload
                + struct.pack(">I", zlib.crc32(kind + payload)))

    header = struct.pack(">IIBBBBB", out_width, len(lines), 8, 6, 0, 0, 0)
    pixels = zlib.compress(b"".join(b"\0" + line for line in lines), 9)
    path.write_bytes(PNG_SIGNATURE + chunk(b"IHDR", header)
                     + chunk(b"IDAT", pixels) + chunk(b"IEND", b""))


def inflate(stream: bytes) -> bytes:
    try:
        return zlib.decompress(stream)
    except zlib.error:              # not a compressed stream
        return b""


def crop_pdf(path: Path, preview: Path, zoom: int, border: float) -> None:
    """Set a PDF's page to its artwork plus an equal margin.

    `preview` is the same page as a PNG at `zoom`, to measure the artwork on;
    draw.io places PNGs one image pixel further right and down.
    """
    data = path.read_bytes()
    page = re.search(rb"/Type /Page\n.*?\nendobj", data, re.S)[0]
    box = re.search(rb"/MediaBox \[ 0 0 [\d.]+ ([\d.]+) \]", page)
    # A diagram pixel is about 0.72 pt, but draw.io shrinks each page a little
    # differently. The drawing's first two scale operators hold the real size.
    streams = re.findall(rb"stream\n(.*?)\nendstream", data, re.S)
    drawing = next(s for s in map(inflate, streams) if b" cm\n" in s[:80])
    outer, inner = re.findall(rb"([\d.]+) 0 0 \S+ \S+ \S+ cm", drawing)[:2]
    point = float(outer) * float(inner)
    width, _, rows = read_rgba(preview)
    left, top, right, bottom = (
        (edge - 1) / zoom * point for edge in artwork(width, rows))
    height, margin = float(box[1]), border * point
    new = b"/MediaBox [ %.2f %.2f %.2f %.2f ]" % (
        left - margin, height - bottom - margin,
        right + margin, height - top + margin)
    # The page must keep its length or every offset in the file is wrong. The
    # obsolete ProcSet entry makes room, and spaces fill what is left.
    slim = re.sub(rb"/ProcSet \[[^\]]*\]\n", b"", page.replace(box[0], new))
    if len(slim) > len(page):
        raise ValueError(f"{path}: no room to set the page size")
    slim = slim.replace(new, new.ljust(len(new) + len(page) - len(slim)))
    path.write_bytes(data.replace(page, slim))


def export(binary: str, infile: Path, out: Path, fmt: str, scale: str,
           border: str, page: str) -> int:
    if fmt == "pdf":
        scale = "1"
    cmd = [binary, "--export", "--format", fmt, "--scale", scale,
           "--page-index", page, "--output", str(out)]
    if fmt in ("png", "pdf"):
        # draw.io's own margins are lopsided: it scales --border on the left
        # and top only, and --crop leaves a strip on the right and bottom.
        # Export without a border and crop here.
        cmd += ["--transparent", "--border", "0"] + ["--crop"] * (fmt == "pdf")
    else:
        cmd += ["--border", border]
    proc = subprocess.run(cmd + [str(infile)], capture_output=True, text=True,
                          stdin=subprocess.DEVNULL, timeout=120)
    if proc.returncode != 0:
        sys.stderr.write(proc.stdout + proc.stderr)
        print(f"draw.io export failed (exit {proc.returncode}). "
              "Headless runs may need a display; try opening the app once.")
        return proc.returncode
    if fmt == "png":
        crop_png(out, round(float(border) * float(scale)))
    elif fmt == "pdf":
        with tempfile.TemporaryDirectory() as tmp:
            preview = Path(tmp) / "preview.png"
            subprocess.run([binary, "--export", "--format", "png", "--scale",
                            "3", "--page-index", page, "--transparent",
                            "--border", "0", "--output", str(preview),
                            str(infile)], capture_output=True, check=True,
                           stdin=subprocess.DEVNULL, timeout=120)
            crop_pdf(out, preview, 3, float(border))
    print(f"wrote {out}")
    return 0


def main() -> int:
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        return 2
    infile = Path(args[0])
    if not infile.exists():
        print(f"no such file: {infile}")
        return 1
    fmt, scale, border, page, out = "png", "2", "20", "1", None
    i = 1
    while i < len(args):
        if args[i] == "--format":
            fmt = args[i + 1]; i += 2
        elif args[i] == "--scale":
            scale = args[i + 1]; i += 2
        elif args[i] == "--border":
            border = args[i + 1]; i += 2
        elif args[i] == "--page":
            page = args[i + 1]; i += 2
        elif args[i] == "--output":
            out = Path(args[i + 1]); i += 2
        else:
            print(f"unknown argument: {args[i]}"); return 2
    binary = find_binary()
    if not binary:
        print("draw.io not found. Install it with:  brew install --cask drawio\n"
              "or set DRAWIO_BIN to the executable path.")
        return 1
    return export(binary, infile, out or infile.with_suffix(f".{fmt}"),
                  fmt, scale, border, page)


if __name__ == "__main__":
    raise SystemExit(main())
