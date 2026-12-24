/// O Aklo na tela (docs/lore.md, "Os Que Escutam"): sinais inventados, espelhados, sempre os mesmos para a mesma palavra. Um
/// `{aklo}` no texto vira um bloco deles; nada ali é legível, de propósito.
library;

import 'package:flutter/material.dart';

import '../core/fnv.dart';
import 'colors.dart';

/// Quantos sinais tem a palavra [seed] e o desenho de cada um: 5 linhas de 3 bits, espelhadas em 5 colunas.
List<List<int>> akloWord(String seed) {
  final h = fnv1a64Bytes(seed.codeUnits), n = 4 + hashMod(h, 4);
  return [
    for (var g = 0; g < n; g++)
      [for (var r = 0; r < 5; r++) hashMod(fnv1a64([h, g, r]), 7) + 1],
  ];
}

class _AkloPainter extends CustomPainter {
  const _AkloPainter(this.word, this.color);

  final List<List<int>> word;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color, u = size.height / 5;
    for (final (g, rows) in word.indexed) {
      for (final (y, bits) in rows.indexed) {
        for (var x = 0; x < 5; x++) {
          final b = x < 3 ? x : 4 - x;
          if (bits >> b & 1 == 1) canvas.drawRect(Rect.fromLTWH((g * 6 + x) * u, y * u, u, u), p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_AkloPainter old) => old.word != word || old.color != color;
}

/// [text] com cada `{aklo}` desenhado. [id] escolhe a palavra. O leitor de tela diz "sinais ilegíveis".
Widget akloText(String text, {required String id, TextStyle? style, Color color = kSignal, Key? key}) {
  final parts = text.split('{aklo}');
  if (parts.length == 1) return Text(text, key: key, style: style);
  const h = 15.0;
  return Text.rich(
    key: key,
    TextSpan(style: style, children: [
      for (final (i, t) in parts.indexed) ...[
        if (i > 0)
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Semantics(
              label: 'sinais ilegíveis',
              child: Builder(builder: (_) {
                final word = akloWord('$id:$i');
                return CustomPaint(size: Size((word.length * 6 - 1) * h / 5, h), painter: _AkloPainter(word, color));
              }),
            ),
          ),
        TextSpan(text: t),
      ],
    ]),
  );
}
