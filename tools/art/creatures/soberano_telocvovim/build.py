"""Soberano Telocvovim (M6): dragão inteiro enrolado, cabeça erguida para o alto à esquerda, uma asa quebrada meio
aberta, cauda fechando a base, brasa entre as escamas. Rodar: tools/art/rodar.sh tools/art/creatures/soberano_telocvovim/build.py
"""
import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parents[1] / 'soberano_oquor'))
from veil import INK, Canvas, grow, noise, rgba, save, steps  # noqa: E402

SCALE = ['#2e0c1e', '#44122a', '#5c1a38', '#741f46', '#8E2852', '#b03a6c']
HORN = ['#5c544c', '#8a8072', '#a69d8c', '#c2b8a4', '#e0d8c6']
EMB, HOT, LOW = '#DE4F84', '#F797B6', '#8E2852'
BELLY = '#b0456e'


def spline(pts, n=14):
    """Catmull-Rom pelos pontos (x, y, raio)."""
    p = [pts[0]] + pts + [pts[-1]]
    out = []
    for i in range(1, len(p) - 2):
        for j in range(n):
            t = j / n
            out.append(tuple(0.5 * (2 * p[i][k] + (-p[i - 1][k] + p[i + 1][k]) * t
                                    + (2 * p[i - 1][k] - 5 * p[i][k] + 4 * p[i + 1][k] - p[i + 2][k]) * t * t
                                    + (-p[i - 1][k] + 3 * p[i][k] - 3 * p[i + 1][k] + p[i + 2][k]) * t ** 3)
                             for k in range(3)))
    out.append(pts[-1])
    return out


def T(x, y):
    """Tudo a 0,93 em torno do chão: margem na borda."""
    return (47 + (x - 48) * 0.93, 92 + (y - 92) * 0.95)


class Scaled(Canvas):
    def poly(self, pts):
        return super().poly([T(*p) for p in pts])

    def line(self, pts, w0, w1=None):
        return super().line([T(*p) for p in pts], w0 * 0.95, None if w1 is None else w1 * 0.95)

    def ell(self, cx, cy, rx, ry):
        return super().ell(*T(cx, cy), rx * 0.93, ry * 0.93)


def tube(c, path, s0, phase, mode, belly=1, seed=0):
    """Um trecho do corpo: cilindro com escamas em fileiras; a brasa nas juntas, correndo de s0 (pescoço) à cauda.
    belly: de que lado (+1/-1) ficam as placas da barriga."""
    pts = spline([(T(q[0], q[1])[0], T(q[0], q[1])[1], q[2] * 0.93) for q in path])
    s = [0.0]
    for a, b in zip(pts, pts[1:]):
        s.append(s[-1] + math.dist(a[:2], b[:2]))
    P = np.array(pts)
    y, x = np.mgrid[0:96, 0:96]
    d = np.sqrt((x[..., None] - P[:, 0]) ** 2 + (y[..., None] - P[:, 1]) ** 2) - P[:, 2]
    idx = d.argmin(axis=2)
    m = d.min(axis=2) <= 0.2
    ring = grow(m) & ~m & (c.body[:, :, 3] > 0)
    c.fill(ring, INK)
    cols = [rgba(v) for v in SCALE]
    lights = []
    for yy, xx in zip(*m.nonzero()):
        i = idx[yy, xx]
        j = min(i + 1, len(pts) - 1)
        k = max(i - 1, 0)
        tx, ty = pts[j][0] - pts[k][0], pts[j][1] - pts[k][1]
        ln = math.hypot(tx, ty) or 1
        nx, ny = -ty / ln, tx / ln
        r = max(pts[i][2], 1)
        v = ((xx - pts[i][0]) * nx + (yy - pts[i][1]) * ny) / r          # -1..1 através do corpo
        v = max(-1, min(1, v))
        # luz: normal do cilindro contra a luz de cima à esquerda
        h = math.sqrt(max(0, 1 - v * v))
        lum = v * (nx * -0.55 + ny * -0.7) + h * 0.45
        lv = 1.0 + lum * 3.6 + (noise(xx, yy, seed) - 0.5) * 0.7
        u = s[i] + s0 + ((xx - pts[i][0]) * tx + (yy - pts[i][1]) * ty) / ln
        row = int((u + abs(v) * 3) // 5)                                   # fileiras em arco
        across = v * r + (row % 2) * 3
        cell = int((across + 60) // 6)
        in_u = (u + abs(v) * 3) % 5
        in_v = (across + 60) % 6
        edge = in_u < 1.9
        side = v * belly
        if side > 0.45 and r > 4:                                          # barriga: placas atravessadas
            plate = (u % 5) < 1.1
            lv = 1.6 + lum * 2.4 + (-1.6 if plate else 0.6) + (noise(xx, yy, 5) - 0.5) * 0.8
            col = HORN[int(max(0, min(3, lv - 0.6)))]
            c.body[yy, xx] = rgba(col)
            if plate and side < 0.9:
                lights.append((yy, xx, u, 1.0))
            continue
        if edge:
            lv -= 1.6
        elif in_v < 1.1:
            lv -= 0.8
        elif in_u < 2.6:
            lv += 0.9
        core = v * (nx * 0.6 + ny * 0.8) > 0.55
        if core:
            lv = min(lv, 0.4 + noise(xx, yy, 3))
        if v * (nx * -0.6 + ny * -0.8) > 0.82:
            lv = 4.6 + (noise(xx // 2, yy // 2, 4) > 0.5)
        c.body[yy, xx] = cols[int(max(0, min(5, round(lv))))]
        if edge and noise(cell, row, 6) > 0.1 and abs(v) < 0.88:
            lights.append((yy, xx, u, noise(cell, row, 7)))
        elif in_v < 1.3 and noise(cell, row, 9) > 0.25:
            lights.append((yy, xx, u, noise(cell, row, 7)))
    c.leds[m] = 0
    c.glow[m] = 0
    for yy, xx, u, q in lights:
        one = np.zeros((96, 96), bool)
        one[yy, xx] = True
        if mode >= 0.99:                                                  # quieto: a brasa baixa
            if q >= 1.0:                                                  # as listras do ventre: a espiral não fecha em mancha
                c.light(one, BELLY, BELLY)
            elif q > 0.45:
                c.light(one, LOW, SCALE[1])
            continue
        if q < mode * 0.8:
            continue
        wave = (u / 26 - phase) % 1                                       # a brasa corre
        c.light(one, HOT if wave < 0.28 else (EMB if mode < 0.6 else LOW), LOW)


def draw(anim, f):
    c = Scaled(96)
    idle = anim == 'idle'
    k = 0 if idle else (f + 1) / 4
    phase = f / 4 if idle else 0.1 * f
    br = (0, 1, 2, 1)[f] if idle else 0                                    # o peito sobe 2 px
    mode = 0 if idle else (0.15, 0.45, 0.7, 1.0)[f]

    def L(a, b, t=None):
        t = k if t is None else t
        return tuple(a[i] + (b[i] - a[i]) * t for i in range(len(a)))

    quiet = mode >= 0.99                                                   # quadro 4: o perfil da cabeça fica fora do corpo
    # a asa quebrada, atrás
    tw = (0, 1, 0, -1)[f] if idle else 0
    fold = k * 0.68
    sh = (54, 46 - br)
    elbow = L((55, 20), (70, 40), fold)
    tip = L((70, 4), (90, 56), fold)
    tip = (tip[0] + tw, tip[1])
    f2 = L((91, 20), (90, 64), fold)
    f3 = L((90, 42), (84, 66), fold)
    broke = L((80, 16), (84, 46), fold)
    memb = c.poly([sh, elbow, tip, (tip[0] + 4, tip[1] + 14), f2, (f2[0] - 9, f2[1] + 6), f3, (f3[0] - 12, f3[1] + 1),
                   (f3[0] - 16, f3[1] + 9), (62, 54)])
    for hx, hy, r in ((76, 24, 3.2), (82, 34, 2.2), (68, 36, 1.6)):
        memb &= ~c.ell(*L((hx, hy), (hx + 4, hy + 20), fold), r, r)
    c.part(memb, SCALE[:4], lambda x, y: -1.3 if (x * 2 + y) % 13 == 0 or noise(x // 3, y // 3, 13) > 0.8 else 0, core=3, seed=14)
    for q in ((sh, elbow), (elbow, tip), (elbow, broke, f2), (elbow, f3)):
        bone = c.line(list(q), 4.2, 2)
        c.part(bone, HORN[:4], None, core=1, seed=15)
    c.part(c.line([tip, (tip[0] - 4, tip[1] - 3)], 2.5, 1), HORN, None, core=1, seed=16)
    for q in ((elbow, f2), (elbow, f3), (sh, (68, 50))):
        vein = c.line([L(q[0], q[1], 0.2), L(q[0], q[1], 0.75)], 1.2) & memb
        if idle or f < 2:
            c.light(vein, EMB if (not idle or f % 2) else HOT, LOW)
    # cauda (base, de trás), laçada, peito, pescoço: cada um cobre o anterior
    tube(c, [(84, 66, 9), (87, 78, 7), (72, 87, 6), (50, 88, 5), (28, 87, 4), (13, 82, 3), (7, 74, 2), (10, 68, 0.8)],
         110, phase, mode, belly=1, seed=1)
    tube(c, [(*((56, 64, 9) if quiet else (48, 50 - br, 11)),), (66, 48 - br * 0.5, 11), (79, 60, 10.5), (82, 70, 9)], 70, phase, mode, belly=1, seed=2)
    haunch = [(72, 66, 9), (60, 76, 10), (46, 79, 7), (36, 76, 4)]
    tube(c, haunch, 100, phase, mode, belly=1, seed=8)
    head_at = L((22, 18), (20, 76))
    n1 = L((34, 20), (26, 71))
    n2 = L((39, 33 - br), (31, 65))
    if quiet:                                                              # o pescoço deita baixo; a cabeça passa por cima
        head_at, n1, n2 = (21, 64), (31, 77), (39, 74)
    tube(c, [(head_at[0] + 5, head_at[1] + 2, 6), (n1[0], n1[1], 7), (n2[0], n2[1], 9), (*((44, 76, 8) if quiet else (36, L((36, 49 - br), (38, 58))[1], 13)),),
             (*((52, 76, 9) if quiet else (44, 62 - br, 13.5)),), (*((62, 73, 9) if quiet else (56, 66, 11)),)], 0, phase, mode, belly=1, seed=3)
    # espinhos pelas costas
    for i, (a, b) in enumerate((((52, 41), (57, 30)), ((65, 40), (73, 28)), ((77, 48), (89, 39)), ((86, 59), (97, 54)),
                                 ((88, 73), (97, 75)))):
        a = (a[0], a[1] - br * (i < 2))
        b = (b[0], b[1] - br * (i < 2))
        sp = c.poly([(a[0] - 3, a[1] + 2), b, (a[0] + 4, a[1] + 4)])
        c.part(sp, HORN[:4], None, core=1, seed=20 + i)
    # a pata da frente, garras na borda
    leg = c.line([(40, 62 - br), (27, 69), (30, 80)], 10, 6)
    c.part(leg, SCALE, lambda x, y: -1.4 if (x + y) % 5 == 0 and noise(x, y, 31) > 0.3 else 0, core=3, seed=32)
    c.light(c.line([(38, 64 - br), (29, 70), (30, 76)], 1.2), EMB if (idle or f < 2) else LOW, LOW)
    for dx in (-5, 0, 5):
        c.part(c.line([(30 + dx * 0.6, 80), (29 + dx, 84), (27 + dx, 87)], 3, 1), HORN, None, core=1, seed=33)
    # a cabeça, virada para a esquerda e para o alto
    hx, hy = head_at

    def H(*p):
        tilt = math.radians(14 * (1 - k))
        return [(hx + u * math.cos(tilt) - v * math.sin(tilt), hy + u * math.sin(tilt) + v * math.cos(tilt)) for u, v in p]

    for q, w in ((((3, -5), (11, -11), (20, -12)), 5), (((6, -2), (15, -4), (22, -2)), 4)):
        c.part(c.line(H(*q), w, 1), HORN, lambda x, y: -1.2 if (x + y // 2) % 4 == 0 else 0, core=1, seed=50)
    jaw = c.poly(H((-15, 5), (-4, 6), (7, 4), (6, 10), (-3, 11), (-13, 8)))
    c.part(jaw, SCALE, None, core=2, seed=51)
    skull = c.poly(H((-18, -1), (-14, -5), (-6, -5), (-2, -9), (6, -8), (10, -2), (9, 5), (0, 5), (-8, 4), (-17, 3)))
    c.part(skull, SCALE[1:], lambda x, y: -1.3 if (x // 3 + y // 2) % 3 == 0 and noise(x, y, 52) > 0.45 else 0, core=3, bias=0.4, seed=52)
    mouth = c.line(H((-16, 4), (-6, 5), (4, 4)), 1.8)
    c.light(mouth, (HOT if idle and f % 2 == 0 else EMB) if (idle or f < 2) else LOW, LOW)
    for u in (-14, -10, -6):
        c.part(c.poly(H((u, 3), (u + 1.5, 7), (u + 3, 3))), HORN[2:], None, core=1, rim=False, ink=False, seed=53)
    c.fill(c.ell(*H((-15, -1))[0], 1, 1), SCALE[0])
    brow = c.line(H((-7, -6), (2, -5)), 2.4, 1.4)
    c.part(brow, HORN, None, core=1, seed=54)
    eye = c.ell(*H((-3, -2))[0], 2.6, 1.8)
    if idle or f < 2:
        c.fill(grow(eye) & ~eye & skull, INK)
        c.light(eye, HOT, LOW, 'leds')
        c.fill(c.line(H((-3, -3), (-3, -1)), 1) & eye, INK)
    else:                                                                  # o olho apagado, 2 px
        ex, ey = (int(round(v)) for v in T(*H((-4, -2))[0]))
        for dx, dy in ((-1, 0), (0, -1), (1, -1), (2, 0), (0, 1), (1, 1)):
            c.body[ey + dy, ex + dx] = rgba(INK)
        c.body[ey, ex:ex + 2] = rgba(HORN[3])
    c.dim_near_light(steps(SCALE))
    c.outline()
    return c


for anim in ('idle', 'contain'):
    save('soberano_telocvovim', anim, [draw(anim, f) for f in range(4)])
