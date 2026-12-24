import 'dart:io';
import 'dart:isolate' show ReceivePort;
import 'dart:typed_data';

import 'package:flutter/services.dart' show AssetBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/epochs.dart';
import 'package:kenoma/net/base_region.dart';
import 'package:kenoma/net/region_catalog.dart';
import 'package:kenoma/ui/map/map_assets.dart';

import '../support/fixtures.dart';

/// 1.0 (M10.2): o mapa de Campinas baixado na primeira abertura, contra um servidor HTTP de verdade neste computador.
///
/// O catálogo da fixture foi assinado com uma chave de teste, sobre os pacotes de `assets/regions`. Mudou um pacote:
/// `openssl genpkey -algorithm ed25519 -out /tmp/t.pem`, depois `KENOMA_FEED_PEM=/tmp/t.pem scripts/assinar_regioes.py campinas 12
/// --local --out app/test/net/fixtures/base_region`, e a chave pública em hex em `region_pub.hex`.
const _fx = 'test/net/fixtures/base_region';

class _Server {
  _Server(this.http) {
    http.listen(_serve);
  }

  static Future<_Server> start() async => _Server(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer http;

  /// (arquivo, de onde continuou).
  final gets = <(String, int)>[];
  final overrides = <String, Uint8List>{};

  /// Corta a conexão no meio deste arquivo, uma vez.
  String? cut;

  String get base => 'http://127.0.0.1:${http.port}/';

  Future<void> _serve(HttpRequest q) async {
    final name = q.uri.pathSegments.last;
    final file = [File('$_fx/$name'), File('assets/regions/$name')].where((f) => f.existsSync()).firstOrNull;
    if (file == null) {
      q.response.statusCode = 404;
      return q.response.close();
    }
    final all = overrides[name] ?? file.readAsBytesSync();
    final range = q.headers.value(HttpHeaders.rangeHeader);
    final from = range == null ? 0 : int.parse(RegExp(r'\d+').firstMatch(range)!.group(0)!);
    gets.add((name, from));
    if (cut == name) {
      cut = null;
      final socket = await q.response.detachSocket(writeHeaders: false);
      socket.add('HTTP/1.1 200 OK\r\nContent-Length: ${all.length}\r\n\r\n'.codeUnits);
      socket.add(Uint8List.sublistView(all, 0, all.length ~/ 2));
      await socket.flush();
      return socket.destroy();
    }
    q.response.statusCode = from > 0 ? 206 : 200;
    q.response.add(Uint8List.sublistView(all, from));
    await q.response.close();
  }
}

/// Os assets da build dos amigos: tudo do projeto, menos os mapas.
class _FriendsAssets extends AssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key.startsWith('assets/regions/')) throw StateError('fora do APK: $key');
    return ByteData.sublistView(File(key).readAsBytesSync());
  }

  @override
  Future<T> loadStructuredData<T>(String key, Future<T> Function(String value) parser) async => parser(await loadString(key));
}

void main() {
  late _Server server;
  late Directory dir;
  final epoch = loadShippedEpochs().epochs.last;

  BaseRegion open({String? base, Epoch? of}) =>
      BaseRegion(dir: dir, epoch: of ?? epoch, baseUrl: base ?? server.base, publicKeyHex: File('$_fx/region_pub.hex').readAsStringSync().trim());

  setUp(() async {
    server = await _Server.start();
    dir = Directory.systemTemp.createTempSync('base');
  });
  tearDown(() async {
    await server.http.close(force: true);
    dir.deleteSync(recursive: true);
  });

  test('baixa, e o jogo abre o mapa do disco sem nenhum pacote no APK', () async {
    final base = open();
    expect(await base.ready(), isFalse);
    expect(await loadMapAssets(nowUtc: vectorTime, bundle: BaseRegionBundle(_FriendsAssets(), dir), withVisual: true, withAtlas: false), isA<String>());

    // Como na tela de verdade: quem ouve o progresso não pode ser mandado para outro isolate (o defeito achado no emulador).
    final screen = ReceivePort();
    base.progress.addListener(() => screen.hashCode);
    expect(await base.download(), BaseDownload.ok);
    screen.close();
    expect(base.progress.value, 1);
    expect(await base.ready(), isTrue);

    final assets = await loadMapAssets(nowUtc: vectorTime, bundle: BaseRegionBundle(_FriendsAssets(), dir), withVisual: true, withAtlas: false, withOtherRegions: false);
    expect(assets, isA<MapAssets>(), reason: '$assets');
    assets as MapAssets;
    expect(assets.world!.hasRegion(kBundledRegion), isTrue);
    expect([assets.noWalk, assets.relief, assets.trafficPoints, assets.buildings, assets.ground, assets.cycleways], everyElement(isNotNull));
    expect(assets.world!.hasAccess(kBundledRegion) && assets.world!.hasBuildings(kBundledRegion) && assets.world!.hasTraffic(kBundledRegion), isTrue);
  });

  test('a rede cai no meio de um arquivo: a próxima tentativa continua dali e não repete o que já desceu', () async {
    server.cut = 'campinas_e0_vis.bin';
    final base = open();
    expect(await base.download(), BaseDownload.offline);
    expect(await base.ready(), isFalse);
    server.gets.clear();
    expect(await base.download(), BaseDownload.ok);
    final vis = server.gets.singleWhere((g) => g.$1 == 'campinas_e0_vis.bin');
    expect(vis.$2, greaterThan(0));
    expect(server.gets.map((g) => g.$1), isNot(contains('campinas_e12_ov2.bin')));
    expect(await base.ready(), isTrue);
  });

  test('um arquivo adulterado sai do disco e só ele volta a ser baixado', () async {
    const name = 'campinas_e2_nowalk.bin';
    server.overrides[name] = File('assets/regions/$name').readAsBytesSync()..[100] ^= 1;
    final base = open();
    expect(await base.download(), BaseDownload.broken);
    expect(File('${dir.path}/$name').existsSync() || File('${dir.path}/$name.part').existsSync(), isFalse);
    expect(await base.ready(), isFalse);
    server.overrides.clear();
    server.gets.clear();
    expect(await base.download(), BaseDownload.ok);
    expect(server.gets.map((g) => g.$1), isNot(contains('campinas_e0_vis.bin')));
  });

  test('sem servidor, com catálogo adulterado ou de outra época: nada entra', () async {
    expect(await open(base: 'http://127.0.0.1:1/').download(), BaseDownload.offline);
    expect(await open(of: loadEpochs().epochs.first).download(), BaseDownload.unavailable);
    server.overrides['regions.json'] = Uint8List.fromList([...File('$_fx/regions.json').readAsBytesSync(), 32]);
    expect(await open().download(), BaseDownload.unavailable);
    expect(dir.listSync().where((f) => f.path.endsWith('.bin')), isEmpty);
  });

  test('o catálogo da casa casa com a época, e um arquivo cortado depois de pronto pede o download de novo', () async {
    final base = open();
    expect(await base.download(), BaseDownload.ok);
    final f = File('${dir.path}/campinas_e12_ov2.bin');
    f.writeAsBytesSync(f.readAsBytesSync().sublist(0, 10));
    expect(await base.ready(), isFalse);
    expect(epochRefOf(epoch, kBundledRegion, kKindNoWalk)?.file, 'campinas_e2_nowalk.bin');
  });
}
