import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/pcg32.dart';
import 'package:kenoma/veil/exposure.dart';
import 'package:kenoma/veil/incursion.dart';
import 'package:kenoma/veil/rift.dart';
import 'package:kenoma/veil/sigils.dart';
import 'package:kenoma/veil/veil_state.dart';
import 'package:kenoma/world/world_points.dart';

/// 1.0 (M6): as regras puras do fim de jogo, com vetores fixos.
void main() {
  const line = Sigil(id: 'a', name: 'A', points: [(0, 0), (1, 1)]);
  const vee = Sigil(id: 'v', name: 'V', points: [(0, 0), (0.5, 1), (1, 0)]);
  const zed = Sigil(id: 'z', name: 'Z', points: [(0, 0), (1, 0), (0, 1), (1, 1)]);
  const all = [line, vee, zed];

  List<Pt> hand(Sigil s, {double noise = 0.03, double scale = 180, bool reverse = false}) {
    final rng = Pcg32(7, 1);
    final n = normalizeStroke(s.points)!;
    final out = [for (final p in n) (90 + scale * (p.$1 + noise * (rng.nextFloat() - 0.5)), 300 + scale * (p.$2 + noise * (rng.nextFloat() - 0.5)))];
    return reverse ? out.reversed.toList() : out;
  }

  group('sigilos', () {
    test('o traço certo passa em qualquer lugar, tamanho e sentido; o de outro sigilo não', () {
      for (final s in all) {
        expect(sigilScore(hand(s), s), greaterThan(kSigilPass), reason: s.id);
        expect(sigilScore(hand(s, reverse: true, scale: 60), s), greaterThan(kSigilPass), reason: s.id);
        for (final o in all.where((o) => o != s)) {
          expect(sigilScore(hand(s), o), lessThan(kSigilPass), reason: '${s.id} contra ${o.id}');
        }
      }
      expect(sigilScore(const [(3, 3)], vee), 0, reason: 'um toque não é traço');
      expect(sigilScore(const [(3, 3), (3, 3)], vee), 0);
    });

    test('a rodada cresce com o nível, com falsos só a partir do 20, nunca nas pontas', () {
      const b = SigilBalance();
      final easy = sigilCues(all, b, level: 5, rng: Pcg32(1, 1));
      final hard = sigilCues(all, b, level: 40, rng: Pcg32(1, 1), fakeMult: 2, reveal: 1);
      expect((easy.length, easy.where((c) => c.fake).length), (3, 0));
      expect(hard.where((c) => !c.fake).length, 7);
      expect(hard.where((c) => c.fake).length, 6);
      expect(hard.where((c) => c.marked).length, 1);
      expect(hard.first.fake || hard.last.fake, isFalse);
      expect(hard.firstWhere((c) => !c.fake).seconds, lessThan(easy.first.seconds));
      expect([for (final c in hard) c.sigil.id], [for (final c in sigilCues(all, b, level: 40, rng: Pcg32(1, 1), fakeMult: 2)) c.sigil.id], reason: 'mesma semente, mesma rodada');
    });

    test('acertar todos vence; deixar passar o falso é certo; desenhá-lo ou perder o tempo é erro', () {
      const cues = [SigilCue(sigil: line, seconds: 2), SigilCue(sigil: vee, seconds: 1, fake: true), SigilCue(sigil: zed, seconds: 2)];
      final s = SigilSession(cues: cues, errorsMax: 0);
      expect(s.draw(hand(zed)), SigilEvent.none, reason: 'traço errado não gasta a vez');
      expect(s.draw(hand(line)), SigilEvent.hit);
      expect(s.tick(1.1), SigilEvent.passed);
      expect(s.draw(hand(zed)), SigilEvent.hit);
      expect((s.won, s.lost), (true, false));

      final bad = SigilSession(cues: cues, errorsMax: 1)
        ..draw(hand(line))
        ..draw(hand(vee));
      expect((bad.errors, bad.over), (1, false));
      expect(bad.tick(3), SigilEvent.miss);
      expect((bad.lost, bad.won), (true, false));
    });
  });

  group('Exposição', () {
    const b = ExposureBalance();
    test('sobe, desce com o tempo, três vezes mais rápido em casa, e fica entre 0 e 100', () {
      final e = Exposure()..add(40, 1000, b);
      expect(e.at(1000 + 3600, b), closeTo(32, 0.01));
      expect(e.at(1000 + 3600, b, resting: true), closeTo(16, 0.01));
      expect(e.at(0, b), 40, reason: 'relógio para trás não muda');
      e.add(500, 1000, b);
      expect(e.value, 100);
      expect(e.at(1000 + 48 * 3600, b), 0);
      expect(b.bandOf(24.9), 0);
      expect(b.bandOf(75), 3);
    });

    test('o silêncio não deixa entrar, e o desconto vale', () {
      final e = Exposure()..hushUntil = 2000;
      expect(e.add(10, 1000, b), 0);
      expect(e.add(10, 2000, b, lessPct: 50), 5);
      final r = Exposure.fromJson(jsonDecode(jsonEncode(e.toJson())));
      expect((r.value, r.atUtc, r.hushUntil), (e.value, e.atUtc, e.hushUntil));
    });

    test('sussurro: nenhum nas faixas baixas, o mesmo por dez minutos', () {
      expect(whisperAt(1, 12, playerKey: 5, now: 600), isNull);
      final hits = [for (var i = 0; i < 200; i++) whisperAt(3, 12, playerKey: 5, now: i * 600)];
      expect(hits.whereType<int>().length, inInclusiveRange(55, 105));
      expect(whisperAt(3, 12, playerKey: 5, now: 601), whisperAt(3, 12, playerKey: 5, now: 1199));
    });
  });

  group('Fenda', () {
    const b = RiftBalance();
    WorldPoint point(int uid) => WorldPoint(kind: kRiftPoint, uid: uid, x: 0, y: 0, window: 3, startUtc: 3000000, endUtc: 3000000 + 12 * 86400);

    test('passa pelos seis estados na ordem, cresce um nível por dia até o teto e some depois da cicatriz', () {
      for (final uid in [11, 987654321, -5]) {
        final p = point(uid);
        final seen = <RiftStage>[];
        var top = 0, base = 0;
        for (var t = p.startUtc; t < p.endUtc!; t += 1800) {
          final r = riftAt(p, t, b, 12);
          if (r == null) continue;
          if (seen.isEmpty) base = r.level;
          if (seen.isEmpty || seen.last != r.stage) seen.add(r.stage);
          top = math.max(top, r.level);
          expect(r.collapseUtc, r.bornUtc + 43200 + 172800 + 259200 + 172800);
        }
        expect(seen, RiftStage.values);
        expect(top - base, 3);
        expect(base, inInclusiveRange(12, 34));
        expect(riftAt(p, p.startUtc - 1, b, 12), isNull);
      }
    });
  });

  group('Incursão', () {
    test('toda sala é alcançável, há descanso antes do guardião, e a mesma semente dá a mesma rota', () {
      for (var seed = 1; seed < 400; seed++) {
        final m = buildIncursion(seed * 7919, columns: seed.isEven ? 6 : 8);
        expect((m.rooms.first.length, m.rooms.last.length), (1, 1));
        expect(m.rooms.last.single.kind, RoomKind.guardian);
        expect(m.rooms[m.columns - 2].any((r) => r.kind == RoomKind.rest), isTrue);
        for (var c = 0; c < m.columns - 1; c++) {
          for (final r in m.rooms[c]) {
            expect(r.next, isNotEmpty);
            expect(r.next.every((k) => k >= 0 && k < m.rooms[c + 1].length), isTrue);
          }
          for (final to in m.rooms[c + 1]) {
            expect(m.rooms[c].any((r) => r.next.contains(to.row)), isTrue, reason: 'semente $seed, coluna ${c + 1}');
          }
        }
      }
      String key(int s) => [for (final c in buildIncursion(s, columns: 6).rooms) [for (final r in c) '${r.kind.name}${r.model}${r.next}'].join(',')].join('|');
      expect(key(42), key(42));
      expect(key(42), isNot(key(43)));
    });

    test('as salas usam os cinco modelos de cada tipo', () {
      final seen = <RoomKind, Set<int>>{};
      for (var s = 0; s < 200; s++) {
        for (final c in buildIncursion(s * 31 + 1, columns: 6).rooms) {
          for (final r in c) {
            (seen[r.kind] ??= {}).add(r.model);
          }
        }
      }
      for (final k in RoomKind.values) {
        expect(seen[k], {0, 1, 2, 3, 4}, reason: k.name);
      }
    });

    test('a corrida anda só por caminho aberto, soma o que ganhou e volta igual do save', () {
      final run = IncursionRun(hash: 0xF123456789ABCDEF, origin: IncursionOrigin.dungeon, theme: 'green', level: 14, startUtc: 100)..enter();
      expect(run.go(run.room.next.first), isFalse, reason: 'a sala ainda não foi vencida');
      run.win({'item.chalk': 2});
      expect(run.go(9), isFalse);
      expect(run.go(run.room.next.first), isTrue);
      run.win({'item.chalk': 1});
      final back = IncursionRun.fromJson(jsonDecode(jsonEncode(run.toJson())))!;
      expect((back.hash, back.loot['item.chalk'], back.path.length, back.cleared, back.room.kind), (run.hash, 3, 2, true, run.room.kind));
      while (!run.finished) {
        if (run.cleared) expect(run.go(run.room.next.first), isTrue);
        run.win(const {});
      }
      expect(run.path.length, 6);
    });
  });

  test('o estado do Véu vai e volta, e o lugar das coisas só no bloco do aparelho', () {
    final v = VeilState()
      ..exposure.value = 33
      ..spells.addAll({'hold'})
      ..spellSlots.addAll(['hold', '', '', ''])
      ..lines.add('circuits')
      ..pages.add('a.1')
      ..sealed['abc'] = 5
      ..dungeons['def'] = 9
      ..trades['fishing'] = 120;
    v.picks['circuits'] = [0, 2, -1];
    v.placed.add(Placed(kind: 'trap', id: '', x: 777123.5, y: 555.25, fromUtc: 10, untilUtc: 90, n: 1));
    final j = jsonEncode(v.toJson());
    for (final secret in ['777123', 'abc', 'def']) {
      expect(j.contains(secret), isFalse, reason: secret);
    }
    final r = VeilState.fromJson(jsonDecode(j), at: jsonDecode(jsonEncode(v.atJson())));
    expect([r.exposure.value, r.spells, r.spellSlots.first, r.lines, r.picks['circuits'], r.pages, r.sealed['abc'], r.dungeons['def'], r.trades['fishing'], r.placed.single.x], [33, {'hold'}, 'hold', ['circuits'], [0, 2, -1], {'a.1'}, 5, 9, 120, 777123.5]);
    r.prune(100);
    expect(r.placed, isEmpty);
    expect(VeilState().atJson(), isNull);
  });
}
