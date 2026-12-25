#!/usr/bin/env python3
"""Builds the Windows 10/11 version of ANROX OS from the Linux one: python build.py -> dist/ANROX-OS-Windows.zip
Needs ffmpeg and the C# compiler that ships with Windows."""
import json, re, shutil, struct, subprocess, zipfile, zlib
from pathlib import Path

import icons_user

HERE = Path(__file__).resolve().parent
LINUX = next(p for p in (HERE.parent, HERE.parents[1] / 'Anrox OS') if (p / 'root').is_dir())      # the Linux version lends its sounds, logo and cursor art
APP = LINUX / 'root/usr/share/anrox-desktop'
OUT = HERE / 'dist/ANROX-OS-Windows'
F = OUT / 'files'
WALLS = next(p for p in (HERE.parents[1] / 'Wallpapers', HERE.parents[1] / 'AnroxComputers/Wallpapers') if p.is_dir())
shutil.rmtree(HERE / 'dist', ignore_errors=True)
for d in ('cursors', 'icons', 'sounds'): (F / d).mkdir(parents=True)

src = (LINUX / 'tools/gen_assets.py').read_text(encoding='utf8')
ART = {n: re.search(rf"^{n} = '''\n(.*?)'''", src, re.S | re.M)[1].split('\n')[:-1] for n in ('ARROW', 'HAND', 'TEXT', 'WAIT')}
RGB = {'X': (0xf0, 0x5a, 0x5a), 'o': (0x14, 2, 2), 'r': (0xd2, 0x1e, 0x1e), 'w': (0xff, 0xf1, 0xf1), 'd': (0x62, 5, 5), 'k': (0x0d, 2, 2), 'R': (0x9e, 0, 0)}


def grid(w, h): return [['.'] * w for _ in range(h)]


def outlined(points, w, h):
    """Red outline around a dark body given as a set of points."""
    g = grid(w, h)
    for x, y in points:
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                if 0 <= x + i < w and 0 <= y + j < h: g[y + j][x + i] = 'X'
    for x, y in points: g[y][x] = 'o'
    return [''.join(r) for r in g]


def ns():
    p = {(5, y) for y in range(1, 20)}
    for i in range(1, 5): p |= {(x, 1 + i) for x in range(5 - i, 6 + i) if i < 5} | {(x, 19 - i) for x in range(5 - i, 6 + i)}
    return p


def diag():
    p = {(i, i) for i in range(1, 16)} | {(i + 1, i) for i in range(2, 14)}
    for i in range(5): p |= {(x, 1 + i) for x in range(1, 6 - i)} | {(15 - x, 15 - i) for x in range(0, 5 - i)}
    return p


NS, DG = ns(), diag()
MOVE = {(10, y) for y in range(1, 20)} | {(x, 10) for x in range(1, 20)}
for i in range(1, 4):
    for j in range(-i, i + 1): MOVE |= {(10 + j, 1 + i), (10 + j, 19 - i), (1 + i, 10 + j), (19 - i, 10 + j)}
NO = {(x, y) for x in range(1, 18) for y in range(1, 18) if 36 <= (x - 9) ** 2 + (y - 9) ** 2 <= 66 or (abs(x - y) <= 1 and (x - 9) ** 2 + (y - 9) ** 2 < 50)}
UP = {(5, y) for y in range(1, 17)} | {(x, 1 + i) for i in range(1, 5) for x in range(5 - i, 6 + i)}
CROSS = {(9, y) for y in range(1, 18) if y != 9} | {(x, 9) for x in range(1, 18) if x != 9}
PEN = {(1 + i + a, 14 - i + b) for i in range(12) for a in (0, 1) for b in (0, 1)}


def beside(base, extra, x, y):
    w = max(len(base[0]), x + max(map(len, extra))); h = max(len(base), y + len(extra))
    g = grid(w, h)
    for art, ox, oy in ((base, 0, 0), (extra, x, y)):
        for j, row in enumerate(art):
            for i, c in enumerate(row):
                if c != '.': g[oy + j][ox + i] = c
    return [''.join(r) for r in g]


ask = ['.XXXX.', 'XX..XX', '....XX', '...XX.', '..XX..', '......', '..XX..', '..XX..']
mini = ['XXXXXXX', '.XoooX.', '.XrorX.', '..XoX..', '..XoX..', '.XoroX.', '.XrrrX.', 'XXXXXXX']
CURSORS = {
    'arrow': (ART['ARROW'], (0, 0)), 'hand': (ART['HAND'], (5, 0)), 'text': (ART['TEXT'], (3, 7)), 'wait': (ART['WAIT'], (6, 8)),
    'help': (beside(ART['ARROW'], ask, 13, 2), (0, 0)), 'working': (beside(ART['ARROW'], mini, 13, 1), (0, 0)),
    'ns': (outlined(NS, 11, 21), (5, 10)), 'we': (outlined({(y, x) for x, y in NS}, 21, 11), (10, 5)),
    'nwse': (outlined(DG, 17, 17), (8, 8)), 'nesw': (outlined({(16 - x, y) for x, y in DG}, 17, 17), (8, 8)),
    'move': (outlined(MOVE, 21, 21), (10, 10)), 'no': (outlined(NO, 19, 19), (9, 9)), 'up': (outlined(UP, 11, 18), (5, 0)),
    'cross': (outlined(CROSS, 19, 19), (9, 9)), 'pen': (outlined(PEN, 16, 17), (1, 15)),
}


def dib(art, side, k, ox=0, oy=0, pal=RGB):
    """32-bit picture with its mask, the way .cur and .ico files keep it."""
    px, mask = bytearray(), bytearray()
    for y in range(side - 1, -1, -1):
        bits = 0
        for x in range(side):
            j, i = (y - oy) // k, (x - ox) // k
            c = pal.get(art[j][i]) if 0 <= j < len(art) and 0 <= i < len(art[j]) else None
            px += bytes((c[2], c[1], c[0], 255)) if c else b'\0\0\0\0'
            bits = bits << 1 | (c is None)
        pad = (-side) % 32
        mask += (bits << pad).to_bytes((side + pad) // 8, 'big')
    return struct.pack('<IiiHHIIiiII', 40, side, side * 2, 1, 32, 0, len(px) + len(mask), 0, 0, 0, 0) + px + mask


def container(kind, images):
    head, body, at = struct.pack('<HHH', 0, kind, len(images)), b'', 6 + 16 * len(images)
    for side, a, b, data in images:
        head += struct.pack('<BBBBHHII', side & 255, side & 255, 0, 0, a, b, len(data), at + len(body)); body += data
    return head + body


for name, (art, hot) in CURSORS.items():
    assert max(len(art), max(map(len, art))) <= 24, name
    (F / 'cursors' / f'{name}.cur').write_bytes(container(2, [(s, hot[0] * k, hot[1] * k, dib(art, s, k))
                                                               for s, k in ((32, 1), (40, 1), (48, 2), (64, 2), (96, 3), (128, 4))]))

# icons: the theme's own names in icons/system, the rest of the drawn set in icons/windows
drawn, own = icons_user.load()
for d in ('system', 'windows'): (F / 'icons' / d).mkdir()
for name, p in own.items(): (F / 'icons/system' / f'{name}.ico').write_bytes(icons_user.ico(p))
for name in ('computer', 'home', 'network', 'bin-empty', 'bin-full'): shutil.move(F / 'icons/system' / f'{name}.ico', F / 'icons')
for name, p in drawn.items(): (F / 'icons/windows' / f'{name}.ico').write_bytes(icons_user.ico(p))
TOP = ('computer', 'home', 'network', 'bin-empty', 'bin-full')
where = lambda v: f'{v}.ico' if v in TOP else f'system\\{v}.ico' if v in own else f'windows\\{v}.ico'
# account picture: the 38x55 logo sprite (12 px blocks in logo.png) in the middle of a 64x64 square, as on the Linux sign-in screen
px = subprocess.run(['ffmpeg', '-v', 'error', '-i', APP / 'shell/assets/logo.png', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-'], capture_output=True, check=True).stdout
face = [[(0x1a, 3, 3, 255)] * 64 for _ in range(64)]
for y in range(55):
    for x in range(38):
        c = tuple(px[((36 + y * 12) * 724 + 140 + x * 12) * 4:][:4])
        if c[3] > 127: face[4 + y][13 + x] = c[:3] + (255,)
(OUT / 'avatar.png').write_bytes(icons_user.png(face))
names = {n.lower(): where(v) for n, v in json.loads((HERE / 'icon_names.json').read_text(encoding='utf8')).items()}
names.update({n.lower(): f'windows\\{n}.ico' for n in drawn})
for line in (HERE / 'icon_refs.txt').read_text(encoding='utf8').splitlines():
    if line and line[0] != '#':
        ref, v = line.split(' = '); assert v in own or v in drawn, line; names[ref] = where(v)
(F / 'icons/names.json').write_text(json.dumps(names, indent=0, sort_keys=True), encoding='utf8')
ff = lambda *a: subprocess.run(['ffmpeg', '-v', 'error', '-y', *map(str, a)], check=True, cwd=HERE)
logo = APP / 'shell/assets/logo.png'
pics = []
for s in (16, 24, 32, 48, 64, 256):
    ff('-i', logo, '-vf', f'scale={s}:{s}:flags=area', '-frames:v', 1, '-update', 1, HERE / 'dist/tmp.png')
    if s == 256: pics.append((s, 1, 32, (HERE / 'dist/tmp.png').read_bytes())); continue
    px = subprocess.run(['ffmpeg', '-v', 'error', '-i', HERE / 'dist/tmp.png', '-vf', 'vflip', '-f', 'rawvideo', '-pix_fmt', 'bgra', '-'], capture_output=True, check=True).stdout
    mask = bytes((s + 31) // 32 * 4 * s)
    pics.append((s, 1, 32, struct.pack('<IiiHHIIiiII', 40, s, s * 2, 1, 32, 0, len(px) + len(mask), 0, 0, 0, 0) + px + mask))
(F / 'icons/anrox.ico').write_bytes(container(1, pics))

# wallpaper: logo and name, ready-made for each screen size; install.ps1 takes the matching one
banner = [re.sub(r'\$\w+', '', l) for l in (APP / 'bin/anrox-banner').read_text(encoding='utf8').split('<<L\n')[1].split('\nL\n')[0].split('\n')]
(F / 'banner.txt').write_text('\n'.join(banner) + '\n', encoding='utf8', newline='\r\n')
(F / 'wallpapers').mkdir()
for d in filter(Path.is_dir, WALLS.iterdir()):
    shutil.copy(d / 'logo-name.png', F / 'wallpapers' / f'{d.name}.png')
    if (d / 'lock.png').exists(): shutil.copy(d / 'lock.png', F / 'wallpapers' / f'lock-{d.name}.png')
shutil.copy(WALLS / '3840x2160/logo-name.png', F / 'wallpaper.png')
for w in (APP / 'sounds').glob('*.wav'): shutil.copy(w, F / 'sounds')
ff('-f', 's16le', '-ar', 44100, '-ac', 1, '-i', APP / 'sounds/loop.raw', F / 'sounds/loop.wav')
for t in HERE.glob('dist/tmp.*'): t.unlink()

csc = Path('C:/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe')
subprocess.run([csc, '/nologo', '/target:winexe', '/optimize', '/codepage:65001', f'/win32icon:{F / "icons/anrox.ico"}', f'/win32manifest:{HERE / "app.manifest"}',
                '/r:System.Windows.Forms.dll', '/r:System.Drawing.dll', f'/out:{F / "AnroxFX.exe"}', HERE / 'AnroxFX.cs'], check=True)
for p in (HERE / 'pack').iterdir():
    text = p.read_text(encoding='utf8')
    dest = OUT / p.name if p.suffix in ('.cmd', '.txt') and p.name != 'terminal.cmd' else F / p.name
    dest.write_text(text, encoding='utf-8-sig' if p.suffix in ('.ps1', '.txt') else 'utf8', newline='\r\n')
with zipfile.ZipFile(HERE / 'dist/ANROX-OS-Windows.zip', 'w', zipfile.ZIP_DEFLATED) as z:
    for p in sorted(OUT.rglob('*')):
        if p.is_file(): z.write(p, p.relative_to(OUT.parent).as_posix())
print('ok')
