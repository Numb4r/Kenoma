import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/epochs.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/data/region_loader.dart' show sha256Hex;
import 'package:kenoma/data/traffic_pack.dart';
import 'package:kenoma/data/visual_pack.dart';
import 'package:kenoma/net/map_http.dart';
import 'package:kenoma/net/region_catalog.dart';
import 'package:kenoma/net/region_manager.dart';
import 'package:kenoma/net/signed_epochs.dart';
import 'package:kenoma/world/layered_world.dart';

import '../support/fixtures.dart';

const _fx = 'test/net/fixtures/region';
const _base = 'http://localhost:8000/';
const lat = -23.55, lon = -46.63;
final _pub = File('$_fx/region_pub.hex').readAsStringSync().trim();

Map<String, dynamic> _catalog() => jsonDecode(File('$_fx/regions.json').readAsStringSync()) as Map<String, dynamic>;

Map<String, dynamic> _fileOf(Map<String, dynamic> cat, String kind) =>
    (((cat['regions'] as List).single as Map<String, dynamic>)['files'] as Map<String, dynamic>)[kind] as Map<String, dynamic>;

Map<String, dynamic> _ref(Map<String, dynamic> f) => {'file': f['file'], 'sha256': f['sha256']};

/// As épocas reais, com a última listando a região de teste como a época 5 vai listar.
EpochSchedule _schedule({String? logicSha, bool listed = true, String fx = _fx, Map<String, dynamic>? traffic}) {
  final json = jsonDecode(jsonEncode(epochsJson())) as Map<String, dynamic>;
  final cat = jsonDecode(File('$fx/regions.json').readAsStringSync()) as Map<String, dynamic>;
  final e = (json['epochs'] as List).last as Map<String, dynamic>;
  if (listed) {
    (e['region_packs'] as Map)['test_city'] = {..._ref(_fileOf(cat, 'logic')), 'sha256': ?logicSha};
    (e['visual_packs'] as Map)['test_city'] = _ref(_fileOf(cat, 'visual'));
    (e['walkable'] as Map)['exclude_packs'] = {'test_city': _ref(_fileOf(cat, 'nowalk'))};
    if (traffic != null) e['traffic_packs'] = {'test_city': traffic};
  }
  return EpochSchedule.fromJson(json);
}

LayeredWorld _world() => LayeredWorld(regions: [
      LoadedRegion(id: kBundledRegion, grid: loadCampinasPack(), visual: VisualPack.parse(Uint8List.fromList(File('assets/regions/campinas_e0_vis.bin').readAsBytesSync()))),
    ]);

/// O servidor falso: serve os arquivos da fixture e conta os pedidos.
class _Server {
  _Server(this.fx);

  final String fx;
  final gets = <(String, int)>[];
  final overrides = <String, Uint8List>{};
  bool down = false;
  bool noRange = false;

  /// Bytes no lugar do `regions.json` da fixture.
  Uint8List? catalog;

  Future<Uint8List?> fetch(Uri url) async {
    if (down) return null;
    if (catalog != null && url.path.endsWith('regions.json')) return catalog;
    final f = File('$fx/${url.pathSegments.last}');
    return f.existsSync() ? f.readAsBytesSync() : null;
  }

  Future<RangeReply> get(Uri url, int from) async {
    if (down) throw const SocketException('sem rede');
    final name = url.pathSegments.last;
    gets.add((name, from));
    final all = overrides[name] ?? File('$fx/$name').readAsBytesSync();
    final resume = from > 0 && !noRange;
    return RangeReply(resume ? 206 : 200, Stream.value(resume ? all.sublist(from) : all));
  }
}

class _Rig {
  _Rig({EpochSchedule? schedule, this.fx = _fx}) : schedule = schedule ?? _schedule();

  final EpochSchedule schedule;
  final String fx;
  late final server = _Server(fx);
  final dir = Directory.systemTemp.createTempSync('regions');
  final notices = <String>[];
  late int now = schedule.epochs.last.startsUtc + 3600;
  late LayeredWorld world;

  RegionManager open({int confirmBytes = 1 << 30, RegionConfirm? confirm}) {
    world = _world();
    return RegionManager(
      world: world,
      schedule: schedule,
      dir: dir,
      confirmBytes: confirmBytes,
      retryS: 60,
      nowUtc: () => now,
      realNowUtc: () => now,
      baseUrl: () => _base,
      fetch: server.fetch,
      get: server.get,
      publicKeyHex: fx == _fx ? _pub : File('$fx/region_pub.hex').readAsStringSync().trim(),
      onNotice: (m, _) => notices.add(m),
      confirm: confirm,
    );
  }

  List<String> get names => [for (final f in dir.listSync().whereType<File>()) f.path.split('/').last]..sort();
}

Future<RegionEntry> _entryOf(RegionManager m) async {
  await m.refreshCatalog(force: true);
  return m.catalog!.regions.single;
}

void main() {
  test('o catálogo assinado entra; adulterado ou com assinatura errada, não', () async {
    final r = _Rig();
    final m = r.open();
    await m.refreshCatalog(force: true);
    expect(m.catalog?.regions.single.name, 'Cidade Teste');
    expect(r.names, containsAll(['regions.json', 'regions.json.sig']));

    final bad = _Rig();
    bad.server.catalog = Uint8List.fromList([...File('$_fx/regions.json').readAsBytesSync(), 32]);
    final tampered = bad.open();
    await tampered.refreshCatalog(force: true);
    expect(tampered.catalog, isNull);
    expect(bad.names, isEmpty);
  });

  test('pacote certo: confere SHA e assinatura, grava com rename e entra no mundo sem reiniciar', () async {
    final r = _Rig();
    final m = r.open();
    final entry = await _entryOf(m);
    expect(m.statusOf(entry), RegionStatus.available);
    final rev = r.world.revision;
    expect(r.world.sourceAt(lat, lon), MapSourceKind.floor);
    expect(await m.download(entry), isTrue);
    expect(r.world.sourceAt(lat, lon), MapSourceKind.pack);
    expect(r.world.revision, greaterThan(rev));
    expect(m.statusOf(entry), RegionStatus.ready);
    expect(r.names, containsAll(['test_e5.bin', 'test_e5_vis.bin', 'test_e5_nowalk.bin']));
    expect(r.names.where((n) => n.endsWith('.part')), isEmpty);
    expect(r.notices, ['Mapa de Cidade Teste pronto']);
  });

  test('SHA errado: nada entra, a parte é apagada e fica o aviso', () async {
    final r = _Rig();
    final m = r.open();
    final entry = await _entryOf(m);
    final bytes = File('$_fx/test_e5.bin').readAsBytesSync();
    r.server.overrides['test_e5.bin'] = Uint8List.fromList(bytes)..[bytes.length - 1] ^= 1;
    expect(await m.download(entry), isFalse);
    expect(r.world.sourceAt(lat, lon), MapSourceKind.floor);
    expect(m.statusOf(entry), RegionStatus.failed);
    expect(r.names, isNot(contains('test_e5.bin.part')));
    expect(r.names, isNot(contains('test_e5.bin')));
    expect(r.notices, ['Não consegui baixar Cidade Teste']);
  });

  test('assinatura errada: o SHA bate, mas nada entra', () async {
    final r = _Rig();
    final m = r.open();
    final cat = _catalog();
    _fileOf(cat, 'visual')['sig'] = _fileOf(cat, 'logic')['sig'];
    final entry = RegionCatalog.fromJson(cat).regions.single;
    expect(await m.download(entry), isFalse);
    expect(r.world.sourceAt(lat, lon), MapSourceKind.floor);
    expect(r.names, isNot(contains('test_e5_vis.bin')));
  });

  test('SHA divergente de epochs.json: epochs.json manda e nada é baixado', () async {
    final r = _Rig(schedule: _schedule(logicSha: 'a' * 64));
    final m = r.open();
    final entry = await _entryOf(m);
    expect(m.statusOf(entry), RegionStatus.blocked);
    expect(await m.download(entry), isFalse);
    expect(r.server.gets, isEmpty);
  });

  test('região que a época vigente não lista também não baixa', () async {
    final r = _Rig(schedule: _schedule(listed: false));
    final m = r.open();
    final entry = await _entryOf(m);
    expect(m.statusOf(entry), RegionStatus.blocked);
    await m.tick(lat, lon);
    expect(r.server.gets, isEmpty);
  });

  test('entrar na bbox com internet baixa sozinho; fora dela, não', () async {
    final r = _Rig();
    final m = r.open();
    await m.tick(lat + 1, lon);
    expect(r.server.gets, isEmpty);
    await m.tick(lat, lon);
    expect(r.world.sourceAt(lat, lon), MapSourceKind.pack);
  });

  test('acima do limite pede confirmação nos dois caminhos; recusar não baixa nem pergunta de novo no automático', () async {
    final r = _Rig();
    final asked = <int>[];
    var answer = false;
    final m = r.open(confirmBytes: 10, confirm: (e, bytes) async {
      asked.add(bytes);
      return answer;
    });
    final entry = await _entryOf(m);
    await m.tick(lat, lon);
    expect(asked, [entry.totalBytes]);
    expect(r.server.gets, isEmpty);
    await m.tick(lat, lon);
    expect(asked.length, 1);
    // O botão dos Ajustes pergunta de novo e, com sim, baixa.
    answer = true;
    expect(await m.download(entry), isTrue);
    expect(asked.length, 2);
  });

  test('retoma do .part com 206, e recomeça sem corromper se o servidor responder 200', () async {
    for (final noRange in [false, true]) {
      final r = _Rig();
      final m = r.open();
      final entry = await _entryOf(m);
      final bytes = File('$_fx/test_e5.bin').readAsBytesSync();
      File('${r.dir.path}/test_e5.bin.part').writeAsBytesSync(bytes.sublist(0, 20));
      r.server.noRange = noRange;
      expect(await m.download(entry), isTrue);
      expect(r.server.gets.first, ('test_e5.bin', 20));
      expect(sha256Hex(File('${r.dir.path}/test_e5.bin').readAsBytesSync()), sha256Hex(bytes));
    }
  });

  test('falha de rede guarda a parte, avisa uma vez e o automático tenta de novo depois de retry_s', () async {
    final r = _Rig();
    final m = r.open();
    final entry = await _entryOf(m);
    r.server.down = true;
    expect(await m.download(entry), isFalse);
    expect(m.statusOf(entry), RegionStatus.failed);
    await m.tick(lat, lon);
    expect(r.notices.length, 1);
    r.server.down = false;
    await m.tick(lat, lon);
    expect(r.server.gets, isEmpty, reason: 'ainda dentro de retry_s');
    r.now += 60;
    await m.tick(lat, lon);
    expect(r.world.sourceAt(lat, lon), MapSourceKind.pack);
  });

  test('0.26.4: longe mais de 60 km a região sai do mundo e fica no disco (pronta); perto de novo, volta sem rede', () async {
    final r = _Rig();
    final m = r.open();
    final entry = await _entryOf(m);
    expect(await m.download(entry), isTrue);
    r.server.down = true;
    await m.reach(-22.8174, -47.0697); // a Unicamp, ~80 km
    expect(r.world.hasRegion('test_city'), isFalse);
    expect(m.statusOf(entry), RegionStatus.ready, reason: 'continua instalada: não pede para baixar de novo');
    await m.reach(-23.0, -46.8, travel: true);
    expect(r.world.hasRegion('test_city'), isTrue, reason: 'Modo Viagem: tudo entra');
    await m.reach(-22.8174, -47.0697);
    expect(r.world.hasRegion('test_city'), isFalse);
    await m.reach(lat, lon);
    expect(r.world.hasRegion('test_city'), isTrue);
    expect(r.world.sourceAt(lat, lon), MapSourceKind.pack);
  });

  test('ao abrir o app recarrega do disco sem rede; arquivo adulterado não entra e sai do disco', () async {
    final r = _Rig();
    final first = r.open();
    expect(await first.download(await _entryOf(first)), isTrue);
    r.server.down = true;
    r.server.gets.clear();
    final again = r.open();
    await again.loadInstalled();
    await again.reach(lat, lon); // 0.26.4: entra no mundo perto dela
    expect(r.world.sourceAt(lat, lon), MapSourceKind.pack);
    expect(again.catalog, isNotNull);
    expect(r.server.gets, isEmpty);

    final f = File('${r.dir.path}/test_e5.bin');
    f.writeAsBytesSync([...f.readAsBytesSync(), 0]);
    final third = r.open();
    await third.loadInstalled();
    await third.reach(lat, lon); // 0.26.4: entra no mundo perto dela
    expect(r.world.sourceAt(lat, lon), MapSourceKind.floor);
    expect(f.existsSync(), isFalse);
  });

  test('catálogo com nome de arquivo fora da pasta é rejeitado', () {
    final cat = _catalog();
    _fileOf(cat, 'logic')['file'] = '../save.bin';
    expect(() => RegionCatalog.fromJson(cat), throwsFormatException);
  });

  group('épocas', () {
    test('o parser aceita walkable.exclude_packs, e exclude_pack continua valendo', () {
      final w = _schedule().epochs.last.walkable!;
      expect(w.exclude, isNotNull);
      expect(w.excludePacks['test_city']?.file, 'test_e5_nowalk.bin');
      final real = loadEpochs().epochs;
      expect(real.firstWhere((e) => e.id == 4).walkable!.excludePacks, isEmpty, reason: 'a época 4 não muda');
      expect(real.firstWhere((e) => e.id == 5).walkable!.excludePacks.keys, ['sao_paulo']);
    });

    test('época do feed com região baixável não exige o pacote nos assets; a embutida continua exigindo', () {
      final json = _schedule().source!;
      final e = (json['epochs'] as List).last as Map<String, dynamic>;
      expect(epochPackFiles(e), isNot(contains('test_e5.bin')));
      expect(epochPackFiles(e), containsAll(['campinas_e12_ov2.bin', 'campinas_e0_vis.bin', 'campinas_e2_nowalk.bin']));
    });
  });

  group('pontos do OSM (route_files.traffic, época 12)', () {
    const fx = 'test/net/fixtures/region_traffic';
    Map<String, dynamic> trafficRef() {
      final f = (((jsonDecode(File('$fx/regions.json').readAsStringSync()) as Map)['regions'] as List).single as Map)['route_files']['traffic'] as Map<String, dynamic>;
      return {'file': f['file'], 'sha256': f['sha256']};
    }

    test('a época vigente lista o arquivo: ele entra depois da região, e os becos aparecem nos pontos do mundo', () async {
      final r = _Rig(fx: fx, schedule: _schedule(fx: fx, traffic: trafficRef()));
      final m = r.open();
      final entry = await _entryOf(m);
      expect(entry.routeFiles.keys, containsAll([kKindAccess, kKindTraffic]));
      expect(catalogMatchesEpoch(entry, r.schedule.epochs.last), isTrue, reason: 'fica fora de files');
      expect(await m.download(entry), isTrue);
      expect((r.world.hasAccess('test_city'), r.world.hasTraffic('test_city')), (true, true));
      final (x, y) = latLonToTileFraction(lat, lon, 21);
      final pts = r.world.pointsIn(x - 200, y - 200, x + 200, y + 200);
      expect(pts.where((p) => p.kind == TrafficPointKind.alley), hasLength(3));
      expect(pts.where((p) => p.kind == TrafficPointKind.signal), hasLength(1));
      // Ao abrir o app de novo, volta do disco sem rede.
      r.server.down = true;
      final again = r.open();
      await again.loadInstalled();
      await again.reach(lat, lon); // 0.26.4: entra no mundo perto dela
      expect(r.world.hasTraffic('test_city'), isTrue);
    });

    test('a época não lista o arquivo (ou lista outro SHA): nada é baixado, e o de rota entra igual', () async {
      for (final traffic in [null, {...trafficRef(), 'sha256': '00' * 32}]) {
        final r = _Rig(fx: fx, schedule: _schedule(fx: fx, traffic: traffic));
        final m = r.open();
        expect(await m.download(await _entryOf(m)), isTrue);
        expect((r.world.hasAccess('test_city'), r.world.hasTraffic('test_city')), (true, false), reason: '$traffic');
        expect(r.names, isNot(contains('test_e12_traffic.bin')));
      }
    });
  });

  group('arquivo de rota (route_files)', () {
    const fx = 'test/net/fixtures/region_route';

    test('fica fora de files: a região continua batendo com a época, e o arquivo entra depois dela', () async {
      final r = _Rig(fx: fx);
      final m = r.open();
      final entry = await _entryOf(m);
      expect(entry.routeFiles.keys, [kKindAccess]);
      expect(entry.files.keys, isNot(contains(kKindAccess)));
      expect(catalogMatchesEpoch(entry, r.schedule.epochs.last), isTrue, reason: 'a 0.16 também aceita: ela ignora route_files');
      expect(await m.download(entry), isTrue);
      expect(r.world.hasAccess('test_city'), isTrue);
      expect(r.names, contains('test_e5_noaccess.bin'));
      expect(r.world.accessNear(776936 ~/ 2 + 1, 1189799 ~/ 2), isNotEmpty);
    });

    test('ao abrir o app, o arquivo de rota volta do disco sem rede; adulterado, sai e a região fica', () async {
      final r = _Rig(fx: fx);
      await r.open().download(await _entryOf(r.open()));
      r.server.down = true;
      final again = r.open();
      await again.loadInstalled();
      await again.reach(lat, lon); // 0.26.4: entra no mundo perto dela
      expect(r.world.hasRegion('test_city'), isTrue);
      expect(r.world.hasAccess('test_city'), isTrue);

      File('${r.dir.path}/test_e5_noaccess.bin').writeAsBytesSync([1, 2, 3]);
      final bad = r.open();
      await bad.loadInstalled();
      await bad.reach(lat, lon); // 0.26.4: entra no mundo perto dela
      expect(r.world.hasRegion('test_city'), isTrue);
      expect(r.world.hasAccess('test_city'), isFalse);
      expect(r.names, isNot(contains('test_e5_noaccess.bin')));
    });
  });
}
