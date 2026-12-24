/// 1.0 (M6): o app Grimórios: os livros e as páginas achadas, as grandes obras em etapas, os rituais de mundo e os altares
/// efêmeros. As regras estão em `veil/grimoires.dart` e `veil/rites.dart`.
library;

import 'package:flutter/material.dart';

import '../../capture/eco_type.dart';
import '../../core/species_ids.dart';
import '../../crafting/conditions.dart' show Here;
import '../../player/game_state.dart';
import '../../veil/build.dart' show bookDone;
import '../../veil/grimoires.dart';
import '../../veil/rites.dart';
import '../../veil/veil_data.dart';
import '../../veil/veil_driver.dart';
import '../game_notice.dart';
import '../kit.dart';
import '../kit_controls.dart';
import '../menu/phone_shell.dart';
import '../menu/screen_frame.dart';
import '../tema.dart';
import 'veil_kit.dart';

const _stationNames = {'bench': 'Bancada', 'still': 'Alambique', 'sigil': 'Mesa de Sigilos', 'workshop': 'Oficina', 'sanctuary': 'Santuário'};
const _conditionNames = {'night': 'à noite', 'constellation': 'com uma Constelação ativa', 'rift_scar': 'na cicatriz de uma Fenda'};

class GrimoireScreen extends StatelessWidget {
  const GrimoireScreen({required this.driver, required this.here, super.key});

  final VeilDriver driver;
  final Here Function() here;

  GameState get _s => driver.state;
  VeilData get _d => driver.d;

  Widget _pad(Widget w) => Padding(padding: const EdgeInsets.only(bottom: 8), child: w);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _s,
        builder: (context, _) {
          final now = driver.nowUtc(), altars = [for (final i in driver.data.craft.items.values) if (i.kind == 'altar') i];
          return ScreenFrame(title: 'Grimórios', children: [
            Text('Páginas achadas: ${_s.veil.pages.length} de ${_d.pageCount}', key: const Key('page-count'), style: KTexto.corpo),
            if (_s.veil.pages.isEmpty) LoreText(_d.text('ui', 'grimoire.empty'), color: KCores.textoMudo),
            const SizedBox(height: 8),
            for (final b in _d.grimoires)
              _pad(KitRow(
                key: Key('book-${b.id}'),
                leading: UiIcon('grimoires/${b.id.split('.').last}', opacity: pagesOf(_s, b) == 0 ? 0.4 : 1),
                title: pagesOf(_s, b) == 0 ? '???' : b.name,
                subtitle: '${pagesOf(_s, b)} de ${b.pages.length} páginas. ${bookDone(_s, b) ? _gift(b) : 'Completo, ele ensina algo.'}',
                onTap: pagesOf(_s, b) == 0 ? null : () => Navigator.of(context).push(phoneRoute<void>(BookScreen(state: _s, book: b, gift: bookDone(_s, b) ? _gift(b) : null))),
              )),
            const SectionTitle('Grandes obras'),
            for (final w in _d.works)
              _pad(KitRow(
                key: Key('work-${w.id}'),
                leading: UiIcon(itemIcon(w.item), opacity: workDone(_s, w) ? 1 : 0.5),
                title: w.name,
                subtitle: workDone(_s, w) ? 'Pronta. ${w.about}' : 'Etapa ${doneSteps(_s, w).length} de ${w.steps.length}. ${w.about}',
                onTap: () => Navigator.of(context).push(phoneRoute<void>(GreatWorkScreen(driver: driver, work: w, here: here))),
              )),
            const SectionTitle('Rituais de mundo'),
            for (final r in _d.rituals)
              () {
                final why = worldRitualBlocker(_s, _d, r, driver.data.craft, now);
                return _pad(KitRow(key: Key('rite-${r.id}'), leading: const UiIcon('apps/world_rite'), title: r.name, subtitle: '${why == null ? '' : '$why. '}${r.about}', onTap: () => _cast(context, r)));
              }(),
            const SectionTitle('Altares efêmeros'),
            Text('Por meia hora, o lugar vale como outro. Um de cada vez.', style: KTexto.corpoPequeno),
            const SizedBox(height: 6),
            for (final a in altars)
              _pad(KitRow(
                key: Key('altar-${a.id}'),
                leading: UiIcon(itemIcon(a.id), opacity: _s.count(a.id) > 0 ? 1 : 0.4),
                title: a.name,
                subtitle: 'Você tem ${_s.count(a.id)}. ${a.desc}',
                locked: _s.count(a.id) == 0,
                onTap: _s.count(a.id) == 0
                    ? null
                    : () {
                        if (placeAltar(_s, driver.data.craft, a.id, driver.world.playerX, driver.world.playerY, driver.nowUtc())) showGameNotice(context, '${a.name}: armado onde você está.', kind: NoticeKind.success);
                      },
              )),
          ]);
        },
      );

  String _gift(LoreBook b) => switch (b.unlocks.entries.first) {
        MapEntry(key: 'line', :final value) => 'Abre a linha ${_d.line(value)?.name}.',
        MapEntry(key: 'spell', :final value) => 'Ensina ${_d.spell(value)?.name}.',
        _ => 'Ensina ${_d.ritual('ritual.world.calm')?.name}.',
      };

  Future<void> _cast(BuildContext context, WorldRitual r) async {
    final summon = r.id == 'ritual.world.summon';
    // O Chamado só traz o tipo de uma espécie que o jogador já registrou.
    final known = {
      for (final f in driver.data.families)
        if (_s.hasCaptured('${f.id}.eco')) f.type,
    };
    final types = [for (final t in EcoType.values) if (known.contains(t.name) && _s.count('item.essence.${t.name}') >= (r.cost['any:essence'] ?? 0)) t];
    final type = await showKitSheet<String>(context, key: const Key('rite-sheet'), builder: (context) {
      final why = worldRitualBlocker(_s, _d, r, driver.data.craft, driver.nowUtc());
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(r.name, style: KTexto.titulo),
        LoreText(r.about),
        Text('Vale por ${r.minutes >= 1440 ? 'um dia' : '${r.minutes} min'}, a até ${r.radiusM.round()} m.', style: KTexto.corpoPequeno),
        const SizedBox(height: 8),
        CostList(cost: r.cost, state: _s, data: driver.data),
        const SizedBox(height: 10),
        if (summon && why == null) ...[
          Text(types.isEmpty ? 'Nenhuma Essência de um tipo que você já registrou, na quantia que o círculo pede.' : 'Chamar quem?', style: KTexto.corpo),
          const SizedBox(height: 6),
          for (final t in types) _pad(KitRow(key: Key('summon-${t.name}'), leading: TypeIcon(t, size: 24), title: t.label, onTap: () => Navigator.of(context).pop(t.name))),
        ] else
          KitButton(key: const Key('rite-go'), label: why ?? 'Fazer aqui', primary: true, expand: true, onTap: why == null ? () => Navigator.of(context).pop('') : null),
      ]);
    });
    if (type == null || !context.mounted) return;
    final p = castWorldRitual(_s, _d, r, driver.data.craft, driver.world.playerX, driver.world.playerY, driver.nowUtc(), type: type.isEmpty ? null : type);
    if (p == null) return;
    final family = driver.data.families.where((f) => f.type == type).firstOrNull;
    showGameNotice(context, r.line.replaceAll('{especie}', driver.data.species('${family?.id}.${SpeciesTier.eco.name}')?.name ?? 'Quem você chamou'), kind: NoticeKind.success, seconds: 6);
  }
}

/// As páginas de um livro, com quem escreveu cada uma. A que falta mostra o lugar dela.
class BookScreen extends StatelessWidget {
  const BookScreen({required this.state, required this.book, this.gift, super.key});

  final GameState state;
  final LoreBook book;
  final String? gift;

  @override
  Widget build(BuildContext context) => ScreenFrame(title: book.name, children: [
        Center(child: UiIcon('grimoires/${book.id.split('.').last}', size: 96)),
        LoreText(book.about),
        if (gift != null) Text(gift!, key: const Key('book-gift'), style: KTexto.corpo.copyWith(color: KCores.sinalCiano)),
        for (final (i, p) in book.pages.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: state.veil.pages.contains(p.id)
                ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.hand, style: KTexto.rotulo.copyWith(color: KCores.veuClaro)), const SizedBox(height: 4), Text(p.text, style: KTexto.corpo)])
                : Text('Folha ${i + 1}: falta.', style: KTexto.corpo.copyWith(color: KCores.textoMudo)),
          ),
      ]);
}

/// Uma grande obra: as etapas em qualquer ordem que as anteriores deixem, cada uma no lugar e na hora dela.
class GreatWorkScreen extends StatelessWidget {
  const GreatWorkScreen({required this.driver, required this.work, required this.here, super.key});

  final VeilDriver driver;
  final GreatWork work;
  final Here Function() here;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: driver.state,
        builder: (context, _) {
          final s = driver.state, book = driver.data.craft, h = here(), scar = driver.nearScar(driver.nowUtc()), done = doneSteps(s, work);
          return ScreenFrame(title: work.name, children: [
            LoreText(work.about),
            for (final st in work.steps)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: () {
                  final why = stepBlocker(s, work, st, book, h, nearScar: scar), made = done.contains(st.id);
                  final where = [if (st.station != null) _stationNames[st.station] ?? st.station!, if (st.condition != null) _conditionNames[st.condition] ?? st.condition!].join(', ');
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    KitRow(
                      key: Key('step-${st.id}'),
                      leading: KitNode(state: made ? KitNodeState.done : why == null ? KitNodeState.current : KitNodeState.open, label: st.name),
                      title: st.name,
                      subtitle: made ? 'Feita.' : where.isEmpty ? 'Em qualquer lugar.' : '${where[0].toUpperCase()}${where.substring(1)}.',
                    ),
                    if (!made) ...[
                      CostList(cost: st.items, state: s, data: driver.data),
                      const SizedBox(height: 4),
                      KitButton(
                        key: Key('do-${st.id}'),
                        label: why ?? 'Fazer a etapa',
                        expand: true,
                        onTap: why != null
                            ? null
                            : () {
                                final out = doStep(s, work, st, book, here(), nearScar: scar);
                                if (out != null) showGameNotice(context, out.isEmpty ? '${st.name}: feita.' : '${work.name} está pronta e é sua.', kind: NoticeKind.success, seconds: 5);
                              },
                      ),
                    ],
                  ]);
                }(),
              ),
          ]);
        },
      );
}
