/// O desenho das obras no mundo no mapa (0.30.0; 0.30.1, "obras como marcos", spec do criativo). A obra é uma estrutura no
/// chão em escala de mundo ([kWorkArtPxPerM] pixels de arte por metro, como os prédios: cresce e encolhe com o zoom), no
/// estado dela (canteiro, firmada, pausada), com a sombra projetada do que fica de pé, o tom da noite e as luzes. O
/// entorno são só objetos, cada um numa superfície que faz sentido (`world/work_decor.dart`), aparecendo do centro para fora
/// conforme o efeito cresce e sumindo de fora para dentro quando esmaece; nada de camada de cor. A Forja solta a coluna de
/// fumaça; o Observatório, à noite, enfraquece as poças de luz dos postes no raio e acende estrelas. Só o dono vê.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../core/fnv.dart';
import '../../core/pcg32.dart';
import '../../world/lab_block.dart' show shadowOffset;
import '../../world/map_camera.dart';
import '../../world/work_decor.dart' show WorkDecor;
import '../city/city_ground.dart' show lampPoolScale, paintLampPool;
import '../lab/lab_art.dart' show labColor;
import '../sprites/map_style.dart' show mapStamps, mapStampLegend, lightsOn, workShadow, kForgeSmokeAt;

/// Uma obra para o quadro: onde (células z21, o pé da estrutura), o raio em células, o tamanho do efeito (0 a 1) e o estado.
class WorkDraw {
  const WorkDraw({required this.uid, required this.kind, required this.x, required this.y, required this.r, required this.strength, required this.state, this.footW = 10, this.footD = 8});

  final int uid;
  final String kind;
  final double x, y, r, strength;

  /// `site` (canteiro), `firm` (firmada e em dia), `paused` ou `gone` (desmontada: só o entorno, esmaecendo).
  final String state;

  /// A pegada em metros (o entorno fica fora dela).
  final double footW, footD;
}

/// Pixels de arte por metro das obras e do entorno (a spec do criativo).
const double kWorkArtPxPerM = 3;

const _nightTint = ui.Color(0xFF3F4A8C);
const _neonKeys = {'neon_a', 'neon_b', 'neon_c'};

/// O que fica no chão; o resto fica de pé (ordenado pela linha do pé, com sombra).
const _groundKinds = {'work_bed', 'work_dirt', 'work_track', 'work_track_b', 'work_soot', 'work_soot_small', 'pebble', 'tuft', 'tuft_b', 'flower_a', 'flower_b', 'flower_c', 'work_sprout', 'work_pond', 'work_swept'};

class WorksPainter {
  final _imgs = <String, ui.Image>{};
  final _layouts = <(int, String, int), List<WorkDecor>>{};

  /// O entorno de uma obra (o mapa dá, lido do desenho em volta; `workDecor`).
  List<WorkDecor> Function(WorkDraw w) decorFor = (_) => const [];

  /// Quanto tempo levou o último quadro das obras (microssegundos).
  int lastUs = 0;

  /// O carimbo [name] com as luzes apagadas (`neon_*` → `neon_off`) ou só as luzes ([glow]).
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

  /// 0.30.2: a fuligem da Forja, por código (spec do criativo): mancha irregular `#4a4038`, sem contorno nem xadrez, a
  /// união de 4 elipses (uma central e três satélites pelo hash), com o alfa em três degraus (miolo 0,42, meio 0,28, borda
  /// 0,14 roída por hash). 3 tamanhos × 4 formas, guardadas.
  ui.Image _soot(int h, double d, {bool small = false}) {
    const sizes = [(8, 5), (12, 8), (17, 11)];
    final pick = (h >>> 4) & 1;
    final size = small ? 0 : d < 0.3 ? 1 + pick : d > 0.7 ? pick : 1, shape = (h >>> 6) & 3;
    return _imgs.putIfAbsent('soot|$size|$shape', () {
      final (w, ht) = sizes[size];
      final r = Pcg32(fnv1a64([size, shape, 0x500e]), saltKenoma);
      final ells = [
        (w / 2, ht / 2, w * 0.3, ht * 0.3),
        for (var i = 0; i < 3; i++)
          () {
            final a = r.nextFloat() * 2 * math.pi, off = r.nextFloat() * 0.4;
            final k = 0.35 + r.nextFloat() * 0.2;
            return (w / 2 + math.cos(a) * off * w / 2, ht / 2 + math.sin(a) * off * ht / 2, w * k / 2, ht * k / 2);
          }(),
      ];
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      final p = ui.Paint()..isAntiAlias = false;
      for (var y = 0; y < ht; y++) {
        for (var x = 0; x < w; x++) {
          var f = 0.0;
          for (final (cx, cy, rx, ry) in ells) {
            final dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry;
            f = math.max(f, 1 - (dx * dx + dy * dy));
          }
          final a = f > 0.55 ? 0.42 : f > 0.25 ? 0.28 : f > 0.05 ? 0.14 : 0.0;
          if (a == 0 || (a == 0.14 && (fnv1a64([size, shape, x, y]) & 0xff) < 90)) continue; // a borda roída (35%)
          c.drawRect(ui.Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), p..color = const ui.Color(0xFF4A4038).withValues(alpha: a));
        }
      }
      return rec.endRecording().toImageSync(w, ht);
    });
  }

  /// A fuligem de muro: 9 px no pé da parede, colunas de 2 a 6 px (a lista girada pelo hash), `#3a322c` com alfa de 0,45
  /// embaixo caindo até 0,10 no topo de cada coluna.
  ui.Image _sootWall(int h) {
    final v = h & 3;
    return _imgs.putIfAbsent('sootwall|$v', () {
      const heights = [2, 5, 3, 6, 4, 2, 5, 3, 6];
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      final p = ui.Paint()..isAntiAlias = false;
      for (var x = 0; x < 9; x++) {
        final hgt = heights[(x + v * 2) % heights.length];
        for (var k = 0; k < hgt; k++) {
          final a = 0.45 - (0.35 * k / math.max(1, hgt - 1));
          c.drawRect(ui.Rect.fromLTWH(x.toDouble(), 5.0 - k, 1, 1), p..color = const ui.Color(0xFF3A322C).withValues(alpha: a));
        }
      }
      return rec.endRecording().toImageSync(9, 6);
    });
  }

  /// O quanto a fuligem pesa pela distância ao centro ([d], fração do raio): inteira até 0,15, caindo até 0,45 na borda.
  static double sootWeight(double d) => d <= 0.15 ? 1.0 : 1 - 0.55 * ((d - 0.15) / 0.85).clamp(0.0, 1.0);

  bool _hasGlow(String name) => (mapStampLegend[name] ?? const {}).values.any(_neonKeys.contains);

  List<WorkDecor> _layout(WorkDraw w, int revision) {
    if (_layouts.length > 32) _layouts.clear(); // revisões velhas dos tiles
    return _layouts.putIfAbsent((w.uid, w.kind, revision), () => decorFor(w));
  }

  /// O tamanho de um pixel de arte na tela (dp), em escala de mundo: [kWorkArtPxPerM] pixels por metro.
  static double artPx(MapCamera cam, double mpc) => cam.pixelsPerCell / mpc / kWorkArtPxPerM;

  /// O chão: canteiros, mudas, grama e flores, terra revirada, trilhas, pedras e fuligem. À noite, as poças de luz dos
  /// postes no raio do Observatório enfraquecem ([lamps]: os postes no raio e o fator de cada um, de 0,4 a 1).
  void paintGround(ui.Canvas c, ui.Size view, MapCamera cam, List<WorkDraw> works, {required double mpc, required double night, required int revision, List<(double, double, double)> lamps = const []}) {
    final sw = Stopwatch()..start();
    final tint = _tint(night), px = artPx(cam, mpc);
    for (final w in works) {
      if (w.state == 'site' || w.strength <= 0 || !_near(cam, view, w)) continue;
      for (final d in _layout(w, revision)) {
        if (d.d > w.strength) break;
        if (d.kind == 'work_soot' || d.kind == 'work_soot_small') {
          _image(c, view, cam, _soot(d.h, d.d, small: d.kind == 'work_soot_small'), d.x, d.y, px, tint, alpha: sootWeight(d.d), mirror: (d.h >>> 9) & 1 == 1);
        } else if (_groundKinds.contains(d.kind)) {
          _stamp(c, view, cam, d.kind, d.x, d.y, px, tint);
        }
      }
    }
    if (lamps.isNotEmpty && night > 0.35) {
      // A poça de luz do poste (city_ground) fica com 40% do alfa e 75% do raio: um disco do tom da noite por cima apaga a
      // borda e escurece o miolo. A cabeça do poste continua acesa.
      // Multiplicar (não pintar por cima): escurece o amarelo da poça sem pôr azul no chão em volta.
      final r = 4.5 / mpc * cam.pixelsPerCell;
      for (final (x, y, f) in lamps) {
        if (f >= 0.99) continue;
        final (sx, sy) = cam.cellToScreen(x, y, view.width, view.height);
        final k = (1 - f) * night;
        c.drawCircle(ui.Offset(sx, sy), r, ui.Paint()..color = ui.Color.lerp(const ui.Color(0xFFFFFFFF), const ui.Color(0xFF6E6A8A), k)!..blendMode = ui.BlendMode.multiply);
      }
    }
    lastUs = sw.elapsedMicroseconds;
  }

  /// De pé: a obra no estado dela, as mudas, árvores, entulho e a fuligem de muro, os mais baixos na tela por cima.
  ///
  /// [cityPx]: o lado de um pixel de arte da cidade na tela, para a poça de luz da lanterna da Mina sair do tamanho da dos
  /// postes.
  void paintUpright(ui.Canvas c, ui.Size view, MapCamera cam, List<WorkDraw> works, {required double mpc, required double night, required double sunAltDeg, required double sunAzDeg, required int revision, required double cityPx}) {
    final sw = Stopwatch()..start();
    final tint = _tint(night), lit = lightsOn(sunAltDeg), px = artPx(cam, mpc);
    final items = <(double, void Function())>[];
    for (final w in works) {
      if (!_near(cam, view, w)) continue;
      if (w.state != 'gone') {
        final name = switch (w.state) { 'site' => 'work_${w.kind}_site', 'paused' => 'work_${w.kind}_paused', _ => 'work_${w.kind}' };
        final mask = w.state == 'site' ? 'work_${w.kind}_site_shadow' : 'work_${w.kind}_shadow';
        final (_, sy) = cam.cellToScreen(w.x, w.y, view.width, view.height);
        items.add((sy, () {
          final sh = workShadow[w.kind];
          if (sh != null && mapStamps.containsKey(mask)) _castShadow(c, view, cam, mask, w.x, w.y, px, sh.$1, sunAltDeg, sunAzDeg);
          final glow = lit && w.state == 'firm' && _hasGlow(name);
          _stamp(c, view, cam, name, w.x, w.y, px, tint, glow: glow);
          if (glow && w.kind == 'mine') _lanternPool(c, view, cam, w, px, mpc, cityPx);
        }));
      }
      if (w.state == 'site' || w.strength <= 0) continue;
      for (final d in _layout(w, revision)) {
        if (d.d > w.strength) break;
        if (_groundKinds.contains(d.kind)) continue;
        final (_, dy) = cam.cellToScreen(d.x, d.y, view.width, view.height);
        items.add((dy, () {
          if (d.kind == 'work_soot_wall') return _image(c, view, cam, _sootWall(d.h), d.x, d.y, px, tint, alpha: sootWeight(d.d));
          _castShadow(c, view, cam, d.kind, d.x, d.y, px, _img(d.kind).height - 1, sunAltDeg, sunAzDeg);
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

  /// No ar: a coluna de fumaça da Forja firmada (vista de longe) e, à noite, as estrelas do Observatório no raio (1 por
  /// bloco de 40 × 40 px de arte no centro, caindo até zero na borda; acesas 3 s de cada 4).
  void paintAir(ui.Canvas c, ui.Size view, MapCamera cam, List<WorkDraw> works, {required double mpc, required double night, required double t, required double windRad}) {
    final sw = Stopwatch()..start();
    final px = artPx(cam, mpc);
    for (final w in works) {
      if (w.state != 'firm') continue;
      if (w.kind == 'forge') _smoke(c, view, cam, w, px, night, t, windRad);
      if (w.kind == 'observatory' && night > 0.35 && _near(cam, view, w)) _stars(c, view, cam, w, mpc, night, t);
    }
    lastUs += sw.elapsedMicroseconds;
  }

  void _stars(ui.Canvas c, ui.Size view, MapCamera cam, WorkDraw w, double mpc, double night, double t) {
    final blockCells = 40 / kWorkArtPxPerM / mpc; // 40 px de arte em células z21
    final n = (math.pi * w.r * w.r / (blockCells * blockCells) / 3).round(); // densidade média do disco com a queda linear
    final p = ui.Paint()..isAntiAlias = false;
    final q = math.max(1.0, artPx(cam, mpc));
    for (var i = 0; i < n; i++) {
      final h = fnv1a64([w.uid, 91, i]);
      final rr = ((h >>> 8) & 0xffff) / 65536, ang = ((h >>> 24) & 0xffff) / 65536 * 2 * math.pi;
      final d = 1 - math.sqrt(1 - rr); // mais perto do centro, caindo até a borda
      if (d > w.strength) continue;
      if (((t + (h >>> 40 & 0xff) / 64) % 4) >= 3) continue;
      final (sx, sy) = cam.cellToScreen(w.x + math.cos(ang) * d * w.r, w.y + math.sin(ang) * d * w.r, view.width, view.height);
      if (sx < 0 || sy < 0 || sx > view.width || sy > view.height) continue;
      p.color = ui.Color(labColor(i % 10 < 7 ? 'lamp_glow_lit' : 'window_on_cool')).withValues(alpha: night);
      final o = ui.Offset(sx.roundToDouble(), sy.roundToDouble());
      c.drawRect(ui.Rect.fromLTWH(o.dx, o.dy, q, q), p);
      if (i % 6 == 0) {
        p.color = p.color.withValues(alpha: 0.5 * night);
        c.drawRect(ui.Rect.fromLTWH(o.dx - q, o.dy, q, q), p);
        c.drawRect(ui.Rect.fromLTWH(o.dx + q, o.dy, q, q), p);
        c.drawRect(ui.Rect.fromLTWH(o.dx, o.dy - q, q, q), p);
        c.drawRect(ui.Rect.fromLTWH(o.dx, o.dy + q, q, q), p);
      }
    }
  }

  /// A fumaça (spec do criativo): 14 baforadas vivas, uma a cada 1,1 s, vida de 15 s, subindo 6 px de arte por segundo,
  /// de 4 a 12 px, em três tons por terço da altura; balanço e inclinação até 16 px para o lado do vento.
  void _smoke(ui.Canvas c, ui.Size view, MapCamera cam, WorkDraw w, double px, double night, double t, double windRad) {
    final img = _img('work_forge');
    final (bx, by) = cam.cellToScreen(w.x, w.y, view.width, view.height);
    final ox = bx + (kForgeSmokeAt.$1 - img.width / 2) * px, oy = by - (img.height - kForgeSmokeAt.$2) * px;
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
      final rise = age * 6, size = (4 + 8 * u).roundToDouble();
      final sway = math.sin((born + age) * 1.3) * 2;
      final x = ox + (sway + lean * 16 * u) * px, y = oy - rise * px;
      final third = (u * 3).floor().clamp(0, 2);
      final col = night > 0.35 && k == 0 ? labColor('wall_bare') : cols[third];
      paint.color = ui.Color(col).withValues(alpha: alphas[third]);
      final s = math.max(size * px, 3.0), r = ui.Rect.fromCenter(center: ui.Offset((x / q).roundToDouble() * q, (y / q).roundToDouble() * q), width: s, height: s);
      c.drawRect(r.deflate(px), paint);
      c.drawRect(ui.Rect.fromLTRB(r.left + px, r.top, r.right - px, r.bottom), paint);
      c.drawRect(ui.Rect.fromLTRB(r.left, r.top + px, r.right, r.bottom - px), paint);
    }
  }

  static ui.Color _tint(double night) => ui.Color.lerp(const ui.Color(0xFFFFFFFF), _nightTint, night)!;

  /// A obra (com o raio) toca a tela?
  static bool _near(MapCamera cam, ui.Size view, WorkDraw w) {
    final (x, y) = cam.cellToScreen(w.x, w.y, view.width, view.height);
    final m = w.r * cam.pixelsPerCell + 160;
    return x > -m && y > -m && x < view.width + m && y < view.height + m;
  }

  /// Uma imagem em escala de mundo com o pé (o meio da última linha) em ([x], [y]), no tom da hora e com o [alpha].
  void _image(ui.Canvas c, ui.Size view, MapCamera cam, ui.Image img, double x, double y, double px, ui.Color tint, {double alpha = 1, bool mirror = false}) {
    final (sx, sy) = cam.cellToScreen(x, y, view.width, view.height);
    final w = img.width * px, h = img.height * px;
    final dst = ui.Rect.fromLTWH((sx - w / 2).roundToDouble(), (sy - h).roundToDouble(), w.roundToDouble(), h.roundToDouble());
    if (!dst.overlaps(ui.Offset.zero & view)) return;
    final paint = ui.Paint()..filterQuality = ui.FilterQuality.none..colorFilter = ui.ColorFilter.mode(tint.withValues(alpha: alpha), ui.BlendMode.modulate);
    if (mirror) {
      c.save();
      c.translate(dst.center.dx, 0);
      c.scale(-1, 1);
      c.translate(-dst.center.dx, 0);
    }
    c.drawImageRect(img, ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), dst, paint);
    if (mirror) c.restore();
  }

  /// Um carimbo em escala de mundo com o pé (o meio da última linha) em ([x], [y]), no tom da hora; à noite, as luzes por
  /// cima sem tom.
  void _stamp(ui.Canvas c, ui.Size view, MapCamera cam, String name, double x, double y, double px, ui.Color tint, {bool glow = false}) {
    final img = _img(name);
    final (sx, sy) = cam.cellToScreen(x, y, view.width, view.height);
    final w = img.width * px, h = img.height * px;
    final dst = ui.Rect.fromLTWH((sx - w / 2).roundToDouble(), (sy - h).roundToDouble(), w.roundToDouble(), h.roundToDouble());
    if (!dst.overlaps(ui.Offset.zero & view)) return;
    final src = ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
    c.drawImageRect(img, src, dst, ui.Paint()..filterQuality = ui.FilterQuality.none..colorFilter = ui.ColorFilter.mode(tint, ui.BlendMode.modulate));
    if (glow) c.drawImageRect(_img(name, glow: true), src, dst, ui.Paint()..filterQuality = ui.FilterQuality.none);
  }

  /// 0.30.3: a lanterna da boca da Mina, em pixels de arte do carimbo `work_mine` a partir do canto de cima (o meio dos
  /// 2 × 2 pixels de neon; um teste confere o carimbo).
  static const mineLantern = (15.0, 9.0);

  /// A poça de luz da lanterna da Mina acesa, a mesma dos postes (`city_ground`), por cima do carimbo.
  void _lanternPool(ui.Canvas c, ui.Size view, MapCamera cam, WorkDraw w, double px, double mpc, double cityPx) {
    final img = _img('work_mine');
    final (sx, sy) = cam.cellToScreen(w.x, w.y, view.width, view.height);
    final at = ui.Offset(sx - img.width * px / 2 + mineLantern.$1 * px, sy - img.height * px + mineLantern.$2 * px);
    final key = (lampPoolScale(cam.pixelsPerCell / mpc / cityPx), cityPx);
    if (_poolKey != key) {
      // A poça gravada uma vez por escala (o pontilhado é ~1400 contas): os postes a gravam no bloco da cidade, que fica
      // guardado; aqui seria a cada quadro. A escala fica presa em 1,5 e só muda com o zoom bem afastado.
      _pool?.dispose();
      final rec = ui.PictureRecorder();
      paintLampPool(ui.Canvas(rec), ui.Offset.zero, key.$1, px: cityPx);
      _pool = rec.endRecording();
      _poolKey = key;
    }
    c.save();
    c.translate(at.dx, at.dy);
    c.drawPicture(_pool!);
    c.restore();
  }

  ui.Picture? _pool;
  (double, double)? _poolKey;

  /// A sombra projetada do que fica de pé (spec do criativo): a máscara [mask] presa na linha do chão [groundRow]; cada
  /// linha a `h` px acima do chão desliza `h × min(cot(altura do sol), 2,5)` para o lado oposto ao sol. É uma transformação
  /// afim da máscara: uma chamada só. De noite, nada.
  void _castShadow(ui.Canvas c, ui.Size view, MapCamera cam, String mask, double x, double y, double px, int groundRow, double alt, double az) {
    final dir = shadowOffset(alt, az, 1, rotationRad: cam.rotation);
    if (dir == null) return;
    final len = math.sqrt(dir.$1 * dir.$1 + dir.$2 * dir.$2), k = len > 2.5 ? 2.5 / len : 1.0;
    final dx = dir.$1 * k * px, dy = dir.$2 * k * px;
    final img = _img(mask);
    final (sx, sy) = cam.cellToScreen(x, y, view.width, view.height);
    final left = sx - img.width * px / 2, ground = sy - (img.height - 1 - groundRow) * px; // a tela da linha do chão
    // Pixel (u, r) da máscara vai para (left + px·u + dx·(G − r), ground + dy·(G − r)).
    c.save();
    c.transform(Float64List.fromList([px, 0, 0, 0, -dx, -dy, 0, 0, 0, 0, 1, 0, left + dx * groundRow, ground + dy * groundRow, 0, 1]));
    c.drawImageRect(img, ui.Rect.fromLTWH(0, 0, img.width.toDouble(), groundRow + 1.0), ui.Rect.fromLTWH(0, 0, img.width.toDouble(), groundRow + 1.0),
        ui.Paint()..filterQuality = ui.FilterQuality.none..colorFilter = const ui.ColorFilter.mode(ui.Color(0x441A1424), ui.BlendMode.srcIn));
    c.restore();
  }
}
