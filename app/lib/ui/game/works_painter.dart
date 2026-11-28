/// O desenho das obras no mundo no mapa (0.30.0, spec do criativo): a obra de pé no estado dela (canteiro, firmada,
/// pausada) com sombra, o tom da noite e as luzes; o entorno, que aparece do centro para fora conforme o efeito cresce e
/// some de fora para dentro quando esmaece (a Horta esverdeia o chão e espalha canteiros e árvores, a Mina revira a
/// terra e deixa entulho, a Forja suja o chão de fuligem e solta a coluna de fumaça, o Observatório pisca no chão à
/// noite). Só o dono vê: nada disto vai para o mundo base. Os carimbos são os de `map_style.dart`. Só desenha.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import '../../core/fnv.dart';
import '../../world/lab_block.dart' show shadowOffset;
import '../../world/map_camera.dart';
import '../lab/lab_art.dart' show labColor;
import '../sprites/map_style.dart' show mapStamps, mapStampLegend, lightsOn;

/// Uma obra para o quadro: onde (células z21), o raio em células, o tamanho do efeito (0 a 1) e o estado.
class WorkDraw {
  const WorkDraw({required this.uid, required this.kind, required this.x, required this.y, required this.r, required this.strength, required this.state});

  final int uid;
  final String kind;
  final double x, y, r, strength;

  /// `site` (canteiro), `firm` (firmada e em dia) ou `paused`.
  final String state;
}

/// Uma peça do entorno: o carimbo (ou `green`, o chão verde; `glint`, a cintilação), a posição e a distância relativa
/// ao centro (0 a 1): ela aparece quando o efeito chega a [d].
typedef _Deco = ({String kind, double x, double y, double d, int h});

const _nightTint = ui.Color(0xFF3F4A8C);
const _neonKeys = {'neon_a', 'neon_b', 'neon_c'};

class WorksPainter {
  final _imgs = <String, ui.Image>{};
  final _layouts = <(int, String, int), List<_Deco>>{};

  /// O chão verde da Horta em caminhos nas coordenadas do mapa (células z21), um por tom, guardados pelo tamanho do efeito
  /// em degraus de 5%: duas chamadas por quadro em vez de uma por mancha.
  final _greenPaths = <(int, int, int), List<ui.Path>>{};

  /// Quanto tempo levou o último quadro das obras (microssegundos), para o teste de custo e o debug.
  int lastUs = 0;

  /// O carimbo [name] com as luzes apagadas (`neon_*` → `neon_off`) ou só as luzes ([glow]), com as cores da paleta.
  ui.Image _img(String name, {bool glow = false}) => _imgs.putIfAbsent('$name|$glow', () {
        final rows = mapStamps[name] ?? const ['O'];
        final legend = mapStampLegend[name] ?? const {};
        final rec = ui.PictureRecorder();
        final c = ui.Canvas(rec);
        var w = 1;
        for (final (y, row) in rows.indexed) {
          w = math.max(w, row.length);
          for (var x = 0; x < row.length; x++) {
            final ch = row[x];
            if (ch == '.') continue;
            final key = legend[ch] ?? 'outline';
            final neon = _neonKeys.contains(key);
            if (glow != neon) continue;
            c.drawRect(ui.Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), ui.Paint()..color = ui.Color(labColor(!glow && neon ? 'neon_off' : key))..isAntiAlias = false);
          }
        }
        return rec.endRecording().toImageSync(w, rows.length);
      });

  bool _hasGlow(String name) => (mapStampLegend[name] ?? const {}).values.any(_neonKeys.contains);

  /// O entorno de uma obra, fixo pelo uid (sorteios FNV), sem nada onde [okAt] recusa (asfalto, prédio, água).
  List<_Deco> _layout(WorkDraw w, int revision, bool Function(double x, double y) okAt) {
    if (_layouts.length > 32) _layouts.clear(); // revisões velhas dos tiles
    return _layouts.putIfAbsent((w.uid, w.kind, revision), () {
        final out = <_Deco>[];
        void scatter(String kind, int n, double maxD, int salt) {
          var placed = 0;
          for (var i = 0; i < n * 6 && placed < n; i++) {
            final h = fnv1a64([w.uid, salt, i]);
            final d = math.sqrt(((h >>> 8) & 0xffff) / 65536) * maxD, a = ((h >>> 24) & 0xffff) / 65536 * 2 * math.pi;
            final x = w.x + math.cos(a) * d * w.r, y = w.y + math.sin(a) * d * w.r;
            if (d < 0.12 || !okAt(x, y)) continue; // o miolo é da obra
            out.add((kind: kind, x: x, y: y, d: d, h: h));
            placed++;
          }
        }

        switch (w.kind) {
          case 'garden':
            // O chão esverdeia em manchas de um quarto de célula z21 (uns 4 m): 60% no centro, 15% na borda.
            const q = 0.25;
            final r = (w.r / q).ceil();
            final gx = (w.x / q).floor(), gy = (w.y / q).floor();
            for (var cy = gy - r; cy <= gy + r; cy++) {
              for (var cx = gx - r; cx <= gx + r; cx++) {
                final x = cx * q, y = cy * q;
                final dx = x + q / 2 - w.x, dy = y + q / 2 - w.y, d = math.sqrt(dx * dx + dy * dy) / w.r;
                final h = fnv1a64([w.uid, 11, cx, cy]);
                if (d <= 1 && ((h >>> 16) & 0xffff) / 65536 < 0.6 - 0.45 * d && okAt(x + q / 2, y + q / 2)) out.add((kind: 'green', x: x, y: y, d: d, h: h));
              }
            }
            scatter('work_bed', 10, 1, 1);
            scatter('tree_a', 4, 1, 2);
            scatter('tree_b', 2, 1, 3);
          case 'mine':
            scatter('work_dirt', 8, 1, 1);
            scatter('work_rubble', 3, 1, 2);
          case 'forge':
            scatter('oil', 6, 30 / 100, 1);
          case 'observatory':
            scatter('glint', 16, 1, 1);
        }
        out.sort((a, b) => a.d.compareTo(b.d));
        return out;
      });
  }

  /// O chão: o verde da Horta, os canteiros, a terra revirada e a fuligem. Por baixo de tudo que anda.
  void paintGround(ui.Canvas c, ui.Size view, MapCamera cam, List<WorkDraw> works, {required double px, required double night, required int revision, required bool Function(double x, double y) okAt}) {
    final sw = Stopwatch()..start();
    final tint = _tint(night);
    for (final w in works) {
      if (w.state == 'site' || w.strength <= 0 || !_near(cam, view, w, px)) continue;
      final layout = _layout(w, revision, okAt);
      if (w.kind == 'garden') _green(c, view, cam, w, layout, revision, tint);
      for (final d in layout) {
        if (d.d > w.strength) break;
        if (d.kind == 'glint' || d.kind == 'green' || !_ground(d.kind)) continue;
        _stamp(c, view, cam, d.kind, d.x, d.y, px, tint, center: true);
      }
    }
    lastUs = sw.elapsedMicroseconds;
  }

  void _green(ui.Canvas c, ui.Size view, MapCamera cam, WorkDraw w, List<_Deco> layout, int revision, ui.Color tint) {
    if (_greenPaths.length > 64) _greenPaths.clear();
    final step = (w.strength * 20).floor();
    final paths = _greenPaths.putIfAbsent((w.uid, revision, step), () {
      final ps = [ui.Path(), ui.Path()];
      for (final d in layout) {
        if (d.d > step / 20) break;
        if (d.kind == 'green') ps[d.h & 1].addRect(ui.Rect.fromLTWH(d.x, d.y, 0.25, 0.25));
      }
      return ps;
    });
    c.save();
    c.translate(view.width / 2, view.height / 2);
    c.rotate(cam.rotation);
    c.scale(cam.pixelsPerCell);
    c.translate(-cam.centerX, -cam.centerY);
    // Um tom só (o `yard` do mapa): dois tons alternados liam como tabuleiro.
    final col = ui.Color(labColor('yard'));
    final paint = ui.Paint()..color = ui.Color.from(alpha: 0.42, red: col.r * tint.r, green: col.g * tint.g, blue: col.b * tint.b)..isAntiAlias = false;
    for (final path in paths) {
      c.drawPath(path, paint);
    }
    c.restore();
  }

  /// De pé: a obra no estado dela e as árvores e o entulho do entorno, os mais baixos na tela por cima.
  void paintUpright(ui.Canvas c, ui.Size view, MapCamera cam, List<WorkDraw> works, {required double px, required double night, required double sunAltDeg, required double sunAzDeg, required int revision, required bool Function(double x, double y) okAt}) {
    final sw = Stopwatch()..start();
    final tint = _tint(night), lit = lightsOn(sunAltDeg);
    final items = <(double, void Function())>[];
    for (final w in works) {
      if (!_near(cam, view, w, px)) continue;
      final name = switch (w.state) { 'site' => 'work_${w.kind}_site', 'paused' => 'work_${w.kind}_paused', _ => 'work_${w.kind}' };
      final (_, sy) = cam.cellToScreen(w.x, w.y, view.width, view.height);
      items.add((sy, () {
        _shadow(c, view, cam, name, w.x, w.y, px, sunAltDeg, sunAzDeg, cam.rotation);
        _stamp(c, view, cam, name, w.x, w.y, px, tint, glow: lit && _hasGlow(name));
      }));
      if (w.state == 'site' || w.strength <= 0) continue;
      for (final d in _layout(w, revision, okAt)) {
        if (d.d > w.strength) break;
        if (_ground(d.kind) || d.kind == 'glint') continue;
        final (_, dy) = cam.cellToScreen(d.x, d.y, view.width, view.height);
        items.add((dy, () {
          _shadow(c, view, cam, d.kind, d.x, d.y, px, sunAltDeg, sunAzDeg, cam.rotation);
          _stamp(c, view, cam, d.kind, d.x, d.y, px, tint);
        }));
      }
    }
    items.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, draw) in items) {
      draw();
    }
    lastUs += sw.elapsedMicroseconds;
  }

  /// No ar: a coluna de fumaça da Forja firmada (vista de longe) e, à noite, as cintilações do Observatório.
  void paintAir(ui.Canvas c, ui.Size view, MapCamera cam, List<WorkDraw> works, {required double px, required double night, required double t, required double windRad, required int revision, required bool Function(double x, double y) okAt}) {
    final sw = Stopwatch()..start();
    for (final w in works) {
      if (w.state != 'firm') continue;
      if (w.kind == 'forge') _smoke(c, view, cam, w, px, night, t, windRad);
      if (w.kind == 'observatory' && night > 0.35 && _near(cam, view, w, px)) {
        final p = ui.Paint()..color = ui.Color(labColor('lamp_glow_lit'))..isAntiAlias = false;
        for (final d in _layout(w, revision, okAt)) {
          if (d.d > w.strength) break;
          if (d.kind != 'glint' || ((t + (d.h & 0xff) / 64) % 4) >= 1) continue;
          final (x, y) = cam.cellToScreen(d.x, d.y, view.width, view.height);
          c.drawRect(ui.Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), px, px), p);
        }
      }
    }
    lastUs += sw.elapsedMicroseconds;
  }

  /// A fumaça (spec do criativo): 14 baforadas vivas, uma a cada 1,1 s, vida de 15 s, subindo 6 px de arte por segundo,
  /// de 3 a 9 px, em três tons por terço da altura; balanço de 2 px e inclinação até 16 px para o lado do vento.
  void _smoke(ui.Canvas c, ui.Size view, MapCamera cam, WorkDraw w, double px, double night, double t, double windRad) {
    final img = _img('work_forge');
    final (bx, by) = cam.cellToScreen(w.x, w.y, view.width, view.height);
    // A saída da chaminé: (15, 1) no carimbo, com a âncora no centro da base.
    final ox = bx + (15 - img.width / 2) * px, oy = by - (img.height - 1) * px;
    if (ox < -60 * px || ox > view.width + 60 * px || oy < -40 * px || oy - 100 * px > view.height) return;
    const life = 15.0, every = 1.1;
    final cols = [labColor('sacred_dark'), labColor('neon_off'), labColor('cloud_shade')];
    final alphas = [1.0, 0.7, 0.4];
    final lean = math.sin(windRad), q = math.max(px, 1.5);
    final paint = ui.Paint()..isAntiAlias = false;
    for (var k = 0; k < 14; k++) {
      final born = ((t / every).floor() - k) * every;
      final age = t - born;
      if (age < 0 || age > life) continue;
      final u = age / life;
      final rise = age * 6, size = (3 + 6 * u).roundToDouble();
      final sway = math.sin((born + age) * 1.3) * 2;
      final x = ox + (sway + lean * 16 * u) * px, y = oy - rise * px;
      final third = (u * 3).floor().clamp(0, 2);
      final col = night > 0.35 && k == 0 ? labColor('wall_bare') : cols[third];
      paint.color = ui.Color(col).withValues(alpha: alphas[third]);
      final s = math.max(size * px, 3.0), r = ui.Rect.fromCenter(center: ui.Offset((x / q).roundToDouble() * q, (y / q).roundToDouble() * q), width: s, height: s);
      // Quadrado de cantos em degrau: o miolo e uma cruz um pixel de arte maior.
      c.drawRect(r.deflate(px), paint);
      c.drawRect(ui.Rect.fromLTRB(r.left + px, r.top, r.right - px, r.bottom), paint);
      c.drawRect(ui.Rect.fromLTRB(r.left, r.top + px, r.right, r.bottom - px), paint);
    }
  }

  static bool _ground(String kind) => kind == 'green' || kind == 'work_bed' || kind == 'work_dirt' || kind == 'oil';

  static ui.Color _tint(double night) => ui.Color.lerp(const ui.Color(0xFFFFFFFF), _nightTint, night)!;

  /// A obra (com o raio) toca a tela?
  static bool _near(MapCamera cam, ui.Size view, WorkDraw w, double px) {
    final (x, y) = cam.cellToScreen(w.x, w.y, view.width, view.height);
    final m = w.r * cam.pixelsPerCell + 40 * px;
    return x > -m && y > -m && x < view.width + m && y < view.height + m;
  }

  /// Um carimbo com a base no ponto (ou o centro, os de chão), no tom da hora; à noite, as luzes por cima sem tom.
  void _stamp(ui.Canvas c, ui.Size view, MapCamera cam, String name, double x, double y, double px, ui.Color tint, {bool center = false, bool glow = false}) {
    final img = _img(name);
    final (sx, sy) = cam.cellToScreen(x, y, view.width, view.height);
    final w = img.width * px, h = img.height * px;
    final dst = ui.Rect.fromLTWH((sx - w / 2).roundToDouble(), (center ? sy - h / 2 : sy - h).roundToDouble(), w, h);
    if (!dst.overlaps(ui.Offset.zero & view)) return;
    final src = ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
    c.drawImageRect(img, src, dst, ui.Paint()..filterQuality = ui.FilterQuality.none..colorFilter = ui.ColorFilter.mode(tint, ui.BlendMode.modulate));
    if (glow) c.drawImageRect(_img(name, glow: true), src, dst, ui.Paint()..filterQuality = ui.FilterQuality.none);
  }

  /// A sombra de dia, como a dos prédios: a silhueta escura deslocada para o lado oposto ao sol.
  void _shadow(ui.Canvas c, ui.Size view, MapCamera cam, String name, double x, double y, double px, double alt, double az, double rot) {
    final img = _img(name);
    final off = shadowOffset(alt, az, img.height * 0.35, rotationRad: rot);
    if (off == null) return;
    final (sx, sy) = cam.cellToScreen(x, y, view.width, view.height);
    final w = img.width * px, h = img.height * px * 0.35;
    final dst = ui.Rect.fromLTWH((sx - w / 2 + off.$1 * px).roundToDouble(), (sy - h + off.$2 * px).roundToDouble(), w, h);
    c.drawImageRect(img, ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), dst,
        ui.Paint()..filterQuality = ui.FilterQuality.none..colorFilter = const ui.ColorFilter.mode(ui.Color(0x401A1424), ui.BlendMode.srcIn));
  }
}
