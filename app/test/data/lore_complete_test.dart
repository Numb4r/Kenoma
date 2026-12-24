import 'package:flutter_test/flutter_test.dart';
import 'package:kenoma/ui/craft/bag_detail.dart' show itemOrigin;

import '../support/fixtures.dart';

/// 1.0 (M7): todo verbete existe, tem texto de verdade e não repete outro: espécies, itens, Soberanos, lugares e a história.
void main() {
  final data = loadGameData();
  final placeholder = RegExp(r'\bTODO\b|\bTBD\b|XXX|\?\?\?|[Ll]orem ipsum|[Tt]exto provis[óo]rio|[Aa] definir|[Ee]m breve');

  void check(Map<String, String> texts, String what, {int min = 20}) {
    final seen = <String, String>{};
    for (final e in texts.entries) {
      final t = e.value.trim();
      expect(t.length, greaterThanOrEqualTo(min), reason: '$what ${e.key}: "$t"');
      expect(placeholder.hasMatch(t), isFalse, reason: '$what ${e.key}: "$t"');
      expect(seen[t.toLowerCase()], isNull, reason: '$what ${e.key} repete ${seen[t.toLowerCase()]}');
      seen[t.toLowerCase()] = e.key;
    }
  }

  test('espécies: descrição, verbete e o que pesquisar', () {
    final ids = {for (final s in data.tuning.species) s.id};
    expect(ids.length, greaterThanOrEqualTo(60));
    expect(ids.difference(data.lore.keys.toSet()), isEmpty);
    check({for (final id in ids) id: data.lore[id]!.about}, 'espécie');
    check({for (final id in ids) for (final (i, t) in data.lore[id]!.lore.indexed) '$id#$i': t}, 'verbete');
    for (final id in ids) {
      expect(data.lore[id]!.research, isNotEmpty, reason: 'a pesquisa é a dica de $id');
    }
  });

  test('itens: descrição própria e de onde vêm', () {
    final items = data.craft.items;
    expect(items.length, greaterThanOrEqualTo(290));
    check({for (final e in items.entries) e.key: e.value.desc}, 'item');
    for (final e in items.entries) {
      expect(itemOrigin(data, e.value, e.key), isNotEmpty, reason: 'sem origem: ${e.key}');
    }
  });

  test('lugares e Soberanos do Atlas: o que é, a dica, e o nível do próprio Soberano', () {
    final atlas = data.veil.atlas;
    check({for (final a in atlas) a.id: a.about}, 'atlas');
    check({for (final a in atlas) a.id: a.hint}, 'dica');
    expect({for (final a in atlas) if (a.isSovereign) a.id: a.level}, {for (final s in data.veil.sovereigns) s.id: s.level});
    expect(atlas.where((a) => !a.isSovereign).length, greaterThanOrEqualTo(14));
    for (final kind in ['rift', 'dungeon', 'merchant']) {
      expect(atlas.any((a) => a.id == kind), isTrue);
    }
  });

  test('história: nenhum texto vazio, repetido ou provisório, e o Aklo só onde a bíblia deixa', () {
    final m = data.mentor;
    check({for (final x in [...m.tutorial, ...m.familiar, ...m.school, ...m.events, ...m.acts, ...m.radio, ...m.direct]) x.id: x.text}, 'mensagem');
    check({for (final p in data.forum.posts) p.id: p.text}, 'post', min: 12);
    check({for (final w in m.weekly) w.id: w.text, for (final w in m.weekly) '${w.id}.done': w.done}, 'semanal');
    expect([for (final x in m.acts) if (x.text.contains('{aklo}')) x.id], ['act4_f_name']);
    expect({for (final p in data.forum.posts) if (p.text.contains('{aklo}')) p.user}, {'static_saint', '[deleted]'});
    // Os atos cobrem do 2 ao 40, sem buraco de mais de três níveis (mensagens e posts juntos).
    final levels = {
      for (final x in m.acts) if (x.requires?.event.startsWith('level_') ?? false) int.parse(x.requires!.event.substring(6)),
      for (final p in data.forum.posts) if (p.event.startsWith('level_')) int.parse(p.event.substring(6)),
    }.toList()
      ..sort();
    expect((levels.first, levels.last), (2, 40));
    for (var i = 1; i < levels.length; i++) {
      expect(levels[i] - levels[i - 1], lessThanOrEqualTo(3));
    }
    // O Familiar aprende a falar: no Ato I nada sai fora dos asteriscos.
    for (final x in m.acts.where((x) => x.from == 'familiar' && x.id.startsWith('act1_'))) {
      expect(x.text.replaceAll(RegExp(r'\*[^*]*\*'), '').trim(), isEmpty, reason: x.id);
    }
  });
}
