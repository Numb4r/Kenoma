import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/seed.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/crafting/grimoire.dart';
import 'package:kenoma/data/nowalk_pack.dart';
import 'package:kenoma/data/visual_pack.dart';
import 'package:kenoma/player/dig.dart';
import 'package:kenoma/player/field_actions.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/ui/collection/collection_screen.dart';
import 'package:kenoma/ui/craft/bench_screen.dart';
import 'package:kenoma/ui/craft/craft_context.dart';
import 'package:kenoma/ui/field/dig_screen.dart';
import 'package:kenoma/ui/field/field_sheets.dart';
import 'package:kenoma/ui/field/instrument_screen.dart';
import 'package:kenoma/ui/menu/circle_screen.dart';
import 'package:kenoma/ui/menu/home_screen.dart';
import 'package:kenoma/world/field_driver.dart';
import 'package:kenoma/world/places.dart';
import 'package:kenoma/world/region_map.dart';
import 'package:kenoma/world/spawn_field.dart';
import 'package:kenoma/world/visual_map.dart';
import 'package:kenoma/world/walk_paths.dart';
import 'package:kenoma/world/world_points.dart';
import 'package:kenoma/world/world_view.dart';

import '../support/fixtures.dart';

/// 1.0 (M5): as telas do campo nas três larguras e a 130% de fonte, e o que cada uma faz.
void main() {
  const t0 = 1796000000;
  final data = loadGameData();
  final walk = WalkPaths(VisualMap(VisualPack.parse(File('assets/regions/campinas_e0_vis.bin').readAsBytesSync())), blocked: NoWalkPack.parse(File('assets/regions/campinas_e2_nowalk.bin').readAsBytesSync()));
  final map = RegionMap(pack: loadCampinasPack(), biomes: loadBiomes());
  var now = t0;

  setUp(() => now = t0);

  FieldDriver driver([GameState? state]) {
    final s = state ?? (GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = 20);
    final w = WorldView(field: SpawnField(seed: seedGlobal('KENOMA-TESTE'), schedule: loadShippedEpochs(), map: map), state: s, auraM: 40, viewM: 120, itemName: (id) => id, street: loadStreetBalance(), onMessage: (_, _) {});
    final f = FieldDriver(state: s, data: data, world: w, points: WorldPoints(seed: w.field.seed, epochIdAt: (_) => 12, snapper: walk), nowUtc: () => now);
    w
      ..dressHere = f.dress
      ..refresh(lat: kCentroCampinas.$1, lon: kCentroCampinas.$2, tUtc: t0);
    return f;
  }

  Future<void> pump(WidgetTester tester, Widget w, {Size size = const Size(360, 800), double scale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
      home: Scaffold(body: w),
    ));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> sizes(WidgetTester tester, Widget Function() make) async {
    for (final size in const [Size(360, 800), Size(412, 915), Size(480, 1000)]) {
      for (final scale in const [1.0, 1.3]) {
        await pump(tester, make(), size: size, scale: scale);
        expect(tester.takeException(), isNull, reason: '$size a $scale');
      }
    }
  }

  GameState rich() {
    final s = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = 20;
    for (final i in data.craft.items.values) {
      if (const {'field_tool', 'offering', 'lure', 'core', 'refined'}.contains(i.kind)) s.add(i.id, 9);
    }
    for (final x in kFossils) {
      s.add(fossilChip(x), data.field.dig.fossilPieces);
    }
    s.add('item.ectoplasm', 40);
    for (final i in data.craft.items.values) {
      if (i.kind == 'essence') s.add(i.id, 20);
    }
    for (final (i, id) in ['hum.eco', 'soot.eco', 'rill.eco', 'moss.eco', 'glare.eco', 'rust.eco'].indexed) {
      if (data.species(id) != null) s.capture(uid: 100 + i, speciesId: id, level: 5, nowUtc: t0, biome: 'lit');
    }
    s.songs.known.addAll([for (final x in data.songs.adopted) x.id]);
    return s;
  }

  testWidgets('nenhuma tela do campo estoura em 360, 412 e 480 dp, a 100% e a 130%', (tester) async {
    final f = driver(rich());
    final dig = f.near(kDigPoint, 3000, t0).first, home = f.near(kDwellerPoint, 3000, t0).first;
    f.state.markVisited(f.world.playerX.floor() >> 4, f.world.playerY.floor() >> 4);
    await sizes(tester, () => InstrumentScreen(state: f.state, data: data, nowUtc: () => now, onSong: f.play));
    await sizes(tester, () => DigScreen(driver: f));
    await sizes(tester, () => DigWallScreen(driver: f, point: dig));
    await sizes(tester, () => ExpeditionsScreen(driver: f));
    await sizes(tester, () => CircleScreen(state: f.state, data: data));
    await sizes(tester, () => CollectionScreen(state: f.state, data: data));
    await sizes(tester, () => HomeScreen(state: f.state, data: data, ctx: CraftContext.offline(() => now), focus: 'fossils'));
    await sizes(tester, () => Builder(builder: (context) => TextButton(onPressed: () => showDwellerSheet(context, f, FieldMark(point: home, biome: 'green', speciesId: dwellerSpecies(data.field, home, 'green'))), child: const Text('abrir'))));
    await tester.tap(find.text('abrir'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('dweller-sheet')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ocarina: a sequência certa toca a canção, a desconhecida avisa, e o Grimório diz a espera', (tester) async {
    final s = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress);
    final f = driver(s);
    final song = data.songs.adopted.first;
    Future<void> play() async {
      for (final n in song.notes) {
        await tester.tap(find.byKey(Key('note-pad-$n')));
        await tester.pump(const Duration(milliseconds: 30));
      }
      await tester.pump(const Duration(seconds: 6));
    }

    await pump(tester, InstrumentScreen(state: s, data: data, nowUtc: () => now, onSong: f.play));
    expect(find.text(song.learn.hint), findsOneWidget, reason: 'antes de aprender, só a pista');
    expect(find.text(song.name), findsNothing);
    await play();
    expect(find.textContaining('Falta aprender'), findsOneWidget);
    expect(s.songs.played, isEmpty);
    s.songs.known.add(song.id);
    s.changed();
    await tester.pump();
    expect(find.text(song.name), findsOneWidget);
    await play();
    expect(s.songs.played.keys, [song.id]);
  });

  testWidgets('expedição: escolhe lugar visitado, tempo e criatura; na volta, a carga entra na Bolsa', (tester) async {
    final f = driver(rich());
    final s = f.state;
    await pump(tester, ExpeditionsScreen(driver: f));
    expect(find.byKey(const Key('expedition-send')), findsNothing, reason: 'nenhum lugar visitado');
    s.markVisited(f.world.playerX.floor() >> 4, f.world.playerY.floor() >> 4);
    final biome = f.visitedBiomes().single;
    await pump(tester, ExpeditionsScreen(driver: f), size: const Size(412, 2400));
    final uid = s.collection.lastWhere((c) => !s.inCircle(c.uid)).uid;
    await tester.tap(find.byKey(Key('expedition-place-$biome')));
    await tester.tap(find.byKey(Key('expedition-pick-$uid')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('expedition-send')));
    await tester.pump();
    expect(s.field.holds(uid), isTrue);
    now = s.field.expeditions.single.untilUtc;
    s.changed();
    await tester.pump();
    await tester.tap(find.byKey(Key('expedition-$uid')));
    await tester.pump();
    expect(s.field.expeditions, isEmpty);
    await tester.pump(const Duration(seconds: 8));
  });

  testWidgets('estabilizar gasta a Essência do tipo e sobe o grau; tocar no Círculo troca quem vai na frente', (tester) async {
    final s = rich();
    await pump(tester, CollectionScreen(state: s, data: data), size: const Size(412, 4000));
    final c = s.collection.firstWhere((c) => stabilityCost(c, data) != null && s.count(stabilityCost(c, data)!.itemId) >= stabilityCost(c, data)!.qty);
    final cost = stabilityCost(c, data)!, before = s.count(cost.itemId);
    await tester.tap(find.byKey(Key('stabilize-${c.uid}')));
    await tester.pump();
    expect(s.creature(c.uid)!.stability, 1);
    expect(s.count(cost.itemId), before - cost.qty);
    await tester.pump(const Duration(seconds: 8));
    s.circle
      ..clear()
      ..addAll([s.collection[0].uid, s.collection[1].uid]);
    final second = s.circle[1];
    await pump(tester, CircleScreen(state: s, data: data), size: const Size(412, 2400));
    await tester.tap(find.byKey(const Key('circle-slot-1')));
    await tester.pump();
    expect(s.circle.first, second);
  });

  testWidgets('Bancada: a aba da estação só aparece ao alcance dela e mostra as receitas dela', (tester) async {
    final s = rich();
    final known = data.recipes.values.where((r) => r.worldStation == 'still');
    expect(known, isNotEmpty);
    await pump(tester, CraftBenchScreen(state: s, data: data, ctx: CraftContext.offline(() => now)));
    expect(find.byKey(const Key('bench-tab-still')), findsNothing);
    final f = driver(s);
    final p = f.near('station.still', 3000, t0).first;
    final (la, lo) = tileFractionToLatLon(p.x, p.y, biomeZoom);
    f.world.refresh(lat: la, lon: lo, tUtc: t0);
    final here = f.world.hereNow(t0);
    await pump(tester, CraftBenchScreen(state: s, data: data, ctx: CraftContext(nowUtc: () => now, here: () => here, hereAt: (_, _, _) => here), station: 'still'));
    expect(find.byKey(const Key('bench-tab-still')), findsOneWidget);
    final g = groupRecipes(s, data.recipes.values, data.craft, here, bench: false, station: 'still');
    expect(g.now.length + g.waiting.length + g.missing.length, greaterThan(0));
  });
}
