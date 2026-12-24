import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/player/game_session.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/player/progression.dart';
import 'package:kenoma/save/ksv1.dart';
import 'package:kenoma/save/ksv_save_store.dart';
import 'package:kenoma/save/migrations.dart';
import 'package:kenoma/save/save_store.dart';
import 'package:kenoma/story/daily_quests.dart';

import '../support/fixtures.dart';

/// 1.0 (M9.3): o que pode dar errado com o save fora do jogo: versão antiga, disco cheio, app morto no meio da gravação, fuso
/// trocado e relógio para trás.
class _FullDisk extends MemorySaveStore {
  bool full = false;
  int writes = 0;

  @override
  Future<void> write(Map<String, dynamic> json) async {
    if (full) throw const FileSystemException('No space left on device');
    writes++;
    return super.write(json);
  }
}

void main() {
  final data = loadGameData();
  Future<GameSession> open(SaveStore store, {int now = 1798416000}) =>
      GameSession.open(store: store, startInventory: data.startInventory, balance: data.progress, nowUtc: () => now, nextInt: (n) => 0, appVersion: '1.0.0');

  final saves = [for (final f in Directory('test/fixtures').listSync().whereType<File>()) if (f.uri.pathSegments.last.startsWith('save_v')) f]..sort((a, b) => a.path.compareTo(b.path));

  for (final f in saves) {
    test('${f.uri.pathSegments.last}: chega à versão atual sem perder criatura, item nem nível, e volta igual do disco', () async {
      final old = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      final store = MemorySaveStore()..json = old;
      final s = await open(store);
      await s.flush();
      expect(store.json!['schema_version'], saveSchemaVersion);
      final before = [for (final c in old['collection'] as List? ?? const []) (c as Map)['uid']];
      expect([for (final c in s.state.collection) c.uid], containsAll(before));
      expect(s.state.playerLevel, greaterThanOrEqualTo((old['player'] as Map?)?['level'] as int? ?? 1));
      expect(s.state.seed, isNotNull);
      final again = GameState.fromJson(migrateSave(jsonDecode(jsonEncode(store.json)) as Map<String, dynamic>), data.progress)..appVersion = '1.0.0'; // a versão é de quem abre, não do save
      expect(jsonEncode(again.toJson(1)), jsonEncode(s.state.toJson(1)));
    });
  }

  test('um save de versão futura passa pela migração sem mudar nada', () async {
    final store = MemorySaveStore();
    final s = await open(store);
    await s.flush();
    final future = {...store.json!, 'schema_version': saveSchemaVersion + 1, 'campo_do_futuro': 7};
    expect(migrateSave(future), future);
  });

  test('disco cheio: avisa uma vez, o jogo segue e a gravação volta sozinha quando houver espaço', () async {
    final store = _FullDisk();
    final s = await open(store);
    await s.flush();
    final told = <Exception>[];
    s.onSaveFailed = told.add;
    store.full = true;
    s.state.add('item.chalk', 3);
    await s.flush();
    s.state.add('item.chalk', 2);
    await s.flush();
    expect(told, hasLength(1), reason: 'um aviso por sequência de falhas');
    store.full = false;
    s.state.add('item.chalk', 1);
    await s.flush();
    expect(((store.json!['inventory'] as Map)['item.chalk'] as int), s.state.count('item.chalk'));
    store.full = true;
    s.state.add('item.chalk', 1);
    await s.flush();
    expect(told, hasLength(2));
  });

  group('app morto no meio da gravação', () {
    late Directory dir;
    late KsvSaveStore store;
    Map<String, dynamic> n(int v) => {'n': v};
    setUp(() async {
      dir = Directory.systemTemp.createTempSync('kenoma_morto');
      store = KsvSaveStore(dir);
      for (var i = 1; i <= 3; i++) {
        await store.write(n(i));
      }
    });
    tearDown(() => dir.deleteSync(recursive: true));

    // Os três pontos em que a troca das cópias pode parar, na ordem em que ela acontece.
    final stops = <String, (void Function(), int)>{
      'depois do temporário': (() => File('${dir.path}/save.ksv.tmp').writeAsBytesSync(encodeKsv(n(4))), 3),
      'depois de girar a anterior': (() {
        File('${dir.path}/save.ksv.tmp').writeAsBytesSync(encodeKsv(n(4)));
        store.previous.renameSync(store.oldest.path);
      }, 3),
      'depois de girar a atual': (() {
        File('${dir.path}/save.ksv.tmp').writeAsBytesSync(encodeKsv(n(4)));
        store.previous.renameSync(store.oldest.path);
        store.current.renameSync(store.previous.path);
      }, 3),
    };
    for (final e in stops.entries) {
      test('${e.key}: abre a última inteira e a próxima gravação sai normal', () async {
        e.value.$1();
        expect(await KsvSaveStore(dir).read(), n(e.value.$2));
        await store.write(n(5));
        expect(await store.read(), n(5));
        expect(decodeKsv(store.previous.readAsBytesSync()), n(3));
      });
    }
  });

  test('fuso trocado para oeste não abre o dia de novo; o dia seguinte abre', () {
    expect(sameDay(null, 10), isFalse);
    expect(sameDay(10, 10), isTrue);
    expect(sameDay(10, 9), isTrue);
    expect(sameDay(10, 11), isFalse);
    expect(sameDay(10, 5), isFalse, reason: 'só o relógio do debug volta tanto');
    final d = DailyState();
    bool ensure(int day) => d.ensure(today: day, seed: 1, epochId: 12, level: 5, forum: data.forum);
    expect(ensure(100), isTrue);
    d.quests.first.claimed = true;
    expect(ensure(99), isFalse);
    expect(ensure(100), isFalse);
    expect(d.quests.first.claimed, isTrue, reason: 'o pedido entregue continua entregue');
    expect(ensure(101), isTrue);
  });
}
