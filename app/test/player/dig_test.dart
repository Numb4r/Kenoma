import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/seed.dart';
import 'package:kenoma/data/field_data.dart';
import 'package:kenoma/player/dig.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/world/world_points.dart';

import '../support/fixtures.dart';

/// 1.0 (M5): a escavação. A parede sai do ponto; a faixa, do nível e da ferramenta; o par de minério, da seed do grupo.
void main() {
  final data = loadGameData();
  final b = data.field.dig;
  final seed = seedGlobal('KENOMA-TESTE');
  WorldPoint at(int uid) => WorldPoint(kind: kDigPoint, uid: uid, x: 1000, y: 1000, window: 1, startUtc: 0, endUtc: 21600);
  DigWall wall(int uid, {int power = 1, OreTier? tier, String? biome = 'urban'}) => DigWall.of(at(uid), b, seed: seed, biome: biome, tier: tier ?? b.tiers.first, power: power);
  GameState player(int level) => GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = level;

  test('cada grupo tem um minério de cada par, e os dois lados existem em algum mundo', () {
    for (final t in b.tiers.where((t) => t.ores.length > 1)) {
      final seen = {for (var i = 0; i < 40; i++) oreOf(seedGlobal('GRUPO-$i'), t)};
      expect(seen, t.ores.toSet(), reason: 'faixa ${t.n}');
      expect(oreOf(seed, t), oreOf(seed, t));
    }
  });

  test('as receitas do metal que não existe neste mundo ficam de fora', () {
    for (final t in b.tiers.where((t) => t.ores.length > 1)) {
      final here = oreOf(seed, t).split('.').last, other = t.ores.firstWhere((o) => !o.endsWith(here)).split('.').last;
      expect(oreExists(seed, b, data.recipes['recipe.sigil.ingot.$here']!), isTrue);
      expect(oreExists(seed, b, data.recipes['recipe.sigil.ingot.$other']!), isFalse);
    }
    expect(oreExists(seed, b, data.recipes['recipe.seal.simple']!), isTrue);
  });

  test('a faixa sobe com o nível e com a ferramenta da anterior', () {
    final s = player(1);
    expect((pickTier(s, b), reachableTier(s, b).n), (0, 1));
    s.levelOverride = 20;
    expect(reachableTier(s, b).n, 1, reason: 'sem a pá não passa da primeira');
    s.add(b.tiers[0].tools.first, 1);
    expect(reachableTier(s, b).n, 2);
    s.add(b.tiers[1].tools.last, 1);
    expect((pickTier(s, b), reachableTier(s, b).n), (2, 3));
    s.levelOverride = 6;
    expect(reachableTier(s, b).n, 2, reason: 'o nível segura');
  });

  test('a mesma parede para o mesmo ponto; outro ponto, outra', () {
    String key(DigWall w) => '${w.depth} ${w.hard} ${[for (final f in w.finds) '${f.item}@${f.col},${f.row}']}';
    expect(key(wall(7)), key(wall(7)));
    expect(key(wall(8)), isNot(key(wall(7))));
  });

  test('todo achado se alcança com o pincel dentro da firmeza, em quinhentas paredes', () {
    for (var i = 0; i < 500; i++) {
      final w = wall(i, power: 0);
      expect(w.finds.length, inInclusiveRange(1, b.finds.$2));
      var brush = 0;
      for (final f in w.finds) {
        expect(w.isHard(f.col, f.row), isFalse, reason: 'parede $i');
        brush += w.layer(f.col, f.row);
      }
      expect(brush, lessThanOrEqualTo(b.firmness), reason: 'parede $i');
    }
  });

  test('o pincel nunca racha; a picareta racha às vezes', () {
    var brushed = 0, cracked = 0, whole = 0;
    for (var i = 0; i < 300; i++) {
      final w = wall(i);
      for (final f in w.finds) {
        while (w.layer(f.col, f.row) > 0 && !w.over) {
          if (w.strike(DigTool.brush, f.col, f.row) == Strike.cracked) brushed++;
        }
      }
      final p = wall(i, power: 3);
      for (final f in p.finds) {
        while (p.layer(f.col, f.row) > 0 && !p.over) {
          p.strike(DigTool.pick, f.col, f.row);
        }
      }
      cracked += p.finds.where((f) => f.cracked).length;
      whole += p.finds.where((f) => f.found && !f.cracked).length;
    }
    expect(brushed, 0);
    expect(cracked, greaterThan(20));
    expect(whole, greaterThan(cracked));
  });

  test('a parede acaba com a firmeza; o ponto se fecha uma vez só', () {
    final w = wall(3);
    var n = 0;
    while (!w.over) {
      w.strike(DigTool.pick, n % b.cols, (n ~/ b.cols) % b.rows);
      n++;
    }
    expect(w.strike(DigTool.brush, 0, 0), Strike.over);
    final s = player(5);
    final loot = finishDig(s, at(3), w, 1796000000);
    expect(loot, w.loot());
    expect({for (final e in loot.entries) e.key: s.count(e.key)}, loot);
    expect(finishDig(s, at(3), w, 1796000000), isEmpty);
    expect(loot.keys.every((k) => data.craft.item(k) != null), isTrue);
  });

  test('o detector bate mais rápido perto e cala longe', () {
    expect(detectorPulseS(b.detectorM + 1, b), isNull);
    expect(detectorPulseS(5, b)!, lessThan(detectorPulseS(100, b)!));
  });

  test('três lascas do mesmo fóssil fazem um inteiro', () {
    final s = player(8);
    expect(assembleFossil(s, b, kFossils.first), isFalse);
    s.add(fossilChip(kFossils.first), b.fossilPieces);
    expect(assembleFossil(s, b, kFossils.first), isTrue);
    expect((s.count(kFossils.first), s.count(fossilChip(kFossils.first))), (1, 0));
  });
}
