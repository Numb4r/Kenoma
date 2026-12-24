/// Aba Sistema: o desempenho (latência do toque, a simulação do tráfego), o feed de regiões e a identidade e a época (o
/// player_id, o log de versões e a cadeia de hashes que assina a história do save).
library;

import 'dart:async' show unawaited;

import 'package:flutter/material.dart' show MaterialPageRoute, Navigator;

import '../net/feed_config.dart' show kFeedBaseUrl;
import '../ui/lab/sound_lab_screen.dart';
import 'debug_env.dart';
import 'debug_registry.dart';
import 'frame_stats.dart';
import 'identity_section.dart';
import 'tap_latency.dart';

List<DebugEntry> systemEntries(DebugEnv env) {
  final tools = env.tools;
  IdentityInfo? identity;
  String? identityError;
  return [
    DebugEntry(
      id: 'system.tap_latency',
      name: 'Latência do toque',
      tab: DebugTab.system,
      kind: DebugKind.view,
      aliases: const ['perf.tap_latency'],
      keywords: const ['fps', 'sonda', 'mediana', 'toque', 'quadro', 'desempenho'],
      info: 'Do dedo encostar até o primeiro quadro pronto depois dele. A meta é 100 ms.',
      groups: () {
        final t = TapLatency.instance;
        return [
          (
            title: 'Toque',
            rows: t.samples.isEmpty
                ? [('Toques', 'nenhum medido ainda')]
                : [('Mediana', '${t.median!.toStringAsFixed(0)} ms'), ('Pior', '${t.worst!.toStringAsFixed(0)} ms'), ('Toques', '${t.samples.length}')],
          ),
        ];
      },
    ),
    DebugEntry(
      id: 'system.tap_latency_reset',
      name: 'Zerar a latência do toque',
      tab: DebugTab.system,
      kind: DebugKind.action,
      keywords: const ['latência', 'zerar', 'desempenho'],
      run: (_) {
        TapLatency.instance.clear();
        return 'Medição zerada';
      },
    ),
    DebugEntry(
      id: 'system.frames',
      name: 'Tempo dos quadros',
      tab: DebugTab.system,
      kind: DebugKind.view,
      keywords: const ['fps', 'quadro', 'jank', 'desempenho', 'raster', 'build'],
      info: 'Os últimos 7.200 quadros. Zere, jogue um minuto e volte aqui. O roteiro é docs/medicao-celular.md.',
      groups: () => [(title: 'Quadros', rows: FrameStats.instance.rows())],
    ),
    DebugEntry(
      id: 'system.frames_reset',
      name: 'Zerar o tempo dos quadros',
      tab: DebugTab.system,
      kind: DebugKind.action,
      keywords: const ['fps', 'quadro', 'zerar', 'desempenho'],
      run: (_) {
        FrameStats.instance.clear();
        return 'Quadros zerados';
      },
    ),
    DebugEntry(
      id: 'system.traffic_stats',
      name: 'Custo do mapa',
      tab: DebugTab.system,
      kind: DebugKind.view,
      keywords: const ['tráfego', 'carros', 'passantes', 'agentes', 'custo', 'desempenho'],
      groups: () => tools.trafficStats?.call() ?? [(title: 'Mapa', rows: [('Simulação', 'abra o mapa do jogo para ela começar')])],
    ),
    DebugEntry(
      id: 'system.feed_url',
      name: 'URL do feed de regiões',
      tab: DebugTab.system,
      kind: DebugKind.action,
      aliases: const ['sign.feed_url'],
      keywords: const ['regions.json', 'região', 'pacote', 'servidor local', 'adb reverse', 'url', 'assinatura'],
      info: 'Vale até fechar o app. A assinatura continua obrigatória: o servidor precisa servir regions.json e pacotes assinados.',
      params: const [DebugParam('url', 'URL base', kind: DebugParamKind.text)],
      status: () => tools.feedBaseUrl,
      run: (c) {
        if (c['url'].isEmpty) throw const DebugError('diga a URL');
        tools.setFeedBaseUrl(c['url']);
        return 'Feed em ${tools.feedBaseUrl}';
      },
      offReal: () => tools.feedBaseUrl == kFeedBaseUrl ? null : 'feed local',
      toReal: () => tools.setFeedBaseUrl(null),
    ),
    DebugEntry(
      id: 'system.identity',
      name: 'Identidade e época',
      tab: DebugTab.system,
      kind: DebugKind.view,
      aliases: const ['sign.identity'],
      keywords: const ['player_id', 'versions_seen', 'log de versões', 'época', 'fundador', 'grupo', 'seed', 'schema', 'cadeia', 'hash', 'assinatura'],
      info: 'Lido do save em disco: funciona antes de abrir o mapa. O botão de copiar leva o player_id inteiro e o log de versões.',
      load: () async {
        try {
          identity = await readIdentity(tools.clock, store: await env.openSave());
          identityError = null;
        } catch (e) {
          identityError = 'Erro: $e';
        }
      },
      groups: () => identityError != null || identity == null
          ? [(title: 'Save', rows: [('Estado', identityError ?? 'lendo...')])]
          : identity!.groups,
      copy: () => identity?.full,
      extra: (_) => IdentityDetails(info: identity),
    ),
    DebugEntry(
      id: 'system.sound_lab',
      name: 'Laboratório de som',
      tab: DebugTab.system,
      kind: DebugKind.action,
      aliases: const ['sistema.som_lab'],
      keywords: const ['som', 'áudio', 'apito', 'ocarina', 'timbre', 'canção', 'nota', 'escala', 'laboratório'],
      info: 'O apito e a ocarina nos três timbres, o controle e a pauta como no jogo, e as canções com as opções A e B (a completa toca quando a sequência fecha). No cmd: tocar <instrumento> <timbre> <nota|escala|chuva_a|chuva_a_completa|tempestade_estendida>.',
      params: [
        const DebugParam('acao', 'ação', options: [DebugOption('abrir', 'Abrir'), DebugOption('tocar', 'Tocar')], fallback: 'abrir'),
        DebugParam('inst', 'instrumento', options: [for (final i in kLabInstruments) DebugOption(i, i)], fallback: 'apito'),
        DebugParam('timbre', 'timbre', options: [for (final t in kLabTimbres) DebugOption(t, t)], fallback: 'oca'),
        const DebugParam('som', 'som', kind: DebugParamKind.text, fallback: 'escala'),
      ],
      run: (c) async {
        if (c['acao'] == 'abrir') {
          Navigator.of(c.screen).push(MaterialPageRoute<void>(builder: (_) => SoundLabScreen(instrument: c['inst'], timbre: c['timbre'])));
          return null;
        }
        // Não espera o som acabar: a canção completa passa de 15 s e o cmd responde logo.
        final book = await loadSongBook();
        final valid = {
          for (final n in book.notes) n.id,
          'escala',
          'tempestade_estendida',
          for (final song in book.songs) ...[song.key, '${song.key}_completa'],
        };
        if (!valid.contains(c['som'])) throw DebugError('som: um de ${valid.join('|')}');
        unawaited(playSoundLab(book, c['inst'], c['timbre'], c['som']));
        return 'Tocando ${c['inst']} ${c['timbre']} ${c['som']} (volume ${(soundLabVolume.value * 100).round()}%)';
      },
    ),
  ];
}
