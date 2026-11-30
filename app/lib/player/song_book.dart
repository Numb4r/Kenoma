/// 0.31.0: as cinco notas do instrumento e as canções (`assets/data/cancoes.json`), e o reconhecimento: uma canção sai
/// quando a sequência dela aparece no fim do que foi tocado, mesmo depois de notas erradas. Na etapa 1d cada canção tem duas
/// opções (A e B) até o dono escolher; cada opção é reconhecida por si.
library;

class SongNote {
  const SongNote(this.id, this.name, this.hz);
  final String id, name;
  final double hz;
}

/// Uma opção de uma canção: [id] da canção (`chuva`), [option] (`a`, `b`).
class Song {
  const Song(this.id, this.name, this.option, this.kind, this.notes);
  final String id, name, option;

  /// `comum` (6 notas, motivo e resposta) ou `forte` (a Tempestade, 8).
  final String kind;

  /// As notas da sequência curta, de 1 a 5.
  final List<int> notes;

  /// O nome dos arquivos: `chuva_a` (curta), `chuva_a_completa`.
  String get key => '${id}_$option';
}

class SongBook {
  const SongBook(this.notes, this.songs);

  factory SongBook.fromJson(Map<String, dynamic> j) => SongBook(
        [for (final n in j['notes'] as List) SongNote(n['id'] as String, n['name'] as String, (n['hz'] as num).toDouble())],
        [
          for (final s in j['songs'] as List)
            for (final o in (s['options'] as Map<String, dynamic>).entries)
              Song(s['id'] as String, s['name'] as String, o.key, s['kind'] as String, ((o.value as Map)['notes'] as List).cast<int>()),
        ],
      );

  final List<SongNote> notes;

  /// Todas as opções de todas as canções, na ordem do arquivo.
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
