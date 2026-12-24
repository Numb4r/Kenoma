/// A Bancada (docs/fase0-spec.md, seção 7): receitas improvisadas e a destilação de Ecos em Essência. Dart puro.
library;

import '../world/personal_layer.dart' show kHiddenChance;
import '../capture/eco_type.dart';
import '../core/species_ids.dart';
import '../data/game_data.dart';
import '../player/circle.dart';
import '../player/game_state.dart';
import '../player/progress_balance.dart';
import '../veil/build.dart' show lucky;
import 'loadout.dart';
import 'quality.dart';

/// As Essências de tipo, na ordem usada para desempatar: as três do MVP na ordem de sempre e depois as nove da fase 1.
final List<String> essenceIds = [
  'item.essence.fire',
  'item.essence.plant',
  'item.essence.water',
  for (final t in EcoType.values)
    if (!EcoType.mvp.contains(t)) 'item.essence.${t.name}',
];

int essenceTotal(GameState s) => essenceIds.fold(0, (sum, id) => sum + s.count(id));

/// O que a receita gasta de verdade: os ingredientes fixos mais [Recipe.anyEssence] Essências tiradas primeiro
/// da pilha maior. `null` se falta algo.
Map<String, int>? craftPlan(GameState s, Recipe r) {
  if (r.inputs.entries.any((e) => s.count(e.key) < e.value)) return null;
  if (essenceTotal(s) < r.anyEssence) return null;
  final plan = {...r.inputs};
  var left = r.anyEssence;
  final stacks = [...essenceIds]..sort((a, b) => s.count(b).compareTo(s.count(a))); // estável: empate segue a ordem
  for (final id in stacks) {
    if (left == 0) break;
    final take = left < s.count(id) ? left : s.count(id);
    if (take > 0) plan[id] = take;
    left -= take;
  }
  return plan;
}

bool canCraft(GameState s, Recipe r) => craftPlan(s, r) != null;

/// Fabrica a receita. `false` se falta algum ingrediente (nada é gasto).
bool craftRecipe(GameState s, Recipe r) {
  final plan = craftPlan(s, r);
  final stacks = plan == null ? null : s.stacksFor(plan);
  // O resultado herda o pior ingrediente.
  final q = stacks == null || stacks.isEmpty ? Quality.common : Quality.worst(stacks.keys.map((k) => parseStack(k).q));
  if (plan == null || !s.craft(plan, r.outId, r.outQty, q: q)) return false;
  s.recordEvent('craft', r.id, 1);
  return true;
}

const String kMajorCore = 'item.core_major';

/// Essência que um Eco de nível [level] rende: 3 do 1 ao 7, 4 do 8 ao 14, 5 do 15 ao 20.
/// O que a destilação de um Eco de nível [level] rende agora: a faixa do nível mais o bônus do Círculo (o Wyrmlet) e, se
/// ele era Oculto ([hidden]) e há um Bit no Círculo, a Essência a mais do Bit.
int distillQty(GameState s, int level, GameData data, {bool hidden = false}) {
  final a = circleAbilities(circleMembers(s, data), data.tuning.abilityBands);
  return distillYield(level, s.balance) + a.of('distill_bonus').round() + (hidden && a.of(kHiddenChance) > 0 ? data.personal.hiddenEssenceBonus : 0);
}

int distillYield(int level, ProgressBalance b) {
  for (final band in b.distillYield) {
    if (level >= band.from && level <= band.to) return band.value;
  }
  return b.distillYield.last.value;
}

/// Por que um Eco não pode ser destilado, ou `null` se pode.
String? distillBlocker(GameState s, String uid) {
  if (s.creature(uid) == null) return 'Criatura não encontrada';
  if (s.inCircle(uid)) return 'Tire do Círculo antes de destilar';
  if (s.home.holds(uid)) return 'Está em casa: traga de volta antes de destilar';
  if (s.works.holds(uid)) return 'Está numa obra: tire de lá antes de destilar';
  final tier = tierOfId(s.creature(uid)!.speciesId);
  if (tier != SpeciesTier.eco && tier != SpeciesTier.major) return 'Só Ecos e Entidades Maiores se destilam: um Espírito custou 5 Ecos e Essência';
  return null;
}

/// Destila o Eco [uid]: ele sai da coleção e vira Essência do tipo dele. Devolve o item e a quantidade, ou
/// `null` se não pode (Círculo, não existe, espécie desconhecida).
({String itemId, int qty})? distill(GameState s, String uid, GameData data) {
  final c = s.creature(uid);
  final species = c == null ? null : data.species(c.speciesId);
  if (c == null || species == null || distillBlocker(s, uid) != null) return null;
  if (tierOfId(c.speciesId) == SpeciesTier.major) {
    // 1.0: a Entidade Maior rende o núcleo dela, que as grandes obras pedem.
    s.removeCreature(uid);
    s.add(kMajorCore, 1);
    s.recordEvent('distill', '', 1);
    return (itemId: kMajorCore, qty: 1);
  }
  final extra = lucky(loadoutEffects(s, data.craft, 0)['distill_pct'], [s.seed, ...uid.codeUnits]) ? 1 : 0;
  final qty = distillQty(s, c.level, data, hidden: c.hidden) + extra;
  s.removeCreature(uid);
  // A Brilhante rende Essência prismática; a variante de bioma, Essência com o traço do bioma; as outras, a do tipo.
  final id = c.shiny ? 'item.essence.prismatic' : (c.variant != null ? 'item.essence.trait.${c.variant}' : 'item.essence.${species.type.name}');
  s.add(id, qty);
  s.recordEvent('distill', '', 1);
  return (itemId: id, qty: qty);
}
