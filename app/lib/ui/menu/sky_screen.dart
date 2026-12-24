/// O app Céu do celular (docs/GDD.md, "Celular mágico"): o clima de agora e das próximas janelas, com o que cada um muda no
/// spawn, os eventos ativos e o motivo, e a lua. Tocar no clima do HUD abre aqui. Só desenha: o clima vem de um
/// [SkyOutlook] (`world/sky_outlook.dart`).
library;

import '../../core/plural.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../capture/eco_type.dart';
import '../../capture/sky_rules.dart' show moonPressed;
import '../../core/astro.dart';
import '../../core/climate_events.dart' show climateOfStack;
import '../../core/zodiac.dart';
import '../../data/climate_catalog.dart';
import '../../world/dew_prism.dart';
import '../../world/sky_outlook.dart';
import '../colors.dart';
import '../game/moon_hud.dart' show MoonPainter, WeatherGlyphPainter;
import 'phone_status.dart' show phoneClock;
import 'screen_frame.dart';
import '../kit.dart' show UiIcon;
import '../craft/ui_art.dart' show UiArt;
import '../tema.dart';
import '../kit_controls.dart';

const _body = TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText);
const _dim = TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim);

class SkyScreen extends StatefulWidget {
  const SkyScreen({required this.nowUtc, required this.lat, required this.catalog, this.shown, this.outlook, this.windows = 6, this.nextEvent, this.calendar, this.prisms, this.usePrism, this.observatory, super.key});

  final int Function() nowUtc;

  /// A latitude do jogador (o hemisfério espelha a lua).
  final double Function() lat;
  final ClimateCatalog catalog;

  /// O clima que se vê agora (pode ser o da rede, só visual). `null` sem a Rua viva: o Céu mostra só a lua.
  final ClimateInfo Function()? shown;
  final SkyOutlook? outlook;

  /// Quantas janelas listar, a de agora inclusive.
  final int windows;

  /// O próximo evento do calendário do Véu depois de [nowUtc] (`climate_outlook.dart`, `nextCalendarEvent`).
  final ({String event, String climate, int startUtc})? Function(int nowUtc)? nextEvent;

  /// Época 12: os próximos itens do calendário do Véu, cada um marcado como clima ou evento (`nextCalendarItems`). Com ele,
  /// a lista substitui [nextEvent].
  final List<({String event, String what, bool isEvent, int startUtc})> Function(int nowUtc)? calendar;

  /// Quantos Prismas de orvalho há na bolsa, e usar um (aponta o pé do arco-íris; `null`: nenhum arco, nada gasto).
  final int Function()? prisms;
  final PrismReading? Function()? usePrism;

  /// 0.30.0: com um Observatório funcionando, as chuvas de meteoros e os eclipses dos próximos dias (`observatoryForecast`).
  final List<({String name, bool eclipse, int startUtc, int? maxUtc})> Function(int nowUtc)? observatory;

  @override
  State<SkyScreen> createState() => _SkyScreenState();
}

class _SkyScreenState extends State<SkyScreen> {
  Timer? _tick;

  /// O próximo evento, calculado uma vez por janela de 3 h (varre até um ano de janelas).
  int? _nextAt;
  ({String event, String climate, int startUtc})? _next;
  List<({String event, String what, bool isEvent, int startUtc})> _items = const [];

  /// 0.30.0: a previsão do Observatório, também uma vez por janela.
  int? _obsAt;
  List<({String name, bool eclipse, int startUtc, int? maxUtc})> _obs = const [];

  /// A última leitura do prisma, ou a frase de quando não havia arco.
  String? _prism;

  void _usePrism() {
    final r = widget.usePrism?.call();
    setState(() => _prism = r == null
        ? 'O prisma fica claro: nenhum arco-íris agora. Ele não se gastou.'
        : 'O pé do arco-íris está a ${r.distanceM.round()} m, para o ${compassPoint(r.bearingDeg)} (${r.bearingDeg.round()}°). O prisma se desfez.');
  }

  static String _when(int utc) {
    final d = DateTime.fromMillisecondsSinceEpoch(utc * 1000); // só exibição: o horário do aparelho
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} ÀS ${phoneClock(utc)}';
  }

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// 0.26.0: o ícone do Aseprite do evento (`event/<id>`, a bandeirola) ou do clima (`climate/<id>`); o glifo de antes de reserva.
  Widget _glyph(ClimateInfo i, {double size = 18}) => UiIcon(UiArt.instance?.image('event/${i.id}') != null ? 'event/${i.id}' : 'climate/${i.id}',
      size: size, fallback: FittedBox(child: CustomPaint(size: const Size(18, 18), painter: WeatherGlyphPainter(i))));

  @override
  Widget build(BuildContext context) {
    final now = widget.nowUtc();
    final cycle = moonCycle(now);
    final toFull = ((0.5 - cycle) % 1) * synodicMonthDays, toNew = ((1 - cycle) % 1) * synodicMonthDays;
    final list = widget.outlook?.call(now, widget.windows) ?? const <SkyWindow>[];
    final shown = widget.shown?.call();
    final active = [for (final w in list.take(1)) if (w.reason != null) w];
    final window = now ~/ 10800;
    if ((widget.nextEvent != null || widget.calendar != null) && _nextAt != window) {
      _nextAt = window;
      _next = widget.nextEvent?.call(now);
      _items = widget.calendar?.call(now) ?? const [];
    }
    // Época 12: o clima e os eventos separados. O "Agora" é só o clima; os eventos vêm em "Eventos ativos".
    if (widget.observatory != null && _obsAt != window) {
      _obsAt = window;
      _obs = widget.observatory!(now);
    }
    final events = list.isEmpty ? const <OutlookEvent>[] : list.first.events;
    final climateNow = shown == null ? null : widget.catalog.of(climateOfStack(shown.id));
    final next = _next;
    final prisms = widget.prisms?.call() ?? 0;
    return ScreenFrame(
      title: 'Céu',
      subtitle: phoneClock(now),
      children: [
        if (shown != null && climateNow != null) ...[
          const SectionTitle('Clima agora'),
          Container(
            key: const Key('sky-now'),
            padding: const EdgeInsets.all(12),
            decoration: panelBox(line: kSignal),
            child: Row(children: [
              _glyph(climateNow, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(climateNow.name.toUpperCase(), style: const TextStyle(fontSize: 16, color: kText)),
                  Text(climateNow.hud, style: _body),
                  if (list.isNotEmpty && list.first.climateId != climateNow.id)
                    Text('No mundo: ${widget.catalog.of(list.first.climateId).name}. O clima da rede é só visual.', style: _dim),
                ]),
              ),
            ]),
          ),
          const SectionTitle('Eventos ativos'),
          if (active.isEmpty && events.isEmpty) const Text('Nenhum evento agora.', style: _dim),
          for (final e in events)
            Container(
              key: Key('sky-layer-event-${e.id}'),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: panelBox(line: kVeil),
              child: Row(children: [
                _glyph(widget.catalog.of(e.id), size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${e.name} · até ${phoneClock(e.endUtc)}${e.waited ? ' · esperou a vaga' : ''}\n${e.effect}\n${e.reason}',
                    style: _body,
                  ),
                ),
              ]),
            ),
          for (final w in active)
            Container(
              key: const Key('sky-event'),
              padding: const EdgeInsets.all(12),
              decoration: panelBox(line: kEssence),
              child: Text('${w.reason!}: ${widget.catalog.of(w.climateId).name}. ${widget.catalog.of(w.climateId).hud}', style: _body),
            ),
          const SectionTitle('Próximas janelas'),
          for (final w in list.skip(1))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 44, child: Text(phoneClock(w.startUtc), style: _dim)),
                _glyph(widget.catalog.of(w.climateId)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${widget.catalog.of(w.climateId).hud}${w.reason == null ? '' : ' · ${w.reason}'}${w.events.isEmpty ? '' : ' · evento: ${w.events.map((e) => e.name).join(', ')}'}'.toUpperCase(),
                    style: w.reason == null ? _body : _body.copyWith(color: kEssence),
                  ),
                ),
              ]),
            ),
        ],
        if (widget.calendar != null) ...[
          const SectionTitle('Calendário do Véu'),
          if (_items.isEmpty) const Text('Nenhum evento no calendário.', key: Key('sky-next-event'), style: _body),
          for (final (i, it) in _items.indexed)
            Text(
              '${it.event} · ${it.isEvent ? 'evento' : 'clima'}: ${it.what}. ${_when(it.startUtc)}.',
              key: Key(i == 0 ? 'sky-next-event' : 'sky-next-event-$i'),
              style: _body,
            ),
          for (final p in widget.catalog.calendarPending)
            Text(
              '${p.name}: ${[for (final c in p.climates) widget.catalog.of(c).name].join(' e ')}. ${p.note}',
              key: Key('sky-pending-${p.id}'),
              style: _dim,
            ),
        ] else if (widget.nextEvent != null) ...[
          const SectionTitle('Calendário do Véu'),
          Text(
            next == null ? 'Nenhum evento no calendário.' : 'Próximo: ${next.event}, ${next.climate}. ${_when(next.startUtc)}.',
            key: const Key('sky-next-event'),
            style: _body,
          ),
          for (final p in widget.catalog.calendarPending)
            Text(
              '${p.name}: ${[for (final c in p.climates) widget.catalog.of(c).name].join(' e ')}. ${p.note}',
              key: Key('sky-pending-${p.id}'),
              style: _dim,
            ),
        ],
        if (widget.observatory != null) ...[
          const SectionTitle('Observatório'),
          for (final (i, f) in _obs.indexed)
            Text(
              '${f.name} · ${f.eclipse ? 'ECLIPSE' : 'Chuva de meteoros'}: ${_when(f.startUtc)}${f.maxUtc == null ? '' : ', máximo ${_when(f.maxUtc!)}'}.',
              key: Key('sky-observatory-$i'),
              style: _body.copyWith(color: kSignal),
            ),
          if (_obs.isEmpty) const Text('Nada no céu nos próximos dias.', key: Key('sky-observatory-none'), style: _dim),
        ],
        if (widget.usePrism != null && (prisms > 0 || _prism != null)) ...[
          const SectionTitle('Arco-íris'),
          if (_prism != null) Text(_prism!, key: const Key('sky-prism-reading'), style: _body.copyWith(color: kSignal)),
          if (prisms > 0)
            KitButton(key: const Key('sky-use-prism'), label: 'Usar prisma de orvalho ($prisms)', onTap: _usePrism, tone: kSignal),
        ],
        const SectionTitle('Lua'),
        Row(children: [
          UiIcon('moon/moon_${moonPhaseIndex(cycle)}',
              key: const Key('sky-moon'), size: 48, flip: widget.lat() >= 0, fallback: CustomPaint(size: const Size(48, 48), painter: MoonPainter(cycle, widget.lat() < 0))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(moonPhaseNames[moonPhase(now)]!.toUpperCase(), style: const TextStyle(fontSize: 16, color: kText)),
              Text('${(moonIllumination(now) * 100).round()}% iluminada', style: _body),
              Text('Cheia em ${countText(toFull.round(), 'dia')} · nova em ${countText(toNew.round(), 'dia')}', style: _dim),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        Text(skyLines(now).join('\n'), key: const Key('sky-tuning'), style: _body),
      ],
    );
  }
}

/// 1.0: o que o céu de agora faz com a sintonia, uma frase por astro.
List<String> skyLines(int utc) {
  final phase = moonPhase(utc), pressed = moonPressed(phase), sign = sunSign(utc);
  return [
    if (phase == MoonPhase.newMoon)
      'Lua nova: todos os tipos resistem mais e rendem mais, e as Brilhantes aparecem mais.'
    else if (pressed.isNotEmpty)
      '${moonPhaseNames[phase]}: ${[for (final t in EcoType.values) if (pressed.contains(t)) t.label].join(', ')} resistem mais e rendem mais.'
    else
      '${moonPhaseNames[phase]}: a lua não aperta ninguém.',
    'Sol em ${sign.label}: mais Ecos do tipo ${EcoType.values.byName(sign.type).label}, um pouco mais fortes.',
    if (mercuryRetrograde(utc)) 'Mercúrio retrógrado: às vezes o dial gira ao contrário por um instante.',
  ];
}
