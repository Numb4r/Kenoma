import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/crafting/work_actions.dart';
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
      home: WorksScreen(state: s, data: data, nowUtc: () => t0, here: here, site: (def) => (miss: miss, x: px, y: py, biome: 'urban')),
    ));
    await tester.pump();
  }

  testWidgets('trancado antes do 15; no 15, planta o kit e a obra aparece em canteiro, com as ações só perto', (tester) async {
    await pump(tester, GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = 14, here: () => (px, py));
    expect(find.byKey(const Key('works-locked')), findsOneWidget);

    final s = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = 15;
    s.add('item.work.garden', 1);
    var here = (px, py);
    await pump(tester, s, here: () => here, miss: SiteMiss.noRoom);
    await tester.tap(find.byKey(const Key('works-plant-garden')));
    await tester.pump();
    expect(find.textContaining('SEM ÁREA ABERTA A ATÉ 30 M'), findsOneWidget, reason: 'o motivo de não servir');
    expect(find.textContaining('12 × 9 M'), findsOneWidget, reason: 'o tamanho que a Horta precisa');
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
    expect(find.text('1 DE 1'), findsOneWidget, reason: 'o contador');

    here = (px + 100 / mpc, py);
    await pump(tester, s, here: () => here);
    expect(find.byKey(Key('works-pay-$uid')), findsNothing, reason: 'a 100 m, só o estado');
    expect(tester.widget<Text>(find.byKey(Key('works-dist-$uid'))).data, '100 M');
    expect(tester.takeException(), isNull);

    // Desmontar, de perto, com confirmação: "Deixar" não muda nada; "Desmontar" tira a obra da lista.
    here = (px, py);
    await pump(tester, s, here: () => here);
    await tester.ensureVisible(find.byKey(Key('works-dismantle-$uid')));
    await tester.tap(find.byKey(Key('works-dismantle-$uid')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('works-dismantle-no')));
    await tester.pumpAndSettle();
    expect(s.works.standing, hasLength(1));
    await tester.tap(find.byKey(Key('works-dismantle-$uid')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('works-dismantle-yes')));
    await tester.pumpAndSettle();
    expect(s.works.standing, isEmpty);
    expect(find.byKey(Key('works-card-$uid')), findsNothing);
    expect(s.count('item.ref.braided_fiber'), 3, reason: 'metade das 6 Fibras do kit');
  });

  testWidgets('o contador: "2 de 4" no normal e "4 obras · limite 2 (debug)" quando o debug passa do limite', (tester) async {
    final s = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = 20;
    for (final (i, k) in ['garden', 'mine', 'forge', 'observatory'].indexed) {
      plantWork(s, data, data.home.works.byId(k)!.kit, (miss: SiteMiss.ok, x: px + i * 300 / mpc, y: py), 'urban', t0, ignoreRules: true);
    }
    await pump(tester, s, here: () => (px, py));
    expect(find.text('4 OBRAS · LIMITE 2 (DEBUG)'), findsOneWidget);
    s.works.list.removeRange(2, 4);
    await pump(tester, s, here: () => (px, py));
    expect(find.text('2 DE 2'), findsOneWidget);
  });
}
