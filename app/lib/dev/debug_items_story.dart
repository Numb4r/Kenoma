/// Aba Jogador, a história do 1.0 (M7): mensagens dos atos, desafio da semana e máscara; aba Visual, os sons (M8).
library;

import '../player/game_state.dart' show kMaskSetting;
import '../ui/game/game_map_screen.dart' show liveVeil;
import '../ui/sound.dart';
import '../veil/veil_driver.dart';
import 'debug_env.dart';
import 'debug_registry.dart';

VeilDriver _live() => liveVeil() ?? (throw const DebugError('abra o mapa antes'));

List<DebugEntry> storyEntries(DebugEnv env) => [
      DebugEntry(
        id: 'player.story',
        name: 'Entregar mensagens dos atos',
        tab: DebugTab.player,
        kind: DebugKind.action,
        touchesSave: true,
        keywords: const ['história', 'ato', 'mentor', 'familiar', 'chat', 'escolha', 'final'],
        info: 'Põe no Chat as próximas mensagens dos quatro atos, na ordem, sem olhar o nível. A última é a escolha final. Com o mapa aberto.',
        params: const [DebugParam('n', 'Quantas', kind: DebugParamKind.number, min: 1, max: 60, fallback: '5')],
        run: (c) {
          final v = _live(), chat = v.state.story.chat, seen = {for (final e in chat.delivered) e.id};
          final next = [for (final m in v.data.mentor.acts) if (!seen.contains(m.id) && !const {'choice_seal', 'choice_cross', 'mask_given'}.contains(m.requires?.event)) m.id].take(c.intOf('n')).toList();
          for (final id in next) {
            v.state.deliverMessage(id, env.tools.clock.nowUtc);
          }
          return next.isEmpty ? 'Todos os atos já estão no Chat' : '${next.length} mensagens, até ${next.last}';
        },
      ),
      DebugEntry(
        id: 'player.weekly',
        name: 'Terminar o desafio da semana',
        tab: DebugTab.player,
        kind: DebugKind.action,
        touchesSave: true,
        keywords: const ['semanal', 'desafio', 'semana'],
        info: 'Deixa o desafio da semana pronto para entregar no Chat. Com o mapa aberto, do nível 3 em diante.',
        run: (c) {
          final s = _live().state, w = s.story.weekly;
          if (w.id == null) throw const DebugError('ainda não há desafio: suba ao nível 3');
          if (w.claimed) return 'O desta semana já foi entregue';
          w.progress = w.target;
          s.changed();
          return '${w.id} pronto';
        },
      ),
      DebugEntry(
        id: 'player.mask',
        name: 'Máscara sem boca',
        tab: DebugTab.player,
        kind: DebugKind.toggle,
        touchesSave: true,
        keywords: const ['aparência', 'cosmético', 'máscara'],
        info: 'Dá a máscara do nível 40 (como se a escolha final já tivesse sido feita) e veste. Desligar só tira do rosto.',
        read: () => liveVeil()?.state.masked ?? false ? 'on' : 'off',
        run: (c) {
          final s = _live().state;
          if (c.value == 'on' && !s.hasMask) s.recordEvent('choice_seal', '', 1);
          return s.setSetting(kMaskSetting, c.value == 'on');
        },
      ),
      DebugEntry(
        id: 'visual.music',
        name: 'Música',
        tab: DebugTab.visual,
        kind: DebugKind.choice,
        keywords: const ['som', 'trilha', 'áudio'],
        info: 'Troca a música do mapa até a hora ou o clima mudar. Toca no volume dos Ajustes, e só com o toque do aparelho ligado.',
        options: [for (final m in Music.values) DebugOption(m.name, m.name)],
        read: () => currentMusic?.name ?? '',
        run: (c) => setWorldSound(Music.values.byName(c.value), currentAmbience),
      ),
      DebugEntry(
        id: 'visual.ambience',
        name: 'Som ambiente',
        tab: DebugTab.visual,
        kind: DebugKind.choice,
        keywords: const ['som', 'fundo'],
        options: [for (final a in Ambience.values) DebugOption(a.name, a.name)],
        read: () => currentAmbience?.name ?? '',
        run: (c) => setWorldSound(currentMusic, Ambience.values.byName(c.value)),
      ),
      DebugEntry(
        id: 'visual.fx',
        name: 'Efeito sonoro',
        tab: DebugTab.visual,
        kind: DebugKind.choice,
        keywords: const ['som', 'toque', 'captura', 'coleta', 'trovão'],
        info: 'Toca um efeito. Cada um tem três variações, em rodízio.',
        options: [for (final f in Fx.values) DebugOption(f.name, f.name)],
        run: (c) => playFx(Fx.values.byName(c.value)),
      ),
    ];
