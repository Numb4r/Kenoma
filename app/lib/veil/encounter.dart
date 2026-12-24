/// 1.0: as duas regras do encontro no mapa: o que entra na sintonia e o que a captura rende. A tela (`encounter_flow.dart`) e o
/// simulador de progressão (`tool/progressao.dart`) passam por aqui. Dart puro.
library;

import '../capture/seal.dart';
import '../capture/sky_rules.dart';
import '../capture/tuning_setup.dart';
import '../core/behavior.dart';
import '../crafting/item_use.dart';
import '../crafting/quality.dart';
import '../data/game_data.dart';
import '../data/tuning_data.dart';
import '../player/circle.dart';
import '../player/game_state.dart';
import '../player/progression.dart' show tuningXp;
import '../world/spawn_field.dart';
import '../world/world_view.dart';
import 'pressure.dart';
import 'veil_driver.dart';

TuningSetup encounterSetup({
  required GameState state,
  required GameData data,
  required WorldView world,
  required VeilDriver? veil,
  required WorldSpawn eco,
  required EcoSpecies species,
  required int level,
  required SkyEffect sky,
  required Seal seal,
  required Quality sealQ,
  required Tonic? tonic,
  required ({double wanderMult, bool noResistance}) stars,
  required bool lullaby,
  required int now,
}) {
  final base = TuningSetup(
    type: species.type,
    ecoLevel: level,
    playerLevel: state.playerLevel,
    seal: seal,
    tonic: tonic,
    circleStrong: strongInCircle(state, data, species.type),
    toleranceMult: sealToleranceMult(state, data.craft, sealQ, now, target: species.type.name) * // selo bom e perfeito, e o equipamento
        state.cb.toleranceMultFor(state.conjurer.school) *
        world.climate.toleranceMult * // Aurora
        data.researchToleranceMult(state.bestiary, species.id) * // pesquisa do Bestiário, nível 4
        (world.sightTags.contains('day') ? 1 + world.abilities().of('day_tolerance_pct') / 100 : 1), // Glimlet no Círculo, de dia
    progressUpMult: state.cb.progressUpMultFor(state.conjurer.school),
    // Espírito: resistência forte do tipo; a Canção de Ninar a enfraquece e o Eclipse (Constelação) a tira.
    intensityAdd: stars.noResistance ? -1 : (species.isSpirit ? state.cb.spiritResistanceAdd : 0) + (lullaby ? data.songs.byId('ninar')?.effect.intensityAdd ?? 0 : 0),
    wanderScale: (eco.behavior == EcoBehavior.hidden ? data.street.hiddenWanderScale : 1.0) *
        stars.wanderMult *
        world.climate.wanderFor(state.conjurer.school?.id), // Estática: ruído, menos para o Tecnomante
  ).plus(intensity: stars.noResistance ? 0 : sky.intensity, retroAt: sky.retroAtS, retroS: data.sky.retroS);
  return veil == null ? base : veilTuning(veil, base, uid: eco.uid, now: now);
}

/// A captura no mapa: a criatura na coleção, o Ectoplasma, o evento e a experiência.
({bool first, int up}) awardCapture({
  required GameState state,
  required GameData data,
  required WorldView world,
  required VeilDriver? veil,
  required WorldSpawn eco,
  required EcoSpecies species,
  required int level,
  required SkyEffect sky,
  required int ectoplasm,
  required int now,
}) {
  final first = !state.hasCaptured(species.id);
  state.capture(
    uid: eco.uid,
    speciesId: species.id,
    level: level,
    nowUtc: now,
    variant: eco.variant,
    shiny: eco.shiny,
    biome: world.biomeKeyOf(eco.cellX, eco.cellY),
    personal: eco.personal,
    hidden: eco.behavior == EcoBehavior.hidden,
  );
  veil?.noteCapture(eco);
  state.add('item.ectoplasm', ectoplasm + sky.ecto);
  state.recordEvent('capture', species.type.name, 1);
  final b = state.balance;
  return (first: first, up: state.gainXp((tuningXp(level, b) * sky.xpMult).round() + (first ? b.firstCapture : 0), now));
}
