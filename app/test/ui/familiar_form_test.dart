import 'package:flutter/painting.dart' show HSVColor, Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/player/conjurer_balance.dart';
import 'package:kenoma/ui/sprites/player_art.dart';
import 'package:kenoma/ui/sprites/sprite_image.dart';

import 'player_art_test.dart' show argb;

void main() {
  const outline = 0xFF1A1424;
  // A faixa de matiz da cor de cada escola: violeta do Véu, ciano do sinal e o laranja da Essência.
  const hueOf = {School.sealer: (235, 275), School.technomancer: (150, 190), School.shaman: (10, 40)};

  /// A matiz que mais aparece no corpo (fora o contorno e os quase cinzas), em faixas de 5 graus.
  int dominantHue(List<int> px) {
    final n = <int, int>{};
    for (final c in px) {
      if (c == 0 || c == outline) continue;
      final h = HSVColor.fromColor(Color(c));
      if (h.saturation < 0.2) continue;
      n.update(h.hue ~/ 5 * 5, (v) => v + 1, ifAbsent: () => 1);
    }
    return n.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  testWidgets('sem escola, o corpo é violeta; cada escola tem a cor dela como a dominante', (tester) async {
    await tester.runAsync(() async {
      expect(dominantHue(await argb((await loadFamiliarFrames()).first)), inInclusiveRange(235, 275));
      for (final s in School.values) {
        final (lo, hi) = hueOf[s]!;
        expect(dominantHue(await argb((await loadFamiliarFrames(school: s)).first)), inInclusiveRange(lo, hi), reason: s.id);
      }
    });
  });

  testWidgets('cada escola tem o seu acessório: a silhueta e as cores mudam nas quatro formas, em quadros de 24 px', (tester) async {
    await tester.runAsync(() async {
      final looks = <String>{}, shapes = <String>{};
      for (final s in [null, ...School.values]) {
        final frames = await loadFamiliarFrames(school: s);
        expect(frames, hasLength(kPlayerIdleFrames));
        for (final f in frames) {
          expect((f.width, f.height), (mapPlayerPx, mapPlayerPx));
        }
        final px = await argb(frames.first);
        looks.add(px.join(','));
        shapes.add([for (final c in px) c == 0 ? '.' : '#'].join());
      }
      expect(looks, hasLength(4));
      expect(shapes, hasLength(4), reason: 'o acessório aparece na silhueta, não só na cor');
    });
  });
}
