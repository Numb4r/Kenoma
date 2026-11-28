"""Obras no mundo (0.30.0): 15 carimbos de mapa, folha de conferencia, 4 icones de kit e o icone do app.
Roda da raiz do repo: tools/art/rodar.sh tools/art/works/build_works.py
Saidas: tools/art/works/out/work_stamps.txt (Dart para colar em map_style.dart) e folha.png,
app/assets/art/ui/icons/work_kit_*.png, app/assets/art/ui/apps/works.png."""
import os, re, math
from PIL import Image

ROOT = os.getcwd()
OUT = f'{ROOT}/tools/art/works/out'
ICO = f'{ROOT}/app/assets/art/ui/icons'
APPS = f'{ROOT}/app/assets/art/ui/apps'
MAP = f'{ROOT}/app/assets/art/map'
for d in (OUT, ICO, APPS): os.makedirs(d, exist_ok=True)

# ---- paleta: le mapPalette de map_style.dart (resolve as constantes _xxx); mais forge_mouth e as cores de icone
src = open(f'{ROOT}/app/lib/ui/sprites/map_style.dart').read()
consts = dict(re.findall(r'(_\w+) = 0x([0-9A-Fa-f]{8})', src))
body = src[src.index('const Map<String, int> mapPalette'):src.index('class GroundRecipe')]
PAL = {}
for k, v in re.findall(r"'(\w+)': (0x[0-9A-Fa-f]{8}|_\w+)", body):
    h = v[2:] if v.startswith('0x') else consts[v]
    PAL[k] = h[2:].lower()
PAL['forge_mouth'] = 'a82e1c'
ICON = {'plank_dark': '6a4628', 'plank': '9a6a3e', 'plank_light': 'b88350'}
ICON['gate'] = PAL['gate']; ICON['gate_dark'] = PAL['gate_dark']


class Cv:
    def __init__(s, w, h):
        s.w, s.h, s.g, s.protect = w, h, [[None] * w for _ in range(h)], False

    def p(s, x, y, k, force=False):
        if 0 <= x < s.w and 0 <= y < s.h and (force or not (s.protect and s.g[y][x] == 'outline')):
            s.g[y][x] = k

    def r(s, x, y, w, h, k, force=False):
        for j in range(h):
            for i in range(w): s.p(x + i, y + j, k, force)

    def outline(s):
        """Contorno interno: todo pixel cheio com vizinho (4) vazio ou fora vira outline; o tamanho nao muda."""
        hit = []
        for y in range(s.h):
            for x in range(s.w):
                if s.g[y][x] and any(not (0 <= x + dx < s.w and 0 <= y + dy < s.h) or s.g[y + dy][x + dx] is None
                                     for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))): hit.append((x, y))
        for x, y in hit: s.g[y][x] = 'outline'
        s.protect = True

    def copy(s):
        c = Cv(s.w, s.h); c.g = [r[:] for r in s.g]; c.protect = s.protect; return c


def flag(c, mx, fy=0):
    """Flamula do Veu: mastro de 3 px (outline) e bandeira 2 x 3."""
    for j in range(3): c.p(mx, fy + j, 'outline', True)
    for j, row in enumerate((('home_veil_light', 'home_veil'), ('home_veil', 'home_veil'), ('home_veil', 'home_veil_dark'))):
        for i, k in enumerate(row): c.p(mx + 1 + i, fy + j, k, True)


def tapume(c, w, h):
    y0 = h - 10
    c.r(0, y0, w, 10, 'home_door')
    return y0


def tapume_details(c, w, h):
    y0 = h - 10
    c.r(0, y0, w, 1, 'outline', True)
    for x in range(3, w - 1, 4): c.r(x, y0 + 1, 1, 8, 'home_door_dark')
    c.r(1, y0 + 3, w - 2, 1, 'lane')


def pile(c, x, h):
    c.r(x + 1, h - 4, 3, 1, 'dirt_light'); c.r(x, h - 3, 5, 1, 'dirt'); c.r(x, h - 2, 5, 1, 'dirt_dark')


def scaffold(c, x, top, h):
    for y in range(top, h - 10):
        c.p(x, y, 'pole', True); c.p(x + 3, y, 'pole', True)
        if (y - top) % 4 == 0: c.p(x + 1, y, 'pole_head', True); c.p(x + 2, y, 'pole_head', True)


# ------------------------------------------------------------------ Horta 24 x 25 (corpo em oy=3)
GW, GH, GO = 24, 25, 3
ARC = {0: (6, 17), 1: (3, 20), 2: (1, 22), 3: (0, 23)}


def garden():
    c = Cv(GW, GH); o = GO
    for ry, (a, b) in ARC.items(): c.r(a, o + ry, b - a + 1, 1, 'window_on_cool')
    c.r(0, o + 4, 24, 12, 'window_on_cool'); c.r(0, o + 16, 24, 4, 'fence'); c.r(0, o + 20, 24, 2, 'dirt_dark')
    c.outline()
    c.r(1, o + 8, 22, 8, 'canopy')
    for y in range(o + 8, o + 16):
        for x in range(1, 23):
            if (x * 7 + y * 3) % 5 == 0: c.p(x, y, 'canopy_dark')
            elif (x * 3 + y * 5) % 7 == 0: c.p(x, y, 'canopy_light')
    for x in (4, 8, 12, 16, 20):
        for ry in range(4):
            if ARC[ry][0] < x < ARC[ry][1]: c.p(x, o + ry, 'roof_slate_light')
        c.r(x, o + 4, 1, 12, 'roof_slate')
    c.r(1, o + 3, 22, 1, 'roof_slate')
    c.r(9, o + 6, 6, 10, 'home_door'); c.r(13, o + 6, 2, 10, 'home_door_dark'); c.r(9, o + 6, 6, 1, 'home_door_dark'); c.p(12, o + 11, 'pole_head')
    c.r(1, o + 17, 22, 2, 'fence'); c.r(1, o + 19, 22, 1, 'fence_dark')
    for x in range(5, 23, 6): c.r(x, o + 17, 1, 2, 'fence_dark')
    for x in (3, 7, 12, 16, 20): c.p(x, o + 20, 'canopy_light')
    for x in (6, 12, 18): c.p(x, o + 4, 'neon_b')
    flag(c, 11, 0)
    return c


def garden_site():
    c = Cv(GW, GH); o = GO
    tapume(c, GW, GH); c.outline()
    tapume_details(c, GW, GH); pile(c, 2, GH)
    top = GH - 10
    for ry, (a, b) in ARC.items():
        rr = range(a, b + 1) if ry == 0 else (a, b) if ry == 1 and False else None
    for x in range(6, 18): c.p(x, o, 'roof_slate')
    for xs in ((3, 4, 5), (18, 19, 20)): [c.p(x, o + 1, 'roof_slate') for x in xs]
    for xs in ((1, 2), (21, 22)): [c.p(x, o + 2, 'roof_slate') for x in xs]
    c.p(0, o + 3, 'roof_slate'); c.p(23, o + 3, 'roof_slate')
    for x in (0, 4, 8, 12, 16, 20, 23):
        a = [ry for ry in ARC if ARC[ry][0] <= x <= ARC[ry][1]][0]
        for y in range(o + a, top): c.p(x, y, 'roof_slate')
    scaffold(c, 20, o, GH)
    flag(c, 11, 0)
    return c


# ------------------------------------------------------------------ Mina 22 x 21 (monte linhas 3-18)
MW, MH = 22, 21


def mound_w(y):
    dy = 18.5 - (y + 0.0) - 0.5
    return 11 * math.sqrt(max(0, 1 - (dy / 16.0) ** 2))


def mound_cells(left_only=False):
    for y in range(3, 19):
        hw = mound_w(y)
        for x in range(22):
            if abs(x + 0.5 - 11) <= hw + 0.01 and (not left_only or x <= 10): yield x, y


def mine():
    c = Cv(MW, MH)
    for x, y in mound_cells(): c.p(x, y, 'dirt')
    c.outline()
    for x, y in mound_cells():
        s = (x + 0.5 - 11) / 11 * 0.6 + (y - 3) / 16 * 0.5
        k = 'dirt_light' if s < -0.25 else 'dirt_dark' if s > 0.45 else 'dirt'
        c.p(x, y, k)
    c.r(5, 7, 12, 1, 'outline'); c.r(5, 8, 1, 10, 'outline'); c.r(16, 8, 1, 10, 'outline')
    c.r(8, 11, 6, 8, 'window_off', True)
    c.r(6, 8, 10, 3, 'home_door', True); c.r(6, 10, 10, 1, 'home_door_dark', True)
    c.r(6, 11, 2, 8, 'home_door', True); c.r(14, 11, 2, 8, 'home_door_dark', True); c.r(8, 11, 6, 1, 'outline', True)
    for x, y in ((3, 16), (17, 15), (14, 5)): c.p(x, y, 'pebble'); c.p(x + 1, y, 'pebble_dark')
    c.r(8, 19, 1, 2, 'pole', True); c.r(13, 19, 1, 2, 'pole', True); c.r(9, 20, 4, 1, 'home_door_dark', True)
    c.r(10, 8, 2, 2, 'neon_b', True)
    flag(c, 10, 0)
    return c


def mine_site():
    c = Cv(MW, MH); B = 19
    for x, y in mound_cells(True):
        if y < B - 10: c.p(x, y, 'dirt')
    tapume(c, MW, B); c.outline()
    for x, y in mound_cells(True):
        if y < B - 10:
            s = (x + 0.5 - 11) / 11 * 0.6 + (y - 3) / 16 * 0.5
            c.p(x, y, 'dirt_light' if s < -0.25 else 'dirt')
    tapume_details(c, MW, B); pile(c, 12, B)
    c.r(6, 6, 10, 3, 'home_door', True); c.r(6, 8, 10, 1, 'home_door_dark', True)
    c.r(8, 19, 1, 2, 'pole', True); c.r(13, 19, 1, 2, 'pole', True); c.r(9, 20, 4, 1, 'home_door_dark', True)
    scaffold(c, 18, 3, B)
    flag(c, 10, 0)
    return c


# ------------------------------------------------------------------ Forja 20 x 30
FW, FH = 20, 30


def forge():
    c = Cv(FW, FH)
    c.r(2, 16, 16, 14, 'wall_bare')
    for y, (a, b) in ((13, (4, 15)), (14, (2, 17)), (15, (1, 18))): c.r(a, y, b - a + 1, 1, 'roof_tar')
    c.r(12, 3, 6, 10, 'wall_bare'); c.r(11, 1, 8, 2, 'roof_tar_dark')
    c.outline()
    c.r(15, 16, 3, 13, 'wall_bare_shade'); c.r(2, 28, 16, 1, 'wall_bare_shade'); c.r(16, 3, 2, 10, 'wall_bare_shade')
    for y in range(18, 29, 3):
        for x in range(3, 15):
            if not (4 <= x <= 11 and y >= 22): c.p(x, y, 'wall_bare_shade')
    for y in range(4, 13, 3):
        for x in range(13, 16): c.p(x, y, 'wall_bare_shade')
    c.r(4, 13, 12, 1, 'roof_tar_light'); c.r(2, 14, 16, 1, 'roof_tar'); c.r(1, 15, 18, 1, 'roof_tar_dark', True)
    c.r(13, 13, 5, 1, 'roof_tar')
    # boca em arco 8 x 7 (x 4-11, linhas 22-28) e o anel de 1 px em volta
    for y in range(21, 29):
        a, b = ((4, 11) if y > 23 else (5, 10) if y == 23 else (6, 9)) if y >= 22 else (5, 10)
    mouth = {22: (6, 9), 23: (5, 10), 24: (4, 11), 25: (4, 11), 26: (4, 11), 27: (4, 11), 28: (4, 11)}
    for y, (a, b) in mouth.items():
        for x in range(a - 1, b + 2):
            if not (a <= x <= b) or y == 21: c.p(x, y, 'neon_a')
    for x in range(6, 10): c.p(x, 21, 'neon_a')
    c.p(5, 22, 'neon_a'); c.p(10, 22, 'neon_a')
    for y, (a, b) in mouth.items(): c.r(a, y, b - a + 1, 1, 'forge_mouth')
    c.r(4, 26, 8, 3, 'forge_mouth'); c.r(5, 26, 4, 3, 'window_on')
    c.p(13, 2, 'neon_a'); c.p(16, 2, 'neon_a')
    c.p(17, 13, 'outline', True)
    flag(c, 6, 10)
    return c


def forge_site():
    c = Cv(FW, FH)
    tapume(c, FW, FH); c.r(12, 10, 6, 10, 'wall_bare')
    c.outline()
    c.r(16, 11, 2, 9, 'wall_bare_shade')
    for y in range(12, 19, 3): c.r(13, y, 3, 1, 'wall_bare_shade')
    tapume_details(c, FW, FH); pile(c, 7, FH)
    scaffold(c, 0, 4, FH)
    flag(c, 1, 1)
    return c


# ------------------------------------------------------------------ Observatorio 26 x 29 (corpo em oy=3)
OW, OH, OO = 26, 29, 3


def dome_cells():
    for y in range(1, 16):
        hw = 12 * math.sqrt(max(0, 1 - ((16 - (y + 0.5)) / 15.0) ** 2))
        for x in range(26):
            if abs(x + 0.5 - 13) <= hw + 0.01: yield x, y


def observatory():
    c = Cv(OW, OH); o = OO
    c.r(3, o + 16, 20, 10, 'wall_sacred')
    for x, y in dome_cells(): c.p(x, o + y, 'roof_metal')
    c.outline()
    c.r(19, o + 17, 3, 8, 'wall_sacred_shade'); c.r(3, o + 16, 20, 1, 'wall_sacred_shade'); c.r(4, o + 24, 15, 1, 'wall_sacred_shade')
    for x, y in dome_cells():
        s = (x + 0.5 - 13) / 12 * 0.6 + (y - 1) / 15 * 0.7
        c.p(x, o + y, 'roof_metal_light' if s < 0.0 else 'roof_metal_dark' if s > 0.75 else 'roof_metal')
    c.r(11, o + 19, 4, 6, 'home_door'); c.r(13, o + 19, 2, 6, 'home_door_dark'); c.p(12, o + 22, 'pole_head')
    c.r(5, o + 19, 3, 3, 'window_off')
    c.r(14, o + 4, 3, 11, 'neon_c'); c.r(15, o + 6, 1, 2, 'pole_head')
    c.p(11, o + 3, 'neon_b')
    flag(c, 12, 0); c.p(12, 3, 'outline', True)
    return c


def observatory_site():
    c = Cv(OW, OH); o = OO
    tapume(c, OW, OH); c.outline()
    tapume_details(c, OW, OH); pile(c, 3, OH)
    pts = set(dome_cells()); edge = set()
    for x, y in pts:
        if any((x + dx, y + dy) not in pts for dx, dy in ((1, 0), (-1, 0), (0, -1))): edge.add((x, y))
    for x, y in edge:
        if y < 15 and not (x >= 22 and y >= 9): c.p(x, o + y, 'roof_metal_dark')
    for x in (6, 10, 14, 19):
        ys = [y for (xx, y) in pts if xx == x]
        for y in range(o + min(ys), OH - 10): c.p(x, y, 'roof_metal_dark')
    for x in (1,):
        for y in range(o + 14, OH - 10): c.p(x, y, 'roof_metal_dark')
    scaffold(c, 22, o, OH)
    flag(c, 12, 0); c.p(12, 3, 'outline', True)
    return c


# ------------------------------------------------------------------ estados e entorno
FIRM = {'garden': garden, 'mine': mine, 'forge': forge, 'observatory': observatory}
SITE = {'garden': garden_site, 'mine': mine_site, 'forge': forge_site, 'observatory': observatory_site}
SWAP = {'neon_a': 'window_off', 'neon_b': 'window_off', 'neon_c': 'window_off', 'window_on': 'wall_bare_shade',
        'window_on_cool': 'roof_slate', 'canopy_light': 'weed', 'forge_mouth': 'wall_bare_shade', 'home_veil_light': 'home_veil_dark', 'home_veil': 'home_veil_dark'}
XBOX = {'garden': (9, 9, 6, 10), 'mine': (8, 11, 6, 8), 'forge': (4, 22, 8, 7), 'observatory': (11, 22, 4, 6)}


def paused(t):
    c = FIRM[t]().copy(); c.protect = False
    for y in range(c.h):
        for x in range(c.w): c.g[y][x] = SWAP.get(c.g[y][x], c.g[y][x])
    x0, y0, w, h = XBOX[t]
    for i in range(h):
        for xx in (x0 + round((w - 1) * i / (h - 1)), x0 + (w - 1) - round((w - 1) * i / (h - 1))): c.p(xx, y0 + i, 'fence_dark', True)
    if t == 'observatory':
        for y in range(7, 18):
            c.p(15, y, 'roof_metal_dark', True); c.p(14, y, 'roof_metal', True)
            c.p(16, y, 'roof_metal_dark' if y >= 16 else 'roof_metal', True)
    for x in (2, c.w // 2 - 1, c.w - 5):
        c.p(x, c.h - 1, 'weed_dark', True); c.p(x + 1, c.h - 1, 'weed', True); c.p(x, c.h - 2, 'weed', True)
    return c


def rows_cv(rows, mapping):
    c = Cv(len(rows[0]), len(rows))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r): c.g[y][x] = mapping.get(ch)
    return c


def edge_outline(c):
    """Contorno so embaixo e a direita (chao)."""
    hit = []
    for y in range(c.h):
        for x in range(c.w):
            if c.g[y][x] is None and ((y > 0 and c.g[y - 1][x] and c.g[y - 1][x] != 'outline') or (x > 0 and c.g[y][x - 1] and c.g[y][x - 1] != 'outline')): hit.append((x, y))
    for x, y in hit: c.g[y][x] = 'outline'


BED = ['DDDDDDDDDDDO', 'DdsddsddydDO', 'DdddddddddDO', 'DDDDDDDDDDDO', 'DdsddsddsdDO', 'DdddddddddDO', 'OOOOOOOOOOOO']
BED[2] = 'DdddddddddDO'; BED[2] = 'D' + 'd' * 9 + 'DO'
bed = rows_cv(BED, {'O': 'outline', 'D': 'dirt_dark', 'd': 'dirt', 's': 'canopy_light', 'y': 'flower_yellow'})
DIRT = ['...lllddd....', '.lldddddddD..', 'lldddpdddddD.', 'ldddddddddddD', '.ddddddddpddD', '.dddddddddDD.', '...dddDDDD...', '.............']
dirt_c = rows_cv([r + '.' for r in DIRT], {'l': 'dirt_light', 'd': 'dirt', 'D': 'dirt_dark', 'p': 'pebble'}); edge_outline(dirt_c)
rub = Cv(8, 6)
for y, (a, b) in enumerate(((3, 4), (2, 5), (1, 6), (0, 7), (0, 7), (0, 7))): rub.r(a, y, b - a + 1, 1, 'pebble')
rub.outline()
for y in range(1, 5):
    for x in range(1, 7):
        if rub.g[y][x] == 'pebble' and (x + y >= 7 or x >= 5): rub.p(x, y, 'pebble_dark')
rub.p(3, 2, 'roof_slate_light')

STAMPS = {}
for t in FIRM:
    STAMPS[f'work_{t}'] = FIRM[t](); STAMPS[f'work_{t}_site'] = SITE[t](); STAMPS[f'work_{t}_paused'] = paused(t)
STAMPS['work_bed'] = bed; STAMPS['work_dirt'] = dirt_c; STAMPS['work_rubble'] = rub
ORDER = [f'work_{t}{s}' for t in FIRM for s in ('', '_site', '_paused')] + ['work_bed', 'work_dirt', 'work_rubble']

# ------------------------------------------------------------------ work_stamps.txt (Dart)
POOL = 'OabcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNPQRSTUVWXYZ0123456789'
LET = {'outline': 'O'}
leg_txt, st_txt = [], []
for n in ORDER:
    c = STAMPS[n]
    for row in c.g:
        for k in row:
            if k and k not in LET: LET[k] = POOL[len(LET)]
    st_txt.append(f'  // {n} ({c.w} x {c.h})\n  \'{n}\': [\n' + ''.join(f"    '{''.join(LET[k] if k else '.' for k in row)}',\n" for row in c.g) + '  ],\n')
    used = sorted({k for row in c.g for k in row if k}, key=lambda k: LET[k])
    leg_txt.append(f"  '{n}': {{" + ', '.join(f"'{LET[k]}': '{k}'" for k in used) + '},\n')
open(f'{OUT}/work_stamps.txt', 'w').write('// ---- cole dentro de mapStamps ----\n' + '\n'.join(st_txt) + '\n// ---- cole dentro de mapStampLegend ----\n' + ''.join(leg_txt))

# ------------------------------------------------------------------ folha
EMIS = {'neon_a', 'neon_b', 'neon_c', 'window_on', 'forge_mouth', 'home_veil_light', 'home_veil'}


def rgb(k): return tuple(int(PAL[k][i:i + 2], 16) for i in (0, 2, 4))


def render_to(im, c, ox, oy, night, scale=4):
    px = im.load()
    for y in range(c.h):
        for x in range(c.w):
            k = c.g[y][x]
            if not k: continue
            if k.startswith('neon_') and not night: k = 'neon_off'
            col = rgb(k)
            if night and k not in EMIS and not k.startswith('neon_'): col = (int(col[0] * .5), int(col[1] * .5), int(col[2] * .75))
            for j in range(scale):
                for i in range(scale): px[(ox + x) * scale + i, (oy + y) * scale + j] = col


def conj():
    c = Cv(16, 16)
    c.r(5, 1, 6, 5, 'wall_res_shade' if 'wall_res_shade' in PAL else 'pole'); c.r(4, 6, 8, 9, 'pole'); c.r(6, 3, 4, 3, 'flower_white')
    c.outline(); return c


def load_png(path):
    im = Image.open(path).convert('RGBA'); c = Cv(*im.size)
    inv = {v: k for k, v in PAL.items()}
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = im.getpixel((x, y))
            if a: c.g[y][x] = inv.get('%02x%02x%02x' % (r, g, b), 'pole')
    return c, im


refs = [(load_png(f'{MAP}/veil_door.png')[1], 16, 24), (load_png(f'{MAP}/bus_stop.png')[1], None, None)]
BG = [('calcada', ('sidewalk', 'sidewalk_dark', 'sidewalk_light')), ('asfalto', ('asphalt', 'asphalt_dark', 'asphalt_light')), ('grama', ('grass', 'grass_dark', 'grass_light'))]
GAP = 4
total_w = sum(STAMPS[n].w + GAP for n in ORDER) + 16 + 24 + 30 + 3 * GAP + 4
PH = 44
S = 4
sheet = Image.new('RGB', (total_w * S, PH * S * 6), (20, 16, 36))
for pi, (night, (bn, tones)) in enumerate([(n, b) for n in (False, True) for b in BG]):
    oy0 = pi * PH
    bg = Image.new('RGB', (total_w * S, PH * S))
    bp = bg.load()
    for y in range(PH * S):
        for x in range(total_w * S):
            k = tones[0]
            ax, ay = x // S, y // S
            h = (ax * 73 + ay * 151 + (ax ^ ay) * 7) % 23
            if h == 0: k = tones[1]
            elif h == 1: k = tones[2]
            col = rgb(k)
            if night: col = (int(col[0] * .45), int(col[1] * .45), int(col[2] * .7))
            bp[x, y] = col
    sheet.paste(bg, (0, oy0 * S))
    x = 2
    base = oy0 + PH - 4
    for n in ORDER:
        c = STAMPS[n]
        render_to(sheet, c, x, base - c.h, night); x += c.w + GAP
    for im in (load_png(f'{MAP}/veil_door.png')[0], load_png(f'{MAP}/bus_stop.png')[0], conj()):
        render_to(sheet, im, x, base - im.h, night); x += im.w + GAP
sheet.save(f'{OUT}/folha.png')

# ------------------------------------------------------------------ icones 16 x 16
IC = lambda k: ICON.get(k) or PAL[k]


def save_icon(c, path):
    im = Image.new('RGBA', (c.w, c.h), (0, 0, 0, 0))
    for y in range(c.h):
        for x in range(c.w):
            if c.g[y][x]: im.putpixel((x, y), tuple(int(IC(c.g[y][x])[i:i + 2], 16) for i in (0, 2, 4)) + (255,))
    im.save(path)


def kit(art, legend):
    c = Cv(16, 16)
    for y, r in enumerate(art):
        for x, ch in enumerate(r):
            if ch != '.': c.g[y + 1][x] = legend[ch]
    c.r(3, 8, 10, 6, 'plank'); c.r(3, 8, 10, 1, 'plank_light'); c.r(3, 13, 10, 1, 'plank_dark'); c.r(12, 8, 1, 6, 'plank_dark')
    c.r(7, 8, 1, 6, 'home_veil')
    # contorno externo (cada pixel vazio ao lado de um cheio)
    hit = [(x, y) for y in range(16) for x in range(16) if c.g[y][x] is None and any(0 <= x + dx < 16 and 0 <= y + dy < 16 and c.g[y + dy][x + dx] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
    for x, y in hit: c.g[y][x] = 'outline'
    return c


GARD = ['................', '....ll....ll....', '....lmm..mml....', '.....mmmmmm.....', '.......dd.......', '.......dd.......']
GARD = [r[:16] for r in GARD]
MINE = ['................', '......h.........', '.......h.....p..', '......hhh...p...', '.....h.p.hp.....', '....p.....h.....']
FORGE = ['.........x......', '..ggggggggggd...', '.ggggggggggdd...', '....ggggdd......', '....ggggdd......', '...ggggggddd....']
OBS = ['................', '...w............', '......mmmm......', '.....lmmmmb.....', '....lmmmmmbm....', '....mmmmmmbd....']
OBS = [r.ljust(16, '.') for r in OBS]
LGD = {'l': 'canopy_light', 'm': 'canopy', 'd': 'canopy_dark'}
save_icon(kit(GARD, LGD), f'{ICO}/work_kit_garden.png')
save_icon(kit(MINE, {'h': 'pole_head', 'p': 'plank'}), f'{ICO}/work_kit_mine.png')
save_icon(kit(FORGE, {'g': 'gate', 'd': 'gate_dark', 'x': 'forge_mouth'}), f'{ICO}/work_kit_forge.png')
save_icon(kit(OBS, {'w': 'window_on', 'm': 'roof_metal', 'l': 'roof_metal_light', 'd': 'roof_metal_dark', 'b': 'sign_blue'}), f'{ICO}/work_kit_observatory.png')

# icone do app: matriz 12 x 12 da spec, centrada em 16 x 16, contorno externo
APPM = ['............', '....vvvv....', '..vvllllvv..', '.vllllllllv.', '.vllllllllv.', 'tttttttttttt',
        '.t..t..t..t.', '.tttttttttt.', '.t..t..t..t.', '.tttttttttt.', '.t..t..t..t.', 'cccccccccccc']
ap = Cv(16, 16)
for y, r in enumerate(APPM):
    for x, ch in enumerate(r):
        k = {'v': 'roof_metal', 'l': 'roof_metal_light', 't': 'pole_head', 'c': 'cyan'}.get(ch)
        if k: ap.g[y + 2][x + 2] = k
ap.g[2][7] = ap.g[2][8] = 'home_veil'
hit = [(x, y) for y in range(16) for x in range(16) if ap.g[y][x] is None and any(0 <= x + dx < 16 and 0 <= y + dy < 16 and ap.g[y + dy][x + dx] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
for x, y in hit: ap.g[y][x] = 'outline'
ICON['cyan'] = '5fd3c6'
save_icon(ap, f'{APPS}/works.png')

# ------------------------------------------------------------------ conferencia
bad = {'000000', '5fd3c6', 'ff7a45'}
errs = []
for n in ORDER:
    ks = {k for row in STAMPS[n].g for k in row if k}
    if not ks <= set(PAL): errs.append(f'{n}: chave fora de mapPalette {ks - set(PAL)}')
    if any(PAL[k] in bad for k in ks): errs.append(f'{n}: cor proibida')
    if {k for k in ks if k.startswith('home_veil')} and not n.startswith(('work_garden', 'work_mine', 'work_forge', 'work_observatory')): errs.append(f'{n}: violeta fora das obras')
    if n.endswith('_paused') and any(k.startswith('neon_') for k in ks): errs.append(f'{n}: neon na pausada')
    if n.endswith('_site') and any(k.startswith('neon_') for k in ks): errs.append(f'{n}: neon no canteiro')
    viol = {k for k in ks if PAL[k][2:4] and k.startswith('home_veil')}
    print(f'{n}: {STAMPS[n].w} x {STAMPS[n].h}')
print('ERROS:', errs or 'nenhum')
