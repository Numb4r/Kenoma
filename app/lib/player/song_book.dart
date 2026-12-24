/// 0.31.0: as cinco notas do instrumento e as canções (`assets/data/cancoes.json`), e o reconhecimento: uma canção sai
/// quando a sequência dela aparece no fim do que foi tocado, mesmo depois de notas erradas. Na etapa 1d cada canção tem duas
/// opções (A e B) até o dono escolher; cada opção é reconhecida por si.
library;

class SongNote {
  const SongNote(this.id, this.name, this.hz);
  final String id, name;
  final double hz;
}

/// O que a canção faz (1.0). `bubble`: o clima numa bolha pessoal; `calm`: a próxima sintonia falha não afugenta o Eco;
/// `wake`: acorda os Ocultos por perto; `path`: aponta o arco-íris ou o evento mais próximo; `lullaby`: a próxima sintonia
/// começa com a resistência mais fraca.
enum SongEffectKind { none, bubble, calm, wake, path, lullaby }

class SongEffect {
  const SongEffect({this.kind = SongEffectKind.none, this.climate, this.durationS = 0, this.radiusM = 0, this.spawn = const {}, this.ecoChance = 0, this.sparkPullM = 0, this.intensityAdd = 0});

  factory SongEffect.fromJson(Map<String, dynamic>? j) => j == null
      ? const SongEffect()
      : SongEffect(
          kind: SongEffectKind.values.byName(j['kind'] as String),
          climate: j['climate'] as String?,
          durationS: (((j['minutes'] as num?) ?? 0) * 60).round(),
          radiusM: ((j['radius_m'] as num?) ?? 0).toDouble(),
          spawn: {for (final e in ((j['spawn'] as Map<String, dynamic>?) ?? const {}).entries) e.key: (e.value as num).toDouble()},
          ecoChance: ((j['eco_chance'] as num?) ?? 0).toDouble(),
          sparkPullM: ((j['spark_pull_m'] as num?) ?? 0).toDouble(),
          intensityAdd: ((j['intensity_add'] as num?) ?? 0).toDouble(),
        );

  final SongEffectKind kind;
  final String? climate;
  final int durationS;
  final double radiusM;
  final Map<String, double> spawn;
  final double ecoChance, sparkPullM, intensityAdd;
}

/// Como a canção se aprende: pelo nível, num dos climas ou eventos [sky] de verdade, ou por um acontecimento do jogo.
class SongLearn {
  const SongLearn({this.level, this.sky = const [], this.event, this.hint = ''});

  factory SongLearn.fromJson(Map<String, dynamic>? j) => SongLearn(
        level: j?['level'] as int?,
        sky: [for (final c in (j?['sky'] as List<dynamic>?) ?? const []) c as String],
        event: j?['event'] as String?,
        hint: (j?['hint'] as String?) ?? '',
      );

  final int? level;
  final List<String> sky;
  final String? event;

  /// A pista que o Grimório mostra enquanto a canção não foi aprendida.
  final String hint;

  bool met({required int level, required Iterable<String> sky, required int Function(String) count}) =>
      (this.level != null && level >= this.level!) || this.sky.any(sky.contains) || (event != null && count(event!) > 0);
}

/// Uma opção de uma canção: [id] da canção (`chuva`), [option] (`a`, `b`).
class Song {
  const Song(this.id, this.name, this.option, this.kind, this.notes, {this.effect = const SongEffect(), this.learn = const SongLearn(), this.cooldownS = 0, this.group, this.about = ''});
  final String id, name, option;

  /// `comum` (6 notas, motivo e resposta) ou `forte` (a Tempestade, 8).
  final String kind;

  /// As notas da sequência curta, de 1 a 5.
  final List<int> notes;

  final SongEffect effect;
  final SongLearn learn;

  /// A espera até tocar de novo, dividida com as outras do mesmo [group] (`climate`: uma por dia).
  final int cooldownS;
  final String? group;

  /// O efeito por extenso, para o Grimório.
  final String about;

  /// O nome dos arquivos: `chuva_a` (curta), `chuva_a_completa`.
  String get key => '${id}_$option';
}

class SongBook {
  const SongBook(this.notes, this.songs, {this.option = 'a', this.instrumentName = '', this.unlockLevel = 4});

  factory SongBook.fromJson(Map<String, dynamic> j) => SongBook(
        [for (final n in j['notes'] as List) SongNote(n['id'] as String, n['name'] as String, (n['hz'] as num).toDouble())],
        [
          for (final s in j['songs'] as List)
            for (final o in (s['options'] as Map<String, dynamic>).entries)
              Song(s['id'] as String, s['name'] as String, o.key, s['kind'] as String, ((o.value as Map)['notes'] as List).cast<int>(),
                  effect: SongEffect.fromJson(s['effect'] as Map<String, dynamic>?),
                  learn: SongLearn.fromJson(s['learn'] as Map<String, dynamic>?),
                  cooldownS: ((s['cooldown_min'] as int?) ?? 0) * 60,
                  group: s['group'] as String?,
                  about: (s['about'] as String?) ?? ''),
        ],
        option: ((j['adopted'] as Map<String, dynamic>?)?['option'] as String?) ?? 'a',
        instrumentName: ((j['adopted'] as Map<String, dynamic>?)?['name'] as String?) ?? '',
        unlockLevel: ((j['adopted'] as Map<String, dynamic>?)?['unlock_level'] as int?) ?? 4,
      );

  final List<SongNote> notes;

  /// Todas as opções de todas as canções, na ordem do arquivo.
  final List<Song> songs;

  /// 1.0: o instrumento do jogo (a chave `adopted` do arquivo): a opção de cada canção, o nome e o nível em que ele chega.
  final String option, instrumentName;
  final int unlockLevel;

  /// As canções do jogo, na opção adotada; as outras opções só existem no laboratório.
  List<Song> get adopted => [for (final s in songs) if (s.option == option) s];

  Song? byId(String id) => adopted.where((s) => s.id == id).firstOrNull;

  /// O que o jogador acabou de tocar, só entre as canções do jogo.
  Song? playedAtEnd(List<int> played) => switch (atEnd(played)) { final s? when s.option == option => s, _ => null };

  /// O arquivo de uma nota (1 a 5) e o de uma canção inteira, no instrumento adotado.
  static String noteAsset(int k) => 'assets/audio/instrumento/nota_$k.ogg';
  static String songAsset(String id) => 'assets/audio/instrumento/$id.ogg';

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
