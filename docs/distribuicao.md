# Distribuição: a época de desenvolvimento vira a primeira publicada

Até a distribuição o jogo fica em **modo de desenvolvimento** (GDD, Épocas; `CLAUDE.md`, regra 5; desde a 0.25.2): uma época
só, a 12, embarcada no APK e ativa desde 2026-09-22, com `"dev": true` em `app/assets/data/epochs.json`. Mudança de mundo
entra nela direto. O app nunca mostra mundo desatualizado e não funde épocas do feed.

Este é o passo a passo do dia em que o dono disser que vai distribuir. Nada aqui é feito sem esse pedido. Publicar
(`docs/pages`, GitHub Pages) continua precisando de autorização explícita, a cada vez.

## 0. O que falta o dono fazer, em ordem (1.0.0-rc.1)

1. **Testar na rua** com a build do dono: o roteiro do topo de `docs/checklist-celular.md`.
2. **Backup das chaves** (seção 1), se ainda não há um recente fora do notebook.
3. **Mandar a variante `campinas`** para um ou dois amigos: ela já funciona, sem publicar nada. É o jeito de testar com gente
   antes de o catálogo existir.
4. **Decidir se congela a época 12** (seções 2 e 3). Enquanto não congelar, cada versão nova pode mudar o mundo, e todos do
   grupo precisam atualizar juntos.
5. **Publicar o catálogo de regiões** (seção 4), que é o que a build `amigos` precisa para baixar o mapa.
6. **Conferir a `amigos`** num aparelho sem o jogo: instalar, tocar em "Baixar o mapa" e jogar com o avião ligado.
7. **Juntar a branch `lancamento` na `main`** e criar a versão `1.0.0` (a mesma, sem o `-rc.1`, se nada mudar).

## 1. Backup das chaves (antes de tudo)

A chave de release (`~/.kenoma-signing/kenoma-release.jks`) é o que deixa os amigos instalarem as versões seguintes por
cima, sem perder o save. A de publicação (`~/.kenoma-signing/publicacao_ed25519.pem`) assina o feed. Sem backup, perder o
notebook é perder as duas.

1. `./scripts/backup_signing_key.sh /pasta/de/destino` (gera `kenoma-signing-AAAAMMDD.tar.gz.gpg`, cifrado; a senha vai
   para um cofre de senhas, separada do arquivo).
2. `./scripts/backup_signing_key.sh --verify kenoma-signing-AAAAMMDD.tar.gz.gpg`.
3. Guarde uma cópia fora do notebook e anote a data em `docs/assinatura.md` ("Faça backup da chave agora").

## 2. Congelar a época 12 como a primeira publicada

1. Em `app/assets/data/epochs.json`: tire `"dev": true` e o comentário `"_"`. O `id` continua 12 (ele entra no hash do
   mundo e nos `since_epoch`; o mundo dos amigos é o mesmo que o dono já joga).
2. O início fica no passado (`2026-09-22T00:00:00Z`): é a primeira publicada e ninguém tem outra, então não há mundo a
   preservar antes dela. O `valid_until_utc` passa a ser o dia da distribuição + 90 dias.
3. Confira que tudo o que a época lista está no APK ou no catálogo assinado: `flutter test test/data/embedded_region_test.dart`.

## 3. Voltar com as regras do regime publicado

1. **Trava de release:** restaure `app/test/release_guard_test.dart` do git (`git log --diff-filter=D -- app/test/release_guard_test.dart`
   mostra o commit da 0.25.2 que o tirou; `git show <commit>^:app/test/release_guard_test.dart`) e troque as referências
   à época 12 de teste pela próxima época, quando ela existir.
2. **`CLAUDE.md`, regra 5:** volta o texto do regime publicado (o da 0.25.1 no git): nunca alterar época publicada, época
   nova com início em 2099 até publicar (`scripts/set_epoch_start.py`, 7 dias ou mais de antecedência), `since_epoch` em
   espécie, item ou bioma novo, e a linha da pipeline "nunca regere por cima um `.bin` commitado".
3. **Aviso de mundo desatualizado:** volta sozinho quando o `"dev"` sai (`EpochSchedule.isStale`).
4. **Feed:** sem o `"dev"`, `loadEpochsJson` volta a fundir o `epochs.json` assinado.

## 4. Feed e regiões

1. `docs/pages/epochs.json` ainda tem as épocas 0 a 7 da fase de testes. Ele é substituído pelo `epochs.json` do app
   (só a 12): `./scripts/assinar_publicacao.sh` (copia, assina e confere; não publica).
2. Um aparelho que guardou o feed antigo não volta para as épocas 0 a 7: o app recusa época do feed com id menor que a
   maior embutida.
3. **O catálogo de regiões:** `./scripts/assinar_regioes.py campinas,sao_paulo 12` (usa a chave de publicação; não publica) e
   confira `docs/pages/regions.json`. Os arquivos já estão na release `regioes-dev`; não troque nenhum com `subir_regioes.sh`
   sem reassinar.
4. Publicar: commit de `docs/pages/`, `git subtree push --prefix docs/pages origin gh-pages` e
   `curl -s https://numb4r.github.io/Kenoma/regions.json | head`. Só o dono.

## 5. A versão que vai para os amigos

1. Versão nova, `flutter analyze` limpo, `flutter test` passando, release assinada com a chave de release
   (`apksigner verify --print-certs`, digest de `docs/assinatura.md`).
2. Save com migração testada a partir do save do aparelho do dono.
3. Daqui em diante, mudança de mundo vai para uma época nova (13), com início em 2099 até publicar.
4. **São três sabores de build** (1.0, `app/android/app/build.gradle.kts` e `lib/core/features.dart`, `kOwnerBuild`), com o mesmo
   id e a mesma chave: um instala por cima do outro sem perder o save.

   | Sabor | Debug, simulador e laboratório | Mapas no APK | Para quem |
   |---|---|---|---|
   | `dono` (o padrão) | sim | Campinas e São Paulo | o dono |
   | `amigos` | não | nenhum: baixa pelo catálogo assinado | os amigos, depois do catálogo publicado |
   | `campinas` | não | Campinas | os amigos, desde já |

   ```
   cd app
   flutter build apk --release --flavor dono --target-platform android-arm64
   flutter build apk --release --flavor amigos --target-platform android-arm64
   flutter build apk --release --flavor campinas --target-platform android-arm64
   cd ..
   scripts/inspecionar_apk.py <amigos.apk> <dono.apk>
   scripts/inspecionar_apk.py <campinas.apk> <dono.apk> --com-mapa
   ```

   O script procura no APK o canal `kenoma/debug_cmd`, as telas e os textos do debug e os OGG do laboratório, e falha se achar
   algum. O APK do dono serve de controle: cada marca tem de aparecer nele, senão a busca não prova nada.

## 6. O que o jogo guarda no aparelho

Para contar a quem recebe o APK: além do jogo (nível, criaturas, bolsa, Bestiário), o save guarda só neste aparelho a
**última posição do mapa**, arredondada para a célula do mapa (z21, uns 17 m de lado), para a próxima abertura já preparar
aquela área (0.26.4, chave `map_last_cell`). Ela nunca sai do celular: o backup e a exportação do save tiram a chave, o QR
do grupo só leva o código do grupo, e nada a envia pela rede. Recomeçar do zero também a apaga.

Da 0.28.0 em diante, o mesmo vale para a **casa**: o lugar fica só neste aparelho, arredondado para a célula z21 onde o
jogador a definiu (chave `home_cell`). O backup (também o automático do Android, desde a 1.0) e a exportação tiram a chave (restaurado, o jogo volta com o Armazém e as
estações, mas sem lugar: é preciso definir a casa de novo), o QR e o código do grupo nunca a levam, e as obras
compartilhadas, quando existirem, também não. Só o próprio jogador vê a casa no mapa. Um teste (`test/crafting/home_test.dart`)
falha se a célula aparecer no backup ou no QR.

Da 0.30.0 em diante, também as **obras no mundo** (horta, mina, forja, observatório): a posição de cada uma fica só neste
aparelho, em células z21 com duas casas decimais (uns 20 cm), na chave `works_at`, fora do bloco `works`. O backup e a
exportação tiram a chave (restauradas, as obras voltam com quem trabalha, o depósito e a manutenção, mas "sem lugar": o
jogador vai aonde quer e planta de novo pelo app Obras), o QR do grupo nunca a leva e nada a envia pela rede. O que a
obra muda no mapa (o entorno, a fumaça, os Ecos e os meteoros a mais) é da camada pessoal: amigos do mesmo grupo não veem.
Os testes `test/crafting/works_test.dart` e `test/world/works_world_test.dart` falham se a posição aparecer no backup ou
no QR, ou se a obra de um jogador aparecer no mundo de outro.
