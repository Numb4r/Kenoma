/// A sequência livre do Laboratório de som (0.31.0, etapa 1c): o dono digita notas e o laboratório toca no instrumento e
/// timbre escolhidos, com o acompanhamento das canções completas (`lab_synth.dart`). O texto fica só no aparelho.
///
/// Notas separadas por espaço ou vírgula:
/// - nome em português (`do re mi fa sol la si`, com ou sem acento), com `#` ou `b` (`fa#`, `sib`) e a oitava opcional
///   (`la4`, `re6`; sem número, a oitava do instrumento, 5);
/// - ou número de 1 a 5, as cinco notas do instrumento (Dó Ré Mi Sol Lá);
/// - `-` é pausa;
/// - a duração em tempos depois de `:` (`la:2`, `re:0.5`, `-:1`); sem ela, 1 tempo;
/// - `bpm=90` em qualquer lugar muda o andamento (padrão 120: um tempo de 0,5 s).
///
/// A extensão vai de sol4 a sol6, duas oitavas em volta das cinco notas.
library;

import 'dart:math' as math;

/// Uma nota da sequência: [hz] 0 é pausa.
typedef FreeNote = ({double hz, double seconds});

class FreeSequenceError implements Exception {
  const FreeSequenceError(this.message);
  final String message;

  @override
  String toString() => message;
}

const _names = {'do': 0, 're': 2, 'mi': 4, 'fa': 5, 'sol': 7, 'la': 9, 'si': 11};
const _five = [(0, 5), (2, 5), (4, 5), (7, 5), (9, 5)]; // as cinco notas: (semitom, oitava)

/// Sol4 e sol6 em semitons a partir do dó4.
const _low = 7, _high = 31;

double _hz(int fromC4) => 440.0 * math.pow(2, (fromC4 - 9) / 12).toDouble();

String _fold(String s) => s.toLowerCase().replaceAll('é', 'e').replaceAll('ó', 'o').replaceAll('á', 'a').replaceAll('♯', '#').replaceAll('♭', 'b');

/// Lê [text]. Lança [FreeSequenceError] com o pedaço que não entendeu.
List<FreeNote> parseFreeSequence(String text) {
  var beat = 0.5;
  final notes = <FreeNote>[];
  for (final raw in text.split(RegExp(r'[\s,;]+'))) {
    final t = _fold(raw.trim());
    if (t.isEmpty) continue;
    if (t.startsWith('bpm=')) {
      final bpm = double.tryParse(t.substring(4));
      if (bpm == null || bpm < 30 || bpm > 300) throw FreeSequenceError('andamento entre 30 e 300: "$raw"');
      beat = 60 / bpm;
      continue;
    }
    final colon = t.indexOf(':');
    final head = colon < 0 ? t : t.substring(0, colon);
    final beats = colon < 0 ? 1.0 : double.tryParse(t.substring(colon + 1));
    if (beats == null || beats <= 0 || beats > 16) throw FreeSequenceError('duração em tempos, de 0 a 16: "$raw"');
    if (head == '-') {
      notes.add((hz: 0, seconds: beats * beat));
      continue;
    }
    final n = int.tryParse(head);
    int semi;
    if (n != null) {
      if (n < 1 || n > 5) throw FreeSequenceError('número de 1 a 5: "$raw"');
      final (s, o) = _five[n - 1];
      semi = s + 12 * (o - 4);
    } else {
      final m = RegExp(r'^(do|re|mi|fa|sol|la|si)(#|b)?([0-9])?$').firstMatch(head);
      if (m == null) throw FreeSequenceError('nota que não conheço: "$raw"');
      final octave = m.group(3) == null ? 5 : int.parse(m.group(3)!);
      semi = _names[m.group(1)]! + (m.group(2) == '#' ? 1 : m.group(2) == 'b' ? -1 : 0) + 12 * (octave - 4);
    }
    if (semi < _low || semi > _high) throw FreeSequenceError('fora da extensão (sol4 a sol6): "$raw"');
    notes.add((hz: _hz(semi), seconds: beats * beat));
  }
  if (notes.every((x) => x.hz == 0)) throw const FreeSequenceError('nenhuma nota');
  return notes;
}
