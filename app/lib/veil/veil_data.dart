/// 1.0 (M6): os dados do fim de jogo (`assets/data/fase3.json`). Só leitura; as regras estão nos outros arquivos de `veil/`.
/// Dart puro.
library;

import '../world/world_points.dart' show PointKind;
import 'visitors.dart' show VisitorKind;
import 'exposure.dart';
import 'rift.dart';
import 'sigils.dart';

typedef Json = Map<String, dynamic>;

Json _m(Object? j) => (j as Json?) ?? const {};
List<Json> _l(Object? j) => [for (final x in (j as List<dynamic>?) ?? const []) x as Json];
List<String> _s(Object? j) => [for (final x in (j as List<dynamic>?) ?? const []) x as String];
int _i(Object? v, [int or = 0]) => (v as num?)?.toInt() ?? or;
double _d(Object? v, [double or = 0]) => (v as num?)?.toDouble() ?? or;
Map<String, int> _ints(Object? j) => {for (final e in _m(j).entries) e.key: (e.value as num).toInt()};
Map<String, double> _nums(Object? j) => {for (final e in _m(j).entries) e.key: (e.value as num).toDouble()};
Map<String, String> _strs(Object? j) => {for (final e in _m(j).entries) e.key: e.value as String};

/// Itens em pares `[id, n]`; um id repetido soma.
Map<String, int> _pairs(Object? j) {
  final out = <String, int>{};
  for (final p in (j as List<dynamic>?) ?? const []) {
    out[(p as List<dynamic>)[0] as String] = (out[p[0]] ?? 0) + (p[1] as num).toInt();
  }
  return out;
}

/// Um nome com a frase dele.
class Named {
  const Named(this.name, this.text);
  factory Named.of(Json j) => Named(j['name'] as String, (j['text'] ?? j['about'] ?? j['desc'] ?? '') as String);
  final String name, text;
}

class Aethyr {
  Aethyr(Json j)
      : id = j['id'] as String,
        code = j['code'] as String,
        type = j['type'] as String,
        name = j['name'] as String,
        surround = j['surround'] as String,
        materials = _s(j['materials']);
  final String id, code, type, name, surround;
  final List<String> materials;
}

class ChoiceOption {
  ChoiceOption(Json j) : label = j['label'] as String, risk = const {'low': 0, 'mid': 1, 'high': 2}[j['risk']]!, ok = j['ok'] as String, fail = j['fail'] as String;
  final String label, ok, fail;

  /// 0 baixo, 1 médio, 2 alto.
  final int risk;
}

class RoomModel {
  RoomModel(Json j) : id = j['id'] as String, title = j['title'] as String, text = j['text'] as String, options = [for (final o in _l(j['options'])) ChoiceOption(o)];
  final String id, title, text;
  final List<ChoiceOption> options;
}

class DungeonTheme {
  DungeonTheme(Json j) : id = j['id'] as String, biome = j['biome'] as String, name = j['name'] as String, enter = j['enter'] as String;
  final String id, biome, name, enter;
}

enum PhaseKind { tuning, sigils, circle }

class SovereignPhase {
  SovereignPhase(Json j) : kind = PhaseKind.values.byName(j['kind'] as String), rule = j['rule'] as String, text = j['text'] as String;
  const SovereignPhase.of(this.kind, this.rule, [this.text = '']);
  final PhaseKind kind;

  /// `plain` (sem regra), `drift`, `roots`, `tide`, `heat`, `chorus`, `split`, `blind`, `swarm` ou `pact` (docs/fase3-spec.md).
  final String rule, text;
}

class Sovereign {
  Sovereign(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        epithet = j['epithet'] as String,
        type = j['type'] as String,
        intro = j['intro'] as String,
        contained = j['contained'] as String,
        failed = j['failed'] as String,
        level = _i(j['level']),
        phases = [for (final p in _l(j['phases'])) SovereignPhase(p)];
  final String id, name, epithet, type, intro, contained, failed;
  final int level;
  final List<SovereignPhase> phases;
}

class Trait {
  Trait(Json j) : name = j['name'] as String, effect = j['effect'] as String, value = _d(j['value']);
  final String name, effect;
  final double value;
}

class SpecLine {
  SpecLine(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        school = j['school'] as String,
        about = j['about'] as String,
        advanced = (j['advanced'] as bool?) ?? false,
        replaces = j['replaces'] as String?,
        minors = [for (final t in _l(j['minors'])) Trait(t)],
        majors = [
          for (final m in j['majors'] as List<dynamic>) [for (final t in _l(m)) Trait(t)],
        ];
  final String id, name, about;

  /// `technomancer`, `shaman`, `sealer` ou `universal`.
  final String school;
  final bool advanced;
  final String? replaces;
  final List<Trait> minors;
  final List<List<Trait>> majors;
  bool get universal => school == 'universal';
}

class Spell {
  Spell(Json j)
      : id = j['id'] as String,
        slot = j['slot'] as String,
        name = j['name'] as String,
        about = j['about'] as String,
        use = j['use'] as String,
        effect = j['effect'] as String,
        value = _d(j['value']),
        seconds = _d(j['seconds']),
        exposure = _d(j['exposure']),
        usesPer = _i(j['uses_per']),
        level = _i(j['level'], 1),
        mentor = j['mentor'] as String,
        source = j['source'] as String?;
  final String id, name, about, mentor;

  /// `stabilize`, `utility` ou `elite`; onde se usa: `tuning`, `ritual` ou `map`; e o que faz (docs/fase3-spec.md).
  final String slot, use, effect;
  final double value, seconds, exposure;

  /// Quantas ações carregam a elite.
  final int usesPer;
  final int level;

  /// De onde vem, se não é do mentor (um grimório).
  final String? source;
  bool get elite => slot == 'elite';
}

class MachineModule {
  MachineModule(Json j) : id = j['id'] as String, name = j['name'] as String, effect = j['effect'] as String, value = _d(j['value']), slot = (j['slot'] as String?) ?? '';
  final String id, name, effect, slot;
  final double value;
}

class MachineBody {
  MachineBody(Json j) : id = j['id'] as String, name = j['name'] as String, type = j['type'] as String, about = j['about'] as String, cost = _ints(j['cost']);
  final String id, name, type, about;
  final Map<String, int> cost;
}

class BookPage {
  BookPage(Json j) : id = j['id'] as String, hand = j['hand'] as String, text = j['text'] as String;
  final String id, hand, text;
}

class LoreBook {
  LoreBook(Json j) : id = j['id'] as String, name = j['name'] as String, about = j['about'] as String, unlocks = _strs(j['unlocks']), pages = [for (final p in _l(j['pages'])) BookPage(p)];
  final String id, name, about;

  /// `line`, `spell` ou `world_rite` → o que o livro completo libera.
  final Map<String, String> unlocks;
  final List<BookPage> pages;
}

class WorkStep {
  WorkStep(Json j) : id = j['id'] as String, name = j['name'] as String, needs = _s(j['needs']), items = _pairs(j['items']), station = j['station'] as String?, condition = j['condition'] as String?;
  final String id, name;
  final List<String> needs;
  final Map<String, int> items;
  final String? station;

  /// `night`, `constellation` ou `rift_scar`.
  final String? condition;
}

class GreatWork {
  GreatWork(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        about = j['about'] as String,
        steps = [for (final s in _l(j['steps'])) WorkStep(s)],
        item = _m(j['final'])['item'] as String;
  final String id, name, about, item;
  final List<WorkStep> steps;
}

class WorldRitual {
  WorldRitual(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        about = j['about'] as String,
        line = j['line'] as String,
        cost = _pairs(j['materials']),
        minutes = _i(j['duration_min']),
        radiusM = _d(j['radius_m']);
  final String id, name, about, line;
  final Map<String, int> cost;
  final int minutes;
  final double radiusM;
}

class Offer {
  Offer(Json j)
      : give = (j['give'] as List<dynamic>)[0] as String,
        giveN = _i((j['give'] as List<dynamic>)[1]),
        get = (j['get'] as List<dynamic>)[0] as String,
        getN = _i((j['get'] as List<dynamic>)[1]),
        biome = j['biome'] as String?,
        level = _i(j['level'], 1);

  /// O que o Mercador quer e o que ele dá: um item, `other_ore:<faixa>` ou `page:any`.
  final String give, get;
  final int giveN, getN, level;
  final String? biome;
}

class FishDef {
  FishDef(this.id, Json j) : where = j['where'] as String, weight = _i(j['weight']), rarity = _i(j['rarity']), pull = j['pull'] as String, level = _i(j['level']);
  final String id, where, pull;
  final int weight, rarity, level;
}

class RodDef {
  RodDef(this.id, Json j) : maxWeight = _i(j['max_weight']), level = _i(j['level']);
  final String id;
  final int maxWeight, level;
}

class BaitDef {
  BaitDef(this.id, Json j) : where = j['where'] as String, rarityShift = _i(j['rarity_shift']), miniboss = (j['miniboss'] as bool?) ?? false;
  final String id, where;
  final int rarityShift;
  final bool miniboss;
}

class Profession {
  Profession(Json j) : id = j['id'] as String, name = j['name'] as String, about = j['desc'] as String, effects = _nums(j['effects']);
  final String id, name, about;
  final Map<String, double> effects;
}

class Trade {
  Trade(this.id, Json j)
      : name = j['name'] as String,
        titles = _s(j['titles']),
        choices = {
          5: [for (final c in _l(j['choice_5'])) Profession(c)],
          10: [for (final c in _l(j['choice_10'])) Profession(c)],
        };
  final String id, name;
  final List<String> titles;
  final Map<int, List<Profession>> choices;
}

class GemDef {
  GemDef(Json j) : id = j['id'] as String, effects = _nums(j['effects']), text = j['text'] as String;
  final String id, text;
  final Map<String, double> effects;
}

/// Tudo de `fase3.json`. Sem o arquivo, tudo vazio e o jogo segue como antes.
/// Um verbete do Atlas: um lugar do mapa ou um Soberano (`sovereign.*`), com o que é, a dica e o nível em que aparece.
class AtlasEntry {
  AtlasEntry(Json j) : id = j['id'] as String, name = j['name'] as String, about = j['about'] as String, hint = j['hint'] as String, level = _i(j['level']);
  final String id, name, about, hint;
  final int level;

  bool get isSovereign => id.startsWith('sovereign.');
}

class VeilData {
  VeilData(Json j)
      : _j = j,
        exposure = ExposureBalance.fromJson(_m(j['exposure'])),
        bands = [for (final b in _l(_m(j['exposure'])['bands'])) Named.of(b)],
        whispers = _s(_m(j['exposure'])['whispers']),
        points = {for (final e in _m(j['points']).entries) e.key: PointKind.fromJson(e.key, e.value as Json)},
        visitors = {for (final e in _m(j['visitors']).entries) e.key: VisitorKind.fromJson(e.value as Json)},
        rift = RiftBalance.fromJson(_m(j['rift'])),
        stages = {for (final e in _m(_m(j['rift'])['stages']).entries) RiftStage.values.byName(e.key): Named.of(e.value as Json)},
        aethyrs = [for (final a in _l(_m(j['rift'])['aethyrs'])) Aethyr(a)],
        rooms = {for (final e in _m(_m(j['incursion'])['rooms']).entries) e.key: [for (final r in _l(e.value)) RoomModel(r)]},
        themes = [for (final t in _l(_m(j['incursion'])['themes'])) DungeonTheme(t)],
        treasure = [for (final t in (_m(j['incursion'])['treasure'] as List<dynamic>?) ?? const []) ((t as List<dynamic>)[0] as String, _i(t[1]))],
        sovereigns = [for (final s in _l(j['sovereigns'])) Sovereign(s)],
        sigilRules = SigilBalance.fromJson(_m(j['sigil_rules'])),
        sigils = [for (final s in _l(j['sigils'])) Sigil.fromJson(s)],
        lines = [for (final l in _l(j['lines'])) SpecLine(l)],
        spells = [for (final s in _l(j['spells'])) Spell(s)],
        bodies = [for (final b in _l(_m(_m(j['school'])['technomancer'])['bodies'])) MachineBody(b)],
        modules = [for (final b in _l(_m(_m(j['school'])['technomancer'])['modules'])) MachineModule(b)],
        implants = [for (final b in _l(_m(_m(j['school'])['technomancer'])['implants'])) MachineModule(b)],
        grimoires = [for (final g in _l(j['grimoires'])) LoreBook(g)],
        works = [for (final w in _l(j['works'])) GreatWork(w)],
        rituals = [for (final r in _l(j['world_rituals'])) WorldRitual(r)],
        offers = [for (final o in _l(_m(j['merchant'])['offers'])) Offer(o)],
        fish = [for (final e in _m(_m(j['fishing'])['fish']).entries) FishDef(e.key, e.value as Json)],
        rods = [for (final e in _m(_m(j['fishing'])['rods']).entries) RodDef(e.key, e.value as Json)],
        baits = [for (final e in _m(_m(j['fishing'])['baits']).entries) BaitDef(e.key, e.value as Json)],
        trades = [for (final e in _m(j['trades']).entries) Trade(e.key, e.value as Json)],
        gems = [for (final g in _l(j['gems'])) GemDef(g)],
        atlas = [for (final a in _l(j['atlas'])) AtlasEntry(a)];

  static final VeilData empty = VeilData(const {});

  final Json _j;
  final ExposureBalance exposure;
  final List<Named> bands;

  /// 1.0 (M7): os verbetes de lugares e Soberanos.
  final List<AtlasEntry> atlas;
  final List<String> whispers;
  final Map<String, PointKind> points;
  final Map<String, VisitorKind> visitors;
  final RiftBalance rift;
  final Map<RiftStage, Named> stages;
  final List<Aethyr> aethyrs;
  final Map<String, List<RoomModel>> rooms;
  final List<DungeonTheme> themes;
  final List<(String, int)> treasure;
  final List<Sovereign> sovereigns;
  final SigilBalance sigilRules;
  final List<Sigil> sigils;
  final List<SpecLine> lines;
  final List<Spell> spells;
  final List<MachineBody> bodies;
  final List<MachineModule> modules, implants;
  final List<LoreBook> grimoires;
  final List<GreatWork> works;
  final List<WorldRitual> rituals;
  final List<Offer> offers;
  final List<FishDef> fish;
  final List<RodDef> rods;
  final List<BaitDef> baits;
  final List<Trade> trades;
  final List<GemDef> gems;

  bool get isEmpty => _j.isEmpty;
  Json _at(String path) {
    var j = _j;
    for (final k in path.isEmpty ? const <String>[] : path.split('/')) {
      j = _m(j[k]);
    }
    return j;
  }

  /// Um número, um texto, uma frase entre várias ou um custo do arquivo, pelo caminho (`school`, `sentinel_max`).
  double number(String path, String key, [double or = 0]) => _d(_at(path)[key], or);
  int integer(String path, String key, [int or = 0]) => _i(_at(path)[key], or);
  List<int> integers(String path, String key) => [for (final v in (_at(path)[key] as List<dynamic>?) ?? const []) _i(v)];
  String text(String path, String key) => (_at(path)[key] as String?) ?? '';
  List<String> texts(String path, String key) => _s(_at(path)[key]);
  Map<String, int> cost(String path, String key) => _ints(_at(path)[key]);
  Map<String, String> strings(String path, String key) => _strs(_at(path)[key]);

  SpecLine? line(String? id) => lines.where((l) => l.id == id).firstOrNull;
  Spell? spell(String? id) => spells.where((l) => l.id == id).firstOrNull;
  Sovereign? sovereign(String? id) => sovereigns.where((l) => l.id == id).firstOrNull;
  Sovereign? sovereignOf(String type) => sovereigns.where((l) => l.type == type).firstOrNull;
  GemDef? gem(String? id) => gems.where((l) => l.id == id).firstOrNull;
  Trade? trade(String id) => trades.where((l) => l.id == id).firstOrNull;
  MachineBody? body(String? id) => bodies.where((l) => l.id == id).firstOrNull;
  MachineModule? module(String? id) => [...modules, ...implants].where((l) => l.id == id).firstOrNull;
  WorldRitual? ritual(String id) => rituals.where((l) => l.id == id).firstOrNull;
  DungeonTheme theme(String biome) => themes.firstWhere((t) => t.biome == biome, orElse: () => themes.first);
  Aethyr? aethyr(String id) => aethyrs.where((a) => a.id == id).firstOrNull;
  RoomModel room(String kind, int model) => rooms[kind]![model % rooms[kind]!.length];

  /// Todos os sigilos por id.
  late final int pageCount = grimoires.fold(0, (n, g) => n + g.pages.length);
}
