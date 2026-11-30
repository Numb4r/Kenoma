/// A síntese do Laboratório de som no aparelho (0.31.0, etapa 1c), para a sequência livre: o mesmo `tone` de
/// `tools/audio/sintetizar.py` (os timbres e a regra da versão completa vêm de `assets/data/cancoes.json`), em Dart puro,
/// gerando um WAV mono de 16 bits. Os filtros de Butterworth do script viram biquads de 2ª ordem (RBJ) e o ruído vem do
/// PCG32 do projeto, então não sai idêntico ao OGG, mas sai no mesmo timbre e no mesmo volume.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../core/pcg32.dart';
import 'free_sequence.dart' show FreeNote;

const int kLabRate = 44100;

class LabTimbre {
  LabTimbre.fromJson(Map<String, dynamic> j)
      : harm = [for (final h in j['harm'] as List) (h as num).toDouble()],
        air = (j['air'] as num).toDouble(),
        chiff = (j['chiff'] as num).toDouble(),
        vibRate = ((j['vib'] as List)[0] as num).toDouble(),
        vibCents = ((j['vib'] as List)[1] as num).toDouble(),
        vibDelay = ((j['vib'] as List)[2] as num).toDouble(),
        atk = (j['atk'] as num).toDouble(),
        rel = (j['rel'] as num).toDouble(),
        body = (j['body'] as num).toDouble(),
        lp = (j['lp'] as num).toDouble();

  final List<double> harm;
  final double air, chiff, vibRate, vibCents, vibDelay, atk, rel, body, lp;
}

/// A regra da versão completa (`full` em `cancoes.json`).
class FullRule {
  FullRule.fromJson(Map<String, dynamic> j)
      : gap = (j['gap_s'] as num).toDouble(),
        echo = (j['echo_level'] as num).toDouble(),
        hold = (j['hold_s'] as num).toDouble(),
        drone = (j['drone_level'] as num).toDouble(),
        droneEvery = (j['drone_every_s'] as num).toDouble();

  final double gap, echo, hold, drone, droneEvery;
}

/// Biquad de 2ª ordem (RBJ), passa-baixa ou passa-alta com Q de Butterworth.
void _biquad(Float64List x, double fc, {required bool high}) {
  final w = 2 * math.pi * fc / kLabRate, cw = math.cos(w), alpha = math.sin(w) / (2 * 0.7071067811865476);
  final b0 = high ? (1 + cw) / 2 : (1 - cw) / 2, b1 = high ? -(1 + cw) : 1 - cw, b2 = b0;
  final a0 = 1 + alpha, a1 = -2 * cw, a2 = 1 - alpha;
  var x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0;
  for (var i = 0; i < x.length; i++) {
    final x0 = x[i];
    final y0 = (b0 * x0 + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0;
    x2 = x1;
    x1 = x0;
    y2 = y1;
    y1 = y0;
    x[i] = y0;
  }
}

class LabSynth {
  LabSynth({required this.timbre, required this.rule, required this.lowHz, required this.highHz});

  final LabTimbre timbre;
  final FullRule rule;

  /// A nota mais grave e a mais aguda das cinco: o "corpo no grave" cresce de uma para a outra.
  final double lowHz, highHz;

  Float64List _bandNoise(int n, double lo, double hi, Pcg32 rng) {
    final x = Float64List(n);
    for (var i = 0; i < n; i++) {
      x[i] = rng.nextFloat() * 2 - 1;
    }
    _biquad(x, lo, high: true);
    _biquad(x, math.min(hi, kLabRate / 2 - 100), high: false);
    var peak = 1e-9;
    for (final v in x) {
      peak = math.max(peak, v.abs());
    }
    for (var i = 0; i < n; i++) {
      x[i] /= peak;
    }
    return x;
  }

  /// Uma nota de [dur] s (mais a soltura), como o `tone` do script.
  Float64List tone(double freq, double dur, int seed) {
    final p = timbre, rng = Pcg32(seed, 54);
    final n = ((dur + p.rel) * kLabRate).floor();
    final x = Float64List(n);
    final breath = _bandNoise(n, freq * 0.7, freq * 1.6, rng), hiss = _bandNoise(n, 1500, 9000, rng), chiff = _bandNoise(n, freq * 1.5, 7000, rng);
    var phase = 0.0;
    final body = 1 + p.body * ((highHz - freq) / (highHz - lowHz)).clamp(0.0, 1.0);
    for (var i = 0; i < n; i++) {
      final t = i / kLabRate;
      final depth = ((t - p.vibDelay) / 0.25).clamp(0.0, 1.0) * p.vibCents;
      phase += 2 * math.pi * freq * math.pow(2, depth * math.sin(2 * math.pi * p.vibRate * t) / 1200) / kLabRate;
      var v = math.sin(phase);
      for (var k = 0; k < p.harm.length; k++) {
        if (p.harm[k] != 0 && freq * (k + 2) < kLabRate / 2) v += p.harm[k] * math.sin((k + 2) * phase);
      }
      v += p.air * 8 * breath[i] * 0.12 + p.air * hiss[i] + math.exp(-t / 0.025) * p.chiff * chiff[i];
      final env = math.min(t / p.atk, 1.0) * (1 - 0.08 * math.min(t / math.max(dur, 1e-3), 1.0));
      final rel = ((dur + p.rel - t) / p.rel).clamp(0.0, 1.0);
      x[i] = v * env * rel * body;
    }
    _biquad(x, p.lp, high: false);
    return x;
  }

  static void _place(Float64List out, Float64List x, double at, [double level = 1]) {
    final s = (at * kLabRate).floor();
    for (var i = 0; i < x.length && s + i < out.length; i++) {
      out[s + i] += x[i] * level;
    }
  }

  /// Notas em fila (como o `sequence` do script): a escala dá o ganho do timbre.
  Float64List sequence(List<FreeNote> notes, int seed, {double gap = 0.04}) {
    final out = Float64List(((notes.fold<double>(0, (a, n) => a + n.seconds + gap) + 0.5) * kLabRate).floor());
    var at = 0.0;
    for (final (i, n) in notes.indexed) {
      if (n.hz > 0) _place(out, tone(n.hz, n.seconds, seed + i), at);
      at += n.seconds + gap;
    }
    return out;
  }

  /// A versão completa de [melody] pela [rule], como o `full_version` do script: ela uma vez; o final curto (as duas
  /// últimas notas de novo, mais baixas, a última segurada); o bordão uma oitava abaixo da última nota.
  Float64List fullVersion(List<FreeNote> melody, int seed, {double gap = 0.04}) {
    final sounding = [for (final n in melody) if (n.hz > 0) n];
    final ending = [for (final n in sounding.skip(math.max(0, sounding.length - 2))) n];
    ending[ending.length - 1] = (hz: ending.last.hz, seconds: ending.last.seconds + rule.hold);
    double len(List<FreeNote> l) => l.fold(0, (a, n) => a + n.seconds + gap);
    final total = len(melody) + rule.gap + len(ending);
    final out = Float64List(((total + 0.35) * kLabRate).floor());
    var at = 0.0;
    for (final (i, n) in melody.indexed) {
      if (n.hz > 0) _place(out, tone(n.hz, n.seconds, seed + i), at);
      at += n.seconds + gap;
    }
    at += rule.gap;
    for (final (i, n) in ending.indexed) {
      _place(out, tone(n.hz, n.seconds, seed + 500 + i), at, rule.echo);
      at += n.seconds + gap;
    }
    final drone = sounding.last.hz / 2;
    var t = 0.0, i = 0;
    while (t < total - 0.1) {
      final d = math.min(rule.droneEvery, total - t);
      _place(out, tone(drone, d, seed + 900 + i), t, rule.drone);
      t += d;
      i++;
    }
    return out;
  }
}

/// O WAV mono de 16 bits de [x], com o ganho do timbre ([gain], o mesmo do script: 0,7 sobre o pico da escala) e nunca
/// passando de 0,95.
Uint8List labWav(Float64List x, double gain) {
  var peak = 1e-9;
  for (final v in x) {
    peak = math.max(peak, v.abs());
  }
  final g = math.min(gain, 0.95 / peak);
  final data = ByteData(44 + x.length * 2);
  void str(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + x.length * 2, Endian.little);
  str(8, 'WAVEfmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, kLabRate, Endian.little);
  data.setUint32(28, kLabRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, x.length * 2, Endian.little);
  for (var i = 0; i < x.length; i++) {
    data.setInt16(44 + i * 2, (x[i] * g * 32767).round().clamp(-32768, 32767), Endian.little);
  }
  return data.buffer.asUint8List();
}
