import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/ui/game/works_painter.dart';
import 'package:kenoma/world/map_camera.dart';

/// 0.30.0: as quatro obras firmadas no quadro do mapa, com o entorno inteiro, a fumaça e as luzes da noite.
void main() {
  const view = ui.Size(412, 915);
  // O zoom de jogo (50 m de largura em Campinas: ~ 2,9 células z21 por 50 m... a escala padrão de 16 px por célula) e as
  // quatro obras na tela, uma em cada canto do miolo.
  const cam = MapCamera(centerX: 1000, centerY: 1000, pixelsPerCell: 16);
  const works = [
    WorkDraw(uid: 1, kind: 'garden', x: 995, y: 995, r: 4.5, strength: 1, state: 'firm'),
    WorkDraw(uid: 2, kind: 'mine', x: 1005, y: 995, r: 2.8, strength: 1, state: 'firm'),
    WorkDraw(uid: 3, kind: 'forge', x: 995, y: 1008, r: 5.7, strength: 1, state: 'firm'),
    WorkDraw(uid: 4, kind: 'observatory', x: 1005, y: 1008, r: 8.5, strength: 1, state: 'firm'),
  ];

  int frameUs(WorksPainter p, double t, double night) {
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    final sw = Stopwatch()..start();
    p.paintGround(c, view, cam, works, px: 2, night: night, revision: 1, okAt: (_, _) => true);
    p.paintUpright(c, view, cam, works, px: 2, night: night, sunAltDeg: night > 0 ? -20 : 40, sunAzDeg: 30, revision: 1, okAt: (_, _) => true);
    p.paintAir(c, view, cam, works, px: 2, night: night, t: t, windRad: 1.2, revision: 1, okAt: (_, _) => true);
    final us = sw.elapsedMicroseconds;
    rec.endRecording().dispose();
    return us;
  }

  test('os três estados e a noite desenham sem erro', () {
    final p = WorksPainter();
    for (final state in ['site', 'firm', 'paused']) {
      for (final night in [0.0, 1.0]) {
        final rec = ui.PictureRecorder();
        final c = ui.Canvas(rec);
        final ws = [for (final w in works) WorkDraw(uid: w.uid, kind: w.kind, x: w.x, y: w.y, r: w.r, strength: state == 'site' ? 0 : 0.5, state: state)];
        p.paintGround(c, view, cam, ws, px: 2, night: night, revision: 1, okAt: (_, _) => true);
        p.paintUpright(c, view, cam, ws, px: 2, night: night, sunAltDeg: 30, sunAzDeg: 90, revision: 1, okAt: (_, _) => true);
        p.paintAir(c, view, cam, ws, px: 2, night: night, t: 3, windRad: 0, revision: 1, okAt: (_, _) => true);
        rec.endRecording().dispose();
      }
    }
  });

  test('custo: as quatro obras firmadas, de dia e de noite, cabem em 1 ms por quadro', tags: 'perf', () {
    final p = WorksPainter();
    for (var i = 0; i < 60; i++) {
      frameUs(p, i / 60, i.isEven ? 0 : 1); // aquece: as imagens dos carimbos e o entorno são feitos uma vez
    }
    final us = [for (var i = 0; i < 300; i++) frameUs(p, i / 60, (i ~/ 150).toDouble())]..sort();
    final mean = us.reduce((a, b) => a + b) / us.length;
    // ignore: avoid_print
    print('obras no quadro: média ${(mean / 1000).toStringAsFixed(3)} ms, p95 ${(us[(us.length * 0.95).floor()] / 1000).toStringAsFixed(3)} ms');
    expect(mean, lessThan(1000));
  });
}
