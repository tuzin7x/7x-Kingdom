# 7x Kingdom — prepara os modelos gerados (saida/*.fbx) para o visualizador de testes (tests/view) mostrar as
# cenas como ficam DEPOIS do envio ao Roblox: para cada modelo grava
#   <nome>.glb         a malha (eixos do Roblox: Y para cima, a frente do Blender, -Y, vira +Z)
#   <nome>.pecas.json  cada peça como o Roblox importa: nome, centro e tamanho da caixa (MeshPart sem giro)
# Uso:  python previa_pecas.py <pasta_saida> [nome ...]
import glob
import json
import os
import sys

import bpy
from mathutils import Vector


def roblox(v):
    # mesmos eixos do exportar() de base.py: (x, y, z) do Blender -> (x, z, -y) do Roblox
    return Vector((v.x, v.z, -v.y))


def um(fbx):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx, axis_forward="-Z", axis_up="Y")
    pecas = []
    for o in bpy.context.scene.objects:
        if o.type != "MESH":
            continue
        pts = [roblox(o.matrix_world @ v.co) for v in o.data.vertices]
        if not pts:
            continue
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        c, s = (lo + hi) / 2, hi - lo
        pecas.append({"nome": o.name, "c": [round(c.x, 4), round(c.y, 4), round(c.z, 4)],
                      "s": [round(max(s.x, 0.05), 4), round(max(s.y, 0.05), 4), round(max(s.z, 0.05), 4)]})
    base = os.path.splitext(fbx)[0]
    with open(base + ".pecas.json", "w", encoding="utf-8") as f:
        json.dump(pecas, f, ensure_ascii=False)
    bpy.ops.export_scene.gltf(filepath=base + ".glb", export_format="GLB", export_yup=True, export_apply=True,
                              export_materials="NONE", export_normals=True)
    return len(pecas)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    pasta, nomes = args[0], args[1:]
    arqs = [os.path.join(pasta, n + ".fbx") for n in nomes] if nomes else sorted(glob.glob(os.path.join(pasta, "*.fbx")))
    for a in arqs:
        print("ok", os.path.basename(a), um(a), "peças")


if __name__ == "__main__":
    main()
