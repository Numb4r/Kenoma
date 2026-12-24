/// 1.0 (M6): o Ateliê, o que só cada escola faz: o Tecnomante monta Artificiais, põe Implantes e finca Sentinelas; o Xamã chama
/// Guardiões de Lugar e incorpora; o Selador arma armadilhas, usa o Relicário e costura Quimeras. Regras em `veil/school.dart`.
library;

import 'package:flutter/material.dart';

import '../../core/species_ids.dart';
import '../../data/game_data.dart';
import '../../player/conjurer_balance.dart' show School;
import '../../player/game_state.dart';
import '../../veil/build.dart' show effectText;
import '../../veil/school.dart';
import '../../veil/veil_data.dart';
import '../../veil/veil_driver.dart';
import '../../veil/veil_state.dart' show Placed;
import '../game_notice.dart';
import '../kit_controls.dart';
import '../menu/screen_frame.dart';
import '../tema.dart';
import 'rift_sheet.dart' show placedTitle, showPlacedSheet;
import 'sovereign_portrait.dart' show LayeredStrip;
import 'veil_kit.dart';

class SchoolScreen extends StatelessWidget {
  const SchoolScreen({required this.driver, super.key});

  final VeilDriver driver;

  GameState get _s => driver.state;
  VeilData get _d => driver.d;
  GameData get _g => driver.data;

  Widget _pad(Widget w) => Padding(padding: const EdgeInsets.only(bottom: 8), child: w);
  String _name(String uid) => _s.creature(uid) == null ? '' : creatureTitle(_s, _g, _s.creature(uid)!);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _s,
        builder: (context, _) {
          final school = _s.conjurer.school, made = _s.veil.modules.isNotEmpty || _s.veil.implants.isNotEmpty || _s.veil.grafts.isNotEmpty || _s.veil.relic != null || _s.veil.placed.isNotEmpty;
          return ScreenFrame(title: 'Ateliê', children: [
            if (school == null)
              const KitState(KitStateKind.empty, key: Key('school-none'), text: 'O Ateliê abre quando você escolhe uma escola.')
            else ...[
              if (!made) LoreText(_d.text('ui', 'school.empty'), color: KCores.textoMudo),
              ...switch (school) {
                School.technomancer => _technomancer(context),
                School.shaman => _shaman(context),
                School.sealer => _sealer(context),
              },
            ],
          ]);
        },
      );

  /// Deixar algo onde o jogador está (Sentinela, armadilha, Guardião), e o que já está de pé.
  List<Widget> _placing(BuildContext context, String kind, String name, String about, String icon) {
    final now = driver.nowUtc(), live = _s.veil.live(kind, now).toList();
    final why = placeBlocker(_s, _d, kind, driver.fx(), driver.world.playerX, driver.world.playerY, now);
    return [
      SectionTitle(name),
      Text(about, style: KTexto.corpo),
      const SizedBox(height: 6),
      CostList(cost: schoolCost(_d, kind), state: _s, data: _g),
      const SizedBox(height: 6),
      KitButton(key: Key('place-$kind'), label: why ?? 'Deixar aqui', primary: true, expand: true, onTap: why == null ? () => _place(context, kind) : null),
      const SizedBox(height: 8),
      for (final p in live) _pad(KitRow(key: Key('placed-$kind-${p.fromUtc}'), title: placedTitle(driver, p), subtitle: _placedLine(kind, p), onTap: () => showPlacedSheet(context, driver, p))),
    ];
  }

  String _placedLine(String kind, Placed p) =>
      kind == 'guardian' ? '${_d.texts('school/shaman/guardian', 'grades')[guardianGrade(_d, p)]}, a ${driver.placeName(p)}' : 'A ${driver.placeName(p)}';

  void _place(BuildContext context, String kind) {
    final said = placeThing(_s, _d, kind, driver.fx(), driver.world.playerX, driver.world.playerY, driver.nowUtc());
    if (said != null) showGameNotice(context, said.replaceAll('{nome}', guardianName(_s.veil.placed.last)), kind: NoticeKind.success, seconds: 5);
  }

  // ── Tecnomante ────────────────────────────────────────────────────────

  List<Widget> _technomancer(BuildContext context) {
    final lock = skillBlocker(_s, _d, SchoolSkill.artificial), implantLock = skillBlocker(_s, _d, SchoolSkill.implant);
    return [
      ..._placing(context, 'sentinel', _d.text('school/technomancer/sentinel', 'name'), _d.text('school/technomancer/sentinel', 'about'), 'sentinel'),
      const SectionTitle('Artificiais'),
      if (lock != null)
        Text('$lock.', style: KTexto.corpo)
      else
        for (final b in _d.bodies)
          _pad(KitRow(
            key: Key('body-${b.id}'),
            leading: LayeredStrip(name: '${b.id}_idle', size: 48),
            title: b.name,
            subtitle: !_s.veil.modules.containsKey(b.id) ? b.about : _s.veil.artificial == b.id ? 'No Círculo. ${_modules(b.id)}' : 'Guardada. ${_modules(b.id)}',
            selected: _s.veil.artificial == b.id,
            onTap: () => _body(context, b),
          )),
      const SectionTitle('Implantes'),
      if (implantLock != null)
        Text('$implantLock.', style: KTexto.corpo)
      else if (_s.circle.isEmpty)
        Text('Ponha alguém no Círculo para receber um.', style: KTexto.corpo)
      else
        for (final uid in _s.circle)
          _pad(KitRow(
            key: Key('implant-$uid'),
            title: _name(uid),
            subtitle: _d.module(_s.veil.implants[uid]) == null ? 'Sem implante.' : '${_d.module(_s.veil.implants[uid])!.name}: ${effectText(_d.module(_s.veil.implants[uid])!.effect, _d.module(_s.veil.implants[uid])!.value)}',
            onTap: () => _implant(context, uid),
          )),
    ];
  }

  String _modules(String body) {
    final m = _s.veil.modules[body] ?? const [];
    return m.isEmpty ? 'Sem módulos.' : '${m.map((id) => _d.module(id)?.name ?? '').join(', ')}.';
  }

  Future<void> _body(BuildContext context, MachineBody b) => showKitSheet<void>(context, key: const Key('body-sheet'), builder: (context) => ListenableBuilder(
        listenable: _s,
        builder: (context, _) {
          final has = _s.veil.modules[b.id], can = b.cost.entries.every((e) => _s.count(e.key) >= e.value);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Center(child: LayeredStrip(name: '${b.id}_idle', size: 128)),
            Text(b.name, textAlign: TextAlign.center, style: KTexto.titulo),
            LoreText(b.about),
            if (has == null) ...[
              CostList(cost: b.cost, state: _s, data: _g),
              const SizedBox(height: 8),
              KitButton(key: const Key('body-build'), label: can ? 'Montar' : 'Faltam peças', primary: true, expand: true, onTap: can ? () => buildArtificial(_s, _d, b.id) : null),
            ] else ...[
              KitButton(
                  key: const Key('body-use'),
                  label: _s.veil.artificial == b.id ? 'Tirar do Círculo' : 'Levar no Círculo',
                  primary: true,
                  expand: true,
                  onTap: () {
                    useArtificial(_s, _s.veil.artificial == b.id ? null : b.id);
                    driver.refreshFx();
                  }),
              const SizedBox(height: 10),
              Text('Módulos: ${has.length} de ${moduleMax(_d, driver.fx())}. Cada um novo pede:', style: KTexto.corpoPequeno),
              CostList(cost: schoolCost(_d, 'module'), state: _s, data: _g),
              const SizedBox(height: 6),
              for (final m in _d.modules)
                () {
                  final on = has.contains(m.id), why = on ? null : moduleBlocker(_s, _d, b.id, m.id, driver.fx());
                  return _pad(KitRow(
                    key: Key('module-${m.id}'),
                    title: m.name,
                    subtitle: '${effectText(m.effect, m.value)}${on ? '. Toque para soltar.' : why == null ? '' : '. $why'}',
                    selected: on,
                    locked: why != null,
                    onTap: why != null
                        ? null
                        : () {
                            on ? dropModule(_s, b.id, m.id) : fitModule(_s, _d, b.id, m.id, driver.fx());
                            driver.refreshFx();
                          },
                  ));
                }(),
            ],
          ]);
        },
      ));

  Future<void> _implant(BuildContext context, String uid) => showKitSheet<void>(context, key: const Key('implant-sheet'), builder: (context) {
        final can = schoolCost(_d, 'implant').entries.every((e) => _s.count(e.key) >= e.value);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text('Implante em ${_name(uid)}', style: KTexto.titulo),
          const LoreText('Um por criatura. O novo toma o lugar do antigo.'),
          CostList(cost: schoolCost(_d, 'implant'), state: _s, data: _g),
          const SizedBox(height: 8),
          for (final m in _d.implants)
            _pad(KitRow(
              key: Key('fit-${m.id}'),
              title: m.name,
              subtitle: effectText(m.effect, m.value),
              selected: _s.veil.implants[uid] == m.id,
              locked: !can,
              onTap: !can || _s.veil.implants[uid] == m.id
                  ? null
                  : () {
                      fitImplant(_s, _d, uid, m.id);
                      driver.refreshFx();
                      Navigator.of(context).pop();
                    },
            )),
        ]);
      });

  // ── Xamã ──────────────────────────────────────────────────────────

  List<Widget> _shaman(BuildContext context) {
    final lock = skillBlocker(_s, _d, SchoolSkill.embodiment), now = driver.nowUtc();
    return [
      ..._placing(context, 'guardian', _d.text('school/shaman/guardian', 'name'), _d.text('school/shaman/guardian', 'about'), 'guardian'),
      SectionTitle(_d.text('school/shaman/embodiment', 'name')),
      Text(_d.text('school/shaman/embodiment', 'about'), style: KTexto.corpo),
      const SizedBox(height: 6),
      if (lock != null)
        Text('$lock.', style: KTexto.corpo)
      else if (_s.circle.isEmpty)
        Text('Ninguém no Círculo para emprestar o corpo.', style: KTexto.corpo)
      else
        for (final uid in _s.circle)
          () {
            final why = embodyBlocker(_s, _d, uid, now), on = _s.veil.incorporated == uid;
            return _pad(KitRow(
              key: Key('embody-$uid'),
              title: _name(uid),
              subtitle: on ? 'Com você, até a próxima sintonia.' : why ?? 'Toque para incorporar.',
              selected: on,
              locked: !on && why != null,
              onTap: on || why != null ? null : () => embody(_s, _d, uid, driver.nowUtc()),
            ));
          }(),
    ];
  }

  // ── Selador ─────────────────────────────────────────────────────────

  List<Widget> _sealer(BuildContext context) {
    final relicLock = skillBlocker(_s, _d, SchoolSkill.reliquary), chimeraLock = skillBlocker(_s, _d, SchoolSkill.chimera), relic = _s.veil.relic;
    return [
      ..._placing(context, 'trap', _d.text('school/sealer/trap', 'name'), _d.text('school/sealer/trap', 'about'), 'trap'),
      SectionTitle(_d.text('school/sealer/reliquary', 'name')),
      Text(_d.text('school/sealer/reliquary', 'about'), style: KTexto.corpo),
      const SizedBox(height: 6),
      if (relicLock != null)
        Text('$relicLock.', style: KTexto.corpo)
      else ...[
        if (relic != null && _s.creature(relic) != null)
          _pad(KitRow(key: const Key('relic-now'), title: _name(relic), subtitle: 'Mora no Relicário. Toque para soltar.', selected: true, onTap: () => releaseRelic(_s))),
        CostList(cost: schoolCost(_d, 'reliquary'), state: _s, data: _g),
        const SizedBox(height: 6),
        KitButton(key: const Key('relic-pick'), label: relic == null ? 'Escolher quem mora' : 'Trocar', expand: true, onTap: () => _enshrine(context)),
      ],
      SectionTitle(_d.text('school/sealer/chimera', 'name')),
      Text(_d.text('school/sealer/chimera', 'about'), style: KTexto.corpo),
      const SizedBox(height: 6),
      if (chimeraLock != null)
        Text('$chimeraLock.', style: KTexto.corpo)
      else ...[
        CostList(cost: schoolCost(_d, 'chimera'), state: _s, data: _g),
        const SizedBox(height: 6),
        KitButton(key: const Key('chimera-pick'), label: 'Costurar', expand: true, onTap: () => _chimera(context)),
        const SizedBox(height: 8),
        for (final uid in _s.veil.grafts.keys)
          if (_s.creature(uid) != null) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(_name(uid), style: KTexto.corpo)),
      ],
    ];
  }

  Future<String?> _choose(BuildContext context, String title, bool Function(String uid) allowed) => showKitSheet<String>(context, key: const Key('choose-sheet'), builder: (context) {
        final can = [for (final c in _s.collection) if (allowed(c.uid)) c]..sort((a, b) => b.level - a.level);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: KTexto.titulo),
          const SizedBox(height: 8),
          if (can.isEmpty) Text('Ninguém que sirva agora.', style: KTexto.corpo),
          for (final c in can)
            _pad(KitRow(
              key: Key('choose-${c.uid}'),
              leading: SpeciesImage(sprite: null, speciesId: c.speciesId, size: 48),
              title: creatureTitle(_s, _g, c),
              subtitle: 'Nível ${c.level}',
              onTap: () => Navigator.of(context).pop(c.uid),
            )),
        ]);
      });

  Future<void> _enshrine(BuildContext context) async {
    final uid = await _choose(context, 'Quem vai morar no Relicário?', (u) => u != _s.veil.relic && (_s.inCircle(u) || !_s.busy(u)));
    if (uid == null || !context.mounted) return;
    final name = _name(uid);
    enshrine(_s, _d, uid)
        ? showGameNotice(context, _d.text('school/texts', 'reliquary.done').replaceAll('{nome}', name).replaceAll('{item}', 'seu Relicário'), kind: NoticeKind.success, seconds: 5)
        : showGameNotice(context, 'Faltam materiais.', kind: NoticeKind.alert);
  }

  Future<void> _chimera(BuildContext context) async {
    final a = await _choose(context, 'De quem é o corpo?', (u) => !_s.veil.grafts.containsKey(u));
    if (a == null || !context.mounted) return;
    final family = familyOfId(_s.creature(a)!.speciesId);
    final b = await _choose(context, 'E a cor e o adorno?', (u) => u != a && !_s.veil.grafts.containsKey(u) && !_s.inCircle(u) && !_s.busy(u) && familyOfId(_s.creature(u)!.speciesId) != family);
    if (b == null || !context.mounted) return;
    final why = chimeraBlocker(_s, _g, a, b), gone = _name(b);
    final ok = await showKitSheet<bool>(context, builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text('Costurar as duas?', style: KTexto.titulo),
          LoreText('${_name(a)} fica com o corpo. $gone sai da coleção e não volta.'),
          CostList(cost: schoolCost(_d, 'chimera'), state: _s, data: _g),
          const SizedBox(height: 10),
          KitButton(key: const Key('chimera-go'), label: why ?? 'Costurar', primary: true, expand: true, onTap: why == null ? () => Navigator.of(context).pop(true) : null),
        ]));
    if (ok != true || !context.mounted || !sewChimera(_s, _g, a, b)) return;
    showGameNotice(context, '${_name(a)}: o ponto segurou.', kind: NoticeKind.success, seconds: 5);
  }
}
