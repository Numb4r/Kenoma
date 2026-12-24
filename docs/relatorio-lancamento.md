# Relatório do lançamento · 1.0.0-rc.1

O jogo das fases 0 a 3 está de pé, do nível 1 ao 40, offline, com uma build para você e outra para os amigos. Os itens de M0 a M10
estão feitos e nenhum ficou bloqueado. **Nada foi testado no moto g54 nem na rua**: o que segue passou nos testes automáticos e, onde
diz, no emulador. É um candidato, e não a versão final.

## Marcos

| Marco | Itens | Feitos | Bloqueados | Sobras |
|---|---|---|---|---|
| M0 · Base | 5 | 5 | 0 | 0 |
| M1 · Kit de interface | 4 | 4 | 0 | 0 |
| M2 · Arte | 11 | 11 | 0 | 0 |
| M3 · Telas | 7 | 7 | 0 | 0 |
| M4 · Revisão das fases 0 e 1 | 6 | 6 | 0 | 0 |
| M5 · Fase 2 | 13 | 13 | 0 | 0 |
| M6 · Fase 3 | 21 | 21 | 0 | 0 |
| M7 · História | 5 | 5 | 0 | 0 |
| M8 · Som | 4 | 4 | 0 | 0 |
| M9 · Equilíbrio e robustez | 6 | 6 | 0 | 0 |
| M10 · Candidato | 8 | 8 | 0 | 0 |

A prova de cada item está em `docs/lancamento.md`.

## O que não está pronto, ou ninguém viu ainda

- **Celular e rua.** Bateria, GPS andando, leitura ao sol, som no alto-falante, tempo de quadro e memória. O roteiro tem 25 itens, e há mais dois da rc.1.
- **Estes três APKs exatos nunca abriram num aparelho.** Eles são para celular (arm64). No emulador rodou o mesmo código da `campinas`,
  em release, compilado para o processador dele.
- **Uma abertura travou em "Carregando mapa" no emulador.** A tela parou no primeiro quadro, com erros do vídeo do notebook no log, e
  pouco depois o emulador caiu. Com o vídeo por software foram 20 aberturas boas em 20. Tudo aponta para o emulador, mas não provei:
  confira com `100rc-abrir`. Uma instalação nova também registrou uma queda do Android antes de o código do jogo começar, que não se
  repetiu em nove aberturas seguidas.
- **Várias ações do fim de jogo só passaram em teste.** Capturar um Arquétipo por vínculo, montar Artificial e Implante, pôr um
  Guardião, usar o Relicário, terminar o rito de uma Corrompida e trocar de escola pela Reconsagração. A lista é o item
  `0330-so-teste` do checklist.
- **A build `amigos` ainda não baixa nada.** Ela depende do catálogo assinado, que só você publica. Contra um servidor local, baixou
  tudo e abriu sem internet. A `campinas` funciona já.
- **São Paulo não tem o chão de uso do solo.** Lá vale o chão neutro do bioma.
- **O ritmo de 90 dias é de um jogador simulado**, com a mão mediana e sempre saindo do Centro.
- **Pontos do mundo ficam no eixo da rua.** O toque alcança da calçada, e é o que mais merece atenção na rua (`100-acesso`).

## O que decidi sozinho e você deveria rever primeiro

1. **Curva de nível nova.** A do GDD chegava ao 12 em menos de uma semana.
2. **Fendas mais frequentes** (50% por célula de 1,1 km, por quinzena) **e Pó que vira Essência** na Destilaria, dez para um.
3. **Raízes, a primeira linha do Xamã, agora ajuda no dial** (5% de tolerância e 6% de progresso), para a escola não ficar para trás.
4. **O instrumento é uma ocarina**, com nome provisório, e as oito canções usam a opção A.
5. **A história:** o grimório volta no 19, o Familiar lembra o nome no 38 em glifos, e a escolha do 40 muda só o título.
6. **O celular no silencioso cala o jogo inteiro**, mesmo com fone. As notas do instrumento continuam.
7. **O backup automático do Android não leva posição.** Quem troca de aparelho escolhe de novo o lugar da casa.
8. **Dungeon paga na entrada da semana.** Sair no meio não dá outra tentativa com prêmio.
9. **Três sabores de build**, e não dois: `dono`, `amigos` e `campinas`.
10. **O 2 e o 5 da fonte foram redesenhados**, porque se confundiam.

Todas as decisões, com o lugar onde se troca cada uma, estão em `docs/decisoes-lancamento.md`.

## Arte que ficou a antiga

- **Criaturas em que o redesenho só empatou:** Prismkin, Humoth, Noonglass, e a Entidade e o Arquétipo de Glare e de Sprig. A regra era
  trocar só se melhorasse. O ponto fraco de Glare e Sprig continua nessas formas.
- **Móveis de frente da casa** (mesa, estante, bancada, forja e outros): a paleta nova já os integrou ao resto.
- **Entraram, mas são os mais fracos do conjunto novo:** Choronzon, âmbar lapidado, topázio bruto, a armadilha armada e as plantas do
  Jardim do Véu.

## Antes e depois

| | 0.30/0.31 | 1.0.0-rc.1 |
|---|---|---|
| Testes da suíte principal | 2.290 | 2.499 |
| APK | 179,7 MB, um só | dono 139,6 MB, amigos 47,1 MB, campinas 61,7 MB |
| Abertura no emulador, build de profile | 1,22 s | 1,22 s |
| Tráfego no centro, por quadro | 79 µs | 72 µs |
| Cobertura do clima, por bloco | 7,09 ms | 5,96 ms |
| Obras no quadro | 0,474 ms | 0,471 ms |

A 35 minutos por dia, o jogador simulado chega ao nível 12 no dia 11 ou 12, ao 20 entre o 28 e o 30, ao 30 entre o 52 e o 54 e ao 40 entre
o 83 e o 87. A tabela inteira está em `docs/balanceamento.md`.

## Onde estão os APKs

Em `/home/yuri/Documentos/kenoma-apks/1.0.0-rc.1/`, fora do git, feitos do commit `0a8b5e5` e assinados com a chave de release:

| Arquivo | SHA-256 |
|---|---|
| `kenoma-1.0.0-rc.1-dono.apk` | `ed92af7da8e72f0658a899c97187d1b51408a7bfc1015a0fa38b2b4dcadc6be0` |
| `kenoma-1.0.0-rc.1-amigos.apk` | `69b2a361911b21c008bee5bb402d9ddaebbffed6f16cd44b2894deac85e8ca1c` |
| `kenoma-1.0.0-rc.1-campinas.apk` | `8aafb77021bcc0508d2fc42cd81d22fb4db46da946867a8304bfd22767ef8da0` |

A inspeção aprovou o `amigos` e o `campinas`: nenhuma das 10 marcas do debug está neles, e todas estão no do dono.

## O que só você pode fazer, em ordem

1. Instalar a `dono` por cima da 0.30.4 no moto g54, depois de exportar um backup, e fazer o roteiro do topo de
   `docs/checklist-celular.md`.
2. Medir abertura, quadro e memória com `docs/medicao-celular.md`.
3. Conferir se há backup recente das chaves fora do notebook.
4. Mandar a `campinas` para um ou dois amigos.
5. Rever as dez decisões acima.
6. Decidir se congela a época 12 e publicar o catálogo de regiões. O passo a passo está em `docs/distribuicao.md`.
7. Juntar a `lancamento` na `main` e criar a `1.0.0`.
