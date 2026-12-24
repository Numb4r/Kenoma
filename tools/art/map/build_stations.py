"""Estações no mundo (M5): 5 estações x 6 biomas, mais o ponto de escavação e o ninho do morador.
Roda da raiz do repo: tools/art/rodar.sh tools/art/map/build_stations.py
Saídas: tools/art/map/out_stations/*.png e a folha docs/art/lancamento/m5-estacoes.png.
Cada PNG: pé no centro da base, contorno #1a1424, luz de cima à esquerda, sem sombra. A marca violeta flutuando em cima
diz o tipo (triângulo, gota, chama, raio, vela) e é a mesma nos 6 biomas."""
import os, random
from PIL import Image, ImageDraw

ROOT = os.getcwd()
OUT = f'{ROOT}/tools/art/map/out_stations'
SHEET = f'{ROOT}/docs/art/lancamento'
for d in (OUT, SHEET): os.makedirs(d, exist_ok=True)

# (claro, base, escuro)
M = {
    'wood': ('9a7a64', '836552', '6b5140'), 'stone': ('a8a092', '8c867a', '6e6658'), 'sacred': ('b0aca4', '8c887e', '5a5474'),
    'metal': ('b4c0c8', '8a949e', '5e6872'), 'iron': ('72768a', '50546a', '3d4254'), 'brick': ('b06a50', '8a4431', '5e3428'),
    'clay': ('cc7655', 'a8604a', '7a3b46'), 'white': ('f0eee0', 'c9c8c0', '8e92a0'), 'blue': ('6c8aa8', '4a6078', '34506b'),
    'green': ('6f9a6a', '4e7a50', '35583c'), 'leaf': ('45905a', '2c7048', '1f5a3a'), 'bamboo': ('b4b47a', '8f9456', '65703c'),
    'water': ('b8dcea', '3b6c9a', '2a5580'), 'cloth': ('a0606a', '7a3b46', '552a34'), 'rust': ('a8785a', '80563e', '5a3a2c'),
}
C1 = {'o': '1a1424', 'dark': '1f2334', 'on': 'ffd98a', 'core': 'fff0b8', 'ember': 'a82e1c', 'v': '9b7bff', 'vl': 'c9b8ff',
      'yellow': 'f2d15a', 'white': 'f0eee0', 'dirt_l': '877a64', 'dirt': '736652', 'dirt_d': '5f5443', 'weed': '64783e'}


class L:
    def __init__(s, w=36, h=36): s.w, s.h, s.g = w, h, {}
    def p(s, x, y, c):
        if 0 <= x < s.w and 0 <= y < s.h: s.g[(x, y)] = C1.get(c, c)
    def r(s, x, y, w, h, c):
        for j in range(h):
            for i in range(w): s.p(x + i, y + j, c)
    def e(s, cx, cy, rx, ry, c):
        for y in range(s.h):
            for x in range(s.w):
                if ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 <= 1: s.p(x, y, c)
    def line(s, x0, y0, x1, y1, c):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1): s.p(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), c)
    def outline(s):
        hit = {(x + dx, y + dy) for x, y in s.g for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))} - set(s.g)
        for x, y in hit: s.p(x, y, 'o')


class G(L):
    """Cena: cada peça é desenhada numa camada, contornada e colada por cima."""
    def add(s, part, outline=True):
        if outline: part.outline()
        s.g.update(part.g)

    def box(s, x, y, w, top, face, m, outline=True):
        """Topo (claro) e face da frente (base); luz à esquerda, sombra à direita."""
        l, b, d = M[m]; p = L()
        p.r(x, y, w, top, l); p.r(x, y + top, w, face, b)
        p.r(x + w - 2, y + top, 2, face, d); p.r(x, y + top, 1, face, l); p.r(x, y + top + face - 1, w, 1, d)
        if w > 7:
            for i in range(x + 3, x + w - 3, 5): p.p(i, y, b)
        s.add(p, outline)

    def cyl(s, x, y, w, h, m):
        l, b, d = M[m]; p = L()
        p.r(x, y + 1, w, h - 2, b); p.r(x + 1, y, w - 2, 1, l); p.r(x + 1, y + h - 1, w - 2, 1, d)
        p.r(x, y + 1, 2, h - 2, l); p.r(x + w - 2, y + 1, 2, h - 2, d); p.r(x + 2, y + 1, w - 4, 1, l)
        s.add(p)

    def bar(s, x, y, w, h, m):
        l, b, d = M[m]; p = L(); p.r(x, y, w, h, b)
        if w >= h: p.r(x, y, w, 1, l)
        else: p.r(x, y, 1, h, l)
        s.add(p)

    def dots(s, pts, c, outline=False):
        p = L()
        for x, y in pts: p.p(x, y, c)
        s.add(p, outline)

    def rect(s, x, y, w, h, c, outline=False):
        p = L(); p.r(x, y, w, h, c); s.add(p, outline)

    def ell(s, cx, cy, rx, ry, c, outline=True):
        p = L(); p.e(cx, cy, rx, ry, c); s.add(p, outline)

    def seg(s, x0, y0, x1, y1, c, outline=False):
        p = L(); p.line(x0, y0, x1, y1, c); s.add(p, outline)


MARKS = {
    'bench': ['..L..', '.LVV.', 'VVVVV'],
    'still': ['.L.', '.V.', 'LVV', 'VVV', '.V.'],
    'sigil': ['.V...', '.VV.V', 'VVVVV', 'VVLVV', '.VVV.'],
    'workshop': ['..LVV', '.LV..', 'VVVVV', '..VV.', 'VV...'],
    'sanctuary': ['.V.', '.L.', '...', 'VVV', 'VVV'],
}
BIOMES = ('urban', 'green', 'water', 'residential', 'lit', 'sacred')
TYPES = tuple(MARKS)
S = {}


def station(t, b):
    def reg(f): S[(t, b)] = f; return f
    return reg


# Coordenadas numa tela de 36 x 36: centro x = 18, chão y = 33 (o contorno fica em 34).
# ---------------- bancada
@station('bench', 'urban')
def _(g):  # bancada de banca fechada: porta de enrolar abaixada e balcão de zinco
    g.box(8, 14, 20, 2, 14, 'green')
    for y in (19, 22, 25): g.rect(9, y, 18, 1, M['green'][2])
    g.box(5, 24, 26, 3, 3, 'metal'); g.bar(7, 31, 2, 3, 'iron'); g.bar(27, 31, 2, 3, 'iron')
    g.rect(16, 28, 4, 2, 'yellow', True)


@station('bench', 'green')
def _(g):  # toco serrado
    p = L(); p.r(9, 22, 18, 10, M['wood'][1]); p.r(9, 22, 3, 10, M['wood'][0]); p.r(23, 22, 4, 10, M['wood'][2])
    p.r(7, 31, 4, 3, M['wood'][1]); p.r(25, 31, 5, 3, M['wood'][2]); p.r(15, 31, 4, 3, M['wood'][2])
    for x in (13, 17, 21): p.r(x, 25, 1, 6, M['wood'][2])
    g.add(p); g.ell(18, 22, 9, 4, 'c8a880'); g.ell(18, 22, 6, 2.5, M['wood'][0], False); g.ell(18, 22, 3.5, 1.5, 'c8a880', False)
    g.seg(22, 20, 26, 15, M['wood'][1], True); g.rect(24, 13, 6, 3, M['metal'][0], True)


@station('bench', 'water')
def _(g):  # mesa de pescador: tábuas, peixe e rede
    g.bar(8, 25, 2, 9, 'wood'); g.bar(26, 25, 2, 9, 'wood'); g.box(5, 20, 26, 5, 3, 'wood')
    g.ell(13, 22, 5, 2, M['metal'][0]); g.dots([(18, 21), (19, 22), (18, 23)], M['metal'][1], True); g.dots([(10, 22)], 'o')
    for i in range(4): g.seg(21 + i * 2, 21, 23 + i * 2, 31, 'c9c4a8')
    g.seg(22, 26, 28, 25, 'c9c4a8'); g.seg(23, 30, 29, 29, 'c9c4a8')


@station('bench', 'residential')
def _(g):  # mesa de dominó da calçada
    g.box(3, 26, 6, 2, 3, 'blue'); g.bar(3, 30, 1, 4, 'iron'); g.bar(8, 30, 1, 4, 'iron')
    g.bar(16, 26, 4, 8, 'iron'); g.box(8, 18, 20, 7, 3, 'wood')
    for x, y in ((11, 19), (17, 21), (22, 19)):
        g.rect(x, y, 4, 2, 'white', True); g.dots([(x + 1, y), (x + 3, y + 1)], 'o')
    g.box(27, 26, 6, 2, 3, 'blue'); g.bar(27, 30, 1, 4, 'iron'); g.bar(32, 30, 1, 4, 'iron')


@station('bench', 'lit')
def _(g):  # balcão de quiosque apagado: toldo listrado e vitrine escura
    g.bar(8, 17, 2, 8, 'iron'); g.bar(26, 17, 2, 8, 'iron'); g.box(5, 13, 26, 4, 2, 'cloth')
    for x in range(8, 30, 6): g.rect(x, 13, 3, 6, 'c9c8c0')
    g.box(6, 23, 24, 3, 8, 'white'); g.rect(9, 28, 18, 3, 'dark', True); g.rect(12, 28, 2, 1, '5a6072')


@station('bench', 'sacred')
def _(g):  # banco de pedra do adro
    g.box(7, 26, 5, 1, 7, 'sacred'); g.box(24, 26, 5, 1, 7, 'sacred'); g.box(4, 21, 28, 4, 4, 'sacred')
    g.box(6, 13, 24, 2, 4, 'sacred'); g.bar(9, 19, 2, 2, 'sacred'); g.bar(25, 19, 2, 2, 'sacred')
    g.dots([(12, 24), (13, 24), (14, 23), (24, 32), (25, 32)], 'weed')


# ---------------- alambique
@station('still', 'urban')
def _(g):  # caixa d'água de laje com serpentina
    g.bar(9, 27, 2, 7, 'iron'); g.bar(21, 27, 2, 7, 'iron')
    g.cyl(7, 14, 18, 14, 'blue'); g.box(9, 11, 14, 3, 1, 'blue')
    g.seg(25, 17, 29, 17, M['clay'][0], True)
    p = L()
    for i, y in enumerate(range(18, 30, 3)): p.line(26, y, 31, y + 1, M['clay'][0]); p.line(31, y + 1, 26, y + 3, M['clay'][1])
    g.add(p); g.rect(25, 30, 5, 4, M['metal'][0], True)


@station('still', 'green')
def _(g):  # bica de bambu com garrafão
    g.bar(8, 14, 4, 20, 'bamboo'); g.rect(8, 19, 4, 1, M['bamboo'][2]); g.rect(8, 27, 4, 1, M['bamboo'][2])
    g.seg(9, 16, 23, 20, M['bamboo'][0]); g.seg(9, 17, 23, 21, M['bamboo'][1]); g.seg(9, 18, 23, 22, M['bamboo'][2], True)
    g.seg(23, 22, 23, 24, 'b8dcea')
    g.rect(21, 23, 4, 2, M['wood'][1], True); g.cyl(17, 25, 12, 9, 'water'); g.rect(19, 27, 1, 4, 'b8dcea')
    g.dots([(5, 33), (6, 32), (13, 33), (14, 32), (6, 31)], M['leaf'][0], True)


@station('still', 'water')
def _(g):  # bomba manual
    g.box(9, 29, 18, 2, 3, 'stone'); g.cyl(14, 17, 8, 13, 'green'); g.box(13, 13, 10, 2, 2, 'green')
    g.seg(18, 12, 7, 17, M['iron'][0]); g.seg(18, 13, 7, 18, M['iron'][1], True); g.rect(5, 17, 3, 3, M['wood'][1], True)
    g.bar(22, 19, 7, 3, 'green'); g.bar(26, 22, 3, 2, 'green'); g.seg(27, 25, 27, 27, 'b8dcea'); g.ell(27, 31, 4, 2.2, '3b6c9a')
    g.dots([(26, 30), (27, 30)], 'b8dcea')


@station('still', 'residential')
def _(g):  # filtro de barro esquecido no muro
    g.box(4, 24, 28, 3, 7, 'stone')
    for x in (10, 18, 26): g.rect(x, 28, 1, 5, M['stone'][2])
    g.cyl(11, 17, 13, 9, 'clay'); g.cyl(12, 9, 11, 9, 'clay'); g.box(13, 7, 9, 2, 1, 'clay'); g.rect(16, 5, 3, 2, M['clay'][1], True)
    g.rect(17, 23, 2, 2, M['metal'][0], True); g.dots([(18, 26)], 'b8dcea')
    g.dots([(5, 24), (6, 23), (7, 24), (6, 25)], M['leaf'][0])


@station('still', 'lit')
def _(g):  # máquina de caldo de cana parada
    g.ell(10, 31, 3, 3, M['iron'][1]); g.ell(26, 31, 3, 3, M['iron'][1])
    g.box(7, 19, 20, 3, 8, 'metal'); g.rect(10, 24, 9, 4, 'dark', True)
    g.ell(25, 17, 5, 5, M['iron'][0]); g.ell(25, 17, 3, 3, M['metal'][1], False); g.dots([(25, 17), (24, 17)], 'o')
    for x in (8, 11, 14): g.seg(x, 18, x + 3, 9, M['bamboo'][1], True); g.dots([(x + 3, 9)], M['bamboo'][0])
    g.rect(21, 24, 4, 3, M['white'][1], True)


@station('still', 'sacred')
def _(g):  # pia de água benta rachada
    g.box(12, 30, 12, 2, 2, 'sacred'); g.bar(15, 22, 6, 8, 'sacred')
    g.box(8, 17, 20, 5, 3, 'sacred'); g.ell(18, 19.5, 8, 2.2, '2a5580'); g.dots([(13, 19), (14, 19), (15, 18)], 'b8dcea')
    g.seg(23, 22, 21, 25, 'o'); g.seg(21, 25, 22, 27, 'o'); g.seg(22, 27, 19, 29, 'o'); g.dots([(21, 31), (22, 33)], '3b6c9a', True)


# ---------------- forja de sigilos
def embers(g, x, y, w):
    g.rect(x, y, w, 2, 'ember'); g.dots([(x + i, y + 1) for i in range(1, w, 2)], 'on')
    g.dots([(x + i, y) for i in range(2, w - 1, 4)], 'core')


@station('sigil', 'urban')
def _(g):  # tambor de brasa de serralheiro
    g.cyl(10, 19, 16, 15, 'rust'); g.rect(11, 23, 14, 1, M['rust'][2]); g.rect(11, 30, 14, 1, M['rust'][2])
    g.ell(18, 20, 8, 3, M['iron'][1]); embers(g, 13, 19, 10)
    g.rect(14, 26, 2, 2, 'on', True); g.rect(20, 26, 2, 2, 'ember', True)
    g.seg(23, 18, 30, 13, M['metal'][0], True)


@station('sigil', 'green')
def _(g):  # churrasqueira de tijolo do parque
    g.box(8, 19, 20, 2, 13, 'brick')
    for y in (24, 28): g.rect(9, y, 18, 1, M['brick'][2])
    for x, y in ((13, 22), (21, 22), (11, 30), (23, 30), (17, 25)): g.rect(x, y, 1, 2, M['brick'][2])
    g.rect(12, 24, 12, 5, 'dark', True); embers(g, 13, 27, 10)
    g.box(6, 16, 24, 2, 2, 'stone'); g.box(14, 7, 8, 2, 7, 'brick')


@station('sigil', 'water')
def _(g):  # fogareiro de lata de pescador
    g.cyl(12, 22, 13, 12, 'metal'); g.rect(13, 25, 11, 1, M['metal'][2]); g.rect(14, 27, 9, 2, M['blue'][1])
    g.rect(15, 30, 6, 3, 'ember', True); g.dots([(16, 31), (18, 32), (19, 31)], 'on')
    g.rect(10, 20, 17, 2, M['iron'][1], True)
    for x, y in ((14, 19), (18, 17), (22, 19)): g.dots([(x, y), (x, y - 1), (x + 1, y)], 'on', True); g.dots([(x + 1, y - 1)], 'ember')
    g.seg(5, 33, 10, 31, M['wood'][1], True); g.seg(26, 33, 32, 32, M['wood'][2], True)


@station('sigil', 'residential')
def _(g):  # forno de barro
    g.box(7, 27, 22, 2, 5, 'brick'); g.ell(18, 23, 10.5, 9, M['clay'][1])
    p = L(); p.e(15, 20, 5, 4, M['clay'][0]); g.add(p, False)
    g.ell(18, 24, 4.5, 4.5, 'dark'); g.rect(14, 25, 9, 3, 'ember'); g.dots([(16, 26), (18, 25), (20, 26), (18, 26)], 'on')
    g.rect(8, 27, 20, 1, M['brick'][0]); g.box(22, 9, 5, 2, 7, 'clay')


@station('sigil', 'lit')
def _(g):  # chapa de carrinho de lanche que não esfria
    g.ell(11, 31, 3, 3, M['iron'][1]); g.ell(25, 31, 3, 3, M['iron'][1])
    g.box(6, 20, 24, 3, 7, 'cloth'); g.rect(7, 25, 22, 2, 'c9c8c0')
    g.box(8, 16, 20, 4, 1, 'iron'); g.rect(10, 17, 16, 2, 'ember'); g.dots([(x, 18) for x in range(11, 26, 3)], 'on')
    for x in (13, 19, 24):
        g.dots([(x, 13), (x + 1, 12), (x + 1, 11), (x, 10)], 'c9c8c0')
    g.seg(29, 21, 32, 18, M['metal'][0], True)


@station('sigil', 'sacred')
def _(g):  # velário de ferro com cera velha
    g.bar(9, 24, 2, 10, 'iron'); g.bar(25, 24, 2, 10, 'iron'); g.box(6, 22, 24, 3, 2, 'iron')
    g.bar(9, 29, 18, 2, 'iron')
    for x, h in ((8, 4), (12, 7), (17, 5), (22, 8), (26, 3)):
        g.rect(x, 22 - h, 2, h, 'c9c4a8', True); g.dots([(x, 22 - h)], 'f0eee0'); g.dots([(x, 20 - h)], 'on', True); g.dots([(x, 19 - h)], 'core', True)
    for x, n in ((11, 3), (19, 4), (24, 2)): g.rect(x, 27, 2, n, 'c9c4a8')


# ---------------- oficina tecnomágica
@station('workshop', 'urban')
def _(g):  # banca de conserto de celular
    g.bar(5, 14, 2, 14, 'iron'); g.box(3, 10, 20, 3, 2, 'blue')
    g.box(5, 23, 26, 3, 8, 'wood'); g.rect(8, 27, 20, 4, M['blue'][2], True)
    g.rect(11, 28, 3, 2, 'on'); g.rect(16, 28, 7, 1, 'c9c8c0')
    for x in (10, 16): g.rect(x, 17, 4, 7, M['iron'][1], True); g.rect(x + 1, 18, 2, 4, 'b8dcea')
    g.seg(23, 22, 28, 18, M['metal'][0], True); g.rect(27, 16, 3, 3, 'on', True)


@station('workshop', 'green')
def _(g):  # caixa de irrigação aberta
    g.box(7, 9, 22, 3, 7, 'green'); g.rect(9, 13, 18, 4, M['green'][2])
    g.box(7, 24, 22, 4, 5, 'green'); g.rect(9, 25, 18, 3, 'dark')
    for x in (12, 18, 24): g.seg(x, 26, x, 19, M['metal'][1], True); g.ell(x + .5, 20, 2.5, 2, M['clay'][0])
    g.seg(29, 31, 32, 33, M['blue'][0], True); g.seg(5, 33, 8, 31, M['blue'][0], True)
    g.rect(16, 30, 4, 2, 'on', True)


@station('workshop', 'water')
def _(g):  # casa de bomba com o painel aceso
    g.box(8, 18, 20, 3, 13, 'white'); g.box(6, 11, 24, 6, 2, 'blue')
    for x in range(9, 30, 4): g.rect(x, 11, 1, 6, M['blue'][2])
    g.rect(11, 24, 6, 9, M['blue'][1], True); g.rect(20, 23, 6, 5, 'dark', True); g.rect(21, 24, 2, 2, 'on'); g.rect(24, 24, 1, 2, 'core'); g.rect(21, 27, 4, 1, 'on')
    g.seg(29, 27, 32, 27, M['metal'][1]); g.seg(32, 27, 32, 33, M['metal'][1], True)


@station('workshop', 'residential')
def _(g):  # caixa de telefone aberta no poste
    g.bar(12, 8, 4, 26, 'stone'); g.rect(8, 9, 12, 2, M['wood'][1], True)
    g.box(13, 15, 14, 1, 14, 'metal'); g.rect(15, 18, 10, 10, 'dark', True)
    for y, c in ((20, 'f2d15a'), (22, 'b05a40'), (24, '6c8aa8'), (26, '6f9a6a')): g.seg(16, y, 23, y + 1, c)
    g.box(27, 16, 4, 1, 13, 'metal'); g.seg(20, 30, 26, 33, 'f2d15a', True); g.seg(8, 9, 3, 12, 'o'); g.seg(20, 9, 30, 8, 'o')


@station('workshop', 'lit')
def _(g):  # totem de recarga sem dono
    g.box(10, 30, 16, 2, 2, 'iron'); g.box(13, 10, 10, 3, 17, 'white')
    g.rect(15, 15, 6, 8, 'dark', True); g.rect(16, 16, 4, 2, 'on'); g.rect(16, 19, 4, 1, '5a6072'); g.rect(16, 21, 2, 1, 'on')
    g.rect(13, 25, 10, 2, M['blue'][1]); g.seg(22, 24, 28, 28, 'o'); g.seg(28, 28, 27, 33, 'o'); g.rect(26, 32, 3, 2, M['iron'][0], True)


@station('workshop', 'sacred')
def _(g):  # caixa de som de quermesse
    g.bar(11, 30, 3, 4, 'iron'); g.bar(22, 30, 3, 4, 'iron'); g.box(8, 11, 20, 3, 17, 'wood')
    g.ell(17.5, 24, 6, 5, 'dark'); g.ell(17.5, 24, 3, 2.5, M['iron'][0], False); g.dots([(16, 23), (17, 23)], 'c9c8c0')
    g.ell(17.5, 17, 3, 2.5, 'dark'); g.dots([(17, 16)], 'c9c8c0'); g.rect(24, 15, 2, 2, 'on')
    for i, x in enumerate(range(4, 31, 4)): g.rect(x, 9, 2, 2, ['b05a40', 'f2d15a', '6c8aa8'][i % 3], True) if not 9 < x < 26 else None
    g.seg(4, 8, 8, 12, 'c9c4a8'); g.seg(28, 12, 31, 8, 'c9c4a8')


# ---------------- oratório
def candle(g, x, base, h):
    g.rect(x, base - h, 2, h, 'c9c4a8', True); g.dots([(x, base - h)], 'f0eee0'); g.dots([(x, base - h - 2)], 'on', True)


@station('sanctuary', 'urban')
def _(g):  # nicho de santo em pilar de viaduto
    g.box(8, 30, 20, 2, 2, 'stone'); g.box(10, 10, 16, 2, 19, 'stone'); g.box(6, 8, 24, 3, 2, 'stone')
    g.ell(18, 19, 5, 6, 'dark'); g.rect(13, 19, 10, 7, 'dark')
    g.rect(16, 18, 4, 8, M['white'][1], True); g.rect(17, 15, 2, 3, 'f0eee0', True); g.rect(16, 21, 1, 5, M['blue'][0])
    g.rect(12, 26, 12, 2, M['wood'][1], True); candle(g, 13, 26, 3); candle(g, 21, 26, 3)


@station('sanctuary', 'green')
def _(g):  # pé de árvore com fitas e velas
    g.bar(15, 18, 6, 14, 'wood'); g.rect(12, 31, 12, 2, M['wood'][2], True)
    g.ell(18, 14, 12, 8, M['leaf'][1]); p = L(); p.e(14, 11, 6, 4, M['leaf'][0]); g.add(p, False)
    p = L(); p.e(23, 18, 6, 3, M['leaf'][2]); g.add(p, False)
    g.rect(15, 23, 6, 2, 'f2d15a', True); g.dots([(15, 25), (15, 26), (15, 27)], 'f2d15a', True); g.dots([(20, 25), (20, 26)], 'b05a40', True)
    g.dots([(10, 21), (10, 22), (10, 23), (10, 24)], '6c8aa8', True); g.dots([(27, 21), (27, 22), (27, 23)], 'b05a40', True)
    for x, h in ((7, 3), (11, 5), (24, 4), (28, 3)): candle(g, x, 34, h)


@station('sanctuary', 'water')
def _(g):  # barquinho de oferenda encalhado
    p = L()
    for y in range(8): p.r(6 + y * 9 // 8, 24 + y, 25 - y * 17 // 8, 1, M['white'][1] if y < 3 else M['blue'][1])
    p.r(6, 24, 25, 1, M['white'][0]); g.add(p); g.rect(9, 25, 19, 1, M['wood'][2])
    for x, c in ((11, 'f0eee0'), (15, 'f2d15a'), (24, 'e58fb0')):
        g.dots([(x, 23), (x + 1, 23), (x + 2, 23), (x + 1, 22), (x + 1, 24)], c, True); g.dots([(x + 1, 23)], 'f2d15a' if c != 'f2d15a' else 'fff0b8')
    candle(g, 20, 24, 6)
    g.ell(8, 33, 5, 1.5, '3b6c9a', False); g.ell(27, 33, 7, 1.5, '3b6c9a', False); g.dots([(6, 32), (26, 32), (27, 32)], 'b8dcea')


@station('sanctuary', 'residential')
def _(g):  # capelinha de esquina
    g.box(9, 30, 18, 2, 2, 'stone'); g.box(10, 19, 16, 1, 10, 'white')
    p = L()
    for y in range(9):
        w = 4 + y * 2
        p.r(18 - w // 2 - 1, 11 + y, w + 2, 1, M['clay'][1]); p.r(18 - w // 2 - 1, 11 + y, max(1, w // 2), 1, M['clay'][0])
    g.add(p); g.rect(17, 6, 2, 5, M['white'][0], True); g.rect(15, 7, 6, 2, M['white'][0], True)
    g.ell(18, 24, 3.5, 3.5, 'dark'); g.rect(15, 24, 7, 5, 'dark', False); g.dots([(17, 27), (18, 27)], 'c9c4a8'); g.dots([(17, 26)], 'on'); g.dots([(17, 25)], 'core')


@station('sanctuary', 'lit')
def _(g):  # altar de balcão com vela elétrica
    g.box(7, 24, 22, 3, 7, 'wood'); g.rect(10, 29, 16, 1, M['wood'][0])
    g.box(9, 12, 14, 1, 10, 'cloth'); g.ell(16, 18, 4, 4, 'f2d15a'); g.ell(16, 18, 2, 2, M['cloth'][2], False)
    g.rect(10, 22, 12, 2, 'c9c8c0', True)
    g.rect(24, 21, 4, 3, M['iron'][1], True); g.rect(25, 16, 2, 5, 'c9c8c0', True); g.rect(25, 13, 2, 3, 'on', True); g.dots([(25, 14)], 'core')
    g.seg(28, 23, 31, 27, 'o'); g.seg(31, 27, 30, 33, 'o')
    g.dots([(11, 21), (12, 20), (13, 21)], 'e58fb0', True)


@station('sanctuary', 'sacred')
def _(g):  # cruzeiro de pedra
    g.box(7, 29, 22, 2, 3, 'sacred'); g.box(11, 25, 14, 2, 2, 'sacred')
    g.bar(16, 8, 5, 17, 'sacred'); g.bar(10, 12, 17, 5, 'sacred')
    g.rect(16, 13, 5, 3, M['sacred'][1]); g.rect(19, 9, 2, 16, M['sacred'][2]); g.rect(10, 16, 17, 1, M['sacred'][2])
    candle(g, 8, 29, 3); candle(g, 26, 29, 4)


# ---------------- montagem
def mark(t):
    rows = MARKS[t]; p = L(len(rows[0]) + 2, len(rows) + 2)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c != '.': p.p(x + 1, y + 1, {'V': 'v', 'L': 'vl'}[c])
    p.outline(); return p


def img(layer, w, h):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    for (x, y), c in layer.g.items():
        if 0 <= x < w and 0 <= y < h: im.putpixel((x, y), tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) + (255,))
    return im


def render(t, b):
    g = G(); S[(t, b)](g)
    obj = img(g, 36, 36); x0, y0, x1, y1 = obj.getbbox()
    half = max(18 - x0, x1 - 18)                                 # pé no centro da base
    w = min(32, max(20, 2 * half)); ob = obj.crop((18 - w // 2, y0, 18 + w // 2, y1))
    if not (18 - w // 2 <= x0 and 18 + w // 2 >= x1): print('cortou', t, b, x0, x1)
    m = img(mark(t), 8, 9).crop(mark_box(t))
    h = max(20, min(32, ob.height + m.height - 1))
    out = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    out.alpha_composite(ob, (0, h - ob.height))
    # a marca flutua no canto de cima à direita, no mesmo lugar para todo tipo
    under = out.crop((w - m.width, 0, w, m.height))
    clash = sum(1 for a, c in zip(under.getdata(), m.getdata()) if a[3] and c[3])
    if clash > 8: print(f'aviso: marca cobre {clash} px em {t}_{b}')
    out.alpha_composite(m, (w - m.width, 0))
    return out


def mark_box(t):
    return (0, 0, len(MARKS[t][0]) + 2, len(MARKS[t]) + 2)


def dig_spot():
    g = G(20, 12)
    def add(p): p.outline(); g.g.update(p.g)
    p = L(20, 12); p.e(10, 7, 8.6, 3.8, C1['dirt']); p.e(8, 5.6, 5, 2, C1['dirt_l']); p.r(9, 8, 7, 2, C1['dirt_d']); add(p)
    for x, y in ((3, 8), (15, 6), (6, 9), (13, 9)): g.p(x, y, 'dirt_d'); g.p(x + 1, y - 1, 'dirt_l')
    p = L(20, 12); p.r(10, 3, 3, 2, 'c9c4a8'); p.p(11, 2, 'f0eee0'); p.p(10, 3, 'f0eee0'); p.p(9, 5, 'c9c4a8'); p.p(10, 5, 'c9c4a8'); add(p)
    return img(g, 20, 12)


def nest(full):
    g = G(22, 14)
    def add(p): p.outline(); g.g.update(p.g)
    p = L(22, 14)
    for cx, cy, k in ((5, 6, 'leaf'), (9, 4, 'bamboo'), (14, 5, 'leaf'), (4, 10, 'bamboo')):
        p.e(cx, cy, 3.6, 2.4, M[k][1]); p.line(cx - 2, cy, cx, cy - 1, M[k][0])
    add(p)
    p = L(22, 14); p.e(9, 9, 6.5, 3.6, M['cloth'][1]); p.e(7.5, 8, 3.5, 1.8, M['cloth'][0]); p.line(7, 11, 13, 9, M['cloth'][2]); add(p)
    p = L(22, 14); p.e(16, 10, 5, 2.8, 'f0eee0'); p.e(16, 9.6, 3.4, 1.5, '8e92a0'); add(p)
    if full:
        p = L(22, 14); p.r(14, 7, 5, 3, 'f2d15a'); p.r(15, 6, 3, 1, 'f2d15a'); p.r(14, 7, 2, 1, 'fff0b8'); p.r(17, 9, 2, 1, 'c9963a'); add(p)
    return img(g, 22, 14)


ALL = {}
for t in TYPES:
    for b in BIOMES:
        ALL[f'station_{t}_{b}'] = render(t, b)
ALL['dig_spot'] = dig_spot(); ALL['dweller_nest'] = nest(False); ALL['dweller_nest_full'] = nest(True)
for n, im in ALL.items(): im.save(f'{OUT}/{n}.png')

# ---------------- folha: linhas = tipo, colunas = bioma no chão dele; embaixo, tudo a 1x
GROUND = {'urban': ('7c8291', '6a707f', '8e94a2'), 'green': ('429658', '2f7446', '5fb26a'), 'water': ('2a5580', '234a70', '3b6c9a'),
          'residential': ('968e80', '847c6f', 'a8a092'), 'lit': ('9094a2', '808492', 'a0a4b0'), 'sacred': ('5a5474', '4a4560', '6c668a')}


def ground(w, h, tones, seed=5):
    rnd = random.Random(seed); im = Image.new('RGBA', (w, h), '#' + tones[0])
    for y in range(h):
        for x in range(w):
            v = rnd.random()
            if v < .1: im.putpixel((x, y), tuple(int(tones[1 if v < .05 else 2][i:i + 2], 16) for i in (0, 2, 4)) + (255,))
    return im


CW, CH = 40, 38
W, H = CW * 7, CH * 5
sheet = Image.new('RGBA', (W, H + 8), '#1a1424')
for i, b in enumerate(BIOMES):
    sheet.paste(ground(CW, H, GROUND[b]), (i * CW, 0))
    for j, t in enumerate(TYPES):
        im = ALL[f'station_{t}_{b}']; sheet.alpha_composite(im, (i * CW + (CW - im.width) // 2, j * CH + CH - 3 - im.height))
sheet.paste(ground(CW, H, GROUND['urban']), (6 * CW, 0))
for j, n in enumerate(('dig_spot', 'dweller_nest', 'dweller_nest_full')):
    im = ALL[n]; sheet.alpha_composite(im, (6 * CW + (CW - im.width) // 2, j * CH + 16))
big = sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST)
one = Image.new('RGBA', (big.width, 5 * 34 + 4), '#a3a7b3')
for j, t in enumerate(TYPES):
    for i, b in enumerate(BIOMES):
        im = ALL[f'station_{t}_{b}']; one.alpha_composite(im, (4 + i * 40, 2 + j * 34 + 32 - im.height))
for i, n in enumerate(('dig_spot', 'dweller_nest', 'dweller_nest_full')): one.alpha_composite(ALL[n], (260 + i * 28, 20))
out = Image.new('RGBA', (big.width, big.height + one.height), '#1a1424'); out.alpha_composite(big, (0, 0)); out.alpha_composite(one, (0, big.height))
d = ImageDraw.Draw(out)
for i, b in enumerate(BIOMES): d.text((i * CW * 4 + 4, H * 4 + 10), b, fill=(240, 238, 224, 255))
out.save(f'{SHEET}/m5-estacoes.png')
for n, im in ALL.items():
    assert not {p[:3] for p in im.getdata() if p[3]} & {(0, 0, 0), (0x5f, 0xd3, 0xc6), (0xff, 0x7a, 0x45)}, n
sz = [im.size for n, im in ALL.items() if n.startswith('station_')]
print(len(ALL), 'pecas; estacoes', min(w for w, h in sz), '-', max(w for w, h in sz), 'x', min(h for w, h in sz), '-', max(h for w, h in sz))
