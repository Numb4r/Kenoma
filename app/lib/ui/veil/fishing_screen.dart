/// 1.0 (M6): o app Pescaria (GDD, "Pescaria"): escolher a isca, lançar, esperar a mordida e o jogo de tensão. Perto da água a
/// linha desce nela; em qualquer outro lugar, desce no Véu. As regras estão em `veil/trades.dart`.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../capture/vibe.dart';
import '../../player/game_state.dart';
import '../../player/progression.dart' show localDay;
import '../../veil/build.dart';
import '../../veil/trades.dart';
import '../../veil/veil_data.dart';
import '../../veil/veil_driver.dart';
import '../craft/ui_art.dart' show UiFrame;
import '../game_notice.dart';
import '../kit.dart';
import '../kit_controls.dart';
import '../menu/screen_frame.dart';
import '../tema.dart';
import '../tuning/vibration_driver.dart';
import 'veil_kit.dart';

/// O que morde muda a cada hora cheia.
const int kBiteWindowS = 3600;

class FishingScreen extends StatefulWidget {
  const FishingScreen({required this.driver, required this.nearWater, this.vibration, super.key});

  final VeilDriver driver;
  final bool Function() nearWater;
  final VibrationPlayer? vibration;

  @override
  State<FishingScreen> createState() => _FishingScreenState();
}

class _FishingScreenState extends State<FishingScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  late final VibrationPlayer _buzz = widget.vibration ?? DeviceVibration();
  Duration _last = Duration.zero;
  FishFight? _fight;
  BaitDef? _bait;
  bool _holding = false;
  String _said = '';

  VeilDriver get _v => widget.driver;
  GameState get _s => _v.state;
  VeilData get _d => _v.d;

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  String _line(String key) {
    final t = _d.texts('fishing/texts', key);
    return t.isEmpty ? '' : t[_v.nowUtc() % t.length];
  }

  void _cast(BaitDef bait) {
    final rod = bestRod(_s, _d);
    if (rod == null || _s.count(bait.id) == 0) return;
    final now = _v.nowUtc(), window = now ~/ kBiteWindowS, days = _s.veil.days;
    final n = days['cast_window'] == window ? (days['cast_n'] ?? 0) + 1 : 0;
    days
      ..['cast_window'] = window
      ..['cast_n'] = n;
    final bite = biteAt(_v.data,
        seed: _v.world.field.seed, epoch: _v.points.epochIdAt(now), cx: _v.world.playerX.floor() ~/ 2, cy: _v.world.playerY.floor() ~/ 2, window: window, cast: n,
        where: widget.nearWater() ? 'water' : 'veil', rod: rod, bait: bait, playerLevel: _s.playerLevel);
    double tackle(String item, String k) => _s.count(item) > 0 ? _d.number('fishing/tackle/$item', k) : 0;
    setState(() {
      _bait = bait;
      _said = 'A linha desceu. Espere a mordida.';
      _fight = FishFight(bite: bite, rod: rod, lineBonus: (_v.fx()['fish_pull'] ?? 0) + tackle('item.line.ether', 'fish_pull'), warnS: tackle('item.float.bell', 'warn_s'), hooks: bait.miniboss ? 3 : 1);
      _last = Duration.zero;
    });
    if (_ticker.isActive) _ticker.stop();
    _ticker.start();
  }

  void _tick(Duration at) {
    final f = _fight;
    final dt = ((at - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = at;
    if (f == null || f.over) return;
    final before = f.phase;
    setState(() {
      f.tick(dt, holding: _holding);
      if (f.phase != before) _phase(f);
    });
  }

  void _phase(FishFight f) {
    switch (f.phase) {
      case FishPhase.bite:
        _buzz.play(const VibePattern([VibeSegment(0, 220, 255), VibeSegment(90, 220, 255)]));
        // A isca se gasta na mordida.
        if (!lucky(_v.fx()['bait_save_pct'], [_v.nowUtc(), f.bite.weight])) _s.spend({_bait!.id: 1});
        _said = _line('fish.bite');
      case FishPhase.landed:
        final up = landFish(_s, _d, f.bite, _v.nowUtc(), fx: _v.fx());
        _said = '${_v.data.itemName(f.bite.item)}: na Bolsa.${up == null ? '' : ' ${_d.trade('fishing')?.name} nível $up: ${_d.trade('fishing')?.titles[up - 1]}.'}';
        _ticker.stop();
      case FishPhase.snapped:
        _said = _line('fish.snap');
        _ticker.stop();
      case FishPhase.gone:
        _said = _line('fish.nothing');
        _ticker.stop();
      case FishPhase.pulling || FishPhase.waiting:
        _said = _line('fish.pull');
    }
  }

  void _press(bool down) {
    final f = _fight;
    if (f == null || f.over) return;
    setState(() {
      _holding = down;
      if (!down || f.phase == FishPhase.pulling) return;
      f.hook();
      _phase(f);
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _s,
        builder: (context, _) {
          final f = _fight;
          if (f != null && !f.over) return _playing(f);
          final rod = bestRod(_s, _d), water = widget.nearWater(), baits = baitsFor(_s, _d, water ? 'water' : 'veil');
          final day = localDay(_v.nowUtc()), want = fishRequest(_s, _d, day), level = tradeLevel(_s, _d, 'fishing');
          return ScreenFrame(title: 'Pescaria', children: [
            if (f != null) ...[
              Row(children: [
                if (f.phase == FishPhase.landed) UiIcon(itemIcon(f.bite.item)),
                if (f.phase == FishPhase.landed) const SizedBox(width: 10),
                Expanded(child: Text(_said, key: const Key('fish-result'), style: KTexto.corpo.copyWith(color: f.phase == FishPhase.landed ? KCores.sinalCiano : KCores.brasaLaranja))),
              ]),
              const SizedBox(height: 12),
            ],
            if (rod == null)
              KitState(KitStateKind.empty, key: const Key('fish-no-rod'), text: _d.text('ui', 'fishing.empty'))
            else ...[
              Text(water ? 'Aqui a linha desce na água.' : 'Longe da água, a linha desce no Véu.', key: const Key('fish-where'), style: KTexto.corpo),
              const SizedBox(height: 8),
              KitRow(leading: UiIcon(itemIcon(rod.id)), title: _v.data.itemName(rod.id), subtitle: 'Aguenta peso ${rod.maxWeight}. ${_d.trade('fishing')?.titles[level - 1]}, nível $level.'),
              const SectionTitle('Lançar com'),
              if (baits.isEmpty) Text('Nenhuma isca que sirva aqui. A Bancada faz.', key: const Key('fish-no-bait'), style: KTexto.corpo),
              for (final b in baits)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: KitRow(key: Key('bait-${b.id}'), leading: UiIcon(itemIcon(b.id)), title: _v.data.itemName(b.id), subtitle: 'Você tem ${_s.count(b.id)}. ${_v.data.craft.items[b.id]?.desc ?? ''}', onTap: () => _cast(b)),
                ),
            ],
            if (want != null) ...[
              const SectionTitle('Pedido de hoje no Limen'),
              Builder(builder: (context) {
                final post = fishPost(_s, _v.data, day)!, done = post.done;
                return KitRow(
                  key: const Key('fish-request'),
                  leading: UiIcon(itemIcon(want.fish)),
                  title: post.user,
                  subtitle: done ? 'Entregue. Amanhã tem outro.' : post.text,
                  locked: done || _s.count(want.fish) == 0,
                  onTap: done || _s.count(want.fish) == 0
                      ? null
                      : () {
                          if (fillRequest(_s, _d, day)) showGameNotice(context, 'Entregue. ${want.n}× ${_v.data.itemName(want.prize)} na Bolsa.', kind: NoticeKind.success);
                        },
                );
              }),
            ],
          ]);
        },
      );

  Widget _playing(FishFight f) => ScreenFrame(title: 'Pescaria', children: [
        SizedBox(height: 40, child: Text(f.warned ? 'O guizo tremeu. Está vindo.' : _said, key: const Key('fish-said'), maxLines: 2, style: KTexto.corpo)),
        const SizedBox(height: 8),
        UiFrame(name: 'panel_inset', child: SizedBox(height: 200, child: CustomPaint(painter: _LinePainter(f, f.t), child: const SizedBox.expand()))),
        const SizedBox(height: 12),
        if (f.phase == FishPhase.pulling) ...[
          Text('Tensão da linha', style: KTexto.corpoPequeno.copyWith(color: f.tension > 0.75 ? KCores.falha : KCores.textoMudo)),
          KitBar(fraction: f.tension),
          const SizedBox(height: 6),
          Text(f.hooks > 1 ? 'Recolhido, vez ${f.stage + 1} de ${f.hooks}' : 'Recolhido', style: KTexto.corpoPequeno),
          KitBar(fraction: f.pulled),
        ],
        const SizedBox(height: 16),
        Semantics(
          button: true,
          child: Listener(
            key: const Key('fish-hold'),
            behavior: HitTestBehavior.opaque,
            onPointerDown: (_) => _press(true),
            onPointerUp: (_) => _press(false),
            onPointerCancel: (_) => _press(false),
            child: UiFrame(
              name: _holding ? 'panel_inset' : 'panel',
              child: SizedBox(
                height: 96,
                child: Center(
                  child: Text(switch (f.phase) { FishPhase.bite => 'Fisgue!', FishPhase.pulling => 'Segure para puxar, solte para aliviar', _ => 'Espere' },
                      key: const Key('fish-action'), textAlign: TextAlign.center, style: KTexto.titulo.copyWith(color: f.phase == FishPhase.bite ? KCores.brasaLaranja : KCores.texto)),
                ),
              ),
            ),
          ),
        ),
      ]);
}

/// A linha: a boia, o fio que verga com a tensão e a sombra que sobe.
class _LinePainter extends CustomPainter {
  const _LinePainter(this.f, this.t);

  final FishFight f;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const px = 4.0;
    double q(double v) => (v / px).floorToDouble() * px;
    final water = size.height * 0.4, pulling = f.phase == FishPhase.pulling, bite = f.phase == FishPhase.bite;
    canvas.drawRect(Rect.fromLTRB(0, q(water), size.width, size.height), Paint()..color = KCores.superficie1);
    final wave = Paint()..color = KCores.veuVioleta;
    for (var x = 0.0; x < size.width; x += px * 6) {
      canvas.drawRect(Rect.fromLTWH(x, q(water + math.sin(x / 40 + t * 1.6) * 3), px * 4, px), wave);
    }
    final deep = pulling ? water + (size.height - water - 24) * (1 - f.pulled) + 8 : size.height - 28;
    final x = size.width / 2 + (pulling ? math.sin(t * 2.4) * 40 * f.force : 0), top = Offset(size.width * 0.82, 8);
    final line = Paint()..color = pulling && f.tension > 0.75 ? KCores.falha : KCores.texto;
    final to = Offset(x, pulling ? deep : water);
    for (var i = 0; i <= 40; i++) {
      final k = i / 40, sag = math.sin(k * math.pi) * (pulling ? (1 - f.tension) * 36 : 28);
      canvas.drawRect(Rect.fromLTWH(q(top.dx + (to.dx - top.dx) * k), q(top.dy + (to.dy - top.dy) * k + sag), px / 2, px), line);
    }
    if (pulling) {
      final w = 24.0 + f.bite.weight * 4;
      final body = Paint()..color = KCores.contorno;
      canvas
        ..drawRect(Rect.fromLTWH(q(x - w / 2), q(deep), w, 12), body)
        ..drawRect(Rect.fromLTWH(q(x + w / 2), q(deep - 4), 8, 20), body)
        ..drawRect(Rect.fromLTWH(q(x - w / 2 + 6), q(deep + 2), px, px), Paint()..color = KCores.sinalCiano);
    } else {
      final dip = bite ? 14.0 : math.sin(t * 1.6) * 3;
      canvas
        ..drawRect(Rect.fromLTWH(q(x - 6), q(water - 10 + dip), 12, 8), Paint()..color = KCores.brasaLaranja)
        ..drawRect(Rect.fromLTWH(q(x - 6), q(water - 2 + dip), 12, 6), Paint()..color = KCores.texto);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.t != t || old.f.phase != f.phase;
}
