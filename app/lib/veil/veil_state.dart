/// 1.0 (M6): o estado do fim de jogo no save. Dois blocos: `veil` (o que é do jogador: Exposição, magias, linhas, livros, obras
/// grandes, ofícios) e [kVeilAtKey] (o que diz por onde ele anda: Fendas seladas, dungeons da semana, Sentinelas, armadilhas,
/// Guardiões), que fica só no aparelho, fora do backup e do QR. Dart puro.
library;

import 'exposure.dart';
import 'incursion.dart';

const String kVeilAtKey = 'veil_at';

Map<String, dynamic> _m(Object? j) => j is Map<String, dynamic> ? j : const {};
Map<String, int> _ints(Object? j) => {for (final e in _m(j).entries) if (e.value is int) e.key: e.value as int};
Map<String, String> _strs(Object? j) => {for (final e in _m(j).entries) if (e.value is String) e.key: e.value as String};
Set<String> _set(Object? j) => {for (final v in (j is List<dynamic> ? j : const [])) if (v is String) v};

/// Algo que o jogador deixou num lugar: Sentinela, armadilha, Guardião de Lugar, altar ou ritual de mundo.
class Placed {
  Placed({required this.kind, required this.id, required this.x, required this.y, required this.fromUtc, this.untilUtc = 0, this.n = 0, this.lastDay = -1});

  /// `sentinel`, `trap`, `guardian`, `altar`, `ritual`.
  final String kind;

  /// O que é dentro do tipo (o altar, o ritual, a espécie do Guardião) ou vazio.
  final String id;

  /// O lugar, em células z21.
  final double x, y;
  final int fromUtc;

  /// Quando se desfaz; 0 é nunca.
  int untilUtc;

  /// Visitas do Guardião, ou quantos Ecos a armadilha já deu.
  int n;
  int lastDay;

  bool liveAt(int now) => now >= fromUtc && (untilUtc == 0 || now < untilUtc);

  static Placed? fromJson(Object? j) => j is List<dynamic> && j.length == 8
      ? Placed(kind: j[0] as String, id: j[1] as String, x: (j[2] as num).toDouble(), y: (j[3] as num).toDouble(), fromUtc: j[4] as int, untilUtc: j[5] as int, n: j[6] as int, lastDay: j[7] as int)
      : null;
  List<dynamic> toJson() => [kind, id, x, y, fromUtc, untilUtc, n, lastDay];
}

class VeilState {
  VeilState({
    Exposure? exposure,
    this.run,
    Map<String, int>? sovereigns,
    Map<String, int>? ties,
    Set<String>? spells,
    List<String>? spellSlots,
    this.eliteCharge = 0,
    List<String>? lines,
    Map<String, int>? ranks,
    Map<String, List<int>>? picks,
    this.reconsecratedUtc = 0,
    Set<String>? pages,
    Map<String, List<String>>? works,
    Map<String, int>? trades,
    Map<String, String>? professions,
    Map<String, String>? gems,
    Map<String, List<String>>? modules,
    this.artificial,
    Map<String, String>? implants,
    Map<String, String>? grafts,
    Set<String>? corrupted,
    this.relic,
    this.incorporated,
    Map<String, int>? days,
    Map<String, int>? sealed,
    Map<String, int>? dungeons,
    List<Placed>? placed,
  })  : exposure = exposure ?? Exposure(),
        sovereigns = {...?sovereigns},
        ties = {...?ties},
        spells = {...?spells},
        spellSlots = [...?spellSlots],
        lines = [...?lines],
        ranks = {...?ranks},
        picks = {...?picks},
        pages = {...?pages},
        works = {...?works},
        trades = {...?trades},
        professions = {...?professions},
        gems = {...?gems},
        modules = {...?modules},
        implants = {...?implants},
        grafts = {...?grafts},
        corrupted = {...?corrupted},
        days = {...?days},
        sealed = {...?sealed},
        dungeons = {...?dungeons},
        placed = [...?placed];

  factory VeilState.fromJson(Object? json, {Object? at}) {
    final j = _m(json), a = _m(at);
    return VeilState(
      exposure: Exposure.fromJson(j['exposure']),
      run: IncursionRun.fromJson(j['run']),
      sovereigns: _ints(j['sovereigns']),
      ties: _ints(j['ties']),
      spells: _set(j['spells']),
      spellSlots: [for (final s in (j['spell_slots'] as List<dynamic>?) ?? const []) s as String],
      eliteCharge: (j['elite'] as int?) ?? 0,
      lines: [for (final s in (j['lines'] as List<dynamic>?) ?? const []) s as String],
      ranks: _ints(j['ranks']),
      picks: {for (final e in _m(j['picks']).entries) e.key: [for (final v in e.value as List<dynamic>) v as int]},
      reconsecratedUtc: (j['reconsecrated'] as int?) ?? 0,
      pages: _set(j['pages']),
      works: {for (final e in _m(j['works']).entries) e.key: [for (final v in e.value as List<dynamic>) v as String]},
      trades: _ints(j['trades']),
      professions: _strs(j['professions']),
      gems: _strs(j['gems']),
      modules: {for (final e in _m(j['modules']).entries) e.key: [for (final v in e.value as List<dynamic>) v as String]},
      artificial: j['artificial'] as String?,
      implants: _strs(j['implants']),
      grafts: _strs(j['grafts']),
      corrupted: _set(j['corrupted']),
      relic: j['relic'] as String?,
      incorporated: j['incorporated'] as String?,
      days: _ints(j['days']),
      sealed: _ints(a['sealed']),
      dungeons: _ints(a['dungeons']),
      placed: [for (final p in (a['placed'] as List<dynamic>?) ?? const []) ?Placed.fromJson(p)],
    );
  }

  final Exposure exposure;

  /// A Incursão em curso, ou `null`.
  IncursionRun? run;

  /// Soberanos contidos (id → quando) e os laços com cada família de Arquétipo.
  final Map<String, int> sovereigns, ties;

  /// As magias conhecidas e as da build: `[estabilização, utilitária, utilitária, elite]` (vazio: nada no espaço).
  final Set<String> spells;
  final List<String> spellSlots;

  /// Quantas ações a magia elite já juntou.
  int eliteCharge;

  /// As linhas de especialização da build (vazio: espaço livre), quantos degraus de cada linha os pontos de talento já abriram
  /// (0 a 6: menor, maior, menor, maior, menor, maior) e a escolha (0 a 2, ou -1) em cada um dos três níveis maiores.
  final List<String> lines;
  final Map<String, int> ranks;
  final Map<String, List<int>> picks;

  /// O último Rito de Reconsagração.
  int reconsecratedUtc;

  /// Páginas de grimório achadas (`livro.n`).
  final Set<String> pages;

  /// As grandes obras em andamento: as etapas feitas.
  final Map<String, List<String>> works;

  /// A experiência de cada ofício, e a profissão escolhida nos níveis 5 e 10 (`fishing.5`).
  final Map<String, int> trades;
  final Map<String, String> professions;

  /// A gema em cada espaço do loadout.
  final Map<String, String> gems;

  /// As Artificiais montadas com os módulos de cada uma, e a que está no Círculo (Tecnomante).
  final Map<String, List<String>> modules;
  String? artificial;

  /// O implante de cada criatura (Tecnomante), o tipo enxertado em cada Quimera (Selador) e as Corrompidas, por uid.
  final Map<String, String> implants, grafts;
  final Set<String> corrupted;

  /// A criatura no Relicário (Selador) e a que o Xamã incorporou para a próxima sintonia.
  String? relic, incorporated;

  /// O último dia local de cada coisa que acontece uma vez por dia ou por semana.
  final Map<String, int> days;

  /// Fendas seladas por mim (o uid do ponto → quando) e a semana em que cada dungeon já pagou.
  final Map<String, int> sealed, dungeons;
  final List<Placed> placed;

  /// A criatura mora no Relicário: não se destila, não se funde nem entra no Círculo.
  bool holds(String uid) => relic == uid;

  /// A criatura saiu da coleção.
  void forget(String uid) {
    implants.remove(uid);
    grafts.remove(uid);
    corrupted.remove(uid);
    if (relic == uid) relic = null;
    if (incorporated == uid) incorporated = null;
  }

  Iterable<Placed> live(String kind, int now) => placed.where((p) => p.kind == kind && p.liveAt(now));

  /// Uma vez por dia (ou pela janela de quem chama): `true` na primeira vez em [day].
  bool once(String what, int day) {
    if ((days[what] ?? -1) >= day) return false;
    days[what] = day;
    return true;
  }

  /// Esquece o que já não vale: Fendas de meses atrás e o que se desfez.
  void prune(int now) {
    sealed.removeWhere((_, t) => now - t > 60 * 86400);
    placed.removeWhere((p) => p.untilUtc != 0 && now >= p.untilUtc);
  }

  Map<String, dynamic> toJson() => {
        'exposure': exposure.toJson(),
        if (run case final r?) 'run': r.toJson(),
        if (sovereigns.isNotEmpty) 'sovereigns': sovereigns,
        if (ties.isNotEmpty) 'ties': ties,
        if (spells.isNotEmpty) 'spells': spells.toList()..sort(),
        if (spellSlots.isNotEmpty) 'spell_slots': spellSlots,
        if (eliteCharge > 0) 'elite': eliteCharge,
        if (lines.isNotEmpty) 'lines': lines,
        if (ranks.isNotEmpty) 'ranks': ranks,
        if (picks.isNotEmpty) 'picks': picks,
        if (reconsecratedUtc > 0) 'reconsecrated': reconsecratedUtc,
        if (pages.isNotEmpty) 'pages': pages.toList()..sort(),
        if (works.isNotEmpty) 'works': works,
        if (trades.isNotEmpty) 'trades': trades,
        if (professions.isNotEmpty) 'professions': professions,
        if (gems.isNotEmpty) 'gems': gems,
        if (modules.isNotEmpty) 'modules': modules,
        'artificial': ?artificial,
        if (implants.isNotEmpty) 'implants': implants,
        if (grafts.isNotEmpty) 'grafts': grafts,
        if (corrupted.isNotEmpty) 'corrupted': corrupted.toList()..sort(),
        'relic': ?relic,
        'incorporated': ?incorporated,
        if (days.isNotEmpty) 'days': days,
      };

  /// Só no aparelho ([kVeilAtKey]); `null` se não há nada.
  Map<String, dynamic>? atJson() => sealed.isEmpty && dungeons.isEmpty && placed.isEmpty
      ? null
      : {
          if (sealed.isNotEmpty) 'sealed': sealed,
          if (dungeons.isNotEmpty) 'dungeons': dungeons,
          if (placed.isNotEmpty) 'placed': [for (final p in placed) p.toJson()],
        };
}
