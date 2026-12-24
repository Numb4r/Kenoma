"""Kit dos Soberanos e das Artificiais (M6): formas viram máscaras, cada máscara ganha volume (luz de cima à
esquerda, núcleo de sombra, recorte, textura do material) e as luzes vão nas camadas leds/glow, com o par apagado
no corpo. Saídas: app/assets/art/veil/<nome>_<anim>{,_leds,_glow}.png, 4 quadros em tira.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / 'app' / 'assets' / 'art' / 'veil'
INK = '#1a1424'


def rgba(h):
    return (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255)


def noise(x, y, k=0):
    v = (int(x) * 73856093) ^ (int(y) * 19349663) ^ ((k + 1) * 83492791)
    v ^= v >> 13
    return ((v * 1274126177) & 0x7fffffff) % 1000 / 1000


def shift(m, dx, dy):
    """m[y - dy, x - dx], False fora."""
    o = np.zeros_like(m)
    h, w = m.shape
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = m[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def grow(m, r=1, diag=False):
    for _ in range(r):
        n = m | shift(m, 1, 0) | shift(m, -1, 0) | shift(m, 0, 1) | shift(m, 0, -1)
        if diag:
            n |= shift(m, 1, 1) | shift(m, -1, -1) | shift(m, 1, -1) | shift(m, -1, 1)
        m = n
    return m


class Canvas:
    def __init__(self, n):
        self.n = n
        self.body = np.zeros((n, n, 4), np.uint8)
        self.leds = np.zeros((n, n, 4), np.uint8)
        self.glow = np.zeros((n, n, 4), np.uint8)

    # máscaras
    def _m(self, fn):
        im = Image.new('1', (self.n, self.n), 0)
        fn(ImageDraw.Draw(im))
        return np.array(im, bool)

    def poly(self, pts):
        return self._m(lambda d: d.polygon([(round(x), round(y)) for x, y in pts], fill=1, outline=1))

    def ell(self, cx, cy, rx, ry):
        y, x = np.mgrid[0:self.n, 0:self.n]
        return ((x - cx) / (rx + 0.25)) ** 2 + ((y - cy) / (ry + 0.25)) ** 2 <= 1

    def line(self, pts, w0, w1=None):
        """Polilinha com largura que vai de w0 a w1 (diâmetro em px)."""
        w1 = w0 if w1 is None else w1
        segs = [math.dist(a, b) for a, b in zip(pts, pts[1:])]
        total, run = sum(segs) or 1, 0
        y, x = np.mgrid[0:self.n, 0:self.n]
        m = np.zeros((self.n, self.n), bool)
        for (ax, ay), (bx, by), ln in zip(pts, pts[1:], segs):
            steps = max(int(ln * 2), 1)
            for i in range(steps + 1):
                t = i / steps
                r = (w0 + (w1 - w0) * (run + ln * t) / total) / 2
                px, py = ax + (bx - ax) * t, ay + (by - ay) * t
                if r <= 0.6:
                    ix, iy = round(px), round(py)
                    if 0 <= ix < self.n and 0 <= iy < self.n:
                        m[iy, ix] = True
                else:
                    m |= (x - px) ** 2 + (y - py) ** 2 <= r * r
            run += ln
        return m

    # pintura
    def fill(self, m, color):
        self.body[m] = rgba(color)
        self.leds[m] = 0
        self.glow[m] = 0

    def part(self, m, ramp, tex=None, core=4, rim=True, ink=True, bias=0.0, seed=0):
        """ramp: do degrau escuro ao claro."""
        if not m.any():
            return
        if ink:
            self.fill(grow(m) & ~m & (self.body[:, :, 3] > 0), INK)
        ys, xs = np.nonzero(m)
        w, h = max(xs.max() - xs.min(), 1), max(ys.max() - ys.min(), 1)
        core = max(1, min(core, min(w, h) // 4))
        low = np.zeros_like(m)
        for d in range(1, core + 1):
            low |= m & ~shift(m, -d, -d)
        high = m & (~shift(m, 1, 1) | ~shift(m, 0, 1)) & ~low
        n = len(ramp)
        cols = [rgba(c) for c in ramp]
        for y, x in zip(ys, xs):
            g = ((x - xs.min()) / w * 0.45 + (y - ys.min()) / h * 0.55)
            lv = 1 + (1 - g) * (n - 2.6) + (noise(x // 2, y // 2, seed) - 0.5) * 1.1 + (noise(x, y, seed + 1) - 0.5) * 0.5 + bias
            if tex:
                lv += tex(x, y)
            lv = int(min(max(round(lv), 0), n - 1))
            if low[y, x]:
                lv = 0 if (noise(x, y, seed + 2) > 0.18) else 1
            elif rim and high[y, x]:
                lv = n - 1 if noise(x // 3, y // 3, seed) > 0.25 else n - 2
            self.body[y, x] = cols[lv]
        self.leds[m] = 0
        self.glow[m] = 0

    def light(self, m, lit, off, layer='glow', free=False):
        """Pixel aceso: a cor na camada (leds pisca, glow fixo) e o par apagado no corpo. free: faísca fora do corpo."""
        if not free:
            m = m & (self.body[:, :, 3] > 0)
            self.body[m] = rgba(off)
        lay = self.leds if layer == 'leds' else self.glow
        other = self.glow if layer == 'leds' else self.leds
        lay[m] = rgba(lit)
        other[m] = 0

    def outline(self):
        solid = self.body[:, :, 3] > 0
        ring = grow(solid) & ~solid & (self.glow[:, :, 3] == 0) & (self.leds[:, :, 3] == 0)
        self.body[ring] = rgba(INK)

    def dim_near_light(self, table):
        """Corpo a até 2 px da luz desce um degrau (table: cor -> degrau abaixo)."""
        em = (self.glow[:, :, 3] > 0) | (self.leds[:, :, 3] > 0)
        near = grow(em, 2) & ~em & (self.body[:, :, 3] > 0)
        src = self.body.copy()
        for a, b in table.items():
            hit = near & (src == rgba(a)).all(axis=2)
            self.body[hit] = rgba(b)


def steps(*ramps):
    """Tabela de um degrau abaixo, para dim_near_light."""
    return {r[i]: r[i - 1] for r in ramps for i in range(1, len(r))}


def stats(frames):
    body, leds, glow = (np.stack([getattr(f, a) for f in frames]) for a in ('body', 'leds', 'glow'))
    op = body[:, :, :, 3] > 0
    em = (leds[:, :, :, 3] > 0) | (glow[:, :, :, 3] > 0)
    comp = []
    for i in range(len(frames)):
        c = body[i].copy()
        for lay in (glow[i], leds[i]):
            c[lay[:, :, 3] > 0] = lay[lay[:, :, 3] > 0]
        comp.append(c)
    chg = []
    for i in range(len(frames)):
        a, b = comp[i], comp[(i + 1) % len(frames)]
        chg.append((a != b).any(axis=2).sum() / max((a[:, :, 3] > 0).sum(), 1))
    edge = any(f[0].any() or f[-1].any() or f[:, 0].any() or f[:, -1].any() for f in op)
    flat = 0
    for i in range(len(frames)):
        c = body[i]
        n = c.shape[0]
        k = 8 if n > 48 else 4
        for y in range(n - k):
            for x in range(n - k):
                t = c[y:y + k, x:x + k]
                if t[:, :, 3].all() and (t == t[0, 0]).all():
                    flat += 1
    return (f'emissivo {em[0].sum() / op[0].sum():.3f} opacos {op[0].sum()} muda {min(chg):.2f}-{max(chg):.2f} '
            f'liso {flat} toca_borda {edge}')


def save(name, anim, frames):
    OUT.mkdir(parents=True, exist_ok=True)
    n = frames[0].n
    for suf, attr in (('', 'body'), ('_leds', 'leds'), ('_glow', 'glow')):
        strip = np.concatenate([getattr(f, attr) for f in frames], axis=1)
        Image.fromarray(strip, 'RGBA').save(OUT / f'{name}_{anim}{suf}.png')
    print(f'{name}_{anim} {n * len(frames)}x{n}: {stats(frames)}')
