/// O desafio semanal do mentor (docs/GDD.md, "Semanal do mentor" e "Constância sem punição"): um por semana, de segunda a
/// domingo, igual para amigos do mesmo nível. Jogar 4 dos 7 dias dobra o que vem junto. Dart puro.
library;

import 'dart:math' as math;

import '../core/fnv.dart';
import '../core/plural.dart';

const String _saltWeek = 'WEEKLY__';

class WeeklyTemplate {
  const WeeklyTemplate({required this.id, required this.kind, required this.target, required this.minLevel, required this.maxLevel, required this.text, required this.done});

  factory WeeklyTemplate.fromJson(Map<String, dynamic> j) => WeeklyTemplate(
        id: j['id'] as String,
        kind: j['kind'] as String,
        target: j['target'] as int,
        minLevel: j['min_level'] as int,
        maxLevel: j['max_level'] as int,
        text: j['text'] as String,
        done: j['done'] as String,
      );

  final String id;

  /// O evento do jogo que conta (`capture`, `rift_sealed`, `ritual_done`…), o mesmo das diárias.
  final String kind;
  final int target, minLevel, maxLevel;
  final String text;

  /// O que o mentor diz quando o desafio fica pronto.
  final String done;

  String fill() => fillText(text, {'n': target});
}

class WeeklyBalance {
  WeeklyBalance(Map<String, dynamic> j)
      : minLevel = j['min_level'] as int,
        xp = j['xp'] as int,
        fullDays = j['full_days'] as int,
        items = {for (final e in (j['items'] as Map<String, dynamic>).entries) e.key: e.value as int};

  final int minLevel, xp, fullDays;
  final Map<String, int> items;
}

/// A semana local de [day] (dias desde 1970, uma quinta-feira): vira na segunda.
int weekOfDay(int day) => (day + 3) ~/ 7;

/// Quantos dias de [played] caem na semana [week].
int daysInWeek(Iterable<int> played, int week) => {for (final d in played) if (weekOfDay(d) == week) d}.length;

/// O desafio da semana [week] para quem está no nível [level], ou `null` se nenhum serve. Não repete o da semana passada
/// quando há outro.
WeeklyTemplate? weeklyFor(List<WeeklyTemplate> all, {required int seed, required int epochId, required int week, required int level, String? last}) {
  final fits = [for (final t in all) if (level >= t.minLevel && level <= t.maxLevel) t];
  final pool = fits.length > 1 ? [for (final t in fits) if (t.id != last) t] : fits;
  return pool.isEmpty ? null : pool[hashMod(fnv1a64([seed, epochId, week, salt(_saltWeek)]), pool.length)];
}

class WeeklyState {
  WeeklyState({this.week, this.id, this.kind = '', this.target = 0, this.progress = 0, this.claimed = false});

  factory WeeklyState.fromJson(Map<String, dynamic>? j) => WeeklyState(
        week: j?['week'] as int?,
        id: j?['id'] as String?,
        kind: (j?['kind'] as String?) ?? '',
        target: (j?['target'] as int?) ?? 0,
        progress: (j?['progress'] as int?) ?? 0,
        claimed: (j?['claimed'] as bool?) ?? false,
      );

  int? week;
  String? id;
  String kind;
  int target, progress;
  bool claimed;

  bool get done => id != null && progress >= target;
  bool get claimable => done && !claimed;

  /// Troca o desafio quando a semana vira. Um pronto e não entregue espera: ninguém perde o que já fez.
  bool ensure(List<WeeklyTemplate> all, {required int today, required int seed, required int epochId, required int level, required int minLevel}) {
    final w = weekOfDay(today);
    if (level < minLevel || week == w || claimable || (week ?? w) > w) return false;
    final t = weeklyFor(all, seed: seed, epochId: epochId, week: w, level: level, last: id);
    if (t == null) return false;
    week = w;
    id = t.id;
    kind = t.kind;
    target = t.target;
    progress = 0;
    claimed = false;
    return true;
  }

  /// Conta [n] do evento [event]. `true` se ficou pronto agora.
  bool record(String event, int n) {
    if (id == null || done || event != kind || n <= 0) return false;
    progress = math.min(target, progress + n);
    return done;
  }

  Map<String, dynamic> toJson() => {if (week != null) 'week': week, if (id != null) 'id': id, 'kind': kind, 'target': target, 'progress': progress, 'claimed': claimed};
}
