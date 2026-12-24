/// 1.0 (M5): as canções que o jogador sabe, as esperas e os efeitos em curso (GDD, "Instrumentos e canções"). As notas, os
/// efeitos, as esperas e o jeito de aprender são dado (`assets/data/cancoes.json`). O clima tocado é uma bolha pessoal: só
/// este aparelho a vê, e o mundo dos amigos não muda. Dart puro.
///
/// Privacidade: o lugar da bolha fica fora do bloco `songs`, na chave própria [kSongsAtKey], que o backup tira.
library;

import 'dart:math' as math;

import '../core/fnv.dart';
import '../core/tiles.dart';
import '../world/personal_layer.dart' show WorkAura;
import 'game_state.dart';
import 'song_book.dart';

const String kSongsAtKey = 'songs_at';

/// Os efeitos com prazo que não têm lugar: [SongEffectKind.calm] e [SongEffectKind.lullaby].
class SongState {
  SongState({Set<String>? known, Map<String, int>? played, Map<String, int>? until, this.bubble}) : known = {...?known}, played = {...?played}, until = {...?until};

  factory SongState.fromJson(Map<String, dynamic>? j, {Object? at}) => SongState(
        known: {for (final k in (j?['known'] as List<dynamic>?) ?? const []) k as String},
        played: _ints(j?['played']),
        until: _ints(j?['until']),
        // Sem o lugar (backup), a bolha acabou: a canção volta no dia seguinte, como sempre.
        bubble: switch ((j?['bubble'], at)) {
          ([final String song, final int from, final int until], [final num x, final num y]) => SongBubble(song: song, fromUtc: from, untilUtc: until, x: x.toDouble(), y: y.toDouble()),
          _ => null,
        },
      );

  static Map<String, int> _ints(Object? m) => {for (final e in ((m as Map<String, dynamic>?) ?? const {}).entries) e.key: e.value as int};

  /// O Grimório: os ids das canções aprendidas.
  final Set<String> known;

  /// Quando cada canção foi tocada por último.
  final Map<String, int> played;

  /// Até quando vale cada efeito sem lugar.
  final Map<String, int> until;
  SongBubble? bubble;

  bool active(SongEffectKind kind, int now) => (until[kind.name] ?? 0) > now;

  /// A bolha em curso em [now], ou `null`.
  SongBubble? bubbleAt(int now) => switch (bubble) { final b? when b.covers(now) => b, _ => null };

  Map<String, dynamic> toJson() => {
        'known': known.toList()..sort(),
        if (played.isNotEmpty) 'played': played,
        if (until.isNotEmpty) 'until': until,
        if (bubble case final b?) 'bubble': [b.song, b.fromUtc, b.untilUtc],
      };

  List<double>? atJson() => bubble == null ? null : [bubble!.x, bubble!.y];
}

class SongBubble {
  const SongBubble({required this.song, required this.fromUtc, required this.untilUtc, required this.x, required this.y});

  final String song;
  final int fromUtc, untilUtc;

  /// O centro, em células z21.
  final double x, y;

  bool covers(int t) => t >= fromUtc && t < untilUtc;
}

enum SongOutcome { ok, unknown, waiting, event }

/// Quanto falta para [song] poder ser tocada de novo. As canções do mesmo [Song.group] dividem a espera (uma de clima por dia).
int songWaitS(GameState s, SongBook book, Song song, int now) {
  var left = 0;
  for (final o in book.songs) {
    if (o.id != song.id && (song.group == null || o.group != song.group)) continue;
    final at = s.songs.played[o.id];
    if (at != null && at <= now) left = math.max(left, at + o.cooldownS - now);
  }
  return left;
}

/// Toca [song] em ([x], [y]) (células z21). Só vale para canção aprendida e fora da espera; canção de clima não troca um
/// clima forçado por evento ([eventClimate]). O Despertar e o Caminho são do mapa: aqui só a espera entra.
SongOutcome playSong(GameState s, SongBook book, Song song, int now, {required double x, required double y, bool eventClimate = false, bool free = false}) {
  if (!free) {
    if (!s.songs.known.contains(song.id)) return SongOutcome.unknown;
    if (songWaitS(s, book, song, now) > 0) return SongOutcome.waiting;
  }
  final e = song.effect;
  if (e.kind == SongEffectKind.bubble && eventClimate) return SongOutcome.event;
  s.songs.played[song.id] = now;
  switch (e.kind) {
    case SongEffectKind.bubble:
      s.songs.bubble = SongBubble(song: song.id, fromUtc: now, untilUtc: now + e.durationS, x: x, y: y);
    case SongEffectKind.calm || SongEffectKind.lullaby:
      s.songs.until[e.kind.name] = now + e.durationS;
    case SongEffectKind.wake || SongEffectKind.path || SongEffectKind.none:
      break;
  }
  s.recordEvent('song', song.id, 1);
  s.changed();
  return SongOutcome.ok;
}

/// Gasta o efeito [kind] (a próxima sintonia). `false` se não estava valendo.
bool useSongEffect(GameState s, SongEffectKind kind, int now) {
  if (!s.songs.active(kind, now)) return false;
  s.songs.until.remove(kind.name);
  s.changed();
  return true;
}

/// O que o jogador aprende agora, com o instrumento já na mão ([Song.learn]): pelo nível (o mentor ensina), estando no clima
/// ou no evento de verdade ([sky], os ids do mundo, sem a bolha) ou por algo que ele fez. Devolve as novas.
List<Song> learnSongs(GameState s, SongBook book, Iterable<String> sky) {
  if (s.playerLevel < book.unlockLevel) return const [];
  final fresh = <Song>[
    for (final o in book.adopted)
      if (!s.songs.known.contains(o.id) && o.learn.met(level: s.playerLevel, sky: sky, count: s.story.count)) o,
  ];
  for (final o in fresh) {
    s.songs.known.add(o.id);
    s.recordEvent('song_learned_${o.id}', '', 1);
  }
  return fresh;
}

/// O clima da bolha em ([x], [y]) (células z21) no instante [t], ou `null` fora dela.
String? bubbleClimate(GameState s, SongBook book, double x, double y, int t) {
  final b = s.songs.bubbleAt(t);
  final e = b == null ? null : book.byId(b.song)?.effect;
  if (b == null || e == null || e.climate == null) return null;
  return _meters(b, x, y) <= e.radiusM ? e.climate : null;
}

double _meters(SongBubble b, double x, double y) {
  final (lat, _) = tileFractionToLatLon(b.x, b.y, biomeZoom);
  return math.sqrt((x - b.x) * (x - b.x) + (y - b.y) * (y - b.y)) * metersPerCell(lat);
}

/// Quantos metros a mais as Fagulhas vêm até o jogador (a Canção do Vento), enquanto ele está na bolha.
double songSparkPullM(GameState s, SongBook book, double x, double y, int t) {
  final b = s.songs.bubbleAt(t);
  final e = b == null ? null : book.byId(b.song)?.effect;
  return b == null || e == null || _meters(b, x, y) > e.radiusM ? 0 : e.sparkPullM;
}

/// O que a bolha acrescenta à camada pessoal: os Ecos do clima tocado, só para este jogador.
List<WorkAura> songAuras(GameState s, SongBook book) {
  final b = s.songs.bubble;
  final e = b == null ? null : book.byId(b.song)?.effect;
  if (b == null || e == null || e.spawn.isEmpty) return const [];
  final (lat, _) = tileFractionToLatLon(b.x, b.y, biomeZoom);
  return [
    WorkAura(
      key: fnv1a64([salt('song'), b.fromUtc]),
      x: b.x,
      y: b.y,
      r: e.radiusM / metersPerCell(lat),
      spawn: e.spawn,
      chance: e.ecoChance,
      strength: (t) => b.covers(t) ? 1 : 0,
    ),
  ];
}
