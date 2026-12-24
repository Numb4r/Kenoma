import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/player/conjurer_balance.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/ui/map/map_assets.dart';

import '../../tool/progressao.dart';
import '../support/fixtures.dart';

/// 1.0 (M9.2): a primeira hora. Um jogador novo, sem internet (nada aqui toca a rede), anda pelo mundo de verdade a partir de
/// três bairros e chega ao nível 3 sem ficar preso, mesmo com o GPS calado por alguns minutos e mesmo tendo gastado tudo.
/// O caminho da permissão negada está em `test/ui/game_map_screen_test.dart`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final data = loadGameData();
  late MapAssets assets;
  setUpAll(() async => assets = await loadMapAssets(nowUtc: 1798416000, withVisual: true, withAtlas: false, withOtherRegions: false) as MapAssets);

  const places = {'Centro': (-22.9056, -47.0608), 'Taquaral': (-22.8748, -47.0533), 'Barão Geraldo': (-22.8262, -47.0789)};
  Simulador player((double, double) start, {(int, int)? noGps}) =>
      Simulador(Perfil(minutes: 60, school: School.values.first, home: false, days: 1, start: start, noGps: noGps), data, assets);

  for (final MapEntry(:key, :value) in places.entries) {
    test('$key: do zero ao nível 3 em uma hora, com captura, pedido do fórum e conversa', () {
      final r = player(value).run();
      expect(r.levels.single, greaterThanOrEqualTo(3));
      expect(r.state.collection, isNotEmpty);
      expect(r.state.story.chat.delivered.length, greaterThan(5), reason: 'o mentor apresenta o jogo aos poucos');
      expect(r.count['sem selo'] ?? 0, lessThan((r.count['sintonias boas'] ?? 0)), reason: 'quase sempre há com o que sintonizar');
    });
  }

  test('com o GPS calado por oito minutos em cada passeio, ainda chega ao nível 3', () {
    expect(player(places['Centro']!, noGps: (240, 720)).run().levels.single, greaterThanOrEqualTo(3));
  });

  test('quem gastou todos os selos e materiais errando volta a sintonizar só andando', () {
    final sim = player(places['Centro']!);
    final GameState s = sim.s;
    s.inventory.clear();
    final r = sim.run();
    expect(r.count['sintonias boas'] ?? 0, greaterThan(0));
    expect(r.levels.single, greaterThanOrEqualTo(3));
  });
}
