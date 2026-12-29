"""Minimal pure-Python RGBA PNG encoder (standard library only)."""

from __future__ import annotations

import struct
import zlib
from pathlib import Path

RGBA = tuple[int, int, int, int]


def _chunk(chunk_type: bytes, data: bytes) -> bytes:
    crc = zlib.crc32(chunk_type + data) & 0xFFFFFFFF
    return struct.pack(">I", len(data)) + chunk_type + data + struct.pack(">I", crc)


def write_png_rgba(path: Path, width: int, height: int, pixels: list[list[RGBA]]) -> None:
    """Write a 2D array of RGBA tuples (top-to-bottom rows) to an RGBA PNG file."""
    path.parent.mkdir(parents=True, exist_ok=True)
    raw = bytearray()
    for y in range(height):
        raw.append(0)  # Filter type 0 (None)
        row = pixels[y]
        for x in range(width):
            r, g, b, a = row[x]
            raw.extend((r & 0xFF, g & 0xFF, b & 0xFF, a & 0xFF))

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), level=9)
    png = b"\x89PNG\r\n\x1a\n" + _chunk(b"IHDR", ihdr) + _chunk(b"IDAT", idat) + _chunk(b"IEND", b"")
    path.write_bytes(png)


def upscale_nearest(pixels: list[list[RGBA]], scale: int) -> list[list[RGBA]]:
    """Nearest-neighbor upscale for crisp pixel-art sprites."""
    out: list[list[RGBA]] = []
    for row in pixels:
        scaled_row: list[RGBA] = []
        for px in row:
            scaled_row.extend([px] * scale)
        for _ in range(scale):
            out.append(list(scaled_row))
    return out
