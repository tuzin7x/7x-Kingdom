#!/bin/bash
# Teste de fumaça do 7x Kingdom: Linha de Frente: servidor + cliente num Roblox falso. Precisa de python3 e luau no PATH.
set -eo pipefail
cd "$(dirname "$0")"
OUT=$(mktemp -d)
python3 bundle.py "$OUT/smoke.luau"
${LUAU:-luau} "$OUT/smoke.luau" | tail -3
rm -rf "$OUT"
