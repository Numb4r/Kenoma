/// Os quadros de uma tira animada num widget (os retratos do Conjurador e do Familiar no Perfil).
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'player_art.dart';
import 'sprite_downscale.dart';

class StripView extends StatefulWidget {
  const StripView({required this.frames, required this.sizeDp, super.key});

  final Future<List<ui.Image>> frames;

  /// O lado pedido; o usado é o múltiplo inteiro de pixels físicos mais perto dele.
  final double sizeDp;

  @override
  State<StripView> createState() => _StripViewState();
}

class _StripViewState extends State<StripView> {
  Timer? _timer;
  int _i = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    // Um Timer na cadência da tira, e não um Ticker: são 6 quadros por segundo, não 60.
    if (!MediaQuery.disableAnimationsOf(context)) {
      _timer = Timer.periodic(Duration(microseconds: 1e6 ~/ kPlayerIdleFps), (_) => setState(() => _i++));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: widget.frames,
        builder: (context, snap) {
          final f = snap.data;
          final side = f == null ? widget.sizeDp : snapSpriteSize(widget.sizeDp, MediaQuery.devicePixelRatioOf(context), f.first.width);
          return SizedBox(
            width: side,
            height: side,
            child: f == null ? null : RawImage(image: f[_i % f.length], fit: BoxFit.fill, filterQuality: FilterQuality.none),
          );
        },
      );
}
