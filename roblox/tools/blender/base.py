# 7x Kingdom — base comum dos modelos do Blender (feitos por script, sem abrir a interface).
# Convenções (valem para todos os modelos):
#   - 1 unidade do Blender = 1 stud do Roblox; Z para cima; o chão do modelo fica em z = 0.
#   - A FRENTE do modelo (porta, escadaria) aponta para -Y no Blender, que vira +Z no Roblox: a frente dos
#     prédios do jogo (virada para a rua).
#   - Cada material vira UMA peça (MeshPart) na hora de exportar: o Roblox guarda uma cor por MeshPart, então
#     juntar tudo numa malha só perderia as cores. Use poucos materiais por modelo (até ~8).
#   - Estilo: low poly com cantos chanfrados (bevel), cores chapadas, como os jogos de estratégia do gênero.
import math
import os
import sys

import bpy
from mathutils import Vector


# ---------------------------------------------------------------- cena e materiais
def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(nome, cor, rough=0.6, metal=0.0, emissao=0.0):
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
    if emissao > 0:
        b.inputs["Emission Color"].default_value = (r ** 2.2, g ** 2.2, bl ** 2.2, 1)
        b.inputs["Emission Strength"].default_value = emissao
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


# ---------------------------------------------------------------- formas
def caixa(nome, pos, tam, m, bevel=0.06, rot=(0, 0, 0)):
    """Caixa centrada em pos, com tamanho tam = (x, y, z)."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos, rotation=rot)
    o = bpy.context.object
    o.name = nome
    o.scale = tam
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return aplicar(o, m, bevel)


def bloco(nome, x, y, z0, sx, sy, sz, m, bevel=0.06, rz=0.0):
    """Caixa apoiada no chão em z0 (mais prático para prédios)."""
    return caixa(nome, (x, y, z0 + sz / 2), (sx, sy, sz), m, bevel, rot=(0, 0, rz))


def cilindro(nome, pos, raio, alt, m, lados=12, rot=(0, 0, 0), bevel=0.03, raio2=None):
    """Cilindro (ou tronco de cone, com raio2) centrado em pos, eixo em Z antes de girar."""
    if raio2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=lados, radius=raio, depth=alt, location=pos, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=lados, radius1=raio, radius2=raio2, depth=alt, location=pos, rotation=rot)
    o = bpy.context.object
    o.name = nome
    return aplicar(o, m, bevel)


def coluna(nome, x, y, z0, raio, alt, m, lados=12, bevel=0.03, raio2=None):
    """Cilindro em pé apoiado em z0."""
    return cilindro(nome, (x, y, z0 + alt / 2), raio, alt, m, lados, bevel=bevel, raio2=raio2)


def esfera(nome, pos, raio, m, seg=16, aneis=10, meia=False):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=aneis, radius=raio, location=pos)
    o = bpy.context.object
    o.name = nome
    if meia:
        # tira a metade de baixo (cúpula)
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(o.data)
        apagar = [v for v in bm.verts if v.co.z < -1e-4]
        bmesh.ops.delete(bm, geom=apagar, context="VERTS")
        bm.to_mesh(o.data)
        bm.free()
    aplicar(o, m, 0)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def malha(nome, vs, fs, m, pos=(0, 0, 0), rz=0.0, bevel=0.04):
    me = bpy.data.meshes.new(nome)
    me.from_pydata(vs, [], fs)
    me.update()
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    o.location = pos
    o.rotation_euler = (0, 0, rz)
    bpy.context.view_layer.objects.active = o
    return aplicar(o, m, bevel)


def telhado(nome, x, y, z0, larg, comp, alt, m, rz=0.0, beiral=0.0):
    """Telhado de duas águas: base larg (X) × comp (Y), cumeeira ao longo de Y."""
    w, c = larg / 2 + beiral, comp / 2 + beiral
    vs = [(-w, -c, 0), (w, -c, 0), (0, -c, alt), (-w, c, 0), (w, c, 0), (0, c, alt)]
    fs = [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (3, 0, 2, 5)]
    return malha(nome, vs, fs, m, (x, y, z0), rz)


def telhado4(nome, x, y, z0, larg, comp, alt, m, topo=0.0, beiral=0.0):
    """Telhado de quatro águas (pirâmide truncada): topo = fração do comprimento que fica na cumeeira."""
    w, c = larg / 2 + beiral, comp / 2 + beiral
    tc = c * topo
    vs = [(-w, -c, 0), (w, -c, 0), (w, c, 0), (-w, c, 0), (0, -tc, alt), (0, tc, alt)]
    fs = [(0, 1, 4), (2, 3, 5), (1, 2, 5, 4), (3, 0, 4, 5), (3, 2, 1, 0)]
    return malha(nome, vs, fs, m, (x, y, z0))


def ameias(nome, x0, y0, x1, y1, z0, m, tam=0.5, passo=1.0, prof=None):
    """Fileira de ameias (dentes) de (x0,y0) a (x1,y1), apoiadas em z0."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    n = max(1, int(L / passo))
    rz = math.atan2(dy, dx)
    for i in range(n):
        f = (i + 0.5) / n
        caixa(nome, (x0 + dx * f, y0 + dy * f, z0 + tam / 2), (tam, prof or tam, tam), m, 0.04, rot=(0, 0, rz))


def janelas(nome, x0, x1, y, z, n, larg, alt, m, prof=0.12, eixo="x"):
    """n janelas iguais distribuídas de x0 a x1 numa fachada (plano y fixo, ou plano x fixo com eixo='y')."""
    for i in range(n):
        f = (i + 0.5) / n
        c = x0 + (x1 - x0) * f
        if eixo == "x":
            caixa(nome, (c, y, z), (larg, prof, alt), m, 0.02)
        else:
            caixa(nome, (y, c, z), (prof, larg, alt), m, 0.02)


# ---------------------------------------------------------------- exportação
def juntar(nome):
    """Aplica os modificadores e junta as malhas por material: um objeto por material, todos filhos de um
    vazio chamado `nome` (no Roblox vira um Model com uma MeshPart por cor). Devolve o vazio."""
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in objs:
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=md.name)
    grupos = {}
    for o in objs:
        chave = o.data.materials[0].name if o.data.materials else "_"
        grupos.setdefault(chave, []).append(o)
    raiz = bpy.data.objects.new(nome, None)
    bpy.context.collection.objects.link(raiz)
    for chave, lista in grupos.items():
        bpy.ops.object.select_all(action="DESELECT")
        for o in lista:
            o.select_set(True)
        bpy.context.view_layer.objects.active = lista[0]
        if len(lista) > 1:
            bpy.ops.object.join()
        o = bpy.context.object
        o.name = nome + "_" + chave
        # material que brilha (lanterna, cristal, fogo): o nome leva "_brilho" e o jogo põe Neon nessa peça
        m0 = o.data.materials[0] if o.data.materials else None
        bsdf = m0 and m0.node_tree and m0.node_tree.nodes.get("Principled BSDF")
        if bsdf and bsdf.inputs["Emission Strength"].default_value >= 0.3:
            o.name += "_brilho"
        o.data.name = o.name
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        o.parent = raiz
    return raiz


def partes(raiz):
    return [o for o in raiz.children if o.type == "MESH"]


def caixa_total(raiz):
    pts = []
    for o in partes(raiz):
        pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def triangulos(raiz):
    return sum(len(p.vertices) - 2 for o in partes(raiz) for p in o.data.polygons)


def previa(raiz, arq, amostras=32):
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = amostras
    cena.cycles.use_denoising = True
    cena.render.resolution_x, cena.render.resolution_y = 900, 640
    cena.render.film_transparent = False
    mundo = bpy.data.worlds.new("ceu")
    cena.world = mundo
    mundo.use_nodes = True
    mundo.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.7, 0.9, 1)
    mundo.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.8
    lo, hi = caixa_total(raiz)
    centro = (lo + hi) / 2
    tam = max(hi - lo)
    bpy.ops.mesh.primitive_plane_add(size=tam * 8, location=(centro.x, centro.y, lo.z - 0.01))
    bpy.context.object.data.materials.append(mat("_grama_previa", "#6f9a45", 1.0))
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(50), math.radians(10), math.radians(35)))
    bpy.context.object.data.energy = 4.0
    bpy.context.object.data.angle = math.radians(8)
    # câmera 3/4 de frente (a frente do modelo é -Y), vista de cima como no jogo
    r = tam * 2.1
    bpy.ops.object.camera_add(location=centro + Vector((r * 0.6, -r * 0.95, r * 0.75)))
    cam = bpy.context.object
    d = centro - cam.location
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 50
    cena.camera = cam
    cena.render.filepath = arq
    bpy.ops.render.render(write_still=True)


def exportar(raiz, arq):
    bpy.ops.object.select_all(action="DESELECT")
    raiz.select_set(True)
    for o in partes(raiz):
        o.select_set(True)
    bpy.context.view_layer.objects.active = raiz
    # Roblox: Y para cima, 1 unidade = 1 stud; +Y do Blender vira -Z (a frente em -Y vira +Z)
    bpy.ops.export_scene.fbx(filepath=arq, use_selection=True, object_types={"EMPTY", "MESH"},
                             apply_scale_options="FBX_SCALE_ALL", axis_forward="-Z", axis_up="Y",
                             bake_space_transform=True, use_mesh_modifiers=True)


def gravar_cores(raiz, arq):
    """cor e acabamento de cada peça (nome da peça → {c, metal, brilho}): o envio grava isso em
    src/shared/ModelColors.luau e o jogo pinta as peças mesmo se o Roblox não trouxer as cores do FBX"""
    import json
    cores = {}
    for o in partes(raiz):
        m0 = o.data.materials[0] if o.data.materials else None
        if not m0:
            continue
        r, g, b = (max(0, min(255, round(c * 255))) for c in m0.diffuse_color[:3])
        bsdf = m0.node_tree and m0.node_tree.nodes.get("Principled BSDF")
        metal = bsdf.inputs["Metallic"].default_value if bsdf else 0.0
        cores[o.name] = {"c": "#%02x%02x%02x" % (r, g, b), "metal": round(metal, 2), "brilho": "_brilho" in o.name}
    with open(arq, "w", encoding="utf-8") as f:
        json.dump(cores, f, ensure_ascii=False, indent=0, sort_keys=True)


def rodar(modelos, argv=None):
    """Uso: python <script>.py <pasta_saida> [nome ...] [--sem-previa]"""
    args = argv if argv is not None else (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])
    sem_previa = "--sem-previa" in args
    args = [a for a in args if not a.startswith("--")]
    saida = os.path.abspath(args[0] if args else "saida")
    nomes = args[1:] or list(modelos)
    os.makedirs(saida, exist_ok=True)
    for n in nomes:
        limpar()
        raiz = modelos[n]()
        lo, hi = caixa_total(raiz)
        exportar(raiz, os.path.join(saida, n + ".fbx"))
        gravar_cores(raiz, os.path.join(saida, n + ".cores.json"))
        if not sem_previa:
            previa(raiz, os.path.join(saida, n + ".png"))
        tam = hi - lo
        print("ok", n, "| triângulos:", triangulos(raiz), "| peças:", len(partes(raiz)),
              "| tamanho %.1f × %.1f × %.1f" % (tam.x, tam.y, tam.z))
