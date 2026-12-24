/// 1.0 (M6): os sigilos desenhados (GDD, "Ritual", fase de pressão): reconhecer um traço e conduzir a rodada, com sigilos
/// falsos nos fortes. Dart puro: a tela só passa os pontos do dedo e o tempo.
library;

import 'dart:math' as math;

import '../core/pcg32.dart';

typedef Pt = (double, double);

class Sigil {
  const Sigil({required this.id, required this.name, required this.points});

  factory Sigil.fromJson(Map<String, dynamic> j) => Sigil(
        id: j['id'] as String,
        name: j['name'] as String,
        points: [for (final p in j['points'] as List<dynamic>) (((p as List<dynamic>)[0] as num).toDouble(), (p[1] as num).toDouble())],
      );

  final String id, name;

  /// O traço, de 0 a 1 nos dois eixos.
  final List<Pt> points;
}

const int _samples = 32;

/// A nota mínima para o traço valer como o sigilo pedido.
const double kSigilPass = 0.8;

double _dist(Pt a, Pt b) => math.sqrt((a.$1 - b.$1) * (a.$1 - b.$1) + (a.$2 - b.$2) * (a.$2 - b.$2));

/// O traço em [_samples] pontos à mesma distância, com o centro em zero e o lado maior em 1. `null`: toque ou risco curto.
List<Pt>? normalizeStroke(List<Pt> stroke) {
  if (stroke.length < 2) return null;
  var length = 0.0;
  for (var i = 1; i < stroke.length; i++) {
    length += _dist(stroke[i - 1], stroke[i]);
  }
  if (length <= 0) return null;
  final step = length / (_samples - 1), out = <Pt>[stroke.first];
  var left = step, prev = stroke.first;
  for (var i = 1; i < stroke.length;) {
    final d = _dist(prev, stroke[i]);
    if (d < left || d == 0) {
      left -= d;
      prev = stroke[i++];
      continue;
    }
    final k = left / d;
    prev = (prev.$1 + (stroke[i].$1 - prev.$1) * k, prev.$2 + (stroke[i].$2 - prev.$2) * k);
    out.add(prev);
    left = step;
    if (out.length == _samples) break;
  }
  while (out.length < _samples) {
    out.add(stroke.last);
  }
  final xs = [for (final p in out) p.$1], ys = [for (final p in out) p.$2];
  final x0 = xs.reduce(math.min), x1 = xs.reduce(math.max), y0 = ys.reduce(math.min), y1 = ys.reduce(math.max);
  final side = math.max(x1 - x0, y1 - y0);
  if (side <= 0) return null;
  final cx = (x0 + x1) / 2, cy = (y0 + y1) / 2;
  return [for (final p in out) ((p.$1 - cx) / side, (p.$2 - cy) / side)];
}

/// O quanto [stroke] parece [sigil], de 0 a 1. O sentido do traço não importa; a posição e o tamanho também não.
double sigilScore(List<Pt> stroke, Sigil sigil) {
  final a = normalizeStroke(stroke), b = normalizeStroke(sigil.points);
  if (a == null || b == null) return 0;
  var fwd = 0.0, back = 0.0;
  for (var i = 0; i < _samples; i++) {
    fwd += _dist(a[i], b[i]);
    back += _dist(a[i], b[_samples - 1 - i]);
  }
  return (1 - math.min(fwd, back) / _samples / 0.5).clamp(0.0, 1.0);
}

/// Um sigilo da rodada: o pedido, se é falso (deixe passar) e quanto tempo ele fica.
class SigilCue {
  const SigilCue({required this.sigil, required this.seconds, this.fake = false, this.marked = false});

  final Sigil sigil;
  final double seconds;
  final bool fake;

  /// O falso já se entrega (traço ou magia).
  final bool marked;
}

class SigilBalance {
  const SigilBalance({this.countBase = 3, this.countPerLevels = 10, this.countMax = 7, this.seconds = 5, this.secondsPerLevel = 0.055, this.secondsMin = 2.4, this.fakeLevel = 20, this.fakePerLevels = 10, this.fakeSeconds = 1.6, this.errorsMax = 2});

  factory SigilBalance.fromJson(Map<String, dynamic> j) {
    double d(String k, double or) => (j[k] as num?)?.toDouble() ?? or;
    int i(String k, int or) => (j[k] as num?)?.toInt() ?? or;
    return SigilBalance(
      countBase: i('count_base', 3),
      countPerLevels: i('count_per_levels', 10),
      countMax: i('count_max', 7),
      seconds: d('seconds', 5),
      secondsPerLevel: d('seconds_per_level', 0.055),
      secondsMin: d('seconds_min', 2.4),
      fakeLevel: i('fake_level', 20),
      fakePerLevels: i('fake_per_levels', 10),
      fakeSeconds: d('fake_seconds', 1.6),
      errorsMax: i('errors_max', 2),
    );
  }

  /// Quantos sigilos: a base, mais um a cada tantos níveis, até o teto.
  final int countBase, countPerLevels, countMax;
  final double seconds, secondsPerLevel, secondsMin;

  /// A partir deste nível entram falsos, mais um a cada tantos níveis, e quanto cada um fica.
  final int fakeLevel, fakePerLevels;
  final double fakeSeconds;

  /// O erro seguinte a este perde a rodada.
  final int errorsMax;
}

/// Os sigilos da rodada contra uma força de nível [level]. [fakeMult] e [timeMult] são da regra do encontro e dos traços;
/// [reveal] falsos já vêm marcados.
List<SigilCue> sigilCues(List<Sigil> all, SigilBalance b, {required int level, required Pcg32 rng, double timeMult = 1, int fakeMult = 1, int reveal = 0, int extra = 0}) {
  if (all.isEmpty) return const [];
  final n = math.min(b.countMax, b.countBase + level ~/ b.countPerLevels) + extra;
  final fakes = level < b.fakeLevel ? 0 : (1 + (level - b.fakeLevel) ~/ b.fakePerLevels) * fakeMult;
  final secs = math.max(b.secondsMin, b.seconds - b.secondsPerLevel * level) * timeMult;
  Sigil? last;
  Sigil pick() {
    var s = all[rng.nextInt(all.length)];
    while (all.length > 1 && s == last) {
      s = all[rng.nextInt(all.length)];
    }
    return last = s;
  }

  final out = [for (var i = 0; i < n; i++) SigilCue(sigil: pick(), seconds: secs)];
  for (var i = 0; i < fakes; i++) {
    out.insert(1 + rng.nextInt(out.length - 1), SigilCue(sigil: pick(), seconds: b.fakeSeconds, fake: true, marked: i < reveal)); // nunca o primeiro nem o último
  }
  return out;
}

enum SigilEvent { none, hit, miss, passed }

/// A rodada em curso. O último sigilo certo sela.
class SigilSession {
  SigilSession({required this.cues, required this.errorsMax}) : left = cues.isEmpty ? 0 : cues.first.seconds;

  final List<SigilCue> cues;

  /// Quantos erros ainda não perdem a rodada (a base mais os perdoados).
  final int errorsMax;
  int index = 0, errors = 0;
  double left;

  SigilCue? get cue => over ? null : cues[index];
  /// Uma magia no meio da rodada: [mult] de tempo em cada sigilo, a partir deste.
  void slow(double mult) {
    _mult *= mult;
    left *= mult;
  }

  double _mult = 1;

  bool get lost => errors > errorsMax;
  bool get over => lost || index >= cues.length;
  bool get won => !lost && index >= cues.length;

  SigilEvent tick(double dt) {
    final c = cue;
    if (c == null) return SigilEvent.none;
    left -= dt;
    if (left > 0) return SigilEvent.none;
    if (!c.fake) errors++;
    _next();
    return c.fake ? SigilEvent.passed : SigilEvent.miss;
  }

  /// O dedo levantou depois de desenhar [stroke]. Desenhar um falso é erro; um traço que não parece o pedido não gasta a
  /// vez: dá para tentar de novo enquanto há tempo.
  SigilEvent draw(List<Pt> stroke) {
    final c = cue;
    if (c == null || normalizeStroke(stroke) == null) return SigilEvent.none;
    if (sigilScore(stroke, c.sigil) < kSigilPass) return SigilEvent.none;
    if (c.fake) errors++;
    _next();
    return c.fake ? SigilEvent.miss : SigilEvent.hit;
  }

  void _next() {
    index++;
    if (!over) left = cues[index].seconds * _mult;
  }
}
