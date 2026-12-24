# Kenoma: Veilbreakers · execução autônoma até o candidato a lançamento

Este arquivo é o pedido inteiro. Você vai trabalhar sozinho por muitas horas, em `~/Documentos/kenoma`, a partir da 0.31.0 (etapa 1d). O dono não está olhando e não vai responder perguntas. O resultado esperado é um candidato a lançamento para o grupo de amigos (`1.0.0-rc.1`), com toda a arte e todas as telas refeitas, os sistemas revistos e as fases 0 a 3 do GDD jogáveis do nível 1 ao 40.

## 1. O que conta como lançamento

- Distribuição por APK para amigos, Android, offline, sem servidor. Não é Play Store.
- Está dentro tudo o que o Roadmap do GDD põe nas fases 0, 1, 2 e 3, mais o que falta para alguém que não é o dono instalar e jogar: abertura, tutorial, som, desempenho, acessibilidade, migração de save, build sem debug e guia.
- Está fora tudo o que o Roadmap põe em "Futuro": panteões e dimensões de expansão, captura de Arquétipos por outros meios que não os da fase 3, Divindades e Avatares, marcas Singular, Lenda Urbana, Divino e Herói, Fenda Profunda, invasões, maestrias, O Rasgo e os metais dos Aethyrs, pactos, Ley Lines próprias, duetos por Bluetooth, trocas, NFC, Wear OS, câmera, microfone e fontes online novas. Não comece nada disso, mesmo que sobre tempo.
- Quando o Roadmap e outra seção do GDD discordarem sobre a fase de algo, vale o Roadmap. Registre o caso.

## 2. Autorizações e proibições desta execução

Valem só até o fim desta execução e só onde contradizem o `CLAUDE.md`. As regras invioláveis 1 a 4 e 6 continuam inteiras.

Autorizado:
- Trabalhar vários marcos em sequência, sem pedir aprovação entre eles, e implementar o que está nas fases 0 a 3 do GDD mesmo sem spec anterior.
- Commit pequeno por passo, só com `flutter analyze` limpo e a suíte principal terminando com código de saída 0. Nunca encadeie o push num comando que esconda o código de saída do teste.
- Push da branch `lancamento` no fim de cada versão, com a suíte principal e a de perf passando. Nunca push na `main`, nunca force push.
- Mudar o mundo dentro da época 12, que ainda é de desenvolvimento.
- Subir `saveSchemaVersion`, sempre com migração pura e teste com save antigo.
- Instalar pacote do pub quando não houver caminho razoável sem ele, com licença compatível, registrando o motivo.

Proibido, sem exceção:
- Publicar: nada em `docs/pages`, feed, `regions.json`, GitHub Pages, releases do GitHub ou upload de pacote de região. Prepare e deixe parado.
- Congelar a época 12, tirar o `"dev": true` ou restaurar o regime publicado.
- Ler, copiar, mover ou commitar o conteúdo de `~/.kenoma-signing/`. O build de release usa a chave pelo caminho que já existe e só.
- Tocar no celular físico. Use só `adb -s emulator-5554`. Se o emulador não abrir, siga com testes de widget e golden e registre.
- Commitar `docs/audio/referencia/`, `docs/lore.md` (ver M0), e-mail, senha ou posição real.
- Apagar histórico, tags, arquivos fora do repositório ou saves do dono.
- Transcrever, imitar ou usar melodia, personagem, nome ou arte protegidos. Toda música é original, instrumental ou de domínio público.
- Regerar `.bin` de região sem necessidade real. Se um sistema exigir, gere só localmente, registre o SHA e anote que o pacote precisa ser publicado pelo dono.
- Enfraquecer, pular ou apagar teste para passar. Um teste só muda se a regra que ele cobre mudou, e isso vai para o registro de decisões.

## 3. Como trabalhar sem ninguém

**Estado em disco.** `docs/lancamento.md` é a memória da execução. Tem uma tabela com uma linha por item de cada marco (id, critério, estado, commit, evidência), com os estados `pendente`, `em andamento`, `feito`, `bloqueado`, e, no topo, uma linha "Próximo passo". Atualize no mesmo commit do trabalho. Depois de compactação, queda, limite de uso ou sessão nova, a primeira coisa é ler esse arquivo, `git status` e `git log -15`, e seguir do "Próximo passo". Nunca confie só na lembrança da conversa.

**Decisões.** `docs/decisoes-lancamento.md` recebe uma entrada curta para cada coisa que você decidiu no lugar do dono: o que era, o que escolheu, por que, e onde se troca (arquivo e chave). Se a dúvida for reversível, decida e siga. Se for irreversível ou estiver na lista de proibições, não faça, marque o item como `bloqueado` e siga com outro.

**Falhas.** Depois de 2 tentativas com causas diferentes no mesmo critério, reverta para o último estado bom, marque `bloqueado` com o erro e as duas tentativas, e passe ao próximo item. Um item bloqueado ganha uma última tentativa no M10. Bloqueado não é atalho para trabalho grande: item grande se divide.

**Sempre entregável.** No fim de cada marco o jogo abre, o save antigo carrega, a suíte passa e sai uma versão (0.32.0 no M1, subindo uma minor por marco). Se a execução parar em qualquer ponto, a última versão tem de servir. Sistema incompleto fica desligado em `core/features.dart` e não aparece na interface.

**Orçamento.** A coluna "horas" dos marcos é o teto de trabalho ativo, sem contar espera por limite de uso. Marque o início e o fim de cada marco com `date -u` em `docs/lancamento.md`. Estourou o teto, feche o que está pronto, passe o resto para a lista "sobras" e siga. As sobras são retomadas, na ordem dos marcos, depois do M10. O polimento nunca consome o tempo de um sistema que falta.

**Contexto.** Leia do GDD só as seções do item em curso. `/compact` perto de 200k se a compactação automática não vier antes. Capturas só no fim de cada seção.

**Agentes.** Os três do repositório, sem criar outros. O `criativo` decide (visual, nomes, textos, som como direção) e confere folhas; peça em lote, uma spec por família ou por conjunto de telas. O `executor` gera arte, áudio e dados por script em lote; amplie o hook dele só para `tools/audio/` e `app/assets/audio/`. O `testador` roda depois de cada mudança de código. Regras, código e integração ficam na thread principal. Dois agentes nunca editam o mesmo arquivo.

**Verificação honesta.** `feito` exige evidência: nome do teste, caminho da captura ou número medido. "Parece certo" não é evidência. O que só a rua, o ouvido ou o moto g54 confirmam fica `feito` com a marca `falta confirmar` e entra em `docs/checklist-celular.md`.

## 4. Regras que valem em todos os marcos

- Offline, determinismo e testes com vetores fixos em toda função que decide mundo. Para cada sistema novo no mundo, um teste mostra dois jogadores do mesmo grupo vendo o mesmo resultado e outro mostra a camada pessoal de um jogador invisível para o outro.
- Toda posição nova guardada (sentinela, armadilha, sítio, lure, altar) fica só no aparelho, fora do backup, da exportação e do QR, com o mesmo tipo de teste que já existe para a casa e as obras.
- Nada pede para entrar em terreno privado, atravessar rua ou dirigir. Alvo no mapa (Fenda, dungeon, altar) só em lugar público e caminhável do OSM, com substituto se não houver um a até 1,5 km. Nada recompensa acima da velocidade de caminhada além do que o GDD já permite.
- Balanceamento só em `app/assets/data/`. IDs estáveis.
- Função nova é app do celular ou objeto do mapa, nunca botão novo solto no HUD.
- Toda função nova entra no registro do menu de debug, para o dono e para o `cmd`: forçar estado, pular espera, dar o item, teleportar até o alvo no simulador.
- Textos em português, nomes próprios sem tradução. Sem reticências nem texto cortado em 360×800, 412×915 e 480×1000, também com fonte do sistema a 130%.
- Nada com cara de Android padrão: diálogo, seletor, aviso, barra e teclado numérico usam o kit do jogo.

## 5. Marcos

### M0 · Preparo e auditoria (1 h)

1. `git status` limpo e `git pull`. Se houver mudança local não commitada, commit dela na `main` local como "estado antes do lançamento", sem push, se a suíte passar; se não passar, `git stash` com nome e registro. Crie a tag local `antes-do-lancamento` e a branch `lancamento`.
2. Coloque `docs/lore.md` (a bíblia da franquia, que o dono deixou no repositório) em `.git/info/exclude`. É a fonte do lore e da história. O repositório é público: o arquivo inteiro não sobe, só os textos que entram no jogo.
3. Rode as duas suítes e guarde a linha de base: testes, p90 dos testes de perf, tamanho do APK, tempo de abertura no emulador.
4. Escreva no `CLAUDE.md` uma seção temporária de até 6 linhas "Execução do lançamento", apontando para este arquivo e para `docs/lancamento.md`. Ela sai no M10.
5. Audite. Para cada sistema das fases 0 a 3 do Roadmap, marque existe, parcial ou falta, com o arquivo que prova. Para cada tela e cada família de sprite, uma linha. Use isso para preencher a tabela inteira de `docs/lancamento.md`, incluindo itens que este arquivo esqueceu e o Roadmap pede.

Pronto quando a tabela cobre os marcos M1 a M10 e nenhum sistema do Roadmap das fases 0 a 3 está sem linha.

### M1 · Guia visual e kit (2 h)

O dono pediu para refazer toda a arte e todas as telas. Antes de redesenhar, uma direção única, para o resultado parecer um jogo só.

1. O `criativo` revê `docs/art/estilo-criaturas.md`, `estilo-mapa.md` e `estilo-ui.md`, aponta o que está fraco olhando as folhas e as capturas atuais, e entrega as mudanças. Continuam fixos: grade de 2 dp, contorno `#1a1424`, Véu `#9b7bff`, sinal `#5fd3c6`, Essência `#ff7a45`, cidade fria e dessaturada, camada emissiva, costura e vão do Véu, bicho real de base, elegante e um pouco sinistro, horror cósmico crescendo com a etapa.
2. Gostos já ditos pelo dono, que valem como critério de reprovação: nada cartunesco, nada chapado (os retratos de 128 já foram reprovados por isso), bicho que não se reconhece, objeto que lê como ícone ou móvel, efeito pintado por cima de telhado ou asfalto, quadrado translúcido como efeito, mistura de tamanhos de pixel.
3. Kit de interface em pixel art completo e com nome: molduras, botões e estados, abas, listas, cartões, barras, campos, diálogos, os três tipos de aviso, vazio, carregando, bloqueado, erro. Tema único em código e uma galeria no menu de debug com todas as peças.

Pronto quando a galeria está capturada nas três larguras e a spec cabe nos três guias.

### M2 · Toda a arte refeita (4 h)

Refaça por conjuntos, nesta ordem: Conjurador e Familiar (com as três formas de escola); 12 famílias nas cinco formas; 12 criaturas de ritual; Fagulhas; retratos; mapa (chão, prédios, vegetação, água, luz, bairros, postes); casa e lote; quatro obras; tráfego, passantes e bichos; clima e eventos; itens, ícones de app e de tipo.

- **Só troca se melhorar.** Cada conjunto novo passa por uma folha lado a lado com o atual, em tamanho de jogo e ampliado, de dia e de noite. O `criativo` julga item por item contra os critérios do M1 e a régua. Perdeu ou empatou, fica o atual, com o motivo no registro. As formas e os bichos aprovados (morcego, saruê, coruja-buraqueira, teú, Humoth "Letreiro" e os demais dos conceitos) mantêm identidade; o que muda é o acabamento, o volume, a luz e a animação. A barra é mais alta para os Arquétipos do mapa, que o dono aprovou.
- No máximo 3 rodadas por conjunto. Geração por script versionado em `tools/art/`.
- Pontos fracos já conhecidos que têm de ser resolvidos: luz do Rust apagada (`#93A1B3`) e o vão dele de dia; emissivas no piso em Glare e Sprig; vão do Frond no retrato; costuras que somem nos Ecos pequenos; cabeças da Entidade do Clod; densidade de pixel do avatar.
- Toda criatura mantém parado, movimento, alerta, fuga, nascer e sintonizada, mais o retrato animado.

Pronto quando cada conjunto tem folha antes e depois em `docs/art/lancamento/`, `regua.py` e os testes de arte passam, e o tempo de quadro do teste de perf não piorou mais de 5% sobre a linha de base.

### M3 · Todas as telas refeitas (3 h)

HUD, celular e todos os apps, sintonia, ritual, casa, construção, obras, chat, fórum, ajustes, diálogos, abertura e carregamento.

- Antes de cada tela, uma frase: o que o jogador vem fazer aqui. Essa ação fica ao alcance do polegar e é a coisa mais visível.
- Ação principal de cada app a no máximo 2 toques do mapa. Alvo de toque de no mínimo 48 dp. Contraste de texto de no mínimo 4,5:1. Cor nunca é o único sinal, o tipo sempre tem ícone.
- Com os apps novos dos próximos marcos o celular vai encher: desenhe já a organização dele em páginas ou pastas.
- Ajustes ganha: volumes separados (música, efeitos, instrumentos), vibração, reduzir movimento e clarões, texto grande, modo daltônico da sintonia, Completo e Simplificado.

Pronto quando todas as telas têm captura nas três larguras em claro e escuro do mapa, um teste percorre todas sem overflow, inclusive a 130% de fonte, e nenhuma usa widget Material visível.

### M4 · Revisão dos sistemas que já existem (1,5 h)

1. Sintonia. Leia `Lembrete - Sintonia do Fogo.md`: a onda que se vê precisa corresponder ao dial certo, e a Planta não pode fechar a janela de acerto a ponto de ficar impossível. Se já foi resolvido, mostre o teste; se não, corrija e teste os 12 tipos em todos os níveis com um jogador simulado mediano e um bom.
2. Percorra cada sistema existente contra a seção dele no GDD e feche as diferenças. Inclua os itens abertos de `docs/backlog.md`: seiva e madeira como itens da Horta, limite da Coleção contra o santuário (padrão: o santuário limita só as criaturas da casa e nunca bloqueia captura nem fusão), bairros vindos do OSM se der sem regerar o mundo, tráfego que parece teleportar.
3. Corrija erros achados no caminho. Aumente a cobertura onde a regra não tinha teste.

### M5 · Fechar a fase 2 (3 h)

Use os "primeiros recortes" do GDD quando existirem. Para o que não tem recorte, estes são os padrões:

- **Instrumentos, etapa 2.** O dono ainda não confirmou as opções. Adote ocarina, timbre limpo, opção A de cada canção e o nome provisório "Ocarina de barro", tudo em dados e trocável por uma chave. App com o controle em cruz, aprendizado de Calma e Despertar pelo mentor e de Chuva sob chuva, efeitos, esperas e registro no Grimório. Toda canção continua no laboratório de som com curta, completa e partitura. Acrescente Sol, Vento, Caminho e Ninar com 6 notas originais, no mesmo teste de originalidade.
- **Estações no mundo** pela seed, com aparência por bioma, e as estações da casa que faltam.
- **Gadgets e equipamento:** os quatro do GDD, em mundano, encantado e arcano, amuleto e anel, e a combinação de equipamentos com as duas receitas citadas.
- **Constelações:** 12 de tipo ou família e as 2 de tipos mistos do GDD, descobertas pelo uso e registradas.
- **Lures e decoração,** com o resultado calculado pelo tempo ao abrir. **Expedições** só para células visitadas.
- **Estabilidade** em três graus, **companheiro**, e **vínculo** com oferenda em dias diferentes e afinidade.
- **Escavação** com detector, grade, faixas 1 a 3, par de minério pela seed do grupo e mesa de fósseis.
- **Restante das obras** da tabela do GDD: feche as quatro atuais e acrescente santuário, represa, antena e estação meteorológica. As demais ficam nas sobras.
- **Viagem com rota e veículos especiais** do tráfego, no que faltar.

### M6 · Fase 3, o fim de jogo (4 h)

Na ordem, porque um depende do outro:

1. **Exposição ao Véu:** sobe, desce, muda percepção e interface, sempre com reduzir movimento respeitado.
2. **Fendas** com os seis estados do GDD calculados da data de nascimento e da seed, entorno alterado pela costura do Véu, sinal no mapa e no Radar, selamento em ritual grande, cicatriz e loot. Ligue as condições "Morros" e cicatriz de Fenda que os rituais esperam.
3. **Incursões:** rota ramificada de salas (sintonia, ritual, escolha com risco, descanso, tesouro, guardião), começadas no lugar e continuáveis de qualquer um. Dungeon de 10 a 20 min com tema pelo bioma e recompensa semanal, Fenda de 15 a 30 min. No mínimo 5 salas diferentes de cada tipo, montadas pela seed.
4. **Fase de pressão do ritual** com sigilos desenhados e sigilos falsos nos fortes.
5. **Soberanos:** os sete da bíblia (`docs/lore.md`), cada um com arte própria, regra própria e várias fases que somam sintonia, sigilos e Círculo. São contidos, nunca capturados.
6. **Captura de Arquétipo** por vínculo ou Incursão, como o GDD prevê para quando elas existirem.
7. **Conjurador até 40:** curva do GDD, bônus diário em dobro, magias (1 de estabilização, 6 utilitárias, 3 elite), build travada na rua, linhas de especialização com traços, transcrição, especializações avançadas, troca de escola no 30.
8. **Exclusivas das escolas:** Artificiais, Implantes e Sentinelas; Guardiões de Lugar e Incorporação; Quimeras, Relicários e armadilhas.
9. **Corrompidas** e purificação, **grimórios** com páginas e livros, **rituais de mundo**, **grandes obras** do crafting, **receitas de janela**, **altares efêmeros**, **Mercador Errante**, **pescaria**, minérios das faixas 4 a 7, **gemas** e **ofícios**.

Cada um entra primeiro como fatia fina jogável de ponta a ponta, com teste e arte definitiva. Largura de conteúdo vem depois, em dados.

### M7 · História e conteúdo (1,5 h)

- Quatro atos do nível 1 ao 40 por chat e fórum, com os personagens e o tom da bíblia. O mentor nunca se explica por inteiro e o Familiar aprende a falar aos poucos. Semanal do mentor e rumores.
- Perguntas em aberto na bíblia não se resolvem por conta própria. Padrões provisórios: o grimório reaparece no fim do Ato II; o Familiar lembra o nome perto do fim do Ato IV, mas o nome aparece só em glifos de Aklo, para o dono escrever depois. Registre os dois.
- A Máscara sem boca vira cosmético no nível 40. A escolha final do nível 40 abre o que já existe, sem prometer O Rasgo.
- Verbete completo e dica para cada espécie, item, Soberano e lugar. Um teste falha com texto vazio, provisório ou repetido.
- Todos os textos novos vão também para os `docs/textos-*.md`, para o dono revisar.

### M8 · Som (1 h)

- Tudo por script em `tools/audio/`, sem sample externo, no espírito da síntese que já existe. O dono já mandou tirar sons de teste ruins uma vez: prefira poucos, curtos, baixos e variados.
- Efeitos com 3 variações para toque, captura, falha, coleta, fusão, ritual, Fenda e aviso. Ambiente de cidade, chuva, vento e noite.
- Música original e instrumental: mapa de dia, mapa de noite, casa, ritual, Fenda, Soberano e tema do título, em laço sem emenda audível, com troca suave. Nada de trilha adaptativa em camadas.
- Respeita o modo silencioso, o foco de áudio do Android e a música que o jogador já estiver ouvindo.

Marque tudo como `falta confirmar`, porque só o ouvido do dono aprova.

### M9 · Equilíbrio, primeira hora e robustez (2 h)

1. **Simulador de progressão** em `app/tool/`, sobre as regras reais do jogo, sem duplicar fórmula: perfis de 15, 35 e 60 minutos por dia, jogador novo, 90 dias, três escolas, com e sem casa. Alvos do GDD para o perfil de 35 minutos: nível 5 no 2º dia, 12 na 2ª semana, 20 por volta do dia 25, 30 por volta do 50 e 40 por volta do 90, com folga de 20%. Nenhum material trava a história, nenhuma escola fica mais de 15% atrás. Ajuste só dados e entregue a tabela em `docs/balanceamento.md`.
2. **Primeira hora:** um teste percorre da instalação ao nível 3 sem beco sem saída, sem GPS por alguns minutos, sem internet e com permissão negada. Cada sistema se apresenta uma vez, na hora em que abre, pela voz de alguém do jogo.
3. **Save:** todas as versões antigas guardadas em teste migram até a atual, mais corrupção, disco cheio, app morto no meio da escrita, relógio para trás e fuso trocado.
4. **Desempenho:** abertura, quadro, memória e tamanho contra a linha de base. A medida que vale é a do moto g54, que fica para o dono; deixe o roteiro de medição pronto.
5. **Bateria e segundo plano** conforme `docs/teste-de-rua.md`, no que der para revisar em código.
6. Fuzz do mundo: 10 mil células e janelas, em Campinas e em São Paulo, sem exceção nem alvo inalcançável.

### M10 · Candidato a lançamento (1 h, mais as sobras)

1. Dois sabores de build. O do dono, com menu de debug, laboratório e `kenoma/debug_cmd`. O dos amigos, sem nada disso e sem os OGG do laboratório, abrindo direto no jogo. Um teste ou script inspeciona o APK dos amigos e falha se achar algo do debug.
2. Regiões fora do APK dos amigos, com o download pelo catálogo assinado pronto e testado contra um servidor local. Publicar é do dono. Até lá, gere também uma variante com Campinas embutida, para ele conseguir testar.
3. Tela de créditos com as atribuições exigidas (OSM, Overture, Open-Meteo, fontes, pacotes), texto curto do que o jogo guarda e onde, aviso de segurança na rua, permissões pedidas só na hora do uso.
4. `docs/beta.md` reescrito para esta versão, notas da versão, `docs/distribuicao.md` atualizado com a ordem exata do que falta o dono fazer.
5. `docs/checklist-celular.md`: consolide o que se repete e ponha no topo um roteiro curto de rua, de até 25 itens, por ordem de risco. Item antigo não confirmado não some, vai para uma seção abaixo.
6. Última tentativa nos bloqueados e retomada das sobras, na ordem dos marcos.
7. Tire a seção temporária do `CLAUDE.md` e atualize o que ficou desatualizado nele. `docs/GDD.md` recebe só uma lista "Mudanças da execução de lançamento" no fim, para o dono passar ao documento original.
8. Versão `1.0.0-rc.1`, os APKs assinados, com SHA-256, fora do git.

## 6. Relatório final

Uma página em `docs/relatorio-lancamento.md`, impressa também na conversa: a tabela de marcos com feito, bloqueado e sobras; o que você decidiu sozinho e o dono deveria rever primeiro (no máximo 10); arte que ficou a antiga e por quê; números de antes e depois; onde estão os APKs; e o que só ele pode fazer, em ordem. Diga com clareza o que não ficou pronto. Um jogo incompleto descrito com honestidade serve mais do que um completo no papel.

Comece pelo M0.
