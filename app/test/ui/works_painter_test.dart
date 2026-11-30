import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/fnv.dart';
import 'package:kenoma/ui/game/works_painter.dart';
import 'package:kenoma/ui/sprites/map_style.dart' show mapStamps, mapStampLegend;
import 'package:kenoma/world/map_camera.dart';
import 'package:kenoma/world/work_decor.dart';

/// 0.30.1: as quatro obras firmadas no quadro do mapa, em escala de mundo, com o entorno inteiro (nas quantidades da
/// spec), a fumaça, as estrelas e os postes fracos da noite.
void main() {
  const view = ui.Size(412, 915);
  const mpc = 17.6;
  // A 50 m de largura de tela (412 dp): ~ 8,2 dp por metro, 145 dp por célula z21.
  const cam = MapCamera(centerX: 1000, centerY: 1000, pixelsPerCell: 145);
  final works = [
    WorkDraw(uid: 1, kind: 'garden', x: 999.4, y: 999.6, r: 80 / mpc, strength: 1, state: 'firm', footW: 12, footD: 9),
    WorkDraw(uid: 2, kind: 'mine', x: 1000.6, y: 999.6, r: 50 / mpc, strength: 1, state: 'firm'),
    WorkDraw(uid: 3, kind: 'forge', x: 999.4, y: 1000.8, r: 100 / mpc, strength: 1, state: 'firm'),
    WorkDraw(uid: 4, kind: 'observatory', x: 1000.6, y: 1000.8, r: 150 / mpc, strength: 1, state: 'firm', footW: 8, footD: 8),
  ];

  /// O entorno inteiro de cada obra, nas quantidades da spec, espalhado no raio (sem o mapa: a conta do desenho é a mesma).
  List<WorkDecor> decor(WorkDraw w) => [
        for (final (k, (name, n, maxD)) in (kWorkDecor[w.kind] ?? const <(String, int, double)>[]).indexed)
          for (var i = 0; i < n; i++)
            () {
              final h = fnv1a64([w.uid, k, i]);
              final d = ((h >>> 8) & 0xffff) / 65536 * maxD;
              return (kind: name, x: w.x + (((h >>> 24) & 0xffff) / 65536 - 0.5) * 2 * d * w.r, y: w.y + (((h >>> 40) & 0xffff) / 65536 - 0.5) * 2 * d * w.r, d: d, h: h);
            }(),
      ]..sort((a, b) => a.d.compareTo(b.d));
  final lamps = [for (var i = 0; i < 12; i++) (1000.0 + i * 0.4 - 2, 1001.0, 0.4)];

  int frameUs(WorksPainter p, List<WorkDraw> ws, double t, double night) {
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    final sw = Stopwatch()..start();
    p.paintGround(c, view, cam, ws, mpc: mpc, night: night, revision: 1, lamps: lamps);
    p.paintUpright(c, view, cam, ws, mpc: mpc, night: night, sunAltDeg: night > 0 ? -20 : 40, sunAzDeg: 30, revision: 1, cityPx: 2);
    p.paintAir(c, view, cam, ws, mpc: mpc, night: night, t: t, windRad: 1.2);
    final us = sw.elapsedMicroseconds;
    rec.endRecording().dispose();
    return us;
  }

  test('os quatro estados (e a desmontada) e a noite desenham sem erro', () {
    final p = WorksPainter()..decorFor = decor;
    for (final state in ['site', 'firm', 'paused', 'gone']) {
      for (final night in [0.0, 1.0]) {
        final ws = [for (final w in works) WorkDraw(uid: w.uid, kind: w.kind, x: w.x, y: w.y, r: w.r, strength: state == 'site' ? 0 : 0.5, state: state)];
        frameUs(p, ws, 3, night);
      }
    }
  });

  test('0.30.3: a poça de luz da Mina sai da lanterna da boca (os 2 × 2 pixels de neon do carimbo)', () {
    final (x, y) = WorksPainter.mineLantern;
    final rows = mapStamps['work_mine']!, legend = mapStampLegend['work_mine']!;
    for (final (r, col) in [(y - 1, x - 1), (y - 1, x), (y, x - 1), (y, x)]) {
      expect(legend[rows[r.toInt()][col.toInt()]], startsWith('neon_'), reason: 'linha $r, coluna $col');
    }
  });

  // 0.30.4: à noite, nenhuma peça do entorno sai sem o tom do mapa. O tom multiplica (`#3f4a8c` na noite cheia), então
  // nenhum pixel opaco passa de r 63, g 74, b 140; uma peça sem o tom (o branco, a pedra clara) passa.
  for (final kind in kDecorSurfaces.keys) {
    testWidgets('0.30.4: $kind sai no tom da noite', (tester) async {
      final w = WorkDraw(uid: 9, kind: 'mine', x: 1000, y: 1000, r: 50 / mpc, strength: 1, state: 'gone');
      final p = WorksPainter()..decorFor = (_) => [(kind: kind, x: 1000.0, y: 1000.0, d: 0.0, h: 0x9e3779b97f4a7c15)];
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      p.paintGround(c, view, cam, [w], mpc: mpc, night: 1, revision: 1);
      p.paintUpright(c, view, cam, [w], mpc: mpc, night: 1, sunAltDeg: -20, sunAzDeg: 30, revision: 1, cityPx: 2);
      final img = rec.endRecording().toImageSync(view.width.toInt(), view.height.toInt());
      // Pré-multiplicado: a fuligem é translúcida; o teto de cada canal cai junto com o alfa do pixel.
      final px = (await tester.runAsync(() => img.toByteData()))!;
      var drawn = 0;
      for (var i = 0; i < px.lengthInBytes; i += 4) {
        final a = px.getUint8(i + 3);
        if (a == 0) continue;
        drawn++;
        for (final (k, cap) in [(0, 63), (1, 74), (2, 140)]) {
          expect(px.getUint8(i + k), lessThanOrEqualTo(cap * a / 255 + 2), reason: '$kind: pixel ${i ~/ 4}, canal $k, sem o tom');
        }
      }
      expect(drawn, greaterThan(0), reason: '$kind não saiu na tela');
      img.dispose();
    });
  }

  test('custo: as quatro obras firmadas com o entorno inteiro, de dia e de noite, cabem em 1 ms por quadro', tags: 'perf', () {
    final p = WorksPainter()..decorFor = decor;
    for (var i = 0; i < 60; i++) {
      frameUs(p, works, i / 60, i.isEven ? 0 : 1); // aquece: as imagens dos carimbos e o entorno são feitos uma vez
    }
    final us = [for (var i = 0; i < 300; i++) frameUs(p, works, i / 60, (i ~/ 150).toDouble())]..sort();
    final mean = us.reduce((a, b) => a + b) / us.length;
    // ignore: avoid_print
    print('obras no quadro: média ${(mean / 1000).toStringAsFixed(3)} ms, p95 ${(us[(us.length * 0.95).floor()] / 1000).toStringAsFixed(3)} ms');
    expect(mean, lessThan(1000));
  });
}
