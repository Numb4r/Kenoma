/// 1.0 (M6): corrupção e purificação, rituais de mundo, altares efêmeros e as grandes obras (GDD, "Corrompidas", "Rituais de
/// mundo", "Altares", "Grandes obras"). Dart puro.
library;

import 'dart:math' as math;

import '../core/fnv.dart';
import '../crafting/conditions.dart';
import '../crafting/crafting_data.dart';
import '../crafting/grimoire.dart' show anyGroupIds, carriedPlan;
import '../player/game_state.dart';
import '../player/progression.dart' show localDay;
import 'build.dart' show bookDone;
import 'grimoires.dart';
import 'veil_data.dart';
import 'veil_state.dart';

// ── Corrupção ──────────────────────────────────────────────────────────

bool isCorrupted(GameState s, String uid) => s.veil.corrupted.contains(uid);

/// Uma sintonia terminou com a Exposição no alto: às vezes a primeira do Círculo volta com a costura torta. Uma vez por dia no
/// máximo. Devolve o uid dela.
String? maybeCorrupt(GameState s, VeilData d, double exposure, int now) {
  if (exposure < d.number('corruption', 'exposure_min', 90) || s.circle.isEmpty || (s.veil.days['corrupt'] ?? -1) >= localDay(now)) return null;
  final uid = s.circle.first;
  if (isCorrupted(s, uid) || hashMod(fnv1a64([now, ...uid.codeUnits]), 100) >= d.integer('corruption', 'chance_pct', 20)) return null;
  s.veil.once('corrupt', localDay(now));
  s.veil.corrupted.add(uid);
  s.recordEvent('corrupted', '', 1);
  return uid;
}

/// Uma Corrompida no Círculo puxa o dial nesta sintonia ([uid] do Eco e o instante decidem). Devolve quem foi.
String? saboteur(GameState s, VeilData d, int uid, int now) {
  for (final c in s.circle) {
    if (isCorrupted(s, c) && hashMod(fnv1a64([uid, now, ...c.codeUnits]), 100) < d.integer('corruption', 'sabotage_pct', 10)) return c;
  }
  return null;
}

/// O Poder de uma Corrompida vezes isto.
double corruptPower(GameState s, VeilData d, String uid) => isCorrupted(s, uid) ? 1 + d.number('corruption', 'power_pct', 25) / 100 : 1;

Map<String, int> purifyCost(VeilData d) => d.cost('corruption/ritual', 'materials');

/// O rito assenta a costura dela. O que saiu vira Conhecimento: uma página de grimório.
({bool ok, BookPage? page}) purify(GameState s, VeilData d, String uid, int now) {
  if (!isCorrupted(s, uid) || !s.spend(purifyCost(d))) return (ok: false, page: null);
  s.veil.corrupted.remove(uid);
  final page = givePage(s, d, hash: fnv1a64([now, ...uid.codeUnits]));
  s.recordEvent('purified', '', 1);
  return (ok: true, page: page);
}

// ── Rituais de mundo ─────────────────────────────────────────────────

/// O Acalanto de Fenda se aprende no livro dele; os outros três são de todo Conjurador que já selou uma Fenda ou chegou ao 20.
String? worldRitualBlocker(GameState s, VeilData d, WorldRitual r, CraftingBook book, int now) {
  final level = d.integer('build', 'world_ritual_level', 16);
  if (s.playerLevel < level) return 'Nível $level';
  final gate = d.grimoires.where((b) => b.unlocks['world_rite'] == 'world_rite.calm_rift').firstOrNull;
  if (r.id == 'ritual.world.calm' && gate != null && !bookDone(s, gate)) return 'Complete o ${gate.name}';
  if (s.veil.live('ritual', now).any((p) => p.id.split(':').first == r.id)) return 'Já há um destes de pé';
  return carriedPlan(s, r.cost, book) == null ? 'Faltam materiais' : null;
}

/// Faz o ritual [r] onde o jogador está. O círculo dura os minutos dele. No Chamado, [type] é o tipo da Essência gasta.
Placed? castWorldRitual(GameState s, VeilData d, WorldRitual r, CraftingBook book, double x, double y, int now, {String? type}) {
  if (worldRitualBlocker(s, d, r, book, now) != null) return null;
  final cost = type == null ? r.cost : {for (final e in r.cost.entries) e.key == 'any:essence' ? 'item.essence.$type' : e.key: e.value};
  final plan = carriedPlan(s, cost, book);
  if (plan == null || !plan.pay(s)) return null;
  final p = Placed(kind: 'ritual', id: type == null ? r.id : '${r.id}:$type', x: x, y: y, fromUtc: now, untilUtc: now + r.minutes * 60);
  s.veil.placed.add(p);
  s.recordEvent('world_ritual', r.id, 1);
  return p;
}

// ── Altares efêmeros ──────────────────────────────────────────────────

const int kAltarS = 30 * 60;
const double kAltarM = 40;

/// Arma o altar [item] onde o jogador está: por meia hora, o lugar vale como o bioma que ele imita.
bool placeAltar(GameState s, CraftingBook book, String item, double x, double y, int now) {
  if (book.items[item]?.kind != 'altar' || !s.spend({item: 1})) return false;
  s.veil.placed
    ..removeWhere((p) => p.kind == 'altar')
    ..add(Placed(kind: 'altar', id: item, x: x, y: y, fromUtc: now, untilUtc: now + kAltarS));
  s.recordEvent('altar_placed', item, 1);
  return true;
}

// ── Grandes obras ──────────────────────────────────────────────────────

List<String> doneSteps(GameState s, GreatWork w) => s.veil.works[w.id] ?? const [];
bool workDone(GameState s, GreatWork w) => doneSteps(s, w).length >= w.steps.length;

/// O que falta para a etapa [st], ou `null`: as anteriores, a estação, a condição e os itens.
String? stepBlocker(GameState s, GreatWork w, WorkStep st, CraftingBook book, Here h, {required bool nearScar}) {
  final done = doneSteps(s, w);
  if (done.contains(st.id)) return 'Feita';
  if (st.needs.any((n) => !done.contains(n))) return 'Depois de ${w.steps.where((x) => st.needs.contains(x.id) && !done.contains(x.id)).map((x) => x.name).join(' e ')}';
  if (st.station != null && !h.stations.contains(st.station)) return 'Pede outra estação';
  final ok = switch (st.condition) { 'night' => h.night(book.balance), 'constellation' => h.open('constellation'), 'rift_scar' => nearScar, _ => true };
  if (!ok) return switch (st.condition) { 'night' => 'Só à noite', 'constellation' => 'Com uma Constelação ativa', _ => 'Na cicatriz de uma Fenda' };
  return carriedPlan(s, st.items, book) == null ? 'Faltam itens' : null;
}

/// Faz a etapa. A última entrega a relíquia. Devolve o id dela, ou vazio; `null` se não deu.
String? doStep(GameState s, GreatWork w, WorkStep st, CraftingBook book, Here h, {required bool nearScar}) {
  if (stepBlocker(s, w, st, book, h, nearScar: nearScar) != null || !carriedPlan(s, st.items, book)!.pay(s)) return null;
  (s.veil.works[w.id] ??= []).add(st.id);
  s.recordEvent('work_step', w.id, 1);
  if (!workDone(s, w)) return '';
  s.add(w.item, 1);
  s.recordEvent('great_work', w.id, 1);
  return w.item;
}

/// Quantas vezes um altar, um ritual ou uma etapa cabe no que o jogador tem: usado pela tela para mostrar o que falta.
int haveOf(GameState s, CraftingBook book, String id) =>
    id.startsWith('any:') ? anyGroupIds(id.substring(4), book).fold(0, (n, i) => n + s.count(i)) : math.max(s.count(id), s.crafting.vessels.where((v) => v.content == id).length);
