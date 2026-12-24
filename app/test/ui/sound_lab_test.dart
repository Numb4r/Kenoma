import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/ui/lab/sound_lab_screen.dart';

/// Regra do CLAUDE.md (0.31.0, etapa 1d): toda canção de `cancoes.json` entra no laboratório de som com a curta, a
/// completa e a partitura (a sequência pelos símbolos do controle). Os arquivos de cada uma estão em
/// `test/player/song_book_test.dart`.
void main() {
  testWidgets('cada opção de cada canção tem curta, completa e partitura no laboratório', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SoundLabScreen()));
    for (var i = 0; i < 20 && find.byKey(const Key('sound-lab-volume')).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    final json = jsonDecode(File('assets/data/cancoes.json').readAsStringSync()) as Map<String, dynamic>;
    final missing = <String>[];
    for (final s in json['songs'] as List) {
      for (final o in (s['options'] as Map).keys) {
        for (final what in ['curta', 'completa', 'partitura']) {
          final key = Key('lab-$what-${s['id']}_$o');
          await tester.scrollUntilVisible(find.byKey(key), 100, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first, maxScrolls: 80);
          if (find.byKey(key).evaluate().isEmpty) missing.add('$what ${s['id']} $o');
        }
      }
    }
    expect(missing, isEmpty);
    // O controle fica fixo embaixo, inteiro, fora da parte que rola.
    expect(find.descendant(of: find.byType(ListView), matching: find.byKey(const Key('note-pad-1'))), findsNothing);
    expect(tester.getRect(find.byKey(const Key('note-pad-2'))).bottom, lessThanOrEqualTo(915));
  });
}
