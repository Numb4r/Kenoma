#!/bin/bash
# A suíte principal em 4 partes ao mesmo tempo (os mesmos testes; o game_map_screen_test sozinho segurava ~4 min em série).
#   scripts/suite.sh [pasta dos logs]    saída 0 só com o analyze limpo e as 4 partes com saída 0
set -uo pipefail
cd "$(dirname "$0")/../app" || exit 1
export PATH="$HOME/development/flutter/bin:$PATH" ANDROID_HOME="$HOME/Android/Sdk"
LOGS="${1:-$(mktemp -d)}"; mkdir -p "$LOGS"; rm -f "$LOGS"/analyze.log "$LOGS"/parte-*.log
N=4; ruim=0; pids=()
flutter analyze > "$LOGS/analyze.log" 2>&1 || { ruim=1; tail -n 20 "$LOGS/analyze.log"; }
for i in $(seq 0 $((N - 1))); do
  flutter test --exclude-tags perf --total-shards $N --shard-index "$i" --concurrency=3 --reporter expanded > "$LOGS/parte-$i.log" 2>&1 & pids+=($!)
done
for i in "${!pids[@]}"; do
  wait "${pids[$i]}"; c=$?
  echo "parte $i exit=$c · $(tail -n 1 "$LOGS/parte-$i.log" | cut -c1-120)"
  [ $c = 0 ] || { ruim=1; grep -F '[E]' "$LOGS/parte-$i.log" | head -20; }
done
echo "logs: $LOGS"; echo "exit=$ruim"; exit $ruim
