/// Migrações do save: cada `schema_version` tem uma função pura para a seguinte (docs/fase0-spec.md, seção 10).
/// Campos desconhecidos passam intactos.
library;

import '../player/game_state.dart' show kVisitedCellsKey, saveSchemaVersion;

typedef _Step = Map<String, dynamic> Function(Map<String, dynamic>);

final Map<int, _Step> _steps = {1: _v1ToV2, 2: _v2ToV3, 3: _v3ToV4, 4: _v4ToV5, 5: _v5ToV6, 6: _v6ToV7, 7: _v7ToV8, 8: _v8ToV9, 9: _v9ToV10, 10: _v10ToV11, 11: _v11ToV12, 12: _v12ToV13, 13: _v13ToV14, 14: _v14ToV15, 15: _v15ToV16, 16: _v16ToV17, 17: _v17ToV18, 18: _v18ToV19, 19: _v19ToV20, 20: _v20ToV21};

/// Leva [json] ao schema atual. Um save de versão futura passa sem mudar.
Map<String, dynamic> migrateSave(Map<String, dynamic> json) {
  var out = {...json};
  var version = (out['schema_version'] as int?) ?? 1;
  while (version < saveSchemaVersion) {
    out = _steps[version]!(out);
    version++;
    out['schema_version'] = version;
  }
  return out;
}

/// v1 tinha só `player_level` (o nível do debug, porque ainda não havia progressão). Na v2 o nível real vem
/// de `player` (começa no 1) e o do debug vira `level_override`; criaturas já capturadas entram no bestiário.
Map<String, dynamic> _v1ToV2(Map<String, dynamic> j) {
  final out = {...j};
  final old = out.remove('player_level') as int?;
  if (old != null && old > 1) out['level_override'] = old;
  out['player'] = <String, dynamic>{'level': 1, 'xp': 0, 'banked_xp': 0};
  out['circle'] = <String>[];
  out['marks'] = <Map<String, dynamic>>[];
  final bestiary = <String, dynamic>{};
  for (final c in (out['collection'] as List<dynamic>?) ?? const []) {
    bestiary[(c as Map<String, dynamic>)['species'] as String] = {'seen': true, 'captured': true};
  }
  out['bestiary'] = bestiary;
  return out;
}

/// v2 não tinha o bloco `story` (eventos de jogo, chat com o mentor e diárias do fórum): entra vazio, e o tutorial do
/// mentor começa na próxima sessão. Todo o resto do save passa intacto.
Map<String, dynamic> _v2ToV3(Map<String, dynamic> j) {
  final out = {...j};
  out['story'] ??= <String, dynamic>{
    'events': <String, dynamic>{},
    'chat': <String, dynamic>{'delivered': <dynamic>[], 'read': 0, 'wait_s': 0},
    'daily': <String, dynamic>{'day': null, 'rerolls': 0, 'quests': <dynamic>[]},
  };
  return out;
}

/// v3 não tinha a névoa de guerra nem o Radar, e as criaturas não tinham variante: entram vazios (o mapa começa
/// encoberto e o Radar pronto). As criaturas capturadas antes seguem sem variante. Todo o resto passa intacto.
Map<String, dynamic> _v3ToV4(Map<String, dynamic> j) {
  final out = {...j};
  out['fog'] ??= <String, dynamic>{'cells': <String, dynamic>{}, 'debug': <String, dynamic>{}};
  out['radar'] ??= <String, dynamic>{'last_utc': 0, 'revealed': <String, dynamic>{}};
  return out;
}

/// v4 não tinha o bloco `conjurer`: a escola entra vazia (quem já passou do nível 3 recebe os testes na próxima abertura) e os
/// pontos de talento ganhos saem do nível atual, um por nível já subido. Todo o resto passa intacto.
Map<String, dynamic> _v4ToV5(Map<String, dynamic> j) {
  final out = {...j};
  final level = ((out['player'] as Map<String, dynamic>?)?['level'] as int?) ?? 1;
  out['conjurer'] ??= <String, dynamic>{
    'tests_offered': false,
    'test_scores': <String, dynamic>{},
    'talent_earned': level - 1,
    'talent_spent': 0,
    'ritual_research': <String, dynamic>{},
    'days_played': <dynamic>[],
    'fusions': 0,
  };
  return out;
}

/// v5 tinha a névoa de guerra (`fog`), que saiu do jogo. Antes de apagá-la, as células por onde o jogador passou viram
/// `celulas_visitadas`, uma lista de pares z17: cada chave `"x,y"` de `fog.cells` já é o tile z17 (um bloco de 8 × 8
/// células z20), e só os blocos com alguma célula marcada contam. O conjunto `fog.debug` (o caminho do simulador) não
/// entra. Todo o resto passa intacto.
Map<String, dynamic> _v5ToV6(Map<String, dynamic> j) {
  final out = {...j};
  final fog = out.remove('fog') as Map<String, dynamic>?;
  if (out[kVisitedCellsKey] != null) return out;
  final cells = <List<int>>[];
  for (final e in ((fog?['cells'] as Map<String, dynamic>?) ?? const {}).entries) {
    final parts = e.key.split(',');
    final x = parts.length == 2 ? int.tryParse(parts[0]) : null, y = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (x == null || y == null || (e.value as num).toInt() == 0) continue;
    cells.add([x, y]);
  }
  cells.sort((a, b) => a[0] != b[0] ? a[0] - b[0] : a[1] - b[1]);
  out[kVisitedCellsKey] = cells;
  return out;
}

/// v6 guardava no bestiário só `seen` e `captured`. A pesquisa (0.20.0) conta as capturas: cada espécie já capturada entra
/// com as que estão na coleção agora (pelo menos uma; as que viraram Essência ou Espírito não dá para recontar). A hora,
/// o clima e os biomas dos encontros antigos não foram guardados: essas tarefas começam do zero. As Fagulhas que estão na
/// Bolsa entram como coletadas. O resto passa intacto.
Map<String, dynamic> _v6ToV7(Map<String, dynamic> j) {
  final out = {...j};
  final owned = <String, int>{};
  for (final c in (out['collection'] as List<dynamic>?) ?? const []) {
    final m = c as Map<String, dynamic>;
    if (m['debug'] == true) continue;
    final id = m['species'] as String;
    for (final k in [id, if (m['variant'] != null) '$id@${m['variant']}', if (m['shiny'] == true) '$id@shiny']) {
      owned[k] = (owned[k] ?? 0) + 1;
    }
  }
  // As Fagulhas também entram no Bestiário: as que estão na Bolsa contam como coletadas.
  final dust = {
    for (final e in ((out['inventory'] as Map<String, dynamic>?) ?? const {}).entries)
      if (e.key.startsWith('item.dust.') && (e.value as int) > 0) e.key: <String, dynamic>{'seen': true, 'captured': true, 'captures': e.value},
  };
  out['bestiary'] = {
    ...dust,
    for (final e in ((out['bestiary'] as Map<String, dynamic>?) ?? const {}).entries)
      e.key: (e.value as Map<String, dynamic>)['captured'] == true && (e.value as Map<String, dynamic>)['captures'] == null
          ? {...e.value as Map<String, dynamic>, 'captures': (owned[e.key] ?? 0) < 1 ? 1 : owned[e.key]}
          : e.value,
  };
  return out;
}

/// v7 guardava uma forma marcada no Bestiário (`bestiary_pin`). A 0.20.1 marca até 3 (`bestiary_pins`). As builds da camada
/// pessoal e a origem dos spawns são campos novos, opcionais: ficam vazios. O resto passa intacto.
Map<String, dynamic> _v7ToV8(Map<String, dynamic> j) {
  final out = {...j};
  final pin = out.remove('bestiary_pin');
  if (pin is String) out['bestiary_pins'] = [pin];
  return out;
}

/// v8 guardava no Bestiário o clima de cada avistamento com os ids de antes da época 12. A Chuva Carmim e a Garoa
/// Prismática deixaram de ser climas (0.21.0): viram a Lua Carmim e o Prisma do Véu tingindo a chuva e a garoa. A marca
/// antiga vira as duas novas (o evento e o clima embaixo), e a pesquisa que pedia a Chuva Carmim passa a pedir a Lua Carmim.
/// Os outros eventos mantiveram o id. O resto passa intacto.
Map<String, dynamic> _v8ToV9(Map<String, dynamic> j) {
  const moved = {
    'climate:crimson_rain': ['climate:crimson_moon', 'climate:rain'],
    'climate:prismatic_drizzle': ['climate:veil_prism', 'climate:drizzle'],
  };
  final out = {...j};
  final b = out['bestiary'] as Map<String, dynamic>?;
  if (b == null) return out;
  out['bestiary'] = {
    for (final e in b.entries)
      e.key: () {
        final m = e.value as Map<String, dynamic>;
        final when = (m['when'] as List<dynamic>?)?.cast<String>();
        if (when == null || !when.any(moved.containsKey)) return m;
        return {...m, 'when': ({for (final w in when) ...moved[w] ?? [w]}.toList()..sort())};
      }(),
  };
  return out;
}

/// v9 não tinha qualidade nem o bloco `crafting` (docs/GDD.md, "Regras da fase 1"). As pilhas antigas usam o id puro, que
/// já é a pilha comum: todo material antigo vira comum sem mudar uma chave. O bloco entra vazio: nenhum recipiente, as
/// receitas de começo (`discovery: start`) valem sem estar na lista, nada equipado (bolsa de 40 e cinto de 3 da base).
Map<String, dynamic> _v9ToV10(Map<String, dynamic> j) {
  final out = {...j};
  out['crafting'] ??= <String, dynamic>{'vessels': <dynamic>[], 'known': <dynamic>[], 'pages': <dynamic>[], 'pins': <dynamic>[], 'equipped': <String, dynamic>{}, 'looks': <String, dynamic>{}, 'hidden': <dynamic>[], 'next_uid': 1};
  return out;
}

/// As receitas da Bancada que todo save até a 0.24.0 conhecia de começo. Na 0.24.1 elas passam a ser descobertas por
/// experimento num jogo novo (só garrafa de vidro, frasco escuro e selo simples vêm sabidas); quem já jogava não perde nada.
const kRecipesKnownBefore0241 = [
  'recipe.seal.reinforced', 'recipe.tonic.focus', 'recipe.dew_prism', //
  'recipe.seal.fire', 'recipe.seal.plant', 'recipe.seal.water', 'recipe.seal.earth', 'recipe.seal.electric', 'recipe.seal.metal',
  'recipe.seal.light', 'recipe.seal.shadow', 'recipe.seal.spectral', 'recipe.seal.digital', 'recipe.seal.fae', 'recipe.seal.draconic',
];

/// v10 não tinha a quest que ensina o crafting: ela entra desligada (liga na próxima Sucata, e os passos já feitos contam).
/// As receitas antigas da Bancada viram conhecidas no save, porque deixaram de ser de começo.
Map<String, dynamic> _v10ToV11(Map<String, dynamic> j) {
  final out = {...j};
  final c = {...?(out['crafting'] as Map<String, dynamic>?)};
  c['known'] = ({...((c['known'] as List<dynamic>?) ?? const []).cast<String>(), ...kRecipesKnownBefore0241}.toList()..sort());
  c['tutorial'] ??= 'off';
  c['tutorial_steps'] ??= 0;
  c['gift'] ??= false;
  out['crafting'] = c;
  return out;
}

/// v11 não tinha o mapa que responde ao toque (0.24.2): o bloco `touches` entra vazio (nada rendeu hoje ainda).
Map<String, dynamic> _v11ToV12(Map<String, dynamic> j) {
  final out = {...j};
  out['touches'] ??= <String, dynamic>{'day': 0, 'counts': <String, dynamic>{}, 'used': <dynamic>[]};
  return out;
}

/// v12 não tinha os Outros Veilbreakers (0.24.5): o bloco `npcs` entra vazio (nenhuma troca, nenhuma relação).
Map<String, dynamic> _v12ToV13(Map<String, dynamic> j) {
  final out = {...j};
  out['npcs'] ??= <String, dynamic>{'day': 0, 'traded': <dynamic>[], 'rel': <String, dynamic>{}};
  return out;
}

/// v13 guardava nos Ajustes a época em teste (`dev_test_epoch`) e a seção Desenvolvedor (`dev_options`) da 0.24.3. Na 0.25.2
/// (modo de desenvolvimento, GDD rev 368) há uma época só, sempre ativa: os dois campos saem. O resto passa intacto.
Map<String, dynamic> _v13ToV14(Map<String, dynamic> j) {
  final settings = j['settings'];
  return {
    ...j,
    if (settings is Map) 'settings': <String, dynamic>{for (final e in settings.entries) if (e.key != 'dev_test_epoch' && e.key != 'dev_options') e.key as String: e.value},
  };
}

/// v14 não tinha a última posição do mapa (0.26.4, `map_last_cell`): ela não entra (a primeira abertura usa o centro de
/// sempre, como antes). O resto passa intacto.
Map<String, dynamic> _v14ToV15(Map<String, dynamic> j) => {...j};

/// v15 não tinha a Casa (0.28.0): sem `home` nem `home_cell`, o jogo abre sem casa, com o Armazém e as estações vazios. O
/// resto passa intacto.
Map<String, dynamic> _v15ToV16(Map<String, dynamic> j) => {...j};

/// v16 (0.28.0) instalava os móveis do Armazém (`home.furniture`, item -> quantos). Na 0.29.0 eles são peças colocadas no
/// lote: voltam para o Armazém como itens, e o jogador os coloca. O lote em si entra vazio (o inicial vem ao abrir a casa).
Map<String, dynamic> _v16ToV17(Map<String, dynamic> j) {
  final home = j['home'];
  if (home is! Map || home['furniture'] is! Map) return {...j};
  final storage = <String, dynamic>{...?(home['storage'] as Map?)?.cast<String, dynamic>()};
  for (final e in (home['furniture'] as Map).entries) {
    storage[e.key as String] = ((storage[e.key] as int?) ?? 0) + (e.value as int);
  }
  return {
    ...j,
    'home': <String, dynamic>{for (final e in home.entries) if (e.key != 'furniture') e.key as String: e.value, 'storage': storage},
  };
}

/// v17 não tinha as obras no mundo (0.30.0): sem `works` nem `works_at`, o jogo abre sem obra. O resto passa intacto.
Map<String, dynamic> _v17ToV18(Map<String, dynamic> j) => {...j};

/// v18 não tinha as canções, a estabilidade, as Constelações, os vínculos, a isca nem as expedições (1.0): tudo entra vazio, e
/// cada criatura começa sem grau de estabilidade. O resto passa intacto.
Map<String, dynamic> _v18ToV19(Map<String, dynamic> j) => {...j};

/// 1.0 (M6): o fim de jogo (`veil`, e `veil_at` só no aparelho). Um save antigo abre com tudo vazio.
Map<String, dynamic> _v19ToV20(Map<String, dynamic> j) => {...j};

/// v20 não tinha o desafio da semana (1.0, `story.weekly`): ele entra vazio e o primeiro sai na abertura.
Map<String, dynamic> _v20ToV21(Map<String, dynamic> j) => {...j};
