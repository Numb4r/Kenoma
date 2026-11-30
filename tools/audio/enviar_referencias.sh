#!/bin/bash
# Põe as gravações de referência do dono (docs/audio/referencia/, fora do git) na pasta do app no aparelho, onde o
# Laboratório de som do debug as lista para comparar com os timbres sintetizados. Nunca entram no git nem em APK nenhum.
#   tools/audio/enviar_referencias.sh [serial]     (padrão: o celular, ZF524FMMGF; emulador: emulator-5554)
# Só copia arquivos: não toca no app nem na tela.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="$ROOT/docs/audio/referencia"
SERIAL="${1:-${KENOMA_CELULAR:-ZF524FMMGF}}"
DEST=/sdcard/Android/data/com.numb4r.kenoma/files/referencia
if [ ! -d "$SRC" ] || [ -z "$(ls -A "$SRC")" ]; then echo "sem gravações em docs/audio/referencia: nada a enviar"; exit 0; fi
adb -s "$SERIAL" shell mkdir -p "$DEST"
adb -s "$SERIAL" push "$SRC"/. "$DEST"/ | tail -1
