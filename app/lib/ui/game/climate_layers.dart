/// As camadas do clima que não são partículas, cada uma um desenho curto no espaço da TELA: só o que está no céu ou cobre a
/// vista (tom, véu, aurora, glitch, rachaduras, estrelas cadentes, as luas da Lua Dupla, o Sol Negro, os olhos da Vigília, o
/// sopro do Conjurador). O arco-íris é do mapa (`rainbow_painter.dart`). O que está no chão é do mapa (`climate_ground.dart`). O tipo vem do `clima.json` (`layer`), os números
/// também. Só visual: posições de enfeite saem de um embaralhador local, nunca do mundo.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../data/climate_catalog.dart';

final _p = ui.Paint()..isAntiAlias = false;

/// Os tipos que esta camada desenha (o teste do catálogo confere o `clima.json` contra eles).
const Set<String> screenLayerKinds = {'particles', 'tint', 'vignette', 'desaturate', 'aurora', 'glitch', 'cracks', 'meteors', 'breath', 'moons', 'black_sun', 'eyes'};

/// Um número em `[0, 1)` fixo para (i, j): posições de enfeite que não pulam de um quadro para o outro.
double _h(int i, int j) {
  var x = (i * 73856093) ^ (j * 19349663) ^ 0x5bd1e995;
  x = (x * 1103515245 + 12345) & 0x7fffffff;
  x = (x * 1103515245 + 12345) & 0x7fffffff;
  return x / 0x7fffffff;
}

ui.Color _c(int argb, double a) => ui.Color(argb).withValues(alpha: a.clamp(0.0, 1.0));

const double _artPx = 2;
(int, int)? _auroraKey;
List<Float32List> _aurora = const [];

/// Os pixels da cortina [i] da aurora em [t], com [cols] colunas: cheia embaixo, rala em cima, em linhas de altura que ondula.
Float32List _auroraBand(int i, double t, int cols) {
  final out = <double>[];
  for (var x = 0; x < cols; x++) {
    final wave = math.sin(x / 19 + t * 0.6 + i * 2.1) + math.sin(x / 7.3 - t * 0.35 + i);
    final foot = (9 + i * 4 + wave * 1.6).round(), top = foot - 7;
    for (var y = math.max(0, top); y <= math.min(19, foot); y++) {
      final up = foot - y; // 0 no pé
      final on = up == 0 ? x % 4 != 0 : (up <= 3 ? (x + y).isEven : (x + 2 * y) % 4 == 0);
      if (on) out..add(x * _artPx + _artPx / 2)..add(y * _artPx + _artPx / 2);
    }
  }
  return Float32List.fromList(out);
}

/// Desenha a camada [l] com opacidade [a] no instante [t] (segundos de jogo). [player] é o Conjurador na tela. [sky] são as
/// vagas dos elementos do céu no HUD (`hud_layout.dart`, `HudLayout.sky`); sem elas, uma posição padrão no alto da tela.
void paintClimateLayer(ui.Canvas canvas, ui.Size view, ClimateLayer l, double a, double t, {required ui.Offset player, bool reduceFlashes = false, Map<String, ui.Rect> sky = const {}}) {
  final w = view.width, h = view.height, rect = ui.Offset.zero & view;
  switch (l.kind) {
    case 'tint':
      canvas.drawRect(rect, ui.Paint()
        ..color = _c(l.color(), a)
        ..blendMode = l.str('blend') == 'multiply' ? ui.BlendMode.multiply : ui.BlendMode.srcOver);
    case 'vignette':
      canvas.drawRect(
        rect,
        ui.Paint()..shader = ui.Gradient.radial(view.center(ui.Offset.zero), math.sqrt(w * w + h * h) / 2, [_c(l.color(), 0), _c(l.color(), a)], [0.45, 1.0]),
      );
    case 'desaturate':
      canvas.drawRect(rect, ui.Paint()
        ..color = ui.Color.fromRGBO(128, 128, 128, a.clamp(0.0, 1.0))
        ..blendMode = ui.BlendMode.saturation);
    case 'aurora':
      // 1.0: três cortinas de pixels soltos só no alto da tela (20 pixels de arte) e uma tinta fraca no resto. Anda aos
      // quartos de segundo: a lista de pixels só é refeita quando o passo muda.
      final cs = l.colors.isEmpty ? [0xFF6BD36A, 0xFF9B7BFF] : l.colors;
      canvas.drawRect(rect, ui.Paint()..color = _c(cs.first, a * 0.08));
      final tick = (t * (reduceFlashes ? 1 : 4)).floor(), key = (tick, w.ceil());
      if (key != _auroraKey) {
        _auroraKey = key;
        _aurora = [for (var i = 0; i < 3; i++) _auroraBand(i, tick / 4, (w / _artPx).ceil())];
      }
      for (final (i, pts) in _aurora.indexed) {
        canvas.drawRawPoints(
          ui.PointMode.points,
          pts,
          ui.Paint()
            ..color = _c(cs[i % cs.length], a)
            ..strokeWidth = _artPx
            ..strokeCap = ui.StrokeCap.square
            ..isAntiAlias = false,
        );
      }
    case 'glitch':
      // Reduzir clarões: troca devagar e fraco, sem piscar.
      final rate = reduceFlashes ? 1.5 : 10.0, tick = (t * rate).floor();
      final cs = l.colors.isEmpty ? [l.color()] : l.colors;
      final n = l.count('count', 8);
      for (var i = 0; i < n; i++) {
        if (_h(i, tick) < 0.4) continue;
        final r = ui.Rect.fromLTWH(_h(i, tick + 1) * w, _h(i, tick + 2) * h, 8 + _h(i, tick + 3) * 60, 2 + _h(i, tick + 4) * 6);
        canvas.drawRect(r, _p..color = _c(cs[i % cs.length], a * (reduceFlashes ? 0.5 : 1)));
      }
    case 'cracks':
      for (var i = 0; i < 4; i++) {
        final path = ui.Path()..moveTo(_h(i, 11) * w, 0);
        var x = _h(i, 11) * w, y = 0.0;
        for (var j = 0; j < 6; j++) {
          x += (_h(i, j) - 0.5) * 40;
          y += h * 0.035;
          path.lineTo(x, y);
        }
        canvas.drawPath(path, ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = _c(l.color(), a * (0.7 + 0.3 * math.sin(t * 1.3 + i))));
      }
    case 'meteors':
      final every = l.val('every_s', 2.5), k = (t / every).floor(), u = (t % every) / every;
      if (u < 0.3) {
        final s = u / 0.3;
        final x0 = _h(k, 1) * w * 0.8, y0 = _h(k, 2) * h * 0.25;
        final x = x0 + s * w * 0.3, y = y0 + s * h * 0.12;
        canvas.drawLine(ui.Offset(x - 26, y - 10), ui.Offset(x, y), ui.Paint()
          ..strokeWidth = 2
          ..color = _c(l.color(), a * (1 - s)));
      }
    case 'breath':
      final u = (t % 3.0) / 3.0;
      if (u < 0.5) {
        final s = u / 0.5;
        canvas.drawCircle(player.translate(6 + s * 6, -26 - s * 10), 2 + s * 4, ui.Paint()..color = _c(l.color(), a * (1 - s)));
      }
    case 'moons':
      // Lua Dupla: as duas luas na faixa do céu do HUD, a segunda menor e violeta, balançando devagar dentro da vaga.
      final r1 = sky['moon'] ?? ui.Rect.fromCenter(center: ui.Offset(w * 0.72, h * 0.2), width: 28, height: 28);
      final r2 = sky['moon2'] ?? ui.Rect.fromCenter(center: ui.Offset(w * 0.6, h * 0.21), width: 20, height: 20);
      final m2 = r2.center.translate(math.sin(t * 0.2) * 1.5, 0);
      canvas.drawCircle(r1.center, r1.shortestSide / 2, _p..color = _c(l.color(), a));
      canvas.drawCircle(m2, r2.shortestSide / 2 - 1.5, _p..color = _c(0xFFB8A8D8, a * 0.9));
      canvas.drawCircle(m2.translate(-2, -1.5), r2.shortestSide / 2 - 3.5, _p..color = _c(0xFF1A1424, a * 0.25));
    case 'black_sun':
      // Sol Negro: um disco escuro com a coroa violeta, na vaga dele no céu do HUD.
      final r = sky['black_sun'] ?? ui.Rect.fromCenter(center: ui.Offset(w * 0.3, h * 0.2), width: 32, height: 32);
      final rad = r.shortestSide / 2;
      canvas.drawCircle(r.center, rad, _p..color = _c(0xFF9B7BFF, a * (0.45 + 0.15 * math.sin(t * 0.8))));
      canvas.drawCircle(r.center, rad - 3, _p..color = _c(0xFF1A1424, a));
    case 'eyes':
      // Vigília: olhos que abrem e fecham entre as nuvens, e um satélite cruzando devagar.
      final n = l.count('count', 5);
      for (var i = 0; i < n; i++) {
        final open = math.sin(t * 0.7 + i * 2.1);
        if (open < 0.2) continue;
        final c = ui.Offset((0.1 + 0.8 * _h(i, 31)) * w, (0.05 + 0.22 * _h(i, 32)) * h);
        final eh = 6 * open;
        canvas.drawOval(ui.Rect.fromCenter(center: c, width: 22, height: eh), _p..color = _c(0xFFE8E4F4, a * 0.6));
        canvas.drawRect(ui.Rect.fromCenter(center: c, width: 4, height: math.max(1, eh - 1)), _p..color = _c(l.color(), a));
      }
      final sx = (t * 9) % (w + 40) - 20;
      canvas.drawRect(ui.Rect.fromLTWH(sx, h * 0.04 + sx * 0.05, 3, 1), _p..color = _c(0xFFE8E4F4, a));
  }
}
