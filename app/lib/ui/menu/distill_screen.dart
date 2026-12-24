/// Destilar Ecos em Essência e fundir (docs/fase0-spec.md, seção 7; docs/GDD.md, "Fusão"). Era a Bancada antiga: na 0.24.0
/// o fabricar foi para a Bancada nova (`ui/craft/bench_screen.dart`), que liga para esta tela.
library;

import 'package:flutter/material.dart';

import '../../crafting/crafting.dart';
import '../../core/species_ids.dart';
import '../../data/game_data.dart';
import '../../player/game_state.dart';
import '../colors.dart';
import '../sprites/sprite_image.dart';
import '../tuning/tuning_screen.dart' show PixelButton;
import '../type_label.dart';
import 'fusion_screen.dart';
import 'screen_frame.dart';
import '../kit.dart';
import '../game_notice.dart';
import '../tema.dart';
import '../kit_controls.dart';

class DistillScreen extends StatefulWidget {
  const DistillScreen({required this.state, required this.data, this.openFusion = false, super.key});

  /// Abre já na aba Fundir (o botão do Bestiário).
  final bool openFusion;

  final GameState state;
  final GameData data;

  @override
  State<DistillScreen> createState() => _DistillScreenState();
}

class _DistillScreenState extends State<DistillScreen> {
  bool _distill = true;
  late bool _fusion = widget.openFusion;
  Map<String, EcoSprite> _sprites = {};

  @override
  void initState() {
    super.initState();
    loadSpecies(widget.data).then((m) {
      if (mounted) setState(() => _sprites = m);
    });
  }

  void _say(String text, NoticeKind kind) => showGameNotice(context, text, kind: kind);

  Future<void> _confirmDistill(CreatureInstance c) async {
    final d = widget.data;
    final sp = d.species(c.speciesId);
    if (sp == null) return;
    final qty = distillQty(widget.state, c.level, widget.data, hidden: c.hidden);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => KitAlertDialog(
        backgroundColor: kPanel,
        shape: const RoundedRectangleBorder(side: BorderSide(color: kEssence, width: 3)),
        title: Text('Destilar ${sp.name}?', style: const TextStyle(color: kEssence)),
        content: Text('Vira ${tierOfId(c.speciesId) == SpeciesTier.major ? '1 × ${d.itemName(kMajorCore)}' : '$qty × ${d.itemName('item.essence.${sp.type.name}')}'}. A criatura sai da coleção.', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)),
        actions: [
          KitButton(label: 'Cancelar', onTap: () => Navigator.of(context).pop(false), tone: kDim),
          KitButton(label: 'Destilar', onTap: () => Navigator.of(context).pop(true), tone: kEssence),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final got = distill(widget.state, c.uid, d);
    if (got != null) _say('+${got.qty} ${d.itemName(got.itemId)}', NoticeKind.success);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) => ScreenFrame(
        title: 'Destilar e fundir',
        subtitle: 'Ecos viram Essência; Ecos iguais viram Espírito',
        children: [
          // Wrap: três abas de 16 pt não cabem lado a lado nas telas estreitas.
          Wrap(spacing: 8, runSpacing: 8, children: [
            PixelButton(label: 'Destilar', color: _distill ? kEssence : kDim, onTap: () => setState(() { _distill = true; _fusion = false; })),
            // Antes do nível da fusão a aba é um ???.
            PixelButton(
              label: widget.state.playerLevel < widget.state.cb.fusionLevel ? '???' : 'Fusão',
              color: _fusion ? kVeil : kDim,
              onTap: () => setState(() { _fusion = true; _distill = false; }),
            ),
          ]),
          const SizedBox(height: 16),
          if (_fusion) FusionPanel(state: widget.state, data: widget.data, sprites: _sprites) else ..._distillTab(),
        ],
      ),
    );
  }

  List<Widget> _distillTab() {
    final s = widget.state, d = widget.data;
    if (s.collection.isEmpty) return [const Text('Nenhuma criatura para destilar.', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim))];
    return [
      const Text('Um Eco vira Essência do tipo dele: 3 (NV 1–7), 4 (NV 8–14) ou 5 (NV 15–20). Ecos no Círculo não saem.', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
      const SizedBox(height: 12),
      for (final c in s.collection.reversed)
        Builder(builder: (context) {
          final sp = d.species(c.speciesId);
          final blocker = distillBlocker(s, c.uid), locked = blocker != null;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: locked ? () => _say(blocker, NoticeKind.alert) : () => _confirmDistill(c),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(8),
              decoration: panelBox(line: locked ? kPanelLine : kEssence),
              child: Row(children: [
                SpeciesImage(sprite: _sprites[c.speciesId], size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(sp?.name ?? c.speciesId, style: const TextStyle(fontSize: 16, color: kText)),
                    Text('NV ${c.level}${sp == null ? '' : ' · ${typeLabel(sp.type)}'}', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
                  ]),
                ),
                Text(locked ? (s.home.holds(c.uid) ? 'Em casa' : s.works.holds(c.uid) ? 'Na obra' : (s.inCircle(c.uid) ? 'No Círculo' : 'Só Eco')) : '→ ${distillYield(c.level, s.balance)} Essência', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: locked ? kDim : kEssence)),
              ]),
            ),
          );
        }),
    ];
  }
}
