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
