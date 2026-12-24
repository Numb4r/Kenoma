import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/ui/craft/ui_art.dart';
import 'package:kenoma/ui/kit.dart';
import 'package:kenoma/ui/kit_controls.dart';
import 'package:kenoma/ui/lab/kit_gallery_screen.dart';

(int, int) _sizeOf(String name) {
  final b = File('assets/art/ui/$name.png').readAsBytesSync().buffer.asByteData();
  return (b.getUint32(16), b.getUint32(20)); // o IHDR do PNG
}

/// 0.32.0: o kit de interface em 2 dp por pixel: toda peça da galeria tem arte, e a galeria abre inteira, sem estourar, nas
/// três larguras do projeto e com a fonte do sistema a 130%.
void main() {
  final slices = (jsonDecode(File('assets/art/ui/slices.json').readAsStringSync()) as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as List).cast<int>()));
  final names = [for (final g in kKitGroups.values) ...g];

  test('toda peça da galeria tem arte, sem repetição, e toda moldura está na galeria', () {
    for (final n in names) {
      expect(File('assets/art/ui/$n.png').existsSync(), isTrue, reason: n);
    }
    expect(names.toSet(), hasLength(names.length));
    expect(slices.keys.toSet().difference(names.toSet()), isEmpty);
  });

  test('as bordas de cada moldura deixam miolo, e as tiras dividem em quadros inteiros', () {
    for (final MapEntry(key: n, value: s) in slices.entries) {
      final (w, h) = _sizeOf(n);
      expect(w - s[0] - s[2], greaterThan(0), reason: n);
      expect(h - s[1] - s[3], greaterThan(0), reason: n);
    }
    for (final MapEntry(key: n, value: frames) in kKitStrips.entries) {
      expect(_sizeOf(n).$1 % frames, 0, reason: n);
    }
  });

  test('o pixel da interface é o do mapa: pixel físico inteiro, e a arte nunca passa dele', () {
    expect(uiPixelOf(2.625) * 2.625, closeTo(5, 1e-9));
    expect(uiPixelOf(3) * 3, closeTo(6, 1e-9));
    expect(snapUiSize(16, 48, 3), 32, reason: 'ícone de 16 fica em 32 dp, sem ampliar para 48');
    expect(snapUiSize(24, 48, 3), 48);
    expect(snapUiSize(16, 20, 3) * 3 / 16, 3, reason: 'num lugar pequeno, a maior escala inteira que cabe');
  });

  for (final size in const [Size(360, 800), Size(412, 915), Size(480, 1000)]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets('galeria em ${size.width.round()} dp, fonte a ${(scale * 100).round()}%: todo grupo abre sem estourar', (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = size;
        addTearDown(tester.view.reset);
        for (var g = 0; g < kKitGroups.length; g++) {
          await tester.pumpWidget(MaterialApp(
            key: ValueKey(g),
            builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true), child: child!),
            home: KitGalleryScreen(group: g),
          ));
          await tester.pump();
          for (var i = 0; i < 12; i++) {
            await tester.drag(find.byType(ListView), const Offset(0, -400));
            await tester.pump();
          }
          expect(tester.takeException(), isNull, reason: kKitGroups.keys.elementAt(g));
        }
      });
    }
  }

  group('controles', () {
    Future<void> show(WidgetTester tester, Widget w) => tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: SizedBox(width: 300, child: w)))));

    testWidgets('botão sem ação não responde e se diz desativado', (tester) async {
      var taps = 0;
      await show(tester, KitButton(label: 'ok', onTap: () => taps++));
      await tester.tap(find.byType(KitButton));
      expect(taps, 1);
      await show(tester, const KitButton(label: 'ok', onTap: null));
      await tester.tap(find.byType(KitButton));
      expect(taps, 1);
      expect(tester.widget<UiFrame>(find.byType(UiFrame)).name, 'button_disabled');
    });

    testWidgets('volume anda em passos inteiros e para nas pontas', (tester) async {
      final got = <double>[];
      await show(tester, KitSlider(label: 'Música', value: 0.5, onChanged: got.add));
      final r = tester.getRect(find.byType(KitSlider));
      await tester.tapAt(Offset(r.left + 1, r.center.dy));
      await tester.tapAt(Offset(r.right - 1, r.center.dy));
      expect(got, [0.0, 1.0]);
    });

    testWidgets('teclado numérico: 0 a 9, apagar e confirmar', (tester) async {
      final got = <String>[];
      await show(tester, KitKeypad(onDigit: (d) => got.add('$d'), onBack: () => got.add('<'), onOk: () => got.add('ok')));
      for (final l in ['1', '9', '0']) {
        await tester.tap(find.text(l));
      }
      await tester.tap(find.bySemanticsLabel('Apagar'));
      await tester.tap(find.bySemanticsLabel('Confirmar'));
      expect(got, ['1', '9', '0', '<', 'ok']);
    });

    testWidgets('linha bloqueada não responde e mostra o porquê', (tester) async {
      var taps = 0;
      await show(tester, KitRow(title: 'Rito', subtitle: 'Libera no nível 18', locked: true, onTap: () => taps++));
      await tester.tap(find.byType(KitRow));
      expect(taps, 0);
      expect(find.text('Libera no nível 18'), findsOneWidget);
    });
  });
}
