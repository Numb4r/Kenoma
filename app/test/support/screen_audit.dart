import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/ui/pressable.dart';

/// 1.0 (M3.6): o que reprova uma tela: overflow, exceção, widget do Material à vista e alvo de toque com menos de 48 dp.
/// Junta tudo em [problems], para um teste só mostrar a lista inteira.
class ScreenAudit {
  final problems = <String>{};

  /// O que o jogador vê que não é do kit. O campo do kit usa o `TextField` por baixo, sem a decoração do Material.
  static bool _material(Widget w) =>
      w is ButtonStyleButton || w is IconButton || w is Slider || w is Switch || w is Checkbox || w is ListTile || w is Tooltip || w is AppBar || w is Card || w is Chip || w is ProgressIndicator || w is SnackBar || w is Icon;

  void check(WidgetTester tester, String where) {
    for (Object? e = tester.takeException(); e != null; e = tester.takeException()) {
      problems.add('$where: ${'$e'.split('\n').first}');
    }
    for (final e in find.byWidgetPredicate(_material).evaluate()) {
      problems.add('$where: ${e.widget.runtimeType} do Material à vista');
    }
    for (final el in find.byWidgetPredicate((w) => w is Pressable ? w.onTap != null : w is GestureDetector && w.onTap != null).evaluate()) {
      final w = el.widget;
      if (w.key == const Key('mode-seal')) continue; // só do dono: sai da build dos amigos
      final size = (el.renderObject! as RenderBox).size;
      if (size.height > 47.9 && size.width > 47.9) continue;
      final text = find.descendant(of: find.byWidget(w), matching: find.byType(Text)).evaluate().map((e) => (e.widget as Text).data).join(' ');
      problems.add('$where: alvo de $size, "$text"');
    }
  }

  /// Rola a lista da frente até o fim, conferindo a cada parada.
  Future<void> toEnd(WidgetTester tester, String where) async {
    for (var i = 0; i < 12; i++) {
      final lists = find.byWidgetPredicate((w) => w is Scrollable && axisDirectionToAxis(w.axisDirection) == Axis.vertical);
      if (lists.evaluate().isEmpty) return;
      final p = tester.state<ScrollableState>(lists.last).position;
      if (p.pixels >= p.maxScrollExtent) return;
      p.jumpTo((p.pixels + p.viewportDimension * 0.8).clamp(0, p.maxScrollExtent));
      await tester.pump(const Duration(milliseconds: 50));
      check(tester, where);
    }
  }
}

/// As três larguras do jogo (dp), cada uma com a fonte a 100% e a 130%.
const List<(double, double, double)> kAuditSizes = [(360, 800, 1), (360, 800, 1.3), (412, 915, 1), (412, 915, 1.3), (480, 1000, 1), (480, 1000, 1.3)];
