/// 1.0 (M6): as Fendas (GDD, "Ciclo de vida da Fenda"): um ponto do mundo que nasce num bloco da cidade e cujo estado, nível e
/// Aethyr saem só da seed e da idade. Todos do grupo veem a mesma Fenda; quem já a selou guarda isso no aparelho dele. Dart puro.
library;

import 'dart:math' as math;

import '../world/world_points.dart';

const String kRiftPoint = 'rift';
const String kDungeonPoint = 'dungeon';

enum RiftStage { nascent, stable, growing, unstable, collapse, scar }

class RiftBalance {
  const RiftBalance({this.stageS = const [43200, 172800, 259200, 172800, 21600, 86400], this.levels = const [12, 34], this.growMax = 3, this.touchM = 40, this.nearM = 120, this.radarM = 1500, this.sealXp = 1500});

  factory RiftBalance.fromJson(Map<String, dynamic> j) => RiftBalance(
        stageS: [for (final h in (j['stage_h'] as List<dynamic>?) ?? const [12, 48, 72, 48, 6, 24]) ((h as num) * 3600).round()],
        levels: [for (final v in (j['levels'] as List<dynamic>?) ?? const [12, 34]) v as int],
        growMax: (j['grow_max'] as int?) ?? 3,
        touchM: (j['touch_m'] as num?)?.toDouble() ?? 40,
        nearM: (j['near_m'] as num?)?.toDouble() ?? 120,
        radarM: (j['radar_m'] as num?)?.toDouble() ?? 1500,
        sealXp: (j['seal_xp'] as int?) ?? 1500,
      );

  /// A duração de cada estado, na ordem de [RiftStage].
  final List<int> stageS;

  /// O menor e o maior nível base.
  final List<int> levels;
  final int growMax;

  /// De onde dá para selar, até onde ela muda o entorno (e a Exposição sobe) e de onde o Radar a sente.
  final double touchM, nearM, radarM;
  final int sealXp;

  int get lifeS => stageS.fold(0, (a, s) => a + s);
}

/// Uma Fenda num instante.
class Rift {
  const Rift({required this.point, required this.stage, required this.level, required this.aethyr, required this.bornUtc, required this.stageEndUtc, required this.collapseUtc, this.grown = 0});

  final WorldPoint point;
  final RiftStage stage;
  final int level;

  /// Quantos níveis ela já ganhou crescendo.
  final int grown;

  /// O índice do Aethyr na lista dos dados.
  final int aethyr;
  final int bornUtc, stageEndUtc;

  /// Quando ela colapsa (o fim do Instável).
  final int collapseUtc;

  bool get open => stage.index < RiftStage.collapse.index;
}

/// A Fenda do ponto [p] em [t], ou `null` antes de nascer e depois da cicatriz. [aethyrs] é quantos há nos dados.
Rift? riftAt(WorldPoint p, int t, RiftBalance b, int aethyrs) {
  final end = p.endUtc;
  if (end == null || aethyrs == 0) return null;
  final slack = math.max(1, end - p.startUtc - b.lifeS);
  final born = p.startUtc + p.roll('born', slack);
  var at = born;
  if (t < born) return null;
  final base = b.levels.first + p.roll('level', b.levels.last - b.levels.first + 1);
  final collapse = born + b.stageS.take(RiftStage.collapse.index).fold<int>(0, (a, s) => a + s);
  for (final stage in RiftStage.values) {
    final until = at + b.stageS[stage.index];
    if (t < until) {
      final int grown = switch (stage) {
        RiftStage.nascent || RiftStage.stable => 0,
        RiftStage.growing => math.min(b.growMax, 1 + (t - at) ~/ 86400),
        _ => b.growMax,
      };
      return Rift(point: p, stage: stage, level: base + grown, aethyr: p.roll('aethyr', aethyrs), bornUtc: born, stageEndUtc: until, collapseUtc: collapse, grown: grown);
    }
    at = until;
  }
  return null;
}
