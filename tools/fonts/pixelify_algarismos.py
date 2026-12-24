# /// script
# requires-python = ">=3.11"
# dependencies = ["fonttools"]
# ///
"""1.0: redesenha o 2 e o 5 da Pixelify Sans do app, na mesma grade de 5 × 7 da fonte.

No desenho original o 5 é igual ao S e o 2 lê como 8 no tamanho do corpo ("NV 1S", "0/83"). O 5 ganha o topo reto e o canto,
o 2 a diagonal e a base cheia. A licença (OFL, sem nome reservado) permite a mudança; está anotada em
app/assets/fonts/OFL-PixelifySans.txt. Rodar de novo dá o mesmo arquivo.

    uv run tools/fonts/pixelify_algarismos.py
"""

from pathlib import Path

from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

FONT = Path(__file__).resolve().parents[2] / "app" / "assets" / "fonts" / "PixelifySans.ttf"
X = [(60, 161), (151, 251), (241, 343), (333, 433), (423, 525)]
Y = [(-12, 88), (78, 179), (169, 270), (260, 359), (350, 450), (440, 540), (530, 631)]  # de baixo para cima
DIGITS = {
    "two": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
    "five": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
}

font = TTFont(FONT, recalcTimestamp=False)
for name, rows in DIGITS.items():
    pen = TTGlyphPen(None)
    for r, row in enumerate(rows):
        y0, y1 = Y[len(rows) - 1 - r]
        for c, px in enumerate(row):
            if px == "#":
                x0, x1 = X[c]
                pen.moveTo((x0, y0)); pen.lineTo((x0, y1)); pen.lineTo((x1, y1)); pen.lineTo((x1, y0)); pen.closePath()
    glyph = pen.glyph()
    glyph.flags[0] |= 0x40  # contornos sobrepostos
    font["glyf"][name] = glyph
    font["gvar"].variations[name] = []  # o mesmo desenho em todo peso
font.save(FONT)
print("ok", FONT)
