import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/fnv.dart';
import 'package:kenoma/core/pcg32.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/core/windows.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/ui/map/map_assets.dart';
import 'package:kenoma/veil/rift.dart';
import 'package:kenoma/veil/veil_driver.dart';
import 'package:kenoma/world/field_driver.dart';
import 'package:kenoma/world/world_points.dart';

import '../support/fixtures.dart';

/// 1.0 (M9.6): 10 mil células e janelas sorteadas em Campinas e em São Paulo, com os pacotes de verdade: nada lança exceção,
/// tudo o que nasce está num caminho andável, e todo ponto do mundo também.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const areas = {
    'Campinas': (south: -23.02, west: -47.18, north: -22.78, east: -46.95),
    'São Paulo': (south: -23.78, west: -46.81, north: -23.38, east: -46.38),
  };
  const cells = 5000, start = 1798416000, year = 365 * 86400;

  test('10 mil células e janelas sem exceção nem alvo fora do caminho', () async {
    final data = loadGameData();
    final assets = await loadMapAssets(nowUtc: start, withVisual: true, withAtlas: false) as MapAssets;
    final s = GameState.fresh(groupCode: 'KENOMA-FUZZ', startInventory: data.startInventory, balance: data.progress);
    final climate = climateWorldFor(state: s, data: data, assets: assets);
    final w = worldViewFor(state: s, data: data, assets: assets, weatherAt: climate.idAt, climate: climate);
    final snapper = w.field.snapper!;
    final points = WorldPoints(seed: w.field.seed, epochIdAt: (t) => data.schedule.select(t).epoch.id, snapper: snapper);
    var now = start;
    final field = FieldDriver(state: s, data: data, world: w, points: points, nowUtc: () => now);
    final v = VeilDriver(state: s, data: data, world: w, points: points, nowUtc: () => now, field: field);
    final kinds = [...data.field.points.values, ...data.veil.points.values];

    for (final MapEntry(key: city, value: a) in areas.entries) {
      final rng = Pcg32(fnv1a64(city.codeUnits), 0x4655);
      var born = 0, ecos = 0, placed = 0;
      final off = <String>[];
      // Uma célula z20 tem uns 35 m. [slackM]: o Eco pode ficar alguns metros fora do caminho; o resto, em cima dele. Célula sem
      // via nenhuma no mapa (`null`) só pode ter cria sorteada, nunca um ponto fixo.
      void onPath(String what, int cx, int cy, double px, double py, {double slackM = 0, bool roadless = false}) {
        final p = snapper.snap(cx, cy, px, py, maxOffM: slackM);
        if (p == null ? !roadless : !p.keep || ((p.px - px).abs() + (p.py - py).abs()) * 35 > 2) off.add('$what em $cx, $cy: ${p?.keep} ${p == null ? '' : ((p.px - px).abs() + (p.py - py).abs()) * 35}');
      }
      final slack = data.schedule.select(start).epoch.walkable!.ecoOffPathM;

      for (var i = 0; i < cells; i++) {
        final lat = a.south + rng.nextFloat() * (a.north - a.south), lon = a.west + rng.nextFloat() * (a.east - a.west);
        now = start + rng.nextInt(year);
        final (x, y) = latLonToTileFraction(lat, lon, biomeZoom);
        final cx = x.floor() >> 1, cy = y.floor() >> 1;
        for (final item in w.field.cellItems(cx, cy, now)) {
          if (!item.exists) continue;
          born++;
          if (item.kind == 'eco') ecos++;
          expect([item.px, item.py], everyElement(inInclusiveRange(0, 1)), reason: '$city, ${item.entryId}');
          expect(data.itemName(item.entryId), isNotEmpty);
          onPath(item.entryId, cx, cy, item.px, item.py, slackM: item.kind == 'eco' ? slack : 0, roadless: true);
        }
        final k = kinds[i % kinds.length];
        if (points.at(k, cx >> k.blockShift, cy >> k.blockShift, now) case final p?) {
          placed++;
          onPath(k.id, p.cx20, p.cy20, p.x / 2 - p.cx20, p.y / 2 - p.cy20);
          expect(p.endUtc == null || p.endUtc! > now, isTrue, reason: '${k.id}: a janela contém o instante');
          if (k.id == kRiftPoint) v.riftOf(p, now);
        }
        // De vez em quando, o quadro inteiro que o jogador veria ali, com o clima, os visitantes e as marcas.
        if (i % 50 == 0) {
          s.progress.level = 1 + rng.nextInt(40);
          w.refresh(lat: lat, lon: lon, tUtc: now);
          field.tick(now);
          v.tick(now);
          v.marks(now);
          v.visitors(now);
        }
      }
      expect(off, isEmpty, reason: '$city: ${off.length} de $born');
      expect(born, greaterThan(1500), reason: city);
      expect(ecos, greaterThan(200), reason: city);
      expect(placed, greaterThan(100), reason: city);
      expect(windowSeconds, 1200);
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
}
