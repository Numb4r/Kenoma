"""Soberano Ixlaid (M6): sem corpo, seis telas quebradas (celular, monitor, TV, totem) em arco torto, ligadas por
cabos frouxos, o centro vazio. Rodar: tools/art/rodar.sh tools/art/creatures/soberano_ixlaid/build.py
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1] / 'soberano_oquor'))
from veil import INK, Canvas, noise, save, shift, steps  # noqa: E402

CASE = ['#17151d', '#22202c', '#3a3848', '#565468', '#76748a']
LIT, HI, TOP = '#62A01E', '#A8F040', '#DCFA9E'
FRAME, GLASS, SHINE, OFF2 = '#423e50', '#1e1830', '#a9c8e6', '#2e2844'   # moldura, vidro e reflexo; o apagado é vidro
# centro, largura, altura, ângulo, moldura, tipo; em sentido horário a partir de baixo à esquerda
SCREENS = [((18, 71), 17, 27, -24, 2, 'phone'), ((19, 40), 25, 19, -40, 2, 'monitor'), ((39, 19), 23, 17, -9, 2, 'small'),
           ((71, 23), 27, 23, 18, 2.5, 'tv'), ((80, 51), 17, 29, 12, 2, 'totem'), ((72, 74), 25, 18, 27, 2, 'monitor')]


def pores(x, y):
    return -1.2 if noise(x, y, 21) > 0.9 else 0


def draw(anim, f):
    c = Canvas(96)
    idle = anim == 'idle'
    off = {f} if idle else set(range((2, 4, 5, 5)[f]))

    def frame_of(i):
        (cx, cy), w, h, ang, b, kind = SCREENS[i]
        a = math.radians(ang)
        bob = (0, 1, 1, 0)[(f + i) % 4] if idle else 0                   # cada tela no seu passo
        cy += bob

        def P(u, v):                                                       # u, v em px a partir do centro
            return (cx + u * math.cos(a) - v * math.sin(a), cy + u * math.sin(a) + v * math.cos(a))

        def rect(u0, v0, u1, v1):
            return c.poly([P(u0, v0), P(u1, v0), P(u1, v1), P(u0, v1)])
        return P, rect, w, h, b, kind

    # cabos frouxos, por trás
    ends = []
    for i in range(6):
        ends.append(frame_of(i)[0](0, 0))
    for i, (p, q) in enumerate(zip(ends, ends[1:])):
        sag = 13 + (i % 2) * 4 + ((0, 1, 0, -1)[(f + i) % 4] if idle else 0)
        mx, my = (p[0] + q[0]) / 2, (p[1] + q[1]) / 2
        # a barriga do cabo cai para fora do arco, o centro fica vazio
        dx, dy = mx - 48, my - 50
        d = math.hypot(dx, dy) or 1
        ctrl = (max(mx + dx / d * sag, 8), my + dy / d * sag * 0.6 + 3)
        pts = [((1 - t) ** 2 * p[0] + 2 * t * (1 - t) * ctrl[0] + t * t * q[0],
                (1 - t) ** 2 * p[1] + 2 * t * (1 - t) * ctrl[1] + t * t * q[1]) for t in [j / 14 for j in range(15)]]
        c.fill(c.line(pts, 1), CASE[3])                                  # cabo de 1 px
    # um cabo arrebentado que pende para dentro
    c.fill(c.line([(30, 26), (36, 36), (34, 45)], 1), CASE[3])
    c.fill(c.line([(70, 66), (63, 71), (58, 70)], 1), CASE[3])
    for i in range(6):
        P, rect, w, h, b, kind = frame_of(i)
        hw, hh = w / 2, h / 2
        case = rect(-hw, -hh, hw, hh)
        if kind == 'tv':
            case |= rect(-hw + 3, hh, -hw + 7, hh + 4) | rect(hw - 7, hh, hw - 3, hh + 4)
        if kind == 'monitor':
            case |= rect(-2.5, hh, 2.5, hh + 4) | rect(-7, hh + 3, 7, hh + 5)
        if kind == 'totem':
            case |= rect(-hw + 2, -hh - 3, hw - 2, -hh)
        case &= ~c.poly([P(hw + 2, -hh - 2), P(hw - 7, -hh - 2), P(hw - 3, -hh + 3), P(hw + 2, -hh + 7)]) if i % 2 else \
            ~c.poly([P(-hw - 2, hh + 2), P(-hw + 7, hh + 2), P(-hw + 2, hh - 2), P(-hw - 2, hh - 7)])
        if i in (1, 2, 3):                                                 # antena em V de 5 px
            c.fill(c.line([P(-4, -hh - 5), P(0, -hh), P(4, -hh - 5)], 1), CASE[4])
        c.part(case, CASE, pores, core=2, seed=i)
        bot = 3 + (2 if kind in ('phone', 'totem') else 0)
        face = rect(-hw + 1, -hh + 1, hw - 1, hh - bot + 2) & case         # a face rebaixada: moldura de 2 px
        b = 3
        glass = rect(-hw + b, -hh + b, hw - b, hh - bot) & case
        c.fill(face, FRAME)
        c.fill(face & ~shift(face, 1, 1), INK)                             # a sombra do rebaixo, em cima à esquerda
        c.fill(glass, GLASS)
        dead = i in off
        gw, gh = w - 2 * b, h - b - bot
        v0 = -hh + b
        ys, xs = glass.nonzero()
        for y, x in zip(ys, xs):
            if noise(x // 2, y // 2, 30 + i) > 0.7:
                c.body[y, x] = (0x2e, 0x28, 0x44, 255)
        if not dead:
            last = not idle and f == 3 and i == 5
            if last:                                                       # a última: uma linha parada
                c.light(rect(-hw + b, -1, hw - b, 1) & glass, HI, OFF2)
            else:
                text = c.poly([(0, 0), (0, 0), (0, 0)]) & False
                row, v = 0, v0 + 1
                while v < hh - bot - 1:
                    u = -hw + b + 1
                    while u < hw - b - 1:
                        ln = 2 + int(noise(int(u + 40), row, 40 + i) * 7)
                        if noise(int(u + 40), row, 50 + i) > 0.22:
                            text |= rect(u, v, min(u + ln, hw - b - 1), v + 1.9)
                        u += ln + 1.5
                    row, v = row + 1, v + 3
                c.light(text & glass, LIT, OFF2)
                scan = (((f if idle else 1) + i * 1.7) % 4) / 4           # sobe, cada uma na sua fase
                sv = (hh - bot) - 2 - scan * (gh - 4)
                c.light(rect(-hw + b, sv - 2.4, hw - b, sv + 2) & glass, HI, OFF2, 'leds')
                c.light(rect(-hw + b, sv - 0.6, hw - b, sv) & glass, TOP, OFF2, 'leds')
        # a trinca, por cima de tudo
        q = (noise(i, 1, 2) - 0.5) * gw * 0.6
        crack = (c.line([P(q, v0), P(q + 3, v0 + gh * 0.3), P(q - 2, v0 + gh * 0.55), P(q + 2, v0 + gh)], 1)
                 | c.line([P(q + 3, v0 + gh * 0.3), P(hw - b, v0 + gh * 0.18)], 1)
                 | c.line([P(q - 2, v0 + gh * 0.55), P(-hw + b, v0 + gh * 0.75)], 1)) & glass
        c.fill(crack, '#565468')
        # o reflexo diagonal, de dia e de noite
        c.fill(c.line([P(-hw + b, v0 + min(gh, gw) * 0.6), P(-hw + b + min(gh, gw) * 0.6, v0)], 2) & glass, SHINE)
        # botão ou luz de espera
        dot = c.ell(*P(0, hh - bot / 2), 1, 1) & case
        if not dead and kind in ('phone', 'totem'):
            c.light(dot, LIT, OFF2, 'leds')
        elif kind in ('phone', 'totem'):
            c.fill(dot, CASE[0])
    # pixels soltos arrancados das telas
    if idle:
        for j, (x, y) in enumerate(((47, 37), (57, 43), (40, 52), (52, 58), (6, 52), (90, 34), (50, 4), (44, 73))):
            r = (f + j) % 4
            if r < 2:
                c.light(c.ell(x, y - r * 2, 0.5 + (j % 3 == 0), 0.5), HI if r == 0 else LIT, None, free=True)
    c.dim_near_light(steps(CASE))
    c.outline()
    return c


for anim in ('idle', 'contain'):
    save('soberano_ixlaid', anim, [draw(anim, f) for f in range(4)])
