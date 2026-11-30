/// O Laboratório de som do debug (0.31.0, etapas 1b e 1c): ouvir no alto-falante do celular os dois instrumentos (apito,
/// ocarina) nos três timbres antes da escolha. O controle (cruz e ação) e a pauta das últimas oito notas como vão ser no
/// jogo; no modo jogo, quando a sequência de uma canção fecha o que foi tocado, a entrada trava, a pauta brilha e a canção
/// completa toca inteira (sem o efeito). Mais a sequência livre (o dono digita, o aparelho sintetiza) e as gravações de
/// referência que estiverem no aparelho. Os OGG vêm de `tools/audio/sintetizar.py` (`assets/debug/som/`, só na build do
/// dono).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import '../../dev/free_sequence.dart';
import '../../dev/lab_synth.dart';
import '../../player/song_book.dart';
import '../chime.dart';
import '../colors.dart';
import '../instrument/note_pad.dart';
import '../menu/phone_shell.dart' show PhoneScreen;
import '../menu/screen_frame.dart' show SectionTitle;
import '../tuning/tuning_screen.dart' show PixelButton;

const kLabInstruments = ['apito', 'ocarina'];
const kLabTimbres = ['oca', 'aerada', 'limpa'];

/// O volume do laboratório (a tela e o `cmd` usam o mesmo).
final ValueNotifier<double> soundLabVolume = ValueNotifier(0.8);

/// O caminho do OGG [name] (`oca_1_do`, `aerada_chuva_completa`...) do [instrument].
String soundLabAsset(String instrument, String name) => 'assets/debug/som/$instrument/$name.ogg';

Future<Map<String, dynamic>> _songsJson() async => jsonDecode(await rootBundle.loadString('assets/data/cancoes.json')) as Map<String, dynamic>;

Future<SongBook> loadSongBook() async => SongBook.fromJson(await _songsJson());

/// Toca um som do laboratório pelo nome curto: uma nota (`do`...`la`), `escala`, a curta de uma opção (`chuva_a`), a
/// completa (`chuva_a_completa`) ou `tempestade_estendida`. Termina quando o som acaba.
Future<void> playSoundLab(SongBook book, String instrument, String timbre, String what) {
  final k = book.notes.indexWhere((n) => n.id == what);
  final name = k >= 0 ? '${timbre}_${k + 1}_$what' : '${timbre}_$what';
  return playSoundAsset(soundLabAsset(instrument, name), soundLabVolume.value);
}

/// As gravações de referência do dono: os arquivos de `referencia/` na pasta do app no armazenamento do aparelho
/// (`Android/data/com.numb4r.kenoma/files/referencia`), postas lá por `tools/audio/enviar_referencias.sh`. Nunca no git nem
/// em APK nenhum.
Future<List<File>> soundLabReferences() async {
  try {
    final base = await getExternalStorageDirectory();
    final dir = Directory('${base!.path}/referencia');
    if (!dir.existsSync()) return const [];
    return [for (final f in dir.listSync().whereType<File>()) f]..sort((a, b) => a.path.compareTo(b.path));
  } catch (_) {
    return const [];
  }
}

/// A sequência livre fica num arquivo dos documentos do app: fora do save, do backup exportado e do git.
Future<File?> _freeFile() async {
  try {
    return File('${(await getApplicationDocumentsDirectory()).path}/som_lab_livre.txt');
  } catch (_) {
    return null;
  }
}

/// Sintetiza a sequência livre [notes] no timbre, com a regra da versão completa, num WAV temporário.
Future<String> _renderFree(Map<String, dynamic> json, String instrument, String timbre, List<FreeNote> notes) async {
  final dir = (await getTemporaryDirectory()).path;
  final bytes = await Isolate.run(() {
    final five = [for (final n in json['notes'] as List) (n['hz'] as num).toDouble()];
    final synth = LabSynth(
      timbre: LabTimbre.fromJson((json['instruments'] as Map)[instrument][timbre] as Map<String, dynamic>),
      rule: FullRule.fromJson(json['full'] as Map<String, dynamic>),
      lowHz: five.first,
      highHz: five.last,
    );
    // O ganho do timbre é o do script: 0,7 sobre o pico da escala.
    final scale = synth.sequence([for (final k in const [0, 1, 2, 3, 4, 3, 2, 1, 0]) (hz: five[k], seconds: 0.45)], 7);
    var peak = 1e-9;
    for (final v in scale) {
      peak = peak < v.abs() ? v.abs() : peak;
    }
    return labWav(synth.fullVersion(notes, 11), 0.7 / peak);
  });
  final f = File('$dir/som_lab_livre.wav');
  await f.writeAsBytes(bytes, flush: true);
  return f.path;
}

class SoundLabScreen extends StatefulWidget {
  const SoundLabScreen({this.instrument = 'apito', this.timbre = 'oca', super.key});

  final String instrument, timbre;

  @override
  State<SoundLabScreen> createState() => _SoundLabScreenState();
}

class _SoundLabScreenState extends State<SoundLabScreen> {
  SongBook? _book;
  Map<String, dynamic>? _json;
  late String _instrument = widget.instrument, _timbre = widget.timbre;
  bool _gameMode = true;
  final _played = <int>[];
  Song? _glow; // a canção que travou a entrada e está tocando inteira
  final _free = TextEditingController();
  String? _freeNote; // o erro da sequência livre, ou "sintetizando"
  List<File> _refs = const [];

  @override
  void initState() {
    super.initState();
    _songsJson().then((j) => mounted ? setState(() => (_json = j, _book = SongBook.fromJson(j))) : null);
    _freeFile().then((f) async {
      if (f != null && f.existsSync() && mounted) _free.text = await f.readAsString();
    });
    soundLabReferences().then((r) => mounted ? setState(() => _refs = r) : null);
  }

  @override
  void dispose() {
    unawaited(stopSounds());
    _free.dispose();
    super.dispose();
  }

  Future<void> _note(int k) async {
    final book = _book;
    if (book == null || _glow != null) return;
    setState(() {
      _played.add(k);
      if (_played.length > 8) _played.removeAt(0);
    });
    unawaited(playSoundLab(book, _instrument, _timbre, book.notes[k - 1].id));
    if (!_gameMode) return;
    final song = book.atEnd(_played);
    if (song == null) return;
    setState(() => _glow = song);
    await Future<void>.delayed(const Duration(milliseconds: 450)); // a última nota soa antes da canção
    if (!mounted) return;
    await playSoundLab(book, _instrument, _timbre, '${song.key}_completa');
    if (!mounted) return;
    setState(() {
      _glow = null;
      _played.clear();
    });
  }

  Future<void> _playFree() async {
    final json = _json;
    if (json == null) return;
    final text = _free.text;
    unawaited(_freeFile().then((f) => f?.writeAsString(text)));
    final List<FreeNote> notes;
    try {
      notes = parseFreeSequence(text);
    } on FreeSequenceError catch (e) {
      setState(() => _freeNote = e.message);
      return;
    }
    setState(() => _freeNote = 'sintetizando…');
    final path = await _renderFree(json, _instrument, _timbre, notes);
    if (!mounted) return;
    setState(() => _freeNote = null);
    await playSoundAsset(path, soundLabVolume.value);
  }

  Widget _choice(List<String> options, String current, void Function(String) pick) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final o in options) PixelButton(label: o == current ? '[$o]' : o, color: o == current ? kSignal : kDim, onTap: () => setState(() => pick(o))),
      ]);

  static const _small = TextStyle(fontSize: 8, color: kText, height: 2);

  /// 0.31.0, etapa 1d: o controle fica fixo embaixo, sempre inteiro, com a pauta logo acima; o resto rola por cima (o
  /// layout do app do instrumento na etapa 2).
  @override
  Widget build(BuildContext context) {
    final book = _book;
    return PhoneScreen(
      title: 'Laboratório de som',
      child: book == null
          ? const Center(child: Text('CARREGANDO…', style: TextStyle(fontSize: 8, color: kDim)))
          : Column(children: [
              Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: _controls(book))),
              Container(
                color: kOutline,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  SoundStaff(played: _played, glow: _glow != null),
                  const SizedBox(height: 4),
                  Text(_glow != null ? '${_glow!.name.toUpperCase()} ${_glow!.option.toUpperCase()}: TOCANDO INTEIRA' : 'TOQUE AS NOTAS',
                      style: TextStyle(fontSize: 8, color: _glow != null ? kSignal : kDim)),
                  const SizedBox(height: 8),
                  NotePad(onNote: _note, enabled: _glow == null, cell: 64),
                ]),
              ),
            ]),
    );
  }

  /// A partitura de uma opção (a sequência pelos símbolos do controle) com os botões da curta e da completa. Toda canção
  /// de `cancoes.json` entra aqui com as três coisas (regra do CLAUDE.md; `test/ui/sound_lab_test.dart`).
  Widget _option(SongBook book, Song s) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          PixelButton(key: Key('lab-curta-${s.key}'), label: s.option.toUpperCase(), onTap: () => playSoundLab(book, _instrument, _timbre, s.key)),
          PixelButton(key: Key('lab-completa-${s.key}'), label: 'completa', color: kSignal, onTap: () => playSoundLab(book, _instrument, _timbre, '${s.key}_completa')),
          NoteRow(s.notes, size: 16, key: Key('lab-partitura-${s.key}')),
        ]),
      );

  List<Widget> _controls(SongBook book) => [
        const Text('SÓ O SOM: NENHUM EFEITO NO JOGO', style: TextStyle(fontSize: 8, color: kDim)),
        SwitchListTile(
          key: const Key('sound-lab-game-mode'),
          contentPadding: EdgeInsets.zero,
          value: _gameMode,
          onChanged: (v) => setState(() => _gameMode = v),
          activeThumbColor: kSignal,
          title: const Text('MODO JOGO: RECONHECER AS CANÇÕES', style: TextStyle(fontSize: 8, color: kText)),
        ),
        const SectionTitle('Instrumento'),
        _choice(kLabInstruments, _instrument, (o) => _instrument = o),
        const SectionTitle('Timbre'),
        _choice(kLabTimbres, _timbre, (o) => _timbre = o),
        const SectionTitle('Volume'),
        ValueListenableBuilder<double>(
          valueListenable: soundLabVolume,
          builder: (_, v, _) => Slider(key: const Key('sound-lab-volume'), value: v, onChanged: (x) => soundLabVolume.value = x, activeColor: kSignal, inactiveColor: kPanelLine),
        ),
        const SectionTitle('Canções'),
        for (final (i, s) in book.songs.indexed) ...[
          if (i == 0 || book.songs[i - 1].id != s.id)
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 6),
              child: Text('${s.name.toUpperCase()}${s.kind == 'forte' ? ' (FORTE)' : ''}', style: _small),
            ),
          _option(book, s),
        ],
        const SectionTitle('Tocar direto'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          PixelButton(label: 'Escala', onTap: () => playSoundLab(book, _instrument, _timbre, 'escala')),
          PixelButton(label: 'Tempestade (estendida)', color: kSignal, onTap: () => playSoundLab(book, _instrument, _timbre, 'tempestade_estendida')),
          PixelButton(label: 'Parar', color: kEssence, onTap: stopSounds),
        ]),
        const SectionTitle('Sequência livre'),
        const Text('NOMES (DO RE MI FA SOL LA SI, COM # OU B E A OITAVA: LA4, SIB5) OU 1 A 5; DURAÇÃO EM TEMPOS COM ":" (LA:2); "-" É PAUSA; BPM=90. DE SOL4 A SOL6.', style: TextStyle(fontSize: 8, color: kDim, height: 1.8)),
        const SizedBox(height: 6),
        TextField(
          key: const Key('sound-lab-free'),
          controller: _free,
          minLines: 2,
          maxLines: 5,
          style: const TextStyle(fontSize: 10, color: kText, height: 1.6),
          decoration: const InputDecoration(filled: true, fillColor: kPanel, border: OutlineInputBorder(), hintText: 'sol mi sol mi re do:2', hintStyle: TextStyle(fontSize: 10, color: kDim)),
        ),
        if (_freeNote != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_freeNote!.toUpperCase(), style: const TextStyle(fontSize: 8, color: kEssence))),
        const SizedBox(height: 8),
        PixelButton(label: 'Tocar a sequência', color: kSignal, onTap: _playFree),
        const SectionTitle('Referência'),
        if (_refs.isEmpty)
          const Text('NENHUMA GRAVAÇÃO NO APARELHO. PONHA EM DOCS/AUDIO/REFERENCIA E RODE TOOLS/AUDIO/ENVIAR_REFERENCIAS.SH.', style: TextStyle(fontSize: 8, color: kDim, height: 1.8))
        else
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final f in _refs) PixelButton(label: f.uri.pathSegments.last, color: kVeil, onTap: () => playSoundAsset(f.path, soundLabVolume.value)),
          ]),
      ];
}

/// A pauta: cinco linhas e as últimas oito notas pelo símbolo do controle, a altura de cada uma pela nota (ação na linha
/// de baixo, cima na de cima). Com [glow], brilha (a canção certa).
class SoundStaff extends StatelessWidget {
  const SoundStaff({required this.played, required this.glow, super.key});

  final List<int> played;
  final bool glow;

  @override
  Widget build(BuildContext context) =>
      ClipRect(child: SizedBox(height: 96, width: double.infinity, child: CustomPaint(key: const Key('sound-lab-staff'), painter: _StaffPainter(List.of(played), glow))));
}

class _StaffPainter extends CustomPainter {
  _StaffPainter(this.played, this.glow);

  final List<int> played;
  final bool glow;

  @override
  void paint(Canvas c, Size size) {
    final line = Paint()..color = glow ? kSignal : kPanelLine..strokeWidth = 2;
    final gap = size.height / 6;
    for (var i = 1; i <= 5; i++) {
      c.drawLine(Offset(0, gap * i), Offset(size.width, gap * i), line);
    }
    if (glow) c.drawRect(Offset.zero & size, Paint()..color = kSignal.withValues(alpha: 0.12));
    final step = size.width / 8;
    final side = (gap * 1.3 / 8).floorToDouble() * 8;
    for (final (i, k) in played.indexed) {
      final center = Offset(step * (i + 0.5), gap * (6 - k));
      if (glow) c.drawCircle(center, side * 0.8, Paint()..color = kSignal.withValues(alpha: 0.3));
      c.drawRect(Rect.fromCenter(center: center, width: side + 6, height: side + 6), Paint()..color = kOutline);
      paintNoteSymbol(c, Rect.fromCenter(center: center, width: side, height: side), k);
    }
  }

  @override
  bool shouldRepaint(_StaffPainter old) => old.glow != glow || old.played.length != played.length || !old.played.indexed.every((e) => played[e.$1] == e.$2);
}
