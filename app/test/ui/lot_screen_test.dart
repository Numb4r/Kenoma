import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/crafting/conditions.dart' show Here;
import 'package:kenoma/crafting/lot_actions.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/ui/craft/bench_screen.dart';
import 'package:kenoma/ui/craft/craft_context.dart';
import 'package:kenoma/ui/lot/lot_painter.dart';
import 'package:kenoma/ui/lot/lot_screen.dart';
import 'package:kenoma/ui/tema.dart' show KFonte;

import '../support/fixtures.dart';

/// 0.29.0: a cena do lote abre, o modo construir põe uma peça na casa tocada e o botão de sair volta.
void main() {
  final data = loadGameData();
  const t0 = 1796000000;
  const home = (lat: -22.8936, lon: -47.0536);

  CraftContext ctx() => CraftContext(
        nowUtc: () => t0,
        here: () => const Here(utc: t0, lat: -22.8936, lon: -47.0536, sunAltDeg: 45, climate: 'clear'),
        hereAt: (lat, lon, t) => Here(utc: t, lat: lat, lon: lon, sunAltDeg: 45, climate: 'clear'),
      );

  testWidgets('abre o lote com o piso e a Bancada, constrói uma parede e sai', (tester) async {
    tester.view.physicalSize = const Size(945, 2100); // 360 dp
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final s = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)
      ..levelOverride = 10
      ..home.cell = latLonToTile(home.lat, home.lon, biomeZoom)
      ..home.setUtc = t0
      ..home.storage['item.lot.wall'] = 2;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          key: const Key('go'),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LotScreen(state: s, data: data, ctx: ctx(), animate: false))),
          child: const Text('ir'),
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('go')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lot-scene')), findsOneWidget);
    expect(s.home.lot.started, isTrue, reason: 'o lote inicial entra ao abrir');
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('lot-build')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lot-tab-wall')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lot-piece-item.lot.wall')));
    await tester.pump();
    // A casa tocada: a câmera está no Conjurador; toque duas casas abaixo do meio (acima fica a Bancada).
    final scene = tester.getRect(find.byKey(const Key('lot-scene')));
    await tester.tapAt(scene.center.translate(0, 2 * kLotCellDp));
    await tester.pump();
    expect(s.home.lot.placed.where((p) => p.item == 'item.lot.wall'), hasLength(1));
    expect(find.text('1'), findsWidgets, reason: 'o contador da paleta baixou');
    expect(piecesLeft(s, 'item.lot.wall'), 1);

    await tester.tap(find.byKey(const Key('lot-exit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lot-scene')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('0.29.1: construir seleciona a peça tocada e mostra Mover, Girar e Retirar; o chão vazio desfaz; Retirar devolve ou avisa', (tester) async {
    tester.view.physicalSize = const Size(945, 2100); // 360 × 800 dp
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final s = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)
      ..levelOverride = 10
      ..home.cell = latLonToTile(home.lat, home.lon, biomeZoom)
      ..home.setUtc = t0;
    // Na fonte do app (a dos testes desenha cada letra com 1 em): a barra cabe numa linha, como no celular.
    await tester.runAsync(() => (FontLoader(KFonte.pixel)..addFont(File('assets/fonts/Silkscreen-Regular.ttf').readAsBytes().then(ByteData.sublistView))).load());
    await tester.pumpWidget(MaterialApp(theme: ThemeData(fontFamily: KFonte.pixel), home: LotScreen(state: s, data: data, ctx: ctx(), animate: false)));
    await tester.pumpAndSettle();
    // O lote novo enquadra o piso inicial no zoom do mapa com a câmera em (0, 0): a casa (x, y) tem o meio em
    // ((x + 0.5) · 32 + 180, (y + 0.5) · 32 + 400).
    Offset cell(int x, int y) => Offset((x + 0.5) * kLotCellDp + 180, (y + 0.5) * kLotCellDp + 400);
    final bench = s.home.lot.placed.firstWhere((p) => p.item == 'item.station.workbench');

    // Fora do Construir, tocar na Bancada abre a Bancada.
    await tester.tapAt(cell(bench.x, bench.y));
    await tester.pumpAndSettle();
    expect(find.byType(CraftBenchScreen), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('lot-build')));
    await tester.pump();
    expect(find.byKey(const Key('lot-selection-bar')), findsNothing);
    await tester.tapAt(cell(bench.x, bench.y));
    await tester.pump();
    expect(find.byKey(const Key('lot-selection-bar')), findsOneWidget, reason: 'tocar na peça seleciona');
    for (final k in ['lot-move', 'lot-turn-selected', 'lot-store']) {
      expect(find.descendant(of: find.byKey(const Key('lot-selection-bar')), matching: find.byKey(Key(k))), findsOneWidget, reason: k);
    }
    expect(find.byType(CraftBenchScreen), findsNothing, reason: 'no Construir, o toque não abre o painel');
    final bar = tester.getRect(find.byKey(const Key('lot-selection-bar')));
    expect(bar.height, lessThan(64), reason: 'os três botões numa linha só (duas dariam ~100)');
    expect(bar.width, lessThanOrEqualTo(3 * 44 + 8), reason: 'só os três ícones e a moldura');
    for (final k in ['lot-move', 'lot-turn-selected', 'lot-store']) {
      final r = tester.getRect(find.byKey(Key(k)));
      expect((r.width, r.height), (44.0, 44.0), reason: '$k: 44 dp de toque');
    }
    // Segurar mostra o nome.
    await tester.longPress(find.byKey(const Key('lot-store')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(data.home.text('lot_store')), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lot-selection-bar')), findsOneWidget, reason: 'segurar não retira nem desfaz');
    expect(s.home.lot.placed.any((p) => p.uid == bench.uid), isTrue);
    expect((bar.center.dx - cell(bench.x, bench.y).dx).abs(), lessThan(120), reason: 'a barra fica perto da peça');

    await tester.tapAt(cell(4, 5)); // chão vazio, fora do piso inicial
    await tester.pump();
    expect(find.byKey(const Key('lot-selection-bar')), findsNothing, reason: 'o chão vazio desfaz a seleção');

    // Sem espaço no Armazém nem na Bolsa: avisa e a peça fica.
    s.home.storage['item.chalk'] = 100000;
    s.inventory['item.chalk'] = 100000;
    await tester.tapAt(cell(bench.x, bench.y));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lot-store')));
    await tester.pump();
    expect(find.text(data.home.text('lot_storage_full').toUpperCase()), findsOneWidget);
    expect(s.home.lot.placed.any((p) => p.uid == bench.uid), isTrue);
    expect(find.byKey(const Key('lot-selection-bar')), findsOneWidget, reason: 'continua selecionada');

    // Com espaço, Retirar devolve ao Armazém e desfaz a seleção.
    s.home.storage.remove('item.chalk');
    s.inventory.remove('item.chalk');
    final before = s.home.storage['item.station.workbench'] ?? 0;
    await tester.tap(find.byKey(const Key('lot-store')));
    await tester.pump();
    expect(s.home.lot.placed.any((p) => p.uid == bench.uid), isFalse);
    expect(s.home.storage['item.station.workbench'], before + 1);
    expect(find.byKey(const Key('lot-selection-bar')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
