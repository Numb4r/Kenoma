/// Ajustes (docs/fase0-spec.md, seção 9): só preferências. O grupo (código, QR e entrar noutro), tela e som, as permissões
/// opcionais, a região e os dados (época, versão e player_id, backup, recomeçar). O que é jogo (Patrulha, modo bolso,
/// viagem, Radar, clima) mora no app dele no celular.
library;


import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/plural.dart';
import '../../core/seed.dart';
import '../../data/game_data.dart';
import '../../net/region_manager.dart';
import '../../player/game_session.dart';
import '../../save/backup.dart';
import '../../save/backup_io.dart';
import '../../save/ksv1.dart';
import '../../story/local_notifier.dart';
import '../../story/notification_plan.dart';
import '../colors.dart';
import '../menu/screen_frame.dart';
import '../sound.dart';
import '../tuning/tuning_screen.dart' show PixelButton;
import 'connectivity_section.dart';
import 'credits_screen.dart';
import 'privacy_screen.dart';
import 'fresh_start_screen.dart';
import 'qr_scan_screen.dart';
import 'regions_section.dart';
import '../kit.dart';
import '../game_notice.dart';
import '../tema.dart';
import '../kit_controls.dart';
import 'comfort_section.dart';
import '../menu/phone_shell.dart' show phoneRoute;

/// Abre a câmera e devolve o código de grupo lido, ou `null`.
typedef GroupScanner = Future<String?> Function(BuildContext context);

Future<String?> scanGroupWithCamera(BuildContext context) => Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const QrScanScreen()));

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.session,
    required this.data,
    required this.nowUtc,
    required this.realNowUtc,
    required this.appVersion,
    required this.followHeading,
    required this.onFollowHeading,
    required this.onRestart,
    required this.notifier,
    this.io = const DeviceBackupIo(),
    this.scan = scanGroupWithCamera,
    this.regions,
    this.onFreshStart,
    super.key,
  });

  final GameSession session;
  final GameData data;

  /// O relógio do jogo (com o override do debug) e o real, em segundos UTC.
  final int Function() nowUtc;
  final int Function() realNowUtc;
  final String appVersion;

  /// O "seguir direção" de agora, e como ligar e desligar.
  final bool Function() followHeading;
  final void Function(bool on) onFollowHeading;

  /// Recomeça o mapa com o save que está em disco (depois de importar um backup ou trocar de grupo).
  final Future<void> Function() onRestart;
  final BackupIo io;
  final GroupScanner scan;

  /// Quem agenda as notificações locais no sistema.
  final Notifier notifier;

  /// Os pacotes baixáveis. `null` fora do mapa do jogo.
  final RegionManager? regions;

  /// Recomeçar do zero: apaga o progresso e reabre o jogo. `null`: o botão não aparece.
  final Future<void> Function()? onFreshStart;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  void _say(String text, NoticeKind kind) => showGameNotice(context, text, kind: kind);

  static String _date(int utc) {
    final t = DateTime.fromMillisecondsSinceEpoch(utc * 1000, isUtc: true).toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.day)}/${two(t.month)}/${t.year} ${two(t.hour)}:${two(t.minute)}';
  }

  Future<bool> _confirm(String title, String body, String yes, {Color color = kEssence}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => KitAlertDialog(
        backgroundColor: kPanel,
        shape: RoundedRectangleBorder(side: BorderSide(color: color, width: 3)),
        title: Text(title, style: TextStyle(color: color)),
        content: Text(body, style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)),
        actions: [
          KitButton(label: 'Cancelar', onTap: () => Navigator.of(context).pop(false), tone: kDim),
          KitButton(label: yes, onTap: () => Navigator.of(context).pop(true), tone: color),
        ],
      ),
    );
    return ok == true;
  }

  /// Entrar noutro grupo: digitando o código ou escaneando o QR, sempre com confirmação.
  Future<void> _joinGroup() async {
    final field = TextEditingController();
    String? error;
    final code = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => KitAlertDialog(
          backgroundColor: kPanel,
          shape: const RoundedRectangleBorder(side: BorderSide(color: kSignal, width: 3)),
          title: const Text('Entrar noutro grupo', style: TextStyle(color: kSignal)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            KitField(controller: field, autofocus: true, caps: TextCapitalization.characters, hint: 'XXXXX-XXXXX', error: error),
            const SizedBox(height: 12),
            PixelButton(
              label: 'Escanear QR',
              color: kVeil,
              onTap: () async {
                final scanned = await widget.scan(context);
                if (scanned == null) return;
                setLocal(() {
                  field.text = scanned;
                  error = null;
                });
              },
            ),
          ]),
          actions: [
            KitButton(label: 'Cancelar', onTap: () => Navigator.of(context).pop(), tone: kDim),
            KitButton(label: 'Entrar', onTap: () {
                if (!isValidGroupCode(field.text)) {
                  setLocal(() => error = 'Use de 6 a 20 letras e números');
                } else {
                  Navigator.of(context).pop(formatGroupCode(field.text));
                }
              }, tone: kSignal),
          ],
        ),
      ),
    );
    if (code == null || !mounted) return;
    final state = widget.session.state;
    if (normalizeSeedCode(code) == normalizeSeedCode(state.groupCode)) {
      _say('Você já está nesse grupo', NoticeKind.info);
      return;
    }
    final ok = await _confirm(
      'Trocar de grupo?',
      'Você passa a ver o mundo do grupo $code.\nO registro de coletas e as marcações são apagados.\nA coleção, o Círculo, a bolsa e o nível ficam.',
      'Trocar',
    );
    if (!ok || !mounted) return;
    state.changeGroup(code);
    await widget.session.flush();
    await widget.onRestart();
  }

  /// Liga ou desliga os avisos. Ligar pede a permissão na hora; se o jogador negar, o interruptor volta para desligado.
  Future<void> _setNotifications(bool on) async {
    final s = widget.session.state;
    if (!on) {
      s.setSetting('notifications', false);
      await widget.notifier.apply(const []);
      return;
    }
    final granted = await widget.notifier.requestPermission();
    if (!mounted) return;
    if (!granted) {
      _say('Sem a permissão do sistema não dá para avisar. Libere nas configurações do celular.', NoticeKind.alert);
      return;
    }
    s.setSetting('notifications', true);
    await widget.notifier.apply(planNotifications(enabled: true, nowUtc: widget.realNowUtc(), progress: s.progress, balance: s.balance));
  }

  Future<void> _export() async {
    final s = widget.session;
    await s.flush();
    try {
      await widget.io.share(exportBackup(s.state.toJson(widget.nowUtc())), backupFileName(widget.realNowUtc()));
    } catch (e) {
      if (mounted) _say('Não consegui exportar: $e', NoticeKind.alert);
    }
  }

  Future<void> _import() async {
    final bytes = await widget.io.pick();
    if (bytes == null || !mounted) return;
    final Map<String, dynamic> backup;
    try {
      backup = readBackup(bytes);
    } on SaveCorrupt catch (e) {
      _say('Esse arquivo não serve: ${e.reason}', NoticeKind.alert);
      return;
    }
    final p = previewBackup(backup);
    if (!mounted) return;
    final ok = await _confirm(
      'Substituir o jogo?',
      'Backup de ${_date(p.savedUtc)}\nNível ${p.level} · ${countText(p.creatures, 'criatura')}\nGrupo ${p.groupCode}${p.appVersion.isEmpty ? '' : ' · versão ${p.appVersion}'}\n\nO jogo que está no aparelho agora será substituído por este.',
      'Importar',
    );
    if (!ok || !mounted) return;
    await widget.session.flush();
    widget.session.dispose(); // nada do jogo antigo grava por cima do que vai entrar
    await restoreBackup(widget.session.store, backup);
    await widget.onRestart();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session.state;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final now = widget.nowUtc();
        final sel = widget.data.schedule.select(now);
        final id = s.founder?.playerId ?? '';
        return ScreenFrame(
          title: 'Ajustes',
          subtitle: 'Kenoma ${widget.appVersion}',
          children: [
            const SectionTitle('Grupo'),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: panelBox(),
              child: Column(children: [
                Text(s.groupCode, key: const Key('group-code'), style: const TextStyle(fontSize: 24, color: kText)),
                const SizedBox(height: 12),
                Container(
                  color: const Color(0xFFFFFFFF),
                  padding: const EdgeInsets.all(8),
                  child: QrImageView(data: groupQrPayload(s.groupCode), size: 168, backgroundColor: const Color(0xFFFFFFFF)),
                ),
                const SizedBox(height: 8),
                const Text('Quem escaneia este QR vê o mesmo mundo que você.', textAlign: TextAlign.center, style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
              ]),
            ),
            const SizedBox(height: 8),
            PixelButton(label: 'Entrar noutro grupo', color: kSignal, onTap: _joinGroup),
            ComfortSection(
              state: s,
              followHeading: widget.followHeading,
              onFollowHeading: (v) {
                widget.onFollowHeading(v);
                setState(() {});
              },
            ),
            const SectionTitle('Permissões'),
            KitSwitchTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Avisos no celular', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14)),
              subtitle: const Text('Diárias renovadas e descanso cheio, às 9 h. Desligado por padrão', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
              value: s.setting('notifications'),
              activeThumbColor: kSignal,
              onChanged: _setNotifications,
            ),
            ConnectivitySection(state: s, data: widget.data, nowUtc: widget.nowUtc),
            if (widget.regions != null) RegionsSection(manager: widget.regions!),
            const SectionTitle('Dados'),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: panelBox(line: sel.stale ? kEssence : kPanelLine),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.data.schedule.dev ? 'Época ${sel.epoch.id} · desenvolvimento' : 'Época ${sel.epoch.id}', style: const TextStyle(fontSize: 16, color: kText)),
                const SizedBox(height: 4),
                Text('Começou em ${_date(sel.epoch.startsUtc)}', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
                Text('Vale até ${_date(sel.epoch.validUntilUtc)}', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
                if (sel.stale)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Mundo desatualizado. Atualize o app: seus amigos podem estar em outra época.', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kEssence)),
                  ),
              ]),
            ),
            const SectionTitle('App'),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: panelBox(),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Versão ${widget.appVersion}', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)),
                const SizedBox(height: 4),
                const Text('player_id', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
                Text(id, key: const Key('player-id'), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)),
                const SizedBox(height: 8),
                PixelButton(
                  label: 'Copiar player_id',
                  color: kVeil,
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: id));
                    if (mounted) _say('player_id copiado', NoticeKind.info);
                  },
                ),
                const SizedBox(height: 8),
                PixelButton(
                  key: const Key('privacy'),
                  label: 'Rua e privacidade',
                  color: kSignal,
                  onTap: () => Navigator.of(context).push(phoneRoute<void>(const PrivacyScreen())),
                ),
                const SizedBox(height: 8),
                PixelButton(
                  key: const Key('credits'),
                  label: 'Créditos',
                  color: kSignal,
                  onTap: () => withMusic(Music.titulo, () => Navigator.of(context).push(phoneRoute<void>(const CreditsScreen()))),
                ),
              ]),
            ),
            const SectionTitle('Backup'),
            const Text('O backup é o seu jogo inteiro num arquivo. Mande para o Google Drive ou para si mesmo.', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
            const SizedBox(height: 8),
            PixelButton(label: 'Exportar backup', color: kSignal, onTap: _export),
            const SizedBox(height: 8),
            PixelButton(label: 'Importar backup', color: kEssence, onTap: _import),
            if (widget.onFreshStart != null) ...[
              const SectionTitle('Recomeçar'),
              const Text('Apaga o progresso e volta à primeira noite. A identidade e os Ajustes ficam.', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
              const SizedBox(height: 8),
              PixelButton(
                key: const Key('fresh-start'),
                label: 'Recomeçar do zero',
                color: kEssence,
                onTap: () => Navigator.of(context).push(phoneRoute<void>(FreshStartScreen(onExport: _export, onConfirm: widget.onFreshStart!))),
              ),
            ],
          ],
        );
      },
    );
  }
}
