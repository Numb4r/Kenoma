import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/world/city_scene.dart';

/// 0.29.1: a porta do Véu vai para a calçada ou o caminho de pedestre mais perto do centro da célula da casa, nunca para
/// o asfalto.
void main() {
  const mpc = 17.6; // metros por célula z21 em Campinas
  CityRoad road(String cls, List<double> xy) => CityRoad(cls, Float64List.fromList(xy));
  double side(String cls) => (roadWidthM(cls) / 2 + sidewalkWidthM(cls) / 2) / mpc;

  test('o centro no asfalto vai para a calçada do lado dele', () {
    final roads = [road('local', [0, 10, 20, 10])];
    final (x, y) = sidewalkSpot(roads, 5, 10.1, mpc)!;
    expect(x, closeTo(5, 1e-9));
    expect(y, closeTo(10 + side('local'), 1e-9));
    final (_, y2) = sidewalkSpot(roads, 5, 9.9, mpc)!;
    expect(y2, closeTo(10 - side('local'), 1e-9), reason: 'do outro lado, a outra calçada');
  });

  test('o caminho de pedestre mais perto ganha da calçada mais longe', () {
    final roads = [road('principal', [0, 10, 20, 10]), road('pedestrian', [0, 11, 20, 11])];
    final (_, y) = sidewalkSpot(roads, 5, 10.9, mpc)!;
    expect(y, closeTo(11, 1e-9));
  });

  test('na esquina, a calçada de uma rua que cai no asfalto da outra não vale', () {
    final roads = [road('principal', [0, 10, 20, 10]), road('principal', [10, 0, 10, 20])];
    final spot = sidewalkSpot(roads, 10.3, 10.05, mpc)!;
    for (final r in roads) {
      final half = roadWidthM(r.cls) / 2 / mpc;
      final onH = (spot.$2 - 10).abs() < half, onV = (spot.$1 - 10).abs() < half;
      expect(onH || onV, isFalse, reason: 'fora do asfalto: $spot');
    }
  });

  test('sem rua nem caminho a 25 m, nada (a porta fica no centro)', () {
    expect(sidewalkSpot([road('local', [0, 10, 20, 10])], 5, 12, mpc), isNull);
    expect(sidewalkSpot(const [], 5, 12, mpc), isNull);
  });
}
