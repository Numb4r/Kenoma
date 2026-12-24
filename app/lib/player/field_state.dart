/// 1.0 (M5): o que o jogador fez em campo: Constelações descobertas, vínculos com moradores, a isca armada, as expedições e
/// os usos das estações do mundo. Dart puro.
///
/// Privacidade: o vínculo guarda a identidade do morador, que sai do lugar dele. Por isso fica na chave própria
/// [kBondsKey], que o backup tira; quem já se juntou está na coleção e volta com ela.
library;

import 'progression.dart' show sameDay;

const String kBondsKey = 'bonds_at';

class BondState {
  BondState({this.affinity = 0, this.lastDay = -1, this.joined = false});

  /// Dias diferentes com oferenda (a preferida conta dois).
  int affinity;

  /// O dia local da última oferenda.
  int lastDay;
  bool joined;
}

class LureState {
  const LureState({required this.item, required this.fromUtc});

  final String item;
  final int fromUtc;
}

class Expedition {
  const Expedition({required this.uid, required this.biome, required this.fromUtc, required this.untilUtc});

  /// A criatura; o lugar não se guarda, só o bioma dele.
  final String uid, biome;
  final int fromUtc, untilUtc;
}

class FieldState {
  FieldState({Set<String>? constellations, Map<String, BondState>? bonds, this.lure, List<Expedition>? expeditions, Map<String, int>? stationUses, Set<String>? cores, this.ectoDay = -1, this.ectoUsed = 0, this.detectorOn = false})
      : constellations = {...?constellations},
        bonds = {...?bonds},
        expeditions = [...?expeditions],
        stationUses = {...?stationUses},
        cores = {...?cores};

  factory FieldState.fromJson(Map<String, dynamic>? j, {Map<String, dynamic>? bonds}) => FieldState(
        constellations: {for (final c in (j?['constellations'] as List<dynamic>?) ?? const []) c as String},
        bonds: {
          for (final e in (bonds ?? const {}).entries)
            if (e.value case [final int a, final int d, final int joined]) e.key: BondState(affinity: a, lastDay: d, joined: joined == 1),
        },
        lure: switch (j?['lure']) { [final String item, final int from] => LureState(item: item, fromUtc: from), _ => null },
        expeditions: [
          for (final e in (j?['expeditions'] as List<dynamic>?) ?? const [])
            if (e case [final String uid, final String biome, final int from, final int until]) Expedition(uid: uid, biome: biome, fromUtc: from, untilUtc: until),
        ],
        stationUses: {for (final e in ((j?['station_uses'] as Map<String, dynamic>?) ?? const {}).entries) e.key: e.value as int},
        cores: {for (final c in (j?['cores'] as List<dynamic>?) ?? const []) c as String},
        ectoDay: switch (j?['ecto']) { [final int d, final int _] => d, _ => -1 },
        ectoUsed: switch (j?['ecto']) { [final int _, final int n] => n, _ => 0 },
        detectorOn: (j?['detector'] as bool?) ?? false,
      );

  final Set<String> constellations;
  final Map<String, BondState> bonds;
  LureState? lure;
  final List<Expedition> expeditions;

  /// Quantas vezes cada estação do mundo foi usada, e os Núcleos já cravados em casa (valem lá como a estação).
  final Map<String, int> stationUses;
  final Set<String> cores;

  /// Quanto a bateria do loadout já deu aos selos, e em que dia local.
  int ectoDay, ectoUsed;
  int ectoUsedOn(int day) => sameDay(ectoDay, day) ? ectoUsed : 0;
  void useEcto(int day, int n) {
    ectoUsed = ectoUsedOn(day) + n;
    if (!sameDay(ectoDay, day)) ectoDay = day;
  }

  bool detectorOn;

  bool holds(String uid) => expeditions.any((e) => e.uid == uid);

  Map<String, dynamic> toJson() => {
        if (constellations.isNotEmpty) 'constellations': constellations.toList()..sort(),
        if (lure case final l?) 'lure': [l.item, l.fromUtc],
        if (expeditions.isNotEmpty) 'expeditions': [for (final e in expeditions) [e.uid, e.biome, e.fromUtc, e.untilUtc]],
        if (stationUses.isNotEmpty) 'station_uses': stationUses,
        if (cores.isNotEmpty) 'cores': cores.toList()..sort(),
        if (ectoUsed > 0) 'ecto': [ectoDay, ectoUsed],
        if (detectorOn) 'detector': true,
      };

  Map<String, dynamic> bondsJson() => {for (final e in bonds.entries) e.key: [e.value.affinity, e.value.lastDay, e.value.joined ? 1 : 0]};
}
