# Ícones da 1.0 (24×24; tipo também em 12×12)

Spec do `criativo` para o M2.9 (`docs/lancamento.md`). Substitui "Ícone de 16 px" e "Cores e ícones dos tipos" do `estilo-ui.md` quando o conjunto entrar.

**Decisão.** Todo ícone é um objeto com volume, feito de poucas formas-base de uma biblioteca comum, com a mesma luz. Quem diferencia dois itens é a silhueta; o emblema e a cor vêm depois. Vale a regra 4 da "Direção do lançamento" e ela substitui "três tons por material" da seção "Ícone de 16 px" de `docs/art/estilo-ui.md`.

### 1. Receita comum

Biblioteca nova `tools/art/ui/icon24/lib.lua`, usada pelos `build.lua` de `icons` (hoje `build_ui.lua`), `apps`, `types`, `climate` e `event`.

- **Quadro:** 24×24, desenho de 16 a 20 px, 2 px de folga, base do objeto em y=21, centrado em x.
- **Luz:** de cima à esquerda, em 4 degraus (recorte, claro, base, escuro).
- **Contorno:** `#1a1424`, 1 px, fechado, gerado pela máscara (4 vizinhos). Furo de verdade é transparente.
- **`sombrear(mascara, material)`** pinta por distância à borda iluminada:
  - recorte: 1 px, só na borda de cima e da esquerda, em até 1/3 do perímetro;
  - claro: faixa de 2 a 3 px;
  - escuro: 1 a 2 px embaixo e à direita;
  - base: o resto.
- **`quebra()`** acusa área lisa maior que 4×4 e pede uma marca do material (veio, trinca, reflexo, costura).
- **Limites:** até 2 materiais mais 1 acento por ícone. Luz própria (Véu, chama) tem no máximo 6 px, sem halo.

| Material | recorte | claro | base | escuro |
|---|---|---|---|---|
| vidro | `#e8f4ff` | `#a9c8e6` | `#6f93b8` | `#3f5878` |
| vidro escuro | `#8a80a8` | `#4a4266` | `#2e2844` | `#1e1830` |
| ferro | `#e4ebf2` | `#aab6c4` | `#717e90` | `#454f60` |
| ferrugem | `#f0a070` | `#c46a3c` | `#8e4526` | `#5a2a1c` |
| latão | `#fff3b0` | `#f2d15a` | `#b8922e` | `#7a5c1e` |
| madeira | `#e0b684` | `#b07c48` | `#7a5230` | `#4a3020` |
| pedra | `#c9c4d2` | `#9c98a8` | `#6a6678` | `#423e50` |
| giz, cal, osso, papel | `#ffffff` | `#ece6d8` | `#c2b8a4` | `#8a8072` |
| pano, fibra | `#e6cf9c` | `#c2a46a` | `#8c7444` | `#5a4a2e` |
| couro | `#d89a62` | `#a86a3a` | `#744424` | `#482a1a` |
| tijolo, barro | `#e89878` | `#c0603c` | `#8a3c28` | `#582418` |
| folha | `#a2e8a0` | `#4dbd62` | `#2b7a40` | `#1c4e30` |
| água | `#e6f4ff` | `#a4d0ff` | `#4a9cff` | `#2a62b8` |
| gelo, neve | `#ffffff` | `#d8f0ff` | `#9cc8ec` | `#5c8cbc` |
| ectoplasma | `#e8ffe0` | `#b4eea0` | `#74c476` | `#3e8a58` |
| cera | `#fff6dc` | `#f0dca8` | `#c8a868` | `#8a6c3c` |
| chama | `#fffbe6` | `#ffd23a` | `#f0502e` | `#a82e1c` |
| Véu (item mágico) | `#ece6ff` | `#c9b8ff` | `#9b7bff` | `#5a45b0` |
| neutro (o código tinge) | `#ffffff` | `#d6d2de` | `#9c98a8` | `#6a6678` |

Onde `material_sprites.dart` já tem o material, a base é a do mapa e os outros três degraus se ajustam em volta. Eu não li esse arquivo; o executor confere.

| Função | Forma (px) | Marca fixa |
|---|---|---|
| `esfera(r)` | disco | recorte em arco no alto à esquerda, escuro em meia-lua embaixo à direita |
| `garrafa(perfil)` | `alta` 10×19, `redonda` 14×17, `conica` 14×18, `tinteiro` 12×11, `ampola` 6×17 | reflexo vertical 1×4 em recorte à esquerda; conteúdo com menisco de 1 px claro |
| `lata()` | cilindro 12×13 | elipse da boca em 2 linhas, costura vertical |
| `disco(r=9)` | selo: aro de 2 px, face rebaixada | emblema 8×8 em (8,8), entalhado no escuro com 1 px claro embaixo e à direita |
| `folha(curva)` | lâmina com nervura | nervura no escuro, borda de cima em recorte |
| `papel(w,h)` | placa com canto dobrado 3×3 | 2 a 3 linhas de "texto" de 1 px no escuro, nunca letra |
| `lamina(ang)` | barra de metal chanfrada | fio de 1 px em recorte no comprimento todo |
| `pedra(pontos)` | polígono facetado | 3 facetas (claro, base, escuro) com aresta de 1 px |
| `cristal(n)` | n prismas pontudos | faceta esquerda clara, direita escura, 1 px de recorte na ponta |
| `monte()` | cone baixo 16×9 | 3 grãos soltos 1×1 com contorno |
| `massa()` | bolota irregular | uma marca de deformação (dedada, trinca) |
| `pano()` | retângulo com 2 dobras | dobra é coluna escura com coluna clara ao lado; trama a cada 2 px |
| `bastao(ang)` | cilindro diagonal 4×16 | tampa elíptica clara numa ponta |
| `cordao()` + `engaste(forma)` | amuleto: V de cordão 1 px (couro) e engaste 14×14 | emblema 8×8 dentro |
| `caixa(w,h,d)` | móvel em 3/4 | topo claro, frente base, lado escuro |
| `faisca()` | 5 px em cruz, U, sem contorno | só nos itens marcados com (f) |

### 2. Itens, agrupados por base

- Nome de arquivo: os atuais de `app/assets/art/ui/icons/`. Não renomear `lot_chest`, `lot_workbench` nem `work_kit_*`, mesmo fora da regra de id.
- `essence.png` e `dust.png` continuam neutros.

**Selos** (`disco`): a silhueta muda na borda e o emblema é entalhado. O disco leva a cor do tipo (`palette.lua`); os três sem tipo são Véu.

| Arquivo | Borda (silhueta) | Emblema 8×8 |
|---|---|---|
| `seal_simple` | disco liso | triângulo oco |
| `seal_reinforced` | 4 rebites de 2×2 saltando nas diagonais | triângulo dentro de triângulo |
| `seal_sigil` | pingo de tinta escorrendo embaixo à direita (3 px) | triângulo com ponto e risco |
| `seal_fire` | 3 línguas de 2 px no alto | chama de duas pontas |
| `seal_water` | gota pendendo embaixo, no centro | duas ondas |
| `seal_plant` | 2 folhinhas brotando no alto à direita | broto em Y |
| `seal_earth` | hexágono lascado: falta o canto de cima à direita | três pedras empilhadas |
| `seal_electric` | entalhe transparente em zigue de 2 px no alto à direita | raio em Z |
| `seal_metal` | octógono com 4 parafusos nos lados retos | bigorna |
| `seal_light` | 4 raios cardeais de 2 px e 4 diagonais de 1 px, com contorno | losango com ponto |
| `seal_shadow` | mordida circular transparente (r=2,5) em cima à direita | crescente |
| `seal_spectral` | barra de baixo em 3 pontas onduladas | espiral de uma volta |
| `seal_digital` | borda em degraus de 2 px e 2 pixels soltos em cima à direita | grade 2×2 de quadrados |
| `seal_fae` | duas asinhas de 3×5 nos lados | cogumelo |
| `seal_draconic` | ponta embaixo (escudo) com quilha | três escamas |
| `seal_umbral` | dois discos sobrepostos, o de trás 4 px à direita (eclipse) | olho fechado: um arco só |
| `seal_moonlit` | chifre de crescente saindo por trás, em cima à esquerda | crescente com ponto |
| `seal_haunt` | argola de aldrava pendurada embaixo (furo transparente) | buraco de fechadura |

**Recipientes** (`garrafa`, `lata`): o que muda a silhueta é a tampa e o que sai dela.

| Base | Itens e detalhe único |
|---|---|
| alta | `vessel_glass`: boca aberta, vazia. `rain_water`: rolha, água a 2/3, pingo de 2 px na lateral direita. `snow`: montinho de neve por cima da rolha (tampa em cogumelo) e 3 flocos dentro. `snow_water`: rolha torta, nível a 1/3, um floco se desfazendo. `vessel_thermal`: agasalho de fibra trançada e alça lateral |
| redonda (vidro escuro) | `vessel_dark`: sem rolha. `moonlight_new`: lacre de cera escorrido, dentro só um aro de 1 px. `moonlight_waxing`: crescente acesa pela esquerda (f à esquerda, em cima). `moonlight_full`: disco cheio (3 f sobre a tampa). `moonlight_waning`: minguante pela direita (f caindo à direita, embaixo) |
| cônica | `tonic_focus`: rolha, 3 gotas escuras subindo. `tonic_vigil`: gargalo longo torcido em S. `tonic_rift`: boca aberta com fumaça Véu saindo para o lado. `tonic_waxing`: alça em crescente no gargalo. `ref_green_infusion`: jarro baixo e largo com pano amarrado na boca e folha boiando |
| tinteiro | `comp_sigil_ink`: tinteiro facetado aberto com pincel dentro, tinta Véu. `comp_hidden_ink`: vidro escuro e tampa em pirâmide. `comp_focus_extract`: conta-gotas de bulbo saindo da boca |
| ampola | `pure_water`: ampola fina de rolha, água até o ombro |
| lata | `vessel_candle`: cera e pavio apagado. `rift_smoke`: tampa entreaberta e fumaça Véu subindo torta para a direita |
| tigela (`esfera` cortada) | `ref_lustral_water`: tigela rasa com 2 anéis de onda e uma gota suspensa |

**Brutos e refinados.**

| Base | Itens e detalhe único |
|---|---|
| peça própria | `scrap`: engrenagem com furo transparente, um dente quebrado e um parafuso solto. `feather`: pena diagonal com raque e 2 falhas nas barbas. `ipe_flower`: 5 pétalas vistas de cima, cálice, latão por material. `herbs`: maço de 3 hastes amarrado, folhas para cima. `ref_dried_herbs`: o maço de cabeça para baixo, pendurado num barbante, em tons de pano |
| `folha` | `dry_leaf`: folha de 3 lóbulos, enrolada, com furo de bicho, em couro. Nunca a folha diagonal com talo, que é do tipo Planta |
| `bastao` | `chalk`: bastão com ponta gasta e 2 migalhas. `ref_consecrated_chalk`: o giz em pé com (f) na ponta. `wood`: galho em Y com casca de gelo no lado iluminado. `comp_white_wax`: bastão de lacre deitado com cinta de pano, ponta derretida, a gota caindo e o lacre redondo com a marca do sinete embaixo |
| `pedra` | `meteorite`: 3 crateras e uma fenda com 3 px de chama. `rune`: seixo chato e torto, mais largo que alto, com um glifo em Véu (losango com duas pernas). `ref_quicklime`: torrão rachado com 2 fios de vapor. `ref_cold_iron`: vergalhão dobrado em U com geada. Nunca lingote, que é do tipo Metal |
| `cristal` | `ice_crystal`: drusa de 3 pontas. `prism_shard`: lasca longa diagonal com leque de 3 cores saindo. `dew_prism`: pirâmide em pé com gota de orvalho no vértice. `glass_shard`: fundo de garrafa quebrado (meia-lua serrilhada). `essence`: losango vertical 12×18 facetado, neutro. `essence_trait` (novo, neutro): o losango com um anel horizontal em órbita. `essence_prismatic`: losango em 3 faixas de cor com um estilhaço satélite. `essence_crimson`: losango com gota escorrendo embaixo, vermelho do Fogo |
| `monte` | `dust`: cone com 3 grãos, neutro. `ref_essence_salt`: 3 cubos iguais, um sobre dois. `comp_waning_salt`: monte desfeito à direita, grãos caindo em arco |
| `massa`, `esfera` | `ectoplasm`: bolha escorrida com 3 pingos e 2 bolhas dentro. `ref_still_ectoplasm`: esfera perfeita pousada num anel. `ref_white_clay`: bolota com dedada funda. `comp_seal_core`: cilindro baixo de barro em 3/4 com furo central |
| `lamina` | `ref_living_rust`: placa corroída com 2 furos transparentes e um broto de ferrugem. `ref_tin_mirror`: tampa oval de lata com borda serrilhada e reflexo diagonal de 2 px. `comp_cold_setting`: garra de 4 dentes vazia, de pé. `comp_sun_lens`: lente biconvexa em aro de latão, em 3/4, com um raio atravessando |
| `pano`, fio | `comp_veil_weave`: pano pendurado numa vara, 3 gomos, com o canto de baixo à direita virado mostrando o avesso em Véu. `ref_braided_fiber`: trança de 3 fios enrolada em laço. `comp_ether_filament`: carretel com o fio U esticado para fora |

**Equipamento** (`cordao` + `engaste`, e os de couro).

| Arquivo | Engaste (silhueta) e emblema |
|---|---|
| `amulet_summer_downpour` | redondo com 3 pingos pendentes; nuvem |
| `amulet_summer_thunder` | losango partido por um raio que sai da moldura |
| `amulet_spring_sprout` | oval com broto de 2 folhas saindo por cima |
| `amulet_spring_bloom` | lente redonda; flor de 5 pétalas que passa do aro |
| `amulet_autumn_harvest` | saquinho de pano amarrado, sem engaste; um grão |
| `amulet_autumn_leaf` | aro aberto embaixo com a folha suspensa no meio |
| `amulet_winter_snow` | gaiola quadrada de ferro; floco |
| `amulet_winter_mist` | oval de vidro embaçado com 2 faixas de névoa saindo dos lados |
| `jewel_meteor` | anel em 3/4 (furo transparente) com lasca e 1 px de chama |
| `jewel_rune` | galho curto pendurado na horizontal, com runa em U |
| `bag_satchel` | bolsa de lado com aba e fivela de latão |
| `bag_deep` | alforje de dois bolsos pendentes, boca em Véu |
| `belt_bandolier` | cinto reto com a fivela à esquerda e 3 frascos com rolha de couro enfiados nas alças |
| `grimoire_field` | caderno de capa de pano com fita e lápis preso |
| `vehicle_bike`, `vehicle_skate`, `vehicle_cart` (novos) | de perfil: quadro de ferro com aros finos; tábua com sigilo Véu e 2 rodas com 1 px de chama; carroça de madeira com lanterna na frente |

**Lote, estações e kits** (`caixa`, objeto em 3/4; o contexto do mapa não entra).

| Itens | Detalhe único |
|---|---|
| `lot_floor_plank`, `lot_floor_tile`, `lot_wall`, `lot_rug` | pilha de 3 tábuas desencontradas; ladrilho em losango com 2 cacos; trecho de parede com o reboco faltando num canto; tapete enrolado com a ponta aberta, azul da água |
| `lot_door`, `lot_window`, `lot_picture` | porta entreaberta com dobradiça; caixilho de ferro com 4 fundos de garrafa; moldura torta com 3 telhados |
| `lot_lamp`, `lot_candle`, `lot_vase`, `lot_table` | lampião de lata com alça e 3 px de chama; pires com 3 tocos de altura diferente; vaso de barro branco com muda; tampo sobre 2 caixotes |
| `lot_chest`, `furniture_shelf`, `furniture_sanctum` | baú com cinta de ferro e tampa abaulada; estante de frente com 2 vãos escuros e coisas dentro; nicho com frontão e um selo de costas |
| `lot_workbench`, `station_forge`, `station_garden`, `station_still` | tampo riscado de giz com almofariz; forno de tijolo com fole e brasa; canteiro com 3 brotos e estaca; caldeira de cobre (latão) com bico torto e gota |
| `station_cellar`, `station_archive`, `station_sealworks` | 1 barril em pé com 2 cintas de ferro e torneira de latão pingando; gaveteiro com uma gaveta aberta e fichas; prensa de ferro com alavanca e um selo embaixo |
| `work_kit_garden`, `_mine`, `_forge`, `_observatory` | caixote amarrado, com o que sai por cima: pá e 2 estacas de cerca; picareta e ponta de trilho; chaminé de tijolo; luneta e meia cúpula de zinco |

### 3. Apps (objeto sobre o `app_tile`; nada de glifo)

Arquivos em `app/assets/art/ui/apps/<id>.png`.

| id | Objeto |
|---|---|
| `vision` | monóculo de latão com vidro Véu e corrente (sai o olho) |
| `radar` | antena parabólica em base de ferro, com um arco em sinal |
| `bestiary` | livro grosso fechado, de frente, com marca de garra na capa e marcador |
| `circle` | anel de giz em perspectiva com 3 selos de pé em cima |
| `bag` | mochila de frente, boca aberta, alça para cima (diferente do `bag_satchel`) |
| `loadout` | busto de manequim com cinto e amuleto |
| `bench` | almofariz e pilão sobre um pedaço de tampo |
| `home` | casinha com telhado de 2 águas, chaminé e porta acesa (cera) |
| `works` | carrinho de mão de perfil com 3 tijolos |
| `chat` | telefone de lata: 2 latas ligadas por barbante (sai o balão) |
| `forum` | quadro de cortiça com 3 papéis e alfinetes |
| `profile` | crachá em pé com presilha de ferro e uma fita: capuz sem rosto e um selo |
| `routes` | mapa dobrado em 3 com linha tracejada e alfinete |
| `patrol` | distintivo-escudo de ferro com faixa Véu e apito pendurado |
| `sky` | cata-vento: haste, seta e crescente no topo |
| `settings` | chave de boca cruzada com chave de fenda (sai a engrenagem, que é a Sucata) |
| `collection`, `fusion`, `distill`, `locked` (arquivos que existem) | vitrine com 3 selos; cadinho recebendo 2 bicos; alambique; cadeado em 3/4 com corpo 14×11 |
| `instrument` | ocarina de barro de frente, bocal em cima à esquerda, 4 furos em arco e alça na ponta fina |
| `companion` | guizo (esfera fendida) com fita em laço |
| `dig` | pá de mão cravada num monte de terra, com 1 (f) |
| `expeditions` | estaca com bandeirola e um rolo de corda ao pé |
| `rifts` | batente de pedra partido, com a fenda Véu vertical e um fio de fumaça |
| `spells` | pergaminho meio desenrolado com sigilo Véu e 2 bastões |
| `lines` | barra de latão com 3 fitas-insígnia de comprimentos diferentes |
| `merchant` | balança de 2 pratos, um mais baixo com uma moeda |
| `fishing` | caniço curvo com linha, boia (vermelho do Fogo e giz) e anzol |
| `codex` | 3 lombadas: 2 deitadas e 1 em pé, com fecho de latão |
| `world_rite` | braseiro de pedra de 3 pés com chama Véu |

### 4. Tipos (24 com contorno e 4 degraus; 12 com a mesma silhueta e contorno aberto embaixo)

- Cores de `tools/art/ui/types/palette.lua`; o recorte é o claro misturado meio a meio com `#ffffff`.
- Arquivos `<tipo>.png` e `<tipo>_12.png`. O `_8` some, e a troca do nome no código é da thread principal.
- No 12 nenhum traço tem menos de 2 px.

| Tipo | 24 | 12 |
|---|---|---|
| `fire` | chama de 2 línguas (a menor à direita), miolo claro | 8×10, língua de 2 px |
| `water` | gota de ponta fina, reflexo 1×3 | 7×10 |
| `plant` | folha diagonal com talo e nervura | 9×9, nervura de 1 px no escuro |
| `earth` | pedra torta de 3 facetas com pico | 10×8 |
| `electric` | raio em Z, 5 px de espessura | 3 px de espessura |
| `metal` | lingote em 3/4: topo claro, frente base, lado escuro, entalhe no topo | trapézio 10×6, topo de 2 px |
| `light` | disco r=4 com 8 raios (cardeais de 3 px) | disco r=2 com 4 raios de 2 px |
| `shadow` | **refeito:** crescente gorda, disco r=9 menos disco r=6,5 deslocado (+4, −2); miolo com 4 px, pontas com 2 px no mínimo; mordida transparente | disco r=5 menos r=3,5 deslocado (+3, −1); espessura de 2 a 3 px |
| `spectral` | mortalha: capuz vazio com barra ondulada | 8×10, mesmo desenho |
| `digital` | bloco 10×10 com 3 pixels 2×2 soltando em cima à direita | bloco 6×6 com 2 pixels 2×2 |
| `fae` | **refeito:** borboleta inteira; asas de cima 8×9, de baixo 6×6, entalhe de 2 px entre elas no lado de fora, corpo de 2 px no escuro | cada lado 5×9, entalhe de 1 px, corpo de 2 px escuro |
| `draconic` | chifre anelado: base larga embaixo, ponta de 2 px em cima à direita, 3 anéis | 8×10, 1 anel |

### 5. Clima, evento e lua

**Linguagem comum.** Os três são pedaços de céu com volume, na mesma luz e nos mesmos degraus.

| Peça comum | recorte | claro | base | escuro |
|---|---|---|---|---|
| nuvem | `#ffffff` | `#d6d2de` | `#9c98a8` | `#6a6678` |
| nuvem carregada | `#9c98a8` | `#6a6678` | `#423e50` | `#2a2240` |
| sol e lua | `#fffbe6` | `#fff0b8` | `#f2d15a` | `#b8922e` |

O que cai usa a rampa do material (água, gelo, chama). Nenhuma placa escura atrás.

| Família | Estrutura fixa | O que muda |
|---|---|---|
| `climate` (31) | astro ou nuvem em y 2 a 13 (até 20×12); o que cai em y 14 a 21, em 3 colunas | A forma da partícula diz o clima: traço diagonal 1×3 (chuva), ponto (garoa), bola 2×2 (granizo), floco em cruz 3×3 (neve), 3 traços horizontais ondulados (vento), faixas 2 px (névoa). Intensidade: 3, 5 ou 7 partículas, mais nuvem carregada. Calor e seca: sol com ondas ou monte de poeira, sem nuvem. Clima místico (`veil_*`, `rune_rain`, `crimson_rain`, `prismatic_drizzle`, `spark_rain`, `acid_rain`, `inverted_sky`): 1 px Véu na barriga da nuvem e partícula de forma própria (runa em L, gota de base pontuda, losango, faísca em cruz, gota com furo). `inverted_sky`: a nuvem embaixo e a chuva subindo |
| `event` (15) | o fenômeno em y 2 a 17; embaixo, horizonte de 20×3 com 3 prédios em `#2a2240` e contorno | O horizonte é a marca do evento: é da cidade inteira. O fenômeno usa as peças do clima e da lua (`black_sun`: disco carregado com coroa de 1 px claro; `double_moon`: 2 discos; `aurora`: 3 faixas verticais onduladas; `tornado`: funil que toca o horizonte) |
| `moon` (10) | só o disco r=9, com 3 crateras; sem nuvem nem horizonte | Fase com terminador curvo; parte apagada em `#2a2240`, com aro de 1 px `#3d3357`. Crescente acesa pela esquerda, minguante pela direita. `moon_crimson`: rampa do Dracônico. `moon_double`: segundo disco r=5 atrás, em cima à direita |

### 6. Assets e folhas

- **PNGs:** os de `app/assets/art/ui/{icons,apps,types,climate,event,moon}` com os mesmos nomes.
- **Novos:** `essence_trait`, `vehicle_bike`, `vehicle_skate`, `vehicle_cart`, os 11 apps, `<tipo>_12` (12 arquivos).
- **Folha por pasta** em `tools/art/ui/<pasta>/out/folha.png`, a 3×, com quatro faixas:
  1. sobre `cell` ou `app_tile` do kit2;
  2. em cinza;
  3. silhueta chapada em `#1a1424` sobre `#ece6ff`;
  4. a 1×.
- **Itens na folha:** agrupados na ordem das tabelas acima.

### 7. Reprova (além de "Reprova" do `estilo-ui.md`)

- Dois ícones da mesma grade com a mesma silhueta na faixa 3, inclusive selos e garrafas.
- Ícone com menos de 4 degraus num material, área lisa acusada pelo `quebra()`, ou desenho menor que 16 px ou maior que 20 px.
- Forma de tipo usada como silhueta de item (gota, lingote, folha diagonal, chama). Como emblema entalhado no selo, pode.
- Emblema que só muda de matiz, ou que não se lê na faixa de cinza.
- Tipo de 12 com traço de 1 px. Sombra que vira gancho ou Feérico que vira pontos na faixa 1×.
- App que é glifo (balão, olho, triângulo) ou que repete um objeto de item (engrenagem, bolsa de lado, lampião).
- Clima ou evento com placa atrás. Evento sem o horizonte. Lua acesa do lado errado.
- Rosto, letra, halo, brilho em estrela de 4 pontas grande. A (f) fora dos itens marcados.
- Véu, sinal ou Essência em objeto que não é mágico, do mundo lido agora, ou pedido de ação.

### Decisões que mudam o que existe (para a thread principal)

- **Formas trocadas:**

  | Ícone | Antes | Agora | Motivo |
  |---|---|---|---|
  | `settings` | engrenagem | chave de boca cruzada com chave de fenda | a engrenagem é a Sucata |
  | `chat` | balão de fala | telefone de lata | balão é glifo |
  | `vision` | olho | monóculo | olho é glifo |
  | `ref_cold_iron` | lingote | vergalhão | o lingote é do tipo Metal |
  | `essence` | gota | losango facetado | a gota é do tipo Água |

- **`essence_trait.png`** é arquivo novo e neutro. Hoje as 6 essências de traço não têm ícone próprio; usar o novo pede uma linha de código, senão continua o `essence` tingido.
- **`<tipo>_8.png` vira `<tipo>_12.png`.**
- **`docs/art/estilo-ui.md`:** as seções "Ícone de 16 px" e "Cores e ícones dos tipos" precisam de uma nota apontando para esta spec quando o conjunto for aprovado.
