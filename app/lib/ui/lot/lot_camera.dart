/// A câmera do lote (0.29.1): zoom entre o lote inteiro na tela e o zoom do mapa, a borda do lote segurando a câmera,
/// o enquadramento da área construída ao entrar e a zona morta que segue o Conjurador. Só conta; quem desenha é o
/// `lot_painter.dart`.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import '../../player/lot.dart';
import 'lot_painter.dart' show kLotCellDp;

/// O que a câmera pode mostrar, em casas: o lote mais o anel da borda (a costura).
(double, double) lotSpan(LotGrid g) => (g.min - 1.0, g.max + 2.0);

/// O zoom do mapa é o máximo; o mínimo põe o lote inteiro (com a borda) na tela.
const double kLotMaxZoom = 1;

double lotMinZoom(Size view, LotGrid g) {
  final (lo, hi) = lotSpan(g);
  final cells = (hi - lo) * kLotCellDp;
  return math.min(kLotMaxZoom, math.min(view.width, view.height) / cells);
}

/// Um eixo da câmera: o centro [cam] preso para a borda do lote parar a vista; se o lote cabe inteiro no eixo, no meio.
double _clampAxis(double cam, double halfCells, (double, double) span) {
  final (lo, hi) = span;
  if (hi - lo <= 2 * halfCells) return (lo + hi) / 2;
  return cam.clamp(lo + halfCells, hi - halfCells);
}

/// O centro ([x], [y]) com a borda do lote segurando a câmera no [zoom].
(double, double) clampLotCamera(double x, double y, double zoom, Size view, LotGrid g) {
  final cell = kLotCellDp * zoom, span = lotSpan(g);
  return (_clampAxis(x, view.width / 2 / cell, span), _clampAxis(y, view.height / 2 / cell, span));
}

/// Ao entrar: a área construída (e o Conjurador em [player]) enquadrada, com uma casa de folga (duas em cima, onde as
/// paredes e os objetos sobem). Devolve `(x, y, zoom)`.
(double, double, double) frameLot(LotGrid g, Size view, (int, int) player) {
  var l = player.$1, t = player.$2, r = player.$1, b = player.$2;
  for (final m in [g.floor, g.flat, g.wall, g.object]) {
    for (final (x, y) in m.keys) {
      l = math.min(l, x);
      t = math.min(t, y);
      r = math.max(r, x);
      b = math.max(b, y);
    }
  }
  final w = r - l + 3.0, h = b - t + 4.0;
  final zoom = math.min(view.width / (w * kLotCellDp), view.height / (h * kLotCellDp)).clamp(lotMinZoom(view, g), kLotMaxZoom).toDouble();
  final (x, y) = clampLotCamera((l + r + 1) / 2, (t + b + 1) / 2 - 0.5, zoom, view, g);
  return (x, y, zoom);
}

/// A câmera segue o Conjurador em ([px], [py]): ele pode andar pelo miolo da tela (60% de cada eixo) sem mexer a vista;
/// passando dali, a vista vai junto.
(double, double) followLot(double camX, double camY, double px, double py, double zoom, Size view) {
  final cell = kLotCellDp * zoom, dx = view.width * 0.3 / cell, dy = view.height * 0.3 / cell;
  return (camX.clamp(px - dx, px + dx), camY.clamp(py - dy, py + dy));
}

/// A pinça e o arrastar: o ponto do lote que estava sob [startFocal] (com a câmera em [start] e o zoom [startZoom]) fica
/// sob [focal] no zoom novo.
(double, double) pinchLot((double, double) start, double startZoom, Offset startFocal, Offset focal, double zoom, Size view) {
  final c0 = kLotCellDp * startZoom, c1 = kLotCellDp * zoom;
  final wx = start.$1 + (startFocal.dx - view.width / 2) / c0, wy = start.$2 + (startFocal.dy - view.height / 2) / c0;
  return (wx - (focal.dx - view.width / 2) / c1, wy - (focal.dy - view.height / 2) / c1);
}
