import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/dev/frame_stats.dart';

import 'dart:ui' show FrameTiming;

FrameTiming frame(int build, int raster) => FrameTiming(vsyncStart: 0, buildStart: 0, buildFinish: build, rasterStart: build, rasterFinish: build + raster, rasterFinishWallTime: build + raster);

void main() {
  test('percentis, quadros atrasados, o teto da lista e zerar', () {
    final f = FrameStats.instance..clear();
    expect(f.rows().single.$2, contains('nenhum'));
    f.add([for (var i = 1; i <= 100; i++) frame(i * 200, 1000)]); // de 0,2 a 20 ms
    final rows = {for (final r in f.rows()) r.$1: r.$2};
    expect(rows['Quadros'], '100');
    expect(rows['Montar (p50 · p95 · p99 · pior)'], '10.2 · 19.0 · 19.8 · 20.0 ms');
    expect(rows['Acima de 16,7 ms'], '17 (17.0%)');
    f.add([for (var i = 0; i < FrameStats.maxFrames; i++) frame(1000, 1000)]);
    expect(f.frames, FrameStats.maxFrames);
    f.clear();
    expect(f.frames, 0);
  });
}
