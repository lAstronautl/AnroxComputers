#!/usr/bin/env python3
"""Pixel folder icons (SVG). They overlay the Adwaita icon theme only inside the ANROX OS session, through XDG_DATA_DIRS."""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / 'root/usr/share/anrox-desktop/overlay/icons/Adwaita/scalable'
COLORS = {'d': '#620505', 'r': '#9e0000', 'b': '#d21e1e', 'l': '#f05a5a', 'k': '#1a0303', 'w': '#fff1f1'}
FOLDER = '''
................
................
.dddddd.........
drrrrrrd........
drrrrrrrddddddd.
drrrrrrrrrrrrrrd
dlllllllllllllld
dbbbbbbbbbbbbbbd
dbbbbbbbbbbbbbbd
dbbbbbbbbbbbbbbd
dbbbbbbbbbbbbbbd
dbbbbbbbbbbbbbbd
drrrrrrrrrrrrrrd
.dddddddddddddd.
................
................
'''.strip('\n').split('\n')
FILE = '''
................
..dddddddddd....
..dkkkkkkkkld...
..dkkkkkkkklld..
..dkllllkkkddd..
..dkkkkkkkkkkd..
..dklllllllkkd..
..dkkkkkkkkkkd..
..dkllllllklkd..
..dkkkkkkkkkkd..
..dkllllkkkkkd..
..dkkkkkkkkkkd..
..dkkkkkkkkkkd..
..ddddddddddddd.
................
................
'''.strip('\n').split('\n')
# 7x5 marks drawn on the folder front
MARKS = {
    'folder-documents': ['wwwwww.', '.......', 'wwwwwww', '.......', 'wwww...'],
    'folder-download': ['...w...', '...w...', '.wwwww.', '..www..', '...w...'],
    'folder-music': ['..wwwww', '..w...w', '..w...w', 'www.www', 'www.www'],
    'folder-pictures': ['.....ww', '..w..ww', '.www...', 'wwwwww.', 'wwwwwww'],
    'folder-videos': ['.ww....', '.wwww..', '.wwwwww', '.wwww..', '.ww....'],
    'folder-publicshare': ['.....w.', '...ww..', '.ww....', '...ww..', '.....w.'],
    'folder-templates': ['w.w.w.w', '.......', 'w.....w', '.......', 'w.w.w.w'],
    'folder-remote': ['wwwwwww', 'w.....w', 'wwwwwww', '...w...', '.wwwww.'],
    'user-home': ['...w...', '..www..', '.wwwww.', '.ww.ww.', '.ww.ww.'],
    'user-desktop': ['wwwwwww', 'w.....w', 'w.....w', 'wwwwwww', '..www..'],
}


def svg(rows):
    out = []
    for y, row in enumerate(rows):
        x = 0
        while x < len(row):
            end = x
            while end < len(row) and row[end] == row[x]:
                end += 1
            if row[x] != '.':
                out.append(f'<rect x="{x}" y="{y}" width="{end - x}" height="1" fill="{COLORS[row[x]]}"/>')
            x = end
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 16 16" shape-rendering="crispEdges">'
            + ''.join(out) + '</svg>\n')


def save(kind, name, rows):
    folder = OUT / kind
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f'{name}.svg').write_text(svg(rows), newline='\n')


save('places', 'folder', FOLDER)
save('mimetypes', 'inode-directory', FOLDER)
for name, mark in MARKS.items():
    rows = [list(r) for r in FOLDER]
    for y, line in enumerate(mark):
        for x, c in enumerate(line):
            if c != '.':
                rows[7 + y][4 + x] = c
    save('places', name, [''.join(r) for r in rows])

# file types, drives and places: the art is shared with the Windows version
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'windows'))
import icons_art as art

COLORS.update({k: '#%02x%02x%02x' % v for k, v in art.PAL.items()})
ALL = art.all_icons()
ALL['trash'] = """
................
.....llllll.....
.....l....l.....
.llllllllllllll.
.lbbbbbbbbbbbbl.
.llllllllllllll.
..lkkkkkkkkkkl..
..lkbkkbbkkbkl..
..lkbkkbbkkbkl..
..lkbkkbbkkbkl..
..lkbkkbbkkbkl..
..lkbkkbbkkbkl..
..lkbkkbbkkbkl..
..lkkkkkkkkkkl..
..llllllllllll..
................""".strip().split()
ALL['trash-full'] = ['....ww..www.....', '...wwwwwwwwww...', '..wwwbbwwwbbww..'] + ALL['trash'][3:]
ALL['screen'] = ['.' * 16] + ['llllllllllllllll', 'lkkkkkkkkkkkkkkl', 'lkwwkkkkkkkkkkkl', 'lkkwwkkkkkkkkkkl', 'lkwwkkwwwkkkkkkl'] + ['lkkkkkkkkkkkkkkl'] * 4 + \
    ['llllllllllllllll', '......lbbl......', '......lbbl......', '...llllllllll...'] + ['.' * 16] * 2
for n, m in {'link': ['....www.', '.....www', 'wwwwwwww', 'w....www', 'w...www.', 'w.......', 'w.......'],
             'certificate': ['..wwww..', '.wbbbbw.', '.wbwwbw.', '.wbbbbw.', '..wwww..', '..w..w..', '.ww..ww.'],
             'addon': ['..www...', '..www...', 'wwwwwww.', 'wwwwwwww', 'wwwwwwww', 'wwwwwww.', 'www.www.'],
             'chip': ['.w.ww.w.', 'wwwwwwww', '.wbbbbw.', 'wwbbbbww', '.wbbbbw.', 'wwwwwwww', '.w.ww.w.'],
             'person': ['...ww...', '..wwww..', '..wwww..', '...ww...', '.wwwwww.', 'wwwwwwww', 'wwwwwwww'],
             'drawing': ['......ww', '.....www', '....www.', '...www..', '..ww....', '.bb.....', 'bb......']}.items():
    ALL['type-' + n] = art.marked(art.SHEET, m, 4, 5)

TYPE_NAMES = {
    'text': 'text-x-generic x-office-document-template', 'file': 'application-x-generic text-x-preview image-loading', 'unknown': 'image-missing application-octet-stream',
    'document': 'x-office-document', 'sheet': 'x-office-spreadsheet x-office-spreadsheet-template text-csv',
    'slides': 'x-office-presentation x-office-presentation-template', 'drawing': 'x-office-drawing', 'person': 'x-office-addressbook',
    'pdf': 'application-pdf', 'web': 'text-html application-xhtml+xml', 'image': 'image-x-generic', 'audio': 'audio-x-generic', 'video': 'video-x-generic',
    'archive': 'package-x-generic', 'installer': 'application-vnd.debian.binary-package application-x-deb application-x-rpm application-vnd.flatpak x-package-repository',
    'disc': 'application-x-cd-image application-vnd.efi.iso', 'library': 'application-x-sharedlib', 'script': 'text-x-script application-x-shellscript',
    'code': 'text-x-python text-x-python3 text-x-csrc text-x-c++src text-x-chdr text-x-csharp text-rust text-x-qml application-javascript text-javascript text-css application-json application-xml',
    'config': 'application-x-yaml application-toml', 'font': 'font-x-generic', 'torrent': 'application-x-bittorrent', 'model': 'model',
    'database': 'application-sql application-vnd.sqlite3 application-x-sqlite3', 'sprite': 'image-x-aseprite', 'certificate': 'application-certificate',
    'addon': 'application-x-addon', 'chip': 'application-x-firmware', 'link': 'inode-symlink',
}
for art_name, names in TYPE_NAMES.items():
    for name in names.split():
        save('status' if name.startswith('image-') and name[6:] in ('loading', 'missing') else 'mimetypes', name, ALL['file' if art_name == 'file' else 'type-' + art_name])
save('mimetypes', 'application-x-executable', ALL['program'])
for kind, name, art_name in (('places', 'user-trash', 'trash'), ('status', 'user-trash-full', 'trash-full'), ('status', 'folder-open', 'folder-open'),
                             ('places', 'folder-drag-accept', 'folder-open'), ('places', 'network-workgroup', 'drive-net'), ('places', 'network-server', 'drive-net'),
                             ('places', 'user-bookmarks', 'quick-access'), ('devices', 'drive-harddisk', 'drive'), ('devices', 'drive-multidisk', 'drive'),
                             ('devices', 'drive-optical', 'drive-cd'), ('devices', 'media-optical', 'drive-cd'), ('devices', 'drive-removable-media', 'drive-usb'),
                             ('devices', 'media-removable', 'drive-usb'), ('devices', 'media-flash', 'drive-usb'), ('devices', 'computer', 'screen'), ('devices', 'video-display', 'screen')):
    save(kind, name, ALL[art_name])
# the stock theme also has 16 px pictures of its own for lists
import shutil
for kind in ('mimetypes', 'places'):
    shutil.copytree(OUT / kind, OUT.parent / '16x16' / kind, dirs_exist_ok=True)
