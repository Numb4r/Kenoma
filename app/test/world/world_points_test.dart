import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/seed.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/data/nowalk_pack.dart';
import 'package:kenoma/data/visual_pack.dart';
import 'package:kenoma/player/dig.dart';
import 'package:kenoma/player/field_actions.dart';
import 'package:kenoma/world/visual_map.dart';
import 'package:kenoma/world/walk_paths.dart';
import 'package:kenoma/world/world_points.dart';

import '../support/fixtures.dart';

/// 1.0 (M5): estações, moradores e pontos de escavação saem da seed do grupo, sempre num caminho andável do pacote.
void main() {
  final data = loadGameData();
  final f = data.field;
  final visual = VisualPack.parse(File('assets/regions/campinas_e0_vis.bin').readAsBytesSync());
  final noWalk = NoWalkPack.parse(File('assets/regions/campinas_e2_nowalk.bin').readAsBytesSync());
  WalkPaths walk() => WalkPaths(VisualMap(visual), blocked: noWalk);
  WorldPoints points(String group) => WorldPoints(seed: seedGlobal(group), epochIdAt: (_) => 12, snapper: walk());
  final a = points('KENOMA-TESTE');
  const t = 1796000000;
  const places = [(-22.9056, -47.0608), (-22.8748, -47.0533), (-22.8262, -47.0789)]; // Centro, Taquaral, Barão

  test('dois jogadores do grupo veem os mesmos pontos; outro grupo, outros', () {
    final b = points('KENOMA-TESTE'), c = points('OUTRO-GRUPO');
    final (x, y) = latLonToTileFraction(places[0].$1, places[0].$2, biomeZoom);
    List<(int, double, double)> of(WorldPoints w) => [for (final k in f.points.values) for (final p in w.near(k, x, y, 1500, t)) (p.uid, p.x, p.y)];
    expect(of(b), of(a));
    expect(of(a), isNotEmpty);
    expect({for (final p in of(a)) (p.$2, p.$3)}.length, of(a).length, reason: 'cada tipo sorteia o seu lugar');
    expect(of(c), isNot(of(a)));
  });

  test('nos três bairros há cada estação a até 1,5 km, um morador e um ponto de escavação', () {
    for (final (lat, lon) in places) {
      final (x, y) = latLonToTileFraction(lat, lon, biomeZoom);
      for (final k in f.points.values) {
        expect(a.near(k, x, y, 1500, t), isNotEmpty, reason: '${k.id} perto de $lat, $lon');
      }
    }
  });

  test('todo ponto está num caminho andável', () {
    final paths = walk();
    final (x, y) = latLonToTileFraction(places[1].$1, places[1].$2, biomeZoom);
    for (final k in f.points.values) {
      for (final p in a.near(k, x, y, 2000, t)) {
        final fx = p.x / 2 - p.cx20, fy = p.y / 2 - p.cy20;
        final s = paths.snap(p.cx20, p.cy20, fx, fy)!;
        expect(((s.px - fx).abs() + (s.py - fy).abs()) * 38, lessThan(1), reason: '${k.id}: já está no caminho');
      }
    }
  });

  test('a estação fica no lugar; o ponto de escavação muda a cada janela', () {
    final (x, y) = latLonToTileFraction(places[0].$1, places[0].$2, biomeZoom);
    List<int> ids(String k, int at) => [for (final p in a.near(f.points[k]!, x, y, 2000, at)) p.uid];
    expect(ids('station.bench', t + 90 * 86400), ids('station.bench', t));
    expect(ids(kDigPoint, t + f.points[kDigPoint]!.windowS), isNot(ids(kDigPoint, t)));
  });

  test('o morador é sempre o mesmo, da família do bioma', () {
    final (x, y) = latLonToTileFraction(places[0].$1, places[0].$2, biomeZoom);
    final p = a.near(f.points[kDwellerPoint]!, x, y, 3000, t).first;
    final id = dwellerSpecies(f, p, 'green')!;
    expect(id, dwellerSpecies(f, p, 'green'));
    expect(f.dwellerFamilies['green'], contains(id.split('.').first));
    for (final fams in f.dwellerFamilies.values) {
      expect(fams.every((x) => data.species('$x.spirit') != null), isTrue);
    }
  });

  test('vetor fixo: o primeiro ponto de escavação do Centro', () {
    final (x, y) = latLonToTileFraction(places[0].$1, places[0].$2, biomeZoom);
    final p = a.near(f.points[kDigPoint]!, x, y, 1500, t).first;
    expect((p.uid, p.window), (-2802103219473237914, t ~/ 21600));
  });
}
