/// 1.0 (M6): o Soberano na tela da Incursão e as Artificiais no Ateliê: tiras de quatro quadros em três camadas (corpo, leds e
/// glow), em pixel inteiro. Com "reduzir movimento", o primeiro quadro.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../flashes.dart';

class SovereignPortrait extends StatelessWidget {
  const SovereignPortrait({required this.id, this.contained = false, this.size = 192, super.key});

  /// `sovereign.oquor`.
  final String id;
  final bool contained;
  final double size;

  @override
  Widget build(BuildContext context) => LayeredStrip(name: 'soberano_${id.split('.').last}_${contained ? 'contain' : 'idle'}', size: size, loop: !contained);
}

/// Uma tira de `assets/art/veil/`: [name].png, [name]_leds.png e [name]_glow.png, quadros quadrados lado a lado.
class LayeredStrip extends StatefulWidget {
  const LayeredStrip({required this.name, required this.size, this.loop = true, this.fps = 5, super.key});

  final String name;
  final double size;

  /// `false`: toca uma vez e fica no último quadro.
  final bool loop;
  final double fps;

  @override
  State<LayeredStrip> createState() => _LayeredStripState();
}

class _LayeredStripState extends State<LayeredStrip> with SingleTickerProviderStateMixin {
  static final Map<String, List<ui.Image>> _cache = {};
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: (4000 / widget.fps).round()));
  List<ui.Image>? _layers;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(LayeredStrip old) {
    super.didUpdateWidget(old);
    if (old.name != widget.name) _load();
  }

  Future<void> _load() async {
    final name = widget.name;
    if (!_cache.containsKey(name)) {
      final out = <ui.Image>[];
      for (final end in const ['', '_leds', '_glow']) {
        try {
          final d = await rootBundle.load('assets/art/veil/$name$end.png');
          final codec = await ui.instantiateImageCodec(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes));
          out.add((await codec.getNextFrame()).image);
        } catch (_) {
          // sem a camada (testes sem a arte): o resto aparece
        }
      }
      _cache[name] = out;
    }
    if (!mounted || name != widget.name) return;
    setState(() => _layers = _cache[name]);
    if (reduceFlashes.value) {
      _c.value = widget.loop ? 0 : 1;
    } else {
      widget.loop ? _c.repeat() : _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(animation: _c, builder: (_, _) => CustomPaint(painter: _StripPainter(_layers ?? const [], (_c.value * 4).floor().clamp(0, 3)))),
      );
}

class _StripPainter extends CustomPainter {
  const _StripPainter(this.layers, this.frame);

  final List<ui.Image> layers;
  final int frame;

  @override
  void paint(Canvas canvas, Size size) {
    for (final img in layers) {
      final f = img.height.toDouble();
      canvas.drawImageRect(img, Rect.fromLTWH(frame * f, 0, f, f), Offset.zero & size, Paint()..filterQuality = FilterQuality.none);
    }
  }

  @override
  bool shouldRepaint(_StripPainter old) => old.frame != frame || old.layers != layers;
}
