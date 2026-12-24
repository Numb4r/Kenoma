import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/net/base_region.dart';
import 'package:kenoma/ui/game/base_map_gate.dart';
import 'package:kenoma/ui/tema.dart';

import '../support/fixtures.dart';
import '../support/screen_audit.dart';

class _Base extends BaseRegion {
  _Base(this.answers) : super(dir: Directory.systemTemp, epoch: loadShippedEpochs().epochs.last);

  final List<BaseDownload> answers;
  int asked = 0;

  @override
  Future<bool> ready() async => false;

  @override
  Future<BaseDownload> download() async => answers[asked++];
}

void main() {
  Future<void> show(WidgetTester tester, Future<BaseRegion?> Function() open, {double scale = 1}) => tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: BaseMapGate(open: open, builder: (_) => const Text('o jogo')),
          ),
        ),
      ));

  testWidgets('com o mapa no APK, abre direto no jogo', (tester) async {
    await show(tester, () async => null);
    await tester.pump();
    expect(find.text('o jogo'), findsOneWidget);
  });

  testWidgets('sem o mapa: nada desce sozinho, a falha explica e tentar de novo entra no jogo', (tester) async {
    await tester.runAsync(() => (FontLoader(KFonte.corpo)..addFont(Future.value(ByteData.sublistView(File('assets/fonts/PixelifySans.ttf').readAsBytesSync())))).load());
    final audit = ScreenAudit();
    for (final (w, h, scale) in kAuditSizes) {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(w, h);
      addTearDown(tester.view.reset);
      final base = _Base([BaseDownload.offline, BaseDownload.unavailable, BaseDownload.broken, BaseDownload.ok]);
      await tester.pumpWidget(const SizedBox());
      await show(tester, () async => base, scale: scale);
      await tester.pump();
      expect(base.asked, 0);
      audit.check(tester, 'pedido $w x$scale');
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const Key('base-download')));
        await tester.pump();
        await tester.pump();
        expect(find.byKey(const Key('base-said')), findsOneWidget);
        audit.check(tester, 'falha $i $w x$scale');
      }
      await tester.tap(find.byKey(const Key('base-download')));
      await tester.pump();
      await tester.pump();
      expect(find.text('o jogo'), findsOneWidget);
    }
    expect(audit.problems, isEmpty);
  });
}
