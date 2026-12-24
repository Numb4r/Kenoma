/// 1.0 (M6): a Exposição na tela do mapa: costuras do Véu na borda, mais fechadas a cada faixa. Parada (não pisca nem anda) e
/// sem receber toque.
library;

import 'package:flutter/material.dart';

import '../../core/fnv.dart';
import '../tema.dart';

class VeilSeams extends StatelessWidget {
  const VeilSeams({required this.band, super.key});

  /// 0 (nada) a 3.
  final int band;

  @override
  Widget build(BuildContext context) =>
      band <= 0 ? const SizedBox.shrink() : IgnorePointer(child: RepaintBoundary(child: CustomPaint(key: const Key('veil-seams'), size: Size.infinite, painter: _SeamPainter(band))));
}

class _SeamPainter extends CustomPainter {
  const _SeamPainter(this.band);

  final int band;

  @override
  void paint(Canvas canvas, Size size) {
    const px = 2.0;
    final thread = Paint()..color = KCores.veuVioleta.withValues(alpha: 0.35 + 0.15 * band), light = Paint()..color = KCores.veuClaro.withValues(alpha: 0.3 + 0.2 * band);
    final gap = 44.0 - 10 * band, reach = 4 + 3 * band;
    // Um ponto a cada [gap], com o comprimento sorteado pelo lugar dele: sempre o mesmo desenho.
    void side(double length, void Function(double at, int len, bool cross) stitch) {
      for (var i = 0; i * gap < length; i++) {
        final h = fnv1a64([band, i, length.round()]);
        stitch(((i * gap + hashMod(h, 14)) / px).floorToDouble() * px, reach + hashMod(fnv1a64([h, 1]), reach), hashMod(fnv1a64([h, 2]), 3) == 0);
      }
    }

    for (final right in const [false, true]) {
      side(size.height, (y, len, cross) {
        for (var k = 0; k < len; k++) {
          final x = right ? size.width - (k + 1) * px : k * px, dy = (k ~/ 2) * px;
          canvas.drawRect(Rect.fromLTWH(x, y + dy, px, px), k < 3 ? light : thread);
          if (cross) canvas.drawRect(Rect.fromLTWH(x, y + (len ~/ 2) * px - dy, px, px), thread);
        }
      });
    }
    if (band < 2) return;
    side(size.width, (x, len, _) {
      for (var k = 0; k < len; k++) {
        canvas.drawRect(Rect.fromLTWH(x + (k ~/ 2) * px, k * px, px, px), k < 3 ? light : thread);
      }
    });
  }

  @override
  bool shouldRepaint(_SeamPainter old) => old.band != band;
}
