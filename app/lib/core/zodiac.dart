/// 1.0 · O céu que puxa os tipos (docs/GDD.md, "Lua, astros e sintonia"): o signo do sol e Mercúrio retrógrado, calculados
/// offline só pela data, iguais para o grupo inteiro. Dart puro.
library;

import 'dart:math' as math;

import 'astro.dart' show julianDay;

const double _deg = math.pi / 180;

enum ZodiacSign {
  aries('Áries', 'fire'),
  taurus('Touro', 'earth'),
  gemini('Gêmeos', 'electric'),
  cancer('Câncer', 'water'),
  leo('Leão', 'fire'),
  virgo('Virgem', 'earth'),
  libra('Libra', 'electric'),
  scorpio('Escorpião', 'water'),
  sagittarius('Sagitário', 'fire'),
  capricorn('Capricórnio', 'earth'),
  aquarius('Aquário', 'electric'),
  pisces('Peixes', 'water');

  const ZodiacSign(this.label, this.type);

  final String label;

  /// O tipo do elemento do signo (o Ar é o Elétrico).
  final String type;
}

/// A longitude eclíptica do sol, em graus (0 em Áries). A mesma posição solar de `sunAltitudeDeg`.
double sunLongitudeDeg(int utc) {
  final n = julianDay(utc) - 2451545.0;
  final anomaly = ((357.528 + 0.9856003 * n) % 360) * _deg;
  return (280.460 + 0.9856474 * n + 1.915 * math.sin(anomaly) + 0.020 * math.sin(2 * anomaly)) % 360;
}

ZodiacSign sunSign(int utc) => ZodiacSign.values[(sunLongitudeDeg(utc) / 30).floor() % 12];

/// A longitude de Mercúrio visto da Terra, em graus, pelos elementos médios da órbita (erro de poucos décimos de grau).
double mercuryLongitudeDeg(int utc) {
  final d = julianDay(utc) - 2451543.5;
  final n = (48.3313 + 3.24587e-5 * d) * _deg, i = (7.0047 + 5.00e-8 * d) * _deg, w = (29.1241 + 1.01444e-5 * d) * _deg;
  const a = 0.387098;
  final e = 0.205635 + 5.59e-10 * d, m = ((168.6562 + 4.0923344368 * d) % 360) * _deg;
  var ea = m;
  for (var k = 0; k < 8; k++) {
    ea -= (ea - e * math.sin(ea) - m) / (1 - e * math.cos(ea));
  }
  final xv = a * (math.cos(ea) - e), yv = a * math.sqrt(1 - e * e) * math.sin(ea);
  final u = math.atan2(yv, xv) + w, r = math.sqrt(xv * xv + yv * yv);
  final xh = r * (math.cos(n) * math.cos(u) - math.sin(n) * math.sin(u) * math.cos(i));
  final yh = r * (math.sin(n) * math.cos(u) + math.cos(n) * math.sin(u) * math.cos(i));
  final sun = sunLongitudeDeg(utc) * _deg, g = ((357.528 + 0.9856003 * (julianDay(utc) - 2451545.0)) % 360) * _deg;
  final rs = 1.00014 - 0.01671 * math.cos(g) - 0.00014 * math.cos(2 * g);
  return (math.atan2(yh + rs * math.sin(sun), xh + rs * math.cos(sun)) / _deg) % 360;
}

/// Mercúrio anda para trás no céu neste instante (três ou quatro períodos de umas três semanas por ano).
bool mercuryRetrograde(int utc) {
  final d = (mercuryLongitudeDeg(utc + 43200) - mercuryLongitudeDeg(utc - 43200) + 540) % 360 - 180;
  return d < 0;
}
