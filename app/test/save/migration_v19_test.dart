import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/player/field_state.dart';
import 'package:kenoma/player/game_session.dart';
import 'package:kenoma/player/songs.dart';
import 'package:kenoma/save/backup.dart';
import 'package:kenoma/save/migrations.dart';
import 'package:kenoma/save/save_store.dart';

import '../support/fixtures.dart';

/// 1.0 (M5): as canções, a estabilidade e o que se faz em campo entram no save. Um save v18 abre com tudo vazio e o resto
/// igual; o lugar da bolha e os vínculos ficam em chaves próprias, que o backup tira.
void main() {
  const now = 1796000000;
  final v18 = {...migrateSave(jsonDecode(File('test/fixtures/save_v11_0241.json').readAsStringSync()) as Map<String, dynamic>), 'schema_version': 18}
    ..remove('songs')
    ..remove('field');

  Future<GameSession> open(Map<String, dynamic> json) => GameSession.open(
        store: MemorySaveStore()..json = jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
        startInventory: {},
        balance: loadProgressBalance(),
        nowUtc: () => now,
        nextInt: (n) => 0,
        appVersion: '1.0.0+90',
      );

  test('v18 vira v19 com canções e campo vazios, e o resto passa igual', () async {
    final out = migrateSave(v18);
    for (final k in v18.keys.where((k) => k != 'schema_version')) {
      expect(out[k], v18[k], reason: 'o campo $k passa sem mudar');
    }
    final s = (await open(v18)).state;
    expect([s.songs.known, s.songs.bubble, s.field.constellations, s.field.bonds, s.field.lure, s.field.expeditions], [isEmpty, isNull, isEmpty, isEmpty, isNull, isEmpty]);
    expect(s.collection.every((c) => c.stability == 0), isTrue);
    expect(s.collection.length, (v18['collection'] as List).length);
  });

  test('tudo vai e volta pelo save, e o backup não leva o lugar da bolha nem os vínculos', () async {
    final s = (await open(v18)).state;
    final uid = s.collection.first.uid;
    s
      ..songs.known.add('chuva')
      ..songs.played['chuva'] = now - 10
      ..songs.bubble = const SongBubble(song: 'chuva', fromUtc: now - 10, untilUtc: now + 100, x: 777123.5, y: 555321.25)
      ..field.constellations.add('elemental')
      ..field.bonds['123'] = BondState(affinity: 3, lastDay: 20000)
      ..field.lure = const LureState(item: 'item.lure.common', fromUtc: now)
      ..field.expeditions.add(Expedition(uid: uid, biome: 'green', fromUtc: now, untilUtc: now + 7200))
      ..field.useEcto(20000, 2)
      ..replaceCreature(s.creature(uid)!.stabilized());
    final json = s.toJson(now);
    final r = (await open(json)).state;
    expect([r.songs.known, r.songs.played['chuva'], r.songs.bubble!.x, r.songs.bubble!.untilUtc], [{'chuva'}, now - 10, 777123.5, now + 100]);
    expect([r.field.constellations, r.field.bonds['123']!.affinity, r.field.lure!.item, r.field.expeditions.single.biome], [{'elemental'}, 3, 'item.lure.common', 'green']);
    expect((r.field.ectoUsedOn(20000), r.field.ectoUsedOn(20001), r.creature(uid)!.stability), (2, 0, 1));
    expect(r.busy(uid), isTrue, reason: 'quem está em expedição não entra em mais nada');

    final back = readBackup(exportBackup(json));
    expect([back.containsKey(kSongsAtKey), back.containsKey(kBondsKey)], [false, false]);
    expect(jsonEncode(back), isNot(contains('777123')));
    final b = (await open(back)).state;
    expect([b.songs.known, b.songs.bubble, b.field.bonds], [{'chuva'}, isNull, isEmpty], reason: 'sem o lugar, a bolha acabou; quem se juntou volta na coleção');
  });
}
