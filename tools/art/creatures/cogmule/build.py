"""Cogmule (Artificial, Metal): caixote de quatro patas com lampião por cabeça e chave de corda no dorso.
Rodar: tools/art/rodar.sh tools/art/creatures/cogmule/build.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1] / 'soberano_oquor'))
from artificial import BRASS, IRON, RUST, rect, run  # noqa: E402

LIT, CORE = '#93A1B3', '#CCD6E2'
L = dict(zip('0123', IRON)) | dict(zip('abcd', RUST)) | dict(zip('wxyz', BRASS))


def draw(c, f):
    # pernas 2x6 com o joelho de 1 px; as de trás mais escuras
    for x, shade, knee in ((10, IRON[0], -1), (20, IRON[0], 1), (6, IRON[1], -1), (16, IRON[1], 1)):
        c.box(x, 23, x + 1, 25, shade)
        c.box(x + knee, 26, x + knee + 1, 29, shade)
        c.px([(x + knee, 26)], IRON[2])
        c.px([(x + knee + 1, 29), (x + knee + 2, 29)], IRON[0])
    # o caixote em 3/4: tampo, frente 16x10 e a quina do lado
    c.rows(6, 13, ['..3333333333333.',
                   '.22222222222221.'], L)
    c.rows(5, 15, ['32222222222222110',
                   '22212222212222100',
                   '22222222222222100',
                   '21222222222212100',
                   'ccccccccccccccbaa',
                   'bbbbbbbbbbbbbbbaa',
                   '1111111111111100.',
                   '1110111111011100.',
                   '000000000000000..'], L)
    for x in (6, 9, 12, 15, 18):                                   # cinco rebites
        c.px([(x, 19)], RUST[3])
        c.px([(x, 20)], RUST[0])
    # a janela do núcleo, no flanco
    c.box(12, 15, 16, 18, IRON[0])
    core = rect(13, 15, 3, 3)
    c.on(core, LIT, IRON[1])
    c.on([(14, 16)], CORE, IRON[2])
    # o lampião, 2 px acima do dorso; balança um quadro depois da chave
    sway = 1 if f in (2, 3) else 0
    x = 22 + sway
    c.box(21, 14, 23, 16, IRON[0])                                  # o pescoço
    c.rows(x, 9, ['..yz..',
                  '.yyyx.',
                  'xwwwww',
                  '2....1',
                  '2....1',
                  '2....1',
                  'xxxxww'], L)
    c.box(x + 1, 12, x + 4, 14, IRON[0])
    c.on(rect(x + 2, 12, 3, 3), CORE, IRON[1], 'leds')
    # a chave de corda 4x5: aberta (de frente) ou de quina
    key = ['yz.yz', 'x.y.x', 'wx.xw', '..y..', '..x..'] if f in (1, 2) else ['..yz.', '..xy.', '..wx.', '..y..', '..x..']
    c.rows(7, 8, key, L)


run('cogmule', draw)
