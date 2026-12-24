#!/usr/bin/env python3
"""Desktop icons, 24x24, in the manner of the terminal one: a dark square plate with bright signs on it."""
import struct, zlib
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / 'root/usr/share/anrox-desktop/shell/assets'
TOP, BODY, LOW, MID, LIT = '4c1a1b', '3a1415', '280c0d', '8c3233', 'f05a5a'


def icon(name, *rects):     # (x, y, width, height, colour)
    px = [[(0, 0, 0, 0)] * 24 for _ in range(24)]
    for x, y, w, h, c in rects:
        for j in range(y, y + h):
            for i in range(x, x + w): px[j][i] = (*bytes.fromhex(c), 255) if c else (0, 0, 0, 0)
    raw = b''.join(b'\0' + b''.join(bytes(p) for p in row) for row in px)
    chunk = lambda k, d: struct.pack('>I', len(d)) + k + d + struct.pack('>I', zlib.crc32(k + d))
    (OUT / f'desk-{name}.png').write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', 24, 24, 8, 6, 0, 0, 0))
                                           + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))


def plate(x=2, y=3, w=20, h=18): return (x, y, w, h, BODY), (x, y, w, 1, TOP), (x, y + h - 1, w, 1, LOW)


icon('network', *plate(), (11, 9, 2, 3, MID), (5, 11, 14, 2, MID), (5, 13, 2, 2, MID), (11, 13, 2, 2, MID), (17, 13, 2, 2, MID),
     (10, 5, 4, 4, LIT), (4, 15, 4, 4, LIT), (10, 15, 4, 4, LIT), (16, 15, 4, 4, LIT))
icon('trash', *plate(4, 8, 16, 14), (9, 2, 6, 2, MID), (2, 4, 20, 3, MID), (2, 4, 20, 1, LIT), (7, 11, 2, 8, LIT), (11, 11, 2, 8, LIT), (15, 11, 2, 8, LIT))
icon('settings', *plate(), *[(5, y, 14, 2, MID) for y in (6, 11, 16)], (13, 5, 3, 4, LIT), (7, 10, 3, 4, LIT), (11, 15, 3, 4, LIT))
icon('folder', (2, 3, 9, 3, MID), *plate(2, 6, 20, 15), (2, 6, 20, 2, MID), (5, 16, 8, 2, LIT))
icon('file', *plate(4, 2, 16, 20), (16, 2, 4, 4, None), (16, 4, 2, 2, MID), (15, 2, 1, 4, MID), (16, 5, 4, 1, MID), (7, 8, 10, 2, LIT), (7, 12, 10, 2, LIT), (7, 16, 6, 2, LIT))
