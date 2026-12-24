/// 1.0 (M6): o que só cada escola faz (GDD, "Conjurador e escolas"): o Tecnomante monta Artificiais, põe Implantes e finca
/// Sentinelas; o Xamã chama Guardiões de Lugar e incorpora; o Selador costura Quimeras, usa o Relicário e arma armadilhas.
/// Trocada a escola, o que era da antiga adormece: nada se perde. Dart puro.
library;

import 'dart:math' as math;

import '../core/fnv.dart';
import '../core/plural.dart';
import '../core/species_ids.dart';
import '../core/tiles.dart';
import '../data/game_data.dart';
import '../player/conjurer_balance.dart' show School;
import '../player/game_state.dart';
import '../player/progression.dart' show localDay;
import 'veil_data.dart';
import 'veil_state.dart';

/// O nível em que cada mecânica abre: a primeira, a segunda e a terceira de cada escola.
enum SchoolSkill {
  sentinel(School.technomancer, 'first'),
  artificial(School.technomancer, 'second'),
  implant(School.technomancer, 'third'),
  guardian(School.shaman, 'first'),
  embodiment(School.shaman, 'second'),
  trap(School.sealer, 'first'),
  reliquary(School.sealer, 'second'),
  chimera(School.sealer, 'third');

  const SchoolSkill(this.school, this.step);
  final School school;
  final String step;
}

String? skillBlocker(GameState s, VeilData d, SchoolSkill k) {
  if (s.conjurer.school != k.school) return 'Só do ${k.school.label}';
  final level = d.integer('school/levels', k.step, 1);
  return s.playerLevel < level ? 'Nível $level' : null;
}

String _text(VeilData d, String key, [Map<String, Object> v = const {}]) => fillText(d.text('school/texts', key), v);
Map<String, int> schoolCost(VeilData d, String what) => d.cost('school', '${what}_cost');
bool _can(GameState s, Map<String, int> cost) => cost.entries.every((e) => s.count(e.key) >= e.value);

// ── O que fica num lugar ──────────────────────────────────────────────────

/// Quantos de [kind] cabem com os traços de agora.
int placeMax(VeilData d, String kind, Map<String, double> fx) => d.integer('school', '${kind}_max', 1) + (fx['${kind}_max'] ?? 0).round();

double _metres(double ax, double ay, double bx, double by) {
  final (lat, _) = tileFractionToLatLon(ax, ay, biomeZoom);
  return math.sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by)) * metersPerCell(lat);
}

double placedDistanceM(Placed p, double x, double y) => _metres(p.x, p.y, x, y);

SchoolSkill _skillOf(String kind) => switch (kind) { 'sentinel' => SchoolSkill.sentinel, 'trap' => SchoolSkill.trap, _ => SchoolSkill.guardian };

/// Por que não dá para deixar uma Sentinela, uma armadilha ou um Guardião aqui, ou `null`.
String? placeBlocker(GameState s, VeilData d, String kind, Map<String, double> fx, double x, double y, int now) {
  final b = skillBlocker(s, d, _skillOf(kind));
  if (b != null) return b;
  final live = s.veil.live(kind, now).toList(), max = placeMax(d, kind, fx);
  if (live.length >= max) return _text(d, '$kind.limit', {'n': max});
  if (kind == 'guardian' && live.any((p) => placedDistanceM(p, x, y) < d.number('school', 'guardian_m', 150))) return 'Já há um Guardião aqui';
  return _can(s, schoolCost(d, kind)) ? null : 'Faltam materiais';
}

/// Finca a Sentinela ou arma a armadilha na célula do jogador.
String? placeThing(GameState s, VeilData d, String kind, Map<String, double> fx, double x, double y, int now, {String id = ''}) {
  if (placeBlocker(s, d, kind, fx, x, y, now) != null || !s.spend(schoolCost(d, kind))) return null;
  final hours = d.integer('school', '${kind}_h');
  s.veil.placed.add(Placed(kind: kind, id: id, x: x.floor() + 0.5, y: y.floor() + 0.5, fromUtc: now, untilUtc: hours == 0 || kind == 'trap' ? 0 : now + hours * 3600));
  s.recordEvent('${kind}_placed', '', 1);
  return _text(d, '$kind.placed');
}

bool removePlaced(GameState s, Placed p) {
  final ok = s.veil.placed.remove(p);
  if (ok) s.changed();
  return ok;
}

// ── Guardião de Lugar ──────────────────────────────────────────────────

/// O nome do Guardião: sai do lugar, e é o mesmo se ele for chamado de novo ali.
const _guardianNames = ['Dona Calçada', 'Seu Meio-Fio', 'A Que Espera', 'Velho do Poste', 'Moça do Muro', 'O Porteiro', 'Tia da Esquina', 'Compadre Ladrilho', 'A da Janela', 'Menino do Portão'];
String guardianName(Placed p) => _guardianNames[hashMod(fnv1a64([p.x.floor(), p.y.floor(), 0x47554152]), _guardianNames.length)];

/// O grau (0 a 4) pelas visitas.
int guardianGrade(VeilData d, Placed p) => math.max(0, d.integers('school', 'guardian_visits').where((v) => p.n >= v).length - 1);

/// Conta a visita do dia a cada Guardião a até o raio dele. Devolve o que dizer quando um sobe de grau.
List<String> visitGuardians(GameState s, VeilData d, double x, double y, int now) {
  if (s.conjurer.school != School.shaman) return const [];
  final day = localDay(now), out = <String>[];
  for (final p in s.veil.live('guardian', now)) {
    if (p.lastDay >= day || placedDistanceM(p, x, y) > d.number('school', 'touch_m', 30)) continue;
    final before = guardianGrade(d, p);
    p.n++;
    p.lastDay = day;
    final after = guardianGrade(d, p);
    if (after > before) out.add(_text(d, 'guardian.grade_up', {'nome': guardianName(p), 'grau': d.texts('school/shaman/guardian', 'grades')[after]}));
    s.recordEvent('guardian_visit', '', 1);
  }
  return out;
}

/// O Guardião que vale em ([x], [y]): o de maior grau. Ele soma [guardianTolerance] à sintonia e ao tempo de cada sigilo.
Placed? guardianAt(GameState s, VeilData d, double x, double y, int now) {
  if (s.conjurer.school != School.shaman) return null;
  final near = [for (final p in s.veil.live('guardian', now)) if (placedDistanceM(p, x, y) <= d.number('school', 'guardian_m', 150)) p]..sort((a, b) => b.n - a.n);
  return near.firstOrNull;
}

double guardianTolerance(VeilData d, Placed? p) => p == null ? 0 : d.number('school', 'guardian_step', 0.02) * (guardianGrade(d, p) + 1);

// ── Artificiais e Implantes ──────────────────────────────────────────────

bool buildArtificial(GameState s, VeilData d, String body) {
  final b = d.body(body);
  if (b == null || skillBlocker(s, d, SchoolSkill.artificial) != null || s.veil.modules.containsKey(body) || !s.spend(b.cost)) return false;
  s.veil.modules[body] = [];
  s.veil.artificial ??= body;
  s.recordEvent('artificial_built', body, 1);
  return true;
}

/// Liga (ou desliga, com `null`) a Artificial do Círculo.
bool useArtificial(GameState s, String? body) {
  if (body != null && !s.veil.modules.containsKey(body)) return false;
  s.veil.artificial = body;
  s.changed();
  return true;
}

int moduleMax(VeilData d, Map<String, double> fx) => d.integer('school', 'module_max', 3) + (fx['module_max'] ?? 0).round();

/// Encaixa [module] em [body]. Um módulo novo custa peças; soltar é de graça e devolve o espaço.
String? moduleBlocker(GameState s, VeilData d, String body, String module, Map<String, double> fx) {
  final has = s.veil.modules[body];
  if (has == null) return 'Monte a Artificial antes';
  if (skillBlocker(s, d, SchoolSkill.artificial) case final b?) return b;
  if (has.contains(module)) return 'Já está nela';
  if (has.length >= moduleMax(d, fx)) return _text(d, 'module.full', {'nome': d.body(body)!.name});
  return _can(s, schoolCost(d, 'module')) ? null : 'Faltam peças';
}

bool fitModule(GameState s, VeilData d, String body, String module, Map<String, double> fx) {
  if (d.modules.every((m) => m.id != module) || moduleBlocker(s, d, body, module, fx) != null || !s.spend(schoolCost(d, 'module'))) return false;
  s.veil.modules[body]!.add(module);
  s.changed();
  return true;
}

bool dropModule(GameState s, String body, String module) {
  final ok = s.veil.modules[body]?.remove(module) ?? false;
  if (ok) s.changed();
  return ok;
}

bool fitImplant(GameState s, VeilData d, String uid, String implant) {
  if (s.creature(uid) == null || d.implants.every((m) => m.id != implant) || s.veil.implants[uid] == implant) return false;
  if (skillBlocker(s, d, SchoolSkill.implant) != null || !s.spend(schoolCost(d, 'implant'))) return false;
  s.veil.implants[uid] = implant;
  s.recordEvent('implant', implant, 1);
  return true;
}

// ── Incorporação ───────────────────────────────────────────────────────

String? embodyBlocker(GameState s, VeilData d, String uid, int now) {
  if (skillBlocker(s, d, SchoolSkill.embodiment) case final b?) return b;
  if (!s.inCircle(uid)) return 'Só com quem está no Círculo';
  if ((s.veil.days['embody'] ?? -1) >= localDay(now)) return 'O corpo só empresta uma vez por dia';
  return null;
}

bool embody(GameState s, VeilData d, String uid, int now) {
  if (embodyBlocker(s, d, uid, now) != null) return false;
  s.veil.once('embody', localDay(now));
  s.veil.incorporated = uid;
  s.recordEvent('embody', '', 1);
  return true;
}

/// A incorporação vale para a próxima sintonia e acaba nela. Devolve quanto ela soma à tolerância.
double spendEmbodiment(GameState s, VeilData d) {
  final uid = s.veil.incorporated;
  if (uid == null) return 0;
  s.veil.incorporated = null;
  s.changed();
  return s.conjurer.school == School.shaman && s.inCircle(uid) ? d.number('school', 'embodiment_tolerance', 0.15) : 0;
}

// ── Relicário e Quimera ────────────────────────────────────────────────

/// Sela [uid] no Relicário: ela sai do Círculo e a habilidade dela vale como se estivesse lá. Trocar devolve a anterior.
bool enshrine(GameState s, VeilData d, String uid) {
  if (s.creature(uid) == null || skillBlocker(s, d, SchoolSkill.reliquary) != null || s.veil.relic == uid || (s.busy(uid) && !s.inCircle(uid))) return false;
  if (!s.spend(schoolCost(d, 'reliquary'))) return false;
  if (s.inCircle(uid)) s.toggleCircle(uid);
  s.veil.relic = uid;
  s.recordEvent('enshrine', '', 1);
  return true;
}

void releaseRelic(GameState s) {
  s.veil.relic = null;
  s.changed();
}

/// A criatura do Relicário, se a escola ainda é a dela.
CreatureInstance? relicCreature(GameState s) => s.conjurer.school == School.sealer && s.veil.relic != null ? s.creature(s.veil.relic!) : null;

String? chimeraBlocker(GameState s, GameData data, String a, String b) {
  final d = data.veil, ca = s.creature(a), cb = s.creature(b);
  if (skillBlocker(s, d, SchoolSkill.chimera) case final x?) return x;
  if (ca == null || cb == null || a == b) return 'Escolha duas criaturas';
  if (familyOfId(ca.speciesId) == familyOfId(cb.speciesId)) return 'As duas têm de ser de famílias diferentes';
  if (s.veil.grafts.containsKey(a) || s.veil.grafts.containsKey(b)) return 'Uma Quimera não se costura de novo';
  if (s.inCircle(b) || s.busy(b)) return 'A segunda não pode estar no Círculo nem ocupada';
  return _can(s, schoolCost(d, 'chimera')) ? null : 'Faltam materiais';
}

/// Costura [b] em [a]: o corpo é de [a], que passa a contar também como do tipo de [b]. [b] sai da coleção.
bool sewChimera(GameState s, GameData data, String a, String b) {
  if (chimeraBlocker(s, data, a, b) != null) return false;
  final type = data.species(s.creature(b)!.speciesId)!.type.name;
  if (!s.spend(schoolCost(data.veil, 'chimera')) || !s.removeCreature(b)) return false;
  s.veil.grafts[a] = type;
  s.recordEvent('chimera', type, 1);
  return true;
}

/// O nome da criatura com o que ela virou: `Brasa-Rillet`, `Sootling corrompida`.
String creatureTitle(GameState s, GameData data, CreatureInstance c) {
  final name = data.species(c.speciesId)?.name ?? c.speciesId, graft = s.veil.grafts[c.uid];
  final base = graft == null ? name : '${data.veil.strings('school/sealer/chimera', 'prefixes')[graft] ?? graft}-$name';
  return s.veil.corrupted.contains(c.uid) ? '$base · ${data.veil.text('corruption', 'name')}' : base;
}

// ── Armadilhas ─────────────────────────────────────────────────────────

/// Quando a armadilha [p] fecha: um instante do prazo dela, pelo hash do lugar.
int trapShutUtc(VeilData d, Placed p) {
  final span = d.integer('school', 'trap_h', 8) * 3600;
  return p.fromUtc + span ~/ 4 + hashMod(fnv1a64([p.fromUtc, p.x.floor(), p.y.floor()]), span * 3 ~/ 4);
}

bool trapFull(VeilData d, Placed p, int now) => now >= trapShutUtc(d, p);

/// A espécie presa: um Eco comum do bioma [families], ou o Espírito da família com o traço certo.
String trapSpecies(Placed p, List<String> families, {required bool spirit}) {
  final h = fnv1a64([p.x.floor(), p.y.floor(), p.fromUtc, 0x54524150]);
  return '${families[hashMod(h, families.length)]}.${spirit && hashMod(fnv1a64([h, 1]), 100) < 25 ? 'spirit' : 'eco'}';
}

/// Recolhe a armadilha cheia: a criatura entra na coleção.
CreatureInstance? collectTrap(GameState s, GameData data, Placed p, int now, {required List<String> families, required bool spirit}) {
  if (!trapFull(data.veil, p, now) || families.isEmpty || !s.veil.placed.remove(p)) return null;
  final id = trapSpecies(p, families, spirit: spirit), h = fnv1a64([p.x.floor(), p.y.floor(), p.fromUtc]);
  final level = (s.playerLevel - 2 + hashMod(h, 4)).clamp(1, s.balance.levelCapFor(id));
  final c = s.capture(uid: h, speciesId: id, level: level, nowUtc: now);
  s.recordEvent('trap_collected', '', 1);
  return c;
}
