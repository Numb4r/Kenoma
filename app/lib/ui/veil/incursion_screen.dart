/// 1.0 (M6): a Incursão em curso (GDD, "Incursões"): a rota ramificada, a sala de agora e o que fazer nela. Começa no lugar e
/// continua de qualquer um: fechar a tela guarda tudo. As regras estão em `veil/rift_actions.dart`.
library;

import 'package:flutter/material.dart';

import '../../data/tuning_data.dart';
import '../../player/game_state.dart';
import '../../veil/incursion.dart';
import '../../veil/rift_actions.dart';
import '../../veil/veil_data.dart';
import '../../veil/veil_driver.dart';
import '../../world/field_driver.dart' show spanText;
import '../field/dig_screen.dart' show itemList;
import '../kit.dart';
import '../kit_controls.dart';
import '../menu/screen_frame.dart';
import '../sound.dart';
import '../tema.dart';
import '../tuning/vibration_driver.dart';
import 'phases.dart';
import 'sovereign_portrait.dart';
import 'veil_kit.dart';

const roomNames = {
  RoomKind.tuning: 'Sintonia',
  RoomKind.sigils: 'Ritual',
  RoomKind.choice: 'Escolha',
  RoomKind.rest: 'Descanso',
  RoomKind.treasure: 'Tesouro',
  RoomKind.guardian: 'Guardião',
};

class IncursionScreen extends StatefulWidget {
  const IncursionScreen({required this.driver, this.vibration, super.key});

  final VeilDriver driver;
  final VibrationPlayer? vibration;

  @override
  State<IncursionScreen> createState() => _IncursionScreenState();
}

class _IncursionScreenState extends State<IncursionScreen> {
  VeilDriver get _v => widget.driver;
  GameState get _s => _v.state;
  VeilData get _d => _v.d;

  bool _busy = false;
  String? _said;

  /// O que saiu, depois de fechar a Incursão.
  RunEnd? _end;
  late final String _name = _s.veil.run == null ? '' : runName(_s.veil.run!, _d);

  @override
  void initState() {
    super.initState();
    final r = _s.veil.run;
    if (r != null && r.expired(_v.nowUtc())) {
      WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _finish('A Fenda colapsou e a rota se fechou. O que você já tinha ficou.') : null);
    }
  }

  void _finish(String said) => setState(() {
        _said = said;
        _end = endIncursion(_s, _v.data, _v.nowUtc());
      });

  /// Joga a sala: as fases dela, uma atrás da outra.
  Future<void> _play() async {
    final r = _s.veil.run!;
    if (_busy) return;
    _busy = true;
    final now = _v.nowUtc(), phases = roomPhases(_s, r, _d, now), sv = r.room.kind == RoomKind.guardian ? runSovereign(_s, r, _d, now) : null;
    final EcoSpecies target = _v.data.species('${runFamily(r, _v.data)}.eco')!;
    var won = true;
    await withMusic(sv == null ? Music.fenda : Music.soberano, () async {
      for (final (i, p) in phases.indexed) {
        if (!won || !mounted) break;
        won = await runPhase(context, _v, p, target: target, level: r.level, uid: r.hash + r.room.column * 100 + r.room.row * 10 + i + r.fails, title: sv?.name ?? _name, vibration: widget.vibration);
      }
    });
    _busy = false;
    if (!mounted) return;
    final loot = resolveRoom(_s, _v.data, _v.nowUtc(), won: won, fx: _v.fx());
    if (!won && runLost(_s, _d)) return _finish('${sv?.failed ?? 'O lugar expulsou você.'} Você saiu com o que já tinha.');
    if (r.finished) return _finish(sv?.contained ?? 'O guardião cedeu e a saída se abriu.');
    setState(() => _said = won ? 'Vencida. ${loot.isEmpty ? '' : itemListOf(loot)}' : sv?.failed ?? 'Não deu. A Exposição subiu, e a sala continua aí.');
  }

  String itemListOf(Map<String, int> loot) {
    final n = loot['page:any'] ?? 0;
    return [if (loot.length > (n > 0 ? 1 : 0)) itemList(_v.data, {...loot}..remove('page:any')), if (n > 0) countText2(n)].join(', ');
  }

  void _take() {
    final kind = _s.veil.run!.room.kind;
    final loot = resolveRoom(_s, _v.data, _v.nowUtc(), won: true);
    setState(() => _said = kind == RoomKind.rest ? 'Você descansou. A Exposição baixou.' : 'Você levou: ${itemListOf(loot)}.');
  }

  void _choose(int i) {
    final out = chooseOption(_s, _v.data, _v.nowUtc(), i, fx: _v.fx());
    setState(() => _said = '${out.text}${out.loot.isEmpty ? '' : ' ${itemListOf(out.loot)}.'}');
  }

  void _go(int row) => setState(() {
        if (_s.veil.run!.go(row)) _said = null;
        _s.changed();
      });

  Future<void> _leave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => KitAlertDialog(
        title: const Text('Sair da incursão'),
        content: const Text('Você leva o que já ganhou e a rota se fecha. Para só parar um pouco, volte ao mapa: ela espera.'),
        actions: [
          KitButton(label: 'Ficar', onTap: () => Navigator.of(context).pop(false)),
          KitButton(key: const Key('incursion-leave-yes'), label: 'Sair', tone: KCores.falha, onTap: () => Navigator.of(context).pop(true)),
        ],
      ),
    );
    if (ok == true && mounted) _finish('Você saiu pelo caminho mais curto.');
  }

  @override
  Widget build(BuildContext context) {
    final r = _s.veil.run;
    if (_end != null || r == null) return _summary();
    final now = _v.nowUtc(), room = r.room, model = _d.room(room.kind.name, room.model);
    final sv = room.kind == RoomKind.guardian ? runSovereign(_s, r, _d, now) : null;
    final pact = sv == null || r.cleared ? null : pactBlocker(_s, _v.data, sv);
    return ScreenFrame(title: _name, children: [
      Text('Nível ${r.level} · falhas ${r.fails} de ${_d.integer('incursion', 'fails_max', 3)}${r.endUtc == null ? '' : ' · fecha em ${spanText(r.endUtc! - now)}'}', key: const Key('incursion-status'), style: KTexto.corpoPequeno),
      const SizedBox(height: 10),
      IncursionMapView(run: r, onGo: r.cleared ? _go : null),
      const SizedBox(height: 14),
      if (sv != null) ...[
        Center(child: SovereignPortrait(id: sv.id, contained: r.cleared)),
        const SizedBox(height: 8),
        Text(sv.name, key: const Key('sovereign-name'), textAlign: TextAlign.center, style: KTexto.titulo),
        Text(sv.epithet, textAlign: TextAlign.center, style: KTexto.corpoPequeno),
        LoreText(sv.intro),
        for (final (i, p) in sv.phases.indexed) Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text('${i + 1}. ${_phaseNames[p.kind]}', style: KTexto.corpo.copyWith(color: KCores.veuClaro))),
      ] else ...[
        Row(children: [
          UiIcon('icons/room_${room.kind.name}'),
          const SizedBox(width: 10),
          Expanded(child: Text(model.title, key: const Key('room-title'), style: KTexto.titulo)),
        ]),
        LoreText(model.text),
      ],
      if (_said != null) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(_said!, key: const Key('room-said'), style: KTexto.corpo.copyWith(color: KCores.sinalCiano))),
      const SizedBox(height: 8),
      if (r.cleared) ...[
        Text('Para onde?', style: KTexto.corpo),
        const SizedBox(height: 6),
        for (final row in room.next)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: KitRow(
              key: Key('go-$row'),
              leading: UiIcon('icons/room_${r.map.room(room.column + 1, row).kind.name}'),
              title: roomNames[r.map.room(room.column + 1, row).kind]!,
              onTap: () => _go(row),
            ),
          ),
      ] else ...[
        if (room.kind == RoomKind.choice)
          for (final (i, o) in model.options.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: KitRow(key: Key('option-$i'), title: o.label, subtitle: const ['Risco baixo', 'Risco médio', 'Risco alto'][o.risk], onTap: () => _choose(i)),
            )
        else if (room.kind == RoomKind.rest || room.kind == RoomKind.treasure)
          KitButton(key: const Key('room-take'), label: room.kind == RoomKind.rest ? 'Descansar' : 'Abrir', primary: true, expand: true, onTap: _take)
        else
          KitButton(key: const Key('room-play'), label: pact == null ? (sv == null ? 'Enfrentar' : 'Conter ${sv.name}') : 'O Círculo não serve', primary: true, expand: true, onTap: pact == null ? _play : null),
        if (pact != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('$pact.', key: const Key('pact-blocker'), style: KTexto.corpo.copyWith(color: KCores.falha))),
      ],
      if (r.loot.isNotEmpty) ...[
        const SectionTitle('Já é seu'),
        Text('${itemListOf(r.loot)}.', key: const Key('run-loot'), style: KTexto.corpo),
      ],
      const SizedBox(height: 16),
      KitButton(key: const Key('incursion-leave'), label: 'Sair da Incursão', expand: true, tone: KCores.textoMudo, onTap: _leave),
    ]);
  }

  static const _phaseNames = {PhaseKind.tuning: 'Sintonia', PhaseKind.sigils: 'Sigilos', PhaseKind.circle: 'Pacto com o Círculo'};

  Widget _summary() {
    final e = _end;
    return ScreenFrame(title: _name.isEmpty ? 'Incursão' : _name, children: [
      if (e == null)
        const KitState(KitStateKind.empty, text: 'Nenhuma Incursão em curso. As entradas aparecem no mapa a partir do nível 20.')
      else ...[
        Text(e.finished ? 'Incursão vencida' : 'Incursão encerrada', key: const Key('run-end'), style: KTexto.titulo),
        if (_said != null) LoreText(_said!),
        if (e.loot.isNotEmpty) ...[const SectionTitle('Na Bolsa'), Text('${itemList(_v.data, e.loot)}.', style: KTexto.corpo)],
        for (final p in e.pages) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Página achada: ${p.hand}.', style: KTexto.corpo.copyWith(color: KCores.veuClaro))),
        if (e.tie case final f?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Um laço com ${_v.data.species('$f.archetype')?.name ?? 'quem mora aqui'}: ${_s.veil.ties[f]} de ${_d.integer('incursion', 'ties', 5)}.', key: const Key('run-tie'), style: KTexto.corpo.copyWith(color: KCores.sinalCiano)),
          ),
        const SizedBox(height: 16),
        KitButton(key: const Key('run-close'), label: 'Voltar', primary: true, expand: true, onTap: () => Navigator.of(context).pop()),
      ],
    ]);
  }
}

String countText2(int n) => n == 1 ? '1 página de grimório' : '$n páginas de grimório';

/// A rota: uma coluna por passo, as salas como nós e as ligações entre elas. O que já ficou para trás apaga.
class IncursionMapView extends StatelessWidget {
  const IncursionMapView({required this.run, this.onGo, super.key});

  final IncursionRun run;
  final ValueChanged<int>? onGo;

  static const double _colW = 64, _rowH = 58;

  Offset _center(int c, int r) {
    final n = run.map.rooms[c].length;
    return Offset(c * _colW + _colW / 2, (3 - n) * _rowH / 2 + r * _rowH + _rowH / 2);
  }

  KitNodeState _stateOf(Room x) {
    final at = run.path.length - 1;
    if (x.column < at) return run.path[x.column] == x.row ? KitNodeState.done : KitNodeState.locked;
    if (x.column == at) return x.row == run.path.last ? (run.cleared ? KitNodeState.done : KitNodeState.current) : KitNodeState.locked;
    return x.column == at + 1 && run.cleared && run.room.next.contains(x.row) ? KitNodeState.open : KitNodeState.locked;
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 3 * _rowH,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: run.columns * _colW,
            child: CustomPaint(
              painter: _LinksPainter(this),
              child: Stack(children: [
                for (final col in run.map.rooms)
                  for (final x in col)
                    Positioned(
                      left: _center(x.column, x.row).dx - 28,
                      top: _center(x.column, x.row).dy - 28,
                      width: 56,
                      height: 56,
                      child: Center(
                        child: () {
                          final st = _stateOf(x);
                          return KitNode(
                            key: Key('node-${x.column}-${x.row}'),
                            state: st,
                            boss: x.kind == RoomKind.guardian,
                            label: '${roomNames[x.kind]}, ${const {KitNodeState.done: 'vencida', KitNodeState.current: 'aqui', KitNodeState.open: 'aberta', KitNodeState.locked: 'fechada'}[st]}',
                            onTap: st == KitNodeState.open ? () => onGo?.call(x.row) : null,
                            child: UiIcon('icons/room_${x.kind.name}', size: 24, opacity: st == KitNodeState.locked ? 0.45 : 1),
                          );
                        }(),
                      ),
                    ),
              ]),
            ),
          ),
        ),
      );
}

class _LinksPainter extends CustomPainter {
  _LinksPainter(this.view) : _path = [...view.run.path], _cleared = view.run.cleared;

  final IncursionMapView view;
  final List<int> _path;
  final bool _cleared;

  @override
  void paint(Canvas canvas, Size size) {
    final r = view.run;
    for (final col in r.map.rooms) {
      for (final x in col) {
        for (final n in x.next) {
          final walked = x.column + 1 < _path.length && _path[x.column] == x.row && _path[x.column + 1] == n;
          final open = _cleared && x.column == _path.length - 1 && x.row == _path.last;
          final p = Paint()..color = walked ? KCores.sinalCiano : open ? KCores.veuClaro : KCores.textoMudo.withValues(alpha: 0.6);
          final a = view._center(x.column, x.row), b = view._center(x.column + 1, n), steps = ((b - a).distance / 4).ceil();
          for (var i = 0; i <= steps; i++) {
            if (!walked && i.isOdd) continue; // o caminho por fazer é tracejado
            final o = Offset.lerp(a, b, i / steps)!;
            canvas.drawRect(Rect.fromLTWH((o.dx / 2).floorToDouble() * 2, (o.dy / 2).floorToDouble() * 2, 4, 4), p);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_LinksPainter old) => old._path.length != _path.length || old._cleared != _cleared || old.view.run != view.run;
}
