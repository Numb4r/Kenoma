"""Folhas do M6: docs/art/lancamento/m6-soberanos.png e m6-artificiais.png.
Cada bicho: noite (corpo com o tom, glow e leds), cinza, silhueta e dia (só o corpo), nos quadros de idle e contain.
Rodar: tools/art/rodar.sh tools/art/creatures/soberano_oquor/folha.py
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parents[1]))
sys.path.insert(0, str(Path(__file__).parent))
from familia import FONT, INK, compose  # noqa: E402
from veil import OUT, ROOT  # noqa: E402

BG = (24, 22, 40, 255)


def frames(name, anim, s):
    def strip(suf):
        im = Image.open(OUT / f'{name}_{anim}{suf}.png').convert('RGBA')
        return [im.crop((i * s, 0, (i + 1) * s, s)) for i in range(4)]
    return list(zip(strip(''), strip('_glow'), strip('_leds')))


def silhouette(b, z):
    o = Image.new('RGBA', b.size, (200, 196, 186, 255))
    o.paste((0, 0, 0, 255), (0, 0), b.getchannel('A'))
    return o.resize((b.width * z, b.height * z), Image.NEAREST)


def sheet(names, s, z, anims, out):
    cell = s * z
    rowh = cell * 4 + 18
    img = Image.new('RGBA', (8 + (cell * 4 + 12) * len(anims), 8 + rowh * len(names)), BG)
    d = ImageDraw.Draw(img)
    for r, n in enumerate(names):
        y = 8 + r * rowh
        d.text((8, y), f'{n}   ({" | ".join(anims)}; noite, cinza, silhueta, dia)', font=FONT, fill=INK)
        for a, anim in enumerate(anims):
            for i, (b, g, l) in enumerate(frames(n, anim, s)):
                x = 8 + a * (cell * 4 + 12) + i * cell
                night = compose(b, [g, l], z, True)
                for k, im in enumerate((night, night.convert('L').convert('RGBA'), silhouette(b, z), compose(b, [g, l], z, False))):
                    img.alpha_composite(im, (x, y + 16 + k * cell))
    path = ROOT / 'docs' / 'art' / 'lancamento' / out
    img.save(path)
    print(path, img.size)


sheet([f'soberano_{n}' for n in ('oquor', 'nalvoth', 'carmaz', 'ixlaid', 'telocvovim', 'o_que_vela', 'choronzon')],
      96, 2, ('idle', 'contain'), 'm6-soberanos.png')
sheet(['cogmule', 'fusewren', 'nullkite'], 32, 4, ('idle',), 'm6-artificiais.png')
