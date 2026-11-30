import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/player/song_book.dart';
import 'package:kenoma/ui/lab/sound_lab_screen.dart' show kLabInstruments, kLabTimbres, soundLabAsset;

/// 0.31.0: as canções do instrumento (`assets/data/cancoes.json`, opções A e B na etapa 1d) e o reconhecimento pela
/// sequência no fim do que foi tocado.
void main() {
  final book = SongBook.fromJson(jsonDecode(File('assets/data/cancoes.json').readAsStringSync()) as Map<String, dynamic>);
  final all = {for (final s in book.songs) s.key: s.notes};

  test('canção comum: 6 notas, um motivo de 3 e a resposta dele; forte: 8; só as cinco notas', () {
    expect(book.notes.map((n) => n.id), ['do', 're', 'mi', 'sol', 'la']);
    for (final s in book.songs) {
      expect(s.notes, everyElement(inInclusiveRange(1, 5)), reason: s.key);
      if (s.kind == 'forte') {
        expect(s.notes.length, 8, reason: s.key);
        continue;
      }
      expect(s.kind, 'comum', reason: s.key);
      expect(s.notes.length, 6, reason: s.key);
      final m = s.notes.sublist(0, 3), r = s.notes.sublist(3);
      final t = r[0] - m[0];
      final transposed = [for (final x in m) x + t], inverted = [for (final x in m) r[0] - (x - m[0])];
      final changed = [for (var i = 0; i < 3; i++) if (m[i] != r[i]) i].length == 1;
      expect(r != m && (_eq(r, transposed) || _eq(r, inverted) || changed), isTrue, reason: '${s.key}: a resposta é o motivo repetido com uma mudança, transposto ou invertido');
    }
  });

  test('reconhecimento: nenhuma é o fim de outra nem cabe dentro de outra; nenhum grupo de 3 abre uma e fecha outra', () {
    for (final a in all.entries) {
      for (final b in all.entries) {
        if (a.key == b.key) continue;
        final x = a.value, y = b.value;
        for (var i = 0; i + x.length <= y.length; i++) {
          expect(_eq(y.sublist(i, i + x.length), x), isFalse, reason: '${a.key} dentro de ${b.key}');
        }
        expect(_eq(x.sublist(0, 3), y.sublist(y.length - 3)), isFalse, reason: '${a.key} abre com o fim de ${b.key}');
      }
    }
  });

  // As canções de ocarina de Zelda (Ocarina of Time e Majora's Mask) pelos botões, na mesma ordem de altura do nosso
  // controle (ação, baixo, direita, esquerda, cima = 1 a 5). Só o desenho, para nenhuma canção nossa repetir o contorno.
  const zelda = [
    [4, 5, 3, 4, 5, 3], [5, 4, 3, 5, 4, 3], [2, 3, 4, 2, 3, 4], [3, 2, 5, 3, 2, 5], [3, 1, 2, 3, 1, 2], [1, 2, 5, 1, 2, 5], //
    [1, 5, 4, 3, 4, 3], [2, 1, 2, 1, 3, 2, 3, 2], [1, 2, 3, 3, 4], [4, 3, 3, 1, 4, 3, 2], [1, 2, 1, 3, 2, 1], [5, 3, 5, 3, 4, 5], //
    [4, 3, 2, 4, 3, 2], [2, 4, 5, 2, 4, 5], [5, 4, 5, 4, 1, 3, 1], [1, 3, 4, 1, 3, 4, 3, 1], [4, 5, 4, 3, 2, 4, 3], //
    [3, 4, 3, 2, 3, 5, 4], [3, 2, 1, 2, 3, 5], [2, 1, 3, 2, 1, 3], [3, 3, 1, 1, 2, 2],
  ];
  test('originalidade: nenhum trecho de 5 notas ou mais repete o contorno (subir, descer, repetir) nem os intervalos de uma canção de Zelda', () {
    String contour(List<int> s) => [for (var i = 1; i < s.length; i++) (s[i] - s[i - 1]).sign].join(',');
    String steps(List<int> s) => [for (var i = 1; i < s.length; i++) s[i] - s[i - 1]].join(',');
    final known = <String>{
      for (final z in zelda)
        for (var len = 5; len <= z.length; len++)
          for (var i = 0; i + len <= z.length; i++) ...['c${contour(z.sublist(i, i + len))}', 's${steps(z.sublist(i, i + len))}'],
    };
    for (final e in all.entries) {
      for (var len = 5; len <= e.value.length; len++) {
        for (var i = 0; i + len <= e.value.length; i++) {
          final w = e.value.sublist(i, i + len);
          expect(known.contains('c${contour(w)}') || known.contains('s${steps(w)}'), isFalse, reason: '${e.key}: $w');
        }
      }
    }
  });

  test('reconhece só a sequência certa, mesmo depois de notas erradas', () {
    for (final s in book.songs) {
      expect(book.atEnd(s.notes)?.key, s.key);
      expect(book.atEnd([2, 2, 5, 1, ...s.notes])?.key, s.key, reason: '${s.key}: notas erradas antes');
      expect(book.atEnd(s.notes.sublist(0, s.notes.length - 1)), isNull, reason: '${s.key}: falta a última');
    }
    expect(book.atEnd(const []), isNull);
  });

  test('o laboratório acha cada som que pode pedir (assets/debug/som é o link para docs/audio)', () {
    final missing = [
      for (final i in kLabInstruments)
        for (final t in kLabTimbres)
          for (final name in [
            for (final (k, n) in book.notes.indexed) '${t}_${k + 1}_${n.id}',
            '${t}_escala',
            '${t}_tempestade_estendida',
            for (final s in book.songs) ...['${t}_${s.key}', '${t}_${s.key}_completa'],
          ])
            if (!File(soundLabAsset(i, name)).existsSync()) soundLabAsset(i, name),
    ];
    expect(missing, isEmpty);
  });
}

bool _eq(List<int> a, List<int> b) => a.length == b.length && [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((x) => x);
