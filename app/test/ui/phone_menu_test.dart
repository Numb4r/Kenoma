import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/ui/menu/phone_apps.dart' show PhoneAppId;
import 'package:kenoma/core/astro.dart';
import 'package:kenoma/core/features.dart';
import 'package:kenoma/core/weather.dart';
import 'package:kenoma/data/climate_catalog.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/ui/menu/chat_screen.dart';
import 'package:kenoma/ui/menu/forum_screen.dart';
import 'package:kenoma/ui/menu/phone_grid.dart' show phoneFormDuration;
import 'package:kenoma/ui/menu/phone_menu.dart';
import 'package:kenoma/ui/menu/works_screen.dart';
import 'package:kenoma/ui/menu/phone_shell.dart';
import 'package:kenoma/ui/menu/phone_status.dart';
import 'package:kenoma/ui/menu/profile_screen.dart';

import '../support/fixtures.dart';

void main() {
  final data = loadGameData();
  const t = 1790040000;
  const order = ['vision', 'radar', 'bestiary', 'circle', 'bag', 'loadout', 'bench', 'home', 'chat', 'forum', 'profile', 'routes', 'instrument', 'dig', 'expeditions', 'build', 'grimoire', 'veil', 'fishing', 'school', 'works', 'patrol', 'sky', 'settings'];

  GameState state(int level) => GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = level;

  Future<void> openPhone(WidgetTester tester, GameState s) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              key: const Key('open'),
              onPressed: () => showPhoneMenu(
                context,
                state: s,
                data: data,
                settings: () => const PhoneScreen(title: 'Ajustes', child: SizedBox()),
                radar: () => const PhoneScreen(title: 'Radar', child: SizedBox()),
                routes: () => const PhoneScreen(title: 'Rotas', child: SizedBox()),
                patrol: () => const PhoneScreen(title: 'Patrulha', child: SizedBox()),
                sky: () => const PhoneScreen(title: 'Céu', child: SizedBox()),
                works: () => WorksScreen(state: s, data: data, nowUtc: () => t, here: () => null),
                field: (id) => PhoneScreen(title: id, child: const SizedBox()),
                nowUtc: () => t,
                epochId: () => 1,
                weather: () => ClimateInfo.legacy(Weather.rain),
                lat: () => -22.9,
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> closePhone(WidgetTester tester) async {
    Navigator.of(tester.element(find.byKey(const Key('phone-screen')))).pop();
    await settle(tester);
  }

  test('a tabela vem do balance.json, e cada app tem o ícone de 24 px e a fala de quando chega', () {
    expect([for (final a in data.phone.apps) a.id], order);
    expect({for (final a in data.phone.apps) a.id: a.unlockLevel}, {'vision': 1, 'radar': 5, 'bestiary': 1, 'circle': 1, 'bag': 1, 'loadout': 1, 'bench': 2, 'home': 10, 'works': 15, 'instrument': 4, 'dig': 6, 'expeditions': 10, 'build': 3, 'grimoire': 5, 'fishing': 8, 'veil': 8, 'school': 12, 'chat': 2, 'forum': 2, 'profile': 1, 'routes': 1, 'patrol': 1, 'sky': 1, 'settings': 1});
    for (final id in order) {
      final png = File('assets/art/ui/apps/$id.png').readAsBytesSync();
      expect((png[19], png[23]), (24, 24), reason: '$id: largura e altura no cabeçalho do PNG');
    }
    for (final id in ['radar', 'bench', 'home', 'works', 'instrument', 'dig', 'expeditions', 'build', 'grimoire', 'fishing', 'veil', 'school', 'chat', 'forum']) {
      expect(data.mentor.phoneUnlock[id], isNotNull, reason: id);
    }
  });

  testWidgets('os 24 apps em duas páginas, na ordem, todos com toque de pelo menos 48 dp, e os pontos levam à outra', (tester) async {
    await openPhone(tester, state(5)..setSetting('phone_seen_radar', true)..setSetting('phone_seen_instrument', true)..setSetting('phone_seen_build', true)..setSetting('phone_seen_grimoire', true));
    final width = tester.getSize(find.byKey(const Key('phone-pages'))).width, left = tester.getTopLeft(find.byKey(const Key('phone-pages'))).dx;
    final pos = <double>[];
    for (final id in order) {
      final f = find.byKey(Key('app-$id'));
      expect(f, findsOneWidget, reason: id);
      expect(tester.getSize(f).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(f).height, greaterThanOrEqualTo(48));
      final at = tester.getTopLeft(f), page = (at.dx - left) ~/ width;
      expect(page, order.indexOf(id) ~/ 12, reason: id);
      pos.add(page * 1e7 + at.dy * 1000 + at.dx - page * width);
    }
    expect(pos, [...pos]..sort(), reason: 'ordem de leitura');
    expect(find.text('VISÃO ESPECTRAL'), findsOneWidget);
    expect(find.text('???'), findsNWidgets(7), reason: 'o Subsolo (6), a Pescaria e as Fendas (8), a Casa e as Expedições (10), o Ateliê (12) e as Obras (15)');
    expect(find.byKey(const Key('app-settings')).hitTestable(), findsNothing);
    await tester.tap(find.byKey(const Key('phone-dots')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('app-settings')).hitTestable(), findsOneWidget);
  });

  testWidgets('apps acima do nível mostram ??? e não abrem; os do nível 1 abrem', (tester) async {
    final s = state(1);
    await openPhone(tester, s);
    expect(find.text('???'), findsNWidgets(14));
    expect(find.text('CHAT'), findsNothing);
    await tester.tap(find.byKey(const Key('app-chat')));
    await settle(tester);
    expect(find.byType(ChatScreen), findsNothing);
    await tester.tap(find.byKey(const Key('app-profile')));
    await settle(tester);
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.byKey(const Key('profile-level')), findsOneWidget);
  });

  testWidgets('no nível 2 os apps abrem e o botão voltar de cada tela devolve ao celular', (tester) async {
    final s = state(2)..setSetting('phone_seen_radar', true);
    await openPhone(tester, s);
    for (final id in ['chat', 'forum', 'routes', 'patrol', 'sky', 'settings', 'profile']) {
      await tester.ensureVisible(find.byKey(Key('app-$id'))); // com o balão do Familiar a grade rola
      await tester.pump();
      await tester.tap(find.byKey(Key('app-$id')));
      await settle(tester);
      expect(find.byKey(const Key('phone-back')), findsOneWidget, reason: id);
      expect(tester.getSize(find.byKey(const Key('phone-back'))).shortestSide, greaterThanOrEqualTo(48));
      expect(find.byKey(const Key('phone-screen')).hitTestable(), findsNothing, reason: '$id cobre o celular');
      await tester.tap(find.byKey(const Key('phone-back')));
      await settle(tester);
      expect(find.byKey(const Key('phone-screen')), findsOneWidget, reason: '$id volta ao celular');
    }
    await tester.tap(find.byKey(const Key('app-chat')));
    await settle(tester);
    expect(find.byType(ChatScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('phone-back')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('app-forum')));
    await settle(tester);
    expect(find.byType(ForumScreen), findsOneWidget);
  });

  testWidgets('0.26.0: no nível 20 todo app da grade abre sem erro e volta ao celular', (tester) async {
    final s = state(20)..setSetting('phone_seen_radar', true);
    await openPhone(tester, s);
    final ids = [for (final a in data.phone.apps) if (a.id != PhoneAppId.vision) a.id];
    expect(ids.length, greaterThanOrEqualTo(12));
    for (final id in ids) {
      await tester.ensureVisible(find.byKey(Key('app-$id')));
      await tester.pump();
      await tester.tap(find.byKey(Key('app-$id')));
      await settle(tester);
      expect(tester.takeException(), isNull, reason: '$id abriu com erro');
      expect(find.byKey(const Key('phone-back')), findsOneWidget, reason: id);
      await tester.tap(find.byKey(const Key('phone-back')));
      await settle(tester);
      expect(find.byKey(const Key('phone-screen')), findsOneWidget, reason: '$id volta ao celular');
    }
  });

  testWidgets('o Radar fica bloqueado com ??? até o nível 5 e abre a partir dele', (tester) async {
    await openPhone(tester, state(4));
    expect(find.text('???'), findsNWidgets(9), reason: 'os 13 acima do nível 1, menos Bancada, Chat, Fórum, Linhas e Instrumento');
    expect(find.text('RADAR'), findsNothing);
    await tester.tap(find.byKey(const Key('app-radar')));
    await settle(tester);
    expect(find.byKey(const Key('phone-back')), findsNothing, reason: 'bloqueado não abre');
    await closePhone(tester);
    final s = state(5)..setSetting('phone_seen_radar', true)..setSetting('phone_seen_instrument', true);
    await tester.pumpWidget(const SizedBox());
    await openPhone(tester, s);
    expect(find.text('RADAR'), findsOneWidget);
    await tester.tap(find.byKey(const Key('app-radar')));
    await settle(tester);
    expect(find.byKey(const Key('phone-back')), findsOneWidget);
  });

  testWidgets('a Visão espectral fecha o celular', (tester) async {
    await openPhone(tester, state(1));
    await tester.tap(find.byKey(const Key('app-vision')));
    await settle(tester);
    expect(find.byKey(const Key('phone-screen')), findsNothing);
  });

  testWidgets('o app novo se forma uma vez, o Familiar comenta e fica marcado como visto', (tester) async {
    final s = state(5);
    await openPhone(tester, s);
    expect(find.byKey(const Key('familiar-balloon')), findsOneWidget);
    expect(find.textContaining(data.mentor.phoneUnlock['radar']!), findsOneWidget);
    await tester.pump(phoneFormDuration);
    for (final id in ['radar', 'bench', 'chat', 'forum']) {
      expect(s.setting('phone_seen_$id'), isTrue, reason: id);
    }
    expect(s.setting('phone_seen_bestiary'), isFalse, reason: 'apps do nível 1 já nascem abertos');
    await closePhone(tester);
    await tester.tap(find.byKey(const Key('open')));
    await settle(tester);
    expect(find.byKey(const Key('familiar-balloon')), findsNothing);
  });

  testWidgets('a bolinha laranja aparece no Chat com mensagem não lida e some ao ler', (tester) async {
    final s = state(2);
    s.tickChat(1000, t, data.mentor);
    await openPhone(tester, s);
    expect(find.byKey(const Key('badge-chat')), findsOneWidget);
    expect(find.byKey(const Key('badge-bench')), findsNothing);
    s.markChatRead();
    await tester.pump();
    expect(find.byKey(const Key('badge-chat')), findsNothing);
  });

  testWidgets('no nível 1 o Chat bloqueado não tem bolinha nem alerta no botão', (tester) async {
    final s = state(1);
    s.tickChat(1000, t, data.mentor);
    expect(phoneHasAlert(s, data.phone), isFalse);
    await openPhone(tester, s);
    expect(find.byKey(const Key('badge-chat')), findsNothing);
  });

  testWidgets('a barra de status mostra a hora, a lua e o clima; sem a Rua viva esconde o clima e o Radar', (tester) async {
    await openPhone(tester, state(2));
    expect(find.text(phoneClock(t)), findsOneWidget);
    expect(find.text(moonPhaseNames[moonPhase(t)]!.toUpperCase()), findsOneWidget);
    expect(find.byKey(const Key('status-weather')), findsOneWidget);
    expect(find.text('CHUVA'), findsOneWidget);
    await closePhone(tester);
    streetLifeEnabled = false;
    addTearDown(() => streetLifeEnabled = true);
    await tester.tap(find.byKey(const Key('open')));
    await settle(tester);
    expect(find.text(phoneClock(t)), findsOneWidget);
    expect(find.byKey(const Key('status-weather')), findsNothing);
    expect(find.byKey(const Key('app-radar')), findsNothing);
  });

  testWidgets('um app abre mesmo se o botão que abriu o celular saiu da árvore (HUD reorganizado)', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final show = ValueNotifier(true);
    final s = state(10)..setSetting('phone_seen_radar', true);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ValueListenableBuilder<bool>(
          valueListenable: show,
          builder: (_, on, _) => on
              ? Builder(
                  builder: (context) => TextButton(
                    key: const Key('open'),
                    onPressed: () => showPhoneMenu(
                      context,
                      state: s,
                      data: data,
                      settings: () => const PhoneScreen(title: 'Ajustes', child: SizedBox()),
                      radar: () => const PhoneScreen(title: 'Radar', child: SizedBox()),
                      nowUtc: () => t,
                      epochId: () => 1,
                    ),
                    child: const Text('abrir'),
                  ),
                )
              : const SizedBox(),
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('open')));
    await settle(tester);
    show.value = false; // o botão do HUD sai da árvore com o celular aberto
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('app-radar')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('app-radar')));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('phone-back')), findsOneWidget, reason: 'o Radar abriu por cima do celular');
  });
}
