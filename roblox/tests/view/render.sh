#!/bin/bash
# Gera prints aproximados da base e do mapa (sem abrir o Roblox): exporta a cena com o luau e desenha com three.js.
# Uso: bash render.sh pasta_saida   (precisa de luau, python3, node com playwright e o pacote three)
set -e
cd "$(dirname "$0")"
OUT=${1:-/tmp/7x-view}
mkdir -p "$OUT"
LUAU=${LUAU:-luau}
# com VIEWS=a,b a cena só exporta essas vistas (a cena inteira passa do limite de memória do luau)
# com MODELOS3D=pasta (saída do tools/blender/modelos.py + previa_pecas.py) a cena usa os modelos do Blender
# como se já tivessem sido enviados ao Roblox (ReplicatedStorage.Modelos3D com uma MeshPart por cor)
PRE=""
if [ -n "$MODELOS3D" ]; then
  PRE=$(python3 - "$MODELOS3D" <<'PY'
import glob, json, os, sys
pasta = sys.argv[1]
out = ["PREVIA_MODELOS = {"]
for arq in sorted(glob.glob(os.path.join(pasta, "*.pecas.json"))):
    nome = os.path.basename(arq)[:-len(".pecas.json")]
    cores = {}
    ca = os.path.join(pasta, nome + ".cores.json")
    if os.path.exists(ca):
        cores = json.load(open(ca))
    linhas = []
    for p in json.load(open(arq)):
        c = cores.get(p["nome"], {"c": "#a3a2a5", "metal": 0})
        linhas.append('{"%s",%s,%s,%s,%s,%s,%s,"%s",%s}' % (p["nome"], *p["c"], *p["s"], c["c"], c.get("metal", 0)))
    out.append('["%s"]={%s},' % (nome, ",".join(linhas)))
out.append("}")
print("\n".join(out))
PY
)
fi
{ if [ -n "$VIEWS" ]; then echo "VIEWS_WANT = \"$VIEWS\""; fi; echo "$PRE"; cat scene.luau; } > ../smoke/_scene.luau
python3 ../smoke/bundle.py "$OUT/scene.luau" _scene.luau
rm ../smoke/_scene.luau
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
