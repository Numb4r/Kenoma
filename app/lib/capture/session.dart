/// Sessão de sintonia: progresso, tempo e resultado (docs/fase0-spec.md, seção 5).
/// Lógica pura. A tela só desenha o estado e repassa o valor do dial.
library;

import 'dart:math' as math;

import '../core/pcg32.dart';
import 'overlevel.dart';
import 'signal.dart';
import 'tuning_balance.dart';

enum TuningPhase { running, success, failed }

class TuningSession {
  TuningSession({
    required this.signal,
    required this.baseTolerance,
    required this.balance,
    required this.timeLimitS,
    this.overlevel = 0,
    this.progressUpMult = 1,
    double calmStartS = 0,
    this.tideRule = false,
    double initialDial = 0.5,
  })  : dial = initialDial,
        _still = calmStartS,
        _overlevelTolerance = overlevelToleranceFactor(overlevel, balance),
        _overlevelDown = overlevelProgressDownFactor(overlevel, balance);

  final TargetSignal signal;

  /// Tolerância antes de a Planta encolhê-la.
  final double baseTolerance;
  final TuningBalance balance;

  /// 20 s, ou 25 s com tônico.
  final double timeLimitS;

  /// Sobrenível `g` desta sintonia (ver `overlevel.dart`). 0 se o Eco não passa de `overlevel_free`.
  final int overlevel;

  /// Bônus da escola (Selador): o progresso sobe vezes isto.
  final double progressUpMult;
  final double _overlevelTolerance;
  final double _overlevelDown;

  /// 1.0: a regra "maré" de um Soberano: a tolerância encolhe e volta sozinha.
  final bool tideRule;

  double dial;

  /// O instante do sinal. Anda com [clock], menos enquanto o sinal está preso ([still]).
  double t = 0;

  /// O tempo gasto da sintonia: é contra ele que o limite conta.
  double clock = 0;
  double progress = 0;

  /// O progresso dos últimos segundos, para a magia que devolve o que se perdeu.
  final List<(double, double)> _past = [];
  static const double kRewindS = 6;

  double _still = 0, _keep = 0, _wide = 0, _wideMult = 1;

  /// O sinal está preso agora (uma magia, ou o começo calmo de um traço).
  bool get held => _still > 0;
  bool get widened => _wide > 0;

  /// 1.0, as magias: prende o sinal e a resistência por [seconds]; alarga a tolerância; devolve o progresso perdido; rompe
  /// [part] do Véu de uma vez.
  void still(double seconds) => _still = _still > seconds ? _still : seconds;
  void widen(double mult, double seconds) {
    _wideMult = mult;
    _wide = seconds;
  }

  /// Congela a resistência: preso como em [still], e o progresso não cai enquanto durar.
  void freeze(double seconds) {
    still(seconds);
    _keep = seconds;
  }

  /// Devolve [part] do que o progresso perdeu nos últimos segundos ([kRewindS]).
  void rewind([double part = 1]) {
    final top = _past.fold(progress, (m, e) => math.max(m, e.$2));
    progress += (top - progress) * part;
  }

  void pierce(double part) {
    if (!running) return;
    progress = (progress + part).clamp(0.0, 1.0);
    if (progress >= 1) phase = TuningPhase.success;
  }

  TuningPhase phase = TuningPhase.running;

  /// Segundos em que o dial esteve alinhado.
  double alignedTimeS = 0;

  /// Quantas vezes o alinhamento se perdeu (passou de alinhado para desalinhado).
  int alignmentLosses = 0;
  bool _wasAligned = false;

  bool get running => phase == TuningPhase.running;
  double get targetFrequency => signal.frequencyAt(t);
  /// Tolerância agora: a do selo vezes a do sobrenível (que tem o piso dele).
  double get tolerance => baseTolerance * _overlevelTolerance * (_wide > 0 ? _wideMult : 1) * (tideRule ? 0.8 + 0.2 * math.cos(clock * math.pi / 3) : 1);

  /// Alinhado quando `|f_p − f_t| ≤ tolerância` e o dial não está dentro de uma raiz da Planta: com o
  /// dial numa raiz a sintonia é interrompida, mesmo que o sinal esteja ali.
  bool get aligned => (dial - targetFrequency).abs() <= tolerance && !signal.dialInRoot(dial, t);
  double get timeRemaining => (timeLimitS - clock).clamp(0.0, timeLimitS);

  /// Avança [dt] segundos com o dial em [dial]. Devolve as vibrações de resistência do intervalo.
  List<TuningCue> step(double dt, {required double dial}) {
    if (!running) return const [];
    this.dial = dial.clamp(0.0, 1.0);
    final before = t;
    clock += dt;
    if (_still > 0) {
      _still -= dt; // o sinal não anda; o tempo da sintonia, sim
    } else {
      t += dt;
    }
    if (_wide > 0) _wide -= dt;
    final nowAligned = aligned;
    if (nowAligned) alignedTimeS += dt;
    if (_wasAligned && !nowAligned) alignmentLosses++;
    _wasAligned = nowAligned;
    // Alinhado, o progresso sobe; a Terra (faixa pesada) o deixa lento e a blindagem do Metal o segura.
    if (_keep > 0) _keep -= dt;
    final rate = !nowAligned && _keep > 0 ? 0 : nowAligned ? balance.progressUpPerS * progressUpMult * signal.pattern.progressFactor(this.dial, t) : -balance.progressDownPerS * _overlevelDown;
    progress = (progress + rate * dt).clamp(0.0, 1.0);
    _past
      ..add((clock, progress))
      ..removeWhere((e) => e.$1 < clock - kRewindS);
    if (progress >= 1) {
      phase = TuningPhase.success;
    } else if (clock >= timeLimitS) {
      phase = TuningPhase.failed;
    }
    return signal.cuesIn(before, t);
  }
}

class TuningOutcome {
  const TuningOutcome({required this.success, required this.durationS, this.ectoplasm = 0, this.fled = false});

  final bool success;
  final double durationS;

  /// Ectoplasma ganho no sucesso.
  final int ectoplasm;

  /// Na falha, se a criatura fugiu. Se não fugiu, dá para tentar de novo.
  final bool fled;
}

/// Resultado de uma sessão terminada: no sucesso, 1 ou 2 de Ectoplasma; na falha, 50% de chance de fuga,
/// mais a do sobrenível.
TuningOutcome resolveTuning(TuningSession session, Pcg32 rng) {
  assert(!session.running, 'a sintonia ainda está em andamento');
  final b = session.balance;
  if (session.phase == TuningPhase.success) {
    final (lo, hi) = b.ectoplasmReward;
    return TuningOutcome(success: true, durationS: session.clock, ectoplasm: lo + rng.nextInt(hi - lo + 1));
  }
  return TuningOutcome(success: false, durationS: session.clock, fled: rng.nextFloat() < fleeChanceOnFail(session.overlevel, b));
}
