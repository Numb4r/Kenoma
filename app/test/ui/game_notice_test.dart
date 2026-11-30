import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/ui/colors.dart';
import 'package:kenoma/ui/craft/ui_art.dart' show KitDecoration;
import 'package:kenoma/ui/game_notice.dart';

/// 0.30.2: toda mensagem curta do app sai no painel de aviso do jogo, nunca na faixa padrão do Android; e nenhum texto de
/// obra fala em calçada como lugar de obra.
void main() {
  test('nenhuma SnackBar padrão sobra no app', () {
    final bad = [
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
        for (final (i, line) in f.readAsLinesSync().indexed)
          if (line.contains('SnackBar') || line.contains('ScaffoldMessenger')) '${f.path}:${i + 1}',
    ];
    expect(bad, isEmpty, reason: 'use showGameNotice (lib/ui/game_notice.dart)');
  });

  testWidgets('o aviso: o painel do jogo em caixa alta, por cima da tela, some sozinho e um novo troca o anterior', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(key: const Key('a'), onPressed: () => showGameNotice(context, 'Primeiro aviso', kind: NoticeKind.info), child: const Text('a')),
            TextButton(key: const Key('b'), onPressed: () => showGameNotice(context, 'Segundo aviso', kind: NoticeKind.alert, seconds: 2), child: const Text('b')),
          ]),
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('a')));
    await tester.pump();
    expect(find.text('PRIMEIRO AVISO'), findsOneWidget);
    expect(find.byKey(const Key('game-notice')), findsOneWidget);
    await tester.tap(find.byKey(const Key('b')));
    await tester.pump();
    expect(find.text('PRIMEIRO AVISO'), findsNothing, reason: 'o novo troca o anterior');
    expect(find.text('SEGUNDO AVISO'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.byKey(const Key('game-notice')), findsNothing, reason: 'some sozinho');
  });

  // O debug fala por `debugSayer` (lib/dev/debug_widgets.dart), que declara informação uma vez para todos.
  test('0.30.3: toda chamada do aviso declara o tipo (nenhuma o herda calada)', () {
    final call = RegExp(r'showGameNotice\(|(?<![\w.])_say\(|widget\.say\(');
    final bad = [
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
        for (final (i, line) in f.readAsLinesSync().indexed)
          if (call.hasMatch(line) && !line.contains('NoticeKind') && !line.contains('kind: kind')) '${f.path}:${i + 1}: ${line.trim()}',
    ];
    expect(bad, isEmpty);
  });

  testWidgets('0.30.3: o aro diz o tipo: informação violeta, sucesso verde-azulado, alerta laranja', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      ctx = context;
      return const Scaffold();
    })));
    for (final (kind, color) in [(NoticeKind.info, kVeil), (NoticeKind.success, kSignal), (NoticeKind.alert, kEssence)]) {
      showGameNotice(ctx, 'x', kind: kind);
      await tester.pump();
      final box = tester.widget<Container>(find.byKey(const Key('game-notice'))).decoration! as KitDecoration;
      expect(box.line, color, reason: '$kind');
    }
    await tester.pump(const Duration(seconds: 3));
  });

  test('nenhum texto de obra fala em calçada (o lugar de obra é praça, parque, gramado ou terreno vazio)', () {
    final hits = <String>[];
    void walk(Object? x, String where) {
      if (x is String && x.toLowerCase().contains('calçada')) hits.add('$where: $x');
      if (x is Map) x.forEach((k, v) => walk(v, '$where.$k'));
      if (x is List) {
        for (final (i, v) in x.indexed) {
          walk(v, '$where[$i]');
        }
      }
    }

    Map<String, dynamic> json(String f) => jsonDecode(File('assets/data/$f').readAsStringSync()) as Map<String, dynamic>;
    walk(json('home.json')['works'], 'home.json works');
    for (final it in json('items.json')['items'] as List<dynamic>) {
      if ((it as Map)['id'].toString().startsWith('item.work.')) walk(it, 'items.json ${it['id']}');
    }
    for (final r in json('recipes.json').values.whereType<List<dynamic>>().expand((l) => l)) {
      final id = (r as Map)['id'].toString();
      if (id.startsWith('recipe.work.') || id == 'page.works') walk(r, 'recipes.json $id');
    }
    for (final m in (json('mentor.json')['event_messages'] as List<dynamic>? ?? const [])) {
      if ((m as Map)['id'] == 'page_works') walk(m, 'mentor.json page_works');
    }
    walk((json('mentor.json')['phone_unlock'] as Map?)?['works'], 'mentor.json phone_unlock.works');
    for (final f in ['lib/ui/menu/works_screen.dart', 'lib/crafting/work_actions.dart', 'lib/world/work_site.dart', 'lib/dev/debug_items_works.dart', 'lib/player/works.dart']) {
      for (final (i, line) in File(f).readAsLinesSync().indexed) {
        if (line.toLowerCase().contains('calçada')) hits.add('$f:${i + 1}');
      }
    }
    expect(hits, isEmpty);
  });
}
