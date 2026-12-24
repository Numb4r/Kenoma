/// 1.0 (M6): as folhas do que o Véu põe na rua: a Fenda (estado, entorno, o grande ritual, a cicatriz), a entrada de uma
/// dungeon, o Mercador Errante e o que o jogador deixou no chão. As regras estão em `veil/`.
library;

import 'package:flutter/material.dart';

import '../../capture/eco_type.dart';
import '../../world/field_driver.dart' show spanText;
import '../../data/tuning_data.dart';
import '../../veil/grimoires.dart';
import '../../veil/rift.dart';
import '../../veil/rift_actions.dart';
import '../../veil/school.dart';
import '../../veil/trades.dart';
import '../../veil/veil_data.dart';
import '../../veil/veil_driver.dart';
import '../../veil/veil_state.dart';
import '../../world/world_points.dart';
import '../field/dig_screen.dart' show itemList;
import '../game_notice.dart';
import '../craft/ui_art.dart' show ItemIcon, itemTint;
import '../kit.dart';
import '../kit_controls.dart';
import '../menu/phone_shell.dart';
import '../menu/screen_frame.dart';
import '../sound.dart';
import '../tema.dart';
import '../tuning/vibration_driver.dart';
import 'incursion_screen.dart';
import 'phases.dart';
import 'sigil_screen.dart';
import 'veil_kit.dart';

/// Abre a folha do que está em [m].
Future<void> openVeilMark(BuildContext context, VeilDriver v, VeilMark m, {String biome = 'urban', VibrationPlayer? vibration}) => switch (m.kind) {
      kRiftPoint => showRiftSheet(context, v, m.rift!, vibration: vibration),
      kDungeonPoint => showDungeonSheet(context, v, m.point!, biome, vibration: vibration),
      kMerchantPoint => showMerchantSheet(context, v, m.point!, biome),
      _ => showPlacedSheet(context, v, m.placed!),
    };

/// A espécie que dá o sinal de uma força do tipo [type]: a Eco da família dele.
EcoSpecies targetOf(VeilDriver v, String type) => v.data.tuning.species.firstWhere((s) => s.tier == 'eco' && s.type.name == type, orElse: () => v.data.tuning.species.first);

Future<void> showRiftSheet(BuildContext context, VeilDriver v, Rift r, {VibrationPlayer? vibration}) async {
  final s = v.state, d = v.d, a = d.aethyrs[r.aethyr], type = EcoType.values.byName(a.type);
  final act = await showKitSheet<String>(context, key: const Key('rift-sheet'), builder: (context) {
    final now = v.nowUtc(), stage = stageFor(s, r), named = d.stages[stage]!, m = r.point.distanceM(v.world.playerX, v.world.playerY);
    final seal = sealBlocker(s, v.data, r, m), enter = incursionBlocker(s, d, m, rift: r, now: now);
    final scar = r.stage == RiftStage.scar && !sealedByMe(s, r);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text(a.name, style: KTexto.titulo),
      const SizedBox(height: 6),
      Row(children: [
        TypeTag(type),
        const SizedBox(width: 10),
        Expanded(child: Text('${named.name} · nível ${r.level} · a ${m.round()} m', key: const Key('rift-stage'), style: KTexto.corpo)),
      ]),
      LoreText(named.text),
      LoreText(a.surround, color: KCores.textoMudo),
      if (r.open && !sealedByMe(s, r)) ...[
        Text(r.stage == RiftStage.collapse ? 'Vira cicatriz em ${spanText(r.stageEndUtc - now)}.' : 'Colapsa em ${spanText(r.collapseUtc - now)}.', style: KTexto.corpoPequeno),
        const SectionTitle('O grande ritual'),
        CostList(cost: sealCost(d, r), state: s, data: v.data),
        const SizedBox(height: 4),
        Text(circleBeats(s, v.data, type) ? 'O seu Círculo tem quem vença ${type.label}.' : 'Falta no Círculo alguém forte contra ${type.label}.',
            style: KTexto.corpo.copyWith(color: circleBeats(s, v.data, type) ? KCores.sinalCiano : KCores.falha)),
        const SizedBox(height: 10),
        KitButton(key: const Key('rift-seal'), label: seal ?? 'Selar a Fenda', primary: true, expand: true, onTap: seal == null ? () => Navigator.of(context).pop('seal') : null),
        const SizedBox(height: 8),
        KitButton(key: const Key('rift-enter'), label: enter ?? 'Entrar', expand: true, onTap: enter == null ? () => Navigator.of(context).pop('enter') : null),
      ] else if (scar)
        KitButton(
            key: const Key('rift-scar'),
            label: s.isDone(scarUid(r)) ? 'Já colhida' : m > d.rift.touchM ? 'Chegue mais perto da borda' : 'Colher o que sobrou',
            primary: true,
            expand: true,
            onTap: s.isDone(scarUid(r)) || m > d.rift.touchM ? null : () => Navigator.of(context).pop('scar')),
    ]);
  });
  if (act == null || !context.mounted) return;
  final now = v.nowUtc();
  switch (act) {
    case 'scar':
      final loot = gatherScar(s, d, r, now, r.point.distanceM(v.world.playerX, v.world.playerY));
      if (loot.isNotEmpty) showGameNotice(context, 'Da cicatriz: ${itemList(v.data, loot)}', kind: NoticeKind.collect, seconds: 4);
    case 'enter':
      startIncursion(s, d, now, rift: r);
      playFx(Fx.fenda);
      await withMusic(Music.fenda, () => Navigator.of(context).push(phoneRoute<void>(IncursionScreen(driver: v, vibration: vibration))));
    case 'seal':
      playFx(Fx.fenda);
      final won = await withMusic(Music.fenda, () async {
        final held = await runRoomTuning(context, v, target: targetOf(v, a.type), level: r.level, uid: r.point.uid, hint: 'O núcleo pulsa. Prenda o sinal dele.', vibration: vibration);
        return held && context.mounted && await runSigils(context, v, level: r.level, uid: r.point.uid, title: a.name, hint: 'Agora feche a borda, traço por traço.');
      });
      final loot = sealRift(s, v.data, r, now, won: won, fx: v.fx(now));
      if (!context.mounted) return;
      won
          ? showGameNotice(context, 'Fenda selada. ${itemList(v.data, loot)}', kind: NoticeKind.success, seconds: 6)
          : showGameNotice(context, 'A Fenda resistiu. Os materiais se perderam e a Exposição subiu.', kind: NoticeKind.alert, seconds: 6);
  }
}

Future<void> showDungeonSheet(BuildContext context, VeilDriver v, WorldPoint p, String biome, {VibrationPlayer? vibration}) async {
  final s = v.state, d = v.d, t = d.theme(biome);
  final go = await showKitSheet<bool>(context, key: const Key('dungeon-sheet'), builder: (context) {
    final now = v.nowUtc(), m = p.distanceM(v.world.playerX, v.world.playerY), why = incursionBlocker(s, d, m, dungeon: p, now: now);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text(t.name, style: KTexto.titulo),
      const SizedBox(height: 6),
      Text('Nível ${dungeonLevel(p)} · uma recompensa por semana · a ${m.round()} m', style: KTexto.corpoPequeno),
      LoreText(t.enter),
      const Text('Começa aqui e continua de qualquer lugar.', style: KTexto.corpoPequeno),
      const SizedBox(height: 10),
      KitButton(key: const Key('dungeon-enter'), label: why ?? 'Entrar', primary: true, expand: true, onTap: why == null ? () => Navigator.of(context).pop(true) : null),
    ]);
  });
  if (go != true || !context.mounted) return;
  startIncursion(s, d, v.nowUtc(), dungeon: p, biome: biome);
  playFx(Fx.fenda);
  await withMusic(Music.fenda, () => Navigator.of(context).push(phoneRoute<void>(IncursionScreen(driver: v, vibration: vibration))));
}

Future<void> showMerchantSheet(BuildContext context, VeilDriver v, WorldPoint p, String biome) {
  final s = v.state, d = v.d, data = v.data;
  final greet = d.texts('merchant', 'arrive');
  return showKitSheet<void>(context, key: const Key('merchant-sheet'), builder: (context) => StatefulBuilder(builder: (context, refresh) {
        final far = p.distanceM(v.world.playerX, v.world.playerY) > d.number('merchant', 'touch_m', 40);
        String getName(Offer o) => o.get == 'page:any' ? 'Uma página de grimório' : '${o.getN}× ${data.itemName(offerGet(data, s.seed, o))}';
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text('Mercador Errante', style: KTexto.titulo),
          LoreText(greet[p.roll('greet', greet.length)]),
          if (p.endUtc case final end?) Text('Fica por mais ${spanText(end - v.nowUtc())}.', style: KTexto.corpoPequeno),
          const SizedBox(height: 8),
          for (final (i, o) in offersOf(d, p, biome).indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: () {
                final why = far ? 'Chegue mais perto' : offerBlocker(s, d, p, o);
                return KitRow(
                  key: Key('offer-$i'),
                  leading: switch (offerGet(data, s.seed, o)) {
                    _ when o.get == 'page:any' => const UiIcon('apps/grimoire'),
                    final id => ItemIcon(itemId: id, name: data.itemName(id), tint: itemTint(data.craft, id)),
                  },
                  title: getName(o),
                  subtitle: 'Por ${o.giveN}× ${data.itemName(o.give)}. ${why ?? 'Toque para trocar.'}',
                  locked: why != null,
                  onTap: why != null
                      ? null
                      : () {
                          final out = trade(s, data, p, o, v.nowUtc());
                          final bye = d.texts('merchant', 'leave');
                          showGameNotice(context, !out.ok ? 'Você já tem todas as páginas.' : out.page == null ? bye[p.roll('bye$i', bye.length)] : 'Página de ${bookOf(d, out.page!.id)?.name}.', kind: NoticeKind.info, seconds: 5);
                          refresh(() {});
                        },
                );
              }(),
            ),
        ]);
      }));
}

const _placedNames = {'sentinel': 'Sentinela', 'trap': 'Armadilha de selo', 'altar': 'Altar efêmero', 'ritual': 'Ritual de mundo'};

String placedTitle(VeilDriver v, Placed p) => switch (p.kind) {
      'guardian' => guardianName(p),
      'altar' => v.data.itemName(p.id),
      'ritual' => v.d.ritual(p.id.split(':').first)?.name ?? _placedNames['ritual']!,
      _ => _placedNames[p.kind]!,
    };

Future<void> showPlacedSheet(BuildContext context, VeilDriver v, Placed p) => showKitSheet<void>(context, key: const Key('placed-sheet'), builder: (context) {
      final s = v.state, d = v.d, now = v.nowUtc(), m = placedDistanceM(p, v.world.playerX, v.world.playerY), near = m <= d.number('school', 'touch_m', 30);
      final full = p.kind == 'trap' && trapFull(d, p, now);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(placedTitle(v, p), style: KTexto.titulo),
        const SizedBox(height: 6),
        Text(p.untilUtc == 0 ? 'A ${m.round()} m' : 'A ${m.round()} m · até daqui a ${spanText(p.untilUtc - now)}', style: KTexto.corpoPequeno),
        LoreText(switch (p.kind) {
          'guardian' => '${d.texts('school/shaman/guardian', 'grades')[guardianGrade(d, p)]}. ${d.text('school/shaman/guardian', 'about')}',
          'trap' => full ? 'O selo fechou. Tem alguém lá dentro.' : 'O selo espera, aberto.',
          'sentinel' => 'Ela escuta este lugar por você.',
          'altar' => 'Enquanto a cera durar, o lugar vale como outro.',
          _ => d.ritual(p.id.split(':').first)?.line.replaceAll('{especie}', 'Quem você chamou') ?? '',
        }),
        const SizedBox(height: 6),
        if (full)
          KitButton(
            key: const Key('trap-collect'),
            label: near ? 'Recolher' : 'Chegue mais perto',
            primary: true,
            expand: true,
            onTap: !near
                ? null
                : () {
                    final c = collectTrap(s, v.data, p, now, families: v.trapFamilies(p), spirit: (v.fx()['trap_spirit'] ?? 0) > 0);
                    Navigator.of(context).pop();
                    if (c != null) showGameNotice(context, '${v.data.species(c.speciesId)?.name} estava na armadilha.', kind: NoticeKind.success, seconds: 5);
                  },
          )
        else if (p.kind != 'ritual')
          KitButton(
            key: const Key('placed-remove'),
            label: p.kind == 'guardian' ? 'Despedir-se' : 'Recolher',
            expand: true,
            onTap: () {
              removePlaced(s, p);
              Navigator.of(context).pop();
            },
          ),
      ]);
    });
