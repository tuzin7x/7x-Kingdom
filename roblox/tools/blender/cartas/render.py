# 7x Kingdom — "fotos de estúdio" dos modelos 3D para as cartas da interface (estilo das cartas de tropa dos
# jogos de estratégia): luz quente de frente, luz fria de contorno por trás, contorno escuro e fundo transparente.
# Lê os modelos prontos de tools/blender/saida (<nome>.fbx + <nome>.cores.json) e grava PNG 512×512.
# Uso:  python render.py <pasta_modelos> <pasta_saida> [nome ...] [--busto] [--amostras N]
#   --busto: enquadra só da cintura para cima (retrato dos comandantes); sem ele, corpo inteiro / prédio inteiro
# Depois monte as cartas com molduras:  python ../../arte/montar.py  (veja tools/arte/README.md)
import glob
import json
import math
import os
import sys

import bpy
from mathutils import Vector


def _cor(h):
    h = h.lstrip("#")
    srgb = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    lin = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb]
    return (*lin, 1.0)


def _material(nome, info):
    m = bpy.data.materials.new("c_" + nome)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = _cor(info["c"])
    metal = info.get("metal", 0.0)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = 0.35 if metal > 0.3 else 0.55
    if "Coat Weight" in b.inputs:  # verniz leve: brilho de "miniatura pintada"
        b.inputs["Coat Weight"].default_value = 0.25
        b.inputs["Coat Roughness"].default_value = 0.3
    if info.get("brilho"):
        b.inputs["Emission Color"].default_value = _cor(info["c"])
        b.inputs["Emission Strength"].default_value = 2.0
    return m


def _luz(nome, pos, alvo, energia, cor, tam):
    d = bpy.data.lights.new(nome, "AREA")
    d.energy, d.color, d.size = energia, cor, tam
    o = bpy.data.objects.new(nome, d)
    bpy.context.collection.objects.link(o)
    o.location = pos
    o.rotation_euler = (Vector(alvo) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()


def _caixa(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def um(pasta, nome, saida, busto=False, amostras=24, res=512):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=os.path.join(pasta, nome + ".fbx"))
    cores = {}
    arq = os.path.join(pasta, nome + ".cores.json")
    if os.path.exists(arq):
        with open(arq, encoding="utf-8") as f:
            cores = json.load(f)
    malhas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in malhas:
        info = cores.get(o.name)
        if info:
            o.data.materials.clear()
            o.data.materials.append(_material(o.name, info))
        for p in o.data.polygons:
            p.use_smooth = True
    lo, hi = _caixa(malhas)
    # pedestal de mármore das estátuas: a foto começa acima dele
    ped = [o for o in malhas if o.name.endswith("_marmore")] if nome.startswith("heroi_") else []
    if ped:
        baixo = lo.z + (hi.z - lo.z) * 0.3
        zs = [(o.matrix_world @ v.co).z for o in ped for v in o.data.vertices]
        zs = [z for z in zs if z < baixo]
        ped = bool(zs)
    if ped:
        topo = max(zs)
        lo.z = topo
        # some com o pedestal (mármore e friso dourado da base): a foto mostra só a figura
        import bmesh
        for o in malhas:
            bm = bmesh.new()
            bm.from_mesh(o.data)
            mw = o.matrix_world
            lim = topo + 0.03 if o.name.endswith("_marmore") else topo - 0.01
            fora = [v for v in bm.verts if (mw @ v.co).z < lim]
            if fora:
                bmesh.ops.delete(bm, geom=fora, context="VERTS")
                bm.to_mesh(o.data)
            bm.free()
    topo = lo.z if not ped else topo
    arq = os.path.join(saida, nome + ("_busto" if busto else "") + ".png")
    return foto(malhas, arq, lo, hi, topo, bool(ped), busto, amostras, res)


def foto(malhas, arq, lo, hi, topo, ped=False, busto=False, amostras=24, res=512, vista=None):
    """estúdio (luzes, contorno, sombra, câmera 3/4 enquadrada) e render de malhas já na cena"""
    alto = hi.z - lo.z
    if busto:
        lo.z = hi.z - alto * 0.5
    centro = (lo + hi) / 2
    tam = max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z)

    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = amostras
    cena.cycles.use_denoising = True
    cena.render.resolution_x = cena.render.resolution_y = res
    cena.render.film_transparent = True
    cena.view_settings.view_transform = "Standard"
    cena.view_settings.look = "None"
    cena.view_settings.exposure = 0.15
    mundo = bpy.data.worlds.new("estudio")
    cena.world = mundo
    mundo.use_nodes = True
    bg = mundo.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.75, 0.8, 0.95, 1)
    bg.inputs["Strength"].default_value = 0.55
    # contorno escuro (traço de desenho)
    cena.render.use_freestyle = True
    cena.render.line_thickness_mode = "ABSOLUTE"
    cena.render.line_thickness = max(1.1, 1.6 * res / 512)
    ls = cena.view_layers[0].freestyle_settings.linesets[0] if cena.view_layers[0].freestyle_settings.linesets else \
        cena.view_layers[0].freestyle_settings.linesets.new("contorno")
    ls.select_by_visibility = True
    ls.select_silhouette, ls.select_border, ls.select_crease = True, True, False
    if ls.linestyle is None:
        ls.linestyle = bpy.data.linestyles.new("traço")
    ls.linestyle.color = (0.08, 0.05, 0.03)
    ls.linestyle.thickness = max(1.1, 1.6 * res / 512)

    # câmera 3/4 de frente (a frente do modelo é -Y), levemente de cima
    dirc = Vector(vista or (0.55, -1.0, 0.32 if not busto else 0.12)).normalized()
    cam_d = bpy.data.cameras.new("cam")
    cam_d.lens = 85
    cam = bpy.data.objects.new("cam", cam_d)
    cena.collection.objects.link(cam)
    cena.camera = cam
    # distância para caber a caixa (aprox. pela diagonal) com folga
    diag = (hi - lo).length
    fov = 2 * math.atan(cam_d.sensor_width / (2 * cam_d.lens))
    dist = diag * 0.5 / math.tan(fov / 2) * (1.0 if busto else 1.02)
    alvo = centro.copy()
    cam.location = alvo + dirc * dist
    cam.rotation_euler = (alvo - cam.location).to_track_quat("-Z", "Y").to_euler()
    # enquadra justo: ajusta o tamanho pelo que aparece na tela
    bpy.context.view_layer.update()
    from bpy_extras.object_utils import world_to_camera_view
    pts = [o.matrix_world @ v.co for o in malhas for v in o.data.vertices]
    if busto or ped:
        pts = [p for p in pts if p.z >= lo.z - 1e-3]
    uv = [world_to_camera_view(cena, cam, p) for p in pts]
    u0, u1 = min(p.x for p in uv), max(p.x for p in uv)
    v0, v1 = min(p.y for p in uv), max(p.y for p in uv)
    span = max(u1 - u0, v1 - v0)
    margem = 0.04 if busto else 0.07
    # move a câmera no plano da imagem para centralizar e aproxima/afasta para preencher
    du, dv = (u0 + u1) / 2 - 0.5, (v0 + v1) / 2 - 0.5
    if busto:  # retrato: cabeça encostada no alto
        dv = v1 - (1 - margem) - (span * (1 - 2 * margem) / span - 1) * 0
    mat = cam.matrix_world.to_3x3()
    largura = 2 * dist * math.tan(fov / 2)
    cam.location += mat @ Vector((du * largura, dv * largura, 0))
    escala = span / (1 - 2 * margem)
    cam.location = cam.location + (mat @ Vector((0, 0, 1))) * (dist * (escala - 1))
    bpy.context.view_layer.update()
    if busto:  # recentraliza no alto: cabeça a 4% do topo
        uv = [world_to_camera_view(cena, cam, p) for p in pts]
        v1 = max(p.y for p in uv)
        u0, u1 = min(p.x for p in uv), max(p.x for p in uv)
        d2 = (cam.location - alvo).length
        larg2 = 2 * d2 * math.tan(fov / 2)
        cam.location += mat @ Vector((((u0 + u1) / 2 - 0.5) * larg2, (v1 - (1 - margem)) * larg2, 0))

    if busto:  # retrato: cabeça e ombros, centrado na cabeça (um braço apontando fica fora do quadro)
        todos = [o.matrix_world @ v.co for o in malhas for v in o.data.vertices]
        zt = max(p.z for p in todos)
        cab = [p for p in todos if p.z > zt - alto * 0.13]
        cx, cy = sum(p.x for p in cab) / len(cab), sum(p.y for p in cab) / len(cab)
        alvo = Vector((cx, cy, zt - alto * 0.165))
        dirb = Vector((0.35, -1.0, 0.1)).normalized()
        cam.location = alvo + dirb * (alto * 0.2 / math.tan(fov / 2))
        cam.rotation_euler = (alvo - cam.location).to_track_quat("-Z", "Y").to_euler()

    # sombra no chão (só a sombra aparece; o fundo continua transparente)
    bpy.ops.mesh.primitive_plane_add(size=tam * 6, location=(centro.x, centro.y, (topo if ped else lo.z) - 0.005))
    chao = bpy.context.object
    chao.is_shadow_catcher = True
    col = bpy.data.collections.new("chao")
    cena.collection.children.link(col)
    for c0 in list(chao.users_collection):
        c0.objects.unlink(chao)
    col.objects.link(chao)
    ls.select_by_collection = True
    ls.collection = col
    ls.collection_negation = "EXCLUSIVE"
    # luzes: chave quente à esquerda-alto, preenchimento frio, contorno forte por trás
    r = tam * 2.5
    c = centro
    _luz("chave", c + Vector((-0.7, -1.0, 1.1)) * r, c, 900 * (tam / 4) ** 2, (1.0, 0.93, 0.8), tam * 1.2)
    _luz("preenche", c + Vector((1.2, -0.6, 0.2)) * r, c, 260 * (tam / 4) ** 2, (0.75, 0.85, 1.0), tam * 1.5)
    _luz("contorno", c + Vector((0.6, 1.2, 0.9)) * r, c, 1100 * (tam / 4) ** 2, (0.85, 0.92, 1.0), tam * 0.8)
    _luz("contorno2", c + Vector((-1.0, 0.9, 0.4)) * r, c, 600 * (tam / 4) ** 2, (1.0, 0.85, 0.65), tam * 0.8)
    cena.render.filepath = arq
    bpy.ops.render.render(write_still=True)
    return arq


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    busto = "--busto" in args
    amostras = 24
    if "--amostras" in args:
        amostras = int(args[args.index("--amostras") + 1])
        args = [a for i, a in enumerate(args) if a != "--amostras" and (i == 0 or args[i - 1] != "--amostras")]
    args = [a for a in args if not a.startswith("--")]
    pasta, saida, nomes = args[0], args[1], args[2:]
    os.makedirs(saida, exist_ok=True)
    if not nomes:
        nomes = sorted(os.path.splitext(os.path.basename(a))[0] for a in glob.glob(os.path.join(pasta, "*.fbx")))
    for n in nomes:
        print("ok", um(pasta, n, saida, busto, amostras), flush=True)


if __name__ == "__main__":
    main()
