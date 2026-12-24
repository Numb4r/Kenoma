import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/seed.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/data/visual_pack.dart';
import 'package:kenoma/player/field_actions.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/ui/field/field_layer.dart';
import 'package:kenoma/world/field_driver.dart';
import 'package:kenoma/world/map_camera.dart';
import 'package:kenoma/world/places.dart';
import 'package:kenoma/world/region_map.dart';
import 'package:kenoma/world/spawn_field.dart';
import 'package:kenoma/world/visual_map.dart';
import 'package:kenoma/world/walk_paths.dart';
import 'package:kenoma/world/world_points.dart';
import 'package:kenoma/world/world_view.dart';

import '../support/fixtures.dart';

class _Disk extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(File(key).readAsBytesSync());
}

/// 1.0 (M5): o campo desenhado no mapa: toda estação tem a sua arte nos seis biomas, o desenho fica de pé com o mapa girado e o
/// toque acha o ponto desenhado.
void main() {
  const t0 = 1796000000, view = Size(412, 915), px = 2.0;
  final data = loadGameData();

  testWidgets('cada ponto se desenha de pé no lugar dele, com o mapa a 0° e a 90°, e o toque o acha', (tester) async {
    await tester.runAsync(() => FieldLayer.load(data.field.stationTypes.keys, _Disk()));
    for (final s in data.field.stationTypes.keys) {
      for (final b in ['urban', 'green', 'water', 'residential', 'lit', 'sacred']) {
        expect(File('assets/art/map/station_${s}_$b.png').existsSync(), isTrue, reason: '$s em $b');
      }
    }
    final s = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = 20;
    final walk = WalkPaths(VisualMap(VisualPack.parse(File('assets/regions/campinas_e0_vis.bin').readAsBytesSync())));
    final w = WorldView(field: SpawnField(seed: seedGlobal('KENOMA-TESTE'), schedule: loadShippedEpochs(), map: RegionMap(pack: loadCampinasPack(), biomes: loadBiomes())), state: s, auraM: 40, viewM: 120, itemName: (id) => id, street: loadStreetBalance(), onMessage: (_, _) {});
    final f = FieldDriver(state: s, data: data, world: w, points: WorldPoints(seed: w.field.seed, epochIdAt: (_) => 12, snapper: walk), nowUtc: () => t0);
    w.refresh(lat: kCentroCampinas.$1, lon: kCentroCampinas.$2, tUtc: t0);
    final layer = FieldLayer(f);
    for (final kind in ['station.bench', kDwellerPoint, 'dig']) {
      final p = f.near(kind, 3000, t0).firstOrNull;
      if (p == null) continue;
      final (la, lo) = tileFractionToLatLon(p.x, p.y, biomeZoom);
      w.refresh(lat: la, lon: lo, tUtc: t0);
      final sizes = <int>{};
      for (final rot in [0.0, math.pi / 2]) {
        final cam = MapCamera(centerX: p.x, centerY: p.y, pixelsPerCell: 30, rotation: rot);
        final rec = ui.PictureRecorder();
        layer.paint(ui.Canvas(rec), view, cam, t0, px);
        final img = await tester.runAsync(() => rec.endRecording().toImage(view.width.toInt(), view.height.toInt()));
        final bytes = (await tester.runAsync(() => img!.toByteData()))!;
        var opaque = 0;
        for (var y = view.height ~/ 2 - 60; y < view.height ~/ 2 + 2; y++) {
          for (var x = view.width ~/ 2 - 30; x < view.width ~/ 2 + 30; x++) {
            if (bytes.getUint8((y * view.width.toInt() + x) * 4 + 3) > 0) opaque++;
          }
        }
        expect(opaque, greaterThan(100), reason: '$kind aparece');
        sizes.add(opaque);
        expect(layer.at(Offset(view.width / 2, view.height / 2 - 12), view, cam, t0, px)?.point.uid, p.uid, reason: kind);
        expect(layer.at(const Offset(5, 5), view, cam, t0, px)?.point.uid, isNot(p.uid));
      }
      expect(sizes, hasLength(1), reason: '$kind muda de desenho com o giro');
    }
  });
}
