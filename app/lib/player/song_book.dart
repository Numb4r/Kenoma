/// 0.31.0: as cinco notas do instrumento e as canções (`assets/data/cancoes.json`), e o reconhecimento: uma canção sai
/// quando a sequência dela aparece no fim do que foi tocado, mesmo depois de notas erradas.
library;

class SongNote {
  const SongNote(this.id, this.name, this.hz);
  final String id, name;
  final double hz;
}

class Song {
  const Song(this.id, this.name, this.notes);
  final String id, name;

  /// As notas da sequência curta, de 1 a 5.
  final List<int> notes;
}

class SongBook {
  const SongBook(this.notes, this.songs);

  factory SongBook.fromJson(Map<String, dynamic> j) => SongBook(
        [for (final n in j['notes'] as List) SongNote(n['id'] as String, n['name'] as String, (n['hz'] as num).toDouble())],
        [for (final s in j['songs'] as List) Song(s['id'] as String, s['name'] as String, (s['notes'] as List).cast<int>())],
      );

  final List<SongNote> notes;
  final List<Song> songs;

  /// A canção cuja sequência fecha [played] (notas de 1 a 5, a mais recente no fim), ou nenhuma.
  Song? atEnd(List<int> played) {
    for (final s in songs) {
      final n = s.notes.length;
      if (played.length < n) continue;
      var ok = true;
      for (var i = 0; i < n && ok; i++) {
        ok = played[played.length - n + i] == s.notes[i];
      }
      if (ok) return s;
    }
    return null;
  }
}
