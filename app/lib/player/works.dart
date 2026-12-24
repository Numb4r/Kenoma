/// As obras no mundo (GDD rev 403, "Obras no mundo" e o "Primeiro recorte das obras"): o que cada uma é (`home.json`,
/// bloco `works`), os números do jogador (`balance.json`, `home.works`) e o estado de cada obra plantada. A produção e as
/// ações ficam em `crafting/work_actions.dart`; o lugar, em `world/work_site.dart`. Dart puro.
///
/// O tempo de uma obra: plantada em `plantedUtc`, ela se firma [WorksBalance.settleS] depois e só então produz e muda o
/// entorno. A manutenção paga até `paidUntil`; passou disso, a obra pausa (a produção para ali) e o efeito esmaece em
/// [WorksBalance.fadeS]. Pagar de novo soma a pausa em `pausedS` e tudo volta como estava: o crescimento do efeito conta
/// só o tempo ativo (de firmada até `paidUntil`, menos as pausas).
///
/// Privacidade: a posição de cada obra fica fora do bloco `works`, na chave própria [kWorksAtKey], que o backup tira, como a
/// célula da casa. O QR do grupo nunca leva nada daqui.
library;

import 'dart:math' as math;

import '../core/tiles.dart';
import 'home.dart' show StationState;

/// As posições das obras no save deste aparelho: uid -> [x, y] em células z21.
const String kWorksAtKey = 'works_at';

/// O que uma obra produz: um item fixo (a Horta, [out] × [n]), o material do bioma do lugar em ciclo (a Mina, [byBiome]),
/// as receitas de refino em lote (a Forja, [recipes] × [batch]) ou nada (o Observatório).
class WorkProduct {
  const WorkProduct({this.out, this.n = 1, this.byBiome = const {}, this.recipes = const [], this.batch = 1});

  factory WorkProduct.fromJson(Map<String, dynamic>? j) => j == null
      ? const WorkProduct()
      : WorkProduct(
          out: j['out'] as String?,
          n: (j['n'] as int?) ?? 1,
          byBiome: {for (final e in ((j['by_biome'] as Map<String, dynamic>?) ?? const {}).entries) e.key: [for (final i in e.value as List<dynamic>) i as String]},
          recipes: [for (final r in (j['recipes'] as List<dynamic>?) ?? const []) r as String],
          batch: (j['batch'] as int?) ?? 1,
        );

  final String? out;
  final int n;
  final Map<String, List<String>> byBiome;
  final List<String> recipes;
  final int batch;

  bool get none => out == null && byBiome.isEmpty && recipes.isEmpty;

  /// O ciclo do bioma [biome] (o `default` se ele não tem um).
  List<String> cycleOf(String? biome) => byBiome[biome] ?? byBiome['default'] ?? const [];
}

/// Uma obra (`home.json`, `works.list`).
class WorkDef {
  const WorkDef({
    required this.id,
    required this.name,
    required this.family,
    required this.kit,
    required this.radiusM,
    this.footprintM = (10, 8),
    this.product = const WorkProduct(),
    this.upkeep = const {},
    this.spawn = const {},
    this.nightOnly = false,
    this.meteors = false,
    this.melts = const {},
    this.sacred = false,
    this.pool = false,
    this.radar = false,
    this.forecast = false,
    this.about = '',
  });

  factory WorkDef.fromJson(Map<String, dynamic> j) => WorkDef(
        id: j['id'] as String,
        name: j['name'] as String,
        family: j['family'] as String,
        kit: j['kit'] as String,
        radiusM: (j['radius_m'] as num).toDouble(),
        footprintM: switch (j['footprint_m']) { [final num w, final num d] => (w.toDouble(), d.toDouble()), _ => (10.0, 8.0) },
        product: WorkProduct.fromJson(j['product'] as Map<String, dynamic>?),
        upkeep: {for (final p in (j['upkeep'] as List<dynamic>?) ?? const []) (p as List<dynamic>)[0] as String: p[1] as int},
        spawn: {for (final e in ((j['spawn'] as Map<String, dynamic>?) ?? const {}).entries) e.key: (e.value as num).toDouble()},
        nightOnly: (j['night_only'] as bool?) ?? false,
        meteors: (j['meteors'] as bool?) ?? false,
        melts: {for (final c in (j['melts'] as List<dynamic>?) ?? const []) c as String},
        sacred: (j['sacred'] as bool?) ?? false,
        pool: (j['pool'] as bool?) ?? false,
        radar: (j['radar'] as bool?) ?? false,
        forecast: (j['forecast'] as bool?) ?? false,
        about: (j['about'] as String?) ?? '',
      );

  final String id, name, family, kit, about;
  final double radiusM;

  /// 0.30.1: a pegada no chão, em metros (largura, fundo): a obra precisa de área aberta para ela inteira.
  final (double, double) footprintM;
  final WorkProduct product;

  /// A manutenção de um dia: item -> quantidade.
  final Map<String, int> upkeep;

  /// O bônus de spawn no raio: tipo -> multiplicador (2,0 = ++), somado ao do clima com o teto do clima.
  final Map<String, double> spawn;

  /// O bônus de spawn só à noite (o Observatório).
  final bool nightOnly;

  /// Mais meteoro perto durante as chuvas de meteoros (o Observatório).
  final bool meteors;

  /// Os climas cuja neve no chão derrete no raio (a Forja).
  final Set<String> melts;

  /// 1.0: o raio conta como lugar sagrado (o Santuário); tem água o ano inteiro (a Represa); estende o Radar e mostra os
  /// Ocultos (a Antena); adianta o clima no app Céu (a Estação meteorológica).
  final bool sacred, pool, radar, forecast;
}

/// As obras e os textos do app (`home.json`, `works`).
class WorksData {
  const WorksData({this.list = const [], this.texts = const {}});

  factory WorksData.fromJson(Map<String, dynamic>? j) => j == null
      ? const WorksData()
      : WorksData(
          list: [for (final w in (j['list'] as List<dynamic>?) ?? const []) WorkDef.fromJson(w as Map<String, dynamic>)],
          texts: {for (final e in ((j['texts'] as Map<String, dynamic>?) ?? const {}).entries) e.key: e.value as String},
        );

  final List<WorkDef> list;
  final Map<String, String> texts;

  WorkDef? byId(String id) => list.where((w) => w.id == id).firstOrNull;
  WorkDef? byKit(String item) => list.where((w) => w.kit == item).firstOrNull;
  String text(String key) => texts[key] ?? key;
}

/// Os números das obras, por jogador (`balance.json`, `home.works`).
class WorksBalance {
  const WorksBalance({
    this.unlockLevel = 15,
    this.limits = const [(15, 1), (20, 2), (25, 3), (30, 4)],
    this.minApartM = 200,
    this.settleS = 86400,
    this.speed = 1.5,
    this.reachM = 40,
    this.dayS = 86400,
    this.prepayDays = 7,
    this.growS = 3 * 86400,
    this.fadeS = 3 * 86400,
    this.ecoChance = 0.12,
    this.meteorsPerHour = 3,
    this.forecastDays = 60,
    this.searchM = 30,
  });

  factory WorksBalance.fromJson(Map<String, dynamic>? j) => j == null
      ? const WorksBalance()
      : WorksBalance(
          unlockLevel: j['unlock_level'] as int,
          limits: [for (final p in j['limits'] as List<dynamic>) ((p as List<dynamic>)[0] as int, p[1] as int)],
          minApartM: (j['min_apart_m'] as num).toDouble(),
          settleS: (j['settle_h'] as int) * 3600,
          speed: (j['speed'] as num).toDouble(),
          reachM: (j['reach_m'] as num).toDouble(),
          prepayDays: j['prepay_days'] as int,
          growS: ((j['grow_days'] as num) * 86400).round(),
          fadeS: ((j['fade_days'] as num) * 86400).round(),
          ecoChance: (j['eco_chance'] as num).toDouble(),
          meteorsPerHour: j['meteors_per_hour'] as int,
          forecastDays: j['forecast_days'] as int,
          searchM: (j['search_m'] as num).toDouble(),
        );

  final int unlockLevel;

  /// Pares (nível, quantas obras), em ordem.
  final List<(int, int)> limits;
  final double minApartM;

  /// As horas de canteiro antes de a obra se firmar.
  final int settleS;

  /// A produção sai [speed] vezes mais rápida que a das estações da casa.
  final double speed;

  /// Recolher, trocar quem trabalha, carregar e pagar: só a até [reachM] metros.
  final double reachM;

  /// Um dia de manutenção; quantos dias dá para pagar adiantado.
  final int dayS, prepayDays;

  /// O efeito no mapa cresce do centro para fora em [growS] de tempo ativo; sem manutenção, esmaece em [fadeS].
  final int growS, fadeS;

  /// A chance de um Eco de obra por célula z20 e janela, com o efeito inteiro.
  final double ecoChance;

  /// Meteoros a mais por hora perto do Observatório, durante a chuva de meteoros, à noite.
  final int meteorsPerHour;

  /// Quantos dias à frente o Observatório adianta no app Céu.
  final int forecastDays;

  /// 0.30.1: até quantos metros de onde o jogador está a obra procura área aberta em que a pegada inteira caiba.
  final double searchM;

  /// Quantas obras o nível [level] deixa ter.
  int limitAt(int level) => limits.where((p) => p.$1 <= level).fold(0, (a, p) => math.max(a, p.$2));
}

/// Uma obra plantada.
class WorkState {
  WorkState({required this.uid, required this.kind, required this.plantedUtc, required this.paidUntil, this.pausedS = 0, this.biome, StationState? station, this.made = 0, this.at, this.dismantledUtc})
      : station = station ?? StationState();

  /// [at] vem da chave [kWorksAtKey], fora do bloco.
  factory WorkState.fromJson(Map<String, dynamic> j, {(double, double)? at}) => WorkState(
        uid: j['uid'] as int,
        kind: j['kind'] as String,
        plantedUtc: j['planted'] as int,
        paidUntil: j['paid'] as int,
        pausedS: (j['paused'] as int?) ?? 0,
        biome: j['biome'] as String?,
        station: StationState.fromJson((j['station'] as Map<String, dynamic>?) ?? const {}),
        made: (j['made'] as int?) ?? 0,
        at: at,
        dismantledUtc: j['dismantled'] as int?,
      );

  final int uid;
  final String kind;
  int plantedUtc;

  /// Até quando a manutenção está paga (UTC).
  int paidUntil;

  /// Quanto a obra já ficou pausada, somado a cada pagamento depois de uma pausa.
  int pausedS;

  /// O bioma do lugar (a Mina tira o material dele).
  final String? biome;

  /// Quem trabalha, o depósito, a carga e a receita (o mesmo estado das estações da casa).
  final StationState station;

  /// Quantas peças a obra já fez (o ciclo da Mina).
  int made;

  /// O lugar, em células z21; `null` depois de restaurar um backup (que não leva a posição): a obra espera ser plantada de
  /// novo no app.
  (double, double)? at;

  /// 0.30.1: desmontada em (UTC): a estrutura some, nada produz nem conta no limite, e o entorno esmaece como numa pausa até
  /// sumir (aí ela sai do save).
  int? dismantledUtc;
  bool get dismantled => dismantledUtc != null;

  int firmAt(WorksBalance b) => plantedUtc + b.settleS;
  bool firm(WorksBalance b, int t) => t >= firmAt(b);

  /// Firmada e sem manutenção em [t].
  bool paused(WorksBalance b, int t) => firm(b, t) && t > paidUntil;

  /// Funcionando: no lugar, firmada e com a manutenção em dia.
  bool active(WorksBalance b, int t) => at != null && !dismantled && firm(b, t) && t <= paidUntil;

  /// O tempo ativo até [t]: de firmada até a manutenção, menos as pausas já pagas.
  int activeS(WorksBalance b, int t) => math.max(0, math.min(t, paidUntil) - firmAt(b) - pausedS);

  /// O tamanho do efeito no mapa em [t], de 0 a 1: o crescimento do centro para fora e o esmaecer sem manutenção.
  double strength(WorksBalance b, int t) {
    if (at == null || !firm(b, t)) return 0;
    final grow = b.growS <= 0 ? 1.0 : (activeS(b, t) / b.growS).clamp(0.0, 1.0);
    final fade = t <= paidUntil ? 1.0 : b.fadeS <= 0 ? 0.0 : (1 - (t - paidUntil) / b.fadeS).clamp(0.0, 1.0);
    return grow * fade;
  }

  /// O centro em células z21 e o raio em células, ou `null` sem lugar.
  ({double x, double y, double r})? disc(double radiusM) {
    final p = at;
    if (p == null) return null;
    final (lat, _) = tileFractionToLatLon(p.$1, p.$2, biomeZoom);
    return (x: p.$1, y: p.$2, r: radiusM / metersPerCell(lat));
  }

  /// A distância em metros de ([x], [y]) (células z21) até a obra, ou `null` sem lugar.
  double? distanceM(double x, double y) {
    final p = at;
    if (p == null) return null;
    final (lat, _) = tileFractionToLatLon(p.$1, p.$2, biomeZoom);
    final dx = x - p.$1, dy = y - p.$2;
    return math.sqrt(dx * dx + dy * dy) * metersPerCell(lat);
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'kind': kind,
        'planted': plantedUtc,
        'paid': paidUntil,
        if (pausedS != 0) 'paused': pausedS,
        if (biome != null) 'biome': biome,
        if (!station.isEmpty) 'station': station.toJson(),
        if (made != 0) 'made': made,
        if (dismantledUtc != null) 'dismantled': dismantledUtc,
      };
}

/// As obras do jogador.
class WorksState {
  WorksState({List<WorkState>? list, this.next = 1}) : list = list ?? [];

  /// [at] é o que estava em [kWorksAtKey].
  factory WorksState.fromJson(Map<String, dynamic>? j, {Map<String, dynamic>? at}) {
    (double, double)? pos(int uid) => switch (at?['$uid']) { [final num x, final num y] => (x.toDouble(), y.toDouble()), _ => null };
    return WorksState(
      list: [for (final w in (j?['list'] as List<dynamic>?) ?? const []) () { final m = w as Map<String, dynamic>; return WorkState.fromJson(m, at: pos(m['uid'] as int)); }()],
      next: (j?['next'] as int?) ?? 1,
    );
  }

  final List<WorkState> list;
  int next;

  bool get isEmpty => list.isEmpty;

  /// As obras de pé (as desmontadas só esmaecem no mapa).
  Iterable<WorkState> get standing => list.where((w) => !w.dismantled);

  WorkState? byUid(int uid) => list.where((w) => w.uid == uid).firstOrNull;

  /// A obra em que [uid] trabalha, ou `null`.
  WorkState? workOf(String uid) => list.where((w) => w.station.workers.contains(uid)).firstOrNull;
  bool holds(String uid) => workOf(uid) != null;

  Map<String, dynamic> toJson() => {
        'list': [for (final w in list) w.toJson()],
        'next': next,
      };

  /// A chave [kWorksAtKey]: as posições, com centímetros de célula de precisão.
  Map<String, dynamic> atJson() => {
        for (final w in list)
          if (w.at case (final x, final y)) '${w.uid}': [(x * 100).round() / 100, (y * 100).round() / 100],
      };
}
