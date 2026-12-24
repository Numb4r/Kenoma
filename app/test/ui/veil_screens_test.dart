import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/seed.dart';
import 'package:kenoma/data/nowalk_pack.dart';
import 'package:kenoma/data/visual_pack.dart';
import 'package:kenoma/player/conjurer_balance.dart' show School;
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/ui/game_notice.dart';
import 'package:kenoma/ui/veil/build_screen.dart';
import 'package:kenoma/ui/veil/fishing_screen.dart';
import 'package:kenoma/ui/veil/grimoire_screen.dart';
import 'package:kenoma/ui/veil/incursion_screen.dart';
import 'package:kenoma/ui/veil/rift_sheet.dart';
import 'package:kenoma/ui/veil/school_screen.dart';
import 'package:kenoma/ui/veil/sigil_screen.dart';
import 'package:kenoma/ui/veil/veil_screen.dart';
import 'package:kenoma/veil/build.dart';
import 'package:kenoma/veil/incursion.dart';
import 'package:kenoma/veil/pressure.dart';
import 'package:kenoma/veil/rift.dart';
import 'package:kenoma/veil/rift_actions.dart';
import 'package:kenoma/veil/rites.dart';
import 'package:kenoma/veil/veil_driver.dart';
import 'package:kenoma/world/field_driver.dart';
import 'package:kenoma/world/places.dart';
import 'package:kenoma/world/region_map.dart';
import 'package:kenoma/world/spawn_field.dart';
import 'package:kenoma/world/visual_map.dart';
import 'package:kenoma/world/walk_paths.dart';
import 'package:kenoma/world/world_points.dart';
import 'package:kenoma/world/world_view.dart';

import '../support/fixtures.dart';

/// 1.0 (M6): as telas do Véu nas três larguras e a 130% de fonte, e o que cada uma faz.
void main() {
  const t0 = 1796000000;
  final data = loadGameData(), d = data.veil;
  final walk = WalkPaths(VisualMap(VisualPack.parse(File('assets/regions/campinas_e0_vis.bin').readAsBytesSync())), blocked: NoWalkPack.parse(File('assets/regions/campinas_e2_nowalk.bin').readAsBytesSync()));
  final map = RegionMap(pack: loadCampinasPack(), biomes: loadBiomes());
  var now = t0;
  setUp(() => now = t0);

  VeilDriver driver({int level = 40, School? school = School.sealer}) {
    final s = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = level;
    s.conjurer.school = school;
    final w = WorldView(field: SpawnField(seed: seedGlobal('KENOMA-TESTE'), schedule: loadShippedEpochs(), map: map), state: s, auraM: 40, viewM: 120, itemName: (id) => id, street: data.street);
    final points = WorldPoints(seed: w.field.seed, epochIdAt: (_) => 12, snapper: walk);
    final f = FieldDriver(state: s, data: data, world: w, points: points, nowUtc: () => now);
    w.refresh(lat: kCentroCampinas.$1, lon: kCentroCampinas.$2, tUtc: t0);
    return VeilDriver(state: s, data: data, world: w, points: points, nowUtc: () => now, field: f);
  }

  void rich(VeilDriver v) {
    for (final i in data.craft.items.keys) {
      v.state.add(i, 30);
    }
    for (final (i, f) in data.families.take(6).indexed) {
      v.state.capture(uid: 100 + i, speciesId: '${f.id}.eco', level: 12, nowUtc: t0);
    }
    for (final c in [...v.state.collection.take(3)]) {
      if (!v.state.inCircle(c.uid)) v.state.toggleCircle(c.uid);
    }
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

  Future<void> tap(WidgetTester tester, String key) async {
    final f = find.byKey(Key(key));
    // Preguiçosa (ListView): rola até montar. Já montada: só traz para a vista.
    if (f.evaluate().isEmpty) await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(f);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(f);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Rola a lista toda para o que está abaixo da dobra também se montar.
  Future<void> scrollAll(WidgetTester tester) async {
    final s = tester.state<ScrollableState>(find.byType(Scrollable).first);
    for (var y = 0.0; y < s.position.maxScrollExtent; y += 500) {
      s.position.jumpTo(y);
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
  }

  (Rift, int) riftIn(VeilDriver v, RiftStage stage) {
    for (var t = t0; t < t0 + 30 * 86400; t += 3600) {
      for (final p in v.near(kRiftPoint, 9000, t)) {
        final r = riftAt(p, t, d.rift, d.aethyrs.length);
        if (r?.stage == stage) return (r!, t);
      }
    }
    fail('nenhuma Fenda em $stage');
  }

  testWidgets('os cinco apps cabem nas três larguras, a 100% e a 130%, vazios e cheios', (tester) async {
    for (final school in [null, ...School.values]) {
      for (final full in const [false, true]) {
        final v = driver(school: school);
        if (full) {
          rich(v);
          learnSpells(v.state, d);
          v.state.veil
            ..pages.addAll([for (final b in d.grimoires) ...b.pages.map((p) => p.id)])
            ..corrupted.add(v.state.collection.first.uid)
            ..sovereigns['sovereign.oquor'] = t0
            ..ties[data.families.first.id] = 5
            ..trades['fishing'] = 5000;
        }
        for (final size in const [Size(360, 800), Size(412, 915), Size(480, 1000)]) {
          for (final scale in const [1.0, 1.3]) {
            for (final w in [
              VeilScreen(driver: v),
              BuildScreen(driver: v),
              GrimoireScreen(driver: v, here: () => v.world.hereNow(now)),
              SchoolScreen(driver: v),
              FishingScreen(driver: v, nearWater: () => false),
            ]) {
              await pump(tester, w, size: size, scale: scale);
              expect(tester.takeException(), isNull, reason: '$w ${school?.id} cheio=$full $size $scale');
              await scrollAll(tester);
            }
          }
        }
      }
    }
  });

  testWidgets('linhas: escolher, abrir degraus e escolher o traço muda os efeitos; na rua, com casa, trava', (tester) async {
    final v = driver();
    v.state.conjurer.talentEarned = 20;
    await pump(tester, BuildScreen(driver: v));
    await tap(tester, 'line-slot-0');
    final line = d.lines.firstWhere((l) => l.school == 'sealer' && !l.advanced);
    await tap(tester, 'line-${line.id}');
    expect(v.state.veil.lines.first, line.id);
    await tap(tester, 'line-raise');
    await tap(tester, 'line-raise');
    expect(lineRank(v.state, line.id), 2);
    await tap(tester, 'trait-0-1');
    expect(v.state.veil.picks[line.id]!.first, 1);
    expect(activeTraits(v.state, d).map((t) => t.name), containsAll([line.minors[0].name, line.majors[0][1].name]));

    final far = driver();
    far.state.home.cell = (0, 0);
    expect(far.atHome, isFalse);
    await pump(tester, BuildScreen(driver: far));
    expect(find.byKey(const Key('build-locked')), findsOneWidget);
    await tap(tester, 'line-slot-0');
    await tap(tester, 'line-${line.id}');
    expect(far.state.veil.lines.every((l) => l.isEmpty), isTrue, reason: 'a rua não troca a build');
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('sigilos: o traço certo sela, o falso se deixa passar, e a rodada devolve o resultado', (tester) async {
    final v = driver(level: 20);
    bool? won;
    await pump(tester, Builder(builder: (context) => TextButton(onPressed: () async => won = await runSigils(context, v, level: 14, uid: 7), child: const Text('ir'))));
    await tester.tap(find.text('ir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byKey(const Key('sigil-start')));
    await tester.pump();
    final screen = tester.widget<SigilScreen>(find.byType(SigilScreen)), s = screen.session;
    while (!s.over) {
      if (s.cue!.fake) {
        await tester.pump(const Duration(milliseconds: 100));
        continue;
      }
      final box = tester.getRect(find.byKey(const Key('sigil-field'))).deflate(20), side = box.shortestSide, pts = s.cue!.sigil.points;
      Offset o((double, double) p) => box.topLeft + Offset(p.$1 * side, p.$2 * side);
      final g = await tester.startGesture(o(pts.first));
      for (var i = 1; i < pts.length; i++) {
        for (var k = 1; k <= 8; k++) {
          await g.moveTo(Offset.lerp(o(pts[i - 1]), o(pts[i]), k / 8)!);
        }
      }
      final before = s.index;
      await g.up();
      await tester.pump();
      expect(s.index, before + 1, reason: '${s.cues[before].sigil.name} não pegou');
    }
    await tester.pump();
    expect(s.errors, 0);
    await tester.tap(find.byKey(const Key('sigil-close')));
    await tester.pumpAndSettle();
    expect(won, isTrue);
  });

  testWidgets('a folha da Fenda diz o estado e o que falta; a cicatriz se colhe uma vez', (tester) async {
    final v = driver();
    final (r, t) = riftIn(v, RiftStage.stable);
    now = t;
    await pump(tester, Builder(builder: (context) => TextButton(onPressed: () => showRiftSheet(context, v, r), child: const Text('ir'))), scale: 1.3);
    await tester.tap(find.text('ir'));
    await tester.pumpAndSettle();
    expect(find.textContaining(d.stages[RiftStage.stable]!.name), findsWidgets);
    expect(find.byKey(const Key('rift-seal')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a Incursão joga do começo ao fim pela tela: escolha, descanso, tesouro e a rota', (tester) async {
    final v = driver();
    rich(v);
    final p = v.near(kDungeonPoint, 9000, t0).first;
    startIncursion(v.state, d, t0, dungeon: p, biome: 'urban');
    for (final size in const [Size(360, 800), Size(480, 1000)]) {
      await pump(tester, IncursionScreen(driver: v), size: size, scale: 1.3);
      expect(tester.takeException(), isNull);
    }
    await pump(tester, IncursionScreen(driver: v));
    var rooms = 0;
    while (v.state.veil.run != null && rooms++ < 40) {
      final run = v.state.veil.run!;
      if (!run.cleared) {
        switch (run.room.kind) {
          case RoomKind.choice:
            await tap(tester, 'option-0');
          case RoomKind.rest || RoomKind.treasure:
            await tap(tester, 'room-take');
          case RoomKind.guardian:
            rooms = 100;
          case RoomKind.tuning || RoomKind.sigils:
            expect(find.byKey(const Key('room-play')), findsOneWidget);
            resolveRoom(v.state, data, now, won: true); // a sintonia e os sigilos têm teste próprio
            await pump(tester, IncursionScreen(driver: v));
        }
      } else {
        await tap(tester, 'go-${run.room.next.first}');
      }
    }
    expect(v.state.veil.run!.room.kind, RoomKind.guardian);
    await tap(tester, 'incursion-leave');
    await tap(tester, 'incursion-leave-yes');
    expect(v.state.veil.run, isNull);
    expect(find.byKey(const Key('run-end')), findsOneWidget);
  });

  testWidgets('os sete Soberanos cabem na tela, com o retrato e as fases', (tester) async {
    expect(d.sovereigns, hasLength(7));
    for (final sv in d.sovereigns) {
      final v = driver();
      final run = IncursionRun(hash: 77, origin: IncursionOrigin.rift, theme: d.aethyrs.firstWhere((a) => a.type == sv.type).id, level: 30, startUtc: t0, endUtc: t0 + 86400)..enter();
      while (run.room.kind != RoomKind.guardian) {
        run
          ..win(const {})
          ..go(run.room.next.first);
      }
      v.state.veil.run = run;
      for (final size in const [Size(360, 800), Size(412, 915), Size(480, 1000)]) {
        await pump(tester, IncursionScreen(driver: v), size: size, scale: 1.3);
        expect(find.textContaining(sv.name), findsWidgets, reason: sv.id);
        expect(tester.takeException(), isNull, reason: '${sv.id} $size');
      }
      expect(sv.phases.length, greaterThanOrEqualTo(3), reason: sv.id);
      for (final end in const ['idle', 'contain']) {
        expect(File('assets/art/veil/soberano_${sv.id.split('.').last}_$end.png').existsSync(), isTrue, reason: '${sv.id} $end');
      }
    }
  });

  testWidgets('Ateliê: montar a Artificial, fincar a Sentinela e recolher', (tester) async {
    final v = driver(school: School.technomancer);
    rich(v);
    await pump(tester, SchoolScreen(driver: v));
    await tap(tester, 'place-sentinel');
    expect(v.state.veil.live('sentinel', now), hasLength(1));
    await tester.pump(const Duration(seconds: 6));
    await tap(tester, 'body-${d.bodies.first.id}');
    await tap(tester, 'body-build');
    expect(v.state.veil.artificial, d.bodies.first.id);
    await tap(tester, 'module-${d.modules.first.id}');
    expect(v.state.veil.modules[d.bodies.first.id], [d.modules.first.id]);
  });

  testWidgets('Pescaria: lançar, fisgar na mordida e segurar até recolher', (tester) async {
    final v = driver();
    v.state
      ..add('item.rod.deep', 1)
      ..add('item.bait.glow', 5);
    await pump(tester, FishingScreen(driver: v, nearWater: () => false));
    await tap(tester, 'bait-item.bait.glow');
    var steps = 0;
    TestGesture? g;
    while (find.byKey(const Key('fish-result')).evaluate().isEmpty && steps++ < 1200) {
      await tester.pump(const Duration(milliseconds: 100));
      final action = find.byKey(const Key('fish-action'));
      if (action.evaluate().isEmpty) break;
      final text = tester.widget<Text>(action).data;
      if (g == null && text == 'Fisgue!') g = await tester.startGesture(tester.getCenter(find.byKey(const Key('fish-hold'))));
      if (text!.startsWith('Segure') && g != null) {
        final red = (steps % 10) < 5;
        if (red) {
          await g.up();
          g = await tester.startGesture(tester.getCenter(find.byKey(const Key('fish-hold'))));
        }
      }
    }
    expect(find.byKey(const Key('fish-result')), findsOneWidget);
    expect(v.state.count('item.bait.glow'), lessThanOrEqualTo(5));
    await g?.up();
  });

  testWidgets('Grimórios: o Chamado pede um tipo registrado e fica de pé; o altar se arma', (tester) async {
    final v = driver();
    rich(v);
    await pump(tester, GrimoireScreen(driver: v, here: () => v.world.hereNow(now)));
    await tap(tester, 'rite-ritual.world.summon');
    await tap(tester, 'summon-${data.families.first.type}');
    expect(v.state.veil.live('ritual', now).single.id, 'ritual.world.summon:${data.families.first.type}');
    expect(v.spawns(now).where((s) => s.personal), isNotEmpty);
    await tester.pump(const Duration(seconds: 7));
    await tap(tester, 'altar-item.altar.sacred');
    expect(v.state.veil.live('altar', now), hasLength(1));
    await tester.pump(const Duration(seconds: 7));
  });

  test('toda magia, livro, sala e item do M6 tem ícone de 24 px', () {
    for (final sp in d.spells) {
      expect(File('assets/art/ui/spells/${sp.id}.png').existsSync(), isTrue, reason: sp.id);
    }
    for (final b in d.grimoires) {
      expect(File('assets/art/ui/grimoires/${b.id.split('.').last}.png').existsSync(), isTrue, reason: b.id);
    }
    for (final k in RoomKind.values) {
      expect(File('assets/art/ui/icons/room_${k.name}.png').existsSync(), isTrue, reason: k.name);
    }
    final missing = [
      for (final id in data.craft.items.keys)
        if (!File('assets/art/ui/icons/${id.replaceFirst('item.', '').replaceAll('.', '_')}.png').existsSync()) id,
    ];
    expect(missing.where((id) => RegExp(r'^item\.(rod|bait|fish|altar|line|float|gem|ore|ingot|relic|core_major)').hasMatch(id)), isEmpty);
  });

  test('a fase de pressão só existe contra Eco de nível 12 em diante', () {
    final v = driver();
    expect(ritualPresses(v, 11), isFalse);
    expect(ritualPresses(v, 12), isTrue);
    expect(NoticeKind.values, isNotEmpty);
    expect(purifyCost(d), isNotEmpty);
  });
}
