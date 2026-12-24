/// 1.0 (M7): o Atlas do Bestiário: os lugares e os Soberanos, cada um com o que é e uma dica. O que o jogador ainda não alcançou
/// fica como "???" com o nível em que aparece. Textos em `fase3.json`, `atlas`.
library;

import 'package:flutter/material.dart';

import '../../../data/game_data.dart';
import '../../../player/game_state.dart';
import '../../../veil/veil_data.dart';
import '../../kit_controls.dart';
import '../../tema.dart';
import '../../veil/sovereign_portrait.dart';
import '../phone_shell.dart';
import '../screen_frame.dart';

class AtlasView extends StatelessWidget {
  const AtlasView({required this.state, required this.data, super.key});

  final GameState state;
  final GameData data;

  @override
  Widget build(BuildContext context) => ListView(
        key: const Key('bestiary-atlas'),
        padding: const EdgeInsets.fromLTRB(KEspaco.s2, 0, KEspaco.s2, KEspaco.s4),
        children: [
          const SectionTitle('Lugares'),
          for (final a in data.veil.atlas)
            if (!a.isSovereign) _row(context, a),
          const SectionTitle('Soberanos'),
          for (final a in data.veil.atlas)
            if (a.isSovereign) _row(context, a),
        ],
      );

  Widget _row(BuildContext context, AtlasEntry a) {
    final known = state.playerLevel >= a.level;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: KitRow(
        key: Key('atlas-${a.id}'),
        title: known ? a.name : '???',
        subtitle: !known
            ? 'Aparece no nível ${a.level}.'
            : a.isSovereign && state.veil.sovereigns.containsKey(a.id)
                ? 'Contido.'
                : null,
        locked: !known,
        onTap: known ? () => Navigator.of(context).push(phoneRoute<void>(AtlasScreen(entry: a, contained: state.veil.sovereigns.containsKey(a.id)))) : null,
      ),
    );
  }
}

class AtlasScreen extends StatelessWidget {
  const AtlasScreen({required this.entry, this.contained = false, super.key});

  final AtlasEntry entry;
  final bool contained;

  @override
  Widget build(BuildContext context) => ScreenFrame(title: entry.name, children: [
        if (entry.isSovereign) Center(child: SovereignPortrait(id: entry.id, contained: contained)),
        const SizedBox(height: 8),
        Text(entry.about, key: const Key('atlas-about'), style: KTexto.corpo),
        const SectionTitle('Dica'),
        Text(entry.hint, key: const Key('atlas-hint'), style: KTexto.corpo),
      ]);
}
