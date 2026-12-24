/// O Círculo (docs/fase0-spec.md, seção 6): 3 espaços ativos escolhidos da coleção. Cada criatura ativa aplica a
/// habilidade de mapa, dá bônus de tolerância se vence o tipo do alvo e ganha XP por sintonia.
library;

import '../../world/personal_layer.dart' show PersonalBalance;
import 'package:flutter/material.dart';

import '../../data/game_data.dart';
import '../../data/tuning_data.dart';
import '../../player/attributes.dart' as attr;
import '../../player/circle.dart';
import '../../player/field_actions.dart';
import '../../player/game_state.dart';
import '../../veil/school.dart' show creatureTitle;
import '../collection/collection_screen.dart';
import '../colors.dart';
import '../kit_controls.dart';
import '../pressable.dart';
import '../sprites/sprite_image.dart';
import '../tema.dart';
import '../type_label.dart';
import 'screen_frame.dart';
import '../game_notice.dart';
import 'phone_shell.dart' show phoneRoute;

/// Texto curto da habilidade de uma espécie no nível dado ("Aura +5 m").
String abilityShort(EcoSpecies sp, int level, List<(int, int)> bands, [PersonalBalance p = const PersonalBalance()]) {
  final a = sp.ability;
  if (a == null) return '';
  final v = a.bands[abilityBandIndex(level, bands).clamp(0, a.bands.length - 1)];
  return abilityLabel(a.kind, v, p);
}

class CircleScreen extends StatefulWidget {
  const CircleScreen({required this.state, required this.data, super.key});

  final GameState state;
  final GameData data;

  @override
  State<CircleScreen> createState() => _CircleScreenState();
}

class _CircleScreenState extends State<CircleScreen> {
  Map<String, EcoSprite> _sprites = {};

  @override
  void initState() {
    super.initState();
    loadSpecies(widget.data).then((m) {
      if (mounted) setState(() => _sprites = m);
    });
  }

  String _name(GameState s, CreatureInstance c) => creatureTitle(s, widget.data, c);

  /// 1.0: as Constelações: as que valem agora em cima, as descobertas com o efeito e as outras só com a pista.
  List<Widget> _constellations(GameState s) {
    final all = widget.data.field.constellations;
    final on = {for (final c in activeConstellations(s, widget.data)) c.id}, known = s.field.constellations;
    int rank(String id) => on.contains(id) ? 0 : known.contains(id) ? 1 : 2;
    final list = [...all]..sort((a, b) => rank(a.id).compareTo(rank(b.id)));
    return [
      SectionTitle('Constelações · ${known.length}/${all.length}'),
      if (!_allStars && on.isEmpty) Text('Certas combinações no Círculo acendem um desenho no céu do Véu.', style: KTexto.corpoPequeno),
      for (final c in list)
        if (_allStars || on.contains(c.id))
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: KitRow(
              key: Key('constellation-${c.id}'),
              title: known.contains(c.id) || on.contains(c.id) ? c.name : widget.data.field.text('constellation.unknown'),
              subtitle: known.contains(c.id) || on.contains(c.id) ? c.about : c.hint,
              selected: on.contains(c.id),
            ),
          ),
      const SizedBox(height: 6),
      KitButton(key: const Key('constellations-all'), label: _allStars ? 'Recolher' : 'Ver todas', onTap: () => setState(() => _allStars = !_allStars)),
      const SizedBox(height: 8),
    ];
  }

  bool _allStars = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final s = widget.state;
        final bands = widget.data.tuning.abilityBands;
        return ScreenFrame(
          title: 'Círculo',
          subtitle: 'Até 3 criaturas ativas · ${s.circle.length}/$circleSlots',
          children: [
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < circleSlots; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Pressable(
                    key: Key('circle-slot-$i'),
                    onTap: i > 0 && i < s.circle.length ? () => leadCircle(s, s.circle[i]) : null,
                    child: _Slot(creature: i < s.circle.length ? s.creature(s.circle[i]) : null, data: widget.data, sprites: _sprites, bands: bands),
                  ),
                ),
              ],
              ]),
            ),
            const SizedBox(height: 6),
            Text(companionOf(s) == null ? 'Quem estiver na frente anda ao seu lado no mapa.' : '${_name(s, companionOf(s)!)} vai na frente e anda ao seu lado: +${widget.data.field.companionPickupM.round()} m na coleta. Toque em outra para trocar.',
                key: const Key('circle-lead'), style: KTexto.corpoPequeno),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: panelBox(),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Efeito no mapa', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)),
                if (!s.circle.any((uid) => s.creature(uid) != null && widget.data.species(s.creature(uid)!.speciesId)?.ability != null))
                  const Text('Nenhuma habilidade ativa.', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
                for (final uid in s.circle)
                  if (s.creature(uid) case final c? when widget.data.species(c.speciesId)?.ability != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${widget.data.species(c.speciesId)!.name} nv ${c.level}: ${attr.abilityText(widget.data.species(c.speciesId)!.ability!, c.level, bands, widget.data.personal)}',
                        key: Key('circle-effect-${c.uid}'),
                        style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText),
                      ),
                    ),
              ]),
            ),
            ..._constellations(s),
            const SectionTitle('Coleção'),
            KitRow(key: const Key('circle-open-collection'), title: 'Ver a coleção', subtitle: 'Com poder, habilidade e traços', onTap: () => Navigator.of(context).push(phoneRoute<void>(CollectionScreen(state: s, data: widget.data)))),
            const SizedBox(height: 8),
            if (s.collection.isEmpty) const Text('Nenhuma criatura ainda.', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
            for (final c in s.collection.reversed) _Tile(creature: c, state: s, data: widget.data, sprites: _sprites, bands: bands),
          ],
        );
      },
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({required this.creature, required this.data, required this.sprites, required this.bands});

  final CreatureInstance? creature;
  final GameData data;
  final Map<String, EcoSprite> sprites;
  final List<(int, int)> bands;

  @override
  Widget build(BuildContext context) {
    final c = creature;
    final sp = c == null ? null : data.species(c.speciesId);
    return Container(
      constraints: const BoxConstraints(minHeight: 116),
      padding: const EdgeInsets.all(6),
      decoration: c == null ? cellBox() : cardBox(line: kSignal),
      child: c == null || sp == null
          ? const Center(child: Text('Vazio', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)))
          : Column(children: [
              SpeciesImage(sprite: sprites[c.speciesId], variant: c.variant, size: 56),
              Text('NV ${c.level}', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)),
              Text(abilityShort(sp, c.level, bands, data.personal), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kSignal), textAlign: TextAlign.center),
            ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.creature, required this.state, required this.data, required this.sprites, required this.bands});

  final CreatureInstance creature;
  final GameState state;
  final GameData data;
  final Map<String, EcoSprite> sprites;
  final List<(int, int)> bands;

  @override
  Widget build(BuildContext context) {
    final sp = data.species(creature.speciesId);
    final active = state.inCircle(creature.uid);
    final next = state.balance.creatureCurvePerLevel * creature.level;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!state.toggleCircle(creature.uid)) {
          final msg = state.home.holds(creature.uid) ? 'Está em casa. Traga de volta pelo app Casa.' : state.works.holds(creature.uid) ? 'Está numa obra. Tire de lá pelo app Obras.' : 'O Círculo tem 3 espaços. Tire alguém antes.';
          showGameNotice(context, msg, kind: NoticeKind.alert);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(8),
        decoration: cardBox(line: active ? kSignal : null),
        child: Row(children: [
          SpeciesImage(sprite: sprites[creature.speciesId], variant: creature.variant),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(creatureTitle(state, data, creature), style: const TextStyle(fontSize: 16, color: kText)),
              const SizedBox(height: 4),
              Text(
                'NV ${creature.level}${sp == null ? '' : ' · ${typeLabel(sp.type)}'}'
                '${creature.level >= state.balance.levelCapFor(creature.speciesId) ? '' : ' · XP ${creature.xp}/$next'}',
                style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim),
              ),
              if (sp != null) Text(abilityShort(sp, creature.level, bands, data.personal), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kSignal)),
            ]),
          ),
          Text(active ? 'Ativo' : 'Tocar', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: active ? kSignal : kDim)),
        ]),
      ),
    );
  }
}
