/// 1.0 (M6): a fase de pressão (GDD, "Ritual"): os sigilos surgem um a um e se desenham com o dedo antes do tempo acabar. O
/// falso tem a costura trocada, com o traço partido e os pontos de um lado só, e se deixa passar. As regras estão em
/// `veil/sigils.dart`.
library;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../veil/build.dart';
import '../../veil/pressure.dart';
import '../../veil/sigils.dart';
import '../../veil/veil_data.dart';
import '../../veil/veil_driver.dart';
import '../craft/ui_art.dart' show UiFrame;
import '../kit.dart';
import '../kit_controls.dart';
import '../menu/phone_shell.dart';
import '../tema.dart';
import 'spell_bar.dart';

/// Abre a rodada contra uma força de nível [level]. `true`: selou. Sair no meio perde.
Future<bool> runSigils(BuildContext context, VeilDriver driver, {required int level, required int uid, String rule = 'plain', String title = 'Sigilos', String? hint}) async {
  final now = driver.nowUtc();
  final s = veilSigils(driver, level: level, uid: uid, now: now, rule: rule);
  return await Navigator.of(context).push<bool>(phoneRoute(SigilScreen(driver: driver, session: s, title: title, hint: hint))) ?? false;
}

class SigilScreen extends StatefulWidget {
  const SigilScreen({required this.driver, required this.session, this.title = 'Sigilos', this.hint, super.key});

  final VeilDriver driver;
  final SigilSession session;
  final String title;
  final String? hint;

  @override
  State<SigilScreen> createState() => _SigilScreenState();
}

class _SigilScreenState extends State<SigilScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  final List<Offset> _stroke = [];
  final _cast = <String>{};
  late String _said = widget.hint ?? 'Risque o sigilo no espaço de baixo.';
  Color _tone = KCores.textoMudo;
  bool _started = false, _allMarked = false;

  SigilSession get _s => widget.session;
  VeilDriver get _v => widget.driver;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration at) {
    final dt = (at - _last).inMicroseconds / 1e6;
    _last = at;
    if (!_started || _s.over) return;
    setState(() => _note(_s.tick(dt.clamp(0, 0.1))));
    if (_s.over) _ticker.stop();
  }

  void _tell(String text, Color tone) {
    _said = text;
    _tone = tone;
  }

  void _note(SigilEvent e) {
    switch (e) {
      case SigilEvent.none:
        return;
      case SigilEvent.hit:
        _tell('Selado.', KCores.sinalCiano);
      case SigilEvent.passed:
        _tell('O falso passou.', KCores.sinalCiano);
      case SigilEvent.miss:
        _v.expose(_v.d.exposure.sigilGain, _v.nowUtc());
        _tell('Errado. A Exposição sobe.', KCores.falha);
    }
    _stroke.clear();
  }

  void _lift() {
    if (_s.over) return;
    final before = _s.index;
    final e = _s.draw([for (final p in _stroke) (p.dx, p.dy)]);
    setState(() {
      _note(e);
      if (e == SigilEvent.none && before == _s.index && _stroke.length > 1) _tell('Não pegou. Risque de novo.', KCores.brasaLaranja);
      _stroke.clear();
    });
    if (_s.over) _ticker.stop();
  }

  void _use(Spell sp) {
    final fx = _v.fx();
    if (_cast.contains(sp.id) || _s.over || !castSpell(_v.state, _v.d, sp, fx, _v.nowUtc())) return;
    setState(() {
      _cast.add(sp.id);
      if (sp.effect == 'slow_sigils') _s.slow(1 + sp.value);
      if (sp.effect == 'chorus') _allMarked = true;
      _tell(sp.name, KCores.veuClaro);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = _s.cue, spells = [for (final sp in readySpells(_v.state, _v.d, 'ritual')) if (sp.effect != 'reveal_slot') sp];
    return PhoneScreen(
      title: widget.title,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text('Sigilo ${(_s.index + 1).clamp(1, _s.cues.length)} de ${_s.cues.length}', key: const Key('sigil-count'), style: KTexto.corpo)),
            Text('Erros ${_s.errors} de ${_s.errorsMax + 1}', key: const Key('sigil-errors'), style: KTexto.corpo.copyWith(color: _s.errors == 0 ? KCores.textoMudo : KCores.falha)),
          ]),
          const SizedBox(height: 6),
          KitBar(fraction: c == null ? 0 : (_s.left / c.seconds).clamp(0, 1).toDouble()),
          const SizedBox(height: 8),
          Expanded(
            flex: 4,
            child: c == null
                ? Center(child: Text(_s.won ? 'O círculo fechou.' : 'O círculo se rompeu.', key: Key(_s.won ? 'sigil-won' : 'sigil-lost'), style: KTexto.titulo))
                : Semantics(
                    label: c.sigil.name,
                    child: CustomPaint(
                      painter: SigilPainter(c.sigil, fake: c.fake),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Text(c.fake && (c.marked || _allMarked) ? '${c.sigil.name} · falso' : c.sigil.name,
                            key: const Key('sigil-name'), style: KTexto.rotulo.copyWith(color: c.fake && (c.marked || _allMarked) ? KCores.falha : KCores.veuClaro)),
                      ),
                    ),
                  ),
          ),
          SizedBox(height: 44, child: Center(child: Text(_said, textAlign: TextAlign.center, maxLines: 2, style: KTexto.corpoPequeno.copyWith(color: _tone)))),
          Expanded(
            flex: 6,
            child: _s.over
                ? Center(child: KitButton(key: const Key('sigil-close'), label: 'Continuar', primary: true, onTap: () => Navigator.of(context).pop(_s.won)))
                : !_started
                    ? Center(child: KitButton(key: const Key('sigil-start'), label: 'Começar', primary: true, onTap: () => setState(() => _started = true)))
                    : GestureDetector(
                        key: const Key('sigil-field'),
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (e) => setState(() => _stroke
                          ..clear()
                          ..add(e.localPosition)),
                        onPanUpdate: (e) => setState(() => _stroke.add(e.localPosition)),
                        onPanEnd: (_) => _lift(),
                        child: UiFrame(name: 'panel_inset', child: CustomPaint(painter: _StrokePainter([..._stroke]), child: const SizedBox.expand())),
                      ),
          ),
          if (spells.isNotEmpty) ...[
            const SizedBox(height: 8),
            SpellBar(spells: spells, used: _cast, missing: (sp) => !sp.elite ? 0 : (eliteNeeds(sp, _v.fx()) - _v.state.veil.eliteCharge).clamp(0, 99), onTap: _use),
          ],
        ]),
      ),
    );
  }
}

const double _px = 3;

void _pixels(Canvas canvas, Paint p, Offset a, Offset b, {int gap = 0, double w = _px}) {
  final n = ((b - a).distance / _px).ceil().clamp(1, 600);
  for (var i = 0; i <= n; i++) {
    if (gap > 0 && (i ~/ gap).isOdd) continue;
    final o = Offset.lerp(a, b, i / n)!;
    canvas.drawRect(Rect.fromLTWH((o.dx / _px).floorToDouble() * _px, (o.dy / _px).floorToDouble() * _px, w, w), p);
  }
}

/// O sigilo em pixel: o traço, a costura por cima (dos dois lados no certo; de um lado só e com o traço partido no falso) e
/// a ponta por onde se pode começar.
class SigilPainter extends CustomPainter {
  const SigilPainter(this.sigil, {this.fake = false});

  final Sigil sigil;
  final bool fake;

  @override
  void paint(Canvas canvas, Size size) {
    final side = (size.shortestSide - 48).clamp(40.0, 260.0), at = Offset((size.width - side) / 2, (size.height - side) / 2 + 12);
    Offset o(Pt p) => at + Offset(p.$1 * side, p.$2 * side);
    final line = Paint()..color = KCores.veuVioleta, stitch = Paint()..color = KCores.veuClaro;
    for (var i = 1; i < sigil.points.length; i++) {
      final a = o(sigil.points[i - 1]), b = o(sigil.points[i]), len = (b - a).distance;
      if (len < 1) continue;
      _pixels(canvas, line, a, b, gap: fake ? 4 : 0, w: _px * 2);
      final dir = (b - a) / len, side1 = Offset(-dir.dy, dir.dx);
      for (var k = 12.0; k < len - 6; k += 18) {
        final m = a + dir * k;
        _pixels(canvas, stitch, m - (fake ? Offset.zero : side1 * 7), m + side1 * (fake ? 12 : 7));
      }
    }
    final start = o(sigil.points.first);
    canvas.drawRect(Rect.fromCenter(center: start, width: 12, height: 12), Paint()..color = KCores.contorno);
    canvas.drawRect(Rect.fromCenter(center: start, width: 6, height: 6), Paint()..color = KCores.texto);
  }

  @override
  bool shouldRepaint(SigilPainter old) => old.sigil != sigil || old.fake != fake;
}

class _StrokePainter extends CustomPainter {
  const _StrokePainter(this.points);

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = KCores.texto;
    for (var i = 1; i < points.length; i++) {
      _pixels(canvas, p, points[i - 1], points[i], w: _px * 2);
    }
  }

  @override
  bool shouldRepaint(_StrokePainter old) => true;
}
