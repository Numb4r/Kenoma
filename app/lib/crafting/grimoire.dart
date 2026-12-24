/// O grimório e a Bancada da fase 1 (docs/GDD.md, "Regras da fase 1" e "Qualidade e descoberta"): quais receitas o
/// jogador conhece, o que cada uma gasta de verdade (pilha por qualidade e recipientes cheios), a qualidade que sai (a do
/// pior ingrediente), fabricar, experimentar sem gastar e as silhuetas com pista das desconhecidas. Dart puro.
library;

import 'dart:math' as math;

import '../data/game_data.dart';
import '../player/game_state.dart';
import '../player/progression.dart' show localDay;
import '../veil/build.dart' show lucky;
import 'bag.dart';
import 'collectors.dart';
import 'conditions.dart';
import 'crafting.dart' show essenceIds;
import 'crafting_data.dart';
import 'crafting_state.dart';
import 'loadout.dart' show loadoutEffects;
import 'quality.dart';

bool isKnown(GameState s, Recipe r) =>
    r.discovery == Discovery.start || s.crafting.known.contains(r.id) || (r.page != null && s.crafting.pages.contains(r.page));

/// Por que o nível ainda não deixa a receita, ou `null`.
String? levelBlocker(GameState s, Recipe r, CraftingBalance b) {
  final need = b.unlockLevels[r.id] ?? (r.bench ? b.benchLevel : 1);
  return s.playerLevel < need ? 'Nível $need' : null;
}

const kEctoplasm = 'item.ectoplasm';

/// Quantos Ectoplasmas a bateria do loadout ainda dá aos selos no dia de [utc].
int ectoLeft(GameState s, CraftingBook book, int utc) => math.max(0, loadoutEffects(s, book, utc)['ecto_day']!.round() - s.field.ectoUsedOn(localDay(utc)));

/// Dá para fazer [r] com as estações de [h]: as de casa e do improviso, em qualquer lugar; as do mundo, nelas.
bool usableHere(Recipe r, Here h) => r.worldStation == null || h.stations.contains(r.worldStation);

/// A qualidade que sai: a do pior ingrediente, um nível acima numa estação do mundo do tipo da receita.
Quality outQuality(CraftPlan p, Recipe r, Here h) => h.atStation != null && h.atStation == (r.bench ? 'bench' : r.worldStation) ? p.quality.up() : p.quality;

bool isCondition(CraftingBook book, String id) => book.items[id]?.kind == 'condition';

/// Os ids de um grupo `any:` das receitas: Essências de tipo (`essence`), Pós (`dust`) e Essências de traço (`trait`).
List<String> anyGroupIds(String group, CraftingBook book) => switch (group) {
      'essence' => essenceIds,
      'dust' => [for (final i in book.items.values) if (i.kind == 'essence_dust') i.id],
      'trait' => [for (final i in book.items.values) if (i.kind == 'essence_trait') i.id],
      _ => const [],
    };

/// O grupo `any:` de [id], ou `null`.
String? anyGroupOf(String id, CraftingBook book) => essenceIds.contains(id)
    ? 'essence'
    : switch (book.items[id]?.kind) {
        'essence_dust' => 'dust',
        'essence_trait' => 'trait',
        _ => null,
      };

/// O que uma receita gasta e o que sai.
class CraftPlan {
  const CraftPlan({required this.stacks, required this.vessels, required this.quality, required this.limiting});

  /// Pilhas exatas (`item.chalk@good`) e quantidades.
  final Map<String, int> stacks;

  /// Os recipientes cheios que a receita esvazia.
  final List<Vessel> vessels;

  /// A qualidade do resultado: a do pior ingrediente.
  final Quality quality;

  /// Os ingredientes que seguram a qualidade (os da pior), para a caixa "Vai sair" dizer o que faltaria para subir.
  final List<String> limiting;
}

/// Paga um custo que não é receita (rituais de mundo, etapas de grandes obras), com `any:essence` e conteúdo engarrafado.
/// `null` se falta algo; `pay` gasta tudo de uma vez.
({bool Function(GameState s) pay})? carriedPlan(GameState s, Map<String, int> cost, CraftingBook book) {
  final plan = planCraft(
      s,
      Recipe(
        id: '', outId: '', outQty: 0,
        inputs: {for (final e in cost.entries) if (!e.key.startsWith('any:')) e.key: e.value},
        anyOf: {for (final e in cost.entries) if (e.key.startsWith('any:')) e.key.substring(4): e.value},
      ),
      book);
  if (plan == null) return null;
  return (
    pay: (s) {
      if (plan.stacks.isNotEmpty && !s.spend(plan.stacks)) return false;
      for (final v in plan.vessels) {
        useContent(s, v);
      }
      return true;
    }
  );
}

/// O plano de [times] vezes [r] com a escolha de qualidade [pick] (id -> qualidade; sem escolha, a pior primeiro).
/// `null` se falta algum ingrediente.
CraftPlan? planCraft(GameState s, Recipe r, CraftingBook book, {Map<String, Quality> pick = const {}, int times = 1, int freeEcto = 0}) {
  final stacks = <String, int>{};
  final vessels = <Vessel>[];
  final used = <String, Quality>{}; // id -> pior qualidade usada
  void note(String id, Quality q) => used[id] = used[id] == null ? q : Quality.worst([used[id]!, q]);
  final free = book.items[r.outId]?.kind == 'seal' ? freeEcto : 0; // a bateria só serve aos selos
  for (final e in r.inputs.entries) {
    final need = math.max(0, e.value * times - (e.key == kEctoplasm ? free : 0));
    if (need == 0) continue;
    if (isCondition(book, e.key)) {
      final have = [for (final v in carriedWith(s, e.key)) if (pick[e.key] == null || v.quality == pick[e.key]) v];
      if (have.length < need) return null;
      for (final v in have.take(need)) {
        vessels.add(v);
        note(e.key, v.quality);
      }
      continue;
    }
    final want = pick[e.key];
    final plan = s.stacksFor({want == null ? e.key : stackKey(e.key, want): need});
    if (plan == null) return null;
    for (final p in plan.entries) {
      stacks[p.key] = (stacks[p.key] ?? 0) + p.value;
      note(e.key, parseStack(p.key).q);
    }
  }
  for (final g in r.anyOf.entries) {
    var left = g.value * times;
    // De qualquer tipo do grupo, da pilha maior primeiro (empate segue a ordem de sempre).
    final ids = [...anyGroupIds(g.key, book)]..sort((a, b) => s.count(b).compareTo(s.count(a)));
    for (final id in ids) {
      if (left == 0) break;
      final avail = s.count(id) - (stacks[id] ?? 0);
      final take = left < avail ? left : avail;
      if (take <= 0) continue;
      final plan = s.stacksFor({id: take})!;
      for (final p in plan.entries) {
        stacks[p.key] = (stacks[p.key] ?? 0) + p.value;
        note('any:${g.key}', parseStack(p.key).q);
      }
      left -= take;
    }
    if (left > 0) return null;
  }
  final q = used.isEmpty ? Quality.common : Quality.worst(used.values);
  return CraftPlan(stacks: stacks, vessels: vessels, quality: q, limiting: [for (final e in used.entries) if (e.value == q) e.key]);
}

/// O item engarrafado que [r] gasta no lugar da janela rara fechada, ou vazio (a janela está aberta, ou falta o item).
Map<String, int> bottledFor(GameState s, Recipe r, Here h, {int times = 1}) {
  final n = r.needs;
  if (n.window == null || h.open(n.window!) || n.bottled.isEmpty || n.bottled.entries.any((e) => s.count(e.key) < e.value * times)) return const {};
  return {for (final e in n.bottled.entries) e.key: e.value * times};
}

/// O que falta de [r] em [h], contando o que substitui a janela rara.
List<Unmet> missingFor(GameState s, Recipe r, Here h, CraftingBalance b, {int times = 1, String Function(String climate)? climateName}) {
  final unmet = unmetNeeds(r.needs, h, b, climateName: climateName);
  return bottledFor(s, r, h, times: times).isEmpty ? unmet : [for (final u in unmet) if (u.kind != 'window') u];
}

/// Por que não dá para fazer [r] agora em [h], ou `null`.
String? craftBlocker(GameState s, Recipe r, CraftingBook book, Here h, {Map<String, Quality> pick = const {}, int times = 1}) {
  if (!isKnown(s, r)) return 'Receita desconhecida';
  final lv = levelBlocker(s, r, book.balance);
  if (lv != null) return lv;
  final unmet = missingFor(s, r, h, book.balance, times: times);
  if (unmet.isNotEmpty) return 'Pede ${unmet.first.what} (${unmet.first.when})';
  if (!usableHere(r, h)) return 'Pede outra estação';
  final plan = planCraft(s, r, book, pick: pick, times: times, freeEcto: ectoLeft(s, book, h.utc));
  if (plan == null) return 'Falta material';
  if (!fitsAfter(s, book, h.utc, add: {stackKey(r.outId, outQuality(plan, r, h)): r.outQty * times}, remove: plan.stacks)) return 'Bolsa cheia';
  return null;
}

/// Fabrica [times] vezes [r] em [h]. Devolve a qualidade que saiu, ou `null` (nada gasto) se não pode.
Quality? craftAt(GameState s, Recipe r, CraftingBook book, Here h, {Map<String, Quality> pick = const {}, int times = 1}) {
  if (craftBlocker(s, r, book, h, pick: pick, times: times) != null) return null;
  final free = ectoLeft(s, book, h.utc);
  final plan = planCraft(s, r, book, pick: pick, times: times, freeEcto: free)!;
  var q = outQuality(plan, r, h);
  // 1.0: a mão boa (linhas, ofícios): às vezes sai um nível melhor, se couber na Bolsa.
  if (q != Quality.perfect && lucky(loadoutEffects(s, book, h.utc)['quality_pct'], [s.seed, s.story.count('craft'), ...r.id.codeUnits])) {
    if (fitsAfter(s, book, h.utc, add: {stackKey(r.outId, q.up()): r.outQty * times}, remove: plan.stacks)) q = q.up();
  }
  final ecto = book.items[r.outId]?.kind == 'seal' ? math.min(free, (r.inputs[kEctoplasm] ?? 0) * times) : 0;
  if (ecto > 0) s.field.useEcto(localDay(h.utc), ecto);
  for (final v in plan.vessels) {
    useContent(s, v);
  }
  final bottled = bottledFor(s, r, h, times: times);
  if (bottled.isNotEmpty) s.spend(bottled);
  s.craft(plan.stacks, r.outId, r.outQty * times, q: q);
  s.recordEvent('craft', r.id, times);
  if (book.items[r.outId]?.kind == 'vessel') s.recordEvent('vessel_made', r.outId, times);
  if (plan.vessels.isNotEmpty) s.recordEvent('condition_used', r.id, times);
  final tier = book.items[r.outId]?.tier;
  if (tier == Tier.refined) s.recordEvent('refine', r.id, times);
  if (tier == Tier.component) s.recordEvent('component', r.id, times);
  return q;
}

/// Os três grupos da lista de receitas conhecidas da Bancada.
typedef RecipeGroups = ({List<(Recipe, Quality)> now, List<(Recipe, List<Unmet>)> waiting, List<Recipe> missing});

/// Os três grupos com uma linha por resultado (0.24.1): os caminhos de um mesmo item (`.alt`) contam como uma receita só,
/// no melhor grupo que algum deles alcança (e, em "pode fazer agora", o que sai com a melhor qualidade).
/// [station] (1.0): só as receitas daquela estação do mundo; sem ele, as da Bancada ou do improviso.
RecipeGroups groupRecipes(GameState s, Iterable<Recipe> recipes, CraftingBook book, Here h, {required bool bench, String? station}) {
  final free = ectoLeft(s, book, h.utc);
  final best = <String, (int, Recipe, Quality?, List<Unmet>)>{}; // saída -> (grupo 0 agora, 1 esperando, 2 falta)
  for (final r in recipes) {
    if (r.worldStation != station || (station == null && r.bench != bench) || !isKnown(s, r) || levelBlocker(s, r, book.balance) != null) continue;
    final plan = planCraft(s, r, book, freeEcto: free);
    final unmet = plan == null ? const <Unmet>[] : missingFor(s, r, h, book.balance);
    final rank = plan == null ? 2 : (unmet.isEmpty ? 0 : 1);
    final old = best[r.outId];
    final better = old == null || rank < old.$1 || (rank == 0 && old.$1 == 0 && outQuality(plan!, r, h).index > old.$3!.index);
    if (better) best[r.outId] = (rank, r, plan == null ? null : outQuality(plan, r, h), unmet);
  }
  return (
    now: [for (final e in best.values) if (e.$1 == 0) (e.$2, e.$3!)],
    waiting: [for (final e in best.values) if (e.$1 == 1) (e.$2, e.$4)],
    missing: [for (final e in best.values) if (e.$1 == 2) e.$2],
  );
}

/// Os caminhos conhecidos para o mesmo resultado de [r] (ela inclusive), na ordem dos dados.
List<Recipe> alternativesOf(GameState s, Iterable<Recipe> recipes, Recipe r) => [for (final x in recipes) if (x.outId == r.outId && x.bench == r.bench && x.worldStation == r.worldStation && isKnown(s, x)) x];

/// As pistas do Experimentar quando os ingredientes estão certos e falta a condição (`docs/textos-crafting.md`).
const kTryHints = {
  'night': 'Falta algo da noite.',
  'sun': 'Falta algo do sol.',
  'rain': 'Falta algo da chuva.',
  'water': 'Falta algo de água por perto.',
  'green': 'Falta chão verde.',
  'place': 'Falta o lugar certo.',
  'moon': 'Falta algo da lua.',
  'season': 'Falta a estação certa.',
  'page': 'Falta uma página do grimório.',
};

/// O resultado de Tentar no Experimentar.
typedef TryResult = ({Recipe? learned, String text});

/// Junta os materiais [ids] (até três) em [h]. Nunca gasta nada: acerta a receita (que entra no grimório), ou dá uma pista
/// se a combinação é parte de uma receita que pede algo mais, ou nada acontece.
TryResult experiment(GameState s, List<String> ids, Iterable<Recipe> recipes, CraftingBook book, Here h) {
  // Um Pó ou uma Essência vale pelo grupo quando a receita pede "qualquer"; senão, pelo próprio id.
  String key(String id) => anyGroupOf(id, book) == null ? id : 'any:${anyGroupOf(id, book)}';
  final combo = {for (final id in ids) id};
  if (combo.isEmpty) return (learned: null, text: 'Junte um material ou mais');
  Set<String> inputsOf(Recipe r) => {...r.inputs.keys, for (final g in r.anyOf.keys) 'any:$g'};
  String? partial;
  Recipe? known; // uma já conhecida não esconde outra com os mesmos ingredientes (o Tônico de foco e a Massa de pesca)
  for (final r in recipes) {
    if (r.worldStation != null) continue; // as das estações do mundo se fazem nelas
    if (isKnown(s, r) && r.discovery != Discovery.experiment) continue;
    final need = inputsOf(r);
    final mapped = {for (final id in combo) need.contains(id) ? id : key(id)};
    if (!need.containsAll(mapped)) continue;
    if (r.discovery == Discovery.page) {
      partial ??= kTryHints['page']!;
      continue;
    }
    if (need.length > mapped.length) {
      partial ??= r.hint.isEmpty ? 'Quase. Falta mais um material. Nada foi gasto.' : 'Quase: ${r.hint}. Nada foi gasto.';
      continue;
    }
    final unmet = unmetNeeds(r.needs, h, book.balance);
    if (unmet.isNotEmpty) {
      partial ??= kTryHints[unmet.first.kind] ?? 'Falta algo: ${unmet.first.what}.';
      continue;
    }
    if (isKnown(s, r)) {
      known ??= r;
      continue;
    }
    s.crafting.known.add(r.id);
    s.recordEvent('discover', r.id, 1);
    return (learned: r, text: 'Receita nova no grimório');
  }
  if (known != null) return (learned: known, text: 'Você já conhece esta receita');
  return (learned: null, text: partial ?? 'Isso não dá em nada. Nada foi gasto.');
}

/// As receitas desconhecidas que usam algo que o jogador tem (ou só [itemId]): a silhueta do grimório, com o degrau do
/// resultado e a pista. As de página só aparecem depois que a página chega.
List<Recipe> silhouettes(GameState s, Iterable<Recipe> recipes, {String? itemId}) => [
      for (final r in recipes)
        if (!isKnown(s, r) && r.discovery == Discovery.experiment && r.inputs.keys.any((id) => itemId == null ? s.count(id) > 0 || carriedWith(s, id).isNotEmpty : id == itemId)) r,
    ];

/// As receitas conhecidas que usam [itemId].
List<Recipe> knownUsing(GameState s, Iterable<Recipe> recipes, CraftingBook book, String itemId) => [
      for (final r in recipes)
        if (isKnown(s, r) && (r.inputs.containsKey(itemId) || r.anyOf.containsKey(anyGroupOf(itemId, book)))) r,
    ];
