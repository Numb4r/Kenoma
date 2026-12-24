import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/crafting/quality.dart';
import 'package:kenoma/player/attributes.dart';
import 'package:kenoma/player/field_actions.dart';
import 'package:kenoma/player/field_state.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/player/lot.dart';
import 'package:kenoma/world/world_points.dart';

import '../support/fixtures.dart';

/// 1.0 (M5): Constelações, estabilidade, companheiro, vínculo, lures e expedições.
void main() {
  final data = loadGameData();
  final f = data.field;
  const t = 1796000000;
  const key = 77;

  GameState make(List<String> species, {int level = 12}) {
    final s = GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = level;
    for (final (i, id) in species.indexed) {
      s.collection.add(CreatureInstance(uid: 'c$i', speciesId: id, level: 10, capturedUtc: t));
      if (i < 3) s.circle.add('c$i');
    }
    return s;
  }

  const point = WorldPoint(kind: kDwellerPoint, uid: 123456789, x: 1000, y: 1000, window: 0, startUtc: 0, endUtc: null);

  group('Constelações', () {
    test('doze de tipo ou família e duas mistas, com nome, efeito e pista', () {
      expect(f.constellations.length, 14);
      expect(f.constellations.map((c) => c.id).toSet().length, 14);
      for (final c in f.constellations) {
        expect([c.name, c.about, c.hint].every((x) => x.isNotEmpty), isTrue, reason: c.id);
        expect(c.abilityMult != 1 || c.wanderMult != 1 || c.noResistance.isNotEmpty, isTrue, reason: '${c.id} faz alguma coisa');
      }
    });

    test('três Soot aumentam a Aura deles; dois não', () {
      final base = mapAbilitiesOf(make(['soot.eco', 'soot.eco', 'frond.eco']), data).auraBonusM;
      expect(mapAbilitiesOf(make(['soot.eco', 'soot.eco', 'soot.eco']), data).auraBonusM, base * 1.5);
    });

    test('a primeira vez entra no Grimório, uma vez só', () {
      final s = make(['soot.eco', 'soot.eco', 'soot.eco']);
      expect([for (final c in discoverConstellations(s, data)) c.id], ['tri_soot']);
      expect(discoverConstellations(s, data), isEmpty);
      expect(s.field.constellations, {'tri_soot'});
    });

    test('Luz e Sombra tiram a resistência dos Espectrais, e só deles', () {
      final s = make(['glare.eco', 'shade.eco']);
      expect(constellationTuning(s, data, 'spectral').noResistance, isTrue);
      expect(constellationTuning(s, data, 'fire').noResistance, isFalse);
    });
  });

  group('Estabilidade', () {
    test('três graus, pagos em Essência do tipo, cada um com mais Poder', () {
      final s = make(['soot.eco']);
      final before = powerOf(s.creature('c0')!, data);
      expect(stabilize(s, data, 'c0'), isFalse, reason: 'sem Essência');
      s.add('item.essence.fire', f.stabilityCost.fold(0, (a, b) => a + b));
      final powers = [for (var i = 0; i < 3; i++) if (stabilize(s, data, 'c0')) powerOf(s.creature('c0')!, data)];
      expect(powers, [for (final p in f.stabilityPower) (before * (1 + p / 100)).round()]);
      expect(s.count('item.essence.fire'), 0);
      expect(stabilityCost(s.creature('c0')!, data), isNull);
      expect(stabilize(s, data, 'c0'), isFalse);
    });

    test('o terceiro grau dá um Traço acima do teto, sempre o mesmo', () {
      final s = make(['soot.eco'])..add('item.essence.fire', 99);
      expect(traitKeysOf(s.creature('c0')!, data), isEmpty);
      for (var i = 0; i < 3; i++) {
        stabilize(s, data, 'c0');
      }
      final c = s.creature('c0')!;
      expect(traitKeysOf(c, data), hasLength(1));
      expect(traitKeysOf(c, data), traitKeysOf(c, data));
      expect(traitsOf(c, data).single.name, isNotEmpty);
    });
  });

  test('a frente do Círculo é quem anda ao lado, e se troca', () {
    final s = make(['soot.eco', 'rill.eco']);
    expect(companionOf(s)!.uid, 'c0');
    expect(leadCircle(s, 'c1'), isTrue);
    expect((companionOf(s)!.uid, s.circle), ('c1', s.circle));
    expect(s.circle, ['c1', 'c0']);
    expect(leadCircle(s, 'zz'), isFalse);
  });

  group('Vínculo', () {
    test('uma oferenda por dia; com a afinidade cheia ele vem sem selo', () {
      final s = make([]);
      final item = f.offerings.first;
      expect(offer(s, data, point, 'frond.spirit', item, 100, t, level: 5), OfferResult.missing);
      s.add(item, 20);
      expect(offer(s, data, point, 'frond.spirit', item, 100, t, level: 5), OfferResult.ok);
      expect(offer(s, data, point, 'frond.spirit', item, 100, t, level: 5), OfferResult.today);
      expect(offer(s, data, point, 'frond.spirit', item, 99, t, level: 5), OfferResult.today, reason: 'relógio para trás não rende');
      var day = 100, r = OfferResult.ok;
      while (r == OfferResult.ok) {
        r = offer(s, data, point, 'frond.spirit', item, ++day, t, level: 5);
      }
      expect(r, OfferResult.joined);
      expect(day - 99, inInclusiveRange(3, f.bondDays), reason: 'no máximo os dias do dado; o desejo do dia vale dois');
      expect((s.collection.single.speciesId, s.collection.single.level), ('frond.spirit', 5));
      expect(offer(s, data, point, 'frond.spirit', item, day + 1, t, level: 5), OfferResult.already);
    });

    test('um dia em cada três ele quer a preferida', () {
      final days = [for (var d = 0; d < 300; d++) dwellerWish(f, point, 'frond.spirit', d) != null];
      expect(days.where((x) => x).length, inInclusiveRange(70, 130));
    });
  });

  group('Lures', () {
    bool never(int t) => false;
    test('o resultado sai do tempo: abrir uma ou dez vezes dá o mesmo, e só quem armou recebe', () {
      final s = make([])..add('item.lure.common', 1);
      expect(setLure(s, f, 'item.scrap', t), isFalse);
      expect(setLure(s, f, 'item.lure.common', t), isTrue);
      expect(s.count('item.lure.common'), 0);
      final now = t + 12 * 3600;
      List<int> ids(GameState s, int k) => [for (final v in lureVisitors(s, data, k, now, night: never)) v.uid];
      final once = ids(s, key);
      for (var h = 0; h <= 12; h++) {
        lureVisitors(s, data, key, t + h * 3600, night: never);
      }
      expect(ids(s, key), once);
      expect(ids(s, key + 1), isNot(once), reason: 'o do outro jogador é outro sorteio');
    });

    test('a chance do dado aparece em mil iscas, e a decoração a aumenta até o teto', () {
      double mean(GameState s) {
        var n = 0;
        for (var i = 0; i < 1000; i++) {
          s.field.lure = LureState(item: 'item.lure.common', fromUtc: t + i * 100000);
          n += lureVisitors(s, data, key, t + i * 100000 + 12 * 3600, night: never).length;
        }
        return n / 1000;
      }

      final def = f.lure('item.lure.common')!;
      final s = make([]);
      expect(mean(s), closeTo(def.hours * def.chance, 0.25));
      final decor = data.home.pieces.values.firstWhere((p) => p.decor).item;
      s.home.lot.placed.addAll([for (var i = 0; i < 40; i++) Placement(uid: i, item: decor, x: i, y: 0)]);
      expect(decorPct(s, data), f.lureDecorMaxPct);
      expect(mean(s), closeTo(def.hours * def.chance * (1 + f.lureDecorMaxPct / 100), 0.3));
    });

    test('quem esperou demais vai embora, e a vigília só chama à noite', () {
      final s = make([])..field.lure = const LureState(item: 'item.lure.common', fromUtc: t);
      expect(lureVisitors(s, data, key, t + 12 * 3600 + f.lureKeepS, night: never), isEmpty);
      s.field.lure = const LureState(item: 'item.lure.vigil', fromUtc: t);
      expect(lureVisitors(s, data, key, t + 12 * 3600, night: never), isEmpty);
      expect(lureVisitors(s, data, key, t + 12 * 3600, night: (_) => true), isNotEmpty);
    });
  });

  group('Expedições', () {
    test('só a lugar visitado, com quem está livre, até o limite', () {
      final s = make(['soot.eco', 'soot.eco', 'soot.eco', 'rill.eco', 'rill.eco', 'rill.eco']);
      final h = f.expeditionH.first;
      expect(sendExpedition(s, f, 'c3', 'green', h, t, places: {'urban'}), ExpeditionResult.unknownPlace);
      expect(sendExpedition(s, f, 'c0', 'urban', h, t, places: {'urban'}), ExpeditionResult.busy, reason: 'está no Círculo');
      expect(sendExpedition(s, f, 'c3', 'urban', h, t, places: {'urban'}), ExpeditionResult.ok);
      expect(s.busy('c3'), isTrue);
      expect(sendExpedition(s, f, 'c3', 'urban', h, t, places: {'urban'}), ExpeditionResult.busy);
      expect(sendExpedition(s, f, 'c4', 'urban', h, t, places: {'urban'}), ExpeditionResult.ok);
      expect(sendExpedition(s, f, 'c5', 'urban', h, t, places: {'urban'}), ExpeditionResult.full);
    });

    test('volta na hora, com um material por hora e o Poder ajudando; a Bolsa cheia manda ao Armazém', () {
      final s = make(['a', 'b', 'c', 'rill.eco'])..accept = ((key, n) => 0);
      final h = f.expeditionH.last;
      sendExpedition(s, f, 'c3', 'water', h, t, places: {'water'});
      expect(receiveExpedition(s, data, 'c3', t + h * 3600 - 1, power: 80), isNull);
      final loot = receiveExpedition(s, data, 'c3', t + h * 3600, power: 80)!;
      expect(loot.values.fold(0, (a, b) => a + b), h + 2);
      expect({for (final e in loot.entries) stackKey(e.key, Quality.common): e.value}, s.home.storage);
      expect(s.busy('c3'), isFalse);
      expect(receiveExpedition(s, data, 'c3', t + h * 3600, power: 80), isNull);
    });
  });
}
