/// Os pacotes de região baixáveis: catálogo assinado, download com retomada e verificação em Isolate, e a recarga do que já está
/// no disco ao abrir o app. Qualquer falha deixa o jogador no fallback ou no piso, com um aviso curto. Nunca lança.
library;

import '../core/notice_kind.dart';
import '../world/region_reach.dart';
import '../data/sha_memo.dart';
import '../data/building_pack.dart';
import '../data/traffic_pack.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../core/epochs.dart';
import '../data/access_pack.dart';
import '../world/layered_world.dart';
import 'feed_config.dart';
import 'map_http.dart';
import 'region_catalog.dart';
import 'signed_feed.dart';

enum RegionStatus {
  /// Dá para baixar.
  available,
  downloading,

  /// No disco e em uso.
  ready,

  /// A última tentativa falhou; o botão tenta de novo.
  failed,

  /// A época vigente não lista este pacote: `epochs.json` manda.
  blocked,
}

/// Pergunta ao jogador se baixa [totalBytes] de [region]. `false` não baixa.
typedef RegionConfirm = Future<bool> Function(RegionEntry region, int totalBytes);

// Função solta: um closure dentro da classe levaria o gerenciador inteiro para o Isolate.
Future<RegionOpen> _openInIsolate(String id, List<RegionFileJob> jobs, String key) => Isolate.run(() => openRegionFiles(id, jobs, publicKeyHex: key));

Future<AccessPack?> _openAccessInIsolate(RegionFileJob job, String key) => Isolate.run(() => openAccessFile(job, publicKeyHex: key));
Future<TrafficPack?> _openTrafficInIsolate(RegionFileJob job, String key) => Isolate.run(() => openTrafficFile(job, publicKeyHex: key));
Future<BuildingPack?> _openBuildingsInIsolate(RegionFileJob job, String key) async => await Isolate.run(() => verifyCatalogFile(job, publicKeyHex: key)) ? openBuildingPackFile(job.path) : null;

class RegionManager extends ChangeNotifier {
  RegionManager({
    required this.world,
    required this.schedule,
    required this.dir,
    required this.confirmBytes,
    required this.retryS,
    required this.nowUtc,
    required this.realNowUtc,
    required this.baseUrl,
    this.fetch = httpFetch,
    this.get = httpRangeGet,
    this.publicKeyHex = kFeedPublicKeyHex,
    this.onNotice,
    this.confirm,
    this.loadM = 40000,
    this.unloadM = 60000,
  });

  /// 0.26.4: uma região baixada entra no mundo a menos disto (metros, até a borda) e sai a mais disto.
  final double loadM, unloadM;

  /// Instaladas no disco mas fora do mundo (longe do jogador): os trabalhos para abrir de novo.
  final _parked = <String, List<RegionFileJob>>{};
  final _opening = <String>{};

  final LayeredWorld world;
  final EpochSchedule schedule;

  /// `getApplicationSupportDirectory()/regions/`.
  final Directory dir;
  final int confirmBytes;
  final int retryS;
  final int Function() nowUtc;
  final int Function() realNowUtc;

  /// A base do feed, terminada em `/`. O debug troca; a assinatura continua obrigatória.
  final String Function() baseUrl;
  final FeedFetch fetch;
  final RangeGet get;
  final String publicKeyHex;

  void Function(String message, NoticeKind kind)? onNotice;
  RegionConfirm? confirm;

  RegionCatalog? catalog;
  final _busy = <String>{};
  final _failed = <String>{};

  /// O jogador recusou nesta sessão: o caminho automático não pergunta de novo.
  final _declined = <String>{};

  /// Quando o caminho automático pode tentar de novo. Arquivo que não confere não volta sozinho: seria baixar tudo de novo a
  /// cada minuto no plano de dados.
  final _autoAt = <String, int>{};
  int _catalogAt = 0;
  bool _refreshing = false;

  /// Regiões cujo arquivo de rota já foi tentado nesta sessão: uma vez só, ele é opcional.
  final _routeTried = <String>{};

  Epoch get _epoch => schedule.select(nowUtc()).epoch;

  File get _stamp => File('${dir.path}/regions_try.txt');

  File _dest(RegionFileRef f) => File('${dir.path}/${f.file}');
  File _part(RegionFileRef f) => File('${dir.path}/${f.file}.part');

  RegionStatus statusOf(RegionEntry r) {
    if (world.hasRegion(r.id) || _parked.containsKey(r.id)) return RegionStatus.ready;
    if (_busy.contains(r.id)) return RegionStatus.downloading;
    if (!catalogMatchesEpoch(r, _epoch)) return RegionStatus.blocked;
    return _failed.contains(r.id) ? RegionStatus.failed : RegionStatus.available;
  }

  /// 0.26.3: o trabalho de abrir [path], confiável se já bateu nesta instalação com o mesmo tamanho e data (`ShaMemo`).
  RegionFileJob _job(String kind, String path, String sha) {
    final key = ShaMemo.fileKey(path, sha);
    return RegionFileJob(kind: kind, path: path, sha256: sha, trusted: key != null && (ShaMemo.current?.has(key) ?? false));
  }

  /// Os arquivos de [jobs] abriram: na próxima abertura, com o mesmo tamanho e data, não se confere de novo.
  void _remember(List<RegionFileJob> jobs) {
    final memo = ShaMemo.current;
    if (memo == null) return;
    for (final j in jobs) {
      if (ShaMemo.fileKey(j.path, j.sha256) case final key?) memo.add(key);
    }
    unawaited(memo.save());
  }

  /// Ao abrir o app: lê o catálogo do cache e recarrega o que está no disco, conferindo o SHA-256 da época vigente.
  Future<void> loadInstalled() async {
    try {
      await dir.create(recursive: true);
      final cached = await readVerifiedCache(dir, 'regions.json', publicKeyHex: publicKeyHex);
      if (cached != null) catalog = RegionCatalog.fromJson(cached);
    } catch (_) {
      // sem disco, ou catálogo que não abre: segue sem ele
    }
    final epoch = _epoch;
    for (final id in epoch.regionPacks.keys) {
      if (id == kBundledRegion || world.hasRegion(id)) continue;
      final jobs = <RegionFileJob>[
        for (final kind in [kKindLogic, kKindVisual, kKindNoWalk])
          if (epochRefOf(epoch, id, kind) case final ref?) _job(kind, '${dir.path}/${ref.file}', ref.sha256),
        // O relevo é opcional: sem o arquivo no disco a região abre com o terreno plano.
        if (epochRefOf(epoch, id, kKindRelief) case final ref? when File('${dir.path}/${ref.file}').existsSync())
          _job(kKindRelief, '${dir.path}/${ref.file}', ref.sha256),
      ];
      if (!jobs.every((j) => File(j.path).existsSync())) continue;
      _parked[id] = jobs; // 0.26.4: entra no mundo pelo [reach], quando o jogador chega perto
    }
    notifyListeners();
  }

  /// 0.26.4: as regiões instaladas a menos de [loadM] de ([lat], [lon]) entram no mundo e as a mais de [unloadM] saem (ficam no
  /// disco); no Modo Viagem ([travel]) todas entram e nenhuma sai. Sem o `bbox` no catálogo, a região entra como antes.
  Future<void> reach(double lat, double lon, {bool travel = false}) async {
    final boxes = {for (final r in catalog?.regions ?? const <RegionEntry>[]) r.id: GeoBox.fromBbox(r.bbox)};
    for (final id in [..._parked.keys, ...world.regionIds.where(boxes.containsKey)]) {
      final box = boxes[id];
      final loaded = world.hasRegion(id);
      final move = box == null ? (loaded ? RegionMove.keep : RegionMove.load) : regionMove(distM: distanceToBoxM(lat, lon, box), loaded: loaded, loadM: loadM, unloadM: unloadM, travel: travel);
      if (move == RegionMove.load && _parked.containsKey(id) && _opening.add(id)) {
        try {
          final jobs = [for (final j in _parked[id]!) _job(j.kind, j.path, j.sha256)];
          final open = await _openInIsolate(id, jobs, publicKeyHex);
          if (open.region != null) {
            _remember(jobs);
            _parked.remove(id);
          }
          await _install(id, open);
          for (final r in catalog?.regions ?? const <RegionEntry>[]) {
            if (r.id == id) await _routeFiles(r); // os arquivos de rota entram junto, como ao abrir o app antes
          }
        } finally {
          _opening.remove(id);
        }
      } else if (move == RegionMove.unload) {
        _parked[id] = [for (final kind in [kKindLogic, kKindVisual, kKindNoWalk, kKindRelief]) if (epochRefOf(_epoch, id, kind) case final ref? when File('${dir.path}/${ref.file}').existsSync()) _job(kind, '${dir.path}/${ref.file}', ref.sha256)];
        world.removeRegion(id);
        _routeTried.removeWhere((k) => k.startsWith('$id/')); // os arquivos de rota voltam com a região
      }
    }
  }

  /// Os arquivos de `route_files` de uma região já instalada (rota e, da época 12 em diante, pontos do OSM): do disco ou
  /// baixados, conferidos pelo catálogo assinado. Falha não avisa e não mexe na região: ela segue sem eles.
  Future<void> _routeFiles(RegionEntry r) async {
    await _routeFile<AccessPack>(r, kKindAccess, has: world.hasAccess, open: (j) => _openAccessInIsolate(j, publicKeyHex), set: (p) => world.setAccess(r.id, p));
    // 0.22.0: os prédios do estilo Completo. Só cenário: não dependem da época.
    await _routeFile<BuildingPack>(r, kKindBuildings, has: world.hasBuildings, open: (j) => _openBuildingsInIsolate(j, publicKeyHex), set: (p) => world.setBuildings(r.id, p));
    // Os pontos só valem se a época vigente lista o mesmo arquivo, com o mesmo SHA-256.
    final ref = epochRefOf(schedule.select(nowUtc()).epoch, r.id, kKindTraffic), f = r.routeFiles[kKindTraffic];
    if (ref == null || f == null || ref.file != f.file || ref.sha256.toLowerCase() != f.sha256.toLowerCase()) return;
    await _routeFile<TrafficPack>(r, kKindTraffic, has: world.hasTraffic, open: (j) => _openTrafficInIsolate(j, publicKeyHex), set: (p) => world.setTraffic(r.id, p));
  }

  Future<void> _routeFile<T>(RegionEntry r, String kind, {required bool Function(String id) has, required Future<T?> Function(RegionFileJob job) open, required void Function(T pack) set}) async {
    final f = r.routeFiles[kind];
    if (f == null || !world.hasRegion(r.id) || has(r.id) || !_routeTried.add('${r.id}/$kind')) return;
    try {
      await dir.create(recursive: true);
      final dest = _dest(f);
      final fresh = !await dest.exists();
      if (fresh) await _fetchPart(f, Uri.parse(baseUrl()).resolve(f.url));
      final path = fresh ? _part(f).path : dest.path;
      final job = fresh ? RegionFileJob(kind: kind, path: path, sha256: f.sha256, sigHex: f.sig) : _job(kind, path, f.sha256);
      final pack = await open(job);
      if (pack == null) {
        await File(path).delete();
        return;
      }
      if (fresh) await _part(f).rename(dest.path);
      _remember([_job(kind, dest.path, f.sha256)]);
      set(pack);
    } catch (_) {
      // sem rede: na próxima sessão
    }
  }

  /// Monta a região aberta no mundo; o que não conferiu sai do disco. `true` se entrou.
  Future<bool> _install(String id, RegionOpen open) async {
    for (final p in open.bad) {
      try {
        await File(p).delete();
      } catch (_) {}
    }
    final region = open.region;
    if (region != null) world.addRegion(region);
    return region != null;
  }

  /// Baixa `regions.json` e `.sig`. Só entra se a assinatura bater. No máximo uma vez por dia, salvo [force] ou URL de debug.
  Future<void> refreshCatalog({bool force = false}) async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final base = baseUrl();
      final today = DateTime.fromMillisecondsSinceEpoch(realNowUtc() * 1000, isUtc: true).toIso8601String().substring(0, 10);
      final skip = !force && base == kFeedBaseUrl && await _stamp.exists() && (await _stamp.readAsString()).trim() == today;
      _catalogAt = realNowUtc() + (skip ? 3600 : retryS);
      if (skip) return;
      final data = await fetch(Uri.parse('${base}regions.json'));
      final sig = await fetch(Uri.parse('${base}regions.json.sig'));
      if (data == null || sig == null || !verifySigned(data, utf8.decode(sig), publicKeyHex: publicKeyHex)) return;
      catalog = RegionCatalog.fromJson(jsonDecode(utf8.decode(data)) as Map<String, dynamic>);
      await dir.create(recursive: true);
      await storeVerified(dir, 'regions.json', data, sig);
      await _stamp.writeAsString(today, flush: true);
      _catalogAt = realNowUtc() + 3600;
      notifyListeners();
    } catch (_) {
      // sem rede ou arquivo ruim: tenta depois
    } finally {
      _refreshing = false;
    }
  }

  /// Um passo do caminho automático: dentro da bbox de uma região, com internet, baixa sozinho.
  Future<void> tick(double lat, double lon, {bool travel = false}) async {
    await reach(lat, lon, travel: travel);
    for (final r in catalog?.regions ?? const <RegionEntry>[]) {
      await _routeFiles(r);
    }
    if (world.sourceAt(lat, lon) == MapSourceKind.pack) return;
    final now = realNowUtc();
    if (now >= _catalogAt) await refreshCatalog();
    for (final r in catalog?.regions ?? const <RegionEntry>[]) {
      final status = statusOf(r);
      final waiting = status != RegionStatus.available && status != RegionStatus.failed;
      if (waiting || !r.contains(lat, lon) || _declined.contains(r.id) || now < (_autoAt[r.id] ?? 0)) continue;
      await download(r);
      return;
    }
  }

  /// Baixa e instala [r]: acima do limite pede confirmação, nos dois caminhos. `true` se a região entrou no mundo.
  Future<bool> download(RegionEntry r) async {
    if (_busy.contains(r.id) || world.hasRegion(r.id) || !catalogMatchesEpoch(r, _epoch)) return false;
    _busy.add(r.id); // antes da pergunta: um segundo passo não abre outro diálogo
    notifyListeners();
    try {
      final total = r.totalBytes;
      if (total > confirmBytes && !(await confirm?.call(r, total) ?? false)) {
        _declined.add(r.id);
        return false;
      }
      return await _fetchAndInstall(r);
    } finally {
      _busy.remove(r.id);
      notifyListeners();
    }
  }

  Future<bool> _fetchAndInstall(RegionEntry r) async {
    final jobs = <RegionFileJob>[];
    try {
      await dir.create(recursive: true);
      for (final MapEntry(key: kind, value: f) in r.files.entries) {
        final dest = _dest(f);
        if (!await dest.exists()) await _fetchPart(f, Uri.parse(baseUrl()).resolve(f.url));
        jobs.add(RegionFileJob(kind: kind, path: await dest.exists() ? dest.path : _part(f).path, sha256: f.sha256, sigHex: f.sig));
      }
    } catch (_) {
      _fail(r, retry: true); // a parte fica no disco e o próximo pedido continua dela
      return false;
    }
    final open = await _openInIsolate(r.id, jobs, publicKeyHex);
    if (open.region == null) {
      await _install(r.id, open);
      _fail(r, retry: false);
      return false;
    }
    try {
      for (final f in r.files.values) {
        final part = _part(f);
        if (await part.exists()) await part.rename(_dest(f).path);
      }
    } catch (_) {
      _fail(r, retry: true);
      return false;
    }
    await _install(r.id, open);
    _failed.remove(r.id);
    onNotice?.call('Mapa de ${r.name} pronto', NoticeKind.success);
    await _routeFiles(r);
    return true;
  }

  void _fail(RegionEntry r, {required bool retry}) {
    _autoAt[r.id] = retry ? realNowUtc() + retryS : 1 << 62;
    if (_failed.add(r.id)) onNotice?.call('Não consegui baixar ${r.name}', NoticeKind.alert);
  }

  Future<void> _fetchPart(RegionFileRef f, Uri url) => fetchPart(f, _part(f), url, get: get);
}

/// Baixa [f] para [part]: continua do tamanho que já está lá, ou recomeça se o servidor não souber retomar. [onBytes] recebe
/// quanto do arquivo já está no disco. Lança se a rede cair; a parte fica para a próxima.
Future<void> fetchPart(RegionFileRef f, File part, Uri url, {required RangeGet get, void Function(int got)? onBytes}) async {
  var from = await part.exists() ? await part.length() : 0;
  if (from > f.bytes) {
    await part.delete();
    from = 0;
  }
  onBytes?.call(from);
  if (from == f.bytes) return; // completo: a verificação decide
  final reply = await get(url, from);
  if (reply.status != 200 && reply.status != 206) throw HttpException('HTTP ${reply.status}');
  final append = reply.status == 206 && from > 0;
  var got = append ? from : 0;
  final sink = part.openWrite(mode: append ? FileMode.append : FileMode.write);
  try {
    await for (final chunk in reply.body.timeout(kDownloadIdle)) {
      got += chunk.length;
      if (got > f.bytes) throw const HttpException('Arquivo maior que o catálogo');
      sink.add(chunk);
      onBytes?.call(got);
    }
  } finally {
    await sink.close();
  }
}
