import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/seed.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/data/nowalk_pack.dart';
import 'package:kenoma/data/visual_pack.dart';
import 'package:kenoma/player/conjurer_balance.dart' show School;
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/save/backup.dart';
import 'package:kenoma/veil/rift.dart';
import 'package:kenoma/veil/rift_actions.dart';
import 'package:kenoma/veil/rites.dart';
import 'package:kenoma/veil/school.dart';
import 'package:kenoma/veil/trades.dart';
import 'package:kenoma/veil/veil_driver.dart';
import 'package:kenoma/veil/veil_state.dart';
import 'package:kenoma/world/field_driver.dart';
import 'package:kenoma/world/places.dart';
import 'package:kenoma/world/region_map.dart';
import 'package:kenoma/world/spawn_field.dart';
import 'package:kenoma/world/visual_map.dart';
import 'package:kenoma/world/walk_paths.dart';
import 'package:kenoma/world/world_points.dart';
import 'package:kenoma/world/world_view.dart';

import '../support/fixtures.dart';

/// 1.0 (M6): o Véu em volta do jogador, de ponta a ponta: o que é do grupo é igual para os amigos, o que é meu só eu vejo, e o
/// lugar não sai do aparelho.
void main() {
  const t0 = 1796000000;
  final data = loadGameData(), d = data.veil;
  final walk = WalkPaths(VisualMap(VisualPack.parse(File('assets/regions/campinas_e0_vis.bin').readAsBytesSync())), blocked: NoWalkPack.parse(File('assets/regions/campinas_e2_nowalk.bin').readAsBytesSync()));
  final map = RegionMap(pack: loadCampinasPack(), biomes: loadBiomes());
  final (lat0, lon0) = kCentroCampinas;

  VeilDriver player({int level = 40, String group = 'KENOMA-TESTE'}) {
    final s = GameState(groupCode: group, balance: data.progress)..levelOverride = level;
    final w = WorldView(field: SpawnField(seed: seedGlobal(group), schedule: loadShippedEpochs(), map: map), state: s, auraM: 40, viewM: 120, itemName: (id) => id, street: data.street);
    final points = WorldPoints(seed: w.field.seed, epochIdAt: (_) => 12, snapper: walk);
    final f = FieldDriver(state: s, data: data, world: w, points: points, nowUtc: () => t0);
    w.refresh(lat: lat0, lon: lon0, tUtc: t0);
    return VeilDriver(state: s, data: data, world: w, points: points, nowUtc: () => t0, field: f);
  }

  void goTo(VeilDriver v, double x, double y, int t) {
    final (la, lo) = tileFractionToLatLon(x, y, biomeZoom);
    v.world.refresh(lat: la, lon: lo, tUtc: t);
  }

  void give(GameState s, Map<String, int> items) => items.forEach((k, n) => s.add(k, n));

  /// A primeira Fenda perto do centro que passa por [stage], e o instante.
  (Rift, int) find(VeilDriver v, RiftStage stage) {
    for (var t = t0; t < t0 + 30 * 86400; t += 3600) {
      for (final p in v.near(kRiftPoint, 9000, t)) {
        final r = riftAt(p, t, d.rift, d.aethyrs.length);
        if (r?.stage == stage) return (r!, t);
      }
    }
    throw StateError('nenhuma Fenda $stage');
  }

  void circleFor(VeilDriver v, String type) {
    final s = v.state;
    for (final (i, sp) in data.tuning.species.where((x) => x.tier == 'eco' && x.type.strongAgainst.any((t) => t.name == type)).take(1).followedBy(data.tuning.species.where((x) => x.tier == 'eco' && x.type.name != type)).indexed) {
      if (s.circle.length == 3) break;
      if (s.collection.any((c) => c.speciesId == sp.id)) continue;
      s.addCreature(CreatureInstance(uid: 'c$i', speciesId: sp.id, level: 20, capturedUtc: 1));
      s.toggleCircle('c$i');
    }
  }

  test('dois amigos veem as mesmas Fendas, dungeons e Mercadores; outro grupo, outros', () {
    final a = player(), b = player(), c = player(group: 'OUTRO-GRUPO');
    for (final kind in [kRiftPoint, kDungeonPoint, kMerchantPoint]) {
      List<(int, double, double)> at(VeilDriver v) => [for (final p in v.near(kind, 6000, t0)) (p.uid, p.x, p.y)];
      expect(at(a), isNotEmpty, reason: kind);
      expect(at(b), at(a), reason: kind);
      expect(at(c), isNot(at(a)), reason: kind);
    }
    final p = a.near(kMerchantPoint, 6000, t0).first;
    expect(offersOf(d, p, 'urban'), offersOf(d, p, 'urban'));
    expect(offersOf(d, p, 'urban').length, 3);
  });

  test('uma Fenda passa pelos seis estados na ordem, e selar a minha não fecha a do amigo', () {
    final a = player(), b = player();
    final (r, t) = find(a, RiftStage.growing);
    final seen = <RiftStage>[];
    for (var at = r.bornUtc; at < r.bornUtc + d.rift.lifeS; at += 3600) {
      final s = riftAt(r.point, at, d.rift, d.aethyrs.length)!.stage;
      if (seen.isEmpty || seen.last != s) seen.add(s);
    }
    expect(seen, RiftStage.values);
    for (final v in [a, b]) {
      goTo(v, r.point.x, r.point.y, t);
    }
    expect(sealBlocker(a.state, data, r, 5), 'Faltam materiais');
    give(a.state, sealCost(d, r));
    circleFor(a, d.aethyrs[r.aethyr].type);
    expect(sealBlocker(a.state, data, r, 5), isNull);
    final loot = sealRift(a.state, data, r, t, won: true);
    expect(loot['item.ore.aerolite'], 2);
    expect(stageFor(a.state, r), RiftStage.scar);
    expect(stageFor(b.state, r), RiftStage.growing);
    expect(a.surrounding(t), isNull);
    expect(b.surrounding(t)?.point.uid, r.point.uid);
  });

  test('errar o ritual da Fenda gasta os materiais e sobe a Exposição', () {
    final v = player();
    final (r, t) = find(v, RiftStage.stable);
    give(v.state, sealCost(d, r));
    circleFor(v, d.aethyrs[r.aethyr].type);
    expect(sealRift(v.state, data, r, t, won: false), isEmpty);
    expect(v.state.count('item.wax'), 0);
    expect(v.state.veil.exposure.value, d.exposure.failGain);
    expect(sealedByMe(v.state, r), isFalse);
  });

  test('o colapso solta a mesma onda para os amigos, e o Banimento a tira só de mim', () {
    final a = player(), b = player();
    final (r, t) = find(a, RiftStage.collapse);
    for (final v in [a, b]) {
      goTo(v, r.point.x, r.point.y, t);
    }
    expect(a.spawns(t), isNotEmpty);
    expect([for (final s in a.spawns(t)) (s.uid, s.x, s.y, s.tag)], [for (final s in b.spawns(t)) (s.uid, s.x, s.y, s.tag)]);
    expect(a.spawns(t).where((s) => s.tag == kCorruptedTag), isNotEmpty);
    final rite = d.ritual('ritual.world.banish')!;
    give(a.state, rite.cost);
    expect(castWorldRitual(a.state, d, rite, data.craft, a.world.playerX, a.world.playerY, t), isNotNull);
    expect(a.spawns(t), isEmpty);
    expect(b.spawns(t), isNotEmpty);
  });

  test('a Exposição sobe junto de uma Fenda, muda o Radar e abre a janela da receita', () {
    final v = player();
    final (r, t) = find(v, RiftStage.stable);
    goTo(v, r.point.x, r.point.y, t);
    v.tick(t);
    for (var k = 1; k <= 60; k++) {
      v.tick(t + k * 60);
    }
    expect(v.exposure(t + 3600), greaterThan(50));
    expect(v.band(t + 3600), greaterThanOrEqualTo(2));
    expect(v.aids(t + 3600).rangeMult, greaterThan(player().aids(t).rangeMult));
    final here = v.dress(v.world.hereNow(t + 3600), false);
    expect(here.windows, containsAll(['near_rift', 'exposure_high']));
    expect(v.state.veil.spells, contains('sustained_note'));
  });

  test('a Incursão tem a mesma rota para os amigos, continua de longe e paga uma vez por semana', () {
    final a = player(), b = player();
    final p = a.near(kDungeonPoint, 9000, t0).first;
    final ra = startIncursion(a.state, d, t0, dungeon: p, biome: 'urban'), rb = startIncursion(b.state, d, t0 + 60, dungeon: p, biome: 'urban');
    expect(ra.hash, rb.hash);
    final back = GameState.fromJson(jsonDecode(jsonEncode(a.state.toJson(t0))) as Map<String, dynamic>, data.progress);
    expect(back.veil.run!.hash, ra.hash);
    var guard = 0;
    while (!a.state.veil.run!.finished && guard++ < 20) {
      final r = a.state.veil.run!;
      if (r.room.kind.name == 'choice') {
        chooseOption(a.state, data, t0, 0);
      } else {
        resolveRoom(a.state, data, t0, won: true);
      }
      if (!r.finished) expect(r.go(r.room.next.first), isTrue);
    }
    final f = runFamily(ra, data), end = endIncursion(a.state, data, t0);
    expect(end.finished, isTrue);
    expect(end.tie, f);
    expect(a.state.veil.run, isNull);
    expect(incursionBlocker(a.state, d, 5, dungeon: p, now: t0), startsWith('Vencida nesta semana'));
    expect(incursionBlocker(a.state, d, 5, dungeon: p, now: t0 + kWeekS), isNull);
  });

  test('o Soberano da Fenda é contido, rende Essência Divina e nunca entra na coleção', () {
    for (final sv in d.sovereigns) {
      final v = player(level: sv.level), i = d.aethyrs.indexWhere((a) => a.type == sv.type);
      expect(i, greaterThanOrEqualTo(0), reason: '${sv.id}: nenhum Aethyr do tipo dele');
      final (r0, t) = find(v, RiftStage.stable);
      final r = Rift(point: r0.point, stage: r0.stage, level: 30, aethyr: i, bornUtc: r0.bornUtc, stageEndUtc: r0.stageEndUtc, collapseUtc: r0.collapseUtc);
      final run = startIncursion(v.state, d, t, rift: r);
      while (run.room.kind.name != 'guardian') {
        run.cleared = true;
        run.go(run.room.next.first);
      }
      expect(roomPhases(v.state, run, d, t), sv.phases, reason: sv.id);
      final before = v.state.collection.length;
      resolveRoom(v.state, data, t, won: true);
      expect(v.state.veil.sovereigns[sv.id], t);
      expect(endIncursion(v.state, data, t).loot[kDivineEssence], 1);
      expect(v.state.collection.length, before);
      expect(runSovereign(v.state, run, d, t + 3600), isNull, reason: 'descansa sete dias');
    }
  });

  test('cinco laços e a oferenda trazem o Arquétipo sem selo', () {
    final v = player(), s = v.state;
    const f = 'soot';
    expect(archetypeBlocker(s, data, f), startsWith('Faltam 5'));
    s.veil.ties[f] = 5;
    give(s, archetypeOffering(data, f));
    final c = bindArchetype(s, data, f, t0);
    expect(c?.speciesId, 'soot.archetype');
    expect(archetypeBlocker(s, data, f), 'Já anda com você');
  });

  test('o que deixo no chão fica no meu aparelho: o amigo não vê e o backup não leva', () {
    final a = player(), b = player(), s = a.state..conjurer.school = School.technomancer;
    give(s, schoolCost(d, 'sentinel'));
    expect(placeThing(s, d, 'sentinel', const {}, a.world.playerX, a.world.playerY, t0), isNotNull);
    expect(a.marks(t0).where((m) => m.kind == 'sentinel'), hasLength(1));
    expect(b.marks(t0).where((m) => m.kind == 'sentinel'), isEmpty);
    expect(a.aids(t0).reveal, isNotEmpty);
    final (r, t) = find(a, RiftStage.stable);
    s.veil.sealed[GameState.uidKey(r.point.uid)] = t;
    final out = jsonEncode(readBackup(exportBackup(s.toJson(t0))));
    expect(out, isNot(contains(kVeilAtKey)));
    expect(out, isNot(contains(GameState.uidKey(r.point.uid))));
  });

  test('a armadilha fecha sozinha e só entrega de perto do prazo dela', () {
    final v = player(), s = v.state..conjurer.school = School.sealer;
    give(s, schoolCost(d, 'trap'));
    placeThing(s, d, 'trap', const {}, v.world.playerX, v.world.playerY, t0);
    final p = s.veil.live('trap', t0).single;
    expect(trapFull(d, p, t0 + 60), isFalse);
    expect(collectTrap(s, data, p, t0 + 60, families: ['soot'], spirit: false), isNull);
    final t = t0 + d.integer('school', 'trap_h') * 3600;
    expect(collectTrap(s, data, p, t, families: ['soot'], spirit: false)?.speciesId, 'soot.eco');
    expect(s.veil.placed, isEmpty);
  });
}
