/// 1.0 (M6): o app Linhas (GDD, "Build"): três linhas de especialização com traços, as magias, as gemas engastadas, os ofícios e
/// a Reconsagração. A build se monta em casa e fica travada na rua; quem ainda não tem casa troca quando quiser.
library;

import 'package:flutter/material.dart';

import '../../crafting/crafting_state.dart' show LoadoutSlot;
import '../../player/conjurer_balance.dart' show School;
import '../../player/game_state.dart';
import '../../veil/build.dart';
import '../../veil/veil_data.dart';
import '../../veil/veil_driver.dart';
import '../game_notice.dart';
import '../kit.dart';
import '../kit_controls.dart';
import '../menu/screen_frame.dart';
import '../tema.dart';
import 'spell_bar.dart' show spellIcon;
import 'veil_kit.dart';

/// As magias que valem no mapa, ao tocar no Conjurador.
Future<Spell?> showMapSpells(BuildContext context, VeilDriver v, List<Spell> spells) => showKitSheet<Spell>(
      context,
      builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text('Magias', style: KTexto.titulo),
        const SizedBox(height: 8),
        for (final sp in spells)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: KitRow(key: Key('map-spell-${sp.id}'), leading: UiIcon(spellIcon(sp)), title: sp.name, subtitle: '${sp.about} Exposição +${sp.exposure.round()}.', onTap: () => Navigator.of(context).pop(sp)),
          ),
      ]),
    );

/// Um traço em palavras, com o que ele faz.
String traitText(Trait t) => '${t.name}: ${effectText(t.effect, t.value)}';

class BuildScreen extends StatefulWidget {
  const BuildScreen({required this.driver, super.key});

  final VeilDriver driver;

  @override
  State<BuildScreen> createState() => _BuildScreenState();
}

class _BuildScreenState extends State<BuildScreen> {
  VeilDriver get _v => widget.driver;
  GameState get _s => _v.state;
  VeilData get _d => _v.d;

  /// A build está travada: há casa e o jogador não está nela.
  bool get _locked => _s.home.center != null && !_v.atHome;

  void _did(bool ok) {
    if (ok) setState(_v.refreshFx);
  }

  void _notHome() => showGameNotice(context, 'A build só se troca em casa.', kind: NoticeKind.alert);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _s,
        builder: (context, _) {
          final free = talentFree(_s, _d), levels = _d.integers('build', 'line_levels');
          return ScreenFrame(title: 'Linhas', children: [
            if (_locked) ...[
              KitState(KitStateKind.empty, key: const Key('build-locked'), text: 'A build está travada na rua. Em casa, você troca linhas, magias e gemas.'),
              const SizedBox(height: 8),
            ],
            Text(countPoints(free), key: const Key('build-points'), style: KTexto.corpo.copyWith(color: free > 0 ? KCores.sinalCiano : KCores.textoMudo)),
            const SizedBox(height: 8),
            if (_s.conjurer.school == null)
              Text('As linhas abrem quando você escolhe uma escola.', style: KTexto.corpo)
            else
              for (var i = 0; i < levels.length; i++) _lineRow(i, levels[i]),
            if (_s.conjurer.school != null && _s.veil.lines.every((l) => l.isEmpty)) Text(_d.text('ui', 'build.empty'), key: const Key('build-empty'), style: KTexto.corpoPequeno),
            const SectionTitle('Magias'),
            for (var i = 0; i < kSpellSlots.length; i++) _spellRow(i),
            Text('As do mapa se usam tocando no seu Conjurador.', style: KTexto.corpoPequeno),
            const SectionTitle('Gemas engastadas'),
            for (final slot in kGemSlots) _gemRow(slot),
            const SectionTitle('Ofícios'),
            for (final t in _d.trades) _tradeRow(t),
            const SectionTitle('O que tudo isso soma'),
            ..._totals(),
            if (_s.conjurer.school != null && _s.playerLevel >= _d.integer('reconsecration', 'level', 30)) ...[
              const SectionTitle('Reconsagração'),
              for (final to in School.values)
                if (to != _s.conjurer.school) _reconsecrateRow(to),
            ],
          ]);
        },
      );

  Widget _pad(Widget w) => Padding(padding: const EdgeInsets.only(bottom: 8), child: w);

  Widget _lineRow(int slot, int level) {
    final l = slot < _s.veil.lines.length ? _d.line(_s.veil.lines[slot]) : null, open = _s.playerLevel >= level;
    return _pad(KitRow(
      key: Key('line-slot-$slot'),
      leading: const UiIcon('apps/build', size: 24),
      title: !open ? 'Nível $level' : l?.name ?? 'Espaço livre',
      subtitle: !open ? 'Mais um espaço de linha.' : l == null ? 'Toque para escolher.' : 'Degrau ${lineRank(_s, l.id)} de $kLineRanks. ${l.about}',
      locked: !open,
      onTap: open ? () => _pickLine(slot, l) : null,
    ));
  }

  Future<void> _pickLine(int slot, SpecLine? now) async {
    final last = slot == _d.integers('build', 'line_levels').length - 1;
    await showKitSheet<void>(context, key: const Key('line-sheet'), builder: (context) => StatefulBuilder(builder: (context, refresh) {
          final l = slot < _s.veil.lines.length ? _d.line(_s.veil.lines[slot]) : null;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            if (l != null) ...[
              Text(l.name, style: KTexto.titulo),
              LoreText(l.about),
              LineRanks(state: _s, data: _d, line: l, onChanged: () => refresh(() => setState(_v.refreshFx))),
              const SizedBox(height: 14),
            ],
            Text(l == null ? 'Escolha uma linha' : 'Trocar por', style: KTexto.corpo),
            const SizedBox(height: 8),
            for (final x in _d.lines)
              if (x.id != l?.id && x.universal == last && (x.universal || x.school == _s.conjurer.school?.id))
                Builder(builder: (context) {
                  final why = lineBlocker(_s, _d, x, slot);
                  return _pad(KitRow(
                    key: Key('line-${x.id}'),
                    title: x.name,
                    subtitle: why == null ? x.about : '$why. ${x.about}',
                    locked: why != null || _locked,
                    onTap: why != null
                        ? null
                        : _locked
                            ? _notHome
                            : () => refresh(() => _did(setLine(_s, _d, slot, x.id))),
                  ));
                }),
          ]);
        }));
  }

  Widget _spellRow(int i) {
    final level = spellSlotLevel(_d, i), open = _s.playerLevel >= level;
    final sp = i < _s.veil.spellSlots.length ? _d.spell(_s.veil.spellSlots[i]) : null;
    const kinds = {'stabilize': 'Estabilização', 'utility': 'Utilitária', 'elite': 'Elite'};
    const uses = {'tuning': 'na sintonia', 'ritual': 'no ritual', 'map': 'no mapa'};
    return _pad(KitRow(
      key: Key('spell-slot-$i'),
      leading: sp == null ? null : UiIcon(spellIcon(sp)),
      title: open ? sp?.name ?? 'Espaço livre' : 'Nível $level',
      subtitle: '${kinds[kSpellSlots[i]]}${sp == null ? '' : ', ${uses[sp.use]}. ${sp.about}'}',
      locked: !open,
      onTap: open ? () => _pickSpell(i) : null,
    ));
  }

  Future<void> _pickSpell(int slot) async {
    final known = [for (final sp in _d.spells) if (sp.slot == kSpellSlots[slot]) sp];
    await showKitSheet<void>(context, key: const Key('spell-sheet'), builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text('Escolha a magia', style: KTexto.titulo),
          const SizedBox(height: 8),
          for (final sp in known)
            _pad(KitRow(
              key: Key('pick-${sp.id}'),
              leading: UiIcon(spellIcon(sp), opacity: _s.veil.spells.contains(sp.id) ? 1 : 0.4),
              title: sp.name,
              subtitle: _s.veil.spells.contains(sp.id) ? sp.about : sp.source != null ? 'Está num grimório.' : 'O mentor ensina no nível ${sp.level}, ou copie de uma criatura.',
              locked: !_s.veil.spells.contains(sp.id),
              onTap: !_s.veil.spells.contains(sp.id)
                  ? null
                  : _locked
                      ? _notHome
                      : () {
                          _did(setSpell(_s, _d, slot, sp.id));
                          Navigator.of(context).pop();
                        },
            )),
        ]));
  }

  Widget _gemRow(LoadoutSlot slot) {
    final gem = _d.gem(_s.veil.gems[slot.name]), worn = _s.crafting.equipped.keys.contains(slot);
    const names = {LoadoutSlot.amulet: 'Amuleto', LoadoutSlot.gadget1: 'Primeiro aparelho', LoadoutSlot.gadget2: 'Segundo aparelho'};
    return _pad(KitRow(
      key: Key('gem-${slot.name}'),
      leading: gem == null ? null : UiIcon(itemIcon(gem.id)),
      title: gem == null ? 'Engaste vazio' : _v.data.itemName(gem.id),
      subtitle: '${names[slot]}${gem == null ? '' : '. ${gem.effects.entries.map((e) => effectText(e.key, e.value)).join(', ')}'}${worn ? '' : '. Sem nada equipado aqui, a gema não vale.'}',
      onTap: _locked ? _notHome : () => _pickGem(slot),
    ));
  }

  Future<void> _pickGem(LoadoutSlot slot) async {
    final have = [for (final g in _d.gems) if (_s.count(g.id) > 0) g];
    await showKitSheet<void>(context, key: const Key('gem-sheet'), builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text('Engastar', style: KTexto.titulo),
          const SizedBox(height: 8),
          if (have.isEmpty) Text('Nenhuma gema lapidada na Bolsa. A Lapidação, no mapa, corta as brutas.', style: KTexto.corpo),
          for (final g in have)
            _pad(KitRow(
              leading: UiIcon(itemIcon(g.id)),
              title: _v.data.itemName(g.id),
              subtitle: '${g.text} ${g.effects.entries.map((e) => effectText(e.key, e.value)).join(', ')}.',
              onTap: () {
                _did(setGem(_s, _d, slot, g.id));
                Navigator.of(context).pop();
              },
            )),
          if (_s.veil.gems.containsKey(slot.name))
            KitButton(
                label: 'Tirar a gema',
                expand: true,
                onTap: () {
                  _did(setGem(_s, _d, slot, null));
                  Navigator.of(context).pop();
                }),
        ]));
  }

  Widget _tradeRow(Trade t) {
    final level = tradeLevel(_s, _d, t.id), wait = pendingProfession(_s, _d, t.id);
    final chosen = [for (final l in const [5, 10]) ?t.choices[l]!.where((p) => p.id == _s.veil.professions['${t.id}.$l']).firstOrNull?.name];
    return _pad(KitRow(
      key: Key('trade-${t.id}'),
      leading: UiIcon(t.id == 'fishing' ? 'apps/fishing' : 'apps/dig'),
      title: '${t.name}, nível $level',
      subtitle: '${t.titles[level - 1]}${chosen.isEmpty ? '' : ' (${chosen.join(', ')})'}. ${wait != null ? 'Escolha uma profissão.' : 'Sobe com a prática.'}',
      onTap: wait == null ? null : () => _pickProfession(t, wait),
    ));
  }

  Future<void> _pickProfession(Trade t, int level) => showKitSheet<void>(context, key: const Key('profession-sheet'), builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text('${t.name}, nível $level', style: KTexto.titulo),
        const LoreText('Escolha uma. A outra fica para outro Conjurador.'),
        for (final p in t.choices[level]!)
          _pad(KitRow(
            key: Key('profession-${p.id}'),
            title: p.name,
            subtitle: p.about,
            onTap: () {
              _did(chooseProfession(_s, _d, t.id, level, p.id));
              Navigator.of(context).pop();
            },
          )),
      ]));

  List<Widget> _totals() {
    final items = _v.data.craft.items;
    final fx = veilEffects(_s, _d, itemEffects: (id) => items[id]?.effects ?? const {}, relics: _v.data.craft.relics);
    if (fx.isEmpty) return [Text('Nada ainda.', style: KTexto.corpo)];
    return [for (final e in fx.entries) Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(effectText(e.key, e.value), style: KTexto.corpo))];
  }

  Widget _reconsecrateRow(School to) {
    final why = _locked ? _d.text('reconsecration/texts', 'only_home') : reconsecrateBlocker(_s, _d, to, _v.nowUtc());
    return _pad(KitRow(
      key: Key('reconsecrate-${to.id}'),
      title: to.label,
      subtitle: why ?? 'Toque para o rito.',
      locked: why != null,
      onTap: () => _reconsecrate(to, why),
    ));
  }

  Future<void> _reconsecrate(School to, String? why) async {
    final from = _s.conjurer.school!;
    final ok = await showKitSheet<bool>(context, builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(_d.text('reconsecration', 'name'), style: KTexto.titulo),
          LoreText(_d.text('reconsecration/texts', 'confirm').replaceAll('{de}', from.label).replaceAll('{para}', to.label)),
          CostList(cost: _d.cost('reconsecration', 'cost'), state: _s, data: _v.data),
          const SizedBox(height: 10),
          KitButton(key: const Key('reconsecrate-go'), label: why ?? 'Trocar de escola', primary: true, expand: true, onTap: why == null ? () => Navigator.of(context).pop(true) : null),
        ]));
    if (ok != true || !mounted || !reconsecrate(_s, _d, to, _v.nowUtc())) return;
    setState(_v.refreshFx);
    showGameNotice(context, _d.text('reconsecration/texts', 'done').replaceAll('{para}', to.label), kind: NoticeKind.success, seconds: 6);
  }
}

String countPoints(int n) => n == 0 ? 'Nenhum ponto de talento livre' : n == 1 ? '1 ponto de talento livre' : '$n pontos de talento livres';

/// Os seis degraus de uma linha: três menores e três maiores, estes com três traços para escolher um.
class LineRanks extends StatelessWidget {
  const LineRanks({required this.state, required this.data, required this.line, required this.onChanged, super.key});

  final GameState state;
  final VeilData data;
  final SpecLine line;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final r = lineRank(state, line.id), picks = state.veil.picks[line.id] ?? const [-1, -1, -1], free = talentFree(state, data);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < 3; i++) ...[
        KitRow(leading: KitNode(state: r > i * 2 ? KitNodeState.done : r == i * 2 ? KitNodeState.current : KitNodeState.locked, label: line.minors[i].name), title: line.minors[i].name, subtitle: effectText(line.minors[i].effect, line.minors[i].value)),
        const SizedBox(height: 4),
        for (final (k, t) in line.majors[i].indexed) ...[
          KitRow(
            key: Key('trait-$i-$k'),
            title: t.name,
            subtitle: effectText(t.effect, t.value),
            selected: r > i * 2 + 1 && picks[i] == k,
            locked: r <= i * 2 + 1,
            onTap: r <= i * 2 + 1
                ? null
                : () {
                    if (pickTrait(state, data, line.id, i, k)) onChanged();
                  },
          ),
          const SizedBox(height: 4),
        ],
      ],
      const SizedBox(height: 6),
      if (r < kLineRanks)
        KitButton(
          key: const Key('line-raise'),
          label: free >= rankCost(data, r) ? 'Abrir o próximo degrau (${rankCost(data, r)} de $free)' : 'Pede ${rankCost(data, r)}, você tem $free',
          primary: true,
          expand: true,
          onTap: free < rankCost(data, r)
              ? null
              : () {
                  if (raiseLine(state, data, line.id)) onChanged();
                },
        ),
    ]);
  }
}
