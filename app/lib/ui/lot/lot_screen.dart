/// O lote no Véu (0.29.0, GDD rev 402): a cena da casa. O Conjurador anda tocando no chão (o caminho contorna paredes e
/// objetos), o Familiar segue, as criaturas que trabalham ficam na frente da estação e as guardadas passeiam devagar.
/// Tocar numa estação abre o cartão dela (o mesmo do app Casa); na Bancada, a Bancada; no baú, na estante ou no santuário,
/// o Armazém. O modo construir abre a paleta por abas; peça escolhida entra na casa tocada, peça tocada pode girar, mover
/// ou voltar para o Armazém. A regra fica em `crafting/lot_actions.dart`; aqui só se desenha e se toca.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;

import '../../core/astro.dart' show dayLightAt;
import '../../core/fnv.dart';
import '../../core/tiles.dart';
import '../../crafting/lot_actions.dart';
import '../../crafting/home_actions.dart' show ensureLotStarted;
import '../../crafting/stations.dart' show workersOf;
import '../../data/game_data.dart';
import '../../player/game_state.dart';
import '../../player/lot.dart';
import '../../world/lot_path.dart';
import '../colors.dart';
import '../craft/bench_screen.dart';
import '../craft/craft_context.dart';
import '../craft/ui_art.dart';
import '../kit.dart' show UiIcon;
import '../pressable.dart';
import '../game/creature_anim.dart';
import '../game/creature_art.dart';
import '../menu/home_screen.dart';
import '../sprites/player_art.dart';
import '../sprites/sprite_image.dart';
import '../tuning/tuning_screen.dart' show PixelButton;
import 'lot_camera.dart';
import 'lot_painter.dart';
import '../game_notice.dart';
import '../tema.dart';

class LotScreen extends StatefulWidget {
  const LotScreen({required this.state, required this.data, required this.ctx, this.startBuild = false, this.startZoom, this.animate = true, super.key});

  final GameState state;
  final GameData data;
  final CraftContext ctx;

  /// Abre já no modo construir (o debug e as capturas).
  final bool startBuild;

  /// 0.29.1: o zoom de entrada no lugar do enquadramento (o debug: a pinça não sai pelo adb), centrado no Conjurador.
  final double? startZoom;

  /// Sem o relógio de quadros (testes de widget: o ticker sem fim prende o `pumpAndSettle`).
  final bool animate;

  @override
  State<LotScreen> createState() => _LotScreenState();
}

class _Wander {
  _Wander(this.x, this.y);
  double x, y;
  List<(int, int)> path = [];
  double wait = 1;
  int step = 0;
  bool left = false;
}

class _LotScreenState extends State<LotScreen> with SingleTickerProviderStateMixin {
  GameState get _s => widget.state;
  GameData get _d => widget.data;
  String _t(String key) => _d.home.text(key);

  Ticker? _ticker;
  Duration _last = Duration.zero;
  double _time = 0;

  // O Conjurador (pés em casas) e o Familiar, atrás dele.
  double _px = 0.5, _py = 0.7, _fx = -0.5, _fy = 0.7;
  bool _left = false;
  List<(int, int)> _path = [];
  bool get _walking => _path.isNotEmpty;

  // 0.29.1: a câmera (centro em casas e zoom), enquadrada no primeiro quadro; a pinça guarda de onde partiu.
  double _camX = 0, _camY = 0, _zoom = 1;
  Size? _view;
  (double, double)? _pinchCam;
  double _pinchZoom = 1;
  Offset _pinchFocal = Offset.zero;

  final _wander = <String, _Wander>{};
  List<ui.Image> _playerFrames = const [];
  List<ui.Image> _familiar = const [];
  final _sprites = <String, ui.Image>{};

  // O modo construir.
  late bool _build = widget.startBuild;
  String _tab = 'floor';
  String? _piece;
  int _rot = 0;
  int? _selected;
  bool _moving = false;
  List<(int, int)>? _ghost;
  bool _ghostOk = true;

  @override
  void initState() {
    super.initState();
    ensureLotStarted(_s, _d);
    final start = nearestWalkable((0, 1), lotGrid(_s, _d).walkable, radius: 8) ?? (0, 1);
    _px = start.$1 + 0.5;
    _py = start.$2 + 0.7;
    _fx = start.$1 - 0.5;
    _fy = _py;
    if (_d.home.tabs.isNotEmpty) _tab = _d.home.tabs.first.$1;
    if (widget.animate) _ticker = createTicker(_tick)..start();
    unawaited(_load());
  }

  Future<void> _load() async {
    final frames = await loadPlayerFramesMap(masked: _s.masked);
    final fam = await loadFamiliarFrames(school: _s.conjurer.school);
    if (!mounted) return;
    setState(() {
      _playerFrames = frames;
      _familiar = fam;
    });
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = now;
    _time += dt;
    final walking = _walking;
    _stepPlayer(dt);
    final g = lotGrid(_s, _d);
    _stepWanderers(dt, g);
    final view = _view;
    if (walking && view != null) {
      final (x, y) = followLot(_camX, _camY, _px, _py - 0.5, _zoom, view);
      _setCam(clampLotCamera(x, y, _zoom, view, g));
    }
    setState(() {});
  }

  void _stepPlayer(double dt) {
    final cps = _s.balance.home.walkCps;
    var budget = cps * dt;
    while (_path.isNotEmpty && budget > 0) {
      final (cx, cy) = _path.first;
      final tx = cx + 0.5, ty = cy + 0.7;
      final dx = tx - _px, dy = ty - _py;
      final dist = (dx * dx + dy * dy);
      if (dist < 1e-6) {
        _path.removeAt(0);
        continue;
      }
      final d = dist < budget * budget ? 1.0 : budget / math.sqrt(dist);
      if (dx.abs() > 1e-3) _left = dx < 0;
      _px += dx * d;
      _py += dy * d;
      budget -= math.sqrt(dist) * d;
      if (d >= 1) _path.removeAt(0);
    }
    // O Familiar vai atrás, a uma casa, sem pressa.
    final fx = _px + (_left ? 0.9 : -0.9), fy = _py;
    _fx += (fx - _fx) * (dt * 3).clamp(0, 1);
    _fy += (fy - _fy) * (dt * 3).clamp(0, 1);
  }

  /// As guardadas no santuário passeiam: um destino perto a cada poucos segundos, pelo caminho, devagar.
  void _stepWanderers(double dt, LotGrid grid) {
    final stored = _s.home.stored;
    _wander.removeWhere((k, _) => !stored.contains(k));
    for (final uid in stored) {
      final w = _wander.putIfAbsent(uid, () {
        final h = fnv1a64([for (final c in uid.codeUnits) c]);
        final c = nearestWalkable((hashMod(h, 8) - 4, hashMod(fnv1a64([h, 1]), 8) - 4), grid.walkable, radius: 10) ?? (0, 0);
        return _Wander(c.$1 + 0.5, c.$2 + 0.7);
      });
      if (w.path.isEmpty) {
        w.wait -= dt;
        if (w.wait > 0) continue;
        final h = fnv1a64([for (final c in uid.codeUnits) c, w.step++]);
        final from = (w.x.floor(), w.y.floor());
        final target = nearestWalkable((from.$1 + hashMod(h, 7) - 3, from.$2 + hashMod(fnv1a64([h, 2]), 7) - 3), grid.walkable, radius: 3);
        w.path = target == null ? [] : (lotPath(from, target, grid.walkable) ?? []);
        w.wait = 3 + hashMod(fnv1a64([h, 3]), 4).toDouble();
        continue;
      }
      var budget = _s.balance.home.wanderCps * dt;
      while (w.path.isNotEmpty && budget > 0) {
        final (cx, cy) = w.path.first;
        final dx = cx + 0.5 - w.x, dy = cy + 0.7 - w.y;
        final dist = math.sqrt(dx * dx + dy * dy);
        if (dist <= budget) {
          w.x += dx;
          w.y += dy;
          budget -= dist;
          w.path.removeAt(0);
        } else {
          if (dx.abs() > 1e-3) w.left = dx < 0;
          w.x += dx / dist * budget;
          w.y += dy / dist * budget;
          budget = 0;
        }
      }
    }
  }

  void _say(String text, NoticeKind kind) => showGameNotice(context, text, kind: kind, seconds: 2);

  String _piece_(String item) => _d.itemName(item);

  void _lotResult(LotResult r, String item) {
    final msg = switch (r) {
      LotResult.ok => null,
      LotResult.outside => _t('lot_no_fit'),
      LotResult.occupied => _t('lot_occupied'),
      LotResult.needsWall => _t('lot_needs_wall').replaceAll('{peca}', _piece_(item)),
      LotResult.needsStraightWall => _t('lot_needs_straight_wall').replaceAll('{peca}', _piece_(item)),
      LotResult.needsFrontWall => _t('lot_needs_front_wall'),
      LotResult.storageFull => _t('lot_storage_full'),
      LotResult.noneLeft => _t('lot_none_left'),
      LotResult.noHome || LotResult.invalid => 'Não deu.',
    };
    if (msg != null) _say(msg, NoticeKind.alert); // só a recusa: o ok não fala
  }

  /// Anda até [cell] (ou a casa livre mais perto dela).
  void _walkTo((int, int) cell) {
    final g = lotGrid(_s, _d);
    final target = nearestWalkable(cell, g.walkable, radius: 4);
    if (target == null) return;
    final from = (_px.floor(), _py.floor());
    final path = lotPath(g.walkable(from.$1, from.$2) ? from : (nearestWalkable(from, g.walkable) ?? from), target, g.walkable);
    if (path != null) _path = path.skip(1).toList();
  }

  void _open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  void _onTap(Size view, Offset at) {
    final (cx, cy) = LotPainter.cellAt(view, _camX, _camY, at, zoom: _zoom);
    final g = lotGrid(_s, _d);
    if (!_build) {
      final hit = g.object[(cx, cy)];
      final d = hit == null ? null : _d.home.pieces[hit.item];
      _walkTo((cx, cy));
      if (d?.station != null) _open(HomeScreen(state: _s, data: _d, ctx: widget.ctx, inLot: true, focus: 'station:${d!.station}'));
      if (d?.opens == 'bench') _open(CraftBenchScreen(state: _s, data: _d, ctx: widget.ctx));
      if (d?.opens == 'fossils') _open(HomeScreen(state: _s, data: _d, ctx: widget.ctx, inLot: true, focus: 'fossils'));
      if (d?.opens == 'storage') _open(HomeScreen(state: _s, data: _d, ctx: widget.ctx, inLot: true, focus: 'storage'));
      return;
    }
    final now = widget.ctx.nowUtc();
    final sel = _selected;
    if (sel != null && _moving) {
      final p = _s.home.lot.placed.firstWhere((q) => q.uid == sel);
      final r = movePiece(_s, _d, sel, cx, cy, p.rot);
      _lotResult(r, p.item);
      setState(() {
        _moving = false;
        if (r == LotResult.ok) _selected = null;
      });
      return;
    }
    final item = _piece;
    final hit = g.topAt(cx, cy);
    if (item != null) {
      final d = _d.home.pieces[item]!;
      final r = placePiece(_s, _d, item, cx, cy, _rot, now);
      // 0.29.1: a peça da paleta não cabe porque já tem peça ali: o toque seleciona a que está colocada.
      if (r == LotResult.occupied && hit != null) {
        setState(() {
          _piece = null;
          _ghost = null;
          _selected = hit.uid;
        });
        return;
      }
      _lotResult(r, item);
      setState(() {
        _ghost = footprint(d, cx, cy, d.turns ? _rot : 0).toList();
        _ghostOk = r == LotResult.ok;
      });
      return;
    }
    // Tocar numa peça seleciona (contorno e a barra perto dela); no chão vazio, desfaz.
    setState(() {
      _selected = hit?.uid;
      _moving = false;
      _ghost = null;
    });
  }

  /// No primeiro quadro (e se a tela mudar de tamanho), enquadra a área construída; depois só segura a câmera na borda.
  void _frame(Size view, LotGrid g) {
    if (_view == view) return;
    if (_view == null) {
      final (x, y, zoom) = frameLot(g, view, (_px.floor(), _py.floor()));
      final z = widget.startZoom;
      _zoom = z?.clamp(lotMinZoom(view, g), kLotMaxZoom).toDouble() ?? zoom;
      _setCam(z == null ? (x, y) : clampLotCamera(_px, _py - 0.5, _zoom, view, g));
    } else {
      _zoom = _zoom.clamp(lotMinZoom(view, g), kLotMaxZoom).toDouble();
      _setCam(clampLotCamera(_camX, _camY, _zoom, view, g));
    }
    _view = view;
  }

  void _setCam((double, double) c) {
    _camX = c.$1;
    _camY = c.$2;
  }

  /// As portas na casa do Conjurador ou numa vizinha (as oito em volta) ficam abertas.
  Set<(int, int)> _doorsNear(LotGrid g) {
    final x = _px.floor(), y = _py.floor();
    return {
      for (final MapEntry(key: k, value: a) in g.attach.entries)
        if ((_d.home.pieces[a.item]?.walk ?? false) && (k.$1 - x).abs() <= 1 && (k.$2 - y).abs() <= 1) k,
    };
  }

  List<LotBeing> _beings(LotGrid g) {
    final out = <LotBeing>[];
    final frame = _playerFrames.isEmpty ? null : _playerFrames[playerFrameAt(_time, moving: _walking)];
    out.add(LotBeing(image: frame, src: frame == null ? Rect.zero : Rect.fromLTWH(0, 0, frame.width.toDouble(), frame.height.toDouble()), x: _px, y: _py, sizePx: mapPlayerPx, flip: _left));
    final fam = idleFrameAt(_familiar, _time);
    out.add(LotBeing(image: fam, src: fam == null ? Rect.zero : Rect.fromLTWH(0, 0, fam.width.toDouble(), fam.height.toDouble()), x: _fx, y: _fy, sizePx: mapPlayerPx, flip: _left));
    // Quem trabalha fica na frente da estação, uma casa para cada; quem passa da largura fica ao lado.
    for (final p in g.state.placed) {
      final station = _d.home.pieces[p.item]?.station;
      if (station == null) continue;
      final ws = workersOf(_s, _s.home.station(station));
      final front = g.frontOf(p);
      for (final (i, w) in ws.indexed) {
        final c = _s.creature(w.uid);
        if (c == null) continue;
        final (x, y) = front[i % front.length];
        out.add(_creature(c, x + 0.5 + (i ~/ front.length) * 0.4, y + 0.7, flip: false));
      }
    }
    for (final e in _wander.entries) {
      final c = _s.creature(e.key);
      if (c != null) out.add(_creature(c, e.value.x, e.value.y, flip: e.value.left));
    }
    return out;
  }

  LotBeing _creature(CreatureInstance c, double x, double y, {required bool flip}) {
    final art = CreatureArt.of(c.speciesId);
    final px = mapPxOf(c.speciesId);
    if (art != null) {
      final strip = art.anims[CreatureAnim.idle]!;
      final body = art.bodyOf(CreatureAnim.idle, c.shiny ? null : c.variant);
      final k = loopFrame(_time, strip.frames, strip.fps, uid: c.uid.hashCode & 0xFFFF);
      final f = art.frame.toDouble();
      return LotBeing(image: body, src: Rect.fromLTWH(k * f, 0, f, f), x: x, y: y, sizePx: px, flip: flip);
    }
    final img = _sprites[c.speciesId];
    if (img == null && !_sprites.containsKey('loading:${c.speciesId}')) {
      unawaited(EcoSprite.loadMap(c.speciesId).then((s) {
        if (mounted) setState(() => _sprites[c.speciesId] = s.normal);
      }));
    }
    return LotBeing(image: img, src: img == null ? Rect.zero : Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), x: x, y: y, sizePx: px, flip: flip);
  }

  @override
  Widget build(BuildContext context) {
    final g = lotGrid(_s, _d);
    final c = _s.home.center;
    final (lat, lon) = c == null ? (-22.9, -47.06) : tileFractionToLatLon(c.$1, c.$2, biomeZoom);
    final working = {
      for (final p in g.state.placed)
        if (_d.home.pieces[p.item]?.station case final st? when (_s.home.stations[st]?.workers.isNotEmpty ?? false)) p.uid,
    };
    return Scaffold(
      key: const Key('lot-screen'),
      backgroundColor: const Color(0xFF120E1A),
      body: Stack(children: [
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, box) {
              _frame(box.biggest, g);
              return GestureDetector(
              key: const Key('lot-scene'),
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => _onTap(box.biggest, d.localPosition),
              onScaleStart: (d) {
                _pinchCam = (_camX, _camY);
                _pinchZoom = _zoom;
                _pinchFocal = d.localFocalPoint;
              },
              onScaleUpdate: (d) {
                final start = _pinchCam;
                if (start == null) return;
                final view = box.biggest;
                final zoom = (_pinchZoom * d.scale).clamp(lotMinZoom(view, g), kLotMaxZoom).toDouble();
                final (x, y) = pinchLot(start, _pinchZoom, _pinchFocal, d.localFocalPoint, zoom, view);
                setState(() {
                  _zoom = zoom;
                  _setCam(clampLotCamera(x, y, zoom, view, g));
                });
              },
              onScaleEnd: (_) => _pinchCam = null,
              child: CustomPaint(
                size: box.biggest,
                painter: LotPainter(LotFrame(
                  grid: g,
                  camX: _camX,
                  camY: _camY,
                  zoom: _zoom,
                  openDoors: _doorsNear(g),
                  time: _time,
                  light: dayLightAt(lat, lon, widget.ctx.nowUtc()),
                  beings: _beings(g),
                  working: working,
                  ghost: _build ? _ghost : null,
                  ghostOk: _ghostOk,
                  selected: _build ? _selected : null,
                  build: _build,
                )),
              ),
            );
            },
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 8, runSpacing: 8, children: [
              PixelButton(key: const Key('lot-exit'), label: _t('lot_exit'), color: kVeil, onTap: () => Navigator.of(context).maybePop()),
              PixelButton(
                key: const Key('lot-build'),
                label: _build ? _t('lot_done') : _t('lot_build'),
                color: _build ? kSignal : kDim,
                onTap: () => setState(() {
                  _build = !_build;
                  _piece = null;
                  _selected = null;
                  _moving = false;
                  _ghost = null;
                }),
              ),
            ]),
          ),
        ),
        ),
        if (_build) Positioned(left: 0, right: 0, bottom: 0, child: SafeArea(top: false, child: _palette())),
        ?_selectionBar(g),
      ]),
    );
  }

  Widget _palette() {
    final pieces = [for (final p in _d.home.pieces.values) if (p.tab == _tab) p];
    return Container(
      key: const Key('lot-palette'),
      color: kOutline.withValues(alpha: 0.92),
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Abas só com ícone; o rótulo aparece na ativa.
        Row(children: [
          for (final (id, _) in _d.home.tabs)
            Expanded(
              child: GestureDetector(
                key: Key('lot-tab-$id'),
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() {
                  _tab = id;
                  _piece = null;
                }),
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: id == _tab ? kVeil : Colors.transparent, width: 2))),
                  child: _icon(_d.home.pieces.values.where((p) => p.tab == id).firstOrNull?.item, 24, dim: id != _tab),
                ),
              ),
            ),
        ]),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text((_d.home.tabs.where((t) => t.$1 == _tab).firstOrNull?.$2 ?? ''), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kVeil)),
        ),
        SizedBox(
          height: 64,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final p in pieces)
              GestureDetector(
                key: Key('lot-piece-${p.item}'),
                onTap: () => setState(() {
                  _piece = _piece == p.item ? null : p.item;
                  _selected = null;
                  _moving = false;
                }),
                child: Container(
                  width: 64,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(color: kPanel, border: Border.all(color: _piece == p.item ? kSignal : kPanelLine, width: 2)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    _icon(p.item, 32),
                    Text('${piecesLeft(_s, p.item)}', key: Key('lot-count-${p.item}'), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)),
                  ]),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          if (_piece != null && (_d.home.pieces[_piece]?.turns ?? false))
            PixelButton(key: const Key('lot-turn'), label: _t('lot_turn'), color: kVeil, onTap: () => setState(() => _rot = (_rot + 1) % 4)),
        ]),
      ]),
    );
  }

  /// 0.29.1: a barra da peça selecionada, logo acima dela (abaixo, se não couber em cima): Mover, Girar (se gira) e Retirar.
  Widget? _selectionBar(LotGrid g) {
    final sel = _selected, view = _view;
    final p = sel == null ? null : _s.home.lot.placed.where((q) => q.uid == sel).firstOrNull;
    final d = p == null ? null : _d.home.pieces[p.item];
    if (!_build || p == null || d == null || view == null) return null;
    final (w, h) = d.layer == PieceLayer.object || d.layer == PieceLayer.flat ? d.size(p.rot) : (1, 1);
    final cell = kLotCellDp * _zoom;
    final left = (p.x - _camX) * cell + view.width / 2, top = (p.y - _camY) * cell + view.height / 2;
    const barH = 48.0;
    final above = top - barH - 8 - (d.layer == PieceLayer.object || d.layer == PieceLayer.wall ? 0.75 * cell : 0); // o que fica de pé sobe acima da casa
    final y = above > 72 ? above : top + h * cell + 8;
    return Positioned.fill(
      child: CustomSingleChildLayout(
        delegate: _BarAt(Offset(left + w * cell / 2, y)),
        child: Container(
        key: const Key('lot-selection-bar'),
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(color: kOutline.withValues(alpha: 0.92), border: Border.all(color: kSignal, width: 2)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _Tool(key: const Key('lot-move'), icon: 'tool_move', label: _t('lot_move'), color: _moving ? kSignal : kVeil, onTap: () => setState(() => _moving = !_moving)),
          if (d.turns)
            _Tool(
              key: const Key('lot-turn-selected'),
              icon: 'tool_turn',
              label: _t('lot_turn'),
              color: kVeil,
              onTap: () {
                _lotResult(movePiece(_s, _d, p.uid, p.x, p.y, p.rot + 1), p.item);
                setState(() {});
              },
            ),
          _Tool(
            key: const Key('lot-store'),
            icon: 'tool_remove',
            label: _t('lot_store'),
            color: kVeil,
            onTap: () {
              final r = removePiece(_s, _d, p.uid, widget.ctx.nowUtc());
              _lotResult(r.result, p.item); // sem espaço: o aviso, e a peça fica selecionada onde está
              if (r.result != LotResult.ok) return;
              _say(r.back.length > 1 ? _t('lot_wall_removed').replaceAll('{peca}', _piece_(r.back.last)) : _t('lot_returned').replaceAll('{peca}', _piece_(p.item)), NoticeKind.success);
              setState(() {
                _selected = null;
                _moving = false;
              });
            },
          ),
        ]),
      ),
      ),
    );
  }

  Widget _icon(String? item, double size, {bool dim = false}) {
    final img = item == null ? null : UiArt.instance?.icon(item);
    if (img == null) return SizedBox(width: size, height: size, child: Container(color: dim ? kPanelLine : kVeil));
    return Opacity(opacity: dim ? 0.5 : 1, child: SizedBox(width: size, height: size, child: RawImage(image: img, filterQuality: FilterQuality.none, fit: BoxFit.contain)));
  }
}

/// A barra da seleção com o meio em `at.dx` e o topo em `at.dy`, presa na tela com 4 dp de folga.
class _BarAt extends SingleChildLayoutDelegate {
  const _BarAt(this.at);
  final Offset at;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) => c.loosen().deflate(const EdgeInsets.all(4));

  @override
  Offset getPositionForChild(Size size, Size child) =>
      Offset((at.dx - child.width / 2).clamp(4.0, math.max(4.0, size.width - child.width - 4)), at.dy.clamp(4.0, math.max(4.0, size.height - child.height - 4)));

  @override
  bool shouldRelayout(_BarAt old) => old.at != at;
}

/// Um botão de ícone da barra da seleção (0.29.1): 44 × 44 dp de toque, o ícone de 16 px de arte a 2 dp no meio; o nome
/// aparece ao segurar. Ativo (Mover ligado), o fundo acende no sinal.
class _Tool extends StatelessWidget {
  const _Tool({required this.icon, required this.label, required this.color, required this.onTap, super.key});

  final String icon, label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        // Segurar mostra o nome, no aviso do jogo.
        child: GestureDetector(
          onLongPress: () => showGameNotice(context, label, kind: NoticeKind.info, seconds: 2),
          child: Pressable(
            onTap: onTap,
            child: Container(
              width: kToqueMinDp,
              height: kToqueMinDp,
              alignment: Alignment.center,
              color: color == kSignal ? kSignal.withValues(alpha: 0.25) : Colors.transparent,
              child: UiIcon('lot/$icon', size: 32, fallback: Container(margin: const EdgeInsets.all(8), color: color)),
            ),
          ),
        ),
      );
}
