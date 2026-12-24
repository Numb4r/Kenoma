/// O encontro (M7): tocar num Eco dentro da Aura abre a escolha de selo, depois a sintonia. Sucesso põe
/// a criatura na coleção e dá Ectoplasma. Falha gasta o selo e o Eco pode fugir; se não fugiu, dá para
/// tentar de novo com outro selo. As regras da sintonia estão em `capture/`; aqui só se liga o mapa a ela.
library;

import '../pressable.dart';
import 'package:flutter/material.dart';

import '../../capture/seal.dart';
import '../../core/behavior.dart';
import '../../crafting/item_use.dart';
import '../../crafting/quality.dart';
import '../../capture/sky_rules.dart';
import '../../capture/tuning_setup.dart';
import '../../data/game_data.dart';
import '../../data/tuning_data.dart';
import '../../player/circle.dart';
import '../../player/field_actions.dart' show constellationTuning;
import '../../player/conjurer_balance.dart' show School;
import '../../player/game_state.dart';
import '../../player/progression.dart' show tuningXp;
import '../../player/song_book.dart' show SongEffectKind;
import '../../player/songs.dart' show useSongEffect;
import '../../world/debug_creatures.dart' show isDebugUid;
import '../../world/spawn_field.dart';
import '../../world/world_view.dart';
import '../../veil/build.dart';
import '../../veil/pressure.dart';
import '../../veil/rites.dart' show maybeCorrupt, saboteur;
import '../../veil/veil_data.dart' show Spell;
import '../../veil/veil_driver.dart';
import '../colors.dart';
import '../tema.dart';
import '../tuning/tuning_game.dart' show TuningRun;
import '../tuning/tuning_screen.dart';
import '../tuning/vibration_driver.dart';
import '../type_label.dart';
import '../kit.dart';
import '../kit_controls.dart';
import '../game_notice.dart' show NoticeKind;


/// O que o jogador escolheu na folha de preparo.
typedef Prep = ({Seal seal, bool tonic, bool copy});

Future<void> runEncounter(
  BuildContext context, {
  required WorldSpawn eco,
  required WorldView world,
  required GameState state,
  required GameData data,
  required int Function() nowUtc,
  VibrationPlayer? vibration,
  void Function(String message, NoticeKind kind)? onMessage,
  void Function(WorldSpawn eco, {required bool tuned})? onExit,
  VeilDriver? veil,
}) async {
  final species = data.species(eco.entryId);
  if (species == null) return;
  final level = (eco.level ?? 1).clamp(1, state.balance.levelCapFor(species.id)); // o Espírito vai ao teto 30, o Eco ao 20
  final navigator = Navigator.of(context);
  // 1.0: a técnica que esta criatura carrega, para o Selo de Transcrição.
  final technique = veil == null || eco.uid == 0 ? null : techniqueOf(state, veil.d, eco.uid, high: species.isSpirit);
  var started = 0;
  while (context.mounted) {
    final seals = [for (final s in data.tuning.seals) if (state.count(s.id) > 0) s];
    final best = bestTonic(state, data.craft, data.tuning.tonics, nowUtc());
    final sky = skyEffect(data.sky, species.type,
        uid: eco.uid, utc: nowUtc(), sunAltDeg: world.sunAltDeg, playerLevel: state.playerLevel,
        climateSpawn: world.field.schedule.select(nowUtc()).epoch.climate?.def(world.climate.id)?.spawn ?? const {}, eclipse: world.climate.id.contains('eclipse'));
    if (!context.mounted) return;
    final prep = await showModalBottomSheet<Prep>(
      // ignore: use_build_context_synchronously
      context: context,
      sheetAnimationStyle: sheetSlide,
      backgroundColor: kPanel,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(side: BorderSide(color: kVeil, width: 3)),
      builder: (_) => PrepSheet(
        species: species,
        level: level,
        seals: seals,
        count: state.count,
        tonics: best == null ? 0 : state.count(best.tonic.id),
        tonicLabel: best == null ? null : '${best.tonic.name} · ${best.q.phrase}',
        tonicSeconds: best?.seconds ?? 0,
        behavior: eco.behavior,
        variant: data.variantInfo(biome: eco.variant, shiny: eco.shiny),
        technique: technique,
        canCopy: state.count(kTranscriptionSeal) > 0,
        sky: sky.notes,
      ),
    );
    if (prep == null || !context.mounted) return; // cancelar não custa nada
    // A melhor pilha do selo escolhido: a qualidade dá tolerância; o tônico é o melhor que o jogador tem.
    final sealQ = state.bestQuality(prep.seal.id) ?? Quality.common;
    state.spend({stackKey(prep.seal.id, sealQ): 1});
    final tonic = prep.tonic && best != null && state.spend({stackKey(best.tonic.id, best.q): 1})
        ? Tonic(id: best.tonic.id, name: best.tonic.name, extraTimeS: best.seconds)
        : null;
    // 1.0: a Constelação do Círculo e a canção que vale para a próxima sintonia.
    final stars = constellationTuning(state, data, species.type.name);
    final lullaby = useSongEffect(state, SongEffectKind.lullaby, nowUtc());
    final fx = veil?.fx(nowUtc()) ?? const <String, double>{};
    final run = await navigator.push<TuningRun>(MaterialPageRoute(
      builder: (_) => TuningScreen(
        encounter: true,
        pool: [species],
        spells: veil == null ? const [] : readySpells(state, veil.d, 'tuning'),
        spellMissing: (sp) => !sp.elite ? 0 : (eliteNeeds(sp, fx) - state.veil.eliteCharge).clamp(0, 99),
        onCast: (sp) => veil != null && castSpell(state, veil.d, sp, fx, nowUtc()),
        sabotageNote: veil == null ? null : () => veil.d.text('corruption', 'on_sabotage').replaceAll('{nome}', data.species(state.creature(saboteur(state, veil.d, eco.uid, started) ?? '')?.speciesId ?? '')?.name ?? 'Uma Corrompida'),
        retroNote: 'Mercúrio puxou o dial ao contrário',
        buildSetup: (_) => _veiled(veil, eco.uid, started = nowUtc(), TuningSetup(
          type: species.type,
          ecoLevel: level,
          playerLevel: state.playerLevel,
          seal: prep.seal,
          tonic: tonic,
          circleStrong: strongInCircle(state, data, species.type),
          toleranceMult: sealToleranceMult(state, data.craft, sealQ, nowUtc(), target: species.type.name) * // selo bom e perfeito, e o equipamento
              state.cb.toleranceMultFor(state.conjurer.school) *
              world.climate.toleranceMult * // Aurora
              data.researchToleranceMult(state.bestiary, species.id) * // pesquisa do Bestiário, nível 4
              (world.sightTags.contains('day') ? 1 + world.abilities().of('day_tolerance_pct') / 100 : 1), // Glimlet no Círculo, de dia
          progressUpMult: state.cb.progressUpMultFor(state.conjurer.school),
          // Espírito: resistência forte do tipo; a Canção de Ninar a enfraquece e o Eclipse (Constelação) a tira.
          intensityAdd: stars.noResistance ? -1 : (species.isSpirit ? state.cb.spiritResistanceAdd : 0) + (lullaby ? data.songs.byId('ninar')?.effect.intensityAdd ?? 0 : 0),
          wanderScale: switch (eco.behavior) {
                EcoBehavior.hidden => data.street.hiddenWanderScale,
                _ => 1.0,
              } *
              stars.wanderMult *
              world.climate.wanderFor(state.conjurer.school?.id), // Estática: ruído, menos para o Tecnomante
        ).plus(intensity: stars.noResistance ? 0 : sky.intensity, retroAt: sky.retroAtS, retroS: data.sky.retroS)),
        balance: data.tuning.balance,
        balanceVersion: data.tuning.balanceVersion,
        appBuild: '',
        vibration: vibration,
        resultNote: (run) => run.outcome.success && prep.copy ? '${technique!.name} foi copiada' : run.outcome.success ? '${species.name} NV $level vai para a sua coleção' : '',
      ),
    ));
    if (run == null) return; // saiu no meio: o selo já foi gasto
    final o = run.outcome;
    if (veil != null) {
      if (o.success) chargeElite(state, veil.d);
      final torn = maybeCorrupt(state, veil.d, veil.exposure(nowUtc()), nowUtc());
      if (torn != null) onMessage?.call(veil.d.text('corruption', 'on_corrupt').replaceAll('{nome}', data.species(state.creature(torn)!.speciesId)?.name ?? ''), NoticeKind.alert);
    }
    if (o.success && prep.copy && technique != null && transcribe(state, veil!.d, technique)) {
      onMessage?.call('Técnica copiada: ${technique.name}', NoticeKind.success);
      state.markDone(eco.uid, nowUtc());
      onExit?.call(eco, tuned: true);
      world.remove(eco);
      return;
    }
    if (o.success && (isDebugUid(eco.uid) || world.sandbox())) {
      // Criatura do "Criar criatura", ou pega com o GPS simulado sem recompensa: vai para a coleção marcada, sem bestiário,
      // XP, Ectoplasma nem estatística.
      state.capture(uid: eco.uid, speciesId: species.id, level: level, nowUtc: nowUtc(), variant: eco.variant, shiny: eco.shiny, debug: true);
      onMessage?.call(isDebugUid(eco.uid)
          ? '${species.name} de debug na coleção: não conta para o progresso'
          : '${species.name} com GPS simulado na coleção: não conta para o progresso', NoticeKind.info);
      onExit?.call(eco, tuned: true);
      world.remove(eco);
      return;
    }
    if (o.success) {
      final first = !state.hasCaptured(species.id);
      state.capture(
        uid: eco.uid,
        speciesId: species.id,
        level: level,
        nowUtc: nowUtc(),
        variant: eco.variant,
        shiny: eco.shiny,
        biome: world.biomeKeyOf(eco.cellX, eco.cellY),
        personal: eco.personal,
        hidden: eco.behavior == EcoBehavior.hidden,
      );
      veil?.noteCapture(eco);
      state.add('item.ectoplasm', o.ectoplasm + sky.ecto);
      state.recordEvent('capture', species.type.name, 1);
      final b = state.balance;
      final up = state.gainXp((tuningXp(level, b) * sky.xpMult).round() + (first ? b.firstCapture : 0), nowUtc());
      final notes = [
        if (first) 'Primeira ${species.name}! +${b.firstCapture} XP',
        if (up > 0) 'Nível ${state.progress.level}!',
        for (final c in awardCircleXp(state)) '${data.species(c.speciesId)?.name ?? c.speciesId} nível ${c.level}',
      ];
      if (notes.isNotEmpty) onMessage?.call(notes.join(' · '), NoticeKind.success);
      onExit?.call(eco, tuned: true); // 0.25.0: a criatura se desfaz em faíscas que vão para o Conjurador
      world.remove(eco);
      return;
    }
    // Rustling no Círculo: na falha, uma chance de o selo não ser gasto.
    if (!o.success && sealSaved(eco.uid, nowUtc(), world.abilities().of('seal_save_pct') + (fx['seal_save_pct'] ?? 0))) {
      state.add(prep.seal.id, 1, q: sealQ);
      onMessage?.call('${prep.seal.name} não foi gasto', NoticeKind.success);
    }
    // Xamã Urbano: o Eco não foge depois de uma sintonia falha.
    if (o.fled && state.conjurer.school != School.shaman) {
      if (useSongEffect(state, SongEffectKind.calm, nowUtc())) {
        onMessage?.call('A Canção da Calma segurou o Eco', NoticeKind.success);
        continue;
      }
      state.markDone(eco.uid, nowUtc()); // a fuga entra no registro
      onExit?.call(eco, tuned: false); // 0.25.0: a animação de fuga
      world.remove(eco);
      return;
    }
  }
}

TuningSetup _veiled(VeilDriver? v, int uid, int now, TuningSetup s) => v == null ? s : veilTuning(v, s, uid: uid, now: now);

/// A folha de preparo: o Eco, os selos que o jogador tem e o tônico, se houver.
class PrepSheet extends StatefulWidget {
  const PrepSheet({
    required this.species,
    required this.level,
    required this.seals,
    required this.count,
    required this.tonics,
    this.tonicLabel,
    this.tonicSeconds = 0,
    this.behavior = EcoBehavior.passive,
    this.variant,
    this.technique,
    this.canCopy = false,
    this.sky = const [],
    super.key,
  });

  /// 1.0: a técnica que ela carrega, e se há um Selo de Transcrição na Bolsa.
  final Spell? technique;
  final bool canCopy;

  /// 1.0: o que a lua, o signo, o tempo e Mercúrio fazem com esta sintonia, uma frase cada.
  final List<String> sky;

  final EcoSpecies species;
  final int level;
  final List<Seal> seals;
  final int Function(String itemId) count;
  final int tonics;

  /// O melhor tônico que o jogador tem, com a qualidade, e os segundos que ele dá.
  final String? tonicLabel;
  final double tonicSeconds;

  /// O comportamento do Eco e a variante (ou Brilhante) dele, mostrados na folha.
  final EcoBehavior behavior;
  final VariantInfo? variant;

  @override
  State<PrepSheet> createState() => _PrepSheetState();
}

class _PrepSheetState extends State<PrepSheet> {
  late Seal? _seal = widget.seals.isEmpty ? null : widget.seals.first;
  bool _tonic = false, _copy = false;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        // A ficha e os selos rolam; Sintonizar e Cancelar ficam sempre à vista, ao alcance do polegar.
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${widget.species.name} · NV ${widget.level}', style: const TextStyle(fontSize: 16, color: kText)),
            const SizedBox(height: 4),
            Text(typeLabel(widget.species.type), style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: typeColorOf(widget.species))),
            if (widget.variant != null)
              Text('Variante ${widget.variant!.name} · ${widget.variant!.trait}', key: const Key('prep-variant'), style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: Color(widget.variant!.tint))),
            if (widget.behavior != EcoBehavior.passive)
              Text('${widget.behavior.label}: ${behaviorHint(widget.behavior)}', key: const Key('prep-behavior'), style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kEssence)),
            for (final n in widget.sky) Text(n, style: KTexto.corpoPequeno.copyWith(color: KCores.textoMudo)),
            const SizedBox(height: 16),
            if (widget.seals.isEmpty)
              const Text('Você não tem selos. Fabrique um na Bolsa (giz + Ectoplasma).', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kEssence))
            else ...[
              const Text('Escolha o selo', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
              const SizedBox(height: 8),
              for (final s in widget.seals)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: KitRow(
                    title: s.name,
                    subtitle: '×${widget.count(s.id)} · tolerância ${s.tolerance}',
                    selected: _seal == s,
                    trailing: _seal == s ? const UiIcon('key_ok', size: 24) : null,
                    onTap: () => setState(() => _seal = s),
                  ),
                ),
              if (widget.tonics > 0)
                KitSwitchTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${widget.tonicLabel ?? 'Tônico'} (×${widget.tonics})', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14)),
                  subtitle: Text('+${widget.tonicSeconds.toStringAsFixed(widget.tonicSeconds % 1 == 0 ? 0 : 1)} s na sintonia', style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
                  value: _tonic,
                  activeThumbColor: kSignal,
                  onChanged: (v) => setState(() => _tonic = v),
                ),
            ],
            if (widget.technique case final sp?)
              KitSwitchTile(
                key: const Key('prep-technique'),
                contentPadding: EdgeInsets.zero,
                title: Text('Copiar a técnica: ${sp.name}', style: KTexto.corpo),
                subtitle: Text(widget.canCopy ? '${sp.about} A criatura vai embora.' : '${sp.about} Pede um Selo de Transcrição.', style: KTexto.corpoPequeno),
                value: _copy,
                activeThumbColor: kSignal,
                onChanged: widget.canCopy ? (v) => setState(() => _copy = v) : null,
              ),
              ]),
            ),
          ),
            const SizedBox(height: 12),
            if (_seal != null) PixelButton(label: 'Sintonizar', color: kSignal, onTap: () => Navigator.of(context).pop((seal: _seal!, tonic: _tonic, copy: _copy))),
            if (_seal != null) const SizedBox(height: 8),
            PixelButton(label: 'Cancelar', color: kDim, onTap: () => Navigator.of(context).pop()),
        ]),
      ),
    );
  }

  Color typeColorOf(EcoSpecies s) => typeColor(s.type);
}

/// O que o comportamento faz, em uma frase, para a folha de preparo.
String behaviorHint(EcoBehavior b) => switch (b) {
      EcoBehavior.passive => 'sinal normal',
      EcoBehavior.hidden => 'só aparece com o Radar; o sinal é mais estável',
    };
