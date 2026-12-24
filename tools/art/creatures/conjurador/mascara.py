#!/usr/bin/env python3
"""Folha e conferência da Máscara sem boca (M7): sem e com, lado a lado; silhueta, máscara e régua.
Rodar da raiz: tools/art/rodar.sh tools/art/creatures/conjurador/mascara.py"""
import sys
from pathlib import Path

from PIL import Image, ImageChops

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import folha as F  # noqa: E402

SETS = [('conjurador', 'sem máscara'), ('conjurador_mascara', 'com máscara')]


def main():
    rows = []
    for anim in ('idle', 'walk'):
        a, b = (F.strips(HERE / n, anim, 24) for n, _ in SETS)
        for i, (x, y) in enumerate(zip(a, b)):
            # o mapa desenha olhando para a direita e espelha para a esquerda
            row = []
            for side, flip in (('dir', False), ('esq', True)):
                for k in (1, 4):
                    for f, (_, label) in zip((x, y), SETS):
                        im = F.compose(f, F.ESCURO)
                        im = F.up(im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im, k)
                        cell = Image.new('RGBA', (max(im.width, 76), im.height), (0x22, 0x20, 0x30, 255))
                        cell.alpha_composite(im)
                        row.append((cell, f'{anim}{i} {side} {k}x' if label.startswith('sem') else label))
            rows.append(row)
    night = []
    for n, label in SETS:
        im = F.compose(F.strips(HERE / n, 'idle', 24)[0], F.ESCURO, True)
        night.append((F.up(im, 4), f'noite 4x {label}'))
    rows.append(night)
    for k in (1, 4):
        a, b = (F.strips(HERE / n, 'portrait', 96) for n, _ in SETS)
        for i in ((0, 1, 2, 3) if k == 1 else (0,)):
            rows.append([(F.up(F.compose(f[i], F.ESCURO), k), f'retrato {i} {k}x {label}') for f, (_, label) in zip((a, b), SETS)])
    out = HERE.parents[3] / 'docs/art/lancamento/m7-mascara.png'
    F.sheet(rows, out)
    print(out)

    for anim, side in (('idle', 24), ('walk', 24), ('portrait', 96)):
        for layer in ('', '_leds', '_glow', '_map'):
            if anim == 'portrait' and layer == '_map':
                continue
            a, b = (Image.open(HERE / f'{n}_{anim}{layer}.png').convert('RGBA') for n, _ in SETS)
            assert a.size == b.size
            alpha = sum(p != q for p, q in zip(a.getchannel('A').getdata(), b.getchannel('A').getdata()))
            rgb = sum(1 for p in ImageChops.difference(a, b).getdata() if any(p))
            print(f'{anim}{layer}: alfa diferente {alpha} px, cor diferente {rgb} px')
    fails = 0
    for n, label in SETS[1:]:
        fails += F.measure(f'{n} mapa', HERE / n, 24, 'idle', False)
        fails += F.measure(f'{n} retrato', HERE / n, 96, 'portrait', True)
        F.changes(n, HERE / n, 'idle')
    print('ok' if not fails else f'{fails} abaixo do piso')
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())
