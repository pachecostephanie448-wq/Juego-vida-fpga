#!/usr/bin/env python3
"""Convierte frame.txt (un color RRGGBB por linea, 640x480) en PNG sin dependencias."""
import sys, zlib, struct
W, H = 640, 480
px = [bytes.fromhex(l.strip()) for l in open(sys.argv[1]) if l.strip()]
assert len(px) == W * H, len(px)
raw = b''.join(b'\x00' + b''.join(px[y*W:(y+1)*W]) for y in range(H))
def chunk(t, d): return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
png = b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', W, H, 8, 2, 0, 0, 0)) \
      + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b'')
open(sys.argv[2], 'wb').write(png)
print('guardado', sys.argv[2])
