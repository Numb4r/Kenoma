"""Fusewren (Artificial, Elétrico): ave de ampola de vidro inclinada, cabeça de latão, pernas de arame e cauda de três
fios. Rodar: tools/art/rodar.sh tools/art/creatures/fusewren/build.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1] / 'soberano_oquor'))
from artificial import BRASS, GLASS, IRON, run  # noqa: E402

LIT, TIP, OFF = '#FFD23A', '#FFEE9A', '#7a5c1e'
L = dict(zip('0123', IRON)) | dict(zip('abcd', GLASS)) | dict(zip('wxyz', BRASS))
BULB = ['......ddcc.',
        '....ddccccb',
        '...dcbbbbcb',
        '..dcbbbbbba',
        '.dcbbbbbbaa',
        '.cbbbbbbba.',
        'ccbbbbbbaa.',
        'cbbbbbbaa..',
        'cbbbbaaa...',
        '.bbbaaa....',
        '..aaa......']


def draw(c, f):
    # cauda: três fios de 5 px em leque, que fecha nos quadros 0 e 2
    shut = f in (0, 2)
    tail = ([[(9, 18), (8, 17), (7, 16), (6, 15), (5, 14)], [(9, 20), (8, 20), (7, 20), (6, 20), (5, 20)],
             [(10, 22), (9, 23), (8, 23), (7, 24), (6, 25)]] if not shut else
            [[(9, 19), (8, 18), (7, 18), (6, 17), (5, 17)], [(9, 20), (8, 20), (7, 20), (6, 20), (5, 20)],
             [(9, 21), (8, 22), (7, 22), (6, 22), (5, 23)]])
    for wire in tail:
        c.px(wire[:-1], IRON[1])
        c.on([wire[-1]], LIT, OFF)
    # pernas de arame 1x6 com o pé em T
    for x, tone in ((17, IRON[0]), (13, IRON[1])):
        c.px([(x, y) for y in range(23, 29)], tone)
        c.px([(x - 1, 29), (x, 29), (x + 1, 29)], tone)
    c.rows(9, 13, BULB, L)
    c.box(9, 19, 10, 21, BRASS[1])                                   # o casquilho na base
    c.px([(9, 19), (9, 20)], BRASS[2])
    # o filamento em zigue
    zig = [(12, 20), (13, 19), (14, 18), (13, 17), (14, 16), (15, 17), (16, 16)]
    c.px([(12, 21), (11, 21)], IRON[1])
    c.on(zig, LIT, OFF, 'leds')
    c.on([zig[-1], (16, 15)], TIP, BRASS[1], 'leds')
    # a cabeça de latão 6x6 com bico de 3 px: vira 1 px nos quadros 1 e 3
    t = 1 if f in (1, 3) else 0
    c.px([(19, 13), (20, 13)], IRON[0])
    c.rows(18 + t, 8, ['.yzzx.',
                       'yzyyxx',
                       'yyy0yx',
                       'yyxxxx',
                       'xxxxww',
                       '.wwww.'], L)
    c.px([(24 + t, 11), (25 + t, 11), (26 + t, 12), (24 + t, 12), (25 + t, 12)], IRON[2])
    c.px([(24 + t, 10)], IRON[3])


run('fusewren', draw)
