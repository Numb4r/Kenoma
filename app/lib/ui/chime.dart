/// Os volumes dos Ajustes e os sons tocados inteiros (as notas e as canções do instrumento, o laboratório de som). A música e
/// os efeitos do jogo moram em `sound.dart`. Sem o canal (testes, outras plataformas) nada toca.
library;

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('kenoma/sound');

/// 1.0: os três volumes dos Ajustes (0 a 1).
final ValueNotifier<double> musicVolume = ValueNotifier<double>(0.8), effectsVolume = ValueNotifier<double>(0.8), instrumentVolume = ValueNotifier<double>(0.8);

/// Quanto o trovão de um raio a [distanceM] metros demora a chegar: a velocidade do som, 343 m/s.
Duration thunderDelay(double distanceM) => Duration(milliseconds: (distanceM / 343 * 1000).round());

/// 0.31.0: toca o OGG [asset] do APK (ou, se começar com `/`, o arquivo do aparelho nesse caminho) no [volume] (0 a 1) e termina quando o som acaba (ou é parado por [stopSounds]).
/// Não olha os volumes: quem chama decide (o laboratório de som do debug toca sempre). Sem o canal (testes, outras
/// plataformas) termina na hora.
Future<void> playSoundAsset(String asset, double volume) async {
  try {
    await _channel.invokeMethod<void>('asset', {'asset': asset, 'volume': volume.clamp(0.0, 1.0)});
  } on MissingPluginException {
    // sem canal
  } on PlatformException {
    // sem som neste aparelho
  }
}

/// Para todo som de [playSoundAsset] que estiver tocando.
Future<void> stopSounds() async {
  try {
    await _channel.invokeMethod<void>('stop');
  } on MissingPluginException {
    // sem canal
  } on PlatformException {
    // idem
  }
}
