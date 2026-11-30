/// O Laboratório de som do debug (0.31.0, etapa 1b): ouvir no alto-falante do celular os dois instrumentos (apito, ocarina)
/// nos três timbres antes da escolha. Os cinco botões e a pauta das últimas oito notas como vão ser no jogo; no modo jogo,
/// quando a sequência de uma canção fecha o que foi tocado, a entrada trava, a pauta brilha e a canção completa toca
/// inteira (sem o efeito). Os OGG vêm de `tools/audio/sintetizar.py` (`assets/debug/som/`, só na build do dono).
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../player/song_book.dart';
import '../chime.dart';
import '../colors.dart';
import '../menu/screen_frame.dart';
import '../pressable.dart';
import '../tuning/tuning_screen.dart' show PixelButton;

const kLabInstruments = ['apito', 'ocarina'];
const kLabTimbres = ['oca', 'aerada', 'limpa'];

/// O volume do laboratório (a tela e o `cmd` usam o mesmo).
final ValueNotifier<double> soundLabVolume = ValueNotifier(0.8);

/// O caminho do OGG [name] (`oca_1_do`, `aerada_chuva_completa`...) do [instrument].
String soundLabAsset(String instrument, String name) => 'assets/debug/som/$instrument/$name.ogg';

Future<SongBook> loadSongBook() async => SongBook.fromJson(jsonDecode(await rootBundle.loadString('assets/data/cancoes.json')) as Map<String, dynamic>);

/// Toca um som do laboratório pelo nome curto: uma nota (`do`...`la`), `escala`, uma canção (`chuva`) ou a completa
/// (`chuva_completa`). Termina quando o som acaba.
Future<void> playSoundLab(SongBook book, String instrument, String timbre, String what) {
  final k = book.notes.indexWhere((n) => n.id == what);
  final name = k >= 0 ? '${timbre}_${k + 1}_$what' : '${timbre}_$what';
  return playSoundAsset(soundLabAsset(instrument, name), soundLabVolume.value);
}

// Provisório até a arte da etapa 2 (o criativo decide as cores e os símbolos): as cores do kit e o nome da nota.
const _noteColors = [kEssence, Color(0xFFE8C547), kSignal, kVeil, Color(0xFFE86FA8)];

class SoundLabScreen extends StatefulWidget {
  const SoundLabScreen({this.instrument = 'apito', this.timbre = 'oca', super.key});

  final String instrument, timbre;

  @override
  State<SoundLabScreen> createState() => _SoundLabScreenState();
}

class _SoundLabScreenState extends State<SoundLabScreen> {
  SongBook? _book;
  late String _instrument = widget.instrument, _timbre = widget.timbre;
  bool _gameMode = true;
  final _played = <int>[];
  Song? _glow; // a canção que travou a entrada e está tocando inteira

  @override
  void initState() {
    super.initState();
    loadSongBook().then((b) => mounted ? setState(() => _book = b) : null);
  }

  @override
  void dispose() {
    unawaited(stopSounds());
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
    await playSoundLab(book, _instrument, _timbre, '${song.id}_completa');
    if (!mounted) return;
    setState(() {
      _glow = null;
      _played.clear();
    });
  }

  Widget _choice(List<String> options, String current, void Function(String) pick) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final o in options) PixelButton(label: o == current ? '[$o]' : o, color: o == current ? kSignal : kDim, onTap: () => setState(() => pick(o))),
      ]);

  @override
  Widget build(BuildContext context) {
    final book = _book;
    return ScreenFrame(title: 'Laboratório de som', subtitle: 'Só o som: nenhum efeito no jogo', children: [
      if (book == null)
        const Text('CARREGANDO…', style: TextStyle(fontSize: 8, color: kDim))
      else ...[
        const SectionTitle('Instrumento'),
        _choice(kLabInstruments, _instrument, (o) => _instrument = o),
        const SectionTitle('Timbre'),
        _choice(kLabTimbres, _timbre, (o) => _timbre = o),
        const SectionTitle('Volume'),
        ValueListenableBuilder<double>(
          valueListenable: soundLabVolume,
          builder: (_, v, _) => Slider(key: const Key('sound-lab-volume'), value: v, onChanged: (x) => soundLabVolume.value = x, activeColor: kSignal, inactiveColor: kPanelLine),
        ),
        const SizedBox(height: 8),
        SoundStaff(played: _played, glow: _glow != null),
        const SizedBox(height: 4),
        Text(_glow != null ? '${_glow!.name.toUpperCase()}: TOCANDO INTEIRA' : 'TOQUE AS NOTAS', style: TextStyle(fontSize: 8, color: _glow != null ? kSignal : kDim)),
        const SizedBox(height: 12),
        Row(children: [
          for (var k = 1; k <= 5; k++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Pressable(
                  key: Key('sound-lab-note-$k'),
                  onTap: () => _note(k),
                  child: Container(
                    height: 72,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: _glow != null ? kPanel : _noteColors[k - 1].withValues(alpha: 0.25), border: Border.all(color: _noteColors[k - 1], width: 3)),
                    child: Text(book.notes[k - 1].name.toUpperCase(), style: TextStyle(fontSize: 10, color: _noteColors[k - 1])),
                  ),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _gameMode,
          onChanged: (v) => setState(() => _gameMode = v),
          activeThumbColor: kSignal,
          title: const Text('MODO JOGO: RECONHECER AS CANÇÕES', style: TextStyle(fontSize: 8, color: kText)),
        ),
        const SectionTitle('Tocar direto'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          PixelButton(label: 'Escala', onTap: () => playSoundLab(book, _instrument, _timbre, 'escala')),
          for (final s in book.songs) PixelButton(label: s.id, onTap: () => playSoundLab(book, _instrument, _timbre, s.id)),
          for (final s in book.songs) PixelButton(label: '${s.id} completa', color: kSignal, onTap: () => playSoundLab(book, _instrument, _timbre, '${s.id}_completa')),
          PixelButton(label: 'Parar', color: kEssence, onTap: stopSounds),
        ]),
        const SectionTitle('Sequências'),
        for (final s in book.songs)
          Text('${s.name.toUpperCase()}: ${s.notes.map((k) => book.notes[k - 1].name).join(' ').toUpperCase()}', style: const TextStyle(fontSize: 8, color: kText, height: 2)),
      ],
    ]);
  }
}

/// A pauta: cinco linhas, as últimas oito notas da esquerda para a direita, a altura de cada uma pela nota (Dó embaixo,
/// Lá em cima). Com [glow], brilha (a canção certa).
class SoundStaff extends StatelessWidget {
  const SoundStaff({required this.played, required this.glow, super.key});

  final List<int> played;
  final bool glow;

  @override
  Widget build(BuildContext context) => SizedBox(height: 96, width: double.infinity, child: CustomPaint(key: const Key('sound-lab-staff'), painter: _StaffPainter(List.of(played), glow)));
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
    for (final (i, k) in played.indexed) {
      final center = Offset(step * (i + 0.5), gap * (6 - k)); // Dó na linha de baixo, Lá na de cima
      if (glow) c.drawCircle(center, gap * 0.75, Paint()..color = kSignal.withValues(alpha: 0.35));
      c.drawRect(Rect.fromCenter(center: center, width: gap * 0.9, height: gap * 0.9), Paint()..color = _noteColors[k - 1]);
    }
  }

  @override
  bool shouldRepaint(_StaffPainter old) => old.glow != glow || old.played.length != played.length || !old.played.indexed.every((e) => played[e.$1] == e.$2);
}
