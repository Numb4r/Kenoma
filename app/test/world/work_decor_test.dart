import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/data/ground_pack.dart';
import 'package:kenoma/world/city_scene.dart';
import 'package:kenoma/world/work_decor.dart';

/// 0.30.1: o entorno das obras vem só de objetos, e só em superfície que faz sentido: nenhum pinta telhado nem asfalto.
void main() {
  final (px, py) = latLonToTileFraction(-22.8936, -47.0536, biomeZoom);
  final mpc = metersPerCell(-22.8936);
  final m = 1 / mpc;
  Float64List box(double x0, double y0, double x1, double y1) => Float64List.fromList([px + x0 * m, py + y0 * m, px + x1 * m, py + y0 * m, px + x1 * m, py + y1 * m, px + x0 * m, py + y1 * m]);

  // Um quarteirão de teste: duas ruas (uma de leste a oeste, outra de norte a sul), prédios encostados na calçada ao norte,
  // um parque ao sul, um terreno vazio a leste e quintais a oeste.
  final g = SiteGeo(
    roads: [
      CityRoad('secondary', Float64List.fromList([px - 200 * m, py, px + 200 * m, py])),
      CityRoad('secondary', Float64List.fromList([px + 40 * m, py - 200 * m, px + 40 * m, py + 200 * m])),
    ],
    greens: [[box(-60, 8, 30, 90)]],
    waters: const [],
    buildings: [box(-70, -60, -30, -8.1), box(-25, -50, 30, -8.1), box(50, -60, 90, -10)],
    areas: [GroundArea(GroundKind.vacant, box(50, 10, 120, 90)), GroundArea(GroundKind.residential, box(-150, 10, -65, 90))],
    mpc: mpc,
  );

  void expectClean(List<WorkDecor> decor, String why) {
    for (final d in decor) {
      final (wM, dM) = kDecorM[d.kind] ?? (1.0, 1.0);
      final w = wM / 2 * m, dd = dM * m;
      for (final (x, y) in [(d.x, d.y), (d.x - w, d.y), (d.x + w, d.y), (d.x - w, d.y - dd), (d.x + w, d.y - dd)]) {
        final s = g.at(x, y);
        expect(s, isNot(Surface.building), reason: '$why: ${d.kind} pinta telhado');
        expect(s, isNot(Surface.asphalt), reason: '$why: ${d.kind} pinta asfalto');
        expect(kDecorSurfaces[d.kind]!.contains(s), isTrue, reason: '$why: ${d.kind} em $s');
      }
    }
  }

  for (final (kind, r) in [('garden', 80.0), ('mine', 50.0), ('forge', 100.0)]) {
    test('$kind: o entorno só em superfície que serve, nunca telhado nem asfalto', () {
      final decor = workDecor(g, kind, 7, px, py + 30 * m, r * m, footW: 12, footD: 9);
      expect(decor, isNotEmpty);
      expectClean(decor, kind);
      for (var i = 1; i < decor.length; i++) {
        expect(decor[i].d, greaterThanOrEqualTo(decor[i - 1].d), reason: 'do centro para fora');
      }
    });
  }

  test('a Horta: árvores novas só na calçada, a 4 m umas das outras; canteiros e mudas na terra e no gramado', () {
    final decor = workDecor(g, 'garden', 7, px, py + 30 * m, 80 * m);
    final trees = [for (final d in decor) if (const {'work_sapling', 'tree_a', 'tree_b'}.contains(d.kind)) d];
    expect(trees, isNotEmpty);
    for (final t in trees) {
      expect(g.at(t.x, t.y), Surface.sidewalk);
      for (final o in trees) {
        if (identical(o, t)) continue;
        expect((o.x - t.x) * (o.x - t.x) + (o.y - t.y) * (o.y - t.y), greaterThanOrEqualTo(16 * m * m - 1e-12));
      }
    }
    for (final d in decor.where((d) => d.kind == 'work_bed' || d.kind == 'work_sprout')) {
      expect({Surface.lawn, Surface.soil, Surface.yard}, contains(g.at(d.x, d.y)));
    }
  });

  test('a Forja: fuligem na calçada, e a de muro no pé de uma parede, com a de chão junto', () {
    final decor = workDecor(g, 'forge', 7, px, py + 30 * m, 100 * m);
    final walls = [for (final d in decor) if (d.kind == 'work_soot_wall') d];
    expect(walls, isNotEmpty);
    for (final w in walls) {
      expect(g.inBuilding(w.x, w.y - 0.6 * m), isTrue, reason: 'a parede logo acima');
      expect(decor.any((d) => d.kind == 'work_soot_small' && d.x == w.x && d.y > w.y), isTrue, reason: 'a mancha do chão dobra a quina');
    }
  });

  test('a Mina nunca na calçada; sem área aberta não há entorno de chão aberto', () {
    final decor = workDecor(g, 'mine', 7, px, py + 30 * m, 50 * m);
    expect(decor.where((d) => g.at(d.x, d.y) == Surface.sidewalk), isEmpty);
    final street = SiteGeo(roads: g.roads, greens: const [], waters: const [], buildings: g.buildings, mpc: mpc);
    expect(workDecor(street, 'mine', 7, px, py, 50 * m), isEmpty, reason: 'só rua, calçada e prédio: nada');
    expect(decor.where((d) => d.kind.startsWith('work_track')), isEmpty, reason: '0.30.3: nada de trilho solto fora da Mina');
  });
}
