# Lançamento: memória da execução

**Próximo passo:** nenhum nesta execução. A 1.0.0-rc.1 está pronta; o que falta é do dono e está no fim de `docs/relatorio-lancamento.md`.

O pedido inteiro está em `docs/prompt-lancamento.md`. As decisões tomadas no lugar do dono estão em
`docs/decisoes-lancamento.md`. Depois de queda ou compactação: leia este arquivo, `git status`, `git log -15` e siga do
"Próximo passo".

Estados: `pendente`, `em andamento`, `feito`, `bloqueado`. `falta confirmar` na evidência: só a rua, o ouvido ou o moto g54
confirmam, e o item está em `docs/checklist-celular.md`.

## Tempos (UTC)

| Marco | Teto | Início | Fim | Versão |
|---|---|---|---|---|
| M0 | 1 h | 2026-12-24 00:00 | 2026-12-24 00:21 | |
| M1 | 2 h | 2026-12-24 00:21 | 2026-12-24 00:50 | 0.32.0 |
| M2 | 4 h | 2026-12-24 00:50 | 2026-12-24 07:00 | 0.33.0 |
| M4 | 1,5 h | em paralelo com o M2 | 2026-12-24 04:17 | 0.33.0 |
| M5 | 3 h | em paralelo com o M2 | 2026-12-24 02:20 | 0.33.0 |
| M6 | 4 h | em paralelo com o M2 | 2026-12-24 03:12 | 0.33.0 |
| M3 | 3 h | 2026-12-24 02:55 | 2026-12-24 04:17 | 0.33.0 |
| M7 | 1,5 h | 2026-12-24 03:12 | 2026-12-24 04:39 | 0.33.0 |
| M8 | 1 h | em paralelo com o M7 | 2026-12-24 04:39 | 0.33.0 |
| M9 | 2 h | 2026-12-24 04:39 | 2026-12-24 09:50 | 1.0.0-rc.1 |
| M10 | 1 h | 2026-12-24 06:00 | 2026-12-24 20:55 | 1.0.0-rc.1 |

Os fins do M4 ao M8 são a hora do commit de cada um; a conferência no emulador e os consertos vieram depois, até as 07:20. O M2
passou do teto porque dividiu o tempo com quatro marcos em paralelo. O M10 inclui mais de nove horas paradas (10:23 a 20:01): o emulador
caiu e o script de teste ficou esperando por ele sem limite de tempo.

## Linha de base (0.30.4+68, `dba50c6`)

| Medida | Valor |
|---|---|
| `flutter analyze` | limpo |
| Suíte principal | saída 0, 2.290 testes, 4 pulados (já eram, metas do sobrenível), 8 min 31 s em série |
| Suíte de perf | saída 0, 7 testes, 1 min 50 s, com Firefox e Steam abertos (a referência vale para comparação, não como mínimo) |
| Tráfego, passo por quadro | centro 79 µs, Taquaral 49, Barão Geraldo 31, entroncamento 72; 22 µs com 60 carros e 80 passantes |
| Cobertura do clima | 7,09 ms por bloco |
| Obras no quadro | média 0,474 ms, p95 1,202 ms |
| APK de release (0.30.x, 30/nov) | 179.745.924 bytes |
| Abertura no emulador (debug, NVIDIA, `am start -W`, a frio) | 3,70 s a primeira depois de instalar; 1,98 e 2,05 s as seguintes |

## Medidas da 0.33.0 (contra a linha de base)

| Medida | Linha de base | 0.33.0 |
|---|---|---|
| Suíte principal | 2.290 testes, saída 0 | 2.498 testes, 4 pulados (os mesmos), saída 0 |
| Suíte de perf | 7 testes, saída 0 | 7 testes, saída 0 |
| Tráfego: centro, Taquaral, Barão Geraldo, entroncamento | 79, 49, 31, 72 µs | 70, 41, 26, 58 µs |
| 60 carros e 80 passantes | 22 µs | 15 µs |
| Cobertura do clima | 7,09 ms por bloco | 6,18 ms |
| Obras no quadro (as quatro primeiras) | média 0,474 ms, p95 1,202 | média 0,346 ms, p95 0,503 |
| Abertura no emulador, build de profile, três pares alternados | 1,11, 1,47 e 1,10 s | 1,31, 1,09 e 1,25 s (média igual, 1,22 s) |
| Abertura no emulador, build de debug | 1,98 a 2,05 s | 2,65 a 2,89 s: só a build de debug piorou, porque há mais código a carregar |

As medidas são do notebook, com programas do dono abertos nas duas vezes. Provam que nada piorou, e não que melhorou tanto assim.

## Medidas da 1.0.0-rc.1 (commit 0a8b5e5)

| Medida | Linha de base | 1.0.0-rc.1 |
|---|---|---|
| Suíte principal | 2.290 testes, saída 0 | 2.499 testes, 4 pulados (os mesmos), saída 0 |
| Suíte de perf | 7 testes, saída 0 | 7 testes, saída 0 |
| Tráfego: centro, Taquaral, Barão Geraldo, entroncamento | 79, 49, 31, 72 µs | 72, 38, 26, 60 µs |
| 60 carros e 80 passantes | 22 µs | 12 µs |
| Cobertura do clima | 7,09 ms por bloco | 5,96 ms |
| Obras no quadro | média 0,474 ms, p95 1,202 | média 0,471 ms, p95 1,072 |
| APK de release | 179.745.924 bytes | dono 139.560.241, amigos 47.086.978, campinas 61.733.320 |

## Auditoria das fases 0 a 3 do Roadmap (M0.5)

| Fase | Sistema | Estado na 0.31.0 etapa 1d | Prova | Item |
|---|---|---|---|---|
| 0 | Pipeline OSM, mapa, spawns, Fagulhas e Ecos, sintonia, marcação, destilação, Círculo, selos e tônicos, seed por QR, Bestiário, save com backup, janelas UTC | existe | `pipeline/`, `core/spawn.dart`, `capture/session.dart`, `player/mark.dart`, `player/circle.dart`, `save/backup.dart` | M4.2 |
| 1 | Astronomia, câmera, clima, scanner, comportamento, variantes, qualidade, descoberta, coletores, refino, receitas de lua, fusão, ritual, atributos, nível 20, notificações, Familiar, tutorial, escola, diárias | existe | `core/astro.dart`, `core/climate.dart`, `world/radar.dart`, `crafting/`, `player/school_tests.dart`, `story/daily_quests.dart` | M4.2 |
| 2 | Casa, lote e trabalho das criaturas | existe | `player/home.dart`, `player/lot.dart`, `crafting/stations.dart` | M4.2 |
| 2 | Obras no mundo | parcial, 4 de 16 | `player/works.dart`, `home.json` | M5.11, M5.12 |
| 2 | Instrumentos e canções | parcial, só o laboratório | `player/song_book.dart`, `ui/lab/sound_lab_screen.dart` | M5.1, M5.2 |
| 2 | Companheiro | parcial, só o Familiar | `world/companion.dart` | M5.8 |
| 2 | Estações no mundo, gadgets, combinação, Constelações, lures, decoração, expedições, estabilidade, vínculo, escavação | falta | busca no código sem uso | M5.3 a M5.10 |
| 2 | Modo Viagem e tráfego | existe, faltam veículos especiais | `travel/`, `world/sim/traffic_sim.dart` | M5.13 |
| 3 | Prédios com altura; tipos Dracônico, Feérico e Digital; Entidades Maiores | existe | `ui/city/city_upright.dart`, `creatures.json`, `crafting/major_fusion.dart` | M4.2 |
| 3 | Fendas, Incursões, Soberanos, Exposição, exclusivas das escolas, linhas, build, transcrição, níveis até 40, troca de escola, magias, livros de grimório, pressão do ritual, rituais de mundo, grandes obras, receitas de janela, altares, Corrompidas, história completa, semanal, Mercador | falta | busca no código sem uso | M6, M7 |

## Auditoria das telas (M0.5)

| Tela | Onde | Refeita em |
|---|---|---|
| Mapa e HUD | `ui/game/game_map_screen.dart`, `hud_layout.dart` | M3.2 |
| Encontro e preparo do selo | `ui/game/encounter_flow.dart` | M3.2 |
| Sintonia e resultado | `ui/tuning/tuning_screen.dart` | M3.2 |
| Ritual, folhas de material e de Círculo, pesquisa | `ui/ritual/` | M3.2 |
| Celular (grade, moldura, status) | `ui/menu/phone_grid.dart`, `phone_shell.dart` | M3.1 |
| Chat e fórum | `ui/menu/chat_screen.dart`, `forum_screen.dart` | M3.3 |
| Bestiário, ficha da espécie, filtro | `ui/menu/bestiary_screen.dart`, `ui/menu/bestiary/` | M3.3 |
| Coleção, Círculo, destilação, fusão, fusão maior | `ui/collection/`, `ui/menu/circle_screen.dart`, `distill_screen.dart`, `fusion_screen.dart`, `major_fusion_panel.dart` | M3.3 |
| Bolsa, bancada, receita, equipamento | `ui/craft/` | M3.3 |
| Perfil, Radar, Céu | `ui/menu/profile_screen.dart`, `radar_screen.dart`, `sky_screen.dart` | M3.3 |
| Casa, lote e obras | `ui/menu/home_screen.dart`, `ui/lot/lot_screen.dart`, `ui/menu/works_screen.dart` | M3.3 |
| Viagem, rotas, Patrulha | `ui/travel/`, `ui/patrol/patrol_screen.dart` | M3.3 |
| Testes das escolas | `ui/school/` | M3.3 |
| Ajustes, créditos, QR, notificações de corrida, recomeçar | `ui/settings/` | M3.4 |
| Abertura, carregamento, erro, permissão | `ui/game/game_map_screen.dart` (`_ErrorPanel`, `_AccessPanel`) | M3.5 |
| Instrumento, companheiro, vínculo, escavação, expedições, Constelações | não existem | M5 |
| Fenda, Incursão, Soberano, magias, linhas, altar, Mercador, pescaria, ofícios | não existem | M6 |

## Auditoria das famílias de sprite (M0.5)

| Família | Onde | Refeita em |
|---|---|---|
| 60 criaturas: 12 famílias em Eco, Espírito, Entidade e Arquétipo, e 12 de ritual, 30 arquivos cada | `assets/art/creatures/` | M2.2, M2.3, M2.10 |
| 12 Fagulhas | `assets/art/sparks/` | M2.2 |
| Retratos das criaturas | `assets/art/creatures/*/`, atlas | M2.4 |
| Conjurador e Familiar | `ui/sprites/sprite_data.dart`, `familiar_sprite.dart` (arte em código) | M2.1 |
| Carimbos da cidade | `assets/art/map/`, `ui/city/` | M2.5 |
| Lote, estações e obras | `assets/art/ui/lot/` (98) | M2.6 |
| Tráfego e passantes | `assets/art/traffic/` (58) | M2.7 |
| Clima, eventos e lua (interface) | `assets/art/ui/climate/`, `event/`, `moon/` | M2.8 |
| Ícones de item, app e tipo | `assets/art/ui/icons/` (114), `apps/` (20), `types/` (24) | M2.9 |
| Molduras e botões | `assets/art/ui/` (72), `ui/kit.dart` | M1.3 |
| Soberanos, Corrompidas, exclusivas das escolas, salas de Incursão, Fendas, altares | não existem | M6 |

## Itens

| Id | Critério | Estado | Commit | Evidência |
|---|---|---|---|---|
| M0.1 | main limpa e atualizada, tag `antes-do-lancamento`, branch `lancamento` | feito | `0212729` (só local) | `git tag --points-at 0212729` |
| M0.2 | `docs/lore.md` em `.git/info/exclude` | feito | fora do git | `git check-ignore -v docs/lore.md` |
| M0.3 | linha de base: suítes, p90 de perf, APK, abertura no emulador | feito | commit do M0 | tabela "Linha de base"; os testes de perf só imprimem média e p95, então a referência é essa |
| M0.4 | seção temporária no `CLAUDE.md` | feito | commit do M0 | `CLAUDE.md`, "Execução do lançamento", 3 linhas |
| M0.5 | auditoria e tabela inteira | feito | commit do M0 | as três auditorias acima |
| M1.1 | revisão dos três guias pelo `criativo`, com as mudanças escritas neles | feito | `7955d2a` | bloco "Direção do lançamento (1.0)" nos três `docs/art/estilo-*.md` |
| M1.2 | critérios de reprovação do dono escritos no guia | feito | `7955d2a` | "Reprova" em cada bloco |
| M1.3 | kit com nome: molduras, botões e estados, abas, listas, cartões, barras, campos, diálogos, avisos, vazio, carregando, bloqueado, erro | feito | `0554e71` | 111 peças, 0 PROBLEMA em `tools/art/ui/kit2/build.lua`; `ui/kit.dart`, `ui/kit_controls.dart` |
| M1.4 | tema único em código e galeria no debug, capturada nas três larguras | feito | `0554e71` | `ui/tema.dart`, `visual.kit` no debug, `docs/art/lancamento/kit-{360,412,480}.png`, `test/ui/kit_gallery_test.dart`; falta confirmar no celular (`0320-*`) |
| M2.1 | Conjurador e Familiar (três formas) | feito | commit do M5 | tiras em `tools/art/creatures/{conjurador,familiar}`; `player_art_test`, `familiar_form_test` |
| M2.2 | 12 famílias nas cinco formas (Fagulha, Eco, Espírito, Entidade, Arquétipo) | feito | commit do M5 | folhas antes e depois em `docs/art/lancamento/*.png`; o que empatou ficou como estava (`decisoes-lancamento.md`, "M2 e M4") |
| M2.3 | 12 criaturas de ritual | feito | commit do M5 | `docs/art/final/*.png`; mesmas regras do M2.2 |
| M2.4 | retratos | feito | commit do M5 | retratos nos conjuntos de cada criatura; `sprite_downscale_test`, `sprite_test` |
| M2.5 | mapa: chão, prédios, vegetação, água, luz, bairros, postes | feito | commit da 0.33.0 | chão com trama, água, telhados, vegetação, postes e luz em pixels: folha `m2-mapa.png`, `docs/art/estilo-mapa.md`; `city_renderer_test`; falta confirmar no celular (`100-mapa`) |
| M2.6 | casa, lote e obras | feito | commit da 0.33.0 | estações, obras, piso, porta e laje do lote; folhas `m5-casa`, `m5-estacoes`, `m5-obras`; móveis de frente antigos mantidos (`decisoes-lancamento.md`) |
| M2.7 | tráfego, passantes e bichos | feito | commit da 0.33.0 | frota, passantes com roupas e bichos refeitos; folha `m2-mapa.png`; `traffic_continuity_test` |
| M2.8 | clima e eventos | feito | commit da 0.33.0 | clima e eventos em pixels cheios (`climate_layers.dart`), ícones do M2.9; conferido no emulador |
| M2.9 | ícones de item, de app e de tipo | feito | commit do M5 | ícones de item, app e tipo em 24 px, `docs/art/icones-24.md`, `ui_icons_test` |
| M2.10 | pontos fracos conhecidos: Rust, Glare, Sprig, Frond, costuras, Clod, densidade do avatar | feito | commit da 0.33.0 | Rust, Frond, Clod, avatar e costuras do mapa refeitos. Glare e Sprig refeitos no Eco; nas formas seguintes o redesenho só empatou, e a arte antiga continua com o ponto fraco que tinha |
| M2.11 | folhas antes e depois, régua, testes de arte e quadro até 5% da linha de base | feito | commit da 0.33.0 | folhas em `docs/art/lancamento/`, régua no `estilo-mapa.md`, testes de arte na suíte; perf na tabela "Medidas da 0.33.0" |
| M3.1 | celular em páginas ou pastas, com lugar para os apps novos | feito | commit do M3 | celular em duas páginas de doze; `phone_menu_test` |
| M3.2 | HUD, sintonia, ritual e encontro | feito | commit do M3 | texto em corpo 14, preparo com botões fixos; `flow_screens_test`, `game_map_screen_test` |
| M3.3 | apps existentes, casa, construção, obras, chat, fórum | feito | commit do M3 | kit em todas; `all_screens_test` (24 apps) |
| M3.4 | Ajustes: volumes, vibração, reduzir movimento, texto grande, modo daltônico, Completo e Simplificado | feito | commit do M3 | `ui/prefs.dart`, `settings/comfort_section.dart`; `prefs_test` |
| M3.5 | diálogos, abertura e carregamento, sem Material visível | feito | commit do M3 | diálogos e folhas no kit; `all_screens_test` recusa widget Material visível |
| M3.6 | teste de todas as telas sem overflow nas três larguras e a 130%; toque de 48 dp; contraste 4,5:1 | feito | commit do M3 | `all_screens_test` e `flow_screens_test` em 3 larguras e a 130%, toque de 48 dp; `contrast_test` cobra 4,5:1 |
| M3.7 | capturas nas três larguras, mapa claro e escuro | feito | commit da 0.33.0 | capturas nas três larguras no emulador, mapa de dia e de noite; achados corrigidos (Perfil, Chat, Loadout, Bestiário, fonte, magias fora do dial) |
| M4.1 | sintonia: onda igual ao dial, janela da Planta, 12 tipos em todos os níveis com jogador mediano e bom | feito | commit do M5 | `all_types_levels_test`, `overlevel_test`, `tuning_test`; falta confirmar na mão no celular |
| M4.2 | sistemas existentes contra o GDD | feito | commit do M3 | faltava o céu na sintonia: `capture/sky_rules.dart`, `core/zodiac.dart`; `sky_rules_test` |
| M4.3 | seiva e madeira como itens da Horta | feito | commit do M5 | Horta com ervas, seiva e madeira; `home_test` |
| M4.4 | limite da Coleção contra o santuário | feito | commit do M5 | decisão registrada: o santuário limita só quem fica em casa |
| M4.5 | bairros do OSM, se der sem regerar o mundo | feito | commit do M3 | `pipeline/build_places.py`, 1.910 bairros; `high_tiers_test` |
| M4.6 | tráfego que parece teleportar | feito | commit do M3 | `traffic_continuity_test`: 90 s em três bairros sem salto |
| M5.1 | app Instrumento: controle em cruz, Calma, Despertar e Chuva aprendidas, efeitos, esperas, Grimório | feito | commit do M5 | testes (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); app aberto no emulador nas três larguras; canções só por teste |
| M5.2 | Sol, Vento, Caminho e Ninar, no laboratório e no teste de originalidade | feito | commit do M5 | quatro canções no laboratório, `sound_lab_test`; falta confirmar (ouvido) |
| M5.3 | estações no mundo pela seed e estações da casa que faltam | feito | commit do M5 | testes (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); as cinco estações e a escavação vistas no mapa do emulador |
| M5.4 | quatro gadgets em mundano, encantado e arcano, amuleto, anel e combinação | feito | commit do M5 | testes (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); Bolsa e Loadout vistos no emulador; combinação só por teste |
| M5.5 | Constelações: 12 de família e 2 mistas | feito | commit do M5 | testes (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); lista das 14 no app Círculo vista no emulador; o bônus só por teste |
| M5.6 | lures e decoração, calculados ao abrir | feito | commit do M5 | testes (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); só por teste, sem conferir na tela: falta confirmar no celular |
| M5.7 | expedições a células visitadas, e estabilidade em três graus | feito | commit do M5 | testes (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); app Expedições visto no emulador; ida e volta só por teste |
| M5.8 | companheiro | feito | commit do M5 | testes (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); visto no emulador ao lado do Conjurador, com a Aura maior |
| M5.9 | vínculo com oferenda e afinidade | feito | commit do M5 | testes (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); morador visto no mapa do emulador; oferenda só por teste |
| M5.10 | escavação: detector, grade, faixas 1 a 3, par de minério, mesa de fósseis | feito | commit do M5 | testes (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); ponto de escavação e app Subsolo vistos no emulador |
| M5.11 | fechar horta, mina, forja e observatório | feito | commit da 0.33.0 | horta com três produtos; mina com minério e gema (`works_test`); forja e observatório iguais ao GDD |
| M5.12 | santuário, represa, antena e estação meteorológica | feito | commit do M5 | testes (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); app das obras visto no emulador; as quatro novas só por teste e nas folhas de arte |
| M5.13 | viagem com rota e veículos especiais | feito | commit do M6 | rota em `ui/travel/`; Carroça, carro funerário e fugitivo em `veil/visitors.dart` (`visitors_test`: mesma rota para o grupo, prêmio só de quem toca); Carroça, carro funerário e fugitivo vistos no emulador |
| M6.1 | Exposição ao Véu | feito | commit do M6 | `veil/exposure.dart`; `veil_rules_test`; medidor visto no app Fendas do emulador; a costura na borda só por teste |
| M6.2 | Fendas com seis estados, entorno, Radar, selamento, cicatriz e loot | feito | commit do M6 | `veil/rift.dart`, folha e Radar; `veil_driver_test`, `veil_screens_test`; os seis estados e a folha vistos no emulador; selar só por teste |
| M6.3 | Incursões de dungeon e de Fenda, 5 salas de cada tipo | feito | commit do M6 | `veil/incursion.dart`, `ui/veil/incursion_screen.dart`; `veil_rules_test`, `veil_screens_test`; salas de Incursão vistas no emulador; percurso inteiro só por teste |
| M6.4 | fase de pressão do ritual com sigilos falsos | feito | commit do M6 | `ritual_test` (pressão e sigilos falsos); ritual visto no emulador; a pressão só por teste |
| M6.5 | sete Soberanos, com arte, regra e fases | feito | commit do M6 | `tools/art/creatures/soberano_*`, folha `m6-soberanos`; `veil_rules_test`; Oquor, Carmaz e Choronzon vistos no emulador; os outros quatro, na folha de arte |
| M6.6 | captura de Arquétipo por vínculo ou Incursão | feito | commit do M6 | `veil/rift_actions.dart` e Incursão; `veil_driver_test`; só por teste, sem conferir na tela: falta confirmar no celular |
| M6.7 | Conjurador até 40 e bônus diário | feito | commit do M6 | `progression_test` (teto 40), `debug_commands_test`; nível 40 visto no emulador com o debug; o bônus diário só por teste |
| M6.8 | magias: 1 de estabilização, 6 utilitárias, 3 elite; build travada na rua | feito | commit do M6 | `veil/build.dart`, `ui/veil/build_screen.dart`; `veil_rules_test`; app de build visto no emulador; a trava na rua só por teste |
| M6.9 | linhas de especialização, transcrição, avançadas, troca de escola no 30 | feito | commit do M6 | `veil/build.dart`, Ateliê; `veil_screens_test`; linhas e Reconsagração vistas no emulador; trocar de escola pelo rito só por teste |
| M6.10 | Tecnomante: Artificiais, Implantes, Sentinelas | feito | commit do M6 | Ateliê; `veil_driver_test`; Ateliê e Sentinela no mapa vistos no emulador; montar Artificial e Implante só por teste |
| M6.11 | Xamã: Guardiões de Lugar, Incorporação | feito | commit do M6 | Ateliê; `veil_driver_test`; Ateliê do Xamã visto no emulador; o Guardião no mapa só por teste |
| M6.12 | Selador: Quimeras, Relicários, armadilhas | feito | commit do M6 | Ateliê; `veil_driver_test`; no emulador: armadilha posta no mapa e uma Quimera costurada; o Relicário só por teste |
| M6.13 | Corrompidas e purificação | feito | commit do M6 | `veil_driver_test`; no emulador: criatura corrompida e rito aberto até os sigilos; o fim do rito só por teste |
| M6.14 | grimórios com páginas e livros | feito | commit do M6 | app Grimórios; `veil_screens_test`; app Grimórios visto no emulador nas três larguras |
| M6.15 | rituais de mundo | feito | commit do M6 | `veil_driver_test`; os quatro vistos no emulador, com o que falta em cada um; o efeito só por teste |
| M6.16 | grandes obras do crafting | feito | commit do M6 | app Grimórios, aba das obras; `veil_screens_test`; app Grimórios visto no emulador; terminar uma obra só por teste |
| M6.17 | receitas de janela | feito | commit do M6 | `veil_rules_test`; só por teste, sem conferir na tela: falta confirmar no celular |
| M6.18 | altares efêmeros | feito | commit do M6 | `veil_driver_test`, `veil_map_test`; altar armado no emulador; o efeito só por teste |
| M6.19 | Mercador Errante | feito | commit do M6 | `veil_map_test`; Mercador e a folha dele vistos no emulador |
| M6.20 | pescaria | feito | commit do M6 | app Pescaria; `veil_screens_test`; visto no emulador, com a vara e a linha |
| M6.21 | minérios das faixas 4 a 7, gemas e ofícios | feito | commit do M6 | `fase3.json`, `items.json`; `veil_rules_test`; só por teste, sem conferir na tela: falta confirmar no celular |
| M7.1 | quatro atos do 1 ao 40 por chat e fórum | feito | commit do M7 e M8 | 52 mensagens nos quatro atos e 39 posts; `lore_complete_test` (sem buraco de mais de 3 níveis), `weekly_test` |
| M7.2 | semanal do mentor e rumores | feito | commit do M7 e M8 | 10 desafios da semana e a conversa do fórum; `weekly_test`; save 21 |
| M7.3 | Máscara sem boca e escolha final do nível 40 | feito | commit do M7 e M8 | escolha no Chat e máscara no Perfil; folha `m7-mascara.png`; `weekly_test` |
| M7.4 | verbete e dica de toda espécie, item, Soberano e lugar, com teste | feito | commit do M7 e M8 | `lore_complete_test`: espécies, 290+ itens, 7 Soberanos e 16 lugares; aba Atlas no Bestiário |
| M7.5 | textos novos nos `docs/textos-*.md` | feito | commit do M7 e M8 | `scripts/mentor_md.py` gera os três; `story_test` confere |
| M8.1 | efeitos com 3 variações | feito | commit do M7 e M8 | 9 efeitos × 3 em `assets/audio/fx`; `sound_test`; falta confirmar (ouvido) |
| M8.2 | ambientes: cidade, chuva, vento, noite | feito | commit do M7 e M8 | 4 laços em `assets/audio/amb`; `sound_test`; falta confirmar (ouvido) |
| M8.3 | sete músicas em laço, com troca suave | feito | commit do M7 e M8 | 7 laços em `assets/audio/mus`, emenda medida pelo `trilha.py`; falta confirmar (ouvido) |
| M8.4 | modo silencioso, foco de áudio e música do jogador | feito | commit do M7 e M8 | `GameAudio.kt` e `sound.dart`; falta confirmar no celular |
| M9.1 | simulador de progressão e `docs/balanceamento.md` | feito | commit da 1.0.0-rc.1 | `app/tool/progressao.dart`, 18 perfis de 90 dias; a 35 min, 5 no dia 1–2, 12 no 11–12, 20 no 28–30, 30 no 52–54, 40 no 83–87; Xamã 3% atrás na média de três jogadores |
| M9.2 | primeira hora sem beco sem saída e apresentação de cada sistema | feito | commit da 0.33.0 | `test/story/first_hour_test.dart`: da instalação ao nível 3, sem GPS, sem internet e com permissão negada; cada sistema se apresenta pelo Chat |
| M9.3 | save: versões antigas, corrupção, disco cheio, morte na escrita, relógio | feito | commit da 0.33.0 | `test/save/robustness_test.dart` e as migrações de cada versão: corrupção, disco cheio, morte na escrita, relógio para trás, fuso |
| M9.4 | desempenho contra a linha de base e roteiro do moto g54 | feito | commit da 1.0.0-rc.1 | tabela "Medidas da 0.33.0": perf abaixo da linha de base e abertura igual em profile; tamanho na tabela da rc.1; roteiro em `docs/medicao-celular.md`; quadro, memória e bateria: falta confirmar no moto g54 (`100-medidas`) |
| M9.5 | bateria e segundo plano revistos em código | feito | commit da 0.33.0 | revisto em código: tudo para ao pausar, GPS com filtro de 2 m, Patrulha em precisão média; falta confirmar na rua (`100-bateria`) |
| M9.6 | fuzz de 10 mil células em Campinas e em São Paulo | feito | commit da 0.33.0 | `test/world/fuzz_test.dart`: 10 mil células e janelas em Campinas e em São Paulo |
| M10.1 | dois sabores de build e inspeção do APK dos amigos | feito | `0a8b5e5` | três sabores (`dono`, `amigos`, `campinas`); `scripts/inspecionar_apk.py` com saída 0 nos dois APKs para amigos: 10 marcas do debug presentes no do dono e ausentes neles |
| M10.2 | regiões fora do APK, download testado em servidor local, variante com Campinas | feito | commit da 0.33.0 | `amigos` com 0 mapas no APK e `campinas` com 9; no emulador, a `amigos` da 0.33.0 baixou tudo de um servidor local e abriu sem internet; falta confirmar com o catálogo publicado (`100-baixar`) |
| M10.3 | créditos, privacidade, segurança na rua, permissões na hora do uso | feito | commit da 0.33.0 | Créditos com licenças, "Rua e privacidade", aviso no pedido de localização; `credits_screen_test`, `all_screens_test` |
| M10.4 | `beta.md`, notas da versão, `distribuicao.md` | feito | commit da 0.33.0 | `docs/beta.md`, `docs/notas-da-versao.md`, `docs/distribuicao.md` com a ordem do que falta |
| M10.5 | `checklist-celular.md` com roteiro de até 25 itens | feito | commit da 0.33.0 | 25 itens por ordem de risco no topo; os 207 antigos continuam abaixo |
| M10.6 | última tentativa nos bloqueados e sobras | feito | commit da 1.0.0-rc.1 | nenhum item bloqueado e nenhuma sobra; a Raízes do Xamã, a última conta aberta, fechou na quarta tentativa (`docs/decisoes-lancamento.md`) |
| M10.7 | `CLAUDE.md` sem a seção temporária e lista de mudanças no GDD | feito | commit da 1.0.0-rc.1 | `CLAUDE.md` com as referências da 1.0 e sem "Execução do lançamento"; lista de mudanças no fim do GDD |
| M10.8 | 1.0.0-rc.1 assinada, com SHA-256 | feito | `0a8b5e5` | três APKs em `~/Documentos/kenoma-apks/1.0.0-rc.1/`, certificado de release `a5ee03b0…f6c72e`; hashes no relatório; falta confirmar no moto g54 |

## Sobras

Nenhuma.
