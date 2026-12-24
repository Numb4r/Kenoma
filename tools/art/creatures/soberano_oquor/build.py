"""Soberano Oquor (M6): a árvore de cabeça para baixo, inclinada 10 graus. Copa arrastando no chão, sete raízes
abertas como mão no alto, sementes acesas. Rodar: tools/art/rodar.sh tools/art/creatures/soberano_oquor/build.py
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from veil import Canvas, noise, save, steps  # noqa: E402

BARK = ['#241b1c', '#3a2c26', '#5a4636', '#7a6248', '#9a8262']
LEAF = ['#10281c', '#163820', '#1c4e30', '#2B7A40', '#3d9452']
LIT, TIP, OFF, VOFF = '#4DBD62', '#A2E8A0', '#2B7A40', '#3d5a34'
DIM = steps(BARK, LEAF)


def rot(p, deg=10, c=(48, 56)):
    a = math.radians(deg)
    x, y = p[0] - c[0], p[1] - c[1]
    return (c[0] + x * math.cos(a) - y * math.sin(a), c[1] + x * math.sin(a) + y * math.cos(a))


def R(*pts):
    return [rot((p[0], 4 + p[1] * 0.96)) for p in pts]


# cada raiz: base, cotovelo, ponta
ROOTS = [((41, 42), (24, 36), (14, 27)), ((42, 40), (26, 24), (20, 13)), ((45, 39), (38, 22), (32, 8)),
         ((48, 38), (50, 24), (47, 9)), ((51, 39), (58, 21), (64, 9)), ((54, 40), (70, 27), (77, 16)),
         ((55, 43), (73, 40), (82, 30))]


def bark(x, y):
    return -1.3 if noise((x + y // 7) // 1, y // 5, 7) > 0.74 else (0.8 if noise(x, y // 3, 9) > 0.86 else 0)


def leaf(x, y):
    n = noise((x + y) // 3, (x - y) // 2, 4)                # folhas soltas na diagonal, sem grade
    return 1.3 if n > 0.72 else (-1.3 if n < 0.24 else 0)


def draw(anim, f):
    c = Canvas(96)
    k = 0 if anim == 'idle' else (f + 1) / 4               # quanto as raízes já dobraram
    drop = 0 if anim == 'idle' else f + 1                  # a copa assenta 4 px
    # copa arrastando no chão: o miolo escuro e, por cima, tufos de folhas pontudas
    m = c.ell(46, 74 + drop, 26, 10) | c.ell(47, 69 + drop, 16, 8)
    c.part(m, LEAF[:3], seed=1)
    for j, (cx, cy, rx) in enumerate(((31, 68, 8), (47, 65, 10), (62, 69, 8), (23, 76, 7), (71, 77, 6), (38, 74, 9),
                                       (55, 75, 9), (29, 82, 8), (46, 82, 9), (63, 82, 8), (20, 83, 4), (74, 83, 4))):
        cy += drop * (1 if cy < 80 else 0.4)
        t = c.ell(cx, cy, rx, rx * 0.7)
        for i in range(9):                                  # folhas saindo do tufo, caídas
            a_ = math.radians(-20 + i * 27.5)
            ex, ey = cx + math.cos(a_) * (rx + 3), cy + math.sin(a_) * (rx * 0.7 + 3)
            t |= c.poly([(cx + math.cos(a_ - 0.35) * rx * 0.8, cy + math.sin(a_ - 0.35) * rx * 0.55), (ex, ey),
                         (cx + math.cos(a_ + 0.35) * rx * 0.8, cy + math.sin(a_ + 0.35) * rx * 0.55)])
        t[91:, :] = False
        c.part(t, LEAF, leaf, core=3, seed=30 + j)
    for x, y in ((24, 76), (36, 82), (41, 71), (55, 79), (66, 74), (31, 69), (60, 68), (50, 84), (70, 83)):
        v = c.line([(x - 3, y + drop + 1), (x, y + drop), (x + 3, y + drop - 2)], 1) | c.line([(x, y + drop), (x + 1, y + drop - 3)], 1)
        if anim == 'idle' or noise(x, y) > k:
            c.light(v, LIT, VOFF)
    # tronco
    trunk = c.poly(R((39, 40), (57, 40), (55, 50), (58, 60), (64, 68), (52, 70), (48, 66), (40, 71), (32, 68), (40, 60), (42, 50)))
    c.part(trunk, BARK, bark, seed=2)
    # raízes: dois grupos, fora de fase
    tips = []
    for i, (a, b, t) in enumerate(ROOTS):
        wave = (0, 1, 2, 1)[(f + (i % 2) * 2) % 4] if anim == 'idle' else 0
        side = -1 if t[0] < 48 else 1
        fold = (48 + (i - 3) * 9.5, 50 - abs(i - 3) * 2)
        t2 = (t[0] + side * wave + (fold[0] - t[0]) * k, t[1] - (wave == 2) + (fold[1] - t[1]) * k)
        b2 = (b[0] + side * wave * 0.5 + (48 + (i - 3) * 6.5 - b[0]) * k, b[1] + (29 - b[1]) * k)
        pts = R(a, b2, t2)
        r = c.line(pts, 7.5 - 2 * k, 2.4)
        kx, ky = b2[0] + side * 4, b2[1] - 4
        r |= c.line(R(b2, (kx, ky)), 3, 1)                  # radícula
        c.part(r, BARK, bark, core=2, seed=3 + i)
        tips.append(pts[-1])
        sap = c.line([pts[0], pts[1], ((pts[1][0] + pts[2][0]) / 2, (pts[1][1] + pts[2][1]) / 2)], 2.9, 1.2)
        if anim == 'idle' or i % 3 >= f:
            c.light(sap, LIT, VOFF)
    # fenda da seiva no tronco
    crack = c.line(R((47, 40), (45, 47), (50, 53), (46, 59), (50, 66)), 5, 3) | c.line(R((45, 47), (41, 52), (42, 58)), 2) \
        | c.line(R((50, 53), (54, 58), (53, 64), (59, 68)), 2.4) | c.line(R((46, 59), (39, 64), (34, 68)), 2) \
        | c.line(R((48, 41), (53, 45), (52, 50)), 2)
    if anim == 'idle' or f < 3:
        c.light(crack, LIT, OFF)
        core = c.line(R((47, 41), (45, 47), (50, 53), (46, 59), (50, 65)), 1.6)
        c.light(core if anim == 'idle' or f == 0 else core & (c.glow[:, :, 3] > 0), TIP, LIT)
    else:
        c.body[crack & (c.body[:, :, 3] > 0)] = (0x2b, 0x7a, 0x40, 255)
    # sementes
    for i, (x, y) in enumerate(tips):
        pulse = anim == 'idle' and i % 4 == f
        keep = anim == 'idle' or (i == 3 if f == 3 else i % 4 >= f or i == 3)
        r = 3.2 if pulse or (anim != 'idle' and i == 3) else 2.3
        seed = c.ell(x, y, r, r)
        c.part(seed, BARK, core=1, rim=False, seed=20 + i)
        if keep:
            c.light(seed, TIP if pulse else LIT, OFF, 'leds', free=False)
            c.light(c.ell(x - 1, y - 1, max(r - 2.2, 0), max(r - 2.2, 0)), TIP, OFF, 'leds')
        else:
            c.body[seed] = (0x2b, 0x7a, 0x40, 255)
            c.body[c.ell(x + 1, y + 1, 1.5, 1.5)] = (0x1c, 0x4e, 0x30, 255)
    c.dim_near_light(DIM)
    c.outline()
    return c


for anim in ('idle', 'contain'):
    save('soberano_oquor', anim, [draw(anim, f) for f in range(4)])
