/// Aba Jogador e Posição, o Véu (1.0, M6): itens, Exposição, páginas, linhas, Fendas em cada estado, Incursões e Soberanos.
/// Mexem no save do mapa aberto.
library;

import '../core/astro.dart' show sunAltitudeDeg;
import '../core/tiles.dart';
import '../ui/game/game_map_screen.dart' show liveOpenApp, liveVeil;
import '../ui/menu/phone_apps.dart';
import '../veil/build.dart';
import '../veil/incursion.dart';
import '../veil/rift.dart';
import '../veil/rift_actions.dart';
import '../veil/trades.dart' show kMerchantPoint;
import '../veil/veil_driver.dart';
import '../veil/visitors.dart';
import '../world/world_points.dart';
import 'debug_env.dart';
import 'debug_registry.dart';

VeilDriver _live() => liveVeil() ?? (throw const DebugError('abra o mapa antes'));

/// Um de cada (equipamento, engaste, peça única) e muitos do que se gasta.
const _kitOne = {'rod', 'tackle', 'relic', 'jewel', 'amulet', 'gadget', 'core', 'vessel'};
const _kitMany = {'material', 'refined', 'essence', 'essence_dust', 'essence_trait', 'essence_prismatic', 'component', 'altar', 'bait', 'fish', 'offering', 'transcription', 'core_major'};

List<DebugEntry> veilEntries(DebugEnv env) {
  final tools = env.tools;

  Future<void> goTo(WorldPoint p) async {
    final (lat, lon) = tileFractionToLatLon(p.x, p.y, biomeZoom);
    await tools.setUseSimulator(true);
    tools.simulator.teleport(lat, lon);
  }

  return [
    DebugEntry(
      id: 'player.veil_kit',
      name: 'Dar os itens do Véu',
      tab: DebugTab.player,
      kind: DebugKind.action,
      touchesSave: true,
      keywords: const ['fenda', 'altar', 'vara', 'isca', 'peixe', 'minério', 'lingote', 'gema', 'relíquia', 'sentinela', 'pesca'],
      info: 'Cinquenta de cada material, refinado, Essência, altar, isca e peixe, e um de cada vara, engaste e relíquia. Com o mapa aberto.',
      run: (c) {
        final v = _live();
        var n = 0;
        final accept = v.state.accept;
        v.state.accept = null; // o kit entra inteiro, mesmo com a Bolsa cheia
        for (final i in v.data.craft.items.values) {
          final q = _kitOne.contains(i.kind) ? 1 : _kitMany.contains(i.kind) ? 50 : 0;
          if (q == 0) continue;
          v.state.add(i.id, q);
          n++;
        }
        v.state.accept = accept;
        v.refreshFx();
        return '$n itens do Véu na Bolsa';
      },
    ),
    DebugEntry(
      id: 'player.exposure',
      name: 'Exposição ao Véu',
      tab: DebugTab.player,
      kind: DebugKind.number,
      touchesSave: true,
      min: 0,
      max: 100,
      keywords: const ['costura', 'faixa', 'sussurro', 'véu'],
      info: 'Põe a Exposição neste valor. Com o mapa aberto.',
      read: () => liveVeil()?.exposure(tools.clock.nowUtc).round().toString(),
      run: (c) {
        final v = _live(), t = tools.clock.nowUtc;
        v.state.veil.exposure
          ..value = c.intOf('').toDouble()
          ..atUtc = t
          ..hushUntil = 0;
        v.state.changed();
        return 'Exposição em ${c.intOf('')}, faixa ${v.band(t)}';
      },
    ),
    DebugEntry(
      id: 'player.pages',
      name: 'Achar todas as páginas',
      tab: DebugTab.player,
      kind: DebugKind.action,
      touchesSave: true,
      keywords: const ['grimório', 'livro', 'página', 'purificação', 'magia'],
      info: 'Todas as páginas de grimório, com o que os livros completos ensinam. Com o mapa aberto.',
      run: (c) {
        final v = _live();
        v.state.veil.pages.addAll([for (final b in v.d.grimoires) for (final p in b.pages) p.id]);
        learnSpells(v.state, v.d);
        v.state.changed();
        return '${v.state.veil.pages.length} páginas, ${v.state.veil.spells.length} magias';
      },
    ),
    DebugEntry(
      id: 'player.corrupt',
      name: 'Corromper a primeira do Círculo',
      tab: DebugTab.player,
      kind: DebugKind.action,
      touchesSave: true,
      keywords: const ['corrompida', 'purificar', 'fenda'],
      info: 'A primeira criatura do Círculo fica Corrompida; usar de novo desfaz. Com o mapa aberto.',
      run: (c) {
        final v = _live(), uid = v.state.circle.firstOrNull ?? (throw const DebugError('ponha alguém no Círculo'));
        final on = v.state.veil.corrupted.add(uid);
        if (!on) v.state.veil.corrupted.remove(uid);
        v.state.changed();
        return on ? 'Corrompida' : 'Limpa';
      },
    ),
    DebugEntry(
      id: 'pos.veil',
      name: 'Ir a uma Fenda, dungeon ou veículo do Véu',
      tab: DebugTab.position,
      kind: DebugKind.action,
      keywords: const ['fenda', 'dungeon', 'incursão', 'cicatriz', 'teleporte', 'estado', 'carroça', 'funerário', 'fugitivo'],
      info: 'Leva o simulador até a Fenda no estado pedido (ou a dungeon) mais perto, a até 9 km. Se nenhuma está assim agora, adianta o relógio do jogo até a primeira. Com o mapa aberto.',
      params: [
        DebugParam('kind', 'lugar', options: [
          const DebugOption('dungeon', 'Dungeon'), const DebugOption('merchant', 'Mercador Errante'),
          const DebugOption('cart', 'Carroça de Essência'), const DebugOption('hearse', 'Carro funerário'), const DebugOption('fugitive', 'Carro fugitivo'),
          for (final s in RiftStage.values) DebugOption(s.name, 'Fenda: ${const ['nascente', 'estável', 'crescendo', 'instável', 'colapso', 'cicatriz'][s.index]}'),
        ], fallback: 'stable'),
      ],
      run: (c) async {
        final v = _live(), now = tools.clock.nowUtc;
        if (c['kind'] == 'dungeon') {
          final p = v.near(kDungeonPoint, 9000, now).firstOrNull ?? (throw const DebugError('nenhuma dungeon a até 9 km'));
          await goTo(p);
          return 'Simulador na dungeon, nível ${dungeonLevel(p)}';
        }
        if (c['kind'] == 'merchant') {
          for (var t = now; t < now + 3 * 86400; t += 3600) {
            final p = v.near(kMerchantPoint, 9000, t).firstOrNull;
            if (p == null) continue;
            if (t != now) tools.clock.setUtc(t);
            await goTo(p);
            return 'Simulador no Mercador${t == now ? '' : ', relógio ${(t - now) ~/ 3600} h à frente'}';
          }
          throw const DebugError('nenhum Mercador a até 9 km em três dias');
        }
        if (v.d.visitors['visitor.${c['kind']}'] case final def?) {
          final g = v.graph ?? (throw const DebugError('sem as ruas da região'));
          for (var t = now; t < now + 86400; t += 1800) {
            for (final p in v.near('visitor.${c['kind']}', 3000, t).take(6)) {
              final (lat, lon) = tileFractionToLatLon(p.x, p.y, biomeZoom);
              if (def.night && sunAltitudeDeg(lat, lon, t) > -6) continue;
              final plan = await planVisitor(g, p, def, mpc: v.world.metersPerCell21);
              if (plan == null) continue;
              if (t != now) tools.clock.setUtc(t);
              final at = plan.at(t + 20.0); // vinte segundos à frente dele
              final (la, lo) = tileFractionToLatLon(at.x, at.y, biomeZoom);
              await tools.setUseSimulator(true);
              tools.simulator.teleport(la, lo);
              return 'Simulador na rota (${plan.route.lengthM.round()} m), ele passa em uns 20 s';
            }
          }
          throw const DebugError('nenhum a até 3 km em um dia');
        }
        final stage = RiftStage.values.byName(c['kind']);
        for (var t = now; t < now + 15 * 86400; t += 3600) {
          for (final p in v.near(kRiftPoint, 9000, t)) {
            final r = riftAt(p, t, v.d.rift, v.d.aethyrs.length);
            if (r == null || r.stage != stage) continue;
            if (t != now) tools.clock.setUtc(t);
            await goTo(p);
            return 'Simulador na Fenda ${v.d.aethyrs[r.aethyr].name}, nível ${r.level}${t == now ? '' : ', relógio ${(t - now) ~/ 3600} h à frente'}';
          }
        }
        throw DebugError('nenhuma Fenda ${stage.name} em 15 dias');
      },
    ),
    DebugEntry(
      id: 'player.incursion',
      name: 'Entrar numa Incursão',
      tab: DebugTab.player,
      kind: DebugKind.action,
      touchesSave: true,
      keywords: const ['incursão', 'dungeon', 'fenda', 'soberano', 'guardião', 'oquor', 'nalvoth', 'carmaz', 'ixlaid', 'telocvovim', 'choronzon'],
      info: 'Começa uma Incursão de qualquer lugar, no lugar da que estiver aberta. Com um Soberano, já começa na sala dele. Abre o app Fendas. Com o mapa aberto.',
      params: const [
        DebugParam('who', 'qual', options: [
          DebugOption('dungeon', 'Dungeon urbana'), DebugOption('rift', 'Fenda comum'), DebugOption('sovereign.oquor', 'Oquor'), DebugOption('sovereign.nalvoth', 'Nalvoth'), //
          DebugOption('sovereign.carmaz', 'Carmaz'), DebugOption('sovereign.ixlaid', 'Ixlaid'), DebugOption('sovereign.telocvovim', 'Telocvovim'),
          DebugOption('sovereign.o_que_vela', 'O que Vela'), DebugOption('sovereign.choronzon', 'Choronzon'),
        ], fallback: 'dungeon'),
      ],
      run: (c) {
        final v = _live(), now = tools.clock.nowUtc, who = c['who'], sv = v.d.sovereign(who);
        if (who.startsWith('sovereign.') && sv == null) throw DebugError('sem Soberano $who');
        final aethyr = sv == null ? v.d.aethyrs.first : v.d.aethyrs.firstWhere((a) => a.type == sv.type);
        final run = IncursionRun(
          hash: now,
          origin: who == 'dungeon' ? IncursionOrigin.dungeon : IncursionOrigin.rift,
          theme: who == 'dungeon' ? v.d.theme('urban').biome : aethyr.id,
          level: 30,
          startUtc: now,
          endUtc: who == 'dungeon' ? null : now + 86400,
        )..enter();
        if (sv != null) {
          v.state.veil.sovereigns.remove(sv.id);
          while (run.room.kind != RoomKind.guardian) {
            run
              ..win(const {})
              ..go(run.room.next.first);
          }
        }
        v.state.veil.run = run;
        v.state.changed();
        liveOpenApp(PhoneAppId.veil);
        return 'Incursão: ${runName(run, v.d)}${sv == null ? '' : ', ${sv.name}${v.state.playerLevel < sv.level ? ' (só aparece do nível ${sv.level})' : ''}'}';
      },
    ),
  ];
}
