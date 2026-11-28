import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/dev/dev_tools.dart';
import 'package:kenoma/ui/game/hud_bar.dart';
import 'package:kenoma/ui/game/hud_layout.dart';
import 'package:kenoma/ui/tema.dart' show KFonte;
import 'package:kenoma/world/layered_world.dart';

import '../support/fake_position_source.dart';
import '../support/fixtures.dart';

/// 0.29.1: nenhum texto da barra do topo aparece cortado (reticências, recorte ou passando do espaço), com todo nome de
/// clima do catálogo, nas três larguras do HUD e com o furo da câmera do moto g54. Sem caber, o nome do clima sai inteiro
/// e fica o ícone.
void main() {
  setUpAll(() async {
    await (FontLoader(KFonte.pixel)..addFont(File('assets/fonts/Silkscreen-Regular.ttf').readAsBytes().then(ByteData.sublistView))).load();
  });

  final catalog = loadClimateCatalog();
  final climates = {...catalog.climates.values, ...catalog.eventInfos.values}.toList();

  /// Os textos da barra: nenhum passa da própria caixa, nenhum estoura linhas, todos dentro da barra e fora do furo.
  void expectNothingCut(WidgetTester tester, Rect? hole, String why) {
    final bar = tester.getRect(find.byKey(const Key('hud-bar')));
    for (final e in find.descendant(of: find.byKey(const Key('hud-bar')), matching: find.byType(RichText)).evaluate()) {
      final p = e.renderObject! as RenderParagraph;
      final text = p.text.toPlainText();
      expect(p.didExceedMaxLines, isFalse, reason: '$why: "$text" estourou');
      expect(p.size.width + 0.01, greaterThanOrEqualTo(p.getMaxIntrinsicWidth(double.infinity)), reason: '$why: "$text" cortado');
      final r = MatrixUtils.transformRect(p.getTransformTo(null), Offset.zero & p.size);
      expect(r.left >= bar.left - 0.01 && r.right <= bar.right + 0.01, isTrue, reason: '$why: "$text" fora da barra');
      if (hole != null) expect(r.overlaps(hole.shift(bar.topLeft)), isFalse, reason: '$why: "$text" sob o furo');
    }
  }

  testWidgets('todo nome de clima, em 360, 412 e 480 dp, com e sem o furo: nada cortado, nunca reticências', (tester) async {
    addTearDown(tester.view.reset);
    final tools = DevTools(realSource: FakeGps());
    for (final width in [360.0, 412.0, 480.0]) {
      final bar = hudLayout(Size(width, 800)).bar;
      // O furo do moto g54 em 360 dp (a barra começa na margem).
      for (final hole in [null, Rect.fromLTWH(147 - bar.left, 0, 24, 24)]) {
        for (final w in climates) {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(MaterialApp(
            theme: ThemeData(fontFamily: KFonte.pixel),
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: bar.width,
                  height: bar.height,
                  child: HudBar(
                    nowUtc: () => 1792080000,
                    lat: () => -22.9,
                    seal: ModeSeal(tools: tools, source: ValueNotifier(MapSourceKind.pack), onTap: () {}),
                    battery: () async => 100,
                    weather: () => w,
                    hole: hole,
                  ),
                ),
              ),
            ),
          ));
          await tester.pump();
          final why = '${w.id} em $width dp${hole == null ? '' : ' com furo'}';
          expect(tester.takeException(), isNull, reason: why);
          expectNothingCut(tester, hole, why);
          final shown = find.byKey(const Key('weather-label')).evaluate().isNotEmpty;
          if (!shown) expect(find.byKey(const Key('weather-glyph')), findsOneWidget, reason: '$why: sem o nome, fica o ícone');
          if (width >= 412 && hole == null) expect(shown, isTrue, reason: '$why: com espaço, o nome aparece');
        }
      }
    }
  });
}
