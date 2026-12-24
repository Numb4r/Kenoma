/// 1.0 (M6): as magias da build ao alcance do polegar, na sintonia e no ritual. Cada uma vale uma vez por rodada; a elite mostra
/// quanto falta para carregar.
library;

import 'package:flutter/material.dart';

import '../../veil/veil_data.dart';
import '../craft/ui_art.dart';
import '../kit.dart';
import '../pressable.dart';
import '../tema.dart';

/// O caminho do ícone de uma magia, para o [UiIcon].
String spellIcon(Spell sp) => 'spells/${sp.id}';

class SpellBar extends StatelessWidget {
  const SpellBar({required this.spells, required this.used, required this.onTap, this.missing = _none, super.key});

  static int _none(Spell sp) => 0;

  final List<Spell> spells;
  final Set<String> used;
  final ValueChanged<Spell> onTap;

  /// Quantas ações faltam para carregar (só a elite).
  final int Function(Spell sp) missing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final sp in spells)
            Semantics(
              button: true,
              enabled: !used.contains(sp.id) && missing(sp) == 0,
              label: '${sp.name}. ${sp.about}',
              child: Pressable(
                key: Key('spell-${sp.id}'),
                onTap: () => onTap(sp),
                child: SizedBox(
                  width: 72,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    UiFrame(
                      name: used.contains(sp.id) || missing(sp) > 0 ? 'cell_locked' : 'cell',
                      padding: const EdgeInsets.all(2),
                      child: UiIcon(spellIcon(sp), opacity: used.contains(sp.id) || missing(sp) > 0 ? 0.35 : 1),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      used.contains(sp.id) ? 'usada' : missing(sp) > 0 ? 'faltam ${missing(sp)}' : sp.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KTexto.corpoPequeno.copyWith(fontSize: 12, height: 1.1, color: KCores.texto),
                    ),
                  ]),
                ),
              ),
            ),
        ]),
      );
}
