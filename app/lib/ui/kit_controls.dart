/// Os controles do kit do lançamento (docs/art/estilo-ui.md, "Direção do lançamento"): botão, campo, volume, caixa de
/// marcar, linha de lista, teclado numérico, estados (vazio, carregando, erro, bloqueado), páginas e nós de rota. Uma tela
/// usa estes, nunca os do Material. O estado nunca é só cor: apertado afunda, desativado perde o realce, bloqueado ganha o
/// cadeado. Só desenho e toque; sem a arte, cada um cai na reserva do [UiFrame].
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show TextInputFormatter;

import 'craft/ui_art.dart';
import 'flashes.dart';
import 'kit.dart';
import 'pressable.dart';
import 'sound.dart';
import 'tema.dart';

/// O botão. [primary]: a ação que o jogador veio fazer na tela (um por tela). [tone]: a cor do rótulo quando ela diz algo
/// (perigo, sinal); no principal o rótulo é sempre o texto claro. Sem [onTap], desativado.
class KitButton extends StatefulWidget {
  const KitButton({required this.label, required this.onTap, this.primary = false, this.tone = KCores.texto, this.icon, this.expand = false, super.key});

  final String label;
  final VoidCallback? onTap;
  final bool primary, expand;
  final Color tone;

  /// O nome de um ícone do kit (`lock`, `key_ok`...) antes do rótulo.
  final String? icon;

  @override
  State<KitButton> createState() => _KitButtonState();
}

class _KitButtonState extends State<KitButton> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  void _tap() {
    playFx(Fx.toque);
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null, base = widget.primary && on ? 'button_primary' : 'button';
    final color = !on ? KCores.textoMudo : widget.primary ? KCores.texto : onButtonFace(widget.tone);
    final label = Text(widget.label.toUpperCase(), textAlign: TextAlign.center, style: KTexto.rotulo.copyWith(color: color));
    return Semantics(
      button: true,
      enabled: on,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => _set(true) : null,
        onTapUp: on ? (_) => _set(false) : null,
        onTapCancel: on ? () => _set(false) : null,
        onTap: on ? _tap : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: kToqueMinDp, minWidth: widget.expand ? double.infinity : 96),
          child: UiFrame(
            name: !on ? 'button_disabled' : _down ? '${base}_pressed' : base,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            fallbackFill: widget.primary && on ? KCores.botaoPrincipal : KCores.superficie1,
            fallbackLine: KCores.contorno,
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: widget.icon == null
                  ? label
                  : Row(mainAxisSize: MainAxisSize.min, children: [UiIcon(widget.icon!, size: 24), const SizedBox(width: 6), Flexible(child: label)]),
            ),
          ),
        ),
      ),
    );
  }
}

/// O botão miúdo de dentro de uma linha (tirar, mais, menos, qualidade), com alvo de 48 dp. [on]: afundado, a escolha de agora.
class KitSmallButton extends StatelessWidget {
  const KitSmallButton({required this.label, required this.onTap, this.tone = KCores.sinalCiano, this.on = false, this.leading, super.key});

  final String label;
  final VoidCallback? onTap;
  final Color tone;
  final bool on;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: on,
        child: Pressable(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kToqueMinDp, minWidth: kToqueMinDp),
            child: UiFrame(
              name: on ? 'button_pressed' : 'button',
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              fallbackLine: on ? KCores.veuVioleta : KCores.linha,
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 4)],
                  Flexible(child: Text(label, style: KTexto.corpoPequeno.copyWith(color: onTap == null ? KCores.textoMudo : on ? KCores.texto : onButtonFace(tone)))),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// O botão quadrado de ícone (fechar, voltar, ajuda), com alvo de 48 dp. [label] é lido pelo leitor de tela.
class KitIconButton extends StatelessWidget {
  const KitIconButton({required this.icon, required this.label, required this.onTap, super.key});

  final String icon, label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: Pressable(
          onTap: onTap,
          child: SizedBox.square(
            dimension: kToqueMinDp,
            child: UiPiece('button_icon', box: const Size.square(kToqueMinDp), overlay: (px, o) => [Positioned.fill(child: Center(child: UiIcon(icon, size: 24)))]),
          ),
        ),
      );
}

/// Uma aba ou ficha de filtro: a ligada sobe com a moldura acesa e o texto claro, nunca só a cor.
class KitTab extends StatelessWidget {
  const KitTab({required this.label, required this.on, required this.onTap, super.key});

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: on,
        child: Pressable(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kToqueMinDp, minWidth: kToqueMinDp),
            child: UiFrame(
              name: on ? 'tab_on' : 'tab_off',
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              fallbackLine: on ? KCores.sinalCiano : KCores.linha,
              child: Center(widthFactor: 1, heightFactor: 1, child: Text(label, style: KTexto.corpoPequeno.copyWith(color: on ? KCores.sinalCiano : KCores.textoMudo))),
            ),
          ),
        ),
      );
}

/// Uma linha de lista: [leading], o texto e [trailing]. Bloqueada, mostra o cadeado e o porquê em [subtitle].
class KitRow extends StatelessWidget {
  const KitRow({required this.title, this.subtitle, this.leading, this.trailing, this.onTap, this.selected = false, this.locked = false, super.key});

  final String title;
  final String? subtitle;
  final Widget? leading, trailing;
  final VoidCallback? onTap;
  final bool selected, locked;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: locked ? null : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kToqueMinDp + 8),
          child: UiFrame(
            name: locked ? 'list_row_locked' : selected ? 'list_row_selected' : 'list_row',
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            fallbackFill: selected ? KCores.superficie2 : KCores.superficie1,
            fallbackLine: selected ? KCores.veuVioleta : KCores.linha,
            child: Row(children: [
              if (leading != null) ...[leading!, const SizedBox(width: 10)],
              Expanded(
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: KTexto.corpo.copyWith(color: locked ? KCores.textoMudo : KCores.texto)),
                  if (subtitle != null) Text(subtitle!, style: KTexto.corpoPequeno),
                ]),
              ),
              if (locked) const UiIcon('lock', size: 24) else ?trailing,
            ]),
          ),
        ),
      );
}

/// Campo de texto. [error] troca o aro e escreve o motivo embaixo.
class KitField extends StatefulWidget {
  const KitField({required this.controller, this.hint, this.error, this.onChanged, this.onSubmitted, this.autofocus = false, this.maxLength, this.obscure = false, this.lines = 1, this.keyboard, this.action, this.caps = TextCapitalization.none, this.formatters, super.key});

  final TextEditingController controller;
  final String? hint, error;
  final ValueChanged<String>? onChanged, onSubmitted;
  final bool autofocus, obscure;
  final int? maxLength;
  final int lines;
  final TextInputType? keyboard;
  final TextInputAction? action;
  final TextCapitalization caps;
  final List<TextInputFormatter>? formatters;

  @override
  State<KitField> createState() => _KitFieldState();
}

class _KitFieldState extends State<KitField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        UiFrame(
          name: widget.error != null ? 'field_error' : _focus.hasFocus ? 'field_focus' : 'field',
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          fallbackFill: KCores.fundo,
          fallbackLine: widget.error != null ? KCores.brasaLaranja : _focus.hasFocus ? KCores.veuVioleta : KCores.linha,
          child: Material(
            type: MaterialType.transparency,
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              autofocus: widget.autofocus,
              obscureText: widget.obscure,
              maxLength: widget.maxLength,
              maxLines: widget.lines,
              keyboardType: widget.keyboard,
              textInputAction: widget.action,
              textCapitalization: widget.caps,
              inputFormatters: widget.formatters,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              style: KTexto.corpo,
              cursorColor: KCores.veuClaro,
              cursorWidth: 4,
              cursorRadius: Radius.zero,
              decoration: InputDecoration(border: InputBorder.none, counterText: '', hintText: widget.hint, hintStyle: KTexto.corpo.copyWith(color: KCores.textoMudo)),
            ),
          ),
        ),
        if (widget.error != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(widget.error!, style: KTexto.corpoPequeno.copyWith(color: KCores.brasaLaranja))),
      ]);
}

/// O controle de volume: o trilho do kit e o botão que corre em [steps] passos (0 a 1).
class KitSlider extends StatelessWidget {
  const KitSlider({required this.value, required this.onChanged, this.steps = 10, required this.label, super.key});

  final double value;
  final ValueChanged<double> onChanged;
  final int steps;
  final String label;

  static const double _knob = 20;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final run = c.maxWidth - _knob, v = value.clamp(0.0, 1.0);
        void at(double dx) {
          final next = (((dx - _knob / 2) / run).clamp(0.0, 1.0) * steps).round() / steps;
          if (next != value) onChanged(next);
        }

        void nudge(int d) => onChanged(((v * steps).round() + d).clamp(0, steps) / steps);
        return Semantics(
          slider: true,
          label: label,
          value: '${(v * 100).round()}%',
          increasedValue: '${(((v * steps).round() + 1).clamp(0, steps) * 100 / steps).round()}%',
          decreasedValue: '${(((v * steps).round() - 1).clamp(0, steps) * 100 / steps).round()}%',
          onIncrease: () => nudge(1),
          onDecrease: () => nudge(-1),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => at(d.localPosition.dx),
            onHorizontalDragUpdate: (d) => at(d.localPosition.dx),
            child: SizedBox(
              height: kToqueMinDp,
              child: Stack(alignment: Alignment.centerLeft, children: [
                KitBar(fraction: v, height: 16, fill: 'bar_fill_veil'),
                Positioned(
                  left: run * v,
                  child: UiPiece('slider_knob', box: const Size(_knob, 24), fallback: Container(width: _knob, height: 24, color: KCores.veuClaro)),
                ),
              ]),
            ),
          ),
        );
      });
}

/// A caixa de marcar, com o texto ao lado; a linha inteira responde ao toque.
class KitCheck extends StatelessWidget {
  const KitCheck({required this.label, required this.value, required this.onChanged, super.key});

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
        checked: value,
        child: Pressable(
          onTap: () => onChanged(!value),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kToqueMinDp),
            child: Row(children: [
              UiIcon(value ? 'check_on' : 'check_off', size: 24, fallback: Container(margin: const EdgeInsets.all(4), color: value ? KCores.veuVioleta : KCores.linha)),
              const SizedBox(width: 10),
              Expanded(child: Text(label, style: KTexto.corpo)),
            ]),
          ),
        ),
      );
}

/// O teclado numérico do jogo: 3 por 4, com apagar e confirmar.
class KitKeypad extends StatelessWidget {
  const KitKeypad({required this.onDigit, required this.onBack, required this.onOk, super.key});

  final ValueChanged<int> onDigit;
  final VoidCallback onBack, onOk;

  @override
  Widget build(BuildContext context) {
    Widget key(String label, VoidCallback onTap, {String? icon, String frame = 'key'}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Semantics(
              button: true,
              label: label,
              child: Pressable(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: UiFrame(
                    name: frame,
                    padding: const EdgeInsets.all(8),
                    child: Center(child: ExcludeSemantics(child: icon == null ? Text(label, style: KTexto.numero) : UiIcon(icon, size: 24, fallback: Text(label, style: KTexto.rotulo)))),
                  ),
                ),
              ),
            ),
          ),
        );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      for (var r = 0; r < 3; r++) Row(children: [for (var c = 1; c <= 3; c++) key('${r * 3 + c}', () => onDigit(r * 3 + c))]),
      Row(children: [key('Apagar', onBack, icon: 'key_back'), key('0', () => onDigit(0)), key('Confirmar', onOk, icon: 'key_ok', frame: 'key_wide')]),
    ]);
  }
}

/// Os estados de uma tela sem conteúdo.
enum KitStateKind { empty, loading, error, locked }

/// Vazio, carregando, erro ou bloqueado: o desenho, uma frase que diz o que fazer e, se houver, o botão.
class KitState extends StatelessWidget {
  const KitState(this.kind, {required this.text, this.action, this.onAction, super.key});

  final KitStateKind kind;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            switch (kind) {
              KitStateKind.loading => const KitLoading(),
              KitStateKind.locked => const UiIcon('lock', size: 24),
              _ => UiIcon('state_${kind.name}', size: 64),
            },
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: KTexto.corpo),
            if (action != null) ...[const SizedBox(height: 16), KitButton(label: action!, onTap: onAction, primary: true)],
          ]),
        ),
      );
}

/// O dial da marca girando (8 quadros a 8 por segundo). Com "reduzir movimento", parado no último quadro.
class KitLoading extends StatefulWidget {
  const KitLoading({super.key});

  @override
  State<KitLoading> createState() => _KitLoadingState();
}

class _KitLoadingState extends State<KitLoading> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 1));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = reduceFlashes.value || MediaQuery.disableAnimationsOf(context);
    still ? _c.stop() : _c.repeat();
    if (still) _c.value = 1;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Carregando',
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => UiPiece('state_loading', box: const Size.square(48), frames: 8, frame: (_c.value * 8).floor()),
        ),
      );
}

/// Os pontos de página do celular.
class KitPageDots extends StatelessWidget {
  const KitPageDots({required this.count, required this.index, super.key});

  final int count, index;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Página ${index + 1} de $count',
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: UiPiece(i == index ? 'page_dot_on' : 'page_dot_off',
                  box: const Size.square(12), fallback: Container(width: 12, height: 12, color: i == index ? KCores.veuVioleta : KCores.linha)),
            ),
        ]),
      );
}

/// Um nó de rota (Fenda, Incursão, expedição, linha de especialização).
enum KitNodeState { locked, open, current, done }

class KitNode extends StatelessWidget {
  const KitNode({required this.state, required this.label, this.boss = false, this.child, this.onTap, super.key});

  final KitNodeState state;
  final String label;
  final bool boss;
  final Widget? child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final name = boss ? (state == KitNodeState.done ? 'node_boss_done' : 'node_boss') : 'node_${state.name}';
    final side = boss ? 56.0 : kToqueMinDp;
    return Semantics(
      button: onTap != null,
      label: label,
      child: Pressable(
        onTap: state == KitNodeState.locked ? null : onTap,
        child: SizedBox.square(
          dimension: side,
          child: UiPiece(
            name,
            box: Size.square(side),
            fallback: Container(color: state == KitNodeState.current ? KCores.veuVioleta : KCores.superficie2, child: child),
            overlay: (_, _) => [if (child != null) Positioned.fill(child: Center(child: child))],
          ),
        ),
      ),
    );
  }
}
