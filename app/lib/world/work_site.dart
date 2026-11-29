/// 0.30.0: onde uma obra pode ser plantada (GDD rev 403). 0.30.1: a obra é uma estrutura no chão e precisa de área
/// aberta e pública para a pegada inteira (praça, parque, gramado, terreno vazio, largo: `work_decor.dart`), nunca em
/// prédio, rua ou calçada. Ela se ancora no ponto aberto mais perto em que cabe, a até 30 m do jogador; sem área que
/// caiba, o motivo. Só o desenho do mapa (cenário) é lido, sem rede. Dart puro.
library;

import 'work_decor.dart';

/// Por que o lugar não serve (ou [ok]). [noRoom]: nenhuma área aberta a até 30 m cabe a pegada.
enum SiteMiss { ok, noRoom }

/// O lugar para uma obra de [wM] × [dM] metros perto de ([x], [y]) (células z21): o ponto (o meio da borda de baixo da
/// pegada) ou o motivo.
({SiteMiss miss, double x, double y}) workSite(SiteGeo g, double x, double y, double wM, double dM, {double maxM = 30}) {
  final spot = openSpot(g, x, y, wM, dM, maxM: maxM);
  return spot == null ? (miss: SiteMiss.noRoom, x: x, y: y) : (miss: SiteMiss.ok, x: spot.$1, y: spot.$2);
}
