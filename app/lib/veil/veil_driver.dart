/// 1.0 (M6): o Véu em volta do jogador: Fendas, dungeons, Mercador e o que ele deixou no chão; a Exposição que sobe e desce; o
/// que a build muda no Radar, na coleta e no lugar; e os Ecos que nascem de um colapso, de um Chamado ou da Exposição no alto.
/// Junta as regras de `veil/` ao mundo do mapa, no molde do `FieldDriver`. Dart puro.
library;

import 'dart:math' as math;

import '../core/astro.dart' show sunAltitudeDeg;
import '../core/fnv.dart';
import '../core/plural.dart';
import '../core/species_ids.dart';
import '../core/tiles.dart';
import '../crafting/conditions.dart';
import '../crafting/home_actions.dart' show canEnterLot;
import '../crafting/loadout.dart';
import '../capture/eco_type.dart';
import '../data/game_data.dart';
import '../player/field_actions.dart' show activeConstellations;
import '../player/game_state.dart';
import '../player/progression.dart' show localDay;
import '../world/field_driver.dart';
import '../world/hills.dart';
import '../world/spawn_field.dart';
import '../world/traffic_graph.dart' show TrafficGraph;
import '../world/world_points.dart';
import '../world/world_view.dart';
import 'build.dart';
import 'exposure.dart';
import 'rift.dart';
import 'rift_actions.dart';
import 'rites.dart';
import 'school.dart';
import 'trades.dart';
import 'veil_data.dart';
import 'visitors.dart';
import 'veil_state.dart';

/// A marca dos Ecos de um colapso ([WorldSpawn.tag]): a captura traz uma Corrompida.
const String kCorruptedTag = 'corrupted';

/// Algo do Véu à vista: a Fenda, a entrada de uma dungeon, o Mercador ou o que o jogador deixou no chão.
class VeilMark {
  const VeilMark.rift(Rift this.rift, this.x, this.y)
      : kind = kRiftPoint,
        visitor = null,
        point = null,
        placed = null;
  VeilMark.point(WorldPoint this.point)
      : kind = point.kind,
        visitor = null,
        x = point.x,
        y = point.y,
        rift = null,
        placed = null;
  VeilMark.visitor(Visitor this.visitor, this.x, this.y)
      : kind = visitor.kind,
        rift = null,
        point = visitor.point,
        placed = null;
  VeilMark.placed(Placed this.placed)
      : kind = placed.kind,
        visitor = null,
        x = placed.x,
        y = placed.y,
        rift = null,
        point = null;

  /// `visitor.*`, `rift`, `dungeon`, `merchant`, `sentinel`, `trap`, `guardian`, `altar` ou `ritual`.
  final String kind;
  final double x, y;
  final Rift? rift;
  final WorldPoint? point;
  final Placed? placed;
  final Visitor? visitor;
}

class VeilDriver {
  VeilDriver({required this.state, required this.data, required this.world, required this.points, required this.nowUtc, required this.field});

  final GameState state;
  final GameData data;
  final WorldView world;
  final WorldPoints points;
  final FieldDriver field;
  final int Function() nowUtc;

  VeilData get d => data.veil;
  /// O jogador como número, para os sorteios que só ele vê.
  int get _key => world.personal?.playerKey ?? 0;
  double get _x => world.playerX;
  double get _y => world.playerY;
  bool get atHome => world.hasPlayer && canEnterLot(state, _x, _y);

  // ── A build ──────────────────────────────────────────────────────────

  int _fxAt = -1;
  Map<String, double> _fx = const {};

  /// Os efeitos do equipamento e da build, refeitos no máximo uma vez por segundo (a coleta pergunta a cada spawn).
  Map<String, double> fx([int? at]) {
    final t = at ?? nowUtc();
    if (t == _fxAt) return _fx;
    _fxAt = t;
    return _fx = loadoutEffects(state, data.craft, t);
  }

  /// Esquece a conta de agora (a build ou o equipamento mudou).
  void refreshFx() => _fxAt = -1;

  double pickupM() => (fx()['pickup_m'] ?? 0) + (fx()['aura_m'] ?? 0);

  /// Uma Fagulha em dobro, às vezes: o sorteio sai do uid dela.
  int sparkExtra(WorldSpawn s) => hashMod(fnv1a64([s.uid, 0x53504b]), 100) < (fx()['spark_pct'] ?? 0) ? s.quantity : 0;

  // ── Exposição ──────────────────────────────────────────────────────────

  double exposure(int t) => state.veil.exposure.at(t, d.exposure, resting: atHome, restPct: fx(t)['expo_rest_pct'] ?? 0);
  int band(int t) => d.exposure.bandOf(exposure(t));
  void expose(double amount, int t) => state.veil.exposure.add(amount, t, d.exposure, lessPct: fx(t)['expo_less_pct'] ?? 0);

  /// A mentira que o celular sussurra agora, ou `null`.
  String? whisper(int t) {
    final i = whisperAt(band(t), d.whispers.length, playerKey: _key, now: t);
    return i == null ? null : d.whispers[i];
  }

  /// O eco falso do Radar com a costura aberta: a direção (radianos) e a distância, ou `null`. Muda a cada 10 minutos.
  ({double angle, double m})? falseEcho(int t) {
    if (band(t) < 2) return null;
    final h = fnv1a64([_key, t ~/ 600, 0x46414c53]);
    return (angle: hashMod(h, 628) / 100, m: 60.0 + hashMod(fnv1a64([h, 1]), 160));
  }

  // ── Os lugares ─────────────────────────────────────────────────────────

  List<WorldPoint> near(String kind, double radiusM, int t) {
    final k = d.points[kind];
    return k == null || !world.hasPlayer ? const [] : points.near(k, _x, _y, radiusM, t);
  }

  /// A Fenda do ponto [p] como este jogador a vê: durante o Acalanto dele, parada no instante em que o ritual começou.
  Rift? riftOf(WorldPoint p, int t) {
    final calm = state.veil.live('ritual', t).where((r) => r.id == 'ritual.world.calm' && placedDistanceM(r, p.x, p.y) <= d.ritual(r.id)!.radiusM).firstOrNull;
    return riftAt(p, calm?.fromUtc ?? t, d.rift, d.aethyrs.length);
  }

  /// As Fendas a até [radiusM], da mais perto à mais longe.
  List<Rift> rifts(double radiusM, int t) => state.playerLevel < d.integer('rift', 'level', 8) ? const [] : [for (final p in near(kRiftPoint, radiusM, t)) ?riftOf(p, t)];

  /// A Fenda aberta em cujo entorno o jogador está.
  Rift? surrounding(int t) => rifts(d.rift.nearM, t).where((r) => r.open && !sealedByMe(state, r)).firstOrNull;

  /// O que o Radar diz da Fenda mais perto, ou `null`.
  ({Rift rift, double m, double angle})? riftSignal(int t) {
    final r = rifts(d.rift.radarM, t).where((r) => r.open && !sealedByMe(state, r)).firstOrNull;
    return r == null ? null : (rift: r, m: r.point.distanceM(_x, _y), angle: math.atan2(r.point.y - _y, r.point.x - _x));
  }

  int _marksAt = -1;
  List<VeilMark> _marks = const [];

  /// O que desenhar em [t].
  List<VeilMark> marks(int t) {
    if (t == _marksAt) return _marks;
    _marksAt = t;
    final view = world.viewM;
    return _marks = [
      for (final r in rifts(view, t)) VeilMark.rift(r, r.point.x, r.point.y),
      if (state.playerLevel >= d.integer('incursion', 'level', 20))
        for (final p in near(kDungeonPoint, view, t)) VeilMark.point(p),
      if (state.playerLevel >= d.integer('merchant', 'level', 3))
        for (final p in near(kMerchantPoint, view, t)) VeilMark.point(p),
      for (final p in state.veil.placed)
        if (p.liveAt(t) && placedDistanceM(p, _x, _y) <= view) VeilMark.placed(p),
    ];
  }

  double distanceM(VeilMark m) {
    final (lat, _) = tileFractionToLatLon(_x, _y, biomeZoom);
    return math.sqrt((m.x - _x) * (m.x - _x) + (m.y - _y) * (m.y - _y)) * metersPerCell(lat);
  }

  // ── O lugar ────────────────────────────────────────────────────────────

  static const _imitates = {'sacred': 'sacred', 'cemetery': 'sacred', 'green': 'green', 'industrial': 'urban', 'telecom': 'lit'};

  /// [FieldDriver.dress] com as janelas raras, o altar efêmero e o Avesso do dia.
  Here dress(Here h0, bool stations) {
    final h = field.dress(h0, stations), t = h.utc;
    if (d.isEmpty) return h;
    final (x, y) = latLonToTileFraction(h.lat, h.lon, biomeZoom);
    final altar = state.veil.live('altar', t).where((p) => placedDistanceM(p, x, y) <= kAltarM).firstOrNull;
    final feels = altar == null ? null : data.craft.items[altar.id]?.imitates;
    final close = rifts(d.rift.nearM, t);
    return h.withVeil(
      windows: {
        if (close.any((r) => r.open)) 'near_rift',
        if (close.any((r) => r.stage == RiftStage.unstable)) 'rift_unstable',
        if (activeConstellations(state, data).isNotEmpty) 'constellation',
        if (band(t) >= 2) 'exposure_high',
      },
      biome: _imitates[feels],
      water: feels == 'water',
      sunAltDeg: ritualHere('ritual.world.invert', x, y, t) == null ? null : -h.sunAltDeg,
    );
  }

  /// O ritual de mundo [id] do jogador que vale em ([x], [y]).
  Placed? ritualHere(String id, double x, double y, int t) {
    final r = d.ritual(id);
    return r == null ? null : state.veil.live('ritual', t).where((p) => p.id.split(':').first == id && placedDistanceM(p, x, y) <= r.radiusM).firstOrNull;
  }

  /// O que o relevo e as Fendas dizem de ([x], [y]) para a condição de um ritual: `hill` e `rift_scar`.
  Set<String> placesAt(double? Function(double x, double y) heightAt, double x, double y, int t) => {
        if (isHill(heightAt, x, y, world.metersPerCell21)) 'hill',
        if (nearScar(t)) 'rift_scar',
      };

  /// O jogador está na cicatriz de uma Fenda (uma grande obra se sela ali).
  bool nearScar(int t) => rifts(d.rift.touchM, t).any((r) => stageFor(state, r) == RiftStage.scar);

  // ── O que ajuda ──────────────────────────────────────────────────────────

  /// Até quando a Lanterna de Fresta mostra os Ocultos, e o raio dela.
  int lanternUntil = 0;
  double lanternM = 0;

  RadarAids aids(int t) {
    final a = field.aids(t);
    final b = band(t), more = (fx(t)['radar_m'] ?? 0) + d.exposure.radarM[b], hidden = d.exposure.hiddenM[b], range = data.street.traceRangeM;
    return (
      scannerBonus: a.scannerBonus,
      hearM: a.hearM,
      rangeMult: a.rangeMult * (range + more) / range,
      reveal: [
        ...a.reveal,
        if (hidden > 0) (x: _x, y: _y, m: hidden),
        if (t < lanternUntil) (x: _x, y: _y, m: lanternM),
        if (state.conjurer.school == SchoolSkill.sentinel.school)
          for (final p in state.veil.live('sentinel', t)) (x: p.x, y: p.y, m: d.number('school', 'sentinel_m', 120)),
      ],
    );
  }

  // ── Ecos do Véu ────────────────────────────────────────────────────────

  String? _ecoOfType(String type) {
    final f = data.families.where((f) => f.type == type).firstOrNull;
    return f == null ? null : '${f.id}.eco';
  }

  WorldSpawn? _spawn(int uid, String species, double x, double y, int level, int window, {String? variant, String? tag}) {
    final s = points.snapper.snap(x.floor() ~/ 2, y.floor() ~/ 2, 0.5, 0.5);
    if (s == null || !s.keep) return null;
    final cx = x.floor() ~/ 2, cy = y.floor() ~/ 2;
    return WorldSpawn(
        uid: uid, kind: 'eco', entryId: species, quantity: 1, x: (cx + s.px) * 2, y: (cy + s.py) * 2, cellX: cx, cellY: cy, window: window,
        level: level.clamp(1, state.balance.levelCapFor(species)), variant: variant, tag: tag, personal: true);
  }

  /// Os Ecos que o Véu acrescenta em [t]: a onda de um colapso (igual para o grupo), o Chamado de espécie e, com a Exposição no
  /// alto, um Carmesim só deste jogador.
  List<WorldSpawn> spawns(int t) {
    if (d.isEmpty || !world.hasPlayer) return const [];
    final out = <WorldSpawn?>[], mpc = world.metersPerCell21;
    for (final r in rifts(world.viewM + d.rift.nearM, t)) {
      if (r.stage != RiftStage.collapse || ritualHere('ritual.world.banish', _x, _y, t) != null) continue;
      final species = _ecoOfType(d.aethyrs[r.aethyr].type), hour = t ~/ 3600;
      if (species == null) continue;
      for (var i = 0; i < d.integer('rift', 'collapse_ecos', 6); i++) {
        final h = fnv1a64([r.point.uid, hour, i, 0x434f4c]), a = hashMod(h, 628) / 100, m = 15 + hashMod(fnv1a64([h, 1]), d.rift.nearM.round() - 15);
        final corrupt = hashMod(fnv1a64([h, 2]), 100) < d.integer('rift', 'collapse_corrupt_pct', 60);
        out.add(_spawn(fnv1a64([h, 3]), species, r.point.x + math.cos(a) * m / mpc, r.point.y + math.sin(a) * m / mpc, r.level, hour, tag: corrupt ? kCorruptedTag : null));
      }
    }
    for (final p in state.veil.live('ritual', t).where((p) => p.id.startsWith('ritual.world.summon:'))) {
      final species = _ecoOfType(p.id.split(':').last), turn = (t - p.fromUtc) ~/ 300;
      if (species == null) continue;
      final h = fnv1a64([_key, p.fromUtc, turn]), a = hashMod(h, 628) / 100, m = 8 + hashMod(fnv1a64([h, 1]), 24);
      out.add(_spawn(fnv1a64([h, 3]), species, p.x + math.cos(a) * m / mpc, p.y + math.sin(a) * m / mpc, state.playerLevel, turn));
    }
    for (final v in visitors(t)) {
      if (v.def.ecos == 0) continue;
      final species = _ecoOfType('spectral');
      for (final e in v.trail(t)) {
        final level = state.playerLevel - 2 + v.point.roll('level${e.i}', 5);
        if (species != null) out.add(_spawn(fnv1a64([v.point.uid, e.i, 0x484541]), species, e.x, e.y, level, v.point.window));
      }
    }
    _dropped.removeWhere((e) => t >= e.$2);
    out.addAll([for (final e in _dropped) e.$1]);
    if (band(t) >= 3 && data.families.isNotEmpty) {
      final bx = _x.floor() ~/ 32, by = _y.floor() ~/ 32, w = t ~/ 600, h = fnv1a64([_key, bx, by, w, 0x4352494d]);
      if (hashMod(h, 100) < d.exposure.crimsonPct) {
        final f = data.families[hashMod(fnv1a64([h, 1]), data.families.length)];
        out.add(_spawn(fnv1a64([h, 3]), '${f.id}.eco', bx * 32 + 16.0, by * 32 + 16.0, state.playerLevel, w, variant: 'crimson'));
      }
    }
    return [for (final s in out) if (s != null && !state.isDone(s.uid)) s];
  }

  // ── O tempo ────────────────────────────────────────────────────────────

  int _tickAt = 0, _bandSaid = -1;
  final _trapsSaid = <int>{};
  final _pinged = <(int, int)>{};

  /// A cada poucos segundos com o mapa aberto: a Exposição do entorno, as magias que o nível ensina, a visita aos Guardiões, as
  /// armadilhas que fecharam e os avisos. Devolve o que dizer.
  List<String> tick(int t) {
    if (d.isEmpty || !world.hasPlayer) return const [];
    final dt = _tickAt == 0 || t <= _tickAt ? 0 : math.min(60, t - _tickAt), out = <String>[];
    _tickAt = t;
    final v = state.veil, e = fx(t);
    state.xpPct = e['xp_pct'] ?? 0;
    v.exposure.settle(t, d.exposure, resting: atHome, restPct: e['expo_rest_pct'] ?? 0);
    if (dt > 0 && !atHome && !world.quiet()) {
      final (lat, lon) = tileFractionToLatLon(_x, _y, biomeZoom);
      var perMin = surrounding(t) == null ? 0.0 : d.exposure.riftPerMin;
      if (sunAltitudeDeg(lat, lon, t) < data.craft.balance.nightSunDeg) perMin += d.exposure.nightPerMin;
      if (perMin > 0) expose(perMin * dt / 60, t);
    }
    final b = band(t);
    if (_bandSaid >= 0 && b != _bandSaid) out.add(fillText(d.text('exposure', b > _bandSaid ? 'up' : 'down'), {'faixa': d.bands[b].name}));
    _bandSaid = b;
    for (final sp in learnSpells(state, d)) {
      out.add('Magia aprendida: ${sp.name}');
    }
    out.addAll(visitGuardians(state, d, _x, _y, t));
    for (final p in v.live('trap', t)) {
      if (trapFull(d, p, t) && _trapsSaid.add(p.fromUtc)) {
        out.add(fillText(d.text('school/texts', 'trap.full'), {'lugar': placeName(p), 'nome': data.species(trapSpecies(p, trapFamilies(p), spirit: (e['trap_spirit'] ?? 0) > 0))?.name ?? 'Um Eco'}));
      }
    }
    if (state.conjurer.school == SchoolSkill.sentinel.school) {
      for (final p in v.live('sentinel', t)) {
        if (!_pinged.add((p.fromUtc, t ~/ 600))) continue;
        final (lat, lon) = tileFractionToLatLon(p.x, p.y, biomeZoom);
        final heard = world.field.around(lat: lat, lon: lon, tUtc: t, radiusM: d.number('school', 'sentinel_m', 120), playerLevel: state.playerLevel);
        if (heard.any((s) => s.isRare(state.playerLevel) && !state.isDone(s.uid))) out.add(fillText(d.text('school/texts', 'sentinel.ping'), {'lugar': placeName(p)}));
      }
    }
    final day = localDay(t);
    if (v.corrupted.isNotEmpty && v.once('flee', day)) {
      for (final uid in state.circle) {
        if (!isCorrupted(state, uid) || hashMod(fnv1a64([day, ...uid.codeUnits]), 100) >= 25) continue;
        out.add(fillText(d.text('corruption', 'on_flee_try'), {'nome': data.species(state.creature(uid)!.speciesId)?.name ?? ''}));
        break;
      }
    }
    v.prune(t);
    return out;
  }

  // ── Os veículos do Véu ─────────────────────────────────────────────────────

  /// O grafo das ruas, para a rota deles. Sem ele (testes, mapa sem pacote), não passa ninguém.
  TrafficGraph? graph;
  final _plans = <int, Visitor?>{};
  final _planning = <int>{};
  final _dropped = <(WorldSpawn, int)>[];

  /// Quem está rodando em volta em [t]. A rota se calcula uma vez, em fatias; até lá o veículo ainda não chegou.
  List<Visitor> visitors(int t) {
    final g = graph;
    if (g == null || world.quiet()) return const [];
    final out = <Visitor>[];
    for (final MapEntry(key: kind, value: def) in d.visitors.entries) {
      if (state.playerLevel < def.level) continue;
      for (final p in near(kind, def.runM + world.viewM, t)) {
        if (def.night) {
          final (lat, lon) = tileFractionToLatLon(p.x, p.y, biomeZoom);
          if (sunAltitudeDeg(lat, lon, t) >= data.craft.balance.nightSunDeg) continue;
        }
        if (_plans.containsKey(p.uid)) {
          if (_plans[p.uid] case final v?) out.add(v);
        } else if (_planning.add(p.uid)) {
          if (_plans.length > 64) _plans.clear();
          planVisitor(g, p, def, mpc: world.metersPerCell21).then((v) => _plans[p.uid] = v, onError: (Object _) => _plans[p.uid] = null).whenComplete(() => _planning.remove(p.uid));
        }
      }
    }
    return out;
  }

  /// Toque no veículo [v] em [t]: o que ele deixa, uma vez, e o que dizer.
  String touchVisitor(Visitor v, double t) {
    final at = v.at(t), now = t.floor(), path = 'visitors/${v.kind}/texts', uid = v.point.uid;
    if (v.kind == kHearse) return d.text(path, 'look');
    if (state.isDone(uid)) return d.text(path, 'done');
    final (lat, _) = tileFractionToLatLon(_x, _y, biomeZoom);
    if (math.sqrt((at.x - _x) * (at.x - _x) + (at.y - _y) * (at.y - _y)) * metersPerCell(lat) > v.def.touchM) return d.text(path, 'far');
    if (v.kind == kCart) {
      final range = d.integers('visitors/$kCart', 'dust'), n = range.first + v.point.roll('dust', range.last - range.first + 1);
      final item = 'item.dust.${EcoType.values[v.point.roll('type', EcoType.values.length)].name}';
      state.markDone(uid, now);
      state.add(item, n);
      return fillText(d.text(path, 'got'), {'n': n, 'item': data.itemName(item)});
    }
    final f = data.families[v.point.roll('family', data.families.length)], biome = world.biomeKeyOf(_x.floor() ~/ 2, _y.floor() ~/ 2);
    final s = _spawn(fnv1a64([uid, 0x44524f50]), '${f.id}.eco', _x, _y, state.playerLevel + 2, v.point.window, variant: data.variants.containsKey(biome) ? biome : 'urban');
    if (s == null) return d.text(path, 'far');
    state.markDone(uid, now);
    _dropped.add((s, now + 600));
    return fillText(d.text(path, 'stop'), {'nome': data.species(s.entryId)?.name ?? ''});
  }

  /// Quanto o tráfego comum anda perto de uma Fenda aberta (o Engarrafamento do Véu).
  double trafficMult(int t) => d.isEmpty || surrounding(t) == null ? 1 : d.number('rift', 'jam_mult', 0.2);

  /// Onde algo ficou, em palavras: a direção e a distância de quem lê, nunca um endereço.
  String placeName(Placed p) {
    final m = placedDistanceM(p, _x, _y);
    if (m < 60) return 'bem perto';
    const dirs = ['leste', 'sudeste', 'sul', 'sudoeste', 'oeste', 'noroeste', 'norte', 'nordeste'];
    final i = ((math.atan2(p.y - _y, p.x - _x) / (math.pi / 4)).round() + 8) % 8;
    return '${m < 1000 ? '${(m / 10).round() * 10} m' : '${(m / 1000).toStringAsFixed(1).replaceAll('.', ',')} km'} a ${dirs[i]}';
  }

  /// As famílias que uma armadilha pode pegar: as dos moradores do bioma dela.
  List<String> trapFamilies(Placed p) {
    final biome = world.biomeKeyOf(p.x.floor() ~/ 2, p.y.floor() ~/ 2);
    return data.field.dwellerFamilies[biome] ?? data.field.dwellerFamilies['default'] ?? [for (final f in data.families) f.id];
  }

  // ── Magias do mapa ───────────────────────────────────────────────────────

  /// Usa a magia [sp] no mapa. Devolve o que dizer, ou `null` se a elite não está carregada.
  String? castOnMap(Spell sp) {
    final t = nowUtc();
    if (!castSpell(state, d, sp, fx(t), t)) return null;
    switch (sp.effect) {
      case 'pull':
        final n = world.collectSparks(world.viewM, t);
        return n == 0 ? 'Nenhuma Fagulha à vista.' : countText(n, 'Fagulha veio até você', plural: 'Fagulhas vieram até você');
      case 'lantern':
        lanternUntil = t + sp.seconds.round();
        lanternM = sp.value;
        return 'A fresta abriu. Olhe em volta.';
    }
    return sp.use;
  }

  /// A criatura saiu de um Eco do colapso ([WorldSpawn.tag]): entra Corrompida.
  void noteCapture(WorldSpawn eco) {
    if (eco.tag == kCorruptedTag && tierOfId(eco.entryId) == SpeciesTier.eco) {
      state.veil.corrupted.add(GameState.uidKey(eco.uid));
      state.changed();
    }
  }
}
