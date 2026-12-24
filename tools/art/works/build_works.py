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
bed_old = rows_cv(BED, {'O': 'outline', 'D': 'dirt_dark', 'd': 'dirt', 's': 'canopy_light', 'y': 'flower_yellow'})
DIRT = ['...lllddd....', '.lldddddddD..', 'lldddpdddddD.', 'ldddddddddddD', '.ddddddddpddD', '.dddddddddDD.', '...dddDDDD...', '.............']
dirt_c = rows_cv([r + '.' for r in DIRT], {'l': 'dirt_light', 'd': 'dirt', 'D': 'dirt_dark', 'p': 'pebble'}); edge_outline(dirt_c)
rub = Cv(8, 6)
for y, (a, b) in enumerate(((3, 4), (2, 5), (1, 6), (0, 7), (0, 7), (0, 7))): rub.r(a, y, b - a + 1, 1, 'pebble')
rub.outline()
for y in range(1, 5):
    for x in range(1, 7):
        if rub.g[y][x] == 'pebble' and (x + y >= 7 or x >= 5): rub.p(x, y, 'pebble_dark')
rub.p(3, 2, 'roof_slate_light')

# ------------------------------------------------------------------ 0.30.1: obras em escala de mundo (3 px/m)
def paste(dst, src, ox=0, oy=0):
    for y in range(src.h):
        for x in range(src.w):
            if src.g[y][x]: dst.p(ox + x, oy + y, src.g[y][x], True)


def compose(w, h, layers):
    out = Cv(w, h)
    for L in layers: paste(out, L)
    return out


def hsh(x, y): return ((x * 73856093) ^ (y * 19349663)) % 7


def blob(c, x0, y0, x1, y1, key, cr=5, jit=True):
    """Mancha de borda irregular: retangulo de cantos redondos com o contorno roido por hash."""
    for y in range(y0, y1):
        for x in range(x0, x1):
            dx = max(x0 + cr - x, x - (x1 - 1 - cr), 0); dy = max(y0 + cr - y, y - (y1 - 1 - cr), 0)
            if dx * dx + dy * dy > cr * cr: continue
            edge = x in (x0, x1 - 1) or y in (y0, y1 - 1) or dx * dx + dy * dy > (cr - 1.5) ** 2
            if jit and edge and hsh(x, y) in (0, 1): continue
            c.p(x, y, key, True)


def bed(c, x, y, i, site, flower=False, stakes=False):
    c.r(x, y, 9, 5, 'dirt_dark'); c.r(x + 1, y + 1, 7, 3, 'dirt')
    if site: return
    if stakes:
        for dx in (2, 4, 6): c.r(x + dx, y + 2, 1, 2, 'canopy_dark')
        return
    for j, dx in enumerate((2, 4, 6)):
        a, b = ('canopy_light', 'canopy') if j % 2 == 0 else ('canopy', 'canopy_light')
        c.p(x + dx, y + 1, a); c.p(x + dx, y + 2, b)
    if flower: c.p(x + 3, y + 3, 'flower_yellow'); c.p(x + 5, y + 1, 'flower_yellow')


def gabarito(c, x0, y0, x1, y1):
    cells = [(x, y0) for x in range(x0, x1 + 1)] + [(x1, y) for y in range(y0 + 1, y1 + 1)] + \
            [(x, y1) for x in range(x1 - 1, x0 - 1, -1)] + [(x0, y) for y in range(y1 - 1, y0, -1)]
    for i, (x, y) in enumerate(cells):
        if i % 6 == 0: c.p(x, y, 'home_door', True); c.p(x, y - 1, 'home_door', True)
        elif i % 2 == 1: c.p(x, y, 'lane')


def tapume6(c, x0, w, y0, h=6):
    c.r(x0, y0, w, h, 'home_door')


def tapume6_details(c, x0, w, y0, h=6):
    for x in range(x0 + 3, x0 + w - 1, 4): c.r(x, y0 + 1, 1, h - 2, 'home_door_dark')
    c.r(x0 + 1, y0 + 2, w - 2, 1, 'lane')


def pile6(c, x, y):
    c.r(x + 1, y, 4, 1, 'dirt_light'); c.r(x, y + 1, 6, 1, 'dirt'); c.r(x, y + 2, 6, 1, 'dirt_dark')


def scaf(c, x, top, bot):
    for y in range(top, bot + 1):
        c.p(x, y, 'pole', True); c.p(x + 3, y, 'pole', True)
        if (y - top) % 4 == 0: c.p(x + 1, y, 'pole_head', True); c.p(x + 2, y, 'pole_head', True)


def L4():
    return {}


def new(w, h): return {k: Cv(w, h) for k in 'GMSX'}   # chao, meio (nao projeta sombra), de pe (sombra), enfeite de pe sem sombra


# ---------------- Horta 36 x 36
def garden(site=False):
    d = new(36, 36); G, M, S, X = d['G'], d['M'], d['S'], d['X']
    if site: blob(G, 0, 9, 36, 36, 'dirt', cr=4)
    else: G.r(0, 9, 36, 27, 'dirt_light')
    beds = [(15, 12), (25, 12)] + [(x, y) for y in (20, 27) for x in (2, 13, 24)]
    for i, (x, y) in enumerate(beds): bed(G, x, y, i, site, flower=(i == 3), stakes=(i == 6))
    if site: gabarito(G, 1, 10, 34, 34)
    else:
        M.r(0, 9, 36, 1, 'fence'); M.r(0, 10, 1, 23, 'fence'); M.r(35, 10, 1, 23, 'fence')
        M.r(0, 33, 36, 1, 'fence'); M.r(0, 34, 36, 1, 'fence_dark'); M.r(0, 35, 36, 1, 'outline')
        for x in range(0, 36, 6): M.p(x, 9, 'fence_dark'); M.p(x, 33, 'fence_dark')
        for y in range(9, 33, 6): M.p(0, y, 'fence_dark'); M.p(35, y, 'fence_dark')
        M.r(15, 33, 5, 3, None, True)
    # galpao (x 1-12)
    if not site:
        for a, b, x0, x1 in ((3, 4, 3, 10), (5, 7, 2, 11), (8, 10, 1, 12)): S.r(x0, a, x1 - x0 + 1, b - a + 1, 'roof_fibro')
    S.r(1, 11, 12, 7, 'home_door')
    if site: S.r(1, 11, 12, 7, 'home_door')
    tp = None
    if site:
        tapume6(S, 7, 22, 30)
    S.outline()
    if not site:
        for y in range(3, 11):
            for x in range(1, 13):
                S.p(x, y, 'roof_fibro_dark' if y in (4, 7, 10) else ('roof_fibro_light' if x % 2 == 0 else 'roof_fibro'))
    for x in range(3, 12, 3): S.r(x, 12, 1, 5, 'home_door_dark')
    if not site:
        S.r(5, 12, 3, 5, 'window_off'); S.p(9, 13, 'pole_head')
        S.p(5, 11, 'neon_b'); S.p(6, 11, 'neon_b')
        S.r(14, 15, 3, 1, 'roof_slate_light', True); S.r(14, 16, 3, 1, 'roof_slate', True); S.p(14, 16, 'outline', True); S.p(16, 16, 'outline', True)
        S.r(14, 17, 3, 1, 'outline', True)
        flag(X, 6, 0)
    else:
        tapume6_details(S, 7, 22, 30)
        scaf(S, 30, 3, 29); flag(X, 31, 0); pile6(X, 1, 29)
    return d


# ---------------- Mina 30 x 30 (0.30.2: cerca de madeira, barranco, pórtico, trilho)
BAR = {3: (10, 19), 4: (7, 22), 5: (5, 24), 6: (4, 25)}
BAR.update({y: (3, 26) for y in range(7, 18)})


def fence3(M, x0, x1):
    """Cerca de madeira de 3 linhas: tabua, junta escura, contorno."""
    M.r(x0, 27 - 22, x1 - x0 + 1, 1, 'home_door') if False else None


def mine(site=False):
    d = new(30, 30); G, M, S, X = d['G'], d['M'], d['S'], d['X']
    G.r(0, 6, 30, 24, 'dirt_light')
    for y in range(6, 30):
        for x in range(30):
            if ((x * 2654435761) ^ (y * 40503)) % 100 < 8: G.p(x, y, 'dirt')
    # cerca
    if site:
        cells = [(x, 7) for x in range(30)] + [(29, y) for y in range(8, 27)] + [(x, 26) for x in range(28, -1, -1)] + [(0, y) for y in range(25, 7, -1)]
        for i, (x, y) in enumerate(cells):
            if i % 5 == 0: G.p(x, y, 'home_door_dark', True); G.p(x, y - 1, 'home_door_dark', True)
            elif i % 2 == 1: G.p(x, y, 'lane', True)
    else:
        for y in range(7, 27):
            for x in (0, 29): M.p(x, y, 'home_door_dark' if (y - 7) % 5 == 0 else 'home_door')
        for (a, b), r0 in (((0, 2), 5), ((27, 29), 5), ((0, 10), 27), ((19, 29), 27)):
            M.r(a, r0, b - a + 1, 1, 'home_door'); M.r(a, r0 + 1, b - a + 1, 1, 'home_door_dark'); M.r(a, r0 + 2, b - a + 1, 1, 'outline')
        for x in (0, 5, 10, 19, 24, 29): M.r(x, 25, 1, 2, 'home_door_dark')
    # barranco
    rows = BAR if not site else {y: ((a, b) if y > 10 else (a + hsh(a, y) % 3 + 2, b - hsh(b, y) % 3 - 2)) for y, (a, b) in BAR.items() if y >= 10}
    for y, (a, b) in rows.items(): S.r(a, y, b - a + 1, 1, 'dirt')
    if site:
        S.r(8, 9, 2, 9, 'home_door'); S.r(20, 9, 2, 9, 'home_door_dark')
    else:
        S.r(7, 6, 16, 1, 'home_door')
    S.outline()
    for y, (a, b) in rows.items():
        for x in range(a, b + 1):
            top2 = (x not in range(rows.get(y - 2, (99, -1))[0], rows.get(y - 2, (99, -1))[1] + 1))
            S.p(x, y, 'dirt_dark' if (x > b - 4 or y == 17) else 'dirt_light' if (x < a + 2 or top2) else 'dirt')
    if not site:
        S.r(7, 6, 16, 1, 'home_door', True); S.r(7, 7, 16, 1, 'home_door_dark', True)
        S.r(10, 8, 10, 10, 'window_off', True)
        S.r(8, 8, 2, 10, 'home_door', True); S.r(20, 8, 2, 10, 'home_door_dark', True)
        for x, y in ((10, 8), (11, 8), (10, 9), (19, 8), (18, 8), (19, 9)): S.p(x, y, 'home_door', True)
        S.r(12, 10, 6, 1, 'home_door_dark', True); S.r(12, 11, 1, 4, 'home_door_dark', True); S.r(17, 11, 1, 4, 'home_door_dark', True)
        for x, y in ((5, 9), (5, 14), (24, 10), (24, 15), (13, 4)): S.p(x, y, 'pebble'); S.p(x + 1, y, 'pebble_dark')
        S.r(14, 8, 2, 2, 'neon_b', True)
    else:
        S.r(10, 13, 10, 5, 'window_off', True)
        S.r(8, 9, 2, 9, 'home_door', True); S.r(20, 9, 2, 9, 'home_door_dark', True)
        scaf(S, 22, 3, 17)
    # trilho, dormentes, monte, carrinho (nao projetam sombra)
    if not site:
        for y in range(14, 30): X.p(12, y, 'pole', True); X.p(17, y, 'pole', True)
        for y in (15, 18, 21, 24, 27): X.r(11, y, 8, 1, 'home_door_dark', True); X.p(12, y, 'pole', True); X.p(17, y, 'pole', True)
    else:
        for y in (15, 18, 21, 24, 27): X.r(11, y, 8, 1, 'home_door_dark', True)
    hh = 3 if site else 6
    mo = Cv(9, hh)
    for y in range(hh):
        w = 4.5 * math.sqrt(max(0, 1 - ((hh - (y + 0.5)) / hh) ** 2))
        for x in range(9):
            if abs(x + 0.5 - 4.5) <= w + 0.01: mo.p(x, y, 'dirt')
    mo.outline()
    for y in range(hh):
        for x in range(9):
            if mo.g[y][x] == 'dirt': mo.p(x, y, 'dirt_light' if (x + y) <= (3 if not site else 2) else 'dirt_dark' if (x - y >= 5 or y == hh - 2) else 'dirt')
    if not site: mo.p(3, 3, 'pebble'); mo.p(6, 4, 'pebble')
    paste(X, mo, 1, 25 - hh)
    X.r(2, 25, 7, 1, 'dirt_dark', True)
    if not site:
        cart = Cv(8, 6)
        cart.r(2, 0, 4, 1, 'pebble'); cart.r(1, 1, 6, 1, 'pebble'); cart.r(0, 2, 8, 3, 'gate'); cart.outline()
        cart.p(6, 1, 'pebble_dark'); cart.r(1, 3, 6, 1, 'gate'); cart.r(6, 3, 1, 1, 'gate_dark')
        cart.p(1, 5, 'outline', True); cart.p(6, 5, 'outline', True); cart.p(3, 3, 'neon_b', True)
        paste(X, cart, 11, 20); X.r(13, 26, 4, 1, 'dirt_dark', True)
        flag(X, 14, 0)
    else:
        tp = Cv(18, 6); tp.r(0, 0, 18, 6, 'home_door'); tp.outline(); tapume6_details(tp, 0, 18, 0)
        paste(X, tp, 0, 24); pile6(X, 21, 22); flag(X, 23, 0)
    return d


# ---------------- Forja 30 x 46
def forge(site=False):
    d = new(30, 46); G, M, S, X = d['G'], d['M'], d['S'], d['X']
    blob(G, 0, 22, 30, 46, 'dirt', cr=4)
    if site: gabarito(G, 1, 23, 28, 44)
    if not site:
        S.r(2, 23, 26, 1, 'roof_tar'); S.r(1, 24, 28, 5, 'roof_tar'); S.r(1, 29, 28, 1, 'roof_tar_light'); S.r(1, 30, 28, 7, 'roof_tar_dark')
        S.r(1, 37, 28, 9, 'wall_bare'); S.r(20, 6, 6, 25, 'wall_bare'); S.r(19, 4, 8, 2, 'roof_tar_dark')
    else:
        S.r(1, 37, 28, 9, 'wall_bare'); S.r(20, 18, 6, 19, 'wall_bare'); tapume6(S, 6, 18, 40)
    S.outline()
    top = 6 if not site else 18
    if not site:
        for y in range(23, 31): S.p(19, y, 'outline', True); S.p(26, y, 'outline', True)
        S.r(20, 30, 6, 1, 'outline', True)
    for y in range(top + (1 if site else 3) if False else (9 if not site else 21), 30 if not site else 37, 4):
        S.r(20, y, 6, 1, 'wall_bare_shade')
    S.r(24, top, 2, (30 - top) if not site else 19, 'wall_bare_shade')
    if not site: S.r(21, 4, 4, 1, 'window_off', True); S.p(20, 5, 'neon_a'); S.p(25, 5, 'neon_a')
    for y in (39, 42):
        S.r(2, y, 24, 1, 'wall_bare_shade')
        for x in range(2 + (3 if y == 42 else 0), 26, 6): S.p(x, y + 1, 'wall_bare_shade')
    S.r(26, 37, 3, 8, 'wall_bare_shade')
    if not site:
        arch = {38: (6, 11), 39: (5, 12)}
        for y in range(40, 45): arch[y] = (4, 13)
        for y in (37,):
            for x in range(6, 12): S.p(x, y, 'neon_a')
        S.p(5, 38, 'neon_a'); S.p(12, 38, 'neon_a'); S.p(4, 39, 'neon_a'); S.p(13, 39, 'neon_a')
        for y in range(40, 45): S.p(3, y, 'neon_a'); S.p(14, y, 'neon_a')
        for y, (a, b) in arch.items(): S.r(a, y, b - a + 1, 1, 'forge_mouth', True)
        S.r(7, 42, 4, 3, 'window_on', True)
        S.r(18, 40, 3, 3, 'window_off')
        S.r(23, 42, 3, 1, 'roof_tar', True); S.r(22, 43, 5, 2, 'roof_tar_dark', True)
        flag(X, 3, 20)
    else:
        tapume6_details(S, 6, 18, 40); scaf(S, 1, 4, 36); flag(X, 2, 1); pile6(X, 22, 40)
    return d


# ---------------- Observatorio 24 x 48
def obs(site=False):
    d = new(24, 48); G, M, S, X = d['G'], d['M'], d['S'], d['X']
    for y in range(38, 48):
        hw = 12 * math.sqrt(max(0, 1 - ((y + 0.5 - 43) / 5.0) ** 2))
        for x in range(24):
            if abs(x + 0.5 - 12) <= hw:
                inner = abs(x + 0.5 - 12) <= hw - 2 and 39 <= y <= 45
                low = (y >= 44 or x >= 21)
                G.p(x, y, 'cement_dark' if low and not inner else 'cement_light' if inner and not low else 'cement')
    if site: gabarito(G, 1, 38, 22, 46)
    t0 = 14 if not site else 28
    for y in range(t0, 45):
        a, b = (3, 20) if y <= 42 else (4, 19) if y == 43 else (5, 18)
        S.r(a, y, b - a + 1, 1, 'wall_sacred')
    def dome(y):
        return 10 * math.sqrt(max(0, 1 - ((13 - (y + 0.5)) / 10.0) ** 2))
    dcells = [(x, y) for y in range(3, 13) for x in range(24) if abs(x + 0.5 - 12) <= dome(y) + 0.01]
    if not site:
        S.r(1, 13, 22, 2, 'roof_metal_dark')
        for x, y in dcells: S.p(x, y, 'roof_metal')
    else:
        tapume6(S, 5, 14, 42)
    S.outline()
    if not site:
        for x, y in dcells:
            s = (x + 0.5 - 12) / 10 * 0.6 + (y - 3) / 10 * 0.7
            S.p(x, y, 'roof_metal_light' if s < 0.0 else 'roof_metal_dark' if s > 0.7 else 'roof_metal')
        S.r(13, 5, 3, 8, 'neon_c'); S.r(14, 7, 1, 2, 'pole_head')
    S.r(15, t0 + 1, 5, 43 - t0, 'wall_sacred_shade'); S.r(4, t0 + 1, 2, 43 - t0, 'parapet')
    for y in range(20, 40, 6): S.r(5, y, 15, 1, 'wall_sacred_shade')
    if not site:
        S.r(10, 37, 4, 7, 'home_door'); S.r(12, 37, 2, 7, 'home_door_dark')
        S.r(11, 22, 1, 3, 'window_off'); S.r(11, 29, 1, 3, 'window_off'); S.p(11, 24, 'neon_b'); S.p(11, 31, 'neon_b')
        flag(X, 11, 0)
    else:
        for x, y in dcells:
            if (x + 0.5 - 12) ** 2 / 100 + ((13 - (y + 0.5)) / 10.0) ** 2 > 0.7 or x in (7, 12, 17): S.p(x, y, 'pole', True)
        tapume6_details(S, 5, 14, 42); scaf(S, 20, 3, 44); flag(X, 20, 0); pile6(X, 0, 43)
    return d


BUILD = {'garden': garden, 'mine': mine, 'forge': forge, 'observatory': obs}
SIZE = {'garden': (36, 36), 'mine': (30, 30), 'forge': (30, 46), 'observatory': (24, 48)}
SWAP = {'neon_a': 'window_off', 'neon_b': 'window_off', 'neon_c': 'window_off', 'window_on': 'wall_bare_shade', 'forge_mouth': 'wall_bare_shade',
        'canopy_light': 'weed', 'home_veil_light': 'home_veil_dark', 'home_veil': 'home_veil_dark'}
XBOX = {'garden': (5, 12, 3, 5), 'mine': (10, 8, 10, 10), 'forge': (4, 38, 10, 7), 'observatory': (10, 37, 4, 7)}
TUFT = {'garden': [(16, 18), (11, 26), (22, 18), (33, 18), (1, 33), (30, 26), (14, 32), (21, 33), (34, 11)],
        'mine': [(22, 20), (25, 24), (21, 26), (8, 26), (3, 26), (27, 19)],
        'forge': [(2, 44), (6, 44), (16, 44), (19, 44), (22, 44), (25, 44)],
        'observatory': [(3, 41), (20, 42), (6, 46), (17, 46), (2, 44), (14, 40)]}


def full(d): return compose(len(d['G'].g[0]), len(d['G'].g), [d['G'], d['M'], d['S'], d['X']])


def paused(t):
    d = BUILD[t](); W, H = SIZE[t]
    for L in d.values():
        for y in range(H):
            for x in range(W): L.g[y][x] = SWAP.get(L.g[y][x], L.g[y][x])
    if t == 'mine': d['M'].r(22, 27, 3, 3, None, True)
    c = full(d); c.protect = False
    x0, y0, w, h = XBOX[t]
    for i in range(h):
        for xx in (x0 + round((w - 1) * i / (h - 1)), x0 + (w - 1) - round((w - 1) * i / (h - 1))): c.p(xx, y0 + i, 'fence_dark', True)
    n = 0
    for (x, y) in TUFT[t] + [(xx, yy) for yy in range(H - 2, 6, -2) for xx in range(2, W - 2, 5)]:
        cells = [(x, y), (x + 1, y), (x, y - 1)]
        if n < 6 and all(0 <= a < W and 0 <= b < H and (d['G'].g[b][a] or d['S'].g[b][a]) and not (d['M'].g[b][a] or (d['X'].g[b][a] and d['X'].g[b][a] != 'dirt_dark')) and (not d['S'].g[b][a] or (t == 'forge' and b >= 43 and d['S'].g[b][a] != 'outline')) for a, b in cells):
            c.p(x, y, 'weed_dark', True); c.p(x + 1, y, 'weed', True); c.p(x, y - 1, 'weed', True); n += 1
    assert n == 6, (t, n)
    return c


def shadow(d):
    c = Cv(len(d['S'].g[0]), len(d['S'].g))
    for y, row in enumerate(d['S'].g):
        for x, k in enumerate(row):
            if k: c.g[y][x] = 'outline'
    return c


# ---------------- entorno novo
sprout = Cv(5, 4)
for (x, y) in ((2, 0), (1, 1), (2, 1), (1, 2), (3, 2)): sprout.p(x, y, 'canopy_light')
sprout.r(1, 3, 3, 1, 'dirt_dark')

sap = Cv(7, 10)
for y, (a, b) in enumerate(((2, 4), (1, 5), (0, 6), (0, 6), (0, 6), (1, 5))): sap.r(a, y, b - a + 1, 1, 'canopy')
sap.outline()
for y in range(1, 5):
    for x in range(1, 6):
        if sap.g[y][x] == 'canopy' and (x + y) <= 4: sap.p(x, y, 'canopy_light')
for y in range(6, 10): sap.p(3, y, 'home_door_dark', True); sap.p(5, y, 'home_door', True)

trk = Cv(16, 5)
for x in range(16):
    if x % 4 != 3: trk.p(x, 1, 'dirt_dark'); trk.p(x, 3, 'dirt_dark'); trk.p(x, 2, 'dirt_light')

trkb = Cv(9, 12)
for y in range(12):
    if y % 4 != 3:
        x = round(y * 6 / 11); trkb.p(x, y, 'dirt_dark'); trkb.p(x + 1, y, 'dirt_light'); trkb.p(x + 2, y, 'dirt_dark')

soot = Cv(13, 8)
for y in range(8):
    for x in range(13):
        e = ((x - 6) / 6.3) ** 2 + ((y - 3.5) / 4.2) ** 2
        if e <= 1.0 and ((x + y) % 2 == 0 or (4 <= x <= 8 and 2 <= y <= 4)): soot.p(x, y, 'oil')

sw = Cv(9, 6)
sw.r(0, 5, 9, 1, 'oil')
for x, h in enumerate((2, 5, 3, 6, 4, 2, 5, 3, 4)):
    for y in range(6 - h, 5):
        if y == 6 - h and x % 2 == 1: continue
        sw.p(x, y, 'oil')

D = {}
for t in BUILD:
    for site, suf in ((False, ''), (True, '_site')):
        d = BUILD[t](site); D[f'{t}{suf}'] = d
STAMPS = {}
for t in BUILD:
    STAMPS[f'work_{t}'] = full(D[t]); STAMPS[f'work_{t}_site'] = full(D[f'{t}_site']); STAMPS[f'work_{t}_paused'] = paused(t)
    STAMPS[f'work_{t}_shadow'] = shadow(D[t]); STAMPS[f'work_{t}_site_shadow'] = shadow(D[f'{t}_site'])
STAMPS.update({'work_sprout': sprout, 'work_sapling': sap, 'work_track': trk, 'work_track_b': trkb,
               'work_bed': bed_old, 'work_dirt': dirt_c, 'work_rubble': rub})
OBRAS = [f'work_{t}{s}' for t in BUILD for s in ('', '_site', '_paused')]
SHADOWS = [f'work_{t}{s}_shadow' for t in BUILD for s in ('', '_site')]
NEW6 = ['work_sprout', 'work_sapling', 'work_track', 'work_track_b']
ORDER = OBRAS + SHADOWS + NEW6 + ['work_bed', 'work_dirt', 'work_rubble']
SMOKE = (23, 3)
WSH = {'garden': (17, 12), 'mine': (17, 15), 'forge': (45, 27), 'observatory': (44, 41)}

# ------------------------------------------------------------------ work_stamps.txt (Dart)
POOL = 'OabcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNPQRSTUVWXYZ0123456789'
LET = {'outline': 'O'}
leg_txt, st_txt = [], []
TXT = ['work_mine', 'work_mine_site', 'work_mine_paused', 'work_mine_shadow', 'work_mine_site_shadow']
for n in TXT:
    c = STAMPS[n]
    for row in c.g:
        for k in row:
            if k and k not in LET: LET[k] = POOL[len(LET)]
    st_txt.append(f'  // {n} ({c.w} x {c.h})\n  \'{n}\': [\n' + ''.join(f"    '{''.join(LET[k] if k else '.' for k in row)}',\n" for row in c.g) + '  ],\n')
    used = sorted({k for row in c.g for k in row if k}, key=lambda k: LET[k])
    leg_txt.append(f"  '{n}': {{" + ', '.join(f"'{LET[k]}': '{k}'" for k in used) + '},\n')
tail = ('\n// ---- tabela workShadow: (linha do chao, altura em px de arte) de cada tipo; a mascara _shadow e a mesma de firmada e pausada\n'
        '// const workShadow (so a linha da mina mudou): \'mine\': (17, 15)\n// const workShadow = {' + ', '.join(f"'{k}': ({a}, {b})" for k, (a, b) in WSH.items()) + '};\n'
        f'// ancora da fumaca de work_forge (x, y em pixels de arte, canto de cima a esquerda): {SMOKE}\n')
open(f'{OUT}/work_stamps.txt', 'w').write('// ---- cole dentro de mapStamps ----\n' + '\n'.join(st_txt) + '\n// ---- cole dentro de mapStampLegend ----\n' + ''.join(leg_txt) + tail)

# ------------------------------------------------------------------ folha
EMIS = {'neon_a', 'neon_b', 'neon_c', 'window_on', 'forge_mouth', 'home_veil_light', 'home_veil'}
S3 = 3


def rgb(k): return tuple(int(PAL[k][i:i + 2], 16) for i in (0, 2, 4))


def dim(col): return (int(col[0] * .5), int(col[1] * .5), int(col[2] * .75))


def render_to(im, c, ox, oy, night, scale=S3, flat=None):
    px = im.load()
    for y in range(c.h):
        for x in range(c.w):
            k = c.g[y][x]
            if not k: continue
            if k.startswith('neon_') and not night: k = 'neon_off'
            col = rgb(k)
            if flat: col = flat
            elif night and k not in EMIS and not k.startswith('neon_'): col = dim(col)
            for j in range(scale):
                for i in range(scale):
                    X_, Y_ = (ox + x) * scale + i, (oy + y) * scale + j
                    if 0 <= X_ < im.width and 0 <= Y_ < im.height: px[X_, Y_] = col


def paste_img(im, src, ox, oy, night, scale=S3):
    s = src.convert('RGBA'); px = im.load()
    for y in range(s.height):
        for x in range(s.width):
            r, g, b, a = s.getpixel((x, y))
            if not a: continue
            col = dim((r, g, b)) if night else (r, g, b)
            for j in range(scale):
                for i in range(scale): px[(ox + x) * scale + i, (oy + y) * scale + j] = col


def conj():
    c = Cv(16, 16)
    c.r(5, 1, 6, 5, 'pole'); c.r(4, 6, 8, 9, 'pole'); c.r(6, 3, 4, 3, 'flower_white')
    c.outline(); return c


def bgfill(w, h, tones, night):
    bg = Image.new('RGB', (w, h)); bp = bg.load()
    for y in range(h):
        for x in range(w):
            ax, ay = x // S3, y // S3
            hh = (ax * 73 + ay * 151 + (ax ^ ay) * 7) % 23
            col = rgb(tones[1] if hh == 0 else tones[2] if hh == 1 else tones[0])
            bp[x, y] = dim(tuple(int(v * .9) for v in col)) if night else col
    return bg


REFS = [Image.open(f'{MAP}/{n}.png') for n in ('bus_stop', 'tree_b', 'lamp')]
BG = [('calcada', ('sidewalk', 'sidewalk_dark', 'sidewalk_light')), ('asfalto', ('asphalt', 'asphalt_dark', 'asphalt_light')), ('grama', ('grass', 'grass_dark', 'grass_light'))]
PANEL = [n for n in ORDER if not n.endswith('_shadow')]
GAP = 3
total_w = sum(STAMPS[n].w + GAP for n in PANEL) + sum(i.width + GAP for i in REFS) + 16 + GAP + 4
PH = 52
SIL_H = 52
FRAME_H = 0
W_ = total_w * S3
sheet = Image.new('RGB', (W_, PH * S3 * 6 + SIL_H + FRAME_H * S3), (20, 16, 36))
for pi, (night, (bn, tones)) in enumerate([(n, b) for n in (False, True) for b in BG]):
    oy0 = pi * PH
    sheet.paste(bgfill(W_, PH * S3, tones, night), (0, oy0 * S3))
    x = 2; base = oy0 + PH - 2
    for n in PANEL:
        c = STAMPS[n]; render_to(sheet, c, x, base - c.h, night); x += c.w + GAP
    for im in REFS:
        paste_img(sheet, im, x, base - im.height, night); x += im.width + GAP
    render_to(sheet, conj(), x, base - 16, night)
# fileira a 1x: so as silhuetas chapadas das 12 obras
y1 = PH * S3 * 6
sil = ImageDraw = None
px = sheet.load()
for yy in range(y1, y1 + SIL_H):
    for xx in range(W_): px[xx, yy] = rgb('sidewalk_light')
x = 4
for n in OBRAS:
    c = STAMPS[n]
    for yy in range(c.h):
        for xx in range(c.w):
            if c.g[yy][xx] and y1 + 2 + yy < y1 + SIL_H: px[x + xx, y1 + 2 + yy] = rgb('outline')
    x += c.w + 3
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
    if n.endswith('_shadow') and ks != {'outline'}: errs.append(f'{n}: sombra com outra chave')
    print(f'{n}: {STAMPS[n].w} x {STAMPS[n].h}')
print('ERROS:', errs or 'nenhum')

# ------------------------------------------------------------------ M5: Santuário, Represa, Antena, Estação meteorológica
# Depois de tudo acima, de propósito: as saídas das quatro obras antigas não mudam. Saídas novas: out/novas_obras.dart.txt
# (para colar em map_style.dart) e docs/art/lancamento/m5-obras.png.
PAL['signal'] = '5fd3c6'   # NOVA chave: a luz ciano da Antena (sinal das ferramentas), só nela


def tile_roof(S, x, y, w, h):
    """telhado em trapézio visto de cima: claro à esquerda, escuro à direita."""
    for j in range(h):
        a, b = x + (h - 1 - j) // 2 * 2, x + w - (h - 1 - j) // 2 * 2
        for i in range(a, b): S.p(i, y + j, 'roof_slate_light' if i < a + (b - a) // 3 else 'roof_slate' if i < b - (b - a) // 4 else 'roof_slate_dark')


def shrine(site=False):
    d = new(30, 36); G, M, S, X = d['G'], d['M'], d['S'], d['X']
    blob(G, 0, 22, 30, 36, 'dirt_light' if site else 'cement_light', cr=6)
    if site: gabarito(G, 1, 24, 28, 34)
    if not site:
        tile_roof(S, 2, 6, 26, 9)
        S.r(3, 15, 24, 1, 'roof_slate_dark'); S.r(5, 16, 20, 15, 'wall_sacred'); S.r(14, 2, 2, 4, 'pole_head'); S.r(12, 3, 6, 2, 'pole_head')
        S.r(3, 31, 24, 3, 'cement')
    else:
        S.r(5, 22, 20, 12, 'wall_sacred')
    S.outline()
    if not site:
        S.r(22, 16, 3, 15, 'wall_sacred_shade'); S.r(5, 16, 20, 1, 'wall_sacred_shade')
        for j in (8, 11): S.r(6, j, 18, 1, 'roof_slate_dark')
        arch = [(13, 17), (12, 18), (11, 19)]
        for j, (a, b) in enumerate(arch + [(11, 19)] * 9): S.r(a, 19 + j, b - a, 1, 'window_off', True)
        S.r(14, 26, 2, 4, 'flower_white', True); S.p(14, 25, 'window_on', True); S.p(14, 24, 'window_on', True)
        S.r(11, 30, 8, 1, 'home_door', True); S.r(3, 33, 24, 1, 'cement_dark')
        for x, h in ((3, 3), (7, 2), (21, 2), (25, 3)):
            X.r(x, 35 - h, 2, h, 'flower_white'); X.p(x, 34 - h, 'window_on'); X.p(x, 35, 'outline')
        flag(X, 4, 7)
    else:
        tapume6(S, 5, 20, 28); tapume6_details(S, 5, 20, 28)
        scaf(S, 23, 8, 33); flag(X, 24, 4); pile6(X, 0, 31)
    return d


def dam(site=False):
    d = new(36, 32); G, M, S, X = d['G'], d['M'], d['S'], d['X']
    if site:
        blob(G, 0, 12, 36, 32, 'dirt', cr=8); blob(G, 4, 20, 32, 30, 'dirt_dark', cr=5); gabarito(G, 2, 18, 33, 30)
    else:
        blob(G, 0, 15, 36, 32, 'water_dark', cr=8); blob(G, 3, 17, 33, 30, 'water', cr=6)
        for x, y in ((7, 24), (8, 24), (9, 24), (24, 27), (25, 27), (26, 27), (27, 21), (28, 21)): G.p(x, y, 'water_light')
        for x in range(13, 24): G.p(x, 18 + x % 2, 'foam')
    top = 7 if not site else 12
    S.r(1, top, 34, 3, 'cement_light'); S.r(1, top + 3, 34, 17 - top + 3 - 3 if not site else 6, 'cement')
    if not site:
        S.r(0, 5, 6, 17, 'cement'); S.r(30, 5, 6, 17, 'cement'); S.r(0, 4, 6, 2, 'cement_light'); S.r(30, 4, 6, 2, 'cement_light')
    S.outline()
    if not site:
        S.r(31, 6, 4, 15, 'cement_dark'); S.r(4, 6, 1, 15, 'cement_dark'); S.r(6, 17, 24, 2, 'cement_dark')
        for x in (10, 25): S.r(x, 11, 1, 6, 'cement_dark')
        S.r(14, 7, 8, 3, 'water_dark', True)
        S.r(14, 10, 8, 9, 'water', True); S.r(14, 10, 2, 9, 'water_light', True); S.r(20, 10, 2, 9, 'water_dark', True)
        for x, y in ((17, 12), (18, 15), (16, 17)): S.r(x, y, 1, 2, 'foam', True)
        S.r(17, 1, 2, 6, 'pole', True); S.r(14, 1, 8, 1, 'pole_head', True); S.r(14, 3, 8, 1, 'pole_head', True); S.p(14, 2, 'pole_head', True); S.p(21, 2, 'pole_head', True)
        for x, h in ((1, 6), (3, 8), (5, 5), (30, 5), (32, 8), (34, 6)):
            X.r(x, 30 - h, 1, h, 'canopy_light' if x % 2 else 'canopy'); X.r(x, 29 - h, 1, 2, 'home_door_dark')
        flag(X, 27, 2)
    else:
        for x in range(4, 34, 6): S.r(x, top + 3, 1, 5, 'cement_dark')
        tapume6(X, 8, 20, 25); tapume6_details(X, 8, 20, 25); scaf(S, 4, 2, 20); flag(X, 29, 2); pile6(X, 0, 28)
    return d


def antenna(site=False):
    d = new(22, 50); G, M, S, X = d['G'], d['M'], d['S'], d['X']
    blob(G, 0, 38, 22, 50, 'dirt' if site else 'cement_dark', cr=4)
    if site: gabarito(G, 1, 39, 20, 48)
    top = 6 if not site else 26
    S.r(3, 40, 16, 3, 'cement_light'); S.r(3, 43, 16, 5, 'cement')
    S.outline()
    S.r(16, 43, 2, 4, 'cement_dark', True)
    for y in range(top, 42):
        half = 2 + (y - 6) * 4 // 35
        S.p(10 - half, y, 'pole_head', True); S.p(11 + half, y, 'pole', True)
        S.p(9 - half, y, 'outline'); S.p(12 + half, y, 'outline')
        if (y - 6) % 6 == 0: S.r(10 - half, y, 2 * half + 2, 1, 'pole_head', True)
        else:
            k = (y - 6) % 6
            S.p(10 - half + k * (2 * half + 1) // 5, y, 'pole', True)
    if not site:
        S.r(9, 2, 4, 4, 'signal', True); S.r(10, 3, 2, 2, 'flower_white', True)
        for x, y in ((8, 2), (8, 3), (8, 4), (8, 5), (13, 2), (13, 3), (13, 4), (13, 5), (9, 1), (10, 1), (11, 1), (12, 1)): S.p(x, y, 'outline', True)
        dish = Cv(8, 9)
        for y, (a, b) in enumerate(((2, 5), (1, 6), (0, 7), (0, 7), (0, 7), (1, 6), (2, 5))): dish.r(a, y + 1, b - a + 1, 1, 'roof_metal')
        dish.outline(); dish.r(2, 2, 2, 3, 'roof_metal_light'); dish.r(5, 5, 2, 2, 'roof_metal_dark'); dish.p(3, 4, 'outline', True); dish.p(4, 4, 'outline', True)
        paste(X, dish, 12, 13)
        box_ = Cv(9, 9); box_.r(0, 0, 9, 9, 'roof_metal'); box_.outline(); box_.r(1, 1, 7, 1, 'roof_metal_light'); box_.r(2, 3, 4, 3, 'window_off'); box_.p(3, 4, 'window_on'); box_.r(7, 2, 1, 6, 'roof_metal_dark')
        paste(X, box_, 0, 39)
        flag(X, 17, 34)
    else:
        scaf(S, 15, 14, 41); flag(X, 17, 9); pile6(X, 0, 45)
    return d


def weather(site=False):
    d = new(28, 46); G, M, S, X = d['G'], d['M'], d['S'], d['X']
    blob(G, 0, 32, 28, 46, 'dirt' if site else 'dirt_light', cr=5)
    if site: gabarito(G, 1, 34, 26, 44)
    top = 4 if not site else 22
    S.r(6, top, 3, 42 - top, 'pole_head'); S.r(4, 41, 7, 3, 'cement')
    if not site:
        S.r(14, 25, 12, 3, 'flower_white'); S.r(15, 28, 10, 8, 'lit'); S.r(16, 36, 2, 7, 'home_door'); S.r(22, 36, 2, 7, 'home_door_dark')
    S.outline()
    S.r(8, top + 1, 1, 40 - top, 'pole', True)
    if not site:
        for y in (30, 32, 34): S.r(16, y, 8, 1, 'lit_dark')
        S.r(23, 28, 2, 8, 'lit_dark')
        # cata-vento (seta) no topo
        S.r(1, 5, 14, 1, 'outline', True); S.r(1, 4, 3, 1, 'home_door', True); S.r(1, 3, 2, 1, 'home_door', True)
        for x, y in ((12, 3), (13, 4), (14, 5), (12, 4), (12, 6), (13, 6), (12, 7)): S.p(x, y, 'flower_yellow', True)
        # anemômetro
        S.r(2, 11, 11, 1, 'pole', True)
        for x in (1, 12): S.r(x, 9, 3, 3, 'flower_white', True); S.p(x, 9, 'outline', True)
        # biruta
        sock = Cv(12, 6)
        for x in range(12):
            h = 6 - x // 3
            for y in range(h): sock.p(x, y + x // 6, 'roof_tile' if (x // 3) % 2 == 0 else 'flower_white')
        sock.outline(); paste(X, sock, 9, 15)
        # fio até o poste (contínuo, 1 px)
        pts = [(9, 23), (15, 24), (20, 21), (24, 17), (27, 13)]
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            for i in range(bx - ax + 1): X.p(ax + i, round(ay + (by - ay) * i / (bx - ax)), 'outline')
        flag(X, 20, 22)
    else:
        scaf(S, 12, 10, 42); tp = Cv(12, 6); tp.r(0, 0, 12, 6, 'home_door'); tp.outline(); tapume6_details(tp, 0, 12, 0); paste(X, tp, 15, 37)
        flag(X, 13, 5); pile6(X, 18, 31)
    return d


NEW = {'shrine': shrine, 'dam': dam, 'antenna': antenna, 'weather': weather}
BUILD.update(NEW)
SIZE.update({'shrine': (30, 36), 'dam': (36, 32), 'antenna': (22, 50), 'weather': (28, 46)})
XBOX.update({'shrine': (11, 20, 8, 10), 'dam': (14, 9, 8, 10), 'antenna': (6, 30, 10, 10), 'weather': (16, 29, 8, 7)})
TUFT.update({'shrine': [(1, 33), (10, 33), (17, 34), (26, 33), (13, 35), (1, 27), (27, 28)],
             'dam': [(1, 17), (8, 30), (15, 29), (22, 30), (28, 29), (33, 19), (12, 24)],
             'antenna': [(1, 40), (19, 41), (2, 48), (8, 48), (14, 48), (19, 46), (1, 45)],
             'weather': [(1, 36), (1, 43), (12, 44), (19, 44), (25, 42), (11, 36), (13, 40)]})
SWAP['signal'] = 'window_off'

NS = {}
for t in NEW:
    d_, ds = NEW[t](False), NEW[t](True)
    NS[f'work_{t}'] = full(d_); NS[f'work_{t}_site'] = full(ds)
    c = NEW[t](False); W, H = SIZE[t]
    for L in c.values():
        for y in range(H):
            for x in range(W): L.g[y][x] = SWAP.get(L.g[y][x], L.g[y][x])
    p = full(c); p.protect = False
    x0, y0, w, h = XBOX[t]
    for i in range(h):
        for xx in (x0 + round((w - 1) * i / (h - 1)), x0 + (w - 1) - round((w - 1) * i / (h - 1))): p.p(xx, y0 + i, 'fence_dark', True)
    for x, y in TUFT[t][:6]: p.p(x, y, 'weed_dark', True); p.p(x + 1, y, 'weed', True); p.p(x, y - 1, 'weed', True)
    NS[f'work_{t}_paused'] = p
    NS[f'work_{t}_shadow'] = shadow(d_); NS[f'work_{t}_site_shadow'] = shadow(ds)

# entorno: velas acesas, junco, poça permanente, chão varrido
NS['work_candles'] = rows_cv(['.y...y...', '.Y...Y.y.', '.wO..wO.Y', '.wO.ywOwO', '.wOYYwOwO', 'bbbbbbbbO', '.OOOOOOO.'],
                             {'y': 'window_on', 'Y': 'flower_yellow', 'w': 'flower_white', 'O': 'outline', 'b': 'fence'})
rush = rows_cv(['..q.......q.', '..q...q...q.', '..d...q...d.', '..g.g.d..gg.', '.gg.g.g..g..', '..gg.gg.gg.g',
               'G.gg.gggg.gg', 'GGgGgGgGgGgG', '.DDDDDDDDDD.'],
               {'q': 'home_door_dark', 'd': 'home_door', 'g': 'canopy_light', 'G': 'canopy', 'D': 'canopy_dark'})
NS['work_rush'] = rush
pond = Cv(26, 14); blob(pond, 0, 0, 26, 14, 'water_dark', cr=6); blob(pond, 2, 2, 24, 12, 'water', cr=5, jit=False)
for x, y in ((6, 5), (7, 5), (8, 5), (16, 9), (17, 9), (18, 9)): pond.p(x, y, 'water_light')
pond.p(9, 5, 'foam'); NS['work_pond'] = pond
swept = Cv(22, 12); blob(swept, 0, 0, 22, 12, 'cement_light', cr=6)
for y in (3, 6, 9):
    for x in range(3 + y % 4, 19, 7): swept.r(x, y, 3, 1, 'sidewalk_light')
NS['work_swept'] = swept

# Dart, no formato dos carimbos existentes
LET2 = {'outline': 'O'}
st2, lg2 = [], []
for n, c in NS.items():
    for row in c.g:
        for k in row:
            if k and k not in LET2: LET2[k] = POOL[len(LET2)]
    st2.append(f"  // {n} ({c.w} x {c.h})\n  '{n}': [\n" + ''.join(f"    '{''.join(LET2[k] if k else '.' for k in row)}',\n" for row in c.g) + '  ],\n')
    used = sorted({k for row in c.g for k in row if k}, key=lambda k: LET2[k])
    lg2.append(f"  '{n}': {{" + ', '.join(f"'{LET2[k]}': '{k}'" for k in used) + '},\n')
WSH2 = {'shrine': (33, 29), 'dam': (24, 20), 'antenna': (47, 46), 'weather': (43, 40)}
up = [f'work_{t}{s}' for t in NEW for s in ('', '_site', '_paused')] + ['work_candles', 'work_rush']
gr = ['work_pond', 'work_swept'] + [f'work_{t}{s}_shadow' for t in NEW for s in ('', '_site')]
q = lambda l: ', '.join(f"'{n}'" for n in l)
open(f'{OUT}/novas_obras.dart.txt', 'w').write(
    "// ---- cole dentro de mapPalette (só a Antena usa)\n  'signal': 0xFF5FD3C6,\n"
    '\n// ---- cole dentro de mapStamps\n' + '\n'.join(st2) + '\n// ---- cole dentro de mapStampLegend\n' + ''.join(lg2)
    + '\n// ---- acrescente em workShadow: (linha do chão, altura em px de arte)\n  '
    + ', '.join(f"'{k}': ({a}, {b})" for k, (a, b) in WSH2.items())
    + f'\n\n// ---- turn_category.dart, uprightStampKinds\n  {q(up)},\n// ---- turn_category.dart, groundStampKinds\n  {q(gr)},\n')

# folha m5: 4x, dia e noite, sobre o chão
EMIS.add('signal')
SHEET2 = f'{ROOT}/docs/art/lancamento'
os.makedirs(SHEET2, exist_ok=True)
names = [n for n in NS if not n.endswith('_shadow')]
rows_ = [names[0:3], names[3:6], names[6:9], names[9:12], names[12:]]
RW, RH = 128, 54
PH2 = RH * 4 + 24
m5 = Image.new('RGB', (RW * 2 * 4, PH2 * 4), (20, 16, 36))
S3 = 4
grounds = [('grass', 'grass_dark', 'grass_light'), ('sidewalk', 'sidewalk_dark', 'sidewalk_light')]
for col, night in enumerate((False, True)):
    y = 0
    for ri, row in enumerate(rows_):
        h = RH if ri < 4 else 24
        m5.paste(bgfill(RW * 4, h * 4, grounds[ri % 2], night), (col * RW * 4, y * 4))
        x = col * RW + 4
        for n in row:
            render_to(m5, NS[n], x, y + h - 2 - NS[n].h, night, 4); x += NS[n].w + 8
        if ri == 4:
            render_to(m5, conj(), x, y + h - 18, night, 4)
        y += h
one = Image.new('RGB', (m5.width, 56), rgb('sidewalk'))
x = 4
for n in names: render_to(one, NS[n], x, 54 - NS[n].h, False, 1); x += NS[n].w + 4
out_ = Image.new('RGB', (m5.width, m5.height + 56)); out_.paste(m5, (0, 0)); out_.paste(one, (0, m5.height))
out_.save(f'{SHEET2}/m5-obras.png')
for n, c in NS.items():
    ks = {k for row in c.g for k in row if k}
    assert ks <= set(PAL), (n, ks - set(PAL))
    assert 'signal' not in ks or 'antenna' in n, n
    print(f'{n}: {c.w} x {c.h}')
