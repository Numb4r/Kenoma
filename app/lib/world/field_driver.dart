/// 1.0 (M5): o que o campo faz em volta do jogador: as estações ao alcance, os moradores, os pontos de escavação, a bolha
/// da canção, os aparelhos que ajudam o Radar e o que se aprende andando. Junta as regras de `player/` ao mundo do mapa.
/// Dart puro: o desenho é de `ui/game/field_layer.dart`.
library;

import '../core/astro.dart' show sunAltitudeDeg;
import '../core/climate_events.dart' show climateOfStack, eventsOfStack;
import '../core/behavior.dart';
import '../core/tiles.dart';
import '../crafting/conditions.dart';
import '../crafting/home_actions.dart' show canEnterLot;
import '../crafting/loadout.dart';
import '../crafting/work_actions.dart' show workAround;
import '../data/field_data.dart';
import '../data/game_data.dart';
import '../player/dig.dart';
import '../player/field_actions.dart';
import '../player/game_state.dart';
import '../player/progression.dart' show localDay;
import '../player/song_book.dart';
import '../player/songs.dart';
import '../player/world_stations.dart';
import '../player/works.dart' show WorkDef;
import 'world_points.dart';
import 'world_view.dart';

/// Um ponto do campo à vista: a estação, o morador ou o lugar de cavar.
class FieldMark {
  const FieldMark({required this.point, required this.biome, this.station, this.speciesId, this.ready = true});

  final WorldPoint point;
  final String biome;
  final FieldStation? station;

  /// O morador (Espírito) do ponto.
  final String? speciesId;

  /// O morador ainda aceita uma oferenda hoje.
  final bool ready;
}

class FieldDriver {
  FieldDriver({required this.state, required this.data, required this.world, required this.points, required this.nowUtc});

  final GameState state;
  final GameData data;
  final WorldView world;
  final WorldPoints points;
  final int Function() nowUtc;

  FieldData get _f => data.field;
  double get _x => world.playerX;
  double get _y => world.playerY;

  List<WorldPoint> near(String kind, double radiusM, int t) {
    final k = _f.points[kind];
    return k == null || !world.hasPlayer ? const [] : points.near(k, _x, _y, radiusM, t);
  }

  String biomeOf(WorldPoint p) => world.biomeKeyOf(p.cx20, p.cy20) ?? 'urban';

  // ── O lugar ─────────────────────────────────────────────────────────────────────────────────────────────────────────

  /// [WorldView.dressHere]: a canção, o Santuário, a Represa e, com [stations], as estações que se usam em [h].
  Here dress(Here h, bool stations) {
    final (x, y) = latLonToTileFraction(h.lat, h.lon, biomeZoom);
    final t = h.utc;
    final song = bubbleClimate(state, data.songs, x, y, t);
    var out = song == null ? h : h.withClimate(song);
    if (state.works.standing.isNotEmpty) {
      final dam = _work((d) => d.pool, x, y, t);
      out = out.withWorks(sacred: _work((d) => d.sacred, x, y, t) != null, damM: dam);
    }
    if (!stations) return out;
    final st = stationsHere(state, _f, data.craft, points, x, y, t, touchM: world.touchRangeM, atHome: canEnterLot(state, x, y));
    return out.withStations(st.usable, st.at);
  }

  double? _work(bool Function(WorkDef d) what, double x, double y, int t) => workAround(state, data, what, x, y, t)?.distanceM(x, y);

  /// O clima da canção em ([lat], [lon]), para o que se vê.
  String? bubbleAt(double lat, double lon, int t) {
    final (x, y) = latLonToTileFraction(lat, lon, biomeZoom);
    return bubbleClimate(state, data.songs, x, y, t);
  }

  // ── O que ajuda ─────────────────────────────────────────────────────────────────────────────────────────────────────

  /// Metros a mais na coleta: quem anda ao lado e a Canção do Vento.
  double pickupM() => (companionOf(state) == null ? 0 : _f.companionPickupM) + songSparkPullM(state, data.songs, _x, _y, nowUtc());

  /// [WorldView.aids]: o loadout e a Antena.
  RadarAids aids(int t) {
    final e = loadoutEffects(state, data.craft, t);
    final uv = e['uv_m'] ?? 0;
    final antenna = state.works.standing.isEmpty ? null : workAround(state, data, (d) => d.radar, _x, _y, t);
    final (lat, lon) = tileFractionToLatLon(_x, _y, biomeZoom);
    return (
      scannerBonus: (e['scanner'] ?? 0).round(),
      hearM: e['whisper_m'] ?? 0,
      rangeMult: antenna == null ? 1 : 1.5,
      reveal: [
        if (uv > 0 && sunAltitudeDeg(lat, lon, t) < data.craft.balance.nightSunDeg) (x: _x, y: _y, m: uv),
        if (antenna?.at case final at?) (x: at.$1.toDouble(), y: at.$2.toDouble(), m: data.home.works.byId(antenna!.kind)!.radiusM),
      ],
    );
  }

  // ── À vista ─────────────────────────────────────────────────────────────────────────────────────────────────────────

  int _marksAt = -1;
  (double, double)? _marksFrom;
  List<FieldMark> _marks = const [];

  /// Os pontos a desenhar em [t], refeitos a cada segundo ou quando o jogador anda uma célula.
  List<FieldMark> marks(int t) {
    if (_marksAt == t && _marksFrom == (_x.floorToDouble(), _y.floorToDouble())) return _marks;
    _marksAt = t;
    _marksFrom = (_x.floorToDouble(), _y.floorToDouble());
    final day = localDay(t);
    return _marks = [
      for (final s in _f.stationTypes.values)
        for (final p in near('$kStationPrefix${s.id}', world.viewM, t)) FieldMark(point: p, biome: biomeOf(p), station: s),
      if (state.playerLevel >= _f.dwellerLevel)
        for (final p in near(kDwellerPoint, world.viewM, t))
          if (dwellerSpecies(_f, p, biomeOf(p)) case final id? when !bondOf(state, p).joined)
            FieldMark(point: p, biome: biomeOf(p), speciesId: id, ready: bondOf(state, p).lastDay < day),
      if (_digOpen)
        for (final p in near(kDigPoint, _f.dig.revealM, t))
          if (!state.isDone(p.uid)) FieldMark(point: p, biome: biomeOf(p)),
    ];
  }

  bool get _digOpen => data.phone.apps.any((a) => a.id == 'dig' && a.unlockedAt(state.playerLevel));

  /// O ponto de escavação mais perto que o detector sente, e a quantos metros está. Só com o detector ligado e na Bolsa.
  ({WorldPoint point, double m})? detected(int t) {
    if (!state.field.detectorOn || !_digOpen || state.count(kDetectorItem) == 0) return null;
    final p = near(kDigPoint, _f.dig.detectorM + (loadoutEffects(state, data.craft, t)['detector_m'] ?? 0), t).where((p) => !state.isDone(p.uid)).firstOrNull;
    return p == null ? null : (point: p, m: p.distanceM(_x, _y));
  }

  /// O ponto de escavação ao alcance da mão, ou `null`.
  WorldPoint? digHere(int t) => !_digOpen ? null : near(kDigPoint, _f.dig.revealM, t).where((p) => !state.isDone(p.uid)).firstOrNull;

  /// A parede do ponto [p] para este jogador.
  DigWall wallOf(WorldPoint p) => DigWall.of(p, _f.dig, seed: state.seed, biome: biomeOf(p), tier: reachableTier(state, _f.dig), power: pickTier(state, _f.dig), firmer: loadoutEffects(state, data.craft, nowUtc())['dig_firmness'] ?? 0);

  // ── Canções ─────────────────────────────────────────────────────────────────────────────────────────────────────────

  /// Os climas e eventos de verdade na célula do jogador (sem a bolha: canção não se aprende com canção).
  List<String> sky(int t) {
    if (!world.hasPlayer) return const [];
    final c = world.field.climate, cx = _x.floor() ~/ 2, cy = _y.floor() ~/ 2;
    if (c == null) return const [];
    final id = c.idAt(cx, cy, t);
    return [...climateOfStack(id).split('+'), ...eventsOfStack(id), for (final e in c.eventsBetween(cx, cy, t, t + 1)) e.id];
  }

  /// Toca [song] onde o jogador está. Devolve o que dizer; [path] responde a Canção do Caminho.
  ({bool ok, String text}) play(Song song, {String Function()? path, bool eventClimate = false}) {
    final t = nowUtc();
    final r = playSong(state, data.songs, song, t, x: _x, y: _y, eventClimate: eventClimate);
    switch (r) {
      case SongOutcome.unknown:
        return (ok: false, text: 'O barro reconhece a melodia, você ainda não. Falta aprender.');
      case SongOutcome.waiting:
        return (ok: false, text: '${song.name}: de novo em ${spanText(songWaitS(state, data.songs, song, t))}.');
      case SongOutcome.event:
        return (ok: false, text: 'O céu já tem dono hoje. Espere o evento passar.');
      case SongOutcome.ok:
        break;
    }
    return switch (song.effect.kind) {
      SongEffectKind.wake => (ok: true, text: _wake(song, t)),
      SongEffectKind.path => (ok: true, text: path?.call() ?? 'O caminho não respondeu.'),
      _ => (ok: true, text: song.about),
    };
  }

  String _wake(Song song, int t) {
    final found = [for (final s in world.allEcos) if (s.behavior == EcoBehavior.hidden && world.distanceM(s) <= song.effect.radiusM && !state.isHiddenRevealed(s.uid, t)) s.uid];
    if (found.isEmpty) return 'Nada dormia por aqui.';
    state.revealHidden(found, t, t + data.street.hiddenRevealS.round());
    return found.length == 1 ? 'Um Oculto acordou perto de você.' : '${found.length} Ocultos acordaram perto de você.';
  }

  // ── O tempo ─────────────────────────────────────────────────────────────────────────────────────────────────────────

  /// O que mudou andando: canções aprendidas e Constelações formadas. Devolve o que dizer.
  List<String> tick(int t) => [
        for (final s in learnSongs(state, data.songs, sky(t))) 'Canção aprendida: ${s.name}. Está no grimório da ocarina.',
        for (final c in discoverConstellations(state, data)) _f.text('constellation.found').replaceAll('{nome}', c.name),
      ];

  /// Os biomas por onde o jogador já passou: para onde uma expedição pode ir.
  Set<String> visitedBiomes() {
    const shift = biomeZoom - visitedZoom - 1; // células z17 → z20
    return {
      for (final (x, y) in state.visitedCells) ?world.biomeKeyOf((x << shift) + (1 << (shift - 1)), (y << shift) + (1 << (shift - 1))),
    }..remove('void');
  }
}

/// Um intervalo em palavras curtas: "35 min", "3 h", "2 dias".
String spanText(int s) => s >= 2 * 86400 ? '${(s / 86400).round()} dias' : s >= 3600 ? '${(s / 3600).ceil()} h' : '${(s / 60).ceil().clamp(1, 60)} min';
