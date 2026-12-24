/// 1.0 (M5): o app Subsolo (GDD, "Escavação" e "Linha de minérios"): o detector, a ferramenta e o minério que ela alcança, o
/// ponto ao alcance da mão, e a parede: uma grade em que a picareta abre rápido e pode rachar, e o pincel tira uma camada só.
library;

import 'package:flutter/material.dart';

import '../../core/plural.dart';
import '../../crafting/loadout.dart' show loadoutEffects;
import '../../data/game_data.dart';
import '../../player/dig.dart';
import '../../player/game_state.dart';
import '../../veil/build.dart' show practice;
import '../../world/field_driver.dart';
import '../../world/world_points.dart';
import '../game_notice.dart';
import '../kit.dart';
import '../kit_controls.dart';
import '../menu/phone_shell.dart';
import '../menu/screen_frame.dart';
import '../pressable.dart';
import '../tema.dart';

/// "3 Cacos de vidro, 1 Giz".
String itemList(GameData data, Map<String, int> m) => [for (final e in m.entries) countText(e.value, data.itemName(e.key), plural: data.itemPlurals[e.key])].join(', ');

class DigScreen extends StatefulWidget {
  const DigScreen({required this.driver, super.key});

  final FieldDriver driver;

  @override
  State<DigScreen> createState() => _DigScreenState();
}

class _DigScreenState extends State<DigScreen> {
  FieldDriver get _f => widget.driver;
  GameState get _s => _f.state;
  GameData get _d => _f.data;

  Future<void> _dig(WorldPoint p) async {
    await Navigator.of(context).push(phoneRoute<void>(DigWallScreen(driver: _f, point: p)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _s,
        builder: (context, _) {
          final b = _d.field.dig, t = _f.nowUtc();
          final tier = reachableTier(_s, b), pick = pickTier(_s, b);
          final here = _f.digHere(t), felt = _f.detected(t);
          final hasDetector = _s.count(kDetectorItem) > 0;
          final tool = pick == 0 ? null : b.tiers[pick - 1].tools.where((i) => _s.count(i) > 0).firstOrNull;
          final next = b.tiers.where((x) => x.n == tier.n + 1).firstOrNull;
          return ScreenFrame(title: 'Subsolo', children: [
            if (here != null)
              KitButton(key: const Key('dig-here'), label: 'Cavar aqui', primary: true, expand: true, onTap: () => _dig(here))
            else
              Text(
                felt != null ? 'O detector sente algo a uns ${(felt.m / 10).ceil() * 10} m. Ande: perto, ele bate mais rápido.' : 'Nenhum ponto de escavação ao alcance.',
                key: const Key('dig-none'),
                style: KTexto.corpo,
              ),
            const SizedBox(height: 12),
            KitRow(
              key: const Key('dig-detector'),
              leading: const UiIcon('icons/tool_detector'),
              title: _d.itemName(kDetectorItem),
              subtitle: hasDetector ? (_s.field.detectorOn ? 'Ligado: vibra perto de um ponto.' : 'Desligado.') : 'Você ainda não tem um. Ele se faz na Bancada.',
              locked: !hasDetector,
              trailing: KitSwitch(value: _s.field.detectorOn, onChanged: hasDetector ? _toggle : null),
              onTap: () => _toggle(!_s.field.detectorOn),
            ),
            const SizedBox(height: 8),
            KitRow(
              leading: UiIcon('icons/${(tool ?? kBrushItem).replaceFirst('item.', '').replaceAll('.', '_')}'),
              title: tool == null ? 'Mãos e um graveto' : _d.itemName(tool),
              subtitle: 'Neste mundo, ela alcança: ${_d.itemName(oreOf(_s.seed, tier))}.'
                  '${next == null ? '' : ' Mais fundo: nível ${next.level} e uma ferramenta desta faixa.'}',
            ),
            const SectionTitle('Fósseis'),
            for (final x in kFossils)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: KitRow(
                  leading: UiIcon('icons/${x.replaceFirst('item.', '').replaceAll('.', '_')}', opacity: _s.count(x) + _s.count(fossilChip(x)) > 0 ? 1 : 0.4),
                  title: _d.itemName(x),
                  subtitle: 'Inteiros: ${_s.count(x)} · Lascas: ${_s.count(fossilChip(x))} de ${b.fossilPieces}',
                ),
              ),
            Text('A Mesa de fósseis, no lote da casa, junta as lascas e acorda o que dorme no fóssil inteiro.', style: KTexto.corpoPequeno),
          ]);
        },
      );

  void _toggle(bool on) {
    _s.field.detectorOn = on;
    _s.changed();
  }
}

class DigWallScreen extends StatefulWidget {
  const DigWallScreen({required this.driver, required this.point, super.key});

  final FieldDriver driver;
  final WorldPoint point;

  @override
  State<DigWallScreen> createState() => _DigWallScreenState();
}

class _DigWallScreenState extends State<DigWallScreen> {
  late final DigWall _w = widget.driver.wallOf(widget.point);
  late DigTool _tool = _w.power > 0 ? DigTool.pick : DigTool.brush;
  Map<String, int>? _loot;
  String? _said;

  GameData get _d => widget.driver.data;
  String _t(String k) => _d.field.text(k);

  void _strike(int c, int r) {
    if (_loot != null) return;
    final res = _w.strike(_tool, c, r);
    setState(() {
      _said = switch (res) {
        Strike.found => 'Achado inteiro.',
        Strike.cracked => _t('dig.cracked'),
        Strike.hard => _t('dig.too_hard').replaceAll('{ferramenta}', _nextTool()),
        _ => _said,
      };
      if (_w.over) _finish();
    });
  }

  /// A ferramenta que abre a dureza seguinte, a do metal que existe neste mundo.
  String _nextTool() {
    final b = _d.field.dig, s = widget.driver.state;
    final t = b.tiers.where((t) => t.n == _w.power + 1).firstOrNull ?? b.tiers.last;
    final metal = oreOf(s.seed, t).split('.').last;
    return _d.itemName(t.tools.firstWhere((x) => x.endsWith('.$metal'), orElse: () => t.tools.first));
  }

  void _finish() {
    final all = _w.finds.every((f) => f.found);
    final s = widget.driver.state, now = widget.driver.nowUtc();
    _loot = finishDig(s, widget.point, _w, now, fx: loadoutEffects(s, _d.craft, now));
    if (practice(s, _d.veil, 'digging', 8 + 4 * _loot!.length) case final level?) {
      showGameNotice(context, 'Escavação nível $level: ${_d.veil.trade('digging')?.titles[level - 1] ?? ''}', kind: NoticeKind.success);
    }
    _said = _loot!.isEmpty ? _t('dig.collapse') : '${all ? 'Parede limpa.' : _t('dig.collapse')} Na Bolsa: ${itemList(_d, _loot!)}.';
  }

  /// Sair no meio leva o que já foi achado e fecha o ponto.
  void _leave() {
    if (_loot == null && _w.finds.any((f) => f.found)) {
      _finish();
      showGameNotice(context, _said!, kind: NoticeKind.collect);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PhoneScreen(
        title: 'Escavação',
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              Text('Firmeza', style: KTexto.corpoPequeno),
              const SizedBox(width: 10),
              Expanded(child: KitBar(key: const Key('dig-firmness'), fraction: (_w.firmness / _d.field.dig.firmness).clamp(0, 1).toDouble())),
              const SizedBox(width: 10),
              Text('${_w.finds.where((f) => f.found).length}/${_w.finds.length}', key: const Key('dig-found'), style: KTexto.corpo),
            ]),
            const SizedBox(height: 12),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: _w.cols / _w.rows,
                  child: Column(children: [
                    for (var r = 0; r < _w.rows; r++)
                      Expanded(child: Row(children: [for (var c = 0; c < _w.cols; c++) Expanded(child: _cell(c, r))])),
                  ]),
                ),
              ),
            ),
            SizedBox(height: 60, child: Center(child: Text(_said ?? 'A picareta abre fundo e pode rachar. O pincel vai de camada em camada.', key: const Key('dig-said'), textAlign: TextAlign.center, style: KTexto.corpoPequeno, maxLines: 3))),
            const SizedBox(height: 8),
            if (_loot == null)
              Row(children: [
                Expanded(child: KitButton(key: const Key('dig-pick'), label: 'Picareta', primary: _tool == DigTool.pick, onTap: _w.power > 0 ? () => setState(() => _tool = DigTool.pick) : null)),
                const SizedBox(width: 8),
                Expanded(child: KitButton(key: const Key('dig-brush'), label: 'Pincel', primary: _tool == DigTool.brush, onTap: () => setState(() => _tool = DigTool.brush))),
              ])
            else
              const SizedBox.shrink(),
            const SizedBox(height: 8),
            KitButton(key: const Key('dig-leave'), label: _loot == null ? 'Parar e levar' : 'Voltar', expand: true, onTap: _leave),
          ]),
        ),
      );

  Widget _cell(int c, int r) {
    final layer = _w.layer(c, r), f = _w.findAt(c, r), hard = _w.isHard(c, r);
    return Pressable(
      key: Key('dig-$c-$r'),
      onTap: () => _strike(c, r),
      child: Semantics(
        label: layer == 0 ? (f == null ? 'aberto' : _d.itemName(f.item)) : hard ? 'camada dura' : 'terra, $layer',
        child: CustomPaint(
          painter: _CellPainter(layer: layer, hard: hard, seed: c * 7 + r * 13),
          child: layer == 0 && f != null
              ? Center(child: Opacity(opacity: f.cracked ? 0.45 : 1, child: FittedBox(child: UiIcon('icons/${f.item.replaceFirst('item.', '').replaceAll('.', '_')}'))))
              : const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// Uma célula da parede: mais escura quanto mais funda, com pedrinhas; a dura, em pedra cinza com veios.
class _CellPainter extends CustomPainter {
  _CellPainter({required this.layer, required this.hard, required this.seed});

  final int layer, seed;
  final bool hard;

  static const _earth = [Color(0xFF2A1E22), Color(0xFF4E3830), Color(0xFF6E4E3A), Color(0xFF8E6A48)];

  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..isAntiAlias = false;
    c.drawRect(Offset.zero & s, p..color = hard && layer > 0 ? const Color(0xFF5A5F70) : _earth[layer.clamp(0, 3)]);
    if (layer > 0) {
      final dark = hard ? const Color(0xFF434757) : _earth[layer - 1], light = hard ? const Color(0xFF7C8294) : Color.lerp(_earth[layer], const Color(0xFFFFFFFF), 0.18)!;
      for (var i = 0; i < 5; i++) {
        final x = ((seed * 31 + i * 17) % 11) / 12, y = ((seed * 13 + i * 29) % 11) / 12;
        c.drawRect(Rect.fromLTWH((x * s.width / 2).floorToDouble() * 2, (y * s.height / 2).floorToDouble() * 2, hard ? 8 : 4, 4), p..color = i.isEven ? dark : light);
      }
    }
    c.drawRect(Rect.fromLTWH(0, s.height - 2, s.width, 2), p..color = KCores.contorno);
    c.drawRect(Rect.fromLTWH(s.width - 2, 0, 2, s.height), p..color = KCores.contorno);
  }

  @override
  bool shouldRepaint(_CellPainter o) => o.layer != layer || o.hard != hard;
}
