/// 1.0: as preferências do aparelho que valem em qualquer tela. O save guarda (`settings`), [applyPrefs] copia para os
/// avisadores daqui, e quem desenha, toca ou vibra lê deles sem conhecer o save.
library;

import 'dart:async' show unawaited;

import 'package:flutter/widgets.dart';
import 'package:vibration/vibration.dart';

import '../player/game_state.dart';
import 'chime.dart';
import 'flashes.dart';

const String kReduceMotionSetting = 'reduce_motion', kLargeTextSetting = 'large_text', kColorSafeSetting = 'dial_color_safe', kVibrationSetting = 'vibration';
const String kMusicVolumeSetting = 'vol_music', kEffectsVolumeSetting = 'vol_fx', kInstrumentVolumeSetting = 'vol_instrument';

/// Quanto o "Texto grande" aumenta, por cima da fonte do Android.
const double kLargeTextScale = 1.3;

final ValueNotifier<bool> reduceMotion = ValueNotifier(false), largeText = ValueNotifier(false);

/// Sintonia para daltônicos: o sinal em amarelo grosso, a sua onda em azul tracejado, e "alinhado" escrito.
final ValueNotifier<bool> dialColorSafe = ValueNotifier(false);
final ValueNotifier<bool> vibrationOn = ValueNotifier(true);

double volumeOf(GameState s, String key) => switch (s.settings[key]) { final num v => v.toDouble().clamp(0.0, 1.0), _ => 0.8 };

void applyPrefs(GameState s) {
  reduceFlashes.value = s.setting(kReduceFlashesSetting);
  reduceMotion.value = s.setting(kReduceMotionSetting);
  largeText.value = s.setting(kLargeTextSetting);
  dialColorSafe.value = s.setting(kColorSafeSetting);
  vibrationOn.value = s.settingOr(kVibrationSetting, true);
  musicVolume.value = volumeOf(s, kMusicVolumeSetting);
  effectsVolume.value = volumeOf(s, kEffectsVolumeSetting);
  instrumentVolume.value = volumeOf(s, kInstrumentVolumeSetting);
}

/// Um toque de vibração fora da sintonia (aviso, passo do ritual). Desligada nos Ajustes ou sem motor, não faz nada.
void buzz({int ms = 60, List<int>? pattern}) {
  if (!vibrationOn.value) return;
  unawaited((pattern == null ? Vibration.vibrate(duration: ms) : Vibration.vibrate(pattern: pattern)).catchError((_) {}));
}

/// Por cima do app inteiro: "Reduzir movimento" vira o `disableAnimations` que as telas já respeitam, e "Texto grande"
/// aumenta a fonte sem passar de 1,6 vez, o limite que as telas aguentam.
class PrefsScope extends StatelessWidget {
  const PrefsScope({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([reduceMotion, largeText]),
        builder: (context, child) {
          final m = MediaQuery.of(context), base = m.textScaler.scale(16) / 16;
          return MediaQuery(
            data: m.copyWith(
              disableAnimations: m.disableAnimations || reduceMotion.value,
              textScaler: TextScaler.linear((largeText.value ? base * kLargeTextScale : base).clamp(1.0, 1.6)),
            ),
            child: child!,
          );
        },
        child: child,
      );
}
