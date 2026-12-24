/// 0.30.1: o chão em volta de uma obra, lido do desenho do mapa (cenário: ruas, verdes, água, prédios e o uso do solo):
/// que superfície há em cada ponto, onde a pegada inteira de uma obra cabe (área aberta e pública: praça, parque,
/// gramado, terreno vazio, largo; nunca prédio, rua ou calçada) e onde cada peça do entorno pode ficar (os canteiros só na
/// terra e no gramado, as árvores novas na calçada, a fuligem na calçada perto dos muros). Nada disto pinta telhado nem
/// asfalto. Dart puro.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../core/fnv.dart';
import '../data/ground_pack.dart' show GroundArea, GroundKind;
import 'city_scene.dart';

/// O que há num ponto do chão.
enum Surface { building, water, asphalt, sidewalk, path, lawn, soil, paved, yard, other }

/// O desenho do mapa em volta de um ponto (células z21) e os metros por célula.
class SiteGeo {
  SiteGeo({required this.roads, required this.greens, required this.waters, required this.buildings, this.areas = const [], required this.mpc});

  final List<CityRoad> roads;
  final List<List<Float64List>> greens, waters;
  final List<Float64List> buildings;
  final List<GroundArea> areas;
  final double mpc;

  late final _buildingBoxes = [for (final b in buildings) boundsOf(b)];
  late final _greenBoxes = [for (final g in greens) g.isEmpty ? (0.0, 0.0, -1.0, -1.0) : boundsOf(g.first)];
  late final _waterBoxes = [for (final w in waters) w.isEmpty ? (0.0, 0.0, -1.0, -1.0) : boundsOf(w.first)];

  static bool _in((double, double, double, double) b, double x, double y) => x >= b.$1 && x <= b.$3 && y >= b.$2 && y <= b.$4;

  bool inBuilding(double x, double y) {
    for (var i = 0; i < buildings.length; i++) {
      if (_in(_buildingBoxes[i], x, y) && pointInRings(x, y, [buildings[i]])) return true;
    }
    return false;
  }

  bool _inGreen(double x, double y) {
    for (var i = 0; i < greens.length; i++) {
      if (_in(_greenBoxes[i], x, y) && pointInRings(x, y, greens[i])) return true;
    }
    return false;
  }

  bool _inWater(double x, double y) {
    for (var i = 0; i < waters.length; i++) {
      if (_in(_waterBoxes[i], x, y) && pointInRings(x, y, waters[i])) return true;
    }
    return false;
  }

  GroundKind? _ground(double x, double y) {
    for (final a in areas) {
      if (x >= a.l && x <= a.r && y >= a.t && y <= a.b && pointInRings(x, y, [a.xy])) return a.kind;
    }
    return null;
  }

  /// A distância (metros) de ([x], [y]) à rua mais perto e a classe dela, entre as que passam a até [maxM].
  (double, String)? _road(double x, double y, double maxM) {
    final lim = maxM / mpc;
    (double, String)? best;
    for (final r in roads) {
      final b = r.bounds;
      if (x < b.$1 - lim || x > b.$3 + lim || y < b.$2 - lim || y > b.$4 + lim) continue;
      for (var i = 0; i + 3 < r.xy.length; i += 2) {
        final ax = r.xy[i], ay = r.xy[i + 1], dx = r.xy[i + 2] - ax, dy = r.xy[i + 3] - ay, l2 = dx * dx + dy * dy;
        final t = l2 < 1e-12 ? 0.0 : (((x - ax) * dx + (y - ay) * dy) / l2).clamp(0.0, 1.0);
        final qx = ax + dx * t - x, qy = ay + dy * t - y;
        final d = math.sqrt(qx * qx + qy * qy) * mpc;
        // A rua de carro conta pela borda da calçada; o caminho de pedestre, pelo eixo.
        final edge = r.cls == 'pedestrian' ? d - roadWidthM(r.cls) / 2 : d - roadWidthM(r.cls) / 2 - sidewalkWidthM(r.cls);
        if (best == null || edge < best.$1) best = (edge, r.cls);
      }
    }
    return best;
  }

  /// A superfície em ([x], [y]).
  Surface at(double x, double y) {
    if (inBuilding(x, y)) return Surface.building;
    if (_inWater(x, y)) return Surface.water;
    final road = _road(x, y, 12);
    if (road != null && road.$1 <= 0) {
      if (road.$2 == 'pedestrian') return Surface.path;
      final d = road.$1 + sidewalkWidthM(road.$2); // da borda do asfalto para fora
      return d <= 0 ? Surface.asphalt : Surface.sidewalk;
    }
    if (_inGreen(x, y)) return Surface.lawn;
    return switch (_ground(x, y)) {
      GroundKind.vacant => Surface.soil,
      GroundKind.paved => Surface.paved,
      GroundKind.residential => Surface.yard, // o quintal do lote: serve para o entorno (só desenho), nunca para a obra
      _ => Surface.other,
    };
  }

  /// O ponto fica a até [m] metros de um prédio (o pé de um muro).
  bool nearWall(double x, double y, double m) {
    final r = m / mpc;
    return inBuilding(x + r, y) || inBuilding(x - r, y) || inBuilding(x, y + r) || inBuilding(x, y - r);
  }
}

/// As superfícies onde a pegada de uma obra pode ficar: área aberta e pública.
const Set<Surface> kOpenGround = {Surface.lawn, Surface.soil, Surface.paved};

/// A pegada inteira ([wM] × [dM] metros, âncora no meio da borda de baixo em ([x], [y])) está em chão aberto: um ponto a
/// cada 2 m, mais as bordas.
bool footprintFits(SiteGeo g, double x, double y, double wM, double dM) {
  final w = wM / g.mpc, d = dM / g.mpc;
  final nx = math.max(2, (wM / 2).ceil()), ny = math.max(2, (dM / 2).ceil());
  for (var j = 0; j <= ny; j++) {
    for (var i = 0; i <= nx; i++) {
      if (!kOpenGround.contains(g.at(x - w / 2 + w * i / nx, y - d * j / ny))) return false;
    }
  }
  return true;
}

/// Onde a obra de pegada [wM] × [dM] fica, perto de ([x], [y]): o ponto aberto mais perto em que ela cabe inteira, a até
/// [maxM] metros (um ponto a cada 2 m). `null`: não há área aberta que caiba.
(double, double)? openSpot(SiteGeo g, double x, double y, double wM, double dM, {double maxM = 30}) {
  final step = 2 / g.mpc, n = (maxM / 2).floor();
  final cands = <(double, double, double)>[];
  for (var j = -n; j <= n; j++) {
    for (var i = -n; i <= n; i++) {
      final d2 = (i * i + j * j).toDouble();
      if (d2 > n * n) continue;
      cands.add((d2, x + i * step, y + j * step));
    }
  }
  cands.sort((a, b) => a.$1.compareTo(b.$1));
  for (final (_, cx, cy) in cands) {
    if (!kOpenGround.contains(g.at(cx, cy))) continue; // o primeiro filtro, barato
    if (footprintFits(g, cx, cy, wM, dM)) return (cx, cy);
  }
  return null;
}

/// Uma peça do entorno: o carimbo, o lugar (células z21, o pé dela), a distância relativa ao centro (0 a 1: ela aparece
/// quando o efeito chega lá) e o hash (fases das animações).
typedef WorkDecor = ({String kind, double x, double y, double d, int h});

/// O tamanho no chão de cada carimbo do entorno, em metros (largura, fundo), a 3 px de arte por metro: a pegada que
/// precisa cair inteira numa superfície que serve. Os de pé contam só o pé.
const Map<String, (double, double)> kDecorM = {
  'work_bed': (4, 2.3),
  'work_sprout': (1.7, 1.3),
  'tuft': (1, 0.7),
  'tuft_b': (1, 0.7),
  'flower_a': (1, 0.7),
  'flower_b': (1, 0.7),
  'flower_c': (1, 0.7),
  'work_sapling': (1, 0.7),
  'tree_a': (1.3, 1),
  'tree_b': (1.3, 1),
  'work_dirt': (4.7, 2.7),
  'work_track': (5.3, 1.7),
  'work_track_b': (3, 4),
  'work_rubble': (2.7, 1),
  'pebble': (1, 0.7),
  'work_soot': (2, 1), // o miolo da mancha (a borda translúcida e roída passa um pouco)
  'work_soot_small': (2.7, 1.7), // a mancha de chão casada com a de muro (cabe na calçada estreita)
  'work_candles': (2, 1),
  'work_rush': (4, 1),
  'work_pond': (8, 4.3),
  'work_swept': (7, 4),
  'work_soot_wall': (3, 0.05), // só a linha do pé: o resto sobe na parede
};

const _earth = {Surface.lawn, Surface.soil, Surface.yard};
const _open = {Surface.lawn, Surface.soil, Surface.paved, Surface.yard};
const _walk = {Surface.sidewalk, Surface.paved};

/// As superfícies de cada peça do entorno (o dono: só onde faz sentido).
const Map<String, Set<Surface>> kDecorSurfaces = {
  'work_bed': _earth, 'work_sprout': _earth, 'tuft': _earth, 'tuft_b': _earth, 'flower_a': _earth, 'flower_b': _earth, 'flower_c': _earth, //
  'work_sapling': {Surface.sidewalk}, 'tree_a': {Surface.sidewalk}, 'tree_b': {Surface.sidewalk}, //
  'work_dirt': _open, 'work_track': _open, 'work_track_b': _open, 'work_rubble': _open, 'pebble': _open, //
  'work_candles': {..._open, Surface.sidewalk}, 'work_rush': _earth, 'work_pond': _earth, 'work_swept': _open, //
  'work_soot': _walk, 'work_soot_small': _walk, 'work_soot_wall': {..._walk, Surface.other}, // o pé do muro pode ser a faixa entre a calçada e a parede
};

/// O que cada obra espalha no raio cheio (spec do criativo): (carimbo, quantas, até que fração do raio).
const Map<String, List<(String, int, double)>> kWorkDecor = {
  'garden': [
    ('work_bed', 14, 1), ('work_sprout', 24, 1), ('tuft', 20, 1), ('tuft_b', 20, 1), ('flower_a', 6, 1), ('flower_b', 5, 1), ('flower_c', 5, 1), //
    ('work_sapling', 10, 1), ('tree_a', 5, 1), ('tree_b', 3, 1),
  ],
  // 0.30.2: a Mina mais esparsa e fora da pegada (margem de 3 m); a fuligem por código, mais perto da Forja.
  // 0.30.3: sem trilho solto no gramado: o trilho da Mina é o do carimbo dela, da boca ao carrinho.
  'mine': [('work_dirt', 4, 1), ('work_rubble', 3, 1), ('pebble', 10, 1)],
  // 1.0: o Santuário varre o chão e põe velas; a Represa espalha poças e junco.
  'shrine': [('work_swept', 8, 0.7), ('work_candles', 16, 1), ('flower_a', 6, 1)],
  'dam': [('work_pond', 7, 1), ('work_rush', 12, 1), ('tuft', 10, 1)],
  'forge': [('work_soot', 18, 0.4), ('work_soot', 8, 1), ('work_soot_wall', 6, 1)],
};

/// As árvores novas ficam a pelo menos 4 m umas das outras; a terra revirada e o entulho da Mina, a 6 m.
const _trees = {'work_sapling', 'tree_a', 'tree_b'};
const _heaps = {'work_dirt', 'work_rubble', 'work_pond', 'work_swept'};

/// A folga em volta da pegada da obra onde o entorno não entra, em metros (a Mina, 3 m: a cerca dela fica limpa).
double _margin(String kind) => kind == 'mine' ? 3 : 1;

/// O entorno da obra [kind] de uid [uid] em ([x], [y]) com raio [r] (células z21): sorteios fixos pelo uid, cada peça só
/// onde a pegada dela inteira cai numa superfície que serve para ela, fora da pegada da obra ([footW] × [footD] metros).
/// A fuligem de muro fica no pé de uma parede virada para baixo na tela (o prédio logo acima) e vem com uma fuligem de chão
/// no mesmo ponto. Em ordem de distância ao centro.
List<WorkDecor> workDecor(SiteGeo g, String kind, int uid, double x, double y, double r, {double footW = 0, double footD = 0}) {
  final out = <WorkDecor>[];
  final m = _margin(kind) / g.mpc;
  final fw = footW / g.mpc / 2 + m, fd = footD / g.mpc + m;
  final trees = <(double, double)>[], heaps = <(double, double)>[];
  final treeGap = 4 / g.mpc, heapGap = 6 / g.mpc;
  for (final (k, (name, n, maxD)) in (kWorkDecor[kind] ?? const <(String, int, double)>[]).indexed) {
    if (name == 'work_soot_wall') {
      out.addAll(_wallSoot(g, uid, k, x, y, r * maxD, n));
      continue;
    }
    final allowed = kDecorSurfaces[name]!;
    final (wM, dM) = kDecorM[name] ?? (1.0, 1.0);
    var placed = 0;
    for (var i = 0; i < n * 12 && placed < n; i++) {
      final h = fnv1a64([uid, k + 1, i]);
      final d = math.sqrt(((h >>> 8) & 0xffff) / 65536) * maxD, a = ((h >>> 24) & 0xffff) / 65536 * 2 * math.pi;
      var px = x + math.cos(a) * d * r, py = y + math.sin(a) * d * r;
      // A fuligem de chão vai para o meio da calçada mais perto (até 15 m): a faixa é estreita, o sorteio quase nunca cai nela.
      if (name == 'work_soot') {
        final spot = sidewalkSpot(g.roads, px, py, g.mpc, maxM: 15);
        if (spot == null) continue;
        (px, py) = spot;
      }
      if (px > x - fw && px < x + fw && py > y - fd && py < y + m) continue; // a pegada (e a folga) é da obra
      if (!_fits(g, px, py, wM, dM, allowed)) continue;
      if (_trees.contains(name) && trees.any((t) => (t.$1 - px) * (t.$1 - px) + (t.$2 - py) * (t.$2 - py) < treeGap * treeGap)) continue;
      if (_trees.contains(name)) trees.add((px, py));
      if (_heaps.contains(name) && heaps.any((t) => (t.$1 - px) * (t.$1 - px) + (t.$2 - py) * (t.$2 - py) < heapGap * heapGap)) continue;
      if (_heaps.contains(name)) heaps.add((px, py));
      out.add((kind: name, x: px, y: py, d: d, h: h));
      placed++;
    }
  }
  out.sort((a, b) => a.d.compareTo(b.d));
  return out;
}
/// A fuligem de muro: pontos a cada 3 m ao longo das paredes viradas para baixo na tela (o prédio logo acima, a calçada
/// logo abaixo) no raio [r], [n] deles escolhidos pelo hash, cada um com a mancha pequena de chão casada logo abaixo.
List<WorkDecor> _wallSoot(SiteGeo g, int uid, int k, double x, double y, double r, int n) {
  final step = 3 / g.mpc, eps = 0.1 / g.mpc, probe = 0.3 / g.mpc;
  final cands = <(int, double, double, double, double)>[];
  for (final b in g.buildings) {
    final bb = boundsOf(b);
    if (bb.$3 < x - r || bb.$1 > x + r || bb.$4 < y - r || bb.$2 > y + r) continue;
    for (var i = 0; i + 1 < b.length; i += 2) {
      final ax = b[i], ay = b[i + 1], bx = b[(i + 2) % b.length], by = b[(i + 3) % b.length];
      final len = math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
      final mx = (ax + bx) / 2, my = (ay + by) / 2;
      if (len < step || g.inBuilding(mx, my + probe) || !g.inBuilding(mx, my - probe)) continue; // só a face de baixo
      for (var t = step / 2; t < len; t += step) {
        final px = ax + (bx - ax) * t / len, py = ay + (by - ay) * t / len + eps;
        final d = math.sqrt((px - x) * (px - x) + (py - y) * (py - y)) / r;
        if (d > 1 || !_fits(g, px, py, 3, 0.05, kDecorSurfaces['work_soot_wall']!)) continue;
        // A calçada começa logo abaixo (até 1,5 m): a mancha do chão fica nela.
        var sy = py;
        while (sy - py < 1.5 / g.mpc && !_walk.contains(g.at(px, sy))) {
          sy += 0.25 / g.mpc;
        }
        if (!_fits(g, px, sy + 1.75 / g.mpc, 2.7, 1.7, _walk)) continue;
        cands.add((fnv1a64([uid, k, (px * 64).round(), (py * 64).round()]), px, py, d, sy + 1.75 / g.mpc));
      }
    }
  }
  cands.sort((a, b) => a.$1.compareTo(b.$1));
  return [
    for (final (h, px, py, d, sy) in cands.take(n)) ...[
      (kind: 'work_soot_wall', x: px, y: py, d: d, h: h),
      (kind: 'work_soot_small', x: px, y: sy, d: d, h: h), // a mancha do chão dobra a quina
    ],
  ];
}

/// A pegada de [wM] × [dM] metros com o pé no meio da borda de baixo em ([x], [y]): os quatro cantos e o pé numa
/// superfície de [allowed].
bool _fits(SiteGeo g, double x, double y, double wM, double dM, Set<Surface> allowed) {
  final w = wM / 2 / g.mpc, d = dM / g.mpc;
  for (final (px, py) in [(x, y), (x - w, y), (x + w, y), (x - w, y - d), (x + w, y - d)]) {
    if (!allowed.contains(g.at(px, py))) return false;
  }
  return true;
}
