/// 1.0 (M5): as regras de campo que não são coleta nem sintonia (GDD, "Constelações", "Estabilidade", "Companheiro",
/// "Vínculo", "Lures" e "Expedições"). Tudo sai do save, do tempo e de hash; os números estão em `campo.json`. Dart puro.
library;

import 'dart:math' as math;

import '../core/fnv.dart';
import '../core/species_ids.dart';
import '../crafting/loadout.dart' show loadoutEffects;
import '../crafting/quality.dart';
import '../data/field_data.dart';
import '../data/game_data.dart';
import '../veil/build.dart' show lucky;
import '../world/world_points.dart';
import 'circle.dart';
import 'field_state.dart';
import 'game_state.dart';

// ── Constelações ──────────────────────────────────────────────────────────────────────────────────────────────────────

/// As Constelações que o Círculo de agora forma.
List<Constellation> activeConstellations(GameState s, GameData data) {
  final m = circleMembers(s, data);
  if (m.length < 2) return const [];
  final families = [for (final x in m) familyOfId(x.species.id)];
  // 1.0: a Quimera conta também pelo tipo enxertado. Um Círculo aguenta uma Constelação; os traços e o Astrolábio, mais uma.
  final types = {for (final x in m) x.species.type.name, for (final uid in s.circle) ?s.veil.grafts[uid]};
  final max = 1 + (loadoutEffects(s, data.craft, 0)['constellation_max'] ?? 0).round();
  return [
    for (final c in data.field.constellations)
      if (c.family != null ? families.where((f) => f == c.family).length == circleSlots : c.types.isNotEmpty && c.types.every(types.contains)) c,
  ].take(max).toList();
}

/// As habilidades de mapa do Círculo com o que as Constelações de família acrescentam.
MapAbilities mapAbilitiesOf(GameState s, GameData data) {
  final base = abilitiesOf(s, data);
  final active = activeConstellations(s, data).where((c) => c.family != null && c.abilityMult != 1);
  if (active.isEmpty) return base;
  final values = {...base.values};
  for (final c in active) {
    final kind = data.species('${c.family}.eco')?.ability?.kind;
    if (kind != null && values.containsKey(kind)) values[kind] = values[kind]! * c.abilityMult;
  }
  return MapAbilities(auraBonusM: values['aura_bonus_m'] ?? base.auraBonusM, pickupBonusM: values['spark_pickup_bonus_m'] ?? base.pickupBonusM, values: values);
}

/// Registra no Grimório as que o jogador formou pela primeira vez. Devolve as novas.
List<Constellation> discoverConstellations(GameState s, GameData data) {
  final fresh = [for (final c in activeConstellations(s, data)) if (s.field.constellations.add(c.id)) c];
  if (fresh.isNotEmpty) s.recordEvent('constellation', '', fresh.length);
  return fresh;
}

/// O que as Constelações de agora mudam numa sintonia contra o tipo [target].
({double wanderMult, bool noResistance}) constellationTuning(GameState s, GameData data, String target) {
  var wander = 1.0, none = false;
  for (final c in activeConstellations(s, data)) {
    if (c.wanderTypes.contains(target)) wander *= c.wanderMult;
    none = none || c.noResistance.contains(target);
  }
  return (wanderMult: wander, noResistance: none);
}

// ── Estabilidade ──────────────────────────────────────────────────────────────────────────────────────────────────────

/// O que o próximo grau de [c] custa, ou `null` no último (ou se a espécie não existe).
({String itemId, int qty})? stabilityCost(CreatureInstance c, GameData data) {
  final type = data.species(c.speciesId)?.type.name;
  if (type == null || c.stability >= data.field.stabilityCost.length) return null;
  return (itemId: 'item.essence.$type', qty: data.field.stabilityCost[c.stability] * (tierOfId(c.speciesId) == SpeciesTier.eco ? 1 : 2));
}

/// Sobe um grau de estabilidade, pago em Essência do tipo. `false` se falta Essência ou já está no terceiro grau.
bool stabilize(GameState s, GameData data, String uid) {
  final c = s.creature(uid);
  final cost = c == null ? null : stabilityCost(c, data);
  if (c == null || cost == null || !s.spend({cost.itemId: cost.qty})) return false;
  s.replaceCreature(c.stabilized());
  s.recordEvent('stabilize', '', 1);
  return true;
}

/// O Poder vezes isto, pelo grau.
double stabilityPowerMult(CreatureInstance c, FieldData f) =>
    c.stability <= 0 || f.stabilityPower.isEmpty ? 1 : 1 + f.stabilityPower[math.min(c.stability, f.stabilityPower.length) - 1] / 100;

/// O Traço que o terceiro grau libera, acima do teto da camada: sai do uid, entre os de bioma que ela ainda não tem.
String? stabilityTrait(CreatureInstance c, GameData data, List<String> has) {
  if (data.field.stabilityCost.isEmpty || c.stability < data.field.stabilityCost.length) return null;
  final free = [for (final k in data.variants.keys) if (k != 'shiny' && k != kAncientVariant && !has.contains(k)) k]..sort();
  return free.isEmpty ? null : free[hashMod(fnv1a64([...c.uid.codeUnits, salt('stab')]), free.length)];
}

/// A variante das criaturas revividas de um fóssil.
const kAncientVariant = 'ancient';

/// Elas trabalham mais rápido, na casa e nas obras.
const kAncientWorkSpeed = 1.25;

// ── Companheiro ───────────────────────────────────────────────────────────────────────────────────────────────────────

/// Quem anda ao lado do Conjurador: a frente do Círculo.
CreatureInstance? companionOf(GameState s) => s.circle.isEmpty ? null : s.creature(s.circle.first);

/// Põe [uid], que já está no Círculo, na frente dele.
bool leadCircle(GameState s, String uid) {
  if (!s.circle.remove(uid)) return false;
  s.circle.insert(0, uid);
  s.changed();
  return true;
}

// ── Vínculo ───────────────────────────────────────────────────────────────────────────────────────────────────────────

/// O tipo de ponto dos moradores.
const kDwellerPoint = 'dweller';

/// O morador de um ponto: a família sai do bioma do lugar e do sorteio do ponto. `null` se ninguém mora nesse bioma.
String? dwellerSpecies(FieldData f, WorldPoint p, String? biome) {
  final fams = f.dwellerFamilies[biome] ?? f.dwellerFamilies['default'] ?? const [];
  return fams.isEmpty ? null : '${fams[p.roll('family', fams.length)]}.spirit';
}

/// O que ele quer hoje: um dia em cada três, a oferenda preferida vale por dois dias.
String? dwellerWish(FieldData f, WorldPoint p, String speciesId, int day) =>
    p.roll('wish$day', 3) == 0 ? f.offeringFor[familyOfId(speciesId)] : null;

enum OfferResult { ok, joined, already, today, missing }

BondState bondOf(GameState s, WorldPoint p) => s.field.bonds[GameState.uidKey(p.uid)] ?? BondState();

/// Deixa [item] para o morador de [p] no dia local [day]. Com a afinidade cheia ele se junta ao jogador sem selo, no nível
/// [level].
OfferResult offer(GameState s, GameData data, WorldPoint p, String speciesId, String item, int day, int now, {required int level}) {
  final b = bondOf(s, p);
  if (b.joined) return OfferResult.already;
  if (b.lastDay >= day) return OfferResult.today;
  if (!data.field.offerings.contains(item) || !s.take(item)) return OfferResult.missing;
  b
    ..lastDay = day
    ..affinity = math.min(data.field.bondDays, b.affinity + (dwellerWish(data.field, p, speciesId, day) == item || lucky(loadoutEffects(s, data.craft, now)['bond_pct'], [p.uid, day]) ? 2 : 1));
  s.field.bonds[GameState.uidKey(p.uid)] = b;
  s.recordEvent('offering', item, 1);
  if (b.affinity < data.field.bondDays) {
    s.changed();
    return OfferResult.ok;
  }
  b.joined = true;
  s.addCreature(CreatureInstance(uid: 'bond-${GameState.uidKey(p.uid)}', speciesId: speciesId, level: level, capturedUtc: now));
  s.recordEvent('bond_joined', speciesId, 1);
  return OfferResult.joined;
}

// ── Lures ─────────────────────────────────────────────────────────────────────────────────────────────────────────────

/// Quem chegou à isca.
class LureVisitor {
  const LureVisitor({required this.uid, required this.speciesId, required this.level, required this.atUtc});

  final int uid;
  final String speciesId;
  final int level, atUtc;
}

/// Arma a isca [item] em casa. A anterior se perde. `false` se não há a isca ou o item não é uma.
bool setLure(GameState s, FieldData f, String item, int now) {
  if (f.lure(item) == null || !s.take(item)) return false;
  s.field.lure = LureState(item: item, fromUtc: now);
  s.recordEvent('lure', item, 1);
  s.changed();
  return true;
}

/// A chance a mais, em por cento, pelas peças de decoração do lote.
int decorPct(GameState s, GameData data) {
  final n = s.home.lot.placed.where((p) => data.home.pieces[p.item]?.decor ?? false).length;
  return math.min(data.field.lureDecorMaxPct, n * data.field.lureDecorPct);
}

/// Quem chegou até [now], pelo tempo desde que a isca foi armada: cada hora cheia é um sorteio próprio, então abrir o app
/// uma ou dez vezes dá o mesmo. [night] diz se é noite na casa. Só Ecos e Espíritos; quem já foi atendido ou esperou
/// demais não aparece.
List<LureVisitor> lureVisitors(GameState s, GameData data, int playerKey, int now, {required bool Function(int t) night}) {
  final l = s.field.lure;
  final def = l == null ? null : data.field.lure(l.item);
  if (l == null || def == null || now < l.fromUtc) return const [];
  final chance = def.chance * (1 + decorPct(s, data) / 100);
  final out = <LureVisitor>[];
  for (var i = 1; i <= math.min(def.hours, (now - l.fromUtc) ~/ 3600); i++) {
    final at = l.fromUtc + i * 3600;
    if (at + data.field.lureKeepS <= now) continue;
    final h = fnv1a64([s.seed, playerKey, l.fromUtc, i, salt('lure')]);
    if (hashMod(h, 1000000) >= chance * 1000000 || (def.nightOnly && !night(at)) || s.isDone(h)) continue;
    final fam = pickWeighted(def.families, (n) => hashMod(fnv1a64([h, 1]), n));
    if (fam == null) continue;
    final spirit = s.playerLevel >= s.cb.spiritSpawnLevel && hashMod(fnv1a64([h, 2]), 100) < 10;
    final id = '$fam.${spirit ? 'spirit' : 'eco'}';
    if (data.species(id) == null) continue;
    out.add(LureVisitor(uid: h, speciesId: id, level: (s.playerLevel - 2 + hashMod(fnv1a64([h, 3]), 4)).clamp(1, s.balance.levelCapFor(id)), atUtc: at));
  }
  return out;
}

// ── Expedições ────────────────────────────────────────────────────────────────────────────────────────────────────────

enum ExpeditionResult { ok, busy, full, unknownPlace, invalid }

/// Manda [uid] por [hours] horas a um lugar já visitado do bioma [biome] ([places]: os biomas por onde o jogador passou).
ExpeditionResult sendExpedition(GameState s, FieldData f, String uid, String biome, int hours, int now, {required Set<String> places}) {
  if (s.creature(uid) == null || !f.expeditionH.contains(hours)) return ExpeditionResult.invalid;
  if (s.inCircle(uid) || s.busy(uid)) return ExpeditionResult.busy;
  if (s.field.expeditions.length >= f.expeditionMax) return ExpeditionResult.full;
  if (!places.contains(biome)) return ExpeditionResult.unknownPlace;
  s.field.expeditions.add(Expedition(uid: uid, biome: biome, fromUtc: now, untilUtc: now + hours * 3600));
  s.recordEvent('expedition', biome, 1);
  s.changed();
  return ExpeditionResult.ok;
}

/// O que a expedição [e] traz: um material por hora, e um a mais a cada 40 de Poder de quem foi.
Map<String, int> expeditionLoot(GameState s, GameData data, Expedition e, int power) {
  final table = data.field.expeditionTables[e.biome] ?? data.field.expeditionTables['default'] ?? const [];
  final n = (e.untilUtc - e.fromUtc) ~/ 3600 + power ~/ 40;
  final out = <String, int>{};
  for (var i = 0; i < n; i++) {
    final id = pickWeighted(table, (m) => hashMod(fnv1a64([s.seed, ...e.uid.codeUnits, e.fromUtc, i, salt('expd')]), m));
    if (id != null) out[id] = (out[id] ?? 0) + 1;
  }
  return out;
}

/// Recebe a expedição de [uid] se já voltou: os materiais entram (o que a Bolsa não comporta vai para o Armazém) e ela
/// ganha experiência. `null` se ainda está fora.
Map<String, int>? receiveExpedition(GameState s, GameData data, String uid, int now, {required int power}) {
  final e = s.field.expeditions.where((e) => e.uid == uid).firstOrNull;
  if (e == null || now < e.untilUtc) return null;
  final loot = expeditionLoot(s, data, e, power);
  s.field.expeditions.remove(e);
  for (final x in loot.entries) {
    final rest = x.value - s.add(x.key, x.value);
    if (rest > 0) s.home.storage[stackKey(x.key, Quality.common)] = (s.home.storage[stackKey(x.key, Quality.common)] ?? 0) + rest;
  }
  if (s.creature(uid) case final c?) s.replaceCreature(withCreatureXp(c, s.balance));
  s.changed();
  return loot;
}
