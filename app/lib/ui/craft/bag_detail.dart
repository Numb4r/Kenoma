/// O detalhe de um item da Bolsa (proposta aprovada, tela Detalhe), numa folha de baixo: de onde veio, quantos de cada
/// qualidade, as receitas conhecidas que usam o item e as silhuetas com pista das desconhecidas, os botões da receita e
/// de fixar no topo, e o descarte no rodapé (quantos, ou "só comuns", e segurar o botão).
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../crafting/bag.dart';
import '../../crafting/crafting_data.dart';
import '../../crafting/crafting_state.dart';
import '../../crafting/grimoire.dart';
import '../../crafting/loadout.dart';
import '../../crafting/quality.dart';
import '../../data/game_data.dart';
import '../../player/game_state.dart';
import '../colors.dart';
import '../game_notice.dart' show NoticeKind;
import 'craft_context.dart';
import 'ui_art.dart';
import '../tema.dart';
import '../kit_controls.dart';

Future<void> showBagDetail(
  BuildContext context, {
  required GameState state,
  required GameData data,
  required CraftContext ctx,
  required String itemId,
  void Function(Recipe r)? onOpenRecipe,
  required void Function(String, NoticeKind) say,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UiFrame(
        name: 'sheet',
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        fallbackFill: kPanel,
        child: _BagDetail(state: state, data: data, ctx: ctx, itemId: itemId, onOpenRecipe: onOpenRecipe, say: say),
      ),
    );

/// De onde vem um item, em poucas palavras.
String itemOrigin(GameData data, ItemDef? def, String id) {
  if (def == null) return '';
  return switch (def.kind) {
    'material' => 'Coletado no mapa. A qualidade vem do lugar e da lua.',
    'essence' || 'essence_trait' || 'essence_prismatic' || 'essence_crimson' => 'Destilação de Ecos.',
    'essence_dust' => 'Fagulhas e descarte de itens.',
    'condition' => 'Um coletor, numa condição do mundo.',
    _ => () {
        final r = data.recipes.values.where((r) => r.outId == id).firstOrNull;
        if (r != null) return 'Receita: ${r.bench ? 'Bancada de casa' : 'improviso'}.';
        return switch (def.kind) {
          'core' => 'Vem de usar muitas vezes a mesma estação da rua.',
          'fish' => 'Pescaria: o que morde muda a cada hora.',
          'essence_divine' => 'Conter um Soberano.',
          'core_major' => 'Destilar uma Entidade Maior.',
          'relic' => 'Uma grande obra terminada, no app Grimórios.',
          'piece' => id.startsWith('item.fossil.') ? 'Três lascas iguais, achadas no Subsolo.' : 'Veio de presente com a casa.',
          _ => '',
        };
      }(),
  };
}

class _BagDetail extends StatefulWidget {
  const _BagDetail({required this.state, required this.data, required this.ctx, required this.itemId, required this.say, this.onOpenRecipe});

  final GameState state;
  final GameData data;
  final CraftContext ctx;
  final String itemId;
  final void Function(Recipe r)? onOpenRecipe;
  final void Function(String, NoticeKind) say;

  @override
  State<_BagDetail> createState() => _BagDetailState();
}

class _BagDetailState extends State<_BagDetail> {
  int _qty = 1;
  bool _onlyCommon = false;
  double _hold = 0;
  Timer? _holdTimer;

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  CraftingBook get _book => widget.data.craft;

  void _startHold() {
    _holdTimer?.cancel();
    _hold = 0;
    _holdTimer = Timer.periodic(const Duration(milliseconds: 50), (t) {
      setState(() => _hold += 0.05);
      if (_hold < 1) return;
      t.cancel();
      _discard();
    });
  }

  void _endHold() {
    _holdTimer?.cancel();
    if (mounted) setState(() => _hold = 0);
  }

  void _discard() {
    final s = widget.state;
    final key = _onlyCommon ? widget.itemId : _discardKey();
    final n = _onlyCommon ? s.countQ(widget.itemId, Quality.common) : _qty;
    final got = discard(s, _book, key, n);
    _hold = 0;
    if (got == null) return widget.say('Não há tanto', NoticeKind.alert);
    widget.say(got.qty > 0 ? 'Descartado. +${got.qty} ${widget.data.itemName(got.dust)}' : 'Descartado', NoticeKind.success);
    if (s.count(widget.itemId) == 0 && mounted) Navigator.of(context).pop();
    if (mounted) setState(() => _qty = 1);
  }

  /// Sem "só comuns", descarta da pior pilha que tenha a quantidade.
  String _discardKey() {
    for (final q in Quality.values) {
      if (widget.state.countQ(widget.itemId, q) >= _qty) return stackKey(widget.itemId, q);
    }
    return widget.itemId;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final s = widget.state, d = widget.data, id = widget.itemId;
          final def = _book.items[id];
          final recipes = d.recipes.values;
          final known = knownUsing(s, recipes, _book, id);
          final shadows = silhouettes(s, recipes, itemId: id);
          final producer = recipes.where((r) => r.outId == id && isKnown(s, r)).firstOrNull;
          final total = s.count(id);
          final maxQ = [for (final q in Quality.values) s.countQ(id, q)].reduce((a, b) => a > b ? a : b);
          return SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                ItemIcon(itemId: id, name: d.itemName(id), tint: itemTint(_book, id)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(d.itemName(id), style: const TextStyle(fontSize: 16, color: kText)),
                    Text('${def?.tier.label ?? ''} · ×$total', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
                  ]),
                ),
              ]),
              if ((def?.desc ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(def!.desc, style: const TextStyle(fontSize: 12, color: kText, height: 1.4))),
              const SizedBox(height: 8),
              Text(itemOrigin(d, def, id), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
              const SizedBox(height: 8),
              for (final q in Quality.values)
                Row(children: [
                  SizedBox(width: 40, child: QualityDots(q)),
                  Text('${q.label}  ×${s.countQ(id, q)}', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: s.countQ(id, q) > 0 ? qualityColor(q) : kDim)),
                ]),
              const SizedBox(height: 12),
              const Text('Usado em', key: Key('detail-used-in'), style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kSignal)),
              const SizedBox(height: 4),
              if (known.isEmpty && shadows.isEmpty) const Text('Nenhuma ainda.', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
              for (final r in known)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: KitRow(title: d.itemName(r.outId), leading: ItemIcon(itemId: r.outId, name: d.itemName(r.outId), size: 24), onTap: widget.onOpenRecipe == null ? null : () => widget.onOpenRecipe!(r)),
                ),
              for (final r in shadows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(children: [
                    ItemIcon(itemId: r.outId, name: '?', size: 24, silhouette: true),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${_book.items[r.outId]?.tier.label ?? '?'} · ${r.hint}', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim))),
                  ]),
                ),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (producer != null && widget.onOpenRecipe != null) KitSmallButton(label: 'Ver receita', onTap: () => widget.onOpenRecipe!(producer)),
                KitSmallButton(key: const Key('bag-pin'), label: s.crafting.pins.contains(id) ? 'Soltar do topo' : 'Fixar no topo', onTap: () => togglePin(s, id)),
                if (def?.equipable ?? false) KitSmallButton(label: 'Equipar', onTap: () => _equip(def!)),
              ]),
              const SizedBox(height: 16),
              UiFrame(
                name: 'panel',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Descartar', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)),
                  const SizedBox(height: 8),
                  Wrap(crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 6, children: [
                    KitSmallButton(label: '−', onTap: () => setState(() => _qty = (_qty - 1).clamp(1, maxQ.clamp(1, 999)))),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(_onlyCommon ? '${s.countQ(id, Quality.common)}' : '$_qty', key: const Key('discard-qty'), style: const TextStyle(fontSize: 16, color: kText))),
                    KitSmallButton(label: '+', onTap: () => setState(() => _qty = (_qty + 1).clamp(1, maxQ.clamp(1, 999)))),
                    const SizedBox(width: 12),
                    KitSmallButton(label: _onlyCommon ? '✓ só comuns' : 'só comuns', onTap: () => setState(() => _onlyCommon = !_onlyCommon)),
                  ]),
                  const SizedBox(height: 6),
                  Text('Rende ${(_onlyCommon ? s.countQ(id, Quality.common) : _qty) ~/ _book.balance.discardPerDust} Pó (1 a cada ${_book.balance.discardPerDust})',
                      style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
                  const SizedBox(height: 6),
                  GestureDetector(
                    key: const Key('discard-hold'),
                    onTapDown: (_) => _startHold(),
                    onTapUp: (_) => _endHold(),
                    onTapCancel: _endHold,
                    child: Stack(children: [
                      UiFrame(name: 'button', padding: const EdgeInsets.all(12), fallbackLine: kText, child: const Center(child: Text('Segure para descartar', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)))),
                      Positioned.fill(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(widthFactor: _hold.clamp(0.0, 1.0), heightFactor: 1, child: ColoredBox(color: kVeil.withValues(alpha: 0.35))),
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),
            ]),
          );
        },
      );

  void _equip(ItemDef def) {
    final s = widget.state;
    final slots = LoadoutSlot.values.where((x) => x.kind == def.kind).toList();
    if (slots.isEmpty) return;
    final slot = slots.firstWhere((x) => s.crafting.equipped[x] == null, orElse: () => slots.first);
    final key = Quality.values.reversed.map((q) => stackKey(def.id, q)).firstWhere((k) => (s.inventory[k] ?? 0) > 0, orElse: () => def.id);
    final ok = equip(s, _book, slot, key);
    widget.say(ok ? 'Equipado: ${slot.label}' : 'Não deu para equipar', ok ? NoticeKind.success : NoticeKind.alert);
  }
}

