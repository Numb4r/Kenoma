# Fase 3 · spec da execução de lançamento (M6)

Recorte jogável de cada sistema do GDD, com os números em `app/assets/data/fase3.json` (`GameData.endgame`) e o estado em
`GameState.veil` (`player/veil_state.dart`, save 20). Tudo o que é mundo sai da seed do grupo; tudo o que guarda lugar fica só no aparelho.

## Regras

1. **Exposição** (0 a 100). Sobe: magia, canção, sigilo errado, Fenda perto (por minuto), salas de Incursão. Desce com o tempo, 3× mais
   rápido em casa e no Santuário, e com o tônico de vigília. Faixas: 0, 25, 50, 75. Percepção: +Radar, Ocultos perto à vista, Carmesim
   possível (75, camada pessoal). Preço: costuras na tela, eco falso no Radar, sussurro mentiroso, sinal mais solto no dial. "Reduzir
   movimento" troca o tremor por uma moldura parada.
2. **Fendas** (`rift`, ponto do mundo): nasce por bloco e período; o estado sai da idade. Nascente 12 h, Estável 2 dias, Crescendo (+1 nível
   por dia, até +3), Instável 2 dias, Colapso 6 h (Corrompidas em volta), Cicatriz 1 dia (material residual), depois some até o período
   seguinte. Selar: ritual grande na borda (materiais, tipos do Círculo, sigilos). Selada por mim, vira Cicatriz só para mim. O Aethyr dá o tipo
   e o entorno. Aparece no Radar a até 1,5 km e no mapa de perto.
3. **Incursão**: grafo de 6 colunas (8 na Fenda) com 1 a 3 salas por coluna, da seed. Tipos: sintonia, ritual (sigilos), escolha, descanso,
   tesouro, guardião. Começa no lugar, continua de qualquer um (o estado vai no save sem posição). Dungeon: ponto do mundo em lugar público, uma recompensa por
   semana. Fenda: guardião é o Soberano do Aethyr quando a história permite.
4. **Sigilos**: traço único comparado a um molde (normaliza escala e posição, compara 24 pontos). Uma rodada tem N sigilos com tempo; o falso vem
   com a costura trocada e se deixa passar. Usado no ritual forte (Entidade), na Fenda, no guardião e no Soberano.
5. **Soberanos**: fases em lista (`tuning`, `sigils`, `circle`) com uma regra própria. Contido rende Essência Divina, nunca captura.
6. **Arquétipo**: cada Incursão da família dele deixa um laço; com 5 laços e uma oferenda ele vem por vínculo.
7. **Nível 40**: magias (1 + 2 + 1), linhas (3, nos níveis 3, 12 e 20) com 3 menores e 3 escolhas entre 3; build só em casa. Transcrição por
   Selo de Transcrição. Avançada por grimório completo no 30; troca de escola no 30, a cada 14 dias.
8. **Escolas**: Tecnomante (Artificial com 3 módulos, Implante, Sentinela), Xamã (Guardião de Lugar, Incorporação), Selador (Quimera, Relicário, armadilha).
9. **Resto**: Corrompida e purificação, livros de páginas, 4 rituais de mundo, 3 grandes obras em etapas, receitas de janela, 6 altares
   efêmeros, Mercador Errante, pescaria, faixas 4 a 7, 8 gemas, ofícios de 1 a 10.

## Efeitos que um traço, uma gema, um módulo ou uma relíquia pode ter

`tolerance` (tolerância do dial, 0,04 = +4%), `progress` (o Véu cede mais rápido), `time_s` (segundos a mais), `wander` (deriva do sinal, negativo
acalma), `calm_start_s` (segundos sem resistência no começo), `seal_save_pct`, `xp_pct`, `aura_m`, `pickup_m`, `radar_m`, `whisper_m`,
`spark_pct` (chance de Fagulha em dobro), `sigil_time` (0,1 = +10%), `sigil_forgive` (sigilos errados perdoados), `sigil_reveal` (falsos
marcados por rodada), `bond_pct` (chance de a oferenda valer dois), `expo_less_pct` (Exposição que não entra), `expo_rest_pct` (desce mais rápido),
`spell_cost_pct`, `elite_charge` (ações a menos para a elite), `quality_pct` (chance de qualidade acima), `distill_pct`, `sentinel_max`,
`guardian_max`, `trap_max`, `trap_spirit` (armadilha pega Espírito), `module_max`, `constellation_max`, `fish_pull`, `dig_firmness`,
`tune_<tipo>`.
