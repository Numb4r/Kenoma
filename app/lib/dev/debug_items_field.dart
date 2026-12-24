/// Aba Jogador, o campo (1.0, M5): itens de campo, canções, o ponto mais perto e o tempo das expedições, da isca, dos vínculos e
/// das esperas. Mexem no save do mapa aberto.
library;

import '../core/tiles.dart';
import '../player/dig.dart' show kDigPoint;
import '../player/field_actions.dart' show kDwellerPoint;
import '../player/field_state.dart';
import '../player/game_state.dart';
import '../player/world_stations.dart' show kStationPrefix;
import '../ui/game/game_map_screen.dart' show liveField, liveOpenApp;
import '../ui/menu/phone_apps.dart';
import '../world/field_driver.dart';
import 'debug_env.dart';
import 'debug_registry.dart';

FieldDriver _live() => liveField() ?? (throw const DebugError('abra o mapa antes'));

const _kitKinds = {'field_tool', 'gadget', 'amulet', 'jewel', 'offering', 'lure', 'core', 'refined', 'component'};

/// Os apps que o mapa monta (os outros abrem pelo celular).
const _mapApps = [PhoneAppId.instrument, PhoneAppId.dig, PhoneAppId.expeditions, PhoneAppId.radar, PhoneAppId.routes, PhoneAppId.patrol, PhoneAppId.sky, PhoneAppId.works, PhoneAppId.veil, PhoneAppId.build, PhoneAppId.grimoire, PhoneAppId.school, PhoneAppId.fishing, PhoneAppId.settings];

/// Recua [seconds] em tudo do campo que espera: expedições, isca, canções tocadas e o dia da última oferenda.
void advanceField(GameState s, int seconds) {
  final f = s.field;
  for (final (i, e) in f.expeditions.indexed) {
    f.expeditions[i] = Expedition(uid: e.uid, biome: e.biome, fromUtc: e.fromUtc - seconds, untilUtc: e.untilUtc - seconds);
  }
  if (f.lure case final l?) f.lure = LureState(item: l.item, fromUtc: l.fromUtc - seconds);
  for (final b in f.bonds.values) {
    b.lastDay -= (seconds / 86400).ceil();
  }
  s.songs.played.updateAll((_, at) => at - seconds);
  s.changed();
}

List<DebugEntry> fieldEntries(DebugEnv env) {
  final tools = env.tools;
  return [
    DebugEntry(
      id: 'player.field_kit',
      name: 'Dar os itens de campo',
      tab: DebugTab.player,
      kind: DebugKind.action,
      touchesSave: true,
      keywords: const ['detector', 'pá', 'pincel', 'picareta', 'aparelho', 'gadget', 'amuleto', 'anel', 'oferenda', 'isca', 'núcleo', 'fóssil', 'lasca'],
      info: 'Um de cada ferramenta, aparelho, joia e Núcleo, dez de cada oferenda, isca e refinado, e as lascas dos três fósseis. Com o mapa aberto.',
      run: (c) {
        final d = _live();
        var n = 0;
        for (final i in d.data.craft.items.values) {
          final chip = i.id.endsWith('.chip');
          if (!_kitKinds.contains(i.kind) && !chip) continue;
          d.state.add(i.id, const {'offering', 'lure', 'refined', 'component'}.contains(i.kind) || chip ? 10 : 1);
          n++;
        }
        return '$n itens de campo na Bolsa';
      },
    ),
    DebugEntry(
      id: 'player.songs_learn',
      name: 'Aprender todas as canções',
      tab: DebugTab.player,
      kind: DebugKind.action,
      touchesSave: true,
      keywords: const ['ocarina', 'canção', 'música', 'grimório', 'aprender'],
      info: 'Toda canção adotada entra no grimório da ocarina. Com o mapa aberto.',
      run: (c) {
        final d = _live();
        d.state.songs.known.addAll([for (final s in d.data.songs.adopted) s.id]);
        d.state.changed();
        return 'Canções: ${[for (final s in d.data.songs.adopted) s.name].join(', ')}';
      },
    ),
    DebugEntry(
      id: 'player.field_advance',
      name: 'Avançar o tempo do campo',
      tab: DebugTab.player,
      kind: DebugKind.action,
      touchesSave: true,
      keywords: const ['expedição', 'isca', 'vínculo', 'oferenda', 'espera', 'canção', 'horas'],
      info: 'As expedições, a isca, a espera das canções e o dia da última oferenda contam como se essas horas tivessem passado. Com o mapa aberto.',
      params: const [DebugParam('h', 'horas', options: [DebugOption('1', '1 h'), DebugOption('8', '8 h'), DebugOption('24', '24 h')], fallback: '24')],
      run: (c) {
        advanceField(_live().state, c.intOf('h') * 3600);
        return '${c.intOf('h')} h a mais no campo';
      },
    ),
    DebugEntry(
      id: 'pos.field',
      name: 'Ir ao ponto de campo mais perto',
      tab: DebugTab.position,
      kind: DebugKind.action,
      keywords: const ['estação', 'morador', 'escavação', 'alambique', 'forja', 'oficina', 'santuário', 'teleporte'],
      info: 'Leva o simulador até a estação, o morador ou o ponto de escavação mais perto, a até 3 km. Com o mapa aberto.',
      params: const [
        DebugParam('kind', 'ponto', options: [
          DebugOption('bench', 'Bancada'), DebugOption('still', 'Alambique'), DebugOption('sigil', 'Forja de sigilos'), DebugOption('workshop', 'Oficina'), DebugOption('sanctuary', 'Santuário'), //
          DebugOption('dweller', 'Morador'), DebugOption('dig', 'Escavação'),
        ], fallback: 'dig'),
      ],
      run: (c) async {
        final d = _live(), k = c['kind'];
        final kind = switch (k) { 'dweller' => kDwellerPoint, 'dig' => kDigPoint, _ => '$kStationPrefix$k' };
        final p = d.near(kind, 3000, tools.clock.nowUtc).where((p) => k != 'dig' || !d.state.isDone(p.uid)).firstOrNull ?? (throw const DebugError('nenhum ponto a até 3 km'));
        final (lat, lon) = tileFractionToLatLon(p.x, p.y, biomeZoom);
        final m = p.distanceM(d.world.playerX, d.world.playerY).round();
        await tools.setUseSimulator(true);
        tools.simulator.teleport(lat, lon);
        return 'Simulador no ponto ($k, ${d.biomeOf(p)}), que estava a $m m';
      },
    ),
    DebugEntry(
      id: 'player.app',
      name: 'Abrir um app do celular',
      tab: DebugTab.player,
      kind: DebugKind.action,
      keywords: const ['app', 'celular', 'tela', 'ocarina', 'subsolo', 'expedições'],
      info: 'Abre a tela do app direto do mapa, mesmo antes do nível dele. Com o mapa aberto.',
      params: [DebugParam('id', 'app', options: [for (final id in _mapApps) DebugOption(id, phoneAppLabels[id]!)], fallback: PhoneAppId.dig)],
      run: (c) => liveOpenApp(c['id']) ? 'App aberto: ${c['id']}' : throw const DebugError('abra o mapa antes'),
    ),
  ];
}
