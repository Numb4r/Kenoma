/// 1.0 (M5): os pontos do mundo que não são spawn: estações, moradores, pontos de escavação. Um gerador só para todos: o
/// mapa é dividido em blocos, e cada bloco sorteia por `hash(seed, época, tipo, bloco, janela)` se tem o ponto e em que
/// célula, então todos do grupo veem os mesmos. O ponto sempre cai num caminho andável do pacote (rua, calçada, ciclovia ou
/// trilha), nunca em rodovia nem dentro de terreno; um bloco sem caminho não tem ponto. Dart puro.
library;

import 'dart:math' as math;

import '../core/fnv.dart';
import '../core/tiles.dart';
import '../core/walkable.dart';

class PointKind {
  const PointKind({required this.id, required this.blockShift, required this.chance, this.windowS = 0, this.phased = false});

  factory PointKind.fromJson(String id, Map<String, dynamic> j) =>
      PointKind(id: id, blockShift: j['block_shift'] as int, chance: (j['chance'] as num).toDouble(), windowS: (j['window_s'] as int?) ?? 0, phased: (j['phased'] as bool?) ?? false);

  final String id;

  /// O lado do bloco é `2^blockShift` células z20 (4: uns 600 m; 5: uns 1,2 km).
  final int blockShift;
  final double chance;

  /// De quanto em quanto tempo o sorteio muda; 0 é fixo.
  final int windowS;

  /// Cada bloco troca de janela num instante diferente (as Fendas não nascem todas juntas).
  final bool phased;
}

class WorldPoint {
  const WorldPoint({required this.kind, required this.uid, required this.x, required this.y, required this.window, required this.startUtc, required this.endUtc});

  final String kind;

  /// O hash do ponto: a identidade dele e a base de tudo que se sorteia para ele ([roll]).
  final int uid;

  /// A posição em células z21.
  final double x, y;
  final int window, startUtc;

  /// `null`: não acaba.
  final int? endUtc;

  int get cx20 => (x / 2).floor();
  int get cy20 => (y / 2).floor();

  /// Um inteiro de 0 a [n] - 1 do sorteio [what] deste ponto.
  int roll(String what, int n) => hashMod(fnv1a64([uid, ...what.codeUnits]), n);

  double distanceM(double px, double py) {
    final (lat, _) = tileFractionToLatLon(x, y, biomeZoom);
    return math.sqrt((x - px) * (x - px) + (y - py) * (y - py)) * metersPerCell(lat);
  }
}

class WorldPoints {
  WorldPoints({required this.seed, required this.epochIdAt, required this.snapper, this.revision = _zero});

  static int _zero() => 0;

  final int seed;
  final int Function(int t) epochIdAt;
  final PathSnapper snapper;

  /// Sobe quando o pacote do mapa ganha tiles (o fallback da rede): os pontos se refazem.
  final int Function() revision;
  int _rev = 0;

  static const _tries = 12;
  static const _cacheSize = 512;
  final _cache = <(String, int, int, int, int), WorldPoint?>{};

  /// O ponto do tipo [kind] no bloco ([bx], [by]) em [t], ou `null`.
  WorldPoint? at(PointKind kind, int bx, int by, int t) {
    if (revision() != _rev) {
      _rev = revision();
      _cache.clear();
    }
    final shift = !kind.phased || kind.windowS == 0 ? 0 : hashMod(fnv1a64([seed, ...kind.id.codeUnits, bx, by]), kind.windowS);
    final window = kind.windowS == 0 ? 0 : (t + shift) ~/ kind.windowS;
    final epoch = epochIdAt(t);
    final key = (kind.id, bx, by, window, epoch);
    if (_cache.containsKey(key)) return _cache[key];
    final p = _build(kind, bx, by, window, epoch, shift);
    if (_cache.length >= _cacheSize) _cache.remove(_cache.keys.first);
    return _cache[key] = p;
  }

  /// O tipo entra pelo id inteiro: um salt só guarda 8 caracteres, e `station.bench` e `station.still` dariam o mesmo.
  WorldPoint? _build(PointKind kind, int bx, int by, int window, int epoch, int shift) {
    final h = fnv1a64([seed, epoch, ...kind.id.codeUnits, bx, by, window]);
    if (hashMod(fnv1a64([h, 1]), 1000000) >= kind.chance * 1000000) return null;
    final side = 1 << kind.blockShift;
    for (var i = 0; i < _tries; i++) {
      final p = fnv1a64([h, 2, i]);
      final cx = (bx << kind.blockShift) + hashMod(p, side), cy = (by << kind.blockShift) + hashMod(fnv1a64([p, 1]), side);
      final s = snapper.snap(cx, cy, 0.5, 0.5);
      if (s == null || !s.keep) continue;
      return WorldPoint(
        kind: kind.id,
        uid: fnv1a64([h, 3]),
        x: (cx + s.px) * 2,
        y: (cy + s.py) * 2,
        window: window,
        startUtc: window * kind.windowS - shift,
        endUtc: kind.windowS == 0 ? null : (window + 1) * kind.windowS - shift,
      );
    }
    return null;
  }

  /// Os pontos do tipo [kind] a até [radiusM] de ([x], [y]) (células z21), do mais perto ao mais longe.
  List<WorldPoint> near(PointKind kind, double x, double y, double radiusM, int t) {
    final (lat, _) = tileFractionToLatLon(x, y, biomeZoom);
    final r = radiusM / metersPerCell(lat), side = (2 << kind.blockShift).toDouble();
    final out = <(double, WorldPoint)>[];
    for (var by = ((y - r) / side).floor(); by <= ((y + r) / side).floor(); by++) {
      for (var bx = ((x - r) / side).floor(); bx <= ((x + r) / side).floor(); bx++) {
        final p = at(kind, bx, by, t);
        if (p == null) continue;
        final d = p.distanceM(x, y);
        if (d <= radiusM) out.add((d, p));
      }
    }
    out.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, p) in out) p];
  }
}
