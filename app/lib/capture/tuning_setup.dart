/// O que o jogador escolheu antes de sintonizar: o Eco, os níveis, o selo e o tônico.
library;

import '../core/pcg32.dart';
import 'eco_type.dart';
import 'overlevel.dart';
import 'resistance.dart';
import 'seal.dart';
import 'session.dart';
import 'signal.dart';
import 'tuning_balance.dart';

class TuningSetup {
  const TuningSetup({
    required this.type,
    required this.ecoLevel,
    required this.playerLevel,
    required this.seal,
    this.tonic,
    this.circleStrong = 0,
    this.intensityAdd = 0,
    this.wanderScale = 1,
    this.toleranceMult = 1,
    this.progressUpMult = 1,
    this.timeAddS = 0,
    this.timeMult = 1,
    this.calmStartS = 0,
    this.tideRule = false,
    this.blindRule = false,
    this.dialScale = 1,
    this.sabotageAtS,
    this.retroAtS,
    this.retroS = 0,
  });

  /// Esta sintonia com o que a build, a escola, a Exposição e a regra de um encontro acrescentam. Os fatores multiplicam, os
  /// segundos somam.
  TuningSetup plus({double tolerance = 1, double progress = 1, double wander = 1, double timeAdd = 0, double time = 1, double calmStart = 0, bool tide = false, bool blind = false, double dial = 1, double? sabotageAt, double intensity = 0, double? retroAt, double retroS = 0}) =>
      TuningSetup(
        type: type,
        ecoLevel: ecoLevel,
        playerLevel: playerLevel,
        seal: seal,
        tonic: tonic,
        circleStrong: circleStrong,
        intensityAdd: intensityAdd + intensity,
        wanderScale: wanderScale * wander,
        toleranceMult: toleranceMult * tolerance,
        progressUpMult: progressUpMult * progress,
        timeAddS: timeAddS + timeAdd,
        timeMult: timeMult * time,
        calmStartS: calmStartS + calmStart,
        tideRule: tideRule || tide,
        blindRule: blindRule || blind,
        dialScale: dialScale * dial,
        sabotageAtS: sabotageAt ?? sabotageAtS,
        retroAtS: retroAt ?? retroAtS,
        retroS: retroAt == null ? this.retroS : retroS,
      );

  final EcoType type;
  final int ecoLevel;
  final int playerLevel;
  final Seal seal;
  final Tonic? tonic;

  /// Criaturas do Círculo fortes contra o tipo do alvo (até 3).
  final int circleStrong;

  /// Um degrau a mais de resistência (o Espírito) e a escala da deriva do sinal (o Oculto 0,5).
  final double intensityAdd;
  final double wanderScale;

  /// Bônus da escola do Conjurador: a tolerância vezes isto (Tecnomante) e o progresso sobe vezes isto (Selador).
  final double toleranceMult;
  final double progressUpMult;

  /// 1.0: segundos a mais (traços e gemas), o tempo vezes isto e quanto o sinal fica preso no começo.
  final double timeAddS, timeMult, calmStartS;

  /// 1.0, as regras de um Soberano: a tolerância que vai e volta, e o dial que some por instantes (só a tela).
  final bool tideRule, blindRule;

  /// Quanto o dial gira por volta do dedo (as raízes de um Soberano o seguram).
  final double dialScale;

  /// Quando uma Corrompida do Círculo puxa o dial, em segundos, ou `null`.
  final double? sabotageAtS;

  /// Mercúrio retrógrado: quando o dial engasga ao contrário, e por quantos segundos.
  final double? retroAtS;
  final double retroS;

  /// O sentido do dial em [clock]: -1 no engasgo.
  int dialSignAt(double clock) => retroAtS != null && clock >= retroAtS! && clock < retroAtS! + retroS ? -1 : 1;

  /// Diferença de nível: Eco menos Conjurador.
  int get gap => levelGap(playerLevel: playerLevel, ecoLevel: ecoLevel);

  /// Sobrenível `g`: níveis acima de `overlevel_free`.
  int overlevel(TuningBalance b) => overlevelOf(playerLevel: playerLevel, ecoLevel: ecoLevel, balance: b);

  double intensity(TuningBalance b) =>
      (resistanceIntensity(playerLevel: playerLevel, ecoLevel: ecoLevel, balance: b) + intensityAdd).clamp(0.0, 1.0);

  double tolerance(TuningBalance b) =>
      tuningTolerance(seal: seal, target: type, balance: b, circleStrong: circleStrong) * toleranceMult;

  /// 20 s, ou 25 s com tônico.
  double timeLimitS(TuningBalance b) => (b.timeLimitS + (tonic?.extraTimeS ?? 0) + timeAddS) * timeMult;

  /// Começa uma sintonia. O [rng] define o sinal, então a mesma semente repete a sintonia.
  TuningSession start(TuningBalance b, Pcg32 rng) => TuningSession(
        signal: TargetSignal.generate(type: type, intensity: intensity(b), rng: rng, balance: b, wanderScale: wanderScale),
        baseTolerance: tolerance(b),
        balance: b,
        timeLimitS: timeLimitS(b),
        overlevel: overlevel(b),
        progressUpMult: progressUpMult,
        calmStartS: calmStartS,
        tideRule: tideRule,
      );
}
