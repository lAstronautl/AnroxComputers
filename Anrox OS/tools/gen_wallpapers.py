#!/usr/bin/env python3
"""ANCO wallpapers for any screen: logo, logo-name, logo-name-grid, logo-grid, lock (lock screen) and idle (screen saver picture).
Every size is drawn anew in whole pixels, never stretched. Only Python 3 is needed.

  python gen_wallpapers.py                      your own screen, into the folder "my-wallpapers"
  python gen_wallpapers.py 1680x1050            any size, several may be given
  python gen_wallpapers.py 1680x1050 idle       only one picture
  python gen_wallpapers.py all -o ../Wallpapers every size of this repository
"""
import re, struct, sys, zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

SHELL = Path(__file__).resolve().parent.parent / 'root/usr/share/anrox-desktop/shell'
BG, RED, GRID = (5, 0, 0), (0x9e, 0, 0), (0x42, 6, 6)
SIZES = ('1280x720 1366x768 1600x900 1920x1080 2560x1440 3840x2160 '     # 16:9
         '1280x800 1920x1200 2560x1600 '                                # 16:10
         '2560x1080 3440x1440 '                                         # ultrawide
         '1080x1920 1080x2400 1440x3200').split()                       # phones


def read_png(path):
    """Pixels of a plain 8-bit RGBA PNG."""
    d = path.read_bytes(); pos, idat = 8, b''
    w, h, *kind = struct.unpack('>IIBBBBB', d[16:29]); assert kind == [8, 6, 0, 0, 0], f'{path}: expected an 8-bit RGBA PNG'
    while pos < len(d):
        size = int.from_bytes(d[pos:pos + 4], 'big')
        if d[pos + 4:pos + 8] == b'IDAT': idat += d[pos + 8:pos + 8 + size]
        pos += size + 12
    data = zlib.decompress(idat); step = w * 4; out = bytearray(); prev = bytes(step)
    for y in range(h):
        f, row = data[y * (step + 1)], bytearray(data[y * (step + 1) + 1:(y + 1) * (step + 1)])
        for i in range(step) if f else ():
            a, b, c = (row[i - 4], prev[i], prev[i - 4]) if i > 3 else (0, prev[i], 0)
            if f == 4:
                pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                add = a if pa <= pb and pa <= pc else b if pb <= pc else c
            else: add = (0, a, b, (a + b) // 2)[f]
            row[i] = (row[i] + add) & 255
        out += row; prev = row
    return out


src = read_png(SHELL / 'assets/logo.png')
# the 724 px logo is a 38x55 sprite in 12 px blocks that starts at 134,30
SPRITE = [[src[((36 + y * 12) * 724 + 140 + x * 12) * 4:][:4] for x in range(38)] for y in range(55)]
NAME = re.findall(r'"([^"\n]+?)(?:\\n)?"', (SHELL / 'Logo.qml').read_text(encoding='utf8'))[-6:]
SIDES = {'═': 'lr', '║': 'ud', '╗': 'ld', '╔': 'rd', '╝': 'lu', '╚': 'ru'}


PICTURES = {'logo': (0, 0), 'logo-name': (1, 0), 'logo-name-grid': (1, 1), 'logo-grid': (0, 1), 'lock': (1, 1), 'idle': (0, 0)}
LOCK_TEXT = ('ANROX OS // ЗАКРЫТАЯ КОРПОРАТИВНАЯ СЕТЬ', 'СЕАНС ЗАБЛОКИРОВАН', 'ДОСТУП ТОЛЬКО ДЛЯ СОТРУДНИКОВ')
IDLE_TEXT = ('ANROX OS // ПОСТ ОХРАНЫ', 'ОПЕРАТОР', 'ОТСУТСТВУЕТ', 'РАБОЧЕЕ МЕСТО ПОД НАБЛЮДЕНИЕМ', 'НИЧЕГО НЕ ТРОГАТЬ. КОРПОРАТ СМОТРИТ.')
# 5x7 letters, one number per row
FONT = {k: [int(c, 32) for c in v] for k, v in {
    'А': 'ehhvhhh', 'В': 'uhhuhhu', 'Д': '6aaaavh', 'Е': 'vgguggv', 'З': 'eh161he', 'И': 'hhjlphh', 'Й': 'ahjlphh', 'К': 'hiokoih', 'Л': '79999ph', 'Н': 'hhhvhhh',
    'О': 'ehhhhhe', 'П': 'vhhhhhh', 'Р': 'uhhuggg', 'С': 'ehggghe', 'Т': 'v444444', 'У': 'hhhf1he', 'Ы': 'hhhpllp', 'Ь': 'ggguhhu', 'Я': 'fhhf59h', 'Б': 'vgguhhu', 'Х': 'hha4ahh', 'Г': 'vgggggg', 'М': 'hrllhhh', 'Ю': 'illtlli', 'Ч': 'hhhf111', '.': '00000cc',
    'A': 'ehhvhhh', 'N': 'hhpljhh', 'R': 'uhhukih', 'O': 'ehhhhhe', 'X': 'hha4ahh', 'S': 'fgge11u', '/': '112488g', ' ': '0000000'}.items()}
LOCK = """
....rrrr....
...rllllr...
..rl....lr..
..rl....lr..
..rl....lr..
rrrrrrrrrrrr
rllllllllllr
rlrrrrrrrrdr
rlrrrkkrrrdr
rlrrrkkrrrdr
rlrrrkkrrrdr
rlrrrrrrrrdr
rddddddddddr
rrrrrrrrrrrr""".strip().split('\n')
INK = {'r': (0x9e, 0, 0), 'l': (0xf0, 0x5a, 0x5a), 'd': (0x62, 5, 5), 'k': (5, 0, 0)}


def picture(size, file, out):
    W, H = map(int, size.split('x'))
    name, grid = PICTURES[file]
    unit = H / 1080 if W > H else W / 1080 * 1.25
    px = max(1, round((9 if name else 12) * unit))          # one sprite pixel
    row = bytearray(bytes(BG) * W)
    rows = [bytearray(row) for _ in range(H)]

    def box(x, y, w, h, c):
        for j in range(y, y + h): rows[j][x * 3:(x + w) * 3] = bytes(c) * w

    def write(line, x0, y0, t, color):
        for i, letter in enumerate(line):
            for y, bits in enumerate(FONT[letter]):
                for x in range(5):
                    if bits >> 4 - x & 1: box(x0 + (i * 6 + x) * t, y0 + y * t, t, t, color)

    def sign():                 # a warning board: huge dark logo running off the edge, only its cube glows like an eye
        wide = W > H; t = max(1, round(3 * unit)); L = 4 * t; P = max(1, round((H / 30 if wide else W / 34) / L)) * L
        cx, cy = (W * 19 // 100, H * 44 // 100 // L * L) if wide else (W // 2, H * 31 // 100 // L * L)
        def cell(x, y, w, h, c):
            x1, y1 = min(W, x + w), min(H, y + h); x, y = max(0, x), max(0, y)
            if x1 > x and y1 > y: box(x, y, x1 - x, y1 - y, c)
        for y, line in enumerate(SPRITE):
            for x, p in enumerate(line):
                if p[3] > 127:
                    eye = 11 <= x <= 26 and 8 <= y <= 23 and abs(x - 18.5) + abs(y - 15.5) < 11.5
                    cell(cx + (x - 19) * P, cy + (y - 16) * P, P, P, p[:3] if eye else tuple(round(v * 0.3) for v in p[:3]))
        for y in range(0, H, L): cell(0, y, W, t, BG)                              # lines of an old screen
        band, step = 14 * t, 12 * t                                                     # red and black stripes
        for y0 in (0, H - band):
            cell(0, y0, W, band, BG)
            for j in range(0, band, 2 * t):
                for x in range(-2 * step + (step * 2 - j) % (2 * step), W, 2 * step): cell(x, y0 + j, step, 2 * t, RED)
        cell(0, band, W, t, (0x62, 5, 5)); cell(0, H - band - t, W, t, (0x62, 5, 5))
        head, one, two, *small = IDLE_TEXT; long = len(two) * 6 - 1; T = (W * 42 // 100 if wide else W * 86 // 100) // long
        x0 = W - 24 * t - long * T if wide else (W - long * T) // 2; y0 = (H - 22 * T) // 2 if wide else H * 66 // 100
        q = min(t, max(1, long * T // (max(map(len, small)) * 6 - 1)))
        write(head, x0, y0 - 16 * q, q, (0xf0, 0x5a, 0x5a)); write(one, x0, y0 + 2 * T, T, (0xd2, 0x1e, 0x1e)); write(two, x0, y0 + 12 * T, T, (0xff, 0xf1, 0xf1))
        for n, line in enumerate(small): write(line, x0, y0 + 22 * T + (4 + n * 12) * q, q, (0xd2, 0x1e, 0x1e) if n else (0xf0, 0x5a, 0x5a))

    if grid:
        cell, line = round(40 * unit), max(1, round(unit))
        for x in range(W // 2 % cell, W, cell): box(x, 0, min(line, W - x), H, GRID)
        for y in range(H // 2 % cell, H, cell): box(0, y, W, min(line, H - y), GRID)
    cw, ch, gap = px, px * 2, px * 5
    top = (H - 55 * px - (gap + 6 * ch if name else 0)) // 2
    left = (W - 38 * px) // 2; mid = W // 2
    if file == 'lock':
        half = max(map(len, NAME)) * cw // 2; mid = W - half - round(70 * unit); left = mid - 19 * px
        t = max(1, round(3 * unit)); x0 = y0 = round(48 * unit)             # padlock and three lines, top left
        for y, line in enumerate(LOCK):
            for x, c in enumerate(line):
                if c in INK: box(x0 + x * 2 * t, y0 + y * 2 * t, 2 * t, 2 * t, INK[c])
        for n, line in enumerate(LOCK_TEXT): write(line, x0 + 30 * t, y0 + n * 10 * t, t, ((0xd2, 0x1e, 0x1e), (0xff, 0xf1, 0xf1), (0xb4, 0x3a, 0x3a))[n])
    if file == 'idle': sign()
    for y, line in enumerate(SPRITE if file != 'idle' else ()):
        for x, p in enumerate(line):
            if p[3] > 127: box(left + x * px, top + y * px, px, px, p[:3])
    if name:
        x0, y0 = mid - max(map(len, NAME)) * cw // 2, top + 55 * px + gap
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
    (out / size).mkdir(parents=True, exist_ok=True)
    (out / size / f'{file}.png').write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', W, H, 8, 2, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))


def own_screen():
    try:                    # Windows: real pixels, whatever the display scale
        import ctypes
        ctypes.windll.user32.SetProcessDPIAware(); return '%dx%d' % tuple(ctypes.windll.user32.GetSystemMetrics(i) for i in (0, 1))
    except (ImportError, AttributeError): pass
    try:
        import tkinter
        t = tkinter.Tk(); t.withdraw(); return f'{t.winfo_screenwidth()}x{t.winfo_screenheight()}'
    except Exception: sys.exit('Cannot read the screen size, give it yourself: gen_wallpapers.py 1920x1080')


def main(args):
    if '-h' in args or '--help' in args: print(__doc__); return
    out = Path('my-wallpapers')
    if '-o' in args:
        i = args.index('-o'); assert len(args) > i + 1, '-o needs a folder'; out = Path(args[i + 1]); args = args[:i] + args[i + 2:]
    sizes, files = [], []
    for a in args:
        a = a.lower().replace('х', 'x').replace('*', 'x')           # a Cyrillic "х" is easy to type by mistake
        if a == 'all': sizes += SIZES
        elif a in PICTURES: files.append(a)
        elif re.fullmatch(r'\d+x\d+', a) and all(320 <= int(n) <= 16384 for n in a.split('x')): sizes.append(a)
        else: sys.exit(f'Not understood: {a}. Give a size such as 1680x1050 (320 to 16384), "all" or a picture: {", ".join(PICTURES)}')
    sizes = sizes or [own_screen()]; wide = lambda s: int(s.split('x')[0]) > int(s.split('x')[1])
    jobs = [(s, f, out) for s in dict.fromkeys(sizes) for f in files or PICTURES if f != 'lock' or wide(s)]
    with ProcessPoolExecutor(4) as pool:
        for job in [pool.submit(picture, *j) for j in jobs]: job.result()
    print(f'{len(jobs)} pictures: {", ".join(dict.fromkeys(sizes))} -> {out.resolve()}')


if __name__ == '__main__': main(sys.argv[1:])
