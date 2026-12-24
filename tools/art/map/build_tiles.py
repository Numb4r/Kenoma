"""Ladrilhos e carimbos de chão (M2) e as costuras do Véu. Roda da raiz: tools/art/rodar.sh tools/art/map/build_tiles.py
Saídas em app/assets/art/map/ (1 px = 1 px de arte, alfa 0 ou 255, ladrilho sem emenda). ground_slab e ground_dirt usam
preto ('um degrau abaixo') e branco ('um degrau acima'), para o código recolorir."""
import os
from PIL import Image

MAP = f'{os.getcwd()}/app/assets/art/map'
os.makedirs(f'{MAP}/veil', exist_ok=True)


class T:
    """Tela toroidal: o que passa de um lado volta pelo outro."""
    def __init__(s, w, h): s.w, s.h, s.g = w, h, {}
    def p(s, x, y, c): s.g[(x % s.w, y % s.h)] = c
    def rows(s, x, y, art, c):
        for j, row in enumerate(art):
            for i, ch in enumerate(row):
                if ch == '#': s.p(x + i, y + j, c)
    def save(s, name):
        im = Image.new('RGBA', (s.w, s.h), (0, 0, 0, 0))
        for (x, y), c in s.g.items(): im.putpixel((x, y), tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) + (255,))
        im.save(f'{MAP}/{name}.png')
        print(f'{name}: {s.w}x{s.h}, {100 * len(s.g) / (s.w * s.h):.0f}% cheio')


BLACK, WHITE = '000000', 'ffffff'

t = T(32, 32)                                                                  # água: 5 claros, 3 escuros, linhas distintas
for x, y, n in ((3, 2, 4), (20, 7, 5), (9, 13, 3), (27, 19, 4), (14, 26, 5)):
    for i in range(n): t.p(x + i, y, '3b6c9a')
for x, y, n in ((13, 4, 3), (2, 22, 5), (22, 30, 4)):
    for i in range(n): t.p(x + i, y, '234a70')
t.save('water_ripple')

t = T(16, 16)                                                                  # neve cheia com 4 furos
for y in range(16):
    for x in range(16): t.p(x, y, 'e4e8f0')
for x, y, art in ((2, 2, ('##.', '###', '.##')), (10, 4, ('.##', '###', '##.')), (4, 10, ('###', '###', '.##')), (12, 12, ('##.', '###', '###')), (8, 0, ('###', '###'))):
    for j, row in enumerate(art):
        for i, ch in enumerate(row):
            if ch == '#': t.g.pop(((x + i) % 16, (y + j) % 16), None)
t.save('snow_cover')

t = T(16, 16)                                                                  # manchas de neve (35%)
for x, y, art in ((1, 1, ('.###..', '######', '######', '.####.')), (10, 2, ('.##.', '####', '####', '.###', '..#.')[:4]),
                  (4, 8, ('.###.', '#####', '#####', '..##.')), (12, 10, ('.###.', '#####', '####.', '.##..')),
                  (0, 13, ('.###', '####', '.##.')), (11, 6, ('.###', '####', '####', '.##.')), (6, 3, ('##.', '###'))):
    t.rows(x, y, art, 'e4e8f0')
for x, y in [k for k in t.g if (k[0], (k[1] + 1) % 16) not in t.g]: t.p(x, y, 'b4bcd0')
t.save('snow_patch')


def patch(t, x, y, art, c): t.rows(x, y, art, c)


t = T(32, 32)                                                                  # laje: juntas a cada 16 e duas manchas
for k in (0, 16):
    for i in range(32):
        if (i + k // 16 * 2) % 5 != 4: t.p(i, k, BLACK); t.p(k, i, BLACK)
patch(t, 5, 6, ('.###.', '#####', '.###.'), WHITE)
patch(t, 22, 23, ('.###.', '#####', '.##..'), BLACK)
t.save('ground_slab')

t = T(32, 32)                                                                  # terra
patch(t, 4, 3, ('..####...', '.#######.', '#########', '.######..', '..###....'), WHITE)
patch(t, 19, 19, ('.#####..', '########', '.######.', '..###...'), BLACK)
for i in range(10): t.p(4 + i, 20 + (i > 5), BLACK); t.p(4 + i, 24 + (i > 5), BLACK)
for x, y in ((24, 6), (16, 12), (28, 14), (11, 29)):
    t.p(x, y, WHITE); t.p(x + 1, y, WHITE); t.p(x, y + 1, BLACK); t.p(x + 1, y + 1, BLACK)
t.save('ground_dirt')

for name, path in (('seam_a', (2, 1, 0, 1, 2, 1, 0, 1, 2)), ('seam_b', (0, 0, 1, 2, 2, 1, 0, 0, 1)), ('seam_c', (1, 2, 1, 0, 0, 1, 2, 2, 1))):
    t = T(9, 3)
    for x, y in enumerate(path): t.p(x, y, '9b7bff')
    hi = {'seam_a': 2, 'seam_b': 6, 'seam_c': 4}[name]
    t.p(hi, path[hi], 'c9b8ff')
    t.save(f'veil/{name}')
