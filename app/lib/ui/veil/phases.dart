/// 1.0 (M6): as fases de uma força (uma sala, uma Fenda, um Soberano): abre a sintonia ou a rodada de sigilos com a regra dela
/// e devolve se foi ganha. A Fenda, a Incursão e o debug usam as mesmas.
library;

import 'package:flutter/material.dart';

import '../../data/tuning_data.dart';
import '../../veil/build.dart';
import '../../veil/pressure.dart';
import '../../veil/rites.dart' show saboteur;
import '../../veil/veil_data.dart';
import '../../veil/veil_driver.dart';
import '../tuning/tuning_game.dart' show TuningRun;
import '../tuning/tuning_screen.dart';
import '../tuning/vibration_driver.dart';
import 'sigil_screen.dart';

/// Sintoniza [target] sem prender nada. Com a regra `split`, dois sinais, um atrás do outro.
Future<bool> runRoomTuning(BuildContext context, VeilDriver v, {required EcoSpecies target, required int level, required int uid, String rule = 'plain', String? hint, VibrationPlayer? vibration}) async {
  final s = v.state;
  for (var round = 0; round < roundsOf(rule); round++) {
    final now = v.nowUtc(), fx = v.fx(now);
    if (!context.mounted) return false;
    final run = await Navigator.of(context).push<TuningRun>(MaterialPageRoute(
      builder: (_) => TuningScreen(
        encounter: true,
        pool: [target],
        balance: v.data.tuning.balance,
        balanceVersion: v.data.tuning.balanceVersion,
        appBuild: '',
        vibration: vibration,
        capture: false,
        hint: hint,
        spells: readySpells(s, v.d, 'tuning'),
        spellMissing: (sp) => !sp.elite ? 0 : (eliteNeeds(sp, fx) - s.veil.eliteCharge).clamp(0, 99),
        onCast: (sp) => castSpell(s, v.d, sp, fx, v.nowUtc()),
        sabotageNote: () => v.d.text('corruption', 'on_sabotage').replaceAll('{nome}', v.data.species(s.creature(saboteur(s, v.d, uid + round, now) ?? '')?.speciesId ?? '')?.name ?? 'Uma Corrompida'),
        buildSetup: (_) => veilTuning(v, roomSetup(v, target, level, now), uid: uid + round, now: now, rule: rule),
      ),
    ));
    if (run == null || !run.outcome.success) return false;
  }
  return true;
}

/// Uma fase inteira. A do pacto não se joga: quem chama já conferiu o Círculo (`pactBlocker`).
Future<bool> runPhase(BuildContext context, VeilDriver v, SovereignPhase p, {required EcoSpecies target, required int level, required int uid, required String title, VibrationPlayer? vibration}) => switch (p.kind) {
      PhaseKind.tuning => runRoomTuning(context, v, target: target, level: level, uid: uid, rule: p.rule, hint: p.text.isEmpty ? null : p.text, vibration: vibration),
      PhaseKind.sigils => runSigils(context, v, level: level, uid: uid, rule: p.rule, title: title, hint: p.text.isEmpty ? null : p.text),
      PhaseKind.circle => Future.value(true),
    };
