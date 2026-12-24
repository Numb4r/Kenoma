"""As três Artificiais (M6), 32x32, pixel a pixel: viradas para a direita, pés em y=29, sem Costura do Véu (rebites e
janela de núcleo na luz do tipo). Cada build.py chama a sua daqui."""
from veil import Canvas, grow, save

IRON = ['#454f60', '#717e90', '#aab6c4', '#e4ebf2']        # escuro, base, claro, recorte
RUST = ['#5a2a1c', '#8e4526', '#c46a3c', '#f0a070']
BRASS = ['#7a5c1e', '#b8922e', '#f2d15a', '#fff3b0']
GLASS = ['#3f5878', '#6f93b8', '#a9c8e6', '#e8f4ff']
DGLASS = ['#1e1830', '#2e2844', '#4a4266', '#8a80a8']


class Px(Canvas):
    def px(self, pts, color):
        for x, y in pts:
            self.body[y, x] = (*bytes.fromhex(color[1:]), 255)

    def box(self, x0, y0, x1, y1, color):
        self.px([(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)], color)

    def rows(self, x0, y0, rows, legend):
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                if ch != '.':
                    self.px([(x0 + i, y0 + j)], legend[ch])

    def on(self, pts, lit, off, layer='glow'):
        self.px(pts, off)
        for x, y in pts:
            getattr(self, layer)[y, x] = (*bytes.fromhex(lit[1:]), 255)


def rect(x0, y0, w, h):
    return [(x, y) for y in range(y0, y0 + h) for x in range(x0, x0 + w)]


def run(name, draw):
    frames = []
    for f in range(4):
        c = Px(32)
        draw(c, f)
        c.outline()
        frames.append(c)
    save(name, 'idle', frames)
