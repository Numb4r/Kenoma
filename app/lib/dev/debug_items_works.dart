/// Aba Jogador, as obras no mundo (0.30.0): plantar uma obra aqui sem as regras, firmar na hora, avançar o tempo das obras
/// e cortar a manutenção. Mexem no save do mapa aberto.
library;

import '../crafting/work_actions.dart';
import '../data/game_data.dart';
import '../player/game_state.dart';
import '../ui/game/game_map_screen.dart' show liveGameState, liveWorkSite;
import '../world/work_site.dart' show SiteMiss;
import 'debug_env.dart';
import 'debug_registry.dart';

GameState _live() => liveGameState() ?? (throw const DebugError('abra o mapa antes'));

/// Faz cada obra contar como se [seconds] tivessem passado: o plantio, a manutenção e o ponto de partida de cada criatura
/// recuam juntos (a manutenção também vence).
int advanceWorks(GameState s, int seconds) {
  for (final w in s.works.list) {
    w.plantedUtc -= seconds;
    w.paidUntil -= seconds;
    for (final uid in w.station.since.keys.toList()) {
      w.station.since[uid] = w.station.since[uid]! - seconds;
    }
  }
  s.changed();
  return s.works.list.length;
}

List<DebugEntry> worksEntries(DebugEnv env) {
  final tools = env.tools;
  return [
    DebugEntry(
      id: 'player.work_here',
      name: 'Plantar uma obra aqui',
      tab: DebugTab.player,
      kind: DebugKind.action,
      touchesSave: true,
      keywords: const ['obra', 'horta', 'mina', 'forja', 'observatório', 'plantar'],
      info: 'Planta a obra onde o Conjurador está, sem nível, limite, kit, lugar nem distância (vai para o ponto aberto mais perto em que cabe, se houver). Com o mapa aberto.',
      params: const [
        DebugParam('kind', 'obra', options: [DebugOption('garden', 'Horta'), DebugOption('mine', 'Mina'), DebugOption('forge', 'Forja'), DebugOption('observatory', 'Observatório'), DebugOption('shrine', 'Santuário'), DebugOption('dam', 'Represa'), DebugOption('antenna', 'Antena'), DebugOption('weather', 'Estação meteorológica')], fallback: 'garden'),
      ],
      run: (c) async {
        final s = _live();
        final data = await GameData.load();
        final def = data.home.works.byId(c['kind']) ?? (throw const DebugError('obra desconhecida'));
        final site = liveWorkSite(def) ?? (throw const DebugError('sem posição no mapa'));
        final r = plantWork(s, data, def.kit, (miss: SiteMiss.ok, x: site.x, y: site.y), site.biome, tools.clock.nowUtc, ignoreRules: true);
        return 'Obra plantada: ${def.name} (${site.biome ?? 'sem bioma'}${site.miss == SiteMiss.ok ? '' : ', lugar que as regras recusariam: ${site.miss.name}'}), obra ${r.work!.uid}';
      },
    ),
    DebugEntry(
      id: 'player.work_kits',
      name: 'Dar os quatro kits de obra',
      tab: DebugTab.player,
      kind: DebugKind.action,
      touchesSave: true,
      keywords: const ['obra', 'kit', 'horta', 'mina', 'forja', 'observatório', 'dar'],
      info: 'Um kit de cada obra na Bolsa, para plantar pelo app Obras com as regras de verdade. Com o mapa aberto.',
      run: (c) async {
        final s = _live();
        final data = await GameData.load();
        for (final d in data.home.works.list) {
          s.add(d.kit, 1);
        }
        return 'Quatro kits na Bolsa';
      },
    ),
    DebugEntry(
      id: 'player.work_firm',
      name: 'Firmar as obras agora',
      tab: DebugTab.player,
      kind: DebugKind.action,
      touchesSave: true,
      keywords: const ['obra', 'firmar', 'canteiro', '24 h'],
      info: 'Toda obra em canteiro fica firmada agora, com o efeito no mapa já crescido, e a manutenção paga por um dia. Com o mapa aberto.',
      run: (c) {
        final s = _live();
        final b = s.balance.home.works, now = tools.clock.nowUtc;
        var n = 0;
        for (final w in s.works.standing) {
          if (w.firm(b, now) && w.activeS(b, now) >= b.growS) continue;
          final shift = w.firmAt(b) + b.growS - now;
          w.plantedUtc -= shift;
          for (final uid in w.station.since.keys.toList()) {
            w.station.since[uid] = w.station.since[uid]! - shift;
          }
          w.paidUntil = now + b.dayS;
          w.pausedS = 0;
          n++;
        }
        s.changed();
        return '$n ${n == 1 ? 'obra firmada' : 'obras firmadas'}';
      },
    ),
    DebugEntry(
      id: 'player.work_advance',
      name: 'Avançar o tempo das obras',
      tab: DebugTab.player,
      kind: DebugKind.action,
      touchesSave: true,
      keywords: const ['obra', 'tempo', 'produção', 'horas', 'manutenção'],
      info: 'Cada obra conta como se essas horas tivessem passado: o canteiro, a produção e a manutenção (que pode vencer). Com o mapa aberto.',
      params: const [DebugParam('h', 'horas', options: [DebugOption('1', '1 h'), DebugOption('6', '6 h'), DebugOption('24', '24 h'), DebugOption('72', '3 dias'), DebugOption('168', '7 dias')], fallback: '6')],
      run: (c) {
        final n = advanceWorks(_live(), c.intOf('h') * 3600);
        return '${c.intOf('h')} h a mais para $n ${n == 1 ? 'obra' : 'obras'}';
      },
    ),
    DebugEntry(
      id: 'player.work_cut',
      name: 'Cortar a manutenção das obras',
      tab: DebugTab.player,
      kind: DebugKind.action,
      touchesSave: true,
      keywords: const ['obra', 'manutenção', 'pausar', 'esmaecer'],
      info: 'A manutenção de toda obra firmada vence agora: ela pausa e o efeito começa a esmaecer. Pagar de novo traz de volta. Com o mapa aberto.',
      run: (c) {
        final s = _live();
        final b = s.balance.home.works, now = tools.clock.nowUtc;
        var n = 0;
        for (final w in s.works.standing) {
          if (!w.firm(b, now) || w.paused(b, now)) continue;
          w.paidUntil = now - 1;
          n++;
        }
        s.changed();
        return '$n ${n == 1 ? 'obra pausada' : 'obras pausadas'}';
      },
    ),
    DebugEntry(
      id: 'player.work_clear',
      name: 'Apagar todas as obras',
      tab: DebugTab.player,
      kind: DebugKind.action,
      touchesSave: true,
      destructive: true,
      keywords: const ['obra', 'apagar', 'limpar', 'remover'],
      info: 'Tira todas as obras do save, sem devolver nada; quem trabalhava volta para a coleção. Com o mapa aberto.',
      run: (c) {
        final s = _live();
        final n = s.works.list.length;
        s.works.list.clear();
        s.changed();
        return '$n ${n == 1 ? 'obra apagada' : 'obras apagadas'}';
      },
    ),
  ];
}
