# Lançamento: memória da execução

**Próximo passo:** sessão de emulador em curso (M3.7, M5, M6); fechar o mapa do M2 (2.5 a 2.8, 2.10, 2.11), rodar a perf, lançar a 0.33.0 e dar push. Depois M9 e M10.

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
| M2 | 4 h | 2026-12-24 00:50 | | 0.33.0 |
| M4 | 1,5 h | em paralelo com o M2 | | |
| M5 | 3 h | em paralelo com o M2 | | |
| M6 | 4 h | em paralelo com o M2 | | |
| M3 | 3 h | 2026-12-24 02:55 | | |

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
| M2.5 | mapa: chão, prédios, vegetação, água, luz, bairros, postes | pendente | | |
| M2.6 | casa, lote e obras | em andamento | commit do M5 | obras e estações refeitas (`m5-casa`, `m5-estacoes`, `m5-obras`); falta a revisão da casa e do lote antigos |
| M2.7 | tráfego, passantes e bichos | pendente | | |
| M2.8 | clima e eventos | pendente | | |
| M2.9 | ícones de item, de app e de tipo | feito | commit do M5 | ícones de item, app e tipo em 24 px, `docs/art/icones-24.md`, `ui_icons_test` |
| M2.10 | pontos fracos conhecidos: Rust, Glare, Sprig, Frond, costuras, Clod, densidade do avatar | em andamento | commit do M5 | criaturas e avatar feitos; faltam as costuras do mapa |
| M2.11 | folhas antes e depois, régua, testes de arte e quadro até 5% da linha de base | pendente | | |
| M3.1 | celular em páginas ou pastas, com lugar para os apps novos | feito | commit do M3 | celular em duas páginas de doze; `phone_menu_test` |
| M3.2 | HUD, sintonia, ritual e encontro | feito | commit do M3 | texto em corpo 14, preparo com botões fixos; `flow_screens_test`, `game_map_screen_test` |
| M3.3 | apps existentes, casa, construção, obras, chat, fórum | feito | commit do M3 | kit em todas; `all_screens_test` (24 apps) |
| M3.4 | Ajustes: volumes, vibração, reduzir movimento, texto grande, modo daltônico, Completo e Simplificado | feito | commit do M3 | `ui/prefs.dart`, `settings/comfort_section.dart`; `prefs_test` |
| M3.5 | diálogos, abertura e carregamento, sem Material visível | feito | commit do M3 | diálogos e folhas no kit; `all_screens_test` recusa widget Material visível |
| M3.6 | teste de todas as telas sem overflow nas três larguras e a 130%; toque de 48 dp; contraste 4,5:1 | feito | commit do M3 | `all_screens_test` e `flow_screens_test` em 3 larguras e a 130%, toque de 48 dp |
| M3.7 | capturas nas três larguras, mapa claro e escuro | pendente | | |
| M4.1 | sintonia: onda igual ao dial, janela da Planta, 12 tipos em todos os níveis com jogador mediano e bom | feito | commit do M5 | `all_types_levels_test`, `overlevel_test`, `tuning_test`; falta confirmar na mão no celular |
| M4.2 | sistemas existentes contra o GDD | feito | commit do M3 | faltava o céu na sintonia: `capture/sky_rules.dart`, `core/zodiac.dart`; `sky_rules_test` |
| M4.3 | seiva e madeira como itens da Horta | feito | commit do M5 | Horta com ervas, seiva e madeira; `home_test` |
| M4.4 | limite da Coleção contra o santuário | feito | commit do M5 | decisão registrada: o santuário limita só quem fica em casa |
| M4.5 | bairros do OSM, se der sem regerar o mundo | feito | commit do M3 | `pipeline/build_places.py`, 1.910 bairros; `high_tiers_test` |
| M4.6 | tráfego que parece teleportar | feito | commit do M3 | `traffic_continuity_test`: 90 s em três bairros sem salto |
| M5.1 | app Instrumento: controle em cruz, Calma, Despertar e Chuva aprendidas, efeitos, esperas, Grimório | em andamento | commit do M5 | código e testes prontos (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); falta conferir no emulador |
| M5.2 | Sol, Vento, Caminho e Ninar, no laboratório e no teste de originalidade | em andamento | commit do M5 | quatro canções no laboratório, `sound_lab_test`; falta conferir no emulador e, no fim, o ouvido do dono |
| M5.3 | estações no mundo pela seed e estações da casa que faltam | em andamento | commit do M5 | código e testes prontos (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); falta conferir no emulador |
| M5.4 | quatro gadgets em mundano, encantado e arcano, amuleto, anel e combinação | em andamento | commit do M5 | código e testes prontos (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); falta conferir no emulador |
| M5.5 | Constelações: 12 de família e 2 mistas | em andamento | commit do M5 | código e testes prontos (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); falta conferir no emulador |
| M5.6 | lures e decoração, calculados ao abrir | em andamento | commit do M5 | código e testes prontos (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); falta conferir no emulador |
| M5.7 | expedições a células visitadas, e estabilidade em três graus | em andamento | commit do M5 | código e testes prontos (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); falta conferir no emulador |
| M5.8 | companheiro | em andamento | commit do M5 | código e testes prontos (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); falta conferir no emulador |
| M5.9 | vínculo com oferenda e afinidade | em andamento | commit do M5 | código e testes prontos (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); falta conferir no emulador |
| M5.10 | escavação: detector, grade, faixas 1 a 3, par de minério, mesa de fósseis | em andamento | commit do M5 | código e testes prontos (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); falta conferir no emulador |
| M5.11 | fechar horta, mina, forja e observatório | em andamento | commit do M5 | horta fechada; mina, forja e observatório a conferir contra o GDD |
| M5.12 | santuário, represa, antena e estação meteorológica | em andamento | commit do M5 | código e testes prontos (`field_driver_test`, `field_test`, `field_screens_test`, `songs_test`, `dig_test`, `works_test`); falta conferir no emulador |
| M5.13 | viagem com rota e veículos especiais | em andamento | commit do M6 | código e testes prontos: rota em `ui/travel/`; Carroça, carro funerário e fugitivo em `veil/visitors.dart` (`visitors_test`: mesma rota para o grupo, prêmio só de quem toca); falta conferir no emulador |
| M6.1 | Exposição ao Véu | em andamento | commit do M6 | código e testes prontos: `veil/exposure.dart`; `veil_rules_test`; falta conferir no emulador |
| M6.2 | Fendas com seis estados, entorno, Radar, selamento, cicatriz e loot | em andamento | commit do M6 | código e testes prontos: `veil/rift.dart`, folha e Radar; `veil_driver_test`, `veil_screens_test`; falta conferir no emulador |
| M6.3 | Incursões de dungeon e de Fenda, 5 salas de cada tipo | em andamento | commit do M6 | código e testes prontos: `veil/incursion.dart`, `ui/veil/incursion_screen.dart`; `veil_rules_test`, `veil_screens_test`; falta conferir no emulador |
| M6.4 | fase de pressão do ritual com sigilos falsos | em andamento | commit do M6 | código e testes prontos: `ritual_test` (pressão e sigilos falsos); falta conferir no emulador |
| M6.5 | sete Soberanos, com arte, regra e fases | em andamento | commit do M6 | código e testes prontos: `tools/art/creatures/soberano_*`, folha `m6-soberanos`; `veil_rules_test`; falta conferir no emulador |
| M6.6 | captura de Arquétipo por vínculo ou Incursão | em andamento | commit do M6 | código e testes prontos: `veil/rift_actions.dart` e Incursão; `veil_driver_test`; falta conferir no emulador |
| M6.7 | Conjurador até 40 e bônus diário | em andamento | commit do M6 | código e testes prontos: `progression_test` (teto 40), `debug_commands_test`; falta conferir no emulador |
| M6.8 | magias: 1 de estabilização, 6 utilitárias, 3 elite; build travada na rua | em andamento | commit do M6 | código e testes prontos: `veil/build.dart`, `ui/veil/build_screen.dart`; `veil_rules_test`; falta conferir no emulador |
| M6.9 | linhas de especialização, transcrição, avançadas, troca de escola no 30 | em andamento | commit do M6 | código e testes prontos: `veil/build.dart`, Ateliê; `veil_screens_test`; falta conferir no emulador |
| M6.10 | Tecnomante: Artificiais, Implantes, Sentinelas | em andamento | commit do M6 | código e testes prontos: Ateliê; `veil_driver_test`; falta conferir no emulador |
| M6.11 | Xamã: Guardiões de Lugar, Incorporação | em andamento | commit do M6 | código e testes prontos: Ateliê; `veil_driver_test`; falta conferir no emulador |
| M6.12 | Selador: Quimeras, Relicários, armadilhas | em andamento | commit do M6 | código e testes prontos: Ateliê; `veil_driver_test`; falta conferir no emulador |
| M6.13 | Corrompidas e purificação | em andamento | commit do M6 | código e testes prontos: `veil_driver_test`; falta conferir no emulador |
| M6.14 | grimórios com páginas e livros | em andamento | commit do M6 | código e testes prontos: app Grimórios; `veil_screens_test`; falta conferir no emulador |
| M6.15 | rituais de mundo | em andamento | commit do M6 | código e testes prontos: `veil_driver_test`; falta conferir no emulador |
| M6.16 | grandes obras do crafting | em andamento | commit do M6 | código e testes prontos: app Grimórios, aba das obras; `veil_screens_test`; falta conferir no emulador |
| M6.17 | receitas de janela | em andamento | commit do M6 | código e testes prontos: `veil_rules_test`; falta conferir no emulador |
| M6.18 | altares efêmeros | em andamento | commit do M6 | código e testes prontos: `veil_driver_test`, `veil_map_test`; falta conferir no emulador |
| M6.19 | Mercador Errante | em andamento | commit do M6 | código e testes prontos: `veil_map_test`; falta conferir no emulador |
| M6.20 | pescaria | em andamento | commit do M6 | código e testes prontos: app Pescaria; `veil_screens_test`; falta conferir no emulador |
| M6.21 | minérios das faixas 4 a 7, gemas e ofícios | em andamento | commit do M6 | código e testes prontos: `fase3.json`, `items.json`; `veil_rules_test`; falta conferir no emulador |
| M7.1 | quatro atos do 1 ao 40 por chat e fórum | feito | commit do M7 e M8 | 52 mensagens nos quatro atos e 39 posts; `lore_complete_test` (sem buraco de mais de 3 níveis), `weekly_test` |
| M7.2 | semanal do mentor e rumores | feito | commit do M7 e M8 | 10 desafios da semana e a conversa do fórum; `weekly_test`; save 21 |
| M7.3 | Máscara sem boca e escolha final do nível 40 | feito | commit do M7 e M8 | escolha no Chat e máscara no Perfil; folha `m7-mascara.png`; `weekly_test` |
| M7.4 | verbete e dica de toda espécie, item, Soberano e lugar, com teste | feito | commit do M7 e M8 | `lore_complete_test`: espécies, 290+ itens, 7 Soberanos e 16 lugares; aba Atlas no Bestiário |
| M7.5 | textos novos nos `docs/textos-*.md` | feito | commit do M7 e M8 | `scripts/mentor_md.py` gera os três; `story_test` confere |
| M8.1 | efeitos com 3 variações | feito | commit do M7 e M8 | 9 efeitos × 3 em `assets/audio/fx`; `sound_test`; falta confirmar (ouvido) |
| M8.2 | ambientes: cidade, chuva, vento, noite | feito | commit do M7 e M8 | 4 laços em `assets/audio/amb`; `sound_test`; falta confirmar (ouvido) |
| M8.3 | sete músicas em laço, com troca suave | feito | commit do M7 e M8 | 7 laços em `assets/audio/mus`, emenda medida pelo `trilha.py`; falta confirmar (ouvido) |
| M8.4 | modo silencioso, foco de áudio e música do jogador | feito | commit do M7 e M8 | `GameAudio.kt` e `sound.dart`; falta confirmar no celular |
| M9.1 | simulador de progressão e `docs/balanceamento.md` | pendente | | |
| M9.2 | primeira hora sem beco sem saída e apresentação de cada sistema | pendente | | |
| M9.3 | save: versões antigas, corrupção, disco cheio, morte na escrita, relógio | pendente | | |
| M9.4 | desempenho contra a linha de base e roteiro do moto g54 | pendente | | |
| M9.5 | bateria e segundo plano revistos em código | pendente | | |
| M9.6 | fuzz de 10 mil células em Campinas e em São Paulo | pendente | | |
| M10.1 | dois sabores de build e inspeção do APK dos amigos | pendente | | |
| M10.2 | regiões fora do APK, download testado em servidor local, variante com Campinas | pendente | | |
| M10.3 | créditos, privacidade, segurança na rua, permissões na hora do uso | pendente | | |
| M10.4 | `beta.md`, notas da versão, `distribuicao.md` | pendente | | |
| M10.5 | `checklist-celular.md` com roteiro de até 25 itens | pendente | | |
| M10.6 | última tentativa nos bloqueados e sobras | pendente | | |
| M10.7 | `CLAUDE.md` sem a seção temporária e lista de mudanças no GDD | pendente | | |
| M10.8 | 1.0.0-rc.1 assinada, com SHA-256 | pendente | | |

## Sobras

Nenhuma ainda.
