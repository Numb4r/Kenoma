import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/data/visual_pack.dart';
import 'package:kenoma/world/sim/traffic_sim.dart';
import 'package:kenoma/world/traffic_graph.dart';
import 'package:kenoma/data/traffic_pack.dart';
import 'package:kenoma/world/visual_map.dart';

/// 1.0 (M4.6): nada pula na tela. A 60 quadros por segundo, com o jogador andando (a área se refaz em volta dele) e com um
/// engasgo de 200 ms de vez em quando, cada carro e cada passante à vista anda no máximo o que a velocidade dele permite.
void main() {
  final vm = VisualMap(VisualPack.parse(File('assets/regions/campinas_e0_vis.bin').readAsBytesSync()), cacheTiles: 128);
  final pack = TrafficPack.parse(File('assets/regions/campinas_e0_traffic.bin').readAsBytesSync());

  for (final (name, lat, lon) in [('centro', -22.9056, -47.0608), ('Taquaral', -22.8745, -47.0500), ('Barão Geraldo', -22.8170, -47.0810)]) {
    test('$name: carros e passantes à vista nunca pulam', () {
      final (x0, y0) = latLonToTileFraction(lat, lon, 21);
      final mpc = metersPerCell(lat), view = 60 / mpc;
      final s = TrafficSim(graph: TrafficGraph(loadTile: vm.tile, cellsPerTile: vm.cellsPerTile, extent: vm.pack.extent, cacheTiles: 128, stitch: true), seed: 42, points: pack);
      var before = <(int, bool), (double, double)>{};
      final jumps = <String>[];
      var seen = 0;
      for (var i = 0; i < 60 * 90; i++) {
        final dt = i % 300 == 299 ? 0.2 : 1 / 60, x = x0 + i / 60 * 1.4 / mpc;
        s
          ..center(x, y0, mpc, left: x - view, top: y0 - view * 2, right: x + view, bottom: y0 + view * 2, hour: 18)
          ..step(dt, hour: 18);
        final now = <(int, bool), (double, double)>{};
        void look(int id, bool car, double px, double py, double top) {
          if ((px - x).abs() > view || (py - y0).abs() > view * 2) return;
          seen++;
          now[(id, car)] = (px, py);
          final b = before[(id, car)];
          if (b == null) return;
          final m = math.sqrt(math.pow(px - b.$1, 2) + math.pow(py - b.$2, 2)) * mpc;
          if (m > top * dt + 0.12) jumps.add('${car ? 'carro' : 'passante'} $id no quadro $i: ${m.toStringAsFixed(2)} m em ${dt.toStringAsFixed(3)} s');
        }

        for (final c in s.cars) {
          look(c.id, true, c.x, c.y, 22);
        }
        for (final w in s.walkers) {
          look(w.id, false, w.x, w.y, 5);
        }
        before = now;
      }
      expect(seen, greaterThan(5000), reason: 'havia gente na rua');
      expect(jumps, isEmpty, reason: '${jumps.length}: ${jumps.take(12).join('; ')}');
      expect((s.bornInView, s.goneInView), (0, 0));
    });
  }
}
