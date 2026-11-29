/// 0.22.2: a categoria de giro de cada tipo de objeto do mapa (`docs/art/estilo-mapa.md`, "O que gira e o que fica de pé"):
/// o que é chão gira com o mapa; o que tem altura ou é sprite fica de pé na tela e só muda de posição; o que segue o rumo
/// (veículos vistos de cima) gira com a direção em que anda. O modo de debug "Giro dos objetos" escreve isto sobre cada um.
library;

enum Turn {
  /// Gira com o chão (contorno, textura e tudo).
  ground,

  /// Fica de pé na tela; só a posição acompanha o mapa.
  upright,

  /// Gira com o rumo do próprio objeto (o carro aponta para onde anda). Exceção à regra, à espera da decisão do dono.
  heading,
}

/// O tipo de objeto e a categoria. Os nomes são os que o modo de debug escreve.
const Map<String, Turn> objectTurn = {
  'rua': Turn.ground, // e o desenho do asfalto: remendo, óleo, rachadura
  'calçada': Turn.ground,
  'faixa de pedestre': Turn.ground,
  'lote e quintal': Turn.ground,
  'sombra': Turn.ground,
  'marca do clima': Turn.ground,
  'telhado': Turn.ground, // o contorno e a textura, presa à aresta mais longa
  'parede': Turn.upright, // sai do centro da tela para fora
  'janela': Turn.upright,
  'caixa d\'água / ar / antena': Turn.upright,
  'letreiro': Turn.upright,
  'árvore': Turn.upright,
  'ipê': Turn.upright,
  'poste': Turn.upright,
  'ponto de ônibus': Turn.upright,
  'banca': Turn.upright,
  'Eco': Turn.upright,
  'Fagulha': Turn.upright,
  'material': Turn.upright,
  'Conjurador': Turn.upright,
  'passante': Turn.upright,
  'ciclista': Turn.heading,
  'carro': Turn.heading,
  'ônibus': Turn.heading,
  'barco': Turn.heading,
  'nome de rua': Turn.heading, // acompanha a direção da rua
};

String turnLabel(String kind) => switch (objectTurn[kind] ?? Turn.upright) {
      Turn.ground => '$kind · gira com o chão',
      Turn.upright => '$kind · de pé',
      Turn.heading => '$kind · gira com o rumo',
    };

/// O tipo de um prop da cena (`CityProp.kind`) no nome do modo de debug.
String propKindName(String kind) => switch (kind) {
      'lamp' => 'poste',
      'bus_stop' => 'ponto de ônibus',
      'veil_door' => 'porta do Véu',
      _ when kind.startsWith('work_') => 'obra',
      'street_sign' => 'placa de rua',
      'newsstand' => 'banca',
      'crosswalk' => 'faixa de pedestre',
      _ when kind.startsWith('ipe') => 'ipê',
      _ => 'árvore',
    };

/// 0.23.1: os carimbos que ficam de pé (sprites): saem sem giro nem escala, só mudam de posição com o mapa. Todo carimbo de
/// `mapStamps`, dos ipês e dos PNGs do Aseprite está aqui ou em [groundStampKinds] (o teste de giro confere e desenha cada um
/// destes a 0° e a 90°).
const Set<String> uprightStampKinds = {
  'tree', 'tree_a', 'tree_b', 'tree_c', 'ipe_green', 'ipe_purple', 'ipe_yellow', //
  'lamp', 'bus_stop', 'newsstand', 'street_sign', 'veil_door', 'veil_door_open_1', 'veil_door_open_2', 'veil_door_open_3', //
  'roof_tank', 'roof_ac', 'roof_antenna', //
  'sign_bar', 'sign_blade', 'neon_ring', 'neon_arrow', //
  // 0.30.0: as obras no mundo (só o dono vê) e o monte de entulho da Mina.
  'work_garden', 'work_garden_site', 'work_garden_paused', 'work_mine', 'work_mine_site', 'work_mine_paused', //
  'work_forge', 'work_forge_site', 'work_forge_paused', 'work_observatory', 'work_observatory_site', 'work_observatory_paused', 'work_rubble', //
  'work_sapling', 'work_soot_wall', // 0.30.1
};

/// Os carimbos e módulos que são chão ou textura (giram com o chão ou com o telhado), ou que o mapa não desenha como sprite.
const Set<String> groundStampKinds = {
  'tuft', 'tuft_b', 'flower_a', 'flower_b', 'flower_c', 'weed', 'pebble', 'crack', 'oil', 'patch', 'ripple', 'bush', //
  'roof_tile', 'roof_tile_b', 'roof_fibro', 'roof_slab', 'roof_tar', 'roof_metal', 'roof_metal_b', 'roof_slate', //
  'sidewalk_tile', 'sidewalk_mosaic', 'floor_lit', 'parking_bay', //
  'window_off', 'window_on', 'window_shop_off', 'window_shop_on', 'cloud', //
  'sacred', 'house', 'shop_lit', 'shop', 'block', 'shed', 'bare', //
  'work_bed', 'work_dirt', // 0.30.0: o canteiro da Horta e a terra revirada da Mina
  // 0.30.1: as mudas, as trilhas e a fuligem de chão; as máscaras da sombra das obras (não são desenhadas como sprite).
  'work_sprout', 'work_track', 'work_track_b', 'work_soot', //
  'work_garden_shadow', 'work_garden_site_shadow', 'work_mine_shadow', 'work_mine_site_shadow', //
  'work_forge_shadow', 'work_forge_site_shadow', 'work_observatory_shadow', 'work_observatory_site_shadow',
};
