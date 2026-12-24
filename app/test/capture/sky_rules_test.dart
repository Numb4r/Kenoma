import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/capture/eco_type.dart';
import 'package:kenoma/capture/sky_rules.dart';
import 'package:kenoma/core/astro.dart';
import 'package:kenoma/core/zodiac.dart';

import '../support/fixtures.dart';

int utc(int y, int m, int d, [int h = 12]) => DateTime.utc(y, m, d, h).millisecondsSinceEpoch ~/ 1000;

/// 1.0 (GDD, "Lua, astros e sintonia" e "Modificadores do mundo"): o céu na sintonia, com datas reais.
void main() {
  final b = loadGameData().sky;

  test('o signo do sol muda nos dias certos', () {
    expect(sunSign(utc(2026, 3, 19)), ZodiacSign.pisces);
    expect(sunSign(utc(2026, 3, 21)), ZodiacSign.aries);
    expect(sunSign(utc(2026, 6, 20)), ZodiacSign.gemini);
    expect(sunSign(utc(2026, 6, 22)), ZodiacSign.cancer);
    expect(sunSign(utc(2026, 12, 24)), ZodiacSign.capricorn);
    expect({for (final s in ZodiacSign.values) s.type}, {'fire', 'earth', 'electric', 'water'});
  });

  test('Mercúrio retrógrado nos períodos reais de 2025 e 2026 (um dia de folga nas pontas)', () {
    for (final (a, z) in [
      ((2025, 3, 15), (2025, 4, 7)), ((2025, 7, 18), (2025, 8, 11)), ((2025, 11, 9), (2025, 11, 29)),
      ((2026, 2, 26), (2026, 3, 20)), ((2026, 6, 29), (2026, 7, 23)), ((2026, 10, 24), (2026, 11, 13)),
    ]) {
      final from = utc(a.$1, a.$2, a.$3), to = utc(z.$1, z.$2, z.$3);
      for (final (t, want) in [(from - 2 * 86400, false), (from + 2 * 86400, true), ((from + to) ~/ 2, true), (to - 2 * 86400, true), (to + 2 * 86400, false)]) {
        expect(mercuryRetrograde(t), want, reason: '${DateTime.fromMillisecondsSinceEpoch(t * 1000, isUtc: true)}');
      }
    }
    var days = 0;
    for (var d = 0; d < 365; d++) {
      if (mercuryRetrograde(utc(2026, 1, 1) + d * 86400)) days++;
    }
    expect(days, inInclusiveRange(60, 72));
  });

  test('cada fase principal aperta um grupo de três; a nova, todos; as gibosas e a minguante, ninguém', () {
    final groups = [for (final p in [MoonPhase.waxingCrescent, MoonPhase.firstQuarter, MoonPhase.fullMoon, MoonPhase.lastQuarter]) moonPressed(p)];
    expect(groups.every((g) => g.length == 3), isTrue);
    expect(groups.expand((g) => g).toSet(), EcoType.values.toSet());
    expect(moonPressed(MoonPhase.newMoon), EcoType.values.toSet());
    for (final p in [MoonPhase.waxingGibbous, MoonPhase.waningGibbous, MoonPhase.waningCrescent]) {
      expect(moonPressed(p), isEmpty);
    }
  });

  test('o clima e a hora fortalecem e enfraquecem o tipo', () {
    final t = utc(2026, 7, 5); // quarto minguante: a lua fora da conta
    int at(EcoType x, {double sun = 40, Map<String, double> clima = const {}, bool eclipse = false}) => worldShift(x, utc: t, sunAltDeg: sun, climateSpawn: clima, eclipse: eclipse);
    const rain = {'water': 1.5, 'plant': 1.2, 'fire': 0.5};
    expect((at(EcoType.water, clima: rain), at(EcoType.plant, clima: rain), at(EcoType.fire, clima: rain), at(EcoType.metal, clima: rain)), (1, 1, -1, 0));
    expect((at(EcoType.shadow, sun: -30), at(EcoType.spectral, sun: -30), at(EcoType.light, sun: -30)), (1, 1, -1));
    expect((at(EcoType.fae, sun: 2), at(EcoType.fae), at(EcoType.draconic, eclipse: true)), (1, 0, 1));
  });

  test('toda dificuldade a mais rende mais, a soma tem teto e o começo do jogo fica de fora', () {
    for (var d = 0; d < 365; d++) {
      final t = utc(2026, 1, 1) + d * 86400;
      for (final type in EcoType.values) {
        final fx = skyEffect(b, type, uid: d * 31 + type.index, utc: t, sunAltDeg: 40, playerLevel: 20);
        expect(fx.intensity, inInclusiveRange(-b.capIntensity, b.capIntensity));
        if (fx.intensity > b.worldIntensity) expect(fx.xpMult, greaterThan(1), reason: '$type no dia $d');
        expect(fx.notes.length <= 4, isTrue);
        final early = skyEffect(b, type, uid: d, utc: t, sunAltDeg: 40, playerLevel: b.minLevel - 1);
        expect(early, kNoSky);
      }
    }
  });

  test('Mercúrio só engasga o dial no retrógrado, em parte dos encontros, igual para quem vê o mesmo Eco', () {
    final inside = utc(2026, 7, 10), outside = utc(2026, 9, 10);
    var n = 0;
    for (var uid = 1; uid <= 2000; uid++) {
      final fx = skyEffect(b, EcoType.fire, uid: uid * 7919, utc: inside, sunAltDeg: 40, playerLevel: 20);
      expect(fx, isA<SkyEffect>());
      if (fx.retroAtS case final at?) {
        n++;
        expect(at, inInclusiveRange(2, 5));
        expect(skyEffect(b, EcoType.fire, uid: uid * 7919, utc: inside + 600, sunAltDeg: 40, playerLevel: 30).retroAtS, at);
      }
      expect(skyEffect(b, EcoType.fire, uid: uid * 7919, utc: outside, sunAltDeg: 40, playerLevel: 20).retroAtS, isNull);
    }
    expect(n / 2000, closeTo(b.retroChance, 0.04));
  });
}
