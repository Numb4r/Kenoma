/// 1.0 (M5): a escavação (GDD, "Escavação" e "Linha de minérios"). O ponto sai da seed, igual para o grupo; o que há na
/// parede sai do ponto e da faixa de cada jogador, e cada um cava a sua. A parede é uma grade de células com camadas: a
/// picareta abre rápido e pode rachar o achado, o pincel tira uma camada só e nunca racha, e cada golpe gasta a firmeza.
/// Dart puro.
library;

import 'dart:math' as math;

import '../core/fnv.dart';
import '../core/pcg32.dart';
import '../data/field_data.dart';
import '../data/game_data.dart' show Recipe;
import '../crafting/quality.dart';
import '../veil/build.dart' show lucky;
import '../world/world_points.dart';
import 'field_actions.dart' show kAncientVariant;
import 'game_state.dart';

const kDigPoint = 'dig';
const kDetectorItem = 'item.tool.detector';
const kBrushItem = 'item.tool.brush';
const kFossils = ['item.fossil.dickinsonia', 'item.fossil.charnia', 'item.fossil.tribrachidium'];
String fossilChip(String fossil) => '$fossil.chip';

/// O minério que existe na faixa [t] neste mundo: a seed do grupo escolhe um do par.
String oreOf(int seed, OreTier t) => t.ores[hashMod(fnv1a64([seed, salt('ore'), t.n]), t.ores.length)];

/// A receita [r] só fala de minérios, lingotes e ferramentas que existem neste mundo (o outro metal do par não aparece aqui).
bool oreExists(int seed, DigBalance b, Recipe r) {
  for (final t in b.tiers) {
    if (t.ores.length < 2) continue;
    final here = oreOf(seed, t).split('.').last;
    for (final o in t.ores) {
      final metal = o.split('.').last;
      if (metal != here && [r.outId, ...r.inputs.keys].any((id) => id.endsWith('.$metal') && !id.startsWith('item.essence') && !id.startsWith('item.dust'))) return false;
    }
  }
  return true;
}

/// O degrau da melhor ferramenta de cavar do jogador (1 a 7), ou 0 sem nenhuma.
int pickTier(GameState s, DigBalance b) => b.tiers.reversed.where((t) => t.tools.any((i) => s.count(i) > 0)).firstOrNull?.n ?? 0;

/// A faixa que o jogador alcança: a maior do nível dele cuja faixa anterior já deu uma ferramenta.
OreTier reachableTier(GameState s, DigBalance b) => b.tiers.lastWhere((t) => t.dug && s.playerLevel >= t.level && pickTier(s, b) >= t.n - 1, orElse: () => b.tiers.first);

class DigFind {
  DigFind({required this.item, required this.col, required this.row});

  final String item;
  final int col, row;
  bool found = false, cracked = false;
}

enum DigTool { pick, brush }

enum Strike { open, nothing, hard, found, cracked, over }

class DigWall {
  DigWall._(this._b, this._h, this.power, this.depth, this.hard, this.finds, this.firmness);

  /// A parede do ponto [p] para quem alcança a faixa [tier] com uma picareta de degrau [power].
  factory DigWall.of(WorldPoint p, DigBalance b, {required int seed, required String? biome, required OreTier tier, required int power, double firmer = 0}) {
    final rng = Pcg32(fnv1a64([p.uid, salt('wall')]), saltKenoma);
    int roll(int n) => (rng.nextFloat() * n).floor().clamp(0, n - 1);
    final n = b.cols * b.rows;
    final depth = [for (var i = 0; i < n; i++) 1 + roll(3)];
    final hard = [for (var i = 0; i < n; i++) roll(100) < 12 ? 2 + roll(2) : 1];
    final table = b.tables[biome] ?? b.tables['default'] ?? const [];
    final count = b.finds.$1 + roll(b.finds.$2 - b.finds.$1 + 1);
    final cells = <int>{};
    final finds = <DigFind>[];
    for (var i = 0; i < count; i++) {
      final item = pickWeighted(table, roll);
      var c = roll(n);
      while (!cells.add(c)) {
        c = (c + 1) % n;
      }
      if (item == null) continue;
      hard[c] = 1; // o que se procura nunca fica atrás da camada que ninguém abre
      final id = switch (item) { 'ore' => oreOf(seed, tier), 'fossil' => fossilChip(kFossils[roll(kFossils.length)]), _ => item };
      finds.add(DigFind(item: id, col: c % b.cols, row: c ~/ b.cols));
    }
    return DigWall._(b, p.uid, power, depth, hard, finds, (b.firmness * (1 + firmer)).round());
  }

  final DigBalance _b;
  final int _h;
  final int power;

  /// Camadas que faltam em cada célula (0: aberta) e a dureza dela (o degrau de picareta que a abre).
  final List<int> depth, hard;
  final List<DigFind> finds;
  int firmness;
  var _strikes = 0;

  int get cols => _b.cols;
  int get rows => _b.rows;
  int layer(int col, int row) => depth[row * cols + col];
  bool isHard(int col, int row) => hard[row * cols + col] > math.max(1, power);
  bool get over => firmness <= 0 || finds.every((f) => f.found);

  DigFind? findAt(int col, int row) => finds.where((f) => f.col == col && f.row == row).firstOrNull;

  Strike _dig(int col, int row, int by, {required bool risky}) {
    final i = row * cols + col;
    if (depth[i] <= 0) return Strike.nothing;
    if (hard[i] > math.max(1, power)) return Strike.hard;
    final blunt = risky && by > depth[i]; // a picareta foi mais fundo do que faltava
    depth[i] = math.max(0, depth[i] - by);
    final f = findAt(col, row);
    if (depth[i] > 0 || f == null || f.found) return Strike.open;
    f.found = true;
    f.cracked = blunt && hashMod(fnv1a64([_h, i, _strikes]), 100) < _b.crackPct;
    return f.cracked ? Strike.cracked : Strike.found;
  }

  /// Um golpe em ([col], [row]). A picareta tira duas camadas ali e uma em volta por 2 de firmeza; o pincel, uma por 1.
  Strike strike(DigTool tool, int col, int row) {
    if (over) return Strike.over;
    _strikes++;
    if (tool == DigTool.brush || power <= 0) {
      firmness -= 1;
      return _dig(col, row, 1, risky: false);
    }
    firmness -= 2;
    final results = [
      _dig(col, row, 2, risky: true),
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)])
        if (col + dx >= 0 && col + dx < cols && row + dy >= 0 && row + dy < rows) _dig(col + dx, row + dy, 1, risky: true),
    ];
    for (final r in const [Strike.found, Strike.cracked]) {
      if (results.contains(r)) return r;
    }
    return results.first;
  }

  /// O que sai da parede: o achado inteiro; o rachado vira Sucata.
  Map<String, int> loot() {
    final out = <String, int>{};
    for (final f in finds.where((f) => f.found)) {
      final id = f.cracked ? 'item.scrap' : f.item;
      out[id] = (out[id] ?? 0) + 1;
    }
    return out;
  }
}

/// Fecha a escavação do ponto [p]: o que se achou entra na Bolsa e o ponto some para este jogador.
/// [fx]: os efeitos da build e do ofício (`quality_pct`, `fossil_pct`).
Map<String, int> finishDig(GameState s, WorldPoint p, DigWall w, int now, {Map<String, double> fx = const {}}) {
  if (s.isDone(p.uid)) return const {};
  final loot = w.loot();
  for (final (i, e) in [...loot.entries].indexed) {
    if (e.key.endsWith('.chip') && lucky(fx['fossil_pct'], [p.uid, i])) loot[e.key] = e.value * 2;
    s.add(e.key, loot[e.key]!, q: lucky(fx['quality_pct'], [p.uid, i, 1]) ? Quality.good : Quality.common);
  }
  s.markDone(p.uid, now);
  s.recordEvent('dig', '', 1);
  return loot;
}

/// O intervalo entre os toques do detector a [m] metros do ponto, em segundos (de perto, mais rápido), ou `null` longe
/// demais. É só alerta: ele não diz para que lado.
double? detectorPulseS(double m, DigBalance b) => m > b.detectorM ? null : 0.35 + 3.15 * (m / b.detectorM);

/// Monta o fóssil inteiro com as lascas. `false` se faltam.
bool assembleFossil(GameState s, DigBalance b, String fossil) => s.craft({fossilChip(fossil): b.fossilPieces}, fossil, 1);

/// Acorda na Mesa de fósseis o Eco Antigo do fóssil inteiro [fossil], por [DigBalance.reviveEcto] de Ectoplasma. `null` se
/// falta algo.
CreatureInstance? reviveFossil(GameState s, DigBalance b, String fossil, int now) {
  final family = b.fossilFamily[fossil];
  if (family == null || !s.spend({fossil: 1, 'item.ectoplasm': b.reviveEcto})) return null;
  final id = '$family.eco', n = s.story.count('fossil_revived');
  final c = CreatureInstance(uid: 'fossil-$now-$n', speciesId: id, level: s.playerLevel.clamp(1, s.balance.levelCapFor(id)), capturedUtc: now, variant: kAncientVariant);
  s.addCreature(c);
  s.markSeen(id, variant: kAncientVariant);
  s.recordEvent('fossil_revived', '', 1);
  return c;
}
