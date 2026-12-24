import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/seed.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/data/nowalk_pack.dart';
import 'package:kenoma/data/visual_pack.dart';
import 'package:kenoma/player/dig.dart';
import 'package:kenoma/player/field_actions.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/player/world_stations.dart';
import 'package:kenoma/world/field_driver.dart';
import 'package:kenoma/world/places.dart';
import 'package:kenoma/world/region_map.dart';
import 'package:kenoma/world/spawn_field.dart';
import 'package:kenoma/world/visual_map.dart';
import 'package:kenoma/world/walk_paths.dart';
import 'package:kenoma/world/world_points.dart';
import 'package:kenoma/world/world_view.dart';

import '../support/fixtures.dart';

/// 1.0 (M5): o campo em volta do jogador, de ponta a ponta: os pontos do grupo, as estações, a bolha da canção e o detector.
void main() {
  const t0 = 1796000000;
  final data = loadGameData();
  final walk = WalkPaths(VisualMap(VisualPack.parse(File('assets/regions/campinas_e0_vis.bin').readAsBytesSync())), blocked: NoWalkPack.parse(File('assets/regions/campinas_e2_nowalk.bin').readAsBytesSync()));
  final map = RegionMap(pack: loadCampinasPack(), biomes: loadBiomes());
  final (lat0, lon0) = kCentroCampinas;

  FieldDriver player({int level = 20, String group = 'KENOMA-TESTE'}) {
    final s = GameState(groupCode: group, balance: data.progress)..levelOverride = level;
    final w = WorldView(field: SpawnField(seed: seedGlobal(group), schedule: loadShippedEpochs(), map: map), state: s, auraM: 40, viewM: 120, itemName: (id) => id, street: loadStreetBalance(), onMessage: (_, _) {});
    final f = FieldDriver(state: s, data: data, world: w, points: WorldPoints(seed: w.field.seed, epochIdAt: (_) => 12, snapper: walk), nowUtc: () => t0);
    w
      ..dressHere = f.dress
      ..extraPickupM = f.pickupM
      ..aids = f.aids
      ..refresh(lat: lat0, lon: lon0, tUtc: t0);
    return f;
  }

  void goTo(FieldDriver f, WorldPoint p) {
    final (la, lo) = tileFractionToLatLon(p.x, p.y, biomeZoom);
    f.world.refresh(lat: la, lon: lo, tUtc: t0);
  }

  List<(int, double, double, String?)> seen(FieldDriver f) => [for (final m in f.marks(t0)) (m.point.uid, m.point.x, m.point.y, m.speciesId)];

  test('dois jogadores do grupo veem as mesmas estações e os mesmos moradores; outro grupo, outros', () {
    final a = player(), b = player(), c = player(group: 'OUTRO-GRUPO');
    final near = a.near(kDwellerPoint, 1500, t0).first;
    for (final f in [a, b, c]) {
      goTo(f, near);
    }
    expect(seen(a), isNotEmpty);
    expect(seen(b), seen(a));
    expect(seen(c), isNot(seen(a)));
  });

  test('o vínculo e a escavação de um não mudam o que o outro vê', () {
    final a = player(), b = player();
    final dig = a.near(kDigPoint, 1500, t0).first;
    goTo(a, dig);
    goTo(b, dig);
    expect(a.digHere(t0)?.uid, dig.uid);
    expect(b.digHere(t0)?.uid, dig.uid);
    final w = a.wallOf(dig);
    for (var k = 0; k < 400 && !w.over; k++) {
      w.strike(DigTool.brush, k % w.cols, (k ~/ w.cols) % w.rows);
    }
    finishDig(a.state, dig, w, t0);
    expect(a.digHere(t0)?.uid, isNot(dig.uid), reason: 'já cavou aqui');
    expect(b.digHere(t0)?.uid, dig.uid);
    expect([for (final f in b.wallOf(dig).finds) f.item], [for (final f in player().wallOf(dig).finds) f.item], reason: 'a mesma parede para quem tem a mesma ferramenta');
  });

  test('a estação vale ao alcance do toque e solta o Núcleo no uso certo; cravado, vale em casa', () {
    final f = player();
    for (final st in data.field.stationTypes.values) {
      final p = f.near('$kStationPrefix${st.id}', 1500, t0).first;
      goTo(f, p);
      final h = f.world.hereNow(t0);
      expect(h.stations, contains(st.id), reason: st.id);
      expect(h.atStation, st.id);
    }
    expect(f.state.field.cores, isEmpty);
    f.state.add('item.core.alembic', 1);
    expect(installCore(f.state, data.field, 'item.core.alembic'), isTrue);
    expect(f.state.field.cores, hasLength(1));
    expect(f.state.count('item.core.alembic'), 0);
  });

  test('a canção de clima muda o lugar de quem toca, e só dele', () {
    final a = player(), b = player();
    final song = data.songs.adopted.firstWhere((s) => s.effect.climate == 'rain');
    expect(a.play(song).ok, isFalse, reason: 'não aprendida');
    a.state.songs.known.add(song.id);
    expect(a.play(song).ok, isTrue);
    expect(a.world.hereNow(t0).climate, contains('rain'));
    expect(a.bubbleAt(lat0, lon0, t0 + 10), contains('rain'));
    expect(b.bubbleAt(lat0, lon0, t0 + 10), isNull);
    expect(a.play(song).ok, isFalse, reason: 'na espera');
    expect(a.sky(t0), b.sky(t0), reason: 'não se aprende canção com canção');
  });

  test('o detector só sente ligado, na Bolsa, e bate mais rápido perto', () {
    final f = player();
    final dig = f.near(kDigPoint, 1500, t0).first;
    goTo(f, dig);
    expect(f.detected(t0), isNull);
    f.state.add(kDetectorItem, 1);
    expect(f.detected(t0), isNull, reason: 'desligado');
    f.state.field.detectorOn = true;
    final hit = f.detected(t0)!;
    expect(hit.point.uid, dig.uid);
    expect(detectorPulseS(hit.m, data.field.dig)!, lessThan(detectorPulseS(data.field.dig.detectorM, data.field.dig)!));
  });

  test('a frente do Círculo soma alcance na coleta', () {
    final f = player();
    expect(f.pickupM(), 0);
    final c = f.state.capture(uid: 1, speciesId: 'hum.eco', level: 3, nowUtc: t0, biome: 'lit');
    expect(f.pickupM(), f.state.inCircle(c.uid) ? data.field.companionPickupM : 0);
    f.state.circle
      ..clear()
      ..add(c.uid);
    expect(f.pickupM(), data.field.companionPickupM);
  });
}
