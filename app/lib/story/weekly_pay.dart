/// A entrega do desafio da semana: o que o estado dá (`GameState.claimWeekly`) mais uma página de grimório para quem já tem o app
/// Grimórios. Dart puro.
library;

import '../core/fnv.dart';
import '../data/game_data.dart';
import '../player/game_state.dart';
import '../veil/grimoires.dart';
import 'weekly.dart';

/// O nível do app Grimórios: antes dele a página não teria onde aparecer.
const int kWeeklyPageLevel = 5;

/// A frase do que entrou, ou `null` se o desafio ainda não está pronto.
String? payWeekly(GameState s, GameData data, int nowUtc) {
  final WeeklyBalance b = data.weekly;
  final full = s.weeklyFull(b), week = s.story.weekly.week ?? 0;
  final got = s.claimWeekly(b, nowUtc);
  if (got == null) return null;
  final page = s.playerLevel < kWeeklyPageLevel ? null : givePage(s, data.veil, hash: fnv1a64([s.seed, week, 0x5745454b]));
  return [
    '+${b.xp} XP',
    for (final e in got.entries)
      if (e.value > 0) '${e.value}× ${data.itemName(e.key)}',
    if (page != null) 'uma página de grimório',
    if (full) 'em dobro pelos ${b.fullDays} dias',
  ].join(' · ');
}
