/// 1.0 (M8): os sons do jogo. [playFx] toca um efeito curto (três variações, nunca a mesma duas vezes seguidas); [withMusic]
/// põe a música de uma tela enquanto ela estiver aberta; o mapa diz a base com [setWorldSound]. O Android decide se o som sai
/// (`GameAudio.kt`: modo silencioso, app fora da tela, música de outro app). Sem o canal (testes) nada acontece.
library;

import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';

import '../core/notice_kind.dart';
import 'chime.dart' show effectsVolume, musicVolume;

const MethodChannel _channel = MethodChannel('kenoma/sound');

enum Fx { toque, coleta, captura, falha, fusao, ritual, fenda, aviso, trovao }

enum Music { titulo, mapaDia, mapaNoite, casa, ritual, fenda, soberano }

enum Ambience { cidade, chuva, vento, noite }

const int kFxVariations = 3;
String fxAsset(Fx f, int variation) => 'assets/audio/fx/${f.name}_${variation + 1}.ogg';
String musicAsset(Music m) => 'assets/audio/mus/${switch (m) { Music.mapaDia => 'mapa_dia', Music.mapaNoite => 'mapa_noite', _ => m.name }}.ogg';
String ambienceAsset(Ambience a) => 'assets/audio/amb/${a.name}.ogg';

/// Quanto cada camada ocupa do volume que o jogador escolheu: a música fica embaixo dos efeitos, e o ambiente embaixo dela.
const double kMusicLevel = 0.55, kAmbienceLevel = 0.35, kTapLevel = 0.5;

void _send(String method, String? asset, double volume) => unawaited(_channel
    .invokeMethod<void>(method, {'asset': asset, 'volume': volume.clamp(0.0, 1.0)})
    .catchError((Object _) {}, test: (e) => e is MissingPluginException || e is PlatformException));

// --- Efeitos ----------------------------------------------------------------------------------------------------------------

final _turn = <Fx, int>{};
final _lastAt = <Fx, Duration>{};
final _clock = Stopwatch()..start();

/// Toca [f]. O mesmo efeito não se repete antes de 120 ms (o aviso e a tela que o causou pedem juntos).
void playFx(Fx f, {double level = 1}) {
  final now = _clock.elapsed, last = _lastAt[f];
  if (last != null && now - last < const Duration(milliseconds: 120)) return;
  _lastAt[f] = now;
  final v = _turn[f] = ((_turn[f] ?? -1) + 1) % kFxVariations;
  if (effectsVolume.value > 0) _send('fx', fxAsset(f, v), effectsVolume.value * level * (f == Fx.toque ? kTapLevel : 1));
}

/// O som do aviso na tela, pelo tipo dele. Informação comum é muda.
void playNotice(NoticeKind kind) => switch (kind) {
      NoticeKind.collect => playFx(Fx.coleta),
      NoticeKind.success || NoticeKind.alert => playFx(Fx.aviso),
      NoticeKind.info => null,
    };

// --- Música e ambiente ------------------------------------------------------------------------------------------------------

Music? _base;
Ambience? _air;
final _screens = <(Object, Music?)>[];

Music? get currentMusic => _screens.isEmpty ? _base : _screens.last.$2;
Ambience? get currentAmbience => _screens.isEmpty ? _air : null;

bool _listening = false;

void _apply() {
  if (!_listening) {
    _listening = true;
    musicVolume.addListener(_apply);
    effectsVolume.addListener(_apply);
  }
  final m = currentMusic, a = currentAmbience;
  _send('music', m == null ? null : musicAsset(m), m == null ? 0 : musicVolume.value * kMusicLevel);
  _send('ambience', a == null ? null : ambienceAsset(a), a == null ? 0 : effectsVolume.value * kAmbienceLevel);
}

/// A música e o ambiente do mapa. Chamado a cada segundo: só o que mudou vai ao aparelho.
void setWorldSound(Music? music, Ambience? air) {
  if (music == _base && air == _air) return;
  _base = music;
  _air = air;
  _apply();
}

/// Toca [music] (ou silêncio, com `null`) enquanto [body] não termina; depois volta a de antes. Pode empilhar.
Future<T> withMusic<T>(Music? music, Future<T> Function() body) async {
  final me = (Object(), music);
  _screens.add(me);
  _apply();
  try {
    return await body();
  } finally {
    _screens.remove(me);
    _apply();
  }
}

/// O que o mapa toca: o tema do título no primeiro minuto depois de abrir, depois dia ou noite.
Music worldMusic({required bool night, required int openS}) => openS < kTitleS ? Music.titulo : (night ? Music.mapaNoite : Music.mapaDia);
const int kTitleS = 44;

/// O ambiente do mapa: a chuva ganha do vento, o vento ganha da hora.
Ambience worldAir({required bool rain, required double wind, required bool night}) => rain
    ? Ambience.chuva
    : wind > 0
        ? Ambience.vento
        : night
            ? Ambience.noite
            : Ambience.cidade;

@visibleForTesting
void resetSound() {
  _base = null;
  _air = null;
  _screens.clear();
  _turn.clear();
  _lastAt.clear();
}
