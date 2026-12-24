/// Uma receita aberta (proposta aprovada, tela Receita): ingredientes e resultado numa linha, a condição pedida e se está
/// cumprida, a escolha de qual pilha de cada ingrediente usar (por qualidade), a caixa "Vai sair" com a qualidade e o que
/// faltaria para subir, e a quantidade com o botão Fazer.
library;

import 'package:flutter/material.dart';

import '../../crafting/collectors.dart';
import '../../crafting/crafting_data.dart';
import '../../crafting/grimoire.dart';
import '../../crafting/quality.dart';
import '../../data/game_data.dart';
import '../../player/game_state.dart';
import '../../player/world_stations.dart' show noteStationUse;
import '../colors.dart';
import '../game_notice.dart' show NoticeKind;
import '../tema.dart';
import 'craft_context.dart';
import 'ui_art.dart';
import '../kit_controls.dart';

Future<void> showRecipeSheet(BuildContext context, {required GameState state, required GameData data, required CraftContext ctx, required Recipe recipe, required void Function(String, NoticeKind) say}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UiFrame(
        name: 'sheet',
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: _RecipeSheet(state: state, data: data, ctx: ctx, recipe: recipe, say: say),
      ),
    );

class _RecipeSheet extends StatefulWidget {
  const _RecipeSheet({required this.state, required this.data, required this.ctx, required this.recipe, required this.say});

  final GameState state;
  final GameData data;
  final CraftContext ctx;
  final Recipe recipe;
  final void Function(String, NoticeKind) say;

  @override
  State<_RecipeSheet> createState() => _RecipeSheetState();
}

class _RecipeSheetState extends State<_RecipeSheet> {
  final _pick = <String, Quality>{};
  int _times = 1;

  /// O caminho escolhido entre os que fazem o mesmo item (os `.alt`).
  late Recipe _r = widget.recipe;

  CraftingBook get _book => widget.data.craft;

  /// As qualidades que há de [id] (pilhas ou recipientes cheios).
  List<(Quality, int)> _have(String id) => [
        for (final q in Quality.values)
          if ((isCondition(_book, id) ? carriedWith(widget.state, id).where((v) => v.quality == q).length : widget.state.countQ(id, q)) case final n when n > 0) (q, n),
      ];

  int _maxTimes() {
    var n = 0;
    while (n < 99 && planCraft(widget.state, _r, _book, pick: _pick, times: n + 1) != null) {
      n++;
    }
    return n;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final s = widget.state, d = widget.data, r = _r;
          final paths = alternativesOf(s, d.recipes.values, widget.recipe);
          final h = widget.ctx.here();
          final unmet = missingFor(s, r, h, _book.balance, climateName: widget.ctx.climateName);
          final plan = planCraft(s, r, _book, pick: _pick, times: _times);
          final blocker = craftBlocker(s, r, _book, h, pick: _pick, times: _times);
          final maxT = _maxTimes();
          return SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(d.itemName(r.outId), style: const TextStyle(fontSize: 16, color: kText)),
              Text((r.worldStation != null ? d.field.stationTypes[r.worldStation]!.name : r.bench ? 'Bancada de casa' : 'Improviso, em qualquer lugar'), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
              if (paths.length > 1) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 6, children: [
                  for (final (i, p) in paths.indexed)
                    KitSmallButton(
                      label: 'Caminho ${i + 1}',
                      on: p.id == r.id,
                      onTap: () => setState(() {
                        _r = p;
                        _pick.clear();
                        _times = 1;
                      }),
                    ),
                ]),
              ],
              const SizedBox(height: 12),
              Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                for (final e in r.inputs.entries) _Ingredient(data: d, id: e.key, need: e.value * _times, have: isCondition(_book, e.key) ? carriedWith(s, e.key).length : s.count(e.key)),
                for (final g in r.anyOf.entries)
                  _Ingredient(
                    data: d,
                    id: 'item.${g.key == 'trait' ? 'essence.trait.green' : g.key}',
                    label: switch (g.key) { 'dust' => 'Pó (qualquer)', 'trait' => 'Traço (qualquer)', _ => 'Essência (qualquer)' },
                    need: g.value * _times,
                    have: anyGroupIds(g.key, _book).fold<int>(0, (n, id) => n + s.count(id)),
                  ),
                const Text('→', style: TextStyle(fontSize: 16, color: kDim)),
                _Ingredient(data: d, id: r.outId, need: r.outQty * _times, result: true),
              ]),
              const SizedBox(height: 12),
              if (r.needs.isNone) const Text('Sem condição: vale a qualquer hora.', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
              if (!r.needs.isNone && unmet.isEmpty) const Text('Condição cumprida agora, aqui.', key: Key('recipe-condition-ok'), style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kSignal)),
              for (final u in unmet) Text('Pede ${u.what} · ${u.when}', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: KCores.textoMudo)),
              const SizedBox(height: 12),
              for (final id in r.inputs.keys)
                if (_have(id).length > 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      SizedBox(width: 96, child: Text(d.itemName(id), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim))),
                      KitSmallButton(label: 'auto', on: _pick[id] == null, onTap: () => setState(() => _pick.remove(id))),
                      for (final (q, n) in _have(id)) KitSmallButton(leading: QualityDots(q), label: '×$n', on: _pick[id] == q, onTap: () => setState(() => _pick[id] = q)),
                    ]),
                  ),
              UiFrame(
                name: 'panel',
                child: Row(children: [
                  const Text('Vai sair ', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
                  if (plan != null) ...[QualityDots(plan.quality), const SizedBox(width: 6)],
                  Expanded(
                    child: Text(
                      plan == null
                          ? 'Falta material'
                          : plan.quality == Quality.perfect
                              ? 'Qualidade perfeita'
                              : '${plan.quality.phrase} · para subir, use ${_join(plan.limiting.map((id) => id.startsWith('any:') ? 'a Essência' : d.itemName(id)).toList())} de ${plan.quality.up().phrase}',
                      key: const Key('recipe-outcome'),
                      style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: plan == null ? KCores.textoMudo : qualityColor(plan.quality)),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              Row(children: [
                KitSmallButton(label: '−', on: false, onTap: () => setState(() => _times = (_times - 1).clamp(1, maxT.clamp(1, 99)))),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('$_times', style: const TextStyle(fontSize: 16, color: kText))),
                KitSmallButton(label: '+', on: false, onTap: () => setState(() => _times = (_times + 1).clamp(1, maxT.clamp(1, 99)))),
                const Spacer(),
                KitButton(
                  key: const Key('recipe-make'),
                  label: 'Fazer',
                  primary: blocker == null,
                  tone: blocker == null ? KCores.texto : KCores.textoMudo,
                  onTap: () {
                    if (blocker != null) return widget.say(blocker, NoticeKind.alert);
                    final q = craftAt(s, r, _book, h, pick: _pick, times: _times);
                    if (q != null) {
                      final core = noteStationUse(s, d.field, r, h);
                      widget.say('+${r.outQty * _times} ${d.itemName(r.outId)}, ${q.phrase}${core == null ? '' : '. A estação soltou um ${d.itemName(core)}: crave-o em casa.'}', NoticeKind.success);
                    }
                    setState(() => _times = 1);
                  },
                ),
              ]),
              if (blocker != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(blocker, style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim))),
            ]),
          );
        },
      );
}

/// "a, b e c".
String _join(List<String> xs) => xs.length < 2 ? xs.join() : '${xs.sublist(0, xs.length - 1).join(', ')} e ${xs.last}';

class _Ingredient extends StatelessWidget {
  const _Ingredient({required this.data, required this.id, required this.need, this.have, this.label, this.result = false});

  final GameData data;
  final String id;
  final int need;
  final int? have;
  final String? label;
  final bool result;

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        ItemIcon(itemId: id, name: label ?? data.itemName(id), tint: itemTint(data.craft, id)),
        Text(result ? '×$need' : '${have ?? 0}/$need', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: result ? kText : ((have ?? 0) >= need ? kSignal : KCores.textoMudo))),
        // 0.24.1: o nome quebra em até três linhas ("Pó de Essência / de Sombra"), sem cortar.
        SizedBox(width: 96, child: Text((label ?? data.itemName(id)), maxLines: 3, softWrap: true, textAlign: TextAlign.center, style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim))),
      ]);
}

