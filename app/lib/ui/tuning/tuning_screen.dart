import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../capture/eco_type.dart';
import '../../capture/tuning_balance.dart';
import '../../capture/tuning_setup.dart';
import '../../data/session_log_store.dart';
import '../../data/tuning_data.dart';
import '../../veil/veil_data.dart' show Spell;
import '../colors.dart';
import '../sound.dart';
import '../tema.dart';
import '../veil/spell_bar.dart';
import '../type_label.dart';
import '../kit_controls.dart';
import 'run_logger.dart';
import 'tuning_game.dart';
import 'tuning_layout.dart';
import 'vibration_driver.dart';

/// Sintonia de um Eco: a tela do jogo com o resultado por cima. Cada sintonia terminada grava
/// uma linha no registro.
///
/// Com [hidden], [pool] tem uma espécie de cada tipo e o tipo é sorteado a cada sintonia.
class TuningScreen extends StatefulWidget {
  const TuningScreen({
    required this.pool,
    required this.buildSetup,
    required this.balance,
    required this.balanceVersion,
    required this.appBuild,
    this.store,
    this.encounter = false,
    this.resultNote,
    this.hidden = false,
    this.showTarget = false,
    this.vibration,
    this.spells = const [],
    this.onCast,
    this.spellMissing,
    this.sabotageNote,
    this.retroNote,
    this.hint,
    this.capture = true,
    super.key,
  });

  /// 1.0: as magias da build que se usam aqui, quem as gasta (`false`: a elite não está carregada) e o que dizer quando uma
  /// Corrompida puxa o dial. [hint]: a regra do encontro, escrita no alto.
  final List<Spell> spells;
  final bool Function(Spell spell)? onCast;
  final int Function(Spell spell)? spellMissing;
  final String Function()? sabotageNote;

  /// 1.0: o que a tela diz quando o dial engasga ao contrário.
  final String? retroNote;
  final String? hint;

  /// `false`: uma sala ou um Soberano. Nada se prende: o resultado não fala de selo, Ectoplasma nem fuga.
  final bool capture;

  final List<EcoSpecies> pool;
  final TuningSetup Function(EcoSpecies species) buildSetup;
  final TuningBalance balance;
  final String balanceVersion;

  /// `versionName+versionCode` do app, gravado em cada linha do registro.
  final String appBuild;
  /// Onde gravar as sessões. `null` num encontro do jogo: o registro é só das sintonias de teste.
  final SessionLogStore? store;

  /// Encontro do mapa: o resultado devolve a [TuningRun] a quem abriu a tela, sem "Repetir". Quem
  /// decide tentar de novo é o mapa, com outro selo.
  final bool encounter;

  /// Linha extra no resultado (o que o encontro rendeu).
  final String Function(TuningRun run)? resultNote;
  final bool hidden;
  final bool showTarget;

  /// Quem vibra. Por padrão, o motor do aparelho.
  final VibrationPlayer? vibration;

  @override
  State<TuningScreen> createState() => _TuningScreenState();
}

class _TuningScreenState extends State<TuningScreen> {
  late final VibrationPlayer _vibration = widget.vibration ?? DeviceVibration();
  late final TuningGame _game;
  RunLogger? _logger;
  TuningRun? _run;

  /// Palpite da sintonia em andamento, no modo oculto.
  EcoType? _guess;

  @override
  void initState() {
    super.initState();
    final store = widget.store;
    if (store != null) {
      _logger = RunLogger(
        store: store,
        balance: widget.balance,
        balanceVersion: widget.balanceVersion,
        appBuild: widget.appBuild,
        hidden: widget.hidden,
      );
    }
    _game = TuningGame(
      pool: widget.pool,
      buildSetup: widget.buildSetup,
      balance: widget.balance,
      vibration: _vibration,
      hidden: widget.hidden,
      showTarget: widget.showTarget,
      onFinished: _finished,
    )..onSabotage = () {
        if (mounted && widget.sabotageNote != null) setState(() => _said = widget.sabotageNote!());
      }
      ..onRetro = () {
        if (mounted && widget.retroNote != null) setState(() => _said = widget.retroNote);
      };
  }

  /// O que a tela diz agora, e as magias já usadas nesta sintonia.
  late String? _said = widget.hint;
  final _cast = <String>{};

  void _use(Spell sp) {
    if (_run != null || _cast.contains(sp.id) || !(widget.onCast?.call(sp) ?? false)) return;
    final s = _game.session;
    switch (sp.effect) {
      case 'hold':
        s.still(sp.seconds);
      case 'freeze':
        s.freeze(sp.seconds);
      case 'rewind':
        s.rewind(sp.value);
      case 'veilbreak':
        s.pierce(sp.value);
      case 'stillness':
        s.still(s.timeLimitS);
    }
    setState(() {
      _cast.add(sp.id);
      _said = sp.name;
    });
  }

  void _finished(TuningRun run) {
    setState(() => _run = run);
    playFx(run.outcome.success ? Fx.captura : Fx.falha);
    _logger?.finished(run);
  }

  void _giveGuess(EcoType type) {
    _logger?.guessed(type);
    setState(() => _guess = type);
    _game.begin();
  }

  void _again() {
    setState(() {
      _run = null;
      _guess = null;
    });
    _game.restart();
  }

  @override
  void dispose() {
    _vibration.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final run = _run;
    return Scaffold(
      backgroundColor: kOutline,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand, // sem isso, no modo oculto a pilha encolhe até o filho vazio e o jogo não aparece
          children: [
            // As magias ficam embaixo do dial, nunca em cima: o jogo se arruma no que sobra.
            Positioned.fill(bottom: widget.spells.isEmpty ? 0 : SpellBar.heightDp, child: GameWidget(game: _game)),
            if (widget.hidden)
              ValueListenableBuilder<bool>(
                valueListenable: _game.awaitingGuess,
                builder: (context, waiting, _) =>
                    waiting ? HiddenPrepare(onFeelAgain: _game.feelAgain, onGuess: _giveGuess) : const SizedBox.shrink(),
              ),
            Positioned(
              left: 0,
              top: 0,
              width: TuningLayout.hudLeft,
              height: TuningLayout.hudLeft,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(),
                child: const Center(child: Text('<', style: TextStyle(fontSize: 24, color: kText))),
              ),
            ),
            if (_said != null && run == null)
              Positioned(
                left: 16,
                right: 16,
                top: TuningLayout.hudLeft + 12,
                child: IgnorePointer(child: Text(_said!, key: const Key('tuning-said'), textAlign: TextAlign.center, style: KTexto.corpoPequeno.copyWith(color: KCores.texto))),
              ),
            if (widget.spells.isNotEmpty && run == null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SpellBar(spells: widget.spells, used: _cast, missing: widget.spellMissing ?? (_) => 0, onTap: _use),
              ),
            if (run != null)
              TuningResultPanel(
                run: run,
                guess: widget.hidden ? _guess : null,
                onAgain: widget.encounter ? null : _again,
                onMenu: () => Navigator.of(context).pop(widget.encounter ? run : null),
                menuLabel: widget.encounter ? 'Continuar' : 'Menu',
                note: widget.resultNote?.call(run),
                capture: widget.capture,
              ),
          ],
        ),
      ),
    );
  }
}

/// Resultado por cima da tela. No modo oculto revela o tipo e pergunta se o jogador acertou.
class TuningResultPanel extends StatelessWidget {
  const TuningResultPanel({
    required this.run,
    required this.onAgain,
    required this.onMenu,
    this.menuLabel = 'Menu',
    this.note,
    this.guess,
    this.capture = true,
    super.key,
  });

  final TuningRun run;
  final bool capture;

  /// Palpite do jogador no modo de tipo oculto. `null` fora desse modo.
  final EcoType? guess;
  /// `null` esconde o botão Repetir.
  final VoidCallback? onAgain;
  final VoidCallback onMenu;
  final String menuLabel;

  /// Linha extra abaixo do resultado.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final o = run.outcome;
    final color = o.success ? kSignal : kEssence;
    const line = TextStyle(fontSize: 16, color: kText);
    return Center(
      child: Container(
        width: 300,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: kPanel, border: Border.all(color: color, width: 3)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(!o.success ? 'SINAL PERDIDO' : capture ? 'SELADO!' : 'EM SINTONIA', style: TextStyle(fontSize: 24, color: color)),
            const SizedBox(height: 16),
            Text('${o.durationS.toStringAsFixed(1)}s', style: line),
            const SizedBox(height: 8),
            if (!capture)
              const SizedBox.shrink()
            else if (o.success)
              Text('+${o.ectoplasm} Ectoplasma', style: line)
            else
              Text(o.fled ? 'A criatura fugiu' : 'Ela ainda está aqui', style: line),
            if (note != null) ...[
              const SizedBox(height: 8),
              Text(note!, style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kSignal), textAlign: TextAlign.center),
            ],
            if (guess != null) ...[
              const SizedBox(height: 16),
              Text('Era ${typeLabel(run.setup.type)}', style: const TextStyle(fontSize: 24, color: kVeil)),
              const SizedBox(height: 4),
              Text(run.species.name, style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
              const SizedBox(height: 12),
              Text(
                guess == run.setup.type ? 'Você acertou' : 'Você disse ${typeLabel(guess!)}',
                style: TextStyle(fontSize: 16, color: guess == run.setup.type ? kSignal : kEssence),
              ),
            ],
            const SizedBox(height: 20),
            if (onAgain != null) ...[
              PixelButton(label: 'Repetir', color: color, onTap: onAgain!),
              const SizedBox(height: 12),
            ],
            PixelButton(label: menuLabel, color: onAgain == null ? color : kDim, onTap: onMenu),
          ],
        ),
      ),
    );
  }
}

/// Tela escura do modo de tipo oculto, antes de a sintonia começar: só a vibração e o palpite.
/// Nada aqui depende do tipo sorteado.
class HiddenPrepare extends StatelessWidget {
  const HiddenPrepare({required this.onFeelAgain, required this.onGuess, super.key});

  final VoidCallback onFeelAgain;
  final ValueChanged<EcoType> onGuess;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: kOutline,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Sinta o sinal', style: TextStyle(fontSize: 24, color: kVeil)),
              const SizedBox(height: 12),
              const Text('Qual é o tipo?', style: TextStyle(fontSize: 16, color: kDim)),
              const SizedBox(height: 32),
              PixelButton(label: 'Sentir de novo', color: kDim, onTap: onFeelAgain),
              const SizedBox(height: 40),
              for (final type in EcoType.mvp) ...[
                SizedBox(width: double.infinity, child: PixelButton(label: typeLabel(type), onTap: () => onGuess(type))),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Botão retangular no estilo da interface.
class PixelButton extends StatelessWidget {
  const PixelButton({required this.label, required this.onTap, this.color = kVeil, super.key});

  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => KitButton(label: label, onTap: onTap, tone: color);
}
