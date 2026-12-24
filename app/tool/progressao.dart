/// 1.0 (M9): o simulador de progressão. Um jogador novo anda de verdade pelo mundo do jogo (Campinas, a época do APK) por
/// [Perfil.days] dias, e tudo o que rende algo passa pelas funções do jogo: o que nasce, a Aura, a sintonia jogada pelo jogador
/// de referência, a captura, a Bancada, a fusão, o ritual, a casa, a Fenda, a Incursão, o fórum e o Chat. Aqui só mora o que é
/// do jogador: por onde ele anda, no que ele toca e quanto tempo gasta em cada tela.
///
/// Rodar: `flutter test tool/progressao_rodar.dart`. A tabela está em `docs/balanceamento.md`.
library;

import 'dart:math' as math;

import 'package:kenoma/capture/seal.dart';
import 'package:kenoma/capture/session.dart';
import 'package:kenoma/capture/sky_rules.dart';
import 'package:kenoma/capture/tuning_setup.dart';
import 'package:kenoma/core/fnv.dart';
import 'package:kenoma/core/pcg32.dart';
import 'package:kenoma/core/species_ids.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/crafting/bag.dart';
import 'package:kenoma/crafting/conditions.dart';
import 'package:kenoma/crafting/crafting.dart';
import 'package:kenoma/crafting/fusion.dart';
import 'package:kenoma/crafting/crafting_data.dart';
import 'package:kenoma/crafting/crafting_state.dart';
import 'package:kenoma/crafting/grimoire.dart';
import 'package:kenoma/crafting/home_actions.dart';
import 'package:kenoma/crafting/loadout.dart';
import 'package:kenoma/crafting/lot_actions.dart';
import 'package:kenoma/crafting/major_fusion.dart';
import 'package:kenoma/crafting/quality.dart';
import 'package:kenoma/crafting/ritual.dart';
import 'package:kenoma/crafting/stations.dart';
import 'package:kenoma/data/game_data.dart';
import 'package:kenoma/player/circle.dart';
import 'package:kenoma/player/conjurer_balance.dart';
import 'package:kenoma/player/field_actions.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/player/progression.dart' show localDay, xpToNext;
import 'package:kenoma/ui/game/game_map_screen.dart' show worldConditionAt;
import 'package:kenoma/ui/map/map_assets.dart';
import 'package:kenoma/veil/build.dart';
import 'package:kenoma/veil/encounter.dart';
import 'package:kenoma/veil/incursion.dart';
import 'package:kenoma/veil/pressure.dart';
import 'package:kenoma/veil/rift.dart';
import 'package:kenoma/veil/rift_actions.dart';
import 'package:kenoma/veil/veil_data.dart';
import 'package:kenoma/veil/veil_driver.dart';
import 'package:kenoma/world/climate_world.dart';
import 'package:kenoma/world/field_driver.dart';
import 'package:kenoma/world/spawn_field.dart';
import 'package:kenoma/world/world_points.dart';
import 'package:kenoma/world/world_view.dart';

import '../test/support/reference_player.dart';

class Perfil {
  const Perfil({required this.minutes, required this.school, required this.home, this.days = 90, this.start = (-22.9056, -47.0608), this.seed = 1, this.noGps});

  final int minutes, days, seed;
  final School school;
  final bool home;
  final (double, double) start;

  /// Um trecho de cada passeio sem leitura de GPS, em segundos desde o começo dele.
  final (int, int)? noGps;
}

class Resultado {
  Resultado(this.perfil);

  final Perfil perfil;

  /// O nível no fim de cada dia (o índice 0 é o primeiro dia).
  final levels = <int>[];

  /// A experiência ganha em cada dia (com o descanso).
  final daily = <int>[];

  /// O dia (de 1 em diante) em que cada evento da história aconteceu pela primeira vez.
  final firstDay = <String, int>{};

  /// De onde veio a experiência bruta, e quantas vezes cada coisa aconteceu.
  final xp = <String, int>{}, count = <String, int>{};
  late GameState state;

  int? dayOfLevel(int l) => switch (levels.indexWhere((x) => x >= l)) { -1 => null, final i => i + 1 };
}

/// O que o jogador gasta de tempo, em segundos. É gosto e mão, não regra do jogo.
/// Por sintonia, a ficha do Eco, a escolha do selo e o resultado (20 s); por dia, a conversa no Chat (60 s).
/// Anda a 1,3 m/s, mas em linha reta rende menos: a rua dá volta, há travessia e semáforo.
const double _walkMps = 1.3, _straightMps = 0.9;
const int _stepS = 3, _prepS = 20, _chatS = 60, _craftS = 4, _claimS = 5, _sigilS = 25, _riftS = 60, _roomS = 8;

/// A mão é a do jogador típico das calibrações da sintonia.
const _hand = typicalPlayer;

/// Quantas rodadas de sigilos ele acerta, em cem.
const int _sigilOk = 78;

class Simulador {
  Simulador(this.p, this.data, this.assets) : r = Resultado(p) {
    s = GameState.fresh(groupCode: 'KENOMA-TESTE', startInventory: data.startInventory, balance: data.progress);
    r.state = s;
    climate = climateWorldFor(state: s, data: data, assets: assets);
    w = worldViewFor(state: s, data: data, assets: assets, weatherAt: climate.idAt, climate: climate);
    final points = WorldPoints(seed: w.field.seed, epochIdAt: (t) => data.schedule.select(t).epoch.id, snapper: w.field.snapper!);
    field = FieldDriver(state: s, data: data, world: w, points: points, nowUtc: () => t);
    v = VeilDriver(state: s, data: data, world: w, points: points, nowUtc: () => t, field: field);
    w
      ..dressHere = v.dress
      ..extraPickupM = (() => field.pickupM() + v.pickupM())
      ..aids = v.aids
      ..sparkExtra = v.sparkExtra
      ..extraSpawns = v.spawns;
    s.accept = (key, n) => acceptable(s, data.craft, t, key, n);
  }

  final Perfil p;
  final GameData data;
  final MapAssets assets;
  final Resultado r;
  late final GameState s;
  late final ClimateWorld climate;
  late final WorldView w;
  late final FieldDriver field;
  late final VeilDriver v;
  late final Pcg32 _luck = Pcg32(fnv1a64([p.seed, 0x534d]), 0x5349);

  int t = 0, _from = 0, _end = 0, _day = 0;
  late double lat = p.start.$1, lon = p.start.$2;
  double _heading = 0, _walked = 0;
  final _seenRitual = <int>{}, _gaveUp = <int>{};

  Resultado run() {
    const day0 = 1798416000; // 2026-12-28 00:00 UTC
    var before = 0;
    for (_day = 1; _day <= p.days; _day++) {
      final base = day0 + (_day - 1) * 86400 + 3 * 3600; // meia-noite em Brasília
      _home();
      // Dois passeios: o do almoço (40%) e o da noite (60%).
      _session(base + 12 * 3600 + 900, (p.minutes * 60 * 0.4).round(), first: true);
      _home();
      _session(base + 19 * 3600 + 1800, (p.minutes * 60 * 0.6).round());
      r.levels.add(s.playerLevel);
      final now = _total();
      r.daily.add(now - before);
      before = now;
    }
    return r;
  }

  void _gain(String what, void Function() f) {
    final before = _total();
    f();
    final got = _total() - before;
    if (got > 0) r.xp[what] = (r.xp[what] ?? 0) + got;
  }

  /// A experiência acumulada (com o descanso), lida da própria curva do jogo.
  int _total() {
    var n = s.progress.xp + s.progress.bankedXp;
    for (var l = 1; l < s.progress.level; l++) {
      n += _curve[l] ??= xpToNext(l, data.progress);
    }
    return n;
  }

  final _curve = <int, int>{};

  void _home() {
    lat = p.start.$1;
    lon = p.start.$2;
  }

  void _noteEvents() {
    for (final e in s.story.events.entries) {
      if (e.value > 0) r.firstDay.putIfAbsent(e.key, () => _day);
    }
  }

  void _n(String k) => r.count[k] = (r.count[k] ?? 0) + 1;

  // ── O passeio ───────────────────────────────────────────────────────────

  void _session(int from, int seconds, {bool first = false}) {
    t = _from = from;
    _end = from + seconds;
    _heading = ((_day * 137 + (first ? 0 : 71)) % 360) * math.pi / 180;
    w.refresh(lat: lat, lon: lon, tUtc: t);
    s.ensureDaily(data.forum, data.schedule.select(t).epoch.id, localDay(t));
    s.ensureWeekly(data.mentor, data.weekly, data.schedule.select(t).epoch.id, localDay(t));
    if (s.canChooseSchool && s.chooseSchool(p.school)) t += 90; // os três testes
    _build();
    if (first) t += _chatS;
    if (p.home) _atHome();
    _bench();
    _veil(); // com uma Fenda ou uma dungeon ao alcance, o passeio começa por ela
    var turned = false, sinceBench = t, sinceVeil = 0;
    while (t < _end) {
      if (!turned && t > from + seconds ~/ 2) {
        _heading += math.pi + 0.35; // a volta, por outra rua
        turned = true;
      }
      _tick();
      final target = _target();
      if (target != null) {
        if (!target.isEco) {
          _walkTo(target.x, target.y);
          if (w.distanceM(target) < 6) _gaveUp.add(target.uid); // a Bolsa não aceitou
        } else if (w.distanceM(target) <= w.touchRangeM * 0.9) {
          capturedByRitualOnly(target.entryId) ? _ritual(target) : _encounter(target);
        } else {
          _walkTo(target.x, target.y);
        }
      } else {
        if (t - sinceVeil > 60) {
          sinceVeil = t;
          if (_veil()) continue;
        }
        _walk(_heading);
      }
      if (t - sinceBench > 240) {
        sinceBench = t;
        _bench();
      }
    }
    _noteEvents();
  }

  void _tick() {
    if (p.noGps case (final a, final b) when t - _from >= a && t - _from < b) return; // o mapa fica parado, o tempo não
    _gain('fagulhas', () => w.refresh(lat: lat, lon: lon, tUtc: t));
    for (final x in [...w.spawns]) {
      if (!x.isEco && !x.isSpark && w.canReach(x)) {
        _gain('materiais', () => w.touch(x, t));
        t += 1;
      }
      if (x.isEco && capturedByRitualOnly(x.entryId)) noteRitualSighting(s, data.ritual, x.uid, x.entryId, _seenRitual);
    }
    s.tickChat(_stepS.toDouble(), t, data.mentor);
    v.tick(t);
    field.tick(t);
    syncRitualUnlock(s);
    _claims();
  }

  void _claims() {
    for (var i = 0; i < 3; i++) {
      _gain('pedidos do fórum', () {
        if (s.claimDaily(i, t)) {
          _n('pedidos');
          t += _claimS;
        }
      });
    }
    _gain('desafio da semana', () {
      if (s.claimWeekly(data.weekly, t) != null) {
        _n('semanais');
        t += _claimS;
      }
    });
  }

  void _walk(double h) {
    final d = _straightMps * _stepS;
    lat += d * math.cos(h) / 111320;
    lon += d * math.sin(h) / (111320 * math.cos(lat * math.pi / 180));
    t += _stepS;
    _walked += _walkMps * _stepS;
    if (_walked >= 1) {
      s.recordEvent('walk_m', '', _walked.floor());
      _walked -= _walked.floor();
    }
  }

  void _walkTo(double x, double y) => _walk(math.atan2(x - w.playerX, -(y - w.playerY)));

  /// O Eco mais perto, à vista, que ele ainda não largou.
  WorldSpawn? _target() {
    WorldSpawn? best;
    var bestM = 110.0;
    // Com pouco giz, o giz do chão vale o desvio: sem ele não há selo.
    final chalk = s.count('item.chalk') < 4;
    for (final x in w.spawns) {
      if (chalk && x.entryId == 'item.chalk' && !_gaveUp.contains(x.uid) && w.distanceM(x) < math.min(bestM, 70)) (best, bestM) = (x, w.distanceM(x));
      if (!x.isEco || _gaveUp.contains(x.uid) || tierOfId(x.entryId) == SpeciesTier.archetype) continue;
      if (capturedByRitualOnly(x.entryId) && _ritualPlan(x) == null) continue;
      final m = w.distanceM(x);
      if (m < bestM) (best, bestM) = (x, m);
    }
    return best;
  }

  // ── A sintonia ──────────────────────────────────────────────────────────

  Seal? _seal() => ([for (final x in data.tuning.seals) if (s.count(x.id) > 0) x]..sort((a, b) => b.tolerance.compareTo(a.tolerance))).firstOrNull;

  bool _play(TuningSetup setup, int uid) {
    final rng = Pcg32(fnv1a64([uid, t]), 0x54);
    final run = setup.start(data.tuning.balance, rng);
    _hand.play(run, seed: hashMod(fnv1a64([uid, t]), 1 << 30));
    _last = resolveTuning(run, rng);
    t += _last.durationS.round() + _prepS;
    _n(_last.success ? 'sintonias boas' : 'sintonias perdidas');
    return _last.success;
  }

  late TuningOutcome _last;

  void _encounter(WorldSpawn eco) {
    final species = data.species(eco.entryId);
    if (species == null) {
      _gaveUp.add(eco.uid);
      return;
    }
    final level = (eco.level ?? 1).clamp(1, s.balance.levelCapFor(species.id));
    for (var tries = 0; tries < 2; tries++) {
      if (_seal() == null) _bench();
      final seal = _seal();
      if (seal == null) {
        _n('sem selo');
        break;
      }
      final q = s.bestQuality(seal.id)!;
      s.spend({stackKey(seal.id, q): 1});
      final sky = skyEffect(data.sky, species.type, uid: eco.uid, utc: t, sunAltDeg: w.sunAltDeg, playerLevel: s.playerLevel, climateSpawn: w.field.schedule.select(t).epoch.climate?.def(w.climate.id)?.spawn ?? const {});
      final ok = _play(
          encounterSetup(state: s, data: data, world: w, veil: v, eco: eco, species: species, level: level, sky: sky, seal: seal, sealQ: q, tonic: null, stars: constellationTuning(s, data, species.type.name), lullaby: false, now: t),
          eco.uid);
      if (ok) {
        chargeElite(s, data.veil);
        _gain('capturas', () => awardCapture(state: s, data: data, world: w, veil: v, eco: eco, species: species, level: level, sky: sky, ectoplasm: _last.ectoplasm, now: t));
        awardCircleXp(s);
        w.remove(eco);
        _circle();
        return;
      }
      if (sealSaved(eco.uid, t, w.abilities().of('seal_save_pct') + (v.fx(t)['seal_save_pct'] ?? 0))) {
        s.add(seal.id, 1, q: q);
        _n('selos poupados');
      }
      if (_last.fled && s.conjurer.school != School.shaman) {
        s.markDone(eco.uid, t);
        w.remove(eco);
        return;
      }
      // Insistir no mesmo Eco só com selo sobrando: com poucos, um Eco mais fácil rende mais.
      if (data.tuning.seals.fold(0, (n, x) => n + s.count(x.id)) < 3) break;
    }
    _gaveUp.add(eco.uid);
  }

  // ── O ritual ────────────────────────────────────────────────────────────

  /// A tentativa certa, se a pesquisa já abriu a receita inteira, a hora é a dela e há material e Círculo.
  RitualAttempt? _ritualPlan(WorldSpawn eco) {
    final recipe = data.ritual.of(eco.entryId), species = data.species(eco.entryId);
    if (recipe == null || species == null || s.playerLevel < s.cb.ritualLevel || ritualRevealed(s, recipe) < recipe.slotCount) return null;
    final world = worldConditionAt(data: data, assets: assets, climate: climate, cx20: eco.cellX, cy20: eco.cellY, x21: eco.x, y21: eco.y, t: t);
    if (!recipe.condition.holds(world)) return null;
    final strong = [for (final c in s.collection) if (!s.busy(c.uid) && c.level >= recipe.circleMinLevel && (data.species(c.speciesId)?.type.beats(species.type) ?? false)) c].firstOrNull;
    if (strong == null) return null;
    for (final m in recipe.materials) {
      if (_ensure(m.item, m.qty)) continue;
      if (!_essence(m.item, m.qty, but: strong.uid)) {
        r.count['ritual sem ${m.item}'] = (r.count['ritual sem ${m.item}'] ?? 0) + 1;
        _gaveUp.add(eco.uid);
        return null;
      }
    }
    return RitualAttempt(materials: [for (final m in recipe.materials) PlacedMaterial(m.item, m.qty)], circleUid: strong.uid, world: world);
  }

  /// A Essência de um tipo sai da destilação dos Ecos dele que ele tem.
  bool _essence(String item, int n, {String? but}) {
    while (s.count(item) < n) {
      final c = [for (final c in s.collection) if (tierOfId(c.speciesId) == SpeciesTier.eco && c.uid != but && !s.busy(c.uid) && !s.inCircle(c.uid) && item == 'item.essence.${data.species(c.speciesId)?.type.name}') c].firstOrNull;
      if (c == null || distill(s, c.uid, data) == null) return false;
      t += _craftS;
    }
    return true;
  }

  void _ritual(WorldSpawn eco) {
    final plan = _ritualPlan(eco);
    if (plan == null) {
      _gaveUp.add(eco.uid);
      return;
    }
    _intoCircle(plan.circleUid!);
    final level = (eco.level ?? 1).clamp(1, s.balance.levelCapFor(eco.entryId));
    t += 45;
    _gain('rituais', () => performRitual(state: s, data: data, recipe: data.ritual.of(eco.entryId)!, attempt: plan, uid: eco.uid, level: level, nowUtc: t, variant: eco.variant, shiny: eco.shiny, pressed: !ritualPresses(v, level) || _sigils()));
    w.remove(eco);
    _gaveUp.add(eco.uid);
    _n('rituais');
  }

  bool _sigils() {
    t += _sigilS;
    return _luck.nextFloat() * 100 < _sigilOk;
  }

  // ── A Fenda e a Incursão ────────────────────────────────────────────────

  /// Vai até a Fenda ou a dungeon mais perto que ele já pode fechar, se cabe no resto do passeio.
  bool _veil() {
    if (s.playerLevel < 20 || t > _end - 300) return false;
    final d = data.veil, reach = (_end - t - 180) * _straightMps * 0.8; // a volta não precisa caber
    double dist(double x, double y) => math.sqrt(math.pow(x - w.playerX, 2) + math.pow(y - w.playerY, 2)) * w.metersPerCell21;
    final rifts = [for (final x in v.rifts(math.min(1500, reach), t)) if (x.open && !sealedByMe(s, x)) x]..sort((a, b) => dist(a.point.x, a.point.y).compareTo(dist(b.point.x, b.point.y)));
    for (final x in rifts) {
      for (final e in sealCost(d, x).entries) {
        if (!_ensure(e.key, e.value)) _essence(e.key, e.value);
        // Sem criatura do tipo para destilar, o passeio vai até uma Destilaria trocar Pó por Essência.
        if (s.count(e.key) < e.value && e.key.startsWith('item.essence.') && s.count(e.key.replaceFirst('essence', 'dust')) >= 10 * (e.value - s.count(e.key))) {
          final still = field.near('station.still', math.min(1500, reach), t).firstOrNull;
          if (still != null && _goto(still.x, still.y)) _ensure(e.key, e.value);
        }
      }
      _circleAgainst(d.aethyrs[x.aethyr].type);
      if (sealBlocker(s, data, x, 0) case final why?) {
        _n('Fenda à vista: $why ${[for (final e in sealCost(d, x).entries) if (s.count(e.key) < e.value) '${e.key} ${s.count(e.key)} de ${e.value}']}');
        continue;
      }
      if (!_goto(x.point.x, x.point.y)) return true;
      // Primeiro entra (a Fenda aberta rende a Incursão), depois sela.
      if (incursionBlocker(s, d, 0, rift: x, now: t) == null && _end - t > 420) _incursion(rift: x);
      t += _riftS;
      _gain('Fendas seladas', () => sealRift(s, data, x, t, won: _sigils() || _sigils(), fx: v.fx(t)));
      _n('Fendas');
      return true;
    }
    for (final x in v.near(kDungeonPoint, math.min(1200, reach), t)) {
      if (incursionBlocker(s, d, 0, dungeon: x, now: t) != null || _end - t < 420) continue;
      if (!_goto(x.x, x.y)) return true;
      _incursion(dungeon: x);
      return true;
    }
    return false;
  }

  bool _goto(double x, double y) {
    for (var i = 0; i < 600 && t < _end + 120; i++) {
      if (math.sqrt(math.pow(x - w.playerX, 2) + math.pow(y - w.playerY, 2)) * w.metersPerCell21 < 30) return true;
      _tick();
      _walkTo(x, y);
    }
    return false;
  }

  void _incursion({Rift? rift, WorldPoint? dungeon}) {
    _gain('Incursões', () {
      final d = data.veil, run = startIncursion(s, d, t, rift: rift, dungeon: dungeon, biome: dungeon == null ? null : w.biomeKeyOf(dungeon.cx20, dungeon.cy20));
      while (!runLost(s, d) && !run.finished) {
        t += _roomS;
        switch (run.room.kind) {
          case RoomKind.choice:
            chooseOption(s, data, t, 0, fx: v.fx(t));
          case RoomKind.rest || RoomKind.treasure:
            resolveRoom(s, data, t, won: true, fx: v.fx(t));
          case RoomKind.tuning || RoomKind.sigils || RoomKind.guardian:
            final target = data.species('${runFamily(run, data)}.eco') ?? data.tuning.species.first;
            final sv = run.room.kind == RoomKind.guardian ? runSovereign(s, run, d, t) : null;
            var won = sv == null || pactBlocker(s, data, sv) == null || !sv.phases.any((x) => x.kind == PhaseKind.circle);
            for (final ph in roomPhases(s, run, d, t)) {
              if (!won) break;
              won = switch (ph.kind) {
                PhaseKind.tuning => _play(veilTuning(v, roomSetup(v, target, run.level, t), uid: run.hash ^ t, now: t, rule: ph.rule), run.hash),
                PhaseKind.sigils => _sigils(),
                PhaseKind.circle => true,
              };
            }
            resolveRoom(s, data, t, won: won, fx: v.fx(t));
        }
        if (run.cleared && !run.finished) run.go(run.room.next.first);
      }
      _n(endIncursion(s, data, t).finished ? 'Incursões vencidas' : 'Incursões perdidas');
    });
  }

  // ── A Bancada ───────────────────────────────────────────────────────────

  Here get _here => w.here(lat, lon, t);

  /// Tenta chegar a [n] de [item] com as receitas que ele conhece, até [depth] degraus de refino abaixo.
  bool _ensure(String item, int n, [int depth = 3]) {
    if (s.count(item) >= n) return true;
    if (depth == 0) return false;
    final here = _here;
    for (final recipe in data.recipes.values.where((x) => x.outId == item && isKnown(s, x) && levelBlocker(s, x, data.craft.balance) == null && usableHere(x, here))) {
      for (var guard = 0; guard < 12 && s.count(item) < n; guard++) {
        for (final e in recipe.inputs.entries) {
          _ensure(e.key, e.value, depth - 1);
        }
        if (craftAt(s, recipe, data.craft, here) == null) break;
        t += _craftS;
        _n('fabricações');
      }
      if (s.count(item) >= n) return true;
    }
    return false;
  }

  /// Abre espaço na Bolsa (descarta a pilha de que mais tem, menos o que vira selo), veste o que tem e tenta uma receita nova.
  void _tidy() {
    final book = data.craft;
    while (slotsUsed(s, book) > bagCapacity(s, book, t) - 5) {
      // A pilha maior de que sobra; sem nenhuma, a menor de todas que não vira selo.
      bool seal(String k) => k.startsWith('item.chalk') || k.startsWith('item.seal') || k.startsWith('item.ref') || k == 'item.salt' || k == 'item.wax';
      final piles = [for (final e in s.inventory.entries) if (e.value > 0 && !seal(e.key) && (!e.key.startsWith('item.ectoplasm') || e.value > 99)) e]..sort((a, b) => b.value.compareTo(a.value));
      if (piles.isEmpty) break;
      final e = piles.first.value > 20 ? piles.first : piles.last;
      if (discard(s, book, e.key, e.value > 99 ? e.value - 99 : e.value) == null) break;
      t += 2;
      _n('descartes');
    }
    for (final id in const ['item.bag.deep', 'item.bag.satchel']) {
      if (s.crafting.equipped.values.every((k) => k != id)) _ensure(id, 1);
    }
    for (final slot in LoadoutSlot.values) {
      if (s.crafting.equipped[slot] != null) continue;
      final key = [for (final e in s.inventory.entries) if (e.value > 0 && book.item(e.key)?.kind == slot.kind) e.key].firstOrNull;
      if (key != null && equip(s, book, slot, key)) t += 3;
    }
    for (final x in data.recipes.values) {
      if (x.discovery != Discovery.experiment || isKnown(s, x) || x.inputs.length + (x.anyEssence > 0 ? 1 : 0) > 3) continue;
      final essence = essenceIds.where((e) => s.count(e) > 0).firstOrNull;
      if (x.inputs.keys.any((k) => s.count(k) == 0) || (x.anyEssence > 0 && essence == null) || unmetNeeds(x.needs, _here, book.balance).isNotEmpty) continue;
      t += 20;
      if (experiment(s, [...x.inputs.keys, if (x.anyEssence > 0) essence!], data.recipes.values, book, _here).learned != null) _n('receitas descobertas');
      break;
    }
  }

  void _bench() {
    _tidy();
    // Perto do nível das Fendas, o que o selamento gasta fica pronto antes dos selos (o sal pede sol; a cera e o giz, noite).
    if (s.playerLevel >= 18) data.veil.cost('rift', 'seal_cost').forEach(_ensure);
    // Selos: o melhor que der, até ter seis na Bolsa.
    final seals = [...data.tuning.seals]..sort((a, b) => b.tolerance.compareTo(a.tolerance));
    int have() => seals.fold(0, (n, x) => n + s.count(x.id));
    for (final x in seals) {
      if (have() >= 6) break;
      _ensure(x.id, s.count(x.id) + 6 - have());
    }
    // O que os pedidos do dia e o da semana pedem na Bancada.
    for (final q in s.story.daily.quests) {
      if (q.claimed || q.claimable) continue;
      if (q.kind == 'craft') {
        final recipe = data.recipes[q.key];
        if (recipe != null) _ensure(recipe.outId, s.count(recipe.outId) + q.target - q.progress);
      }
      if (q.kind == 'distill') _distill(1, force: true);
    }
    _distill(8);
    _fuse();
    _circle();
  }

  /// Destila os repetidos: de cada família ficam [keep] Ecos, os de nível mais alto.
  void _distill(int keep, {bool force = false}) {
    final by = <String, List<CreatureInstance>>{};
    for (final c in s.collection) {
      if (tierOfId(c.speciesId) == SpeciesTier.eco && !s.busy(c.uid) && !s.inCircle(c.uid)) (by[c.speciesId] ??= []).add(c);
    }
    for (final l in by.values) {
      l.sort((a, b) => a.level.compareTo(b.level));
      while (l.length > keep) {
        if (distill(s, l.removeAt(0).uid, data) == null) break;
        t += _craftS;
        _n('destilações');
        if (force) return;
      }
    }
  }

  void _fuse() {
    if (s.playerLevel < s.cb.fusionLevel) return;
    for (final f in fusionFamilies(data)) {
      final ecos = [for (final c in fusibleEcos(s, f)) if (!s.inCircle(c.uid)) c]..sort((a, b) => a.level.compareTo(b.level));
      if (ecos.length >= s.cb.fusionEcoCount) {
        final uids = [for (final c in ecos.take(s.cb.fusionEcoCount)) c.uid];
        if (fusionBlocker(s, data, f, uids) == null) {
          _gain('fusões', () => fuse(s, data, f, uids, nowUtc: t));
          _n('fusões');
          t += 15;
        }
      }
      final spirits = majorSpirits(s, f), offerings = majorOfferings(s, f);
      if (spirits.length >= s.cb.majorSpiritCount && offerings.isNotEmpty) {
        final uids = [for (final c in spirits.take(s.cb.majorSpiritCount)) c.uid];
        if (majorBlocker(s, data, f, uids, offerings.first.uid, confirmCircle: true) == null) {
          _gain('fusões', () => fuseMajor(s, data, f, uids, offerings.first.uid, nowUtc: t, confirmCircle: true));
          _n('fusões maiores');
          t += 15;
        }
      }
    }
  }

  // ── O Círculo, a build e a casa ─────────────────────────────────────────

  void _circle() {
    final best = [for (final c in s.collection) if (!s.busy(c.uid)) c]..sort((a, b) => b.level.compareTo(a.level));
    final types = {for (final u in s.circle) data.species(s.creature(u)!.speciesId)?.type};
    for (final c in best) {
      if (s.circle.length >= 3) return;
      if (!s.inCircle(c.uid) && types.add(data.species(c.speciesId)?.type)) s.toggleCircle(c.uid);
    }
  }

  void _intoCircle(String uid) {
    if (s.inCircle(uid)) return;
    if (s.circle.length >= 3) s.toggleCircle(s.circle.first);
    s.toggleCircle(uid);
  }

  void _circleAgainst(String type) {
    if (s.circle.any((u) => data.species(s.creature(u)?.speciesId ?? '')?.type.strongAgainst.any((x) => x.name == type) ?? false)) return;
    final c = [for (final c in s.collection) if (!s.busy(c.uid) && (data.species(c.speciesId)?.type.strongAgainst.any((x) => x.name == type) ?? false)) c].firstOrNull;
    if (c != null) _intoCircle(c.uid);
  }

  /// As duas primeiras linhas da escola e a primeira de todas, com os pontos em ordem.
  void _build() {
    final d = data.veil;
    for (var slot = 0; slot < lineSlots(s, d); slot++) {
      if (slot < s.veil.lines.length && s.veil.lines[slot].isNotEmpty) continue;
      for (final l in d.lines) {
        if (lineBlocker(s, d, l, slot) == null && setLine(s, d, slot, l.id)) break;
      }
    }
    for (final id in [...s.veil.lines]) {
      while (id.isNotEmpty && raiseLine(s, d, id)) {}
    }
    v.refreshFx();
  }

  static const _wanted = {'garden': 'item.herbs', 'still': 'item.pure_water'};

  void _atHome() {
    if (!homeOpen(s)) return;
    final (x, y) = latLonToTileFraction(lat, lon, biomeZoom);
    if (s.home.cell == null) {
      setHome(s, (x.floor(), y.floor()), t);
      ensureLotStarted(s, data);
      for (final def in data.home.stations) {
        final piece = data.home.pieceOfStation(def.id);
        if (piece == null || stationPlaced(s, data, def.id) || piecesLeft(s, piece.item) == 0) continue;
        spot:
        for (var py = -8; py < 8; py++) {
          for (var px = -8; px < 8; px++) {
            if (placePiece(s, data, piece.item, px, py, 0, t) == LotResult.ok) break spot;
          }
        }
      }
      t += 120;
    }
    final here = (lat: lat, lon: lon);
    for (final def in data.home.stations.where((x) => stationPlaced(s, data, x.id))) {
      final st = s.home.stations[def.id];
      if (st == null || st.workers.isEmpty) {
        final c = [for (final c in s.collection) if (!s.busy(c.uid) && !s.inCircle(c.uid) && canWork(def, c, s.balance.home)) c].firstOrNull;
        if (c == null || assign(s, data, here, def.id, c.uid, t) != HomeResult.ok) continue;
        final options = stationChoices(s, data, def), want = _wanted[def.id];
        if (options.isNotEmpty) choose(s, data, here, def.id, options.contains(want) ? want : options.last, t);
      }
      collect(s, data, here, def.id, t);
      _n('coletas de estação');
    }
    // O que saiu das estações vai para a Bolsa.
    for (final e in [...s.home.storage.entries]) {
      if (!e.key.startsWith('item.lot.') && !e.key.startsWith('item.station.') && !e.key.startsWith('item.furniture.')) takeItem(s, here, e.key, e.value);
    }
    t += 30;
  }
}
