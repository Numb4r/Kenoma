import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/ui/chime.dart';
import 'package:kenoma/ui/kit_controls.dart';
import 'package:kenoma/ui/prefs.dart';
import 'package:kenoma/ui/settings/comfort_section.dart';

import '../support/fixtures.dart';

/// 1.0 (M3.4): as preferências dos Ajustes valem na hora e no jogo inteiro, e ficam no save.
void main() {
  final data = loadGameData();
  GameState state() => GameState(groupCode: 'KENOMA-TESTE', balance: data.progress);
  tearDown(() => applyPrefs(state()));

  Future<void> open(WidgetTester tester, GameState s) async {
    tester.view.physicalSize = const Size(1080, 7200);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: StatefulBuilder(builder: (context, set) => ListenableBuilder(listenable: s, builder: (_, _) => SingleChildScrollView(child: ComfortSection(state: s, followHeading: () => false, onFollowHeading: (_) {}))))),
    ));
    await tester.pump();
  }

  test('sem nada salvo: 80% de volume, vibração ligada, o resto desligado', () {
    applyPrefs(state());
    expect((musicVolume.value, effectsVolume.value, instrumentVolume.value), (0.8, 0.8, 0.8));
    expect((vibrationOn.value, largeText.value, reduceMotion.value, dialColorSafe.value), (true, false, false, false));
  });

  testWidgets('cada interruptor grava no save e vale na hora', (tester) async {
    final s = state();
    await open(tester, s);
    for (final (key, setting, value) in [
      ('large-text', kLargeTextSetting, () => largeText.value),
      ('reduce-motion', kReduceMotionSetting, () => reduceMotion.value),
      ('dial-color-safe', kColorSafeSetting, () => dialColorSafe.value),
      ('vibration', kVibrationSetting, () => !vibrationOn.value),
    ]) {
      expect(value(), isFalse, reason: key);
      await tester.tap(find.byKey(Key(key)));
      await tester.pump();
      expect(value(), isTrue, reason: key);
      expect(s.settings[setting], key != 'vibration', reason: key);
    }
  });

  testWidgets('os três volumes são separados', (tester) async {
    final s = state();
    await open(tester, s);
    final bar = tester.getRect(find.byKey(const Key(kMusicVolumeSetting)));
    await tester.tapAt(Offset(bar.left + 2, bar.center.dy));
    await tester.pump();
    expect(musicVolume.value, lessThan(0.1));
    expect((effectsVolume.value, instrumentVolume.value), (0.8, 0.8));
    expect(find.byType(KitSlider), findsNWidgets(3));
  });

  testWidgets('texto grande aumenta 1,3 vez por cima do Android, até 1,6; reduzir movimento vale para as telas', (tester) async {
    late MediaQueryData seen;
    Future<void> at(double android) async {
      tester.platformDispatcher.textScaleFactorTestValue = android;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(MaterialApp(
        key: UniqueKey(),
        builder: (_, child) => PrefsScope(child: child!),
        home: Builder(builder: (context) {
          seen = MediaQuery.of(context);
          return const SizedBox();
        }),
      ));
      await tester.pump();
    }

    await at(1);
    expect((seen.textScaler.scale(10), seen.disableAnimations), (10, false));
    applyPrefs(state()
      ..setSetting(kLargeTextSetting, true)
      ..setSetting(kReduceMotionSetting, true));
    await tester.pump();
    expect(seen.textScaler.scale(10), closeTo(13, 1e-6));
    expect(seen.disableAnimations, isTrue);
    await at(1.5);
    expect(seen.textScaler.scale(10), closeTo(16, 1e-6), reason: 'o teto');
  });

  testWidgets('vibração desligada: nenhum pedido chega ao motor', (tester) async {
    var asked = 0;
    const channel = MethodChannel('vibration');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'vibrate') asked++;
      return true;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    buzz();
    await tester.pump();
    final on = asked;
    applyPrefs(state()..setSetting(kVibrationSetting, false));
    buzz();
    buzz(pattern: [0, 10]);
    await tester.pump();
    expect(asked, on);
  });
}
