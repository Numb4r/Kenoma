/// 1.0 (M6): o que se faz numa Fenda e numa Incursão (GDD, "Fendas", "Incursões", "Soberanos", "Arquétipos"): selar, colher a
/// cicatriz, entrar, resolver cada sala, enfrentar o guardião e receber. A tela só pergunta o que fazer e devolve se a rodada
/// foi ganha. Dart puro.
library;

import 'dart:math' as math;

import '../capture/eco_type.dart';
import '../core/fnv.dart';
import '../core/species_ids.dart';
import '../data/game_data.dart';
import '../player/game_state.dart';
import '../world/field_driver.dart' show spanText;
import '../world/world_points.dart';
import 'build.dart' show chargeElite;
import 'grimoires.dart';
import 'incursion.dart';
import 'rift.dart';
import 'veil_data.dart';

const String kDivineEssence = 'item.essence.divine';
const String kMajorCore = 'item.core_major';
const int kWeekS = 7 * 86400;

// ── Fendas ──────────────────────────────────────────────────────────

/// Esta Fenda já foi selada por mim: para mim é uma cicatriz.
bool sealedByMe(GameState s, Rift r) => (s.veil.sealed[GameState.uidKey(r.point.uid)] ?? -1) >= r.bornUtc;

/// O estado dela para este jogador.
RiftStage stageFor(GameState s, Rift r) => sealedByMe(s, r) ? RiftStage.scar : r.stage;

/// O que o ritual grande pede: a lista dos dados, a Essência do Aethyr e mais duas a cada nível que ela ganhou.
Map<String, int> sealCost(VeilData d, Rift r) => {
      ...d.cost('rift', 'seal_cost'),
      'item.essence.${d.aethyrs[r.aethyr].type}': d.integer('rift', 'seal_essence', 6) + r.grown * 2,
    };

EcoType _type(String id) => EcoType.values.byName(id);

/// O Círculo tem alguém forte contra o tipo [target].
bool circleBeats(GameState s, GameData data, EcoType target) =>
    s.circle.any((u) => data.species(s.creature(u)?.speciesId ?? '')?.type.beats(target) ?? false);

String? sealBlocker(GameState s, GameData data, Rift r, double distanceM) {
  final d = data.veil, level = d.integer('rift', 'seal_level', 20);
  if (sealedByMe(s, r)) return 'Você já selou esta Fenda';
  if (!r.open) return 'O núcleo já não abre';
  if (s.playerLevel < level) return 'Nível $level';
  if (distanceM > d.rift.touchM) return 'Chegue mais perto da borda';
  if (sealCost(d, r).entries.any((e) => s.count(e.key) < e.value)) return 'Faltam materiais';
  if (!circleBeats(s, data, _type(d.aethyrs[r.aethyr].type))) return 'O Círculo precisa de alguém forte contra ${_type(d.aethyrs[r.aethyr].type).label}';
  return null;
}

/// O fim do ritual grande. Os materiais se gastam dos dois jeitos. Selada, rende o material do Aethyr, aerólito e experiência;
/// errada, a Exposição sobe. Devolve o que entrou na Bolsa (vazio na falha).
Map<String, int> sealRift(GameState s, GameData data, Rift r, int now, {required bool won, Map<String, double> fx = const {}}) {
  final d = data.veil;
  if (!s.spend(sealCost(d, r))) return const {};
  if (!won) {
    s.veil.exposure.add(d.exposure.failGain, now, d.exposure, lessPct: fx['expo_less_pct'] ?? 0);
    s.recordEvent('rift_failed', '', 1);
    return const {};
  }
  s.veil.sealed[GameState.uidKey(r.point.uid)] = now;
  s.veil.prune(now);
  final loot = {
    for (final m in d.aethyrs[r.aethyr].materials) m: d.integer('rift', 'loot_materials', 3),
    'item.ore.aerolite': d.integer('rift', 'aerolite', 2),
  };
  _give(s, loot);
  chargeElite(s, d);
  s.gainXp(d.rift.sealXp, now);
  s.recordEvent('rift_sealed', d.aethyrs[r.aethyr].id, 1);
  return loot;
}

int scarUid(Rift r) => fnv1a64([r.point.uid, 0x53434152]); // SCAR

/// O resto que uma cicatriz deixou no chão, uma vez por Fenda. Vazio: já colhido, longe ou não é cicatriz do mundo.
Map<String, int> gatherScar(GameState s, VeilData d, Rift r, int now, double distanceM) {
  final uid = scarUid(r);
  if (r.stage != RiftStage.scar || sealedByMe(s, r) || distanceM > d.rift.touchM || s.isDone(uid)) return const {};
  final loot = {for (final m in d.aethyrs[r.aethyr].materials) m: d.integer('rift', 'scar_materials', 2)};
  _give(s, loot);
  s.markDone(uid, now);
  s.recordEvent('scar_gathered', '', 1);
  return loot;
}

void _give(GameState s, Map<String, int> loot) {
  for (final e in loot.entries) {
    s.add(e.key, e.value);
  }
}

// ── Incursões ──────────────────────────────────────────────────────────

/// O nível de uma dungeon: sai do lugar, igual para todos.
int dungeonLevel(WorldPoint p) => 20 + p.roll('level', 13);
int weekOf(int now) => now ~/ kWeekS;

/// Já recebi desta dungeon nesta semana.
bool dungeonPaid(GameState s, WorldPoint p, int now) => (s.veil.dungeons[GameState.uidKey(p.uid)] ?? -1) >= weekOf(now);

String? incursionBlocker(GameState s, VeilData d, double distanceM, {Rift? rift, WorldPoint? dungeon, required int now}) {
  final level = d.integer('incursion', 'level', 20);
  if (s.veil.run != null) return 'Termine ou deixe a Incursão em curso';
  if (s.playerLevel < level) return 'Nível $level';
  if (distanceM > d.number('incursion', 'touch_m', 40)) return 'Chegue mais perto da entrada';
  if (rift != null && !rift.open) return 'O núcleo já não abre';
  if (rift != null && sealedByMe(s, rift)) return 'Esta Fenda já fechou para você';
  if (dungeon != null && dungeonPaid(s, dungeon, now)) return 'Vencida nesta semana: volta em ${spanText((weekOf(now) + 1) * kWeekS - now)}';
  return null;
}

/// Entra. Os amigos que entram pelo mesmo lugar (e, na dungeon, na mesma semana) recebem a mesma rota.
IncursionRun startIncursion(GameState s, VeilData d, int now, {Rift? rift, WorldPoint? dungeon, String? biome}) {
  final p = rift?.point ?? dungeon!;
  final run = IncursionRun(
    hash: fnv1a64([p.uid, rift == null ? weekOf(now) : 0, 0x494e4352]), // INCR
    origin: rift == null ? IncursionOrigin.dungeon : IncursionOrigin.rift,
    theme: rift == null ? d.theme(biome ?? 'urban').biome : d.aethyrs[rift.aethyr].id,
    level: rift?.level ?? dungeonLevel(p),
    startUtc: now,
    endUtc: rift?.collapseUtc,
  )..enter();
  // O pagamento da semana fica marcado na entrada: sair no meio não dá outra tentativa com o mesmo prêmio.
  if (rift == null) s.veil.dungeons[GameState.uidKey(p.uid)] = weekOf(now);
  s.veil.run = run;
  s.recordEvent('incursion_start', run.origin.name, 1);
  return run;
}

/// A família que a Incursão puxa: a do tipo do Aethyr, ou uma do bioma da dungeon.
String runFamily(IncursionRun r, GameData data) {
  final aethyr = r.origin == IncursionOrigin.rift ? data.veil.aethyr(r.theme) : null;
  if (aethyr != null) {
    final f = data.families.where((f) => f.type == aethyr.type).firstOrNull;
    if (f != null) return f.id;
  }
  final fams = data.field.dwellerFamilies[r.theme] ?? data.field.dwellerFamilies['default'] ?? const [];
  return fams.isEmpty ? 'soot' : fams[hashMod(fnv1a64([r.hash, 0x46414d]), fams.length)];
}

/// O lugar da Incursão em palavras.
String runName(IncursionRun r, VeilData d) => r.origin == IncursionOrigin.rift ? d.aethyr(r.theme)?.name ?? 'Fenda' : d.theme(r.theme).name;

/// O Soberano que guarda esta Fenda para este jogador: o do Aethyr, no nível dele e fora do descanso.
Sovereign? runSovereign(GameState s, IncursionRun r, VeilData d, int now) {
  if (r.origin != IncursionOrigin.rift) return null;
  final sv = d.sovereignOf(d.aethyr(r.theme)?.type ?? '');
  if (sv == null || s.playerLevel < sv.level) return null;
  final last = s.veil.sovereigns[sv.id];
  return last != null && now - last < d.integer('', 'sovereign_repeat_days', 7) * 86400 ? null : sv;
}

/// As fases da sala atual: uma sintonia ou uma rodada nas salas comuns; no guardião, as duas, ou as do Soberano.
List<SovereignPhase> roomPhases(GameState s, IncursionRun r, VeilData d, int now) => switch (r.room.kind) {
      RoomKind.tuning => [SovereignPhase.of(PhaseKind.tuning, 'plain')],
      RoomKind.sigils => [SovereignPhase.of(PhaseKind.sigils, 'plain')],
      RoomKind.guardian => runSovereign(s, r, d, now)?.phases ?? [SovereignPhase.of(PhaseKind.sigils, 'plain'), SovereignPhase.of(PhaseKind.tuning, 'drift')],
      _ => const [],
    };

int _roll(IncursionRun r, String what, int n) => hashMod(fnv1a64([r.hash, r.room.column, r.room.row, ...what.codeUnits]), n);

/// A fase `circle` (o pacto): tipos distintos que o Círculo tem de mostrar e se um deles precisa vencer o do Soberano.
const int kPactTypes = 3;
String? pactBlocker(GameState s, GameData data, Sovereign sv) {
  final types = {for (final u in s.circle) data.species(s.creature(u)?.speciesId ?? '')?.type}..remove(null);
  if (types.length < kPactTypes) return 'Ele pede $kPactTypes criaturas de tipos diferentes no Círculo';
  if (!circleBeats(s, data, _type(sv.type))) return 'Ele pede alguém forte contra ${_type(sv.type).label}';
  return null;
}

/// O que a sala atual rende. O tesouro tem prêmio próprio; as de luta dão Pó do tipo e Ectoplasma.
Map<String, int> roomLoot(IncursionRun r, GameData data) {
  final d = data.veil, type = data.species('${runFamily(r, data)}.eco')?.type.name ?? 'fire';
  Map<String, int> chest(String what) {
    final (id, n) = d.treasure[_roll(r, what, d.treasure.length)];
    return id == 'page:any' ? {'page:any': 1} : {id: n};
  }

  return switch (r.room.kind) {
    RoomKind.tuning || RoomKind.sigils => {'item.dust.$type': 2 + r.level ~/ 12, 'item.ectoplasm': 1},
    RoomKind.treasure => chest('chest'),
    RoomKind.guardian => {
        'item.essence.$type': 4 + r.level ~/ 8,
        ...chest('chest'),
        if (r.origin == IncursionOrigin.rift) ...{'item.ore.zax': 1, for (final m in d.aethyr(r.theme)?.materials ?? const <String>[]) m: 2},
      },
    _ => const {},
  };
}

/// Resolve a sala de luta, tesouro ou descanso. Perder conta uma falha, sobe a Exposição e a sala continua lá; na terceira
/// falha a Incursão expulsa ([IncursionRun.fails] ≥ `fails_max`) com o que já foi ganho.
Map<String, int> resolveRoom(GameState s, GameData data, int now, {required bool won, Map<String, double> fx = const {}}) {
  final r = s.veil.run!, d = data.veil, less = fx['expo_less_pct'] ?? 0;
  if (r.cleared) return const {};
  if (!won) {
    r.fails++;
    s.veil.exposure.add(d.number('incursion', 'fail_exposure', 10), now, d.exposure, lessPct: less);
    s.recordEvent('room_failed', '', 1);
    return const {};
  }
  if (r.room.kind == RoomKind.rest) s.veil.exposure.add(-d.number('incursion', 'rest_relief', 30), now, d.exposure);
  final loot = roomLoot(r, data);
  if (r.room.kind == RoomKind.guardian) {
    if (runSovereign(s, r, d, now) case final sv?) {
      if (!s.veil.sovereigns.containsKey(sv.id)) s.recordEvent('sovereign_first', sv.id, 1); // a história conta cada um uma vez
      s.veil.sovereigns[sv.id] = now;
      loot[kDivineEssence] = 1;
      s.gainXp(d.integer('', 'sovereign_xp', 1200), now);
      s.recordEvent('sovereign_contained', sv.id, 1);
    }
  }
  r.win(loot);
  s.gainXp(d.integer('incursion', 'room_xp', 40), now);
  if (r.room.kind != RoomKind.rest && r.room.kind != RoomKind.treasure) chargeElite(s, d);
  s.changed();
  return loot;
}

/// Escolhe a opção [i] da sala de escolha. O resultado sai da rota, igual para os amigos.
({bool ok, String text, Map<String, int> loot}) chooseOption(GameState s, GameData data, int now, int i, {Map<String, double> fx = const {}}) {
  final r = s.veil.run!, d = data.veil, o = d.room('choice', r.room.model).options[i];
  final ok = _roll(r, 'opt$i', 100) < d.integers('incursion', 'choice_ok_pct')[o.risk];
  final (id, n) = d.treasure[_roll(r, 'pick$i', d.treasure.length)];
  final loot = !ok ? const <String, int>{} : o.risk == 0 ? const {'item.ectoplasm': 2} : {id: id == 'page:any' ? 1 : math.max(1, o.risk == 1 ? n ~/ 2 : n)};
  if (!ok) s.veil.exposure.add(d.integers('incursion', 'choice_exposure')[o.risk].toDouble(), now, d.exposure, lessPct: fx['expo_less_pct'] ?? 0);
  r.win(loot);
  s.gainXp(d.integer('incursion', 'room_xp', 40), now);
  s.changed();
  return (ok: ok, text: ok ? o.ok : o.fail, loot: loot);
}

bool runLost(GameState s, VeilData d) => (s.veil.run?.fails ?? 0) >= d.integer('incursion', 'fails_max', 3);

/// O que saiu de uma Incursão terminada ou deixada: o que entrou na Bolsa, as páginas e o laço novo.
typedef RunEnd = ({bool finished, Map<String, int> loot, List<BookPage> pages, String? tie});

/// Fecha a Incursão em curso e entrega o que ela juntou.
RunEnd endIncursion(GameState s, GameData data, int now) {
  final r = s.veil.run!, d = data.veil, done = r.finished, loot = {...r.loot};
  final pages = [for (var i = loot.remove('page:any') ?? 0; i > 0; i--) ?givePage(s, d, hash: fnv1a64([r.hash, i]))];
  _give(s, loot);
  String? tie;
  if (done) {
    s.gainXp(d.integer('incursion', r.origin == IncursionOrigin.rift ? 'rift_xp' : 'dungeon_xp', 500), now);
    final f = runFamily(r, data), max = d.integer('incursion', 'ties', 5);
    if ((s.veil.ties[f] ?? 0) < max) {
      s.veil.ties[f] = (s.veil.ties[f] ?? 0) + 1;
      tie = f;
    }
  }
  s.veil.run = null;
  s.recordEvent(done ? 'incursion_done' : 'incursion_left', r.origin.name, 1);
  return (finished: done, loot: loot, pages: pages, tie: tie);
}

// ── Arquétipo por vínculo ────────────────────────────────────────────────

/// O que a oferenda ao Arquétipo da família pede: Essência do tipo e um Núcleo de Entidade.
Map<String, int> archetypeOffering(GameData data, String family) =>
    {'item.essence.${data.species('$family.eco')!.type.name}': data.veil.integer('incursion', 'tie_essence', 20), kMajorCore: 1};

String? archetypeBlocker(GameState s, GameData data, String family) {
  final need = data.veil.integer('incursion', 'ties', 5), id = '$family.archetype';
  if (data.species(id) == null) return 'Ninguém responde por esta família';
  if (s.collection.any((c) => c.speciesId == id)) return 'Já anda com você';
  if ((s.veil.ties[family] ?? 0) < need) return 'Faltam ${need - (s.veil.ties[family] ?? 0)} de $need laços: vença Incursões desta família';
  if (archetypeOffering(data, family).entries.any((e) => s.count(e.key) < e.value)) return 'Faltam itens da oferenda';
  return null;
}

/// Os cinco laços e a oferenda: o Arquétipo vem por vontade própria, sem selo.
CreatureInstance? bindArchetype(GameState s, GameData data, String family, int now) {
  if (archetypeBlocker(s, data, family) != null || !s.spend(archetypeOffering(data, family))) return null;
  final id = '$family.archetype';
  s.veil.ties[family] = 0;
  final c = s.capture(uid: fnv1a64([s.seed, now, ...id.codeUnits]), speciesId: id, level: math.min(s.playerLevel, s.balance.levelCapFor(id)), nowUtc: now);
  s.gainXp(s.balance.firstCapture, now);
  s.recordEvent('archetype_bound', id, 1);
  return c;
}

/// A família de cada Arquétipo com laço ou já conhecida.
bool isArchetype(String speciesId) => tierOfId(speciesId) == SpeciesTier.archetype;
