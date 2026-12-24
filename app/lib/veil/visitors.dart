/// 1.0 (M5.13): os veículos do Tráfego do Véu que contam para o jogo (GDD, "Tráfego do Véu"): a Carroça de Essência, o carro
/// funerário e o carro fugitivo. A rota sai da seed (o ponto de partida, a direção e o caminho pelas ruas), então o grupo
/// inteiro vê o mesmo carro no mesmo lugar. Vão e voltam pela rota até a janela acabar, e nas pontas se desfazem no Véu.
/// Dart puro.
library;

import 'dart:math' as math;

import '../travel/travel_path.dart';
import '../world/traffic_graph.dart';
import '../world/world_points.dart';

const String kCart = 'visitor.cart', kHearse = 'visitor.hearse', kFugitive = 'visitor.fugitive';

class VisitorKind {
  VisitorKind.fromJson(Map<String, dynamic> j)
      : level = (j['level'] as int?) ?? 1,
        speedMps = (j['speed_mps'] as num?)?.toDouble() ?? 2,
        runM = (j['run_m'] as num?)?.toDouble() ?? 500,
        touchM = (j['touch_m'] as num?)?.toDouble() ?? 30,
        night = (j['night'] as bool?) ?? false,
        ecos = (j['ecos'] as int?) ?? 0;

  final int level;
  final double speedMps, runM, touchM;

  /// Só passa depois que escurece.
  final bool night;

  /// Quantos Ecos o seguem (o carro funerário).
  final int ecos;
}

/// Um veículo e a rota dele.
class Visitor {
  const Visitor({required this.point, required this.def, required this.route});

  final WorldPoint point;
  final VisitorKind def;
  final TravelPath route;

  String get kind => point.kind;
  double get periodS => route.lengthM / def.speedMps;

  /// Onde ele está em [t] (segundos UTC, com fração). [alpha] cai a zero nos 3 s de cada ponta.
  ({double x, double y, double heading, double alpha}) at(double t) {
    final p = periodS, u = (t - point.startUtc) % (2 * p), back = u > p, s = (back ? 2 * p - u : u) * def.speedMps, a = route.at(s);
    final edge = math.min(u % p, p - u % p) / 3;
    return (x: a.x, y: a.y, heading: back ? a.heading + math.pi : a.heading, alpha: edge.clamp(0.0, 1.0));
  }

  /// Os pontos da rota por onde ele já passou em [t], para os Ecos que vêm atrás: [VisitorKind.ecos] espaçados pela rota.
  List<({int i, double x, double y})> trail(int t) => [
        for (var i = 0; i < def.ecos; i++)
          if (route.lengthM * (i + 0.5) / def.ecos case final s when t - point.startUtc >= s / def.speedMps) (i: i, x: route.at(s).x, y: route.at(s).y),
      ];
}

/// A rota do veículo de [p]: do ponto dele até a rua mais perto de [VisitorKind.runM] metros adiante, numa direção da seed, pela
/// mão dos carros. Tenta quatro direções; `null` sem caminho.
Future<Visitor?> planVisitor(TrafficGraph graph, WorldPoint p, VisitorKind def, {required double mpc}) async {
  final a0 = p.roll('dir', 8);
  for (var i = 0; i < 4; i++) {
    final a = (a0 + i * 2) * math.pi / 4;
    final r = await findRouteAsync(graph,
        fromX: p.x, fromY: p.y, toX: p.x + math.cos(a) * def.runM / mpc, toY: p.y + math.sin(a) * def.runM / mpc, rules: const RouteRules(RouteProfile.motor), mpc: mpc, snapM: 120, maxNodes: 20000, sliceNodes: 600);
    if (r == null || r.offData || r.pointCount < 4) continue;
    // Sem as duas pontas fora da rua (a busca começa no ponto pedido e acaba no destino).
    final street = TravelPath(r.xy.sublist(2, r.xy.length - 2), mpc);
    if (street.lengthM >= def.runM / 3) return Visitor(point: p, def: def, route: street);
  }
  return null;
}
