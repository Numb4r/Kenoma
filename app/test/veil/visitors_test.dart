import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/seed.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/data/nowalk_pack.dart';
import 'package:kenoma/data/visual_pack.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/ui/veil/veil_layer.dart';
import 'package:kenoma/veil/veil_driver.dart';
import 'package:kenoma/veil/visitors.dart';
import 'package:kenoma/world/field_driver.dart';
import 'package:kenoma/world/places.dart';
import 'package:kenoma/world/region_map.dart';
import 'package:kenoma/world/spawn_field.dart';
import 'package:kenoma/world/traffic_graph.dart';
import 'package:kenoma/world/visual_map.dart';
import 'package:kenoma/world/walk_paths.dart';
import 'package:kenoma/world/world_points.dart';
import 'package:kenoma/world/world_view.dart';

import '../support/fixtures.dart';

/// 1.0 (M5.13): a Carroça, o carro funerário e o carro fugitivo: a mesma rota para o grupo, o que cada um deixa, uma vez.
void main() {
  const t0 = 1796000000;
  final data = loadGameData(), d = data.veil;
  final visual = VisualMap(VisualPack.parse(File('assets/regions/campinas_e0_vis.bin').readAsBytesSync()));
  final walk = WalkPaths(visual, blocked: NoWalkPack.parse(File('assets/regions/campinas_e2_nowalk.bin').readAsBytesSync()));
  final map = RegionMap(pack: loadCampinasPack(), biomes: loadBiomes());
  TrafficGraph graph() => TrafficGraph(loadTile: visual.tile, cellsPerTile: visual.cellsPerTile, extent: visual.pack.extent, stitch: true);

  VeilDriver player({String group = 'KENOMA-TESTE', int level = 20}) {
    final s = GameState(groupCode: group, balance: data.progress)..levelOverride = level;
    final w = WorldView(field: SpawnField(seed: seedGlobal(group), schedule: loadShippedEpochs(), map: map), state: s, auraM: 40, viewM: 120, itemName: (id) => id, street: data.street);
    final points = WorldPoints(seed: w.field.seed, epochIdAt: (_) => 12, snapper: walk);
    final f = FieldDriver(state: s, data: data, world: w, points: points, nowUtc: () => t0);
    w.refresh(lat: kCentroCampinas.$1, lon: kCentroCampinas.$2, tUtc: t0);
    return VeilDriver(state: s, data: data, world: w, points: points, nowUtc: () => t0, field: f)..graph = graph();
  }

  Future<(Visitor, int)> find(VeilDriver v, String kind) async {
    for (var t = t0; t < t0 + 86400; t += 1800) {
      for (final p in v.near(kind, 4000, t)) {
        final plan = await planVisitor(v.graph!, p, d.visitors[kind]!, mpc: v.world.metersPerCell21);
        if (plan != null) return (plan, t);
      }
    }
    fail('nenhum $kind');
  }

  void stand(VeilDriver v, Visitor c, int t) {
    final at = c.at(t.toDouble());
    final (lat, lon) = tileFractionToLatLon(at.x, at.y, biomeZoom);
    v.world.refresh(lat: lat, lon: lon, tUtc: t);
  }

  test('dois amigos veem o mesmo veículo na mesma rua no mesmo instante; outro grupo, outro', () async {
    for (final kind in const [kCart, kHearse, kFugitive]) {
      final (a, t) = await find(player(), kind);
      final (c, t2) = await find(player(level: 35), kind);
      expect((c.point.uid, t2), (a.point.uid, t));
      for (var s = 0; s < 600; s += 37) {
        expect((c.at(t + s + 0.5).x, c.at(t + s + 0.5).y), (a.at(t + s + 0.5).x, a.at(t + s + 0.5).y));
      }
      final (o, _) = await find(player(group: 'OUTRO-GRUPO'), kind);
      expect(o.point.uid, isNot(a.point.uid));
    }
  });

  test('anda na velocidade dele, vai e volta e some nas pontas', () async {
    final (c, _) = await find(player(), kCart);
    final from = c.point.startUtc.toDouble(), p = c.periodS;
    expect(c.at(from).alpha, 0);
    expect(c.at(from + p / 2).alpha, 1);
    expect(c.at(from + p).alpha, closeTo(0, 0.01));
    final go = c.at(from + p / 2), back = c.at(from + p * 1.5);
    expect(back.x, closeTo(go.x, 0.01));
    expect(back.y, closeTo(go.y, 0.01));
    expect(VeilLayer.visitorImage(kCart, 0), ('visitor_cart_side', false));
    expect(VeilLayer.visitorImage(kCart, 3.1), ('visitor_cart_side', true));
    expect(VeilLayer.visitorImage(kCart, -1.5), ('visitor_cart_up', false));
  });

  test('a Carroça deixa Pó uma vez, só de perto, e o amigo pega a dele', () async {
    final v = player();
    final (c, t) = await find(v, kCart);
    final at = t + 40;
    expect(v.touchVisitor(c, at.toDouble()), d.text('visitors/$kCart/texts', 'far'));
    expect(v.state.isDone(c.point.uid), isFalse);
    stand(v, c, at);
    final before = v.state.inventory.values.fold(0, (a, b) => a + b);
    expect(v.touchVisitor(c, at.toDouble()), startsWith('A Carroça passou rente'));
    expect(v.state.inventory.values.fold(0, (a, b) => a + b) - before, inInclusiveRange(3, 6));
    expect(v.touchVisitor(c, at.toDouble()), d.text('visitors/$kCart/texts', 'done'));
    final friend = player();
    stand(friend, c, at);
    expect(friend.touchVisitor(c, at.toDouble()), startsWith('A Carroça passou rente'));
  });

  test('o carro fugitivo freia para quem está na rota e solta uma criatura rara, por dez minutos', () async {
    final v = player();
    final (c, t) = await find(v, kFugitive);
    final at = t + 40;
    stand(v, c, at);
    expect(v.touchVisitor(c, at.toDouble()), startsWith('O carro freou'));
    final eco = v.spawns(at).singleWhere((s) => s.personal && s.window == c.point.window);
    expect(eco.isRare(20), isTrue);
    expect(v.spawns(at + 601).where((s) => s.uid == eco.uid), isEmpty);
  });

  test('atrás do carro funerário vêm Ecos Espectrais, e só por onde ele já passou', () async {
    final (c, _) = await find(player(), kHearse);
    final from = c.point.startUtc;
    expect(c.trail(from), isEmpty);
    expect(c.trail(from + c.periodS.ceil()), hasLength(c.def.ecos));
    expect(c.trail(from + c.periodS ~/ 2).length, inInclusiveRange(1, c.def.ecos - 1));
  });
}
