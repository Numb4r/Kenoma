"""Objetos de mapa do M6: Fenda (6 estados), entradas de dungeon, Mercador, Sentinela, armadilha, altares e círculo.
Roda da raiz do repo: tools/art/rodar.sh tools/art/map/veil/build.py
Saídas: app/assets/art/map/veil/*.png e a folha docs/art/lancamento/m6-mapa.png.
Cada PNG é uma tira horizontal; o _glow tem só os pixels que acendem, o _tint é cinza (o código multiplica pela cor do tipo)."""
import math, os
from PIL import Image, ImageDraw

ROOT = os.getcwd()
OUT = f'{ROOT}/app/assets/art/map/veil'
SHEET = f'{ROOT}/docs/art/lancamento'
os.makedirs(OUT, exist_ok=True); os.makedirs(SHEET, exist_ok=True)

O = '1a1424'
VEIL, VEIL_L = '9b7bff', 'c9b8ff'


def rgba(c, a=255): return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


class L:
    """Camada: {(x, y): hex}."""
    def __init__(s, w, h): s.w, s.h, s.g = w, h, {}
    def p(s, x, y, c):
        if 0 <= x < s.w and 0 <= y < s.h: s.g[(x, y)] = c
    def r(s, x, y, w, h, c):
        for j in range(h):
            for i in range(w): s.p(x + i, y + j, c)
    def line(s, x0, y0, x1, y1, c):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1): s.p(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), c)
    def e(s, cx, cy, rx, ry, c):
        for y in range(s.h):
            for x in range(s.w):
                if ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 <= 1: s.p(x, y, c)
    def rows(s, x, y, art, leg):
        for j, row in enumerate(art):
            for i, ch in enumerate(row):
                if ch != '.': s.p(x + i, y + j, leg[ch])
    def ring(s):
        """pixels vazios em volta (4 vizinhos)."""
        return {(x + dx, y + dy) for x, y in s.g for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))} - set(s.g)
    def add(s, part, outline=True):
        if outline:
            for x, y in part.ring(): part.p(x, y, O)
        s.g.update(part.g)
    def new(s): return L(s.w, s.h)
    def rect(s, x, y, w, h, c, outline=True):
        p = s.new(); p.r(x, y, w, h, c); s.add(p, outline)
    def img(s):
        im = Image.new('RGBA', (s.w, s.h), (0, 0, 0, 0))
        for (x, y), c in s.g.items(): im.putpixel((x, y), rgba(c))
        return im


def strip(frames):
    im = Image.new('RGBA', (sum(f.width for f in frames), frames[0].height), (0, 0, 0, 0)); x = 0
    for f in frames: im.paste(f, (x, 0)); x += f.width
    return im


OBJ = {}  # nome -> (largura do quadro, tira corpo, tira glow ou None, tira tint ou None)


def save(name, bodies, glows=None, tints=None):
    ims = [b if isinstance(b, Image.Image) else b.img() for b in bodies]
    body = strip(ims); body.save(f'{OUT}/{name}.png')
    g = t = None
    if glows: g = strip([x.img() for x in glows]); g.save(f'{OUT}/{name}_glow.png')
    if tints: t = strip([x.img() for x in tints]); t.save(f'{OUT}/{name}_tint.png')
    OBJ[name] = (ims[0].width, body, g, t)


# ================================================================ Fenda (48 x 48)
BORDER, LIGHT = VEIL, 'c8b4ff'
DEPTH = ('5b4aa6', '45378a', '32286a', '1b1230')


def spindle(w, h, cy=24, tilt=0.0, tooth=None, extra=0):
    """pixels de um fuso vertical centrado em x=24."""
    cells = set(); top = cy - h // 2
    for j in range(h):
        hw = max(.5, (w + extra) / 2 * math.sin(math.pi * (j + .5) / h) ** .8)
        if tooth is not None: hw += (1.6, 0, -1.2, 0)[(j + tooth) % 4] if 2 < j < h - 3 else 0
        cx = 24 + tilt * (h / 2 - j)
        for x in range(int(cx - hw + .5), int(cx + hw + .5)): cells.add((x, top + j))
    return cells


def erode(cells, n):
    for _ in range(n):
        cells = {(x, y) for x, y in cells if all((x + dx, y + dy) in cells for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
    return cells


def rip(body, glow, cells, border=BORDER, shift=0):
    """corpo do rasgo: borda, quatro degraus para dentro, contorno."""
    p = body.new()
    levels = [erode(cells, n) for n in range(6)]
    for c in cells: p.g[c] = border
    for n, lv in enumerate(levels[1:], 1):
        col = DEPTH[max(0, min(3, n - 1 + (shift if n > 1 else 0)))]
        for c in lv: p.g[c] = col
    for c in cells - levels[1]:
        glow.p(*c, border)
        if (c[0] + 1, c[1]) in cells and c[0] < 24 and c[1] < 24: p.g[c] = LIGHT; glow.p(*c, LIGHT)
    body.add(p)


def stitch(body, glow, cells, y, bright=False, open_=False, col=LIGHT):
    xs = [x for x, yy in cells if yy == y]
    if not xs: return
    a, b = min(xs), max(xs)
    ends = [a - 2, a - 1, b + 1, b + 2] if open_ else list(range(a - 2, b + 3))
    c = 'ffffff' if bright else col
    for x in ends:
        body.p(x, y, c if x < a or x > b or bright else '8a70d8')
        if x < a or x > b or bright: glow.p(x, y, c)
    for x in (a - 2, b + 2):
        for yy in (y - 1, y + 1): body.p(x, yy, c); glow.p(x, yy, c)


def tint_rim(tint, cells, n):
    inner = erode(cells, 1)
    for c in inner - erode(cells, 1 + n): tint.p(*c, 'ffffff' if c in inner - erode(cells, 2) else 'b0b0b0')


def rift(state):
    bodies, glows, tints = [], [], []
    for f in range(4):
        b, g, t = L(48, 48), L(48, 48), L(48, 48)
        if state == 'nascent':
            cells = spindle(8, 18, tilt=math.tan(math.radians(15)))
            rip(b, g, cells)
            stitch(b, g, cells, 20, open_=True); stitch(b, g, cells, 28, open_=True)
            front = 32 - f * 5
            for x, y in cells - erode(cells, 1):
                if y >= front - 4: b.p(x, y, LIGHT if y >= front else BORDER); g.p(x, y, LIGHT if y >= front else BORDER)
                else: g.g.pop((x, y), None); b.p(x, y, '5b4aa6')
            for y in {yy for _, yy in cells}:                                 # borda esquerda inteira
                x = min(x for x, yy in cells if yy == y); b.p(x, y, 'c9b8ff'); g.p(x, y, 'c9b8ff')
        elif state == 'stable':
            cells = spindle(12, 30)
            rip(b, g, cells, shift=f % 2)
            for i, y in enumerate((15, 21, 27, 33)): stitch(b, g, cells, y, bright=i == f)
        elif state == 'growing':
            cells = spindle(18, 36, extra=1 if f == 2 else 0)
            rip(b, g, cells); tint_rim(t, cells, 1)
            for i, (y, side, n) in enumerate(((13, -1, 6), (23, 1, 5), (34, -1, 4))):
                xs = [x for x, yy in cells if yy == y]; x = (min(xs) - 1) if side < 0 else (max(xs) + 1)
                sway = (0, 1, 0, -1)[(f + i) % 4]
                for k in range(1, n):
                    yy = y + (sway if k > n // 2 else 0) + k // 3
                    c = LIGHT if k == n - 1 else BORDER
                    b.p(x + side * k, yy, c); g.p(x + side * k, yy, c); b.p(x + side * k, yy + 1, O)
        elif state == 'unstable':
            cells = spindle(24, 40, tooth=f)
            rip(b, g, cells); tint_rim(t, cells, 2)
            for i, (y, side) in enumerate(((10, -1), (18, 1), (27, -1), (35, 1))):
                xs = [x for x, yy in cells if yy == y]; x = (min(xs) - 1) if side < 0 else (max(xs) + 1)
                for k in range(1, 6):
                    if k != 3: yy = y + (k if k > 3 else 0) - ((f + i) % 2 if k > 3 else 0); b.p(x + side * k, yy, BORDER); g.p(x + side * k, yy, BORDER); b.p(x + side * k, yy + 1, O)
            for x, y in (((22, 14), (27, 25), (21, 33)), ((26, 18), (20, 23), (25, 36)), ((23, 10), (28, 30), (19, 28)), ((25, 22), (22, 38), (27, 13)))[f]:
                b.p(x, y, 'e4d8ff'); g.p(x, y, 'e4d8ff'); b.p(x + 1, y, 'e4d8ff'); g.p(x + 1, y, 'e4d8ff')
        elif state == 'collapse':
            lens = spindle(24, 40)
            back = b.new()
            for c in lens: back.p(*c, '1e1830')
            b.add(back)
            for (lo, hi), (dx, dy) in zip(((0, 17), (18, 29), (30, 49)), (
                    ((-2, 0), (2, 0), (0, 0)), ((-1, 1), (2, 1), (-1, 0)), ((-1, 2), (1, 1), (0, -1)), ((0, 2), (0, 1), (0, 0)))[f]):
                piece = {(x + dx, y + dy) for x, y in lens if lo <= y - (x - 24) // 4 < hi} & erode(lens, 1)
                rip(b, g, piece, border='8a2f55', shift=1)
            tint_rim(t, lens, 1)
            for k, (x, y) in enumerate(((17, 12), (23, 8), (30, 14), (20, 17), (28, 9), (15, 20))):
                yy = y + 6 - ((f * 2 + k * 2) % 7)
                b.p(x, yy, '7a6a8a' if k % 2 else '9a8aaa'); b.p(x + 1, yy, '6a5a7a')
        else:  # scar
            line = L(48, 48); line.r(23, 12, 2, 28, '6a5a9a'); b.add(line)
            lit = (0, 2, 3, 5)[f]
            for i in range(6):
                y = 15 + i * 4
                c = 'ece6ff' if i == lit else '6a5a9a'
                for x in (20, 21, 22, 25, 26, 27): b.p(x, y + (1 if x > 24 else 0), c)
                if i == lit:
                    for x in (20, 21, 22, 23, 24, 25, 26, 27): g.p(x, y + (1 if x > 24 else 0), c)
            res = L(48, 48); res.r(20, 43, 8, 1, '45378a'); res.r(22, 42, 4, 1, '6a5a9a'); res.r(18, 44, 3, 1, '32286a'); res.r(27, 44, 4, 1, '32286a'); b.add(res, False)
        bodies.append(b); glows.append(g); tints.append(t)
    save(f'rift_{state}', bodies, glows, tints if state in ('growing', 'unstable', 'collapse') else None)


for st in ('nascent', 'stable', 'growing', 'unstable', 'collapse', 'scar'): rift(st)


# ================================================================ Entradas de dungeon (32 x 40, chão em y=38)
def seam(b, g, x, y, w, f):
    """costura violeta na soleira: a única coisa que anima."""
    for i in range(w):
        yy = y + (i // 2) % 2
        c = (VEIL_L if i % 3 == 1 else VEIL) if f else ('5a45b0' if i % 3 != 1 else VEIL)
        b.p(x + i, yy, c); g.p(x + i, yy, c)
        if f and i % 4 == 2: b.p(x + i, yy - 1, VEIL); g.p(x + i, yy - 1, VEIL)


def d_urban(b, g):  # rampa de garagem descendo, porta de enrolar meio aberta e torta
    d, m, l, k = '3a3d46', '565a66', '7a7e8a', '22202c'
    b.rect(2, 9, 28, 5, l); b.rect(3, 14, 26, 24, m)
    b.rect(6, 17, 20, 21, k)
    p = b.new()
    for x in range(6, 26):
        bottom = 25 + (x - 6) // 5
        for y in range(17, bottom): p.p(x, y, d if (y - (x - 6) // 7) % 3 == 0 else l if (y - (x - 6) // 7) % 3 == 1 else m)
        p.p(x, bottom, l)
    b.add(p, False)
    for x in range(6, 26): b.p(x, 26 + (x - 6) // 5, O)
    for y in (33, 36):                                                        # rampa
        b.r(8 + (36 - y), y, 16 - 2 * (36 - y), 1, d)
    b.r(3, 14, 2, 24, l); b.r(27, 14, 2, 24, d); b.r(2, 9, 28, 1, '9a9ea8')


def d_green(b, g):  # tronco oco tombado, raízes em arco, folhas no topo
    wd, wl, lf, ld = '4a3020', '7a5230', '2b7a40', '1c4e30'
    p = b.new(); p.e(16, 25, 14, 13, wl); p.r(2, 25, 28, 13, wl); b.add(p)
    b.r(23, 18, 6, 20, wd); b.r(3, 22, 2, 14, '9a6e48')
    for x, y, n in ((7, 17, 8), (12, 14, 5), (21, 15, 9), (26, 22, 12), (5, 27, 9)): b.r(x, y, 1, n, wd)
    p = b.new(); p.e(16, 29, 8, 9, '120e16'); p.r(8, 29, 16, 9, '120e16'); b.add(p)
    for x0, y0, x1, y1 in ((8, 25, 1, 38), (9, 24, 5, 38), (23, 25, 30, 38), (22, 24, 26, 38)):
        p = b.new(); p.line(x0, y0, x1, y1, wl); p.line(x0 + 1, y0, x1 + 1, y1, wd); b.add(p)
    for cx, cy, rx, ry, c in ((8, 12, 6, 4, ld), (23, 13, 6, 4, ld), (15, 9, 7, 5, lf)):
        p = b.new(); p.e(cx, cy, rx, ry, c); b.add(p)
    for x, y in ((12, 6), (13, 6), (11, 8), (6, 10), (7, 10), (22, 11), (23, 11), (17, 8)): b.p(x, y, '45905a')


def d_water(b, g):  # boca de galeria de concreto, grade solta de um lado, lâmina d'água
    d, l, w, wd = '6a6678', '9c98a8', '2a62b8', '3f5878'
    p = b.new(); p.e(16, 23, 14, 12, l); p.r(2, 23, 28, 15, l); b.add(p)
    b.r(24, 20, 5, 18, d); b.r(2, 36, 28, 2, d)
    for x, y in ((9, 13), (16, 11), (23, 13), (4, 20), (27, 20)): b.r(x, y, 1, 3, d)
    p = b.new(); p.e(16, 25, 10, 9, '14101c'); p.r(6, 25, 20, 12, '14101c'); b.add(p)
    for x in (9, 13, 17): b.r(x, 18, 1, 16, d); b.p(x, 18, l)
    b.r(7, 23, 12, 1, d)
    p = b.new()
    for x0, y0, x1, y1 in ((20, 19, 28, 32), (23, 18, 31, 30), (20, 19, 23, 18), (24, 26, 27, 24), (28, 32, 31, 30)):
        p.line(x0, y0, x1, y1, l)
    b.add(p)
    b.rect(5, 33, 21, 4, wd)
    for x, y, n in ((6, 34, 6), (15, 35, 7), (9, 36, 3), (21, 33, 3)): b.r(x, y, n, 1, w)
    b.r(8, 33, 3, 1, 'b8dcea')


def d_residential(b, g):  # portão de ferro entreaberto num muro baixo, luz por baixo
    br, bl, fe, fl = '8a3c28', 'c0603c', '454f60', '717e90'
    for x in (1, 23):
        b.rect(x, 20, 8, 18, br); b.rect(x, 17, 8, 3, bl)
        for y in (24, 29, 34): b.r(x, y, 8, 1, '6a2e20')
        b.r(x + (3 if y else 0), 21, 1, 3, '6a2e20'); b.r(x + 5, 30, 1, 4, '6a2e20')
    b.rect(10, 15, 12, 20, '241c30', False)
    p = b.new()                                                                # folha fechada (esquerda)
    for x in (10, 13): p.r(x, 14, 2, 22, fe); p.p(x, 13, fl); p.r(x, 14, 1, 22, fl)
    p.r(10, 17, 6, 2, fe); p.r(10, 31, 6, 2, fe); b.add(p)
    p = b.new()                                                                # folha aberta (direita, em perspectiva)
    for x, y in ((18, 16), (21, 14)): p.r(x, y, 2, 21, fe); p.r(x, y, 1, 21, fl)
    p.line(18, 19, 22, 17, fe); p.line(18, 20, 22, 18, fe); p.line(18, 32, 22, 30, fe); p.line(18, 33, 22, 31, fe); b.add(p)
    b.r(10, 36, 12, 2, 'f2d15a'); b.r(12, 36, 8, 1, 'fff0b8'); g.r(10, 36, 12, 2, 'f2d15a'); g.r(12, 36, 8, 1, 'fff0b8')


def d_lit(b, g):  # porta de loja, meia vitrine acesa, toldo caído
    k, m, v, a = '2e2844', '4a4266', 'a9c8e6', '7a3b46'
    b.rect(2, 8, 28, 4, '6a6288'); b.rect(3, 12, 26, 26, m); b.r(27, 12, 2, 26, k)
    b.rect(6, 20, 9, 18, k)
    b.rect(18, 20, 9, 13, v); b.r(18, 27, 9, 6, k); b.r(22, 20, 1, 13, m); b.r(19, 21, 1, 5, 'fff0b8'); b.r(23, 21, 3, 1, 'fff0b8')
    g.r(18, 20, 9, 7, 'fff0b8'); g.r(22, 20, 1, 7, v)
    b.r(12, 29, 1, 2, v); b.r(8, 22, 5, 9, m); b.r(8, 22, 5, 1, '6a6288')
    p = b.new()
    for x in range(1, 31):
        top = 13 + max(0, x - 12) // 4
        for j in range(5 + (1 if (x // 3) % 2 == 0 else 0)): p.p(x, top + j, a if (x // 4) % 2 == 0 else 'c9c2b8')
        p.p(x, top, 'a0606a' if (x // 4) % 2 == 0 else 'ece6d8')
    b.add(p)


def d_sacred(b, g):  # arco de pedra em ogiva, duas velas no degrau, uma chama de cada lado fora do batente
    k, m, l, wax = '423e50', '6a6678', 'c9c4d2', 'c8a868'

    def ogive(x0, x1, apex, spring, c):
        p, half = b.new(), (x1 - x0) / 2
        h = spring - apex; r = (half * half + h * h) / (2 * half)
        for y in range(apex, 34):
            dy = max(0, spring - (y + .5))
            for x in range(x0, x1):
                if (x + .5 - (x0 + r)) ** 2 + dy * dy <= r * r and (x + .5 - (x1 - r)) ** 2 + dy * dy <= r * r: p.p(x, y, c)
        return p
    p = ogive(4, 28, 3, 19, l); b.add(p)
    b.r(23, 17, 4, 17, m); b.r(4, 30, 24, 1, m)
    for x0, y0, x1, y1 in ((16, 4, 16, 8), (8, 10, 11, 13), (24, 10, 21, 13), (4, 21, 7, 21), (24, 21, 27, 21), (4, 27, 7, 27), (24, 27, 27, 27)):
        b.line(x0, y0, x1, y1, m)
    b.add(ogive(8, 24, 9, 21, '14101c'))
    b.rect(2, 34, 28, 4, m); b.r(2, 34, 28, 1, l); b.r(2, 37, 28, 1, k)
    for x, h in ((4, 6), (26, 4)):
        b.rect(x, 34 - h, 2, h, wax); b.r(x, 34 - h, 1, h, 'fff6dc')
        b.rect(x, 31 - h, 2, 2, 'fff6dc'); g.r(x, 31 - h, 2, 2, 'fff6dc')
    for x in (1, 29):                                                          # tochas fora do batente
        b.rect(x, 18, 2, 3, k)
        b.rect(x, 16, 2, 2, 'ffd23a'); g.r(x, 16, 2, 2, 'ffd23a')


SEAM = {'urban': (9, 37, 14), 'green': (10, 36, 12), 'water': (9, 31, 14), 'residential': (11, 34, 10), 'lit': (6, 36, 10), 'sacred': (10, 32, 12)}
for biome, fn in (('urban', d_urban), ('green', d_green), ('water', d_water), ('residential', d_residential), ('lit', d_lit), ('sacred', d_sacred)):
    bodies, glows = [], []
    for f in range(2):
        b, g = L(32, 40), L(32, 40); fn(b, g); seam(b, g, *SEAM[biome], f); bodies.append(b); glows.append(g)
    save(f'dungeon_{biome}', bodies, glows)


# ================================================================ Mercador, Sentinela, armadilha, altares (32 x 40, base y=37)
def shaded(b, cx=16, w=14, cy=38):
    """sombra elíptica (w x 3) a 40% por baixo do corpo."""
    s = L(32, 40); s.e(cx, cy + .5, w / 2, 1.6, O)
    im = Image.new('RGBA', (32, 40), (0, 0, 0, 0))
    for x, y in s.g: im.putpixel((x, y), rgba(O, 102))
    im.alpha_composite(b.img()); return im


def merchant():
    bodies, glows = [], []
    pano = ('5a4a2e', '8c7444', 'c2a46a', 'e6cf9c')
    for f in range(4):
        b, g = L(32, 40), L(32, 40)
        dy = (0, -1, -1, 0)[f]; lx = (-1, 0, 1, 0)[f]
        # carga (atrás, passa do capuz): armação, duas trouxas, panela
        p = b.new()
        for x in (15, 26): p.r(x, 3 + dy, 2, 22, '7a5230')
        for y in (10, 18): p.r(15, y + dy, 13, 2, '7a5230')
        b.add(p)
        for cx, cy, rx, ry in ((21, 6, 6, 4.2), (22, 14, 5.5, 4)):
            p = b.new(); p.e(cx, cy + dy, rx, ry, '744424'); b.add(p)
            p = b.new(); p.e(cx - 1.5, cy - 1.5 + dy, rx * .5, ry * .45, 'a86a3a'); b.add(p, False)
            b.r(int(cx), int(cy - ry + 1) + dy, 1, int(2 * ry - 2), '482a1a')
        p = b.new(); p.r(23, 20 + dy, 6, 4, 'b8922e'); p.r(24, 24 + dy, 4, 1, 'b8922e'); p.r(23, 20 + dy, 6, 1, 'f2d15a'); p.r(24, 21 + dy, 1, 3, 'f2d15a'); b.add(p)
        # manto: x 9..22, y 8..34, barra em 3 farrapos
        p = b.new()
        for y in range(8, 32):
            if y < 12: a, z = 16 - (y - 7) - 1, 15 + (y - 7) + 1
            elif y < 16: a, z = 11, 20
            else: a, z = (10 if y < 24 else 9), (21 if y < 24 else 22)
            for x in range(a, z + 1):
                p.p(x, y + dy, pano[3] if x == a else pano[2] if x < a + 4 else pano[0] if x > z - 3 else pano[1])
        for i, x in enumerate((9, 14, 19)):
            n = 3 if (i + f) % 2 == 0 else 2
            for j in range(n):
                p.r(x + (j // 2), 32 + j + dy, 4 - j, 1, pano[1] if i < 2 else pano[0])
        b.add(p)
        p = b.new(); p.e(14.5, 15.5 + dy, 3.6, 4.2, '1e1830'); b.add(p, False)
        for x, y in ((10, 13), (11, 11), (12, 10), (13, 9)): b.p(x, y + dy, pano[3])
        b.line(17, 22 + dy, 16, 30 + dy, pano[0]); b.line(12, 24 + dy, 11, 31 + dy, pano[0])
        # vara por cima da cabeça até x 4 e lanterna em y 10..14
        p = b.new(); p.line(16, 3 + dy, 10, 2 + dy, '7a5230'); p.line(10, 2 + dy, 5 + max(0, lx), 4 + dy, '7a5230'); p.line(5 + lx, 4 + dy, 4 + lx, 8 + dy, '7a5230'); b.add(p)
        x = 2 + lx
        p = b.new(); p.r(x + 1, 9 + dy, 2, 1, '454f60'); p.r(x, 10 + dy, 4, 5, '454f60'); b.add(p)
        for q in (b, g): q.r(x + 1, 11 + dy, 2, 3, VEIL); q.r(x + 1, 12 + dy, 1, 1, 'ece6ff'); q.r(x + 2, 11 + dy, 1, 1, 'ece6ff')
        for yy in range(6, 20):                                              # halo da lanterna (raio 5), pontilhado
            for xx in range(0, 10):
                d = math.hypot(xx - (x + 1.5), yy - (12 + dy))
                if 3 < d <= 5 and (xx + yy) % 2 == 0: g.p(xx, yy, '5a45b0')
        bodies.append(shaded(b)); glows.append(g)
    save('merchant', bodies, glows)


merchant()

FERRO = ('e4ebf2', 'aab6c4', '717e90', '454f60')
FERRUGEM = ('f0a070', 'c46a3c', '8e4526', '5a2a1c')
PEDRA = ('c9c4d2', '9c98a8', '6a6678', '423e50')
PANO = ('e6cf9c', 'c2a46a', '8c7444', '5a4a2e')
GIZ = ('ffffff', 'ece6d8', 'c2b8a4', '8a8072')


def sentinel():
    bodies, glows = [], []
    for f in range(2):
        b, g = L(32, 40), L(32, 40)
        for x1, c in ((10, FERRO[1]), (22, FERRO[3]), (16, FERRO[2])):          # tripé, 12 px de vão
            p = b.new(); p.line(16, 27, x1, 37 if x1 != 16 else 36, c); p.line(17 if x1 > 16 else 15, 27, x1 + (1 if x1 > 16 else -1), 37, c) if x1 != 16 else None; b.add(p)
        p = b.new(); p.r(15, 11, 2, 18, FERRO[2]); p.r(15, 11, 1, 18, FERRO[1]); p.r(14, 26, 4, 2, FERRO[1]); b.add(p)
        p = b.new()                                                             # prato de sucata 10x6 inclinado
        for i in range(10):
            top = 8 - i // 3
            h = (3, 4, 5, 6, 6, 6, 6, 5, 4, 3)[i]
            for j in range(h): p.p(11 + i, top + (6 - h) // 2 + j, FERRUGEM[0] if j == 0 else FERRUGEM[1] if i < 5 else FERRUGEM[2])
        p.r(14, 8, 3, 2, FERRUGEM[3]); p.p(19, 7, FERRUGEM[0]); b.add(p)
        p = b.new(); p.r(14, 2, 4, 4, FERRO[3]); b.add(p)
        if f:
            for q in (b, g): q.r(15, 3, 2, 2, '5fd3c6'); q.p(15, 3, 'a5efe6')
        else: b.r(15, 3, 2, 2, '2e4a50')
        bodies.append(shaded(b)); glows.append(g)
    save('sentinel', bodies, glows)


sentinel()


def trap(full):
    b, g = L(32, 40), L(32, 40)
    ring = L(32, 40)
    for x in range(32):
        for y in range(40):
            d = ((x + .5 - 16) / 11) ** 2 + ((y + .5 - 33) / 4) ** 2
            if d <= 1 and ((x + .5 - 16) / 9.6) ** 2 + ((y + .5 - 33) / 2.9) ** 2 > 1:
                ring.p(x, y, GIZ[0] if y < 33 else GIZ[1])
    for x, y in ring.ring():
        if y > 33 and (x, y - 1) in ring.g: b.p(x, y, GIZ[3])
    b.add(ring, False)
    if not full:                                                                # duas garras de 5 px abertas para cima
        for side, x0 in ((-1, 13), (1, 18)):
            p = b.new()
            for dx, y in ((0, 32), (1, 31), (2, 30), (2, 29), (1, 28)):
                p.p(x0 + side * dx, y, VEIL); g.p(x0 + side * dx, y, VEIL)
                p.p(x0 + side * dx - side, y, VEIL) if y > 29 else None
            b.add(p)
    else:                                                                       # disco deitado sobre o anel, costura e emblema
        p = b.new(); p.r(15, 28, 2, 6, '744424'); p.r(15, 28, 1, 6, 'a86a3a'); b.add(p)
        p = b.new(); p.e(16, 29, 7, 3.4, '5a45b0'); b.add(p)
        p = b.new(); p.e(16, 28.4, 6, 2.6, VEIL); b.add(p, False)
        for x, y in ((11, 27), (13, 29), (16, 30), (19, 29), (21, 27)):
            for q in (b, g): q.p(x, y, VEIL_L); q.p(x, y - 1, VEIL_L) if x in (11, 21) else q.p(x + 1, y, VEIL_L)
        for x, y in ((15, 26), (16, 26), (14, 27), (17, 27), (15, 28), (16, 28)):
            for q in (b, g): q.p(x, y, 'ece6ff')
    save('trap_full' if full else 'trap_armed', [shaded(b, w=14)], [g])


trap(False); trap(True)

FITAS = (('7a3b46', 'a0606a'), ('4a6078', '6c8aa8'), ('8c7444', 'c2a46a'), ('35583c', '6f9a6a'))


def guardian(n):
    b, g = L(32, 40), L(32, 40)
    stones = [[(14, 4)], None]
    sizes = {1: [(14, 3), (10, 3)], 2: [(15, 4), (12, 3), (9, 3)], 3: [(16, 4), (13, 4), (11, 3), (8, 3)],
             4: [(17, 4), (15, 4), (13, 4), (11, 3), (8, 3)], 5: [(20, 4), (18, 4), (15, 4), (13, 3), (11, 3), (9, 3)]}[n]
    y = 38
    for i, (w, h) in enumerate(sizes):
        y -= h
        x = 16 - w // 2 + (0, 1, -1, 1, 0, 0)[i]
        p = b.new(); p.r(x, y + 1, w, h - 1, PEDRA[2]); p.r(x + 1, y, w - 2, 1, PEDRA[0]); p.r(x, y + 1, w - 3, h - 2, PEDRA[1]); p.r(x, y + 1, 2, 1, PEDRA[0]); p.r(x, y + h - 1, w, 1, PEDRA[3]); b.add(p)
    # tigela de barro
    p = b.new(); p.r(12, y - 3, 8, 1, 'e09070'); p.r(12, y - 2, 8, 1, 'b05a40'); p.r(13, y - 1, 6, 1, '8a4431'); p.r(14, y - 3, 4, 1, '5e3428'); b.add(p)
    bowl = y - 3
    fitas = {1: 0, 2: 1, 3: 2, 4: 3, 5: 4}[n]
    if fitas:
        half = sizes[0][0] // 2
        vx = min(27, 16 + half + 1)
        top = max(6, bowl - 4)
        p = b.new(); p.r(vx, top, 1, 38 - top, '7a5230'); b.add(p)
        for i in range(fitas):
            side = 1 if i % 2 == 0 else -1
            yy = top + i * 3 + (1 if i > 1 else 0)
            p = b.new()
            for k in range(1, 5):
                p.p(vx + side * k, yy + k // 2, FITAS[i][1]); p.p(vx + side * k, yy + k // 2 + 1, FITAS[i][0])
            b.add(p)
    if n >= 3:                                                                  # muda
        vx = 16 - sizes[0][0] // 2 - 2
        p = b.new(); p.r(vx, 34, 1, 4, '2c7048'); p.r(vx - 2, 33, 3, 2, '45905a'); p.p(vx + 1, 33, '6f9a6a'); b.add(p)
    if n >= 4:                                                                  # brasa (rampa de chama, sem laranja da Essência)
        art = ['.L.', '.ML', 'MLM', 'DMD']
        for q in (b, g): q.rows(14 if n < 5 else 15, bowl - 4, art, {'L': 'fff0b8', 'M': 'f0502e', 'D': 'a82e1c'})
        for x, yy in b.new().g: pass
    if n == 5:                                                                  # arco de galho
        pts = [(5, 30), (4, 20), (6, 9), (11, 3), (17, 2), (23, 5), (26, 10)]
        p = b.new()
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]): p.line(x0, y0, x1, y1, '7a5230')
        for x, yy in ((3, 17), (8, 5), (19, 1), (20, 1), (25, 7), (13, 3)): p.p(x, yy, '45905a'); p.p(x + 1, yy, '2c7048')
        p.line(6, 30, 6, 37, '7a5230'); p.line(5, 30, 5, 37, '7a5230')
        back = b.new(); back.add(p); back.g.update(b.g); b.g = back.g          # o arco fica atrás da pilha
    save(f'guardian_altar_{n}', [shaded(b, w=max(14, sizes[0][0]))], [g] if n >= 4 else None)


for n in range(1, 6): guardian(n)


# ================================================================ Altar efêmero (32 x 32) e círculo (48 x 24, 4 quadros)
def candle(b, x, base, h, g=None):
    p = b.new(); p.r(x, base - h, 3, h, 'ece6d8'); p.r(x, base - h, 1, h, 'ffffff'); p.r(x + 2, base - h, 1, h, 'c2b8a4'); b.add(p)
    b.p(x + 1, base - h - 1, '8a8072')


def altar():
    b = L(32, 32)
    p = b.new(); p.r(8, 24, 16, 1, PANO[0]); p.r(7, 25, 18, 2, PANO[1]); p.r(7, 27, 18, 1, PANO[2]); p.r(22, 25, 3, 3, PANO[2]); p.r(9, 27, 1, 2, PANO[3]); p.r(23, 27, 1, 2, PANO[3]); p.r(12, 25, 1, 3, PANO[2]); p.r(19, 25, 1, 3, PANO[2]); b.add(p)
    candle(b, 7, 25, 7); candle(b, 22, 25, 5); candle(b, 18, 22, 8)
    p = b.new(); p.r(12, 22, 8, 1, 'c9c4d2'); p.r(13, 23, 6, 2, '9c98a8'); p.r(17, 23, 2, 2, '6a6678'); b.add(p)   # objeto baixo
    b.r(14, 22, 3, 1, '423e50')
    save('altar', [b])


def ritual():
    bodies, glows = [], []
    for f in range(4):
        b, g = L(48, 24), L(48, 24)
        for y in range(24):
            for x in range(48):
                nx, ny = x + .5 - 24, y + .5 - 12
                ang = (math.degrees(math.atan2(ny * 2.2, nx)) + 360) % 360
                for rx, ry, c, gap in ((22, 10, GIZ[0], 50), (16, 7, GIZ[1], 95)):
                    if (nx / rx) ** 2 + (ny / ry) ** 2 <= 1 and (nx / (rx - 1.3)) ** 2 + (ny / (ry - 1.2)) ** 2 > 1:
                        if (ang + gap) % 90 > 7: b.p(x, y, c)          # falhas de ~2 px
                if (nx / 19) ** 2 + (ny / 8.5) ** 2 <= 1 and (nx / 17.9) ** 2 + (ny / 7.4) ** 2 > 1 and int(ang // 90) == f:
                    c = VEIL_L if (ang % 90) > 60 else VEIL
                    b.p(x, y, c); g.p(x, y, c)
        for x, y in b.ring():
            if (x, y - 1) in b.g: b.p(x, y, O)
        for x, y in ((8, 7), (38, 7), (8, 20), (38, 20)):
            candle(b, x, y, 4)
            for q in (b, g): q.p(x + 1, y - 5, 'fff0b8'); q.p(x + 1, y - 6, 'ffd98a')
        bodies.append(b); glows.append(g)
    save('ritual_circle', bodies, glows)


altar(); ritual()

# ================================================================ folha
GROUND = {'sidewalk': ('a3a7b3', '8e92a0', 'b6bac4'), 'grass': ('429658', '2f7446', '5fb26a')}


def ground(w, h, key):
    t = GROUND[key]; im = Image.new('RGBA', (w, h), rgba(t[0]))
    for y in range(h):
        for x in range(w):
            v = (x * 73 + y * 151 + (x ^ y) * 7) % 23
            if v < 2: im.putpixel((x, y), rgba(t[v + 1]))
    return im


def cell(name, night, key):
    w, body, glow, tint = OBJ[name]; h = body.height
    im = ground(w, h, key); im.alpha_composite(body.crop((0, 0, w, h)))
    if tint:                                                       # exemplo: tint multiplicado pela luz do tipo Água
        tt = tint.crop((0, 0, w, h)); px = tt.load()
        for y in range(h):
            for x in range(w):
                r, g_, b, a = px[x, y]
                if a: px[x, y] = (r * 0x4a // 255, g_ * 0x9c // 255, b, a)
        im.alpha_composite(tt)
    if night:
        im = Image.blend(im, Image.new('RGBA', im.size, rgba('141033')), .58)
        if glow:
            fr = 1 if name == 'sentinel' else 0
            im.alpha_composite(glow.crop((fr * w, 0, fr * w + w, h)))
    return im


names = list(OBJ)
CW = 4 * (48 + 96 + 8) + 48 + 96 + 8 + 192 + 8
half = (len(names) + 1) // 2
RH = 100
sheet = Image.new('RGBA', (CW * 2 + 16, RH * half), rgba('2a2438'))
d = ImageDraw.Draw(sheet)
for i, n in enumerate(names):
    ox = (i // half) * (CW + 16); oy = (i % half) * RH
    w, body, glow, tint = OBJ[n]; h = body.height
    x = ox
    for night in (False, True):
        for key in ('sidewalk', 'grass'):
            c = cell(n, night, key)
            bg = ground(152, 96, key)
            if night: bg = Image.blend(bg, Image.new('RGBA', bg.size, rgba('141033')), .58)
            bg.alpha_composite(c, (0, 96 - h)); bg.alpha_composite(c.resize((w * 2, h * 2), Image.NEAREST), (48 + 4, 96 - h * 2))
            sheet.paste(bg, (x, oy)); x += 152
    sil = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    sil.paste((0, 0, 0, 255), (0, 0), body.crop((0, 0, w, h)).getchannel('A').point(lambda a: 255 if a > 150 else 0))
    bg = Image.new('RGBA', (152, 96), rgba('b6bac4')); bg.alpha_composite(sil, (0, 96 - h)); bg.alpha_composite(sil.resize((w * 2, h * 2), Image.NEAREST), (52, 96 - h * 2))
    sheet.paste(bg, (x, oy)); x += 152
    fr = ground(max(192, body.width), h, 'sidewalk'); fr.alpha_composite(body)
    sheet.paste(fr, (x, oy + 96 - h))
    d.text((x + 2, oy + 2), n, fill=(240, 238, 224, 255))
sheet.save(f'{SHEET}/m6-mapa.png')
# prévia de conferência, fora do repo
if os.environ.get('PREVIEW'):
    cols = 4; tiles = []
    for n, (w, body, glow, tint) in OBJ.items():
        im = ground(body.width, body.height, 'sidewalk'); im.alpha_composite(body)
        tiles.append((n, im.resize((im.width * 4, im.height * 4), Image.NEAREST)))
    H_, x, y, rowh, pos = 0, 0, 0, 0, []
    for n, im in tiles:
        if x + im.width > 1700: x = 0; y += rowh + 14; rowh = 0
        pos.append((n, im, x, y)); x += im.width + 10; rowh = max(rowh, im.height)
    pv = Image.new('RGBA', (1700, y + rowh + 14), rgba('2a2438')); dd = ImageDraw.Draw(pv)
    for n, im, x, y in pos: pv.paste(im, (x, y + 12)); dd.text((x, y), n, fill=(255, 255, 255, 255))
    pv.save(os.environ['PREVIEW'])

bad = {(0, 0, 0), (0xff, 0x7a, 0x45)}
for n, (w, body, glow, tint) in OBJ.items():
    for im in (body, glow, tint):
        if im:
            cols_ = {p[:3] for p in im.getdata() if p[3]}
            assert not cols_ & bad, n
            assert (0x5f, 0xd3, 0xc6) not in cols_ or n == 'sentinel', n
    print(f'{n}: {body.width}x{body.height}' + (f' glow {glow.width}x{glow.height}' if glow else '') + (f' tint {tint.width}x{tint.height}' if tint else ''))


# ================================================================ Tráfego do Véu: visitantes (tiras de 2 quadros + _glow)
# side olha para a direita (o código espelha). `gl` = linha do chão: o contorno das rodas cai nela.
ACO = ('454f60', '717e90', 'aab6c4', 'e4ebf2')
PNEU, VIDRO, REFLEXO = '3a2f4a', '3b4a5e', '8e94a2'
MAD = ('3e3540', '5a4d52', '7a6b68', '9a8c84')
SACO = ('5a4a2e', '8c7444', 'c2a46a')
ESS, ESS_HALO = ('c2552b', 'ff7a45', 'ffb27a', 'ffe9c4'), '8a3a22'
FUN = ('2b2540', '3a3450', '56507a', '7a7498')
CORT = ('5e2848', '8a3b6b')
ESP = ('8a9dba', 'd3e2f4', 'f2f7ff')
VINHO = ('55293a', '7a3b46', '9a5560', 'b87a80')
OCRE, CORDA, VULTO = ('7c6436', 'a8894a'), 'c2a46a', '1e1830'
FRESTA, OLHO, HALO_V = (VEIL, VEIL_L), 'ece6ff', '5a45b0'


def both(b, g, x, y, c): b.p(x, y, c); g.p(x, y, c)


def halo(g, cells, col, r=4):
    """pontilhado em xadrez em volta das células, até r px."""
    for y in range(g.h):
        for x in range(g.w):
            if (x + y) % 2 == 0 and (x, y) not in g.g and (x, y) not in cells:
                d = min(math.hypot(x - cx, y - cy) for cx, cy in cells)
                if 1 < d <= r: g.p(x, y, col)


def shadow(b, cx, gl, w):
    s = b.new(); s.e(cx, gl + .5, w / 2, 1.6, O)
    im = Image.new('RGBA', (b.w, b.h), (0, 0, 0, 0))
    for c in s.g: im.putpixel(c, rgba(O, 102))
    im.alpha_composite(b.img()); return im


def wheel(b, cx, cy, f):
    """roda de carroça 9 px: aro de ferro, raios em + ou x."""
    p = b.new()
    for y in range(cy - 4, cy + 5):
        for x in range(cx - 4, cx + 5):
            d = math.hypot(x - cx, y - cy)
            if d <= 4.4:
                p.p(x, y, ACO[2] if d > 3.2 and y < cy - 2 else ACO[1] if d > 3.2 and y <= cy + 1 else ACO[0] if d > 3.2 else MAD[0])
    for k in range(1, 4):
        for dx, dy in (((1, 0), (-1, 0), (0, 1), (0, -1)) if f == 0 else ((1, 1), (-1, -1), (1, -1), (-1, 1))):
            if f == 0 or k < 3: p.p(cx + dx * k, cy + dy * k, MAD[3] if dy <= 0 else MAD[2])
    p.p(cx, cy, ACO[3]); b.add(p)


def saco(b, x, y, w, h):
    p = b.new(); p.r(x, y + 1, w, h - 1, SACO[1]); p.r(x + 1, y, w - 2, 1, SACO[2]); p.r(x, y + 1, 2, 2, SACO[2])
    p.r(x + w - 2, y + 2, 2, h - 2, SACO[0]); p.r(x + w // 2, y - 1, 2, 1, SACO[1]); p.r(x + w // 2 - 1, y + 2, 1, h - 3, SACO[0]); b.add(p)


def mound(b, g, cx, base, w):
    """monte de Pó: largura w, apoiado na linha base."""
    p = b.new(); cells = []
    for j in range(max(2, w // 2)):
        half = w / 2 - j
        for x in range(int(round(cx - half)), int(round(cx + half))):
            y = base - j
            c = ESS[0] if x >= cx + half - 2 else ESS[2] if x <= cx - half + 1 or j == w // 2 - 1 else ESS[1]
            if (x, y) == (int(cx) - 1, base - 1): c = ESS[3]
            if (x * 3 + y * 5) % 7 == 0: c = ESS[0]
            p.p(x, y, c); cells.append((x, y))
    b.add(p)
    for c in cells: g.p(*c, p.g[c])
    halo(g, cells, ESS_HALO, 3.5)


def hoof(b, g, x, y, lit):
    """ferradura 4x2 deitada no asfalto, aberta para trás."""
    for dx, dy, c in ((0, 0, 1), (1, 0, 2), (2, 0, 2), (3, 0, 1), (3, 1, 0), (0, 1, 0)):
        if lit: both(b, g, x + dx, y + dy, ESS[(1, 2, 3)[c]])
        elif (dx + dy) % 2 == 0: b.p(x + dx, y + dy, ESS_HALO)


def cart_side(f):
    b, g = L(48, 32), L(48, 32)
    saco(b, 13, 7, 7, 6); saco(b, 19, 8, 7, 5)
    p = b.new(); p.r(6, 9, 7, 4, MAD[1]); p.r(6, 9, 7, 1, MAD[3]); p.r(6, 11, 7, 1, ACO[1]); p.r(9, 10, 1, 3, MAD[0]); b.add(p)     # barril
    mound(b, g, 9.5, 8, 7)
    p = b.new(); p.r(6, 12, 20, 9, MAD[2])                                  # caixa: três planos, veio a cada 3 px
    p.r(6, 12, 20, 1, MAD[3]); p.r(6, 18, 20, 2, MAD[1]); p.r(6, 20, 20, 1, MAD[0])
    for x in range(8, 26, 3): p.r(x, 13, 1, 7, MAD[1]); p.r(x, 18, 1, 3, MAD[0])
    for x in (7, 23): p.r(x, 12, 1, 9, ACO[1]); p.p(x, 12, ACO[3]); p.r(x, 18, 1, 3, ACO[0])
    b.add(p)
    p = b.new(); p.r(26, 18, 8, 1, MAD[3]); p.r(26, 19, 8, 1, MAD[1]); b.add(p)   # varal
    wheel(b, 12, 21, f)
    p = b.new(); y = 15 + f                                                  # canga em U deitado, solta
    p.r(38, y, 5, 1, ACO[2]); p.p(38, y - 1, ACO[3]); p.r(42, y + 1, 2, 5, ACO[1]); p.r(38, y + 6, 5, 1, ACO[0]); p.p(38, y + 5, ACO[1]); b.add(p)
    for (x, hy), on in zip(((35, 23), (43, 23), (32, 25), (40, 25)), (f == 0, f == 1, f == 1, f == 0)): hoof(b, g, x, hy, on)
    gx, gy = 3, (23, 25)[f]
    both(b, g, gx, gy, ESS[1]); both(b, g, gx, gy - 1, ESS[0])
    return shadow(b, 17, 26, 26), g


def cart_wheel_end(b, x, f):
    """roda vista de topo: 2 px de largura, 9 de altura."""
    p = b.new(); p.r(x, 23, 2, 9, ACO[0]); p.r(x, 23, 2, 2, ACO[2]); p.r(x, 25, 1, 4, ACO[1])
    for y in range(24 + f, 31, 3): p.r(x, y, 2, 1, MAD[2])
    b.add(p)


def canga_topo(b, x, y, up):
    """canga pequena vista de frente/trás, aberta para o lado da caixa."""
    p = b.new()
    p.r(x, y if up else y + 3, 10, 1, ACO[2]); p.r(x, y + 1 if up else y + 2, 10, 1, ACO[1])
    for xx in (x, x + 8): p.r(xx, y + 2 if up else y, 2, 2, ACO[1]); p.p(xx, y + 2 if up else y, ACO[3])
    b.add(p)


def cart_box(b, top):
    """borda e interior (de cima) + tábua vertical (face): x 5..18, 16 linhas."""
    p = b.new(); p.r(5, top, 14, 16, MAD[0]); p.r(5, top, 14, 1, MAD[3]); p.r(5, top, 1, 9, MAD[3]); p.r(18, top + 1, 1, 8, MAD[1])
    for x in range(6, 18, 3): p.r(x, top + 2, 1, 7, MAD[1])
    p.r(5, top + 9, 14, 1, MAD[3]); p.r(5, top + 10, 14, 4, MAD[2]); p.r(5, top + 14, 14, 1, MAD[1])
    for x in range(7, 18, 3): p.r(x, top + 10, 1, 5, MAD[1])
    for x in (6, 17): p.r(x, top + 9, 1, 7, ACO[1]); p.p(x, top + 9, ACO[3])
    b.add(p)


def cart_up(f):
    b, g = L(24, 40), L(24, 40)
    for x in (8, 15): p = b.new(); p.r(x, 11, 1, 2, MAD[3]); b.add(p)        # varais, adiante
    canga_topo(b, 7, 3 + f, True)
    cart_wheel_end(b, 3, f); cart_wheel_end(b, 19, f)
    cart_box(b, 13)
    saco(b, 6, 14, 6, 6); saco(b, 13, 14, 5, 5)
    mound(b, g, 12, 21, 9)
    for (x, y), on in zip(((2, 6), (18, 6), (2, 10), (18, 10)), (f == 0, f == 1, f == 1, f == 0)): hoof(b, g, x, y, on)
    both(b, g, 12, (30, 33)[f], ESS[1]); both(b, g, 12, (29, 32)[f], ESS[0])
    return shadow(b, 12, 32, 20), g


def cart_down(f):
    b, g = L(24, 40), L(24, 40)
    cart_wheel_end(b, 3, f); cart_wheel_end(b, 19, f)
    cart_box(b, 13)
    saco(b, 6, 11, 6, 7); saco(b, 13, 12, 5, 6)
    mound(b, g, 12, 20, 7)
    for x in (8, 15): p = b.new(); p.r(x, 29, 1, 2, MAD[3]); b.add(p)        # varais; o vão do bicho entre eles
    canga_topo(b, 7, 34 + f, False)
    for (x, y), on in zip(((2, 34), (18, 34), (2, 38), (18, 38)), (f == 0, f == 1, f == 1, f == 0)): hoof(b, g, x, y, on)
    both(b, g, 3, (10, 14)[f], ESS[1])                                       # grão da traseira (ao fundo)
    return shadow(b, 12, 32, 20), g


def chama(b, g, x, y, f):
    """lanterna de carruagem 3x4 (x, y = canto da tampa)."""
    p = b.new(); p.p(x + 1, y, ACO[3]); p.r(x, y + 1, 3, 1, ACO[2]); p.r(x, y + 2, 3, 2, ESP[1]); p.r(x, y + 4, 3, 1, ACO[1])
    p.p(x + (1 if f == 0 else 0), y + 2, ESP[2]); p.p(x + 1, y + 3, ESP[2] if f else ESP[0]); b.add(p)
    cells = [(x + i, y + j) for i in range(3) for j in (2, 3)]
    for c in cells: g.p(*c, b.g[c])
    halo(g, cells, ESP[0], 3.5)


def nevoa(b, g, x0, x1, y, f):
    for j in range(3):
        for x in range(x0 + (j == 2) * 2, x1 - (j == 2) * 2):
            if (x + j + f) % 2 == 0: both(b, g, x, y + j, ESP[0])


def luz(p, g, x, y, w, h):
    p.r(x, y, w, h, ESP[1]); p.r(x, y + h - 1, w, 1, ESP[0]); g.r(x, y, w, h, ESP[1])


def cortina(p, g, x, y, w, f):
    """festão: panos presos em pontos, barra em curva suave; no quadro 2 a barra desce 1 px no meio do pano."""
    for i in range(w):
        k = min(i % 6, 6 - i % 6)                                             # 0 no ponto preso, 3 no meio
        n = (4, 3, 2, 2)[k] - (1 if f and k >= 2 else 0) + (f and k == 1)
        for j in range(n):
            p.p(x + i, y + j, CORT[1] if j == n - 1 and k else CORT[0]); g.g.pop((x + i, y + j), None)


def hearse_wheel(b, cx, cy):
    p = b.new(); p.r(cx - 2, cy - 2, 6, 4, PNEU); p.r(cx - 1, cy - 3, 4, 6, PNEU); p.r(cx, cy - 1, 2, 2, ACO[2]); p.p(cx, cy - 1, ACO[3]); b.add(p)


def hearse_side(f):
    b, g = L(44, 28), L(44, 28)
    nevoa(b, g, 2, 42, 22, f)
    p = b.new()
    p.r(5, 7, 26, 1, FUN[3]); p.r(4, 8, 28, 2, FUN[2])                      # teto reto
    p.r(4, 10, 28, 6, FUN[1])                                                # lateral
    for i, x in enumerate((30, 31, 32)): p.r(x, 10 + i * 2, 1 + (i > 0), 2, FUN[1])
    p.r(31, 14, 8, 1, FUN[3]); p.r(31, 15, 9, 3, FUN[1]); p.r(4, 17, 36, 1, FUN[1])   # capô curto
    p.r(4, 18, 36, 2, FUN[0])                                                # saia
    p.r(4, 16, 36, 1, ACO[2])                                                # friso
    for x, y in ((6, 10), (7, 10), (8, 11), (8, 12), (7, 13), (6, 13), (5, 14), (5, 15), (6, 15)): p.p(x, y, ACO[2])  # ferro em S
    p.r(9, 10, 1, 6, FUN[0]); p.r(33, 15, 1, 3, FUN[0]); p.r(36, 17, 3, 1, FUN[0])
    luz(p, g, 11, 10, 18, 5); p.r(29, 11, 2, 4, ESP[0]); g.r(29, 11, 2, 4, ESP[1])
    p.r(10, 9, 20, 1, FUN[3]); p.r(24, 10, 1, 5, FUN[2]); g.r(24, 10, 1, 5, CORT[0]); cortina(p, g, 11, 10, 13, f)
    for x, y in ((27, 10), (26, 11), (26, 12), (27, 13), (28, 12), (28, 11), (29, 13), (29, 14)):   # volante sozinho, de perfil
        p.p(x, y, FUN[0]); g.g.pop((x, y), None)
    p.r(2, 17, 2, 2, ACO[2]); p.r(40, 17, 2, 2, ACO[2]); p.p(39, 15, ACO[3])
    b.add(p)
    hearse_wheel(b, 10, 19); hearse_wheel(b, 32, 19)
    chama(b, g, 4, 2, f); chama(b, g, 28, 2, f)
    for x, y in ((0, 20), (1, 19), (1, 18)): both(b, g, x, y - f, ESP[0])     # fiapo atrás do para-choque
    return b.img(), g


def hearse_body(b):
    """teto visto de cima (nervuras) e a saia: x 5..19, linhas 9..29."""
    p = b.new(); p.r(5, 9, 15, 21, FUN[1]); p.r(5, 9, 15, 9, FUN[2]); p.r(6, 9, 13, 1, FUN[3]); p.r(5, 10, 1, 8, FUN[3])
    for x in (8, 12, 16): p.r(x, 11, 1, 6, FUN[1])
    p.r(5, 18, 15, 1, FUN[3]); p.r(5, 27, 15, 2, FUN[0])
    b.add(p)


def hearse_feet(b):
    for x in (5, 16): p = b.new(); p.r(x, 29, 4, 3, PNEU); p.p(x + 1, 29, ACO[1]); b.add(p)


def hearse_up(f):
    b, g = L(24, 40), L(24, 40)
    nevoa(b, g, 3, 22, 32, f)
    hearse_feet(b); hearse_body(b)
    p = b.new(); p.r(7, 19, 11, 9, FUN[2]); p.r(17, 19, 1, 9, FUN[0])
    luz(p, g, 8, 20, 8, 5); cortina(p, g, 8, 20, 7, f)
    p.p(16, 25, ACO[3]); p.r(5, 26, 15, 1, ACO[2])
    p.r(4, 28, 17, 2, ACO[1]); p.r(4, 28, 17, 1, ACO[2])
    b.add(p)
    chama(b, g, 4, 14, f); chama(b, g, 18, 14, f)
    for x, y in ((12, 33), (11, 34), (11, 35)): both(b, g, x, y - f, ESP[0])
    return b.img(), g


def hearse_down(f):
    b, g = L(24, 40), L(24, 40)
    nevoa(b, g, 3, 22, 32, f)
    hearse_feet(b); hearse_body(b)
    p = b.new()
    luz(p, g, 7, 17, 11, 6)
    for x in range(7, 18): p.p(x, 17, CORT[(x + 2 * f) % 4 < 2]); g.g.pop((x, 17), None)
    for x in (7, 17): p.r(x, 18, 1, 2, CORT[0]); g.g.pop((x, 18), None); g.g.pop((x, 19), None)
    escuro = [(x, y) for x in range(8, 17) for y in (21, 22)]                # banco corrido, encosto reto
    escuro += [(13, 18), (14, 18), (12, 19), (15, 19), (13, 20), (14, 20)]    # aro do volante
    for x, y in escuro: p.p(x, y, CORT[0] if y == 21 and x < 12 else FUN[0] if y < 21 or x == 12 else FUN[1]); g.g.pop((x, y), None)
    p.r(6, 23, 13, 1, FUN[3]); p.r(6, 24, 13, 1, FUN[2])                     # capô curto
    p.r(9, 25, 7, 4, ACO[0])
    for x in (9, 11, 13, 15): p.r(x, 25, 1, 4, ACO[2]); p.p(x, 25, ACO[3])
    for x in (6, 17): p.r(x, 25, 2, 2, ACO[2]); p.p(x, 25, ACO[3])
    p.r(4, 29, 17, 1, ACO[2]); p.r(4, 30, 17, 1, ACO[0])
    b.add(p)
    chama(b, g, 4, 6, f); chama(b, g, 18, 6, f)
    return b.img(), g


def fumaca(b, x, y):
    for dx, dy, c in ((1, 0, 1), (0, 1, 1), (2, 1, 0), (1, 2, 0)): b.p(x + dx, y + dy, ('8e92a0', 'b6bac4')[c])


def auto_wheel(b, cx, cy, f):
    p = b.new(); p.r(cx - 2, cy - 1, 5, 3, PNEU); p.r(cx - 1, cy - 2, 3, 5, PNEU)
    p.p(cx, cy, ACO[2]); p.p(cx + (-1 if f == 0 else 1), cy, ACO[1]); p.p(cx, cy + (-1 if f == 0 else 1), ACO[1]); b.add(p)


def fugitive_side(f):
    b, g = L(36, 24), L(36, 24)
    u = lambda x: -f if x <= 12 else 0                                        # a traseira sobe 1 px
    p = b.new()
    p.r(14, 7, 8, 1, VINHO[3]); p.r(13, 8, 10, 1, VINHO[2])                   # teto
    p.r(12, 9, 12, 3, VINHO[1]); p.p(23, 8, VINHO[1]); p.p(24, 11, VINHO[1])
    p.r(23, 12, 9, 1, VINHO[3]); p.r(4, 12, 28, 4, VINHO[1])                  # capô e lateral
    p.r(12, 13, 12, 1, VINHO[2]); p.r(4, 16, 28, 2, VINHO[0])
    for x in (13, 19): p.r(x, 12, 1, 5, VINHO[0])
    p.p(15, 14, ACO[2]); p.p(21, 14, ACO[2])
    for x0, x1 in ((13, 17), (19, 22)):
        for x in range(x0, x1 + 1): p.r(x, 9, 1, 3, VIDRO)
    p.p(13, 9, REFLEXO); p.p(14, 10, REFLEXO)
    for x, y in ((19, 11), (20, 11), (21, 11), (19, 10), (20, 10), (20, 9), (21, 9), (21, 10)): p.p(x, y, VULTO)   # curvado, sem rosto
    p.p(22, 11, VULTO)
    p.r(23, 13, 8, 2, OCRE[1]); p.r(23, 15, 8, 1, OCRE[0]); p.r(24, 12, 6, 1, OCRE[1]); p.p(30, 14, OCRE[0])   # para-lama em primer
    p.r(2, 17, 3, 1, ACO[2]); p.r(31, 17, 3, 1, ACO[2])
    q = b.new()                                                                # recorte que sobe
    for (x, y), c in p.g.items(): q.p(x, y + u(x), c)
    gap = 1 + f
    q.r(4, 9 - 2 * f, 7, 1, VINHO[3]); q.r(4, 10 - 2 * f, 8, 1, VINHO[1])     # tampa
    cells = []
    for y in range(11 - 2 * f, 11 - 2 * f + gap):
        for x in range(4, 12): q.p(x, y, FRESTA[y == 11 - 2 * f + gap - 1]); cells.append((x, y))
    q.r(11, 11 - f, 1, 1, VINHO[0])
    b.add(q)
    for c in cells: g.p(*c, b.g[c])
    halo(g, cells, HALO_V, 3.5)
    if f:
        for x in (6, 9): both(b, g, x, 9, OLHO); b.p(x, 10, '1b1230'); g.p(x, 10, FRESTA[0])
    for x, y in ((4, 8), (5, 9), (6, 10), (7, 11), (8, 12), (9, 13), (10, 14), (10, 8), (9, 9), (8, 10), (7, 11), (6, 12), (5, 13), (4, 14)):
        if not (f and y in (9, 10) and x in (6, 9)): b.p(x, y - f, CORDA); g.g.pop((x, y - f), None)
    for y in (13, 14): both(b, g, 4, y - f, 'e0524a')
    for y in (13, 14): both(b, g, 31, y, 'ffe8a3')
    auto_wheel(b, 9, 16, f); auto_wheel(b, 26, 16, f)
    fumaca(b, 0, 15 - f) if f == 0 else fumaca(b, -1, 13)
    return shadow(b, 18, 19, 30), g


def fugitive_feet(b, f):
    for x in (4, 13):
        p = b.new(); p.r(x, 22, 4, 4, PNEU); p.p(x + 1 + f, 24, ACO[1]); b.add(p)


def fugitive_up(f):
    b, g = L(20, 32), L(20, 32)
    fugitive_feet(b, f)
    p = b.new()
    p.r(6, 9, 9, 1, VINHO[3]); p.r(5, 10, 11, 4, VINHO[2]); p.r(5, 10, 1, 4, VINHO[3])   # teto
    for x in (8, 12): p.r(x, 11, 1, 3, VINHO[1])
    p.r(5, 14, 11, 3, VIDRO); p.p(5, 14, REFLEXO); p.p(6, 15, REFLEXO)
    for x, y in ((8, 16), (9, 16), (10, 16), (11, 16), (8, 15), (9, 15), (10, 15), (9, 14), (8, 14)): p.p(x, y, VULTO)
    p.r(4, 17, 13, 1, VINHO[3]); p.r(4, 18, 13, 1, VINHO[2]); p.r(4, 17, 1, 2, VINHO[3])  # tampa
    p.r(4, 19, 13, 4, VINHO[1]); p.r(4, 22, 13, 1, VINHO[0])
    p.r(3, 23, 15, 1, ACO[2]); p.r(3, 24, 15, 1, ACO[0])
    q = b.new()
    for (x, y), c in p.g.items(): q.p(x, y - f if y < 19 else y, c)          # tampa e cabine sobem
    cells = [(x, y) for y in range(19 - f, 20) for x in range(6, 15)]
    for x, y in cells: q.p(x, y, FRESTA[y == 19])
    b.add(q)
    for c in cells: g.p(*c, b.g[c])
    halo(g, cells, HALO_V, 3.5)
    if f:
        for x in (8, 12): both(b, g, x, 18, OLHO); b.p(x, 19, '1b1230'); g.p(x, 19, '1b1230')
    for k in range(6):                                                        # corda em X
        for x in (7 + k + (k > 2), 14 - k - (k > 2)):
            y = 16 + k - f if k < 3 else 17 + k
            if (x, y) not in ((8, 18), (12, 18)) or not f: b.p(x, y, CORDA); g.g.pop((x, y), None)
    for x in (4, 15):
        for y in (20, 21): both(b, g, x, y, 'e0524a'); both(b, g, x + 1, y, 'e0524a')
    fumaca(b, 1 - f, 25 + 2 * f)
    return shadow(b, 10.5, 26, 17), g


def fugitive_down(f):
    b, g = L(20, 32), L(20, 32)
    fugitive_feet(b, f)
    p = b.new()
    p.r(5, 9 - f, 11, 1, VINHO[0])                                            # tampa ao fundo
    p.r(6, 10, 9, 1, VINHO[3]); p.r(5, 11, 11, 3, VINHO[2]); p.r(5, 11, 1, 3, VINHO[3])
    for x in (8, 12): p.r(x, 11, 1, 3, VINHO[1])
    p.r(5, 14, 11, 4, VIDRO); p.p(5, 14, REFLEXO); p.p(6, 15, REFLEXO); p.p(5, 15, REFLEXO)
    for x, y in ((11, 17), (12, 17), (13, 17), (14, 17), (11, 16), (12, 16), (13, 16), (12, 15), (13, 15)): p.p(x, y, VULTO)
    p.r(4, 18, 13, 1, VINHO[3]); p.r(4, 19, 13, 1, VINHO[2]); p.r(10, 18, 1, 2, VINHO[1])
    p.r(4, 20, 13, 3, VINHO[1])
    p.r(4, 18, 3, 1, OCRE[1]); p.r(4, 19, 3, 1, OCRE[1]); p.r(4, 22, 3, 1, OCRE[0]); p.p(7, 19, OCRE[0]); p.p(7, 18, OCRE[1])
    p.r(8, 20, 5, 3, ACO[0]); p.r(8, 20, 5, 1, ACO[2]); p.r(8, 22, 5, 1, ACO[1])
    p.r(3, 23, 7, 1, ACO[2]); p.r(10, 24, 8, 1, ACO[2]); p.r(3, 24, 7, 1, ACO[0]); p.r(10, 23, 8, 1, ACO[1])   # para-choque torto
    b.add(p)
    for x in (4, 14):
        for i in range(3): both(b, g, x + i, 20, 'ffe8a3'); both(b, g, x + i, 21, 'ffe8a3')
    for x, y in ((6, 8), (7, 9)): b.p(x, y - f, CORDA)
    for x, y in ((4, 9), (3, 10), (4, 7)): g.p(x, y - f, HALO_V)
    fumaca(b, 0, 14 - 2 * f)
    return shadow(b, 10.5, 26, 17), g


VIS = {}
for kind, fns in (('cart', (cart_side, cart_up, cart_down)), ('hearse', (hearse_side, hearse_up, hearse_down)),
                  ('fugitive', (fugitive_side, fugitive_up, fugitive_down))):
    for view, fn in zip(('side', 'up', 'down'), fns):
        bodies, glows = zip(*(fn(f) for f in range(2)))
        name = f'visitor_{kind}_{view}'
        save(name, bodies, glows)
        VIS[name] = (kind, view, bodies, [x.img() for x in glows])

GL = {'cart_side': 26, 'hearse_side': 22, 'fugitive_side': 19, 'cart': 32, 'hearse': 32, 'fugitive': 26}


def visitor_sheet():
    conj = Image.open(f'{ROOT}/app/assets/art/player/conjurador_idle.png').convert('RGBA').crop((0, 0, 24, 24))
    merc = Image.open(f'{OUT}/merchant.png').convert('RGBA').crop((0, 0, 32, 40))
    sedan = Image.open(f'{ROOT}/app/assets/art/traffic/sedan.png').convert('RGBA')

    def bg(w, h, key, night):
        im = ground(w, h, key)
        return Image.blend(im, Image.new('RGBA', im.size, rgba('141033')), .58) if night else im

    def night_(im):
        d = Image.blend(im, Image.new('RGBA', im.size, rgba('141033')), .58); d.putalpha(im.getchannel('A')); return d

    def sil(im):
        s = Image.new('RGBA', im.size, (0, 0, 0, 0))
        s.paste((0, 0, 0, 255), (0, 0), im.getchannel('A').point(lambda a: 255 if a > 150 else 0)); return s

    def big(im): return im.resize((im.width * 4, im.height * 4), Image.NEAREST)

    CELL, RH = 200, 172
    W = 4 * CELL + 440 + 2 * CELL + 260
    sheet = Image.new('RGBA', (W, RH * len(VIS) + 16), rgba('2a2438')); d = ImageDraw.Draw(sheet)
    for x, t in ((0, '4x calçada q1'), (CELL, 'grama q2'), (2 * CELL, 'noite calçada q1+glow'), (3 * CELL, 'noite grama q2+glow'),
                 (4 * CELL, '4x escala: Conjurador, veículo, merchant'), (4 * CELL + 440, 'silhueta'), (5 * CELL + 440, 'espelhado / sedã fantasma'),
                 (6 * CELL + 440, 'tamanho de jogo (1x)')):
        d.text((x + 4, 2), t, fill=(240, 238, 224, 255))
    for i, (name, (kind, view, bodies, glows)) in enumerate(VIS.items()):
        w, h = bodies[0].size; y = 16 + i * RH
        gl = GL.get(f'{kind}_{view}', GL[kind])
        base = 160                                                             # linha do chão na folha (4x = 160 - 4*gl)
        def scene(f, key, night, extra=False):
            W_, H_ = (24 + w + 32 + 4, 44) if extra else (48, 40)
            im = bg(W_, H_, key, night); line = max(34, gl + 2)
            x = 26 if extra else (48 - w) // 2
            body = night_(bodies[f]) if night else bodies[f]
            im.alpha_composite(body, (x, line - gl))
            if night: im.alpha_composite(glows[f], (x, line - gl))
            if extra:
                im.alpha_composite(night_(conj) if night else conj, (1, line - 23))
                im.alpha_composite(night_(merc) if night else merc, (26 + w + 1, line - 37))
            return im
        for k, (f, key, night) in enumerate(((0, 'sidewalk', False), (1, 'grass', False), (0, 'sidewalk', True), (1, 'grass', True))):
            sheet.paste(big(scene(f, key, night)), (k * CELL, y))
            s = scene(f, key, night, True)
            sheet.paste(s, (6 * CELL + 440 + (k % 2) * 130, y + (k // 2) * 50))
        e = scene(0, 'sidewalk', False, True); sheet.paste(big(e.crop((0, max(0, e.height - 42), e.width, e.height))), (4 * CELL, y))
        for k, im in enumerate((bodies[0], bodies[0].transpose(Image.FLIP_LEFT_RIGHT) if view == 'side' else sedan)):
            c = Image.new('RGBA', (48, 40), rgba('b6bac4'))
            if k == 0: c.alpha_composite(sil(im), ((48 - w) // 2, 40 - h))
            elif view == 'side': c.alpha_composite(im, ((48 - w) // 2, 40 - h))
            else: c.alpha_composite(sil(im), (11, 14))
            sheet.paste(big(c), (4 * CELL + 440 + k * CELL, y))
        d.text((6 * CELL + 444, y + 110), name, fill=(240, 238, 224, 255))
    sheet.save(f'{SHEET}/m6-visitantes.png')


visitor_sheet()

for n, (kind, view, bodies, glows) in VIS.items():
    for f, (body, glow) in enumerate(zip(bodies, glows)):
        assert body.size == glow.size, n
        for im in (body, glow):
            assert (0, 0, 0) not in {p[:3] for p in im.getdata() if p[3]}, n
        px = body.load()
        flat = [(x, y) for y in range(body.height - 4) for x in range(body.width - 4)
                if px[x, y][3] == 255 and len({px[x + i, y + j] for i in range(5) for j in range(5)}) == 1]
        if flat: print('CHAPADO', n, f, flat[:3])
    print(f'{n}: {bodies[0].width * 2}x{bodies[0].height}')
