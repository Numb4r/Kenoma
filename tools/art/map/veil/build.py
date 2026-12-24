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
