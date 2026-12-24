#!/usr/bin/env python3
"""Folha e régua do Conjurador e do Familiar (M2.1). Usa as funções de ../regua.py com o teto de emissivo da tabela
do M2 (0,04 a 0,10). Rodar da raiz: tools/art/rodar.sh tools/art/creatures/conjurador/folha.py"""
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
CREATURES = HERE.parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(CREATURES))
import regua  # noqa: E402

APP = HERE.parents[3] / 'app/lib/ui/sprites'
PISO = dict(regua.PISO['eco'], emissivo=(0.04, 0.10), remissivo=0.04)
NIGHT, NA = (0x14, 0x10, 0x33), 0.58
CLARO, ESCURO = (0x8B, 0x8C, 0x93), (0x34, 0x39, 0x49)
FORMS = ['neutro', 'sealer', 'technomancer', 'shaman']


def dart_rows(text, name):
    block = text.split(f'const List<String> {name} = [', 1)[1].split('];', 1)[0]
    return re.findall(r"'([^']*)'", block)


def dart_palette(text, name):
    block = text.split(f'{name} = {{', 1)[1].split('};', 1)[0]
    return {k: int(v, 16) for k, v in re.findall(r"'(.)': 0x([0-9A-F]{8})", block)}


def matrix(rows, pal):
    im = Image.new('RGBA', (len(rows[0]), len(rows)))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != '.':
                v = pal[c]
                im.putpixel((x, y), (v >> 16 & 255, v >> 8 & 255, v & 255, 255))
    return im


def current(form):
    if form == 'conjurador':
        t = (APP / 'sprite_data.dart').read_text()
        return matrix(dart_rows(t, 'playerMap24'), dart_palette(t, 'playerPalette'))
    t = (APP / 'familiar_sprite.dart').read_text()
    rows = [list(r) for r in dart_rows(t, 'familiarMap24')]
    pal = dart_palette(t, 'familiarPalette')
    acc = {'technomancer': [(1, 16), (0, 16), (0, 17), (0, 18)], 'shaman': [(1, 7), (1, 8), (0, 7), (0, 8), (0, 9)],
           'sealer': [(13, 9), (14, 10), (13, 11), (14, 12), (13, 13), (14, 14)]}
    over = {'sealer': {'A': 0xFFE8E4F4}, 'technomancer': {'v': 0xFF5FD3C6, 'p': 0xFF3A9A91, 'C': 0xFFE8E4F4, 'A': 0xFFE8E4F4},
            'shaman': {'v': 0xFFFF7A45, 'p': 0xFFC2552B, 'A': 0xFF6BD36A}}
    for y, x in acc.get(form, []):
        rows[y][x] = 'A'
    return matrix([''.join(r) for r in rows], {**pal, **over.get(form, {})})


def strips(base, anim, side):
    out = []
    ims = [Image.open(f'{base}_{anim}{s}.png').convert('RGBA') for s in ('', '_leds', '_glow')]
    for i in range(ims[0].width // side):
        out.append([im.crop((i * side, 0, (i + 1) * side, side)) for im in ims])
    return out


def night(im):
    r, g, b, a = im.split()
    rgb = Image.blend(Image.merge('RGB', (r, g, b)), Image.new('RGB', im.size, NIGHT), NA)
    rgb.putalpha(a)
    return rgb


def compose(layers, ground, dark=False):
    body, leds, glow = layers
    cv = Image.new('RGBA', body.size, ground + (255,))
    cv.alpha_composite(body)
    if dark:
        cv = night(cv)
    cv.alpha_composite(leds)
    cv.alpha_composite(glow)
    return cv


def black(layers):
    cv = Image.new('RGBA', layers[0].size, CLARO + (255,))
    for im in layers:
        sil = Image.new('RGBA', im.size, (0, 0, 0, 255))
        cv.paste(sil, (0, 0), im)
    return cv


def up(im, k):
    return im.resize((im.width * k, im.height * k), Image.NEAREST)


def sheet(rows, path):
    """rows: lista de listas de (imagem, legenda)."""
    w = max(sum(i.width + 8 for i, _ in r) for r in rows) + 8
    h = sum(max(i.height for i, _ in r) + 18 for r in rows) + 8
    cv = Image.new('RGBA', (w, h), (0x22, 0x20, 0x30, 255))
    d = ImageDraw.Draw(cv)
    y = 4
    for r in rows:
        x = 8
        for im, label in r:
            d.text((x, y), label, fill=(220, 220, 230, 255))
            cv.alpha_composite(im, (x, y + 12))
            x += im.width + 8
        y += max(i.height for i, _ in r) + 18
    cv.convert('RGB').save(path)


def blocks(base_dir, name, anims):
    """Seções comuns: quadros a 4x, 1x e 2x nos dois chãos (dia e noite), preto."""
    rows = []
    for anim in anims:
        fr = strips(base_dir / name, anim, 24)
        rows.append([(up(compose(f, ESCURO), 4), f'{anim} {i}') for i, f in enumerate(fr)])
    idle = strips(base_dir / name, anims[0], 24)[0]
    small = []
    for k in (1, 2):
        for gl, g in (('claro', CLARO), ('escuro', ESCURO)):
            for nl, n in (('dia', False), ('noite', True)):
                im = Image.new('RGBA', (76, 48), (0x22, 0x20, 0x30, 255))
                im.alpha_composite(up(compose(idle, g, n), k), (0, 0))
                small.append((im, f'{k}x {gl} {nl}'))
    small.append((up(black(idle), 2), '2x preto'))
    small.append((up(black(idle), 4), '4x preto'))
    rows.append(small)
    return rows


def portraits(base, label):
    fr = strips(base, 'portrait', 96)
    return [(up(compose(f, ESCURO), 3), f'{label} retrato {i}') for i, f in enumerate(fr)]


def measure(label, base, side, anim, retrato):
    body, leds, glow = (regua.frame0(Path(f'{base}_{anim}{s}.png'), side) for s in ('', '_leds', '_glow'))
    m = regua.measure(body, [leds, glow])
    bad = regua.check(m, PISO, retrato)
    print(regua.line(label, m, bad))
    return bool(bad)


def changes(label, base, anim):
    fr = strips(base, anim, 24)
    out = []
    for i, a in enumerate(fr):
        x, y = compose(a, ESCURO), compose(fr[(i + 1) % len(fr)], ESCURO)
        opaque = sum(1 for p in a[0].getchannel('A').getdata() if p)
        out.append(sum(p != q for p, q in zip(x.getdata(), y.getdata())) / opaque)
    print(f'{label} {anim} opacos que mudam: ' + ' '.join(f'{v:.0%}' for v in out))


def main():
    fails = 0
    fam = CREATURES / 'familiar'
    items = [('conjurador', HERE, 'conjurador', 'conjurador_retrato', ['idle', 'walk'])]
    items += [(f, fam, f'familiar_{f}', f'familiar_{f}', ['idle']) for f in FORMS if (fam / f'familiar_{f}_idle.png').exists()]
    famrows = []
    for key, d, name, pname, anims in items:
        pbase = d / name
        fails += measure(f'{name} mapa', d / name, 24, 'idle', False)
        fails += measure(f'{name} retrato', pbase, 96, 'portrait', True)
        for a in anims:
            changes(name, d / name, a)
        new = compose(strips(d / name, 'idle', 24)[0], ESCURO)
        old = current(key)
        head = [(up(compose([old, Image.new('RGBA', old.size), Image.new('RGBA', old.size)], ESCURO), 4), 'atual'),
                (up(new, 4), 'novo')] + portraits(pbase, '')
        rows = [head] + blocks(d, name, anims)
        if key == 'conjurador':
            sheet(rows, HERE / 'folha.png')
        else:
            rows[0][0] = (rows[0][0][0], f'{key}: atual')
            famrows += rows
    if famrows:
        sheet(famrows, fam / 'folha.png')
    print('ok' if not fails else f'{fails} abaixo do piso')
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())
