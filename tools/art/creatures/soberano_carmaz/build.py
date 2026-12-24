"""Soberano Carmaz (M6): fornalha de ferro em 3/4 sobre quatro pés, boca aberta fora do centro, chaminé dobrada
para trás. Rodar: tools/art/rodar.sh tools/art/creatures/soberano_carmaz/build.py
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1] / 'soberano_oquor'))
from veil import Canvas, noise, save, shift, steps  # noqa: E402

IRON = ['#1e1b22', '#2e2a30', '#4a4248', '#6a5c5c', '#8c7a76']
FIRE, MID, HOT, CORE = '#A82E1C', '#F0502E', '#FF9C7A', '#fffbe6'
OFF = '#5a2a24'


def pores(x, y):
    return -1.4 if noise(x, y, 11) > 0.92 else (1.1 if noise(x // 2, y // 2, 12) > 0.88 else 0)


def draw(anim, f):
    c = Canvas(96)
    k = 0 if anim == 'idle' else min(f, 2) / 2 if f < 3 else 1          # o quanto a boca fechou
    drop = 0 if anim == 'idle' else (1, 3, 5, 6)[f]                      # o corpo baixa 6 px
    idle = anim == 'idle'

    def P(*pts):
        return [(x, y + drop) for x, y in pts]

    def leg(hip, knee, foot, ramp, seed, step):
        hx, hy = hip
        kx, ky = knee[0] + (6 if knee[0] > hx else -6) * (drop / 6), knee[1] + drop * 0.6
        fx, fy = foot[0], foot[1] - step
        m = c.line([(hx, hy + drop), (kx, ky)], 9, 6) | c.line([(kx, ky), (fx, fy)], 6, 4.5)
        d = 1 if fx > hx else -1
        m |= c.poly([(fx - 5, fy + 3), (fx - 3 * d, fy - 2), (fx + 3 * d, fy - 2), (fx + 5, fy + 3)])
        m |= c.line([(fx + 4 * d, fy + 2), (fx + 7 * d, fy + 4)], 2.4, 1)
        c.part(m, ramp, pores, core=2, seed=seed)

    a = (0, 1, 0, 0)[f] if idle else 0
    b = (0, 0, 0, 1)[f] if idle else 0
    # os dois pés de trás, mais escuros
    leg((34, 66), (38, 75), (36, 84), IRON[:4], 41, b)
    leg((68, 62), (76, 70), (77, 82), IRON[:4], 42, a)
    # chaminé dobrada para trás
    pipe = c.line(P((58, 30), (60, 17), (65, 11), (76, 9)), 12, 10)
    c.part(pipe, IRON, pores, core=3, seed=1)
    for q in (P((53, 24), (66, 24)), P((58, 11), (65, 19))):
        c.part(c.line(q, 4), IRON, core=1, seed=2)
    c.part(c.ell(78, 9 + drop, 4, 7), IRON, core=1, seed=3)
    mouthpipe = c.ell(79, 9 + drop, 2, 4.5)
    c.light(mouthpipe, MID if (idle or f < 2) else FIRE, OFF)
    c.light(c.ell(79, 10 + drop, 0.8, 2), HOT if (idle or f < 2) else FIRE, OFF)
    # corpo em 3/4: tampo, face da frente e lado
    top = c.poly(P((20, 30), (34, 20), (70, 22), (58, 32)))
    side = c.poly(P((58, 32), (70, 22), (78, 34), (77, 60), (70, 66), (58, 70)))
    front = c.poly(P((20, 30), (58, 32), (60, 50), (58, 70), (44, 73), (22, 68), (17, 50)))
    c.part(side, IRON[:4], pores, core=3, seed=4)
    c.part(top, IRON, pores, core=1, bias=0.7, seed=5)
    c.part(front, IRON, pores, core=4, seed=6)
    for q in (((18, 33), (59, 35)), ((19, 64), (58, 67))):              # cintas
        band = c.line(P(*q), 4.5)
        c.part(band, IRON[1:], core=1, seed=7)
        for x in range(q[0][0] + 3, q[1][0] - 1, 6):
            y = q[0][1] + (q[1][1] - q[0][1]) * (x - q[0][0]) / (q[1][0] - q[0][0])
            c.part(c.ell(x, y + drop, 1, 1), IRON[2:], core=1, ink=False, seed=8)
    c.part(c.line(P((58, 66), (77, 56)), 4), IRON[1:], core=1, seed=9)
    # grelhas do lado
    for i in range(5):
        slit = c.line(P((62, 40 + i * 5), (73, 34 + i * 5)), 3.2)
        c.part(c.line(P((62, 40 + i * 5), (73, 34 + i * 5)), 5), IRON[:3], core=1, seed=10)
        hot = MID if (i + f) % 3 == 0 else FIRE
        if idle or (i + f) % 2 == 0 or f < 1:
            c.light(slit, hot if (idle or f < 2) else FIRE, OFF)
    # brasa nas frestas: cintas, quinas e o tampo
    cracks = [((20, 37), (25, 41), (22, 46)), ((55, 37), (52, 43), (56, 48), (53, 54)), ((24, 62), (31, 64), (35, 62)),
              ((59, 34), (59, 50), (58, 68)), ((28, 26), (38, 27), (44, 24), (56, 27)), ((63, 26), (68, 24))]
    for i, q in enumerate(cracks):
        m = c.line(P(*q), 2.8)
        c.light(m, (MID if (i + f) % 2 else FIRE) if (idle or f < 2) else FIRE, OFF)
    # o calor por baixo da barriga e nas juntas dos pés
    belly = c.line(P((24, 69), (44, 73), (57, 70), (75, 59)), 2.4)
    c.light(belly, MID if (idle and f % 2 == 0) else FIRE, OFF)
    # a boca, fora do centro, à esquerda
    hw, hh = 15, 13 * (1 - k)
    cx, cy = 35, 50 + drop
    arch = c.poly([(cx + hw * math.cos(t), cy - max(hh, 1) * math.sin(t)) for t in [i * math.pi / 12 for i in range(13)]]
                  + [(cx - hw, cy + 10 * (1 - k)), (cx - 6, cy + 12 * (1 - k)), (cx + hw, cy + 8 * (1 - k))])
    rim = c.line([(cx + (hw + 1) * math.cos(t), cy - (hh + 1) * math.sin(t)) for t in [i * math.pi / 12 for i in range(13)]]
                 + [(cx + hw + 1, cy + 9 * (1 - k)), (cx - 6, cy + 13 * (1 - k)), (cx - hw - 1, cy + 11 * (1 - k)), (cx - hw - 1, cy)], 4)
    if k < 1:
        c.part(rim, IRON[1:], core=1, seed=12)
        c.fill(arch, '#160f14')
        base = cy + 10 * (1 - k)
        tongues = [(-10, 12, 0), (-4, 20, 2), (3, 15, 1), (9, 11, 3)]
        flame = c.ell(cx, base, hw - 2, 4)
        inner = c.ell(cx, base, hw - 6, 2.5)
        for tx, th, ph in tongues:
            h = th * (1 - k) * (1 + 0.28 * math.sin((f + ph) * math.pi / 2))
            sway = 2.5 * math.cos((f + ph) * math.pi / 2)
            flame |= c.poly([(cx + tx - 5, base), (cx + tx + sway, base - h), (cx + tx + 5, base)])
            inner |= c.poly([(cx + tx - 3, base), (cx + tx + sway * 0.6, base - h * 0.6), (cx + tx + 3, base)])
        c.light(flame & arch, MID if (idle or f < 2) else FIRE, OFF, 'leds')
        c.light(flame & arch & shift(flame, 0, 3), HOT if idle or f < 1 else MID, '#6a3228', 'leds')
        c.light(inner & arch, CORE if (idle or f < 1) else HOT, '#7a3c2c', 'leds')
        for yy in range(int(base) - 22, int(base) + 5, 3):              # o apagado em faixas: nada liso
            m = inner & arch
            m[:yy, :] = False
            m[yy + 1:, :] = False
            c.body[m] = (0x4a, 0x20, 0x1c, 255)
        c.light((flame & ~arch) & (c.body[:, :, 3] == 0), MID, None, free=True)
        lip = c.line([(cx - hw, cy + 12 * (1 - k)), (cx - 6, cy + 14 * (1 - k)), (cx + hw, cy + 10 * (1 - k))], 2)
        c.light(lip, FIRE, OFF)
    else:
        c.part(rim, IRON[1:], core=1, seed=12)
        c.light(c.line([(cx - 13, cy + 1), (cx - 4, cy + 3), (cx + 5, cy), (cx + 13, cy + 2)], 1.6), FIRE, OFF, 'leds')
    # os dois pés da frente
    leg((24, 64), (13, 72), (17, 85), IRON, 43, a)
    leg((55, 67), (63, 76), (60, 86), IRON, 44, b)
    for i, (x, y) in enumerate(((13, 72), (63, 76), (38, 75), (76, 70))):
        joint = c.ell(x + (-6 if x < 40 else 6) * (drop / 6) * (i < 2), y + drop * 0.6 * (i < 2), 1.6, 1.6)
        if i < 2:
            c.light(joint, MID if (idle or f < 2) else FIRE, OFF)
    c.dim_near_light(steps(IRON))
    c.outline()
    # calor subindo
    if idle or f == 0:
        for i, (x, y) in enumerate(((76, 8), (83, 12), (86, 7), (70, 5), (30, 22), (43, 17), (50, 14), (22, 24), (66, 14))):
            r = (f + i) % 4
            yy = y - r * 2
            if r < 3 and yy > 1:
                c.light(c.ell(x + (r % 2), yy, 0.5, 1 if i % 3 else 1.5), (HOT, MID, FIRE)[r], None, free=True)
    return c


for anim in ('idle', 'contain'):
    save('soberano_carmaz', anim, [draw(anim, f) for f in range(4)])
