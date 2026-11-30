/// O app Obras (0.30.0, GDD rev 403): plantar um kit onde o jogador está, e a lista das obras com a distância, o estado
/// (em obra, firmada, pausada, sem lugar), o depósito e a manutenção. Perto de uma obra (40 m), recolher, pagar, carregar a
/// Forja, escolher o refino e pôr ou tirar quem trabalha. "Ver no mapa" fecha o celular com a câmera na obra. Os textos vêm
/// de `home.json` (`works.texts`); a regra, de `crafting/work_actions.dart`.
library;

import 'package:flutter/material.dart';

import '../../core/plural.dart';
import '../../crafting/work_actions.dart';
import '../../data/game_data.dart';
import '../../player/game_state.dart';
import '../../player/works.dart';
import '../../world/work_site.dart' show SiteMiss;
import '../colors.dart';
import '../kit.dart' show KitAlertDialog, UiIcon;
import '../tuning/tuning_screen.dart' show PixelButton;
import 'screen_frame.dart';
import '../game_notice.dart';

const _small = TextStyle(fontSize: 8, color: kText, height: 1.8);
const _dimS = TextStyle(fontSize: 8, color: kDim, height: 1.8);

/// O lugar onde o jogador está, para plantar: o ponto (já na área aberta) ou o motivo, e o bioma.
typedef WorkSiteHere = ({SiteMiss miss, double x, double y, String? biome});

class WorksScreen extends StatefulWidget {
  const WorksScreen({required this.state, required this.data, required this.nowUtc, required this.here, this.site, this.onShowOnMap, super.key});

  final GameState state;
  final GameData data;
  final int Function() nowUtc;

  /// Onde o jogador está, em células z21 (`null` sem posição).
  final (double, double)? Function() here;

  /// O lugar para plantar a obra [def] perto de onde o jogador está (`null`: sem o desenho do mapa ali).
  final WorkSiteHere? Function(WorkDef def)? site;

  /// Fecha o celular com a câmera na obra (células z21).
  final void Function(double x, double y)? onShowOnMap;

  @override
  State<WorksScreen> createState() => _WorksScreenState();
}

class _WorksScreenState extends State<WorksScreen> {
  GameState get _s => widget.state;
  GameData get _d => widget.data;
  WorksData get _w => _d.home.works;
  WorksBalance get _b => _s.balance.home.works;
  String _t(String key) => _w.text(key);
  int get _now => widget.nowUtc();

  /// O seletor aberto: `assign:<uid>` ou `choose:<uid>`.
  String? _open;

  void _say(String text, NoticeKind kind) => showGameNotice(context, text, kind: kind);

  static String dur(int s) {
    if (s >= 2 * 86400) return '${(s / 86400).floor()} dias';
    if (s >= 3600) return '${(s / 3600).ceil()} h';
    return '${(s / 60).ceil().clamp(1, 59)} min';
  }

  String _items(Map<String, int> m) => [for (final e in m.entries) '${e.value} ${_d.itemName(e.key)}'].join(', ');

  String _missText(WorkDef def) =>
      _t('miss_room').replaceAll('{obra}', def.name).replaceAll('{area}', '${def.footprintM.$1.round()} × ${def.footprintM.$2.round()} m');

  /// O aviso de um resultado (ou `null` no ok).
  String? _resultText(WorkResult r, {WorkDef? def}) => switch (r) {
        WorkResult.ok => null,
        WorkResult.locked => _t('locked').replaceAll('{n}', '${_b.unlockLevel}'),
        WorkResult.limit => nextLimitLevel(_s) == null ? _t('miss_max') : _t('miss_limit').replaceAll('{n}', '${nextLimitLevel(_s)}'),
        WorkResult.noKit => _t('miss_kit'),
        WorkResult.site => def == null ? 'Não deu.' : _missText(def),
        WorkResult.tooClose => _t('miss_close'),
        WorkResult.away => _t('away').replaceAll('{m}', _b.reachM.round().toString()),
        WorkResult.slotsFull => _t('slots_full'),
        WorkResult.bagFull => _t('bag_full'),
        WorkResult.missing => _t('missing').replaceAll('{itens}', def == null ? '' : _items(def.upkeep)),
        WorkResult.prepaid => _t('prepaid').replaceAll('{dias}', countText(_b.prepayDays, 'dia')),
        WorkResult.invalid => 'Não deu.',
      };

  void _result(WorkResult r, {WorkDef? def, String? ok}) {
    final msg = r == WorkResult.ok ? ok : _resultText(r, def: def);
    if (msg != null) _say(msg, r == WorkResult.ok ? NoticeKind.success : NoticeKind.alert);
    setState(() => _open = null);
  }

  void _plant(String kit) {
    final def = _w.byKit(kit)!;
    final site = widget.site?.call(def);
    if (site == null) return _say(_missText(def), NoticeKind.alert);
    final r = plantWork(_s, _d, kit, (miss: site.miss, x: site.x, y: site.y), site.biome, _now);
    _say(r.result == WorkResult.ok ? _t('plant_ok').replaceAll('{obra}', def.name) : _resultText(r.result, def: def)!, r.result == WorkResult.ok ? NoticeKind.success : NoticeKind.alert);
    setState(() {});
  }

  void _replant(WorkState w) {
    final def = _w.byId(w.kind)!;
    final site = widget.site?.call(def);
    if (site == null) return _say(_missText(def), NoticeKind.alert);
    final r = replantWork(_s, w.uid, (miss: site.miss, x: site.x, y: site.y));
    _result(r, def: def, ok: _t('plant_ok').replaceAll('{obra}', def.name));
  }

  /// 0.30.1: desmontar, com confirmação: metade do kit volta, quem trabalha volta e o entorno some aos poucos.
  Future<void> _dismantle(WorkState w, double x, double y) async {
    final def = _w.byId(w.kind)!;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => KitAlertDialog(
        title: Text(_t('dismantle').toUpperCase(), style: const TextStyle(fontSize: 12, color: kText)),
        content: Text(_t('dismantle_confirm').replaceAll('{obra}', def.name), style: _small),
        actions: [
          PixelButton(key: const Key('works-dismantle-no'), label: _t('dismantle_no'), color: kDim, onTap: () => Navigator.pop(c, false)),
          PixelButton(key: const Key('works-dismantle-yes'), label: _t('dismantle_yes'), color: kEssence, onTap: () => Navigator.pop(c, true)),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    _result(dismantleWork(_s, _d, w.uid, x, y, _now), def: def, ok: _t('dismantled').replaceAll('{obra}', def.name));
  }

  /// "2 de 4"; acima do limite (o debug planta sem regra), "4 obras · limite 2 (debug)".
  String _count() {
    final n = _s.works.standing.length, lim = worksLimit(_s);
    return n > lim ? _t('count_over').replaceAll('{obras}', countText(n, 'obra')).replaceAll('{limite}', '$lim') : _t('count').replaceAll('{n}', '$n').replaceAll('{limite}', '$lim');
  }

  @override
  void initState() {
    super.initState();
    pruneWorks(widget.state, widget.nowUtc()); // as desmontadas cujo entorno já sumiu saem do save
  }

  @override
  Widget build(BuildContext context) {
    final open = worksOpen(_s);
    final kits = [for (final d in _w.list) if (_s.count(d.kit) > 0) d];
    return ScreenFrame(
      title: _t('app'),
      subtitle: open ? _count() : null,
      children: [
        if (!open) Text(_t('locked').replaceAll('{n}', '${_b.unlockLevel}').toUpperCase(), key: const Key('works-locked'), style: _small),
        if (open) ...[
          if (kits.isNotEmpty) ...[
            const SectionTitle('Plantar aqui'),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final d in kits) PixelButton(key: Key('works-plant-${d.id}'), label: '${d.name} (${_s.count(d.kit)})', color: kSignal, onTap: () => _plant(d.kit)),
            ]),
          ],
          SectionTitle('Suas obras'),
          if (_s.works.standing.isEmpty) Text(_t('empty').toUpperCase(), key: const Key('works-empty'), style: _small),
          for (final w in _s.works.standing) _card(w),
        ],
      ],
    );
  }

  Widget _card(WorkState w) {
    final v = workView(_s, _d, w, _now);
    final def = v.def;
    final here = widget.here();
    final dist = here == null ? null : w.distanceM(here.$1, here.$2);
    final near = dist != null && dist <= _b.reachM;
    final (hx, hy) = here ?? (0.0, 0.0);
    final lost = w.at == null;
    final state = lost ? _t('state_lost') : !v.firm ? '${_t('state_site')}: ${dur(v.firmInS)}' : v.paused ? _t('state_paused') : _t('state_firm');
    final color = lost || v.paused ? kEssence : v.firm ? kSignal : kVeil;
    final family = _d.families.where((f) => f.id == def.family).firstOrNull?.name ?? def.family;
    final eligible = [for (final c in _s.collection) if (canWorkAt(def, c, _s) && !_s.busy(c.uid)) c];
    final slots = _s.balance.home.slotsAt(_s.playerLevel);
    final choices = workChoices(_s, _d, def);
    return Container(
      key: Key('works-card-${w.uid}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: cardBox(line: color),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          UiIcon('icons/work_kit_${def.id}', size: 32),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(def.name.toUpperCase(), style: const TextStyle(fontSize: 12, color: kText)),
              Text(state.toUpperCase(), key: Key('works-state-${w.uid}'), style: TextStyle(fontSize: 8, color: color, height: 1.6)),
            ]),
          ),
          if (dist != null) Text(dist >= 1000 ? '${(dist / 1000).toStringAsFixed(1)} KM' : '${dist.round()} M', key: Key('works-dist-${w.uid}'), style: const TextStyle(fontSize: 8, color: kDim)),
        ]),
        const SizedBox(height: 6),
        Text(def.about, style: _dimS),
        if (lost) Text(_t('lost_hint').toUpperCase(), style: _small.copyWith(color: kEssence)),
        if (!lost) ...[
          if (v.cap > 0) Text('${_t('deposit').toUpperCase()}: ${v.ready}/${v.cap}', key: Key('works-ready-${w.uid}'), style: _small),
          if (def.id == 'observatory' && v.firm && !v.paused && v.workers.isNotEmpty) Text(_t('observatory_on').toUpperCase(), style: _small.copyWith(color: kSignal)),
          if (def.product.recipes.isNotEmpty)
            Text('${_t('recipe').toUpperCase()}: ${(w.station.choice == null ? 'nada escolhido' : _d.itemName(_d.recipes[w.station.choice]?.outId ?? '')).toUpperCase()}', style: _small),
          Text('${_t('upkeep').toUpperCase()}: ${_items(def.upkeep).toUpperCase()}', style: _small),
          Text(
            (v.paused ? _t('overdue') : _t('paid_until').replaceAll('{quando}', 'MAIS ${dur(v.paidLeftS.clamp(60, 1 << 30))}')).toUpperCase(),
            key: Key('works-paid-${w.uid}'),
            style: _small.copyWith(color: v.paused ? kEssence : kDim),
          ),
          Text('${_t('workers').toUpperCase()} ${v.workers.length}/$slots · SÓ $family'.toUpperCase(), style: _dimS),
          for (final uid in w.station.workers)
            Row(children: [
              Expanded(child: Text(_creatureName(uid).toUpperCase(), style: _small)),
              if (near) PixelButton(key: Key('works-unassign-$uid'), label: 'Tirar', color: kDim, onTap: () => _result(unassignWork(_s, _d, w.uid, uid, hx, hy, _now))),
            ]),
        ],
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          if (lost) PixelButton(key: Key('works-replant-${w.uid}'), label: _t('replant'), color: kSignal, onTap: () => _replant(w)),
          if (near) ...[
            if (v.cap > 0) PixelButton(key: Key('works-collect-${w.uid}'), label: _t('collect'), color: kSignal, onTap: () => _result(collectWork(_s, _d, w.uid, hx, hy, _now), ok: _t('collected'))),
            PixelButton(key: Key('works-pay-${w.uid}'), label: _t('pay'), color: kVeil, onTap: () => _result(payWork(_s, _d, w.uid, hx, hy, _now), def: def, ok: _t('paid'))),
            if (w.station.choice != null) PixelButton(key: Key('works-load-${w.uid}'), label: _t('load'), color: kVeil, onTap: () => _result(loadWork(_s, _d, w.uid, hx, hy, _now), def: def)),
            if (eligible.isNotEmpty && w.station.workers.length < slots)
              PixelButton(key: Key('works-assign-${w.uid}'), label: _t('add_worker'), color: kVeil, onTap: () => setState(() => _open = _open == 'assign:${w.uid}' ? null : 'assign:${w.uid}')),
            if (choices.isNotEmpty)
              PixelButton(key: Key('works-choose-${w.uid}'), label: _t('recipe'), color: kVeil, onTap: () => setState(() => _open = _open == 'choose:${w.uid}' ? null : 'choose:${w.uid}')),
            PixelButton(key: Key('works-dismantle-${w.uid}'), label: _t('dismantle'), color: kEssence, onTap: () => _dismantle(w, hx, hy)),
          ],
          if (!lost && widget.onShowOnMap != null) PixelButton(key: Key('works-map-${w.uid}'), label: _t('show_map'), color: kDim, onTap: () => widget.onShowOnMap!(w.at!.$1, w.at!.$2)),
        ]),
        if (!near && !lost && dist != null) Text(_t('away').replaceAll('{m}', _b.reachM.round().toString()).toUpperCase(), style: _dimS),
        if (near && _open == 'assign:${w.uid}')
          for (final c in eligible) _pick('works-pick-${c.uid}', _creatureName(c.uid), () => _result(assignWork(_s, _d, w.uid, c.uid, hx, hy, _now))),
        if (near && _open == 'choose:${w.uid}')
          for (final ch in choices) _pick('works-pick-$ch', _d.itemName(_d.recipes[ch]?.outId ?? ch), () => _result(chooseWork(_s, _d, w.uid, ch, hx, hy, _now))),
        if (near && eligible.isEmpty && w.station.workers.isEmpty && def.product.none == false || near && eligible.isEmpty && w.station.workers.isEmpty && def.id == 'observatory')
          Text(_t('no_worker').replaceAll('{familia}', family).toUpperCase(), style: _dimS),
      ]),
    );
  }

  String _creatureName(String uid) {
    final c = _s.creature(uid);
    return c == null ? uid : '${_d.species(c.speciesId)?.name ?? c.speciesId} nv ${c.level}';
  }

  Widget _pick(String key, String label, VoidCallback onTap) => GestureDetector(
        key: Key(key),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: cellBox(),
          margin: const EdgeInsets.only(top: 4),
          child: Text(label.toUpperCase(), style: const TextStyle(fontSize: 8, color: kText)),
        ),
      );
}
