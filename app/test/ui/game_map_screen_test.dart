import 'dart:ui' as ui;
import 'dart:math' as math;
import 'dart:async';
import 'dart:io';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/data/heading_source.dart';
import 'package:kenoma/player/conjurer_balance.dart';
import 'package:kenoma/ui/game/compass_button.dart';
import 'package:kenoma/ui/sprites/player_art.dart';
import 'package:kenoma/world/spawn_field.dart';
import 'package:kenoma/dev/debug_capture.dart';
import 'package:kenoma/dev/debug_commands.dart';
import 'package:kenoma/dev/debug_env.dart';
import 'package:kenoma/dev/debug_items.dart';
import 'package:kenoma/dev/dev_tools.dart';
import 'package:kenoma/world/layered_world.dart';
import 'package:kenoma/dev/gps_simulator.dart';
import 'package:kenoma/ui/game/game_map_game.dart';
import 'package:kenoma/core/behavior.dart';
import 'package:kenoma/ui/game/player_hud.dart';
import 'package:kenoma/ui/menu/circle_screen.dart';
import 'package:kenoma/ui/menu/phone_menu.dart';
import 'package:kenoma/ui/menu/profile_screen.dart';
import 'package:kenoma/ui/menu/sky_screen.dart';
import 'package:kenoma/ui/game/game_map_screen.dart';
import 'package:kenoma/ui/game/joystick.dart';
import 'package:kenoma/ui/ritual/ritual_screen.dart' show RitualScreen;
import 'package:kenoma/ui/tuning/tuning_screen.dart' show TuningScreen;
import 'package:kenoma/ui/game/loading_screen.dart';
import 'package:kenoma/world/location_access.dart';
import 'package:kenoma/save/save_store.dart';
import 'package:kenoma/world/places.dart';

import '../support/fake_position_source.dart';
import '../support/fixed_map_world.dart';
import '../support/fixtures.dart';

class _Bundle extends CachingAssetBundle {
  _Bundle(this.files);

  final Map<String, List<int>> files;

  @override
  Future<ByteData> load(String key) async {
    final data = files[key];
    if (data == null) throw FlutterError('Unable to load asset: "$key".');
    return ByteData.sublistView(Uint8List.fromList(data));
  }
}

/// Os pacotes de biomas de Campinas que alguma época lista (`epochs.json`).
final campinasPackFiles = {for (final e in loadEpochs().epochs) e.regionPacks['campinas']!.file};

Map<String, List<int>> realAssets() => {
      for (final f in ['epochs', 'biomes', 'balance', 'creatures', 'items', 'recipes', 'mentor', 'forum', 'rituals', 'clima']) 'assets/data/$f.json': File('assets/data/$f.json').readAsBytesSync(),
      // Os pacotes de biomas de Campinas de todas as épocas (o relógio do teste decide qual é lido), pelos nomes de epochs.json.
      for (final f in campinasPackFiles) 'assets/regions/$f': File('assets/regions/$f').readAsBytesSync(),
      'assets/regions/campinas_e0_vis.bin': File('assets/regions/campinas_e0_vis.bin').readAsBytesSync(),
      'assets/regions/campinas_e2_nowalk.bin': File('assets/regions/campinas_e2_nowalk.bin').readAsBytesSync(),
      'assets/regions/campinas_e9_relief.bin': File('assets/regions/campinas_e9_relief.bin').readAsBytesSync(),
    };

final gameWidget = find.byWidgetPredicate((w) => w is GameWidget);

/// O jogo do mapa, de dentro da árvore.
GameMapGame gameOf(WidgetTester tester) => tester.widget<GameWidget>(gameWidget).game! as GameMapGame;

class FakeHeading implements HeadingSource {
  final _c = StreamController<double>.broadcast();

  bool get listening => _c.hasListener;

  void emit(double deg) => _c.add(deg);

  @override
  Stream<double> get headings => _c.stream;
}

class Env {
  Env(this.tester, this.tools, this.gps, this.gateway);

  final WidgetTester tester;
  final DevTools tools;
  final FakeGps gps;
  final FakeGateway gateway;

  GameMapGame get game => gameOf(tester);
  SimulatedPositionSource get sim => tools.simulator;

  /// Anda o tempo do simulador e deixa a tela processar.
  Future<void> simulate(Duration d, {int frames = 6}) async {
    sim.advance(d);
    await settle(frames);
  }

  /// Anda [seconds] segundos em tempo real: uma leitura do simulador por segundo e 20 quadros de 50 ms.
  Future<void> live(int seconds, {void Function()? each}) async {
    for (var i = 0; i < seconds; i++) {
      sim.advance(const Duration(seconds: 1));
      for (var f = 0; f < 20; f++) {
        await tester.pump(const Duration(milliseconds: 50));
        each?.call();
      }
    }
  }

  /// Abre a folha do selo de modo (estado do GPS, troca de fonte, simulador e menu de debug).
  Future<void> openSeal() async {
    await tester.tap(find.byKey(const Key('mode-seal')));
    await settle(10);
  }

  Future<void> settle([int frames = 6]) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }
}

Future<Env> pumpGame(
  WidgetTester tester, {
  Size screen = const Size(1080, 2400),
  bool simulator = true,
  bool simRewards = true,
  FakeGateway? gateway,
  int? clockUtc,
  HeadingSource? heading,
  MemorySaveStore? store,
  bool realClock = false,
  String? weather = 'clear',
  void Function(DevTools tools)? beforeOpen,
  Map<String, List<int>> extraAssets = const {},
}) async {
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  resetArtLoading();
  final gps = FakeGps();
  final gw = gateway ?? FakeGateway(state: LocationPermissionState.granted);
  // Relógio, clima e identidade fixos (`support/fixed_map_world.dart`): o mundo do teste não depende da hora nem da carga.
  final tools = fixedDevTools(tester, realSource: gps, clockUtc: clockUtc, realClock: realClock, weather: weather);
  if (simulator) await tools.setUseSimulator(true);
  // Os testes de jogo andam com o simulador e conferem progresso: com a recompensa ligada. O padrão do app é desligada.
  tools.setSimRewards(simRewards);
  beforeOpen?.call(tools);
  await tester.pumpWidget(MaterialApp(home: GameMapScreen(tools: tools, gateway: gw, bundle: _Bundle({...realAssets(), ...extraAssets}), headingSource: heading, store: store ?? fixedSave())));
  for (var i = 0; i < 100 && find.text('Carregando mapa...').evaluate().isNotEmpty; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50)); // 0.26.4: o esmaecer da tela de carregamento anda
  }
  final env = Env(tester, tools, gps, gw);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
  });
  await env.settle(10);
  return env;
}

(double, double) cellOf(double lat, double lon) => latLonToTileFraction(lat, lon, biomeZoom);

void main() {
  group('com o simulador', () {
    testWidgets('o marcador aparece na posição do simulador, a câmera começa nele e a Aura vem do balance.json', (tester) async {
      final env = await pumpGame(tester);
      expect(env.game.avatar.hasPosition, isTrue);
      final (x, y) = cellOf(kUnicamp.$1, kUnicamp.$2);
      expect(env.game.avatar.x, closeTo(x, 0.5), reason: 'a posição filtrada é a primeira leitura');
      expect(env.game.avatar.y, closeTo(y, 0.5));
      expect(env.game.follow.followX, closeTo(env.game.avatar.x, 1e-6), reason: 'a primeira posição não desliza');
      expect(env.game.auraM, 10.0);
      expect(find.text('SIMULADOR'), findsOneWidget, reason: 'o selo de modo na barra');
      expect(find.textContaining('SEGUINDO'), findsNothing, reason: 'seguindo bem, o HUD não fala do GPS');
      await env.openSeal();
      expect(find.textContaining('Seguindo'), findsOneWidget);
      expect(find.textContaining('-22.8174'), findsOneWidget);
    });

    testWidgets('o joystick anda o Conjurador e a câmera o segue, deslizando atrás dele', (tester) async {
      final env = await pumpGame(tester);
      final startX = env.game.avatar.x;
      // Arrasta o joystick para a direita: leste.
      final c = tester.getCenter(find.byType(Joystick));
      final g = await tester.startGesture(c);
      await g.moveBy(const Offset(80, 0)); // além do raio de 70: satura em 1
      await tester.pump();
      expect(env.sim.joystickX, closeTo(1, 0.05));
      expect(env.sim.joystickY, closeTo(0, 0.05));
      await env.simulate(const Duration(seconds: 30), frames: 10);
      await g.up();
      expect(env.sim.joystickX, 0, reason: 'soltar o joystick volta a zero');
      await env.settle(200); // o marcador anda atrás das leituras, com cerca de 1 s de atraso
      final moved = env.game.avatar.x - startX;
      expect(moved, closeTo(30 * 1.4 / 17.6, 1.0), reason: '30 s a 1,4 m/s ≈ 2,4 células para o leste');
      expect(moved, greaterThan(1.5));
      await env.settle(60); // a câmera termina de deslizar
      expect(env.game.follow.followX, closeTo(env.game.avatar.x, 0.05));
    });

    testWidgets('joystick para cima anda para o norte (a latitude sobe, o y da célula cai)', (tester) async {
      final env = await pumpGame(tester);
      final startY = env.game.avatar.y;
      final g = await tester.startGesture(tester.getCenter(find.byType(Joystick)));
      await g.moveBy(const Offset(0, -80));
      await tester.pump();
      await env.simulate(const Duration(seconds: 20), frames: 10);
      await g.up();
      await env.settle(200);
      expect(env.game.avatar.y, lessThan(startY));
    });

    testWidgets('a velocidade vale: de bicicleta (6 m/s) o Conjurador anda mais de 4 vezes o andando', (tester) async {
      final walk = await pumpGame(tester);
      walk.sim.setJoystick(1, 0);
      final x0 = walk.game.avatar.x;
      await walk.simulate(const Duration(seconds: 40), frames: 10);
      await walk.settle(400);
      final walked = walk.game.avatar.x - x0;
      await tester.pumpWidget(const SizedBox.shrink());
      final bike = await pumpGame(tester);
      bike.sim.speedMps = SimSpeed.cycling.mps;
      bike.sim.setJoystick(1, 0);
      final x1 = bike.game.avatar.x;
      await bike.simulate(const Duration(seconds: 40), frames: 10);
      await bike.settle(400);
      final cycled = bike.game.avatar.x - x1;
      expect(cycled / walked, closeTo(6 / 1.4, 1.2));
    });

    testWidgets('teleporte: duas leituras no novo lugar e o marcador e a câmera pulam para lá, sem deslizar pelo mapa', (tester) async {
      final env = await pumpGame(tester);
      env.sim.teleport(kCentroCampinas.$1, kCentroCampinas.$2);
      await env.simulate(const Duration(seconds: 3), frames: 40); // uma leitura por segundo; a segunda confirma a mudança
      final (x, y) = cellOf(kCentroCampinas.$1, kCentroCampinas.$2);
      expect(env.game.avatar.x, closeTo(x, 0.5));
      expect(env.game.avatar.y, closeTo(y, 0.5));
      expect(env.game.follow.followX, closeTo(x, 0.5), reason: 'saltou: o centro está a ~10 km');
    });

    testWidgets('animação: parado gira o ciclo de parado; andando percorre os seis quadros de passo', (tester) async {
      final env = await pumpGame(tester);
      expect(env.game.avatar.moving, isFalse);
      expect(env.game.playerFrameIndex, lessThan(kPlayerIdleFrames));
      env.sim.setJoystick(1, 0);
      await env.live(6); // chega a andar
      expect(env.game.avatar.moving, isTrue);
      final seen = <int>{};
      await env.live(4, each: () => seen.add(env.game.playerFrameIndex));
      expect(seen, {for (var i = 0; i < kPlayerWalkFrames; i++) kPlayerIdleFrames + i}, reason: 'todos os quadros do passo, e nunca o de parado enquanto anda');
      env.sim.setJoystick(0, 0);
      await env.live(6); // as leituras param de andar e o marcador chega e para
      expect(env.game.avatar.moving, isFalse);
      final still = <int>{};
      await env.live(2, each: () => still.add(env.game.playerFrameIndex));
      expect(still, {for (var i = 0; i < kPlayerIdleFrames; i++) i}, reason: 'parado, só o ciclo de parado');
    });

    testWidgets('o sprite olha para o lado em que anda, e mantém o lado ao parar; com o mapa girado vale o lado na tela', (tester) async {
      final env = await pumpGame(tester);
      env.sim.setJoystick(1, 0); // leste
      await env.live(6);
      expect(env.game.facingLeft, isFalse);
      env.sim.setJoystick(-1, 0); // oeste
      await env.live(8);
      expect(env.game.facingLeft, isTrue);
      env.sim.setJoystick(0, 0);
      await env.live(6);
      expect(env.game.facingLeft, isTrue, reason: 'parado, continua olhando para onde andava');
      // Com o mapa girado 180°, andar para o leste é andar para a esquerda na tela.
      env.game.rotation.rotateBy(3.141592653589793);
      env.sim.setJoystick(1, 0);
      await env.live(8);
      expect(env.game.facingLeft, isTrue);
      env.game.rotation.goNorth();
      await env.live(8);
      expect(env.game.facingLeft, isFalse);
    });

    testWidgets('a câmera segue o marcador suavizado, não a leitura crua do GPS', (tester) async {
      final env = await pumpGame(tester);
      env.sim.setJoystick(1, 0);
      await env.live(10);
      final (latest, _) = env.game.avatar.latest!;
      expect(env.game.avatar.x, lessThan(latest), reason: 'o marcador está atrás da última leitura');
      expect(env.game.follow.followX, lessThanOrEqualTo(env.game.avatar.x + 0.05), reason: 'a câmera não passa do marcador');
    });

    testWidgets('os botões do simulador na folha do selo: velocidade e teleportes', (tester) async {
      final env = await pumpGame(tester);
      expect(find.textContaining('CORRENDO'), findsNothing, reason: 'as fichas não cobrem o mapa');
      await env.openSeal();
      await tester.tap(find.textContaining('CORRENDO'));
      await tester.pump();
      expect(env.sim.speedMps, 3.0);
      await tester.tap(find.text('TELEPORTE: CENTRO'));
      await env.settle(4);
      expect(env.sim.lat, kCentroCampinas.$1);
      await tester.tap(find.text('TELEPORTE: UNICAMP'));
      await env.settle(4);
      expect(env.sim.lat, kUnicamp.$1);
    });

    testWidgets('leitura com precisão pior que 50 m: sem marcador e o aviso de precisão ruim', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final gps = FakeGps();
      resetArtLoading();
      final tools = fixedDevTools(tester, realSource: gps);
      tools.simulator.accuracyM = 80;
      await tools.setUseSimulator(true);
      await tester.pumpWidget(MaterialApp(home: GameMapScreen(tools: tools, gateway: FakeGateway(state: LocationPermissionState.granted), bundle: _Bundle(realAssets()), store: fixedSave())));
      for (var i = 0; i < 100 && find.text('Carregando mapa...').evaluate().isNotEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 50)); // 0.26.4: o esmaecer da tela de carregamento anda
      }
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(gameOf(tester).avatar.hasPosition, isFalse);
      expect(find.textContaining('Precisão ruim ±80'), findsOneWidget);
      tools.simulator.accuracyM = 6;
      tools.simulator.advance(const Duration(seconds: 2));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(gameOf(tester).avatar.hasPosition, isTrue, reason: 'a precisão melhorou: o marcador aparece');
      expect(find.textContaining('Precisão ruim'), findsNothing, reason: 'seguindo: o aviso sai do HUD');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('HUD', () {
    testWidgets('0.23.2: na tela cheia o HUD sobe até o topo e a parte da esquerda termina antes do furo da câmera', (tester) async {
      // O moto g54: o Android declara 117 px de recorte na largura toda, mas o furo é só x 495 a 580.
      tester.view.padding = const FakeViewPadding(top: 117);
      tester.view.displayFeatures = const [ui.DisplayFeature(bounds: Rect.fromLTRB(495 / 2.625, 0, 580 / 2.625, 117 / 2.625), type: ui.DisplayFeatureType.cutout, state: ui.DisplayFeatureState.unknown)]; // em pixels lógicos, como o engine entrega
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetDisplayFeatures);
      await pumpGame(tester);
      final bar = tester.getRect(find.byKey(const Key('hud-bar')));
      expect(bar.top, lessThan(117 / 2.625), reason: 'sobe acima da faixa que o Android declara');
      const hole = Rect.fromLTRB(495 / 2.625, 0, 580 / 2.625, 117 / 2.625);
      for (final k in ['hud-clock', 'moon-hud', 'weather-glyph']) {
        final r = tester.getRect(find.byKey(Key(k)));
        expect(r.overlaps(hole), isFalse, reason: '$k fica fora do furo');
      }
      expect(tester.getRect(find.byType(GameWidget<GameMapGame>)).top, bar.bottom);
    });

    testWidgets('0.23.1: o mapa começa embaixo da barra do HUD e termina na borda de baixo; com a barra de status, nada passa por cima', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 63, bottom: 126); // 24 dp e 48 dp com dpr 2,625
      addTearDown(tester.view.resetPadding);
      await pumpGame(tester);
      final bar = tester.getRect(find.byKey(const Key('hud-bar')));
      final map = tester.getRect(find.byType(GameWidget<GameMapGame>));
      expect(map.top, bar.bottom, reason: 'o céu e o mapa começam embaixo da barra');
      expect(bar.top, greaterThanOrEqualTo(24), reason: 'a barra fica abaixo da barra de status (e do recorte da câmera)');
      expect(map.bottom, 2400 / 2.625 - 48, reason: 'nada embaixo da barra de navegação');
    });

    for (final dp in const [Size(360, 800), Size(412, 915), Size(480, 1000)]) {
      testWidgets('em ${dp.width.round()}×${dp.height.round()} dp, com simulador, bússola, Radar e viagem, nada do HUD cobre outra peça', (tester) async {
        final env = await pumpGame(tester, screen: dp * 2.625);
        env.game.worldView!.state.levelOverride = 5; // o Radar entra no HUD
        env.game.dragRotate(0.8); // fora do norte: a bússola aparece
        env.game.touchEnd();
        await tester.tap(find.byType(PhoneButton));
        await env.settle(10);
        await tester.tap(find.byKey(const Key('app-routes')));
        await env.settle(10);
        await tester.tap(find.byKey(const Key('travel-hud'))); // nova viagem
        await env.settle(4);
        await tester.tap(find.byKey(const Key('travel-pick-map'))); // volta ao mapa para tocar o destino
        await env.settle(10);
        final rects = <String, Rect>{
          'barra': tester.getRect(find.byKey(const Key('hud-bar'))),
          'bússola': tester.getRect(find.byType(CompassButton)),
          'faixa': tester.getRect(find.byKey(const Key('hud-strip'))),
          'atalho do Radar': tester.getRect(find.byKey(const Key('radar-shortcut'))),
          'retrato': tester.getRect(find.byKey(const Key('portrait-hud'))),
          'celular': tester.getRect(find.byType(PhoneButton)),
          'joystick': tester.getRect(find.byType(Joystick)),
        };
        expect(find.byKey(const Key('travel-chip')), findsOneWidget, reason: 'a viagem tem atalho na faixa');
        final names = rects.keys.toList();
        for (var i = 0; i < names.length; i++) {
          final a = rects[names[i]]!;
          expect(a.left >= 0 && a.top >= 0 && a.right <= dp.width && a.bottom <= dp.height, isTrue, reason: '${names[i]} fora da tela: $a');
          for (var j = i + 1; j < names.length; j++) {
            expect(a.intersect(rects[names[j]]!).isEmpty, isTrue, reason: '${names[i]} $a cobre ${names[j]} ${rects[names[j]]}');
          }
        }
      });
    }
  });

  group('câmera de jogo', () {
    testWidgets('arrastar gira o mapa em torno do Conjurador: a câmera não sai dele e o giro não volta', (tester) async {
      final env = await pumpGame(tester);
      final cam = env.game.follow.camera;
      final c = tester.getTopLeft(gameWidget) + env.game.screenCenter; // o centro do jogo, na tela (0.23.1: o mapa começa embaixo da barra)
      // O dedo desce pelo lado direito, a 120 px do Conjurador: um quarto de volta é descer 120 px (45°).
      await tester.dragFrom(c + const Offset(120, 0), const Offset(0, 120));
      await env.settle(2);
      expect(env.game.rotation.angle, closeTo(0.7853981633974483, 1e-6), reason: 'o mapa girou o mesmo ângulo que o dedo: 45° horário');
      expect(env.game.follow.camera.centerX, closeTo(cam.centerX, 0.05));
      expect(env.game.follow.camera.centerY, closeTo(cam.centerY, 0.05));
      final angle = env.game.rotation.angle;
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 50)); // 6 s depois de soltar
      }
      expect(env.game.rotation.angle, closeTo(angle, 1e-9), reason: 'o giro manual não volta sozinho');
      expect(env.game.follow.camera.centerX, closeTo(env.game.avatar.x, 0.05));
    });

    testWidgets('a pinça vai de 40 m a 80 m de largura de tela, com 50 m no padrão', (tester) async {
      final env = await pumpGame(tester);
      Future<void> pinch(double from, double to) async {
        final c = tester.getCenter(gameWidget);
        final a = await tester.startGesture(c.translate(0, -from), pointer: 1);
        final b = await tester.startGesture(c.translate(0, from), pointer: 2);
        for (var i = 1; i <= 10; i++) {
          final d = from + (to - from) * i / 10;
          await a.moveTo(c.translate(0, -d));
          await b.moveTo(c.translate(0, d));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await a.up();
        await b.up();
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(env.game.widthM, closeTo(50, 0.01));
      await pinch(60, 120);
      expect(env.game.widthM, 40, reason: 'abrir 2x passaria de 40 m: trava no mínimo');
      await pinch(100, 20);
      expect(env.game.widthM, 80, reason: 'fechar 5x passaria de 80 m: trava no máximo');
    });
  });

  group('rotação do mapa', () {
    // Um Eco de mentira a [east] e [south] células do Conjurador.
    WorldSpawn ecoAt(Env env, double east, double south) => WorldSpawn(
          uid: 7,
          kind: 'eco',
          entryId: 'soot.eco',
          quantity: 1,
          x: env.game.avatar.x + east,
          y: env.game.avatar.y + south,
          cellX: 0,
          cellY: 0,
          window: 0,
          level: 1,
        );

    testWidgets('tocar num Eco continua achando o Eco com o mapa girado', (tester) async {
      final env = await pumpGame(tester);
      final game = env.game;
      game.worldView!.spawns = [ecoAt(env, 1.5, -2.0)];
      for (final turn in [0.0, 0.8, 1.9, -2.6]) {
        game.follow.setRotation(turn);
        final (sx, sy) = game.follow.camera.cellToScreen(env.game.avatar.x + 1.5, env.game.avatar.y - 2.0, game.size.x, game.size.y);
        expect(game.spawnAt(Offset(sx, sy))?.uid, 7, reason: 'giro $turn: tocando onde o Eco aparece');
        expect(game.spawnAt(Offset(sx + 200, sy)), isNull, reason: 'longe do Eco não acha nada');
      }
    });

    testWidgets('com o mapa girado o Eco aparece onde a rotação o põe, e não onde estaria sem girar', (tester) async {
      final env = await pumpGame(tester);
      final game = env.game;
      game.worldView!.spawns = [ecoAt(env, 0, -2.0)]; // 2 células ao norte
      game.follow.setRotation(0);
      final (ux, uy) = game.follow.camera.cellToScreen(game.avatar.x, game.avatar.y - 2, game.size.x, game.size.y);
      game.follow.setRotation(1.5707963267948966); // 90° horário: o norte vai para a direita
      final (rx, ry) = game.follow.camera.cellToScreen(game.avatar.x, game.avatar.y - 2, game.size.x, game.size.y);
      expect(rx, greaterThan(ux + 10));
      expect(game.spawnAt(Offset(ux, uy)), isNull, reason: 'onde ele estaria sem girar já não é o Eco');
      expect(game.spawnAt(Offset(rx, ry))?.uid, 7);
    });

    testWidgets('com o norte para cima não há bússola; arrastar faz a bússola aparecer, e tocar nela volta ao norte', (tester) async {
      final env = await pumpGame(tester);
      expect(find.byType(CompassButton), findsNothing);
      env.game.dragRotate(0.5);
      env.game.dragRotate(0.5);
      env.game.touchEnd();
      await env.settle(2);
      expect(env.game.rotation.angle, closeTo(1.0, 1e-6));
      expect(find.byType(CompassButton), findsOneWidget);
      await tester.tap(find.byType(CompassButton));
      await tester.pump(const Duration(milliseconds: 400)); // o duplo toque espera para ter certeza
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(env.game.rotation.angle, 0);
      expect(find.byType(CompassButton), findsNothing, reason: 'norte para cima: a bússola some');
    });

    testWidgets('duplo toque na bússola liga o seguir direção: o mapa gira com a bússola do celular, com o norte verdadeiro', (tester) async {
      final heading = FakeHeading();
      final env = await pumpGame(tester, heading: heading);
      env.game.dragRotate(1.0);
      env.game.touchEnd();
      await env.settle(2);
      expect(env.game.rotation.followHeading, isFalse);
      expect(heading.listening, isFalse, reason: 'a bússola do celular só liga no seguir direção');

      final compass = find.byType(CompassButton);
      await tester.tap(compass);
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tap(compass);
      await tester.pump(const Duration(milliseconds: 40));
      expect(env.game.rotation.followHeading, isTrue);
      expect(heading.listening, isTrue);

      heading.emit(90); // magnético; a declinação de Campinas (-21°) leva ao norte verdadeiro 69°
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      final trueHeading = 90 + env.game.declinationDeg;
      expect(env.game.declinationDeg, lessThan(0));
      expect(env.game.rotation.angle, closeTo(-trueHeading * 3.141592653589793 / 180, 0.01));

      await tester.tap(compass);
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tap(compass);
      await tester.pump(const Duration(milliseconds: 40));
      expect(env.game.rotation.followHeading, isFalse);
      expect(heading.listening, isFalse, reason: 'desligou: para de ler a bússola');
    });

    testWidgets('a pinça só dá zoom: não gira o mapa', (tester) async {
      final env = await pumpGame(tester);
      env.game.gestureStart();
      env.game.pinch(1.2);
      env.game.touchEnd();
      expect(env.game.rotation.angle, 0);
    });
  });

  group('GPS real: permissão com explicação curta', () {
    testWidgets('sem permissão: explica antes, e só depois do "Continuar" pede ao sistema; concedida, liga o GPS', (tester) async {
      final gw = FakeGateway();
      final env = await pumpGame(tester, simulator: false, gateway: gw);
      expect(find.text('Localização'), findsOneWidget);
      expect(find.textContaining('só com o app aberto'), findsOneWidget);
      expect(gw.requests, 0, reason: 'o diálogo do sistema só vem depois da explicação');
      expect(env.gps.started, isFalse);
      await tester.tap(find.text('CONTINUAR'));
      await env.settle(6);
      expect(gw.requests, 1);
      expect(env.gps.started, isTrue);
      env.gps.emit(-22.8174, -47.0697, acc: 8);
      await env.settle(4);
      expect(env.game.avatar.hasPosition, isTrue);
      expect(find.text('GPS REAL'), findsOneWidget);
    });

    testWidgets('já concedida: não explica nem pede, e liga o GPS direto', (tester) async {
      final env = await pumpGame(tester, simulator: false);
      expect(find.text('Localização'), findsNothing);
      expect(env.gateway.requests, 0);
      expect(env.gps.started, isTrue);
    });

    testWidgets('"Agora não": mostra o que houve e dá o botão de tentar de novo, que explica de novo', (tester) async {
      final gw = FakeGateway();
      final env = await pumpGame(tester, simulator: false, gateway: gw);
      await tester.tap(find.text('AGORA NÃO'));
      await env.settle(6);
      expect(find.text('Sem localização'), findsOneWidget);
      expect(env.gps.started, isFalse);
      expect(gw.requests, 0);
      await tester.tap(find.text('TENTAR DE NOVO'));
      await env.settle(6);
      expect(find.text('Localização'), findsOneWidget, reason: 'explica de novo');
      await tester.tap(find.text('CONTINUAR'));
      await env.settle(6);
      expect(env.gps.started, isTrue);
      expect(find.text('Sem localização'), findsNothing);
    });

    testWidgets('negada para sempre: leva aos ajustes do aparelho', (tester) async {
      final gw = FakeGateway(state: LocationPermissionState.deniedForever);
      final env = await pumpGame(tester, simulator: false, gateway: gw);
      expect(find.text('Localização'), findsNothing, reason: 'não adianta explicar: o sistema nem abriria o diálogo');
      expect(find.text('Sem localização'), findsOneWidget);
      expect(find.textContaining('ajustes'), findsWidgets);
      await tester.tap(find.text('ABRIR AJUSTES'));
      await env.settle(2);
      expect(gw.appSettings, 1);
      expect(env.gps.started, isFalse);
    });

    testWidgets('GPS do aparelho desligado: leva às configurações de localização', (tester) async {
      final gw = FakeGateway(service: false);
      final env = await pumpGame(tester, simulator: false, gateway: gw);
      expect(find.text('Sem localização'), findsOneWidget);
      await tester.tap(find.text('LIGAR GPS'));
      await env.settle(2);
      expect(gw.locationSettings, 1);
    });

    testWidgets('sem permissão dá para usar o simulador no lugar, sem mudar mais nada', (tester) async {
      final gw = FakeGateway(state: LocationPermissionState.deniedForever);
      final env = await pumpGame(tester, simulator: false, gateway: gw);
      await tester.tap(find.text('USAR SIMULADOR'));
      await env.settle(10);
      expect(env.tools.useSimulator, isTrue);
      expect(find.text('Sem localização'), findsNothing);
      expect(env.game.avatar.hasPosition, isTrue);
      expect(find.text('SIMULADOR'), findsOneWidget);
    });

    testWidgets('o app vai para segundo plano: a fonte para; volta ao primeiro plano: liga de novo', (tester) async {
      final env = await pumpGame(tester, simulator: false);
      expect(env.gps.started, isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await env.settle(4);
      expect(env.gps.started, isFalse, reason: 'só com o app aberto');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await env.settle(6);
      expect(env.gps.started, isTrue);
    });
  });

  group('trocar de fonte com o mapa aberto', () {
    testWidgets('o botão GPS REAL / SIMULADOR troca a fonte, o marcador recomeça e os controles do simulador aparecem', (tester) async {
      final env = await pumpGame(tester, simulator: false);
      expect(find.byType(Joystick), findsNothing, reason: 'sem simulador, sem joystick');
      env.gps.emit(-22.9056, -47.0608);
      await env.settle(4);
      final (gx, _) = cellOf(-22.9056, -47.0608);
      expect(env.game.avatar.x, closeTo(gx, 0.5));
      await tester.tap(find.text('GPS REAL'));
      await env.settle(10);
      await tester.tap(find.text('USAR SIMULADOR'));
      await env.settle(10);
      expect(env.tools.useSimulator, isTrue, reason: 'useSimulator depois do toque');
      expect(find.byType(Joystick), findsOneWidget);
      final (sx, _) = cellOf(kUnicamp.$1, kUnicamp.$2);
      expect(env.game.avatar.x, closeTo(sx, 0.5), reason: 'agora o marcador está no simulador, não no GPS');
      expect(env.gps.started, isFalse);
      await tester.tap(find.text('SIMULADOR'));
      await env.settle(10);
      await tester.tap(find.text('USAR GPS REAL'));
      await env.settle(10);
      expect(env.tools.useSimulator, isFalse);
      expect(env.gps.started, isTrue);
      expect(find.byType(Joystick), findsNothing);
    });
  });

  group('relógio UTC e mundo desatualizado', () {
    testWidgets('com o relógio sobreposto o painel avisa, e o mapa carrega a época desse instante', (tester) async {
      final inEpoch = DateTime.utc(2026, 10, 15).millisecondsSinceEpoch ~/ 1000;
      final env = await pumpGame(tester, clockUtc: inEpoch);
      expect(find.textContaining('Relógio UTC 2026-10-15'), findsOneWidget);
      expect(find.textContaining('(override)'), findsOneWidget);
      expect(find.text('Mundo desatualizado'), findsNothing);
      expect(env.tools.clock.overridden, isTrue);
    });

    testWidgets('0.25.2: em modo de desenvolvimento o relógio anos à frente não marca o mundo como desatualizado', (tester) async {
      final after = DateTime.utc(2035, 1, 1).millisecondsSinceEpoch ~/ 1000;
      await pumpGame(tester, clockUtc: after);
      expect(find.textContaining('Mundo desatualizado'), findsNothing);
      expect(find.byType(Joystick), findsOneWidget, reason: 'o mapa funciona mesmo assim');
    });

    testWidgets('o mundo do teste é fixo: relógio, clima, player_id e grupo', (tester) async {
      final env = await pumpGame(tester);
      final st = env.game.worldView!.state;
      expect(env.tools.clock.nowUtc, inInclusiveRange(kTestUtc, kTestUtc + 60));
      expect(env.game.climateShown().id, 'clear');
      expect(env.game.climateShown().windForce, 0);
      expect(st.founder!.playerId, kTestPlayerId);
      expect(st.groupCode, kTestGroup);
    });

    testWidgets('0.26.4: a tela de carregamento só sai depois de o mapa desenhar dois quadros', (tester) async {
      final env = await pumpGame(tester);
      expect(find.byType(KenomaLoading), findsNothing);
      expect(env.game.framesRendered, greaterThanOrEqualTo(2));
    });

    testWidgets('0.26.4: o mapa guarda a célula em que está no save deste aparelho', (tester) async {
      final env = await pumpGame(tester);
      await env.live(3);
      final st = env.game.worldView!.state;
      final (x, y) = latLonToTile(env.game.playerLat, env.game.playerLon, biomeZoom);
      expect(st.lastMapCell, (x, y));
    });

    testWidgets('0.26.5: o teleporte do celular.sh (sim on; tp) leva o jogador a São Paulo, grava a célula e carrega a região', (tester) async {
      // Começa no GPS real, com o tempo das leituras em milissegundos desde 1970 (o do aparelho). O simulador conta do 0: sem
      // zerar o filtro na troca, toda leitura dele era recusada como fora de ordem e o teleporte não movia ninguém.
      final env = await pumpGame(tester, simulator: false, extraAssets: {
        for (final f in Directory('assets/regions').listSync().whereType<File>().where((f) => f.path.contains('sao_paulo_'))) 'assets/regions/${f.uri.pathSegments.last}': f.readAsBytesSync(),
      });
      const t0 = 1795000000000;
      for (var i = 0; i < 3; i++) {
        env.gps.emit(kUnicamp.$1, kUnicamp.$2, t: t0 + i * 1000);
        await env.settle(4);
      }
      expect(env.game.playerLat, closeTo(kUnicamp.$1, 1e-3));
      const sp = (-23.5505, -46.6333);
      final reg = buildDefaultRegistry(DebugEnv(tools: env.tools, capture: CaptureDebug(), saveStore: MemorySaveStore()));
      final out = await runDebugCommands('sim on; tp ${sp.$1},${sp.$2}', reg);
      expect(out, ['ok pos.simulator: ok', 'ok pos.teleport: Simulador em ${sp.$1},${sp.$2}']);
      for (var i = 0; i < 40 && !(env.game.worldView!.field.map.pack as LayeredWorld).hasRegion('sao_paulo'); i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await env.live(1);
      }
      expect(env.game.playerLat, closeTo(sp.$1, 1e-3), reason: 'o jogador está em São Paulo');
      expect(env.game.playerLon, closeTo(sp.$2, 1e-3));
      expect(env.game.avatar.hasPosition, isTrue);
      final (x, y) = cellOf(sp.$1, sp.$2);
      expect((env.game.avatar.x - x).abs() + (env.game.avatar.y - y).abs(), lessThan(1), reason: 'o marcador saltou junto');
      expect(env.game.worldView!.state.lastMapCell, latLonToTile(sp.$1, sp.$2, biomeZoom), reason: 'a célula salva mudou');
      expect((env.game.worldView!.field.map.pack as LayeredWorld).hasRegion('sao_paulo'), isTrue, reason: 'a menos de 40 km, São Paulo entra');
    });

    testWidgets('sem override o painel não fala do relógio', (tester) async {
      await pumpGame(tester, realClock: true);
      expect(find.textContaining('Relógio UTC'), findsNothing);
    });
  });

  group('erros e saída', () {
    testWidgets('pacote do mapa adulterado: erro claro, sem derrubar o app', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final files = realAssets();
      // Adultera o pacote de todas as épocas: vale com qualquer relógio, antes e depois do começo da 11 e da 12.
      for (final k in [for (final f in campinasPackFiles) 'assets/regions/$f']) {
        files[k] = Uint8List.fromList(files[k]!)..[3000] ^= 0xff;
      }
      resetArtLoading();
      final tools = fixedDevTools(tester, realSource: FakeGps());
      await tester.pumpWidget(MaterialApp(home: GameMapScreen(tools: tools, gateway: FakeGateway(), bundle: _Bundle(files), store: fixedSave())));
      for (var i = 0; i < 100 && find.text('Carregando mapa...').evaluate().isNotEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 50)); // 0.26.4: o esmaecer da tela de carregamento anda
      }
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Mapa indisponível'), findsOneWidget);
      expect(find.textContaining('SHA-256 esperado'), findsOneWidget);
      expect(find.text('VOLTAR'), findsOneWidget);
    });

    testWidgets('o menu de debug, atrás do selo de modo, volta ao menu e para a fonte de posição', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      resetArtLoading();
      final tools = fixedDevTools(tester, realSource: FakeGps());
      await tools.setUseSimulator(true);
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => GameMapScreen(tools: tools, gateway: FakeGateway(state: LocationPermissionState.granted), bundle: _Bundle(realAssets()), store: fixedSave()))),
            child: const Text('abrir'),
          ),
        ),
      ));
      await tester.tap(find.text('abrir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      for (var i = 0; i < 100 && find.text('Carregando mapa...').evaluate().isNotEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const Key('mode-seal')));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50)); // o mapa anima sempre: sem pumpAndSettle aqui
      }
      await tester.tap(find.byKey(const Key('open-debug-menu')));
      await tester.pumpAndSettle();
      expect(find.text('abrir'), findsOneWidget);
      // A fonte compartilhada parou: nenhuma leitura chega depois de sair.
      var got = 0;
      tools.source.fixes.listen((_) => got++);
      tools.simulator.advance(const Duration(seconds: 5));
      await tester.pump();
      expect(got, 0);
    });
  });

  group('0.27.0: etapas altas no mapa (mundo fixo)', () {
    Offset at(WidgetTester tester, Env env, WorldSpawn s) => tester.getTopLeft(gameWidget) + env.game.spawnScreen(s);

    testWidgets('o Arquétipo à vista: tocar não abre sintonia nem ritual, marca visto no Bestiário e solta a dica da família', (tester) async {
      final env = await pumpGame(tester);
      final st = env.game.worldView!.state;
      expect(env.tools.forceArchetypeHere!('shade'), contains('Gloamhusk'));
      await env.live(1);
      final a = env.game.worldView!.spawns.singleWhere((s) => s.entryId == 'shade.archetype');
      expect(st.bestiary['shade.archetype']?.seen ?? false, isFalse, reason: 'à vista não conta: só o toque');
      expect(env.game.worldView!.allEcos.any((s) => s.uid == a.uid), isFalse, reason: 'fora do Radar e do encontro');
      await tester.tapAt(at(tester, env, a));
      await env.settle(6);
      expect(find.byType(TuningScreen), findsNothing);
      expect(find.byType(RitualScreen), findsNothing);
      expect(st.bestiary['shade.archetype']?.seen, isTrue);
      expect(st.hasCaptured('shade.archetype'), isFalse);
      expect(st.story.count('archetype_seen_shade'), 1);
      expect(env.game.worldView!.spawns.any((s) => s.uid == a.uid), isFalse, reason: 'some depois do toque');
      await env.live(2);
      expect(env.game.worldView!.spawns.any((s) => s.entryId == 'shade.archetype'), isFalse, reason: 'não volta');
    });

    testWidgets('a Entidade solta (do nível do ritual em diante) só se prende por ritual: o toque abre o ritual dela', (tester) async {
      final env = await pumpGame(tester);
      final st = env.game.worldView!.state..levelOverride = 10;
      expect(env.tools.forceMajorHere!('soot'), contains('Slagthroat'));
      await env.live(1);
      final m = env.game.worldView!.spawns.singleWhere((s) => s.entryId == 'soot.major');
      expect(m.level, 25);
      expect(st.bestiary['soot.major']?.seen, isTrue, reason: 'à vista, como os outros');
      expect(st.story.count('major_seen_soot'), 1, reason: 'a dica do mentor da primeira Entidade');
      await tester.tapAt(at(tester, env, m));
      await env.settle(10);
      expect(find.byType(TuningScreen), findsNothing);
      expect(find.byType(RitualScreen), findsOneWidget);
    });

    testWidgets('o rumor forçado aparece no Fórum, com o bairro e a faixa de hora, antes da Entidade', (tester) async {
      final env = await pumpGame(tester, extraAssets: {'assets/data/mapa.json': File('assets/data/mapa.json').readAsBytesSync()}); // os bairros
      env.game.worldView!.state.levelOverride = 10; // o Fórum abre no nível 2
      expect(env.tools.forceRumorHere!('wisp'), contains('Tallowshrine'));
      await env.live(1);
      expect(env.game.worldView!.spawns.any((s) => s.entryId == 'wisp.major'), isFalse, reason: 'o rumor vem antes dela');
      await tester.tap(find.byType(PhoneButton));
      await env.settle(10);
      await tester.tap(find.text('FÓRUM'));
      await env.settle(20);
      final post = find.byKey(const Key('forum-rumor-0'));
      expect(post, findsOneWidget);
      final text = tester.widgetList<Text>(find.descendant(of: post, matching: find.byType(Text))).map((t) => t.data ?? '').join(' ');
      expect(text, allOf(contains('entre '), contains('cera'), isNot(contains('{'))));
      expect(text, contains('Cidade Universitária'), reason: 'o bairro mais perto da Unicamp');
    });
  });

  group('progressão na interface', () {
    /// Leva o Conjurador para ~4 m de um Eco real e devolve o Eco.
    Future<WorldSpawn> goToEco(Env env) async {
      final field = env.game.worldView!.field;
      final eco = field
          .around(lat: kUnicamp.$1, lon: kUnicamp.$2, tUtc: env.tools.clock.nowUtc, radiusM: 300, playerLevel: 1)
          // O oculto só aparece revelado pelo Radar.
          .firstWhere((s) => s.isEco && s.behavior != EcoBehavior.hidden);
      final (la, lo) = tileFractionToLatLon(eco.x + 0.2, eco.y + 0.2, biomeZoom);
      env.sim.teleport(la, lo);
      await env.simulate(const Duration(seconds: 3), frames: 40);
      return eco;
    }

    // Na tela: o ponto do jogo mais o canto do mapa (0.23.1: o mapa começa embaixo da barra do HUD).
    // Onde o Eco está desenhado (com vento, o Eco leve sai do lugar): o mesmo ponto que o toque do jogo usa.
    Offset screenOf(WidgetTester tester, Env env, WorldSpawn s) => tester.getTopLeft(gameWidget) + env.game.spawnScreen(s);

    testWidgets('o botão do celular abre o menu: apps do nível 1 abertos, o resto bloqueado', (tester) async {
      final env = await pumpGame(tester);
      expect(find.byType(PhoneButton), findsOneWidget);
      await tester.tap(find.byType(PhoneButton));
      await env.settle(10);
      for (final label in ['BOLSA', 'CÍRCULO', 'BESTIÁRIO', 'PERFIL']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('BANCADA'), findsNothing, reason: 'nível 2');
      expect(find.text('???'), findsNWidgets(14), reason: 'todos os apps que pedem do nível 2 em diante');
      await tester.tap(find.text('CÍRCULO'));
      await env.settle(20);
      expect(find.byType(CircleScreen), findsOneWidget);
    });

    testWidgets('tocar no retrato abre o Perfil', (tester) async {
      final env = await pumpGame(tester);
      await tester.tap(find.byKey(const Key('portrait-hud')));
      await env.settle(20);
      expect(find.byType(ProfileScreen), findsOneWidget);
    });

    testWidgets('o retrato mostra o nível e a barra de XP sobe com o XP', (tester) async {
      final env = await pumpGame(tester);
      final state = env.game.worldView!.state;
      expect(find.text('NV 1'), findsOneWidget);
      expect(find.byType(PortraitHud), findsOneWidget);
      double bar() => tester.getSize(find.descendant(of: find.byKey(const Key('xp-bar')), matching: find.byType(Container)).last).width;
      final before = bar();
      state.gainXp(10, env.tools.clock.nowUtc); // com o descanso, 20 de XP rumo aos 60 do nível 2
      await env.settle(2);
      expect(bar(), greaterThan(before));
      state.gainXp(100, env.tools.clock.nowUtc);
      await env.settle(2);
      expect(find.text('NV 2'), findsNothing, reason: '10 + 100, dobrados, passam do nível 2');
      expect(find.text('NV 3'), findsOneWidget);
    });

    testWidgets('toque longo num Eco dentro da Aura prende o sinal, aparece a ficha, e outro toque longo solta', (tester) async {
      final env = await pumpGame(tester);
      final eco = await goToEco(env);
      final state = env.game.worldView!.state;
      expect(state.markOf(eco.uid), isNull);
      await tester.longPressAt(screenOf(tester, env, eco));
      await env.settle(4);
      expect(state.markOf(eco.uid), isNotNull);
      expect(find.byKey(Key('mark-${eco.uid}')), findsOneWidget);
      expect(env.game.rotation.angle, 0, reason: 'o toque longo não gira o mapa');
      await tester.longPressAt(screenOf(tester, env, eco));
      await env.settle(4);
      expect(state.markOf(eco.uid), isNull);
      expect(find.byKey(Key('mark-${eco.uid}')), findsNothing);
    });

    testWidgets('arrastar a partir de um Eco gira o mapa e não marca nem abre o encontro', (tester) async {
      final env = await pumpGame(tester);
      final eco = await goToEco(env);
      final state = env.game.worldView!.state;
      final g = await tester.startGesture(screenOf(tester, env, eco));
      await g.moveBy(const Offset(60, 0));
      await g.moveBy(const Offset(0, 100)); // já longe do Conjurador: o dedo gira o mapa
      await g.up();
      await env.settle(4);
      expect(env.game.rotation.angle, isNot(0));
      expect(state.markOf(eco.uid), isNull);
      expect(find.text('SINTONIZAR'), findsNothing);
    });

    testWidgets('segurar sem soltar e depois arrastar não vira toque longo', (tester) async {
      final env = await pumpGame(tester);
      final eco = await goToEco(env);
      final g = await tester.startGesture(screenOf(tester, env, eco));
      await tester.pump(const Duration(milliseconds: 200));
      await g.moveBy(const Offset(60, 0)); // passa do limiar antes dos 500 ms
      await g.moveBy(const Offset(0, 100));
      await tester.pump(const Duration(milliseconds: 600));
      await g.up();
      await env.settle(4);
      expect(env.game.worldView!.state.markOf(eco.uid), isNull);
      expect(env.game.rotation.angle, isNot(0));
    });

    testWidgets('toque longo em Eco fora do alcance de toque não marca e diz a distância', (tester) async {
      // O toque longo marca até o alcance de toque (30 m), não só na Aura (10 m). Com o player_id fixo do pumpGame o Eco
      // escolhido é sempre o mesmo; o Conjurador vai para fora do alcance dele.
      final env = await pumpGame(tester);
      final target = await goToEco(env);
      // O Conjurador vai para 38 m ao norte do Eco: fora do alcance de toque (30 m), e o Eco ainda na tela, embaixo. O filtro
      // de posição só aceita o salto depois de uns 6 s; 12 s de tempo falso bastam com folga.
      final (la, lo) = tileFractionToLatLon(target.x, target.y, biomeZoom);
      env.sim.teleport(la + 38 / 111320, lo);
      for (var i = 0; i < 4; i++) {
        await env.simulate(const Duration(seconds: 3), frames: 40);
      }
      final w = env.game.worldView!;
      expect(w.spawns.any((s) => s.uid == target.uid), isTrue, reason: 'o Eco continua no mundo');
      expect(w.inTouchRange(target), isFalse, reason: 'a ${w.distanceM(target).round()} m');
      final at = screenOf(tester, env, target) - tester.getTopLeft(gameWidget);
      expect(at.dx > 0 && at.dy > 0 && at.dx < env.game.size.x && at.dy < env.game.size.y, isTrue, reason: 'na tela: $at');
      expect(env.game.spawnAt(at)?.uid, target.uid, reason: 'o toque cai nele, não num vizinho');
      await tester.longPressAt(screenOf(tester, env, target));
      await env.settle(4);
      expect(w.state.markOf(target.uid), isNull);
      expect(find.textContaining('Longe demais para prender o sinal'), findsOneWidget, reason: 'o aviso diz a distância');
    });
  });

  group('tráfego do Véu e luz do dia', () {
    // 2026-10-15 em Campinas: 08:00 local (11:00 UTC) é rush; 03:00 local (06:00 UTC) é madrugada, de noite.
    int utcOf(String iso) => DateTime.parse(iso).millisecondsSinceEpoch ~/ 1000;

    /// O máximo de fantasmas desenhados em [frames] quadros (um quadro só pode ser vazio).
    Future<int> peak(Env env, {int frames = 40}) async {
      var best = 0;
      for (var i = 0; i < frames; i++) {
        await env.settle(5);
        if (env.game.ghostsDrawn > best) best = env.game.ghostsDrawn;
      }
      return best;
    }

    testWidgets('no rush aparecem fantasmas, respeitando o teto, e o interruptor os apaga', (tester) async {
      final env = await pumpGame(tester, clockUtc: utcOf('2026-10-16T11:10:00Z'));
      final best = await peak(env);
      expect(best, greaterThan(0));
      expect(best, lessThanOrEqualTo(160));
      env.game.worldView!.state.setSetting('veil_traffic', false);
      await env.settle(4);
      expect(env.game.ghostsDrawn, 0);
    });

    testWidgets('de madrugada há bem menos fantasmas que no rush', (tester) async {
      final rush = await pumpGame(tester, clockUtc: utcOf('2026-10-16T11:10:00Z'));
      final busy = await peak(rush);
      await tester.pumpWidget(const SizedBox.shrink());
      final dead = await pumpGame(tester, clockUtc: utcOf('2026-10-16T06:10:00Z'));
      final quiet = await peak(dead);
      expect(busy, greaterThan(0));
      expect(quiet, lessThan(busy));
    });

    testWidgets('a luz do mapa segue o sol: noite fechada à 00:00 local, dia pleno ao meio-dia', (tester) async {
      final night = await pumpGame(tester, clockUtc: utcOf('2026-10-16T03:00:00Z'));
      await night.settle(130); // a luz é recalculada a cada 5 s
      expect(night.game.light.night, greaterThan(0.95));
      await tester.pumpWidget(const SizedBox.shrink());
      final noon = await pumpGame(tester, clockUtc: utcOf('2026-10-16T15:00:00Z'));
      await noon.settle(130);
      expect(noon.game.light.night, 0);
      expect(find.byKey(const Key('moon-hud')), findsOneWidget);
    });
  });

  group('rua viva no mapa', () {
    testWidgets('o Familiar anda ao lado do Conjurador e o acompanha quando ele anda', (tester) async {
      final env = await pumpGame(tester);
      expect(env.game.companion.hasPosition, isTrue);
      env.sim.setJoystick(1, 0);
      await env.live(8);
      final ax = env.game.avatar.x, ay = env.game.avatar.y;
      final d = ((env.game.companion.x - ax) * (env.game.companion.x - ax) + (env.game.companion.y - ay) * (env.game.companion.y - ay));
      expect(d, lessThan(1.0), reason: 'a menos de uma célula (~17 m) do avatar');
      expect(env.game.companion.y - ay, greaterThan(0), reason: 'andando a leste, ele vai pela direita: ao sul');
      env.sim.setJoystick(0, 0);
    });

    testWidgets('o clima forçado pelo debug aparece no HUD junto da lua e faz chover no mapa; sem chuva, nada cai', (tester) async {
      final env = await pumpGame(tester);
      expect(find.byKey(const Key('weather-label')), findsOneWidget);
      env.tools.force.set(weather: 'rain');
      await env.live(12); // o clima que se vê é atualizado a cada 10 s
      expect(find.text('CHUVA'), findsOneWidget);
      expect(env.game.rainCount, greaterThan(20));
      env.tools.force.set(weather: 'clear');
      await env.live(12);
      expect(find.text('CHUVA'), findsNothing);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(env.game.rainCount, 0);
    });

    testWidgets('a tempestade cobre a tela inteira, do topo aos cantos, girando o mapa 360° e com zoom de 40 e 80 m', (tester) async {
      final env = await pumpGame(tester);
      env.tools.force.set(weather: 'storm');
      await env.live(12);
      final g = env.game;
      for (final widthM in [40.0, 80.0]) {
        g.widthM = widthM;
        for (var turn = 0; turn < 8; turn++) {
          g.dragRotate(math.pi / 4); // oito passos de 45°: uma volta inteira
          const cols = 6, rows = 10;
          final hit = <int>{};
          for (var f = 0; f < 50; f++) {
            await tester.pump(const Duration(milliseconds: 50));
            for (final q in g.climatePositions) {
              if (q.dx < 0 || q.dy < 0 || q.dx >= g.size.x || q.dy >= g.size.y) continue;
              hit.add((q.dy / g.size.y * rows).floor() * cols + (q.dx / g.size.x * cols).floor());
            }
          }
          expect(hit.length, cols * rows, reason: 'faltou chuva em parte da tela com $widthM m e ${(turn + 1) * 45}°');
        }
      }
    });

    testWidgets('tocar no clima do HUD abre o Céu, com o efeito no spawn e o motivo do clima forçado', (tester) async {
      final env = await pumpGame(tester);
      env.tools.force.set(weather: 'storm');
      await env.live(11);
      expect(find.text('TEMPESTADE'), findsOneWidget);
      await tester.tap(find.byKey(const Key('weather-hud')));
      await env.settle(10);
      expect(find.byType(SkyScreen), findsOneWidget);
      expect(find.byKey(const Key('sky-now')), findsOneWidget);
      expect(find.textContaining('ELÉTRICOS MAIS COMUNS'), findsWidgets);
      expect(find.textContaining('FORÇADO NO MENU DE DEBUG'), findsWidgets, reason: 'o Céu diz por que o clima é esse');
      await tester.scrollUntilVisible(find.byKey(const Key('sky-moon')), 200);
      expect(find.byKey(const Key('sky-moon')), findsOneWidget);
    });

    testWidgets('o interruptor "chuva no mapa" apaga a chuva mesmo com o clima de chuva', (tester) async {
      final env = await pumpGame(tester);
      env.tools.force.set(weather: 'storm');
      await env.live(12);
      expect(env.game.rainCount, greaterThan(40));
      env.game.worldView!.state.setSetting('rain_fx', false);
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(env.game.rainCount, 0);
    });

    testWidgets('células visitadas: o caminho do simulador não conta', (tester) async {
      final env = await pumpGame(tester);
      await env.live(4);
      expect(env.game.worldView!.state.visitedCells, isEmpty, reason: 'o simulador não marca células visitadas');
    });

    /// Leva o Conjurador até um Eco real da área (a 300 m do Unicamp), para haver Ecos novos à vista.
    Future<void> goToSomeEco(Env env) async {
      final eco = env.game.worldView!.field
          .around(lat: kUnicamp.$1, lon: kUnicamp.$2, tUtc: env.tools.clock.nowUtc, radiusM: 300, playerLevel: 1)
          // O oculto só aparece revelado pelo Radar.
          .firstWhere((s) => s.isEco && s.behavior != EcoBehavior.hidden);
      final (la, lo) = tileFractionToLatLon(eco.x + 0.2, eco.y + 0.2, biomeZoom);
      env.sim.teleport(la, lo);
      await env.simulate(const Duration(seconds: 6), frames: 120);
    }

    testWidgets('um Eco Brilhante forçado pelo debug avisa com a mensagem e fica no bestiário como visto', (tester) async {
      final env = await pumpGame(tester, beforeOpen: (t) => t.force.set(shiny: true));
      if (env.tools.force.pendingEco) await goToSomeEco(env); // sem Eco à vista no começo: vai até um
      expect(env.tools.force.pendingEco, isFalse, reason: 'o pedido caiu no primeiro Eco novo');
      final seen = env.game.worldView!.state.bestiary.keys.where((k) => k.endsWith('@shiny'));
      expect(seen, isNotEmpty);
      expect(env.game.worldView!.state.story.count('shiny_seen'), 1);
      expect(env.tools.force.pendingEco, isFalse);
    });

    testWidgets('com o simulador sem recompensa (o padrão), o Eco Brilhante à vista não entra no bestiário', (tester) async {
      final env = await pumpGame(tester, simRewards: false, beforeOpen: (t) => t.force.set(shiny: true));
      expect(DevTools(realSource: FakeGps()).simRewards, isFalse, reason: 'desligado por padrão');
      if (env.tools.force.pendingEco) await goToSomeEco(env);
      expect(env.tools.force.pendingEco, isFalse);
      final st = env.game.worldView!.state;
      expect(st.bestiary.values.where((e) => e.seen), isEmpty);
      expect(st.progress.xp, 0);
    });

    testWidgets('um Eco oculto forçado não aparece no mapa até o pulso do Radar achar a distorção e o jogador chegar nela', (tester) async {
      final env = await pumpGame(tester, beforeOpen: (t) => t.force.set(behavior: EcoBehavior.hidden));
      final w = env.game.worldView!;
      if (env.tools.force.pendingEco) await goToSomeEco(env); // sem Eco à vista no começo: vai até um
      final hidden = w.allEcos.where((e) => e.behavior == EcoBehavior.hidden).toList();
      expect(hidden, isNotEmpty); // 0.25.2: com a época 12 vigente, o mundo do teste pode ter mais de um
      final target = hidden.first;
      expect(w.spawns.any((s) => s.uid == target.uid), isFalse, reason: 'oculto: fora do mapa e do rastreador');
      final (la, lo) = tileFractionToLatLon(target.x + 0.2, target.y + 0.2, biomeZoom);
      env.sim.teleport(la, lo);
      await env.simulate(const Duration(seconds: 6), frames: 120);
      // 0.24.5: o Eco forçado anda (o movimento da época 9) e o uid dele muda a cada rodada, então em 6 s ele às vezes se
      // afastava além do alcance da distorção e o teste falhava de vez em quando: chega de novo onde ele está agora.
      final now = w.allEcos.firstWhere((e) => e.uid == target.uid, orElse: () => target);
      final (la2, lo2) = tileFractionToLatLon(now.x, now.y, biomeZoom);
      env.sim.teleport(la2, lo2);
      await env.simulate(const Duration(seconds: 2), frames: 40);
      w.radar(env.tools.clock.nowUtc);
      // O pulso leva alguns quadros; com o estilo Completo (0.22.0) cada quadro de teste custa mais, e na 0.24.2 a camada do
      // ar (pássaros por cima dos telhados) também: espera até 150, que a suíte inteira ainda alcança com a máquina cheia.
      for (var i = 0; i < 150 && !w.spawns.any((s) => s.uid == target.uid); i++) {
        await env.settle(1);
      }
      expect(w.spawns.any((s) => s.uid == target.uid), isTrue, reason: 'em cima da distorção: virou Eco');
      expect(w.state.story.count('hidden_revealed'), greaterThan(0));
    });

    testWidgets('o Radar e o atalho dele no HUD só chegam no nível 5', (tester) async {
      final env = await pumpGame(tester);
      expect(find.byKey(const Key('radar-shortcut')), findsNothing, reason: 'antes do Radar, sem atalho (o atalho no nível 5 está no teste das zonas do HUD)');
      env.game.worldView!.state.levelOverride = 5;
      await tester.tap(find.byType(PhoneButton));
      await env.settle(10);
      expect(find.text('RADAR'), findsOneWidget);
    });

    testWidgets('escolher a escola troca a forma do Familiar no mapa na hora', (tester) async {
      final env = await pumpGame(tester);
      final state = env.game.worldView!.state;
      final before = env.game.familiarFrames;
      expect(before, hasLength(kPlayerIdleFrames));
      state.levelOverride = 3;
      expect(state.chooseSchool(School.shaman), isTrue);
      for (var i = 0; i < 20 && identical(env.game.familiarFrames, before); i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 50)); // 0.26.4: o esmaecer da tela de carregamento anda
      }
      expect(identical(env.game.familiarFrames, before), isFalse, reason: 'os quadros foram recarregados na forma da escola');
    });
  });
}
