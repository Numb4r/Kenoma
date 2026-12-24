#!/usr/bin/env python3
"""Folha "antes e depois" do lançamento: docs/art/lancamento/<nome>.png. Antes = creatures/<especie>/antes/.

Uma fileira por espécie, atual à esquerda e novo à direita: o quadro 0 do idle a 1x, 2x e 4x, de noite (tom e
emissivos) e de dia, a silhueta em preto a 2x e o retrato de noite e de dia.
Rodar: python3 tools/art/folha_lancamento.py rust rustling gratekin ...
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent / 'creatures'))
from familia import ART, FONT, INK, compose  # noqa: E402


def load(d: Path, name: str, anim: str, side: int) -> tuple:
    def cut(s: str) -> Image.Image:
        return Image.open(d / f'{name}_{anim}{s}.png').convert('RGBA').crop((0, 0, side, side))
    return cut(''), [cut('_glow'), cut('_leds')]


def block(d: Path, name: str, meta: dict) -> Image.Image:
    side, pw = meta['frame'], meta['portrait']['frame']
    body, ems = load(d, name, 'idle', side)
    sil = Image.new('RGBA', body.size, (200, 196, 186, 255))
    sil.paste((0, 0, 0, 255), (0, 0), body.getchannel('A'))
    parts = [compose(body, ems, z, n) for n in (True, False) for z in (1, 2, 4)]
    parts.append(sil.resize((side * 2, side * 2), Image.NEAREST))
    pz = 2 if pw <= 128 else 1
    parts += [compose(*load(d, name, 'portrait', pw), pz, n) for n in (True, False)]
    out = Image.new('RGBA', (sum(p.width + 8 for p in parts), max(p.height for p in parts)), (24, 22, 40))
    x = 0
    for p in parts:
        out.alpha_composite(p, (x, 0))
        x += p.width + 8
    return out


def main() -> None:
    out, names = sys.argv[1], sys.argv[2:]
    rows = []
    for n in names:
        d = ART / 'creatures' / n
        meta = json.loads((d / f'{n}.json').read_text())
        rows.append((n, block(d / 'antes', n, meta), block(d, n, meta)))
    w = max(a.width + b.width for _, a, b in rows) + 60
    h = sum(a.height + 28 for _, a, _ in rows) + 8
    img = Image.new('RGBA', (w, h), (24, 22, 40))
    dr, y = ImageDraw.Draw(img), 8
    for n, a, b in rows:
        dr.text((8, y), f'{n}: atual | novo', font=FONT, fill=INK)
        img.alpha_composite(a, (8, y + 18))
        dr.line((a.width + 24, y + 18, a.width + 24, y + 18 + a.height), fill=INK, width=2)
        img.alpha_composite(b, (a.width + 40, y + 18))
        y += a.height + 28
    path = ART.parents[1] / 'docs' / 'art' / 'lancamento' / f'{out}.png'
    img.save(path)
    print(path, img.size)


if __name__ == '__main__':
    main()
