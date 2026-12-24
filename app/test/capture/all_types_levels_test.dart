@Timeout(Duration(minutes: 5))
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/capture/eco_type.dart';
import 'package:kenoma/capture/resistance.dart';
import 'package:kenoma/capture/session.dart';

import '../support/reference_player.dart';

/// Os 12 tipos em todos os níveis do Conjurador (1 a 40), contra um Eco do mesmo nível: nenhum tipo vira muro. O mediano é
/// o `typicalPlayer` e o bom é o `perfectPlayer` (test/support/reference_player.dart). O selo é o simples até o nível 14 e o
/// reforçado do 15 em diante, sem bônus de tipo nem de Círculo: o mínimo que quem chegou lá sabe fazer.
///
/// Com o Eco no mesmo nível só a intensidade da resistência muda de um nível para o outro, e níveis de mesma intensidade
/// dão a mesma sintonia: [distinctLevels] cobre os 40.
const perCell = 60;

void main() {
  final balance = loadTuningBalance();
  double intensityAt(int level) => resistanceIntensity(playerLevel: level, ecoLevel: level, balance: balance);
  final distinctLevels = <double, int>{for (var l = 40; l >= 1; l--) intensityAt(l): l}.values.toList()..sort();

  double rate(ReferencePlayer bot, EcoType type, int level) {
    var ok = 0;
    for (var seed = 0; seed < perCell; seed++) {
      final s = makeSession(type: type, playerLevel: level, ecoLevel: level, seed: seed, sealId: level < 15 ? 'item.seal.simple' : 'item.seal.reinforced');
      bot.play(s, seed: seed);
      if (s.phase == TuningPhase.success) ok++;
    }
    return 100 * ok / perCell;
  }

  test('os níveis distintos cobrem do 1 ao 40', () {
    for (var l = 1; l <= 40; l++) {
      expect(distinctLevels.any((d) => intensityAt(d) == intensityAt(l)), isTrue, reason: 'nível $l');
    }
  });

  for (final type in EcoType.values) {
    test('${type.name}: o mediano e o bom selam em todos os níveis', () {
      final typical = {for (final l in distinctLevels) l: rate(typicalPlayer, type, l)};
      final good = {for (final l in distinctLevels) l: rate(perfectPlayer, type, l)};
      // ignore: avoid_print
      print('${type.name.padRight(9)} mediano $typical\n${''.padRight(9)} bom     $good');
      for (final l in distinctLevels) {
        expect(typical[l], greaterThanOrEqualTo(50), reason: 'mediano, nível $l');
        expect(good[l], greaterThanOrEqualTo(90), reason: 'bom, nível $l');
      }
    });
  }
}
