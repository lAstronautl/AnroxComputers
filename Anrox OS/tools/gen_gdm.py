#!/usr/bin/env python3
"""Pictures of the login screen: the tiled grid and the logo (emblem + the site's block letters)."""
import re, struct, subprocess, zlib
from pathlib import Path

APP = Path(__file__).resolve().parent.parent / 'root/usr/share/anrox-desktop'
def png(path, w, h, px):
    raw = b''.join(b'\0' + b''.join(bytes(p) for p in px[y]) for y in range(h))
    c = lambda k, d: struct.pack('>I', len(d)) + k + d + struct.pack('>I', zlib.crc32(k + d))
    path.write_bytes(b'\x89PNG\r\n\x1a\n' + c(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0)) + c(b'IDAT', zlib.compress(raw, 9)) + c(b'IEND', b''))

G = 48
png(APP / 'gdm/theme/anrox-grid.png', G, G, [[(36, 4, 4, 255) if x == 0 or y == 0 else (5, 0, 0, 255) for x in range(G)] for y in range(G)])
rows = re.findall(r'"([^"\n]+?)(?:\\n)?"', (APP / 'shell/Logo.qml').read_text(encoding='utf8'))[-6:]
CW, CH, E = 6, 12, 72
w, h = E + 24 + max(map(len, rows)) * CW, CH * 6
px = [[(0, 0, 0, 0)] * w for _ in range(h)]
emblem = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(APP / 'shell/assets/logo.png'), '-vf', f'scale={E}:{E}:flags=area', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-'], capture_output=True, check=True).stdout
for y in range(E):
    for x in range(E): px[y][x] = tuple(emblem[(y * E + x) * 4:(y * E + x) * 4 + 4])
SIDES = {'═': 'lr', '║': 'ud', '╗': 'ld', '╔': 'rd', '╝': 'lu', '╚': 'ru'}
for r, line in enumerate(rows):
    for c, ch in enumerate(line):
        for y in range(CH):
            for x in range(CW):
                s = SIDES.get(ch, '')
                on = ('l' in s and x <= 2 or 'r' in s and x >= 2) and y == 5 or ('u' in s and y <= 5 or 'd' in s and y >= 5) and x == 2
                if ch == '█': px[r * CH + y][E + 24 + c * CW + x] = (0xd2, 0x1e, 0x1e, 255)
                elif on: px[r * CH + y][E + 24 + c * CW + x] = (0x62, 5, 5, 255)
png(APP / 'gdm/logo.png', w, h, px)
