import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/seed.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/crafting/work_actions.dart';
import 'package:kenoma/data/ground_pack.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/player/works.dart';
import 'package:kenoma/save/backup.dart';
import 'package:kenoma/save/ksv1.dart';
import 'package:kenoma/save/migrations.dart';
import 'package:kenoma/world/city_scene.dart';
import 'package:kenoma/world/work_site.dart';

import '../support/fixtures.dart';

/// 0.30.0: as obras no mundo, num mundo fixo (Cambuí, relógio fixo).
void main() {
  final data = loadGameData();
  const t0 = 1796000000, h = 3600, day = 86400;
  final (px, py) = latLonToTileFraction(-22.8936, -47.0536, biomeZoom);
  final mpc = metersPerCell(-22.8936);
  ({SiteMiss miss, double x, double y}) ok(double dxM, [double dyM = 0]) => (miss: SiteMiss.ok, x: px + dxM / mpc, y: py + dyM / mpc);

  GameState player({int level = 15}) => GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)..levelOverride = level;
  GameState withKits({int level = 15}) {
    final s = player(level: level);
    for (final d in data.home.works.list) {
      s.add(d.kit, 2);
    }
    return s;
  }

  test('as obras abrem no 15, com 1 obra no 15, 2 no 20, 3 no 25 e 4 no 30', () {
    final b = data.progress.home.works;
    expect([for (final l in [14, 15, 19, 20, 25, 30, 40]) b.limitAt(l)], [0, 1, 1, 2, 3, 4, 4]);
    expect(plantWork(withKits(level: 14), data, 'item.work.garden', ok(0), 'urban', t0).result, WorkResult.locked);
    final s = withKits();
    expect(plantWork(s, data, 'item.work.garden', ok(0), 'urban', t0).result, WorkResult.ok);
    expect(plantWork(s, data, 'item.work.mine', ok(500), 'urban', t0).result, WorkResult.limit);
    expect(nextLimitLevel(s), 20);
    s.levelOverride = 20;
    expect(plantWork(s, data, 'item.work.mine', ok(500), 'urban', t0).result, WorkResult.ok);
    expect(s.count('item.work.garden'), 1, reason: 'o kit sai da Bolsa');
    expect(plantWork(player(), data, 'item.work.garden', ok(0), 'urban', t0).result, WorkResult.noKit);
  });

  test('o lugar: calçada ou parque serve; asfalto, prédio, água e longe de tudo não, com o motivo', () {
    // Uma rua local de leste a oeste no meio, um prédio ao norte, um lago ao sul e um parque a oeste.
    final road = CityRoad('local', Float64List.fromList([px - 10, py, px + 10, py]));
    Float64List box(double x0, double y0, double x1, double y1) => Float64List.fromList([x0, y0, x1, y0, x1, y1, x0, y1]);
    final building = box(px - 2, py - 3, px + 2, py - 1.2);
    final lake = box(px - 2, py + 3, px + 2, py + 5);
    final park = box(px - 9, py + 1, px - 6, py + 3);
    final plaza = GroundArea(GroundKind.paved, box(px + 6, py + 1, px + 9, py + 3));
    ({SiteMiss miss, double x, double y}) at(double x, double y) =>
        workSite(roads: [road], greens: [[park]], waters: [[lake]], buildings: [building], areas: [plaza], x: x, y: y, mpc: mpc);
    final side = (roadWidthM('local') / 2 + sidewalkWidthM('local') / 2) / mpc;
    final onRoad = at(px, py + 0.05);
    expect(onRoad.miss, SiteMiss.ok, reason: 'no asfalto, com a calçada a poucos metros: vai para a calçada');
    expect(onRoad.y, closeTo(py + side, 1e-9));
    expect(at(px - 7.5, py + 2).miss, SiteMiss.ok, reason: 'no parque, fica onde está');
    expect(at(px + 7.5, py + 2).miss, SiteMiss.ok, reason: 'na praça calçada');
    expect(at(px, py - 2.5).miss, SiteMiss.building);
    expect(at(px, py + 4.5).miss, SiteMiss.water);
    expect(at(px + 30, py + 30).miss, SiteMiss.notWalkable);
    final wide = CityRoad('principal', Float64List.fromList([px - 10, py + 20, px + 10, py + 20]));
    final mid = workSite(roads: [wide], greens: const [], waters: const [], buildings: const [], x: px, y: py + 20, mpc: mpc, snapM: 2);
    expect(mid.miss, SiteMiss.asphalt, reason: 'no meio da avenida, sem calçada a 2 m');
    final s = withKits();
    expect(plantWork(s, data, 'item.work.garden', at(px, py - 2.5), 'urban', t0).result, WorkResult.site);
    expect(s.works.list, isEmpty);
  });

  test('a menos de 200 m de outra obra sua, não', () {
    final s = withKits(level: 30);
    expect(plantWork(s, data, 'item.work.garden', ok(0), 'urban', t0).result, WorkResult.ok);
    expect(plantWork(s, data, 'item.work.mine', ok(190), 'urban', t0).result, WorkResult.tooClose);
    expect(plantWork(s, data, 'item.work.mine', ok(0, 210), 'urban', t0).result, WorkResult.ok);
  });

  test('24 h de canteiro: nada produz nem muda o entorno; firmada, a Horta faz ervas 50% mais rápido que a da casa', () {
    final s = withKits();
    final w = plantWork(s, data, 'item.work.garden', ok(0), 'urban', t0).work!;
    s.collection.add(const CreatureInstance(uid: 'f1', speciesId: 'frond.eco', level: 1, capturedUtc: t0));
    expect(assignWork(s, data, w.uid, 'f1', px, py, t0), WorkResult.ok);
    final b = data.progress.home.works;
    expect(w.strength(b, t0 + 23 * h), 0);
    expect(workView(s, data, w, t0 + 24 * h).ready, 0, reason: 'no canteiro, nada');
    final period = (data.progress.home.periodOf('frond.eco', 1)! / 1.5).round();
    expect(period, 7200, reason: 'a estação da casa faz um item a cada 3 h; a obra, a cada 2 h');
    final v = workView(s, data, w, t0 + 24 * h + 3 * period);
    expect(v.ready, 3);
    expect(collectWork(s, data, w.uid, px, py, t0 + 24 * h + 3 * period), WorkResult.ok);
    expect(s.count('item.herbs'), 9, reason: 'três peças de 3 ervas');
    expect(w.strength(b, t0 + 24 * h + 12 * h), closeTo(12 * h / b.growS, 1e-9), reason: 'o efeito cresce do centro para fora');
  });

  test('o depósito é de 24 h e para a obra cheia; a Mina tira o material do bioma do lugar em ciclo', () {
    final s = withKits()..add('item.ref.cold_iron', 10)..add('item.chalk', 20);
    final w = plantWork(s, data, 'item.work.mine', ok(0), 'sacred', t0).work!;
    s.collection.add(const CreatureInstance(uid: 'c1', speciesId: 'clod.eco', level: 1, capturedUtc: t0));
    assignWork(s, data, w.uid, 'c1', px, py, t0);
    for (var d = 1; d <= 5; d++) {
      payWork(s, data, w.uid, px, py, t0 + d * h);
    }
    final v = workView(s, data, w, t0 + 24 * h + 5 * day);
    expect(v.cap, 12, reason: '24 h a cada 2 h');
    expect(v.ready, 12, reason: 'cheio, parou');
    final cycle0 = {for (final id in data.home.works.byId('mine')!.product.cycleOf('sacred')) id: s.count(id)};
    collectWork(s, data, w.uid, px, py, t0 + 24 * h + 5 * day);
    final cycle = data.home.works.byId('mine')!.product.cycleOf('sacred');
    final want = <String, int>{};
    for (final id in cycle) {
      want[id] = (want[id] ?? 0) + 1;
    }
    for (final e in want.entries) {
      expect(s.count(e.key) - cycle0[e.key]!, e.value, reason: e.key);
    }
  });

  test('recolher, trocar quem trabalha e pagar só a até 40 m da obra', () {
    final s = withKits();
    final w = plantWork(s, data, 'item.work.garden', ok(0), 'urban', t0).work!;
    s.collection.add(const CreatureInstance(uid: 'f1', speciesId: 'frond.eco', level: 1, capturedUtc: t0));
    expect(assignWork(s, data, w.uid, 'f1', px + 41 / mpc, py, t0), WorkResult.away);
    expect(assignWork(s, data, w.uid, 'f1', px + 39 / mpc, py, t0), WorkResult.ok);
    expect(collectWork(s, data, w.uid, px + 60 / mpc, py, t0 + 2 * day), WorkResult.away);
    expect(payWork(s, data, w.uid, px + 60 / mpc, py, t0), WorkResult.away);
    expect(s.busy('f1'), isTrue, reason: 'quem trabalha numa obra sai do Círculo');
    expect(s.toggleCircle('f1'), isFalse);
  });

  test('sem manutenção a obra pausa e o efeito esmaece; pagando, volta como estava, sem perder nada', () {
    final s = withKits()..add('item.pure_water', 20)..add('item.chalk', 20);
    final w = plantWork(s, data, 'item.work.garden', ok(0), 'urban', t0).work!;
    s.collection.add(const CreatureInstance(uid: 'f1', speciesId: 'frond.eco', level: 1, capturedUtc: t0));
    assignWork(s, data, w.uid, 'f1', px, py, t0);
    final b = data.progress.home.works;
    final firm = t0 + b.settleS, due = w.paidUntil;
    expect(due, firm + day, reason: 'o primeiro dia vem pago');
    final grown = w.strength(b, due);
    expect(w.paused(b, due + h), isTrue);
    expect(w.strength(b, due + b.fadeS ~/ 2), closeTo(grown / 2, 1e-9), reason: 'esmaece aos poucos');
    expect(w.strength(b, due + b.fadeS), 0);
    final before = workView(s, data, w, due).ready;
    expect(workView(s, data, w, due + 3 * day).ready, before, reason: 'pausada, não produz');
    expect(payWork(s, data, w.uid, px, py, due + 3 * day), WorkResult.ok);
    expect(w.strength(b, due + 3 * day), closeTo(grown, 1e-9), reason: 'pagou, volta como estava');
    expect(workView(s, data, w, due + 3 * day).ready, before, reason: 'o que tinha feito continua no depósito');
    expect(collectWork(s, data, w.uid, px, py, due + 3 * day), WorkResult.ok);
    expect(s.count('item.herbs'), before * 3);
    expect(workView(s, data, w, due + 3 * day + 2 * h).ready, 1, reason: 'e volta a produzir de onde parou');
    expect(s.count('item.pure_water'), 18);
    for (var i = 0; i < 6; i++) {
      payWork(s, data, w.uid, px, py, due + 3 * day);
    }
    expect(payWork(s, data, w.uid, px, py, due + 3 * day), WorkResult.prepaid, reason: 'até 7 dias adiantados');
  });

  test('o save guarda as obras; a posição fica fora do backup e do QR, e a obra volta sem lugar até ser plantada de novo', () {
    final s = withKits(level: 20);
    final w = plantWork(s, data, 'item.work.garden', ok(0), 'urban', t0).work!;
    plantWork(s, data, 'item.work.mine', ok(0, 400), 'lit', t0);
    final json = s.toJson(t0);
    final back = GameState.fromJson(jsonDecode(jsonEncode(json)) as Map<String, dynamic>, data.progress);
    expect(jsonEncode(back.works.toJson()), jsonEncode(s.works.toJson()));
    expect(back.works.byUid(w.uid)!.at!.$1, closeTo(w.at!.$1, 0.01));
    final backup = decodeKsv(exportBackup(json));
    expect(backup.containsKey(kWorksAtKey), isFalse);
    final text = jsonEncode(backup);
    expect(text, isNot(contains(w.at!.$1.toStringAsFixed(2))));
    final restored = GameState.fromJson(backup, data.progress);
    expect(restored.works.list, hasLength(2));
    expect(restored.works.list.every((x) => x.at == null), isTrue);
    expect(restored.works.byUid(w.uid)!.strength(data.progress.home.works, t0 + 9 * day), 0, reason: 'sem lugar, nada no mapa');
    expect(replantWork(restored, w.uid, ok(1000)), WorkResult.ok);
    expect(groupQrPayload(s.groupCode), 'kenoma:group:${normalizeSeedCode(s.groupCode)}');
  });

  test('v17 vira v18 sem obra nenhuma', () {
    final out = migrateSave({'schema_version': 17, 'group_code': 'KENOMA-TESTE'});
    expect(out['schema_version'], 18);
    expect(GameState.fromJson(out, data.progress).works.list, isEmpty);
  });
}
