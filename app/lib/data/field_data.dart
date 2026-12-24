/// 1.0 (M5): os dados de campo (`assets/data/campo.json`): os pontos do mundo (estações, moradores, escavação), as
/// Constelações, a estabilidade, o companheiro, os lures, as expedições e a escavação. Só leitura; as regras estão em
/// `player/` e `world/`. Dart puro.
library;

import '../world/world_points.dart' show PointKind;

Map<String, dynamic> _m(Object? j) => (j as Map<String, dynamic>?) ?? const {};
List<String> _strs(Object? j) => [for (final s in (j as List<dynamic>?) ?? const []) s as String];
double _d(Object? v, [double or = 0]) => (v as num?)?.toDouble() ?? or;
Map<String, T> _mapOf<T>(Object? j, T Function(Object? v) f) => {for (final e in _m(j).entries) e.key: f(e.value)};

/// Uma tabela de sorteio por peso: (id, peso).
typedef Weighted = List<(String, int)>;
Weighted _weighted(Object? j) => [for (final p in (j as List<dynamic>?) ?? const []) ((p as List<dynamic>)[0] as String, p[1] as int)];

/// O item da tabela [t] no sorteio [roll] (0 a 1 << 31 ou mais; só o resto pelo peso total importa), ou `null` se vazia.
String? pickWeighted(Weighted t, int Function(int n) roll) {
  final total = t.fold(0, (a, e) => a + e.$2);
  if (total <= 0) return null;
  var r = roll(total);
  for (final (id, w) in t) {
    if ((r -= w) < 0) return id;
  }
  return t.last.$1;
}

/// Uma Constelação: três da mesma [family], ou um de cada tipo de [types] no Círculo.
class Constellation {
  const Constellation({required this.id, required this.name, required this.about, required this.hint, this.family, this.types = const [], this.abilityMult = 1, this.wanderMult = 1, this.wanderTypes = const [], this.noResistance = const []});

  factory Constellation.fromJson(Map<String, dynamic> j) => Constellation(
        id: j['id'] as String,
        name: j['name'] as String,
        about: j['about'] as String,
        hint: j['hint'] as String,
        family: j['family'] as String?,
        types: _strs(j['types']),
        abilityMult: _d(j['ability_mult'], 1),
        wanderMult: _d(j['wander_mult'], 1),
        wanderTypes: _strs(j['wander_types']),
        noResistance: _strs(j['no_resistance']),
      );

  final String id, name, about;

  /// A pista enquanto não foi descoberta.
  final String hint;
  final String? family;
  final List<String> types;

  /// A habilidade de mapa da família vezes isto.
  final double abilityMult;

  /// O vaguear do sinal vezes isto nos alvos de [wanderTypes].
  final double wanderMult;
  final List<String> wanderTypes;

  /// Tipos de alvo que se sintonizam sem resistência.
  final List<String> noResistance;
}

/// Uma isca da casa: a chance por hora, as famílias e se só vale à noite.
class LureDef {
  const LureDef({required this.item, required this.hours, required this.chance, required this.families, this.nightOnly = false});

  factory LureDef.fromJson(Map<String, dynamic> j) =>
      LureDef(item: j['item'] as String, hours: j['hours'] as int, chance: _d(j['chance']), families: _weighted(j['families']), nightOnly: (j['night_only'] as bool?) ?? false);

  final String item;
  final int hours;
  final double chance;
  final Weighted families;
  final bool nightOnly;
}

class DigBalance {
  const DigBalance({this.cols = 6, this.rows = 6, this.firmness = 24, this.crackPct = 35, this.detectorM = 150, this.revealM = 15, this.finds = const (2, 4), this.tiers = const [], this.tables = const {}, this.fossilPieces = 3, this.fossilFamily = const {}, this.reviveEcto = 5});

  factory DigBalance.fromJson(Map<String, dynamic> j) => DigBalance(
        cols: (j['cols'] as int?) ?? 6,
        rows: (j['rows'] as int?) ?? 6,
        firmness: (j['firmness'] as int?) ?? 24,
        crackPct: (j['crack_pct'] as int?) ?? 35,
        detectorM: _d(j['detector_m'], 150),
        revealM: _d(j['reveal_m'], 15),
        finds: switch (j['finds']) { [final int a, final int b] => (a, b), _ => const (2, 4) },
        tiers: [for (final t in (j['tiers'] as List<dynamic>?) ?? const []) OreTier.fromJson(t as Map<String, dynamic>)],
        tables: _mapOf(j['tables'], _weighted),
        fossilPieces: (j['fossil_pieces'] as int?) ?? 3,
        fossilFamily: _mapOf(j['fossils'], (v) => v as String),
        reviveEcto: (j['revive_ectoplasm'] as int?) ?? 5,
      );

  final int cols, rows, firmness, crackPct;

  /// Até onde o detector sente o ponto e a que distância ele o mostra no mapa.
  final double detectorM, revealM;
  final (int, int) finds;
  final List<OreTier> tiers;

  /// O que sai em cada bioma (e `default`); `ore` vira o minério da faixa do jogador.
  final Map<String, Weighted> tables;

  /// Quantas lascas fazem um fóssil inteiro.
  final int fossilPieces;

  /// A família do Eco Antigo que cada fóssil inteiro acorda, e quanto Ectoplasma isso pede.
  final Map<String, String> fossilFamily;
  final int reviveEcto;
}

/// Uma faixa da linha de minérios: de que nível em diante, o par (a seed do grupo escolhe um) e as ferramentas dela.
class OreTier {
  const OreTier({required this.n, required this.level, required this.ores, required this.tools, this.dug = true});

  factory OreTier.fromJson(Map<String, dynamic> j) => OreTier(n: j['n'] as int, level: j['level'] as int, ores: _strs(j['ores']), tools: _strs(j['tools']), dug: (j['dig'] as bool?) ?? true);

  final int n, level;
  final List<String> ores;

  /// As ferramentas desta faixa (uma por metal do par): qualquer uma abre a dureza dela e alcança a faixa seguinte.
  final List<String> tools;

  /// O minério sai da parede; o aerólito e o ferro de ZAX só saem das Fendas (`dig: false`).
  final bool dug;
}

class FieldData {
  const FieldData({
    this.points = const {},
    this.stationTypes = const {},
    this.dwellerFamilies = const {},
    this.offerings = const [],
    this.offeringFor = const {},
    this.bondDays = 5,
    this.dwellerLevel = 1,
    this.constellations = const [],
    this.stabilityCost = const [],
    this.stabilityPower = const [],
    this.companionPickupM = 0,
    this.lures = const [],
    this.lureKeepS = 86400,
    this.lureDecorPct = 1,
    this.lureDecorMaxPct = 20,
    this.expeditionH = const [],
    this.expeditionMax = 1,
    this.expeditionTables = const {},
    this.dig = const DigBalance(),
    this.texts = const {},
  });

  factory FieldData.fromJson(Map<String, dynamic>? j) {
    if (j == null) return const FieldData();
    final d = _m(j['dwellers']), st = _m(j['stability']), l = _m(j['lures']), e = _m(j['expeditions']);
    return FieldData(
      points: {for (final p in _m(j['points']).entries) p.key: PointKind.fromJson(p.key, p.value as Map<String, dynamic>)},
      stationTypes: {for (final s in _m(j['stations']).entries) s.key: FieldStation.fromJson(s.key, s.value as Map<String, dynamic>)},
      dwellerFamilies: _mapOf(d['families'], _strs),
      offerings: _strs(d['offerings']),
      offeringFor: _mapOf(d['prefers'], (v) => v as String),
      bondDays: (d['days'] as int?) ?? 5,
      dwellerLevel: (d['level'] as int?) ?? 1,
      constellations: [for (final c in (j['constellations'] as List<dynamic>?) ?? const []) Constellation.fromJson(c as Map<String, dynamic>)],
      stabilityCost: [for (final c in (st['cost'] as List<dynamic>?) ?? const []) c as int],
      stabilityPower: [for (final c in (st['power_pct'] as List<dynamic>?) ?? const []) c as int],
      companionPickupM: _d(_m(j['companion'])['spark_pickup_m']),
      lures: [for (final x in (l['kinds'] as List<dynamic>?) ?? const []) LureDef.fromJson(x as Map<String, dynamic>)],
      lureKeepS: ((l['keep_h'] as int?) ?? 24) * 3600,
      lureDecorPct: (l['decor_pct'] as int?) ?? 1,
      lureDecorMaxPct: (l['decor_max_pct'] as int?) ?? 20,
      expeditionH: [for (final h in (e['hours'] as List<dynamic>?) ?? const []) h as int],
      expeditionMax: (e['max'] as int?) ?? 1,
      expeditionTables: _mapOf(e['tables'], _weighted),
      dig: DigBalance.fromJson(_m(j['dig'])),
      texts: _mapOf(j['texts'], (v) => v as String),
    );
  }

  final Map<String, PointKind> points;

  /// As estações espalhadas no mundo, pelo id (o tipo de ponto é `station.<id>`).
  final Map<String, FieldStation> stationTypes;

  /// Que famílias moram em cada bioma.
  final Map<String, List<String>> dwellerFamilies;

  /// As oferendas da bancada e a preferida de cada família.
  final List<String> offerings;
  final Map<String, String> offeringFor;

  /// Dias diferentes de oferenda até a criatura se juntar.
  final int bondDays;

  /// O nível em que o jogador passa a ver os moradores (o mentor explica).
  final int dwellerLevel;
  final List<Constellation> constellations;

  /// Essência do tipo por grau de estabilidade e o Poder a mais, em por cento, com cada grau.
  final List<int> stabilityCost, stabilityPower;

  /// Metros a mais na coleta de Fagulhas com alguém na frente do Círculo.
  final double companionPickupM;
  final List<LureDef> lures;

  /// Quanto tempo quem chegou à isca espera, e quanto cada peça de decoração do lote soma à chance (com teto).
  final int lureKeepS, lureDecorPct, lureDecorMaxPct;
  final List<int> expeditionH;
  final int expeditionMax;
  final Map<String, Weighted> expeditionTables;
  final DigBalance dig;
  final Map<String, String> texts;

  String text(String key) => texts[key] ?? key;
  LureDef? lure(String item) => lures.where((l) => l.item == item).firstOrNull;
}

/// Uma estação do mundo: o nome, a cara dela em cada bioma e o Núcleo que ela solta depois de [coreUses] usos.
class FieldStation {
  const FieldStation({required this.id, required this.name, required this.looks, required this.core, required this.coreUses});

  factory FieldStation.fromJson(String id, Map<String, dynamic> j) =>
      FieldStation(id: id, name: j['name'] as String, looks: _mapOf(j['looks'], (v) => v as String), core: j['core'] as String, coreUses: (j['core_uses'] as int?) ?? 10);

  final String id, name;
  final Map<String, String> looks;
  final String core;
  final int coreUses;

  String look(String? biome) => looks[biome] ?? name;
}
