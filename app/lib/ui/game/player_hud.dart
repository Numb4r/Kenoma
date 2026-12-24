/// O que o mapa mostra do Conjurador: o retrato com o nível e uma barra fina de XP no canto de baixo à esquerda,
/// e as fichas das marcações ativas com a contagem regressiva.
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../player/game_state.dart';
import '../../player/mark.dart';
import '../colors.dart';
import '../kit.dart';
import '../pressable.dart';
import '../tema.dart';
import 'hud_layout.dart' show HudSize;

class PortraitHud extends StatelessWidget {
  const PortraitHud({required this.state, required this.frame, this.onTap, super.key});

  final GameState state;

  /// Tocar no retrato abre o Perfil.
  final VoidCallback? onTap;

  /// O quadro parado do Conjurador. `null` nos testes sem sprites.
  final ui.Image? frame;

  static const double size = HudSize.side;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = state.progress;
        final overridden = state.levelOverride != null;
        return GestureDetector(
          key: const Key('portrait-hud'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          // 0.26.0: a peça `hud_portrait` do kit (janela, placa do nível, trilho do XP) na escala inteira que cabe na caixa de
          // antes; o Conjurador, o nível e o XP (`xp_fill`, violeta: progresso do jogador) por cima, nos lugares dela.
          child: UiPiece(
            'hud_portrait',
            box: const Size(size, HudSize.portraitH),
            overlay: (px, o) => [
              if (frame != null)
                Positioned(left: o.dx + 3 * px, top: o.dy + 3 * px, width: 24 * px, height: 24 * px, child: RawImage(image: frame, filterQuality: FilterQuality.none, fit: BoxFit.contain)),
              Positioned(
                left: o.dx + 3 * px,
                top: o.dy + 29 * px,
                width: 24 * px,
                height: 6 * px,
                child: Center(child: FittedBox(child: Text('NV ${state.playerLevel}${overridden ? '*' : ''}', style: const TextStyle(fontSize: 12, color: kText)))),
              ),
              Positioned(
                key: const Key('xp-bar'),
                left: o.dx + 1 * px,
                top: o.dy + 36 * px,
                width: 27 * px,
                height: 3 * px,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(widthFactor: p.fraction.clamp(0.0, 1.0), child: Container(color: kVeil)),
                ),
              ),
            ],
            fallback: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(color: kOutline.withValues(alpha: 0.9), border: Border.all(color: kVeil, width: 3)),
              child: frame == null ? null : RawImage(image: frame, filterQuality: FilterQuality.none, fit: BoxFit.contain),
            ),
            const SizedBox(height: 2),
            Container(
              width: size,
              color: kOutline.withValues(alpha: 0.9),
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text('NV ${state.playerLevel}${overridden ? '*' : ''}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: kText)),
            ),
            Container(
              key: const Key('xp-bar'),
              width: size,
              height: 4,
              color: kPanelLine,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(widthFactor: p.fraction.clamp(0.0, 1.0), child: Container(color: kSignal)),
            ),
          ],
          )        ));
      },
    );
  }
}

/// As marcações ativas: um sprite pequeno com o tempo que falta. Tocar numa abre o encontro.
class MarkChips extends StatefulWidget {
  const MarkChips({required this.state, required this.nowUtc, required this.sprites, required this.onTap, this.max = 99, super.key});

  final GameState state;
  final int Function() nowUtc;
  final Map<String, ui.Image> sprites;
  final void Function(Mark mark) onTap;

  /// Quantas cabem na zona do HUD (`hud_layout.dart`): as outras esperam.
  final int max;

  @override
  State<MarkChips> createState() => _MarkChipsState();
}

class _MarkChipsState extends State<MarkChips> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  static String _clock(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final now = widget.nowUtc();
        final marks = widget.state.activeMarks(now).take(widget.max).toList();
        if (marks.isEmpty) return const SizedBox.shrink();
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in marks)
              Pressable(
                onTap: () => widget.onTap(m),
                child: Container(
                  key: Key('mark-${m.uid}'),
                  width: 56,
                  height: 52,
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(color: kOutline.withValues(alpha: 0.9), border: Border.all(color: kVeil, width: 2)),
                  child: Column(children: [
                    SizedBox(height: 30, child: widget.sprites[m.speciesId] == null ? null : RawImage(image: widget.sprites[m.speciesId], filterQuality: FilterQuality.none)),
                    Text(_clock(m.secondsLeft(now)), maxLines: 1, style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 1, letterSpacing: 0, color: kSignal)),
                  ]),
                ),
              ),
          ],
        );
      },
    );
  }
}
