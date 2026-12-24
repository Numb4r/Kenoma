/// 1.0 (M6): o Véu no mapa: Fendas, entradas de dungeon, o Mercador e o que o jogador deixou no chão, de pé no pixel do
/// Conjurador. Só desenha e responde ao toque; os lugares vêm do [VeilDriver].
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import '../../capture/eco_type.dart';
import '../../veil/rift.dart';
import '../../veil/rift_actions.dart';
import '../../veil/school.dart';
import '../../veil/trades.dart' show kMerchantPoint;
import '../../veil/veil_driver.dart';
import '../../veil/visitors.dart';
import '../../world/map_camera.dart';
import '../city/city_ground.dart' show RiftGround;
import '../colors.dart' show typeColor;
import '../flashes.dart';

const _biomes = ['urban', 'green', 'water', 'residential', 'lit', 'sacred'];

class VeilLayer {
  VeilLayer(this.driver);

  final VeilDriver driver;

  /// O bioma de uma célula z20, para a entrada da dungeon.
  String biomeAt(double x, double y) {
    final b = driver.world.biomeKeyOf(x.floor() ~/ 2, y.floor() ~/ 2);
    return _biomes.contains(b) ? b! : 'urban';
  }

  static final Map<String, ui.Image> _images = {};
  static final List<String> names = [
    for (final s in RiftStage.values) ...['rift_${s.name}', 'rift_${s.name}_glow'],
    for (final s in const ['growing', 'unstable', 'collapse']) 'rift_${s}_tint',
    for (final b in _biomes) ...['dungeon_$b', 'dungeon_${b}_glow'],
    for (final n in const ['merchant', 'sentinel', 'trap_armed', 'trap_full', 'ritual_circle']) ...[n, '${n}_glow'],
    for (var i = 1; i <= 5; i++) 'guardian_altar_$i',
    'guardian_altar_4_glow', 'guardian_altar_5_glow',
    'altar',
    for (final v in const ['cart', 'hearse', 'fugitive'])
      for (final dir in const ['side', 'up', 'down']) ...['visitor_${v}_$dir', 'visitor_${v}_${dir}_glow'],
  ];

  static Future<void> load([AssetBundle? bundle]) async {
    for (final name in names) {
      if (_images.containsKey(name)) continue;
      try {
        final d = await (bundle ?? rootBundle).load('assets/art/map/veil/$name.png');
        final codec = await ui.instantiateImageCodec(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes));
        _images[name] = (await codec.getNextFrame()).image;
      } catch (_) {
        // sem o desenho: o lugar continua valendo, só não aparece
      }
    }
  }

  /// As Fendas à vista e o estado de cada uma, para a marca no chão do bloco da cidade.
  List<RiftGround> riftGround(int t) => [
        for (final m in driver.marks(t))
          if (m.rift case final r?) (x: m.x, y: m.y, stage: stageFor(driver.state, r).name),
      ];

  /// O desenho de [m] e quantos quadros ele tem.
  (String, int) imageOf(VeilMark m, int t) => switch (m.kind) {
        kRiftPoint => ('rift_${stageFor(driver.state, m.rift!).name}', 4),
        kDungeonPoint => ('dungeon_${biomeAt(m.x, m.y)}', 2),
        kMerchantPoint => ('merchant', 4),
        'sentinel' => ('sentinel', 2),
        'trap' => (trapFull(driver.d, m.placed!, t) ? 'trap_full' : 'trap_armed', 1),
        'guardian' => ('guardian_altar_${guardianGrade(driver.d, m.placed!) + 1}', 1),
        'ritual' => ('ritual_circle', 4),
        _ => ('altar', 1),
      };

  Rect _rect(VeilMark m, int t, MapCamera cam, Size view, double px) {
    final (sx, sy) = cam.cellToScreen(m.x, m.y, view.width, view.height);
    final (name, n) = imageOf(m, t);
    final img = _images[name];
    final w = (img == null ? 32 : img.width ~/ n) * px, h = (img?.height ?? 32) * px;
    final flat = m.kind == 'ritual' ? h / 2 : h; // o círculo fica deitado, com o centro no ponto
    return Rect.fromLTWH(((sx - w / 2) / px).roundToDouble() * px, ((sy - flat) / px).roundToDouble() * px, w, h);
  }

  /// O desenho do veículo pela direção na tela, e se ele se espelha (a arte de lado olha para a direita).
  static (String, bool) visitorImage(String kind, double heading) {
    final c = math.cos(heading), s = math.sin(heading), name = 'visitor_${kind.split('.').last}';
    return c.abs() >= s.abs() ? ('${name}_side', c < 0) : ('${name}_${s < 0 ? 'up' : 'down'}', false);
  }

  static const _visitorFrames = 2;

  Rect _visitorRect(({double x, double y, double heading, double alpha}) at, String name, MapCamera cam, Size view, double px) {
    final (sx, sy) = cam.cellToScreen(at.x, at.y, view.width, view.height);
    final img = _images[name];
    final w = (img == null ? 40 : img.width ~/ _visitorFrames) * px, h = (img?.height ?? 32) * px;
    return Rect.fromLTWH(((sx - w / 2) / px).roundToDouble() * px, ((sy - h * 0.8) / px).roundToDouble() * px, w, h);
  }

  void _paintVisitors(Canvas canvas, Size view, MapCamera cam, double t, double time, double px) {
    for (final v in driver.visitors(t.floor())) {
      final at = v.at(t);
      final (name, flip) = visitorImage(v.kind, at.heading + cam.rotation);
      final dst = _visitorRect(at, name, cam, view, px);
      if (at.alpha <= 0 || !dst.overlaps(Offset.zero & view)) continue;
      final f = (time * 4).floor() % _visitorFrames, p = Paint()..color = Color.fromRGBO(0, 0, 0, at.alpha)..filterQuality = FilterQuality.none;
      canvas.save();
      if (flip) {
        canvas
          ..translate(dst.center.dx * 2, 0)
          ..scale(-1, 1);
      }
      for (final id in [name, '${name}_glow']) {
        final img = _images[id];
        if (img == null) continue;
        final w = img.width / _visitorFrames;
        canvas.drawImageRect(img, Rect.fromLTWH(f * w, 0, w, img.height.toDouble()), dst, p);
      }
      canvas.restore();
    }
  }

  /// O veículo sob [screen], com folga de dedo, ou `null`.
  Visitor? visitorAt(Offset screen, Size view, MapCamera cam, double t, double px) {
    for (final v in driver.visitors(t.floor())) {
      final at = v.at(t), r = _visitorRect(at, visitorImage(v.kind, at.heading + cam.rotation).$1, cam, view, px);
      if (at.alpha > 0 && r.inflate(12).contains(screen)) return v;
    }
    return null;
  }

  void paint(Canvas canvas, Size view, MapCamera cam, int t, double time, double px, {double? exact}) {
    _paintVisitors(canvas, view, cam, exact ?? t.toDouble(), time, px);
    final marks = [...driver.marks(t)]..sort((a, b) => a.y.compareTo(b.y));
    final still = reduceFlashes.value;
    for (final m in marks) {
      final dst = _rect(m, t, cam, view, px);
      if (!dst.overlaps(Offset.zero & view)) continue;
      final (name, n) = imageOf(m, t);
      final f = still ? 0 : (time * (n == 2 ? 2 : 6)).floor() % n;
      void layer(String id, [Paint? p]) {
        final img = _images[id];
        if (img == null) return;
        final w = img.width / n;
        canvas.drawImageRect(img, Rect.fromLTWH(f * w, 0, w, img.height.toDouble()), dst, (p ?? Paint())..filterQuality = FilterQuality.none);
      }

      layer(name);
      if (m.rift case final r?) {
        layer('${name}_tint', Paint()..colorFilter = ColorFilter.mode(typeColor(EcoType.values.byName(driver.d.aethyrs[r.aethyr].type)), BlendMode.modulate));
      }
      layer('${name}_glow');
    }
  }

  /// O que está sob [screen], com folga de dedo, ou `null`.
  VeilMark? at(Offset screen, Size view, MapCamera cam, int t, double px) {
    VeilMark? best;
    var bd = double.infinity;
    for (final m in driver.marks(t)) {
      final r = _rect(m, t, cam, view, px), d = (r.center - screen).distance;
      if (r.inflate(math.max(0, (48 - r.shortestSide) / 2)).contains(screen) && d < bd) (best, bd) = (m, d);
    }
    return best;
  }
}
