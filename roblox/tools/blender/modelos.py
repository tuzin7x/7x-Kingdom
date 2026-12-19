# 7x Kingdom — modelos 3D feitos no Blender por script (sem interface), para virar MeshPart no Roblox.
# Uso:  python modelos.py <pasta_saida> [nome ...]
#   - precisa do módulo bpy (pip install bpy; a versão segue o Python, ex.: bpy 5.3 para Python 3.13)
#   - para cada modelo grava <nome>.fbx (para importar/enviar ao Roblox) e <nome>.png (prévia renderizada)
# Estilo: low poly com cantos chanfrados (bevel), cores chapadas por material, como os gráficos do gênero.
import math
import os
import sys

import bpy
from mathutils import Vector

# ---------------------------------------------------------------- utilidades
def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def mat(nome, cor, rough=0.6, metal=0.0):
    m = bpy.data.materials.get(nome)
    if m:
        return m
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    r, g, bl = (int(cor[i:i + 2], 16) / 255 for i in (1, 3, 5))
    b.inputs["Base Color"].default_value = (r ** 2.2, g ** 2.2, bl ** 2.2, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    m.diffuse_color = (r, g, bl, 1)
    return m

def aplicar(o, m, bevel=0.0, seg=2):
    o.data.materials.append(m)
    if bevel > 0:
        mod = o.modifiers.new("chanfro", "BEVEL")
        mod.width = bevel
        mod.segments = seg
        mod.limit_method = "ANGLE"
    for p in o.data.polygons:
        p.use_smooth = False
    return o

def caixa(nome, pos, tam, m, bevel=0.06, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos, rotation=rot)
    o = bpy.context.object
    o.name = nome
    o.scale = tam
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return aplicar(o, m, bevel)

def cilindro(nome, pos, raio, alt, m, lados=12, rot=(0, 0, 0), bevel=0.03, raio2=None):
    if raio2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=lados, radius=raio, depth=alt, location=pos, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=lados, radius1=raio, radius2=raio2, depth=alt, location=pos, rotation=rot)
    o = bpy.context.object
    o.name = nome
    return aplicar(o, m, bevel)

def juntar(nome):
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in objs:
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = nome
    # origem no centro da base (o Roblox posiciona pelo centro da caixa)
    bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
    return o

# ---------------------------------------------------------------- modelos
def tanque():
    verde, escuro, metal = mat("verde", "#5d6b3a"), mat("escuro", "#2f3322", 0.8), mat("metal", "#4a4a44", 0.4, 0.6)
    estrela = mat("estrela", "#e8d27a", 0.5)
    caixa("casco", (0, 0, 0.75), (4.2, 2.4, 0.9), verde, 0.12)
    caixa("frente", (2.15, 0, 0.62), (0.6, 2.3, 0.6), verde, 0.1, rot=(0, math.radians(35), 0))
    for lado in (-1, 1):
        caixa("esteira", (0, lado * 1.35, 0.45), (4.6, 0.6, 0.9), escuro, 0.25)
        for i in range(5):
            cilindro("roda", (-1.7 + i * 0.85, lado * 1.66, 0.42), 0.34, 0.12, metal, 14, rot=(math.radians(90), 0, 0))
        caixa("paralama", (0, lado * 1.35, 0.95), (4.4, 0.7, 0.1), verde, 0.04)
    cilindro("torre", (-0.25, 0, 1.55), 1.0, 0.7, verde, 10, bevel=0.1, raio2=0.82)
    caixa("mantelete", (0.75, 0, 1.55), (0.4, 0.7, 0.5), verde, 0.08)
    cilindro("cano", (2.1, 0, 1.6), 0.11, 2.6, metal, 10, rot=(0, math.radians(90), 0))
    cilindro("freio", (3.35, 0, 1.6), 0.17, 0.3, metal, 10, rot=(0, math.radians(90), 0))
    cilindro("escotilha", (-0.45, 0.25, 1.95), 0.28, 0.1, escuro, 10)
    cilindro("estrela", (-0.25, 0.86, 1.55), 0.22, 0.03, estrela, 5, rot=(math.radians(90), 0, 0), bevel=0)
    return juntar("Tanque")

def torre_castelo():
    pedra, pedra2, telhado = mat("pedra", "#cfc4a8", 0.9), mat("pedra2", "#a89c80", 0.9), mat("telhado", "#c23a2e", 0.7)
    madeira, ouro = mat("madeira", "#6b4a2a", 0.8), mat("ouro", "#e0b84a", 0.35, 0.8)
    cilindro("base", (0, 0, 0.5), 2.3, 1.0, pedra2, 16, bevel=0.08)
    cilindro("corpo", (0, 0, 3.5), 2.0, 5.0, pedra, 16, bevel=0.05)
    cilindro("cinta", (0, 0, 6.15), 2.35, 0.35, pedra2, 16, bevel=0.06)
    for i in range(10):
        a = i / 10 * math.tau
        caixa("ameia", (math.cos(a) * 2.15, math.sin(a) * 2.15, 6.6), (0.6, 0.6, 0.6), pedra, 0.06, rot=(0, 0, a))
    cilindro("telhado", (0, 0, 8.4), 2.5, 3.6, telhado, 16, bevel=0.04, raio2=0.0)
    cilindro("mastro", (0, 0, 10.8), 0.06, 1.4, madeira, 6, bevel=0)
    cilindro("ponta", (0, 0, 10.25), 0.22, 0.3, ouro, 8, bevel=0.02)
    for i in range(3):
        a = i / 3 * math.tau + 0.4
        caixa("janela", (math.cos(a) * 2.0, math.sin(a) * 2.0, 3.0 + i * 1.1), (0.25, 0.5, 0.8), madeira, 0.05, rot=(0, 0, a))
    caixa("porta", (2.05, 0, 1.6), (0.3, 1.0, 1.8), madeira, 0.08)
    return juntar("TorreCastelo")

def canhao():
    madeira, metal = mat("madeira", "#7a5230", 0.8), mat("metal", "#3a3a38", 0.4, 0.7)
    caixa("carreta", (0, 0, 0.55), (2.2, 1.0, 0.5), madeira, 0.08)
    caixa("rabo", (-1.5, 0, 0.3), (1.4, 0.5, 0.25), madeira, 0.06, rot=(0, math.radians(-12), 0))
    for lado in (-1, 1):
        cilindro("roda", (0.3, lado * 0.7, 0.6), 0.6, 0.15, madeira, 12, rot=(math.radians(90), 0, 0))
        cilindro("cubo", (0.3, lado * 0.8, 0.6), 0.14, 0.12, metal, 8, rot=(math.radians(90), 0, 0))
    cilindro("cano", (0.7, 0, 1.0), 0.24, 2.6, metal, 12, rot=(0, math.radians(80), 0), raio2=0.17)
    cilindro("boca", (1.95, 0, 1.22), 0.22, 0.2, metal, 12, rot=(0, math.radians(80), 0))
    return juntar("Canhao")

MODELOS = {"tanque": tanque, "torre_castelo": torre_castelo, "canhao": canhao}

# ---------------------------------------------------------------- prévia e exportação
def previa(o, arq):
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = 48
    cena.cycles.use_denoising = True
    cena.render.resolution_x, cena.render.resolution_y = 900, 640
    cena.render.film_transparent = False
    mundo = bpy.data.worlds.new("ceu")
    cena.world = mundo
    mundo.use_nodes = True
    mundo.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.7, 0.9, 1)
    mundo.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.7
    # chão
    bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, o.location.z - o.dimensions.z / 2))
    bpy.context.object.data.materials.append(mat("grama", "#6f9a45", 1.0))
    # sol
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(50), math.radians(10), math.radians(35)))
    bpy.context.object.data.energy = 4.0
    bpy.context.object.data.angle = math.radians(8)
    # câmera em 3/4 vista de cima, enquadrando o modelo
    r = max(o.dimensions) * 1.7
    alvo = o.location
    bpy.ops.object.camera_add(location=alvo + Vector((r * 0.75, -r * 0.85, r * 0.7)))
    cam = bpy.context.object
    d = alvo - cam.location
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 50
    cena.camera = cam
    cena.render.filepath = arq
    bpy.ops.render.render(write_still=True)

def exportar(o, arq):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    # Roblox: Y para cima, unidade em studs (1 unidade = 1 stud)
    bpy.ops.export_scene.fbx(filepath=arq, use_selection=True, apply_scale_options="FBX_SCALE_ALL", axis_forward="-Z", axis_up="Y", bake_space_transform=True)

def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    saida = os.path.abspath(args[0] if args else "saida")
    nomes = args[1:] or list(MODELOS)
    os.makedirs(saida, exist_ok=True)
    for n in nomes:
        limpar()
        o = MODELOS[n]()
        tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
        exportar(o, os.path.join(saida, n + ".fbx"))
        previa(o, os.path.join(saida, n + ".png"))
        print("ok", n, "triângulos:", tris)

if __name__ == "__main__":
    main()
