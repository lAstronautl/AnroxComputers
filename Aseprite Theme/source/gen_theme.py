#!/usr/bin/env python3
"""ANROX OS theme for Aseprite, derived from its default dark theme (CC-BY-4.0).
usage: gen_theme.py <Aseprite folder> <output folder>   -> <output>/anrox-theme and anrox-theme.aseprite-extension"""
import json, re, shutil, struct, sys, zipfile, zlib
import xml.etree.ElementTree as ET
from pathlib import Path

SRC = Path(sys.argv[1]) / 'data/extensions/aseprite-theme'
OUT = Path(sys.argv[2]) / 'anrox-theme'
N = 304


def read_png(path):
    """RGBA pixels of a plain 8-bit RGBA PNG, the only kind the theme uses."""
    d = path.read_bytes(); pos, idat = 8, b''
    w, hh, *kind = struct.unpack('>IIBBBBB', d[16:29])
    assert kind == [8, 6, 0, 0, 0], f'{path}: expected an 8-bit RGBA PNG'
    while pos < len(d):
        size = int.from_bytes(d[pos:pos + 4], 'big')
        if d[pos + 4:pos + 8] == b'IDAT': idat += d[pos + 8:pos + 8 + size]
        pos += size + 12
    data = zlib.decompress(idat); step = w * 4; out = bytearray(); prev = bytes(step)
    for y in range(hh):
        f, row = data[y * (step + 1)], bytearray(data[y * (step + 1) + 1:(y + 1) * (step + 1)])
        for i in range(step):
            a, b, c = (row[i - 4], prev[i], prev[i - 4]) if i > 3 else (0, prev[i], 0)
            if f == 4:
                pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                add = a if pa <= pb and pa <= pc else b if pb <= pc else c
            else: add = (0, a, b, (a + b) // 2)[f]
            row[i] = (row[i] + add) & 255
        out += row; prev = row
    return out


raw = read_png(SRC / 'dark/sheet.png')
assert len(raw) == N * N * 4, 'unexpected sheet size'
xml = (SRC / 'dark/theme.xml').read_text(encoding='utf8')
h = lambda s: tuple(bytes.fromhex(s))

FACE, BACK, LINE, DEEP, RED, ACCENT, TEXT, DIM, WHITE, AMBER = map(
    h, ('0d0d0d', '1a0505', '240606', '620505', '9e0000', 'f05a5a', 'ff6b6b', 'b45a5a', 'fff1f1', 'ffb000'))
TIP = h('8c0a0a')
EXACT = {'c0c0c0': TEXT, '292b30': FACE, '41444a': BACK, '202125': h('070000'), '52636a': h('7a2c2c'), '826d61': DEEP,
         '9aaa9e': ACCENT, '575b61': h('3a0c0c'), '7c919d': h('d21e1e'), '4b575e': RED, '333333': h('000000'), '2f3136': h('160606'),
         '4069c2': TIP, '6e9adb': WHITE, '2a4185': DEEP, '575757': h('4a1010'), 'd7dbdf': WHITE, '101114': h('030000'),
         'c75a68': AMBER, '1f252d': h('0a0000')}
RAMP = [(0, h('000000')), (45, h('0d0202')), (85, h('3a0c0c')), (130, DIM), (190, TEXT), (255, WHITE)]


def recolor(c):
    key = bytes(c).hex()
    if key in EXACT: return EXACT[key]
    if key == 'ffffff' or (max(c) - min(c) > 60 and c[2] <= max(c[:2])): return c
    y = sum(c) / 3
    for (a, ca), (b, cb) in zip(RAMP, RAMP[1:]):
        if y <= b: return tuple(round(p + (q - p) * (y - a) / (b - a)) for p, q in zip(ca, cb))


for y in range(N):
    for x in range(N):
        if x < 96 and 256 <= y < 272: continue     # colour-model icons keep real colours
        i = (y * N + x) * 4
        if raw[i + 3]: raw[i:i + 3] = bytes(recolor(tuple(raw[i:i + 3])))

PARTS = {}
for tag in re.findall(r'<part [^>]*>', xml):
    a = dict(re.findall(r'(\w+)="([^"]*)"', tag))
    if 'w1' in a:
        PARTS[a['id']] = (int(a['x']), int(a['y']), sum(int(a[k]) for k in ('w1', 'w2', 'w3')), sum(int(a[k]) for k in ('h1', 'h2', 'h3')))


def put(x, y, c):
    raw[(y * N + x) * 4:(y * N + x) * 4 + 4] = bytes(c) + b'\xff'


def bevel(name, fill, light, dark, outline=(0, 0, 0), right=True):
    """A square box: outline, lit top/left, shaded bottom/right. A see-through centre stays see-through."""
    x0, y0, w, hh = PARTS[name]
    hollow = raw[((y0 + hh // 2) * N + x0 + w // 2) * 4 + 3] == 0
    for y in range(hh):
        for x in range(w):
            far = w - 1 - x if right else 9
            d = min(x, y, far, hh - 1 - y)
            if d == 0: c = outline
            elif d == 1: c = light if (y == 1 or x == 1) and far > 1 and hh - 1 - y > 1 else dark
            elif hollow:
                raw[((y0 + y) * N + x0 + x) * 4:((y0 + y) * N + x0 + x) * 4 + 4] = b'\0\0\0\0'; continue
            else: c = fill
            put(x0 + x, y0 + y, c)


UP = dict(light=RED, dark=LINE)
for p, right in (('button', True), ('drop_down_button_left', False), ('drop_down_button_right', True)):
    bevel(f'{p}_normal', FACE, **UP, right=right)
    bevel(f'{p}_hot', DEEP, ACCENT, RED, right=right)
    bevel(f'{p}_focused', FACE, ACCENT, ACCENT, right=right)
    bevel(f'{p}_selected', RED, LINE, ACCENT, right=right)
bevel('toolbutton_normal', FACE, **UP); bevel('toolbutton_hot', DEEP, ACCENT, RED)
bevel('toolbutton_last', BACK, **UP); bevel('toolbutton_pushed', DEEP, LINE, ACCENT)
bevel('buttonset_item_normal', FACE, **UP); bevel('buttonset_item_hot', DEEP, ACCENT, RED)
bevel('buttonset_item_focused', FACE, ACCENT, ACCENT); bevel('buttonset_item_hot_focused', DEEP, WHITE, ACCENT)
bevel('buttonset_item_pushed', DEEP, LINE, ACCENT); bevel('buttonset_item_active', RED, LINE, ACCENT)
for p in ('sunken', 'sunken2', 'sunken_mini'):
    bevel(f'{p}_normal', h('000000'), LINE, RED); bevel(f'{p}_focused', h('000000'), ACCENT, ACCENT)
bevel('menu', FACE, RED, RED)
for p in ('slider', 'mini_slider'):
    bevel(f'{p}_full', RED, ACCENT, DEEP); bevel(f'{p}_empty', h('140303'), LINE, DEEP)
    bevel(f'{p}_full_focused', RED, WHITE, ACCENT); bevel(f'{p}_empty_focused', h('140303'), ACCENT, ACCENT)
bevel('scrollbar_bg', h('140303'), h('140303'), h('140303')); bevel('scrollbar_thumb', RED, ACCENT, DEEP)
bevel('mini_scrollbar_bg', h('140303'), h('140303'), h('140303')); bevel('mini_scrollbar_thumb', RED, ACCENT, DEEP)
bevel('mini_scrollbar_bg_hot', LINE, LINE, LINE); bevel('mini_scrollbar_thumb_hot', ACCENT, WHITE, RED)
bevel('editor_selected', FACE, RED, RED)
# window: title strip, red frame
x0, y0, w, hh = PARTS['window']
for y in range(hh):
    for x in range(w):
        edge = min(x, y, w - 1 - x, hh - 1 - y)
        put(x0 + x, y0 + y, (0, 0, 0) if edge == 0 else RED if edge == 1 or y == 13 else DEEP if y < 13 else FACE)



def brighten(x0, y0, w, hh, c, limit=60):
    """Dark line art that would vanish on the dark face gets a visible colour."""
    for y in range(y0, y0 + hh):
        for x in range(x0, x0 + w):
            i = (y * N + x) * 4
            if raw[i + 3] and sum(raw[i:i + 3]) < limit: raw[i:i + 3] = bytes(c)


for x in (48, 64):
    for y in (64, 80):      # check boxes and radio buttons: black inside, red frame, bright mark
        for j in range(8):
            for k in range(8):
                corner = x == 64 and (j in (0, 7)) and (k in (0, 7))
                edge = j in (0, 7) or k in (0, 7)
                mark = y == 80 and (2 <= j <= 5 and 2 <= k <= 5)
                if corner: raw[((y + j) * N + x + k) * 4:((y + j) * N + x + k) * 4 + 4] = b'\0\0\0\0'
                else: put(x + k, y + j, RED if edge else AMBER if mark else (0, 0, 0))
brighten(32, 80, 9, 5, DEEP); brighten(32, 96, 5, 9, DEEP)          # separators
brighten(240, 60, 12, 12, h('7a2c2c')); brighten(252, 60, 12, 12, TEXT)   # empty frames
for y in (148, 163, 180, 196): brighten(130, y, 12, 8, h('6b3030'))   # disabled arrows

for y in range(80, 90):     # the mark inside the amber warning sign
    for x in range(112, 122):
        i = (y * N + x) * 4
        if raw[i + 3] and tuple(raw[i:i + 3]) not in (AMBER, (0, 0, 0)) and 2 < x - 112 < 7: raw[i:i + 3] = b'\0\0\0'

COLORS = dict(
    text='ff6b6b', text_hot='ffffff', detail_text='c87070', disabled='6b3030', face='0d0d0d', hot_face='620505', selected='9e0000',
    selected_text='ffffff', separator_label='ffffff', background='000000', textbox_text='fff1f1', textbox_face='000000',
    textbox_code_face='140404', entry_suffix='b45a5a', link_text='ffffff', link_hover='ff3b3b', button_normal_text='ff6b6b',
    button_hot_text='ffffff', button_selected_text='ffffff', check_hot_face='3a0c0c', check_focus_face='1a0505', radio_hot_face='3a0c0c',
    radio_focus_face='1a0505', menuitem_normal_text='ff6b6b', menuitem_disabled_text='6b3030', menuitem_normal_face='0d0d0d',
    menuitem_hot_text='ffffff', menuitem_hot_face='9e0000', menuitem_highlight_text='ffffff', menuitem_highlight_face='620505',
    window_face='0d0d0d', window_titlebar_text='fff1f1', window_titlebar_face='620505', editor_face='050000', editor_sprite_border='9e0000',
    editor_sprite_bottom_border='620505', editor_view_face='000000', listitem_normal_text='ff6b6b', listitem_normal_face='050000',
    listitem_selected_text='ffffff', listitem_selected_face='9e0000', slider_empty_text='ffb3b3', slider_full_text='ffffff',
    tab_normal_text='b45a5a', tab_active_text='fff1f1', tab_active_face='000000', popup_window_border='9e0000', tooltip_text='ffffff',
    tooltip_face='8c0a0a', filelist_even_row_text='ff6b6b', filelist_even_row_face='050000', filelist_odd_row_text='ff6b6b',
    filelist_odd_row_face='0d0303', filelist_selected_row_text='ffffff', filelist_selected_row_face='9e0000',
    filelist_disabled_row_text='6b3030', workspace='000000', workspace_text='ff6b6b', workspace_link='ffffff', workspace_link_hover='ff3b3b',
    timeline_normal='1a0505', timeline_normal_text='b45a5a', timeline_hover='620505', timeline_hover_text='ff6b6b', timeline_active='ff6b6b',
    timeline_active_text='fff1f1', timeline_active_hover='f05a5a', timeline_active_hover_text='ffffff', timeline_clicked='9e0000',
    timeline_clicked_text='ffffff', timeline_focused_text='ffffff', timeline_padding='1a0505', timeline_band_highlight='f05a5a',
    timeline_band_bg='9e0000', status_bar_text='b45a5a', status_bar_face='000000', flag_normal='0d0d0d', flag_active='ffb000',
    flag_clicked='620505', select_box_ruler='ff3b3b', select_box_grid='ffb000', palette_entries_separator='000000')
known = set(re.findall(r'<color id="(\w+)"', xml))
assert known == set(COLORS), known ^ set(COLORS)
xml = re.sub(r'(<color id="(\w+)" value=")#\w+', lambda m: m[1] + '#' + COLORS[m[2]], xml)
# home screen: red text and frames on plain black, in colours of its own
xml = xml.replace('</colors>', '    <color id="home_face" value="#000000"/>\n        <color id="home_text" value="#ff2a2a"/>\n'
                  '        <color id="home_detail" value="#d01c1c"/>\n    </colors>', 1)


def style(name, *swaps):
    global xml
    a = xml.index(f'<style id="{name}"'); b = xml.index('</style>', a)
    part = xml[a:b]
    for old, new in swaps:
        assert old in part, (name, old)
        part = part.replace(old, new)
    xml = xml[:a] + part + xml[b:]


for n in ('recent_file', 'news_item'):
    style(n, ('color="background"', 'color="home_face"'), ('<text color="text"', '<text color="home_text"'))
style('recent_file_pin', ('color="background"', 'color="home_face"'), ('"detail_text"', '"home_detail"'))
for n in ('recent_file_detail', 'news_item_detail'): style(n, ('"detail_text"', '"home_detail"'))
style('workspace_label', ('workspace_text', 'home_text'))
style('workspace_check_box', ('workspace_text', 'home_text'))
style('workspace_splitter', ('"workspace"', '"home_face"'))
style('workspace_view', ('"editor_normal"', '"editor_selected"'))
xml = xml.replace('name="Default Dark"', 'name="ANROX OS"', 1)



def png(path, w, hh, data):
    rows = b''.join(b'\0' + data[y * w * 4:(y + 1) * w * 4] for y in range(hh))
    chunk = lambda k, d: struct.pack('>I', len(d)) + k + d + struct.pack('>I', zlib.crc32(k + d))
    path.write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, hh, 8, 6, 0, 0, 0))
                     + chunk(b'IDAT', zlib.compress(bytes(rows), 9)) + chunk(b'IEND', b''))


shutil.rmtree(OUT, ignore_errors=True)
OUT.mkdir(parents=True)
png(OUT / 'sheet.png', N, N, raw)
ET.fromstring(xml.encode())
(OUT / 'theme.xml').write_text(xml, encoding='utf8', newline='\n')
shutil.copy(SRC / 'dark/sheet.aseprite-data', OUT)
(OUT / 'LICENSE.txt').write_text((SRC / 'LICENSE.txt').read_text(encoding='utf8')
                                 + '\nANROX OS: recoloured and partly redrawn version of the theme above, under the same licence.\n', encoding='utf8')
(OUT / 'package.json').write_text(json.dumps({
    'name': 'anrox-theme', 'displayName': 'ANROX OS Theme', 'description': 'Red phosphor on black, square old-PC controls', 'version': '1.2',
    'author': {'name': 'AnroxComputers'}, 'contributors': [{'name': 'David Capello'}, {'name': 'Ilija Melentijevic'}, {'name': 'Nicolas Desilets'}],
    'publisher': 'anrox', 'license': 'CC-BY-4.0', 'categories': ['Themes'],
    'contributes': {'themes': [{'id': 'anrox', 'path': '.'}]}}, indent=2), encoding='utf8')
with zipfile.ZipFile(OUT.parent / 'anrox-theme.aseprite-extension', 'w', zipfile.ZIP_DEFLATED) as z:
    for f in sorted(OUT.rglob('*')):
        if f.is_file(): z.write(f, f.relative_to(OUT).as_posix())
print('ok', len(PARTS), 'parts')
