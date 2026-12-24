/// 1.0 (M6): o que a build, a escola, a Exposição e a regra de um encontro fazem com uma sintonia e com uma rodada de sigilos.
/// O mapa, a Fenda, a Incursão e o Soberano passam por aqui. Dart puro.
library;

import 'dart:math' as math;

import '../capture/seal.dart';
import '../capture/tuning_setup.dart';
import '../core/fnv.dart';
import '../core/pcg32.dart';
import '../crafting/item_use.dart';
import '../crafting/quality.dart';
import '../data/tuning_data.dart';
import '../player/circle.dart' show strongInCircle;
import '../player/conjurer_balance.dart' show School;
import 'rites.dart';
import 'school.dart';
import 'sigils.dart';
import 'veil_driver.dart';

/// [base] com tudo que a build soma. [rule] é a regra da fase (docs/fase3-spec.md). A incorporação do Xamã se gasta aqui.
TuningSetup veilTuning(VeilDriver v, TuningSetup base, {required int uid, required int now, String rule = 'plain'}) {
  final s = v.state, d = v.d, fx = v.fx(now);
  if (d.isEmpty) return base;
  final relic = relicCreature(s), beats = relic != null && (v.data.species(relic.speciesId)?.type.beats(base.type) ?? false);
  final tolerance = 1 +
      (fx['tolerance'] ?? 0) +
      guardianTolerance(d, guardianAt(s, d, v.world.playerX, v.world.playerY, now)) +
      spendEmbodiment(s, d) +
      (beats ? d.number('school', 'reliquary_tune') : 0);
  final out = base.plus(
    tolerance: tolerance,
    progress: 1 + (fx['progress'] ?? 0),
    wander: math.max(0.3, 1 + (fx['wander'] ?? 0) + d.exposure.wander[v.band(now)]),
    timeAdd: fx['time_s'] ?? 0,
    calmStart: fx['calm_start_s'] ?? 0,
    sabotageAt: saboteur(s, d, uid, now) == null ? null : 4,
  );
  return switch (rule) {
    'drift' => out.plus(wander: 1.35),
    'roots' => out.plus(dial: 0.5),
    'tide' => out.plus(tide: true),
    'heat' => out.plus(time: 0.7),
    'blind' => out.plus(blind: true),
    'split' => out.plus(time: 0.75),
    _ => out,
  };
}

/// Quantas sintonias seguidas a regra pede.
int roundsOf(String rule) => rule == 'split' ? 2 : 1;

/// A sintonia de uma sala ou de um Soberano: não prende criatura, então não gasta selo. Vale a tolerância do melhor selo que o
/// jogador leva, ou a do simples.
TuningSetup roomSetup(VeilDriver v, EcoSpecies target, int level, int now) {
  final s = v.state, data = v.data;
  final seals = [for (final x in data.tuning.seals) if (s.count(x.id) > 0) x]..sort((a, b) => b.tolerance.compareTo(a.tolerance));
  final Seal seal = seals.firstOrNull ?? data.tuning.seals.first;
  return TuningSetup(
    type: target.type,
    ecoLevel: level,
    playerLevel: s.playerLevel,
    seal: seal,
    circleStrong: strongInCircle(s, data, target.type),
    toleranceMult: sealToleranceMult(s, data.craft, s.bestQuality(seal.id) ?? Quality.common, now, target: target.type.name) * s.cb.toleranceMultFor(s.conjurer.school),
    progressUpMult: s.cb.progressUpMultFor(s.conjurer.school),
  );
}

/// A rodada de sigilos contra uma força de nível [level].
SigilSession veilSigils(VeilDriver v, {required int level, required int uid, required int now, String rule = 'plain'}) {
  final s = v.state, d = v.d, fx = v.fx(now);
  double n(String k) => d.number('sigil_rules', k, 1);
  final guard = guardianTolerance(d, guardianAt(s, d, v.world.playerX, v.world.playerY, now));
  final time = (1 + (fx['sigil_time'] ?? 0) + guard + (s.conjurer.school == School.sealer ? d.number('sigil_rules', 'sealer_time') : 0)) *
      switch (rule) { 'swarm' => n('swarm_time'), 'heat' => n('heat_time'), _ => 1 };
  return SigilSession(
    cues: sigilCues(d.sigils, d.sigilRules,
        level: level,
        rng: Pcg32(fnv1a64([uid, now]), 0x534947), // SIG
        timeMult: time,
        fakeMult: rule == 'chorus' ? 2 : 1,
        reveal: (fx['sigil_reveal'] ?? 0).round(),
        extra: rule == 'swarm' ? d.integer('sigil_rules', 'swarm_extra', 3) : 0),
    errorsMax: d.sigilRules.errorsMax + (fx['sigil_forgive'] ?? 0).round(),
  );
}

/// Um ritual de criatura de nível [level] tem fase de pressão (GDD, "Curva de dificuldade": do meio do jogo em diante).
bool ritualPresses(VeilDriver v, int level) => !v.d.isEmpty && level >= v.d.integer('sigil_rules', 'pressure_level', 12);
