#!/usr/bin/env python3
"""Draw Rafiq's app icon with the Python standard library. No packages."""

import struct
import zlib
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "Rafiq" / "Assets.xcassets" / "AppIcon.appiconset"


def clamp(value):
    return max(0, min(255, int(value)))


def mix(a, b, t):
    return tuple(clamp(a[i] + (b[i] - a[i]) * t) for i in range(3))


def capsule(nx, ny, cx, half_h, half_w):
    dx = abs(nx - cx)
    dy = abs(ny - 0.52)
    inset = max(half_h - half_w, 0)
    dy = max(dy - inset, 0)
    return dx * dx + dy * dy <= half_w * half_w


def color_at(nx, ny):
    ink = (28, 25, 21)
    dx = nx - 0.5
    dy = ny - 0.5
    dist = (dx * dx + dy * dy) ** 0.5
    if dist > 0.46:
        return ink
    copper = mix((214, 154, 92), (156, 86, 40), ny)
    bars = ((0.39, 0.11), (0.50, 0.18), (0.61, 0.12))
    for cx, half_h in bars:
        if capsule(nx, ny, cx, half_h, 0.038):
            return (255, 246, 232)
    return copper


def render(size):
    samples = 4 if size >= 80 else 2
    rows = []
    for y in range(size):
        row = bytearray()
        row.append(0)
        for x in range(size):
            acc = [0, 0, 0]
            for sy in range(samples):
                for sx in range(samples):
                    nx = (x + (sx + 0.5) / samples) / size
                    ny = (y + (sy + 0.5) / samples) / size
                    pixel = color_at(nx, ny)
                    acc[0] += pixel[0]
                    acc[1] += pixel[1]
                    acc[2] += pixel[2]
            count = samples * samples
            row.extend(channel // count for channel in acc)
        rows.append(row)
    return b"".join(rows)


def chunk(tag, data):
    crc = zlib.crc32(tag + data) & 0xFFFFFFFF
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)


def write_png(path, size):
    raw = render(size)
    ihdr = struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for size in (40, 58, 60, 80, 87, 120, 180, 1024):
        write_png(OUT / f"icon-{size}.png", size)
        print(f"icon-{size}.png")


if __name__ == "__main__":
    main()
