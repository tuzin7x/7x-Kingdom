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
if [ -n "$VIEWS" ]; then
  # só as vistas pedidas entram no JSON (variável global lida pelo dump do scene.luau)
  { echo "SCENE_VIEWS = \"$VIEWS\""; cat "$OUT/scene.luau"; } > "$OUT/scene.tmp" && mv "$OUT/scene.tmp" "$OUT/scene.luau"
fi
"$LUAU" "$OUT/scene.luau" > "$OUT/out.txt" 2>&1 || true
grep "@@JSON@@" "$OUT/out.txt" | sed 's/^@@JSON@@//' > "$OUT/scene.json"
# com VIEWS=a,b guarda só essas cenas no JSON (todas juntas passam do limite de texto do navegador)
if [ -n "$VIEWS" ]; then
  python3 - "$OUT/scene.json" "$VIEWS" <<'PY'
import re, sys
path, want = sys.argv[1], set(sys.argv[2].split(','))
d = open(path, 'rb').read().strip()
marks = [(m.start(), m.group(1).decode()) for m in re.finditer(rb'[{,]"([a-z_0-9]+)":\{"parts":', d)]
keep = []
for i, (pos, name) in enumerate(marks):
    end = marks[i + 1][0] if i + 1 < len(marks) else len(d) - 1
    if name in want:
        keep.append(d[pos + 1:end])
open(path, 'wb').write(b'{' + b','.join(keep) + b'}')
PY
fi
grep -v "@@JSON@@" "$OUT/out.txt" | tail -3
node render.mjs "$OUT/scene.json" "$OUT" "$THREE_DIR"
