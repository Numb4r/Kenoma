# Medição no moto g54

Desempenho só vale no celular, em build de **release** ou **profile**: a de debug é várias vezes mais lenta, e o emulador não
conta. Leva uns 20 minutos, sem cabo de carga e com o aparelho frio (parado há 10 minutos). Use a build do dono: a dos amigos
não tem o menu de debug, e o resto do código é o mesmo.

## 1. Tamanho

`ls -l` no APK. A linha de base é a 0.30.4: **179.745.924 bytes** (tudo dentro, três arquiteturas). Os números da 1.0 estão em
`docs/relatorio-lancamento.md`.

## 2. Abertura

Com o aparelho no cabo e liberado, feche o jogo e abra cinco vezes; vale a mediana:

```
for i in 1 2 3 4 5; do
  adb -s ZF524FMMGF shell am force-stop com.numb4r.kenoma; sleep 3
  adb -s ZF524FMMGF shell am start -W -n com.numb4r.kenoma/.MainActivity | grep TotalTime
done
```

Meta: até 1.500 ms até o primeiro quadro. Conte à parte, no relógio, quanto o mapa leva para aparecer: até 3 s.

## 3. Quadros

No debug, aba Sistema: **Zerar o tempo dos quadros**, faça a cena por um minuto, volte e leia **Tempo dos quadros**. Encoste
o dedo de vez em quando: parado, o aparelho baixa o relógio da GPU e o número sobe sem ser culpa do jogo.

| Cena (um minuto) | Montar p50 / p95 | Desenhar p50 / p95 | Acima de 16,7 ms |
|---|---|---|---|
| Mapa do Centro, andando, zoom de fábrica | | | |
| O mesmo, com o zoom todo afastado | | | |
| Mapa com chuva forte (debug > Clima) | | | |
| Junto de uma Fenda no estado Colapso, à noite | | | |
| Uma sintonia inteira, com magia | | | |
| Uma Incursão, da entrada ao fim | | | |

Metas: p95 até 11 ms em cada coluna e menos de 2% acima de 16,7 ms. Se uma cena passar, mande a linha e **Custo do mapa**, da
mesma aba.

## 4. Toque

Zere **Latência do toque**, toque 20 vezes em botões e Ecos e leia a mediana. Meta: até 100 ms.

## 5. Memória

Depois das cenas acima, sem fechar o jogo:

```
adb -s ZF524FMMGF shell dumpsys meminfo com.numb4r.kenoma | grep -E "TOTAL PSS|Graphics|Native Heap"
```

Repita depois de 30 minutos de jogo. O que importa é não crescer: até 15% a mais é normal.

## 6. Bateria

As seções 1 e 2 de `docs/teste-de-rua.md`: Patrulha com a tela apagada, até 6% por hora. Com o jogo aberto na mão, anote a
porcentagem no começo e no fim de uma caminhada de 35 minutos; a meta é até 12% por hora.
