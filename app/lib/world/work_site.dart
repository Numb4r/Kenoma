/// 0.30.0: onde uma obra pode ser plantada (GDD rev 403): em lugar público e caminhável (calçada, praça, parque, caminho de
/// pedestre), nunca dentro de prédio, na água ou no asfalto. O jogador está no lugar; como o GPS erra uns metros, a obra
/// vai para o ponto de calçada ou de caminho mais perto, até [snapM] metros. Só o desenho do mapa (cenário) é lido, sem
/// rede. Dart puro.
library;

import 'dart:typed_data';

import '../data/ground_pack.dart' show GroundArea, GroundKind;
import 'city_scene.dart';

/// Por que o lugar não serve (ou [ok]).
enum SiteMiss { ok, asphalt, building, water, notWalkable }

/// Os chãos públicos de pedestre do pacote de uso do solo: a praça calçada e a zona da calçada portuguesa.
const Set<GroundKind> kPublicGround = {GroundKind.paved, GroundKind.mosaic};

/// O que o lugar ([x], [y], células z21) diz para uma obra: o ponto onde ela fica, ou o motivo de não servir.
({SiteMiss miss, double x, double y}) workSite({
  required List<CityRoad> roads,
  required List<List<Float64List>> greens,
  required List<List<Float64List>> waters,
  required List<Float64List> buildings,
  List<GroundArea> areas = const [],
  required double x,
  required double y,
  required double mpc,
  double snapM = 12,
}) {
  bool inBuilding(double px, double py) => buildings.any((b) => pointInRings(px, py, [b]));
  bool inWater(double px, double py) => waters.any((w) => pointInRings(px, py, w));
  bool onAsphalt(double px, double py) {
    for (final r in roads) {
      if (r.cls == 'pedestrian') continue;
      final half = roadWidthM(r.cls) / 2 / mpc;
      for (var i = 0; i + 3 < r.xy.length; i += 2) {
        final ax = r.xy[i], ay = r.xy[i + 1], dx = r.xy[i + 2] - ax, dy = r.xy[i + 3] - ay, l2 = dx * dx + dy * dy;
        final t = l2 < 1e-12 ? 0.0 : (((px - ax) * dx + (py - ay) * dy) / l2).clamp(0.0, 1.0);
        final qx = ax + dx * t - px, qy = ay + dy * t - py;
        if (qx * qx + qy * qy < half * half) return true;
      }
    }
    return false;
  }

  // Num parque ou numa praça, fora do asfalto e dos prédios: fica onde o jogador está.
  final open = greens.any((g) => pointInRings(x, y, g)) || areas.any((a) => kPublicGround.contains(a.kind) && pointInRings(x, y, [a.xy]));
  if (open && !onAsphalt(x, y) && !inBuilding(x, y) && !inWater(x, y)) return (miss: SiteMiss.ok, x: x, y: y);
  // Senão, a calçada ou o caminho de pedestre mais perto, até [snapM], que não caia em prédio.
  final spot = sidewalkSpot(roads, x, y, mpc, maxM: snapM);
  if (spot != null && !inBuilding(spot.$1, spot.$2) && !inWater(spot.$1, spot.$2)) return (miss: SiteMiss.ok, x: spot.$1, y: spot.$2);
  final miss = inBuilding(x, y)
      ? SiteMiss.building
      : inWater(x, y)
          ? SiteMiss.water
          : onAsphalt(x, y)
              ? SiteMiss.asphalt
              : SiteMiss.notWalkable;
  return (miss: miss, x: x, y: y);
}

/// 0.30.0: o chão em ([x], [y]) está livre para o entorno de uma obra: fora do asfalto, dos prédios e da água.
bool openGround({required List<CityRoad> roads, required List<List<Float64List>> waters, required List<Float64List> buildings, required double x, required double y, required double mpc}) {
  if (buildings.any((b) => pointInRings(x, y, [b])) || waters.any((w) => pointInRings(x, y, w))) return false;
  for (final r in roads) {
    if (r.cls == 'pedestrian') continue;
    final half = roadWidthM(r.cls) / 2 / mpc;
    for (var i = 0; i + 3 < r.xy.length; i += 2) {
      final ax = r.xy[i], ay = r.xy[i + 1], dx = r.xy[i + 2] - ax, dy = r.xy[i + 3] - ay, l2 = dx * dx + dy * dy;
      final t = l2 < 1e-12 ? 0.0 : (((x - ax) * dx + (y - ay) * dy) / l2).clamp(0.0, 1.0);
      final qx = ax + dx * t - x, qy = ay + dy * t - y;
      if (qx * qx + qy * qy < half * half) return false;
    }
  }
  return true;
}
