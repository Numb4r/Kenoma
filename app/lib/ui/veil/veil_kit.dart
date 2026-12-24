/// 1.0 (M6): as peças que as telas do Véu repetem: a folha do kit, a lista do que um rito pede e o ícone de um item.
library;

import 'package:flutter/material.dart';

import '../../crafting/grimoire.dart' show anyGroupIds;
import '../../data/game_data.dart';
import '../../player/game_state.dart';
import '../../veil/rites.dart' show haveOf;
import '../craft/ui_art.dart';
import '../pressable.dart';
import '../tema.dart';

String itemIcon(String id) => 'icons/${id.replaceFirst('item.', '').replaceAll('.', '_')}';

/// Uma folha de baixo com a moldura do kit.
Future<T?> showKitSheet<T>(BuildContext context, {required WidgetBuilder builder, Key? key}) => showModalBottomSheet<T>(
      context: context,
      sheetAnimationStyle: sheetSlide,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: UiFrame(
          name: 'sheet',
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.78),
            child: SingleChildScrollView(key: key, child: Builder(builder: builder)),
          ),
        ),
      ),
    );

/// O nome de um item ou de um grupo (`any:essence`) numa lista de custo.
String costName(GameData data, String id) => !id.startsWith('any:')
    ? data.itemName(id)
    : switch (id.substring(4)) {
        'essence' => 'Essência de qualquer tipo',
        final g => 'Qualquer ${data.itemName(anyGroupIds(g, data.craft).firstOrNull ?? g)}',
      };

/// O que um rito pede e quanto o jogador tem. Falta se lê pelo número e pela palavra, não só pela cor.
class CostList extends StatelessWidget {
  const CostList({required this.cost, required this.state, required this.data, super.key});

  final Map<String, int> cost;
  final GameState state;
  final GameData data;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final e in cost.entries)
          () {
            final have = haveOf(state, data.craft, e.key), ok = have >= e.value;
            return Padding(
              key: Key('cost-${e.key}'),
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(children: [
                ItemIcon(itemId: e.key, name: costName(data, e.key), tint: itemTint(data.craft, e.key), size: 24),
                const SizedBox(width: 8),
                Expanded(child: Text(costName(data, e.key), style: KTexto.corpo)),
                Text(ok ? '$have/${e.value}' : 'faltam ${e.value - have}', style: KTexto.corpo.copyWith(color: ok ? KCores.sinalCiano : KCores.falha)),
              ]),
            );
          }(),
      ]);
}

/// Um parágrafo de história, com o respiro de cima.
class LoreText extends StatelessWidget {
  const LoreText(this.text, {this.color = KCores.texto, super.key});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(text, style: KTexto.corpo.copyWith(color: color)));
}
