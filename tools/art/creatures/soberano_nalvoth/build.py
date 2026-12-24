"""Soberano Nalvoth (M6): uma cunha de água sem corpo, crista torta à esquerda, com um poste de placa de rua
afundado e inclinado 20 graus. Rodar: tools/art/rodar.sh tools/art/creatures/soberano_nalvoth/build.py
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1] / 'soberano_oquor'))
from veil import Canvas, noise, save, shift, steps  # noqa: E402

WATER = ['#122650', '#1a3a70', '#214c91', '#2A62B8', '#3676d0']
POST = ['#242e3c', '#3b4a5e', '#5c6678', '#8e94a2', '#b4bac6']
LIT, FOAM, OFF, FOFF = '#4A9CFF', '#A4D0FF', '#2A62B8', '#3676d0'
# a superfície, da esquerda para a direita: (x, y); a crista dobra sobre si à esquerda
TOP = [(6, 84), (9, 68), (15, 52), (22, 40), (30, 34), (39, 34), (44, 40), (40, 41), (34, 40), (33, 45), (39, 50),
       (50, 52), (60, 59), (70, 62), (80, 72), (90, 81)]


def wave(x, y):
    return 1.1 if (y + round(2.2 * math.sin(x / 7.0))) % 7 == 0 else (-1.1 if (y + round(2.2 * math.sin(x / 7.0))) % 7 == 4 else 0)


def draw(anim, f):
    c = Canvas(96)
    k = 0 if anim == 'idle' else f
    hs = (1.0, 0.72, 0.46, 0.25, 0.09)[0 if anim == 'idle' else f + 1]     # o nível desce
    ws = (1.0, 0.86, 0.70, 0.52, 0.37)[0 if anim == 'idle' else f + 1]     # até uma poça de 30 px
    lift = (0, 1, 2, 1)[f] if anim == 'idle' else 0
    mid = (48, 48, 52, 57, 61)[0 if anim == 'idle' else f + 1]   # a poça sobra em volta do pé do poste

    def P(x, y):
        dy = -lift if x < 44 else (lift if x > 52 else 0)
        return (mid + (x - 48) * ws, 90 - (90 - (y + dy)) * hs)

    base = [P(90, 81), (mid + 42 * ws, 90), (mid - 42 * ws, 90), P(6, 84)]
    body = c.poly([P(*p) for p in TOP] + base[1:3]) | c.ell(mid, 89, 40 * ws, 2)
    # o poste, de pé: a parte de dentro d'água é pintada por baixo das correntes
    foot, head = (60, 89), (76, 30)

    def along(t):
        return (foot[0] + (head[0] - foot[0]) * t, foot[1] + (head[1] - foot[1]) * t)

    c.part(body, WATER, wave, core=4, seed=1)
    post = c.line([along(0), along(1)], 5.5)
    ux, uy = 0.262, -0.965                                   # eixo do poste (20 graus)
    nx, ny = -uy, ux

    def quad(t, half_u, half_n):
        cx, cy = along(t)
        return c.poly([(cx + ux * su * half_u + nx * sn * half_n, cy + uy * su * half_u + ny * sn * half_n)
                       for su, sn in ((1, 1), (1, -1), (-1, -1), (-1, 1))])

    plate = quad(1.0, 6, 11)
    c.part(post, POST, core=2, seed=2)
    c.part(plate, POST, lambda x, y: -1.2 if noise(x // 2, y // 2, 8) > 0.75 else 0, core=2, seed=3)
    c.part(quad(1.0, 3, 8), POST[:3], core=1, seed=4)
    if anim == 'idle' or f < 2:
        c.light(quad(1.0, 0.6, 6.5) & ~quad(1.0, 0.6, 1.5), LIT, OFF)
    sub = post & body
    for y_, x_ in zip(*sub.nonzero()):                       # o que está dentro d'água esfria
        if (x_ + y_) % 3 == 0 or (y_ + (x_ // 5)) % 5 == 0:
            c.body[y_, x_] = (0x21, 0x4c, 0x91, 255)
    # marcas de nível no poste, acesas em sequência
    for i, t in enumerate((0.12, 0.27, 0.42, 0.57, 0.72)):
        m = quad(t, 1.6, 6)
        c.part(m, POST[1:4], core=1, rim=False, seed=5 + i)
        on = (i <= f + 1) if anim == 'idle' else (f < 3 and i < 4 - f) or (f == 3 and i == 1)
        if on:
            top = anim == 'idle' and i == f + 1
            c.light(m, FOAM if top or (anim != 'idle' and f == 3) else LIT, OFF, 'leds')
        else:
            c.light(m & False, LIT, OFF)
    # a espuma na crista e na superfície
    surf = body & ~shift(body, 0, 1)
    foam = (surf | (body & ~shift(body, 0, 2) & (body & shift(body, 2, 0)))) & ~post & ~plate
    for y_ in range(96):
        for x_ in range(96):
            if foam[y_, x_] and y_ > 87:
                foam[y_, x_] = False
    crest = c.line([P(*p) for p in TOP[1:11]], 4.4 * max(hs, 0.5)) & body
    crest |= c.line([P(x, y + 7) for x, y in TOP[2:8]], 2.2) & body & ~post   # a segunda linha de espuma, a crista tem lombo
    dim = anim != 'idle' and f == 3
    c.light(foam | crest, LIT if dim else FOAM, OFF)
    # correntes por dentro (cáusticas), andando com o quadro
    for j, (y0, x0, x1, amp) in enumerate(((48, 14, 34, 3), (58, 12, 46, 3), (68, 9, 56, 2.5), (77, 16, 84, 2.5),
                                           (84, 8, 52, 1.5), (70, 66, 82, 2), (83, 66, 88, 1.5))):
        pts = [P(x, y0 + amp * math.sin((x + 6 * f * (anim == 'idle') + 11 * j) / 6.0)) for x in range(x0, x1 + 1, 3)]
        line = c.line(pts, 2.6 if j % 2 else 1.9) & body & ~post & ~plate
        if anim == 'idle' or j % 4 >= k:
            c.light(line, LIT, OFF)
    # gotas arrancadas da crista
    if anim == 'idle':
        for i, (x, y) in enumerate(((46, 30), (51, 38), (13, 36), (8, 50), (55, 47), (26, 26))):
            r = (f + i) % 4
            if r < 3:
                c.light(c.ell(x + r, y - r * 1.5 + lift, 1 if i % 2 else 0.5, 1.4), FOAM if r < 2 else LIT, None, free=True)
    c.dim_near_light(steps(WATER, POST))
    c.outline()
    return c


for anim in ('idle', 'contain'):
    save('soberano_nalvoth', anim, [draw(anim, f) for f in range(4)])
