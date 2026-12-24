"""Soberano O Que Vela (M6): um losango vertical de luz, sem pupila; em volta o corpo é mais escuro que o resto
(halo invertido de 6 px) e três arcos finos de latão velho, quebrados, cada um num ângulo.
Rodar: tools/art/rodar.sh tools/art/creatures/soberano_o_que_vela/build.py
"""
import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parents[1] / 'soberano_oquor'))
from veil import Canvas, grow, noise, rgba, save  # noqa: E402

LIT_D, LIT, LIT_L, BRASS_D, BRASS = '#CDB468', '#FFF0B8', '#FFFBE6', '#3a3226', '#6e6040'
ARC = ['#241f18', BRASS_D, '#54482f', BRASS, '#948356']
DARK = ['#161020', '#1d1628', '#241c30', '#2e243c']
CX, CY = 47.5, 47.5


def arc(c, r, a0, a1, w, seed, dy=0, squash=1.0, gaps=()):
    """Um arco quebrado: do ângulo a0 ao a1 (graus, horário a partir da direita)."""
    pts = [(CX + r * math.cos(math.radians(a)), CY + dy + r * squash * math.sin(math.radians(a)))
           for a in np.linspace(a0, a1, int((a1 - a0) / 6) + 2)]
    m = c.line(pts, w)
    for g in gaps:                                                        # as quebras
        a = a0 + (a1 - a0) * g
        x, y = CX + r * math.cos(math.radians(a)), CY + dy + r * squash * math.sin(math.radians(a))
        m &= ~c.line([(x - w, y - w * 0.6), (x + w, y + w * 0.6)], 2.6)
    c.part(m, ARC, lambda x, y: -1.4 if noise(x, y, seed) > 0.86 else (1 if noise(x // 2, y // 2, seed + 1) > 0.8 else 0),
           core=2, seed=seed)
    for i, p in enumerate((pts[0], pts[-1])):                             # as pontas com remate
        c.part(c.ell(p[0], p[1], w * 0.7, w * 0.7), ARC, None, core=1, seed=seed + 2 + i)
    for i in range(1, len(pts) - 1, 3):                                   # cravos
        dot = c.ell(*pts[i], 0.5, 0.5)
        c.fill(dot & (c.body[:, :, 3] > 0), ARC[4])


def draw(anim, f):
    c = Canvas(96)
    idle = anim == 'idle'
    hw = (14, 13, 12, 13)[f] if idle else (10, 6, 0.5, 14)[f]             # estreita; fecha até a linha
    hh = 26
    off = not idle and f == 3
    step = (lambda i: ((f + i * 2) % 4) * 5) if idle else (lambda i: 0)
    flat = 1.0 if idle else (0.92, 0.7, 0.45, 0.3)[f]                     # os arcos caem e deitam
    # os três arcos, cada um num ângulo
    arcs = ((43, 150, 290, 4, 3, (0.55,)), (38, -60, 75, 3.6, 9, (0.3, 0.8)), (33, 80, 200, 3.4, 15, (0.6,)))
    for i, (r, a0, a1, w, seed, gaps) in enumerate(arcs):
        if not idle and f > 0:
            a0, a1 = ((165, 250), (-5, 75), (95, 175))[i] if f >= 2 else (a0, a1)
        dy = 0 if idle else (42 - r * flat) * (0.1, 0.45, 0.8, 1.0)[f]          # até pousar no chão
        arc(c, r, a0 + step(i), a1 + step(i), w, seed, dy, flat, gaps)

    def rhomb(w, h):
        return c.poly([(CX, CY - h), (CX + w, CY), (CX, CY + h), (CX - w, CY)])

    full = 14
    shape_w = hw if not off else 0.5
    halo = grow(rhomb(shape_w, hh), 6) if shape_w > 3 else rhomb(9, hh + 7)
    c.part(halo, DARK, lambda x, y: (noise((x + y) // 4, (x - y) // 2, 5) - 0.5) * 2.4, core=3, rim=False, seed=40)
    # o losango
    y, x = np.mgrid[0:96, 0:96]
    d = np.abs(x - CX) / (shape_w + 0.5) + np.abs(y - CY) / (hh + 0.5)
    body = d <= 1
    c.part(body, [BRASS_D, BRASS], None, core=1, rim=False, seed=41)
    if off:
        c.fill(body, LIT_D)
        c.fill(body & (np.abs(y - CY) < 9), '#a8925a')
        c.outline()
        return c
    core = d <= 0.42
    mid = (d > 0.42) & (d <= 0.66)
    edge = (d > 0.74) & body
    left = x < CX
    c.light(core & (left | (y < CY)), LIT_L, LIT_D, 'leds')
    c.light(core & ~(left | (y < CY)), LIT, LIT_D, 'leds')
    c.light(mid & (y <= CY), LIT, BRASS)
    c.light(mid & (y > CY), LIT_D, BRASS)
    c.light(edge, LIT_D, BRASS)
    band = body & (d > 0.66) & (d <= 0.74)                                 # o degrau escuro entre o miolo e a borda
    for xx, yy in zip(*band.nonzero()[::-1]):
        n = noise(xx // 2, yy // 2, 42)
        c.body[yy, xx] = rgba(LIT_D if (xx < CX and yy < CY) or n > 0.72 else (BRASS if n > 0.3 else BRASS_D))
    crease = body & ((np.abs(x - CX) < 0.6) | (np.abs(y - CY) < 0.6)) & (d > 0.42)
    if shape_w > 3:
        c.light(crease, LIT_L, BRASS)
    # o apagado dentro do aceso: um degrau por faixa, para não ficar liso de dia
    for xx, yy in zip(*(core | mid).nonzero()[::-1]):
        if (yy + abs(int(xx - CX))) % 5 == 0:
            c.body[yy, xx] = rgba('#b39d58' if core[yy, xx] else BRASS_D)
        elif noise(xx, yy, 43) > 0.85:
            c.body[yy, xx] = rgba('#e0cc86' if core[yy, xx] else '#8a7a50')
    # poeira de luz, longe e fraca
    if idle:
        for j, (px, py) in enumerate(((22, 30), (70, 20), (76, 62), (24, 70), (64, 80), (33, 14), (82, 40), (12, 50))):
            if (f + j) % 4 < 2:
                c.light(c.ell(px, py - (f + j) % 4, 0.5, 0.5), LIT if (f + j) % 4 == 0 else LIT_D, None, free=True)
    c.outline()
    return c


for anim in ('idle', 'contain'):
    save('soberano_o_que_vela', anim, [draw(anim, f) for f in range(4)])
