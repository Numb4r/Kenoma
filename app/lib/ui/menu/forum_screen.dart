/// O app Fórum do celular: os três pedidos de hoje, escritos como posts do fórum Limen. Entregar um pedido pronto dá
/// XP e materiais; há um reroll por dia. Os pedidos vêm de `story/daily_quests.dart`.
library;

import 'package:flutter/material.dart';

import '../../data/game_data.dart';
import '../../player/game_state.dart';
import '../../story/daily_quests.dart';
import '../../player/progression.dart' show localDay;
import '../../veil/trades.dart' show fishPost;
import '../../world/high_tiers_driver.dart' show ForumRumor;
import '../colors.dart';
import '../kit.dart' show KitBar;
import '../tuning/tuning_screen.dart' show PixelButton;
import 'screen_frame.dart';
import '../aklo.dart';
import '../game_notice.dart';
import '../tema.dart';

class ForumScreen extends StatelessWidget {
  const ForumScreen({required this.state, required this.data, required this.nowUtc, required this.epochId, this.rumors, super.key});

  final GameState state;
  final GameData data;
  final int Function() nowUtc;
  final int Function() epochId;

  /// 0.27.0: os rumores da Entidade solta que estão no ar (o mapa sabe; fora dele, nenhum).
  final List<ForumRumor> Function()? rumors;

  String _reward(Quest q) => '${q.rewardXp} XP${[for (final e in q.rewardItems.entries) ' · ${e.value}× ${data.itemName(e.key)}'].join()}';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final daily = state.story.daily;
        return ScreenFrame(
          title: data.forum.forum,
          subtitle: 'Pedidos de hoje · renovam à meia-noite${daily.canReroll ? ' · 1 troca' : ' · troca usada'}',
          children: [
            for (final (i, r) in (rumors?.call() ?? const <ForumRumor>[]).indexed) _Rumor(key: Key('forum-rumor-$i'), user: r.user, text: r.text),
            // 1.0: o pedido de peixe se entrega no app Pescaria.
            if (fishPost(state, data, localDay(nowUtc())) case final p? when !p.done) _Rumor(key: const Key('forum-fish'), user: p.user, text: '${p.text}\n(Entregue no app Pescaria.)'),
            if (daily.quests.isEmpty) const Text('Sem pedidos ainda. Abra o mapa uma vez.', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
            for (final q in daily.quests) _Post(quest: q, reward: _reward(q), state: state, data: data, nowUtc: nowUtc, epochId: epochId),
            // 1.0: a conversa dos quatro atos, do mais novo para o mais velho.
            if (data.forum.postsFor(state.story.count) case final posts when posts.isNotEmpty) ...[
              const Padding(padding: EdgeInsets.only(top: 8, bottom: 8), child: Text('CONVERSA', key: Key('forum-talk'), style: TextStyle(fontSize: 16, color: kDim))),
              for (final p in posts)
                Container(
                  key: Key('forum-${p.id}'),
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: cardBox(),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(p.user, style: TextStyle(fontSize: 16, color: p.user == '[deleted]' ? kDim : kVeil)),
                    const SizedBox(height: 6),
                    akloText(p.text, id: p.id, style: KTexto.corpoPequeno),
                  ]),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _Post extends StatelessWidget {
  const _Post({required this.quest, required this.reward, required this.state, required this.data, required this.nowUtc, required this.epochId});

  final Quest quest;
  final String reward;
  final GameState state;
  final GameData data;
  final int Function() nowUtc;
  final int Function() epochId;

  @override
  Widget build(BuildContext context) {
    final q = quest;
    final color = q.claimed ? kDim : (q.claimable ? kSignal : kPanelLine);
    return Container(
      key: Key('quest-${q.slot}'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: cardBox(line: color == kPanelLine ? null : color),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(q.user, style: const TextStyle(fontSize: 16, color: kVeil)),
        const SizedBox(height: 6),
        Text(q.text, style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: q.claimed ? kDim : kText)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: KitBar(fraction: q.progress / q.target),
          ),
          const SizedBox(width: 8),
          Text('${q.progress}/${q.target}', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)),
        ]),
        const SizedBox(height: 6),
        Text('Recompensa: $reward', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kEssence)),
        const SizedBox(height: 8),
        if (q.claimed)
          const Text('Entregue', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim))
        else
          Row(children: [
            Expanded(
              child: PixelButton(
                label: 'Entregar',
                color: q.claimable ? kSignal : kDim,
                onTap: () {
                  if (!state.claimDaily(q.slot, nowUtc())) {
                    showGameNotice(context, 'Ainda não está pronto', kind: NoticeKind.alert);
                  }
                },
              ),
            ),
            if (state.story.daily.canReroll) ...[
              const SizedBox(width: 8),
              Expanded(child: PixelButton(label: 'Trocar', color: kVeil, onTap: () => state.rerollDaily(q.slot, data.forum, epochId()))),
            ],
          ]),
      ]),
    );
  }
}

/// Um rumor do fórum: o post de um usuário sobre a Entidade solta, com o bairro e a faixa de hora. Sem pedido nem recompensa.
class _Rumor extends StatelessWidget {
  const _Rumor({required this.user, required this.text, super.key});

  final String user;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: cardBox(line: kVeil),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(user, style: const TextStyle(fontSize: 16, color: kVeil)),
            const Spacer(),
            const Text('Rumor', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kSignal)),
          ]),
          const SizedBox(height: 6),
          Text(text, style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)),
        ]),
      );
}
