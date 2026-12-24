/// 0.30.0: o que o jogador faz com as obras no mundo (GDD rev 403): plantar o kit no lugar, pôr e tirar quem trabalha,
/// escolher o refino da Forja, carregar os insumos, recolher e pagar a manutenção. Tudo, menos plantar (que já exige estar
/// no lugar), só vale a até [WorksBalance.reachM] da obra. A produção é a das estações da casa (`stations.dart`,
/// [runUntil]), [WorksBalance.speed] vezes mais rápida, com depósito do mesmo tamanho; ela começa quando a obra se firma e
/// para quando a manutenção vence. O que sai vai para a Bolsa (o jogador está lá). Dart puro.
library;

import 'dart:math' as math;

import '../core/species_ids.dart';
import '../data/game_data.dart';
import '../player/game_state.dart';
import '../player/home.dart' show StationState;
import '../player/dig.dart' show oreOf;
import '../player/works.dart';
import '../core/fnv.dart';
import '../world/climate_world.dart' show DropBoost;
import '../world/personal_layer.dart' show WorkAura;
import '../world/work_site.dart' show SiteMiss;
import 'bag.dart' show fitsAfter;
import 'grimoire.dart' show isKnown;
import 'quality.dart';
import 'stations.dart';

enum WorkResult { ok, locked, limit, noKit, site, tooClose, away, invalid, slotsFull, bagFull, missing, prepaid }

WorksBalance _b(GameState s) => s.balance.home.works;

bool worksOpen(GameState s) => s.playerLevel >= _b(s).unlockLevel;

/// Quantas obras o nível de agora deixa ter.
int worksLimit(GameState s) => _b(s).limitAt(s.playerLevel);

/// O próximo nível que abre mais uma obra, ou `null` se já está no máximo.
int? nextLimitLevel(GameState s) => _b(s).limits.where((p) => p.$1 > s.playerLevel && p.$2 > worksLimit(s)).firstOrNull?.$1;

/// A obra mais perto de ([x], [y]) (células z21) e a distância em metros, sem contar [except].
({WorkState work, double m})? nearestWork(GameState s, double x, double y, {int? except}) {
  ({WorkState work, double m})? best;
  for (final w in s.works.standing) {
    if (w.uid == except) continue;
    final d = w.distanceM(x, y);
    if (d != null && (best == null || d < best.m)) best = (work: w, m: d);
  }
  return best;
}

/// O jogador em ([x], [y]) está a até [WorksBalance.reachM] da obra [w].
bool atWork(GameState s, WorkState w, double x, double y) => (w.distanceM(x, y) ?? double.infinity) <= _b(s).reachM;

/// Planta o kit [kit] (da Bolsa) no ponto [site] (já levado à área aberta por `workSite`). [biome]: o do lugar (a Mina tira o
/// material dele). [ignoreRules]: o debug (sem nível, limite, kit, lugar nem distância).
({WorkResult result, WorkState? work}) plantWork(GameState s, GameData data, String kit, ({SiteMiss miss, double x, double y}) site, String? biome, int now, {bool ignoreRules = false}) {
  final def = data.home.works.byKit(kit);
  if (def == null) return (result: WorkResult.invalid, work: null);
  if (!ignoreRules) {
    if (!worksOpen(s)) return (result: WorkResult.locked, work: null);
    if (s.works.standing.length >= worksLimit(s)) return (result: WorkResult.limit, work: null);
    if (s.count(kit) <= 0) return (result: WorkResult.noKit, work: null);
    if (site.miss != SiteMiss.ok) return (result: WorkResult.site, work: null);
    final near = nearestWork(s, site.x, site.y);
    if (near != null && near.m < _b(s).minApartM) return (result: WorkResult.tooClose, work: null);
    s.take(kit);
  }
  final w = WorkState(uid: s.works.next++, kind: def.id, plantedUtc: now, paidUntil: now + _b(s).settleS + _b(s).dayS, biome: biome, at: (site.x, site.y));
  s.works.list.add(w);
  s.recordEvent('work_planted', def.id, 1);
  s.changed();
  return (result: WorkResult.ok, work: w);
}

/// Uma obra que voltou de um backup sem lugar ([WorkState.at] `null`) é plantada de novo em [site], com as mesmas regras de
/// lugar e de distância; o resto dela (quem trabalha, depósito, manutenção) continua.
WorkResult replantWork(GameState s, int uid, ({SiteMiss miss, double x, double y}) site) {
  final w = s.works.byUid(uid);
  if (w == null || w.at != null) return WorkResult.invalid;
  if (site.miss != SiteMiss.ok) return WorkResult.site;
  final near = nearestWork(s, site.x, site.y, except: uid);
  if (near != null && near.m < _b(s).minApartM) return WorkResult.tooClose;
  w.at = (site.x, site.y);
  s.changed();
  return WorkResult.ok;
}

/// Se [c] pode trabalhar na obra [def]: da família dela e numa camada que trabalha.
bool canWorkAt(WorkDef def, CreatureInstance c, GameState s) => familyOfId(c.speciesId) == def.family && s.balance.home.periodOf(c.speciesId, c.level) != null;

/// Quem trabalha em [w] agora, no ritmo das obras.
List<Worker> workWorkers(GameState s, WorkState w) => [
      for (final uid in w.station.workers)
        if (s.creature(uid) case final c?)
          if (s.balance.home.periodOf(c.speciesId, c.level) case final p?) Worker(uid, math.max(1, workPeriodS(c, p, _b(s).speed)), workQuality(c)),
    ];

/// As receitas que a Forja da obra pode fazer: as do kit que o jogador já conhece.
List<String> workChoices(GameState s, GameData data, WorkDef def) => [for (final r in def.product.recipes) if (data.recipes[r] case final rec? when isKnown(s, rec)) r];

/// O ciclo da obra [w]: `ore:2` é o minério da faixa 2 deste mundo (o mesmo par da escavação, `oreOf`).
List<String> workCycle(GameState s, GameData data, WorkDef def, WorkState w) => [
      for (final id in def.product.cycleOf(w.biome))
        id.startsWith('ore:') ? oreOf(s.seed, data.field.dig.tiers.firstWhere((t) => t.n == int.parse(id.substring(4)))) : id,
    ];

/// O que uma peça da obra gasta e entrega. A Mina entrega o material do ciclo do bioma (o primeiro serve para contar o
/// depósito); o Observatório não tem peça.
UnitPlan? workPlan(GameData data, WorkDef def, WorkState w) {
  final p = def.product;
  if (p.out != null) return UnitPlan(outId: p.out, outN: p.n);
  final cycle = p.cycleOf(w.biome);
  if (cycle.isNotEmpty) return UnitPlan(outId: cycle.first);
  final r = w.station.choice == null ? null : data.recipes[w.station.choice];
  if (r == null || !p.recipes.contains(r.id)) return null;
  return UnitPlan(need: {for (final e in r.inputs.entries) e.key: e.value * p.batch}, outId: r.outId, outN: r.outQty * p.batch);
}

/// Leva a produção de [w] até [t] (no máximo até a manutenção vencer, e nunca antes de firmar): o que saiu entra no
/// depósito, a carga gasta sai, e cada um conta de novo do ponto certo.
void settleWork(GameState s, GameData data, WorkState w, int t) {
  final def = data.home.works.byId(w.kind);
  final st = w.station;
  final ws = workWorkers(s, w);
  final from = w.firmAt(_b(s));
  for (final x in ws) {
    if ((st.since[x.uid] ?? from) < from) st.since[x.uid] = from; // no canteiro ninguém produz
  }
  final te = math.min(t, w.paidUntil);
  final p = def == null || w.at == null ? null : workPlan(data, def, w);
  if (p == null || te <= from) {
    if (p == null) {
      for (final x in ws) {
        if ((st.since[x.uid] ?? te) < te) st.since[x.uid] = te;
      }
    }
    return;
  }
  final run = runUntil(st, ws, p, depositUnits(ws, s.balance.home), te);
  final cycle = workCycle(s, data, def!, w);
  for (final x in ws) {
    final made = run.made[x.uid] ?? 0;
    final since = st.since[x.uid];
    if (since == null || te <= since) continue;
    st.since[x.uid] = run.blocked.contains(x.uid) ? te : since + made * x.periodS;
    for (var i = 0; i < made; i++) {
      for (final e in p.need.entries) {
        st.load[e.key] = (st.load[e.key] ?? 0) - e.value;
        if (st.load[e.key]! <= 0) st.load.remove(e.key);
      }
      final out = cycle.isEmpty ? p.outId! : cycle[w.made % cycle.length];
      w.made++;
      final key = stackKey(out, x.quality);
      st.stock[key] = (st.stock[key] ?? 0) + p.outN;
    }
  }
}

/// O estado de uma obra para a tela, sem mudar nada.
class WorkView {
  const WorkView({required this.def, required this.work, required this.workers, required this.ready, required this.cap, required this.firm, required this.paused, required this.strength, required this.firmInS, required this.paidLeftS});

  final WorkDef def;
  final WorkState work;
  final List<Worker> workers;

  /// Peças no depósito agora e quantas cabem (0 no Observatório).
  final int ready, cap;
  final bool firm, paused;

  /// O tamanho do efeito no mapa (0 a 1).
  final double strength;

  /// Quanto falta para firmar (0: firmada) e para a manutenção vencer (negativo: vencida há tanto).
  final int firmInS, paidLeftS;
}

WorkView workView(GameState s, GameData data, WorkState w, int t) {
  final def = data.home.works.byId(w.kind)!;
  final b = _b(s);
  final ws = workWorkers(s, w);
  final copy = WorkState(uid: w.uid, kind: w.kind, plantedUtc: w.plantedUtc, paidUntil: w.paidUntil, pausedS: w.pausedS, biome: w.biome, made: w.made, at: w.at, station: StationState.fromJson(w.station.toJson()));
  settleWork(s, data, copy, t);
  final p = workPlan(data, def, w);
  final ready = p == null ? 0 : (copy.station.stock.values.fold<int>(0, (a, v) => a + v) / p.outN).ceil();
  return WorkView(
    def: def,
    work: w,
    workers: ws,
    ready: ready,
    cap: p == null ? 0 : depositUnits(ws, s.balance.home),
    firm: w.firm(b, t),
    paused: w.paused(b, t),
    strength: w.strength(b, t),
    firmInS: math.max(0, w.firmAt(b) - t),
    paidLeftS: w.paidUntil - t,
  );
}

WorkResult _gate(GameState s, WorkState? w, double x, double y) {
  if (w == null || w.at == null) return WorkResult.invalid;
  return atWork(s, w, x, y) ? WorkResult.ok : WorkResult.away;
}

/// Põe [uid] para trabalhar na obra [workUid]: da família dela, com vaga; sai do Círculo.
WorkResult assignWork(GameState s, GameData data, int workUid, String uid, double x, double y, int now) {
  final w = s.works.byUid(workUid);
  final g = _gate(s, w, x, y);
  if (g != WorkResult.ok) return g;
  final def = data.home.works.byId(w!.kind), c = s.creature(uid);
  if (def == null || c == null || !canWorkAt(def, c, s) || s.busy(uid)) return WorkResult.invalid;
  if (w.station.workers.length >= s.balance.home.slotsAt(s.playerLevel)) return WorkResult.slotsFull;
  settleWork(s, data, w, now);
  s.circle.remove(uid);
  w.station.workers.add(uid);
  w.station.since[uid] = math.max(now, w.firmAt(_b(s)));
  s.changed();
  return WorkResult.ok;
}

/// Tira [uid] da obra (volta à coleção). O que ele já fez fica no depósito.
WorkResult unassignWork(GameState s, GameData data, int workUid, String uid, double x, double y, int now) {
  final w = s.works.byUid(workUid);
  final g = _gate(s, w, x, y);
  if (g != WorkResult.ok) return g;
  if (!w!.station.workers.contains(uid)) return WorkResult.invalid;
  settleWork(s, data, w, now);
  w.station.workers.remove(uid);
  w.station.since.remove(uid);
  s.changed();
  return WorkResult.ok;
}

/// Troca o refino da Forja (recolhe antes; a carga que sobrou volta para a Bolsa, o que couber).
WorkResult chooseWork(GameState s, GameData data, int workUid, String? choice, double x, double y, int now) {
  final w = s.works.byUid(workUid);
  final g = _gate(s, w, x, y);
  if (g != WorkResult.ok) return g;
  final def = data.home.works.byId(w!.kind);
  if (def == null || (choice != null && !workChoices(s, data, def).contains(choice))) return WorkResult.invalid;
  collectWork(s, data, workUid, x, y, now);
  for (final e in [...w.station.load.entries]) {
    final back = s.add(e.key, e.value);
    back >= e.value ? w.station.load.remove(e.key) : w.station.load[e.key] = e.value - back;
  }
  if (w.station.load.isNotEmpty) return WorkResult.bagFull;
  w.station.choice = choice;
  for (final x0 in w.station.workers) {
    w.station.since[x0] = math.max(now, w.firmAt(_b(s)));
  }
  s.changed();
  return WorkResult.ok;
}

/// Carrega a Forja com os insumos da Bolsa: o que falta para o depósito inteiro, a pior qualidade primeiro.
WorkResult loadWork(GameState s, GameData data, int workUid, double x, double y, int now) {
  final w = s.works.byUid(workUid);
  final g = _gate(s, w, x, y);
  if (g != WorkResult.ok) return g;
  final def = data.home.works.byId(w!.kind)!;
  final p = workPlan(data, def, w);
  if (p == null || p.need.isEmpty) return WorkResult.invalid;
  settleWork(s, data, w, now);
  final cap = depositUnits(workWorkers(s, w), s.balance.home);
  final stocked = (w.station.stock.values.fold<int>(0, (a, v) => a + v) / p.outN).ceil();
  final loaded = p.need.entries.map((e) => (w.station.load[e.key] ?? 0) ~/ e.value).fold(1 << 30, math.min);
  final can = p.need.entries.map((e) => s.count(e.key) ~/ e.value).fold(1 << 30, math.min);
  final units = math.min(math.max(0, cap - stocked - loaded), can);
  if (units <= 0) return can <= 0 ? WorkResult.missing : WorkResult.ok;
  final need = {for (final e in p.need.entries) e.key: e.value * units};
  if (!s.spend(need)) return WorkResult.missing;
  for (final e in need.entries) {
    w.station.load[e.key] = (w.station.load[e.key] ?? 0) + e.value;
  }
  s.changed();
  return WorkResult.ok;
}

/// Recolhe o depósito para a Bolsa (o que couber; o resto fica na obra).
WorkResult collectWork(GameState s, GameData data, int workUid, double x, double y, int now) {
  final w = s.works.byUid(workUid);
  final g = _gate(s, w, x, y);
  if (g != WorkResult.ok) return g;
  settleWork(s, data, w!, now);
  var full = false;
  for (final e in [...w.station.stock.entries]) {
    final got = s.add(e.key, e.value);
    if (got < e.value) full = true;
    got >= e.value ? w.station.stock.remove(e.key) : w.station.stock[e.key] = e.value - got;
  }
  s.changed();
  return full ? WorkResult.bagFull : WorkResult.ok;
}

/// Paga um dia de manutenção com os itens da Bolsa. Vencida, a obra volta de onde parou (a pausa entra em `pausedS`);
/// em dia, soma um dia, até [WorksBalance.prepayDays] adiantados.
WorkResult payWork(GameState s, GameData data, int workUid, double x, double y, int now) {
  final w = s.works.byUid(workUid);
  final g = _gate(s, w, x, y);
  if (g != WorkResult.ok) return g;
  final def = data.home.works.byId(w!.kind)!;
  final b = _b(s);
  if (w.paidUntil - now >= b.prepayDays * b.dayS) return WorkResult.prepaid;
  if (s.stacksFor(def.upkeep) == null) return WorkResult.missing;
  settleWork(s, data, w, now); // fecha a produção até onde ela foi
  s.spend(def.upkeep);
  if (w.paused(b, now)) {
    w.pausedS += now - math.max(w.paidUntil, w.firmAt(b));
    w.paidUntil = now + b.dayS;
    for (final x0 in w.station.workers) {
      if ((w.station.since[x0] ?? now) < now) w.station.since[x0] = now; // na pausa ninguém produziu
    }
  } else {
    w.paidUntil += b.dayS;
  }
  s.recordEvent('work_paid', w.kind, 1);
  s.changed();
  return WorkResult.ok;
}

/// As obras de [s] para a camada pessoal de spawn (só as que têm lugar): o raio, o bônus e o tamanho do efeito no tempo.
List<WorkAura> workAuras(GameState s, GameData data) {
  final b = _b(s);
  return [
    for (final w in s.works.list)
      if (data.home.works.byId(w.kind) case final def? when def.spawn.isNotEmpty)
        if (w.disc(def.radiusM) case final d?)
          WorkAura(key: w.uid, x: d.x, y: d.y, r: d.r, spawn: def.spawn, chance: b.ecoChance, nightOnly: def.nightOnly, strength: (t) => w.strength(b, t)),
  ];
}

/// Os meteoros a mais dos Observatórios de [s]: a chave junta o jogador ([playerKey]) e a obra, então nenhum outro
/// aparelho tem as mesmas quedas.
List<DropBoost> workDropBoosts(GameState s, GameData data, int playerKey) {
  final b = _b(s);
  return [
    for (final w in s.works.standing)
      if (data.home.works.byId(w.kind) case final def? when def.meteors)
        if (w.disc(def.radiusM) case final d?)
          DropBoost(key: fnv1a64([playerKey, w.uid]), x: d.x, y: d.y, r: d.r, piece: 'meteor', perHour: b.meteorsPerHour, strength: (t) => w.strength(b, t)),
  ];
}

/// O Observatório que está adiantando o céu em [t]: no lugar, firmado, com a manutenção em dia e alguém trabalhando.
WorkState? activeObservatory(GameState s, GameData data, int t) => s.works.list
    .where((w) => (data.home.works.byId(w.kind)?.meteors ?? false) && w.active(_b(s), t) && workWorkers(s, w).isNotEmpty)
    .firstOrNull;

/// A obra ativa em [t] que cumpre [what] e cujo raio cobre ([x], [y]) (células z21), ou `null`.
WorkState? workAround(GameState s, GameData data, bool Function(WorkDef d) what, double x, double y, int t) => s.works.standing.where((w) {
      final def = data.home.works.byId(w.kind);
      return def != null && what(def) && w.active(_b(s), t) && (w.distanceM(x, y) ?? double.infinity) <= def.radiusM;
    }).firstOrNull;

/// A Estação meteorológica que está adiantando o clima em [t]: no lugar, em dia e com alguém nela.
WorkState? activeForecast(GameState s, GameData data, int t) => s.works.list
    .where((w) => (data.home.works.byId(w.kind)?.forecast ?? false) && w.active(_b(s), t) && workWorkers(s, w).isNotEmpty)
    .firstOrNull;

/// A receita do kit de [def] (a Bancada), ou `null`.
Recipe? kitRecipe(GameData data, WorkDef def) => data.recipes.values.where((r) => r.outId == def.kit).firstOrNull;

/// O que desmontar [w] devolve à Bolsa: metade do kit (arredondada para baixo), o depósito e a carga da Forja.
Map<String, int> dismantleReturn(GameState s, GameData data, WorkState w, int now) {
  final def = data.home.works.byId(w.kind)!;
  final out = <String, int>{};
  for (final e in (kitRecipe(data, def)?.inputs ?? const <String, int>{}).entries) {
    if (e.value ~/ 2 > 0) out[e.key] = e.value ~/ 2;
  }
  final copy = WorkState(uid: w.uid, kind: w.kind, plantedUtc: w.plantedUtc, paidUntil: w.paidUntil, pausedS: w.pausedS, biome: w.biome, made: w.made, at: w.at, station: StationState.fromJson(w.station.toJson()));
  settleWork(s, data, copy, now);
  for (final m in [copy.station.stock, copy.station.load]) {
    for (final e in m.entries) {
      out[e.key] = (out[e.key] ?? 0) + e.value;
    }
  }
  return out;
}

/// 0.30.1: desmonta [w] no lugar: o que [dismantleReturn] diz vai para a Bolsa (se não cabe tudo, nada muda), quem
/// trabalha volta à coleção e a estrutura sai; o entorno esmaece como numa pausa e a obra sai do save quando some.
WorkResult dismantleWork(GameState s, GameData data, int workUid, double x, double y, int now) {
  final w = s.works.byUid(workUid);
  final g = _gate(s, w, x, y);
  if (g != WorkResult.ok) return g;
  if (w!.dismantled) return WorkResult.invalid;
  final back = dismantleReturn(s, data, w, now);
  if (!fitsAfter(s, data.craft, now, add: back)) return WorkResult.bagFull;
  for (final e in back.entries) {
    s.add(e.key, e.value);
  }
  w.station
    ..stock.clear()
    ..load.clear()
    ..since.clear()
    ..workers.clear();
  w.dismantledUtc = now;
  if (w.paidUntil > now) w.paidUntil = now;
  s.recordEvent('work_dismantled', w.kind, 1);
  s.changed();
  return WorkResult.ok;
}

/// Tira do save as obras desmontadas cujo entorno já sumiu. Devolve quantas saíram.
int pruneWorks(GameState s, int t) {
  final b = _b(s);
  final before = s.works.list.length;
  s.works.list.removeWhere((w) => w.dismantled && w.strength(b, t) <= 0);
  return before - s.works.list.length;
}
