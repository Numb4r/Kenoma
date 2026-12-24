/// Dados de conteúdo do jogo no mapa: épocas, espécies, itens, receitas e o balanceamento, lidos dos
/// JSONs de `assets/data/`. A sintonia usa [tuning].
library;

import '../world/npc_data.dart';
import '../world/npc_talk.dart' show NpcBalance;
import '../world/map_touch.dart' show TouchBalance;
import '../world/personal_layer.dart' show PersonalBalance;
import '../player/bestiary.dart';
import '../player/research.dart';
import '../player/song_book.dart';
import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../core/epochs.dart';
import '../core/plural.dart';
import '../crafting/crafting_data.dart';
import '../crafting/ritual_data.dart';
import '../crafting/stations.dart' show HomeData;
import '../net/signed_feed.dart';
import '../patrol/patrol_balance.dart';
import '../player/progress_balance.dart';
import '../story/forum_data.dart';
import '../world/high_tiers_driver.dart' show RumorTexts;
import '../veil/veil_data.dart';
import '../travel/notification_parser.dart';
import '../travel/travel_balance.dart';
import '../core/weather.dart';
import '../world/steps.dart';
import '../world/street_life_balance.dart';
import '../story/mentor_script.dart';
import '../ui/menu/phone_apps.dart';
import 'balance_version.dart';
import 'climate_catalog.dart';
import 'field_data.dart';
import 'tuning_data.dart';
import '../capture/sky_rules.dart' show SkyBalance;
import '../story/weekly.dart' show WeeklyBalance;

class Recipe {
  const Recipe({
    required this.id,
    required this.outId,
    required this.outQty,
    required this.inputs,
    this.anyOf = const {},
    this.bench = false,
    this.worldStation,
    this.discovery = Discovery.start,
    this.page,
    this.needs = const Needs(),
    this.hint = '',
  });

  final String id;
  final String outId;
  final int outQty;

  /// Ingredientes `item -> quantidade`, sem a Essência de qualquer tipo.
  final Map<String, int> inputs;

  /// Quantos de cada grupo, de qualquer tipo, a receita pede (`any:essence`, `any:dust`, `any:trait`), misturados ou não.
  final Map<String, int> anyOf;

  /// Quantas Essências de qualquer tipo a receita pede (`any:essence`).
  int get anyEssence => anyOf['essence'] ?? 0;

  /// Feita na Bancada de casa (`station: bench`); senão, no improviso, em qualquer lugar.
  final bool bench;

  /// Só numa estação do mundo deste tipo (`still`, `sigil`, `workshop`, `sanctuary`), ou `null` (1.0).
  final String? worldStation;

  /// Como entra no grimório; sem o campo, a receita é de começo (as da 0.23 e antes).
  final Discovery discovery;

  /// A página de grimório que ensina a receita (`discovery: page`).
  final String? page;

  /// A condição do momento e do lugar.
  final Needs needs;

  /// A pista da silhueta no grimório e no Experimentar.
  final String hint;
}

/// Uma variante (de bioma ou Brilhante): o nome, o traço passivo (só dado por enquanto) e a cor da paleta.
class VariantInfo {
  const VariantInfo({required this.name, required this.trait, required this.tint});

  final String name;
  final String trait;

  /// A cor (0xAARRGGBB) que troca a paleta do sprite: sem arte nova.
  final int tint;
}

class GameData {
  GameData({
    required this.tuning,
    required this.sky,
    required this.weekly,
    required this.schedule,
    required this.itemNames,
    this.itemPlurals = const {},
    this.itemSinceEpoch = const {},
    this.families = const [],
    this.lore = const {},
    this.researchTolerance = 1,
    required this.startInventory,
    required this.recipes,
    this.craft = const CraftingBook(),
    this.home = const HomeData(),
    this.field = const FieldData(),
    this.songs = const SongBook([], []),
    this.mapTouch = const TouchBalance(),
    this.npc = const NpcData(),
    this.npcBalance = const NpcBalance(),
    this.mapTexts = const {},
    this.rumors = const RumorTexts(),
    required this.progress,
    required this.mentor,
    required this.forum,
    required this.street,
    required this.steps,
    required this.travel,
    required this.patrol,
    RidePatterns? ridePatterns,
    this.variants = const {},
    this.phone = const PhoneApps([]),
    RitualBook? ritual,
    this.climates = const ClimateCatalog(),
    this.climateBalance = const ClimateBalance(),
    this.personal = const PersonalBalance(),
  })  : ritual = ritual ?? RitualBook(balance: RitualBalance(const {})),
        ridePatterns = ridePatterns ?? RidePatterns.none();

  static Future<GameData> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    Future<Map<String, dynamic>> json(String name) async =>
        jsonDecode(await b.loadString('assets/data/$name.json')) as Map<String, dynamic>;
    final balanceBytes = (await b.load('assets/data/balance.json')).buffer.asUint8List();
    return GameData.fromJson(
      balance: jsonDecode(utf8.decode(balanceBytes)) as Map<String, dynamic>,
      balanceVersion: balanceVersionOf(balanceBytes),
      creatures: await json('creatures'),
      items: await json('items'),
      epochs: await loadEpochsJson(bundle: b),
      recipes: await json('recipes'),
      mentor: await json('mentor'),
      forum: await json('forum'),
      rituals: await json('rituals').catchError((_) => <String, dynamic>{}), // sem o arquivo, o ritual fica sem receitas
      ridePatterns: await json('ride_patterns').catchError((_) => <String, dynamic>{}), // sem o arquivo, a corrida vai pelos botões
      climates: await json('clima').then<Map<String, dynamic>?>((j) => j).catchError((_) => null), // sem o arquivo, os quatro climas antigos
      events: await json('eventos').then<Map<String, dynamic>?>((j) => j).catchError((_) => null),
      mapTexts: await json('mapa').catchError((_) => <String, dynamic>{}), // sem o arquivo, o toque no mapa sem textos
      npc: await json('npc').then<Map<String, dynamic>?>((j) => j).catchError((_) => null), // sem o arquivo, NPCs sem texto
      field: await json('campo').then<Map<String, dynamic>?>((j) => j).catchError((_) => null), // sem o arquivo, o mundo sem pontos
      songs: await json('cancoes').then<Map<String, dynamic>?>((j) => j).catchError((_) => null),
      fase3: await json('fase3').then<Map<String, dynamic>?>((j) => j).catchError((_) => null), // sem o arquivo, o jogo sem o fim de jogo
      home: await json('home').then<Map<String, dynamic>?>((j) => j).catchError((_) => null), // sem o arquivo, a Casa sem estações
    )..remember();
  }

  factory GameData.fromJson({
    required Map<String, dynamic> balance,
    required String balanceVersion,
    required Map<String, dynamic> creatures,
    required Map<String, dynamic> items,
    required Map<String, dynamic> epochs,
    required Map<String, dynamic> recipes,
    required Map<String, dynamic> mentor,
    required Map<String, dynamic> forum,
    Map<String, dynamic>? rituals,
    Map<String, dynamic>? ridePatterns,
    Map<String, dynamic>? climates,
    Map<String, dynamic>? events,
    Map<String, dynamic>? mapTexts,
    Map<String, dynamic>? npc,
    Map<String, dynamic>? home,
    Map<String, dynamic>? field,
    Map<String, dynamic>? songs,
    Map<String, dynamic>? fase3,
  }) =>
      GameData(
        home: HomeData.fromJson(home),
        field: FieldData.fromJson(field),
        songs: songs == null ? const SongBook([], []) : SongBook.fromJson(songs),
        mapTouch: TouchBalance.fromJson(balance['map_touch'] as Map<String, dynamic>?),
        npc: npc == null ? const NpcData() : NpcData.fromJson(npc),
        npcBalance: NpcBalance.fromJson(balance['npc'] as Map<String, dynamic>?),
        mapTexts: mapTexts ?? const {},
        rumors: RumorTexts.fromJson(forum['rumors'] as Map<String, dynamic>?),
        climates: ClimateCatalog.fromJson(climates, events),
        climateBalance: ClimateBalance.fromJson(balance['climate'] as Map<String, dynamic>?),
        ritual: RitualBook.fromJson(rituals, balance),
        mentor: MentorScript.fromJson(mentor),
        forum: ForumData.fromJson(forum),
        street: StreetLifeBalance(balance),
        phone: PhoneApps.fromBalance(balance),
        steps: StepsBalance.fromJson(balance),
        travel: TravelBalance(balance),
        patrol: PatrolBalance(balance),
        personal: PersonalBalance.fromJson(balance['personal_layer'] as Map<String, dynamic>?),
        ridePatterns: ridePatterns == null ? null : RidePatterns.fromJson(ridePatterns),
        variants: {
          for (final e in ((creatures['variants'] as Map<String, dynamic>?) ?? const {}).entries)
            e.key: VariantInfo(
              name: (e.value as Map<String, dynamic>)['name'] as String,
              trait: e.value['trait'] as String,
              tint: 0xFF000000 | int.parse((e.value['tint'] as String).substring(1), radix: 16),
            ),
        },
        families: [for (final f in (creatures['families'] as List<dynamic>?) ?? const []) FamilyDef.fromJson(f as Map<String, dynamic>)],
        lore: {for (final e in ((creatures['bestiary'] as Map<String, dynamic>?) ?? const {}).entries) e.key: SpeciesLore.fromJson(e.value as Map<String, dynamic>)},
        researchTolerance: (((balance['research'] as Map<String, dynamic>?) ?? const {})['tolerance_mult'] as num?)?.toDouble() ?? 1,
        weekly: WeeklyBalance(balance['weekly'] as Map<String, dynamic>),
        sky: SkyBalance(balance['sky'] as Map<String, dynamic>),
        tuning: TuningData.fromJson(balance: balance, balanceVersion: balanceVersion, creatures: creatures, items: items),
        progress: ProgressBalance(balance),
        schedule: EpochSchedule.fromJson(epochs),
        itemNames: {for (final i in items['items'] as List<dynamic>) (i as Map<String, dynamic>)['id'] as String: i['name'] as String},
        itemPlurals: {
          for (final i in items['items'] as List<dynamic>)
            if ((i as Map<String, dynamic>)['plural'] case final String pl) i['id'] as String: pl,
        },
        itemSinceEpoch: {
          for (final i in items['items'] as List<dynamic>)
            if ((i as Map<String, dynamic>)['since_epoch'] case final num e) i['id'] as String: e.toInt(),
        },
        startInventory: {for (final e in (balance['start_inventory'] as Map<String, dynamic>).entries) e.key: e.value as int},
        recipes: {
          for (final r in recipes['recipes'] as List<dynamic>)
            (r as Map<String, dynamic>)['id'] as String: Recipe(
              id: r['id'] as String,
              outId: (r['out'] as List<dynamic>)[0] as String,
              outQty: (r['out'] as List<dynamic>)[1] as int,
              inputs: {
                for (final i in r['in'] as List<dynamic>)
                  if (!((i as List<dynamic>)[0] as String).startsWith('any:')) i[0] as String: i[1] as int,
              },
              anyOf: {
                for (final i in r['in'] as List<dynamic>)
                  if (((i as List<dynamic>)[0] as String).startsWith('any:')) (i[0] as String).substring(4): i[1] as int,
              },
              bench: r['station'] == 'bench',
              worldStation: r['station'] == 'bench' ? null : r['station'] as String?,
              discovery: r['discovery'] == null ? Discovery.start : Discovery.values.byName(r['discovery'] as String),
              page: r['page'] as String?,
              needs: Needs.fromJson(r['needs'] as Map<String, dynamic>?, window: r['window'] as String?, bottled: r['bottled'] as List<dynamic>?),
              hint: (r['hint'] as String?) ?? '',
            ),
        },
        craft: CraftingBook.fromJson(items: items, recipes: recipes, balance: balance, fase3: fase3 == null ? null : VeilData(fase3)),
      );

  final TuningData tuning;

  /// 1.0: a lua, o signo, o tempo e Mercúrio na sintonia (`balance.json`, `sky`).
  final SkyBalance sky;

  /// 1.0: o desafio da semana (`balance.json`, `weekly`).
  final WeeklyBalance weekly;
  final EpochSchedule schedule;
  final Map<String, String> itemNames;

  /// 0.25.0: o plural dos itens que a regra do português não acerta (`plural` em `items.json`).
  final Map<String, String> itemPlurals;

  /// "1 Folha seca", "3 Folhas secas": a quantidade de um item, com o nome concordando.
  String itemCount(String id, int n) => countText(n, itemNames[id] ?? id, plural: itemPlurals[id]);

  /// A primeira época em que o item existe para o mundo (`since_epoch`): as peças do clima de épocas anteriores seguem
  /// com o fallback de antes, e o item não muda o que uma época publicada gera.
  final Map<String, int> itemSinceEpoch;
  final Map<String, int> startInventory;
  final Map<String, Recipe> recipes;

  /// Itens, páginas e tabelas do crafting da fase 1.
  final CraftingBook craft;

  /// `fase3.json` (1.0): Exposição, Fendas, Incursões, Soberanos, build, escolas, ofícios e grandes obras.
  VeilData get veil => craft.veil;

  /// 0.28.0: as estações da Casa e os textos do app (`home.json`).
  final HomeData home;

  /// `campo.json` (1.0): pontos do mundo, Constelações, estabilidade, iscas, expedições e escavação.
  final FieldData field;

  /// `cancoes.json` (1.0): as canções do instrumento adotado.
  final SongBook songs;

  /// O mapa que responde ao toque (0.24.2): os limites (`map_touch` do `balance.json`) e os textos (`mapa.json`).
  final TouchBalance mapTouch;

  /// 0.24.5: os textos e as trocas dos Outros Veilbreakers (`npc.json`) e os números da conversa (`balance.json`, `npc`).
  final NpcData npc;
  final NpcBalance npcBalance;
  final Map<String, dynamic> mapTexts;

  /// Um aviso curto do toque no mapa (`mapa.json`, `notices`).
  String notice(String id) => ((mapTexts['notices'] as Map<String, dynamic>?)?[id] as String?) ?? '';

  /// 0.27.0: os bairros de cada região (`mapa.json`, `bairros`), para o rumor da Entidade solta.
  late final Map<String, List<(String, double, double)>> bairros = {
    for (final e in ((mapTexts['bairros'] as Map<String, dynamic>?) ?? const {}).entries)
      e.key: [for (final b in e.value as List<dynamic>) ((b as List<dynamic>)[0] as String, (b[1] as num).toDouble(), (b[2] as num).toDouble())],
  };

  /// 0.27.0: os rumores da Entidade solta no fórum (`forum.json`, `rumors`).
  final RumorTexts rumors;

  /// XP, descanso, marcação e destilação do `balance.json`.
  final ProgressBalance progress;

  /// A tabela de apps do celular e o nível que libera cada um (`phone.apps` do `balance.json`).
  final PhoneApps phone;

  /// As receitas do ritual básico (`rituals.json`) e o bloco `ritual` do `balance.json`.
  final RitualBook ritual;

  /// O roteiro do mentor (chat) e os pedidos do fórum Limen.
  final MentorScript mentor;
  final ForumData forum;

  /// Comportamentos, Radar, névoa e Familiar do `balance.json`.
  final StreetLifeBalance street;

  /// Passos por Fagulha do contador opcional (`balance.json`, bloco `steps`).
  final StepsBalance steps;

  /// O Modo Viagem (`balance.json`, bloco `travel`) e os padrões das notificações de corrida (`ride_patterns.json`).
  final TravelBalance travel;

  /// A Patrulha do Véu (`balance.json`, bloco `patrol`).
  final PatrolBalance patrol;
  final RidePatterns ridePatterns;

  /// A camada pessoal de spawn (`balance.json`, bloco `personal_layer`).
  final PersonalBalance personal;

  /// As variantes: `urban`, `green`, `water`, `residential` e `shiny`.
  final Map<String, VariantInfo> variants;

  /// As famílias do Bestiário (Fagulha, Eco, Espírito), na ordem de `creatures.json`, e o texto e a pesquisa de cada espécie.
  final List<FamilyDef> families;
  final Map<String, SpeciesLore> lore;

  /// A tolerância da sintonia vezes isto para a espécie com a pesquisa no nível que libera `tolerance` (`balance.json`,
  /// `research.tolerance_mult`).
  final double researchTolerance;

  double researchToleranceMult(Map<String, BestiaryEntry> bestiary, String speciesId) {
    final l = lore[speciesId];
    return l != null && researchUnlocks(l.research, speciesId, bestiary).contains('tolerance') ? researchTolerance : 1;
  }

  /// A variante de um Eco: a Brilhante vale mais que a de bioma. `null` se é comum.
  VariantInfo? variantInfo({String? biome, bool shiny = false}) => variants[shiny ? 'shiny' : biome];

  /// O modelo do clima da época mais nova que o traz (para o HUD e a chuva, mesmo antes de a época 2 começar).
  WeatherModel? get weatherModel {
    for (final e in schedule.epochs.reversed) {
      if (e.ecoV2 != null) return e.ecoV2!.weather;
    }
    return null;
  }

  /// O lado visual dos climas (`clima.json`).
  final ClimateCatalog climates;

  /// O que vale por aparelho no clima (partículas, clarão, distância mínima do raio).
  final ClimateBalance climateBalance;

  String itemName(String id) => itemNames[id] ?? id;

  /// Guarda o catálogo do clima para o menu de debug.
  void remember() {
    if (climates.climates.isNotEmpty) ClimateCatalog.lastLoaded = climates;
  }

  /// Uma espécie de Eco (só a camada Eco) do tipo [type] (`any`: qualquer uma), escolhida por [pick] em `[0, 1)`. `null` se
  /// o jogo não tem espécie desse tipo (Elétrico, Espectral...): as peças do clima caem no fallback do dado.
  ///
  /// [epochId]: só as espécies que existem para o mundo nessa época (`since_epoch`). Sem ele, só as de sempre (as três
  /// famílias do MVP): o que uma época antiga gera não muda quando o jogo ganha espécies.
  String? ecoOfType(String type, double pick, [int? epochId]) {
    final pool = [for (final s in tuning.species) if (s.id.endsWith('.eco') && s.sinceEpoch <= (epochId ?? 0) && (type == 'any' || s.type.name == type)) s.id];
    return pool.isEmpty ? null : pool[(pick * pool.length).floor().clamp(0, pool.length - 1)];
  }

  EcoSpecies? species(String id) {
    for (final s in tuning.species) {
      if (s.id == id) return s;
    }
    return null;
  }
}
