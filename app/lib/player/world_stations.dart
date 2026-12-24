/// 1.0 (M5): as estações espalhadas no mundo (GDD, "Estações"): quais dá para usar onde o jogador está, o Núcleo que uma
/// solta depois de alguns usos e o Núcleo cravado em casa. O lugar delas sai de [WorldPoints]. Dart puro.
library;

import '../crafting/conditions.dart';
import '../crafting/crafting_data.dart';
import '../crafting/loadout.dart' show loadoutEffects;
import '../data/field_data.dart';
import '../data/game_data.dart' show Recipe;
import '../world/world_points.dart';
import 'game_state.dart';

const kStationPrefix = 'station.';

/// Até onde se procura uma estação antes de a Bancada a substituir: ninguém fica sem a receita por morar longe.
const kStationSearchM = 1500.0;

/// As estações que dá para usar em ([x], [y]) (células z21) em [t]: a que está a até [touchM]; a Bancada, sempre; as sem
/// nenhuma a até [kStationSearchM]; as cravadas em casa, com o jogador nela ([atHome]); e a de sigilos, com a bateria
/// arcana no loadout.
({Set<String> usable, String? at}) stationsHere(GameState s, FieldData f, CraftingBook book, WorldPoints points, double x, double y, int t,
    {required double touchM, required bool atHome}) {
  final usable = {'bench', if (atHome) ...s.field.cores};
  String? at = atHome && s.field.cores.contains('bench') ? 'bench' : null; // cravada, a Bancada de casa vale como a da rua
  var best = double.infinity;
  for (final id in f.stationTypes.keys) {
    final kind = f.points['$kStationPrefix$id'];
    final p = kind == null ? null : points.near(kind, x, y, kStationSearchM, t).firstOrNull;
    if (p == null) {
      usable.add(id);
      continue;
    }
    final d = p.distanceM(x, y);
    if (d > touchM) continue;
    usable.add(id);
    if (d < best) (at, best) = (id, d);
  }
  if (loadoutEffects(s, book, t)['sigil_field']! > 0) usable.add('sigil');
  return (usable: usable, at: at);
}

/// Conta um uso da estação em que o jogador está, se a receita [r] é dela. No uso que completa o ciclo ela solta o Núcleo:
/// devolve o id dele, já na Bolsa. Se a Bolsa não o aceita, o próximo uso tenta de novo; com ele já cravado, não conta mais.
String? noteStationUse(GameState s, FieldData f, Recipe r, Here h) {
  final id = h.atStation, def = f.stationTypes[id];
  if (id == null || def == null || s.field.cores.contains(id) || id != (r.bench ? 'bench' : r.worldStation)) return null;
  final n = (s.field.stationUses[id] ?? 0) + 1;
  final gives = n >= def.coreUses && s.add(def.core, 1) > 0;
  s.field.stationUses[id] = gives ? 0 : n;
  s.changed();
  return gives ? def.core : null;
}

/// Crava em casa o Núcleo [item]: a estação dele passa a valer lá. `false` se não é um Núcleo, se já há um igual ou se
/// falta na Bolsa.
bool installCore(GameState s, FieldData f, String item) {
  final def = f.stationTypes.values.where((d) => d.core == item).firstOrNull;
  if (def == null || s.field.cores.contains(def.id) || !s.take(item)) return false;
  s.field.cores.add(def.id);
  s.recordEvent('core_installed', def.id, 1);
  s.changed();
  return true;
}
