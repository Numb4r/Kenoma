/// 0.31.0 (etapa 1c): os controles do instrumento em forma de controle de videogame, para a sequência ficar fácil de
/// lembrar. Uma cruz de quatro direções e um botão redondo de ação ao lado. A nota mais grave fica na ação e as outras sobem
/// por baixo, direita, esquerda e cima. As canções se mostram pelos mesmos símbolos (pauta e lista). Símbolos e cores são do
/// Kenoma, desenhados aqui: setas de pixel e um anel, sem letra nem ícone de marca. Valem para o laboratório de som e para o
/// app do instrumento na etapa 2.
library;

import 'package:flutter/material.dart';

import '../colors.dart';
import '../pressable.dart';

/// O símbolo de cada nota (1 a 5, da mais grave à mais aguda).
enum NoteSymbol { action, down, right, left, up }

NoteSymbol noteSymbol(int k) => NoteSymbol.values[k - 1];

/// A cor de cada nota, na ordem: ação laranja da Essência, baixo âmbar, direita verde-azulado do sinal, esquerda violeta do
/// Véu, cima rosa.
const kNoteColors = [kEssence, Color(0xFFE8C547), kSignal, kVeil, Color(0xFFE86FA8)];

/// O símbolo da nota [k] em [rect]: a seta em escada de pixel (8 × 8 px de arte) ou o anel da ação.
void paintNoteSymbol(Canvas c, Rect rect, int k, {Color? color}) {
  final paint = Paint()..color = color ?? kNoteColors[k - 1];
  final px = rect.shortestSide / 8;
  final o = rect.center - Offset(px * 4, px * 4);
  void cell(int x, int y) => c.drawRect(Rect.fromLTWH(o.dx + x * px, o.dy + y * px, px, px), paint);
  final sym = noteSymbol(k);
  if (sym == NoteSymbol.action) {
    // Anel de 8 × 8 com o miolo vazado: lê como "o botão redondo" sem ser o de nenhum controle.
    const ring = ['..####..', '.######.', '###..###', '##....##', '##....##', '###..###', '.######.', '..####..'];
    for (final (y, row) in ring.indexed) {
      for (var x = 0; x < 8; x++) {
        if (row[x] == '#') cell(x, y);
      }
    }
    return;
  }
  // Seta para cima em 8 × 8 (ponta e haste), girada para as outras direções.
  const up = ['...##...', '..####..', '.######.', '########', '...##...', '...##...', '...##...', '...##...'];
  for (final (y, row) in up.indexed) {
    for (var x = 0; x < 8; x++) {
      if (row[x] != '#') continue;
      switch (sym) {
        case NoteSymbol.up:
          cell(x, y);
        case NoteSymbol.down:
          cell(x, 7 - y);
        case NoteSymbol.left:
          cell(y, x);
        case NoteSymbol.right:
          cell(7 - y, x);
        case NoteSymbol.action:
          break;
      }
    }
  }
}

/// Um símbolo de nota como widget (lista de canções, cola).
class NoteGlyph extends StatelessWidget {
  const NoteGlyph(this.k, {this.size = 16, super.key});

  final int k;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _GlyphPainter(k)));
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.k);
  final int k;

  @override
  void paint(Canvas c, Size size) => paintNoteSymbol(c, Offset.zero & size, k);

  @override
  bool shouldRepaint(_GlyphPainter old) => old.k != k;
}

/// A sequência de uma canção em símbolos, numa linha.
class NoteRow extends StatelessWidget {
  const NoteRow(this.notes, {this.size = 16, super.key});

  final List<int> notes;
  final double size;

  @override
  Widget build(BuildContext context) => Wrap(spacing: size / 3, children: [for (final k in notes) NoteGlyph(k, size: size)]);
}

/// O controle: a cruz à esquerda (cima, baixo, esquerda, direita) e o botão redondo de ação à direita, para os dois
/// polegares ou um só. Cada braço da cruz tem [cell] dp (72 por padrão, bem acima dos 48 dp) e a ação, 1,3 vez isso.
class NotePad extends StatelessWidget {
  const NotePad({required this.onNote, this.enabled = true, this.cell = 72, super.key});

  final void Function(int k) onNote;
  final bool enabled;
  final double cell;

  Widget _button(int k, {required bool round}) {
    final color = kNoteColors[k - 1];
    final size = round ? cell * 1.3 : cell;
    return Pressable(
      key: Key('note-pad-$k'),
      onTap: () => enabled ? onNote(k) : null,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: enabled ? color.withValues(alpha: 0.22) : kPanel,
          shape: round ? BoxShape.circle : BoxShape.rectangle,
          border: Border.all(color: enabled ? color : kPanelLine, width: 3),
        ),
        child: Center(child: NoteGlyph(k, size: (size * 0.45 / 8).floorToDouble() * 8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gap = SizedBox(width: cell, height: cell);
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.center, children: [
      Column(mainAxisSize: MainAxisSize.min, children: [
        Row(mainAxisSize: MainAxisSize.min, children: [gap, _button(5, round: false), gap]),
        Row(mainAxisSize: MainAxisSize.min, children: [_button(4, round: false), gap, _button(3, round: false)]),
        Row(mainAxisSize: MainAxisSize.min, children: [gap, _button(2, round: false), gap]),
      ]),
      _button(1, round: true),
    ]);
  }
}
