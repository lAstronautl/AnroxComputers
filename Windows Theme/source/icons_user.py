"""The hand-drawn 32x32 icon set (icons/*.png, named after the Windows icon each one replaces) turned into .ico files.
Icons of the theme itself (folder, drive, type-text...) use the drawing with the same meaning; the few without one are drawn separately in icons/theme."""
import re, struct, zlib
from collections import Counter
from pathlib import Path


DIR = Path(__file__).resolve().parent / 'icons'
N = 32
SAME = {
    'computer': 'shell32-8240', 'home': 'imageres-178', 'network': 'imageres-152', 'bin-empty': 'shell32-191', 'bin-full': 'shell32-192',
    'folder': 'shell32-16819', 'folder-open': 'shell32-16820', 'folder-documents': 'shell32-235', 'folder-pictures': 'shell32-236', 'folder-music': 'shell32-237',
    'user-desktop': 'shell32-43', 'folder-favorites': 'shell32-173', 'folder-contacts': 'imageres-178', 'folder-links': 'shell32-34', 'folder-search': 'imageres-1025',
    'drive': 'shell32-9', 'drive-usb': 'imageres-91', 'drive-net': 'shell32-10', 'drive-cd': 'shell32-12', 'quick-access': 'shell32-44',
    'libraries': 'imageres-148', 'control-panel': 'control.exe', 'cloud': 'imageres-1404', 'program': 'shell32-3', 'type-unknown': 'shell32-1',
    'type-text': 'shell32-152', 'type-config': 'shell32-151', 'type-document': 'shell32-2', 'type-image': 'shell32-16823', 'type-audio': 'shell32-225',
    'type-video': 'shell32-16825', 'type-archive': 'imageres-175', 'type-disc': 'imageres-5205', 'type-library': 'shell32-154', 'type-font': 'shell32-155',
    'type-installer': 'msiexec.exe', 'type-theme': 'desk.cpl'}


def read_png(path):
    d = path.read_bytes(); pos, idat = 8, b''
    w, h, *kind = struct.unpack('>IIBBBBB', d[16:29])
    assert (w, h, *kind) == (N, N, 8, 6, 0, 0, 0), f'{path}: expected a 32x32 RGBA PNG'
    while pos < len(d):
        size = int.from_bytes(d[pos:pos + 4], 'big')
        if d[pos + 4:pos + 8] == b'IDAT': idat += d[pos + 8:pos + 8 + size]
        pos += size + 12
    data = zlib.decompress(idat); step = w * 4; rows, prev = [], bytes(step)
    for y in range(h):
        f, row = data[y * (step + 1)], bytearray(data[y * (step + 1) + 1:(y + 1) * (step + 1)])
        for i in range(step):
            a, b, c = (row[i - 4], prev[i], prev[i - 4]) if i > 3 else (0, prev[i], 0)
            if f == 4:
                pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                add = a if pa <= pb and pa <= pc else b if pb <= pc else c
            else: add = (0, a, b, (a + b) // 2)[f]
            row[i] = (row[i] + add) & 255
        prev = row; rows.append([tuple(row[i:i + 4]) if row[i + 3] else (0, 0, 0, 0) for i in range(0, step, 4)])
    return rows


def sized(p, s):
    if s % N == 0: k = s // N; return [[c for c in r for _ in range(k)] for r in p for _ in range(k)]
    src = [[c for c in r for _ in range(3)] for r in p for _ in range(3)] if s > 16 else p; n = len(src); out = []
    for y in range(s):          # each pixel takes the colour that covers most of it; brighter ones win ties, so thin marks survive
        row = []
        for x in range(s):
            seen = Counter(src[j][i] for j in range(y * n // s, max(y * n // s + 1, (y + 1) * n // s)) for i in range(x * n // s, max(x * n // s + 1, (x + 1) * n // s)))
            total = sum(seen.values()); clear = sum(v for c, v in seen.items() if c[3] < 128)
            row.append((0, 0, 0, 0) if clear * 2 > total else max((c for c in seen if c[3] >= 128), key=lambda c: (seen[c], sum(c[:3]))))
        out.append(row)
    return out


def png(p):
    n = len(p); chunk = lambda k, d: struct.pack('>I', len(d)) + k + d + struct.pack('>I', zlib.crc32(k + d))
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', n, n, 8, 6, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(b''.join(b'\0' + b''.join(map(bytes, r)) for r in p), 9)) + chunk(b'IEND', b''))


def dib(p):
    s = len(p); px, mask = bytearray(), bytearray()
    for r in reversed(p):
        for c in r: px += bytes((c[2], c[1], c[0], c[3]))
        pad = (-s) % 32; mask += (sum((c[3] < 128) << (s - 1 - i) for i, c in enumerate(r)) << pad).to_bytes((s + pad) // 8, 'big')
    return struct.pack('<IiiHHIIiiII', 40, s, s * 2, 1, 32, 0, len(px) + len(mask), 0, 0, 0, 0) + px + mask


def ico(p):
    pics = [(s, dib(sized(p, s)) if s < 64 else png(sized(p, s))) for s in (16, 20, 24, 32, 40, 48, 64, 96, 256)]
    head, body, at = struct.pack('<HHH', 0, 1, len(pics)), b'', 6 + 16 * len(pics)
    for s, d in pics: head += struct.pack('<BBBBHHII', s & 255, s & 255, 0, 0, 1, 32, len(d), at + len(body)); body += d
    return head + body


def load():
    drawn = {f.name[:-4]: read_png(f) for f in sorted(DIR.glob('*.png'))}
    own = {n: drawn[s] for n, s in SAME.items()}
    own.update({f.name[:-4]: read_png(f) for f in sorted((DIR / 'theme').glob('*.png'))})
    return drawn, own
