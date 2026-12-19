# 7x Kingdom — prévia de um pedaço do mapa-múndi com os modelos do Blender (Capital, Forte, nação rival,
# pontos de coleta, acampamentos inimigos e o Trem Blindado), no tamanho que eles têm no jogo.
# Uso:  python mapa_previa.py <pasta_com_os_fbx> <saida.png> [--amostras N]
#   1) gere os modelos antes:  python modelos.py <pasta_com_os_fbx>
#   2) este script só monta a cena para ver o conjunto; no jogo o World.luau coloca cada modelo sozinho.
import math
import os
import random
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import bloco, coluna, esfera, mat  # noqa: E402
from cidade import importar  # noqa: E402

WT = 10  # studs por quadrado do mapa (World.WT)

# (modelo, x, y, largura em studs) — y negativo fica mais perto da câmera
CENA = [
    ("mapa_capital", 0, 30, WT * 7, ("ardosia", "#c0392b")),
    ("mapa_fort", -105, 55, WT * 4.4, ("ardosia", "#e9b949")),
    ("mapa_ai", 100, 60, 30, ("telha", "#8e44ad")),
    ("mapa_node_food", -60, -10, 15),
    ("mapa_node_steel", 62, -8, 15),
    ("mapa_node_oil", -110, -12, 15),
    ("mapa_node_gold", 112, 0, 15),
    ("mapa_node_gems", 55, 115, 15),
    ("mapa_mon_militia", -35, -42, 15),
    ("mapa_mon_convoy", 38, -45, 15),
    ("mapa_mon_bunker", 150, -40, 15),
    ("mapa_mon_colossus", 150, 25, 18),
    ("mapa_village", -55, 110, 24),
    ("mapa_boss", 0, -78, 72),
    ("mapa_base_4", -150, -25, 40, ("telhado", "#3f7fd8")),
    ("mapa_base_2", 165, 95, 27, ("telhado", "#8a3a2a")),
    ("mapa_base_3", -5, 125, 31, ("telhado", "#4f86c6")),
]


def colocar(pasta, nome, x, y, larg, pintar=None):
    arq = os.path.join(pasta, nome + ".fbx")
    if not os.path.exists(arq):
        return False
    raiz, lo, hi = importar(arq)
    if pintar:
        # telhados na cor do dono, como o jogo faz (material "telhado", "ardosia"...)
        nome_mat, cor = pintar
        novo = mat("dono_" + cor, cor, 0.7)
        for o in raiz.children_recursive:
            if o.type == "MESH":
                for slot in o.material_slots:
                    if slot.material and slot.material.name.split(".")[0] == nome_mat:
                        slot.material = novo
    tam = hi - lo
    esc = larg / max(tam.x, tam.y)
    raiz.scale = (esc, esc, esc)
    base = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z)) * esc
    raiz.location = Vector((x, y, 0)) - base
    return True


def ocupado(x, y, folga=0.0):
    for _, cx, cy, larg, *_ in CENA:
        r = larg * 0.6 + folga
        if abs(x - cx) < r and abs(y - cy) < r:
            return True
    return False


def faixa(nome, pts, larg, m, z=0.02):
    # caminho feito de pedaços retos entre os pontos (estrada de terra, rio)
    # cada pedaço fica um tico mais alto que o anterior: superfícies no mesmo plano saem pretas no Cycles
    for i, ((x0, y0), (x1, y1)) in enumerate(zip(pts, pts[1:])):
        dx, dy = x1 - x0, y1 - y0
        comp = math.hypot(dx, dy)
        bloco(nome, (x0 + x1) / 2, (y0 + y1) / 2, z + i * 0.004, comp, larg, 0.06, m, 0, math.atan2(dy, dx))
        coluna(nome + "_junta", x1, y1, z + i * 0.004 + 0.002, larg / 2, 0.06, m, 16, bevel=0)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    amostras = 48
    if "--amostras" in args:
        i = args.index("--amostras")
        amostras = int(args[i + 1])
        del args[i:i + 2]
    cam_alvo, cam_dist = (0.0, 22.0), 1.0
    if "--cam" in args:
        # --cam X Y ZOOM: centro da vista e distância (1 = mapa inteiro, 0.3 = bem de perto)
        i = args.index("--cam")
        cam_alvo, cam_dist = (float(args[i + 1]), float(args[i + 2])), float(args[i + 3])
        del args[i:i + 4]
    pasta, saida = os.path.abspath(args[0]), os.path.abspath(args[1])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(11)

    grama = mat("grama", "#7aa64a", 1.0)
    grama2 = mat("grama_escura", "#5f8f3c", 1.0)
    grama3 = mat("grama_clara", "#93b85a", 1.0)
    terra = mat("estrada", "#b39468", 1.0)
    agua = mat("rio", "#3f8fc4", 0.15)
    margem = mat("margem", "#c9b98a", 1.0)
    rocha = mat("montanha", "#8a8478", 0.95)
    neve = mat("neve", "#f2f2ee", 0.8)
    folha = mat("folha", "#3e7a34", 0.9)
    folha2 = mat("folha2", "#2f6a2e", 0.9)
    tronco = mat("tronco", "#6b4a2a", 0.9)
    trilho = mat("trilho", "#5a5048", 0.8)

    bpy.ops.mesh.primitive_plane_add(size=900, location=(0, 40, -0.05))
    bpy.context.object.data.materials.append(grama)
    # manchas de grama de tons diferentes (como os ladrilhos do mapa)
    for i in range(70):
        x, y = random.uniform(-260, 260), random.uniform(-140, 260)
        coluna("mancha", x, y, -0.2 + i * 0.002, random.uniform(10, 26), 0.2, random.choice((grama2, grama3)), 10, bevel=0)

    # rio que corta o mapa pela esquerda, com margem de areia
    rio = [(-200, 260), (-175, 170), (-185, 90), (-150, 10), (-170, -70), (-140, -160)]
    faixa("margem", rio, 22, margem, 0.0)
    faixa("rio", rio, 15, agua, 0.05)
    # estradas de terra ligando a Capital ao Forte, à nação rival e aos trilhos
    faixa("estrada", [(0, -5), (-40, 20), (-80, 40), (-105, 30)], 5, terra)
    faixa("estrada", [(0, -5), (45, 25), (100, 42)], 5, terra, 0.03)
    faixa("estrada", [(0, -5), (0, -66)], 5, terra, 0.04)
    # trilhos que passam do trem para os dois lados
    bloco("leito", 0, -78, 0, 420, 7, 0.3, mat("brita", "#8d877a", 1.0), 0.1)
    for i in range(-95, 96):
        bloco("dormente", i * 2.2, -78, 0.3, 0.9, 5.2, 0.25, trilho, 0)
    for dy in (-1.6, 1.6):
        bloco("trilho", 0, -78 + dy, 0.55, 420, 0.35, 0.35, mat("aco", "#9a9a96", 0.4, 0.8), 0)

    # montanhas no fundo
    for i in range(16):
        x = -260 + i * 34 + random.uniform(-10, 10)
        y = 215 + random.uniform(-10, 20)
        h = random.uniform(18, 34)
        r = h * random.uniform(0.7, 0.95)
        coluna("montanha", x, y, 0, r, h, rocha, 7, bevel=0, raio2=r * 0.12)
        if h > 27:
            coluna("neve", x, y, h * 0.7, r * 0.3 + 0.6, h * 0.3, neve, 7, bevel=0, raio2=r * 0.12)

    # florestas fora dos objetos
    arvores = 0
    while arvores < 260:
        cx, cy = random.uniform(-250, 250), random.uniform(-130, 210)
        for _ in range(random.randint(4, 9)):
            x, y = cx + random.uniform(-14, 14), cy + random.uniform(-14, 14)
            if ocupado(x, y, 6) or abs(y + 78) < 9 or abs(x - (-165 + (y + 70) * -0.1)) < 18 and y < 100:
                continue
            s = random.uniform(1.4, 2.4)
            coluna("tronco", x, y, 0, 0.4 * s, 2.0 * s, tronco, 6, bevel=0)
            if random.random() < 0.5:
                coluna("pinheiro", x, y, 1.5 * s, 1.9 * s, 5.5 * s, random.choice((folha, folha2)), 8, bevel=0, raio2=0.1)
            else:
                esfera("copa", (x, y, 3.4 * s), 1.9 * s, random.choice((folha, folha2)), 8, 6)
            arvores += 1

    faltando = [c[0] for c in CENA if not colocar(pasta, *c)]

    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = amostras
    cena.cycles.use_denoising = True
    cena.render.resolution_x, cena.render.resolution_y = 1600, 900
    mundo = bpy.data.worlds.new("ceu")
    cena.world = mundo
    mundo.use_nodes = True
    mundo.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.72, 0.95, 1)
    mundo.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(45), math.radians(10), math.radians(25)))
    bpy.context.object.data.energy = 4.0
    bpy.context.object.data.angle = math.radians(5)
    alvo = Vector((cam_alvo[0], cam_alvo[1], 0))
    bpy.ops.object.camera_add(location=alvo + Vector((0, -230, 210)) * cam_dist)
    cam = bpy.context.object
    cam.rotation_euler = (alvo - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 30
    cam.data.clip_end = 3000
    cena.camera = cam
    cena.render.filepath = saida
    bpy.ops.render.render(write_still=True)
    print("ok", saida, "| sem modelo:", ", ".join(faltando) or "nenhum")


if __name__ == "__main__":
    main()
