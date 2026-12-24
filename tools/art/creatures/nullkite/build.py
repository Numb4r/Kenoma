"""Nullkite (Artificial, Digital): pipa em losango de ferro e vidro escuro trincado, flutuando sobre a própria sombra,
com rabiola de três blocos soltos. Rodar: tools/art/rodar.sh tools/art/creatures/nullkite/build.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1] / 'soberano_oquor'))
from artificial import DGLASS, IRON, rect, run  # noqa: E402
from veil import INK  # noqa: E402

LIT, DIM = '#A8F040', '#62A01E'
OFF, OFF2 = '#3c5a26', '#2c401e'
HALF = [0, 1, 1, 2, 3, 4, 5, 6, 6, 5, 4, 4, 3, 2, 2, 1, 1, 0]     # 18 linhas, meia largura


def draw(c, f):
    up = (0, -1, 0, 1)[f]
    # a sombra no chão
    c.px([(x, y) for x in range(14, 22) for y in (28, 29)], INK)
    cx, top = 17, 5 + up
    for j, h in enumerate(HALF):
        y = top + j
        x0, x1 = cx - h, cx + 1 + h
        for x in range(x0, x1 + 1):
            if x in (x0, x1) or j in (0, len(HALF) - 1) or abs(h - HALF[max(j - 1, 0)]) and x in (x0 + 1, x1 - 1) and j < 8:
                tone = IRON[3] if (x <= cx and j < 8) else (IRON[2] if x <= cx else (IRON[1] if j < 9 else IRON[0]))
            else:
                v = x - cx + (j - 9)
                tone = DGLASS[2] if v < -5 else (DGLASS[1] if v < 3 else DGLASS[0])
                if (x + 2 * y) % 5 == 0:                       # o vidro não é liso
                    tone = DGLASS[2] if v < 1 else DGLASS[1]
            c.px([(x, y)], tone)
    # o brilho e a trinca
    c.px([(14, top + 6), (15, top + 5), (16, top + 4)], DGLASS[3])
    c.px([(21, top + 6), (20, top + 7), (20, top + 8), (19, top + 11), (20, top + 12), (19, top + 13)], IRON[2])
    # a grade 2x2 de quadrados 2x2
    for dx, dy in ((0, 0), (3, 0), (0, 3), (3, 3)):
        c.on(rect(15 + dx, top + 7 + dy, 2, 2), LIT, OFF, 'leds')
    # a rabiola: três blocos soltos descendo para a esquerda, um quadro atrasada
    lag = (0, -1, 0, 1)[(f - 1) % 4]
    for i, (x, y) in enumerate(((10, 19), (7, 22), (3, 24))):
        sway = ((f + i) % 2) * (1 if i else 0)
        c.on(rect(x + sway, y + lag, 2, 2), LIT if i == 0 else DIM, OFF if i == 0 else OFF2)


run('nullkite', draw)
