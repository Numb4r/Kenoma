/// 1.0: os Ajustes de som, conforto e mapa. Tudo é preferência do aparelho (`GameState.settings`) e vale na hora, por
/// [applyPrefs]; nada aqui muda o jogo.
library;

import 'dart:async' show unawaited;

import 'package:flutter/widgets.dart';

import '../../core/features.dart';
import '../../player/game_state.dart';
import '../../world/style_advisor.dart' show kSimpleGraphicsSetting, kWideZoomSetting;
import '../flashes.dart';
import '../kit.dart';
import '../kit_controls.dart';
import '../menu/screen_frame.dart';
import '../prefs.dart';
import '../system_bars.dart';
import '../tema.dart';

class ComfortSection extends StatelessWidget {
  const ComfortSection({required this.state, required this.followHeading, required this.onFollowHeading, super.key});

  final GameState state;
  final bool Function() followHeading;
  final void Function(bool on) onFollowHeading;

  void _set(String key, Object v) {
    state.setSetting(key, v);
    applyPrefs(state);
  }

  Widget _switch(String key, String title, String subtitle, {bool fallback = false, void Function(bool v)? also, Key? id}) => KitSwitchTile(
        key: id,
        contentPadding: EdgeInsets.zero,
        title: Text(title, style: KTexto.corpo),
        subtitle: Text(subtitle, style: KTexto.corpoPequeno),
        value: state.settingOr(key, fallback),
        onChanged: (v) {
          _set(key, v);
          also?.call(v);
        },
      );

  Widget _volume(String key, String title) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(title, style: KTexto.corpo)),
          Text('${(volumeOf(state, key) * 100).round()}%', style: KTexto.corpoPequeno),
        ]),
        KitSlider(key: Key(key), label: title, value: volumeOf(state, key), onChanged: (v) => _set(key, v)),
      ]);

  @override
  Widget build(BuildContext context) {
    final simple = state.setting(kSimpleGraphicsSetting);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionTitle('Som e vibração'),
      _volume(kMusicVolumeSetting, 'Música'),
      _volume(kEffectsVolumeSetting, 'Efeitos'),
      _volume(kInstrumentVolumeSetting, 'Instrumentos'),
      _switch(kVibrationSetting, 'Vibração', 'O sinal na sintonia, os avisos e a Patrulha. Desligada, a onda na tela continua mostrando tudo', fallback: true, id: const Key('vibration')),
      const SectionTitle('Conforto'),
      _switch(kLargeTextSetting, 'Texto grande', 'Aumenta a letra de todas as telas, por cima do tamanho do Android', id: const Key('large-text')),
      _switch(kReduceMotionSetting, 'Reduzir movimento', 'As telas trocam sem animação e as figuras param quietas', id: const Key('reduce-motion')),
      _switch(kReduceFlashesSetting, 'Reduzir clarões', 'Troca o clarão dos raios por um escurecimento leve e acalma os brilhos que piscam', id: const Key('reduce-flashes')),
      _switch(kColorSafeSetting, 'Sintonia para daltônicos', 'O sinal fica amarelo e grosso, a sua onda azul e tracejada, e o alinhado aparece escrito', id: const Key('dial-color-safe')),
      _switch(kSystemBarsSetting, 'Barras do Android', 'Mostra a barra de status e a de navegação. Desligado, o jogo usa a tela cheia: as barras voltam com um deslize da borda e somem sozinhas',
          also: (v) => unawaited(applySystemBars(show: v)), id: const Key('system-bars')),
      const SectionTitle('Mapa'),
      // 0.22.0 (GDD, Câmera): dois estilos do mapa, com a mesma lógica. Troca na hora, sem reiniciar.
      const Text('Gráficos do mapa', style: KTexto.corpo),
      const SizedBox(height: 6),
      for (final (on, label, about, key) in const [
        (false, 'Completo', 'Volume, luz e clima inteiros', 'map-style-full'),
        (true, 'Simplificado', 'Plano e leve, para celular mais fraco ou para poupar bateria. Mostra tudo o que importa e só tira enfeite', 'map-style-simple'),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: KitRow(
            key: Key(key),
            title: label,
            subtitle: about,
            selected: simple == on,
            trailing: simple == on ? const UiIcon('key_ok', size: 24) : null,
            onTap: () => _set(kSimpleGraphicsSetting, on),
          ),
        ),
      _switch(kWideZoomSetting, 'Zoom ampliado', 'A pinça abre até 250 m. Acima de 120 m o mapa fica Simplificado e volta ao fechar o zoom. Não muda o jogo: Ecos só dentro da visão, toque e Aura iguais', id: const Key('zoom-wide')),
      _switch('street_names', 'Nomes de rua', 'Rótulos discretos nas ruas principais, que giram com o mapa'),
      _switch('veil_traffic', 'Tráfego do Véu', 'Carros e pedestres fantasmas nas ruas. Só visual', fallback: true),
      if (streetLifeEnabled) ...[
        _switch('rain_fx', 'Clima no mapa', 'Chuva, neve, neblina e o resto do clima desenhados por cima do mapa. Só visual', fallback: true),
        _switch('weather_online', 'Clima pela internet', 'Mostra o clima real (Open-Meteo, posição arredondada a ~1 km). Só visual: os spawns usam o clima da seed'),
      ],
      KitSwitchTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Seguir direção', style: KTexto.corpo),
        subtitle: const Text('O mapa gira com a bússola do celular', style: KTexto.corpoPequeno),
        value: followHeading(),
        onChanged: onFollowHeading,
      ),
    ]);
  }
}
