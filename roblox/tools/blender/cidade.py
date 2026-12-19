# 7x Kingdom — prévia da cidade inteira com os prédios do Blender, nas posições do jogo (Data.SLOTS).
# Uso:  python cidade.py <pasta_com_os_fbx> <saida.png> [--amostras N]
#   1) gere os prédios antes:  python modelos.py <pasta_com_os_fbx>
#   2) este script lê src/shared/Data.luau, importa cada predio_<tipo>.fbx e monta a cidade como no jogo:
#      mesmo tamanho de terreno (8 studs por célula, prédio com 90% do lado menor), platôs de pedra,
#      ruas, muralha com torres e árvores. Só serve para ver o conjunto; o jogo monta tudo sozinho.
import math
import os
import random
import re
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import bloco, coluna, esfera, mat  # noqa: E402

C = 8  # studs por célula (City.C)
RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def ler_slots():
    txt = open(os.path.join(RAIZ, "src", "shared", "Data.luau"), encoding="utf-8").read()
    bloco_slots = txt[txt.index("D.SLOTS = {"):txt.index("D.SLOT_BY_ID")]
    slots = []
    for m in re.finditer(r'id = "(\w+)", type = "(\w+)", gx = ([\d.]+), gy = ([\d.]+), w = ([\d.]+), d = ([\d.]+)', bloco_slots):
        slots.append(dict(id=m[1], tipo=m[2], gx=float(m[3]), gy=float(m[4]), w=float(m[5]), d=float(m[6])))
    return slots


def importar(arq):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=arq, axis_forward="-Z", axis_up="Y")
    novos = [o for o in bpy.data.objects if o not in antes]
    raiz = bpy.data.objects.new("grupo_" + os.path.basename(arq), None)
    bpy.context.collection.objects.link(raiz)
    for o in novos:
        if o.parent is None:
            o.parent = raiz
    bpy.context.view_layer.update()
    malhas = [o for o in novos if o.type == "MESH"]
    pts = [o.matrix_world @ Vector(c) for o in malhas for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return raiz, lo, hi


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    amostras = 48
    if "--amostras" in args:
        i = args.index("--amostras")
        amostras = int(args[i + 1])
        del args[i:i + 2]
    pasta, saida = os.path.abspath(args[0]), os.path.abspath(args[1])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(7)

    grama = mat("grama", "#6f9a45", 1.0)
    pedra = mat("pedra_plato", "#9c947f", 0.95)
    topo = mat("grama_plato", "#7fae50", 1.0)
    rua = mat("rua", "#4a4a48", 0.9)
    faixa = mat("faixa", "#e8e2c8", 0.8)
    muro = mat("muro", "#c9b48a", 0.9)
    muro2 = mat("muro_escuro", "#a08a62", 0.9)
    telha = mat("telha_torre", "#3f5a78", 0.7)
    folha = mat("folha", "#3f7a35", 0.9)
    tronco = mat("tronco", "#6b4a2a", 0.9)

    lado = 21 * C
    centro = Vector((lado / 2, -lado / 2, 0))
    bpy.ops.mesh.primitive_plane_add(size=lado * 4, location=(centro.x, centro.y, -0.05))
    bpy.context.object.data.materials.append(grama)

    # ruas: avenidas em grade que param onde há um terreno de prédio
    slots = ler_slots()

    def livre(a0, a1, fixo, horizontal):
        # trechos de [a0, a1] (em células) da rua no valor "fixo" que não cruzam nenhum terreno
        cortes = []
        for sl in slots:
            if horizontal and sl["gy"] - 0.3 < fixo < sl["gy"] + sl["d"] + 0.3:
                cortes.append((sl["gx"] - 0.3, sl["gx"] + sl["w"] + 0.3))
            if not horizontal and sl["gx"] - 0.3 < fixo < sl["gx"] + sl["w"] + 0.3:
                cortes.append((sl["gy"] - 0.3, sl["gy"] + sl["d"] + 0.3))
        trechos, ini = [], a0
        for c0, c1 in sorted(cortes):
            if c0 > ini:
                trechos.append((ini, min(c0, a1)))
            ini = max(ini, c1)
        if ini < a1:
            trechos.append((ini, a1))
        return [(x0, x1) for x0, x1 in trechos if x1 - x0 > 0.8]

    for gx in (8.6, 12.4, 4.6, 16.4):
        for y0, y1 in livre(0.6, 20.4, gx, False):
            bloco("rua", gx * C, -(y0 + y1) / 2 * C, 0, 3.2, (y1 - y0) * C, 0.08, rua, 0)
    for gy in (8.5, 12.5, 4.0, 16.0):
        for x0, x1 in livre(0.6, 20.4, gy, True):
            bloco("rua", (x0 + x1) / 2 * C, -gy * C, 0.01, (x1 - x0) * C, 3.2, 0.08, rua, 0)

    # muralha com torres nos cantos e no meio dos lados
    m0, m1 = 2, lado - 2
    for (x0, y0, x1, y1) in ((m0, m0, m1, m0), (m1, m0, m1, m1), (m1, m1, m0, m1), (m0, m1, m0, m0)):
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        sx, sy = abs(x1 - x0) + 2.4, abs(y1 - y0) + 2.4
        bloco("muro", cx, -cy, 0, max(sx, 2.4), max(sy, 2.4), 5.5, muro, 0.1)
        bloco("muro_topo", cx, -cy, 5.5, max(sx, 3.0), max(sy, 3.0), 0.5, muro2, 0.06)
    for x in (m0, lado / 2, m1):
        for y in (m0, lado / 2, m1):
            if x == lado / 2 and y == lado / 2:
                continue
            coluna("torre", x, -y, 0, 3.4, 9, muro, 16)
            coluna("torre_cinta", x, -y, 9, 3.9, 0.6, muro2, 16)
            coluna("torre_teto", x, -y, 9.6, 4.1, 4.5, telha, 16, raio2=0.1)

    # prédios
    faltando = []
    for sl in slots:
        arq = os.path.join(pasta, "predio_" + sl["tipo"] + ".fbx")
        cx, cz = (sl["gx"] + sl["w"] / 2) * C, (sl["gy"] + sl["d"] / 2) * C
        w, d = sl["w"] * C, sl["d"] * C
        # platô de pedra com grama em cima (como no jogo)
        bloco("plato", cx, -cz, 0, w * 0.98, d * 0.98, 1.0, pedra, 0.25)
        bloco("plato_topo", cx, -cz, 1.0, w * 0.94, d * 0.94, 0.12, topo, 0.05)
        if not os.path.exists(arq):
            faltando.append(sl["tipo"])
            continue
        raiz, lo, hi = importar(arq)
        tam = hi - lo
        esc = min(w, d) * 0.9 / max(tam.x, tam.y)
        raiz.scale = (esc, esc, esc)
        base = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z)) * esc
        raiz.location = Vector((cx, -cz, 1.12)) - base

    # árvores em volta (fora da muralha)
    for _ in range(90):
        a = random.random() * math.tau
        r = lado * (0.62 + random.random() * 0.5)
        x, y = centro.x + math.cos(a) * r, centro.y + math.sin(a) * r
        s = 0.8 + random.random() * 0.7
        coluna("tronco", x, y, 0, 0.35 * s, 2.2 * s, tronco, 6, bevel=0)
        esfera("copa", (x, y, 3.4 * s), 1.7 * s, folha, 8, 6)

    # luz, céu e câmera (vista de cima pela frente, como a câmera do jogo)
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = amostras
    cena.cycles.use_denoising = True
    cena.render.resolution_x, cena.render.resolution_y = 1600, 900
    mundo = bpy.data.worlds.new("ceu")
    cena.world = mundo
    mundo.use_nodes = True
    mundo.node_tree.nodes["Background"].inputs["Color"].default_value = (0.5, 0.68, 0.92, 1)
    mundo.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.85
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(48), math.radians(12), math.radians(30)))
    bpy.context.object.data.energy = 4.2
    bpy.context.object.data.angle = math.radians(6)
    alvo = centro + Vector((0, 4, 0))
    bpy.ops.object.camera_add(location=alvo + Vector((lado * 0.32, -lado * 0.95, lado * 0.82)))
    cam = bpy.context.object
    cam.rotation_euler = (alvo - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 34
    cena.camera = cam
    cena.render.filepath = saida
    bpy.ops.render.render(write_still=True)
    print("ok", saida, "| sem modelo:", ", ".join(faltando) or "nenhum")


if __name__ == "__main__":
    main()
