import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/dev/debug_capture.dart';
import 'package:kenoma/data/session_log_store.dart';
import 'package:kenoma/dev/debug_commands.dart';
import 'package:kenoma/dev/debug_env.dart';
import 'package:kenoma/dev/debug_items.dart';
import 'package:kenoma/ui/game/game_map_screen.dart';
import 'package:kenoma/ui/menu/phone_apps.dart';
import 'package:kenoma/veil/incursion.dart';
import 'package:kenoma/veil/rift.dart';

import '../support/fixed_map_world.dart';
import 'game_map_screen_test.dart' show pumpGame, Env;

/// 1.0 (M6): o Véu no mapa vivo, dirigido pelo debug (o mesmo registro da tela e do `cmd`).
void main() {
  final extra = {for (final f in ['campo', 'fase3']) 'assets/data/$f.json': File('assets/data/$f.json').readAsBytesSync()};

  Future<(Env, Future<List<String>> Function(String))> open(WidgetTester tester) async {
    final store = fixedSave()..json!['level_override'] = 40;
    final env = await pumpGame(tester, extraAssets: extra, store: store);
    final dir = Directory.systemTemp.createTempSync('kenoma_veil_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final reg = buildDefaultRegistry(DebugEnv(tools: env.tools, capture: CaptureDebug(store: SessionLogStore(File('${dir.path}/s.csv'))), saveStore: store));
    return (env, (String text) => runDebugCommands(text, reg, base: () => const {}));
  }

  testWidgets('ir a uma Fenda pelo debug a põe na mão: a marca, o estado e a folha', (tester) async {
    final (env, cmd) = await open(tester);
    expect((await cmd('player.veil_kit')).single, startsWith('ok player.veil_kit'));
    expect((await cmd('player.exposure 60')).single, contains('faixa 2'));
    expect((await cmd('pos.veil stable')).single, startsWith('ok pos.veil: Simulador na Fenda'));
    env.sim.advance(const Duration(seconds: 1));
    await env.settle(30);
    final v = liveVeil()!, now = env.tools.clock.nowUtc;
    final mark = v.marks(now).firstWhere((m) => m.kind == kRiftPoint);
    expect(v.distanceM(mark), lessThan(40));
    expect(v.band(now), 2);
    expect(v.dress(v.world.hereNow(now), true), isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('o nível forçado pelo debug vale na hora no mapa aberto, e 0 devolve o real', (tester) async {
    final (_, cmd) = await open(tester);
    final s = liveVeil()!.state;
    expect((await cmd('player.level 33')).single, 'ok player.level: ok');
    expect(s.playerLevel, 33);
    await cmd('player.level 0');
    expect((s.levelOverride, s.playerLevel), (null, s.progress.level));
  });

  testWidgets('os cinco apps do Véu abrem do mapa, e a Incursão com Soberano começa na sala dele', (tester) async {
    final (env, cmd) = await open(tester);
    for (final id in const [PhoneAppId.veil, PhoneAppId.build, PhoneAppId.grimoire, PhoneAppId.school, PhoneAppId.fishing]) {
      expect((await cmd('player.app $id')).single, startsWith('ok player.app'));
      await env.settle(12);
      expect(tester.takeException(), isNull, reason: id);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await env.settle(12);
    }
    expect((await cmd('player.incursion sovereign.oquor')).single, contains('Oquor'));
    await env.settle(12);
    expect(liveVeil()!.state.veil.run!.room.kind, RoomKind.guardian);
    expect(find.byKey(const Key('veil-run')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
