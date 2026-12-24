/// 1.0 (M5): o campo no mapa: as estações, as casas dos moradores e os pontos de escavação, de pé no pixel do Conjurador, e a
/// criatura da frente do Círculo andando ao lado dele. Só desenha e responde ao toque; os pontos vêm do [FieldDriver].
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import '../../player/field_actions.dart' show companionOf;
import '../../player/game_state.dart' show CreatureInstance;
import '../../world/companion.dart';
import '../../world/field_driver.dart';
import '../../world/map_camera.dart';
import '../game/creature_anim.dart';
import '../game/creature_art.dart';

class FieldLayer {
  FieldLayer(this.driver);

  final FieldDriver driver;

  /// Do outro lado do Familiar: a criatura anda à esquerda de quem anda.
  final Companion _pal = Companion(followTauS: 0.6);
  bool _palLeft = false;

  static final Map<String, ui.Image> _images = {};
  static const _biomes = ['urban', 'green', 'water', 'residential', 'lit', 'sacred'];

  /// Decodifica os desenhos uma vez. O que faltar não se desenha.
  static Future<void> load(Iterable<String> stations, [AssetBundle? bundle]) async {
    for (final name in [for (final s in stations) for (final b in _biomes) 'station_${s}_$b', 'dweller_nest', 'dweller_nest_full', 'dig_spot']) {
      if (_images.containsKey(name)) continue;
      try {
        final d = await (bundle ?? rootBundle).load('assets/art/map/$name.png');
        final codec = await ui.instantiateImageCodec(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes));
        _images[name] = (await codec.getNextFrame()).image;
      } catch (_) {
        // sem o desenho (testes sem a arte): o ponto continua valendo, só não aparece
      }
    }
  }

  static String imageOf(FieldMark m) => m.station != null
      ? 'station_${m.station!.id}_${_biomes.contains(m.biome) ? m.biome : 'urban'}'
      : m.speciesId != null
          ? (m.ready ? 'dweller_nest' : 'dweller_nest_full')
          : 'dig_spot';

  /// Onde o ponto [m] está desenhado: a base no ponto, no pixel [px] da tela.
  Rect _rect(FieldMark m, MapCamera cam, Size view, double px) {
    final (sx, sy) = cam.cellToScreen(m.point.x, m.point.y, view.width, view.height);
    final img = _images[imageOf(m)];
    final w = (img?.width ?? 24) * px, h = (img?.height ?? 24) * px;
    return Rect.fromLTWH(((sx - w / 2) / px).roundToDouble() * px, ((sy - h) / px).roundToDouble() * px, w, h);
  }

  void paint(Canvas canvas, Size view, MapCamera cam, int t, double px) {
    final marks = [...driver.marks(t)]..sort((a, b) => a.point.y.compareTo(b.point.y));
    final p = Paint()..filterQuality = FilterQuality.none;
    for (final m in marks) {
      final img = _images[imageOf(m)];
      if (img == null) continue;
      final dst = _rect(m, cam, view, px);
      if (!dst.overlaps(Offset.zero & view)) continue;
      canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), dst, p);
    }
  }

  /// O ponto do campo sob [screen], com folga de dedo, ou `null`.
  FieldMark? at(Offset screen, Size view, MapCamera cam, int t, double px) {
    FieldMark? best;
    var bd = double.infinity;
    for (final m in driver.marks(t)) {
      final r = _rect(m, cam, view, px);
      final d = (r.center - screen).distance;
      if (r.inflate(math.max(0, (48 - r.shortestSide) / 2)).contains(screen) && d < bd) (best, bd) = (m, d);
    }
    return best;
  }

  // ── Companheiro ─────────────────────────────────────────────────────────────────────────────────────────────────────

  CreatureInstance? get _creature => companionOf(driver.state);

  void updatePal(double dt, {required double ax, required double ay, required double vx, required double vy, required double offsetCells}) =>
      _creature == null ? _pal.clear() : _pal.update(dt, ax: ax, ay: ay, vx: vx, vy: vy, offsetCells: -offsetCells);

  void clearPal() => _pal.clear();

  void paintPal(Canvas canvas, Size view, MapCamera cam, double time, double size) {
    final c = _creature;
    final art = c == null ? null : CreatureArt.of(c.speciesId);
    if (c == null || art == null || !_pal.hasPosition) return;
    final vx = math.cos(_pal.heading + cam.rotation);
    if (_pal.moving && vx.abs() > 1e-3) _palLeft = vx < 0;
    final anim = _pal.moving && art.anims.containsKey(CreatureAnim.drift) ? CreatureAnim.drift : CreatureAnim.idle;
    final strip = art.anims[anim]!, f = art.frame.toDouble();
    final body = art.bodyOf(anim, c.shiny ? null : c.variant);
    if (body == null) return;
    final k = loopFrame(time, strip.frames, strip.fps, uid: 0);
    final (sx, sy) = cam.cellToScreen(_pal.x, _pal.y, view.width, view.height);
    canvas.save();
    canvas.translate(sx.roundToDouble(), sy.roundToDouble());
    if (_palLeft) canvas.scale(-1, 1);
    canvas.drawImageRect(
        body, Rect.fromLTWH(k * f, 0, f, f), Rect.fromCenter(center: Offset.zero, width: size, height: size), Paint()..filterQuality = FilterQuality.none);
    canvas.restore();
  }
}
