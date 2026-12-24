import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/features.dart';
import 'data/geolocator_source.dart';
import 'dev/dev_tools.dart';
import 'dev/tuning_debug_menu.dart';
import 'net/signed_feed.dart';
import 'save/ksv_save_store.dart';
import 'ui/colors.dart';
import 'ui/craft/ui_art.dart' show UiArt;
import 'ui/game/base_map_gate.dart';
import 'ui/game/game_map_screen.dart';
import 'ui/settings/credits_screen.dart' show registerFontLicenses;
import 'ui/system_bars.dart';
import 'ui/prefs.dart';
import 'ui/menu/phone_shell.dart' show PhoneTransitions;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await applySystemBars(show: false); // tela cheia até o save dizer outra coisa (`kSystemBarsSetting`)
  registerFontLicenses();
  runApp(const KenomaApp());
  unawaited(UiArt.load()); // 0.26.0: o kit de interface (molduras e ícones) pronto para todas as telas
  // Opcional e silencioso: no máximo uma consulta por dia ao feed assinado; o resultado vale a partir da próxima abertura.
  unawaited(refreshSignedFeed(nowUtc: DateTime.now().millisecondsSinceEpoch ~/ 1000));
}

/// 0.26.2: o ícone abre direto no mapa: o splash do Android, a tela de carregamento do mapa (`KenomaLoading`) e o mapa. O
/// menu de debug fica por baixo na pilha (o "Menu de debug" do selo de modo volta a ele), com as mesmas ferramentas.
/// 1.0: na build dos amigos não há menu: só a porta do mapa e o jogo.
class KenomaApp extends StatefulWidget {
  const KenomaApp({super.key});

  @override
  State<KenomaApp> createState() => _KenomaAppState();
}

class _KenomaAppState extends State<KenomaApp> {
  late final DevTools _tools = _newTools();

  static DevTools _newTools() {
    final tools = DevTools(realSource: GeolocatorPositionSource());
    if (kOwnerBuild) unawaited(tools.detect());
    return tools;
  }

  Route<void> _menu() => MaterialPageRoute<void>(builder: (_) => TuningDebugMenu(devTools: _tools));

  Route<void> _game() => MaterialPageRoute<void>(
        builder: (_) => kOwnerBuild
            ? GameMapScreen(tools: _tools, openStore: KsvSaveStore.inDocuments)
            : BaseMapGate(builder: (bundle) => GameMapScreen(tools: _tools, bundle: bundle, openStore: KsvSaveStore.inDocuments)),
      );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kenoma',
      debugShowCheckedModeBanner: false,
      builder: (_, child) => PrefsScope(child: child!),
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kOutline,
        fontFamily: 'Silkscreen',
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: PhoneTransitions()}),
        colorScheme: const ColorScheme.dark(primary: kVeil, secondary: kSignal, surface: kOutline),
      ),
      onGenerateRoute: (_) => kOwnerBuild ? _menu() : _game(),
      onGenerateInitialRoutes: (_) => [if (kOwnerBuild) _menu(), _game()],
    );
  }
}
