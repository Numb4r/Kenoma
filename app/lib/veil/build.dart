/// 1.0 (M6): a build do Conjurador (GDD, "Build", "Árvores das escolas", "Magias"): linhas de especialização com traços,
/// magias, gemas, relíquias, ofícios e o que cada escola instala. [veilEffects] soma tudo em chaves de efeito
/// (docs/fase3-spec.md) e entra na conta do loadout, então cada regra do jogo lê um lugar só. Dart puro.
library;

import 'dart:math' as math;

import '../capture/eco_type.dart';
import '../core/fnv.dart';
import '../crafting/crafting_state.dart' show LoadoutSlot;
import '../player/conjurer_balance.dart' show School;
import '../player/game_state.dart';
import '../player/progression.dart' show localDay;
import 'veil_data.dart';

/// A ordem em que os pontos de talento abrem uma linha: menor, maior, menor, maior, menor, maior.
const int kLineRanks = 6;

int rankCost(VeilData d, int rank) => rank.isEven ? d.integer('build', 'minor_cost', 1) : d.integer('build', 'major_cost', 3);
int lineRank(GameState s, String line) => (s.veil.ranks[line] ?? 0).clamp(0, kLineRanks);
int lineCost(VeilData d, int rank) => [for (var i = 0; i < rank; i++) rankCost(d, i)].fold(0, (a, b) => a + b);

/// A linha é da escola do jogador ou de todas. Os pontos gastos na escola antiga voltam a contar só se ele voltar a ela.
bool lineIsMine(GameState s, SpecLine l) => l.universal || l.school == s.conjurer.school?.id;
int talentSpent(GameState s, VeilData d) => d.lines.where((l) => lineIsMine(s, l)).fold(0, (n, l) => n + lineCost(d, lineRank(s, l.id)));
int talentFree(GameState s, VeilData d) => math.max(0, s.conjurer.talentEarned - talentSpent(s, d));

/// Quantos espaços de linha o nível abre (dois da escola e o último, universal).
int lineSlots(GameState s, VeilData d) => s.conjurer.school == null ? 0 : d.integers('build', 'line_levels').where((l) => s.playerLevel >= l).length;

/// Os livros completos.
bool bookDone(GameState s, LoreBook b) => b.pages.every((p) => s.veil.pages.contains(p.id));
bool _bookGives(GameState s, VeilData d, String what, String id) => d.grimoires.any((b) => b.unlocks[what] == id && bookDone(s, b));

/// Por que a linha [l] não entra no espaço [slot], ou `null`.
String? lineBlocker(GameState s, VeilData d, SpecLine l, int slot) {
  final levels = d.integers('build', 'line_levels');
  if (s.conjurer.school == null) return 'Escolha uma escola antes';
  if (slot >= levels.length) return 'Espaço desconhecido';
  if (s.playerLevel < levels[slot]) return 'Nível ${levels[slot]}';
  if (l.universal != (slot == levels.length - 1)) return l.universal ? 'Esta linha vai no terceiro espaço' : 'O terceiro espaço é das linhas de todos';
  if (!lineIsMine(s, l)) return 'De outra escola';
  if (l.advanced && s.playerLevel < d.integer('build', 'advanced_level', 30)) return 'Nível ${d.integer('build', 'advanced_level', 30)}';
  if (l.advanced && !_bookGives(s, d, 'line', l.id)) return 'Complete o grimório dela';
  for (final (i, id) in s.veil.lines.indexed) {
    if (i == slot || id.isEmpty) continue;
    if (id == l.id) return 'Já está na build';
    if (d.line(id)?.replaces == l.id || l.replaces == id) return 'Uma toma o lugar da outra';
  }
  return null;
}

bool setLine(GameState s, VeilData d, int slot, String? id) {
  final l = d.line(id);
  if (id != null && (l == null || lineBlocker(s, d, l, slot) != null)) return false;
  while (s.veil.lines.length <= slot) {
    s.veil.lines.add('');
  }
  s.veil.lines[slot] = id ?? '';
  s.changed();
  return true;
}

/// Abre o próximo degrau da linha [id]. `false` sem pontos ou com a linha toda aberta.
bool raiseLine(GameState s, VeilData d, String id) {
  final l = d.line(id), r = lineRank(s, id);
  if (l == null || !lineIsMine(s, l) || r >= kLineRanks || talentFree(s, d) < rankCost(d, r)) return false;
  s.veil.ranks[id] = r + 1;
  if (r.isOdd) (s.veil.picks[id] ??= [-1, -1, -1])[r ~/ 2] = 0; // o degrau maior já abre com uma escolha
  s.recordEvent('talent_spent', id, 1);
  return true;
}

bool pickTrait(GameState s, VeilData d, String id, int tier, int option) {
  if (lineRank(s, id) < tier * 2 + 2 || option < 0 || option > 2) return false;
  (s.veil.picks[id] ??= [-1, -1, -1])[tier] = option;
  s.changed();
  return true;
}

/// Os traços que valem agora: os das linhas da build, até o degrau aberto.
Iterable<Trait> activeTraits(GameState s, VeilData d) sync* {
  for (final (slot, id) in s.veil.lines.indexed) {
    final l = d.line(id);
    if (l == null || lineBlocker(s, d, l, slot) != null) continue;
    final r = lineRank(s, id), picks = s.veil.picks[id] ?? const [-1, -1, -1];
    for (var i = 0; i < 3; i++) {
      if (r > i * 2) yield l.minors[i];
      if (r > i * 2 + 1 && picks[i] >= 0) yield l.majors[i][picks[i]];
    }
  }
}

/// A linha [id] está na build e vale (as avançadas mudam uma mecânica).
bool hasLine(GameState s, VeilData d, String id) {
  final slot = s.veil.lines.indexOf(id), l = d.line(id);
  return slot >= 0 && l != null && lineBlocker(s, d, l, slot) == null;
}

/// Tudo que a build, as gemas, as relíquias, os ofícios e a escola somam, em chaves de efeito.
Map<String, double> veilEffects(GameState s, VeilData d, {required Map<String, double> Function(String item) itemEffects, required Iterable<String> relics}) {
  final out = <String, double>{};
  void add(String k, double v) => out[k] = (out[k] ?? 0) + v;
  void all(Map<String, double> m) => m.forEach(add);
  if (d.isEmpty) return out;
  for (final t in activeTraits(s, d)) {
    add(t.effect, t.value);
  }
  for (final e in s.veil.gems.entries) {
    if (s.crafting.equipped.keys.any((k) => k.name == e.key)) all(d.gem(e.value)?.effects ?? const {});
  }
  for (final r in relics) {
    if (s.count(r) > 0) all(itemEffects(r));
  }
  for (final e in s.veil.professions.entries) {
    final [trade, level] = e.key.split('.');
    all(d.trade(trade)?.choices[int.parse(level)]?.where((p) => p.id == e.value).firstOrNull?.effects ?? const {});
  }
  switch (s.conjurer.school) {
    case School.technomancer:
      for (final m in s.veil.modules[s.veil.artificial] ?? const <String>[]) {
        if (d.module(m) case final m?) add(m.effect, m.value);
      }
      for (final uid in s.circle) {
        if (d.module(s.veil.implants[uid]) case final m?) add(m.effect, m.value);
      }
    case School.sealer:
      if (s.veil.relic != null) add('tolerance', d.number('school', 'reliquary_tolerance'));
    case School.shaman || null:
      break;
  }
  return out;
}

// ── Magias ─────────────────────────────────────────────────────────

/// O espaço [i] da build: estabilização, duas utilitárias e a elite.
const kSpellSlots = ['stabilize', 'utility', 'utility', 'elite'];
int spellSlotLevel(VeilData d, int i) => switch (i) {
      0 => 1,
      3 => d.integer('build', 'elite_level', 25),
      _ => d.integers('build', 'utility_levels')[i - 1],
    };

/// O que o nível e os livros já ensinam. Devolve as magias novas.
List<Spell> learnSpells(GameState s, VeilData d) {
  final out = [
    for (final sp in d.spells)
      if (!s.veil.spells.contains(sp.id) && s.playerLevel >= sp.level && (sp.source == null || _bookGives(s, d, 'spell', sp.id))) sp,
  ];
  for (final sp in out) {
    teachSpell(s, d, sp);
  }
  return out;
}

/// A magia entra no repertório, e no primeiro espaço livre dela.
void teachSpell(GameState s, VeilData d, Spell sp) {
  s.veil.spells.add(sp.id);
  final slots = _slots(s);
  for (var i = 0; i < kSpellSlots.length; i++) {
    if (kSpellSlots[i] == sp.slot && slots[i].isEmpty && s.playerLevel >= spellSlotLevel(d, i)) {
      slots[i] = sp.id;
      break;
    }
  }
  s.recordEvent('spell_learned', sp.id, 1);
}

List<String> _slots(GameState s) {
  while (s.veil.spellSlots.length < kSpellSlots.length) {
    s.veil.spellSlots.add('');
  }
  return s.veil.spellSlots;
}

bool setSpell(GameState s, VeilData d, int slot, String? id) {
  final sp = d.spell(id), slots = _slots(s);
  if (s.playerLevel < spellSlotLevel(d, slot)) return false;
  if (id != null && (sp == null || sp.slot != kSpellSlots[slot] || !s.veil.spells.contains(id))) return false;
  if (id != null && slots.contains(id)) slots[slots.indexOf(id)] = slots[slot]; // as duas utilitárias trocam de lugar
  slots[slot] = id ?? '';
  s.changed();
  return true;
}

/// As magias da build que se usam em [use].
List<Spell> readySpells(GameState s, VeilData d, String use) => [
      for (final (i, id) in s.veil.spellSlots.indexed)
        if (d.spell(id) case final sp? when sp.use == use && s.playerLevel >= spellSlotLevel(d, i)) sp,
    ];

/// Quantas ações a elite [sp] pede com os traços de agora.
int eliteNeeds(Spell sp, Map<String, double> fx) => math.max(2, sp.usesPer - (fx['elite_charge'] ?? 0).round());
bool spellReady(GameState s, Spell sp, Map<String, double> fx) => !sp.elite || s.veil.eliteCharge >= eliteNeeds(sp, fx);

/// Uma ação que carrega a elite (uma sintonia ou um ritual bem-sucedido).
void chargeElite(GameState s, VeilData d) {
  final sp = s.veil.spellSlots.length < 4 ? null : d.spell(s.veil.spellSlots[3]);
  if (sp != null && s.veil.eliteCharge < sp.usesPer) s.veil.eliteCharge++;
}

/// Usa [sp] em [now]: gasta a carga da elite e sobe a Exposição. `false` se a elite não está carregada.
bool castSpell(GameState s, VeilData d, Spell sp, Map<String, double> fx, int now) {
  if (!spellReady(s, sp, fx)) return false;
  if (sp.elite) s.veil.eliteCharge = 0;
  s.veil.exposure.add(sp.exposure * (1 - (fx['spell_cost_pct'] ?? 0).clamp(0, 60) / 100), now, d.exposure, lessPct: fx['expo_less_pct'] ?? 0);
  s.recordEvent('spell_cast', sp.id, 1);
  return true;
}

// ── Transcrição ───────────────────────────────────────────────────────

const String kTranscriptionSeal = 'item.seal.transcription';

/// A técnica que o Eco [uid] carrega (marcada no scanner), ou `null`. A elite só vem de Espírito ou Entidade ([high]).
Spell? techniqueOf(GameState s, VeilData d, int uid, {required bool high}) {
  if (s.playerLevel < d.integers('build', 'utility_levels').firstOrNull.orZero) return null;
  final h = (uid >>> 7) & 0x7fffffff;
  if (h % 100 >= d.integer('build', 'technique_pct', 12)) return null;
  final can = [
    for (final sp in d.spells)
      if (sp.source == null && sp.slot != 'stabilize' && (!sp.elite || high) && !s.veil.spells.contains(sp.id) && sp.level <= s.playerLevel + d.integer('build', 'technique_ahead', 5)) sp,
  ];
  return can.isEmpty ? null : can[(h ~/ 100) % can.length];
}

/// Copia a técnica [sp] com um Selo de Transcrição, no lugar de levar a criatura.
bool transcribe(GameState s, VeilData d, Spell sp) {
  if (s.veil.spells.contains(sp.id) || !s.spend({kTranscriptionSeal: 1})) return false;
  teachSpell(s, d, sp);
  s.recordEvent('transcribed', sp.id, 1);
  return true;
}

// ── Reconsagração ──────────────────────────────────────────────────────

String? reconsecrateBlocker(GameState s, VeilData d, School to, int now) {
  final level = d.integer('reconsecration', 'level', 30), wait = s.veil.reconsecratedUtc + d.integer('reconsecration', 'cooldown_days', 14) * 86400 - now;
  if (s.conjurer.school == null || s.conjurer.school == to) return 'Já é a sua escola';
  if (s.playerLevel < level) return 'Nível $level';
  if (s.veil.reconsecratedUtc > 0 && wait > 0) return d.text('reconsecration/texts', 'wait').replaceAll('{tempo}', wait > 86400 ? '${(wait / 86400).ceil()} dias' : '${(wait / 3600).ceil()} h');
  if (d.cost('reconsecration', 'cost').entries.any((e) => s.count(e.key) < e.value)) return 'Faltam materiais';
  return null;
}

/// Troca a escola. As linhas da antiga saem da build (os degraus ficam guardados), e o que é só dela adormece: as regras de
/// cada mecânica conferem a escola de agora.
bool reconsecrate(GameState s, VeilData d, School to, int now) {
  if (reconsecrateBlocker(s, d, to, now) != null || !s.spend(d.cost('reconsecration', 'cost'))) return false;
  s.conjurer.school = to;
  s.veil.reconsecratedUtc = now;
  for (var i = 0; i < s.veil.lines.length; i++) {
    final l = d.line(s.veil.lines[i]);
    if (l != null && !lineIsMine(s, l)) s.veil.lines[i] = '';
  }
  s.recordEvent('reconsecrated', to.id, 1);
  return true;
}

// ── Gemas e ofícios ──────────────────────────────────────────────────────

/// Os espaços do loadout com engaste.
const kGemSlots = [LoadoutSlot.amulet, LoadoutSlot.gadget1, LoadoutSlot.gadget2];

/// Engasta [gem] no espaço [slot]; a gema que estava lá volta para a Bolsa. `null` só tira.
bool setGem(GameState s, VeilData d, LoadoutSlot slot, String? gem) {
  if (gem != null && (d.gem(gem) == null || !s.spend({gem: 1}))) return false;
  final old = gem == null ? s.veil.gems.remove(slot.name) : s.veil.gems[slot.name];
  if (gem != null) s.veil.gems[slot.name] = gem;
  if (old != null) s.add(old, 1);
  s.changed();
  return true;
}

/// O nível (1 a 10) do ofício [id]: do n ao n+1 custa `curva × n`.
int tradeLevel(GameState s, VeilData d, String id) {
  final curve = d.integer('', 'trade_curve', 60);
  var xp = s.veil.trades[id] ?? 0, level = 1;
  while (level < 10 && xp >= curve * level) {
    xp -= curve * level;
    level++;
  }
  return level;
}

/// Pratica o ofício. Devolve o nível novo, ou `null` se não subiu.
int? practice(GameState s, VeilData d, String id, int xp) {
  final before = tradeLevel(s, d, id);
  s.veil.trades[id] = (s.veil.trades[id] ?? 0) + xp;
  final after = tradeLevel(s, d, id);
  return after > before ? after : null;
}

/// A escolha de profissão que está esperando em [id] (5 ou 10), ou `null`.
int? pendingProfession(GameState s, VeilData d, String id) => [for (final l in const [5, 10]) if (tradeLevel(s, d, id) >= l && !s.veil.professions.containsKey('$id.$l')) l].firstOrNull;
bool chooseProfession(GameState s, VeilData d, String id, int level, String profession) {
  if (tradeLevel(s, d, id) < level || d.trade(id)!.choices[level]!.every((p) => p.id != profession)) return false;
  s.veil.professions['$id.$level'] = profession;
  s.changed();
  return true;
}

/// Um efeito em porcentagem ([pct], 0 a 100) aconteceu desta vez? O sorteio sai de [parts]: o mesmo ato dá sempre o mesmo.
bool lucky(double? pct, List<int> parts) => (pct ?? 0) > 0 && hashMod(fnv1a64([...parts, 0x4c55434b]), 100) < pct!;

/// O dia local, para o que acontece uma vez por dia.
int veilDay(int now) => localDay(now);

/// O efeito em palavras, para as telas da build ("+4% de tolerância no dial").
String effectText(String k, double v) {
  final pct = '${v < 0 ? '' : '+'}${(v * 100).round()}%', whole = '${v < 0 ? '' : '+'}${v.round()}';
  if (k.startsWith('tune_')) return '$pct de tolerância contra ${EcoType.values.byName(k.substring(5)).label}';
  return switch (k) {
    'tolerance' => '$pct de tolerância no dial',
    'progress' => 'O Véu cede ${(v * 100).round()}% mais rápido',
    'time_s' => '$whole s em cada sintonia',
    'wander' => 'Sinal ${(-v * 100).round()}% mais calmo',
    'calm_start_s' => 'Sinal preso nos primeiros ${v.round()} s',
    'seal_save_pct' => '${v.round()}% de chance de o selo não se gastar na falha',
    'xp_pct' => '$whole% de experiência',
    'aura_m' => '$whole m de Aura',
    'pickup_m' => '$whole m de coleta',
    'radar_m' => '$whole m no Radar',
    'whisper_m' => 'Ouve Ocultos $whole m mais longe',
    'spark_pct' => '${v.round()}% de chance de Fagulha em dobro',
    'sigil_time' => '$pct de tempo em cada sigilo',
    'sigil_forgive' => '$whole sigilo errado perdoado',
    'sigil_reveal' => '$whole sigilo falso marcado por rodada',
    'bond_pct' => '${v.round()}% de chance de a oferenda valer dois',
    'expo_less_pct' => '${v.round()}% da Exposição não entra',
    'expo_rest_pct' => 'Exposição desce ${v.round()}% mais rápido',
    'spell_cost_pct' => 'Magias custam ${v.round()}% menos Exposição',
    'elite_charge' => 'A elite carrega com ${v.round()} a menos',
    'quality_pct' => '${v.round()}% de chance de sair um nível melhor',
    'distill_pct' => '${v.round()}% de chance de Essência a mais na destilação',
    'sentinel_max' => '$whole Sentinela de pé',
    'guardian_max' => '$whole Guardião de Lugar',
    'trap_max' => '$whole armadilha armada',
    'trap_spirit' => 'Armadilhas também prendem Espíritos',
    'module_max' => '$whole encaixe na Artificial',
    'constellation_max' => '$whole Constelação ativa',
    'fish_pull' => 'A linha aguenta ${(v * 100).round()}% mais',
    'dig_firmness' => 'A parede aguenta ${(v * 100).round()}% mais golpes',
    'detector_m' => 'O detector sente $whole m mais longe',
    'bait_save_pct' => '${v.round()}% de chance de não gastar a isca',
    'fossil_pct' => '${v.round()}% de chance de lasca de fóssil em dobro',
    _ => k,
  };
}

extension on int? {
  int get orZero => this ?? 0;
}
