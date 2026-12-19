#!/bin/bash
# Gera prints aproximados da base e do mapa (sem abrir o Roblox): exporta a cena com o luau e desenha com three.js.
# Uso: bash render.sh pasta_saida   (precisa de luau, python3, node com playwright e o pacote three)
set -e
cd "$(dirname "$0")"
OUT=${1:-/tmp/7x-view}
mkdir -p "$OUT"
LUAU=${LUAU:-luau}
cp scene.luau ../smoke/_scene.luau
python3 ../smoke/bundle.py "$OUT/scene.luau" _scene.luau
rm ../smoke/_scene.luau
"$LUAU" "$OUT/scene.luau" > "$OUT/out.txt" 2>&1 || true
grep "@@JSON@@" "$OUT/out.txt" | sed 's/^@@JSON@@//' > "$OUT/scene.json"
grep -v "@@JSON@@" "$OUT/out.txt" | tail -3
node render.mjs "$OUT/scene.json" "$OUT" "$THREE_DIR"
