import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/ui/menu/works_screen.dart';
import 'package:kenoma/world/work_site.dart' show SiteMiss;

import '../support/fixtures.dart';

/// 0.30.0: o app Obras planta o kit onde o jogador está, lista a obra com o estado, a distância e a manutenção, e só
/// mostra as ações perto dela.
void main() {
  final data = loadGameData();
  const t0 = 1796000000;
  final (px, py) = latLonToTileFraction(-22.8936, -47.0536, biomeZoom);
  final mpc = metersPerCell(-22.8936);

  Future<void> pump(WidgetTester tester, GameState s, {required (double, double) Function() here, SiteMiss miss = SiteMiss.ok}) async {
    tester.view.physicalSize = const Size(945, 2100);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: WorksScreen(state: s, data: data, nowUtc: () => t0, here: here, site: () => (miss: miss, x: px, y: py, biome: 'urban')),
    ));
    await tester.pump();
  }

  testWidgets('trancado antes do 15; no 15, planta o kit e a obra aparece em canteiro, com as ações só perto', (tester) async {
    await pump(tester, GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = 14, here: () => (px, py));
    expect(find.byKey(const Key('works-locked')), findsOneWidget);

    final s = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = 15;
    s.add('item.work.garden', 1);
    var here = (px, py);
    await pump(tester, s, here: () => here, miss: SiteMiss.building);
    await tester.tap(find.byKey(const Key('works-plant-garden')));
    await tester.pump();
    expect(find.text(data.home.works.text('miss_building')), findsOneWidget, reason: 'o motivo de não servir');
    expect(s.works.list, isEmpty);

    await pump(tester, s, here: () => here);
    await tester.tap(find.byKey(const Key('works-plant-garden')));
    await tester.pump();
    expect(s.works.list, hasLength(1));
    final uid = s.works.list.single.uid;
    expect(find.byKey(Key('works-card-$uid')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(Key('works-state-$uid'))).data, startsWith('EM OBRA: 24 H'));
    expect(find.byKey(Key('works-pay-$uid')), findsOneWidget, reason: 'no lugar, as ações');
    expect(find.byKey(const Key('works-plant-garden')), findsNothing, reason: 'o kit saiu da Bolsa');

    here = (px + 100 / mpc, py);
    await pump(tester, s, here: () => here);
    expect(find.byKey(Key('works-pay-$uid')), findsNothing, reason: 'a 100 m, só o estado');
    expect(tester.widget<Text>(find.byKey(Key('works-dist-$uid'))).data, '100 M');
    expect(tester.takeException(), isNull);
  });
}
