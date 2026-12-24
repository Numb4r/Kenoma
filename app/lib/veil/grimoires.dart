/// 1.0 (M6): os livros do Véu (GDD, "Grimórios"): páginas soltas que se acham pelo mundo e formam livros. Um livro completo
/// libera uma linha avançada, uma magia ou um ritual de mundo. Dart puro.
library;

import '../core/fnv.dart';
import '../player/game_state.dart';
import 'veil_data.dart';

/// Dá uma página que o jogador ainda não tem, escolhida por [hash]. O livro já começado tem preferência: um livro se completa
/// em vez de oito ficarem pela metade. `null` se ele já tem todas.
BookPage? givePage(GameState s, VeilData d, {required int hash}) {
  bool has(BookPage p) => s.veil.pages.contains(p.id);
  final open = [for (final b in d.grimoires) if (!b.pages.every(has)) b];
  if (open.isEmpty) return null;
  final begun = [for (final b in open) if (b.pages.any(has)) b];
  final from = begun.isNotEmpty && hashMod(hash, 100) < 70 ? begun : open;
  final book = from[hashMod(fnv1a64([hash, 1]), from.length)];
  final left = [for (final p in book.pages) if (!has(p)) p];
  final page = left[hashMod(fnv1a64([hash, 2]), left.length)];
  s.veil.pages.add(page.id);
  s.recordEvent('page_found', book.id, 1);
  if (book.pages.every(has)) s.recordEvent('book_done', book.id, 1);
  return page;
}

int pagesOf(GameState s, LoreBook b) => b.pages.where((p) => s.veil.pages.contains(p.id)).length;
LoreBook? bookOf(VeilData d, String pageId) => d.grimoires.where((b) => b.pages.any((p) => p.id == pageId)).firstOrNull;
