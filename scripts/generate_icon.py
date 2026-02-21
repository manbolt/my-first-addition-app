#!/usr/bin/env python3
"""Generate a 1024x1024 app icon PNG (addition/plus theme) using only stdlib."""
import struct
import zlib

def png_chunk(chunk_type: bytes, data: bytes) -> bytes:
    chunk = chunk_type + data
    crc = zlib.crc32(chunk) & 0xffffffff
    return struct.pack(">I", len(data)) + chunk_type + data + struct.pack(">I", crc)

def main():
    width, height = 1024, 1024
    cx, cy = width // 2, height // 2
    # Plus: vertical bar ±210 tall, 36 half-width; horizontal ±210 wide, 36 half-height
    hw, hh = 210, 36

    rows = []
    for y in range(height):
        row = bytearray([0])  # filter byte
        for x in range(width):
            in_vert = abs(x - cx) <= hh and abs(y - cy) <= hw
            in_horiz = abs(x - cx) <= hw and abs(y - cy) <= hh
            if in_vert or in_horiz:
                r, g, b = 255, 255, 255
            else:
                # Gradient: teal to blue
                t = (x + y) / (width + height)
                r = int(51 + (1 - t) * 130)
                g = int(178 - t * 78)
                b = int(204 + t * 26)
            row.extend([r, g, b])
        rows.append(bytes(row))

    img_bytes = b"".join(rows)
    compressed = zlib.compress(img_bytes, 9)

    signature = b"\x89PNG\r\n\x1a\n"
    ihdr_data = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    png = signature + png_chunk(b"IHDR", ihdr_data) + png_chunk(b"IDAT", compressed) + png_chunk(b"IEND", b"")

    out = "Addtion App/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
    with open(out, "wb") as f:
        f.write(png)
    print("Saved", out)

if __name__ == "__main__":
    main()
