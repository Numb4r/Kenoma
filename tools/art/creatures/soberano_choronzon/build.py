"""Soberano Choronzon (M6): dez tiras de pano de Véu podre, tangentes a um anel em coluna, com o oco no meio. Cada
tira tem uma dobra (coluna escura ao lado da clara). As de dentro ficam travadas; as de fora andam 1 px. A costura é
uma linha de 1 px só na borda interna do vão. Rodar: tools/art/rodar.sh tools/art/creatures/soberano_choronzon/build.py
"""
import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parents[1] / 'soberano_oquor'))
from veil import INK, Canvas, grow, noise, rgba, save  # noqa: E402

STITCH, OFF = '#9b7bff', '#45378A'
FOLD_D, FOLD_L = '#5a45b0', '#c9b8ff'
# três panos: (sombra, base, meio-tom)
CLOTHS = [('#2a1e38', '#68426E', '#8a5a90'), ('#2a1e38', '#45378A', '#68426E'), ('#45378A', '#68426E', '#A677AB')]
CX, CY = 48, 47
# (ângulo no anel, raio x, raio y, comprimento, largura, de dentro)
STRIPS = [(a, 13, 19, ln, 9, True) for a, ln in ((0, 22), (72, 18), (140, 18), (216, 19), (290, 18))] + \
         [(a, 25, 35, ln, 9, False) for a, ln in ((34, 23), (106, 20), (180, 26), (254, 21), (325, 22))]
# onde cada uma assenta: pilha baixa de 60x16 (x 18..78, y 76..92), do fundo para a frente
PILE = [(40, 82, 8), (58, 81, -10), (30, 86, -5), (50, 85, 4), (66, 86, 12), (26, 89, 2), (44, 89, -6), (62, 89, 5),
        (70, 89, -3), (36, 88, 9)]


def place(i, anim, f):
    a, rx, ry, ln, w, inner = STRIPS[i]
    t = math.radians(a)
    x, y = CX + rx * math.cos(t), CY + ry * math.sin(t)
    ang = math.atan2(ry * math.cos(t), -rx * math.sin(t))                  # tangente ao anel
    if anim == 'idle':
        if not inner and i - 5 == f:                                        # 1 px para fora, uma por quadro
            x, y = x + round(math.cos(t)), y + round(math.sin(t))
        return x, y, ang
    k = (0.22, 0.55, 0.85, 1.0)[f]
    px, py, pa = PILE[i]
    diff = (math.radians(pa) - ang + math.pi / 2) % math.pi - math.pi / 2  # pelo lado mais curto
    return x + (px - x) * k, y + (py - 3 - y) * k, ang + diff * k


def strip(c, i, x0, y0, ang):
    _, _, _, ln, w, _ = STRIPS[i]
    ca, sa = math.cos(ang), math.sin(ang)
    y, x = np.mgrid[0:96, 0:96]
    u = (x - x0) * ca + (y - y0) * sa                                      # ao longo da tira
    v = -(x - x0) * sa + (y - y0) * ca                                     # através
    v = v - 1.6 * np.sin(u / 5.0 + i * 1.7)                                # o pano ondula
    t = u / ln + 0.5                                                       # 0 numa ponta, 1 na outra
    half = w / 2 * (1.08 - 0.4 * np.clip(t if i % 2 else 1 - t, 0, 1))     # mais larga numa ponta
    jag = np.abs(((v * 1.9 + i) % 4) - 2) * 1.7                            # ponta roída
    fork = np.clip(5 - np.abs(v - 0.5) * 2.2, 0, None)                     # a outra, rasgada em V
    m = (u <= ln / 2 - fork) & (u >= -ln / 2 + jag) & (np.abs(v) <= half)
    hole = ((u - ln * 0.18) ** 2 + (v - 1.5) ** 2 <= 1.6) if i % 3 == 0 else np.zeros_like(m)
    m &= ~hole
    c.fill(grow(m) & ~m & (c.body[:, :, 3] > 0), INK)
    dark, base, mid = CLOTHS[i % 3]
    fold = (noise(i, 1, 1) - 0.5) * 1.6
    for yy, xx in zip(*m.nonzero()):
        uu, vv = u[yy, xx], v[yy, xx]
        q = vv - fold - uu / ln * 5.5                                      # a dobra atravessa a tira em viés
        n = noise(int(round(uu)) + 40, int(round(vv * 2)) + 40, 7 + i)     # trama presa à tira, não à tela
        if -1.5 <= q < 0:
            col = FOLD_D
        elif 0 <= q < 1.4:
            col = FOLD_L
        elif vv < -half[yy, xx] + 1.2:
            col = mid
        elif vv > half[yy, xx] - 1.8 or (q >= 1.4 and uu > ln * 0.2):
            col = dark
        else:
            col = mid if n > 0.78 else (dark if n < 0.16 else base)
        c.body[yy, xx] = rgba(col)
    c.leds[m] = 0
    c.glow[m] = 0
    for end, side in ((-1, 1.5), (-1, -2.5), (1, 3)):                      # fiapos
        a = (x0 + ca * end * (ln / 2 - 3) - sa * side, y0 + sa * end * (ln / 2 - 3) + ca * side)
        b = (a[0] + ca * end * 5 - sa, a[1] + sa * end * 5 + ca + 1.5)
        thread = c.line([a, b], 1) & (c.body[:, :, 3] == 0)
        c.fill(thread, mid)
    return m


def draw(anim, f):
    c = Canvas(96)
    order = range(len(STRIPS))
    where = [place(i, anim, f) for i in order]
    for i in [*range(5, 10), *range(5)]:                                    # as de fora atrás das de dentro
        strip(c, i, *where[i])
    # a costura: 1 px na borda interna do vão, fora das tiras (no contain, ela desce com as de dentro)
    for i in range(5):
        x, y, ang = where[i]
        ln = STRIPS[i][3]
        nx, ny = -math.sin(ang), math.cos(ang)
        if anim == 'idle':
            if (CX - x) * nx + (CY - y) * ny < 0:
                nx, ny = -nx, -ny
        elif ny > 0:
            nx, ny = -nx, -ny                                               # assentando, fica por cima
        pts = []
        for s in range(-int(ln / 2) + 2, int(ln / 2) - 1):
            off = 6.4 + 1.6 * math.sin(s / 5.0 + i * 1.7) * (1 if (nx * -math.sin(ang) + ny * math.cos(ang)) > 0 else -1)
            if s % 5:                                                       # tracejada: ponto de costura
                pts.append((x + math.cos(ang) * s + nx * off, y + math.sin(ang) * s + ny * off))
        for px, py in pts:
            ix, iy = round(px), round(py)
            if 0 <= ix < 96 and 0 <= iy < 96:
                one = np.zeros((96, 96), bool)
                one[iy, ix] = True
                c.light(one, STITCH, OFF, free=True)
                c.body[one] = rgba(OFF)
    c.outline()
    return c


for anim in ('idle', 'contain'):
    save('soberano_choronzon', anim, [draw(anim, f) for f in range(4)])
