import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/player/conjurer_balance.dart' show School;
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/ui/menu/phone_menu.dart' show PhoneButton;

import '../support/fixed_map_world.dart';
import '../support/fixtures.dart';
import '../support/screen_audit.dart';
import 'game_map_screen_test.dart' show Env, pumpGame;

/// 1.0 (M3.6): o jogo de verdade, com um save cheio, abrindo cada app do celular e rolando até o fim, nas três larguras e
/// com a fonte a 130%. Reprova: overflow, exceção, widget Material à vista e alvo de toque do kit com menos de 48 dp.
void main() {
  final data = loadGameData();

  /// Nível 40, os seis primeiros Ecos com três no Círculo, um pouco de tudo na Bolsa e uma escola.
  Map<String, dynamic> richSave() {
    final s = GameState(groupCode: kTestGroup, balance: data.progress)..levelOverride = 40;
    s.conjurer.school = School.technomancer;
    // A história inteira no Chat, com a escolha final em aberto (o Chat mostra os dois botões).
    for (final m in data.mentor.acts.where((m) => !(m.requires?.event.startsWith('choice_') ?? false) && m.requires?.event != 'mask_given')) {
      s.deliverMessage(m.id, kTestUtc);
    }
    for (final i in data.craft.items.keys) {
      s.add(i, 12);
    }
    for (final (i, f) in data.families.indexed) {
      s.capture(uid: 100 + i, speciesId: '${f.id}.eco', level: 5 + i, nowUtc: kTestUtc);
    }
    for (final c in [...s.collection.take(3)]) {
      if (!s.inCircle(c.uid)) s.toggleCircle(c.uid);
    }
    for (final a in data.phone.apps) {
      s.settings['phone_seen_${a.id}'] = true;
    }
    return {...s.toJson(kTestUtc), 'founder': {'player_id': kTestPlayerId, 'first_install_version': 'dev', 'first_seen_utc': kTestUtc}};
  }

  /// O que se abre de dentro de cada app: o nome para o relatório e o começo da `Key` de quem se toca.
  const inside = <String, List<(String, String)>>{
    'bag': [('ficha do item', 'bag-cell-')],
    'bench': [('receita', 'recipe-'), ('destilar', 'bench-distill'), ('experimentar', 'bench-experiment')],
    'circle': [('coleção', 'circle-open-collection')],
    'bestiary': [('espécie', 'form-soot.eco'), ('Atlas', 'seg-2'), ('verbete de lugar', 'atlas-rift')],
    'settings': [('créditos', 'credits'), ('rua e privacidade', 'privacy'), ('recomeçar', 'fresh-start')],
    'grimoire': [('livro', 'book-')],
  };
  for (final (w, h, scale) in kAuditSizes) {
    testWidgets('os 24 apps em ${w.round()}×${h.round()} dp, fonte a ${(scale * 100).round()}%', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final audit = ScreenAudit();
      final Env env = await pumpGame(tester, screen: Size(w * 2.625, h * 2.625), store: fixedSave()..json = richSave(), extraAssets: {
        for (final f in Directory('assets/data').listSync().whereType<File>()) f.path: f.readAsBytesSync(),
      });
      audit.check(tester, 'mapa');
      for (final (i, app) in data.phone.apps.indexed) {
        await tester.tap(find.byType(PhoneButton));
        await env.settle(10);
        if (i >= 12) {
          await tester.tap(find.byKey(const Key('phone-dots')));
          await env.settle(10);
        }
        audit.check(tester, 'celular');
        await tester.tap(find.byKey(Key('app-${app.id}')));
        await env.settle(12);
        audit.check(tester, app.id);
        await audit.toEnd(tester, '${app.id}, rolando');
        for (final (name, key) in inside[app.id] ?? const <(String, String)>[]) {
          final f = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith(key));
          if (f.evaluate().isEmpty) {
            final lists = find.byWidgetPredicate((w) => w is Scrollable && axisDirectionToAxis(w.axisDirection) == Axis.vertical);
            for (final e in lists.evaluate()) {
              ((e as StatefulElement).state as ScrollableState).position.jumpTo(0);
            }
            await tester.pump();
            for (var n = 0; n < 40 && f.evaluate().isEmpty; n++) {
              final p = tester.state<ScrollableState>(lists.last).position;
              if (p.pixels >= p.maxScrollExtent) break;
              p.jumpTo((p.pixels + 300).clamp(0, p.maxScrollExtent));
              await tester.pump();
            }
          }
          if (f.evaluate().isEmpty) {
            audit.problems.add('${app.id}: não achei $key');
            continue;
          }
          await tester.ensureVisible(f.first);
          await tester.pump();
          await tester.tap(f.first);
          await env.settle(12);
          audit.check(tester, name);
          await audit.toEnd(tester, name);
          if (name == 'Atlas') continue; // é uma aba: fica nela para abrir o verbete
          tester.state<NavigatorState>(find.byType(Navigator).first).pop();
          await env.settle(12);
        }
        final nav = tester.state<NavigatorState>(find.byType(Navigator).first)..popUntil((r) => r.isFirst);
        expect(nav.mounted, isTrue);
        await env.settle(12);
        audit.check(tester, 'mapa depois de ${app.id}');
      }
      expect(audit.problems, isEmpty, reason: audit.problems.join('\n'));
    });
  }
}
