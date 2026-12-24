/// 1.0 (M5): as folhas do campo: o morador (vínculo com oferenda em dias diferentes), as expedições e a isca da casa. Os
/// textos vêm de `campo.json`; as regras, de `player/field_actions.dart`.
library;

import 'package:flutter/material.dart';

import '../../core/plural.dart';
import '../../data/game_data.dart';
import '../../player/attributes.dart' show powerOf;
import '../../player/field_actions.dart';
import '../../player/game_state.dart';
import '../../player/progression.dart' show localDay;
import '../../veil/rites.dart' show corruptPower;
import '../../world/field_driver.dart';
import '../craft/ui_art.dart';
import '../game_notice.dart';
import '../kit.dart';
import '../kit_controls.dart';
import '../menu/screen_frame.dart';
import '../tema.dart';
import 'dig_screen.dart' show itemList;

String _iconOf(String item) => 'icons/${item.replaceFirst('item.', '').replaceAll('.', '_')}';

/// A folha do morador [m] (a até 30 m).
Future<void> showDwellerSheet(BuildContext context, FieldDriver f, FieldMark m) => showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _DwellerSheet(driver: f, mark: m),
    );

class _DwellerSheet extends StatefulWidget {
  const _DwellerSheet({required this.driver, required this.mark});

  final FieldDriver driver;
  final FieldMark mark;

  @override
  State<_DwellerSheet> createState() => _DwellerSheetState();
}

class _DwellerSheetState extends State<_DwellerSheet> {
  FieldDriver get _f => widget.driver;
  GameState get _s => _f.state;
  GameData get _d => _f.data;
  String get _id => widget.mark.speciesId!;
  String get _name => _d.species(_id)?.name ?? _id;
  String _t(String k) => _d.field.text(k).replaceAll('{nome}', _name);

  void _offer(String item) {
    final now = _f.nowUtc();
    final level = _s.playerLevel.clamp(1, _s.balance.levelCapFor(_id));
    final r = offer(_s, _d, widget.mark.point, _id, item, localDay(now), now, level: level);
    if (r != OfferResult.joined) return setState(() {});
    _s.markSeen(_id);
    showGameNotice(context, _t('resident.joined'), kind: NoticeKind.success, seconds: 5);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final b = bondOf(_s, widget.mark.point), day = localDay(_f.nowUtc()), fed = b.lastDay >= day;
    final wish = dwellerWish(_d.field, widget.mark.point, _id, day);
    return SafeArea(
      child: UiFrame(
        name: 'sheet',
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: SingleChildScrollView(
          child: Column(key: const Key('dweller-sheet'), mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              SpeciesImage(sprite: null, speciesId: _id, size: 96, aura: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_name, style: KTexto.titulo),
                  const SizedBox(height: 8),
                  Text('Vínculo', style: KTexto.corpoPequeno),
                  const SizedBox(height: 4),
                  KitBar(key: const Key('dweller-bond'), fraction: b.affinity / _d.field.bondDays),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            Text(_t('resident.aff_${b.affinity.clamp(0, 5)}'), style: KTexto.corpo),
            const SizedBox(height: 8),
            if (fed)
              Text(_t('resident.fed_today'), key: const Key('dweller-fed'), style: KTexto.corpoPequeno)
            else ...[
              if (wish != null) Text(_t('resident.wants').replaceAll('{item}', _d.itemName(wish)), style: KTexto.corpoPequeno.copyWith(color: KCores.sinalCiano)),
              const SizedBox(height: 8),
              for (final o in _d.field.offerings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: KitRow(
                    key: Key('offer-$o'),
                    leading: UiIcon(_iconOf(o)),
                    title: _d.itemName(o),
                    subtitle: _s.count(o) > 0 ? 'Na Bolsa: ${_s.count(o)}' : 'Falta. Faz-se na Bancada.',
                    locked: _s.count(o) == 0,
                    selected: o == wish,
                    onTap: () => _offer(o),
                  ),
                ),
            ],
          ]),
        ),
      ),
    );
  }
}

/// O app Expedições: quem está fora, e mandar alguém a um lugar por onde o jogador já passou.
class ExpeditionsScreen extends StatefulWidget {
  const ExpeditionsScreen({required this.driver, super.key});

  final FieldDriver driver;

  @override
  State<ExpeditionsScreen> createState() => _ExpeditionsScreenState();
}

/// O lugar por extenso, com artigo ("a área verde").
const _places = {
  'urban': 'o centro urbano',
  'green': 'a área verde',
  'water': 'a beira da água',
  'residential': 'as ruas de casas',
  'lit': 'as ruas iluminadas',
  'sacred': 'os lugares sagrados',
};

class _ExpeditionsScreenState extends State<ExpeditionsScreen> {
  String? _uid, _biome;
  late int _hours = widget.driver.data.field.expeditionH.first;
  late final Set<String> _been = {for (final b in widget.driver.visitedBiomes()) if (_places.containsKey(b)) b};

  GameState get _s => widget.driver.state;
  GameData get _d => widget.driver.data;
  String _name(String uid) => _d.species(_s.creature(uid)?.speciesId ?? '')?.name ?? uid;

  void _send() {
    final r = sendExpedition(_s, _d.field, _uid!, _biome!, _hours, widget.driver.nowUtc(), places: _been);
    if (r == ExpeditionResult.ok) {
      showGameNotice(context, _d.field.text('expedition.depart').replaceAll('{nome}', _name(_uid!)).replaceAll('{lugar}', _places[_biome]!).replaceAll('{tempo}', '$_hours h'), kind: NoticeKind.success);
      return setState(() => _uid = null);
    }
    final why = switch (r) {
      ExpeditionResult.full => 'Já há ${countText(_d.field.expeditionMax, 'expedição', plural: 'expedições')} fora.',
      ExpeditionResult.unknownPlace => _d.field.text('expedition.unvisited'),
      _ => 'Essa criatura está ocupada.',
    };
    showGameNotice(context, why, kind: NoticeKind.alert);
  }

  void _receive(String uid, String biome) {
    final c = _s.creature(uid), name = _name(uid);
    final loot = receiveExpedition(_s, _d, uid, widget.driver.nowUtc(), power: c == null ? 0 : (powerOf(c, _d) * corruptPower(_s, _d.veil, uid)).round());
    if (loot == null) return;
    showGameNotice(context, _d.field.text('expedition.back').replaceAll('{nome}', name).replaceAll('{lugar}', _places[biome] ?? 'longe').replaceAll('{itens}', itemList(_d, loot)), kind: NoticeKind.collect, seconds: 5);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _s,
        builder: (context, _) {
          final now = widget.driver.nowUtc(), f = _d.field;
          final free = [for (final c in _s.collection) if (!_s.inCircle(c.uid) && !_s.busy(c.uid)) c];
          final full = _s.field.expeditions.length >= f.expeditionMax;
          return ScreenFrame(title: 'Expedições', children: [
            for (final e in _s.field.expeditions)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: KitRow(
                  key: Key('expedition-${e.uid}'),
                  leading: SpeciesImage(sprite: null, speciesId: _s.creature(e.uid)?.speciesId, size: 48),
                  title: '${_name(e.uid)}: ${_places[e.biome] ?? 'longe'}',
                  subtitle: now >= e.untilUtc ? 'Voltou. Toque para receber.' : f.text('expedition.way').replaceAll('{nome}', _name(e.uid)).replaceAll('{tempo}', spanText(e.untilUtc - now)),
                  selected: now >= e.untilUtc,
                  onTap: now >= e.untilUtc ? () => _receive(e.uid, e.biome) : null,
                ),
              ),
            if (full)
              Text('Todas as trilhas estão tomadas. Espere alguém voltar.', style: KTexto.corpoPequeno)
            else if (free.isEmpty)
              const KitState(KitStateKind.empty, text: 'Ninguém livre: quem está no Círculo, em casa ou numa obra não sai em expedição.')
            else if (_been.isEmpty)
              KitState(KitStateKind.empty, text: f.text('expedition.unvisited'))
            else ...[
              const SectionTitle('Aonde'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final b in _been) KitButton(key: Key('expedition-place-$b'), label: _places[b]!.substring(_places[b]!.indexOf(' ') + 1), primary: b == _biome, onTap: () => setState(() => _biome = b)),
              ]),
              const SectionTitle('Por quanto tempo'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final h in f.expeditionH) KitButton(key: Key('expedition-h-$h'), label: '$h h', primary: h == _hours, onTap: () => setState(() => _hours = h)),
              ]),
              const SectionTitle('Quem'),
              for (final c in free.reversed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: KitRow(
                    key: Key('expedition-pick-${c.uid}'),
                    leading: SpeciesImage(sprite: null, speciesId: c.speciesId, variant: c.variant, size: 48),
                    title: _name(c.uid),
                    subtitle: 'Nível ${c.level} · Poder ${(powerOf(c, _d) * corruptPower(_s, _d.veil, c.uid)).round()}',
                    selected: c.uid == _uid,
                    onTap: () => setState(() => _uid = c.uid),
                  ),
                ),
              const SizedBox(height: 8),
              KitButton(key: const Key('expedition-send'), label: 'Mandar', primary: true, expand: true, onTap: _uid == null || _biome == null ? null : _send),
            ],
          ]);
        },
      );
}

/// A isca da casa (dentro do app Casa, com o jogador nela).
class LurePanel extends StatelessWidget {
  const LurePanel({required this.driver, required this.playerKey, required this.night, required this.inside, required this.onVisit, super.key});

  final FieldDriver driver;
  final int playerKey;

  /// É noite na casa neste instante.
  final bool Function(int t) night;
  final bool inside;

  /// Abre o encontro com quem chegou.
  final void Function(LureVisitor v) onVisit;

  @override
  Widget build(BuildContext context) {
    final s = driver.state, d = driver.data, f = d.field, now = driver.nowUtc();
    final l = s.field.lure, def = l == null ? null : f.lure(l.item);
    final here = lureVisitors(s, d, playerKey, now, night: night);
    final left = l == null || def == null ? 0 : l.fromUtc + def.hours * 3600 - now;
    final arrived = here.length == 1 ? f.text('lure.arrived_one') : fillText(f.text('lure.arrived'), {'n': here.length});
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionTitle('Isca'),
      if (def != null)
        Text(
          here.isNotEmpty ? arrived : left > 0 ? f.text(def.nightOnly ? 'lure.armed_vigil' : 'lure.armed').replaceAll('{tempo}', spanText(left)) : f.text('lure.none'),
          key: const Key('lure-state'),
          style: KTexto.corpoPequeno,
        ),
      const SizedBox(height: 6),
      for (final v in here)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: KitRow(
            key: Key('lure-visitor-${v.uid}'),
            leading: SpeciesImage(sprite: null, speciesId: v.speciesId, size: 48),
            title: '${d.species(v.speciesId)?.name}, nível ${v.level}',
            subtitle: inside ? 'Toque para sintonizar.' : 'Está em casa. Volte para sintonizar.',
            onTap: inside ? () => onVisit(v) : null,
          ),
        ),
      if (inside && left <= 0)
        for (final k in f.lures)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: KitRow(
              key: Key('lure-arm-${k.item}'),
              leading: UiIcon(_iconOf(k.item)),
              title: d.itemName(k.item),
              subtitle: s.count(k.item) > 0 ? 'Armar por ${k.hours} h${k.nightOnly ? ', só à noite' : ''} · decoração +${decorPct(s, d)}%' : 'Falta. Faz-se na Bancada.',
              locked: s.count(k.item) == 0,
              onTap: () => setLure(s, f, k.item, now),
            ),
          ),
    ]);
  }
}
