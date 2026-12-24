/// Roda o simulador de progressão e escreve as linhas da tabela de `docs/balanceamento.md`.
///
///     flutter test tool/progressao_rodar.dart                     # os 18 perfis de 90 dias
///     PERFIS=35 DIAS=30 flutter test tool/progressao_rodar.dart   # só o de 35 minutos, 30 dias
///     SO=sealer.true flutter test tool/progressao_rodar.dart      # só uma escola, com casa, e o detalhe
///     SEMENTE=2 flutter test tool/progressao_rodar.dart           # outro jogador: uma rodada só varia uns 6%
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/player/conjurer_balance.dart';
import 'package:kenoma/ui/map/map_assets.dart';

import '../test/support/fixtures.dart';
import 'progressao.dart';
import 'progressao_relatorio.dart';

void main() {
  test('90 dias de jogo', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final data = loadGameData();
    final env = Platform.environment;
    final assets = await loadMapAssets(nowUtc: 1798416000, withVisual: true, withAtlas: false, withOtherRegions: false) as MapAssets;
    final minutes = [for (final m in (env['PERFIS'] ?? '15,35,60').split(',')) int.parse(m)], days = int.parse(env['DIAS'] ?? '90');
    for (final m in minutes) {
      for (final school in School.values) {
        for (final home in const [false, true]) {
          if (env['SO'] != null && env['SO'] != '${school.id}.$home') continue;
          final w = Stopwatch()..start();
          final r = Simulador(Perfil(minutes: m, school: school, home: home, days: days, seed: int.parse(env['SEMENTE'] ?? '1')), data, assets).run();
          stdout.writeln(linhaTabela(r));
          stdout.writeln('$m min ${school.id} ${home ? 'casa' : 'sem casa'}: ${linha(r)} (${w.elapsed.inSeconds} s)');
          if (env['SO'] != null) stdout.writeln('níveis ${r.levels}\npor dia ${r.daily}\nxp ${r.xp}\ncontagem ${r.count}\neventos ${r.firstDay}\nbolsa ${r.state.inventory}');
        }
      }
    }
  }, timeout: Timeout.none);
}
