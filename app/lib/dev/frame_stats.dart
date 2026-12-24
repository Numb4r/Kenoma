/// O tempo de cada quadro (montar e desenhar), para medir o desempenho no celular sem uma build especial. Guarda os últimos
/// [maxFrames]; o roteiro é `docs/medicao-celular.md`.
library;

import 'package:flutter/scheduler.dart';

class FrameStats {
  FrameStats._();

  static final FrameStats instance = FrameStats._();

  static const int maxFrames = 7200; // um minuto a 120 Hz

  final List<double> _build = [], _raster = [];
  bool _started = false;

  void start() {
    if (_started) return;
    _started = true;
    SchedulerBinding.instance.addTimingsCallback(add);
  }

  void add(List<FrameTiming> timings) {
    for (final t in timings) {
      _build.add(t.buildDuration.inMicroseconds / 1000);
      _raster.add(t.rasterDuration.inMicroseconds / 1000);
    }
    final extra = _build.length - maxFrames;
    if (extra > 0) {
      _build.removeRange(0, extra);
      _raster.removeRange(0, extra);
    }
  }

  void clear() {
    _build.clear();
    _raster.clear();
  }

  int get frames => _build.length;

  /// O percentil [p] (0 a 1) de [xs], em milissegundos.
  static double percentile(List<double> xs, double p) {
    final s = [...xs]..sort();
    return s[((s.length - 1) * p).round()];
  }

  List<(String, String)> rows() {
    if (frames == 0) return [('Quadros', 'nenhum medido ainda')];
    String line(List<double> xs) => [for (final p in [0.5, 0.95, 0.99, 1.0]) percentile(xs, p).toStringAsFixed(1)].join(' · ');
    final late = [for (var i = 0; i < frames; i++) if (_build[i] > 16.7 || _raster[i] > 16.7) i].length;
    return [
      ('Quadros', '$frames'),
      ('Montar (p50 · p95 · p99 · pior)', '${line(_build)} ms'),
      ('Desenhar (p50 · p95 · p99 · pior)', '${line(_raster)} ms'),
      ('Acima de 16,7 ms', '$late (${(100 * late / frames).toStringAsFixed(1)}%)'),
    ];
  }
}
