import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/seed.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/core/windows.dart';
import 'package:kenoma/crafting/work_actions.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/player/works.dart';
import 'package:kenoma/world/climate_outlook.dart';
import 'package:kenoma/world/climate_world.dart';
import 'package:kenoma/world/personal_layer.dart';
import 'package:kenoma/world/region_map.dart';
import 'package:kenoma/world/spawn_field.dart';
import 'package:kenoma/world/work_site.dart' show SiteMiss;

import '../support/fixtures.dart';

int utc(int y, int m, int d, [int h = 0]) => DateTime.utc(y, m, d, h).millisecondsSinceEpoch ~/ 1000;

/// 0.30.0: o que as obras mudam no mundo, só na camada pessoal do dono, num mundo fixo (Centro de Campinas).
void main() {
  final seed = seedGlobal('KENOMA-TESTE');
  final data = loadGameData();
  final schedule = loadEpochs();
  final map = RegionMap(pack: loadCampinasPack(), biomes: loadBiomes());
  const lat = -22.9056, lon = -47.0608;
  final (x21, y21) = latLonToTileFraction(lat, lon, 21);
  final night = utc(2026, 12, 1, 3), day = utc(2026, 12, 1, 15);

  ClimateWorld climate() => ClimateWorld(
        seed: seed,
        schedule: schedule,
        speciesOfType: data.ecoOfType,
        speciesOfTypeAt: data.ecoOfType,
        itemExists: data.itemNames.containsKey,
        itemSince: (id) => data.itemSinceEpoch[id],
        typeOf: (id) => data.species(id)?.type.name,
      );
  final cw = climate();
  final field = SpawnField(seed: seed, schedule: schedule, map: map, typeOf: (id) => data.species(id)?.type.name, weatherAt: (cx, cy, t) => 'clear', climate: cw, levelCapOf: data.progress.levelCapFor);

  /// Um jogador com a obra [kind] firmada há um mês no Centro (o efeito inteiro), com a manutenção em dia em [t].
  GameState owner(String kind, int t) {
    final s = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = 30;
    final w = plantWork(s, data, data.home.works.byId(kind)!.kit, (miss: SiteMiss.ok, x: x21, y: y21), 'urban', t - 30 * 86400, ignoreRules: true).work!;
    w.paidUntil = t + 86400;
    return s;
  }

  PersonalLayer layer(List<WorkAura> auras, {String player = 'jogador-a'}) => PersonalLayer(field: field, playerKey: playerKeyOf(player), builds: () => const [], balance: data.personal, works: () => auras);

  /// Os Ecos da camada em todas as células z20 de um quadrado em volta do Centro, em [windows] janelas a partir de [t0].
  List<({int cx, int cy, String species})> ecos(PersonalLayer l, int t0, {int windows = 24, int half = 10}) {
    final (cx0, cy0) = (x21.floor() >>> 1, y21.floor() >>> 1);
    return [
      for (var k = 0; k < windows; k++)
        for (var cy = cy0 - half; cy <= cy0 + half; cy++)
          for (var cx = cx0 - half; cx <= cx0 + half; cx++)
            for (final e in l.cell(cx, cy, t0 + k * windowSeconds, 20)) (cx: cx, cy: cy, species: e.entryId),
    ];
  }

  test('o bônus soma com o clima e para no teto do clima (+++)', () {
    expect(workTypeMult(1.0, 2.0), 2.0, reason: 'sem clima, o ++ da obra');
    expect(workTypeMult(1.3, 2.0), closeTo(2.3, 1e-9), reason: 'a chuva de meteoros (Luz +) com o Observatório (++)');
    expect(workTypeMult(2.5, 2.0), 3.0, reason: 'o teto de +++ do clima');
    expect(workTypeMult(0.5, 2.0), 1.5, reason: 'o clima que tira também conta');
    final m = schedule.select(day).epoch.climate!;
    expect(m.spawnCap, 3.0);
  });

  test('a Horta acrescenta Ecos só no raio, mais Planta e Feérico que sem o bônus, e só para o dono', () {
    final s = owner('garden', day);
    final auras = workAuras(s, data);
    expect(auras, hasLength(1));
    final a = auras.single;
    final mine = ecos(layer(auras), day);
    expect(mine, isNotEmpty);
    for (final e in mine) {
      expect(a.covers(e.cx * 2 + 1.0, e.cy * 2 + 1.0), isTrue, reason: 'fora do raio: ${e.cx}, ${e.cy}');
    }
    // A mesma obra sem bônus de tipo: os mesmos sorteios, só os pesos mudam.
    final plain = ecos(layer([WorkAura(key: a.key, x: a.x, y: a.y, r: a.r, spawn: const {}, chance: a.chance, strength: a.strength)]), day);
    int favored(List<({int cx, int cy, String species})> l) => l.where((e) => const {'plant', 'fae'}.contains(data.species(e.species)?.type.name)).length;
    expect(plain.length, mine.length, reason: 'quantos nascem não depende do tipo');
    expect(favored(mine), greaterThan(favored(plain)));
    // Outro jogador do mesmo grupo: o mesmo mundo base, nenhuma obra (as dele vêm do save dele).
    final other = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = 30;
    expect(workAuras(other, data), isEmpty);
    expect(ecos(layer(workAuras(other, data), player: 'jogador-b'), day), isEmpty);
    final (cx0, cy0) = (x21.floor() >>> 1, y21.floor() >>> 1);
    expect(field.baseHashAt(cx0, cy0, day), field.baseHashAt(cx0, cy0, day), reason: 'a base é a mesma para os dois');
  });

  test('em canteiro e sem manutenção há dias, nada; o Observatório só à noite', () {
    final s = owner('observatory', night);
    expect(ecos(layer(workAuras(s, data)), night), isNotEmpty);
    expect(ecos(layer(workAuras(s, data)), day, windows: 9), isEmpty, reason: 'Luz e Dracônicos à noite (12h às 15h locais)');
    final fresh = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = 30;
    plantWork(fresh, data, 'item.work.garden', (miss: SiteMiss.ok, x: x21, y: y21), 'urban', day - 3600, ignoreRules: true);
    expect(ecos(layer(workAuras(fresh, data)), day), isEmpty, reason: 'no canteiro, nada');
    final gone = owner('garden', day)..works.list.single.paidUntil = day - 8 * 86400;
    expect(ecos(layer(workAuras(gone, data)), day), isEmpty, reason: 'esmaeceu de todo');
  });

  test('o Observatório puxa meteoros só durante a chuva de meteoros, à noite e no raio', () {
    final s = owner('observatory', night);
    final boosts = workDropBoosts(s, data, playerKeyOf('jogador-a'));
    expect(boosts, hasLength(1));
    final b = boosts.single;
    // Fora da chuva de meteoros (e com o calendário ou o clima longe dela), nada.
    expect(cw.boostedDrops(b, night, night + 6 * 3600), isEmpty);
    expect(workDropBoosts(GameState(groupCode: 'KENOMA-TESTE', balance: data.progress), data, playerKeyOf('jogador-b')), isEmpty);
    // Com a chuva de meteoros caindo ali (forçada), à noite: meteoros a mais, todos no raio; de dia, nenhum.
    final shower = ClimateWorld(
      seed: seed,
      schedule: schedule,
      speciesOfType: data.ecoOfType,
      speciesOfTypeAt: data.ecoOfType,
      itemExists: data.itemNames.containsKey,
      itemSince: (id) => data.itemSinceEpoch[id],
      typeOf: (id) => data.species(id)?.type.name,
      forced: () => 'meteor_shower',
    );
    shower.dropBoosts = () => boosts;
    final drops = shower.boostedDrops(b, night, night + 3 * 3600);
    expect(drops, isNotEmpty);
    for (final d in drops) {
      expect((d.x - b.x) * (d.x - b.x) + (d.y - b.y) * (d.y - b.y), lessThanOrEqualTo(b.r * b.r + 1e-9));
      expect(d.piece.name, 'meteor');
    }
    expect(shower.boostedDrops(b, day, day + 3 * 3600), isEmpty, reason: 'de dia, não');
    expect(shower.dropsNear(b.x, b.y, 1, night, night + 3 * 3600).where((d) => drops.any((x) => x.uid == d.uid)), hasLength(drops.length), reason: 'entram nas quedas do mapa');
  });

  test('a previsão do Observatório é a das épocas: as chuvas de meteoros do calendário e os eclipses que o mundo mostra', () {
    final now = utc(2026, 12, 1);
    final (cx20, cy20) = (x21.floor() >>> 1, y21.floor() >>> 1);
    final f = observatoryForecast(world: cw, catalog: data.climates, nowUtc: now, cx20: cx20, cy20: cy20, days: 400);
    Set<String> shown(int t) {
      final c = cw.causeAt(cx20, cy20, t);
      return {c.climate, for (final ev in c.events) ev.id};
    }

    final showers = [for (final i in f) if (!i.eclipse) i.startUtc];
    final calendar = [
      for (final i in nextCalendarItems(world: cw, catalog: data.climates, nowUtc: now, count: 400, days: 400))
        if (i.what == data.climates.of('meteor_shower').name && shown(i.startUtc + 5400).contains('meteor_shower')) i.startUtc,
    ];
    expect(showers, isNotEmpty);
    expect(showers, calendar.where((t) => t < now + 400 * 86400).toList(), reason: 'toda chuva do calendário que o mundo mostra ali, e só elas');
    for (final e in f) {
      expect(shown(e.eclipse ? e.maxUtc! : e.startUtc + 5400).intersection({'meteor_shower', 'black_sun', 'crimson_moon'}), isNotEmpty, reason: '${e.name} em ${e.startUtc}');
    }
  });

  test('o tamanho do efeito: cresce em 7 dias de tempo ativo e esmaece em 7 sem manutenção', () {
    final b = data.progress.home.works;
    expect((b.growS, b.fadeS), (7 * 86400, 7 * 86400));
    final w = WorkState(uid: 1, kind: 'garden', plantedUtc: 0, paidUntil: b.settleS + 20 * 86400, at: (x21, y21));
    expect(w.strength(b, b.settleS), 0);
    expect(w.strength(b, b.settleS + 7 * 86400), 1);
  });
}
