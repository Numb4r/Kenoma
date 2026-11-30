import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/player/song_book.dart';
import 'package:kenoma/ui/lab/sound_lab_screen.dart' show kLabInstruments, kLabTimbres, soundLabAsset;

/// 0.31.0: as canções do instrumento (`assets/data/cancoes.json`) e o reconhecimento pela sequência no fim do que foi tocado.
void main() {
  final book = SongBook.fromJson(jsonDecode(File('assets/data/cancoes.json').readAsStringSync()) as Map<String, dynamic>);
  Song song(String id) => book.songs.firstWhere((s) => s.id == id);

  test('cinco notas e três canções de 6 a 8 notas, só com as cinco', () {
    expect(book.notes.map((n) => n.id), ['do', 're', 'mi', 'sol', 'la']);
    expect(book.songs.map((s) => s.id), ['chuva', 'calma', 'despertar']);
    for (final s in book.songs) {
      expect(s.notes.length, inInclusiveRange(6, 8), reason: s.id);
      expect(s.notes, everyElement(inInclusiveRange(1, 5)), reason: s.id);
    }
  });

  test('nenhuma sequência é o fim de outra (senão uma esconderia a outra)', () {
    for (final a in book.songs) {
      for (final b in book.songs) {
        if (identical(a, b) || a.notes.length > b.notes.length) continue;
        expect(b.notes.sublist(b.notes.length - a.notes.length), isNot(a.notes), reason: '${a.id} fecha ${b.id}');
      }
    }
  });

  test('reconhece só a sequência certa, mesmo depois de notas erradas', () {
    expect(book.atEnd([5, 4, 5, 3, 2, 3, 1])?.id, 'chuva');
    expect(book.atEnd([1, 1, 2, 5, 4, 5, 3, 2, 3, 1])?.id, 'chuva', reason: 'notas erradas antes');
    expect(book.atEnd([4, 3, 4, 3, 2, 1])?.id, 'calma');
    expect(book.atEnd([3, 3, 1, 3, 2, 4, 3, 5])?.id, 'despertar');
    expect(book.atEnd([5, 4, 5, 3, 2, 3]), isNull, reason: 'falta a última');
    expect(book.atEnd([5, 4, 5, 3, 2, 3, 1, 2]), isNull, reason: 'uma nota depois já não é a canção');
    expect(book.atEnd([4, 3, 4, 2, 2, 1]), isNull, reason: 'uma nota trocada');
    expect(book.atEnd(const []), isNull);
    expect(song('calma').notes, [4, 3, 4, 3, 2, 1]);
  });

  test('o laboratório acha cada som que pode pedir (assets/debug/som é o link para docs/audio)', () {
    final missing = [
      for (final i in kLabInstruments)
        for (final t in kLabTimbres)
          for (final name in [
            for (final (k, n) in book.notes.indexed) '${t}_${k + 1}_${n.id}',
            '${t}_escala',
            for (final s in book.songs) ...['${t}_${s.id}', '${t}_${s.id}_completa'],
            '${t}_tempestade',
          ])
            if (!File(soundLabAsset(i, name)).existsSync()) soundLabAsset(i, name),
    ];
    expect(missing, isEmpty);
  });
}
