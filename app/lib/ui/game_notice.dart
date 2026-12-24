/// 0.30.2: o aviso curto do jogo em qualquer tela (a recusa de uma ação, "entrou na coleção", o que antes era a faixa
/// branca padrão do Android): a moldura `panel` do kit, texto em caixa alta, no alto da tela, por cima de tudo, alguns
/// segundos. Um aviso novo troca o anterior. Tocar fecha. 0.30.3: o aro diz o tipo ([NoticeKind]), e toda chamada o declara.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../core/notice_kind.dart';
import 'colors.dart';
import 'menu/screen_frame.dart' show panelBox;
import 'sound.dart';
import 'tema.dart';

export '../core/notice_kind.dart';

/// A cor do aro de cada tipo: [NoticeKind.info] violeta, [NoticeKind.success] verde-azulado, [NoticeKind.alert] e
/// [NoticeKind.collect] o laranja da Essência.
extension NoticeLine on NoticeKind {
  Color get line => switch (this) { NoticeKind.info => kVeil, NoticeKind.success => kSignal, NoticeKind.alert || NoticeKind.collect => kEssence };
}

OverlayEntry? _current;

/// Mostra [text] no painel de aviso do jogo por [seconds] segundos, com o aro do [kind].
void showGameNotice(BuildContext context, String text, {required NoticeKind kind, int seconds = 3}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  playNotice(kind);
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

  /// 0.30.4: o aviso flutua por cima do cabeçalho da tela (a barra de status e a linha do título), sem empurrar nem cobrir
  /// o conteúdo: a borda de baixo fica em [kNoticeBottom], onde o cabeçalho acaba, e ele cresce para cima. Uma folga de
  /// [kNoticeGap] no tom do contorno em volta do painel, que fica com o recuo das telas (16 dp dos lados, o do `ScreenFrame`).
  @override
  Widget build(BuildContext context) => Positioned(
        left: 16 - kNoticeGap,
        right: 16 - kNoticeGap,
        top: MediaQuery.paddingOf(context).top + kNoticeBottom,
        child: FractionalTranslation(
          translation: const Offset(0, -1),
          child: Material(
            type: MaterialType.transparency,
            child: GestureDetector(
              onTap: widget.onDone,
              child: Container(
                key: const Key('game-notice-gap'),
                color: kOutline,
                padding: const EdgeInsets.all(kNoticeGap),
                child: Container(
                  key: const Key('game-notice'),
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: panelBox(line: widget.kind.line),
                  child: Text(widget.text, style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)),
                ),
              ),
            ),
          ),
        ),
      );
}

/// A folga em volta do aviso, em dp.
const double kNoticeGap = 8;

/// Onde o cabeçalho das telas do celular acaba, abaixo do recorte de cima (dp): a borda de baixo do aviso. O conteúdo
/// começa 8 dp depois (o recuo do `ScreenFrame`).
const double kNoticeBottom = 56;
