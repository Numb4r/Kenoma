/// 0.30.2: o aviso curto do jogo em qualquer tela (a recusa de uma ação, "entrou na coleção", o que antes era a faixa
/// branca padrão do Android): a moldura `panel` do kit, texto em caixa alta, no alto da tela, por cima de tudo, alguns
/// segundos. Um aviso novo troca o anterior. Tocar fecha. 0.30.3: o aro diz o tipo ([NoticeKind]), e toda chamada o declara.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import 'colors.dart';
import 'menu/screen_frame.dart' show panelBox;

/// O tipo do aviso, pela cor do aro: [info] violeta (Ajustes, debug, o que só informa), [success] verde-azulado (deu
/// certo: "entrou na coleção", colheu, plantou) e [alert] laranja da Essência (recusa ou perigo).
enum NoticeKind {
  info(kVeil),
  success(kSignal),
  alert(kEssence);

  const NoticeKind(this.line);

  final Color line;
}

OverlayEntry? _current;

/// Mostra [text] no painel de aviso do jogo por [seconds] segundos, com o aro do [kind].
void showGameNotice(BuildContext context, String text, {required NoticeKind kind, int seconds = 3}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _current?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => _Notice(text: text, kind: kind, seconds: seconds, onDone: () {
        if (identical(_current, entry)) _current = null;
        if (entry.mounted) entry.remove();
      }));
  _current = entry;
  overlay.insert(entry);
}

class _Notice extends StatefulWidget {
  const _Notice({required this.text, required this.kind, required this.seconds, required this.onDone});

  final String text;
  final NoticeKind kind;
  final int seconds;
  final VoidCallback onDone;

  @override
  State<_Notice> createState() => _NoticeState();
}

class _NoticeState extends State<_Notice> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(Duration(seconds: widget.seconds), widget.onDone);
  }

  @override
  void dispose() {
    _timer?.cancel(); // a árvore saiu antes do tempo (testes, troca de tela): nada fica pendurado
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
        left: 12,
        right: 12,
        top: MediaQuery.paddingOf(context).top + 64,
        child: Material(
          type: MaterialType.transparency,
          child: GestureDetector(
            onTap: widget.onDone,
            child: Container(
              key: const Key('game-notice'),
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: panelBox(line: widget.kind.line),
              child: Text(widget.text.toUpperCase(), style: const TextStyle(fontSize: 8, color: kText, height: 1.6)),
            ),
          ),
        ),
      );
}
