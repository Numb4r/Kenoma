# Balanceamento: o ritmo de 90 dias

Quanto tempo o jogo leva para quem joga de verdade, medido com as regras reais: `app/tool/progressao.dart` cria um jogador novo,
anda por ruas de Campinas, coleta, fabrica, sintoniza com a mão de um jogador mediano, faz os pedidos do fórum e da semana, funde,
sela Fendas e entra em Incursões. Nenhuma fórmula é copiada: ele chama as mesmas funções que o app.

```
cd app
PERFIS=35 SO=shaman.false DIAS=90 flutter test tool/progressao_rodar.dart   # um perfil; sem as variáveis, todos
SEMENTE=2 PERFIS=60 flutter test tool/progressao_rodar.dart             # outro jogador simulado
```

## O alvo e o resultado

O GDD pede, a 35 minutos por dia: nível 5 no 2º dia, 12 na 2ª semana, 20 por volta do dia 25, 30 por volta do 50 e 40 por volta do
90, com folga de 20%.

| Nível | Alvo (dia) | Com folga | Medido, 35 min |
|---|---|---|---|
| 5 | 2 | até 3 | 1 a 2 |
| 12 | 8 a 14 | até 17 | 11 a 12 |
| 20 | 25 | 20 a 30 | 28 a 30 |
| 30 | 50 | 40 a 60 | 52 a 54 |
| 40 | 90 | 72 a 108 | 83 a 87 |

As colunas de 5 a 40 dizem em que dia o jogador chega a cada nível; `–` é que não chegou em 90 dias.

| Min/dia | Escola | Casa | 5 | 12 | 20 | 30 | 40 | Nível no dia 90 | XP/dia | Sintonias ganhas | Acerto | Rituais | Fendas | Incursões |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 15 | Selador | sem | 2 | 17 | 44 | 84 | – | 31 | 1019 | 552 | 82% | 0 | 0 | 0 |
| 15 | Selador | com | 2 | 18 | 45 | 87 | – | 30 | 978 | 509 | 79% | 0 | 0 | 0 |
| 15 | Xamã Urbano | sem | 2 | 17 | 43 | 82 | – | 31 | 1020 | 510 | 75% | 0 | 0 | 0 |
| 15 | Xamã Urbano | com | 2 | 17 | 44 | 85 | – | 31 | 991 | 492 | 75% | 0 | 0 | 0 |
| 15 | Tecnomante | sem | 2 | 17 | 44 | 85 | – | 31 | 1000 | 541 | 82% | 0 | 0 | 0 |
| 15 | Tecnomante | com | 2 | 18 | 44 | 86 | – | 31 | 987 | 518 | 79% | 0 | 0 | 0 |
| 35 | Selador | sem | 1 | 11 | 28 | 52 | 84 | 40 | 1604 | 1087 | 72% | 0 | 1 | 6 |
| 35 | Selador | com | 1 | 11 | 29 | 53 | 83 | 40 | 1616 | 1092 | 74% | 0 | 1 | 9 |
| 35 | Xamã Urbano | sem | 2 | 11 | 28 | 53 | 85 | 40 | 1574 | 953 | 63% | 1 | 1 | 5 |
| 35 | Xamã Urbano | com | 2 | 11 | 28 | 53 | 85 | 40 | 1586 | 968 | 64% | 1 | 1 | 7 |
| 35 | Tecnomante | sem | 2 | 12 | 29 | 53 | 85 | 40 | 1575 | 1071 | 72% | 0 | 1 | 6 |
| 35 | Tecnomante | com | 2 | 12 | 30 | 54 | 87 | 40 | 1532 | 1037 | 72% | 0 | 0 | 6 |
| 60 | Selador | sem | 1 | 9 | 21 | 38 | 56 | 40 | 2483 | 1623 | 67% | 2 | 9 | 25 |
| 60 | Selador | com | 1 | 9 | 20 | 36 | 55 | 40 | 2493 | 1614 | 68% | 1 | 9 | 28 |
| 60 | Xamã Urbano | sem | 1 | 8 | 20 | 37 | 57 | 40 | 2548 | 1484 | 57% | 1 | 10 | 26 |
| 60 | Xamã Urbano | com | 1 | 9 | 21 | 39 | 58 | 40 | 2378 | 1205 | 57% | 2 | 11 | 22 |
| 60 | Tecnomante | sem | 1 | 9 | 21 | 37 | 57 | 40 | 2483 | 1628 | 68% | 2 | 10 | 23 |
| 60 | Tecnomante | com | 1 | 9 | 21 | 37 | 56 | 40 | 2507 | 1597 | 69% | 2 | 11 | 28 |

**A distância entre as escolas.** Com a mesma semente, a maior é de 5%. Uma rodada só varia uns 6% para cada lado, então a comparação que
vale é a média de três jogadores (60 minutos, com casa, sementes 1, 2 e 3): Selador 2.487, Tecnomante 2.448 e Xamã 2.417 de XP por dia.
O Xamã fica 3% atrás; o limite é 15%.

Quem joga 15 minutos chega ao 30 ou 31 em 90 dias e ainda não vê Fenda nem Incursão. É esperado: elas pedem tempo de rua.

## O que mudou nos dados

- **Curva de nível** (`balance.json`, `player_curve`): 60 e 140 nos dois primeiros níveis e, do 3 em diante, 700 × n^0,55. A do GDD
  chegava ao 12 em menos de uma semana, e o texto pede duas. O ganho de cada atividade ficou como estava.
- **Fendas** (`fase3.json`, `points.rift`): 50% de chance por célula de uns 1,1 km, por quinzena.
- **Pó vira Essência na Destilaria**, dez para um (`recipes.json`, `recipe.still.essence.*`). A Fenda pede Essência do tipo dela, e a
  Dracônica só vem de criatura de eclipse e de chuva de meteoros.
- **Raízes, a primeira linha do Xamã** (`fase3.json`, `lines`): 5% de tolerância e 6% de progresso no lugar de dois bônus que não
  ajudavam na rua. Antes, a escola ficava até 17% atrás das outras.
- **Mina** (`home.json`): minério das faixas 2 e 3 e uma gema bruta, no lugar de só sal e giz.

## Os gargalos

- **Giz e ectoplasma** decidem quantos selos saem, e quem passa o dia sem selo vive de Fagulha e de pedido. É o freio do ritmo, e não
  uma parede: os dois voltam todo dia.
- **O acerto no dial se multiplica.** A captura devolve o Ectoplasma do selo, e a falha não. Uma escola que erra um pouco mais faz bem
  menos capturas, e foi assim que o Xamã ficava para trás.
- **Nenhum material trava a história.** As mensagens dos quatro atos chegam pelo nível e pelo que o jogador viu, e nenhuma cobra
  material. Todo perfil termina os 90 dias sem ficar preso.

## O que o simulador não prova

- A mão dele é mediana e constante. Um jogador bom fecha mais, e um novato, menos, sobretudo nos três primeiros dias.
- Ele não usa vínculo com moradores, expedições, companheiro, pescaria, altares nem o Mercador: o ritmo real tende a ser um pouco mais
  rápido.
- Ele sai sempre do mesmo ponto, no Centro. Um bairro com menos ruas e menos Fendas rende menos.
- Diversão. Isso é o item `100-ritmo` do checklist.
