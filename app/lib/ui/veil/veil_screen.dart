/// 1.0 (M6): o app Fendas: a Exposição e o que ela faz agora, a Fenda que o Radar ouve, a Incursão em curso, as Corrompidas e
/// o rito que as acalma, os laços com os Arquétipos e o que o jogador deixou no chão.
library;

import 'package:flutter/material.dart';

import '../../capture/eco_type.dart';
import '../../data/game_data.dart';
import '../../player/game_state.dart';
import '../../veil/grimoires.dart' show bookOf;
import '../../veil/rift_actions.dart';
import '../../veil/rites.dart';
import '../../veil/veil_data.dart';
import '../../veil/veil_driver.dart';
import '../../world/field_driver.dart' show spanText;
import '../game_notice.dart';
import '../kit.dart';
import '../kit_controls.dart';
import '../menu/phone_shell.dart';
import '../menu/screen_frame.dart';
import '../sound.dart';
import '../tema.dart';
import '../tuning/vibration_driver.dart';
import 'incursion_screen.dart';
import 'phases.dart';
import 'rift_sheet.dart';
import 'sigil_screen.dart';
import 'veil_kit.dart';

class VeilScreen extends StatelessWidget {
  const VeilScreen({required this.driver, this.vibration, super.key});

  final VeilDriver driver;
  final VibrationPlayer? vibration;

  GameState get _s => driver.state;
  VeilData get _d => driver.d;
  GameData get _g => driver.data;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _s,
        builder: (context, _) {
          final now = driver.nowUtc(), expo = driver.exposure(now), band = driver.band(now), signal = driver.riftSignal(now), run = _s.veil.run;
          final bound = [for (final f in _s.veil.ties.keys) if (_s.veil.ties[f]! > 0) f];
          return ScreenFrame(title: 'Fendas', children: [
            Row(children: [
              Expanded(child: Text('Exposição ao Véu', style: KTexto.corpo)),
              Text('${expo.round()} de 100', key: const Key('expo-value'), style: KTexto.corpo.copyWith(color: band >= 2 ? KCores.brasaLaranja : KCores.sinalCiano)),
            ]),
            const SizedBox(height: 4),
            KitBar(fraction: expo / 100),
            const SizedBox(height: 6),
            Text(_d.bands[band].name, key: const Key('expo-band'), style: KTexto.titulo),
            LoreText(_d.bands[band].text),
            Text('Desce sozinha com o tempo, e mais rápido em casa.', style: KTexto.corpoPequeno),
            const SectionTitle('No Radar'),
            if (signal == null)
              Text(_d.text('ui', 'veil.empty'), key: const Key('veil-empty'), style: KTexto.corpo)
            else
              KitRow(
                key: const Key('veil-signal'),
                leading: const UiIcon('apps/veil'),
                title: _d.aethyrs[signal.rift.aethyr].name,
                subtitle: '${_d.stages[signal.rift.stage]!.name}, a ${(signal.m / 10).round() * 10} m. Colapsa em ${spanText(signal.rift.collapseUtc - now)}.',
                onTap: () => showRiftSheet(context, driver, signal.rift, vibration: vibration),
              ),
            if (run != null) ...[
              const SectionTitle('Incursão em curso'),
              KitRow(
                key: const Key('veil-run'),
                leading: UiIcon('icons/room_${run.room.kind.name}'),
                title: runName(run, _d),
                subtitle: 'Sala ${run.room.column + 1} de ${run.columns}${run.endUtc == null ? '' : ', fecha em ${spanText(run.endUtc! - now)}'}',
                onTap: () => withMusic(Music.fenda, () => Navigator.of(context).push(phoneRoute<void>(IncursionScreen(driver: driver, vibration: vibration)))),
              ),
            ],
            if (_s.veil.corrupted.isNotEmpty) ...[
              const SectionTitle('Corrompidas'),
              Text('Mais fortes, e nem sempre do seu lado.', style: KTexto.corpoPequeno),
              const SizedBox(height: 6),
              for (final uid in _s.veil.corrupted)
                if (_s.creature(uid) case final c?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: KitRow(key: Key('corrupt-$uid'), title: _g.species(c.speciesId)?.name ?? '', subtitle: 'Nível ${c.level}. Toque para o rito.', onTap: () => _purify(context, uid)),
                  ),
            ],
            if (bound.isNotEmpty) ...[
              const SectionTitle('Laços'),
              for (final f in bound) _tie(context, f, now),
            ],
            if (_s.veil.sovereigns.isNotEmpty) ...[
              const SectionTitle('Soberanos contidos'),
              for (final sv in _d.sovereigns)
                if (_s.veil.sovereigns.containsKey(sv.id)) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('${sv.name}, ${sv.epithet}', style: KTexto.corpo)),
            ],
            if (_s.veil.placed.any((p) => p.liveAt(now))) ...[
              const SectionTitle('Seus, no chão'),
              for (final p in _s.veil.placed)
                if (p.liveAt(now))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: KitRow(title: placedTitle(driver, p), subtitle: 'A ${driver.placeName(p)}${p.untilUtc == 0 ? '' : ', por mais ${spanText(p.untilUtc - now)}'}', onTap: () => showPlacedSheet(context, driver, p)),
                  ),
            ],
          ]);
        },
      );

  /// Um Arquétipo que já conhece o jogador: quantos laços e o vínculo, quando dá.
  Widget _tie(BuildContext context, String family, int now) {
    final sp = _g.species('$family.archetype'), why = archetypeBlocker(_s, _g, family), n = _s.veil.ties[family]!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: KitRow(
        key: Key('tie-$family'),
        leading: TypeIcon(sp?.type ?? EcoType.spectral, size: 24),
        title: sp?.name ?? family,
        subtitle: '$n de ${_d.integer('incursion', 'ties', 5)} laços. ${why ?? 'Toque para firmar o vínculo.'}',
        locked: why != null,
        onTap: why != null ? null : () => _bind(context, family, sp?.name ?? family),
      ),
    );
  }

  Future<void> _bind(BuildContext context, String family, String name) async {
    final go = await showKitSheet<bool>(
      context,
      builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(name, style: KTexto.titulo),
        const LoreText('Arquétipo não se prende: ele aceita, ou não. Leve o que é dele e sintonize sem pressa.'),
        CostList(cost: archetypeOffering(_g, family), state: _s, data: _g),
        const SizedBox(height: 10),
        KitButton(key: const Key('bind-go'), label: 'Firmar o vínculo', primary: true, expand: true, onTap: () => Navigator.of(context).pop(true)),
      ]),
    );
    if (go != true || !context.mounted) return;
    final target = _g.species('$family.eco')!;
    final won = await runRoomTuning(context, driver, target: target, level: _s.playerLevel + 5, uid: family.codeUnits.fold(0, (a, b) => a * 31 + b) & 0x7fffffff, rule: 'drift', hint: 'Não é você quem segura.', vibration: vibration);
    if (!won) {
      if (context.mounted) showGameNotice(context, 'Ainda não. Os laços continuam, e a oferenda também.', kind: NoticeKind.alert, seconds: 5);
      return;
    }
    final c = bindArchetype(_s, _g, family, driver.nowUtc());
    if (c != null && context.mounted) showGameNotice(context, '$name aceitou vir com você.', kind: NoticeKind.success, seconds: 6);
  }

  Future<void> _purify(BuildContext context, String uid) async {
    final name = _g.species(_s.creature(uid)!.speciesId)?.name ?? '', cost = purifyCost(_d), can = cost.entries.every((e) => _s.count(e.key) >= e.value);
    final go = await showKitSheet<bool>(
      context,
      builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(_d.text('corruption/ritual', 'name'), style: KTexto.titulo),
        LoreText(_d.text('corruption/ritual', 'line')),
        CostList(cost: cost, state: _s, data: _g),
        const SizedBox(height: 10),
        KitButton(key: const Key('purify-go'), label: can ? 'Fazer o rito' : 'Faltam materiais', primary: true, expand: true, onTap: can ? () => Navigator.of(context).pop(true) : null),
      ]),
    );
    if (go != true || !context.mounted) return;
    final now = driver.nowUtc();
    if (!await runSigils(context, driver, level: _s.creature(uid)!.level, uid: now, title: name, hint: 'Risque com calma: ela está ouvindo.')) {
      if (context.mounted) showGameNotice(context, 'Ela se debateu e o círculo abriu. Nada se perdeu: tente outra vez.', kind: NoticeKind.alert, seconds: 5);
      return;
    }
    final out = purify(_s, _d, uid, now);
    if (!context.mounted || !out.ok) return;
    showGameNotice(context, '${_d.text('corruption', 'on_purify').replaceAll('{nome}', name).replaceAll('{n}', '1')}${out.page == null ? '' : ' Página de ${bookOf(_d, out.page!.id)?.name}.'}', kind: NoticeKind.success, seconds: 6);
  }
}
