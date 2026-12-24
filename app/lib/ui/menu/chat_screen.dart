/// O app Chat do celular (docs/GDD.md, "O mentor"): o contato de número desconhecido e as mensagens do tutorial.
/// As mensagens vêm de `assets/data/mentor.json`. Abrir a tela marca tudo como lido.
library;

import 'package:flutter/material.dart';

import '../../data/game_data.dart';
import '../../player/game_state.dart';
import '../colors.dart';
import '../school/school_flow.dart';
import '../school/test_shell.dart' show SchoolButton;
import 'screen_frame.dart';
import '../../core/plural.dart';
import '../../story/weekly.dart';
import '../../story/weekly_pay.dart';
import '../aklo.dart';
import '../game_notice.dart';
import '../kit.dart' show KitBar;
import '../kit_controls.dart';
import '../tema.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({required this.state, required this.data, this.nowUtc, super.key});

  final GameState state;
  final GameData data;

  /// O relógio do jogo (padrão: o real), para entregar o desafio da semana.
  final int Function()? nowUtc;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.state.markChatRead());
  }

  static String _time(int utc) {
    final t = DateTime.fromMillisecondsSinceEpoch(utc * 1000, isUtc: true).toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}';
  }

  /// O botão opcional de uma mensagem (campo `action` do JSON). `school_tests`: abre os testes de escola enquanto ainda
  /// dá para escolher.
  Widget _action(String action) {
    if (action == 'final_choice') return _choice();
    if (action != 'school_tests') return const SizedBox.shrink();
    final s = widget.state;
    if (!s.canChooseSchool) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(s.conjurer.school == null ? 'Ainda não dá para escolher' : 'Escola: ${s.conjurer.school!.label}', key: const Key('chat-action-done'), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: SchoolButton(key: const Key('chat-action-school_tests'), label: 'Fazer os testes', onTap: () => openSchoolFlow(context, s, widget.data)),
    );
  }

  /// A pergunta do nível 40: dois botões, ou a resposta que já foi dada.
  Widget _choice() {
    final s = widget.state, all = widget.data.mentor.choices;
    final given = all.where((c) => s.story.count(c.event) > 0).firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: given != null
          ? Text('Você respondeu: ${given.label}', key: const Key('chat-choice-done'), style: KTexto.corpoPequeno.copyWith(color: KCores.textoMudo))
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final c in all) ...[
                KitButton(key: Key('chat-choice-${c.id}'), label: c.label, onTap: () => s.answerChoice(c, all)),
                const SizedBox(height: 8),
              ],
            ]),
    );
  }

  /// O desafio da semana, preso no alto da conversa.
  Widget _weekly() {
    final s = widget.state, w = s.story.weekly, b = widget.data.weekly;
    final t = widget.data.mentor.weekly.where((x) => x.id == w.id).firstOrNull;
    if (t == null) return const SizedBox.shrink();
    final days = daysInWeek(s.conjurer.daysPlayed, w.week!);
    return Container(
      key: const Key('chat-weekly'),
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: cardBox(line: w.claimable ? kSignal : kVeil),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Desafio da semana', style: KTexto.corpo.copyWith(color: kVeil)),
        const SizedBox(height: 6),
        Text(w.done ? t.done : t.fill(), style: KTexto.corpoPequeno),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: KitBar(fraction: w.target == 0 ? 0 : w.progress / w.target)),
          const SizedBox(width: 8),
          Text('${w.progress}/${w.target}', style: KTexto.corpoPequeno),
        ]),
        const SizedBox(height: 6),
        Text(
          '${b.xp} XP · ${[for (final e in b.items.entries) '${e.value}× ${widget.data.itemName(e.key)}'].join(' · ')}',
          style: KTexto.corpoPequeno.copyWith(color: kEssence),
        ),
        Text(
          days >= b.fullDays ? 'Você jogou ${countText(days, 'dia')} desta semana: os itens vêm em dobro.' : 'Dias jogados na semana: $days de ${b.fullDays} para os itens em dobro.',
          key: const Key('chat-weekly-days'),
          style: KTexto.corpoPequeno.copyWith(color: KCores.textoMudo),
        ),
        const SizedBox(height: 8),
        if (w.claimed)
          Text('Entregue. O próximo vem na segunda.', style: KTexto.corpoPequeno.copyWith(color: KCores.textoMudo))
        else if (w.claimable)
          KitButton(
            key: const Key('chat-weekly-claim'),
            label: 'Entregar',
            expand: true,
            primary: true,
            onTap: () {
              final got = payWeekly(s, widget.data, widget.nowUtc?.call() ?? DateTime.now().millisecondsSinceEpoch ~/ 1000);
              if (got != null) showGameNotice(context, got, kind: NoticeKind.success);
            },
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final script = widget.data.mentor;
        final chat = widget.state.story.chat;
        // Chegou mensagem com a tela aberta: já está lida (depois do quadro, para o ponto do celular apagar).
        if (chat.unread > 0) WidgetsBinding.instance.addPostFrameCallback((_) => widget.state.markChatRead());
        return ScreenFrame(
          title: 'Chat',
          subtitle: script.contactName,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: panelBox(),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: cellBox(line: kVeil),
                  child: const Text('?', style: TextStyle(fontSize: 24, color: kVeil)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(script.contactName, style: const TextStyle(fontSize: 16, color: kText)),
                    if (script.contactNote.isNotEmpty) Text(script.contactNote, style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            _weekly(),
            if (chat.delivered.isEmpty)
              const Text('Nenhuma mensagem ainda. Abra o mapa e ande um pouco: alguém está ouvindo.', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
            for (final e in chat.delivered.reversed) // a mais nova em cima: um chat longo abre no que importa
              if (script.byId(e.id) case final m?)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    key: Key('chat-${m.id}'),
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: cardBox(line: m.from == 'familiar' ? kSignal : null),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (m.from == 'familiar') const Text('Familiar', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kSignal)),
                      akloText(e.fill(m.text), id: m.id, style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)),
                      if (m.action != null) _action(m.action!),
                      const SizedBox(height: 6),
                      Text(_time(e.utc), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
                    ]),
                  ),
                ),
          ],
        );
      },
    );
  }
}
