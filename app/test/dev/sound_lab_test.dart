import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/dev/free_sequence.dart';
import 'package:kenoma/dev/lab_synth.dart';

/// 0.31.0 (etapa 1c): a sequência livre do Laboratório de som e a síntese no aparelho.
void main() {
  test('nomes, números, acidentes, oitava, duração, pausa e andamento', () {
    final n = parseFreeSequence('bpm=60 lá sib4:2 - 3 fá#5:0.5 Ré6');
    expect(n.map((x) => x.hz.round()), [880, 466, 0, 659, 740, 1175]);
    expect(n.map((x) => x.seconds), [1, 2, 1, 1, 0.5, 1]);
    expect(parseFreeSequence('1,2,3,4,5').map((x) => x.hz.round()), [523, 587, 659, 784, 880], reason: 'as cinco do instrumento');
    expect(parseFreeSequence('do').single.seconds, 0.5, reason: 'padrão: 120 bpm');
  });

  test('duas oitavas, de sol4 a sol6; o resto é erro com o pedaço', () {
    expect(parseFreeSequence('sol4 sol6').length, 2);
    for (final bad in ['fa#4', 'la6', '6', 'xis', 'la:0', 'bpm=5 la', '-']) {
      expect(() => parseFreeSequence(bad), throwsA(isA<FreeSequenceError>()), reason: bad);
    }
  });

  test('a síntese: o WAV certo, a versão completa com o final e o bordão, nunca passando do teto', () {
    final j = jsonDecode(File('assets/data/cancoes.json').readAsStringSync()) as Map<String, dynamic>;
    final rule = FullRule.fromJson(j['full'] as Map<String, dynamic>);
    for (final inst in ['apito', 'ocarina']) {
      final synth = LabSynth(timbre: LabTimbre.fromJson(j['instruments'][inst]['limpa'] as Map<String, dynamic>), rule: rule, lowHz: 523.25, highHz: 880);
      final melody = parseFreeSequence('sol mi sol mi re do:2');
      final x = synth.fullVersion(melody, 1);
      final notes = melody.fold<double>(0, (a, n) => a + n.seconds + 0.04);
      expect(x.length / kLabRate, greaterThan(notes + rule.gap + rule.hold), reason: '$inst: o final curto vem depois');
      final wav = labWav(x, 10);
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(ByteData.sublistView(wav).getUint32(24, Endian.little), kLabRate);
      var peak = 0;
      for (var i = 44; i < wav.length; i += 2) {
        final v = ByteData.sublistView(wav).getInt16(i, Endian.little).abs();
        if (v > peak) peak = v;
      }
      expect(peak, inInclusiveRange(30000, 31200), reason: '$inst: o teto de 0,95 com ganho alto');
    }
  });
}
