# Textos do crafting (fase 1)

Para revisão do dono. O `executor` copia daqui para `app/assets/data/` (`items.json`, `recipes.json`, `mentor.json` e os textos de interface). Base: GDD, "Crafting", em especial "Regras da fase 1".

Como ler:

- `entra` lista os ingredientes. **As quantidades são sugestão**, o balanceamento é da thread principal.
- `condição` é o que precisa valer na hora de fabricar. Nos refinos é sempre uma só.
- `pista` é o texto da silhueta no grimório, antes de a receita ser descoberta.
- `substituto` é o caminho comum de uma receita que pede material de calendário (GDD, "Condições, não lugares"): vira uma segunda receita com a mesma saída, id com `.alt` no fim.
- "Essência (qualquer)" é `any:essence`, como no selo reforçado. "Pó (qualquer)" é qualquer Pó de Essência.

## Resumo

| Id | Nome | Degrau |
| --- | --- | --- |
| `item.meteorite` | Meteorito | Bruto |
| `item.rune` | Runa caída | Bruto |
| `item.wood` | Madeira | Bruto |
| `item.vessel.glass` | Garrafa de vidro | Peça (coletor) |
| `item.vessel.dark` | Frasco escuro | Peça (coletor) |
| `item.vessel.candle` | Pote de vela | Peça (coletor) |
| `item.vessel.thermal` | Frasco térmico | Peça (coletor) |
| `item.rain_water` | Água de chuva | Refinado (condição) |
| `item.snow` | Neve | Refinado (condição, perecível) |
| `item.snow_water` | Água de neve | Refinado (condição) |
| `item.moonlight.new` | Luz de lua nova | Refinado (condição) |
| `item.moonlight.waxing` | Luz de lua crescente | Refinado (condição) |
| `item.moonlight.full` | Luz de lua cheia | Refinado (condição) |
| `item.moonlight.waning` | Luz de lua minguante | Refinado (condição) |
| `item.rift_smoke` | Fumaça de Fenda | Refinado (condição) |
| `item.ref.consecrated_chalk` | Giz consagrado | Refinado |
| `item.ref.white_clay` | Barro branco | Refinado |
| `item.ref.quicklime` | Cal viva | Refinado |
| `item.ref.lustral_water` | Água lustral | Refinado |
| `item.ref.essence_salt` | Sal de Essência | Refinado |
| `item.ref.dried_herbs` | Ervas secas | Refinado |
| `item.ref.braided_fiber` | Fibra trançada | Refinado |
| `item.ref.green_infusion` | Infusão verde | Refinado |
| `item.ref.cold_iron` | Ferro frio | Refinado |
| `item.ref.living_rust` | Ferrugem viva | Refinado |
| `item.ref.tin_mirror` | Espelho de lata | Refinado |
| `item.ref.still_ectoplasm` | Ectoplasma sereno | Refinado |
| `item.comp.sigil_ink` | Tinta sigílica | Componente |
| `item.comp.seal_core` | Núcleo de selo | Componente |
| `item.comp.ether_filament` | Filamento etéreo | Componente |
| `item.comp.veil_weave` | Trama do Véu | Componente |
| `item.comp.cold_setting` | Engaste de ferro frio | Componente |
| `item.comp.sun_lens` | Lente de sol | Componente |
| `item.comp.focus_extract` | Extrato de foco | Componente |
| `item.comp.white_wax` | Lacre branco | Componente |
| `item.comp.hidden_ink` | Tinta oculta | Componente (lua nova) |
| `item.comp.waning_salt` | Sal minguante | Componente (lua minguante) |
| `item.seal.sigil` | Selo sigílico | Peça |
| `item.seal.umbral` | Selo umbral | Peça (lua nova) |
| `item.seal.moonlit` | Selo enluarado | Peça (lua cheia) |
| `item.seal.haunt` | Selo de assombro | Peça (lua cheia) |
| `item.tonic.vigil` | Tônico de vigília | Peça |
| `item.tonic.waxing` | Tônico crescente | Peça (lua crescente) |
| `item.tonic.rift` | Tônico de fumaça | Peça |
| `item.amulet.summer.downpour` | Amuleto do Aguaceiro | Peça (verão) |
| `item.amulet.summer.thunder` | Amuleto da Trovoada | Peça (verão) |
| `item.amulet.autumn.harvest` | Amuleto da Colheita | Peça (outono) |
| `item.amulet.autumn.leaf` | Amuleto da Folha Seca | Peça (outono) |
| `item.amulet.winter.snow` | Amuleto de Neve | Peça (inverno) |
| `item.amulet.winter.mist` | Amuleto da Bruma | Peça (inverno) |
| `item.amulet.spring.sprout` | Amuleto do Broto | Peça (primavera) |
| `item.amulet.spring.bloom` | Amuleto da Florada | Peça (primavera) |
| `item.bag.satchel` | Bolsa de andarilho | Peça (equipável) |
| `item.bag.deep` | Alforje do Véu | Peça (equipável) |
| `item.belt.bandolier` | Cinto de frascos | Peça (equipável) |
| `item.grimoire.field` | Grimório de campo | Peça (equipável) |
| `item.jewel.meteor` | Anel de meteorito | Peça (equipável) |
| `item.jewel.rune` | Pingente rúnico | Peça (equipável) |

## Brutos sem nome

Já caem no mundo pelas épocas (chuva de meteoros, Chuva de Runas, chuva congelante), só faltava o nome.

### item.meteorite
- nome: Meteorito
- descrição: Pedra que caiu ainda morna e não esfriou até hoje.

### item.rune
- nome: Runa caída
- descrição: Um sinal que choveu inteiro e ninguém sabe ler.

### item.wood
- nome: Madeira
- descrição: Galho seco e firme. A Horta corta aos poucos; a chuva congelante derruba de uma vez.

### item.sap
- nome: Seiva
- descrição: Escorre devagar e gruda no dedo. Tudo que é vivo sente o cheiro.

## Recipientes

Vazios, vão no cinto ou são plantados. Todos de improviso. A garrafa de vidro é a porta de entrada: só pede Caco de vidro (0.24.2; antes era Sucata).

### item.glass_shard
- nome: Caco de vidro
- descrição: Resto de garrafa na calçada dos bares. Corta menos do que parece.

### item.vessel.glass
- nome: Garrafa de vidro
- descrição: Cacos de vidro refundidos, bons para guardar o que cai do céu.
- enche com: Água de chuva (durante garoa, chuva ou tempestade) e Neve (durante neve do calendário)

### recipe.vessel.glass
- saída: item.vessel.glass
- entra: Caco de vidro ×2
- pista: algo para guardar chuva
- condição: nenhuma

### item.vessel.dark
- nome: Frasco escuro
- descrição: Vidro que não deixa a luz sair depois que entra.
- enche com: Luz de lua, à noite, uma por grupo de fase

### recipe.vessel.dark
- saída: item.vessel.dark
- entra: Garrafa de vidro ×1, Pó de Essência de Sombra ×2
- pista: um vidro que guarda luz
- condição: nenhuma

### item.vessel.candle
- nome: Pote de vela
- descrição: Uma lata com cera de ectoplasma, que a fumaça errada acende sozinha.
- enche com: Fumaça de Fenda (enquanto não há Fendas: na Noite das Fendas e nas Cinzas do Véu)

### recipe.vessel.candle
- saída: item.vessel.candle
- entra: Sucata ×1, Ectoplasma ×2
- pista: algo que prende fumaça
- condição: nenhuma

### item.vessel.thermal
- nome: Frasco térmico
- descrição: Garrafa agasalhada em fibra, onde a neve esquece de derreter.
- enche com: Neve (não derrete enquanto estiver nele)

### recipe.vessel.thermal
- saída: item.vessel.thermal
- entra: Garrafa de vidro ×1, Fibra trançada ×2
- pista: uma garrafa agasalhada
- condição: nenhuma

O GDD não pede outro recipiente na fase 1. A luz da Lua Carmim (perecível) é receita de janela, fase 3, e cabe no Frasco escuro.

## Condições engarrafadas

Aba Condições da bolsa. Não têm receita: enchem no recipiente.

### item.rain_water
- nome: Água de chuva
- descrição: Chuva de verdade, guardada antes de tocar o chão.
- recipiente: Garrafa de vidro
- qualidade: garoa comum, chuva boa, tempestade perfeita

### item.snow
- nome: Neve
- descrição: Neve do Véu, que não é fria na mão e derrete assim mesmo.
- recipiente: Garrafa de vidro (derrete em alguns dias e vira Água de neve) ou Frasco térmico (não derrete)
- qualidade: Neve do Véu comum, Neve boa, Nevasca perfeita

### item.snow_water
- nome: Água de neve
- descrição: O que sobra da neve quando ninguém a guardou direito.
- uso: vale como Água de chuva boa em qualquer receita

### item.moonlight.new
- nome: Luz de lua nova
- descrição: O frasco parece vazio, e pesa mais do que vazio.

### item.moonlight.waxing
- nome: Luz de lua crescente
- descrição: Uma claridade fina que aumenta um pouco cada vez que você olha.

### item.moonlight.full
- nome: Luz de lua cheia
- descrição: Luz inteira, que atravessa a tampa e faz sombra dentro da bolsa.

### item.moonlight.waning
- nome: Luz de lua minguante
- descrição: Uma luz que vai embora devagar e leva junto o que estiver perto.

### item.rift_smoke
- nome: Fumaça de Fenda
- descrição: Fumaça que sobe para o lado errado e cheira a lugar nenhum.
- recipiente: Pote de vela

## Refinos

Improviso, em qualquer lugar, com a condição valendo na hora. Descobrem-se no Experimentar.

### item.ref.consecrated_chalk
- nome: Giz consagrado
- descrição: Giz que passou a noite ao relento e agora risca até no ar.

### recipe.refine.consecrated_chalk
- saída: item.ref.consecrated_chalk
- entra: Giz ×2
- pista: algo da noite
- condição: à noite

### item.ref.white_clay
- nome: Barro branco
- descrição: Giz amolecido na chuva, que guarda a forma do que encostar nele.

### recipe.refine.white_clay
- saída: item.ref.white_clay
- entra: Giz ×1, Água pura ×1
- pista: algo da chuva
- condição: durante chuva (garoa, chuva ou tempestade)

### item.ref.quicklime
- nome: Cal viva
- descrição: Giz queimado de sol, que esquenta quando sente água por perto.

### recipe.refine.quicklime
- saída: item.ref.quicklime
- entra: Giz ×2
- pista: algo do sol
- condição: de dia, com sol forte

### item.ref.lustral_water
- nome: Água lustral
- descrição: Água pura que ouviu outra água e ficou mais quieta.

### recipe.refine.lustral_water
- saída: item.ref.lustral_water
- entra: Água pura ×2
- pista: perto de água
- condição: perto de água (qualquer rio, lago ou córrego)

### item.ref.essence_salt
- nome: Sal de Essência
- descrição: Pó de Essência que a umidade juntou em grãos, todos do mesmo tamanho.

### recipe.refine.essence_salt
- saída: item.ref.essence_salt
- entra: Pó (qualquer) ×3
- pista: perto de água
- condição: perto de água

### item.ref.dried_herbs
- nome: Ervas secas
- descrição: Ervas que o sol secou sem tirar o cheiro.

### recipe.refine.dried_herbs
- saída: item.ref.dried_herbs
- entra: Ervas ×2
- pista: algo do sol
- condição: de dia, com sol forte

### item.ref.braided_fiber
- nome: Fibra trançada
- descrição: Talos trançados no meio do mato, que apertam sozinhos o nó.

### recipe.refine.braided_fiber
- saída: item.ref.braided_fiber
- entra: Ervas ×2
- pista: onde o chão é verde
- condição: em área verde

### item.ref.green_infusion
- nome: Infusão verde
- descrição: Erva e água deixadas na sombra de uma árvore até a água mudar de ideia.

### recipe.refine.green_infusion
- saída: item.ref.green_infusion
- entra: Ervas ×1, Água pura ×1
- pista: onde o chão é verde
- condição: em área verde

### item.ref.cold_iron
- nome: Ferro frio
- descrição: Sucata que perdeu o calor do dia e não aceita outro.

### recipe.refine.cold_iron
- saída: item.ref.cold_iron
- entra: Sucata ×2
- pista: algo da noite
- condição: à noite

### item.ref.living_rust
- nome: Ferrugem viva
- descrição: Ferrugem que a chuva acordou e que tinge o que tocar.

### recipe.refine.living_rust
- saída: item.ref.living_rust
- entra: Sucata ×2
- pista: algo da chuva
- condição: durante chuva (garoa, chuva ou tempestade)

### item.ref.tin_mirror
- nome: Espelho de lata
- descrição: Lata polida ao sol até devolver mais luz do que recebeu.

### recipe.refine.tin_mirror
- saída: item.ref.tin_mirror
- entra: Sucata ×2
- pista: algo do sol
- condição: de dia, com sol forte

### item.ref.still_ectoplasm
- nome: Ectoplasma sereno
- descrição: Ectoplasma que o sereno assentou, e que para de tremer na mão.

### recipe.refine.still_ectoplasm
- saída: item.ref.still_ectoplasm
- entra: Ectoplasma ×2
- pista: algo da noite
- condição: à noite

## Componentes

Na Bancada de casa, refinados mais Essência. Vêm da página `page.components`.

### item.comp.sigil_ink
- nome: Tinta sigílica
- descrição: Tinta que seca na forma do sinal, não na do traço.

### recipe.comp.sigil_ink
- saída: item.comp.sigil_ink
- entra: Giz consagrado ×1, Água lustral ×1, Essência (qualquer) ×1
- pista: giz e água que já mudaram
- condição: na Bancada

### item.comp.seal_core
- nome: Núcleo de selo
- descrição: Um miolo de barro que lembra a última coisa que escutou.

### recipe.comp.seal_core
- saída: item.comp.seal_core
- entra: Barro branco ×1, Ectoplasma sereno ×1, Essência (qualquer) ×1
- pista: barro com um resto dentro
- condição: na Bancada

### item.comp.ether_filament
- nome: Filamento etéreo
- descrição: Um fio que só aparece quando está esticado.

### recipe.comp.ether_filament
- saída: item.comp.ether_filament
- entra: Ectoplasma sereno ×1, Fibra trançada ×1, Essência (qualquer) ×1
- pista: um fio que quase não existe
- condição: na Bancada

### item.comp.veil_weave
- nome: Trama do Véu
- descrição: Pano tingido de ferrugem, com mais dentro do que fora.

### recipe.comp.veil_weave
- saída: item.comp.veil_weave
- entra: Fibra trançada ×2, Ferrugem viva ×1, Essência de Traço (qualquer) ×1
- pista: fibra tingida
- condição: na Bancada

### item.comp.cold_setting
- nome: Engaste de ferro frio
- descrição: Uma garra de ferro que segura o que for posto nela, e não solta por educação.

### recipe.comp.cold_setting
- saída: item.comp.cold_setting
- entra: Ferro frio ×2, Sal de Essência ×1, Essência (qualquer) ×1
- pista: ferro e sal
- condição: na Bancada

### item.comp.sun_lens
- nome: Lente de sol
- descrição: Água presa entre dois espelhos, que mostra o meio-dia a qualquer hora.

### recipe.comp.sun_lens
- saída: item.comp.sun_lens
- entra: Espelho de lata ×1, Água lustral ×1, Essência (qualquer) ×1
- pista: luz presa em água
- condição: na Bancada

### item.comp.focus_extract
- nome: Extrato de foco
- descrição: Três gotas escuras que deixam o resto do mundo mais devagar.

### recipe.comp.focus_extract
- saída: item.comp.focus_extract
- entra: Infusão verde ×1, Ervas secas ×1, Essência (qualquer) ×1
- pista: erva duas vezes
- condição: na Bancada

### item.comp.white_wax
- nome: Lacre branco
- descrição: Cera de cal e ectoplasma, que fecha uma coisa e avisa quem a abriu.

### recipe.comp.white_wax
- saída: item.comp.white_wax
- entra: Cal viva ×1, Ectoplasma sereno ×1, Essência (qualquer) ×1
- pista: algo que fecha
- condição: na Bancada

## Peças de uso

Dão uso diário aos componentes. Vêm junto na página `page.components`. Não estavam no pedido: se não entrarem, tinta, núcleo e extrato só servem às receitas de lua.

### item.seal.sigil
- nome: Selo sigílico
- descrição: Selo de núcleo e tinta, que perdoa a mão que treme.
- efeito: mais tolerância que o Selo reforçado, sem tipo

### recipe.seal.sigil
- saída: item.seal.sigil
- entra: Núcleo de selo ×1, Tinta sigílica ×1
- pista: um selo feito por dentro
- condição: na Bancada

### item.tonic.vigil
- nome: Tônico de vigília
- descrição: Amargo, e o tempo passa mais devagar só de pensar em beber.
- efeito: mais tempo na sintonia que o Tônico de foco

### recipe.tonic.vigil
- saída: item.tonic.vigil
- entra: Extrato de foco ×1, Água lustral ×1
- pista: um tônico mais fundo
- condição: na Bancada

### item.tonic.rift
- nome: Tônico de fumaça
- descrição: Bebe-se de olhos fechados, e a sintonia espera você abrir.
- efeito: o tônico mais longo; é bônus de calendário, o caminho comum é o Tônico de vigília

### recipe.tonic.rift
- saída: item.tonic.rift
- entra: Extrato de foco ×1, Fumaça de Fenda ×1
- pista: algo de Fenda
- condição: na Bancada

## Receitas de lua

Pedem a luz engarrafada da fase, então podem ser feitas em qualquer noite ou dia depois de encher o frasco. Feitas durante a própria fase, sobem um nível de qualidade. Vêm da página `page.moon`.

### item.seal.umbral
- nome: Selo umbral
- descrição: Um selo que o Eco só percebe quando já fechou.
- efeito: selo de tipo Sombra, com mais tolerância que o Selo de Sombra

### recipe.moon.new.umbral_seal
- saída: item.seal.umbral
- entra: Núcleo de selo ×1, Luz de lua nova ×1, Pó de Essência de Sombra ×3
- pista: algo da lua que não se vê
- condição: Luz de lua nova engarrafada (melhor na lua nova)

### item.comp.hidden_ink
- nome: Tinta oculta
- descrição: Escreve-se com ela no claro e só se lê no escuro.
- efeito: componente (Pingente rúnico)

### recipe.moon.new.hidden_ink
- saída: item.comp.hidden_ink
- entra: Tinta sigílica ×1, Luz de lua nova ×1
- pista: algo da lua que não se vê
- condição: Luz de lua nova engarrafada (melhor na lua nova)

### item.seal.moonlit
- nome: Selo enluarado
- descrição: Brilha fraco na mão, e os Feéricos vêm ver o que é.
- efeito: selo de tipo Feérico, com mais tolerância que o Selo Feérico

### recipe.moon.full.moonlit_seal
- saída: item.seal.moonlit
- entra: Núcleo de selo ×1, Luz de lua cheia ×1, Pó de Essência Feérica ×3
- pista: algo da lua inteira
- condição: Luz de lua cheia engarrafada (melhor na lua cheia)

### item.seal.haunt
- nome: Selo de assombro
- descrição: Frio ao toque, como maçaneta de casa vazia.
- efeito: selo de tipo Espectral, com mais tolerância que o Selo Espectral

### recipe.moon.full.haunt_seal
- saída: item.seal.haunt
- entra: Núcleo de selo ×1, Luz de lua cheia ×1, Pó de Essência Espectral ×3
- pista: algo da lua inteira
- condição: Luz de lua cheia engarrafada (melhor na lua cheia)

### item.tonic.waxing
- nome: Tônico crescente
- descrição: Cada gole rende um pouco mais que o anterior.
- efeito: mais tempo na sintonia que o Tônico de vigília

### recipe.moon.waxing.tonic
- saída: item.tonic.waxing
- entra: Extrato de foco ×1, Luz de lua crescente ×1
- pista: algo da lua que cresce
- condição: Luz de lua crescente engarrafada (melhor na crescente)

### item.comp.waning_salt
- nome: Sal minguante
- descrição: Sal que desmancha o que não precisa mais ficar inteiro.
- efeito: componente (Amuleto da Folha Seca)

### recipe.moon.waning.salt
- saída: item.comp.waning_salt
- entra: Sal de Essência ×1, Luz de lua minguante ×1
- pista: algo da lua que some
- condição: Luz de lua minguante engarrafada (melhor na minguante)

## Amuletos de estação

Um espaço de amuleto no loadout. Cada receita só se fabrica na própria estação (datas astronômicas, hemisfério sul); o amuleto pronto funciona o ano inteiro. Vêm da página `page.seasons`.

### item.amulet.summer.downpour
- nome: Amuleto do Aguaceiro
- descrição: Pinga sem parar e nunca molha o bolso.
- efeito: mais 1 garrafa no cinto

### recipe.amulet.summer.downpour
- saída: item.amulet.summer.downpour
- entra: Água de chuva ×3, Engaste de ferro frio ×1, Lacre branco ×1
- pista: algo do verão
- condição: no verão

### item.amulet.summer.thunder
- nome: Amuleto da Trovoada
- descrição: Vibra um segundo antes de cada trovão, até dos que não vêm.
- efeito: garrafas enchem mais rápido; mais forte no verão

### recipe.amulet.summer.thunder
- saída: item.amulet.summer.thunder
- entra: Água de chuva ×3, Ferro frio ×2, Engaste de ferro frio ×1
- pista: algo do verão
- condição: no verão

### item.amulet.autumn.harvest
- nome: Amuleto da Colheita
- descrição: Um saquinho de pano que sempre tem lugar para mais um punhado.
- efeito: mais espaço na bolsa

### recipe.amulet.autumn.harvest
- saída: item.amulet.autumn.harvest
- entra: Ervas secas ×3, Trama do Véu ×1, Lacre branco ×1
- pista: algo do outono
- condição: no outono

### item.amulet.autumn.leaf
- nome: Amuleto da Folha Seca
- descrição: Uma folha que caiu e ficou parada no ar, à espera de onde pousar.
- efeito: mais tolerância no selo; mais forte no outono

### recipe.amulet.autumn.leaf
- saída: item.amulet.autumn.leaf
- entra: Ervas secas ×2, Sal minguante ×1, Engaste de ferro frio ×1
- pista: algo do outono
- condição: no outono

### item.amulet.winter.snow
- nome: Amuleto de Neve
- descrição: Neve que não derrete, presa em ferro, e que deixa o instante mais comprido.
- efeito: mais tempo de tônico; mais forte no inverno

### recipe.amulet.winter.snow
- saída: item.amulet.winter.snow
- entra: Neve ×2, Engaste de ferro frio ×1, Lacre branco ×1
- pista: algo que só cai uma vez por ano
- condição: no inverno (a Neve vem do Inverno do Véu e da Noite Branca; Água de neve não serve)

### item.amulet.winter.mist
- nome: Amuleto da Bruma
- descrição: Embaça por dentro nas manhãs frias, e o erro some junto.
- efeito: mais tolerância no selo

### recipe.amulet.winter.mist
- saída: item.amulet.winter.mist
- entra: Ectoplasma sereno ×3, Filamento etéreo ×1, Lacre branco ×1
- pista: algo do inverno
- condição: no inverno

### item.amulet.spring.sprout
- nome: Amuleto do Broto
- descrição: Um broto que nunca vira planta, e faz crescer o que estiver em volta.
- efeito: mais 1 coletor plantado; mais forte na primavera

### recipe.amulet.spring.sprout
- saída: item.amulet.spring.sprout
- entra: Infusão verde ×2, Trama do Véu ×1, Lacre branco ×1
- pista: algo da primavera
- condição: na primavera

### item.amulet.spring.bloom
- nome: Amuleto da Florada
- descrição: Uma flor de ipê atrás de uma lente, aberta desde o dia em que foi fechada.
- efeito: garrafas enchem mais rápido; mais forte na primavera

### recipe.amulet.spring.bloom
- saída: item.amulet.spring.bloom
- entra: Infusão verde ×2, Lente de sol ×1, Lacre branco ×1
- pista: algo da primavera
- condição: na primavera

## Equipáveis

Vêm da página `page.gear`. As bolsas aparecem na página com o nível que libera a receita.

### item.bag.satchel
- nome: Bolsa de andarilho
- descrição: Cabe mais do que parece, e pesa o mesmo.
- efeito: mais espaço na bolsa (sugestão: 60)

### recipe.bag.satchel
- saída: item.bag.satchel
- entra: Trama do Véu ×2, Fibra trançada ×4, Lacre branco ×1
- pista: pano e fibra
- condição: na Bancada, nível 8

### item.bag.deep
- nome: Alforje do Véu
- descrição: O fundo fica um pouco depois de onde a mão alcança.
- efeito: mais espaço na bolsa (sugestão: 80)

### recipe.bag.deep
- saída: item.bag.deep
- entra: Trama do Véu ×4, Filamento etéreo ×2, Engaste de ferro frio ×1
- pista: pano e um fio que quase não existe
- condição: na Bancada, nível 15

### item.belt.bandolier
- nome: Cinto de frascos
- descrição: Quatro alças de pano, e nenhuma garrafa bate na outra.
- efeito: mais 1 garrafa no cinto

### recipe.belt.bandolier
- saída: item.belt.bandolier
- entra: Trama do Véu ×1, Engaste de ferro frio ×2
- pista: pano e ferro
- condição: na Bancada

### item.grimoire.field
- nome: Grimório de campo
- descrição: Caderno de capa de pano que anota sozinho onde você deixou as coisas.
- efeito: mais 1 coletor plantado

### recipe.grimoire.field
- saída: item.grimoire.field
- entra: Tinta sigílica ×2, Trama do Véu ×1, Lente de sol ×1
- pista: tinta, pano e uma lente
- condição: na Bancada

### item.jewel.meteor
- nome: Anel de meteorito
- descrição: Uma lasca de céu num aro de ferro, ainda morna no dedo.
- efeito: mais tolerância no selo

### recipe.jewel.meteor
- saída: item.jewel.meteor
- entra: Meteorito ×1, Lente de sol ×1, Engaste de ferro frio ×1
- substituto: Ferro frio ×8 no lugar do Meteorito
- pista: algo que caiu do céu
- condição: na Bancada

### item.jewel.rune
- nome: Pingente rúnico
- descrição: Uma runa presa num galho, que muda de desenho quando ninguém olha.
- efeito: mais tempo de tônico

### recipe.jewel.rune
- saída: item.jewel.rune
- entra: Runa caída ×1, Madeira ×1, Tinta oculta ×1
- substituto: Giz consagrado ×8 no lugar da Runa caída, Fibra trançada ×8 no lugar da Madeira
- pista: um sinal que ninguém lê
- condição: na Bancada

## Páginas de grimório

Fenda e Mercador ainda não existem, então as quatro páginas chegam pelo mentor (Número desconhecido), como mensagens por acontecimento, uma vez cada.

### page.components
- nome: Página dos componentes
- libera: as 8 receitas `recipe.comp.*`, `recipe.seal.sigil`, `recipe.tonic.vigil` e `recipe.tonic.rift`
- quando: depois do terceiro refino fabricado, com a Bancada já liberada
- mensagem: Você anda deixando giz ao relento. Eu vi. O que se refina sozinho ainda é pouco: junto, e com Essência, vira outra coisa. Deixei uma página no seu grimório. A Bancada de casa sabe o resto. Você sabe o que está montando?

### page.moon
- nome: Página das luas
- libera: as 6 receitas `recipe.moon.*`
- quando: depois de encher a primeira garrafa, com qualquer conteúdo
- mensagem: Uma garrafa cheia. Bonito. A lua também cabe num frasco, se o vidro for escuro e a noite for inteira. Cada fase guarda uma coisa diferente, e nenhuma delas é luz. Mandei a página. O que você acha que a lua nova esconde?

### page.seasons
- nome: Página das estações
- libera: as 8 receitas `recipe.amulet.*`
- quando: depois do quinto componente fabricado
- mensagem: A cidade troca de pele quatro vezes por ano e quase ninguém repara. Há coisas que só se fazem numa estação, e elas esperam um ano inteiro por quem perdeu a hora. Deixei a página das estações. Em que estação você está, mesmo?

### page.gear
- nome: Página dos equipamentos
- libera: `recipe.bag.satchel`, `recipe.bag.deep`, `recipe.belt.bandolier`, `recipe.grimoire.field`, `recipe.jewel.meteor`, `recipe.jewel.rune`
- quando: na primeira vez que a bolsa enche; se nunca encher, ao chegar no nível 8
- mensagem: Bolsa cheia. Acontece com quem pega tudo o que brilha. Dá para costurar uma maior, e um cinto, e mais do que isso. A página já está no grimório. Quanto de cidade você pretende carregar?

## Quest da primeira garrafa

Ensina o crafting pelos coletores. Começa na primeira vez que o jogador pega Caco de vidro (0.24.2; antes era Sucata). Mensagens do mentor (Número desconhecido), uma vez cada, no tom de `docs/textos-mentor.md`.

| Id | Quando | Texto |
| --- | --- | --- |
| `craft_tut_start` | primeiro Caco de vidro na bolsa | Caco de vidro. Todo mundo desvia. Dois desses, refundidos, voltam a ser garrafa, e garrafa guarda o que cai do céu. Faça uma na Bancada. O que você guardaria, se desse para guardar o tempo? |
| `craft_tut_bottle` | passo (a): fez a garrafa | Uma garrafa vazia. Na bolsa ela só ocupa lugar. Abra a Bolsa, na aba Condições, e ponha a garrafa no cinto. Vazio também se carrega, não? |
| `craft_tut_belt` | passo (b): garrafa no cinto | Agora ela anda com você. Quando chover, enche sozinha, no seu passo. Se o céu demorar, plante a garrafa no chão e volte depois: ela espera melhor do que você. Você sabe esperar? |
| `craft_tut_fill` | passo (c): a garrafa encheu ou foi plantada | Pronto. O céu faz o resto. Água que não tocou o chão ainda lembra de onde veio, e a Bancada sabe a diferença. Quando a garrafa estiver cheia, faça uma receita com essa água. O que você acha que a chuva sabe? |
| `craft_tut_done` | passo (d): fez uma receita com a água | Feito. Você pegou uma coisa do céu e fez outra com as mãos. Há mais para guardar: neve, fumaça, a lua, cada uma no seu vidro. A cidade chove para todo mundo. Quem mais você acha que está guardando? |
| `craft_tut_gift` | abriu a aba Condições sem nenhuma garrafa | Você abriu o cinto e não tinha o que pôr nele. Deixei uma garrafa na sua bolsa. Não agradeça, é só vidro. As próximas você faz: dois Cacos de vidro, na Bancada. O que você pretende guardar nela? |

- O presente sai uma vez só e vale como o passo (a): quem ganhou a garrafa não recebe `craft_tut_bottle` e segue do passo (b). Se a quest ainda não tinha começado, o presente a começa.
- `craft_tut_fill` e `page_moon` (primeira garrafa cheia) podem cair juntas. Sugestão: `page_moon` só depois de `craft_tut_done`.

### Lista de tarefas
- `ui.craft_tut.title`: Primeira garrafa
- `ui.craft_tut.step.bottle`: Faça uma garrafa na Bancada
- `ui.craft_tut.step.belt`: Ponha a garrafa no cinto
- `ui.craft_tut.step.fill`: Encha na chuva ou plante a garrafa
- `ui.craft_tut.step.recipe`: Faça uma receita com a água

## Textos de interface

### Qualidade
Sai sempre depois da palavra "qualidade" e concorda com ela: "qualidade comum", "qualidade boa", "qualidade perfeita". Nunca "bom" ou "perfeito", nem quando o item é masculino.

- `ui.craft.quality.common`: comum
- `ui.craft.quality.good`: boa
- `ui.craft.quality.perfect`: perfeita

### Pistas do Experimentar
Aparecem quando os ingredientes estão certos e falta a condição.

- `ui.craft.hint.night`: Falta algo da noite.
- `ui.craft.hint.sun`: Falta algo do sol.
- `ui.craft.hint.rain`: Falta algo da chuva.
- `ui.craft.hint.water`: Falta algo de água por perto.
- `ui.craft.hint.green`: Falta chão verde.
- `ui.craft.hint.moon`: Falta algo da lua.
- `ui.craft.hint.season`: Falta a estação certa.
- `ui.craft.hint.bench`: Falta a Bancada de casa.
- `ui.craft.hint.level`: Falta nível. Volte no nível {n}.
- `ui.craft.hint.page`: Falta uma página do grimório.

### Experimentar sem resultado
- `ui.craft.try.nothing`: Isso não dá em nada. Nada foi gasto.
- `ui.craft.try.close`: Quase. Um dos dois está certo. Nada foi gasto.
- `ui.craft.try.found`: Receita nova no grimório: {nome}.

### Bolsa
- `ui.bag.full`: Bolsa cheia. Destile, descarte ou fabrique para abrir espaço.
- `ui.bag.next.locked`: A próxima bolsa se fabrica. A receita abre no nível {n}.
- `ui.bag.next.open`: A próxima bolsa se fabrica: {nome}, na Bancada.
- `ui.bag.next.none`: Esta é a maior bolsa que existe, por enquanto.
- `ui.bag.discard`: Descartar rende 1 Pó de Essência a cada 5 itens.

## Descrição de cada item (1.0, gerado por scripts/mentor_md.py)

Do campo `desc` do `items.json`, na ordem do arquivo.

| Id | Nome | Descrição |
| --- | --- | --- |
| `item.scrap` | Sucata | Parafuso, lata, pedaço de portão. A cidade larga ferro por onde passa. |
| `item.chalk` | Giz | Risca calçada, muro e ar. Todo selo começa com um toco destes. |
| `item.herbs` | Ervas | Mato de canteiro e de fresta de muro. Colhido andando, ainda com cheiro. |
| `item.pure_water` | Água pura | Água que ainda não tocou em nada que tivesse nome. |
| `item.ectoplasm` | Ectoplasma | O resto que toda escuta deixa. Frio, e treme um pouco na palma. |
| `item.dust.fire` | Pó de Essência de Fogo | Cinza fina que continua morna. Soprada, acende por um instante. |
| `item.dust.plant` | Pó de Essência de Planta | Pólen esverdeado que gruda na roupa e tenta pegar raiz. |
| `item.dust.water` | Pó de Essência de Água | Grãos úmidos que nunca secam e escorrem para o canto do frasco. |
| `item.dust.earth` | Pó de Essência de Terra | Areia grossa e pesada. Assenta no fundo antes de você fechar a tampa. |
| `item.dust.electric` | Pó de Essência Elétrica | Pó que estala no vidro e arrepia o pelo do braço. |
| `item.dust.metal` | Pó de Essência de Metal | Limalha cinzenta que se arruma em fila sem ímã por perto. |
| `item.dust.light` | Pó de Essência de Luz | Poeira que só aparece contra o sol, e então não se vê mais nada. |
| `item.dust.shadow` | Pó de Essência de Sombra | Pó escuro que não suja o dedo. Suja a sombra do dedo. |
| `item.dust.spectral` | Pó de Essência Espectral | Cinza de vela que ninguém acendeu. Fria como mármore de manhã. |
| `item.dust.digital` | Pó de Essência Digital | Pontinhos quadrados que piscam fora de ordem, como tela com defeito. |
| `item.dust.fae` | Pó de Essência Feérica | Pó de asa, furta-cor. Some do frasco ao meio-dia e volta ao entardecer. |
| `item.dust.draconic` | Pó de Essência Dracônica | Lascas miúdas de escama, cada uma com uma brasa no meio. |
| `item.essence.fire` | Essência de Fogo | Uma chama do tamanho de uma unha, que arde sem pavio e sem pressa. |
| `item.essence.plant` | Essência de Planta | Gota verde e espessa. Derramada na calçada, racha o cimento em um dia. |
| `item.essence.water` | Essência de Água | Uma gota que não molha a mão e mesmo assim deixa sede. |
| `item.essence.earth` | Essência de Terra | Um seixo morno e liso. Pesa como se ainda fizesse parte do morro. |
| `item.essence.electric` | Essência Elétrica | Uma faísca que não apaga. Pula de um lado ao outro do frasco, contando. |
| `item.essence.metal` | Essência de Metal | Gota de metal que não esfria nem endurece. Reflete o que não está lá. |
| `item.essence.light` | Essência de Luz | Um brilho sem fonte. Dentro da bolsa, nada em volta fica mais claro. |
| `item.essence.shadow` | Essência de Sombra | Um escuro que cabe na mão. Pesa nas pálpebras de quem olha muito. |
| `item.essence.spectral` | Essência Espectral | Chama pálida que não queima. Inclina para quem sente falta de alguém. |
| `item.essence.digital` | Essência Digital | Um ponto que guarda um segredo e muda de lugar quando você pisca. |
| `item.essence.fae` | Essência Feérica | Luz de fim de tarde num frasco. Bate asa contra o vidro ao pôr do sol. |
| `item.essence.draconic` | Essência Dracônica | Brasa que respira, devagar. Lembra de um céu anterior a este. |
| `item.essence.trait.urban` | Essência de Traço Urbano | Cheira a asfalto quente e ônibus. Guarda o jeito de quem nasceu na rua. |
| `item.essence.trait.green` | Essência de Traço Verde | Cheira a grama cortada. Guarda o costume de procurar praça. |
| `item.essence.trait.water` | Essência de Traço Aquático | Fria, com gosto de margem. Guarda a mania de ficar perto de água. |
| `item.essence.trait.residential` | Essência de Traço Residencial | Morna como janela acesa. Guarda o hábito de voltar à mesma porta. |
| `item.essence.trait.lit` | Essência de Traço Iluminado | Zumbe como lâmpada de vitrine. Guarda a implicância com o escuro. |
| `item.essence.trait.sacred` | Essência de Traço Sagrado | Cheira a cera e pedra fria. Guarda o silêncio de quem entra devagar. |
| `item.essence.prismatic` | Essência Prismática | Todas as cores de uma vez, girando devagar. Rara, e as grandes obras pedem por ela. |
| `item.essence.crimson` | Essência carmesim | Vermelho de lua errada. Só existe para quem já chegou perto demais do outro lado. |
| `item.seal.simple` | Selo simples | Giz e ectoplasma num disco. Fecha, se a sua mão acertar o sinal de perto. |
| `item.seal.reinforced` | Selo reforçado | Duas Essências no miolo. Aceita um erro que o simples não aceitaria. |
| `item.seal.fire` | Selo de Fogo | Morno na palma. Eco de Fogo entra nele como quem volta para a brasa. |
| `item.seal.plant` | Selo de Planta | Tem nervura no verso. Eco de Planta se deita nele sem estranhar. |
| `item.seal.water` | Selo de Água | Sua frio na mão. Eco de Água escorre para dentro e fica. |
| `item.seal.earth` | Selo de Terra | Pesado e áspero. Eco de Terra assenta nele como pedra em muro. |
| `item.seal.electric` | Selo Elétrico | Dá um estalo ao sair da bolsa. Eco Elétrico pula nele antes de pensar. |
| `item.seal.metal` | Selo de Metal | Borda fria e afiada. Eco de Metal encaixa nele com um clique. |
| `item.seal.light` | Selo de Luz | Claro demais para olhar de frente. Eco de Luz pousa nele e sossega. |
| `item.seal.shadow` | Selo de Sombra | Fosco, sem reflexo nenhum. Eco de Sombra entra achando que é um canto. |
| `item.seal.spectral` | Selo Espectral | Cheira a vela apagada. Eco Espectral atende quando ele chama baixo. |
| `item.seal.digital` | Selo Digital | A borda pisca em passos. Eco Digital para de saltar quando o vê. |
| `item.seal.fae` | Selo Feérico | Só brilha no crepúsculo. Eco Feérico desce para ver de perto e não sobe mais. |
| `item.seal.draconic` | Selo Dracônico | Uma escama gravada no giz. Eco Dracônico reconhece e baixa a cabeça. |
| `item.tonic.focus` | Tônico de foco | Ervas e água pura. Cinco segundos a mais de sintonia, e não é placebo. |
| `item.ice_crystal` | Cristal de gelo | Gelo que o Véu deixou no chão. Seis pontas, nenhuma igual à outra. |
| `item.prism_shard` | Fragmento de luz | Um pedaço de arco-íris que ficou no chão quando o resto foi embora. |
| `item.dew_prism` | Prisma de orvalho | Orvalho preso num vidro facetado. Abre a luz da manhã em cores. |
| `item.meteorite` | Meteorito | Pedra que caiu ainda morna e não esfriou até hoje. |
| `item.rune` | Runa caída | Um sinal que choveu inteiro e ninguém sabe ler. |
| `item.wood` | Madeira | Galho seco e firme. A Horta corta aos poucos; a chuva congelante derruba de uma vez. |
| `item.sap` | Seiva | Escorre devagar e gruda no dedo. Tudo que é vivo sente o cheiro. |
| `item.glass_shard` | Caco de vidro | Resto de garrafa na calçada dos bares. Corta menos do que parece. |
| `item.feather` | Pena | De pombo ou de maritaca. Leve o bastante para o Véu carregar. |
| `item.dry_leaf` | Folha seca | Caiu no outono e ainda estala. Guarda o som da árvore que a soltou. |
| `item.ipe_flower` | Flor de ipê | Só cai de ipê florido, poucas semanas por ano. No chão dura um dia. |
| `item.vessel.glass` | Garrafa de vidro | Cacos de vidro refundidos, bons para guardar o que cai do céu. |
| `item.vessel.dark` | Frasco escuro | Vidro que não deixa a luz sair depois que entra. |
| `item.vessel.candle` | Pote de vela | Uma lata com cera de ectoplasma, que a fumaça errada acende sozinha. |
| `item.vessel.thermal` | Frasco térmico | Garrafa agasalhada em fibra, onde a neve esquece de derreter. |
| `item.rain_water` | Água de chuva | Chuva de verdade, guardada antes de tocar o chão. |
| `item.snow` | Neve | Neve do Véu, que não é fria na mão e derrete assim mesmo. |
| `item.snow_water` | Água de neve | O que sobra da neve quando ninguém a guardou direito. |
| `item.moonlight.new` | Luz de lua nova | O frasco parece vazio, e pesa mais do que vazio. |
| `item.moonlight.waxing` | Luz de lua crescente | Uma claridade fina que aumenta um pouco cada vez que você olha. |
| `item.moonlight.full` | Luz de lua cheia | Luz inteira, que atravessa a tampa e faz sombra dentro da bolsa. |
| `item.moonlight.waning` | Luz de lua minguante | Uma luz que vai embora devagar e leva junto o que estiver perto. |
| `item.rift_smoke` | Fumaça de Fenda | Fumaça que sobe para o lado errado e cheira a lugar nenhum. |
| `item.ref.consecrated_chalk` | Giz consagrado | Giz que passou a noite ao relento e agora risca até no ar. |
| `item.ref.white_clay` | Barro branco | Giz amolecido na chuva, que guarda a forma do que encostar nele. |
| `item.ref.quicklime` | Cal viva | Giz queimado de sol, que esquenta quando sente água por perto. |
| `item.ref.lustral_water` | Água lustral | Água pura que ouviu outra água e ficou mais quieta. |
| `item.ref.essence_salt` | Sal de Essência | Pó de Essência que a umidade juntou em grãos, todos do mesmo tamanho. |
| `item.ref.dried_herbs` | Ervas secas | Ervas que o sol secou sem tirar o cheiro. |
| `item.ref.braided_fiber` | Fibra trançada | Talos trançados no meio do mato, que apertam sozinhos o nó. |
| `item.ref.green_infusion` | Infusão verde | Erva e água deixadas na sombra de uma árvore até a água mudar de ideia. |
| `item.ref.cold_iron` | Ferro frio | Sucata que perdeu o calor do dia e não aceita outro. |
| `item.ref.living_rust` | Ferrugem viva | Ferrugem que a chuva acordou e que tinge o que tocar. |
| `item.ref.tin_mirror` | Espelho de lata | Lata polida ao sol até devolver mais luz do que recebeu. |
| `item.ref.still_ectoplasm` | Ectoplasma sereno | Ectoplasma que o sereno assentou, e que para de tremer na mão. |
| `item.comp.sigil_ink` | Tinta sigílica | Tinta que seca na forma do sinal, não na do traço. |
| `item.comp.seal_core` | Núcleo de selo | Um miolo de barro que lembra a última coisa que escutou. |
| `item.comp.ether_filament` | Filamento etéreo | Um fio que só aparece quando está esticado. |
| `item.comp.veil_weave` | Trama do Véu | Pano tingido de ferrugem, com mais dentro do que fora. |
| `item.comp.cold_setting` | Engaste de ferro frio | Uma garra de ferro que segura o que for posto nela, e não solta por educação. |
| `item.comp.sun_lens` | Lente de sol | Água presa entre dois espelhos, que mostra o meio-dia a qualquer hora. |
| `item.comp.focus_extract` | Extrato de foco | Três gotas escuras que deixam o resto do mundo mais devagar. |
| `item.comp.white_wax` | Lacre branco | Cera de cal e ectoplasma, que fecha uma coisa e avisa quem a abriu. |
| `item.comp.hidden_ink` | Tinta oculta | Escreve-se com ela no claro e só se lê no escuro. |
| `item.comp.waning_salt` | Sal minguante | Sal que desmancha o que não precisa mais ficar inteiro. |
| `item.amulet.summer.downpour` | Amuleto do Aguaceiro | Pinga sem parar e nunca molha o bolso. |
| `item.amulet.spring.sprout` | Amuleto do Broto | Um broto que nunca vira planta, e faz crescer o que estiver em volta. |
| `item.bag.satchel` | Bolsa de andarilho | Cabe mais do que parece, e pesa o mesmo. |
| `item.bag.deep` | Alforje do Véu | O fundo fica um pouco depois de onde a mão alcança. |
| `item.belt.bandolier` | Cinto de frascos | Quatro alças de pano, e nenhuma garrafa bate na outra. |
| `item.grimoire.field` | Grimório de campo | Caderno de capa de pano que anota sozinho onde você deixou as coisas. |
| `item.seal.sigil` | Selo sigílico | Selo de núcleo e tinta, que perdoa a mão que treme. |
| `item.seal.umbral` | Selo umbral | Um selo que o Eco só percebe quando já fechou. |
| `item.seal.moonlit` | Selo enluarado | Brilha fraco na mão, e os Feéricos vêm ver o que é. |
| `item.seal.haunt` | Selo de assombro | Frio ao toque, como maçaneta de casa vazia. |
| `item.tonic.vigil` | Tônico de vigília | Amargo, e o tempo passa mais devagar só de pensar em beber. |
| `item.tonic.rift` | Tônico de fumaça | Bebe-se de olhos fechados, e a sintonia espera você abrir. |
| `item.tonic.waxing` | Tônico crescente | Cada gole rende um pouco mais que o anterior. |
| `item.amulet.summer.thunder` | Amuleto da Trovoada | Vibra um segundo antes de cada trovão, até dos que não vêm. |
| `item.amulet.autumn.harvest` | Amuleto da Colheita | Um saquinho de pano que sempre tem lugar para mais um punhado. |
| `item.amulet.autumn.leaf` | Amuleto da Folha Seca | Uma folha que caiu e ficou parada no ar, à espera de onde pousar. |
| `item.amulet.winter.snow` | Amuleto de Neve | Neve que não derrete, presa em ferro, e que deixa o instante mais comprido. |
| `item.amulet.winter.mist` | Amuleto da Bruma | Embaça por dentro nas manhãs frias, e o erro some junto. |
| `item.amulet.spring.bloom` | Amuleto da Florada | Uma flor de ipê atrás de uma lente, aberta desde o dia em que foi fechada. |
| `item.jewel.meteor` | Anel de meteorito | Uma lasca de céu num aro de ferro, ainda morna no dedo. |
| `item.jewel.rune` | Pingente rúnico | Uma runa presa num galho, que muda de desenho quando ninguém olha. |
| `item.vehicle.bike` | Bicicleta do Véu | Quadro de ferro frio e aros que chiam baixinho. Não te leva mais longe, só mais bonito. |
| `item.vehicle.skate` | Skate do Véu | Tábua riscada de sigilos, rodas que soltam faísca no asfalto. Anda no seu passo, não no dele. |
| `item.vehicle.cart` | Carroça do Véu | Madeira velha, lanterna na frente e nada puxando. Aparece quando a rua passa depressa demais. |
| `item.furniture.shelf` | Estante de caixote | Caixotes de feira amarrados com fibra, onde o Armazém guarda mais do que cabia. |
| `item.furniture.sanctum` | Santuário de selos | Um nicho de madeira onde os selos descansam virados para a parede, e quem está neles dorme sem pressa. |
| `item.lot.floor_plank` | Piso de tábua | Tábuas de caixote aplainadas e encaixadas; rangem só onde você ainda não pisou. |
| `item.lot.floor_tile` | Piso de ladrilho | Cacos de calçada assentados em quadrados claros, frios no pé e fáceis de varrer. |
| `item.lot.wall` | Parede de cal | Entulho da rua rebocado com cal; segura um teto que a dobra não tem. |
| `item.lot.door` | Porta de tábua | Uma porta comum, de dobradiça que range, para o Véu saber onde um cômodo acaba. |
| `item.lot.window` | Janela de garrafa | Fundos de garrafa num caixilho de Sucata; do outro lado só tem lote, mas a luz atravessa. |
| `item.lot.lamp` | Lampião | Lata, pavio e vidro: acende sozinho quando o sol some lá fora. |
| `item.lot.candle` | Vela de pires | Três tocos de vela num pires, para o canto que o lampião não alcança. |
| `item.lot.rug` | Tapete de fibra | Fibra trançada tingida de azul; abafa o passo e esconde o chão da dobra. |
| `item.lot.vase` | Vaso de barro | Barro branco queimado com uma muda dentro, que cresce sem saber que não está na rua. |
| `item.lot.picture` | Quadro | Uma vista da cidade pintada de memória; cada vez que você olha, falta uma rua. |
| `item.lot.table` | Mesa de caixote | Tampo de tábua sobre dois caixotes, firme o bastante para um mapa aberto e um café. |
| `item.furniture.chest` | Baú | Madeira e cinta de ferro, onde cabe o que a Bolsa não aguenta carregar. |
| `item.work.garden` | Kit de horta | Galpão, cerca e canteiros desmontados. Plante numa praça ou num parque; firma em 24 h. |
| `item.work.mine` | Kit de mina | Escoras e trilho. Abre uma boca de mina onde o chão for público. |
| `item.work.forge` | Kit de forja | Tijolo e chaminé. A fumaça se vê de longe e a neve não fica por perto. |
| `item.work.observatory` | Kit de observatório | Cúpula de zinco e luneta. De noite, o céu cai mais perto. |
| `item.station.workbench` | Bancada | O tampo riscado de giz onde tudo que você fabrica começa. |
| `item.station.forge` | Forja | Tijolo, brasa e fole: o lugar de um Soot que gosta de calor. |
| `item.station.garden` | Horta | Um canteiro de terra da rua, que um Frond mantém verde sem chuva nenhuma. |
| `item.station.still` | Destilaria | Caldeira de cobre e bico torto, onde um Rill conta a água gota a gota. |
| `item.station.cellar` | Adega | Dois barris virados para o escuro, do jeito que um Shade prefere. |
| `item.station.archive` | Arquivo | Gavetas de fichas que um Wisp folheia a noite inteira sem acender a luz. |
| `item.station.sealworks` | Fábrica de selos | Uma prensa de ferro que um Rust opera sem errar o compasso. |
| `item.gadget.whisper.mundane` | Fone de sussurros | Um lado só funciona. É o lado que escuta os rastros. |
| `item.gadget.whisper.enchanted` | Fone de confidências | Repete baixinho o que passou por ali, e de que lado foi. |
| `item.gadget.whisper.arcane` | Fone das coisas caladas | Ouve o rastro antes de ele existir. Não toca música. |
| `item.gadget.powerbank.mundane` | Powerbank de ectoplasma | Guarda Ectoplasma para fazer selo simples na rua. Esquenta frio. |
| `item.gadget.powerbank.enchanted` | Bateria assombrada | Cabe mais Ectoplasma do que carga. Faz selo reforçado em campo. |
| `item.gadget.powerbank.arcane` | Pilha do outro lado | Nunca descarrega de todo. Faz qualquer selo que você saiba, na rua. |
| `item.gadget.uv.mundane` | Lanterna UV | À noite, mostra Ecos escondidos bem de perto. De dia, só poeira. |
| `item.gadget.uv.enchanted` | Lanterna de luz negra | A luz dela não ilumina nada, mas o que se esconde brilha de volta. |
| `item.gadget.uv.arcane` | Lanterna de meia-noite | Acende uma meia-noite pequena na sua mão. Nada se esconde nela. |
| `item.gadget.steps.mundane` | Relógio de passos | Conta os passos e devolve um pouco deles em Pó de Essência. |
| `item.gadget.steps.enchanted` | Relógio de sola gasta | Não marca hora. Marca o chão, e o chão paga melhor. |
| `item.gadget.steps.arcane` | Relógio de léguas | Lembra de cada passo que você deu, e cobra do Véu por todos. |
| `item.gadget.scanner_adv` | Scanner avançado | Lê rastros mais velhos e mais fundos, e diz de quem eram. |
| `item.gadget.echo_lantern` | Lanterna ecoante | Fone e lanterna num corpo só: o que ela ilumina, você também ouve. |
| `item.gadget.veil_eye` | Olho do Véu | Fone, lanterna e scanner. Ele pisca sozinho, e nunca junto com você. |
| `item.gem.ruby.raw` | Rubi bruto | Pedra turva e morna. Parece que tem alguém soprando dentro. |
| `item.gem.sapphire.raw` | Safira bruta | Um seixo azul que continua molhado depois de seco. |
| `item.gem.emerald.raw` | Esmeralda bruta | Verde por dentro da casca. Se ficar no escuro, tenta brotar. |
| `item.gem.topaz.raw` | Topázio bruto | Dá um estalo no dedo de quem pega sem avisar. |
| `item.gem.onyx.raw` | Ônix bruto | Uma pedra escura que faz sombra até debaixo do sol a pino. |
| `item.gem.diamond.raw` | Diamante bruto | Parece caco de vidro, até a luz entrar e não achar a saída. |
| `item.gem.amethyst.raw` | Ametista bruta | Roxa como o Véu. Fica mais fria quando ele chega perto. |
| `item.gem.amber.raw` | Âmbar bruto | Resina velha de árvore que não existe mais. Tem algo dentro. |
| `item.gem.ruby.cut` | Rubi lapidado | Cada faceta guarda uma brasa. Puxa para o Fogo. |
| `item.gem.sapphire.cut` | Safira lapidada | Lapidada, parece funda. Puxa para a Água. |
| `item.gem.emerald.cut` | Esmeralda lapidada | As facetas têm nervura, como folha. Puxa para a Planta. |
| `item.gem.topaz.cut` | Topázio lapidado | Zumbe baixo quando encosta em metal. Puxa para o Elétrico. |
| `item.gem.onyx.cut` | Ônix lapidado | Polido, não reflete ninguém. Puxa para a Sombra. |
| `item.gem.diamond.cut` | Diamante lapidado | Devolve mais luz do que recebeu. Puxa para a Luz. |
| `item.gem.amethyst.cut` | Ametista lapidada | Acalma o que o Véu deixa em você. Puxa para o Espectral. |
| `item.gem.amber.cut` | Âmbar lapidado | Dá para ver o que ficou preso nele. Puxa para a Terra e os fósseis. |
| `item.ring.ruby` | Anel de rubi | Aro de ferro frio que nunca esfria de todo. O Fogo escuta melhor. |
| `item.ring.sapphire` | Anel de safira | Deixa o dedo úmido. A Água reconhece e chega mais perto. |
| `item.ring.emerald` | Anel de esmeralda | Aperta um pouco na primavera. A Planta confia em quem usa. |
| `item.ring.topaz` | Anel de topázio | Arrepia o pelo do braço. O Elétrico para de pular tanto. |
| `item.ring.onyx` | Anel de ônix | No escuro não se acha o anel no dedo. A Sombra acha você. |
| `item.ring.diamond` | Anel de diamante | Risca qualquer vidro e clareia o bolso. A Luz se demora nele. |
| `item.ring.amethyst` | Anel de ametista | Esfria quando o Véu chega perto. O Espectral respeita o aviso. |
| `item.ring.amber` | Anel de âmbar | Pesa mais perto de um fóssil. A Terra entrega o que guardou. |
| `item.offering.herbs` | Ramo molhado | Ervas amarradas e borrifadas. Quem mora em lugar verde aceita. |
| `item.offering.scrap` | Ex-voto de lata | Uma figurinha de sucata riscada a giz. Não se parece com ninguém. |
| `item.offering.glass` | Lamparina de caco | Um caco com cera e pavio. Acende sozinha quando alguém chega. |
| `item.lure.common` | Isca de quintal | Um cheiro de sinal preso num pote. Chama o que estiver por perto. |
| `item.lure.vigil` | Isca de vigília | Fica acesa enquanto você dorme. O que vem de noite não faz barulho. |
| `item.tool.detector` | Detector de subsolo | Treme mais depressa quando você anda para o lado certo. |
| `item.tool.spade.scrap` | Pá de sucata | Cava o raso e nada mais. Entorta, e você desentorta. |
| `item.tool.pick.copper` | Picareta de cobre | Abre a segunda camada. Fica verde se você demorar a voltar. |
| `item.tool.pick.tin` | Picareta de estanho | Abre a segunda camada. Leve, e chora baixinho quando dobra. |
| `item.tool.pick.iron` | Picareta de ferro | Abre a terceira camada. Bate forte e racha o que não devia. |
| `item.tool.pick.lead` | Picareta de chumbo | Abre a terceira camada. Pesada e surda: nem o eco responde. |
| `item.tool.brush` | Pincel de pena | Lento e seguro. Tira a terra sem acordar o que está nela. |
| `item.bone` | Osso | Ninguém sabe de que bicho. A cidade tem mais disso do que admite. |
| `item.ore.copper` | Minério de cobre | Pedra com veio alaranjado. Aparece logo abaixo da calçada. |
| `item.ore.tin` | Minério de estanho | Cinza e sem graça por fora. É o que segura a solda da cidade. |
| `item.ore.iron` | Minério de ferro | Vermelho de uma ferrugem que ainda não aconteceu. |
| `item.ore.lead` | Minério de chumbo | Pesa o dobro do que parece e não deixa o sinal passar. |
| `item.ingot.bone` | Osso calcinado | Osso queimado até ficar branco e leve. Risca como giz. |
| `item.ingot.copper` | Lingote de cobre | Barra morna, cor de fio desencapado. Conduz o que você pedir. |
| `item.ingot.tin` | Lingote de estanho | Barra clara e mole. Estala quando dobra, como se reclamasse. |
| `item.ingot.iron` | Lingote de ferro | Barra escura e honesta. Enferruja se ninguém olhar para ela. |
| `item.ingot.lead` | Lingote de chumbo | Barra fosca que afunda na bolsa. Guarda segredo melhor que cofre. |
| `item.fossil.dickinsonia.chip` | Lasca de Dickinsonia | Pedaço de um oval riscado em gomos. Falta o resto do desenho. |
| `item.fossil.dickinsonia` | Dickinsonia | Oval em gomos, sem boca nem olho. A primeira coisa que o Véu disse. |
| `item.fossil.charnia.chip` | Lasca de Charnia | Um pedaço de pena de pedra. Nenhum pássaro existia ainda. |
| `item.fossil.charnia` | Charnia | Uma fronde presa ao fundo de um mar sem luz. O Véu ensaiando folha. |
| `item.fossil.tribrachidium.chip` | Lasca de Tribrachidium | Um braço curvo de três. Os outros dois ficaram na pedra. |
| `item.fossil.tribrachidium` | Tribrachidium | Três braços em espiral num disco. Os Trinta assinando a pedra. |
| `item.furniture.fossil_table` | Mesa de fósseis | Junta lascas até fechar o fóssil. Inteiro, ele acorda um Eco antigo. |
| `item.core.bench` | Núcleo de bancada | Um nó da madeira que guardou todas as marcas de faca. |
| `item.core.alembic` | Núcleo de alambique | A última gota, a que nunca caiu. |
| `item.core.sigil_forge` | Núcleo de forja | Uma brasa que aprendeu a forma dos sigilos. |
| `item.core.workshop` | Núcleo de oficina | O parafuso que sobra toda vez que você remonta. |
| `item.core.oratory` | Núcleo de oratório | O toco de uma vela que alguém acendeu por você. |
| `item.salt` | Sal grosso | Sal de porta e de canto. O que é ruim não passa por cima. |
| `item.wax` | Cera | Sobra de vela de promessa. Guarda o pedido de quem acendeu. |
| `item.station.generator` | Gerador | Uma caixa que zumbe na parede. Um Hum dentro, e tudo em volta anda mais depressa. |
| `item.station.pit` | Lavra | Um buraco com escora e balde. Um Clod desce, e volta com o que o bairro tem embaixo. |
| `item.station.lapidary` | Lapidação | Um rebolo e uma janela. Um Glare acha o ângulo em que a pedra aceita o corte. |
| `item.station.relay` | Relé | Um trilho fino que passa atrás das outras estações. Um Bit leva tudo antes de você pedir. |
| `item.station.veilgarden` | Jardim do Véu | Um canteiro que não obedece ao calendário. Um Sprig decide o que floresce. |
| `item.station.oldfurnace` | Fornalha antiga | Uma boca de tijolo mais velha que a casa. Um Wyrm sopra, e um metal esquece que era outro. |
| `item.work.shrine` | Kit de santuário | Nicho, sal e vela embrulhados num pano. Pesa menos do que devia. |
| `item.work.dam` | Kit de represa | Tábuas, argila e uma comporta pequena. Molha a bolsa por dentro. |
| `item.work.antenna` | Kit de antena | Um mastro em três partes e um rolo de fio. Já pega alguma coisa, dobrado. |
| `item.work.weather` | Kit de estação | Cata-vento, biruta e um caderno de chuva em branco. |
| `item.rift.thread` | Fio de cicatriz | Linha violeta que sobra quando o Véu fecha. Ainda puxa para o lado de lá. |
| `item.rift.glass` | Vidro de Fenda | Caco escuro e frio. Olhando por ele, a rua aparece um pouco mais velha. |
| `item.rift.seed` | Semente de asfalto | Brotou no piche e não quer terra. Racha o que estiver em cima. |
| `item.rift.brine` | Sal de maré | Crosta branca deixada por água que nunca foi do mar. |
| `item.rift.slag` | Escória mole | Metal e pedra que derreteram juntos e não terminaram de esfriar. |
| `item.rift.static` | Estática presa | Um chiado que ficou sólido. Arrepia o braço de quem segura. |
| `item.rift.scale` | Escama fria | Maior que a sua mão. Fria por fora, com uma brasa no meio que não apaga. |
| `item.rift.glint` | Reflexo solto | Um brilho sem vidro nem água por trás. Não ilumina a mão que o segura. |
| `item.rift.silence` | Silêncio coalhado | Pesa mais do que parece. Perto dele, a própria voz chega atrasada. |
| `item.rift.cobble` | Pedra que respira | Um paralelepípedo morno. Deixado no chão, sobe e desce bem devagar. |
| `item.rift.wax` | Cera sem chama | Cera que escorreu de vela nenhuma. Tem cheiro de pavio recém-apagado. |
| `item.rift.dusk` | Pó de crepúsculo | Pó rosado que só se vê com o sol baixo. No resto do dia, o frasco parece vazio. |
| `item.ore.silver` | Minério de prata | Veio claro em pedra escura. Embaça quando alguém mente por perto. |
| `item.ore.tungsten` | Minério de tungstênio | Pedra cinza que pesa como culpa. A brasa comum nem a amorna. |
| `item.ore.gold` | Minério de ouro | Pintas amarelas no cascalho. O único brilho da terra que não é do Véu. |
| `item.ore.platinum` | Minério de platina | Grãos brancos e frios. Não mancham, não gastam e não aceitam apelido. |
| `item.ore.aerolite` | Aerólito | Caiu onde uma Fenda foi fechada. Tem crosta queimada e miolo de céu. |
| `item.ore.zax` | Ferro de ZAX bruto | Vem do fundo das Fendas. Fogo comum não o derrete; só Essência de Fogo. |
| `item.ingot.silver` | Lingote de prata | Barra clara que escurece no ar. Polida, mostra o que estava atrás de você. |
| `item.ingot.tungsten` | Lingote de tungstênio | Barra pequena e pesada demais. Aguenta o calor que desmancha as outras. |
| `item.ingot.gold` | Lingote de ouro | Barra mole e morna. Nunca enferruja, por isso o Véu não a entende. |
| `item.ingot.platinum` | Lingote de platina | Barra branca, fria até no bolso. Guarda o fio muito depois do último golpe. |
| `item.ingot.aerolite` | Lingote de aerólito | Metal riscado por dentro em linhas cruzadas. Deitado, aponta sempre para cima. |
| `item.ingot.zax` | Lingote de ferro de ZAX | Barra negra de veios acesos. Continua quente longe da forja, e sabe disso. |
| `item.tool.pick.silver` | Picareta de prata | Abre a quarta camada. O golpe soa limpo, como sino pequeno. |
| `item.tool.pick.tungsten` | Picareta de tungstênio | Desce até a quarta camada. Não perde o fio nem lascando pedra viva. |
| `item.tool.pick.gold` | Picareta de ouro | Chega à quinta camada. Mole na mão, mas a terra cede por respeito. |
| `item.tool.pick.platinum` | Picareta de platina | Alcança a quinta camada. Fria e exata: racha só onde você mirou. |
| `item.tool.pick.aerolite` | Picareta de aerólito | Fura a sexta camada. Cai mais pesada do que sobe, lembrando de onde veio. |
| `item.tool.pick.zax` | Picareta de ZAX | Rompe a sétima camada. A ponta fica em brasa e a parede se afasta dela. |
| `item.rod.reed` | Vara de galho | Galho, fibra e um anzol de sucata. Tira da água e do Véu raso o que pesa pouco. |
| `item.rod.cold` | Vara de ferro frio | Vergalhão fino que verga e não volta torto. Aguenta peso médio e desce mais no Véu. |
| `item.rod.deep` | Vara de prumo | Ponteira de metal nobre e carretel de filamento. Alcança o fundo do Véu. |
| `item.bait.dough` | Bolinha de erva | Erva amassada com água. Peixe de lagoa não resiste, e o do Véu ignora. |
| `item.bait.glow` | Isca de sereno | Um pingo de ectoplasma com Pó dentro. Brilha debaixo do asfalto. |
| `item.bait.fly` | Mosca de pena | Pena amarrada em fibra, com jeito de inseto. Chama o peixe mais raro do lugar. |
| `item.bait.call` | Isca de chamado | Osso, Essência e extrato num nó só. O que morde é grande e vem em fases. |
| `item.line.ether` | Linha etérea | Filamento encerado que estica antes de partir. Perdoa a mão pesada. |
| `item.float.bell` | Boia de guizo | Bolota de cera com pena e um guizo de lata. Toca um instante antes da mordida. |
| `item.fish.tetra` | Lambari de bueiro | Pequeno, prateado e ligeiro. Vive onde a enxurrada desemboca. |
| `item.fish.tilapia` | Tilápia de lagoa | Gorda e desconfiada. Conhece de cor o horário de quem joga pão. |
| `item.fish.pleco` | Cascudo de galeria | Couraça escura e boca de ventosa. Sobe a parede do canal em noite de chuva. |
| `item.fish.wolf` | Traíra de represa | Dentes de serra e paciência nenhuma. Arranca de uma vez e depois cansa. |
| `item.fish.carp` | Carpa de chafariz | Velha, dourada e lenta. Engoliu cada moeda e cada pedido que caíram ali. |
| `item.fish.static` | Peixe-chiado | Escama de tela fora do ar. Faz o ruído de rádio entre duas estações. |
| `item.fish.shade_sardine` | Sardinha de sombra | Nada em cardume na sombra dos postes. Ao sol, fica do tamanho de um risco. |
| `item.fish.lamp` | Peixe-lanterna | Carrega uma luz de mercúrio na testa. Apaga quando percebe que foi visto. |
| `item.fish.wire_catfish` | Bagre de fiação | Barbilhões de fio desencapado. Dá um choque pequeno em quem o segura errado. |
| `item.fish.neon_eel` | Enguia de neon | Um tubo aceso que não para quieto. Cada volta pisca numa cor de letreiro. |
| `item.fish.ecto_puffer` | Baiacu de ectoplasma | Incha quando sobe e fica quase transparente. Dentro dele flutua algo menor. |
| `item.fish.key` | Peixe-chave | Espinha em dentes de chave. Serve numa porta que você ainda não encontrou. |
| `item.fish.asphalt_ray` | Raia de asfalto | Larga, chata e pesada como tampa de bueiro. Dorme sob as faixas de pedestre. |
| `item.fish.coelacanth` | Celacanto de outro céu | Resto vivo de um Aethyr que fechou. Olha para você como para algo recente. |
| `item.altar.sacred` | Altar sagrado | Um pires de sal, três tocos de vela e um risco de giz. Dura uma prece, e basta. |
| `item.altar.dark` | Altar sombrio | Ossos em cruz sobre lacre branco. Onde é armado, o chão lembra de ter sido cova. |
| `item.altar.well` | Altar de poço | Tigela de barro que nunca enche. Enquanto durar, toda água por perto responde. |
| `item.altar.garden` | Altar de canteiro | Um torrão com ervas fincadas de pé. Por um instante, a calçada cheira a mato. |
| `item.altar.furnace` | Altar de fornalha | Tijolo de cal e ferro com uma brasa dentro. Estala como galpão de fábrica. |
| `item.altar.antenna` | Altar de antena | Vareta de lata num pé de ferro. Pega um sinal que ninguém transmite. |
| `item.seal.transcription` | Selo de Transcrição | Selo em branco, sem Eco dentro. Copia uma magia para o grimório e se desfaz. |
| `item.essence.divine` | Essência Divina | O que sobra quando um Soberano é contido. Pesa na bolsa como um nome próprio. |
| `item.core_major` | Núcleo de Entidade | O miolo de uma Entidade Maior destilada. Ainda bate, devagar e fora do ritmo. |
| `item.relic.aethyr_seal` | Selo de Aethyr | Disco de aerólito e tinta prismática. Os sigilos falsos se entregam diante dele. |
| `item.relic.shroud` | Mortalha cerzida | Pano do Véu costurado com fio de enguia. O que tenta entrar em você fica nela. |
| `item.relic.astrolabe` | Astrolábio de rua | Aro de aerólito com ponteiro de ZAX. Mede a cidade como se ela fosse céu. |
