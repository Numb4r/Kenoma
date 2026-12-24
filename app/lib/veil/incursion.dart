/// 1.0 (M6): as Incursões (GDD): uma rota ramificada de salas montada pela seed, igual para os amigos que entram pelo mesmo
/// lugar. O que se guarda é o caminho escolhido e o que já foi ganho; o lugar de onde ela começou não vai no backup. Dart puro.
library;

import 'dart:math' as math;

import '../core/pcg32.dart';

enum RoomKind { tuning, sigils, choice, rest, treasure, guardian }

class Room {
  const Room({required this.column, required this.row, required this.kind, required this.model, required this.next});

  final int column, row;
  final RoomKind kind;

  /// Qual dos modelos daquele tipo (`fase3.json`, `rooms`).
  final int model;

  /// As linhas da coluna seguinte a que esta sala leva.
  final List<int> next;
}

/// O mapa inteiro da Incursão: `rooms[coluna][linha]`. A primeira coluna tem uma sala só, e a última é o guardião.
class IncursionMap {
  const IncursionMap(this.rooms);

  final List<List<Room>> rooms;

  int get columns => rooms.length;

  Room room(int column, int row) => rooms[column][row];
}

/// Os pesos das salas do meio. O descanso é garantido na penúltima coluna.
const _weights = {RoomKind.tuning: 4, RoomKind.sigils: 3, RoomKind.choice: 3, RoomKind.rest: 1, RoomKind.treasure: 2};

/// A rota da semente [hash], com [columns] colunas e [models] modelos por tipo de sala.
IncursionMap buildIncursion(int hash, {required int columns, int models = 5}) {
  assert(columns >= 4);
  final rng = Pcg32(hash, 0x494e43); // INC
  final counts = [1, for (var c = 1; c < columns - 1; c++) 2 + rng.nextInt(2), 1];
  RoomKind pick() {
    var r = rng.nextInt(_weights.values.reduce((a, b) => a + b));
    for (final e in _weights.entries) {
      if ((r -= e.value) < 0) return e.key;
    }
    return RoomKind.tuning;
  }

  final out = <List<Room>>[];
  final used = {for (final k in RoomKind.values) k: rng.nextInt(models)}; // os modelos rodam: sala igual só depois das cinco
  for (var c = 0; c < columns; c++) {
    final n = counts[c], after = c + 1 < columns ? counts[c + 1] : 0;
    final edges = List.generate(n, (_) => <int>{});
    if (after > 0) {
      // Cada sala leva à mais alinhada e, às vezes, à vizinha; e toda sala seguinte tem por onde chegar.
      for (var r = 0; r < n; r++) {
        final to = n == 1 ? 0 : (r * (after - 1) / (n - 1)).round();
        edges[r].add(to);
        if (n == 1) {
          edges[r].addAll([for (var k = 0; k < after; k++) k]);
        } else if (rng.nextInt(2) == 0) {
          edges[r].add((to + (rng.nextInt(2) == 0 ? 1 : -1)).clamp(0, after - 1));
        }
      }
      for (var k = 0; k < after; k++) {
        if (!edges.any((e) => e.contains(k))) edges[n == 1 ? 0 : (k * (n - 1) / math.max(1, after - 1)).round()].add(k);
      }
    }
    final restRow = c == columns - 2 ? rng.nextInt(n) : -1;
    out.add([
      for (var r = 0; r < n; r++)
        () {
          final kind = c == columns - 1 ? RoomKind.guardian : c == 0 ? RoomKind.tuning : r == restRow ? RoomKind.rest : pick();
          final model = used[kind]!;
          used[kind] = (model + 1) % models;
          return Room(column: c, row: r, kind: kind, model: model, next: edges[r].toList()..sort());
        }(),
    ]);
  }
  return IncursionMap(out);
}

enum IncursionOrigin { dungeon, rift }

/// A Incursão em curso do jogador: só uma por vez.
class IncursionRun {
  IncursionRun({required this.hash, required this.origin, required this.theme, required this.level, required this.startUtc, this.endUtc, List<int>? path, this.cleared = false, Map<String, int>? loot, this.fails = 0})
      : path = [...?path],
        loot = {...?loot};

  static IncursionRun? fromJson(Object? j) {
    if (j is! Map<String, dynamic>) return null;
    return IncursionRun(
      hash: int.parse(j['hash'] as String, radix: 16) | (int.parse(j['hash_hi'] as String, radix: 16) << 32),
      origin: IncursionOrigin.values.byName(j['origin'] as String),
      theme: j['theme'] as String,
      level: j['level'] as int,
      startUtc: j['start'] as int,
      endUtc: j['end'] as int?,
      path: [for (final p in j['path'] as List<dynamic>) p as int],
      cleared: (j['cleared'] as bool?) ?? false,
      loot: {for (final e in ((j['loot'] as Map<String, dynamic>?) ?? const {}).entries) e.key: e.value as int},
      fails: (j['fails'] as int?) ?? 0,
    );
  }

  /// A semente da rota. Não é o uid do lugar: sai dele por outro hash, e daqui não se volta ao lugar.
  final int hash;
  final IncursionOrigin origin;

  /// O bioma da dungeon ou o id do Aethyr da Fenda.
  final String theme;
  final int level, startUtc;

  /// Quando ela se desfaz (a Fenda colapsa), ou `null`.
  final int? endUtc;

  /// A linha escolhida em cada coluna já alcançada.
  final List<int> path;

  /// A sala atual já foi vencida: falta escolher a próxima.
  bool cleared;

  /// O que já foi ganho; entra na Bolsa ao terminar ou ao sair.
  final Map<String, int> loot;
  int fails;

  int get columns => origin == IncursionOrigin.rift ? 8 : 6;
  late final IncursionMap map = buildIncursion(hash, columns: columns);
  Room get room => path.isEmpty ? map.room(0, 0) : map.room(path.length - 1, path.last);
  bool get finished => cleared && room.kind == RoomKind.guardian;
  bool expired(int now) => endUtc != null && now >= endUtc!;

  void enter() {
    if (path.isEmpty) path.add(0);
  }

  void win(Map<String, int> gain) {
    cleared = true;
    for (final e in gain.entries) {
      loot[e.key] = (loot[e.key] ?? 0) + e.value;
    }
  }

  /// Vai para a sala [row] da coluna seguinte. `false` se não há caminho ou a atual não foi vencida.
  bool go(int row) {
    if (!cleared || !room.next.contains(row)) return false;
    path.add(row);
    cleared = false;
    return true;
  }

  Map<String, dynamic> toJson() => {
        'hash': (hash & 0xffffffff).toRadixString(16),
        'hash_hi': (hash >>> 32).toRadixString(16),
        'origin': origin.name,
        'theme': theme,
        'level': level,
        'start': startUtc,
        'end': ?endUtc,
        'path': path,
        if (cleared) 'cleared': true,
        if (loot.isNotEmpty) 'loot': loot,
        if (fails > 0) 'fails': fails,
      };
}
