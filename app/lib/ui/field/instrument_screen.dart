/// 1.0 (M5): o app do instrumento (GDD, "Instrumentos e canções"): a pauta, o controle fixo embaixo e o Grimório das
/// canções por cima. Uma canção sai quando a sequência dela aparece no fim do que foi tocado; as notas, os efeitos e o nome
/// do instrumento são dado (`cancoes.json`).
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/game_data.dart';
import '../../player/game_state.dart';
import '../../player/song_book.dart';
import '../../player/songs.dart';
import '../../world/field_driver.dart' show spanText;
import '../chime.dart';
import '../craft/ui_art.dart';
import '../instrument/note_pad.dart';
import '../lab/sound_lab_screen.dart' show SoundStaff;
import '../menu/phone_shell.dart';
import '../menu/screen_frame.dart';
import '../tema.dart';

class InstrumentScreen extends StatefulWidget {
  const InstrumentScreen({required this.state, required this.data, required this.nowUtc, required this.onSong, super.key});

  final GameState state;
  final GameData data;
  final int Function() nowUtc;

  /// Tocou [Song] inteira: faz o efeito e diz o que houve.
  final ({bool ok, String text}) Function(Song song) onSong;

  @override
  State<InstrumentScreen> createState() => _InstrumentScreenState();
}

class _InstrumentScreenState extends State<InstrumentScreen> {
  final _played = <int>[];
  Song? _glow;
  String? _said;

  SongBook get _book => widget.data.songs;

  @override
  void dispose() {
    unawaited(stopSounds());
    super.dispose();
  }

  Future<void> _note(int k) async {
    if (_glow != null) return;
    setState(() {
      _played.add(k);
      if (_played.length > 8) _played.removeAt(0);
      _said = null;
    });
    unawaited(playSoundAsset(SongBook.noteAsset(k), instrumentVolume.value));
    final song = _book.playedAtEnd(_played);
    if (song == null) return;
    final r = widget.onSong(song);
    setState(() {
      _said = r.text;
      if (r.ok) _glow = song;
    });
    if (!r.ok) return _played.clear();
    await Future<void>.delayed(const Duration(milliseconds: 450)); // a última nota soa antes da canção
    if (!mounted) return;
    await playSoundAsset(SongBook.songAsset(song.id), instrumentVolume.value);
    if (!mounted) return;
    setState(() {
      _glow = null;
      _played.clear();
    });
  }

  @override
  Widget build(BuildContext context) => PhoneScreen(
        title: _book.instrumentName,
        child: Column(children: [
          Expanded(
            child: ListenableBuilder(
              listenable: widget.state,
              builder: (_, _) => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
                const SectionTitle('Grimório das canções'),
                for (final s in _book.adopted) _card(s),
              ]),
            ),
          ),
          Container(
            color: KCores.contorno,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SoundStaff(played: _played, glow: _glow != null),
              const SizedBox(height: 4),
              Text(_said ?? (_glow?.name ?? 'Toque as notas de uma canção.'),
                  key: const Key('instrument-said'), textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: KTexto.corpoPequeno.copyWith(color: _glow != null ? KCores.sinalCiano : KCores.textoMudo)),
              const SizedBox(height: 8),
              NotePad(onNote: _note, enabled: _glow == null, cell: 64),
            ]),
          ),
        ]),
      );

  Widget _card(Song s) {
    final now = widget.nowUtc();
    final known = widget.state.songs.known.contains(s.id);
    final wait = known ? songWaitS(widget.state, _book, s, now) : 0;
    final active = widget.state.songs.bubbleAt(now)?.song == s.id || widget.state.songs.active(s.effect.kind, now);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: UiFrame(
        name: known ? 'list_row' : 'list_row_locked',
        padding: const EdgeInsets.all(12),
        child: Column(key: Key('song-${s.id}'), crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(known ? s.name : 'Canção desconhecida', style: KTexto.corpo.copyWith(color: known ? KCores.texto : KCores.textoMudo)),
          const SizedBox(height: 6),
          if (known) NoteRow(s.notes, size: 16),
          if (known) const SizedBox(height: 6),
          Text(known ? s.about : s.learn.hint, style: KTexto.corpoPequeno),
          if (active) Text('Soando agora.', style: KTexto.corpoPequeno.copyWith(color: KCores.sinalCiano)) else if (wait > 0) Text('De novo em ${spanText(wait)}.', style: KTexto.corpoPequeno.copyWith(color: KCores.veuClaro)),
        ]),
      ),
    );
  }
}
