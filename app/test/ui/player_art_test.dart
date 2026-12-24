import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/player/conjurer_balance.dart';
import 'package:kenoma/ui/sprites/player_art.dart';
import 'package:kenoma/ui/sprites/sprite_image.dart';

/// Os pixels (ARGB, 0 no transparente) de um quadro.
Future<List<int>> argb(ui.Image img) async {
  final b = (await img.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!;
  return [
    for (var i = 0; i < b.lengthInBytes; i += 4)
      b.getUint8(i + 3) == 0 ? 0 : (b.getUint8(i + 3) << 24) | (b.getUint8(i) << 16) | (b.getUint8(i + 1) << 8) | b.getUint8(i + 2),
  ];
}

void main() {
  const outline = 0xFF1A1424;

  test('a cadência: parado gira os 4 primeiros quadros a 6 por segundo; andando, os 6 seguintes a 10', () {
    expect([for (var i = 0; i < 5; i++) playerFrameAt((i + 0.5) / 6, moving: false)], [0, 1, 2, 3, 0]);
    expect([for (var i = 0; i < 7; i++) playerFrameAt((i + 0.5) / 10, moving: true)], [4, 5, 6, 7, 8, 9, 4]);
  });

  testWidgets('Conjurador: quadros de 24 px, contorno #1a1424, sem preto puro, com o ciano do sinal, legível e do alto ao chão', (tester) async {
    await tester.runAsync(() async {
      final frames = await loadPlayerFramesMap();
      expect(frames, hasLength(kPlayerIdleFrames + kPlayerWalkFrames));
      final seen = <String>{};
      for (final (i, f) in frames.indexed) {
        expect((f.width, f.height), (mapPlayerPx, mapPlayerPx));
        final px = await argb(f);
        expect(px, contains(outline), reason: 'quadro $i');
        expect(px, isNot(contains(0xFF000000)), reason: 'quadro $i');
        expect(px, contains(0xFF5FD3C6), reason: 'o brilho do celular, quadro $i');
        expect(px.where((c) => c != 0).length, greaterThan(50 * 24 * 24 ~/ (18 * 18)), reason: 'legível, quadro $i');
        final rows = [for (var y = 0; y < 24; y++) px.sublist(y * 24, y * 24 + 24).any((c) => c != 0)];
        expect(rows.lastIndexOf(true) - rows.indexOf(true), greaterThanOrEqualTo(20), reason: 'ocupa a altura, quadro $i');
        seen.add(px.join(','));
      }
      expect(seen, hasLength(frames.length), reason: 'nenhum quadro repetido');
    });
  });

  testWidgets('retratos de 96 px, 4 quadros, do Conjurador e das quatro formas do Familiar', (tester) async {
    await tester.runAsync(() async {
      for (final p in [await loadPlayerPortrait(), for (final s in [null, ...School.values]) await loadFamiliarPortrait(school: s)]) {
        expect(p, hasLength(4));
        expect(p.every((f) => f.width == 96 && f.height == 96), isTrue);
      }
    });
  });
}
