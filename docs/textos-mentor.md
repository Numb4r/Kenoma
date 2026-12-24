# Textos do mentor e do fórum

Para revisão. **A fonte é o JSON** (`app/assets/data/mentor.json` e `forum.json`): o app lê de lá. Este arquivo é gerado por `python3 scripts/mentor_md.py`; mude o texto no JSON, rode o script e o teste confere que os dois batem. Se preferir, edite aqui e me diga o que mudou que eu passo para o JSON.

## Tom do mentor

Um dos Que Escutam, o único que ficou em silêncio, falando pelo celular como se fosse um ocultista humano. Parece benevolente e pronto para ajudar, e nunca deixa de parecer suspeito. Responde perguntas com outras perguntas, faz pedidos que não fazem sentido na hora e sabe coisas que não deveria saber. Recusa dar um nome (nomes fazem barulho). Frases curtas, sem pressa, sem exclamação. No celular aparece como **Número desconhecido**.

## Chat: Número desconhecido

O tutorial sai uma mensagem de cada vez, depois de alguns segundos de jogo com o mapa aberto (o tempo é contado desde a mensagem anterior). Uma mensagem pode esperar um acontecimento do jogo.

| # | Id | Espera | Só depois de | Texto |
| --- | --- | --- | --- | --- |
| 1 | `m01` | 20 s | - | Boa noite. Você deixava o celular gravando estática, não era? Ele ainda está ouvindo. Posso ajudar a entender o que ele escuta. Posso? |
| 2 | `m02` | 25 s | - | Não me pergunte o nome. Nomes fazem barulho. Chame-me do que quiser, menos de um nome. |
| 3 | `m03` | 30 s | - | Veja o círculo em volta de você. É a sua Aura: até onde o aparelho enxerga através do Véu. Fagulhas e Ecos só respondem lá dentro. Por que será que tudo se aproxima quando você anda? |
| 4 | `m04` | 30 s | - | As Fagulhas entram sozinhas na Aura e viram pó de Essência. Os pontos de material você precisa tocar. Quanto de você cabe numa caixinha de giz, afinal? |
| 5 | `m05` | 35 s | - | Toque num Eco dentro da Aura e escolha um selo. Depois gire o dial até a sua onda violeta cobrir a dele. O sinal dele anda, e os Ecos mais fortes andam mais depressa. Você ouve quando ele vai mudar? |
| 6 | `m06` | 25 s | - | Alinhado, o progresso sobe. Solto, cai. Aqui não existe batalha, só escuta. Quem escuta com mais calma costuma ganhar. Você tem calma? |
| 7 | `m07` | 5 s | capture ≥ 1 | Você capturou? Não é bem capturar, é? É devolver o sinal a quem o perdeu. Guarde o Ectoplasma: tudo que se escuta deixa um resto. |
| 8 | `m08` | 40 s | - | Abra a Bancada, no celular. Um selo simples é giz e ectoplasma, nada mais. Com duas Essências você faz um selo reforçado. De onde você acha que vem o giz? |
| 9 | `m09` | 40 s | - | Um Eco que você já tem pode virar Essência: é a destilação. Parece cruel? A Essência não se perde, só muda de forma. Os que estão no seu Círculo não podem ser destilados, a menos que você os tire de lá. |
| 10 | `m10` | 40 s | - | Escolha até três criaturas para o seu Círculo. Cada uma melhora o seu mapa: Aura maior, coleta mais longe, Radar mais fundo. E um tipo forte facilita a sintonia contra o tipo que ele vence. Fogo vence quem mesmo? |
| 11 | `m11` | 40 s | - | Segure o dedo sobre um Eco dentro da Aura e o sinal dele fica preso por cinco minutos. Dá tempo de fazer outra coisa. Dá tempo de se arrepender. |
| 12 | `m12` | 40 s | - | Existe um fórum, o Limen. Pedem coisas pequenas todos os dias. Faça o que pedirem, ou não. Quem pede sempre sabe o que quer? |
| 13 | `m13` | 45 s | - | Por ora é só. Se o celular tremer sozinho, não atenda. Última pergunta: quem mais anda por aí com a mesma frequência que a sua? |
| 14 | `fusion_01` | 20 s | level_6 ≥ 1 | Seis. Você anda há tempo bastante para ouvir uma coisa nova. Cinco Ecos da mesma família, mais Essência do tipo deles, cabem num molde só. O que sai não é mais um Eco. Procure a Fusão na Bancada. |
| 15 | `fusion_02` | 40 s | - | Você escolhe quais cinco entram, e eles não voltam. Se algum estiver no Círculo, a vaga fica vazia. O que nasce guarda o nível médio deles e até dois traços: o Brilhante primeiro, depois as variantes. Quem vale mais para você, o Eco ou o que ele pode virar? |

## Falas do Familiar

O Familiar ainda não fala (GDD): ele se comunica por gestos, ícones e silêncios, então as falas são **gestos entre asteriscos**. Cada uma sai sozinha, uma vez, quando o acontecimento acontece, e aparece no chat com o nome FAMILIAR.

| # | Id | Quando | Texto |
| --- | --- | --- | --- |
| 1 | `f01` | variant_seen ≥ 1 | *O Familiar inclina o corpo para a cor nova do Eco e fica parado, como quem escuta. Um chiado curto sai dele. Parece dizer: tem o lugar dentro dele.* |
| 2 | `f02` | shiny_seen ≥ 1 | *O Familiar acende por um instante, violeta e depois quase branco, e dá três voltas ao seu redor sem tocar o chão. Depois fica quieto, olhando o brilho. Parece querer que você olhe também.* |
| 3 | `f03` | hidden_revealed ≥ 1 | *O Familiar arrepia o contorno quando o Radar varre. Aponta para onde nada estava e a estática fecha atrás do dedo dele. Parece dizer: eu já sabia que estava ali.* |
| 4 | `school_best_technomancer` | school_best_technomancer ≥ 1 | *O Familiar eriça uma antena fina quando o sinal firmou na sua mão. Aponta para ela, depois para você. Parece dizer: este foi o seu melhor.* |
| 5 | `school_best_shaman` | school_best_shaman ≥ 1 | *O Familiar se abaixa e fica imóvel, igual ao Eco que parou de fugir. Ergue uma folha pequena na sua direção. Parece dizer: este foi o seu melhor.* |
| 6 | `school_best_sealer` | school_best_sealer ≥ 1 | *O Familiar passa o contorno pelo traço que você deixou no ar, como quem confere uma costura. Parece dizer: este foi o seu melhor.* |
| 7 | `school_choose_technomancer` | school_chosen_technomancer ≥ 1 | *O Familiar pisca em ciano e o corpo dele ganha linhas retas, como um circuito. Uma antena sobe e capta algo que você não ouve.* |
| 8 | `school_choose_shaman` | school_chosen_shaman ≥ 1 | *O Familiar esquenta até ficar laranja e solta uma folha de dentro de si. Ela cheira a terra molhada, mesmo em cima do asfalto.* |
| 9 | `school_choose_sealer` | school_chosen_sealer ≥ 1 | *O Familiar fica ainda mais violeta e um fio de costura o atravessa de lado a lado. Ele parece satisfeito, como quem acha a própria família.* |
| 10 | `fusion_f01` | fusion ≥ 1 | *O Familiar encosta a testa na tela quando as costuras se fecham e fica assim, parado, até o Espírito respirar. Depois dá uma volta devagar em torno dele. Parece dizer: agora são um só.* |
| 11 | `floor_f01` | map_floor_seen ≥ 1 | *O Familiar estica o contorno até quase sumir e tateia o chão, sem achar rua nenhuma. Volta encolhido e olha para você. Parece dizer: aqui o Véu está fino demais para ler as ruas.* |

## Escola no nível 3

No nível 3, na primeira sessão em que os testes ainda não foram oferecidos (também em saves que já passaram do nível), o mentor manda o convite aos três testes, com um botão que abre os testes no Chat. Sai uma vez só. Depois de escolher, o mentor comenta e o Familiar reage (`school_choose_*`). O comentário do Familiar sobre o teste em que o jogador foi melhor (`school_best_*`) aparece na tela de escolha.

| Id | Quando | Botão | Texto |
| --- | --- | --- | --- |
| `school_tests` | nível ≥ 3 e testes ainda não oferecidos | `school_tests` | Você já anda pelo Véu sem tropeçar. Falta escolher o jeito de andar. Preparei três testes curtos, um de cada escola: sinal, calma e sigilo. Faça todos, na ordem que quiser, quantas vezes quiser. Eu não tenho preferência. Isso deveria te preocupar. |
| `school_after` | school_chosen ≥ 1 | - | Está feito. A escola agora te molda, e não volta tão fácil. Só bem mais tarde alguém fala em desfazer isso. Eu falaria, mas não agora. Faça valer. |
## Mensagens do mentor por acontecimento (ritual)

Saem sozinhas, uma vez cada, quando o acontecimento acontece, sem esperar a fila do tutorial (lista `event_messages` do JSON). `ritual_teach` sai ao chegar no nível do ritual (8); as dicas, na primeira vez que o jogador vê um Eco de ritual da família.

| Id | Quando | Texto |
| --- | --- | --- |
| `ritual_teach` (mentor) | ritual_unlocked ≥ 1 | Algumas coisas não respondem ao dial. Não ouvem sinal nenhum. Para elas existe o ritual: um círculo, materiais, a hora certa e alguém seu ao lado. Se errar, elas vão embora e o que você pôs se perde. Quem já se aproximou de algo que não escuta? |
| `ritual_hint_soot` (mentor) | ritual_seen_soot ≥ 1 | Aquela brasa que você viu não é um Eco. Kilnshade só se deixa chamar quando o dia já esfriou. O que arde precisa de alguém que o apague, não? |
| `ritual_hint_frond` (mentor) | ritual_seen_frond ≥ 1 | Rootseer não se mexe por sintonia. Ela escuta onde o chão ainda é verde. Quem queima o mato aprende a respeitá-lo. Você olhou o que cresce debaixo do concreto? |
| `ritual_hint_rill` (mentor) | ritual_seen_rill ≥ 1 | Wellmirror só se mostra quando a luz da noite está inteira. Água se espelha, mas a raiz bebe até o fundo. Você anda de noite? |
| `ritual_hint_hum` (mentor) | ritual_seen_hum ≥ 1 | Stormlamp não acende em noite limpa: ela espera a hora em que o céu inteiro pisca junto com o poste. Você sai de casa quando troveja? |
| `ritual_hint_glare` (mentor) | ritual_seen_glare ≥ 1 | Noonglass só pousa quando a sombra some debaixo dos pés e o sol pesa, ou quando a luz se abre em cores depois da chuva. Você já olhou para cima na hora em que ninguém olha? |
| `ritual_hint_shade` (mentor) | ritual_seen_shade ≥ 1 | Eaveshroud pede uma noite de céu tampado, sem estrela nenhuma, ou então o dia em que o sol escurece no meio. Você saberia dizer qual dos dois é mais escuro? |
| `ritual_hint_bit` (mentor) | ritual_seen_bit ≥ 1 | Staticroost não vem com tempo bom nem com tempo ruim: vem quando o ar chia e a tela do seu celular começa a falhar. Nessa hora você guarda o aparelho, ou fica olhando o chuvisco? |
| `ritual_hint_wisp` (mentor) | ritual_seen_wisp ≥ 1 | Vigilwick só se acende quando não dá para ver o fim da rua, ou na noite em que a neblina anda em fila. Você já parou para deixar alguém passar sem ver quem era? |
| `ritual_hint_clod` (mentor) | ritual_seen_clod ≥ 1 | Cairnhollow só abre quando a terra está com sede e o vento levanta o chão. Você reparou em que época a cidade fica com gosto de poeira? |
| `ritual_hint_sprig` (mentor) | ritual_seen_sprig ≥ 1 | Duskwreath tem duas chaves, e as duas viram juntas: o sol encostando no horizonte e a lua subindo inteira do outro lado. Quantas tardes dessas você acha que cabem num mês? |
| `ritual_hint_wyrm` (mentor) | ritual_seen_wyrm ≥ 1 | Cratercoil não sobe por qualquer céu: só quando o sol se apaga de dia, ou quando a noite risca pedra caindo. O que caiu uma vez gosta de ver cair de novo, não? |
| `ritual_hint_rust` (mentor) | ritual_seen_rust ≥ 1 | Gatewarden só se deixa chamar quando o ar da cidade fica grosso e cinzento, com gosto de ferro. Você já reparou no portão que amanhece aberto depois de um dia assim? |
| `major_hint_soot` (mentor) | major_seen_soot ≥ 1 | Aquilo é Slagthroat: a tampa do bueiro com três pescoços, e o fogo pingando das bocas. O dial não a segura, só um ritual. Ou você a faz: três Cinderkin fundidos, com um Kilnshade de oferenda. Você daria o forno para ter o incêndio? |
| `major_hint_frond` (mentor) | major_seen_frond ≥ 1 | Slabwhorl é a calçada inteira de pé, rachada em caracol. Não se sintoniza uma calçada: prende-se por ritual, ou se funde de três Thicketkin com uma Rootseer entregue em oferenda. Você entregaria quem ficou olhando? |
| `major_hint_rill` (mentor) | major_seen_rill ≥ 1 | Gutterjaw: a boca é a boca de lobo, e os olhos ficam atrás da grade. Só o ritual o prende. O outro caminho é a fusão, três Brookkin e um Wellmirror de oferenda. Você devolveria a lua ao poço? |
| `major_hint_hum` (mentor) | major_seen_hum ≥ 1 | Pylonward é o poste do bairro com uma boca aberta no transformador. Sintonia nenhuma a alcança: é ritual, ou a fusão de três Coilkin com uma Stormlamp em oferenda. Você apagaria uma lâmpada para acender a rua inteira? |
| `major_hint_clod` (mentor) | major_seen_clod ≥ 1 | Rubblebrood é uma bola de entulho que não abre, com três cabeças saindo por onde não há porta. O dial escorrega nela. Prende-se por ritual, ou se funde de três Bouldkin com um Cairnhollow de oferenda. O que você faz com uma coisa que não abre? |
| `major_hint_rust` (mentor) | major_seen_rust ≥ 1 | Hingeback: as asas são as duas folhas de um portão, e quem o segura são vergalhões que saem do chão. Só se prende por ritual. Ou por fusão, três Gratekin e um Gatewarden em oferenda. Você abriria mão do porteiro para ter o portão? |
| `major_hint_glare` (mentor) | major_seen_glare ≥ 1 | Hourpane tem três vidraças, e cada uma guarda uma hora do céu. Não há frequência que sirva às três: é ritual, ou a fusão de três Prismkin com um Noonglass de oferenda. Em qual das três horas você pretende chegar? |
| `major_hint_shade` (mentor) | major_seen_shade ≥ 1 | Awninghang é a marquise inteira: o corpo pendurado embaixo, a sombra pousada em cima. A sintonia pega um dos dois, nunca os dois. Prende-se por ritual, ou se funde de três Shadekin com um Eaveshroud de oferenda. Qual dos dois você acha que manda? |
| `major_hint_wisp` (mentor) | major_seen_wisp ≥ 1 | Tallowshrine é um velário que ficou de pé, com a chama queimando para baixo. Não se sintoniza: chama-se por ritual, ou se funde de três Hollowkin com uma Vigilwick em oferenda. Você apagaria a vela de quem ainda não chegou? |
| `major_hint_bit` (mentor) | major_seen_bit ≥ 1 | Lagflock parece um bando e é um pombo só, com três atrasos dele atrás. O dial acerta sempre a cópia errada. Só se prende por ritual, ou pela fusão de três Glitchkin com um Staticroost de oferenda. Você saberia dizer qual deles é o de agora? |
| `major_hint_sprig` (mentor) | major_seen_sprig ≥ 1 | Clamorwing é um bando que virou um corpo só, com quatro cabeças gritando. Não há dial que acompanhe quatro vozes. Prende-se por ritual, ou se funde de três Fairkin com uma Duskwreath em oferenda. Você daria a que ficou calada para ter as que gritam? |
| `major_hint_wyrm` (mentor) | major_seen_wyrm ≥ 1 | Roadbreach nada no asfalto como peixe em rio e não abre buraco. Não se sintoniza o que está debaixo da rua: é ritual, ou a fusão de três Wyrmkin com um Cratercoil de oferenda. Você tiraria do buraco o único que ficou esperando? |
| `archetype_hint_soot` (mentor) | archetype_seen_soot ≥ 1 | Você viu Darkhearth: a brasa que escurece o que está perto. Não procure selo nem círculo para isso. Ainda não existe o que o prenda. Guarde o que viu; você se lembra de que cor era o escuro? |
| `archetype_hint_frond` (mentor) | archetype_seen_frond ≥ 1 | Aquela fronde de pedra é Eldfrond, a primeira, de que as outras são cópia. Ninguém a prende, nem eu, nem os cadernos: ainda não há como. Você reparou que ela era mais pesada em cima e não caiu? |
| `archetype_hint_rill` (mentor) | archetype_seen_rill ≥ 1 | Undersky. O céu que você viu na boca dele não é o nosso: o nosso tem uma lua só. Não há ritual que o segure, por enquanto. Anote o que viu. Você contou as luas? |
| `archetype_hint_hum` (mentor) | archetype_seen_hum ≥ 1 | Levinmaw: a boca de onde o raio sai. Você viu, e isso já é raro. Prender é outra conversa, e ela ainda não começou: não existe selo nem círculo para aquilo. Você olhou para dentro do túnel, ou desviou? |
| `archetype_hint_clod` (mentor) | archetype_seen_clod ≥ 1 | Gritglass. O cascalho caía de lado, não foi? Para dentro dele. Não tente o dial nem o giz: ainda não há como prender o que não tem chão. O Bestiário guarda que você viu, e por ora isso basta. |
| `archetype_hint_rust` (mentor) | archetype_seen_rust ≥ 1 | Aquela jaula alta é Stiltcage. Está vazia e não está aberta. Ninguém sabe prender uma coisa que já é a prisão, pelo menos ainda não. Você viu se alguma pata encostava no chão? |
| `archetype_hint_glare` (mentor) | archetype_seen_glare ≥ 1 | Sunshatter: os cacos não se tocam e a forma fica. Não há selo que junte o que não quer ser juntado, e ritual também não. Por enquanto só se vê. Você conseguiu olhar sem fechar os olhos? |
| `archetype_hint_shade` (mentor) | archetype_seen_shade ≥ 1 | Você viu Gloamhusk, pendurado na própria sombra. Para prender, seria preciso saber qual dos dois segura o outro, e isso ninguém sabe ainda. Fica o registro. A sombra olhou para você? |
| `archetype_hint_wisp` (mentor) | archetype_seen_wisp ≥ 1 | Aquela roda é Waxhalo: a procissão que não chega porque anda em volta. Não se prende, ainda não; não há círculo que caiba em volta de outro círculo. Você viu para onde as chamas apontavam? |
| `archetype_hint_bit` (mentor) | archetype_seen_bit ≥ 1 | Tearframe. Você viu um pombo em três lugares e mais um dentro do peito, e todos eram o mesmo. O dial não tem onde parar, e o ritual também não: ainda não há como prendê-lo. Qual das fatias você viu primeiro? |
| `archetype_hint_sprig` (mentor) | archetype_seen_sprig ≥ 1 | Shriekwreath: seis bicos abertos e nenhum corpo no meio do anel. Não há como prender isso ainda, e desconfio de quem diz que sabe. Fica o que você viu. Você ouviu alguma coisa, ou só achou que ouviu? |
| `archetype_hint_wyrm` (mentor) | archetype_seen_wyrm ≥ 1 | Scalecorona. Uma coroa em volta de nada: um eclipse sem sol nem lua. Você viu, e pouca gente viu. Prender, ninguém prende ainda; nem selo, nem ritual. Você notou que as brasas caíam para dentro? |
| `ritual_first` (Familiar) | ritual_done ≥ 1 | *O Familiar anda uma vez em volta do desenho que se fechou, devagar, como quem confere uma costura. Depois se senta no centro, onde a criatura estava. Parece dizer: ainda está quente.* |
| `radar_gift` (mentor) | level_5 ≥ 1 | Cinco. Você já ouve o que está perto. Deixei uma coisa no seu celular: o Radar. Um pulso, e o que está longe responde, por dois minutos, na beira da tela. Depois some. Você acha que só você ouve o pulso? |
| `page_components` (mentor) | refine ≥ 3 | Você anda deixando giz ao relento. Eu vi. O que se refina sozinho ainda é pouco: junto, e com Essência, vira outra coisa. Deixei uma página no seu grimório. A Bancada de casa sabe o resto. Você sabe o que está montando? |
| `page_moon` (mentor) | craft_tut_done ≥ 1 | Uma garrafa cheia. Bonito. A lua também cabe num frasco, se o vidro for escuro e a noite for inteira. Cada fase guarda uma coisa diferente, e nenhuma delas é luz. Mandei a página. O que você acha que a lua nova esconde? |
| `page_seasons` (mentor) | component ≥ 5 | A cidade troca de pele quatro vezes por ano e quase ninguém repara. Há coisas que só se fazem numa estação, e elas esperam um ano inteiro por quem perdeu a hora. Deixei a página das estações. Em que estação você está, mesmo? |
| `page_gear` (mentor) | level_8 ≥ 1 | Bolsa cheia. Acontece com quem pega tudo o que brilha. Dá para costurar uma maior, e um cinto, e mais do que isso. A página já está no grimório. Quanto de cidade você pretende carregar? |
| `page_vehicle_light` (mentor) | level_6 ≥ 1 | Vi você passar depressa. O Véu não gosta de pressa, mas gosta de quem passa bem. Deixei uma página no grimório: nela cabem duas rodas e também quatro, menores. Não levam a lugar nenhum que os seus pés não levem. Então para que servem? |
| `page_vehicle_cart` (mentor) | level_11 ≥ 1 | Há ruas que passam por você, e não o contrário. Para elas existe uma carroça. Nada a puxa, e é melhor não perguntar o quê. A página está no grimório. Ela não rende nada, só te mostra. Quem você quer que te veja passando? |
| `craft_tut_start` (mentor) | craft_tut_start ≥ 1 | Caco de vidro. Todo mundo desvia. Dois desses, refundidos, voltam a ser garrafa, e garrafa guarda o que cai do céu. Faça uma na Bancada. O que você guardaria, se desse para guardar o tempo? |
| `craft_tut_bottle` (mentor) | craft_tut_bottle ≥ 1 | Uma garrafa vazia. Na bolsa ela só ocupa lugar. Abra a Bolsa, na aba Condições, e ponha a garrafa no cinto. Vazio também se carrega, não? |
| `craft_tut_belt` (mentor) | craft_tut_belt ≥ 1 | Agora ela anda com você. Quando chover, enche sozinha, no seu passo. Se o céu demorar, plante a garrafa no chão e volte depois: ela espera melhor do que você. Você sabe esperar? |
| `craft_tut_fill` (mentor) | craft_tut_fill ≥ 1 | Pronto. O céu faz o resto. Água que não tocou o chão ainda lembra de onde veio, e a Bancada sabe a diferença. Quando a garrafa estiver cheia, faça uma receita com essa água. O que você acha que a chuva sabe? |
| `craft_tut_done` (mentor) | craft_tut_done ≥ 1 | Feito. Você pegou uma coisa do céu e fez outra com as mãos. Há mais para guardar: neve, fumaça, a lua, cada uma no seu vidro. A cidade chove para todo mundo. Quem mais você acha que está guardando? |
| `page_home` (mentor) | level_10 ≥ 1 | Dez. Você anda guardando criatura no bolso e material na meia. Chega. Escolha um lugar e chame de casa: o celular já sabe como. Lá, quem você prendeu trabalha enquanto você dorme, e o que você juntou tem onde ficar. Deixei a página dos móveis no grimório. Só não me conte onde é. Você contaria para quem? |
| `home_set` (mentor) | home_set ≥ 1 | Então é aí. Eu não vejo onde, e prefiro assim: o Véu marca essa porta só para você. Ponha alguém para trabalhar antes de dormir. E não se apegue pouco à parede, que mudar leva trinta dias. Quem você vai deixar tomando conta? |
| `page_works` (mentor) | level_15 ≥ 1 | Quinze. Até aqui você só pegou o que a cidade deixou cair. Agora deixe alguma coisa nela: monte um kit na Bancada e plante numa praça. Leva um dia para firmar, e só você vai ver. Isso te basta? |
| `instrument_gift` (mentor) | level_4 ≥ 1 | Quatro. Deixei um barro oco no seu celular, com cinco furos. É mais velho que a rua. Duas canções eu ensino: a da Calma segura o Eco quando a sintonia falha, a do Despertar acorda os Ocultos por perto. As outras a cidade ensina, e a chuva é boa professora. Você sabe ouvir uma coisa até decorar? |
| `dig_teach` (mentor) | level_6 ≥ 1 | Você pisa em mais coisa do que recolhe. Debaixo da calçada tem osso, metal e umas pedras com desenho de antes de haver bicho. Mandei a receita de um detector: ele treme mais depressa quanto mais perto você passa. A pá abre rápido e quebra; o pincel demora e não quebra. Com qual dos dois você costuma mexer nas coisas? |
| `resident_teach` (mentor) | level_8 ≥ 1 | Nem tudo anda. Alguns moram: no mesmo muro, na mesma árvore, todo dia. Esses não querem selo. Leve uma oferenda feita na Bancada, uma por dia, cinco dias. Levar cinco de uma vez não adianta. No fim, quem escolhe não é você. Você já foi escolhido por alguma coisa? |
| `gadget_combine` (mentor) | level_10 ≥ 1 | Fone num bolso, lanterna no outro, e você só tem duas mãos. Na Oficina, dois aparelhos viram um, e o que cada um fazia continua lá dentro. Comece pelo fone e pela lanterna. Depois há um terceiro, que eu não vou descrever. O que você prefere: ver, ouvir, ou não precisar escolher? |

## Falas de desbloqueio do celular

Quando um app novo do celular se forma (o nível do Conjurador liberou), o Familiar comenta num balão dentro do celular. Os apps de nível 1 já vêm abertos e não têm fala.

| App | Texto |
| --- | --- |
| `veil` | *O Familiar encosta no ícone novo e recua meio passo, com o contorno arrepiado. Depois volta e fica na frente dele. Parece dizer: tem um rasgo por perto, e eu vou junto.* |
| `build` | *O Familiar puxa três fios do ícone novo e segura um só, olhando para você. Parece dizer: escolhe um, que os outros esperam.* |
| `grimoire` | *O Familiar vira o ícone novo como quem vira página, molhando a ponta do contorno. Faltam folhas. Parece dizer: o resto está espalhado por aí.* |
| `school` | *O Familiar entra no ícone novo e sai de lá medindo você de cima a baixo, como alfaiate. Parece dizer: agora dá para fazer um do nosso jeito.* |
| `fishing` | *O Familiar pendura a ponta do contorno no ícone novo e fica olhando para baixo, quieto, por muito tempo. Parece dizer: espera, que morde.* |
| `instrument` | *O Familiar sopra o ícone novo e nenhum som sai. Tenta de novo, com o contorno todo, e sai uma nota torta. Parece dizer: agora você.* |
| `dig` | *O Familiar encosta o ouvido no ícone novo e bate no chão com a ponta do contorno, três vezes. Parece dizer: tem coisa embaixo.* |
| `radar` | *O Familiar encosta no ícone novo e uma onda fraca sai dele, em círculo. Parece dizer: agora eu alcanço mais longe.* |
| `bench` | *O Familiar rodeia o ícone novo e solta um estalo seco, como giz riscando pedra. Parece dizer: aqui se faz coisa.* |
| `chat` | *O Familiar vira o rosto para o ícone novo e fica imóvel. A tela pisca uma vez, sem som. Parece dizer: alguém está do outro lado.* |
| `forum` | *O Familiar espia o ícone novo por cima do seu ombro e bate de leve na tela, duas vezes. Parece dizer: tem gente pedindo.* |
| `home` | *O Familiar entra no ícone novo, dá duas voltas e se deita lá dentro. Parece dizer: aqui eu fico.* |
| `expeditions` | *O Familiar puxa a ponta do ícone novo como quem puxa uma linha comprida, e solta. A linha vai sozinha rua afora. Parece dizer: alguém podia ir na frente.* |
| `works` | *O Familiar finca o contorno no ícone novo, como uma estaca, e olha em volta medindo a rua. Parece dizer: aqui cabe uma coisa nossa.* |

## Fusão (nível 6)

O mentor ensina a fusão quando o Conjurador chega ao nível 6 (evento `level_6`): cinco Ecos da mesma família mais Essência do tipo viram o Espírito da família. O Familiar comenta a primeira fusão. Estas são as falas, também listadas nas tabelas acima.

| Id | Quando | Texto |
| --- | --- | --- |
| `fusion_01` | level_6 ≥ 1 | Seis. Você anda há tempo bastante para ouvir uma coisa nova. Cinco Ecos da mesma família, mais Essência do tipo deles, cabem num molde só. O que sai não é mais um Eco. Procure a Fusão na Bancada. |
| `fusion_02` | depois da anterior | Você escolhe quais cinco entram, e eles não voltam. Se algum estiver no Círculo, a vaga fica vazia. O que nasce guarda o nível médio deles e até dois traços: o Brilhante primeiro, depois as variantes. Quem vale mais para você, o Eco ou o que ele pode virar? |
| `fusion_f01` | fusion ≥ 1 | *O Familiar encosta a testa na tela quando as costuras se fecham e fica assim, parado, até o Espírito respirar. Depois dá uma volta devagar em torno dele. Parece dizer: agora são um só.* |

## Rádio do Véu

Falas curtas, em rodízio, no painel do Modo Viagem em moto, carro e ônibus, para quem vai de passageiro. Quem dirige não ouve o rádio. As falas do Familiar continuam sendo gestos.

| Id | Quem | Texto |
| --- | --- | --- |
| `radio_01` | mentor | A cidade passa mais depressa que o Véu. Quem acompanha quem? |
| `radio_02` | mentor | Não olhe para mim. Olhe pela janela. Alguém acenou de volta? |
| `radio_03` | Familiar | *O Familiar encosta o contorno no vidro e deixa um chiado baixo, igual ao do motor.* |
| `radio_04` | mentor | Tem um sinal andando na mesma velocidade que você. Faz tempo. Isso te incomoda? |
| `radio_05` | mentor | Eu guardo o que passar perto. Você só precisa chegar. Consegue não fazer nada? |
| `radio_06` | Familiar | *O Familiar conta alguma coisa nos postes, um a um, e perde a conta de propósito.* |
| `radio_07` | mentor | As ruas têm mão e contramão. O Véu não. Para onde você acha que está indo? |
| `radio_08` | mentor | Este chiado é o trânsito ou sou eu? Você já sabe a resposta. |
| `radio_09` | Familiar | *O Familiar dorme de um olho só. O outro acompanha um carro que não está ali.* |
| `radio_10` | mentor | Falta pouco, ou falta tudo. Depende de quem pergunta. Quem está perguntando? |
| `radio_11` | mentor | Você está sendo levado. Pouca gente admite isso. Dá para descansar os olhos um pouco? |
| `radio_12` | Familiar | *O Familiar acompanha os fios de poste subindo e descendo na janela, e o contorno dele sobe e desce junto.* |
| `radio_13` | mentor | Deixe o aparelho no colo. O que passar perto fica marcado, e ninguém precisa tocar em nada. Você confia em quem marca? |
| `radio_14` | mentor | O motor cobre quase tudo. Quase. O que sobra é a cidade, ou é o que tem embaixo dela? |
| `radio_15` | Familiar | *O Familiar se enrola no seu colo e chia baixinho numa nota só, a mesma do pneu no asfalto.* |
| `radio_16` | mentor | Uma Fenda ficou para trás agora há pouco. Eu anotei. Nesta velocidade tudo fica para trás, não fica? |

## Mensagens com números (Patrulha e passos)

Saem pelo código, quantas vezes for preciso (lista `direct` do JSON). O resumo da Patrulha sai quando ela termina (ou quando o app abre e vê que ela acabou), com `{min}` (minutos), `{sparks}` (Fagulhas), `{materials}` (materiais) e `{marks}` (Ecos marcados). Os marcos de passos saem uma vez por dia local, ao passar de 5 mil e de 10 mil passos.

| Id | Quem | Texto |
| --- | --- | --- |
| `patrol_summary` | mentor | Patrulha encerrada. Tempo: {min} min. Fagulhas: {sparks}. Materiais: {materials}. Ecos presos ao seu sinal: {marks}. A cidade nem percebeu. Ou percebeu e ficou quieta? |
| `steps_5k` | Familiar | *O Familiar bate no chão cinco vezes com a ponta do contorno e encosta no seu tornozelo. Parece dizer: cinco mil passos hoje, e o chão lembra de cada um.* |
| `steps_10k` | Familiar | *O Familiar se deita atravessado no caminho e só levanta quando você para também. Dez mil passos. Parece dizer: chega por hoje, ou ainda não?* |
| `craft_tut_gift` | mentor | Você abriu o cinto e não tinha o que pôr nele. Deixei uma garrafa na sua bolsa. Não agradeça, é só vidro. As próximas você faz: dois Cacos de vidro, na Bancada. O que você pretende guardar nela? |

## Fórum Limen: pedidos diários

Três pedidos por dia, sorteados por `hash(seed, época, data, slot)`. O texto tem `{n}` (a meta), `{tipo}` (Fogo, Planta, Água ou qualquer tipo) e `{item}` (giz, ervas, água pura). Usuários: `vesper`, `static_saint`, `mapmaker`, `null_hypothesis`, `candlewick`, `wren_`.

### `walk` · explorar · mapmaker
Conta o evento `walk_m`, meta de 500 a 1500 (cresce com o nível). Recompensa: 150 XP e 1× `item.chalk`.

- alguém consegue andar uns {n} m por aí hoje? preciso saber se o sinal muda de um quarteirão para o outro.
- mapa novo pela metade. quem sai de casa hoje e anda {n} m me ajuda a conferir as bordas.

### `sparks` · coletar · static_saint
Conta o evento `spark`, meta de 5 a 12 (cresce com o nível). Recompensa: 150 XP e 1× `item.dust.fire`.

- preciso de {n:fagulha} de {tipo}. pago bem, e não, não vou dizer para quê.
- {n:fagulha} de {tipo} até o fim do dia. o que sobrar eu devolvo.

### `materials` · coletar · candlewick
Conta o evento `material`, meta de 2 a 5 (cresce com o nível). Recompensa: 150 XP e 1× `item.ectoplasm`.

- preciso de {n} de {item}, do tipo que se colhe andando e não do que se compra. alguém?
- quem traz {n} de {item}? é para uma vela, e a vela não pergunta de onde veio.

### `hunt` · cacar · wren_
Conta o evento `capture`, meta de 1 a 3 (cresce com o nível). Recompensa: 180 XP e 1× `item.seal.simple`.

- quero ver {n:sintonia} com um Eco de {tipo} hoje. alguém topa e conta como foi?
- apostei com o meu Familiar que ninguém aqui sela {n:Eco} de {tipo} antes de escurecer.

### `craft_seal` · casa · vesper
Conta o evento `craft`, meta de 1 a 2 (cresce com o nível). Recompensa: 150 XP e 1× `item.chalk`, 1× `item.ectoplasm`.

- se estiver chovendo: fabriquem {n:selo simples|selos simples} e me digam se o giz risca diferente.
- dia de ficar em casa? então faça {n:selo simples|selos simples}. ninguém precisa sair para isso.

### `craft_tonic` · casa · null_hypothesis
Conta o evento `craft`, meta de 1 a 1 (cresce com o nível). Recompensa: 150 XP e 1× `item.herbs`.

- alguém faz {n:tônico de foco} e me diz se o tempo extra é placebo? eu acho que é só placebo.
- pedido de cético: {n:tônico de foco}, e um relato honesto sobre os 5 segundos a mais.

### `distill` · casa · candlewick
Conta o evento `distill`, meta de 1 a 1 (cresce com o nível). Recompensa: 160 XP e 1× `item.dust.plant`.

- pergunta moral, sem resposta certa: destilar {n:Eco} que não está no Círculo. como foi?
- destilem {n:Eco} e contem o que sentiram. eu sei o que penso, quero saber o que vocês pensam.

## Os quatro atos (1.0)

Saem no Chat uma de cada vez, com 45 s entre elas, depois do tutorial. `{aklo}` vira os glifos do alfabeto da família na tela.

| Id | Quem | Quando | Texto |
| --- | --- | --- | --- |
| `act1_m_night` | mentor | nível 2 | Dois. Naquela noite a estática respondeu, lembra? Você não era o único gravando. A cidade rachou em vários lugares ao mesmo tempo e quase ninguém ouviu. Por que você acha que ouviu? |
| `act1_f_static` | Familiar | nível 2 | *O Familiar se arrepia inteiro quando o número desconhecido escreve. Um chiado seco sai dele e a tela treme junto. Fica entre você e o aparelho até a mensagem acabar. Parece dizer: esse eu já ouvi.* |
| `act1_m_companion` | mentor | nível 3 | Aquilo que anda com você não gosta de mim. Reparou no chiado quando eu escrevo? Ele caiu na mesma noite que as outras coisas. Só não veio do mesmo lugar. Você já perguntou a ele de onde? |
| `act1_f_awake` | Familiar | nível 3 | *O Familiar olha os postes, os fios, as janelas acesas, um por um, como quem acorda em casa alheia. Encosta no seu pulso e sente a batida. Parece dizer: eu fechei os olhos agora mesmo.* |
| `act1_f_soft_step` | Familiar | nível 5 | *O Familiar anda na sua frente pisando só na borda do pé e olha para trás. Um pardal no fio não se mexe quando ele passa. Voa quando você passa. Parece dizer: de novo, mais leve.* |
| `act1_m_marks` | mentor | nível 7 | Pergunte em casa se você chorou ao nascer. E esse zumbido no ouvido, é desde quando? Não responda para mim. Eu só queria saber se você já tinha reparado. Tinha? |
| `act1_f_distill` | Familiar | nível 7 | *O Familiar vira de costas quando o Eco vira Essência e fica olhando a parede até acabar. Depois recolhe uma gota que caiu fora e guarda dentro de si. Parece dizer: essa não.* |
| `act1_f_circle_hand` | Familiar | ritual_done ≥ 2 | *O Familiar apaga um risco torto do seu círculo e refaz, com a firmeza de quem já fez muitos. Olha o próprio traço, surpreso. Parece dizer: eu sabia fazer isso.* |
| `act1_m_rifts` | mentor | nível 9 | Chamam de Fendas. Abriram todas na mesma hora, e desde então vaza. O que você prende no dial é o que vazou. No fórum ninguém pergunta do que aquilo é pedaço. Você pergunta? |
| `act1_f_sky` | Familiar | nível 9 | *O Familiar para na calçada e ergue o contorno para o céu, contando alguma coisa lá em cima. Conta até onde consegue e recomeça. Abaixa devagar. Parece dizer: estavam todos lá.* |
| `act2_m_memory` | mentor | fusion ≥ 2 | Você viu, na hora em que as costuras fecharam? Um lugar alto. Um rosto que não era rosto. Não foi sonho seu. Foi lembrança dele, de quando era maior e não cabia no seu bolso. De quem você acha que era a lembrança? |
| `act2_f_memory` | Familiar | fusion ≥ 2 | *O Familiar recua quando o Espírito abre os olhos. Por um instante o contorno dele toma outra forma: alguém de joelhos, de cabeça baixa. Volta ao normal. Parece dizer: eu conheci o dono disso.* |
| `act2_m_shloshim` | mentor | fusion ≥ 3 | Shloshim. É o nome certo, e quer dizer trinta dias de luto. No fórum dizem The Thirty, que dói menos. Eram trinta. Vinte e nove desceram na noite das Fendas para fechar o que rachou, e se partiram na travessia. O que vaza é o que sobrou deles. O que você anda juntando? |
| `act2_m_count` | mentor | nível 12 | Trinta deuses, vinte e nove quedas. Você fez a conta? Um deles já não estava lá para descer. Faz muito tempo. Não deixou pedaço que se junte. O que você acha que ele deixou? |
| `act2_f_first_word` | Familiar | nível 12 | *O número desconhecido escreve e o Familiar chia, como sempre. Desta vez o chiado afina, ganha borda e vira voz:* Quieto. |
| `act2_m_distill` | mentor | nível 13 | O seu companheiro vira o rosto quando você destila. Reparou? Ele conheceu os donos desses pedaços, antes. Eu não acho errado o que você faz. Mas eu não acho nada errado. Isso te tranquiliza? |
| `act2_m_circles` | mentor | ritual_done ≥ 5 | Cinco círculos fechados. O dial pede escuta. O ritual pede outra coisa: ficar quieto na hora certa. É um ofício, e é mais velho do que me agrada. Com quem você aprendeu a ficar quieto? |
| `act2_f_cat` | Familiar | nível 14 | *Um gato atravessa a calçada rente ao seu pé e não vira a cabeça. O Familiar olha o gato, olha você, e o contorno dele estufa.* Leve. |
| `act2_f_mold` | Familiar | nível 17 | *O Familiar segura o molde da Fusão antes de você fechar. Não impede. Só segura um instante, de cabeça baixa, falando para dentro do molde, e solta.* Licença. |
| `act2_m_grimoire` | mentor | nível 19 | Uma coisa se acoplou ao seu aparelho e eu não mandei. Um caderno mais velho que o seu grimório de receitas, escrito por muitas mãos com a mesma letra torta. Passou gerações perdido e veio sozinho. Eu não toco nele. Você notou que eu não toco? |
| `act2_f_handwriting` | Familiar | nível 19 | *O Familiar encosta no caderno velho que se acoplou ao celular e fica imóvel. Acompanha uma linha com a ponta do contorno, curva por curva, sem errar nenhuma.* Nossa. |
| `act2_m_two_hands` | mentor | nível 20 | Vinte. O seu aparelho ganha uma função a cada degrau. Eu deixei algumas. O caderno deixou outras. Sobram umas que nenhum de nós dois assina. Quando aparecer uma nova, pergunte de quem veio. O seu companheiro conhece uma das letras. E a outra? |
| `act2_m_seam` | mentor | nível 20 | Agora o aparelho deixa você chegar perto o bastante de uma Fenda para fechar. Selar é costurar. Costure com cuidado e não me pergunte quanto dura. Você prefere saber, ou prefere costurar? |
| `act2_m_quiet_street` | mentor | rift_sealed ≥ 1 | Fechou. Ouviu como a rua ficou mais quieta? Guarde esse silêncio. Houve um tempo em que a cidade inteira soava assim. Quem você acha que sentia falta do barulho? |
| `act2_f_rift_closed` | Familiar | rift_sealed ≥ 1 | *O Familiar passa o contorno pela Fenda fechada, de ponta a ponta, como quem alisa um lençol sobre alguém. Deixa a mão ali.* Dorme. |
| `act3_m_whole` | mentor | fusion_major ≥ 1 | Uma Entidade inteira. Você juntou do jeito certo o que caiu partido. Há outros tentando juntar, do jeito errado, e são maiores que você. Chegaram tarde naquela noite e não acharam mais ninguém. O que faz um guarda sem ter o que guardar? |
| `act3_f_bow` | Familiar | fusion_major ≥ 1 | *O Familiar se curva diante da Entidade inteira até o contorno tocar o chão, e demora a levantar.* Assim... eu ficava. Sem falar. Eles não... gostavam de voz. |
| `act3_m_sovereigns` | mentor | nível 21 | Vinte e um. Cada deus tinha um arauto. Menores, mais densos, atravessaram inteiros. Chamam de Soberanos. Cada um se aninhou numa Fenda e tenta refazer ali a casa que perdeu. Por isso a rua muda em volta. Você entraria na casa de alguém em luto? |
| `act3_f_nest` | Familiar | nível 21 | *O Familiar olha a rua em volta da Fenda, a calçada virando outra coisa.* Ele faz... casa. Casa de quem... não volta. |
| `act3_m_inside` | mentor | incursion_done ≥ 1 | Você esteve do lado de dentro. Lá não tem som, reparou? Não é parede. É uma ausência, e foi feita de alguém. Não pergunte o nome. Foi raspado antes de existir esta cidade. O que sobra de alguém sem o nome? |
| `act3_f_inside` | Familiar | incursion_done ≥ 1 | *Dentro do Véu o Familiar encosta a palma no vazio, e o vazio cede como pele. Ele tira a mão depressa e a esconde.* Aqui é... ele. |
| `act3_m_contained` | mentor | sovereign_first ≥ 1 | Contido. Não morto: essas coisas não morrem junto com quem as mandava. Ele procurava os pedaços do próprio deus, e você tinha vários no bolso. Você notou para onde ele olhava? |
| `act3_f_late` | Familiar | sovereign_first ≥ 1 | *O Familiar para diante do Soberano contido e baixa o contorno, sem raiva.* Chegou tarde... Eu também. Não tinha... mais ninguém. |
| `act3_m_missing` | mentor | nível 23 | O Limen está mais vazio. Você contou quem falta? Não fui eu. Digo porque você ia perguntar, e porque é verdade. Isso não quer dizer que eu não saiba onde estão. Você quer mesmo saber? |
| `act3_f_other_familiar` | Familiar | nível 23 | *Tem outro Familiar parado na esquina, sozinho, virado para a rua vazia. O seu vai até ele e fica ao lado, sem encostar.* Não tem... ninguém dentro. Espera... assim mesmo. |
| `act3_m_watched` | mentor | nível 25 | Vire a tela para baixo quando for dormir. Não adianta, mas vire. Cada função nova do aparelho é uma fresta, e fresta serve para os dois lados. Você achava que só você olhava por ela? |
| `act3_f_two_piles` | Familiar | nível 25 | *O Familiar separa os ícones do celular em dois montes com a ponta do contorno. Aponta um.* Esse... nossa letra. *Aponta o outro e chia.* Esse... olha de volta. |
| `act3_m_silence` | mentor | nível 27 | Tenho escrito menos. Você notou, ou só agora? Falar faz barulho, e tem quem preste atenção em barulho. Se eu ficar calado por muito tempo, não me chame. Você consegue não chamar? |
| `act3_m_lower_three` | mentor | sovereign_first ≥ 3 | Três contidos. Eram os de baixo, os que moravam perto de vocês. Os de cima são mais velhos que a ideia de rua. Um é feito de sussurro e mora em tela. Outro foi o primeiro a cair e nunca se levantou. Você ainda acha que está caçando? |
| `act3_f_listening` | Familiar | nível 28 | *O número desconhecido passa dias calado e o Familiar chia assim mesmo, virado para o aparelho apagado.* Ele ouve... calado. É o pior... jeito de ouvir. |
| `act4_m_old_ages` | mentor | nível 30 | Trinta. Os nove de cima eram as Eras Antigas. Lá ficavam os deuses que já eram velhos quando os outros nasceram. Os arautos deles estão acordando agora, na sua cidade. Você quer que eu diga o que os acordou? |
| `act4_f_noise` | Familiar | nível 30 | *O Familiar olha do alto de um muro a cidade acesa, os carros, as antenas, as janelas.* Vocês fazem barulho demais. Eu calei um mundo inteiro. Durou menos do que eu pensava. |
| `act4_m_listeners` | mentor | nível 32 | Existe quem ouça. Para eles, existir é fazer som, e o que cala não está lá. A sua cidade passou milênios debaixo de um silêncio. Depois vocês inventaram o rádio. Quanto barulho você fez hoje? |
| `act4_f_mourning` | Familiar | nível 33 | *O Familiar junta três Fagulhas no chão e apaga uma por uma, devagar.* Eu servi a eles. Não gostavam de mim. Sinto falta assim mesmo. O luto tem trinta dias. Eu perdi a conta. |
| `act4_m_lineage` | mentor | nível 34 | O caderno não chama você pelo nome. Chama por um ofício: guardar o silêncio, calar o que faz barulho demais. A sua família esqueceu o serviço e ficou só com o zumbido. Você grava estática desde criança por quê? |
| `act4_f_no_hurry` | Familiar | nível 35 | *O Familiar segura o seu pulso antes da destilação e depois solta.* Era o corpo de quem eu servi. Você precisa, eu sei. Só não faça com pressa. |
| `act4_m_choronzon` | mentor | nível 36 | O silêncio que cobria vocês está apodrecendo. A parte podre tem nome, Choronzon, e não é uma coisa só: espalha, junta, espalha de novo. O seu companheiro treme quando ela passa. É medo, ou é parentesco? |
| `act4_m_last_one` | mentor | sovereign_first ≥ 6 | Falta um. Esse não guardava deus nenhum. É o que sobrou do que cobria a cidade, e não quer ser juntado. O seu companheiro pediu para ir na frente, não pediu? Você vai deixar? |
| `act4_f_rot` | Familiar | sovereign_first ≥ 6 | *O Familiar para diante da podridão que se espalha e se junta, e o contorno dele treme na mesma batida.* Isso também sou eu. A parte que não aguentou. Eu vou na frente. |
| `act4_m_name_heard` | mentor | nível 38 | Ele lembrou de um nome hoje. Eu ouvi. Não repita em voz alta perto do aparelho. Não é ameaça, é cuidado. Você sabe o que acontece com um nome depois que eu escuto? |
| `act4_f_name` | Familiar | nível 38 | *O Familiar para no meio da calçada, como quem ouve chamarem de longe.* Eu tinha um nome antes deste. Gritavam da porta, na hora de comer. Era {aklo}. *Repete baixo, só para si.* Fico com o que você me deu. |
| `act4_m_reveal` | mentor | nível 40 | Quarenta. Eu sou um dos que escutam, o que ouviu primeiro. O resto você já desconfiava. O Véu não tem conserto. Selar só ganha tempo, e tempo acaba. Você pode seguir costurando a cidade. Ou pode romper o Véu por dentro, por onde já entrou. Eu não vou dizer o que prefiro. Qual dos dois? |
| `act4_m_seal` | mentor | choice_seal ≥ 1 | Costurar, então. Cada ponto compra uns dias, e você vai dar muitos. Eu fico por perto, calado. Você nunca perguntou por que isso me convém. Vai perguntar? |
| `act4_f_seal` | Familiar | choice_seal ≥ 1 | *O Familiar encosta a testa na sua mão e fica assim um tempo.* Foi o que eu escolhi também. Comprei tempo. Você nasceu dentro dele. Valeu a pena. |
| `act4_m_cross` | mentor | choice_cross ≥ 1 | Romper. As Incursões que você já conhece são o caminho. As Fendas da cidade continuam abrindo, e alguém ainda precisa fechar. Você vai fazer as duas coisas, não vai? Era o que eu queria ouvir. Não pergunte por quê. |
| `act4_f_cross` | Familiar | choice_cross ≥ 1 | *O Familiar olha a própria mão por um tempo, depois a sua.* Eu fechei. Você abre. Não é traição. Eu vou junto, e desta vez eu falo. |
| `act4_f_mask` | Familiar | mask_given ≥ 1 | *O Familiar ajusta a máscara no seu rosto com a ponta do contorno.* Eu usei uma igual. Não podia falar. Agora eu falo, e você usa. Está certo assim. |

### A escolha do nível 40 e a Máscara

- `seal`: botão "Continuar selando a cidade", título "Guarda do Silêncio"
- `cross`: botão "Romper o Véu por dentro", título "Veilbreaker"
- Máscara sem boca: Barro liso, dois olhos e nada embaixo. Os servos dos Trinta usavam para não falar diante deles. Esta esperou muito tempo por um rosto da família.

## Desafio da semana (1.0)

| Id | Conta | Meta | Níveis | Texto | Ao entregar |
| --- | --- | --- | --- | --- | --- |
| `weekly_capture` | `capture` | 12 | 3 a 40 | Devolva o sinal a {n:Eco|Ecos} esta semana. Não escolha só os fáceis. Você sabe quais são os fáceis? | Feito. Você contou quantos fugiram antes desses? Eu contei. |
| `weekly_walk` | `walk_m` | 8000 | 3 a 40 | Ande {n} m esta semana, pela calçada, no seu passo. A cidade só fala com quem passa devagar. O que ela te disse da última vez? | Você andou. A Aura passou por ruas que não te conheciam. Agora conhecem. Isso é bom para quem? |
| `weekly_craft` | `craft` | 8 | 3 a 40 | Faça {n:coisa|coisas} na Bancada esta semana. Qualquer coisa. Mão parada esquece o traço. A sua mão lembra de quem? | A Bancada ficou quente. O giz acabou mais depressa do que devia? Repare na próxima vez. |
| `weekly_discover` | `discover` | 2 | 3 a 20 | O seu Bestiário tem páginas em branco. Preencha {n:página|páginas} esta semana. Não digo onde. Por que você passa sempre pelas mesmas ruas? | Página nova. Eles já estavam lá antes de você olhar. O que mais está? |
| `weekly_song` | `song` | 5 | 5 a 40 | Toque {n:canção|canções} no barro oco esta semana. Depois repare em quem parou para ouvir. Você sabe para quem toca? | Ouvi todas. Uma saiu torta. Não digo qual. Você sabe qual? |
| `weekly_dig` | `dig` | 3 | 7 a 40 | Abra o chão {n:vez|vezes} esta semana, onde o detector tremer. O que está embaixo foi enterrado, ou caiu? | O que você tirou é mais velho que a rua. Alguém pôs ali de propósito. Você devolveria? |
| `weekly_fusion` | `fusion` | 1 | 7 a 25 | Funda {n:Espírito|Espíritos} esta semana. Escolha você os cinco que entram. Eu não escolheria por você. Quem escolheria? | Cinco entraram, um saiu. Olhe para ele um instante antes de guardar. Ele olhou para você primeiro? |
| `weekly_ritual` | `ritual_done` | 1 | 9 a 40 | Feche {n:círculo|círculos} esta semana, na hora que o ritual pedir. Ele não aceita pressa. Você aceita esperar por algo que pode ir embora? | Fechou, e ficou. Repare que você não disse palavra nenhuma enquanto riscava. Quem te ensinou isso? |
| `weekly_rift` | `rift_sealed` | 2 | 20 a 40 | Sele {n:Fenda|Fendas} esta semana. Costure bem. Você confere a costura depois, ou só vai embora? | Seladas. A rua ficou mais quieta por uns dias. Quantos dias você acha que dura? |
| `weekly_incursion` | `incursion_done` | 1 | 20 a 40 | Entre no Véu por dentro {n:vez|vezes} esta semana, e volte. A segunda parte importa mais. Você sabe por onde se volta? | Você voltou. Nem todo mundo volta do mesmo tamanho. Meça-se. Está faltando alguma coisa? |

## Fórum Limen: a conversa (1.0)

| Id | Usuário | Quando | Texto |
| --- | --- | --- | --- |
| `post_saint_recording` | static_saint | nível 2 | alguém mais estava gravando naquela noite? minha gravação tem onze minutos de chiado e, no meio, uma coisa que respira no ritmo errado. subo o áudio se três pessoas pedirem. |
| `post_null_explained` | null_hypothesis | nível 3 | antes que comecem: interferência eletromagnética, pareidolia auditiva e gente dormindo pouco. pronto, expliquei a semana inteira. de nada. |
| `post_map_line` | mapmaker | nível 4 | marquei onde cada relato daquela noite aconteceu. dá uma linha. não uma mancha, uma linha, e ela faz curva onde nenhuma rua faz. mapa no anexo. alguém mora perto da ponta de baixo? |
| `post_vesper_rule` | vesper | nível 5 | regra nova do limen: relato com hora e bairro, ou não é relato. e parem de chamar de fantasma. fantasma é de gente. isso não é de gente. |
| `post_wren_hello` | wren_ | nível 6 | oi. conta nova. tem uma coisa violeta me seguindo desde aquela noite e ela não gosta quando eu assobio. alguém mais ganhou uma dessas ou eu sou especial? |
| `post_candle_seventh` | candlewick | nível 7 | acendo uma vela por noite desde que começou. hoje foi a sétima. não é pedido, é contagem. quem quiser contar junto: somos poucos e chegamos cedo. |
| `post_saint_syllables` | static_saint | nível 8 | limpei o áudio. não é chiado, é fala. sílabas que ninguém aqui usa, repetidas sempre igual. escrevi como soa: {aklo}. se alguém reconhecer, me chama no privado, não aqui. |
| `post_map_rifts` | mapmaker | nível 9 | atualização: a linha não é uma. são várias, e todas abriram na mesma hora. estou chamando de fendas, porque é o que parecem no mapa. vesper, pode fixar? |
| `post_vesper_pinned` | vesper | nível 10 | fixado. fendas, com f minúsculo até alguém provar que merecem maiúsculo. e sim, eu sei quem mais anda com um aparelho que enxerga. não vou dizer quantos são. |
| `post_null_draft` | null_hypothesis | nível 11 | levei um medidor de campo até a tal fenda da praça. leitura normal. a temperatura caiu quatro graus num passo só, mas isso é corrente de ar. certo? é corrente de ar. |
| `post_candle_mourners` | candlewick | nível 12 | o grupo tem nome agora: mourners. achamos a mesma palavra riscada em três cantos da cidade. shloshim. trinta dias de luto. alguém morreu, e não foi um só. |
| `post_wren_bet` | wren_ | nível 13 | tem gente nova subindo depressa. sim, você. aposto um selo que eu fundo o próximo espírito primeiro. meu Familiar apostou em você, o traidor. |
| `post_candle_bones` | candlewick | nível 14 | vocês destilam. eu sei, eu vejo os pedidos. só pensem no que é aquilo antes de virar pó no frasco. ninguém aqui ferveria os ossos de um avô para acender o fogão. |
| `post_saint_breath` | static_saint | nível 15 | as sílabas mudam com o lugar. perto de fenda ficam lentas. em casa, de madrugada, elas param quando eu prendo a respiração. estou dormindo com o gravador ligado. |
| `post_deleted_closed` | [deleted] | nível 17 | {aklo} {aklo} fechou {aklo} |
| `post_null_screen` | null_hypothesis | nível 19 | meu celular acendeu sozinho de madrugada, com a tela virada para a cama. atualização automática. já desativei as atualizações automáticas. acendeu de novo. |
| `post_vesper_notebooks` | vesper | nível 20 | tem gente recebendo no aparelho coisa que ninguém mandou. caderno, página, letra de mão. se for o seu caso, não poste foto. leia sozinho. algumas coisas vieram para uma pessoa só. |
| `post_map_closed` | mapmaker | rift_sealed ≥ 1 | dá para fechar. repito: dá para fechar uma fenda. uma marca sumiu do meu mapa hoje, e eu não apago marca. se foi você, obrigada. me conta como ficou a rua depois? |
| `post_wren_three` | wren_ | nível 20 | três fendas seladas esta semana. e você? nem precisa responder, eu vejo no mapa da mapmaker. meu Familiar fica de costas perto delas. o seu também faz isso? |
| `post_map_nest` | mapmaker | nível 21 | tem fenda que não fecha mais. tem alguma coisa morando dentro, e a rua em volta está virando outro lugar. o mapa do bairro não bate mais com o bairro. marquei em vermelho. olhem de longe. |
| `post_saint_one_word` | static_saint | nível 22 | entendi uma palavra. uma só, depois de todo esse tempo. não vou escrever aqui. gravo mais uma noite para ter certeza. se eu sumir uns dias, é porque deu certo. |
| `post_wren_inside` | wren_ | nível 23 | fui do lado de dentro. não tem som lá, nem o do meu passo. meu Familiar não quis entrar e eu fui assim mesmo. volto amanhã para ver até onde vai. guarda a aposta, eu ainda estou ganhando. |
| `post_saint_alone_1` | static_saint | nível 24 | {aklo} {aklo} gravando {aklo} ainda {aklo} |
| `post_vesper_profile` | vesper | nível 25 | static_saint não entra faz dias, e o perfil dele postou hoje cedo. não fui eu, não foi a moderação. não respondam. não apaguem também. eu tentei. |
| `post_null_wrong` | null_hypothesis | nível 26 | ok. hipótese alternativa: eu estava errado. ainda não sei sobre o quê. alguém tem notícia da wren_? ela me devia uma resposta, e ela nunca deixava de responder. |
| `post_map_corner` | mapmaker | nível 27 | tem um Familiar parado na esquina da última fenda que a wren_ marcou. está lá há cinco dias. não segue ninguém, não sai. passei perto e ele nem virou. alguém sabe do que eles precisam? |
| `post_candle_three_candles` | candlewick | nível 28 | os mourners acenderam uma vela pela wren_ e uma pelo saint. não é enterro. é para acharem o caminho. e uma terceira, pela coisa que ficou esperando na esquina. |
| `post_saint_alone_2` | static_saint | nível 29 | {aklo} não parem {aklo} {aklo} aqui é quieto {aklo} |
| `post_vesper_reader` | vesper | nível 30 | contei os perfis ativos. éramos mais. quem ainda lê isto: não marque encontro pelo fórum, não diga onde mora. alguém lê o limen sem ter conta. eu vejo o acesso e não vejo quem. |
| `post_null_tape` | null_hypothesis | nível 31 | tapei a câmera do celular com fita. depois o microfone. depois percebi que não sei por onde ele olha. estou escrevendo de outro computador e a tela piscou agora. |
| `post_candle_family` | candlewick | nível 32 | soube que alguém aqui carrega um caderno de família no aparelho. os seus antigos serviam aos trinta de joelhos. e você ferve o que sobrou deles. eu queria entender como dorme. |
| `post_map_converging` | mapmaker | nível 33 | sobrepus todas as fendas. elas não estão espalhadas, estão se juntando. o risco anda uns metros por semana, sempre para o mesmo ponto. não vou postar qual ponto. |
| `post_deleted_near` | [deleted] | nível 34 | {aklo} {aklo} {aklo} perto {aklo} {aklo} |
| `post_null_fear` | null_hypothesis | nível 35 | não tenho mais explicação. tenho medo, que também é um dado. se alguém aqui sabe fechar essas coisas, feche. eu levo café, levo lanterna, levo o que precisar. só não me peça para olhar. |
| `post_vesper_choronzon` | vesper | nível 36 | choronzon. é o nome que os mourners acharam para o que está apodrecendo. não escrevam mais que o necessário. nome faz barulho. este post some em um dia. |
| `post_candle_takes_back` | candlewick | nível 37 | retiro metade do que disse. vi o que mora na última fenda. se o que vocês destilam serve para segurar aquilo, destilem. mas agradeçam antes. em voz baixa. |
| `post_map_familiar_moved` | mapmaker | nível 38 | o Familiar da esquina saiu do lugar hoje. andou três quarteirões atrás de outro Familiar e de quem anda com ele, e voltou. acho que foi atrás de você. acho que ele ouviu alguma coisa. |
| `post_saint_alone_3` | static_saint | nível 39 | {aklo} {aklo} ela também {aklo} {aklo} não venham {aklo} |
| `post_vesper_goodnight` | vesper | nível 40 | alguém vai ter que escolher uma coisa hoje, e eu não vou dizer quem. o limen fica aberto, qualquer que seja a resposta. eu continuo aqui. boa noite. |
