#!/usr/bin/env python3
"""ANCO wallpapers for many screens: <out>/<width>x<height>/logo, logo-name, logo-name-grid, logo-grid.
Every size is drawn anew in whole pixels, never stretched. Usage: gen_wallpapers.py <out folder>; needs ffmpeg."""
import re, struct, subprocess, sys, zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

SHELL = Path(__file__).resolve().parent.parent / 'root/usr/share/anrox-desktop/shell'
OUT = Path(sys.argv[1])
BG, RED, GRID = (5, 0, 0), (0x9e, 0, 0), (0x42, 6, 6)
SIZES = ('1280x720 1366x768 1600x900 1920x1080 2560x1440 3840x2160 '     # 16:9
         '1280x800 1920x1200 2560x1600 '                                # 16:10
         '2560x1080 3440x1440 '                                         # ultrawide
         '1080x1920 1080x2400 1440x3200').split()                       # phones
src = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(SHELL / 'assets/logo.png'), '-f', 'rawvideo', '-pix_fmt', 'rgba', '-'], capture_output=True, check=True).stdout
# the 724 px logo is a 38x55 sprite in 12 px blocks that starts at 134,30
SPRITE = [[src[((36 + y * 12) * 724 + 140 + x * 12) * 4:][:4] for x in range(38)] for y in range(55)]
NAME = re.findall(r'"([^"\n]+?)(?:\\n)?"', (SHELL / 'Logo.qml').read_text(encoding='utf8'))[-6:]
SIDES = {'═': 'lr', '║': 'ud', '╗': 'ld', '╔': 'rd', '╝': 'lu', '╚': 'ru'}


PICTURES = {'logo': (0, 0), 'logo-name': (1, 0), 'logo-name-grid': (1, 1), 'logo-grid': (0, 1)}


def picture(size, file):
    W, H = map(int, size.split('x'))
    name, grid = PICTURES[file]
    unit = H / 1080 if W > H else W / 1080 * 1.25
    px = max(1, round((9 if name else 12) * unit))          # one sprite pixel
    row = bytearray(bytes(BG) * W)
    rows = [bytearray(row) for _ in range(H)]

    def box(x, y, w, h, c):
        for j in range(y, y + h): rows[j][x * 3:(x + w) * 3] = bytes(c) * w

    if grid:
        cell, line = round(40 * unit), max(1, round(unit))
        for x in range(W // 2 % cell, W, cell): box(x, 0, min(line, W - x), H, GRID)
        for y in range(H // 2 % cell, H, cell): box(0, y, W, min(line, H - y), GRID)
    cw, ch, gap = px, px * 2, px * 5
    top = (H - 55 * px - (gap + 6 * ch if name else 0)) // 2
    left = (W - 38 * px) // 2
    for y, line in enumerate(SPRITE):
        for x, p in enumerate(line):
            if p[3] > 127: box(left + x * px, top + y * px, px, px, p[:3])
    if name:
        x0, y0 = (W - max(map(len, NAME)) * cw) // 2, top + 55 * px + gap
        th = max(1, round(px / 9)); mx, my = (cw - th) // 2, (ch - th) // 2
        for r, line in enumerate(NAME):
            for c, s in enumerate(line):
                x, y, d = x0 + c * cw, y0 + r * ch, SIDES.get(s, '')
                if s == '█': box(x, y, cw, ch, RED)
                if 'l' in d: box(x, y + my, mx + th, th, RED)
                if 'r' in d: box(x + mx, y + my, cw - mx, th, RED)
                if 'u' in d: box(x + mx, y, th, my + th, RED)
                if 'd' in d: box(x + mx, y + my, th, ch - my, RED)
    raw = b''.join(b'\0' + r for r in rows)
    chunk = lambda k, d: struct.pack('>I', len(d)) + k + d + struct.pack('>I', zlib.crc32(k + d))
    (OUT / size).mkdir(parents=True, exist_ok=True)
    (OUT / size / f'{file}.png').write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', W, H, 8, 2, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))


if __name__ == '__main__':
    with ProcessPoolExecutor(4) as pool:
        for job in [pool.submit(picture, size, file) for size in SIZES for file in PICTURES]: job.result()
