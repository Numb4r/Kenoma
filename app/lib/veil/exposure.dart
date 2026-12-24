/// 1.0 (M6): a Exposição ao Véu (GDD): de 0 a 100, sobe com magia, canção, Fenda e sigilo errado, e desce com o tempo. A
/// conta é feita ao ler, a partir do último instante guardado, então vale com o app fechado. Dart puro.
library;

import 'dart:math' as math;

import '../core/fnv.dart';

class ExposureBalance {
  const ExposureBalance({this.restPerHour = 8, this.homeMult = 3, this.steps = const [0, 25, 50, 75], this.radarM = const [0, 20, 45, 80], this.hiddenM = const [0, 0, 12, 25], this.crimsonPct = 6, this.wander = const [0, 0.06, 0.14, 0.24], this.riftPerMin = 1.2, this.songGain = 2, this.failGain = 6, this.sigilGain = 2, this.nightPerMin = 0.05});

  factory ExposureBalance.fromJson(Map<String, dynamic> j) {
    double d(String k, double or) => (j[k] as num?)?.toDouble() ?? or;
    List<double> l(String k, List<double> or) => j[k] == null ? or : [for (final v in j[k] as List<dynamic>) (v as num).toDouble()];
    return ExposureBalance(
      restPerHour: d('rest_per_hour', 8),
      homeMult: d('home_mult', 3),
      steps: l('steps', const [0, 25, 50, 75]),
      radarM: l('radar_m', const [0, 20, 45, 80]),
      hiddenM: l('hidden_m', const [0, 0, 12, 25]),
      crimsonPct: d('crimson_pct', 6),
      wander: l('wander', const [0, 0.06, 0.14, 0.24]),
      riftPerMin: d('rift_per_min', 1.2),
      songGain: d('song_gain', 2),
      failGain: d('fail_gain', 6),
      sigilGain: d('sigil_gain', 2),
      nightPerMin: d('night_per_min', 0.05),
    );
  }

  final double restPerHour, homeMult;

  /// Onde começa cada uma das quatro faixas e o que ela dá: metros a mais no Radar, Ocultos à vista, o sinal mais solto.
  final List<double> steps, radarM, hiddenM, wander;

  /// Na última faixa, a chance de um Eco pessoal ser Carmesim.
  final double crimsonPct;
  final double riftPerMin, songGain, failGain, sigilGain, nightPerMin;

  int bandOf(double v) {
    var k = 0;
    for (var i = 0; i < steps.length; i++) {
      if (v >= steps[i]) k = i;
    }
    return k;
  }
}

class Exposure {
  Exposure({this.value = 0, this.atUtc = 0, this.hushUntil = 0});

  factory Exposure.fromJson(Object? j) => j is List<dynamic> && j.length == 3
      ? Exposure(value: (j[0] as num).toDouble().clamp(0, 100).toDouble(), atUtc: j[1] as int, hushUntil: j[2] as int)
      : Exposure();

  double value;
  int atUtc;

  /// Até quando nada entra (a magia do Silêncio).
  int hushUntil;

  /// Quanto vale em [now]. Relógio para trás não muda nada.
  double at(int now, ExposureBalance b, {bool resting = false, double restPct = 0}) =>
      math.max(0, value - math.max(0, now - atUtc) / 3600 * b.restPerHour * (resting ? b.homeMult : 1) * (1 + restPct / 100));

  /// Assenta o valor de [now] (chame ao entrar e ao sair de casa, para o ritmo de antes valer só até ali).
  void settle(int now, ExposureBalance b, {bool resting = false, double restPct = 0}) {
    value = at(now, b, resting: resting, restPct: restPct);
    atUtc = math.max(atUtc, now);
  }

  /// Soma [amount] (menos [lessPct] por cento). Devolve quanto entrou.
  double add(double amount, int now, ExposureBalance b, {double lessPct = 0}) {
    settle(now, b);
    if (amount > 0 && now < hushUntil) return 0;
    final got = amount > 0 ? amount * (1 - lessPct.clamp(0, 80) / 100) : amount;
    final before = value;
    value = (value + got).clamp(0, 100).toDouble();
    return value - before;
  }

  List<dynamic> toJson() => [(value * 100).round() / 100, atUtc, hushUntil];
}

/// O sussurro que o celular mostra nesta janela de 10 minutos, ou `null`. Mentira pessoal: o índice sai do jogador.
int? whisperAt(int band, int count, {required int playerKey, required int now}) {
  if (band < 2 || count == 0) return null;
  final h = fnv1a64([playerKey, now ~/ 600, 0x53555257]);
  return hashMod(h, 100) < (band == 2 ? 20 : 40) ? hashMod(fnv1a64([h, 1]), count) : null;
}
