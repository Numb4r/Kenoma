/// 1.0 (M6): a pescaria e o Mercador Errante (GDD). O lance sai de `hash(seed, época, célula, janela, lance)`: amigos no mesmo
/// lugar e hora pescam na mesma lagoa. O estoque do Mercador sai da aparição dele. Dart puro.
library;

import 'dart:math' as math;

import '../core/fnv.dart';
import '../data/game_data.dart';
import '../player/dig.dart' show oreOf;
import '../player/game_state.dart';
import '../player/progression.dart' show localDay;
import '../world/world_points.dart';
import '../crafting/quality.dart';
import 'build.dart' show lucky, practice;
import 'grimoires.dart';
import 'veil_data.dart';

// ── Mercador ───────────────────────────────────────────────────────────

const String kMerchantPoint = 'merchant';

/// O que uma oferta entrega neste mundo: `other_ore:n` é o metal do par que aqui não existe.
String offerGet(GameData data, int seed, Offer o) {
  if (!o.get.startsWith('other_ore:')) return o.get;
  final tier = data.field.dig.tiers.firstWhere((t) => t.n == int.parse(o.get.split(':').last));
  return tier.ores.firstWhere((x) => x != oreOf(seed, tier), orElse: () => tier.ores.first);
}

/// As ofertas desta aparição: iguais para todos do grupo. A do bioma do lugar vem primeiro.
List<Offer> offersOf(VeilData d, WorldPoint p, String biome) {
  final n = d.integer('merchant', 'offers_n', 3);
  final all = [for (final (i, o) in d.offers.indexed) if (o.biome == null || o.biome == biome) (o.biome == null ? 1 : 0, p.roll('offer$i', 1 << 20), o)]
    ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
  return [for (final (_, _, o) in all.take(n)) o];
}

String _tradeKey(WorldPoint p) => 'merchant.${p.uid.toRadixString(36)}';
int tradesDone(GameState s, WorldPoint p) => s.veil.days.keys.where((k) => k.startsWith('${_tradeKey(p)}.')).length;

String? offerBlocker(GameState s, VeilData d, WorldPoint p, Offer o) {
  if (s.playerLevel < o.level) return 'Nível ${o.level}';
  if (s.veil.days.containsKey('${_tradeKey(p)}.${d.offers.indexOf(o)}')) return 'Já trocada';
  if (tradesDone(s, p) >= d.integer('merchant', 'trades_max', 3)) return 'Ele já não quer mais nada de você hoje';
  return s.count(o.give) < o.giveN ? 'Falta ${o.giveN - s.count(o.give)}' : null;
}

/// Fecha a troca. Uma página achada volta em `page`.
({bool ok, BookPage? page}) trade(GameState s, GameData data, WorldPoint p, Offer o, int now) {
  final d = data.veil;
  if (offerBlocker(s, d, p, o) != null) return (ok: false, page: null);
  final page = o.get == 'page:any' ? givePage(s, d, hash: fnv1a64([p.uid, d.offers.indexOf(o)])) : null;
  if (o.get == 'page:any' && page == null) return (ok: false, page: null); // já tem todas: nada se gasta
  if (!s.spend({o.give: o.giveN})) return (ok: false, page: null);
  if (page == null) s.add(offerGet(data, s.seed, o), o.getN);
  s.veil.days.removeWhere((k, day) => k.startsWith('merchant.') && localDay(now) - day > 2); // as aparições antigas saem do save
  s.veil.days['${_tradeKey(p)}.${d.offers.indexOf(o)}'] = localDay(now);
  s.recordEvent('merchant_trade', o.give, 1);
  return (ok: true, page: page);
}

// ── Pescaria ───────────────────────────────────────────────────────────

/// O que morde num lance.
class Bite {
  const Bite({required this.item, required this.pull, required this.weight, required this.waitS, this.fish});
  final String item;

  /// Como ele puxa: `steady`, `heavy`, `runs` ou `erratic`.
  final String pull;
  final int weight;

  /// Quanto a boia espera até a mordida.
  final double waitS;

  /// O peixe, ou `null` (veio outra coisa na linha).
  final FishDef? fish;
}

/// A melhor vara e a isca com que se pode pescar em [where] (`water` ou `veil`).
RodDef? bestRod(GameState s, VeilData d) => (d.rods.where((r) => s.count(r.id) > 0 && s.playerLevel >= r.level).toList()..sort((a, b) => b.maxWeight - a.maxWeight)).firstOrNull;
List<BaitDef> baitsFor(GameState s, VeilData d, String where) => [for (final b in d.baits) if (s.count(b.id) > 0 && (b.where == 'any' || b.where == where)) b];

/// O que sai no lance [cast] da célula z20 ([cx], [cy]) na janela [window]. O mais pesado que a vara aguenta e o nível do
/// ofício decidem o que pode morder; a isca puxa para o raro.
Bite biteAt(GameData data, {required int seed, required int epoch, required int cx, required int cy, required int window, required int cast, required String where, required RodDef rod, required BaitDef bait, required int playerLevel}) {
  final d = data.veil, h = fnv1a64([seed, epoch, cx, cy, window, cast, 0x46495348]); // FISH
  int roll(int k, int n) => hashMod(fnv1a64([h, k]), n);
  final wait = 3 + roll(1, 60) / 10;
  if (!bait.miniboss && roll(2, 100) < d.integer('fishing', 'bycatch_pct', 18)) {
    final junk = d.texts('fishing/bycatch', where);
    final id = junk[roll(3, junk.length)];
    return Bite(item: id.startsWith('ore:') ? oreOf(seed, data.field.dig.tiers.firstWhere((t) => t.n == int.parse(id.split(':').last))) : id, pull: 'steady', weight: 1, waitS: wait);
  }
  final can = [for (final f in d.fish) if (f.where == where && f.weight <= rod.maxWeight && f.level <= playerLevel) f];
  if (can.isEmpty) return Bite(item: where == 'water' ? 'item.pure_water' : 'item.ectoplasm', pull: 'steady', weight: 1, waitS: wait);
  final fish = bait.miniboss
      ? can.reduce((a, b) => b.weight > a.weight ? b : a)
      : () {
          // Peso do sorteio pela raridade: cada estrela divide por dois, e a isca que puxa para o raro desconta uma.
          final w = [for (final f in can) math.max(1, 64 >> math.max(0, f.rarity - 1 - bait.rarityShift))];
          var r = roll(4, w.fold<int>(0, (a, b) => a + b));
          for (final (i, x) in w.indexed) {
            if ((r -= x) < 0) return can[i];
          }
          return can.last;
        }();
  return Bite(item: fish.id, pull: fish.pull, weight: fish.weight, waitS: wait, fish: fish);
}

enum FishPhase { waiting, bite, pulling, landed, snapped, gone }

/// A briga com o peixe: segurar recolhe a linha e estica; soltar alivia e deixa ele levar um pouco. A linha parte no topo da
/// tensão, e o peixe some se levar tudo.
class FishFight {
  FishFight({required this.bite, required this.rod, this.lineBonus = 0, this.hooks = 1, this.warnS = 0});

  final Bite bite;
  final RodDef rod;

  /// Quanto a linha aguenta a mais (Linha etérea, traços), quantas fases ele tem (a Isca de chamado traz os grandes em fases) e
  /// quanto antes a Boia de guizo avisa.
  final double lineBonus, warnS;
  final int hooks;

  /// Quanto tempo o jogador tem para fisgar depois da mordida.
  static const double hookS = 1.6;

  FishPhase phase = FishPhase.waiting;
  double t = 0, tension = 0, pulled = 0;
  int stage = 0;

  bool get over => phase.index >= FishPhase.landed.index;
  double get _load => 0.35 + 0.5 * bite.weight / rod.maxWeight;

  /// O quanto ele puxa agora, de 0 a 1.
  double get force => switch (bite.pull) {
        'heavy' => 0.75,
        'runs' => (t % 4) < 1.4 ? 1 : 0.3,
        'erratic' => 0.5 + 0.5 * math.sin(t * 5.3) * math.sin(t * 2.1),
        _ => 0.5,
      };

  /// O toque que fisga. Cedo demais espanta.
  bool hook() {
    if (phase == FishPhase.waiting) {
      phase = FishPhase.gone;
      return false;
    }
    if (phase != FishPhase.bite) return false;
    phase = FishPhase.pulling;
    t = 0;
    tension = 0.2;
    pulled = 0.25;
    return true;
  }

  void tick(double dt, {required bool holding}) {
    if (over) return;
    t += dt;
    switch (phase) {
      case FishPhase.waiting:
        if (t >= bite.waitS) {
          phase = FishPhase.bite;
          t = 0;
        }
      case FishPhase.bite:
        if (t > hookS) phase = FishPhase.gone;
      case FishPhase.pulling:
        final f = force * _load;
        tension = (tension + (holding ? 0.25 + f * 0.75 : -0.9) * dt / (1 + lineBonus)).clamp(0, 1).toDouble();
        pulled = (pulled + (holding ? 0.34 - f * 0.22 : -0.1 * f) * dt).clamp(0, 1).toDouble();
        if (tension >= 1) {
          phase = FishPhase.snapped;
        } else if (pulled <= 0) {
          phase = FishPhase.gone;
        } else if (pulled >= 1) {
          if (++stage >= hooks) {
            phase = FishPhase.landed;
          } else {
            pulled = 0.35;
            tension *= 0.5;
          }
        }
      case _:
        break;
    }
  }

  /// A boia já avisou.
  bool get warned => phase == FishPhase.waiting && warnS > 0 && bite.waitS - t <= warnS;
}

/// O peixe na mão: entra na Bolsa e o ofício pratica. Devolve o nível novo do ofício, se subiu.
int? landFish(GameState s, VeilData d, Bite b, int now, {Map<String, double> fx = const {}}) {
  s.add(b.item, 1, q: lucky(fx['quality_pct'], [now, b.weight]) ? Quality.good : Quality.common);
  s.gainXp(d.integer('fishing', 'xp', 12) * b.weight, now);
  s.recordEvent('fish', b.item, 1);
  return practice(s, d, 'fishing', 8 + 4 * b.weight);
}

/// O pedido do dia no fórum: um peixe que o nível alcança, e uma isca de paga.
({String fish, String prize, int n})? fishRequest(GameState s, VeilData d, int day) {
  final can = [for (final f in d.fish) if (f.level <= s.playerLevel) f];
  if (can.isEmpty || s.playerLevel < d.integer('fishing', 'level', 8)) return null;
  final h = fnv1a64([s.seed, day, 0x52455155]);
  final f = can[hashMod(h, can.length)];
  return (fish: f.id, prize: f.rarity >= 3 ? 'item.bait.call' : 'item.bait.fly', n: f.rarity >= 3 ? 1 : 1 + f.rarity);
}

/// O pedido do dia como post do Limen, ou `null`.
({String user, String text, bool done})? fishPost(GameState s, GameData data, int day) {
  final d = data.veil, r = fishRequest(s, d, day), posts = d.texts('fishing/request', 'posts');
  if (r == null || posts.isEmpty) return null;
  return (
    user: d.text('fishing/request', 'user'),
    text: posts[day % posts.length].replaceAll('{peixe}', data.itemName(r.fish)).replaceAll('{premio}', '${r.n}× ${data.itemName(r.prize)}'),
    done: (s.veil.days['fish_request'] ?? -1) >= day,
  );
}

bool fillRequest(GameState s, VeilData d, int day) {
  final r = fishRequest(s, d, day);
  if (r == null || (s.veil.days['fish_request'] ?? -1) >= day || !s.spend({r.fish: 1})) return false;
  s.veil.once('fish_request', day);
  s.add(r.prize, r.n);
  s.recordEvent('fish_request', r.fish, 1);
  return true;
}
