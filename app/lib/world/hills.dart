/// 1.0 (M6): o alto de um morro (GDD, tabela dos biomas: "morros, relevo alto"), pelo relevo real da região. Dart puro.
library;

import 'dart:math' as math;

/// Quanto o ponto tem de passar da média do anel em volta, e o raio do anel, em metros.
const double kHillRiseM = 12, kHillRingM = 500;

/// O ponto ([x], [y]) (células z21) está no alto: [kHillRiseM] acima da média de oito pontos a [kHillRingM]. Sem relevo, não.
bool isHill(double? Function(double x, double y) heightAt, double x, double y, double metersPerCell21) {
  final h = heightAt(x, y);
  if (h == null) return false;
  final r = kHillRingM / metersPerCell21;
  var sum = 0.0, n = 0;
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4, q = heightAt(x + r * math.cos(a), y + r * math.sin(a));
    if (q == null) continue;
    sum += q;
    n++;
  }
  return n > 0 && h - sum / n >= kHillRiseM;
}
