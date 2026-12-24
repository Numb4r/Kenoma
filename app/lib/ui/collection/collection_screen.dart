/// A Coleção: as criaturas capturadas, com poder, habilidade e traços. Desde a 0.24.0 elas não ficam na Bolsa; a tela abre
/// pelo Círculo.
library;

import 'package:flutter/material.dart';

import '../../data/game_data.dart';
import '../../core/species_ids.dart';
import '../../player/attributes.dart';
import '../../player/field_actions.dart';
import '../../player/game_state.dart';
import '../../veil/school.dart' show creatureTitle;
import '../colors.dart';
import '../game_notice.dart';
import '../kit_controls.dart';
import '../menu/phone_shell.dart';
import '../menu/screen_frame.dart' show cardBox;
import '../sprites/sprite_image.dart';
import '../tema.dart';
import '../type_label.dart';

class CollectionScreen extends StatefulWidget {
  const CollectionScreen({required this.state, required this.data, super.key});

  final GameState state;
  final GameData data;

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  final _sprites = <String, EcoSprite>{};

  @override
  void initState() {
    super.initState();
    _loadSprites();
  }

  Future<void> _loadSprites() async {
    for (final s in widget.data.tuning.species) {
      _sprites[s.id] = await EcoSprite.load(s.id);
    }
    if (mounted) setState(() {});
  }

  static String _date(int utc) {
    final t = DateTime.fromMillisecondsSinceEpoch(utc * 1000, isUtc: true).toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.day)}/${two(t.month)} ${two(t.hour)}:${two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return PhoneScreen(
      title: 'Coleção',
      child: ListenableBuilder(
          listenable: widget.state,
          builder: (context, _) {
            final s = widget.state;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Text('Grupo ${s.groupCode}', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
                const SizedBox(height: 16),
                Text('Criaturas · ${s.collection.length}', style: const TextStyle(fontSize: 16, color: kSignal)),
                const SizedBox(height: 8),
                if (s.collection.isEmpty)
                  const Text('Nenhuma ainda. Toque num Eco dentro da Aura.', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
                for (final c in s.collection.reversed) _CreatureTile(creature: c, state: s, data: widget.data, sprite: _sprites[c.speciesId], date: _date(c.capturedUtc)),
              ],
            );
          },
      ),
    );
  }
}

class _CreatureTile extends StatelessWidget {
  const _CreatureTile({required this.creature, required this.state, required this.data, required this.sprite, required this.date});

  final CreatureInstance creature;
  final GameState state;
  final GameData data;
  final EcoSprite? sprite;
  final String date;

  @override
  Widget build(BuildContext context) {
    final species = data.species(creature.speciesId);
    final variant = data.variantInfo(biome: creature.variant, shiny: creature.shiny);
    final attrs = attributesOf(creature, data);
    final spirit = tierOfId(creature.speciesId) == SpeciesTier.spirit;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: cardBox(),
      child: Row(children: [
        Container(
          width: 64,
          height: 64,
          // A aura do Espírito: o brilho suave do Véu, o único brilho permitido.
          decoration: spirit ? const BoxDecoration(gradient: RadialGradient(colors: [Color(0x669B7BFF), Color(0x009B7BFF)])) : null,
          child: sprite == null
              ? null
              : variant == null
                  ? RawImage(image: sprite!.normal, filterQuality: FilterQuality.none, fit: BoxFit.contain)
                  : ColorFiltered(
                      colorFilter: ColorFilter.mode(Color(variant.tint).withValues(alpha: 0.4), BlendMode.srcATop),
                      child: RawImage(image: sprite!.normal, filterQuality: FilterQuality.none, fit: BoxFit.contain),
                    ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(creatureTitle(state, data, creature), style: const TextStyle(fontSize: 16, color: kText)),
            if (creature.debug) Text('Debug · não conta para o progresso', key: Key('debug-${creature.uid}'), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kEssence)),
            const SizedBox(height: 4),
            Text(
              'NV ${creature.level}${species == null ? '' : ' · ${typeLabel(species.type)}'}',
              style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim),
            ),
            Text('Poder ${attrs.power}', key: Key('power-${creature.uid}'), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kEssence)),
            if (attrs.ability != null) Text('Habilidade: ${attrs.ability!}', key: Key('ability-${creature.uid}'), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kSignal)),
            Text(attrs.traitsCounter, key: Key('traits-${creature.uid}'), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)),
            for (final (i, t) in attrs.traits.indexed)
              Text('Variante ${t.name} · ${t.description}',
                  key: Key(i == 0 && creature.traits.isEmpty ? 'variant-${creature.uid}' : 'trait-${creature.uid}-${t.key}'), style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: Color(t.tint))),
            if (creature.stability > 0) Text(data.field.text('stability.${creature.stability}.name'), key: Key('stability-${creature.uid}'), style: KTexto.corpoPequeno.copyWith(color: KCores.sinalCiano)),
            if (stabilityCost(creature, data) case final cost? when !creature.debug)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: KitButton(
                  key: Key('stabilize-${creature.uid}'),
                  label: 'Estabilizar: ${state.count(cost.itemId)}/${cost.qty} ${data.itemName(cost.itemId)}',
                  onTap: state.count(cost.itemId) < cost.qty
                      ? null
                      : () {
                          if (stabilize(state, data, creature.uid)) showGameNotice(context, data.field.text('stability.${creature.stability + 1}'), kind: NoticeKind.success);
                        },
                ),
              ),
            Text('Capturado $date', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
          ]),
        ),
      ]),
    );
  }
}
