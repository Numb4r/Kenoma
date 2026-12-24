/// O que a história e o fórum guardam no save: contadores de eventos de jogo, o chat com o mentor e as diárias.
library;

import 'chat_state.dart';
import 'daily_quests.dart';
import 'weekly.dart';

class StoryState {
  StoryState({Map<String, int>? events, ChatState? chat, DailyState? daily, WeeklyState? weekly})
      : events = {...?events},
        chat = chat ?? ChatState(),
        daily = daily ?? DailyState(),
        weekly = weekly ?? WeeklyState();

  factory StoryState.fromJson(Map<String, dynamic>? j) => StoryState(
        events: {for (final e in ((j?['events'] as Map<String, dynamic>?) ?? const {}).entries) e.key: e.value as int},
        chat: ChatState.fromJson(j?['chat'] as Map<String, dynamic>?),
        daily: DailyState.fromJson(j?['daily'] as Map<String, dynamic>?),
        weekly: WeeklyState.fromJson(j?['weekly'] as Map<String, dynamic>?),
      );

  /// Quantas vezes cada evento aconteceu desde o começo (`capture`, `craft`, `distill`, `spark`, `material`, `walk_m`).
  final Map<String, int> events;
  final ChatState chat;
  final DailyState daily;

  /// 1.0: o desafio da semana do mentor (schema 21).
  final WeeklyState weekly;

  int count(String event) => events[event] ?? 0;

  Map<String, dynamic> toJson() => {'events': events, 'chat': chat.toJson(), 'daily': daily.toJson(), 'weekly': weekly.toJson()};
}
