import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/core/tiles.dart';
import 'package:kenoma/player/game_state.dart';
import 'package:kenoma/player/song_book.dart';
import 'package:kenoma/player/songs.dart';

import '../support/fixtures.dart';

/// 1.0 (M5): aprender, tocar, esperar e o que cada canção faz. O clima tocado é só do jogador que tocou.
void main() {
  final data = loadGameData();
  final book = data.songs;
  const t = 1796000000;
  final (x, y) = latLonToTileFraction(-22.9056, -47.0608, biomeZoom);
  final perM = 1 / metersPerCell(-22.9056);

  GameState player(int level, [List<String> known = const []]) => GameState(groupCode: 'KENOMA-TESTE', balance: data.progress)
    ..levelOverride = level
    ..songs.known.addAll(known);
  Song song(String id) => book.byId(id)!;

  test('o instrumento do jogo toca uma opção de cada canção, e a chave `adopted` escolhe', () {
    expect({for (final s in book.adopted) s.id}, containsAll(['chuva', 'calma', 'despertar', 'tempestade', 'sol', 'vento', 'caminho', 'ninar']));
    expect(book.adopted.every((s) => s.option == book.option), isTrue);
    expect(book.adopted.map((s) => s.id).toSet().length, book.adopted.length);
    for (final s in book.adopted) {
      expect(s.effect.kind, isNot(SongEffectKind.none), reason: '${s.id} faz alguma coisa');
      expect(s.cooldownS, greaterThan(0), reason: s.id);
      expect(s.learn.hint, isNotEmpty, reason: '${s.id} tem pista no Grimório');
    }
  });

  test('o mentor ensina Calma e Despertar no nível do instrumento; a Chuva só debaixo de chuva', () {
    expect(learnSongs(player(book.unlockLevel - 1), book, ['rain']), isEmpty, reason: 'sem o instrumento ninguém aprende');
    final s = player(book.unlockLevel);
    expect({for (final o in learnSongs(s, book, ['clear'])) o.id}, containsAll(['calma', 'despertar']));
    expect(s.songs.known, isNot(contains('chuva')));
    expect([for (final o in learnSongs(s, book, ['rain'])) o.id], contains('chuva'));
    expect(learnSongs(s, book, ['rain']), isEmpty, reason: 'aprende uma vez');
  });

  test('uma canção de clima por dia, e a espera é do grupo', () {
    final s = player(10, ['chuva', 'sol', 'calma']);
    expect(playSong(s, book, song('vento'), t, x: x, y: y), SongOutcome.unknown);
    expect(playSong(s, book, song('chuva'), t, x: x, y: y, eventClimate: true), SongOutcome.event, reason: 'o clima de evento não muda');
    expect(s.songs.played, isEmpty, reason: 'recusada, não gasta a espera');
    expect(playSong(s, book, song('chuva'), t, x: x, y: y), SongOutcome.ok);
    expect(playSong(s, book, song('sol'), t + 60, x: x, y: y), SongOutcome.waiting);
    expect(songWaitS(s, book, song('sol'), t + 60), song('chuva').cooldownS - 60);
    expect(playSong(s, book, song('calma'), t + 60, x: x, y: y), SongOutcome.ok, reason: 'a Calma tem a espera dela');
    expect(playSong(s, book, song('sol'), t + song('chuva').cooldownS, x: x, y: y), SongOutcome.ok);
  });

  test('a bolha vale no raio e no tempo dela, e só acrescenta Ecos para quem tocou', () {
    final a = player(10, ['chuva']), b = player(10, ['chuva']);
    playSong(a, book, song('chuva'), t, x: x, y: y);
    final e = song('chuva').effect;
    String? at(GameState s, double m, int dt) => bubbleClimate(s, book, x + m * perM, y, t + dt);
    expect([at(a, 0, 0), at(a, e.radiusM - 5, 0), at(a, e.radiusM + 5, 0), at(a, 0, e.durationS - 1), at(a, 0, e.durationS)], [e.climate, e.climate, null, e.climate, null]);
    expect(at(b, 0, 0), isNull, reason: 'o outro jogador do grupo não vê a chuva');
    expect(songAuras(b, book), isEmpty);
    final aura = songAuras(a, book).single;
    expect((aura.spawn, aura.strength(t), aura.strength(t + e.durationS)), (e.spawn, 1, 0));
  });

  test('Calma e Ninar valem para uma sintonia', () {
    final s = player(10, ['calma', 'ninar']);
    playSong(s, book, song('calma'), t, x: x, y: y);
    playSong(s, book, song('ninar'), t, x: x, y: y);
    expect([s.songs.active(SongEffectKind.calm, t + 1), s.songs.active(SongEffectKind.lullaby, t + 1)], [true, true]);
    expect(useSongEffect(s, SongEffectKind.calm, t + 1), isTrue);
    expect(useSongEffect(s, SongEffectKind.calm, t + 1), isFalse);
    expect(s.songs.active(SongEffectKind.lullaby, t + song('ninar').effect.durationS), isFalse);
  });

  test('o Vento chama as Fagulhas de mais longe, dentro da bolha', () {
    final s = player(10, ['vento']);
    expect(songSparkPullM(s, book, x, y, t), 0);
    playSong(s, book, song('vento'), t, x: x, y: y);
    expect(songSparkPullM(s, book, x, y, t), song('vento').effect.sparkPullM);
    expect(songSparkPullM(s, book, x + 500 * perM, y, t), 0);
  });

  test('o reconhecimento só devolve a opção do jogo', () {
    final other = book.songs.firstWhere((s) => s.option != book.option);
    expect(book.playedAtEnd(other.notes), isNull);
    expect(book.playedAtEnd([1, 5, ...song('chuva').notes])!.id, 'chuva');
  });
}
