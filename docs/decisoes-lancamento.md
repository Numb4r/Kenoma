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

## M6

A spec é `docs/fase3-spec.md` e os números ficam em `app/assets/data/fase3.json`.

- **Save 20.** Entra `veil`. Tudo o que guarda lugar (Fendas seladas, dungeons pagas, Sentinelas, armadilhas, Guardiões, altares) fica em
  `veil_at`, fora do backup e do QR.
- **Teto no nível 40.** Os testes do teto antigo (20) passaram a cobrar o 40; o caso do XP guardado continua com um teto baixo próprio.
- **Magias do mapa ao tocar no próprio Conjurador**, sem peça nova no HUD. Troca: `_tapSelf` em `ui/game/game_map_screen.dart`.
- **Build só se troca em casa.** Quem ainda não fixou a casa troca em qualquer lugar.
- **Magias `widen` e `hush` não existem:** o efeito delas já vem do Eco afinado e do Círculo.
- **Voltar a Fita** devolve 60% do que se perdeu nos últimos 6 s da sintonia. O Selador tem 10% a mais de tempo nos sigilos.
- **Fase de pressão só contra Eco de nível 12 em diante**, com sigilos falsos nos fortes. Perder a rodada é a mesma fuga de sempre.
- **Morro** é estar 12 m acima da média do terreno a 500 m (`world/hills.dart`). Sem relevo carregado a condição não vale.
- **Condição de morro e de cicatriz só nas criaturas de ritual** (Clod e Wyrm), sempre como alternativa. As receitas da Entidade solta
  não mudaram, e o teste que as comparava passou a ignorar a alternativa de lugar.
- **Dungeon paga na entrada da semana:** sair no meio não dá outra tentativa com o mesmo prêmio. Três falhas expulsam da Incursão, com o
  que já foi ganho.
- **Sala de Incursão e Soberano não gastam selo.** O pacto do Soberano pede três tipos diferentes no Círculo e um forte contra ele.
- **Choronzon e o minério ZAX** usam o tipo Sombra: não há um 13º tipo.
- **Arquétipo por vínculo** pede cinco laços da família (um por Incursão vencida), a oferenda e uma sintonia que deriva.
- **Purificação** se aprende com um livro completo; não há missão própria.
- **Faixas 6 e 7 de minério só saem das Fendas.** Nenhuma gema nova. Engastes entram no amuleto e nos dois aparelhos.
- **Constelações:** uma por Círculo, mais o bônus da build.
- **Entidade Maior destila em Núcleo Maior** (`item.core_major`).
- **Dois ofícios:** Pesca e Escavação. A coleta comum continua sem nível.
- **Pesca fora da água desce no Véu:** ninguém precisa de um lago por perto. O que morde muda a cada hora e é igual para os amigos no mesmo
  ponto. Troca: `kBiteWindowS` (`ui/veil/fishing_screen.dart`).
- **Quimera consome a segunda criatura.** A tela avisa e pede confirmação.
- **Scanner do Radar:** o bônus do equipamento agora soma no nível dele. Antes não fazia nada.
- **Arte:** o Choronzon ficou com pouco emissivo (0,025; o piso do Arquétipo é 0,16), porque o vão no meio é o que o identifica. É o mais
  fraco dos sete. As Artificiais têm piso próprio (0,04), por serem máquinas. Troca: `tools/art/creatures/soberano_choronzon`.
- **Tráfego do Véu (M5.13):** a Van do Mercador é o próprio Mercador, parado. O Trem fantasma fica de fora: precisa de um dado de ferrovia
  desativada que os pacotes não têm. A Carroça, o carro funerário e o fugitivo vão e voltam na mesma rota do OSM, igual para o grupo; o
  que deixam é de cada um. Troca: `fase3.json`, `visitors`.
- **Celular em duas páginas de doze** (os 24 apps), com os do dia a dia na primeira. Os ícones de 12×12 desenhados em código saíram.
  Troca: ordem em `balance.json`, `phone.apps`.

## M3

- **Texto de leitura em 14 px e frase normal; caixa alta só em botão, aba e título de seção.** Antes quase tudo era 8 px em maiúsculas.
  Troca: `KTexto` em `lib/ui/tema.dart`.
- **Toque mínimo de 48 dp** (era 44 na barra do lote). Troca: `kToqueMinDp`.
- **Testes de interface que mudaram com a regra:** os que procuravam texto em caixa alta passaram a procurar a frase normal, a barra do
  lote confere 48 dp em vez de 44 e o teste dos Ajustes usa uma superfície mais alta, porque a lista cresceu. Nenhum saiu nem perdeu
  verificação.
- **Preparo do selo:** a ficha e os selos rolam, e Sintonizar e Cancelar ficam fixos embaixo. Com muitos selos, o botão saía da tela.
- **Nome da ferramenta do lote** aparece no aviso do jogo ao segurar o dedo; o `Tooltip` do Android saiu.
- **Modo simplificado e Completo** só escolhem o que o mapa mostra; nenhuma regra muda com eles.

## M4

- **O céu na sintonia** existia no GDD (fase 1) e não no código. Agora: a fase da lua aperta um grupo de três tipos (na nova, todos), o
  signo do sol aperta o tipo do elemento dele, o clima e a hora fortalecem ou enfraquecem, e Mercúrio retrógrado às vezes inverte o dial por
  menos de um segundo. Quem o céu aperta rende mais XP, e pela lua também mais Ectoplasma. Teto de 0,2 na resistência. Abaixo do nível 8
  nada disso vale. Troca: `balance.json`, `sky`.
- **No mundo (época 12),** o signo do sol aumenta em 25% o peso do tipo dele e a lua nova multiplica a chance de Brilhante por 1,5. Troca:
  `epochs.json`, `eco_v2.sky`.
- **Mercúrio é calculado, não tabelado:** os períodos de 2025 e 2026 batem com os reais com folga de dois dias nas pontas.
- **"Criatura no próprio bioma +10%"** ficou de fora: o bioma já pesa no sorteio dos Ecos, e a soma tornaria a rua do jogador sempre pior.
- **Bairros do rumor** saem agora do OSM (418 em Campinas, 1.492 em São Paulo), sem condomínio nem loteamento. Os pacotes de região não
  mudaram. Troca: `pipeline/build_places.py`.
- **Tráfego "teleportando"** do backlog já não acontece: um teste acompanha 90 s em três bairros, com engasgos de quadro.
- **Fora por ser "Futuro" no GDD:** Diário do Conjurador, títulos por meta, troca de cosméticos e reputação do fórum com dedução.

## M4 e M7 · complementos

- **Fragmento de traço não entra.** O GDD o cita como peça do céu na sintonia. A Essência de Traço já faz esse papel, e o Espírito não se destila. Troca-se em `balance.json` `sky`.
- **O grimório da família reaparece no nível 19** (fim do Ato II), como um caderno diferente do livro de receitas que o jogador já usa. Era pergunta em aberto da bíblia; é o padrão provisório que o pedido mandou usar. Troca-se em `mentor.json` `acts` (`act2_m_grimoire`).
- **O Familiar lembra o próprio nome no 38, e só em glifos de Aklo.** Também pergunta em aberto. O nome nunca aparece em letra comum, nem no código. Troca-se em `act4_f_name`.
- **A escolha final muda só o título** (Guarda do Silêncio ou Veilbreaker) e dá a Máscara sem boca. Nenhum texto promete O Rasgo. Troca-se em `mentor.json` `choice`.
- **Máscara de barro claro, como segundo conjunto de sprites**, vestida pelo Perfil. No retrato baixei o grão do barro de 0,40 para 0,12: lia como pedra. Troca-se em `tools/art/creatures/conjurador/build.lua`.
- **O verbete de lugar e de Soberano ganhou uma aba Atlas no Bestiário**, em vez de um app novo. "Santuário quebrado" ficou como o altar efêmero do jogador, porque nada mais no jogo tem esse papel. Troca-se em `fase3.json` `atlas`.
- **Desafio da semana: 1.000 XP e três itens, do nível 3 em diante**, dobrado para quem jogou quatro dias ou mais na semana. Um desafio pronto e não entregue espera a semana seguinte. A página de grimório entra do nível 5 em diante, quando o app Grimórios existe. Troca-se em `balance.json` `weekly`.
- **As falas sobre selar Fendas passaram do 16 para o 20**, o nível em que o jogo deixa selar.

## M8 · Som

- **Tudo por síntese em `tools/audio/trilha.py`**, sem sample. Nove efeitos com três variações, quatro ambientes de 20 s e sete músicas de 34 a 48 s: 3 MB no APK.
- **A emenda dos laços é exata.** O Android decodifica o OGG para a memória e um fio dá a volta nas amostras (`GameAudio.kt`), em vez do laço do `MediaPlayer`, que pode deixar um buraco.
- **Celular no silencioso ou em vibração: o jogo não toca nada**, nem com fone. É a leitura estrita de "respeita o modo silencioso". As notas do instrumento continuam, porque o jogador as pede. Troca-se em `normalRinger()`.
- **Se outro app já toca música, o jogo fica só com os efeitos** até ser aberto de novo.
- **O tema do título toca nos primeiros 44 s depois de abrir**, porque o jogo abre direto no mapa e não tem tela de título. Também toca nos Créditos.
- **Volumes de fábrica:** música a 55% e ambiente a 35% do que o jogador escolheu, para ficarem embaixo dos efeitos. O volume do ambiente segue o ajuste Efeitos. Troca-se em `ui/sound.dart`.
- **O interruptor antigo "Sons" saiu do código.** Estava fora dos Ajustes desde a 0.20.0; um save antigo com ele desligado ficaria mudo sem ter onde religar. O teste que cobrava volume geral zero até a sonoplastia agora cobra os três volumes nos Ajustes.

## M2 · Mapa e fonte

- **O chão neutro ganhou trama.** A regra da 0.23.1 dizia "sem módulo" para bairro, centro e Iluminado; o campo liso de até 150 pixels era o que mais denunciava rascunho. A trama usa só os tons de cada material e, de longe, ficam só as juntas do cimento. Continua proibido o carimbo com cara de objeto. Troca-se em `map_style.dart` `groundOverlays`.
- **Luz, aurora e anéis do jogo viraram pixels.** Poça de poste, aurora, Aura, alcance e anel do Eco não têm mais área lisa translúcida. A Aura perdeu o preenchimento. Troca-se em `paintLampPool`, `climate_layers.dart` e `paintPixelRing`.
- **A Fenda marca o chão em volta** conforme o estado (de nada, recém-aberta, a 5 células em colapso; a cicatriz deixa 1). Só desenho: a área de efeito das regras não mudou. Troca-se em `city_ground.dart` `riftGroundCells`.
- **O terreno inteiro da casa virou uma laje de grama** solta no vazio, e não só o entorno do que está construído, como dizia a spec: criaturas e Conjurador andam pelo lote todo e ficariam pisando no nada.
- **Móveis de frente** (mesa, estante, santuário, bancada, arquivo, forja, alambique, adega e prensa) ficam com a arte antiga: a troca de paleta do assoalho e do tapete já os integrou, e um redesenho não ganharia o bastante.
- **Os algarismos 2 e 5 da Pixelify Sans foram redesenhados** (`tools/fonts/pixelify_algarismos.py`), porque se confundiam no corpo de 14 px. A licença OFL permite, e a fonte não declara nome reservado. A nota está no topo de `OFL-PixelifySans.txt`.
- **Cores de carro e de roupa** não usam mais as três cores reservadas ao jogo.

## M3 · complementos

- **O Chat mostra a mensagem mais nova em cima.** Com a história dos quatro atos a lista ficou longa, e a nova saía da tela.
- **Bestiário:** menos formas por linha quando a célula ficaria com menos de 90 dp, para os nomes não quebrarem.
- **As magias saíram de cima do dial** e ficaram numa fila embaixo dele: cobriam a onda na hora de sintonizar. Troca-se em `ui/tuning/spell_bar.dart`.

## M5 · complemento

- **A Mina dá minério e gema bruta.** Antes só dava sal e giz, e o GDD a descreve como fonte de minério. São 12 peças no ciclo de cada bioma: dois minérios de faixa 2, um de faixa 3 e uma gema do bioma. O par de minérios é o do grupo, o mesmo da escavação. O teste da Mina conferia o ciclo antigo e agora confere o novo. Troca-se em `home.json`, `works.mine`.
- **Duas receitas não podiam ser descobertas.** Erva com água pura abre três (Tônico de foco, Infusão verde e Bolinha de erva), e o Experimentar parava na primeira já conhecida. Agora ele segue procurando (`crafting/grimoire.dart`).

## M9

- **A curva de nível mudou.** A do GDD (60 × n^1,25) não batia com o ritmo que o próprio GDD pede: o 12 pede 6.490 de experiência, menos de uma semana a 35 minutos por dia, e o texto quer duas. A nova pede 18.240 até o 12, 43.470 até o 20 e 133.110 até o 40, e o ganho de cada atividade não mudou. Ela dá os dois primeiros níveis em 60 e 140 de experiência e depois cresce devagar (700 × n^0,55). Quem já joga mantém o nível: só muda quanto falta para o próximo. Dois testes conferiam os números antigos e agora conferem os novos. Troca-se em `balance.json`, `player_curve`. A tabela está em `docs/balanceamento.md`.
- **Mais Fendas: uma chance de 50% a cada bloco de uns 1,2 km, por quinzena.** Com a densidade anterior, quem anda 35 minutos por dia passava semanas sem ver uma. Troca-se em `fase3.json`, `points.rift`.
- **Alvo do mundo só vale se for alcançável a pé.** O teste de fuzz (10 mil células em Campinas e em São Paulo) cobre todos os geradores. O ponto fica no eixo da rua, como as Fagulhas desde a época 2, e o toque vale de longe o bastante para usar da calçada.
- **O Pó vira Essência na Destilaria, dez para um.** A Fenda pede Essência do tipo dela, e a Dracônica só vem de criatura que aparece em eclipse e chuva de meteoros: quem não pegasse uma ficava sem selar. O Pó, por outro lado, sobrava até o limite da Bolsa. Troca-se em `recipes.json`, `recipe.still.essence.*`.
- **A linha Raízes, a primeira do Xamã, passa a ajudar no dial.** Era quase toda de vínculo com moradores, e a escola ficava até 17% atrás das outras (o limite do pedido é 15%): o Tecnomante e o Selador têm bônus na sintonia desde o nível 3, o Xamã não, e erra mais. "Chão Conhecido" (era Exposição) dá 5% de tolerância, e "Pé no Barro" (era 3% com Terra), 6% de progresso. São os maiores degraus menores do jogo, para compensar a falta do bônus de escola. Três ajustes mais fracos foram medidos e desfeitos: Aura de 4 m, 2% de tolerância e chance de poupar o selo. No caminho, o simulador passou a usar a regra do jogo para o selo poupado, que ele ignorava. Troca-se em `fase3.json`, `lines`, `roots`.
- **Um pedido de localização por vez.** Se o app saía e voltava com o aviso de localização aberto, um segundo aviso aparecia por cima, e continuava lá depois de a permissão ser dada. O defeito já existia na 0.30.4 e pega a primeira abertura, então entrou na rc.1. `LocationAccessFlow` guarda o pedido aberto e devolve o mesmo.
- **Três testes do mapa deixaram de depender do relógio.** Com a máquina cheia, `city_renderer_test` falhou uma vez: o orçamento de tempo do quadro era de 1 s de relógio real, e um bloco ficou para o quadro seguinte, como manda a regra do jogo. O orçamento desses testes agora é infinito; nenhuma conferência mudou.
- **Falha ao gravar o save não derruba o jogo.** As gravações entram em fila; se o disco enche, o jogo avisa uma vez e tenta de novo. Troca-se em `game_session.dart`.
- **Relógio para trás ou fuso trocado não rendem o bônus do dia de novo** (`sameDay`, `progression.dart`).

## M10

- **Três sabores de build, e não dois:** `dono`, `amigos` (sem mapa) e `campinas` (sem debug, com o mapa de Campinas). O mesmo id e a mesma chave, para um instalar por cima do outro. A chave no código é `kOwnerBuild` (`core/features.dart`), e um comando `flutter build` sem sabor continua gerando a do dono.
- **Um arquivo de assinatura decide tudo:** a build dos amigos só baixa mapa pelo catálogo assinado com a chave de publicação. O endereço e a chave de teste entram por `--dart-define`, e o script de inspeção reprova um APK que não tenha os de produção.
- **O mapa só é baixado quando o jogador toca no botão**, com o tamanho escrito (uns 15 MB). Se cair no meio, continua de onde parou.
- **O catálogo aponta para a release `regioes-dev`**, que já existe e guarda exatamente esses arquivos. Assim o dono só precisa publicar o `regions.json`. Troca-se em `scripts/assinar_regioes.py`.
- **O backup automático do Android levava o lugar da casa e das obras.** Agora só vai uma cópia sem posição nenhuma (`save.nuvem.ksv`). Quem troca de aparelho recupera tudo e escolhe de novo o lugar da casa. Os testes do save contam essa quarta cópia, e o de "tudo corrompido" corrompe também ela. Troca-se em `ksv_save_store.dart` e `backup_rules.xml`.
- **O selo do modo fica nos amigos**, e diz GPS ou o motivo de não haver sinal. Só o simulador e a etiqueta DEBUG saíram. O toque dele passou a ter a altura da barra, e o teste das telas perdeu a exceção que o ignorava.
- **"Rua e privacidade" é uma tela dos Ajustes**, e o aviso de rua também aparece no pedido de localização. Troca-se em `ui/settings/privacy_screen.dart`.
