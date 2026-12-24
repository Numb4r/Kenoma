import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/save/migrations.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/story/chat_state.dart';
import 'package:kenoma/story/mentor_script.dart';
import 'package:kenoma/story/weekly.dart';
import 'package:kenoma/story/weekly_pay.dart';

import '../support/fixtures.dart';

/// 1.0 (M7): o desafio da semana, a fila dos quatro atos e a pergunta do nível 40.
void main() {
  final data = loadGameData();
  final script = data.mentor, b = data.weekly;
  const monday = 20724, now = 1790553600; // 2026-09-28 é uma segunda
  GameState state({int level = 20}) => GameState(groupCode: 'KENO-0001', balance: loadProgressBalance())..levelOverride = level;

  test('a semana vira na segunda, e os dias jogados contam só dentro dela', () {
    expect(DateTime.utc(1970).add(const Duration(days: monday)).weekday, DateTime.monday);
    expect(weekOfDay(monday), weekOfDay(monday + 6));
    expect(weekOfDay(monday - 1), weekOfDay(monday) - 1);
    expect(daysInWeek([monday - 1, monday, monday + 2, monday + 2, monday + 7], weekOfDay(monday)), 2);
  });

  test('dois amigos do mesmo nível recebem o mesmo desafio, e todo nível do 3 ao 40 tem ao menos três', () {
    for (var l = b.minLevel; l <= 40; l++) {
      expect(script.weekly.where((t) => l >= t.minLevel && l <= t.maxLevel).length, greaterThanOrEqualTo(3), reason: 'nível $l');
    }
    final got = <String>{};
    String? last;
    for (var w = 2900; w < 2952; w++) {
      final a = weeklyFor(script.weekly, seed: 77, epochId: 12, week: w, level: 25, last: last), c = weeklyFor(script.weekly, seed: 77, epochId: 12, week: w, level: 25, last: last);
      expect(a!.id, c!.id);
      expect(a.id, isNot(last), reason: 'não repete a semana passada');
      got.add(last = a.id);
    }
    expect(got.length, greaterThanOrEqualTo(3));
  });

  test('conta o evento certo, paga uma vez e dobra os itens com quatro dias jogados', () {
    final s = state(), w = s.story.weekly;
    s.ensureWeekly(script, b, 12, monday);
    expect(w.id, isNotNull);
    final other = script.weekly.firstWhere((t) => t.kind != w.kind).kind;
    s.recordEvent(other, '', 999);
    expect(w.progress, 0);
    expect(payWeekly(s, data, now), isNull, reason: 'ainda não está pronto');
    s.recordEvent(w.kind, '', w.target + 5);
    expect((w.progress, w.claimable), (w.target, true));
    for (var d = 0; d < b.fullDays; d++) {
      s.conjurer.markDay(monday + d);
    }
    expect(payWeekly(s, data, now), contains('em dobro'));
    for (final e in b.items.entries) {
      expect(s.count(e.key), e.value * 2);
    }
    expect((payWeekly(s, data, now), s.story.count('page_found')), (null, 1));
  });

  test('desafio pronto e não entregue espera a semana seguinte; relógio para trás não troca', () {
    final s = state(), w = s.story.weekly;
    s.ensureWeekly(script, b, 12, monday);
    final id = w.id;
    s.ensureWeekly(script, b, 12, monday - 20);
    expect(w.week, weekOfDay(monday));
    s.recordEvent(w.kind, '', w.target);
    s.ensureWeekly(script, b, 12, monday + 7);
    expect((w.id, w.claimable), (id, true));
    payWeekly(s, data, now);
    s.ensureWeekly(script, b, 12, monday + 7);
    expect((w.week, w.claimed, w.progress), (weekOfDay(monday + 7), false, 0));
    expect(state(level: b.minLevel - 1)..ensureWeekly(script, b, 12, monday), predicate<GameState>((x) => x.story.weekly.id == null));
  });

  test('os atos saem um por vez, na ordem, e só o que já aconteceu', () {
    final chat = ChatState();
    int count(String e) => switch (e) { 'level_2' || 'level_3' || 'level_7' => 1, _ => 0 };
    final due = [for (final m in script.acts) if (m.requires == null || count(m.requires!.event) >= m.requires!.min) m.id];
    final got = <String>[];
    for (var t = 0; t < 45 * (due.length + 5); t++) {
      final m = chat.tickActs(1, now + t, script, count);
      if (m != null) got.add(m.id);
      expect(got.length, lessThanOrEqualTo(t ~/ 45 + 1));
    }
    expect(got, due);
  });

  test('a pergunta do 40 se responde uma vez, dá a Máscara, e ela se guarda no Perfil', () {
    final s = state(level: 40);
    final MentorMessage ask = script.acts.singleWhere((m) => m.action == 'final_choice');
    expect(ask.requires!.event, 'level_40');
    expect(script.choices.map((c) => c.id), ['seal', 'cross']);
    expect(s.answerChoice(script.choices.first, script.choices), isFalse, reason: 'antes do 40 não há pergunta');
    s.story.events['level_40'] = 1;
    expect((s.hasMask, s.answerChoice(script.choices.last, script.choices), s.masked), (false, true, true));
    expect(s.answerChoice(script.choices.first, script.choices), isFalse);
    s.setSetting(kMaskSetting, false);
    expect((s.masked, s.hasMask), (false, true));
    for (final c in script.choices) {
      expect(script.acts.where((m) => m.requires?.event == c.event).map((m) => m.from).toSet(), {'mentor', 'familiar'});
    }
  });

  test('um save v20 abre sem desafio, e o da semana vai e volta pelo save', () {
    final s = state();
    s.ensureWeekly(script, b, 12, monday);
    s.recordEvent(s.story.weekly.kind, '', 1);
    final json = s.toJson(now);
    final old = {...json, 'schema_version': 20, 'story': {...json['story'] as Map<String, dynamic>}..remove('weekly')};
    final out = migrateSave(old);
    expect((out['schema_version'], (out['story'] as Map)['weekly']), (saveSchemaVersion, null));
    expect(GameState.fromJson(out, loadProgressBalance()).story.weekly.id, isNull);
    final back = GameState.fromJson(json, loadProgressBalance()).story.weekly;
    expect((back.id, back.week, back.progress, back.kind), (s.story.weekly.id, s.story.weekly.week, 1, s.story.weekly.kind));
  });
}
