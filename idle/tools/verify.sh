#!/bin/bash
# Confere tudo antes de um commit: testes da lógica, smoke (servidor + cliente), build do Rojo e tipos.
# Precisa de luau, rojo e luau-lsp no PATH; DEFS aponta para o globalTypes.d.luau do Roblox.
set -eo pipefail
cd "$(dirname "$0")/.."
luau tests/run.luau | tail -1
bash tests/smoke/run.sh | tail -1
W=$(mktemp -d)
rojo sourcemap default.project.json -o "$W/sm.json" >/dev/null
rojo build default.project.json -o "$W/x.rbxlx" >/dev/null
if [ -n "$DEFS" ]; then
	bad=$(luau-lsp analyze --definitions="$DEFS" --sourcemap="$W/sm.json" --no-strict-dm-types src 2>&1 | grep -v "INFO\|WARN" | grep -v "^$" || true)
	[ -z "$bad" ] || { echo "FALHOU: tipos"; echo "$bad" | head -30; exit 1; }
fi
rm -rf "$W"
echo "IDLE OK"
