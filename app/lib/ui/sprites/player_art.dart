/// A arte do Conjurador e do Familiar (0.33.0): tiras de `assets/art/player/`, com o corpo, os LEDs e o brilho já
/// compostos por `scripts/sync_creature_art.py`. No mapa, quadros de 24 px; o retrato, de 96 px. Todas olham para a direita.
library;

import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

import '../../player/conjurer_balance.dart' show School;

/// Os quadros de `loadPlayerFramesMap`: primeiro os de parado, depois os de andar.
const int kPlayerIdleFrames = 4, kPlayerWalkFrames = 6;
const double kPlayerIdleFps = 6, kPlayerWalkFps = 10;

/// O quadro do Conjurador aos [t] segundos, parado ou [moving].
int playerFrameAt(double t, {required bool moving}) =>
    moving ? kPlayerIdleFrames + (t * kPlayerWalkFps).floor() % kPlayerWalkFrames : (t * kPlayerIdleFps).floor() % kPlayerIdleFrames;

/// O quadro de [frames] aos [t] segundos, na cadência de parado (`null` se a lista está vazia).
ui.Image? idleFrameAt(List<ui.Image> frames, double t) =>
    frames.isEmpty ? null : frames[(t * kPlayerIdleFps).floor() % (frames.length < kPlayerIdleFrames ? frames.length : kPlayerIdleFrames)];

/// Com [masked], o Conjurador de Máscara sem boca (o cosmético do nível 40).
Future<List<ui.Image>> loadPlayerFramesMap({bool masked = false}) async => [...await _strip(_player('idle', masked)), ...await _strip(_player('walk', masked))];

Future<List<ui.Image>> loadPlayerPortrait({bool masked = false}) => _strip(_player('portrait', masked));

String _player(String name, bool masked) => masked ? 'conjurador_mascara_$name' : 'conjurador_$name';

/// Os quadros do Familiar na forma da [school] (sem escola, a forma neutra).
Future<List<ui.Image>> loadFamiliarFrames({School? school}) => _strip('familiar_${school?.id ?? 'neutro'}_idle');

Future<List<ui.Image>> loadFamiliarPortrait({School? school}) => _strip('familiar_${school?.id ?? 'neutro'}_portrait');

/// Recorta a tira [name] em quadros quadrados, do lado da altura dela.
Future<List<ui.Image>> _strip(String name) async {
  final bytes = await rootBundle.load('assets/art/player/$name.png');
  final sheet = (await (await ui.instantiateImageCodec(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes))).getNextFrame()).image;
  final side = sheet.height, s = side.toDouble();
  final out = <ui.Image>[];
  for (var x = 0; x < sheet.width; x += side) {
    final rec = ui.PictureRecorder();
    ui.Canvas(rec).drawImageRect(sheet, ui.Rect.fromLTWH(x.toDouble(), 0, s, s), ui.Rect.fromLTWH(0, 0, s, s), ui.Paint()..filterQuality = ui.FilterQuality.none);
    final pic = rec.endRecording();
    out.add(await pic.toImage(side, side));
    pic.dispose();
  }
  sheet.dispose();
  return out;
}
