# Decisões tomadas no lugar do dono

Uma entrada por decisão: o que era, o que escolhi, por quê e onde se troca.

## M0

- **Lugar do pedido.** O arquivo chegou na raiz como `prompt-lancamento.md`, e o pedido o cita em `docs/`. Movi para
  `docs/prompt-lancamento.md`, sem mudar o conteúdo. Troca: mover o arquivo.
- **Roadmap contra o pedido.** O Roadmap põe Arquétipos e especializações avançadas em "Futuro"; o M6 do pedido os lista
  (itens 6 e 7). Vale o pedido, que é mais novo e explícito. Pactos e maestrias seguem fora. Troca: `core/features.dart`.
- **Suíte em partes.** `scripts/suite.sh` roda o analyze e a suíte principal em 4 partes simultâneas (`--total-shards`): os
  mesmos testes, sem tirar nenhum, e saída 0 só se tudo passar. Em série eram 8 min 31 s, metade num arquivo só. Troca: `N` no
  script; o comando do `CLAUDE.md` continua valendo.

## M1

- **Interface em 2 dp por pixel** (era 3), decisão do `criativo`: o HUD fica sobre o mapa e hoje a tela mistura dois tamanhos
  de pixel, o que o dono reprova. Ícone que ainda não foi redesenhado em 24 px aparece em 32 dp (16 × 2), nunca ampliado, para
  não haver mistura durante a troca. Troca: `kUiPixel` (`app/lib/ui/craft/ui_art.dart`) e as peças de `tools/art/ui/kit/`.
- **Botão principal com imagem própria** (`button_primary`, face violeta escura), contra a regra antiga "não tem imagem
  própria": é a ação que o jogador veio fazer em cada tela. Troca: `docs/art/estilo-ui.md`, "Direção do lançamento", regra 3.
- **Quarto tom do Metal** (`ll = #EEF3F8`), só para luz: sem ele o Rust continua lendo como metal pintado. O ícone e a etiqueta
  do tipo não mudam. Troca: `tools/art/ui/types/palette.lua`.
- **Retrato com 4 degraus por material** (era 3) e **sem faísca violeta solta no Eco**: respondem ao "chapado" e à costura que
  some. Troca: `docs/art/estilo-criaturas.md`, "Direção do lançamento", regras 1 e 4.

- **Ícones em 24×24 com objeto no lugar de glifo.** Eram 16×16 em três tons. A spec é `docs/art/icones-24.md`. Cinco mudam de forma: Ajustes (engrenagem → caixa de alavancas), Mensagens (balão → telefone de lata), Visão (olho → monóculo), Ferro frio (lingote → vergalhão) e Essência (gota → losango), porque a forma antiga já era de outro ícone. Troca-se em `tools/art/ui/icon24/`.
- **`debug_commands_test.dart`: o `PackageInfo` falso foi para o `setUp`.** Um teste dependia de outro rodar antes no mesmo processo, e a suíte em partes os separou. Nenhuma verificação mudou.

## M2 e M4

- **Resistência da sintonia do nível 16 em diante.** A reta de 0,07 por nível chegava ao teto (1,0) no 19, e o jogador mediano não
  selava mais nada dali ao 40. Agora ela sobe 0,07 até o 15 e 0,0032 do 16 ao 40 (de 0,72 a 0,80). Os testes que fixavam a reta
  antiga usam pares de nível que ainda chegam ao teto, e `all_types_levels_test.dart` cobra os 12 tipos nos níveis 1 a 40.
  Troca: `tuning.resistance.by_player_level` no `balance.json`.
- **Conjurador e Familiar em tiras de sprite** no lugar das matrizes de texto no código. Os casos que mediam a matriz passaram a
  medir as tiras (`player_art_test.dart`, `familiar_form_test.dart`). Troca: `tools/art/creatures/{conjurador,familiar}` e
  `scripts/sync_creature_art.py`.
- **Horta com três produtos** (ervas, seiva e madeira, como no GDD): o jogador escolhe. A Seiva é item novo, e `item.wood`, que se
  chamava "Galho de gelo", passa a "Madeira", com o mesmo id. Troca: `home.json` (`outs`) e `items.json`.
- **Santuário.** Continua limitando só as criaturas deixadas em casa: limitar a Coleção travaria a captura na rua por falta de
  espaço em casa. Um teste prova que santuário cheio não impede captura nem fusão. Troca: `player/home.dart`.
- **Arte que empatou fica como estava** (Prismkin, Glare Entidade e Arquétipo, Noonglass e Sprig Arquétipo), pela regra "só troca
  se melhorar". Troca: `docs/art/lancamento/` guarda as folhas lado a lado.

## M5

- **Instrumento adotado: ocarina, timbre limpo, opção A de cada canção, nome provisório "Ocarina de barro".** O dono ainda não
  confirmou. O GDD falava em apito de barro. Troca: a chave `adopted` do `cancoes.json` e `uv run tools/audio/sintetizar.py`, que
  copia os sons escolhidos para `app/assets/audio/instrumento/`.
- **Quatro canções novas, originais, só com a opção A** (Sol, Vento, Caminho e Ninar), no mesmo teste de forma e originalidade das
  outras. Troca: `cancoes.json`.
- **Veredito das criaturas (M2).** Das refeitas, 15 entraram (Rustling, Gratekin, Gatewarden, Rust Entidade e Arquétipo, Clod Entidade,
  Glimlet, Sprigglet, Fairkin, Duskwreath, Frond Arquétipo, Umbrel, Rillet, Wisplet, Bitling). Humoth, Prismkin, Noonglass, Glare
  Entidade e Arquétipo, Sprig Entidade e Arquétipo ficaram como estavam: a nova só empatou.
- **Save 19.** Entram `songs`, `field` e a estabilidade de cada criatura. O lugar das canções tocadas e o vínculo com moradores guardam
  posição: ficam só no aparelho, fora do backup e do QR. A expedição guarda só o bioma.
- **Canções de clima: 20 h entre um uso e outro**, numa bolha ancorada onde foi tocada, só na tela de quem tocou. Troca: `cancoes.json`.
- **Estação do mundo que não existe a até 1,5 km é substituída pela Bancada.** Ninguém perde receita por morar longe. Troca:
  `kStationSearchM` (`player/world_stations.dart`).
- **"Oratório" na estação do mundo** (o GDD diz Santuário): "Santuário" já é a peça da casa e a obra. Troca: `campo.json`.
- **"Relógio de passos" no lugar de Smartwatch**, e **app "Subsolo"** para a escavação. Troca: `items.json`, `phone_apps.dart`.
- **Estações que se fabricam não vêm no lote inicial.** As seis da 0.28.0 continuam de presente; Jardim do Véu, Lavra, Lapidação, Gerador
  e as outras têm receita. Os testes da casa e do lote passaram a distinguir as duas. Troca: `stationIsGift` (`crafting/home_actions.dart`).
- **Receitas de estação do mundo se conhecem na estação.** Não aparecem no Grimório de bolso nem no Experimentar; o teste do começo do
  jogo continua cobrando as quatro receitas de sempre, sem contar essas.
- **A bolinha da variante Antiga no Bestiário só aparece para quem já tem uma**: ela vem de fóssil, e mostrar uma forma impossível na rua
  seria pista falsa.
- **Cor do sinal na Antena.** A paleta dos carimbos do mapa ganhou `signal` (#5FD3C6), só para essa obra, que é pessoal. Troca:
  `ui/sprites/map_style.dart`.
- **Ícones em 24 px mudaram a regra do `ui_icons_test.dart`**: ele cobrava 16 px e agora cobra 24.
- **Grade do celular em quatro colunas** quando passam de 16 apps (agora são 19). As páginas ou pastas ficam para o M3.1. Troca:
  `ui/menu/phone_grid.dart`.
- **Trocas dos NPCs recalculadas.** As estações baratearam o Sal de essência e outros refinados, e quatro trocas passariam a dar lucro.
  A regra do teste não mudou (toda troca é com perda, e a perda diminui com a relação). Troca: `npc.json`, `trades`.
- **Núcleo de Bancada**: cravado, a Bancada de casa vale como a da rua para o Selo comum. Com o Núcleo já cravado, a estação da rua não
  solta outro. Troca: `player/world_stations.dart`.
- **Quem anda ao lado é a primeira do Círculo.** Tocar noutra a põe na frente; não há um espaço separado de companheiro.
- **Subsolo:** a terra remexida só aparece a até 18 m; antes disso só o detector sente, e sem dizer a direção. Troca: `campo.json`, `dig`.
