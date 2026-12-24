/// 1.0: a porta de entrada da build dos amigos. Com o mapa de Campinas no APK ou já baixado, abre o jogo direto; sem ele, explica
/// e baixa quando o jogador pede (nunca sozinho: são dados móveis dele).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show AssetBundle, AssetManifest, rootBundle;

import '../../core/epochs.dart';
import '../../net/base_region.dart';
import '../../net/signed_feed.dart';
import '../colors.dart';
import '../craft/ui_art.dart' show UiArt;
import '../tuning/tuning_screen.dart' show PixelButton;
import '../tema.dart';
import 'loading_screen.dart';

class BaseMapGate extends StatefulWidget {
  const BaseMapGate({required this.builder, this.open = _openBase, super.key});

  /// O jogo, com os assets de onde o mapa vem.
  final Widget Function(AssetBundle bundle) builder;

  /// `null` se o mapa veio no APK.
  final Future<BaseRegion?> Function() open;

  static Future<BaseRegion?> _openBase() async {
    final epoch = EpochSchedule.fromJson(await loadEpochsJson()).select(DateTime.now().millisecondsSinceEpoch ~/ 1000).epoch;
    final file = 'assets/regions/${epoch.regionPacks[kBundledRegion]?.file}';
    if ((await AssetManifest.loadFromAssetBundle(rootBundle)).listAssets().contains(file)) return null;
    return BaseRegion(dir: await regionsDir(), epoch: epoch);
  }

  @override
  State<BaseMapGate> createState() => _BaseMapGateState();
}

class _BaseMapGateState extends State<BaseMapGate> {
  AssetBundle? _bundle;
  BaseRegion? _base;
  bool _busy = false;
  String? _said;

  @override
  void initState() {
    super.initState();
    UiArt.load().then((_) {
      if (mounted) setState(() {}); // o botão com a moldura do kit
    });
    _start();
  }

  Future<void> _start() async {
    final base = await widget.open();
    final ready = base == null || await base.ready();
    if (!mounted) return;
    setState(() {
      _base = base;
      if (ready) _bundle = base == null ? rootBundle : BaseRegionBundle(rootBundle, base.dir);
    });
  }

  Future<void> _download() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _said = null;
    });
    final out = await _base!.download();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (out == BaseDownload.ok) _bundle = BaseRegionBundle(rootBundle, _base!.dir);
      _said = switch (out) {
        BaseDownload.ok => null,
        BaseDownload.offline => 'O download parou. Confira a internet e o espaço livre e toque de novo: ele continua de onde estava.',
        BaseDownload.unavailable => 'O mapa desta versão ainda não está no ar. Tente mais tarde ou peça a versão nova a quem te mandou o jogo.',
        BaseDownload.broken => 'Um pedaço do mapa chegou com defeito e foi apagado. Toque de novo para baixar só ele.',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final bundle = _bundle, base = _base;
    if (bundle != null) return widget.builder(bundle);
    if (base == null) return const Scaffold(backgroundColor: kOutline, body: KenomaLoading(progress: AlwaysStoppedAnimation(0)));
    return Scaffold(
      backgroundColor: kOutline,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('KENOMA', style: TextStyle(fontSize: 36, color: kText, letterSpacing: 6)),
              const SizedBox(height: 28),
              ValueListenableBuilder<double>(
                valueListenable: base.progress,
                builder: (_, v, _) => SizedBox(width: 240, height: 60, child: CustomPaint(painter: SeamPainter(v, 0))),
              ),
              const SizedBox(height: 20),
              if (_busy)
                ValueListenableBuilder<double>(
                  valueListenable: base.progress,
                  builder: (_, v, _) => Text('Baixando o mapa: ${(v * 100).floor()}%', key: const Key('base-progress'), style: KTexto.corpo),
                )
              else ...[
                const Text('Falta o mapa de Campinas. São uns 15 MB, uma vez só. Depois disso o jogo funciona sem internet.', textAlign: TextAlign.center, style: KTexto.corpo),
                if (_said != null) ...[
                  const SizedBox(height: 16),
                  Text(_said!, key: const Key('base-said'), textAlign: TextAlign.center, style: KTexto.corpoPequeno.copyWith(color: kEssence)),
                ],
                const SizedBox(height: 24),
                PixelButton(key: const Key('base-download'), label: _said == null ? 'Baixar o mapa' : 'Tentar de novo', color: kSignal, onTap: _download),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
