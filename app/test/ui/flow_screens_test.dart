import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/capture/eco_type.dart';
import 'package:kenoma/core/astro.dart';
import 'package:kenoma/core/behavior.dart' show EcoBehavior;
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/core/weather.dart';
import 'package:kenoma/crafting/conditions.dart' show Here;
import 'package:kenoma/crafting/ritual_data.dart';
import 'package:kenoma/player/conjurer_balance.dart' show School;
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/ui/craft/craft_context.dart';
import 'package:kenoma/ui/game/encounter_flow.dart';
import 'package:kenoma/ui/lot/lot_screen.dart';
import 'package:kenoma/ui/menu/distill_screen.dart';
import 'package:kenoma/ui/ritual/ritual_screen.dart';
import 'package:kenoma/ui/tuning/tuning_screen.dart';

import '../support/fixtures.dart';
import '../support/screen_audit.dart';
import 'run_logger_test.dart' show makeRun;

/// 1.0 (M3.6): as telas que não são app do celular (preparo do encontro, resultado da sintonia, ritual, lote e fusão), com
/// a mesma conferência do `all_screens_test`.
void main() {
  final data = loadGameData();
  const t0 = 1796000000;

  GameState rich() {
    final s = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = 40;
    s.conjurer.school = School.technomancer;
    for (final i in data.craft.items.keys) {
      s.add(i, 12);
    }
    for (var i = 0; i < 6; i++) {
      s.collection
        ..add(CreatureInstance(uid: 'e$i', speciesId: 'soot.eco', level: 5 + i, capturedUtc: t0))
        ..add(CreatureInstance(uid: 's$i', speciesId: 'soot.spirit', level: 20 + i, capturedUtc: t0));
    }
    s.home
      ..cell = latLonToTile(-22.8936, -47.0536, biomeZoom)
      ..setUtc = t0;
    return s;
  }

  final ctx = CraftContext(
    nowUtc: () => t0,
    here: () => const Here(utc: t0, lat: -22.8936, lon: -47.0536, sunAltDeg: 45, climate: 'clear'),
    hereAt: (lat, lon, t) => Here(utc: t, lat: lat, lon: lon, sunAltDeg: 45, climate: 'clear'),
  );
  final soot = data.ritual.of('soot.ritual')!;
  const evening = WorldCondition(hour: 20, biome: 'urban', moon: MoonPhase.newMoon, weather: Weather.clear);

  for (final (w, h, scale) in kAuditSizes) {
    testWidgets('encontro, resultado, ritual, lote e fusão em ${w.round()}×${h.round()} dp, fonte a ${(scale * 100).round()}%', (tester) async {
      tester.view
        ..physicalSize = Size(w * 2.625, h * 2.625)
        ..devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final a = ScreenAudit();

      Future<void> show(String name, Widget body, {Future<void> Function()? then}) async {
        await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: body));
        await tester.pump(const Duration(milliseconds: 400));
        await then?.call();
        await tester.pump(const Duration(milliseconds: 100));
        a.check(tester, name);
        await a.toEnd(tester, '$name, rolando');
      }

      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pump();
        await tester.tap(f);
        await tester.pump(const Duration(milliseconds: 300));
      }

      await show(
        'preparo',
        Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: PrepSheet(species: data.species('soot.eco')!, level: 5, seals: data.tuning.seals, count: (_) => 3, tonics: 2, behavior: EcoBehavior.hidden, variant: data.variantInfo(biome: 'green')),
          ),
        ),
      );
      for (final (ok, guess) in [(true, null), (false, null), (true, EcoType.water), (false, EcoType.fire)]) {
        await show('resultado', Scaffold(body: TuningResultPanel(run: makeRun(type: EcoType.fire, success: ok), guess: guess, onAgain: () {}, onMenu: () {})));
      }
      await show('ritual', RitualScreen(state: rich(), data: data, recipe: soot, uid: 7, level: 9, world: () => evening, nowUtc: () => t0));
      await show('lote', LotScreen(state: rich(), data: data, ctx: ctx, animate: false));
      await show('fusão', DistillScreen(state: rich(), data: data), then: () async {
        await tap(find.text('FUSÃO'));
        for (var i = 0; i < 5; i++) {
          await tap(find.byKey(Key('fusion-eco-e$i')));
        }
      });
      await show('fusão maior', DistillScreen(state: rich(), data: data), then: () async {
        await tap(find.text('FUSÃO'));
        await tap(find.textContaining(RegExp(r'^entidade maior$', caseSensitive: false)));
      });
      expect(a.problems, isEmpty, reason: a.problems.join('\n'));
    });
  }
}
