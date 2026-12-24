/// O esqueleto comum das telas do celular: fundo, barra de status fina, cabeçalho com o botão de voltar de 48 dp e o
/// título, e a transição de página (desliza da direita em 200 ms). Telas novas usam [PhoneScreen]; as antigas passam
/// por `ScreenFrame`, que já usa esta.
library;

import 'package:flutter/material.dart';

import '../system_bars.dart';
import '../tema.dart';
import 'phone_status.dart';

const Duration phonePageDuration = Duration(milliseconds: 200);

/// A troca de página do jogo inteiro (o tema do app usa esta também): desliza da direita; com "Reduzir movimento", troca seca.
class PhoneTransitions extends PageTransitionsBuilder {
  const PhoneTransitions();

  @override
  Widget buildTransitions<T>(PageRoute<T>? route, BuildContext context, Animation<double> anim, Animation<double> secondary, Widget child) => MediaQuery.disableAnimationsOf(context)
      ? child
      : SlideTransition(position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)), child: child);
}

/// A rota padrão das telas do celular (e do Perfil aberto pelo retrato).
Route<T> phoneRoute<T>(Widget screen) => PageRouteBuilder<T>(
      opaque: true,
      transitionDuration: phonePageDuration,
      reverseTransitionDuration: phonePageDuration,
      pageBuilder: (_, _, _) => screen,
      transitionsBuilder: (context, anim, secondary, child) => const PhoneTransitions().buildTransitions(null, context, anim, secondary, child),
    );

class PhoneScreen extends StatelessWidget {
  const PhoneScreen({required this.title, required this.child, this.actions = const [], super.key});

  final String title;
  final Widget child;

  /// Botões à direita do título (cada um com pelo menos 48 dp de toque).
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    // 0.24.1: em tela cheia o conteúdo sobe até o topo e só a barra de status fina desvia do furo da câmera (como o HUD do
    // mapa); com as barras do Android à vista, vale a barra de status.
    final hole = topCutout(context);
    return Scaffold(
      backgroundColor: KCores.fundo,
      body: SafeArea(
        top: hole == null,
        child: Column(children: [
          ConstrainedBox(constraints: BoxConstraints(minHeight: hole?.bottom ?? 0), child: const PhoneStatusBar(compact: true)),
          Padding(
            padding: const EdgeInsets.fromLTRB(KEspaco.s1, KEspaco.s1, KEspaco.s2, KEspaco.s1),
            child: Row(children: [
              GestureDetector(
                key: const Key('phone-back'),
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).maybePop(),
                child: const SizedBox(width: kToqueMinDp, height: kToqueMinDp, child: Center(child: Text('<', style: KTexto.titulo))),
              ),
              Expanded(child: Text(title.toUpperCase(), style: KTexto.titulo.copyWith(color: KCores.veuVioleta))),
              ...actions,
            ]),
          ),
          Expanded(child: child),
        ]),
      ),
    );
  }
}
