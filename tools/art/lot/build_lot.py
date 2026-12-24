"""O lote no Véu (0.29.0): peças do lote, porta do Véu, vazio, borda, ícones e a folha de conferência.
Roda da raiz do repo: tools/art/rodar.sh tools/art/lot/build_lot.py
Saídas: app/assets/art/ui/lot/*.png, app/assets/art/ui/icons/lot_*.png, app/assets/art/map/veil_door*.png,
tools/art/lot/out/folha.png e o texto do carimbo da porta (VEIL_STAMPS abaixo)."""
import os, random
from PIL import Image, ImageDraw

ROOT = os.getcwd()
LOT = f'{ROOT}/app/assets/art/ui/lot'
ICO = f'{ROOT}/app/assets/art/ui/icons'
MAP = f'{ROOT}/app/assets/art/map'
OUT = f'{ROOT}/tools/art/lot/out'
VEIL_STAMPS = f'{OUT}/veil_door_stamps.txt'  # as linhas que a thread principal cola em map_style.dart
for d in (LOT, ICO, MAP, OUT): os.makedirs(d, exist_ok=True)

# chave -> hex. As reusadas vêm de mapPalette (map_style.dart); as novas estão marcadas.
P = {
    'outline': '1a1424',
    'veil_void_dark': '0d0a16', 'veil_void': '120e1a', 'veil_void_light': '1e1830',      # novas
    'fold_dark': '3a3550', 'fold': '48425e', 'fold_light': '585272',                       # novas
    'plank_dark': '6a4628', 'plank': '9a6a3e', 'plank_light': 'b88350',                    # novas
    'lot_wall_top_light': 'beb8aa', 'lot_wall_top': 'a8a092', 'lot_wall_face': '6e6658',   # novas
    'lot_wall_face_dark': '4e483e',                                                        # nova
    'rug_dark': '234a70', 'rug': '2f5fa8', 'rug_light': '3b6c9a',                          # novas
    'lit_dark': 'adabb9', 'lit': 'c2c0cc', 'lit_light': 'd4d2dc',
    'roof_tile_dark': '8a4431', 'roof_tile': 'b05a40', 'roof_tile_light': 'cc7655',
    'gate_dark': '44505e', 'gate': '5e6e7e', 'pole': '3d4254', 'pole_head': 'c9cdd8',
    'home_veil_light': 'c9b8ff', 'home_veil': '9b7bff', 'home_veil_dark': '5a4a9e',
    'home_door': '9a6a3e', 'home_door_dark': '6a4628',
    'window_on': 'ffd98a', 'window_off': '1f2334', 'lane': 'c9c4a8',
    'canopy_dark': '1f5a3a', 'canopy': '2c7048', 'canopy_light': '45905a',
    'flower_white': 'f0eee0', 'flower_yellow': 'f2d15a', 'sign_blue': '2f5fa8',
    'fence': 'beb8aa', 'fence_dark': '8c867a', 'dirt_dark': '5f5443',
    'grass_dark': '2f7446', 'grass': '429658', 'grass_light': '5fb26a',
    'wall_bare': '74523f', 'wall_bare_shade': '523a30', 'wall_res_shade': '403630',
    'roof_metal_dark': '7e8a94', 'roof_metal': '9aa7b0', 'roof_metal_light': 'b4c0c8',
    # cores soltas da spec, fora de mapPalette (listadas na legenda)
    'lot_wall_baseboard': '403630', 'window_core': 'fff0b8',
    # assoalho e tapete (direção 1.0, menos saturados); os móveis seguem com plank_* e rug
    'floor_dark': '6b5140', 'floor': '836552', 'floor_light': '9a7a64',
    'carpet_dark': '2a4058', 'carpet': '34506b', 'carpet_light': '43607a', 'carpet_bar': '5a6072', 'forge_mouth': 'a82e1c', 'veil_spark': 'ece6ff',
}
H = {k: v for k, v in P.items()}
O = P['outline']


class C:
    """Tela de pixels: lista de listas de hex ou None."""
    def __init__(s, w, h): s.w, s.h = w, h; s.g = [[None] * w for _ in range(h)]
    def p(s, x, y, c):
        if 0 <= x < s.w and 0 <= y < s.h: s.g[y][x] = P.get(c, c) if c else None
    def r(s, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w): s.p(xx, yy, c)
    def at(s, x, y): return s.g[y][x] if 0 <= x < s.w and 0 <= y < s.h else None
    def frame(s, x, y, w, h, c):
        s.r(x, y, w, 1, c); s.r(x, y + h - 1, w, 1, c); s.r(x, y, 1, h, c); s.r(x + w - 1, y, 1, h, c)
    def outline(s, only=None):
        """Contorno de 1 px por fora (4 vizinhos)."""
        new = []
        for y in range(s.h):
            for x in range(s.w):
                if s.g[y][x] is None and any(s.at(x + dx, y + dy) not in (None,) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    new.append((x, y))
        for x, y in new: s.g[y][x] = O
    def inline(s):
        """Contorno de 1 px por dentro: borda da silhueta (a tela conta como vazio)."""
        new = []
        for y in range(s.h):
            for x in range(s.w):
                if s.g[y][x] is not None and any(s.at(x + dx, y + dy) is None for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    new.append((x, y))
        for x, y in new: s.g[y][x] = O
    def rows(s, art, x0, y0, legend):
        for j, row in enumerate(art):
            for i, ch in enumerate(row):
                if ch != '.': s.p(x0 + i, y0 + j, legend[ch])
    def paste(s, o, x, y):
        for j in range(o.h):
            for i in range(o.w):
                if o.g[j][i]: s.p(x + i, y + j, o.g[j][i])
    def copy(s):
        n = C(s.w, s.h); n.g = [r[:] for r in s.g]; return n
    def mirror(s):
        n = C(s.w, s.h); n.g = [r[::-1] for r in s.g]; return n
    def rot90(s):  # horário
        n = C(s.h, s.w)
        for y in range(s.h):
            for x in range(s.w): n.g[x][s.h - 1 - y] = s.g[y][x]
        return n
    def img(s):
        im = Image.new('RGBA', (s.w, s.h), (0, 0, 0, 0))
        for y in range(s.h):
            for x in range(s.w):
                if s.g[y][x]: im.putpixel((x, y), tuple(int(s.g[y][x][i:i + 2], 16) for i in (0, 2, 4)) + (255,))
        return im
    def save(s, path): s.img().save(path)


def fromimg(im):
    im = im.convert('RGBA'); c = C(*im.size)
    for y in range(c.h):
        for x in range(c.w):
            r, g, b, a = im.getpixel((x, y))
            if a: c.g[y][x] = '%02x%02x%02x' % (r, g, b)
    return c


def put(name, c, folder=LOT): c.save(f'{folder}/{name}.png'); return c


A = {}  # todos os sprites gerados, por nome (folha e conferência)

# ---------------------------------------------------------------- 1. Porta do Véu
def veil_door(open_w=0):
    c = C(16, 24)
    c.r(0, 1, 16, 3, 'home_door'); c.r(0, 3, 16, 1, 'home_door_dark')      # verga de 3 px
    for y in range(4, 22):
        c.r(0, y, 3, 1, 'home_door'); c.r(13, y, 3, 1, 'home_door')
        c.p(2, y, 'home_door_dark'); c.p(13, y, 'home_door_dark')
    c.r(0, 1, 16, 1, 'home_door'); c.r(0, 4, 3, 18, 'home_door'); c.r(2, 4, 1, 18, 'home_door_dark')
    c.r(0, 22, 16, 2, 'fence_dark')                                        # soleira
    c.r(3, 4, 10, 18, 'veil_void')
    for x in range(16): c.p(x, 0, O)
    if open_w == 0:
        zig = [7, 8, 8, 7]
        for k, y in enumerate(range(4, 22)):
            x = zig[k % 4]
            c.p(x - 1, y, 'home_veil'); c.p(x + 1, y, 'home_veil'); c.p(x, y, 'home_veil_light')
            if k % 3 == 0: c.p(x - 2, y, 'home_veil_dark'); c.p(x + 2, y, 'home_veil_dark')
    else:
        x0 = 8 - open_w // 2
        for k, y in enumerate(range(4, 22)):
            w = open_w - (2 if open_w >= 5 and (k < 2 or k > 15) else 0)
            xs = 8 - w // 2
            for x in range(xs, xs + w):
                edge = x in (xs, xs + w - 1) and w > 2
                c.p(x, y, 'home_veil' if edge else 'home_veil_light')
            if open_w == 10 and w >= 6:
                for x in (7, 8): c.p(x, y, 'veil_spark')
            if open_w == 10 and w >= 6:
                c.p(xs + 1, y, 'home_veil') if w == 10 else None
    return c

doors = {'veil_door': veil_door(0)}
for i, w in ((1, 2), (2, 5), (3, 10)): doors[f'veil_door_open_{i}'] = veil_door(w)
for n, c in doors.items(): put(n, c, MAP); A[n] = c
inv = {v: k for k, v in P.items()}
LETTER = {'outline': 'O', 'home_door': 'p', 'home_door_dark': 'q', 'fence_dark': 'f', 'veil_void': 'v', 'home_veil_light': 'L',
          'home_veil': 'V', 'home_veil_dark': 'T', 'veil_spark': 'E'}
with open(VEIL_STAMPS, 'w') as f:
    for n, c in doors.items():
        f.write(f'# {n} (16 x 24)\n')
        for row in c.g: f.write(''.join(LETTER[inv[x]] if x else '.' for x in row) + '\n')
        f.write('\n')
    f.write('# legenda: letra -> chave de mapPalette\n')
    for k, v in LETTER.items():
        f.write(f'{v} -> {k}' + ('  (NOVA, fora de mapPalette: #ece6ff)' if k == 'veil_spark' else '') + '\n')
    f.write('\n# a Porta do Véu so usa chaves existentes de mapPalette, mais `veil_spark` (#ece6ff, nova).\n')

# ---------------------------------------------------------------- 2. Vazio, borda, dobra
rnd = random.Random(29)
def noisy(w, h, base, tones):
    c = C(w, h); c.r(0, 0, w, h, base)
    for y in range(h):
        for x in range(w):
            v = rnd.random(); acc = 0
            for pct, t in tones:
                acc += pct
                if v < acc: c.p(x, y, t); break
    return c

void = noisy(32, 32, 'veil_void', [(0.03, 'veil_void_light'), (0.03, 'veil_void_dark')])
for (x, y) in ((3, 4), (20, 2), (9, 19), (26, 22)):                      # 4 fios diagonais de 3 px por módulo
    for k in range(3): void.p(x + k, y + k, 'home_veil_dark')
A['void'] = put('void', void)
fold = noisy(32, 32, 'fold', [(0.04, 'fold_dark'), (0.04, 'fold_light')])
A['fold'] = put('fold', fold)

T = [4, 4, 3, 3, 4, 4, 4, 3, 3, 3, 4, 4, 3, 3, 4, 4]       # espessura roída do fold_dark por posição ao longo da borda
def ring(d, a):
    """cor da borda à profundidade d (1 = colada no lote) e posição a ao longo dela."""
    t = T[a]
    if d <= t: return 'fold_dark'
    if d == t + 1: return 'home_veil_light'
    if d == t + 2: return 'home_veil' if a % 5 < 3 else 'veil_void'
    if d <= t + 5: return 'home_veil_dark' if (a + d) % 2 == 0 else 'veil_void'
    return 'veil_void'
edge_n = C(16, 16)
for y in range(16):
    for x in range(16): edge_n.p(x, y, ring(16 - y, x))
corner = C(16, 16)
for y in range(16):
    for x in range(16):
        u, v = 15 - x, 15 - y
        corner.p(x, y, ring(max(u, v) + 1, min(u, v)))
e = edge_n; k = corner
for n in ('n', 'l', 's', 'o'):
    A[f'edge_{n}'] = put(f'edge_{n}', e); e = e.rot90()
for n in ('no', 'nl', 'sl', 'so'):
    A[f'edge_corner_{n}'] = put(f'edge_corner_{n}', k); k = k.rot90()

# ---------------------------------------------------------------- 4. Pisos
pl = C(16, 16)
for b in range(4):
    pl.r(0, b * 4, 16, 3, 'floor'); pl.r(0, b * 4 + 3, 16, 1, 'floor_dark')
    ex = 5 if b % 2 == 0 else 11
    pl.r(ex, b * 4, 1, 3, 'floor_dark')
for x, y in ((1, 0), (9, 1), (3, 6), (13, 10)): pl.p(x, y, 'floor_light')
A['floor_plank_h'] = put('floor_plank_h', pl); A['floor_plank_v'] = put('floor_plank_v', pl.rot90())
tl = C(16, 16)
for ty in (0, 8):
    for tx in (0, 8):
        tl.r(tx, ty, 7, 7, 'lit'); tl.r(tx + 7, ty, 1, 8, 'lit_dark'); tl.r(tx, ty + 7, 8, 1, 'lit_dark'); tl.p(tx, ty, 'lit_light')
A['floor_tile'] = put('floor_tile', tl)

# ---------------------------------------------------------------- 5/6. Paredes, portas, janelas (16 x 28)
def wall_top(mask):
    T_ = [[False] * 16 for _ in range(16)]
    for y in range(4, 12):
        for x in range(4, 12): T_[y][x] = True
    for bit, (xs, ys) in ((1, (range(4, 12), range(0, 4))), (2, (range(12, 16), range(4, 12))),
                          (4, (range(4, 12), range(12, 16))), (8, (range(0, 4), range(4, 12)))):
        if mask & bit:
            for y in ys:
                for x in xs: T_[y][x] = True
    return T_

def wall(mask, kind=None):
    c = C(16, 28); t = wall_top(mask)
    def tt(x, y): return t[min(max(y, 0), 15)][min(max(x, 0), 15)]   # fora da casa, repete a borda (braço continua)
    kind_o = [[None] * 16 for _ in range(16)]
    for y in range(16):
        for x in range(16):
            if t[y][x] and not all(tt(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))): kind_o[y][x] = 'o'
    for y in range(16):
        for x in range(16):
            if not t[y][x]: continue
            if kind_o[y][x]: c.p(x, y, 'outline')
            elif (y > 0 and kind_o[y - 1][x]) or (x > 0 and kind_o[y][x - 1]): c.p(x, y, 'lot_wall_top_light')
            else: c.p(x, y, 'lot_wall_top')
    for x in range(16):
        ys = [y for y in range(16) if t[y][x]]
        if not ys: continue
        lt = max(ys)
        for k in range(12):
            y = lt + 1 + k
            if y >= 28: break
            if k == 11: col = 'outline'
            elif k == 10: col = 'lot_wall_baseboard'
            elif k % 4 == 3: col = 'lot_wall_face_dark'
            else:
                band = k // 4; off = 0 if band != 1 else 4
                col = 'lot_wall_face_dark' if (x + off) % 8 == 0 else 'lot_wall_face'
            c.p(x, y, col)
    # laterais livres: o contorno da face
    base = c.copy()
    for x in range(16):
        for y in range(12, 28):
            if base.g[y][x] and base.g[y][x] != O and not (x > 0 and base.g[y][x - 1]) and x > 0: c.p(x, y, 'outline')
            if base.g[y][x] and base.g[y][x] != O and not (x < 15 and base.g[y][x + 1]) and x < 15: c.p(x, y, 'outline')
    # face: onde ha topo mais abaixo na coluna, as laterais livres viram contorno so no tope das colunas vizinhas
    return c

def lateral_fix(c, mask):
    return c

W = [wall(m) for m in range(16)]
for m, c in enumerate(W): A[f'wall_{m:02d}'] = put(f'wall_{m:02d}', c)

def with_top(base, f):
    c = base.copy(); f(c); return c

# portas e janelas: mascaras L+O = 10 (horizontal), N+S = 5 (vertical)
def door_h(open_=False):
    c = W[10].copy()
    c.p(3, 12, 'outline')
    for y in range(12, 23):
        c.p(3, y, 'outline'); c.p(12, y, 'outline')
        for x in range(4, 12):
            if open_: c.p(x, y, 'window_off')
            else: c.p(x, y, 'plank_dark' if x >= 9 else 'plank')
    if open_:
        for y in range(12, 23): c.p(4, y, 'plank'); c.p(5, y, 'plank_dark')
        c.r(6, 22, 6, 1, 'plank_dark')  # soleira
    else:
        c.p(10, 18, 'pole_head')
    return c
A['door_h'] = put('door_h', door_h()); A['door_h_open'] = put('door_h_open', door_h(True))
dv = W[5].copy()
for y in range(3, 13):
    for x in range(6, 10):
        edge = y in (3, 12) or x in (6, 9)
        dv.p(x, y, 'outline' if edge else ('plank_dark' if y >= 9 else 'plank'))
dv.p(8, 10, 'pole_head')
A['door_v'] = put('door_v', dv)
dvo = W[5].copy()
for x in range(4, 12):
    dvo.p(x, 3, 'outline'); dvo.p(x, 12, 'outline')
    for y in range(4, 12): dvo.p(x, y, 'window_off')
    dvo.p(x, 4, 'plank'); dvo.p(x, 5, 'plank_dark')
A['door_v_open'] = put('door_v_open', dvo)

def window_h(on):
    c = W[10].copy()
    c.frame(4, 14, 8, 6, 'lot_wall_top_light')
    c.r(5, 15, 6, 4, 'window_on' if on else 'window_off')
    if on: c.r(7, 16, 2, 2, 'window_core')
    return c
def window_v(on):
    c = W[5].copy()
    c.r(7, 5, 2, 6, 'window_on' if on else 'window_off')
    return c
for n in ('off', 'on'):
    A[f'window_h_{n}'] = put(f'window_h_{n}', window_h(n == 'on')); A[f'window_v_{n}'] = put(f'window_v_{n}', window_v(n == 'on'))

# ---------------------------------------------------------------- 7. Lampião, vela
def lamp(on):
    c = C(16, 24)
    c.r(5, 21, 6, 2, 'pole'); c.r(7, 9, 2, 12, 'pole')
    c.r(5, 2, 6, 7, 'pole'); c.r(5, 2, 6, 1, 'pole_head')
    c.r(6, 4, 4, 4, 'window_on' if on else 'window_off')
    if on: c.r(7, 5, 2, 2, 'window_core')
    c.outline(); return c
def candle(on):
    c = C(16, 14)
    c.r(3, 10, 10, 2, 'fence'); c.r(4, 12, 8, 1, 'fence_dark'); c.r(3, 11, 1, 1, 'fence_dark')
    for x, h in ((4, 4), (7, 6), (10, 3)):
        c.r(x, 10 - h, 2, h, 'flower_white'); c.r(x + 1, 10 - h, 1, h, 'lane')
        if on: c.r(x, 10 - h - 2, 1, 2, 'window_on')
    c.outline(); return c
for n in ('off', 'on'):
    A[f'lamp_{n}'] = put(f'lamp_{n}', lamp(n == 'on')); A[f'candle_{n}'] = put(f'candle_{n}', candle(n == 'on'))

# ---------------------------------------------------------------- 8. Tapete, vaso, quadro, mesa
def rug():
    c = C(48, 32)
    c.frame(1, 0, 46, 32, 'outline')
    c.r(2, 1, 44, 2, 'carpet_bar'); c.r(2, 29, 44, 2, 'carpet_bar'); c.r(2, 1, 2, 30, 'carpet_bar'); c.r(44, 1, 2, 30, 'carpet_bar')
    c.r(4, 3, 40, 26, 'carpet')
    for x in (8, 39): c.r(x, 3, 1, 26, 'carpet_dark')
    for x in (10, 37): c.r(x, 3, 1, 26, 'carpet_dark')
    for k in range(4):                                                   # losango 12 x 8 (8 x 12 no vertical)
        c.r(24 - 6 + (3 - k) * 1 + 0, 16 - 4 + k, 12 - 2 * (3 - k), 1, 'carpet_light') if False else None
    for j in range(8):
        half = (j if j < 4 else 7 - j) * 2 + 2
        c.r(24 - half, 12 + j, half * 2, 1, 'carpet_light')
    for y in range(4, 28, 2): c.p(0, y, 'carpet_bar'); c.p(47, y, 'carpet_bar')   # franja nas pontas curtas
    return c
rg = rug(); A['rug_h'] = put('rug_h', rg); A['rug_v'] = put('rug_v', rg.rot90())

vase = C(16, 22)
leaf = ['....lll.....', '..lllmmml...', '.lllmmmmmm..', '.lmmmlmmmmm.', 'lmmmmmmmlmmm', 'lmmlmmmmmmmd',
        'mmmmmmmmmmdd', '.mmmmdmmmmdd', '.mmdmmmmmddd', '..ddmmmmddd.', '..dddmmddd..', '....ddmd....', '.....dd.....']
vase.rows(leaf, 2, 1, {'l': 'canopy_light', 'm': 'canopy', 'd': 'canopy_dark'})
vase.r(3, 14, 10, 1, 'roof_tile_light'); vase.r(4, 15, 8, 6, 'roof_tile'); vase.r(4, 15, 2, 6, 'roof_tile_light')
vase.r(10, 15, 2, 6, 'roof_tile_dark'); vase.r(4, 20, 8, 1, 'roof_tile_dark'); vase.r(4, 15, 8, 1, 'roof_tile_dark')
vase.outline(); A['vase'] = put('vase', vase)

pic = C(8, 8); pic.frame(0, 0, 8, 8, 'home_door_dark'); pic.r(1, 1, 6, 6, 'flower_white')
for x, y in ((2, 4), (3, 4), (2, 5)): pic.p(x, y, 'sign_blue')
for x, y in ((5, 2), (5, 3)): pic.p(x, y, 'flower_yellow')
A['picture'] = put('picture', pic)

def table(w, d, side):
    """tampo w x d de plank, levantado 6 px, dois pés 3 x 6."""
    c = C(w + 2, d + 6 + (1 if side == 's' else 2))
    top = 1 if side == 's' else 1
    c.r(1, top, w, d, 'plank'); c.r(1, top, w, 1, 'plank_light'); c.r(1, top + d - 1, w, 1, 'plank_dark')
    return c
ts = C(32, 22)
ts.r(1, 2, 30, 13, 'plank'); ts.r(1, 2, 30, 1, 'plank_light'); ts.r(1, 14, 30, 1, 'plank_dark')
ts.r(3, 15, 3, 6, 'plank_dark'); ts.r(26, 15, 3, 6, 'plank_dark'); ts.outline()
A['table_s'] = put('table_s', ts)
tL = C(16, 38)
tL.r(1, 1, 14, 30, 'plank'); tL.r(1, 1, 14, 1, 'plank_light'); tL.r(1, 29, 14, 2, 'plank_dark')
tL.r(1, 2, 1, 27, 'plank_light')                                    # borda esquerda clara
for x in (1, 13): tL.r(x, 31, 2, 3, 'plank_dark'); tL.r(x, 1, 2, 3, 'plank_dark')  # pes das quatro quinas (os de tras no topo)
tL.r(1, 4, 1, 25, 'plank_light'); tL.outline()
A['table_l'] = put('table_l', tL)

# ---------------------------------------------------------------- 9. Estações
def box(c, x, y, w, d, h, top, face, tl=None, fd=None):
    """topo d linhas e face h linhas; contorno por dentro."""
    c.r(x, y, w, d, top); c.r(x, y, w, 1, tl or top); c.r(x, y, 1, d, tl or top)
    c.r(x, y + d, w, h, face)
    if fd: c.r(x, y + d + h - 2, w, 1, fd)
    c.frame(x, y, w, d + h, 'outline'); c.r(x + 1, y + d, w - 2, 1, 'outline') if False else None

def bricks(c, x, y, w, h, line, off=0):
    for k in range(0, h, 4):
        if k: c.r(x, y + k - 1, w, 1, line)
    for k in range(0, h, 4):
        for xx in range(x + (off if (k // 4) % 2 == 0 else off + 4), x + w, 8):
            for yy in range(y + k, min(y + k + 3, y + h)): c.p(xx, yy, line)

def finish(variants, name, front, side, face_rect, dark, extra=None):
    """grava _s, _l, _o (espelho do lado) e _n (costas: face escura com um risco a cada 4 px)."""
    A[f'{name}_s'] = put(f'{name}_s', front); A[f'{name}_l'] = put(f'{name}_l', side)
    A[f'{name}_o'] = put(f'{name}_o', side.mirror())
    n = front.copy(); x, y, w, h = face_rect
    n.r(x, y, w, h, dark)
    for yy in range(y + 3, y + h, 4): n.r(x, yy, w, 1, 'outline')
    A[f'{name}_n'] = put(f'{name}_n', n)

def forge():
    def draw(view):
        c = C(32, 44)
        box(c, 0, 12, 32, 20, 12, 'wall_bare', 'wall_bare_shade')
        bricks(c, 1, 13, 30, 18, 'wall_bare_shade'); bricks(c, 1, 32, 30, 11, 'wall_res_shade')
        cx = 22 if view == 's' else 4
        c.r(cx, 3, 6, 15, 'wall_bare_shade'); c.r(cx, 0, 6, 3, 'wall_bare'); c.frame(cx, 0, 6, 18, 'outline')
        c.r(cx + 1, 1, 4, 1, 'wall_bare_shade') if False else None
        for yy in (7, 11, 15): c.r(cx + 1, yy, 4, 1, 'wall_res_shade')
        if view == 's':
            c.r(12, 34, 8, 6, 'forge_mouth'); c.frame(11, 33, 10, 8, 'outline'); c.r(13, 38, 6, 1, 'roof_tile_light')
        else:
            c.r(12, 35, 8, 4, 'pole'); [c.r(x, 35, 1, 4, 'gate') for x in (13, 15, 17, 19)]; c.frame(11, 34, 10, 6, 'outline')
        return c
    finish(None, 'forge', draw('s'), draw('l'), (12, 34, 8, 6), 'wall_res_shade')
forge()

def plants(c, cols, rows, x0, y0, cw, ch, shift_set=()):
    for j in range(rows):
        for i in range(cols):
            px, py = x0 + i * cw + (cw - 6) // 2, y0 + j * ch + (ch - 6) // 2
            sh = 1 if (i + j) % 2 == 0 and shift_set else 0
            shape = ['..gg..', '.gGGg.', 'gGgGGg', 'gGGgGd', '.dGGd.', '..dd..']
            top, bot = shape[:3], shape[3:]
            leg = {'g': 'grass_light', 'G': 'grass', 'd': 'grass_dark'}
            c.rows(top, px + sh, py, leg); c.rows(bot, px, py + 3, leg)
def garden(b=False):
    def draw(view):
        w, d = (32, 48) if view == 's' else (48, 32)
        c = C(w, d + 4)
        c.r(0, 0, w, d + 4, 'plank_dark'); c.r(2, 2, w - 4, d - 4, 'dirt_dark')
        c.r(0, d, w, 4, 'plank'); c.r(0, d, w, 1, 'plank_light'); c.r(0, d + 3, w, 1, 'plank_dark')
        cols, rows = (2, 3) if view == 's' else (3, 2)
        plants(c, cols, rows, 2, 2, (w - 4) // cols, (d - 4) // rows, shift_set=(1,) if b else ())
        c.inline(); return c
    nm = 'garden_b' if b else 'garden'
    s, l = draw('s'), draw('l')
    A[f'{nm}_s'] = put(f'{nm}_s', s); A[f'{nm}_l'] = put(f'{nm}_l', l); A[f'{nm}_o'] = put(f'{nm}_o', l.mirror())
    n = s.copy(); n.r(1, 49, 30, 2, 'plank_dark'); n.r(1, 50, 30, 1, 'outline'); A[f'{nm}_n'] = put(f'{nm}_n', n)
garden(); garden(True)

def circle(c, cx, cy, r, col, hi=None, sh=None):
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            if (x - cx + .5) ** 2 + (y - cy + .5) ** 2 <= r * r:
                col_ = col
                if hi and x - cx + y - cy < -r * .7: col_ = hi
                if sh and x - cx + y - cy > r * .7: col_ = sh
                c.p(x, y, col_)
def still():
    def draw(view):
        c = C(32, 44)
        c.r(2, 30, 20, 13, 'pole'); c.r(2, 30, 20, 2, 'gate'); c.r(2, 40, 20, 3, 'gate_dark')
        c.frame(2, 30, 20, 13, 'outline'); c.r(8, 36, 8, 3, 'outline'); c.r(9, 37, 6, 1, 'roof_tile_light')
        circle(c, 12, 22, 8, 'roof_tile', 'roof_tile_light', 'roof_tile_dark')
        circ = C(32, 44)
        if view == 's':
            c.r(18, 14, 8, 2, 'roof_tile'); c.r(18, 14, 8, 1, 'roof_tile_light'); c.r(25, 14, 2, 14, 'roof_tile'); c.r(25, 27, 2, 3, 'roof_tile_dark')
            c.r(23, 34, 6, 8, 'fence'); c.r(23, 34, 6, 1, 'fence_dark'); c.r(28, 34, 1, 8, 'fence_dark'); c.frame(23, 34, 6, 8, 'outline')
            c.r(24, 31, 1, 1, 'window_off') if False else None
        else:
            c.r(10, 5, 4, 8, 'roof_tile'); c.r(9, 3, 6, 3, 'roof_tile_light'); c.r(15, 3, 1, 3, 'roof_tile_dark')
            c.r(2 + 22, 36, 6, 6, 'fence'); c.frame(24, 35, 6, 7, 'outline')
        # contorno da caldeira e do cano
        for y in range(44):
            for x in range(32):
                if c.g[y][x] in (P['roof_tile'], P['roof_tile_light'], P['roof_tile_dark']):
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        if c.at(x + dx, y + dy) is None: c.g[y + dy][x + dx] = '_o'
        for y in range(44):
            for x in range(32):
                if c.g[y][x] == '_o': c.g[y][x] = O
        return c
    finish(None, 'still', draw('s'), draw('l'), (4, 31, 16, 11), 'gate_dark')
still()

def cellar():
    def draw(view, n=False):
        c = C(32, 40)
        c.r(1, 30, 30, 4, 'plank_dark'); c.r(1, 30, 30, 1, 'plank'); c.r(3, 34, 4, 6, 'plank_dark'); c.r(25, 34, 4, 6, 'plank_dark')
        c.frame(1, 30, 30, 4, 'outline'); c.frame(3, 34, 4, 6, 'outline'); c.frame(25, 34, 4, 6, 'outline')
        xs = (2, 18) if view == 's' else (10, 10)
        ys = (0, 0) if view == 's' else (0, 11)
        for k, x in enumerate(xs if view == 's' else (10,)):
            y0 = 2
            c.r(x + 1, y0, 12, 20, 'plank_dark'); c.r(x + 1, y0, 12, 1, 'plank'); c.r(x + 1, y0, 2, 20, 'plank')
            h = 28 if n else 20
            if n: c.r(x + 1, y0, 12, h, 'plank_dark'); c.r(x + 1, y0, 12, 1, 'plank'); c.r(x + 1, y0, 2, h, 'plank')
            c.r(x + 1, y0 + 5, 12, 1, 'gate'); c.r(x + 1, y0 + (21 if n else 15), 12, 1, 'gate')
            c.frame(x + 1, y0, 12, h, 'outline')
            if n: continue
            circle(c, x + 7, 24, 6, 'plank', 'plank_light', 'plank_dark')
            for yy in range(18, 30):
                for xx in range(x + 1, x + 13):
                    if c.g[yy][xx] == P['plank'] and (xx - x - 7 + .5) ** 2 + (yy - 24 + .5) ** 2 > 28 and False: pass
            c.frame(x + 1, 18, 12, 12, '_') if False else None
            for a in range(360):
                import math
                xx = int(round(x + 7 + 6 * math.cos(math.radians(a)) - .5)); yy = int(round(24 + 6 * math.sin(math.radians(a)) - .5))
                if 0 <= xx < 32 and 0 <= yy < 40: c.g[yy][xx] = P['gate']
            c.r(x + 5, 23, 4, 2, 'plank_dark')
        return c
    finish(None, 'cellar', draw('s'), draw('l'), (3, 31, 26, 2), 'plank_dark')
    nn = draw('s', True); nn.r(3, 31, 26, 2, 'plank_dark'); A['cellar_n'] = put('cellar_n', nn)
cellar()

def archive():
    def draw(view):
        c = C(32, 44)
        box(c, 0, 12, 32, 20, 12, 'roof_metal_light', 'roof_metal')
        c.r(1, 13, 30, 18, 'roof_metal_light'); c.r(1, 32, 30, 11, 'roof_metal_dark')
        if view == 's':
            for row in (0, 1):
                for col in range(3):
                    x, y = 2 + col * 10, 33 + row * 5
                    c.r(x, y, 8, 4, 'roof_metal'); c.frame(x, y, 8, 4, 'roof_metal') if False else None
                    c.r(x, y, 8, 1, 'roof_metal_light'); c.r(x + 3, y + 2, 2, 1, 'pole_head')
            x, y = 12, 33                                              # gaveta aberta com 3 fichas
            c.r(x, y, 8, 4, 'window_off')
            for i in range(3): c.r(x + 1 + i * 2 + (i), y, 2, 4, 'flower_white') if False else c.r(x + 1 + i * 2, y, 1 if False else 2, 3 + (i % 2), 'flower_white')
            c.r(x, y + 3, 8, 1, 'roof_metal')
            for yy in range(14, 30, 4): c.r(4, yy, 10, 1, 'roof_metal') if False else None
        else:
            c.r(8, 34, 8, 6, 'roof_metal'); c.frame(8, 34, 8, 6, 'roof_metal_dark'); c.r(10, 36, 4, 2, 'flower_white')
            for yy in (14, 18, 22, 26): c.r(2, yy, 28, 1, 'roof_metal')
        c.frame(0, 12, 32, 32, 'outline'); return c
    finish(None, 'archive', draw('s'), draw('l'), (2, 33, 28, 9), 'roof_metal_dark')
archive()

def sealworks(b=False):
    def draw(view):
        dy = 2 if b else 0
        c = C(32, 42)
        c.r(2, 30, 28, 4, 'gate'); c.r(2, 34, 28, 8, 'gate_dark'); c.r(2, 30, 28, 1, 'pole_head'); c.frame(2, 30, 28, 12, 'outline')
        if view == 's':
            for x in (5, 23): c.r(x, 8 + dy, 4, 22 - dy, 'gate'); c.r(x + 3, 8 + dy, 1, 22 - dy, 'gate_dark'); c.frame(x, 8 + dy, 4, 22 - dy, 'outline')
            c.r(3, 6 + dy, 26, 5, 'gate'); c.r(3, 6 + dy, 26, 1, 'pole_head'); c.r(3, 10 + dy, 26, 1, 'gate_dark'); c.frame(3, 6 + dy, 26, 5, 'outline')
        else:
            c.r(12, 8 + dy, 8, 22 - dy, 'gate'); c.r(18, 8 + dy, 2, 22 - dy, 'gate_dark'); c.frame(12, 8 + dy, 8, 22 - dy, 'outline')
            c.r(10, 6 + dy, 12, 5, 'gate'); c.r(10, 6 + dy, 12, 1, 'pole_head'); c.frame(10, 6 + dy, 12, 5, 'outline')
        # parafuso e volante de 8 px no topo
        c.r(15, 11 + dy, 2, 12, 'pole'); c.r(15, 11 + dy, 1, 12, 'gate')
        if view == 's':
            circle(c, 16, 3 + dy, 4, 'pole_head', None, 'gate'); c.r(15, 2 + dy, 2, 2, 'outline')
        else:
            c.r(15, 0 + dy, 2, 8, 'pole_head'); c.frame(14, dy, 4, 8, 'outline'); c.r(15, 1 + dy, 2, 6, 'pole_head')
        c.r(13, 23, 6, 1, 'gate_dark')
        circle(c, 16, 28, 2, 'home_veil'); c.r(14, 26, 5, 5, None)
        c.r(14, 26, 5, 5, 'home_veil'); c.p(14, 26, None); c.p(18, 26, None); c.p(14, 30, None); c.p(18, 30, None)
        c.p(15, 27, 'home_veil_light'); c.p(16, 27, 'home_veil_light')
        return c
    nm = 'sealworks_b' if b else 'sealworks'
    s, l = draw('s'), draw('l')
    A[f'{nm}_s'] = put(f'{nm}_s', s); A[f'{nm}_l'] = put(f'{nm}_l', l); A[f'{nm}_o'] = put(f'{nm}_o', l.mirror())
    n = s.copy(); n.r(3, 35, 26, 6, 'outline') if False else n.r(3, 35, 26, 6, 'gate_dark')
    for yy in range(38, 41, 4): n.r(3, yy, 26, 1, 'outline')
    A[f'{nm}_n'] = put(f'{nm}_n', n)
sealworks(); sealworks(True)

def workbench():
    def draw(view):
        w, d = (32, 16) if view == 's' else (16, 32)
        c = C(w, d + 12)
        c.r(0, 0, w, d, 'plank'); c.r(0, 0, w, 1, 'plank_light'); c.r(0, 0, 1, d, 'plank_light')
        for k in range(4, d, 4): c.r(0, k, w, 1, 'plank_dark')
        c.r(0, d, w, 3, 'plank_dark')
        xs = (2, 18) if view == 's' else (2,)
        for x in xs:
            c.r(x, d + 3, 12, 9, 'plank'); c.r(x + 8, d + 3, 4, 9, 'plank_dark'); c.frame(x, d + 3, 12, 9, 'outline')
            c.r(x + 1, d + 7, 10, 1, 'plank_dark')
        c.frame(0, 0, w, d + 3, 'outline')
        for a in range(0, 360, 10):
            import math
            c.p(int(round(10 + 3 * math.cos(math.radians(a)))), int(round(8 + 3 * math.sin(math.radians(a)) + (0 if view == 's' else 4))), 'flower_white')
        fx = 21 if view == 's' else 7
        c.r(fx, 4 if view == 's' else 6, 3, 5, 'fence'); c.r(fx, 4 if view == 's' else 6, 3, 1, 'fence_dark')
        return c
    finish(None, 'workbench', draw('s'), draw('l'), (3, 20, 8, 6), 'plank_dark')
workbench()

def chest():
    c = C(16, 18)
    for y, (a, b) in enumerate([(4, 11), (2, 13), (1, 14), (1, 14), (1, 14)], start=1):
        c.r(a, y, b - a + 1, 1, 'plank_light')
    c.r(1, 6, 14, 11, 'plank'); c.r(1, 6, 14, 1, 'plank_light'); c.r(12, 7, 3, 10, 'plank_dark'); c.r(1, 16, 14, 1, 'plank_dark')
    c.r(1, 6, 14, 1, 'plank_dark')
    for x in (3, 11): c.r(x, 1 if False else 2, 2, 15, 'gate')
    c.p(3, 2, None); c.p(4, 2, None) if False else None
    c.r(7, 6, 2, 3, 'pole_head')
    c.outline(); return c
ch = chest()
for k in ('s', 'n'): A[f'chest_{k}'] = put(f'chest_{k}', ch)
chl = ch.copy(); A['chest_l'] = put('chest_l', chl); A['chest_o'] = put('chest_o', chl.mirror())
nb = ch.copy(); nb.r(7, 6, 2, 3, 'plank_dark'); nb.r(1, 10, 14, 1, 'outline')
A['chest_n'] = put('chest_n', nb)

def shelf():
    def draw(view):
        w, d = (32, 16) if view == 's' else (16, 32)
        c = C(w, d + 18)
        c.r(0, 0, w, d, 'plank'); c.r(0, 0, w, 1, 'plank_light'); c.r(0, 0, 1, d, 'plank_light')
        if view == 's':
            for cx in (0, 16):
                for cy in (16, 25):
                    c.r(cx, cy, 16, 9, 'plank'); c.r(cx + 1, cy + 1, 14, 7, 'plank_dark'); c.frame(cx, cy, 16, 9, 'outline')
            # objetos do ícone: livros, frasco, planta
            for x, col in ((2, 'flower_white'), (4, 'roof_tile'), (6, 'sign_blue'), (8, 'flower_yellow')): c.r(x, 18, 2, 6, col)
            c.r(19, 19, 3, 5, 'fence'); c.r(24, 22, 5, 2, 'flower_white'); c.r(26, 19, 2, 3, 'grass'); c.r(25, 20, 1, 2, 'grass_light')
            c.r(3, 28, 4, 4, 'flower_white'); c.r(9, 28, 4, 4, 'rug'); c.r(20, 28, 4, 4, 'roof_tile'); c.r(26, 27, 3, 5, 'fence')
        else:
            c.r(0, d, 16, 18, 'plank'); c.r(1, d + 1, 14, 16, 'plank_dark'); c.frame(0, d, 16, 18, 'outline')
            for yy in (d + 6, d + 12): c.r(1, yy, 14, 1, 'outline'); c.r(1, yy + 1, 14, 1, 'plank')
        c.frame(0, 0, w, d + 1, 'outline'); return c
    finish(None, 'shelf', draw('s'), draw('l'), (2, 17, 28, 15), 'plank_dark')
shelf()

def sanctum():
    def draw(view):
        c = C(16, 28)
        art_ = ['....pppppppp....', '..pppppppppppp..', '.pppppppppppppp.', 'pppppppppppppppp']
        for y, (a, b) in enumerate([(5, 10), (3, 12), (2, 13), (1, 14)], start=1):
            c.r(a, y, b - a + 1, 1, 'plank')
        c.r(1, 5, 14, 22, 'plank'); c.r(1, 5, 2, 22, 'plank_light') if view == 's' else None
        c.r(13, 5, 2, 22, 'plank_dark')
        c.r(1, 24, 14, 3, 'plank_light'); c.r(1, 26, 14, 1, 'plank_dark')
        if view == 's':
            for y, (a, b) in enumerate([(6, 9), (4, 11), (3, 12)], start=3): c.r(a, y, b - a + 1, 1, 'plank_dark')
            c.r(3, 6, 10, 18, 'plank_dark')
            circle(c, 8, 15, 2, 'home_veil'); c.r(6, 13, 5, 5, None)
            c.r(6, 13, 5, 5, 'home_veil'); [c.p(x, y, None) for x, y in ((6, 13), (10, 13), (6, 17), (10, 17))]
            c.p(7, 14, 'home_veil_light'); c.p(8, 14, 'home_veil_light')
        else:
            for x in range(3, 14, 3): c.r(x, 8, 1, 15, 'plank_dark')
            c.r(1, 6, 2, 18, 'home_veil'); c.r(1, 6, 1, 18, 'home_veil_light')  # frente: o lado esquerdo (o_ espelha)
        c.outline(); return c
    s, l = draw('s'), draw('l')
    A['sanctum_s'] = put('sanctum_s', s); A['sanctum_l'] = put('sanctum_l', l); A['sanctum_o'] = put('sanctum_o', l.mirror())
    n = s.copy(); n.r(3, 6, 10, 18, 'plank_dark'); n.r(3, 6, 10, 1, 'plank_dark')
    for yy in range(9, 24, 4): n.r(3, yy, 10, 1, 'outline')
    A['sanctum_n'] = put('sanctum_n', n)
sanctum()

# ---------------------------------------------------------------- 10. Ícones 16 x 16
def icon_from(c, fit=14):
    """tira o contorno, recorta, reduz por vizinho mais próximo, centra e refaz o contorno."""
    g = c.copy()
    for y in range(g.h):
        for x in range(g.w):
            if g.g[y][x] == O: g.g[y][x] = None
    xs = [x for y in range(g.h) for x in range(g.w) if g.g[y][x]]; ys = [y for y in range(g.h) for x in range(g.w) if g.g[y][x]]
    box_ = (min(xs), min(ys), max(xs) + 1, max(ys) + 1)
    im = g.img().crop(box_)
    s = min(fit / im.width, fit / im.height)
    nw, nh = max(1, round(im.width * s)), max(1, round(im.height * s))
    im = im.resize((nw, nh), Image.NEAREST)
    out = C(16, 16); out.paste(fromimg(im), (16 - nw) // 2, (16 - nh) // 2); out.outline(); return out

# os ícones lot_* do jogo passaram a ser os de 24 px de tools/art/ui: estes ficam só em out/, para não passar por cima
def icon(name, c): A['icon_' + name] = put(name, c, OUT)
for nm, src in (('lot_floor_plank', A['floor_plank_h']), ('lot_floor_tile', A['floor_tile']), ('lot_rug', A['rug_h']),
                ('lot_chest', A['chest_s']), ('lot_candle', A['candle_on']), ('lot_picture', A['picture'])):
    icon(nm, icon_from(src, 14 if nm not in ('lot_picture',) else 12))

c = C(16, 16)                                    # parede
c.r(1, 3, 14, 4, 'lot_wall_top'); c.r(1, 3, 14, 1, 'lot_wall_top_light'); c.r(1, 7, 14, 6, 'lot_wall_face')
c.r(1, 10, 14, 1, 'lot_wall_face_dark'); c.r(5, 7, 1, 3, 'lot_wall_face_dark'); c.r(11, 11, 1, 2, 'lot_wall_face_dark'); c.r(1, 12, 14, 1, 'lot_wall_baseboard')
c.inline(); icon('lot_wall', c)
c = C(16, 16)                                    # porta
c.r(3, 1, 10, 14, 'lot_wall_top'); c.r(5, 3, 6, 12, 'plank'); c.r(9, 3, 2, 12, 'plank_dark'); c.p(9, 9, 'pole_head')
c.frame(3, 1, 10, 14, 'outline'); c.frame(4, 2, 8, 13, 'lot_wall_face_dark') if False else None
c.outline(); icon('lot_door', c)
c = C(16, 16)                                    # janela
c.r(2, 2, 12, 12, 'lot_wall_face'); c.frame(4, 4, 8, 8, 'lot_wall_top_light'); c.r(5, 5, 6, 6, 'window_on'); c.r(7, 7, 2, 2, 'window_core')
c.r(7, 5, 2, 6, 'window_on') if False else None; c.frame(2, 2, 12, 12, 'outline'); c.r(8, 5, 1, 6, 'lot_wall_top_light'); icon('lot_window', c)
c = C(16, 16)                                    # lampião
c.r(5, 13, 6, 2, 'pole'); c.r(7, 8, 2, 5, 'pole'); c.r(5, 2, 6, 6, 'pole'); c.r(4, 1, 8, 1, 'pole'); c.r(6, 3, 4, 4, 'window_on'); c.r(7, 4, 2, 2, 'window_core')
c.outline(); icon('lot_lamp', c)
c = C(16, 16)                                    # vaso
c.rows(['..lll.....', '.lmmmml...', 'lmmlmmmmd.', 'mmmmmmmmdd', '.mddmmdd..', '...dmd....'], 3, 1, {'l': 'canopy_light', 'm': 'canopy', 'd': 'canopy_dark'})
c.r(3, 8, 10, 1, 'roof_tile_light'); c.r(4, 9, 8, 5, 'roof_tile'); c.r(4, 9, 2, 5, 'roof_tile_light'); c.r(10, 9, 2, 5, 'roof_tile_dark'); c.r(4, 13, 8, 1, 'roof_tile_dark')
c.outline(); icon('lot_vase', c)
c = C(16, 16)                                    # mesa
c.r(1, 3, 14, 6, 'plank'); c.r(1, 3, 14, 1, 'plank_light'); c.r(1, 8, 14, 1, 'plank_dark'); c.r(2, 9, 3, 5, 'plank_dark'); c.r(11, 9, 3, 5, 'plank_dark')
c.outline(); icon('lot_table', c)
c = C(16, 16)                                    # bancada
c.r(1, 3, 14, 5, 'plank'); c.r(1, 3, 14, 1, 'plank_light'); c.r(1, 7, 14, 1, 'plank_dark'); c.r(2, 8, 5, 6, 'plank'); c.r(9, 8, 5, 6, 'plank'); c.r(5, 8, 2, 6, 'plank_dark'); c.r(12, 8, 2, 6, 'plank_dark')
for x, y in ((4, 4), (5, 4), (6, 4), (4, 5), (6, 5), (5, 5)): c.p(x, y, 'flower_white') if (x, y) != (5, 5) else None
c.r(10, 1, 2, 3, 'fence'); c.outline(); icon('lot_workbench', c)

LG = {'L': 'home_veil_light', 'V': 'home_veil', 'D': 'home_veil_dark', 'P': 'plank_light', 'p': 'plank', 'd': 'plank_dark', 'H': 'pole_head'}
TOOLS = {
'tool_move': ['................', '.......LL.......', '......LLVV......', '.....LLVVVV.....', '.......LV.......', '...L...LV...V...', '..LL...LV...VV..', '.LLLLLLLVVVVVVV.', '.VVVVVVVVVVVVVD.', '..VV...VD...VD..', '...V...VD...D...', '.......VD.......', '.....VVVVDD.....', '......VVDD......', '.......DD.......', '................'],
'tool_turn': ['................', '........L.......', '....LLLLLL......', '...LLVVVVVV.....', '..LLV...VV......', '..LV....V.......', '..LV........VV..', '..LV........VD..', '..LV........VD..', '..LV........VD..', '..VV........VD..', '..VVV......VDD..', '...VVVVVVVVDD...', '....VDDDDDDD....', '................', '................'],
'tool_remove': ['................', '.......LV.......', '.......LV.......', '.......LV.......', '....LLLLVVVV....', '.....LLVVVD.....', '......LVVD......', '.......VD.......', '.Pp..........pd.', '.Pp..........pd.', '.PPPPPPPPPPPPPd.', '.PpppppHHpppppd.', '.PpppppHHpppppd.', '.Pppppppppppppd.', '.dddddddddddddd.', '................'],
}
for nm, art in TOOLS.items():
    assert len(art) == 16 and all(len(r) == 16 for r in art), nm
    c = C(16, 16); c.rows(art, 0, 0, LG)
    put(nm, c.mirror() if nm == 'tool_turn' else c, LOT)  # Girar e anti-horario no jogo: seta espelhada

# ---------------------------------------------------------------- Folha de conferência (4x, dia e noite)
NIGHT = (0x14, 0x10, 0x33); EMIS = {P[k] for k in ('home_veil_light', 'home_veil', 'window_on', 'window_core', 'veil_spark', 'forge_mouth')}

def bg_tile(w, h, tile):
    c = C(w, h)
    for y in range(h):
        for x in range(w): c.g[y][x] = tile.g[y % tile.h][x % tile.w]
    return c

def build_scene():
    Wd, Hd = 290, 900
    s = bg_tile(Wd, Hd, fold); lab = []
    y = 3
    def L(t): nonlocal y; lab.append((4, y, t)); y += 8
    def row_h(ns, x0, yy, gap=3):
        for n in ns: s.paste(A[n], x0, yy); x0 += A[n].w + gap
        return x0
    L('1 degraus: vazio dobra tabua topo ladrilho | tapete')
    xs = 4
    for t in (void, fold, pl, W[10], tl):
        for yy in range(16):
            for xx in range(16):
                cc = t.g[yy % t.h][xx % t.w]
                s.g[y + yy][xs + xx] = cc if cc else P['fold']
        xs += 18
    for yy in range(16):
        for xx in range(48):
            s.g[y + yy][xs + xx] = A['floor_plank_h'].g[yy][xx % 16]
    s.paste(A['rug_h'], xs - 0, y - 8)
    y += 26
    L('4 tabua 4x4 | ladrilho 4x4 | borda')
    for j in range(4):
        for i in range(4):
            s.paste(A['floor_plank_h'], 4 + i * 16, y + j * 16); s.paste(A['floor_tile'], 76 + i * 16, y + j * 16)
    # ring de borda: vazio + borda em volta de um 3x3 de dobra (para ver a costura)
    bx, by = 160, y - 8
    for j in range(5):
        for i in range(5):
            if j in (0, 4) or i in (0, 4):
                n = {(0, 0): 'edge_corner_no', (4, 0): 'edge_corner_nl', (0, 4): 'edge_corner_so', (4, 4): 'edge_corner_sl'}.get((i, j))
                n = n or ('edge_n' if j == 0 else 'edge_s' if j == 4 else 'edge_o' if i == 0 else 'edge_l')
                s.paste(A[n], bx + i * 16, by + j * 16)
    y += 68
    L('5 paredes 00..15, "8" de teste')
    for m in range(16): s.paste(A[f'wall_{m:02d}'], 4 + m * 17, y)
    y += 30
    grid = [[6, 14, 12], [5, None, 5], [7, 10, 13], [5, None, 5], [3, 11, 9]]
    for j, rw in enumerate(grid):
        for i, m in enumerate(rw):
            if m is not None: s.paste(A[f'wall_{m:02d}'], 4 + i * 16, y + j * 16)
    xx = 64
    for n in ('door_h', 'door_h_open', 'door_v', 'door_v_open', 'window_h_off', 'window_h_on', 'window_v_off', 'window_v_on'): s.paste(A[n], xx, y + 4); xx += 17
    xx = 64
    for n in ('lamp_off', 'lamp_on', 'candle_off', 'candle_on', 'vase', 'picture', 'table_s', 'table_l'): s.paste(A[n], xx, y + 40); xx += A[n].w + 3
    y += 5 * 16 + 4
    L('7 veil_door | bus_stop | Conjurador 24px | aberturas | borda')
    bs = fromimg(Image.open(f'{MAP}/bus_stop.png'))
    s.paste(bs, 4, y + max(0, 24 - bs.h))
    s.paste(A['veil_door'], 4 + bs.w + 4, y)
    cj = C(12, 24); cj.r(3, 0, 6, 7, 'fold_light'); cj.r(1, 7, 10, 17, 'fold_light'); cj.inline()
    s.paste(cj, 4 + bs.w + 24, y)
    xx = 4 + bs.w + 42
    for n in ('veil_door_open_1', 'veil_door_open_2', 'veil_door_open_3'): s.paste(A[n], xx, y); xx += 18
    y += 28
    L('5 estacoes: ic.0.28 | s l o n')
    icons_ = {'forge': 'station_forge', 'garden': 'station_garden', 'still': 'station_still', 'cellar': 'station_cellar',
              'archive': 'station_archive', 'sealworks': 'station_sealworks', 'shelf': 'furniture_shelf', 'sanctum': 'furniture_sanctum'}
    for nm, ic in icons_.items():
        s.paste(fromimg(Image.open(f'{ICO}/{ic}.png')), 1, y)
        xx = 19
        for v in 'slon': s.paste(A[f'{nm}_{v}'], xx, y); xx += A[f'{nm}_{v}'].w + 3
        y += max(A[f'{nm}_s'].h, A[f'{nm}_l'].h) + 3
    nm_row = ['workbench', 'chest']
    for nm in nm_row:
        xx = 19
        for v in 'slon': s.paste(A[f'{nm}_{v}'], xx, y); xx += A[f'{nm}_{v}'].w + 3
        y += max(A[f'{nm}_s'].h, A[f'{nm}_l'].h) + 3
    L('icones lot_*')
    xx = 4
    for n in ('lot_floor_plank', 'lot_floor_tile', 'lot_rug', 'lot_chest', 'lot_candle', 'lot_picture', 'lot_wall', 'lot_door', 'lot_window', 'lot_lamp', 'lot_vase', 'lot_table', 'lot_workbench'):
        s.paste(A['icon_' + n], xx, y); xx += 17
    y += 20
    L('garden/sealworks quadros b')
    xx = 4
    for n in ('garden_b_s', 'sealworks_b_s', 'garden_b_l'): s.paste(A[n], xx, y); xx += A[n].w + 3
    y += 56
    return s, lab, y

def sheet():
    sc, lab, hh = build_scene()
    day = sc.img().crop((0, 0, 290, hh)).convert('RGBA')
    night = day.copy(); px = night.load(); dp = day.load()
    for y in range(night.height):
        for x in range(night.width):
            r, g, b, a = dp[x, y]
            hx = '%02x%02x%02x' % (r, g, b)
            if hx in EMIS: continue
            px[x, y] = tuple(round(v * .42 + n * .58) for v, n in zip((r, g, b), NIGHT)) + (255,)
    # halos: lampião e vela acesos, um brilho suave de window_on por cima
    ov = Image.new('RGBA', night.size, (0, 0, 0, 0)); d = ImageDraw.Draw(ov)
    for y in range(night.height):
        for x in range(night.width):
            if dp[x, y][:3] == (0xff, 0xd9, 0x8a) and 'lamp_on' or False: pass
    night = Image.alpha_composite(night, ov)
    # halo: ao redor dos pixels window_on (dos _on), raio 6 px
    halo = Image.new('RGBA', night.size, (0, 0, 0, 0)); hp = halo.load()
    pts = [(x, y) for y in range(day.height) for x in range(day.width) if dp[x, y][:3] == (0xff, 0xd9, 0x8a)]
    for (x0, y0) in pts[::3]:
        for y in range(y0 - 7, y0 + 8):
            for x in range(x0 - 7, x0 + 8):
                if 0 <= x < night.width and 0 <= y < night.height:
                    dd = ((x - x0) ** 2 + (y - y0) ** 2) ** .5
                    if dd < 7:
                        a = int(34 * (1 - dd / 7))
                        pr = hp[x, y]; hp[x, y] = (255, 217, 138, min(255, pr[3] + a))
    night = Image.alpha_composite(night, halo)
    # emissivos por cima de tudo
    n2 = night.load()
    for y in range(day.height):
        for x in range(day.width):
            r, g, b, a = dp[x, y]
            if '%02x%02x%02x' % (r, g, b) in EMIS: n2[x, y] = (r, g, b, 255)
    sheet_ = Image.new('RGBA', (day.width * 2 + 8, hh), (26, 20, 36, 255))
    sheet_.paste(day, (0, 0)); sheet_.paste(night, (day.width + 8, 0))
    sheet_ = sheet_.resize((sheet_.width * 4, sheet_.height * 4), Image.NEAREST)
    d = ImageDraw.Draw(sheet_)
    for (x, y, t) in lab:
        d.text((x * 4, y * 4), t, fill=(240, 238, 224, 255)); d.text(((x + day.width + 8) * 4, y * 4), t, fill=(240, 238, 224, 255))
    sheet_.save(f'{OUT}/folha.png')
    # cinza de dia: os cinco degraus
    lum = lambda h: round(.299 * int(h[0:2], 16) + .587 * int(h[2:4], 16) + .114 * int(h[4:6], 16))
    def avg(t):
        v = [lum(t.g[y][x]) for y in range(t.h) for x in range(t.w) if t.g[y][x]]; return sum(v) / len(v)
    print('luma media: vazio %.0f dobra %.0f tabua %.0f topo %.0f ladrilho %.0f tapete %.0f' % (
        avg(void), avg(fold), avg(pl), lum(P['lot_wall_top']), avg(tl), lum(P['rug'])))
sheet()

# ---------------------------------------------------------------- cores proibidas
bad = {'000000', '5fd3c6', 'ff7a45'}
found = []
for folder in (LOT, MAP, ICO):
    for f in os.listdir(folder):
        if f.endswith('.png') and (folder != MAP or f.startswith('veil_door')) and (folder != ICO or f.startswith('lot_')):
            im = Image.open(f'{folder}/{f}').convert('RGBA')
            for px in im.getdata():
                if px[3] and '%02x%02x%02x' % px[:3] in bad: found.append(f)
print('cores proibidas:', sorted(set(found)) or 'nenhuma')
print('sprites:', len(A))

# ---------------------------------------------------------------- M5: estações que faltam
# generator, pit, lapidary, relay, veilgarden, oldfurnace, fossil_table. Mesmo formato (_s _l _o _n, _o = espelho de _l),
# mas os PNG saem em tools/art/lot/out/ (quem copia para app/ é a thread principal). Depois de tudo, para não mexer no resto.
# Topo visto de cima + face da frente, luz de cima à esquerda. Madeira e metais com os tons menos saturados da direção 1.0.
P.update({'wd_l': '9a7a64', 'wd': '836552', 'wd_d': '6b5140', 'mt_l': 'b4c0c8', 'mt': '8a949e', 'mt_d': '5e6872',
          'gn_l': '6f9a6a', 'gn': '4e7a50', 'gn_d': '35583c', 'st_l': 'a8a092', 'st': '8c867a', 'st_d': '6e6658',
          'gem_l': '8ab4d0', 'gem': '4a7098', 'bone': 'e4ddc4', 'dry': 'a8894a'})
M5 = {}


def part(c, draw):
    """peça numa camada própria, contornada por dentro e colada."""
    p = C(c.w, c.h); draw(p); p.inline(); c.paste(p, 0, 0)


def blk(c, x, y, w, top, face, m):
    """caixa: topo claro, frente base, direita escura."""
    def d(p):
        p.r(x, y, w, top, m + '_l' if m != 'plank' else 'plank_light')
        base = m if m != 'plank' else 'plank'; dark = m + '_d' if m != 'plank' else 'plank_dark'
        p.r(x, y + top, w, face, base); p.r(x + w - 3, y + top, 3, face, dark); p.r(x, y + top + face - 2, w, 2, dark)
    part(c, d)


def generator(view):
    c = C(32, 40)
    blk(c, 2, 34, 28, 2, 4, 'mt')                                                     # trenó
    if view in 'sn':
        blk(c, 4, 18, 24, 6, 11, 'gn')
        for x in (7, 11, 15): c.r(x, 19, 2, 4, 'gn_d')
        blk(c, 22, 6, 5, 2, 12, 'mt')                                                 # escapamento
        c.r(21, 4, 7, 3, 'mt_d'); c.frame(21, 4, 7, 3, 'outline')
        if view == 's':
            circle(c, 11, 29, 4, 'mt_d'); circle(c, 11, 29, 2, 'mt_l')
            c.r(18, 26, 7, 6, 'window_off'); c.r(19, 27, 2, 2, 'window_on'); c.r(22, 27, 2, 2, 'grass'); c.r(19, 30, 5, 1, 'mt')
        else:
            for y in (26, 29, 32): c.r(7, y, 18, 1, 'outline')
    else:
        blk(c, 9, 14, 14, 10, 11, 'gn')
        blk(c, 13, 4, 5, 2, 10, 'mt'); c.r(12, 2, 7, 3, 'mt_d'); c.frame(12, 2, 7, 3, 'outline')
        circle(c, 16, 29, 4, 'mt_d'); circle(c, 16, 29, 2, 'mt_l'); c.r(10, 17, 8, 1, 'gn_d'); c.r(10, 20, 8, 1, 'gn_d')
    for x, y in ((3, 30), (2, 31), (2, 32), (2, 33), (3, 34)): c.p(x, y, 'outline')       # cabo
    return c


def pit(view):
    c = C(32, 40)
    def rim(p):
        p.r(1, 20, 30, 16, 'st'); p.r(1, 20, 30, 1, 'st_l'); p.r(1, 36, 30, 4, 'st_d'); p.r(1, 20, 1, 16, 'st_l')
    part(c, rim)
    c.r(5, 23, 22, 11, 'veil_void_dark'); c.frame(4, 22, 24, 13, 'outline'); c.r(5, 23, 22, 3, 'dirt_dark')
    for x in (8, 16, 24): c.p(x, 36, 'outline'); c.p(x, 37, 'outline'); c.p(x, 38, 'outline')
    for x, y in ((8, 29), (12, 31), (22, 28)): c.r(x, y, 3, 2, 'st_d'); c.p(x, y, 'st_l')
    c.p(13, 31, 'gem_l'); c.p(23, 28, 'window_on')
    if view == 'l':                                                                  # escada no buraco
        for x in (9, 14): c.r(x, 17, 1, 16, 'wd_l')
        for y in range(19, 33, 3): c.r(10, y, 4, 1, 'wd')
        blk(c, 20, 30, 9, 3, 5, 'wd'); c.r(22, 29, 5, 2, 'st'); c.p(23, 29, 'gem_l')   # caixote de minério
    else:                                                                            # sarilho
        for x in (3, 25): blk(c, x, 6, 4, 2, 18, 'wd')
        blk(c, 2, 5, 28, 2, 3, 'wd')
        def rope(p): p.r(8, 10, 16, 5, 'wd_d'); p.r(8, 10, 16, 1, 'wd_l'); p.r(13, 11, 6, 3, 'lane')
        part(c, rope)
        c.r(15, 15, 1, 8, 'lane'); blk(c, 12, 22, 8, 2, 5, 'mt')
        if view == 's':
            c.r(27, 12, 4, 1, 'mt_l'); c.r(30, 12, 1, 5, 'mt_l')                         # manivela
        else:
            for y in (30, 32): c.r(5, y, 22, 1, 'st_d')
    return c


def lapidary(view):
    c = C(32, 40) if view in 'sn' else C(16, 48)
    if view in 'sn':
        for x in (2, 26): blk(c, x, 28, 4, 1, 11, 'wd')
        blk(c, 0, 18, 32, 9, 6, 'wd')
        def wheel(p): circle(p, 10, 18, 7, 'st', 'st_l', 'st_d')
        part(c, wheel); c.r(9, 17, 2, 2, 'mt_d')
        for x, y, w in ((24, 12, 1), (23, 13, 3), (22, 14, 5), (23, 15, 3), (24, 16, 1)): c.r(x, y, w, 1, 'gem' if y > 14 else 'gem_l')
        c.p(23, 13, 'flower_white')
        for x, y in ((21, 14), (27, 14), (24, 11), (24, 17), (22, 12), (26, 12), (22, 16), (26, 16), (23, 12), (25, 12), (23, 16), (25, 16)): c.p(x, y, 'outline')
        for x, y in ((29, 17), (29, 16), (29, 15), (29, 14), (29, 13), (29, 12), (29, 11), (29, 10), (28, 9), (27, 8), (26, 7), (25, 7)): c.p(x, y, 'mt_l'); c.p(x + 1, y, 'outline')
        blk(c, 20, 6, 7, 2, 3, 'mt'); c.r(21, 11, 5, 1, 'window_on')                       # lâmpada
        if view == 's':
            c.r(7, 29, 9, 4, 'wd_d'); c.frame(6, 28, 11, 6, 'outline'); c.r(10, 30, 3, 1, 'mt_l')
    else:
        blk(c, 1, 14, 14, 26, 8, 'wd')
        def wheel(p): p.r(4, 14, 8, 13, 'st'); p.r(4, 14, 3, 13, 'st_l'); p.r(10, 14, 2, 13, 'st_d')
        part(c, wheel); c.r(7, 19, 2, 3, 'mt_d')
        for j, w in enumerate((1, 3, 5, 3, 1)): c.r(8 - w // 2, 31 + j, w, 1, 'gem_l' if j < 2 else 'gem')
        c.p(7, 32, 'flower_white')
        c.r(7, 6, 2, 8, 'mt'); c.frame(6, 5, 4, 10, 'outline'); blk(c, 4, 2, 9, 2, 4, 'mt'); c.r(6, 8, 5, 1, 'window_on')
    return c


def relay(view):
    c = C(32, 44)
    blk(c, 3, 40, 26, 1, 3, 'mt')
    x, w = (5, 22) if view in 'sn' else (9, 14)
    blk(c, x, 14, w, 8, 19, 'mt')
    c.r(15, 2, 2, 15, 'pole'); c.r(15, 2, 1, 15, 'pole_head')                             # antena
    for y, hw in ((4, 6), (8, 4)): c.r(16 - hw, y, hw * 2, 1, 'pole_head'); c.r(16 - hw, y + 1, hw * 2, 1, 'outline')
    c.r(14, 0, 4, 4, 'home_veil'); c.p(14, 0, 'home_veil_light'); c.frame(14, 0, 4, 4, 'outline'); c.p(15, 1, 'home_veil_light')
    if view == 's':
        c.r(8, 24, 16, 7, 'window_off'); c.frame(7, 23, 18, 9, 'outline')
        for i, k in enumerate(('window_on', 'grass', 'window_on', 'gem_l')): c.r(9 + i * 4, 25, 2, 2, k)
        c.r(9, 29, 14, 1, 'mt_d')
        for y in (35, 37): c.r(9, y, 14, 1, 'outline')
    elif view == 'l':
        c.r(12, 25, 8, 5, 'window_off'); c.frame(11, 24, 10, 7, 'outline'); c.r(13, 26, 2, 2, 'window_on'); c.r(17, 26, 2, 2, 'grass')
        for k, (px_, py) in enumerate(((23, 31), (24, 32), (25, 33), (26, 34), (26, 35), (26, 36), (27, 37), (28, 38), (29, 39))): c.p(px_, py, 'outline'); c.p(px_, py - 1, 'gem')
    else:
        for y in (26, 29, 32, 35): c.r(8, y, 16, 1, 'outline')
    return c


def veilgarden(view):
    w, d = (32, 40) if view in 'sn' else (48, 24)
    c = C(w, d + 12)
    def bed_(p):
        p.r(0, 8, w, d - 4, 'st'); p.r(0, 8, w, 1, 'st_l'); p.r(0, 8, 1, d - 4, 'st_l'); p.r(0, d + 4, w, 8, 'st_d')
    part(c, bed_)
    c.r(3, 11, w - 6, d - 10, 'dirt_dark'); c.frame(2, 10, w - 4, d - 8, 'home_veil')
    for x in range(7, w - 2, 8): c.r(x, d + 5, 1, 6, 'outline')
    spots = [(8, 16), (22, 14), (15, 24), (7, 34), (23, 32)] if view in 'sn' else [(8, 14), (22, 17), (36, 13), (15, 23), (41, 22)]
    for i, (x, y) in enumerate(spots):
        def plant(p, i=i, x=x, y=y):
            k = i % 3
            if k == 0:                                                               # ipê amarelo: copa verde com cachos
                p.r(x + 1, y, 2, 5, 'wd_d'); circle(p, x + 2, y - 3, 5, 'canopy', 'canopy_light', 'canopy_dark')
                for fx, fy in ((-1, -5), (3, -7), (4, -2), (0, -1)): p.r(x + fx, y + fy, 2, 2, 'flower_yellow')
            elif k == 1:                                                             # pena deitada em diagonal, com o cálamo
                p.rows(['.......ww.', '.....wwwlw', '....wwwlww', '...wwlww..', '..wwlww...', '..wlww....', '..lw......', '.l........', 'l.........'],
                       x - 2, y - 5, {'w': 'flower_white', 'l': 'lit_dark'})
            else:                                                                    # folha seca com nervura
                p.rows(['......oo.', '...oooodo', '..ooooddo', '.oooodooo', '.ooodoooo', '.oodooooo', '..dooooo.', '.d.oooo..', 'd........'],
                       x - 2, y - 5, {'o': 'dry', 'd': 'wd_d'})
        part(c, plant)
    for x, y in ((4, 20), (w - 6, 27), (w // 2, 12), (w - 8, 14)): c.p(x, y, 'home_veil_light'); c.p(x, y + 1, 'home_veil')
    if view == 'n':
        c.r(1, d + 5, w - 2, 6, 'st_d'); c.r(1, d + 8, w - 2, 1, 'outline')
    return c


def oldfurnace(view):
    c = C(32, 44)
    def dome(p):
        for j in range(20):
            half = int(round(15 * min(1, ((j + 2) / 14) ** .5)))
            p.r(16 - half, 12 + j, half * 2, 1, 'st_d' if j > 15 else 'st')
        p.r(1, 32, 30, 11, 'st_d')
    cx = {'s': 21, 'n': 5, 'l': 6}[view]
    blk(c, cx, 1, 7, 3, 18, 'st')
    part(c, dome)
    for x, y in ((7, 17), (8, 16), (9, 16), (6, 19), (10, 15), (11, 15), (6, 20)): c.p(x, y, 'st_l')
    for x0, y0, n in ((3, 26, 26), (2, 33, 28), (2, 38, 28)):
        c.r(x0, y0, n, 1, 'lot_wall_face_dark')
    for x, y in ((11, 23), (22, 21), (7, 29), (19, 30), (10, 35), (23, 35), (6, 40), (17, 40)): c.r(x, y, 1, 3, 'lot_wall_face_dark')
    for x, y in ((24, 17), (25, 18), (26, 18), (25, 19), (3, 41), (4, 41), (4, 40), (27, 41)): c.p(x, y, 'gn')
    if view == 's':
        for y, (a, b) in enumerate(((13, 19), (11, 21), (10, 22), (10, 22), (10, 22), (10, 22), (10, 22), (10, 22), (10, 22))):
            c.r(a - 1, 29 + y, b - a + 2, 1, 'outline'); c.r(a, 30 + y, b - a, 1, 'forge_mouth')
        c.r(12, 35, 8, 3, 'window_on'); c.r(14, 36, 4, 2, 'window_core'); c.r(10, 39, 12, 2, 'st_l'); c.frame(9, 38, 14, 4, 'outline')
    elif view == 'l':
        c.r(12, 32, 9, 6, 'veil_void_dark'); c.frame(11, 31, 11, 8, 'outline')
        for x in (14, 17): c.r(x, 32, 1, 6, 'mt_d')
        c.r(13, 36, 6, 2, 'forge_mouth')
    c.outline()
    return c


def fossil_table(view):
    c = C(32, 28) if view in 'sn' else C(16, 42)
    if view in 'sn':
        for x in (2, 26): blk(c, x, 18, 4, 1, 9, 'wd')
        blk(c, 0, 2, 32, 15, 5, 'wd')
        blk(c, 3, 4, 18, 9, 2, 'st')
        for x, y in ((8, 7), (9, 6), (10, 6), (11, 6), (12, 7), (13, 8), (12, 10), (11, 10), (10, 10), (9, 9), (9, 8), (10, 8), (11, 8)): c.p(x, y, 'bone')
        for x in (14, 16, 18): c.r(x, 7, 1, 4, 'bone')
        c.r(13, 9, 7, 1, 'bone')
        c.r(24, 5, 6, 2, 'bone'); c.p(24, 4, 'bone'); c.p(24, 7, 'bone'); c.p(29, 4, 'bone'); c.p(29, 7, 'bone'); c.r(24, 8, 6, 1, 'outline')
        c.r(23, 11, 5, 2, 'wd_d'); c.r(27, 11, 3, 2, 'lane')                                # pincel
        if view == 's': c.r(10, 18, 12, 3, 'wd_d'); c.r(14, 19, 4, 1, 'mt_l')
    else:
        blk(c, 1, 2, 14, 30, 8, 'wd'); c.r(2, 40, 3, 2, 'outline'); c.r(11, 40, 3, 2, 'outline')
        blk(c, 3, 6, 10, 17, 2, 'st')
        for x, y in ((6, 9), (7, 8), (8, 8), (9, 9), (10, 10), (9, 12), (8, 12), (7, 11), (7, 10), (8, 10)): c.p(x, y, 'bone')
        c.r(8, 14, 1, 7, 'bone')
        for y in (15, 17, 19): c.r(6, y, 5, 1, 'bone')
        c.r(4, 26, 8, 2, 'bone'); c.r(4, 25, 1, 4, 'bone'); c.r(11, 25, 1, 4, 'bone')
    return c


M5_NAMES = {'generator': generator, 'pit': pit, 'lapidary': lapidary, 'relay': relay, 'veilgarden': veilgarden,
            'oldfurnace': oldfurnace, 'fossil_table': fossil_table}
for nm, fn in M5_NAMES.items():
    s_, l_, n_ = fn('s'), fn('l'), fn('n')
    for v, im in (('s', s_), ('l', l_), ('o', l_.mirror()), ('n', n_)):
        M5[f'{nm}_{v}'] = im; im.save(f'{OUT}/{nm}_{v}.png')

# folha: dia e noite, sobre a dobra e a tábua do lote, 4x; embaixo, as frentes a 1x
os.makedirs(f'{ROOT}/docs/art/lancamento', exist_ok=True)
refs_ = [A['forge_s'], A['still_s'], A['workbench_s']]
rh_ = [max(M5[f'{n}_{v}'].h for v in 'slon') + 4 for n in M5_NAMES]
W5, H5 = 188, sum(rh_) + 56
day = bg_tile(W5, H5, fold)
for y in range(H5 // 2, H5):
    for x in range(W5): day.g[y][x] = A['floor_plank_h'].g[y % 16][x % 16]
y = 2
for nm, h in zip(M5_NAMES, rh_):
    x = 3
    for v in 'slon': day.paste(M5[f'{nm}_{v}'], x, y + h - 4 - M5[f'{nm}_{v}'].h); x += M5[f'{nm}_{v}'].w + 4
    y += h
x = 3
for r in refs_: day.paste(r, x, H5 - 2 - r.h); x += r.w + 4
di = day.img(); ni = Image.blend(di, Image.new('RGBA', di.size, NIGHT + (255,)), .55)
for yy in range(di.height):
    for xx in range(di.width):
        if '%02x%02x%02x' % di.getpixel((xx, yy))[:3] in EMIS: ni.putpixel((xx, yy), di.getpixel((xx, yy)))
m5 = Image.new('RGBA', (W5 * 2 + 4, H5), (26, 20, 36, 255)); m5.paste(di, (0, 0)); m5.paste(ni, (W5 + 4, 0))
one = Image.new('RGBA', (m5.width * 4, 60), '#' + P['plank'])
x = 4
for nm in M5_NAMES: one.alpha_composite(M5[f'{nm}_s'].img(), (x, 58 - M5[f'{nm}_s'].h)); x += M5[f'{nm}_s'].w + 6
big = m5.resize((m5.width * 4, m5.height * 4), Image.NEAREST)
out_ = Image.new('RGBA', (big.width, big.height + 60)); out_.paste(big, (0, 0)); out_.paste(one, (0, big.height))
out_.save(f'{ROOT}/docs/art/lancamento/m5-casa.png')
for n, im in M5.items():
    assert not bad & {h for row in im.g for h in row if h}, n
print('m5:', {n: f"s {M5[n + '_s'].w}x{M5[n + '_s'].h}, l {M5[n + '_l'].w}x{M5[n + '_l'].h}" for n in M5_NAMES})

# ---------------------------------------------------------------- M2: o Véu em volta do lote (void_veil) e as ilhotas
def veil_void():
    rnd_ = random.Random(2)
    base, glow = C(64, 64), C(64, 64)
    for y in range(64):
        for x in range(64):
            v = (x // 2 * 5 + y // 2 * 11 + (x // 4 ^ y // 4) * 3) % 13               # trama, com período que fecha em 64
            base.g[y][x] = '2b2540' if v in (0, 4, 7) else '3a3450' if v == 2 and (x + y) % 2 else '231d36'
    for y in range(64):
        for x in range(64):
            if (x + y) % 8 == 0 and rnd_.random() >= .3: base.g[y][x] = '5a45b0'
    for x, y in rnd_.sample([(x, y) for y in range(64) for x in range(64)], 20):          # 0,5%
        base.g[y][x] = glow.g[y][x] = '9b7bff'
    return base, glow


def islet(w, h, seed):
    """lasca de chão à deriva: topo de grama, face de terra que afina para baixo."""
    rnd_ = random.Random(seed); c = C(w, h); top = max(4, h // 3)
    for y in range(1, top + 1):
        inset = 2 if y == 1 else 0 if 1 < y < top else 1
        for x in range(1 + inset, w - 1 - inset):
            c.g[y][x] = '8ab874' if y <= 2 and x < w // 2 else '5a8a4e' if y == top else '6fa05e'
    for x in range(1, w - 1):
        u = (x - 1) / (w - 3)
        depth = int((h - top - 2) * (1 - abs(2 * u - 1) ** 1.6)) + rnd_.choice((0, 0, 1))
        for y in range(top + 1, min(h - 1, top + 1 + max(1, depth))):
            c.g[y][x] = '5a4d52' if u < .55 else '3e3540'
    for x, y in ((w // 3, top + 2), (w * 2 // 3, top + 1)):
        if c.g[y][x]: c.g[y][x] = '3e3540' if c.g[y][x] == '5a4d52' else '5a4d52'
    c.outline(); return c


v_, g_ = veil_void()
v_.save(f'{LOT}/void_veil.png'); g_.save(f'{LOT}/void_veil_glow.png')
for n_, (w_, h_, seed_) in zip('abc', ((20, 16, 3), (16, 14, 5), (12, 12, 8))):
    islet(w_, h_, seed_).save(f'{LOT}/void_islet_{n_}.png')
