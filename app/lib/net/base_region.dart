/// 1.0: o mapa da casa (Campinas) fora do APK. A build dos amigos não o traz embutido: baixa os mesmos arquivos do catálogo
/// assinado na primeira abertura, e daí em diante o jogo os lê do disco como se fossem assets ([BaseRegionBundle]). Dart puro,
/// fora o bundle.
library;

import 'dart:async' show FutureOr;
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' show ImmutableBuffer;

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:path_provider/path_provider.dart';

import '../core/epochs.dart';
import 'feed_config.dart';
import 'map_http.dart';
import 'region_catalog.dart';
import 'region_manager.dart' show fetchPart;
import 'signed_feed.dart';

const String _assetDir = 'assets/regions/';

/// Os assets do app com os pacotes de Campinas lidos de [dir] quando estão lá.
class BaseRegionBundle extends AssetBundle {
  BaseRegionBundle(this.base, this.dir);

  final AssetBundle base;
  final Directory dir;

  @override
  Future<ByteData> load(String key) async {
    if (key.startsWith('$_assetDir${kBundledRegion}_')) {
      final f = File('${dir.path}/${key.substring(_assetDir.length)}');
      if (await f.exists()) return ByteData.sublistView(await f.readAsBytes());
    }
    return base.load(key);
  }

  @override
  Future<ImmutableBuffer> loadBuffer(String key) => base.loadBuffer(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) => base.loadString(key, cache: cache);

  @override
  Future<T> loadStructuredData<T>(String key, Future<T> Function(String value) parser) => base.loadStructuredData(key, parser);

  @override
  Future<T> loadStructuredBinaryData<T>(String key, FutureOr<T> Function(ByteData data) parser) => base.loadStructuredBinaryData(key, parser);
}

/// Onde ficam os pacotes baixados.
Future<Directory> regionsDir() async => Directory('${(await getApplicationSupportDirectory()).path}/regions');

/// Os assets do jogo, venha o mapa no APK ou do disco.
Future<AssetBundle> gameBundle() async => BaseRegionBundle(rootBundle, await regionsDir());

enum BaseDownload {
  ok,

  /// Sem internet, ou ela caiu no meio: o que já desceu fica, e a próxima tentativa continua dali.
  offline,

  /// O catálogo publicado não tem este mapa na versão que o app espera.
  unavailable,

  /// Um arquivo não conferiu com a assinatura: saiu do disco.
  broken,
}

class BaseRegion {
  BaseRegion({required this.dir, required this.epoch, this.baseUrl = kFeedBaseUrl, this.fetch = httpFetch, this.get = httpRangeGet, this.publicKeyHex = kFeedPublicKeyHex});

  /// `getApplicationSupportDirectory()/regions/`, a mesma das outras regiões.
  final Directory dir;
  final Epoch epoch;
  final String baseUrl, publicKeyHex;
  final FeedFetch fetch;
  final RangeGet get;

  /// De 0 a 1.
  final progress = ValueNotifier<double>(0);

  /// O que foi baixado e conferido, com o tamanho de cada arquivo.
  File get _marker => File('${dir.path}/${kBundledRegion}_base.json');

  /// Se o mapa desta época já está inteiro no disco.
  Future<bool> ready() async {
    try {
      final j = jsonDecode(await _marker.readAsString()) as Map<String, dynamic>;
      if (j['sha256'] != epoch.regionPacks[kBundledRegion]?.sha256.toLowerCase()) return false;
      for (final e in (j['files'] as Map<String, dynamic>).entries) {
        if (await File('${dir.path}/${e.key}').length() != e.value) return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<BaseDownload> download() async {
    try {
      await dir.create(recursive: true);
      final base = Uri.parse(baseUrl);
      final data = await fetch(base.resolve('regions.json')), sig = await fetch(base.resolve('regions.json.sig'));
      if (data == null || sig == null) return BaseDownload.offline;
      if (!verifySigned(data, utf8.decode(sig), publicKeyHex: publicKeyHex)) return BaseDownload.unavailable;
      final entry = RegionCatalog.fromJson(jsonDecode(utf8.decode(data)) as Map<String, dynamic>).regions.where((r) => r.id == kBundledRegion).firstOrNull;
      if (entry == null || !catalogMatchesEpoch(entry, epoch)) return BaseDownload.unavailable;
      await storeVerified(dir, 'regions.json', data, sig);
      final all = {...entry.files, ...entry.routeFiles};
      var done = 0;
      for (final MapEntry(key: kind, value: f) in all.entries) {
        final dest = File('${dir.path}/${f.file}'), part = File('${dest.path}.part');
        final here = await dest.exists() && await dest.length() == f.bytes;
        if (!here) await fetchPart(f, part, base.resolve(f.url), get: get, onBytes: (got) => progress.value = (done + got) / entry.totalBytes);
        final job = RegionFileJob(kind: kind, path: here ? dest.path : part.path, sha256: f.sha256, sigHex: f.sig);
        if (!await _verifyInIsolate(job, publicKeyHex)) {
          await File(job.path).delete();
          return BaseDownload.broken;
        }
        if (!here) await part.rename(dest.path);
        done += f.bytes;
        progress.value = done / entry.totalBytes;
      }
      await _marker.writeAsString(jsonEncode({'sha256': entry.files[kKindLogic]!.sha256, 'files': {for (final f in all.values) f.file: f.bytes}}), flush: true);
      return BaseDownload.ok;
    } on FormatException {
      return BaseDownload.unavailable;
    } catch (_) {
      return BaseDownload.offline;
    }
  }
}

/// Fora da classe de propósito: dentro do `download`, a função levaria junto o [BaseRegion.progress] e quem o ouve (a tela),
/// que não podem ir para outro isolate.
Future<bool> _verifyInIsolate(RegionFileJob job, String key) => Isolate.run(() => verifyCatalogFile(job, publicKeyHex: key));
