#!/usr/bin/env python3
"""Generates the sounds, cursors and CRT textures of ANROX OS (standard library only; ffmpeg for the site's files).

usage: gen_assets.py <path to AnroxComputer-Site>
"""
import math
import random
import struct
import subprocess
import sys
import wave
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / 'root/usr/share'
APP = ROOT / 'anrox-desktop'
SITE = Path(sys.argv[1])
SR = 44100
random.seed(1984)


# ---------- sounds ----------

def save(name, samples):
    data = b''.join(struct.pack('<h', int(max(-1, min(1, s)) * 32000)) for s in samples)
    with wave.open(str(APP / 'sounds' / f'{name}.wav'), 'wb') as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(SR)
        out.writeframes(data)


def bandpass(samples, freq, q=1.0):
    """RBJ band-pass, the same filter the site uses for its key click."""
    w = 2 * math.pi * freq / SR
    alpha = math.sin(w) / (2 * q)
    a0 = 1 + alpha
    b0, b2, a1, a2 = alpha / a0, -alpha / a0, -2 * math.cos(w) / a0, (1 - alpha) / a0
    x1 = x2 = y1 = y2 = 0.0
    out = []
    for x in samples:
        y = b0 * x + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, x, y1, y
        out.append(y)
    return out


def noise(seconds, power=2):
    n = int(SR * seconds)
    return [random.uniform(-1, 1) * (1 - i / n) ** power for i in range(n)]


def silence(seconds):
    return [0.0] * int(SR * seconds)


def mix(*tracks):
    out = [0.0] * max(at + len(t) for at, t in tracks)
    for at, track in tracks:
        for i, s in enumerate(track):
            out[at + i] += s
    return out


def speaker(freq, seconds, gain=0.22):
    """PC speaker: a square wave with softened edges."""
    n = int(SR * seconds)
    out, low = [], 0.0
    for i in range(n):
        s = 1.0 if (i * freq / SR) % 1 < 0.5 else -1.0
        low += (s - low) * 0.35
        out.append(low * gain * min(1, i / 60, (n - i) / 200))
    return out


def click(freq, gain):
    return [s * gain for s in bandpass(noise(0.012), freq)] + silence(0.02)


def seek(gain=1.0):
    """One hard-disk head movement: a dull knock."""
    body = bandpass(noise(0.022, 3), random.uniform(420, 900), 2.5)
    return [s * gain for s in body]


def relay(gain=1.0):
    return mix((0, [s * gain for s in bandpass(noise(0.02, 3), 1300, 1.5)]),
               (int(SR * 0.028), [s * gain * 0.6 for s in bandpass(noise(0.015, 3), 2400, 1.5)]))


save('hover', click(2300, 0.35))
save('key', click(1900, 0.9))
save('tick', click(2700, 0.45))
save('open', mix((0, relay(1.6)), (int(SR * 0.05), speaker(660, 0.045, 0.1)), (int(SR * 0.1), speaker(990, 0.06, 0.1))))
save('close', mix((0, relay(1.4)), (int(SR * 0.05), speaker(740, 0.045, 0.09)), (int(SR * 0.1), speaker(440, 0.07, 0.09))))
save('menu', mix((0, click(1500, 1.2)), (int(SR * 0.03), speaker(880, 0.035, 0.08))))
save('notify', speaker(1040, 0.08) + silence(0.05) + speaker(1040, 0.08) + silence(0.05) + speaker(1390, 0.13))
save('error', speaker(220, 0.16, 0.28) + silence(0.05) + speaker(165, 0.3, 0.28))
save('volume', speaker(700, 0.03, 0.13))
save('post', speaker(1000, 0.16, 0.2))

disk, at = [(0, silence(0.9))], 0.0
while at < 0.8:
    disk.append((int(SR * at), seek(random.uniform(0.7, 1.5))))
    at += random.choice([0.018, 0.024, 0.03, 0.05, 0.09])
save('disk', mix(*disk))

# power off: relay, a falling whine of the flyback transformer and spinning-down hum
n, phase, hum, down = int(SR * 1.9), 0.0, 0.0, []
for i in range(n):
    k = i / n
    phase += 2 * math.pi * (2600 * (1 - k) ** 3 + 45) / SR
    hum += 2 * math.pi * (110 * (1 - k) + 25) / SR
    down.append((math.sin(phase) * 0.12 * (1 - k) ** 2 + math.sin(hum) * 0.34 * (1 - k)) * min(1, i / 300))
save('poweroff', mix((0, relay(2.2)), (int(SR * 0.05), down)))

audio = SITE / 'assets/audio'
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', audio / 'console-start.mp3', '-ac', '1', '-ar', '44100', '-af', 'volume=0.8',
                APP / 'sounds/start.wav'], check=True)
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', audio / 'console-loop.mp3', '-ac', '1', '-ar', '44100', '-f', 's16le',
                APP / 'sounds/loop.raw'], check=True)


# ---------- textures ----------

def png(path, width, height, pixel):
    rows = b''.join(b'\0' + b''.join(bytes(pixel(x, y)) for x in range(width)) for y in range(height))

    def chunk(kind, data):
        return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data))

    path.write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', width, height, 8, 6, 0, 0, 0))
                     + chunk(b'IDAT', zlib.compress(rows, 9)) + chunk(b'IEND', b''))


SHELL = APP / 'shell/assets'
png(SHELL / 'scanlines.png', 4, 3, lambda x, y: (0, 0, 0, 52 if y == 2 else 0))


def vignette(x, y):
    d = math.hypot((x - 127.5) / 127.5, (y - 71.5) / 71.5) / math.sqrt(2)
    # dithered so the slow gradient does not band on black
    return 0, 0, 0, int(max(0, min(1, (d - 0.62) / 0.38)) * 107 + random.random())


png(SHELL / 'vignette.png', 256, 144, vignette)
png(SHELL / 'grid.png', 32, 32, lambda x, y: (98, 5, 5, 70 if x == 0 or y == 0 else 0))
png(SHELL / 'noise.png', 128, 32, lambda x, y: (240, 90, 90, random.choice([0, 0, 0, 20, 60, 110])))
for size, name in ((724, 'logo.png'), (32, 'logo-small.png'), (181, 'logo-lock.png')):
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', SITE / 'assets/img/Anrox_logo_724x724.png', '-vf',
                    f'scale={size}:{size}:flags=area', '-update', '1', '-frames:v', '1', SHELL / name], check=True)

icon = ROOT / 'icons/hicolor/128x128/apps'
icon.mkdir(parents=True, exist_ok=True)
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', SITE / 'assets/img/Anrox_logo_724x724.png', '-vf',
                'scale=128:128:flags=area', '-update', '1', '-frames:v', '1', icon / 'anrox-desktop.png'], check=True)


# ---------- cursors (Xcursor format): X outline, o fill, . transparent ----------

ARROW = '''
X...........
XX..........
XoX.........
XooX........
XoooX.......
XooooX......
XoooooX.....
XooooooX....
XoooooooX...
XooooooooX..
XoooooXXXXX.
XooXooX.....
XoX.XooX....
XX..XooX....
X....XooX...
.....XooX...
......XX....
'''
HAND = '''
.....XX.........
....XooX........
....XooX........
....XooX........
....XooXXX......
....XooXooXXX...
....XooXooXooXX.
.XX.XooXooXooXoX
XooXXooooooooXoX
XoooXooooooooooX
.XooXooooooooooX
..XoooooooooooooX
..XoooooooooooX.
...XooooooooooX.
...XoooooooooX..
....XooooooooX..
....XXXXXXXXXX..
'''
TEXT = '''
XXX.XXX
XoooooX
XXXoXXX
..XoX..
..XoX..
..XoX..
..XoX..
..XoX..
..XoX..
..XoX..
..XoX..
..XoX..
XXXoXXX
XoooooX
XXX.XXX
'''
WAIT = '''
XXXXXXXXXXXXX
XoooooooooooX
XXXXXXXXXXXXX
.XoooooooooX.
.XorororoooX.
..XorororoX..
...XorooX....
....XoX......
....XoX......
...XoroX.....
..XoororoX...
.XooroororoX.
.XrrrrrrrrrX.
XXXXXXXXXXXXX
XoooooooooooX
XXXXXXXXXXXXX
'''
COLORS = {'X': (0xf0, 0x5a, 0x5a), 'o': (0x14, 0x02, 0x02), 'r': (0xd2, 0x1e, 0x1e)}


def cursor(names, art, hot):
    rows = art.strip('\n').split('\n')
    images = []
    for nominal, scale in ((24, 1), (32, 2), (48, 2)):
        side = nominal if nominal >= 24 * scale else 24 * scale
        pixels = []
        for y in range(side):
            for x in range(side):
                row = rows[y // scale] if y // scale < len(rows) else ''
                color = COLORS.get(row[x // scale] if x // scale < len(row) else '.')
                pixels.append(0xff000000 | color[0] << 16 | color[1] << 8 | color[2] if color else 0)
        images.append((nominal, side, hot[0] * scale, hot[1] * scale, pixels))
    toc, body, offset = b'', b'', 16 + 12 * len(images)
    for nominal, side, hx, hy, pixels in images:
        toc += struct.pack('<III', 0xfffd0002, nominal, offset + len(body))
        body += struct.pack('<9I', 36, 0xfffd0002, nominal, 1, side, side, hx, hy, 0) + struct.pack(f'<{len(pixels)}I', *pixels)
    data = b'Xcur' + struct.pack('<III', 16, 0x10000, len(images)) + toc + body
    for name in names:
        (ROOT / 'icons/Anrox/cursors' / name).write_bytes(data)


cursor(['default', 'left_ptr', 'arrow', 'top_left_arrow'], ARROW, (0, 0))
cursor(['pointer', 'hand1', 'hand2', 'pointing_hand'], HAND, (5, 0))
cursor(['text', 'xterm', 'ibeam'], TEXT, (3, 7))
cursor(['wait', 'watch', 'progress', 'left_ptr_watch'], WAIT, (6, 8))
(ROOT / 'icons/Anrox/index.theme').write_text('[Icon Theme]\nName=Anrox\nComment=ANROX OS pixel cursors\nInherits=Adwaita\n', newline='\n')

# ---------- window buttons (XBM, tinted by labwc) ----------

BUTTONS = {
    'close': ['XX......XX', 'XXX....XXX', '.XXX..XXX.', '..XXXXXX..', '...XXXX...', '...XXXX...', '..XXXXXX..', '.XXX..XXX.', 'XXX....XXX', 'XX......XX'],
    'max': ['XXXXXXXXXX', 'XXXXXXXXXX', 'X........X', 'X........X', 'X........X', 'X........X', 'X........X', 'X........X', 'X........X', 'XXXXXXXXXX'],
    'max_toggled': ['..XXXXXXXX', '..XXXXXXXX', '..X......X', 'XXXXXXXX.X', 'XXXXXXXX.X', 'X......X.X', 'X......XXX', 'X......X..', 'X......X..', 'XXXXXXXX..'],
    'iconify': ['..........'] * 8 + ['XXXXXXXXXX', 'XXXXXXXXXX'],
    'menu': ['XXXXXXXXXX', 'XXXXXXXXXX', '..........', '..........', 'XXXXXXXXXX', 'XXXXXXXXXX', '..........', '..........', 'XXXXXXXXXX', 'XXXXXXXXXX'],
}
for name, rows in BUTTONS.items():
    data = []
    for row in rows:
        bits = sum(1 << i for i, c in enumerate(row) if c == 'X')
        data += [f'0x{bits & 255:02x}', f'0x{bits >> 8:02x}']
    (ROOT / f'themes/Anrox/labwc/{name}.xbm').write_text(
        f'#define {name}_width 10\n#define {name}_height 10\nstatic unsigned char {name}_bits[] = {{ {", ".join(data)} }};\n', newline='\n')
