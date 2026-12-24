/// Peças do HUD do mapa (as zonas são de `hud_layout.dart`): a barra do topo com hora, lua, clima e o selo de modo, e o
/// atalho temporário da faixa acima do celular. Só desenham e repassam toques.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/astro.dart';
import '../../data/climate_catalog.dart';
import '../../core/features.dart';
import '../../dev/dev_tools.dart';
import '../../world/layered_world.dart';
import '../colors.dart';
import '../menu/phone_status.dart' show phoneClock;
import 'moon_hud.dart' show MoonPainter, WeatherGlyphPainter;
import '../craft/ui_art.dart' show UiFrame;
import '../kit.dart';

const _label = TextStyle(fontSize: 12, letterSpacing: 0, color: kText);

/// O que a folha do selo explica quando o jogador está num bloco da Overpass.
const String kVeilBadgeHelp = 'Aqui o mapa veio da rede: amigos em versões diferentes do app podem ver coisas diferentes.';

/// A barra única do topo: hora, lua e clima à esquerda (o toque abre o Céu) e o selo de modo à direita.
class HudBar extends StatefulWidget {
  const HudBar({required this.nowUtc, required this.lat, required this.seal, this.weather, this.onSky, this.battery, this.hole, super.key});

  final int Function() nowUtc;
  final double Function() lat;

  /// O clima que se vê. Sem ele (0.13.1), só hora e lua.
  final ClimateInfo Function()? weather;
  final VoidCallback? onSky;
  final Widget seal;

  /// 0.23.1: a carga da bateria em % (o modo imersivo esconde a barra de status). `null` ou sem leitura: sem indicador.
  final Future<int?> Function()? battery;

  /// 0.23.2: o furo da câmera, nas coordenadas da barra (tela cheia): a parte da esquerda termina antes dele.
  final Rect? hole;

  @override
  State<HudBar> createState() => _HudBarState();
}

class _HudBarState extends State<HudBar> {
  Timer? _tick, _batteryTick;
  int? _battery;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() {});
    });
    if (widget.battery != null) {
      _readBattery();
      _batteryTick = Timer.periodic(const Duration(minutes: 1), (_) => _readBattery());
    }
  }

  Future<void> _readBattery() async {
    final v = await widget.battery!();
    if (mounted && v != _battery) setState(() => _battery = v);
  }

  /// A parte da esquerda (hora, bateria, lua, clima): ocupa o que sobra, ou só até o furo da câmera.
  Widget _left(Widget child) {
    final h = widget.hole;
    if (h == null || h.left < 40) return Expanded(child: child);
    return Expanded(child: Row(children: [SizedBox(width: h.left - 4, child: child), SizedBox(width: h.width + 8), const Spacer()]));
  }

  @override
  void dispose() {
    _tick?.cancel();
    _batteryTick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.nowUtc();
    final w = widget.weather?.call();
    // 0.26.0: a moldura `hud_bar` do kit; a lua e o clima são ícones do Aseprite (o desenho de antes fica de reserva).
    // A barra inteira responde ao toque (48 dp, com a moldura); o selo do modo, por cima, tem o dele.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onSky,
      // A moldura fica atrás, e não em volta: o conteúdo tem os 48 dp da barra, e o toque do selo também.
      child: Stack(key: const Key('hud-bar'), children: [
      Positioned.fill(child: UiFrame(name: 'hud_bar', padding: EdgeInsets.zero, fallbackFill: kOutline.withValues(alpha: 0.85), child: const SizedBox.shrink())),
      Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _left(Padding(
              key: const Key('weather-hud'),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              // 0.29.0: com o furo da câmera perto do meio (360 dp), o que tem largura fixa passava 1,2 px do espaço. Mede os
              // textos e, se não cabe tudo, tira primeiro a porcentagem da bateria (o desenho dela fica). 0.29.1: depois o nome
              // do clima inteiro (fica o ícone; nunca reticências), o desenho da bateria, a lua e por fim o ícone do clima.
              child: LayoutBuilder(builder: (context, box) {
                final scale = MediaQuery.textScalerOf(context);
                final style = DefaultTextStyle.of(context).style.merge(_label);
                double width(String text) => (TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr, textScaler: scale)..layout()).width;
                final b = _battery;
                // Da peça que sai primeiro para a última: porcentagem, nome do clima, desenho da bateria, lua, ícone do clima.
                // A hora fica. 4: o espaço entre as peças.
                final parts = [
                  b == null ? 0.0 : 3 + width('$b%'),
                  w == null ? 0.0 : 4 + width(w.name.toUpperCase()),
                  b == null ? 0.0 : 4 + 14,
                  4 + 20.0,
                  w == null ? 0.0 : 4 + 20,
                ];
                var used = width(phoneClock(t)) + parts.fold(0.0, (a, x) => a + x);
                final keep = [true, true, true, true, true];
                for (var i = 0; i < parts.length && used > box.maxWidth; i++) {
                  keep[i] = false;
                  used -= parts[i];
                }
                final [showPercent, showName, showBattery, showMoon, showGlyph] = keep;
                return Row(children: [
                  Text(phoneClock(t), key: const Key('hud-clock'), style: _label),
                  if (b != null && showBattery) ...[
                    const SizedBox(width: 4),
                    CustomPaint(key: const Key('hud-battery'), size: const Size(14, 8), painter: BatteryGlyphPainter(b)),
                    if (showPercent) ...[
                      const SizedBox(width: 3),
                      Text('$b%', key: const Key('hud-battery-label'), style: _label.copyWith(color: b <= 20 ? kEssence : null)),
                    ],
                  ],
                  if (showMoon) ...[
                    const SizedBox(width: 4),
                    UiIcon('moon/moon_${moonPhaseIndex(moonCycle(t))}',
                        key: const Key('moon-hud'), size: 20, flip: widget.lat() >= 0, fallback: CustomPaint(painter: MoonPainter(moonCycle(t), widget.lat() < 0))),
                  ],
                  if (w != null) ...[
                    if (showGlyph) ...[
                      const SizedBox(width: 4),
                      UiIcon('climate/${w.id}', key: const Key('weather-glyph'), size: 20, fallback: CustomPaint(painter: WeatherGlyphPainter(w))),
                    ],
                    if (showName) ...[
                      const SizedBox(width: 4),
                      Text(w.name.toUpperCase(), key: const Key('weather-label'), maxLines: 1, softWrap: false, style: _label),
                    ],
                  ],
                ]);
              }),
          ),
        ),
        widget.seal,
      ]),
      ]),
    );
  }
}

/// O selo de modo: de onde vem a posição (GPS real ou simulador) e, embaixo, DEBUG com algo forçado e VÉU INSTÁVEL num
/// bloco da Overpass. O toque abre a folha do modo: estado do GPS, troca de fonte, controles do simulador e o menu de debug.
class ModeSeal extends StatelessWidget {
  const ModeSeal({required this.tools, required this.source, required this.onTap, super.key});

  final DevTools tools;
  final ValueNotifier<MapSourceKind> source;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([tools, tools.clock, tools.force, source]),
        builder: (context, _) {
          final debug = tools.anyForcing, veil = source.value == MapSourceKind.overpass;
          return GestureDetector(
            key: const Key('mode-seal'),
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            // O toque vale na altura inteira da barra (48 dp); o traço fica do tamanho do texto.
            child: Center(widthFactor: 1, child: Container(
              constraints: const BoxConstraints(minWidth: 72, maxWidth: 120),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: const BoxDecoration(border: Border(left: BorderSide(color: kPanelLine, width: 2))),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(!kOwnerBuild ? 'GPS' : tools.useSimulator ? 'SIMULADOR' : 'GPS REAL', style: const TextStyle(fontSize: 12, color: kSignal)),
                  if (debug || veil)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        // 0.26.0: o aviso (`warn_tag`, faixas laranja nas pontas): nunca se confunde com o jogo normal.
                        if (kOwnerBuild && debug) const UiFrame(key: Key('debug-tag'), name: 'warn_tag', padding: EdgeInsets.fromLTRB(18, 3, 18, 3), fallbackLine: kEssence, child: Text('DEBUG', style: TextStyle(fontSize: 7, color: kEssence))),
                        if (kOwnerBuild && debug && veil) const SizedBox(width: 6),
                        if (veil) const Text('VÉU INSTÁVEL', key: Key('veil-badge'), style: TextStyle(fontSize: 7, color: kVeil)),
                      ]),
                    ),
                ]),
              ),
            )),
          );
        },
      );
}

/// Um atalho temporário da faixa acima do celular: fino, com contorno na cor dele.
class ShortcutChip extends StatelessWidget {
  const ShortcutChip({required this.label, required this.color, required this.onTap, super.key});

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: SizedBox(
            height: 33,
            child: UiFrame(
              name: 'shortcut_chip',
              padding: const EdgeInsets.symmetric(horizontal: 9),
              fallbackLine: color,
              fallbackFill: kOutline.withValues(alpha: 0.88),
              child: Center(widthFactor: 1, child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: color))),
            ),
          ),
        ),
      );
}


/// 0.23.1: a bateria no HUD, em pixels: o corpo com contorno, o polo à direita e a carga por dentro (Essência com 20% ou menos).
class BatteryGlyphPainter extends CustomPainter {
  BatteryGlyphPainter(this.percent);

  final int percent;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final body = Rect.fromLTWH(0, 0, size.width - 2, size.height);
    canvas.drawRect(body, p..color = kText);
    canvas.drawRect(body.deflate(1), p..color = kOutline);
    canvas.drawRect(Rect.fromLTWH(size.width - 2, size.height / 2 - 2, 2, 4), p..color = kText);
    final inner = body.deflate(2);
    final w = (inner.width * percent.clamp(0, 100) / 100).roundToDouble();
    if (w > 0) canvas.drawRect(Rect.fromLTWH(inner.left, inner.top, w, inner.height), p..color = percent <= 20 ? kEssence : kSignal);
  }

  @override
  bool shouldRepaint(BatteryGlyphPainter old) => old.percent != percent;
}
