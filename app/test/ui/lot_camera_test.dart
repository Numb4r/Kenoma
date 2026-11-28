import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/crafting/home_actions.dart';
import 'package:kenoma/crafting/lot_actions.dart';
import 'package:kenoma/crafting/lot_example.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/ui/lot/lot_camera.dart';
import 'package:kenoma/ui/lot/lot_painter.dart';

import '../support/fixtures.dart';

/// 0.29.1: a câmera do lote: zoom do lote inteiro ao do mapa, a borda segura a vista, entra enquadrando o que foi
/// construído e segue o Conjurador.
void main() {
  final data = loadGameData();
  const view = Size(360, 800);
  const t0 = 1796000000;

  GameState housed(int level) {
    final s = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)
      ..levelOverride = level
      ..home.cell = latLonToTile(-22.8936, -47.0536, biomeZoom)
      ..home.setUtc = t0;
    ensureLotStarted(s, data);
    return s;
  }

  /// O retângulo do lote (com a borda) que a tela mostra, em casas.
  Rect seen(double x, double y, double zoom) {
    final cell = kLotCellDp * zoom;
    return Rect.fromCenter(center: Offset(x, y), width: view.width / cell, height: view.height / cell);
  }

  test('o zoom vai do lote inteiro na tela ao do mapa', () {
    for (final (level, size) in [(10, 16), (20, 24), (30, 32)]) {
      final g = lotGrid(housed(level), data);
      expect(lotSize(housed(level)), size);
      final z = lotMinZoom(view, g);
      expect(seen(0, 0, z).width, closeTo(size + 2.0, 1e-9), reason: 'o lote e a borda cabem na largura');
    }
    expect(kLotMaxZoom, 1, reason: 'um pixel de arte em 2 dp, como o mapa');
  });

  test('a borda do lote para a câmera; se o lote cabe no eixo, fica no meio', () {
    final g = lotGrid(housed(30), data); // 32 casas: de -16 a 15, com a borda de -17 a 17
    final (x, y) = clampLotCamera(100, -100, 1, view, g);
    final r = seen(x, y, 1);
    expect(r.right, closeTo(17, 1e-9));
    expect(r.top, closeTo(-17, 1e-9));
    final (x2, y2) = clampLotCamera(100, 100, lotMinZoom(view, g), view, g);
    expect(x2, closeTo(0, 1e-9), reason: 'no zoom mínimo, a largura inteira');
    expect(y2, closeTo(0, 1e-9));
  });

  test('ao entrar, a casa de exemplo no lote de 24 aparece inteira', () {
    final s = housed(20);
    buildExampleHouse(s, data, t0);
    final g = lotGrid(s, data);
    final (x, y, zoom) = frameLot(g, view, (0, 1));
    final r = seen(x, y, zoom);
    for (final m in [g.floor, g.wall, g.object, g.flat]) {
      for (final (cx, cy) in m.keys) {
        expect(r.contains(Offset(cx + 0.5, cy + 0.5)), isTrue, reason: '($cx, $cy) fora da tela');
      }
    }
    expect(zoom, lessThan(1), reason: 'a casa passa da largura no zoom do mapa');
    expect(zoom, greaterThanOrEqualTo(lotMinZoom(view, g)));
  });

  test('a câmera segue o Conjurador quando ele sai do miolo, e a pinça mantém o ponto sob os dedos', () {
    final (x, _) = followLot(0, 0, 10, 0, 1, view);
    expect(x, greaterThan(0));
    expect(10 - x, closeTo(view.width * 0.3 / kLotCellDp, 1e-9));
    expect(followLot(0, 0, 1, 1, 1, view), (0, 0), reason: 'no miolo, a vista não mexe');
    const f0 = Offset(100, 300), f1 = Offset(140, 320);
    final (px, py) = pinchLot((2, 3), 1, f0, f1, 0.5, view);
    // O ponto do lote sob f0 antes fica sob f1 depois.
    final before = (2 + (f0.dx - 180) / kLotCellDp, 3 + (f0.dy - 400) / kLotCellDp);
    final after = (px + (f1.dx - 180) / (kLotCellDp * 0.5), py + (f1.dy - 400) / (kLotCellDp * 0.5));
    expect(after.$1, closeTo(before.$1, 1e-9));
    expect(after.$2, closeTo(before.$2, 1e-9));
  });
}
