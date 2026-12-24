import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/notice_kind.dart';
import 'package:kenoma/ui/chime.dart';
import 'package:kenoma/ui/sound.dart';

/// 1.0 (M8): todo som existe no APK, os efeitos variam, a música de uma tela volta para a do mapa e o volume zero cala.
void main() {
  final calls = <(String, String?, double)>[];

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    resetSound();
    musicVolume.value = effectsVolume.value = 0.8;
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('kenoma/sound'), (c) async {
      final a = c.arguments as Map<Object?, Object?>;
      calls.add((c.method, a['asset'] as String?, a['volume']! as double));
      return null;
    });
  });
  tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('kenoma/sound'), null));

  test('todo efeito tem três variações diferentes; todo laço existe; tudo cabe em 4 MB', () {
    var total = 0;
    for (final f in Fx.values) {
      final bytes = [for (var v = 0; v < kFxVariations; v++) File(fxAsset(f, v)).readAsBytesSync()];
      expect({for (final b in bytes) Object.hashAll(b)}, hasLength(kFxVariations), reason: f.name);
      total += bytes.fold(0, (n, b) => n + b.length);
    }
    for (final path in [for (final m in Music.values) musicAsset(m), for (final a in Ambience.values) ambienceAsset(a)]) {
      final f = File(path);
      expect(f.existsSync(), isTrue, reason: path);
      total += f.lengthSync();
    }
    expect(total, lessThan(4 << 20));
  });

  test('efeito: roda as variações, não repete em seguida, e o volume zero não chega ao aparelho', () async {
    playFx(Fx.toque);
    playFx(Fx.toque);
    expect(calls.map((c) => c.$2), ['assets/audio/fx/toque_1.ogg']);
    await Future<void>.delayed(const Duration(milliseconds: 130));
    playFx(Fx.toque);
    expect(calls.last.$2, 'assets/audio/fx/toque_2.ogg');
    expect(calls.last.$3, closeTo(0.4, 1e-9), reason: 'o toque é mais baixo');
    effectsVolume.value = 0;
    playFx(Fx.captura);
    expect(calls, hasLength(2));
  });

  test('aviso: recolher e alerta têm som; informação é muda', () {
    playNotice(NoticeKind.info);
    expect(calls, isEmpty);
    playNotice(NoticeKind.collect);
    playNotice(NoticeKind.alert);
    expect(calls.map((c) => c.$2), ['assets/audio/fx/coleta_1.ogg', 'assets/audio/fx/aviso_1.ogg']);
  });

  test('música: a tela toma a vez, empilha, e o mapa volta; repetir a base não manda nada', () async {
    setWorldSound(Music.mapaDia, Ambience.cidade);
    expect(calls.map((c) => (c.$1, c.$2)), [('music', 'assets/audio/mus/mapa_dia.ogg'), ('ambience', 'assets/audio/amb/cidade.ogg')]);
    calls.clear();
    setWorldSound(Music.mapaDia, Ambience.cidade);
    expect(calls, isEmpty);
    await withMusic(Music.fenda, () async {
      expect((currentMusic, currentAmbience), (Music.fenda, null));
      await withMusic(Music.soberano, () async => expect(currentMusic, Music.soberano));
      expect(currentMusic, Music.fenda);
      setWorldSound(Music.mapaNoite, Ambience.noite); // anoiteceu com a tela aberta
      expect(currentMusic, Music.fenda);
    });
    expect((currentMusic, currentAmbience), (Music.mapaNoite, Ambience.noite));
    await expectLater(withMusic<void>(Music.ritual, () async => throw StateError('caiu')), throwsStateError);
    expect(currentMusic, Music.mapaNoite, reason: 'erro na tela não prende a música');
    await withMusic(null, () async => expect(calls.last, ('ambience', null, 0.0)));
  });

  test('mexer no volume vale na hora', () {
    setWorldSound(Music.casa, null);
    calls.clear();
    musicVolume.value = 0;
    expect(calls.first, ('music', 'assets/audio/mus/casa.ogg', 0.0));
  });

  test('o mapa: título ao abrir, depois a hora; chuva ganha do vento, vento ganha da noite', () {
    expect(worldMusic(night: true, openS: 3), Music.titulo);
    expect(worldMusic(night: true, openS: kTitleS), Music.mapaNoite);
    expect(worldMusic(night: false, openS: 999), Music.mapaDia);
    expect(worldAir(rain: true, wind: 2, night: true), Ambience.chuva);
    expect(worldAir(rain: false, wind: 2, night: true), Ambience.vento);
    expect(worldAir(rain: false, wind: 0, night: true), Ambience.noite);
    expect(worldAir(rain: false, wind: 0, night: false), Ambience.cidade);
  });
}
