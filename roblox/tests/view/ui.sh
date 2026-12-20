#!/bin/bash
# Prints aproximados das telas (HUD e janelas) sem abrir o Roblox.
# Uso: bash ui.sh pasta_saida   (precisa de luau, python3 e node com playwright)
# Variáveis: UI_W/UI_H (tamanho da tela, padrão 844x390 = celular deitado), SCREENS=loja,vip,...
#   ARTE=pasta com os PNG da arte pintada (tools/arte/png): mostra as telas como ficam depois do envio
#   ARTE_RETRATOS=tools/blender/retratos/png (junto com ARTE): os retratos dos comandantes (retrato_<id>)
set -e
cd "$(dirname "$0")"
OUT=${1:-/tmp/7x-ui}
mkdir -p "$OUT"
LUAU=${LUAU:-luau}
{ echo "UI_W = ${UI_W:-844}; UI_H = ${UI_H:-390}"; [ -n "$SCREENS" ] && echo "SCREENS = \"$SCREENS\"";
  [ -n "$ARTE" ] && echo "ARTE_NAMES = {$(cd "$ARTE" && ls *.png | sed 's/\.png$//; s/.*/"&",/' | tr -d '\n')$( [ -n "$ARTE_RETRATOS" ] && cd "$ARTE_RETRATOS" && ls *.png | grep -v '^estatua_' | sed 's/\.png$//; s/.*/"retrato_&",/' | tr -d '\n')}"; } > ../smoke/_ui_pre.luau
cp ui.luau ../smoke/_ui.luau
python3 ../smoke/bundle.py "$OUT/ui.luau" _ui.luau
rm ../smoke/_ui.luau
# variáveis antes do teste
python3 - "$OUT/ui.luau" ../smoke/_ui_pre.luau <<'PY'
import sys
p, pre = sys.argv[1], open(sys.argv[2]).read()
s = open(p).read()
s = s.replace("-- Exporta a interface (ScreenGuis)", pre + "\n-- Exporta a interface (ScreenGuis)", 1)
open(p, 'w').write(s)
PY
rm ../smoke/_ui_pre.luau
"$LUAU" "$OUT/ui.luau" > "$OUT/ui_out.txt" 2>&1 || true
grep -v "@@UI@@" "$OUT/ui_out.txt" | tail -5
node ui.mjs "$OUT/ui_out.txt" "$OUT"
