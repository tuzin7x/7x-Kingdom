#!/bin/bash
# Testes de fumaça da interface: roda o cliente num Roblox falso (mock.luau),
# abre todos os painéis, clica em todos os botões e toca em tudo na base e no mapa.
# Precisa de python3 e do luau no PATH (ou em LUAU=/caminho/luau).
set -e
cd "$(dirname "$0")"
LUAU=${LUAU:-luau}
OUT=$(mktemp -d)
python3 bundle.py "$OUT/ui.luau" test.luau
python3 bundle.py "$OUT/main.luau" main_test.luau
python3 bundle_srv.py "$OUT/srv.luau"
"$LUAU" "$OUT/ui.luau" | tail -1
"$LUAU" "$OUT/main.luau" | tail -1
"$LUAU" "$OUT/srv.luau" | tail -1
rm -rf "$OUT"
