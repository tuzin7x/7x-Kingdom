# 7x Kingdom — "Centro da Vila" de uma nação, montado e animado no Blender por script.
# Uso:  python vila.py <pasta_saida> [nação] [--quadro]      (nação: br, us, su, uk, fr; padrão br)
#   --quadro  renderiza só uma imagem parada (para acertar o enquadramento)
#   sem isso  renderiza a animação (quadros PNG) e junta em MP4 com o ffmpeg, se houver
# Também grava a cena .blend para abrir no Blender e o modelo .fbx para levar ao Roblox.
import math
import os
import subprocess
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from modelos import aplicar, caixa, cilindro, limpar, mat  # noqa: E402

NACOES = {
    "br": {"nome": "Brasil", "c1": "#1f8f3a", "c2": "#f2c418", "c3": "#2a4a9a"},
    "us": {"nome": "Estados Unidos", "c1": "#2a4a8a", "c2": "#c8322b", "c3": "#e8e4d4"},
    "su": {"nome": "União Soviética", "c1": "#b3261e", "c2": "#e9b949", "c3": "#b3261e"},
    "uk": {"nome": "Reino Unido", "c1": "#1f3a7a", "c2": "#e8e4d4", "c3": "#c8322b"},
    "fr": {"nome": "França", "c1": "#2a4a9a", "c2": "#e8e4d4", "c3": "#d9342b"},
}

QUADROS = 144  # 6 s a 24 quadros por segundo


# ---------------------------------------------------------------- animação por driver (expressões simples, sem Python)
def driver(o, prop, idx, expr):
    fc = o.driver_add(prop, idx) if idx is not None else o.driver_add(prop)
    fc.driver.type = "SCRIPTED"
    fc.driver.expression = expr
    return fc


def vazio(nome, pos=(0, 0, 0)):
    bpy.ops.object.empty_add(location=pos)
    e = bpy.context.object
    e.name = nome
    return e


def filho(o, pai):
    o.parent = pai
    o.matrix_parent_inverse = pai.matrix_world.inverted()


def esfera(nome, pos, raio, m, seg=10, esc=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=max(4, seg // 2), radius=raio, location=pos)
    o = bpy.context.object
    o.name = nome
    o.scale = esc
    return aplicar(o, m)


def prisma(nome, centro, larg, comp, alt, m, rot=0.0):
    # telhado de duas águas: base larg (X) × comp (Y), cumeeira ao longo de Y, altura alt; rot gira em Z
    cx, cy, cz = centro
    w, c = larg / 2, comp / 2
    vs = [(-w, -c, 0), (w, -c, 0), (0, -c, alt), (-w, c, 0), (w, c, 0), (0, c, alt)]
    fs = [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (3, 0, 2, 5)]
    me = bpy.data.meshes.new(nome)
    me.from_pydata(vs, [], fs)
    me.update()
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    o.location = (cx, cy, cz)
    o.rotation_euler = (0, 0, rot)
    bpy.context.view_layer.objects.active = o
    return aplicar(o, m, 0.05)


def cone_telhado(nome, pos, raio, alt, m, lados=12):
    return cilindro(nome, pos, raio, alt, m, lados, bevel=0.03, raio2=0.0)


def telhado_duas_aguas(nome, centro, larg, comp, alt, m, eixo="x"):
    # prisma triangular (cumeeira ao longo do eixo)
    bpy.ops.mesh.primitive_cylinder_add(vertices=3, radius=1, depth=1, location=centro)
    o = bpy.context.object
    o.name = nome
    if eixo == "x":
        o.rotation_euler = (0, math.radians(90), 0)
        o.scale = (alt * 1.33, larg / 1.73, comp)
    else:
        o.rotation_euler = (math.radians(90), 0, 0)
        o.scale = (larg / 1.73, alt * 1.33, comp)
    bpy.ops.object.transform_apply(rotation=False, scale=True)
    # o triângulo do cilindro de 3 lados aponta para +X local: gira para a ponta ficar para cima
    o.rotation_euler.rotate_axis("Z", math.radians(90)) if eixo == "x" else None
    return aplicar(o, m, 0.04)


# ---------------------------------------------------------------- peças da vila
def bandeira(pos, alt, cores, escala=1.0):
    madeira, ouro = mat("mastro", "#d9d4c4", 0.5, 0.3), mat("ouro", "#e0b84a", 0.35, 0.8)
    cilindro("mastro", (pos[0], pos[1], pos[2] + alt / 2), 0.06 * escala, alt, madeira, 8, bevel=0)
    esfera("pontaMastro", (pos[0], pos[1], pos[2] + alt + 0.08), 0.12 * escala, ouro, 8)
    # pano com a imagem da bandeira oficial (assets/bandeiras/<nação>.png), na proporção certa de cada país
    img = bpy.data.images.load(cores["img"], check_existing=True)
    h = 1.4 * escala
    w = h * img.size[0] / img.size[1]
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=28, y_subdivisions=14, size=1, location=(pos[0] + w / 2 + 0.05, pos[1], pos[2] + alt - h / 2))
    f = bpy.context.object
    f.name = "bandeira"
    f.scale = (w, h, 1)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    # fica em pé girando o objeto (sem aplicar): assim a onda do vento empurra no eixo Z local, que é a normal do pano
    f.rotation_euler = (math.radians(90), 0, 0)
    m = bpy.data.materials.get("pano_" + img.name)
    if not m:
        m = bpy.data.materials.new("pano_" + img.name)
        m.use_nodes = True
        nt = m.node_tree
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = img
        bsdf = nt.nodes["Principled BSDF"]
        bsdf.inputs["Roughness"].default_value = 0.8
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    f.data.materials.append(m)
    for p in f.data.polygons:
        p.use_smooth = True
    sol = f.modifiers.new("espessura", "SOLIDIFY")
    sol.thickness = 0.03
    onda = f.modifiers.new("vento", "WAVE")
    onda.use_y = False
    onda.height = 0.18 * escala
    onda.width = 1.1 * escala
    onda.speed = 0.12
    onda.narrowness = 1.2
    onda.start_position_x = -w / 2
    onda.use_normal = False
    return f


def soldado(pos, cor_farda):
    farda, pele, capacete, arma = mat("farda_" + cor_farda, cor_farda, 0.8), mat("pele", "#e0b48a", 0.7), mat("capacete", "#4a5530", 0.6), mat("arma", "#3a2a1a", 0.7)
    partes = [
        caixa("corpo", (pos[0], pos[1], pos[2] + 0.75), (0.42, 0.3, 0.7), farda, 0.06),
        caixa("pernas", (pos[0], pos[1], pos[2] + 0.22), (0.38, 0.26, 0.44), mat("calca", "#3a3a2a", 0.8), 0.04),
        esfera("cabeca", (pos[0], pos[1], pos[2] + 1.28), 0.2, pele, 10),
        esfera("capacete", (pos[0], pos[1], pos[2] + 1.36), 0.24, capacete, 10, esc=(1, 1, 0.6)),
        caixa("fuzil", (pos[0] + 0.22, pos[1] + 0.05, pos[2] + 1.0), (0.06, 0.06, 0.9), arma, 0.01, rot=(0, math.radians(-10), 0)),
    ]
    return partes


def torre_canto(pos, cores, alt=6.0):
    pedra, pedra2 = mat("pedra", "#e3d9bf", 0.9), mat("pedra2", "#b8ab8c", 0.9)
    tel, ouro, mad = mat("telhado_" + cores["c1"], cores["c1"], 0.55), mat("ouro", "#e0b84a", 0.35, 0.8), mat("madeira", "#6b4a2a", 0.8)
    x, y, z = pos
    cilindro("tBase", (x, y, z + 0.4), 1.9, 0.8, pedra2, 14, bevel=0.06)
    cilindro("tCorpo", (x, y, z + alt / 2 + 0.4), 1.6, alt, pedra, 14, bevel=0.04)
    cilindro("tCinta", (x, y, z + alt + 0.55), 1.95, 0.4, pedra2, 14, bevel=0.06)
    for i in range(8):
        a = i / 8 * math.tau
        caixa("tAmeia", (x + math.cos(a) * 1.75, y + math.sin(a) * 1.75, z + alt + 1.0), (0.5, 0.5, 0.55), pedra, 0.05, rot=(0, 0, a))
    cone_telhado("tTelhado", (x, y, z + alt + 2.6), 1.55, 3.2, tel, 14)
    esfera("tPonta", (x, y, z + alt + 4.3), 0.2, ouro, 8)
    for i in range(2):
        a = math.atan2(-y, -x) + (i - 0.5) * 0.9
        caixa("tJanela", (x + math.cos(a) * 1.6, y + math.sin(a) * 1.6, z + 2.4 + i * 1.6), (0.2, 0.45, 0.75), mad, 0.04, rot=(0, 0, a))


def muralha(a, b, z, alt, pedra, pedra2):
    a, b = Vector(a), Vector(b)
    d = b - a
    comp = d.length
    ang = math.atan2(d.y, d.x)
    meio = (a + b) / 2
    caixa("muro", (meio.x, meio.y, z + alt / 2), (comp, 1.0, alt), pedra, 0.05, rot=(0, 0, ang))
    caixa("muroTopo", (meio.x, meio.y, z + alt + 0.12), (comp, 1.3, 0.25), pedra2, 0.04, rot=(0, 0, ang))
    n = int(comp // 1.2)
    for i in range(n):
        t = (i + 0.5) / n
        p = a + d * t
        nx, ny = -math.sin(ang), math.cos(ang)
        for lado in (-1, 1):
            if i % 2 == 0:
                caixa("ameia", (p.x + nx * 0.5 * lado, p.y + ny * 0.5 * lado, z + alt + 0.5), (0.55, 0.25, 0.55), pedra, 0.03, rot=(0, 0, ang))


def centro_vila(cores):
    pedra, pedra2, rocha = mat("pedra", "#e3d9bf", 0.9), mat("pedra2", "#b8ab8c", 0.9), mat("rocha", "#8a8272", 0.95)
    grama, terra, piso = mat("gramaTopo", "#7fb04f", 1.0), mat("terra", "#9a7a52", 1.0), mat("piso", "#cdbf9c", 0.95)
    tel, tel2, ouro = mat("telhado_" + cores["c1"], cores["c1"], 0.55), mat("telhadoVermelho", "#b9452f", 0.6), mat("ouro", "#e0b84a", 0.35, 0.8)
    mad, vidro, branco = mat("madeira", "#6b4a2a", 0.8), mat("vidro", "#8fc4e8", 0.15, 0.2), mat("branco", "#f2eee2", 0.6)
    agua = mat("agua", "#3f8fd0", 0.05, 0.1)

    Z = 2.4  # altura do platô
    # ---------- platô de pedra (como no gênero: a base fica num terreno elevado)
    cilindro("platoRocha", (0, 0, Z / 2 - 0.2), 17.5, Z + 0.4, rocha, 10, bevel=0.4)
    cilindro("platoBorda", (0, 0, Z - 0.05), 17.0, 0.3, pedra2, 10, bevel=0.1)
    cilindro("platoGrama", (0, 0, Z + 0.12), 16.6, 0.2, grama, 10, bevel=0.05)
    for i in range(14):
        a = i / 14 * math.tau + 0.2
        r = 17.6 + (i % 3) * 0.5
        esfera("pedregulho", (math.cos(a) * r, math.sin(a) * r, 0.6), 1.0 + (i % 4) * 0.35, rocha, 7, esc=(1.2, 1.0, 0.8))
    # escadaria na frente (+X)
    for i in range(6):
        caixa("degrau", (17.2 + (5 - i) * 0.55, 0, (i + 0.5) * Z / 6), (0.6, 4.2, Z / 6), pedra2, 0.03)
    # pátio de pedra
    cilindro("patio", (0, 0, Z + 0.25), 9.5, 0.1, piso, 24, bevel=0.02)
    caixa("caminho", (12, 0, Z + 0.24), (9, 3.4, 0.1), piso, 0.02)

    # ---------- muralha com torres nos cantos e portaria
    cantos = [(12, 12), (-12, 12), (-12, -12), (12, -12)]
    for i in range(4):
        a, b = cantos[i], cantos[(i + 1) % 4]
        if i == 3:  # lado da frente (+X) tem a portaria no meio
            muralha((12, -12, 0), (12, -3.2, 0), Z, 3.0, pedra, pedra2)
            muralha((12, 3.2, 0), (12, 12, 0), Z, 3.0, pedra, pedra2)
        else:
            muralha((a[0], a[1], 0), (b[0], b[1], 0), Z, 3.0, pedra, pedra2)
    for c in cantos:
        torre_canto((c[0], c[1], Z), cores)
    # portaria: duas torrinhas, arco e portão de madeira
    for lado in (-1, 1):
        caixa("portariaTorre", (12.4, lado * 3.0, Z + 2.6), (2.4, 1.8, 5.2), pedra, 0.08)
        cone_telhado("portariaTelhado", (12.4, lado * 3.0, Z + 6.3), 1.55, 2.2, tel, 4).rotation_euler.z = math.radians(45)
    caixa("portariaArco", (12.4, 0, Z + 4.3), (2.4, 4.2, 1.6), pedra2, 0.08)
    caixa("portao", (12.9, 0, Z + 1.7), (0.3, 3.0, 3.4), mad, 0.06)
    for i in range(4):
        caixa("portaoFerro", (13.07, -1.1 + i * 0.73, Z + 1.7), (0.06, 0.12, 3.3), mat("ferro", "#2f2f2f", 0.5, 0.7), 0)
    # placa com a bandeira oficial em cima do portão
    img = bpy.data.images.load(cores["img"], check_existing=True)
    ph = 1.3
    pw = ph * img.size[0] / img.size[1]
    caixa("placaMoldura", (13.6, 0, Z + 4.3), (0.12, pw + 0.25, ph + 0.25), ouro, 0.04)
    bpy.ops.mesh.primitive_plane_add(size=1, location=(13.68, 0, Z + 4.3), rotation=(math.radians(90), 0, math.radians(90)))
    pl = bpy.context.object
    pl.name = "placaBandeira"
    pl.scale = (pw, ph, 1)
    mt = bpy.data.materials.new("placa_" + img.name)
    mt.use_nodes = True
    tx = mt.node_tree.nodes.new("ShaderNodeTexImage")
    tx.image = img
    mt.node_tree.links.new(tx.outputs["Color"], mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    pl.data.materials.append(mt)

    # ---------- prefeitura / salão central com torre do relógio
    caixa("salaoBase", (-2, 0, Z + 0.6), (10, 13, 0.9), pedra2, 0.1)
    caixa("salao", (-2.5, 0, Z + 3.0), (8, 11.5, 4.0), branco, 0.08)
    for i in range(6):
        y = -4.5 + i * 1.8
        cilindro("coluna", (1.9, y, Z + 2.9), 0.32, 3.8, pedra, 10, bevel=0.03)
        caixa("janelaSalao", (-6.55, y, Z + 3.2), (0.1, 0.9, 1.6), vidro, 0.03)
    caixa("frontao", (2.2, 0, Z + 5.15), (1.2, 12.2, 0.5), pedra, 0.06)
    # telhado de duas águas na cor da nação (beiral um pouco para fora)
    prisma("telhadoSalao", (-2.5, 0, Z + 5.0), 9.2, 12.4, 2.6, tel)
    # porta principal e escadinha
    caixa("portaSalao", (1.95, 0, Z + 2.2), (0.2, 1.8, 2.6), mad, 0.05)
    for i in range(3):
        caixa("degrauSalao", (3.3 - i * 0.4, 0, Z + 0.35 + i * 0.3), (0.5, 4, 0.3), pedra, 0.02)
    # torre do relógio
    caixa("torreRelogio", (-3, 0, Z + 8.5), (3.2, 3.2, 7.0), mat("creme", "#d9c49a", 0.85), 0.08)
    caixa("torreCinta", (-3, 0, Z + 12.1), (3.8, 3.8, 0.4), pedra2, 0.06)
    caixa("sinos", (-3, 0, Z + 13.3), (2.8, 2.8, 2.0), pedra, 0.06)
    caixa("sinosVao", (-3, 0, Z + 13.3), (3.0, 1.4, 1.3), mad, 0.02)
    caixa("sinosVao2", (-3, 0, Z + 13.3), (1.4, 3.0, 1.3), mad, 0.02)
    cilindro("cupulaBase", (-3, 0, Z + 14.55), 1.75, 0.5, pedra2, 16, bevel=0.05)
    esfera("cupula", (-3, 0, Z + 15.0), 1.6, ouro, 18, esc=(1, 1, 1.15))
    cilindro("agulha", (-3, 0, Z + 17.3), 0.12, 1.6, ouro, 8, bevel=0)
    # mostradores do relógio (4 faces) com ponteiros animados
    for k in range(4):
        a = k * math.pi / 2
        nx, ny = math.cos(a), math.sin(a)
        p = Vector((-3 + nx * 1.62, ny * 1.62, Z + 10.4))
        cilindro("mostrador", tuple(p), 1.05, 0.08, mat("mostrador", "#fffaf0", 0.4), 24, rot=(0, math.radians(90), a), bevel=0.02)
        cilindro("aro", tuple(p - Vector((nx, ny, 0)) * 0.02), 1.18, 0.06, ouro, 24, rot=(0, math.radians(90), a), bevel=0.01)
        eixo = vazio("eixoRelogio", tuple(p + Vector((nx, ny, 0)) * 0.08))
        eixo.rotation_euler = (0, 0, a)
        for nome, comp, larg, vel in (("ponteiroHora", 0.55, 0.12, 0.004), ("ponteiroMin", 0.85, 0.07, 0.05)):
            pt = caixa(nome, (0, 0, comp / 2), (0.04, larg, comp), mat("ponteiro", "#1e1e1e", 0.4), 0)
            piv = vazio("piv_" + nome)
            filho(pt, piv)
            piv.parent = eixo  # sem inversa: o pivô fica exatamente no eixo do mostrador
            piv.location = (0, 0, 0)
            driver(piv, "rotation_euler", 0, "frame*%f" % vel)

    # ---------- prédios menores dentro dos muros
    def casinha(x, y, rot, cor_telhado, w=3.0, d=2.6, h=2.2):
        caixa("casa", (x, y, Z + h / 2 + 0.25), (w, d, h), branco, 0.06, rot=(0, 0, rot))
        prisma("telhadoCasa", (x, y, Z + h + 0.25), d + 0.5, w + 0.4, 1.4, cor_telhado, rot + math.pi / 2)
        caixa("portaCasa", (x + math.cos(rot) * 0.0 + math.sin(rot) * (d / 2), y - math.cos(rot) * (d / 2), Z + 1.0), (0.7, 0.1, 1.3), mad, 0.03, rot=(0, 0, rot))

    casinha(-9, 7.5, 0, tel2)
    casinha(-9, -7.5, 0, tel2)
    casinha(4.5, 8.5, math.radians(90), tel2, 2.6, 2.4)
    casinha(4.5, -8.5, math.radians(90), tel)
    # forja com chaminé (fumaça animada)
    caixa("forja", (-8.5, 0, Z + 1.4), (3, 4, 2.4), pedra2, 0.08)
    caixa("forjaTelhado", (-8.5, 0, Z + 2.8), (3.4, 4.4, 0.4), tel2, 0.06)
    caixa("chamine", (-9.2, 1.2, Z + 4.0), (0.8, 0.8, 2.6), rocha, 0.05)
    fum = mat("fumaca", "#d8d8d8", 1.0)
    fum.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.55
    for i in range(5):
        pf = esfera("fumaca", (0, 0, 0), 0.45, fum, 8)
        off = i / 5
        # sobe, cresce e recomeça (ciclo de 60 quadros), com um leve vento para +X
        fase = "(frame/60.0+%f-floor(frame/60.0+%f))" % (off, off)
        driver(pf, "location", 0, "-9.2+%s*1.6" % fase)
        driver(pf, "location", 1, "1.2+%s*0.4" % fase)
        driver(pf, "location", 2, "%f+%s*4.5" % (Z + 5.4, fase))
        for ax in range(3):
            driver(pf, "scale", ax, "0.5+%s*1.6" % fase)

    # moinho fora da muralha, no platô
    mx, my = -13.2, 0
    cilindro("moinho", (mx - 0.5, my, Z + 2.6), 1.5, 5.0, branco, 10, bevel=0.05, raio2=1.1)
    cone_telhado("moinhoTelhado", (mx - 0.5, my, Z + 6.0), 1.35, 1.9, tel2, 10)
    cubo = vazio("cuboMoinho", (mx - 2.0, my, Z + 4.6))
    cubo.rotation_euler = (0, 0, 0)
    pas = []
    for k in range(4):
        a = k * math.pi / 2
        pa = caixa("pa", (mx - 2.0, my + math.cos(a) * 1.9, Z + 4.6 + math.sin(a) * 1.9), (0.08, 0.3, 3.6), mad, 0.02, rot=(a - math.pi / 2, 0, 0))
        pano = caixa("velaMoinho", (mx - 2.05, my + math.cos(a + 0.12) * 2.1, Z + 4.6 + math.sin(a + 0.12) * 2.1), (0.04, 0.6, 2.8), branco, 0, rot=(a - math.pi / 2, 0, 0))
        filho(pa, cubo)
        filho(pano, cubo)
    driver(cubo, "rotation_euler", 0, "frame*0.06")

    # fonte no pátio
    cilindro("fonteBorda", (6.5, 0, Z + 0.6), 2.0, 0.7, pedra, 16, bevel=0.06)
    cilindro("fonteAgua", (6.5, 0, Z + 0.85), 1.75, 0.15, agua, 16, bevel=0)
    cilindro("fontePilar", (6.5, 0, Z + 1.5), 0.3, 1.6, pedra2, 10, bevel=0.03)
    cilindro("fontePrato", (6.5, 0, Z + 2.3), 0.9, 0.2, pedra, 14, bevel=0.03)
    jato = cilindro("jato", (6.5, 0, Z + 2.9), 0.25, 1.0, agua, 10, raio2=0.05, bevel=0)
    driver(jato, "scale", 2, "1+0.25*sin(frame*0.35)")

    # barracas de feira no pátio (toldos listrados nas cores da nação)
    for k, (bx, by) in enumerate(((5.0, -4.6), (5.0, 4.6))):
        for sx in (-1, 1):
            for sy in (-1, 1):
                cilindro("estaca", (bx + sx * 0.9, by + sy * 0.7, Z + 1.1), 0.06, 1.8, mad, 6, bevel=0)
        caixa("balcao", (bx, by, Z + 0.75), (1.9, 1.5, 0.5), mad, 0.04)
        for i in range(4):
            cor = cores["c1"] if i % 2 == 0 else ("#f2eee2" if k == 0 else cores["c2"])
            caixa("toldo", (bx - 0.75 + i * 0.5, by, Z + 2.15), (0.5, 1.8, 0.12), mat("toldo_" + cor, cor, 0.8), 0.02, rot=(0.25, 0, 0))
        for i in range(3):
            esfera("fruta", (bx - 0.5 + i * 0.5, by, Z + 1.1), 0.18, mat("fruta%d" % i, ("#e0533a", "#f2c418", "#7fb04f")[i], 0.6), 8)
    caixa("caixote", (2.6, -6.2, Z + 0.65), (0.8, 0.8, 0.8), mad, 0.05, rot=(0, 0, 0.3))
    caixa("caixote2", (2.9, -6.9, Z + 0.65), (0.8, 0.8, 0.8), mad, 0.05, rot=(0, 0, -0.2))
    cilindro("feno", (2.4, 6.6, Z + 0.8), 0.6, 1.0, mat("feno", "#e2c060", 0.95), 10, rot=(math.radians(90), 0, 0.4))

    # bandeiras: no topo da torre do relógio não (tem a agulha), nas torres de canto e na portaria
    bandeira((12.4, -3.0, Z + 7.4), 2.4, cores, 0.8)
    bandeira((12.4, 3.0, Z + 7.4), 2.4, cores, 0.8)
    bandeira((7.5, -5.5, Z + 0.3), 6.5, cores, 1.2)
    bandeira((7.5, 5.5, Z + 0.3), 6.5, cores, 1.2)

    # árvores em volta
    tronco, folha, folha2 = mat("tronco", "#6b4a2a", 0.9), mat("folha", "#3f7a32", 0.8), mat("folha2", "#4f8f3a", 0.8)
    for i in range(22):
        a = i / 22 * math.tau + 0.13
        if abs(math.atan2(math.sin(a), math.cos(a))) < 0.35:
            continue  # deixa a frente livre (escadaria e estrada)
        r = 22 + (i * 7 % 5)
        x, y = math.cos(a) * r, math.sin(a) * r
        cilindro("tronco", (x, y, 0.8), 0.3, 1.6, tronco, 6, bevel=0)
        if i % 2 == 0:
            cone_telhado("pinheiro", (x, y, 2.6), 1.4, 2.6, folha, 8)
            cone_telhado("pinheiro2", (x, y, 3.9), 1.05, 2.0, folha, 8)
        else:
            esfera("copa", (x, y, 2.6), 1.5, folha2, 8)
    # chão e estrada
    bpy.ops.mesh.primitive_plane_add(size=140, location=(0, 0, 0))
    bpy.context.object.data.materials.append(mat("gramaChao", "#6f9a45", 1.0))
    caixa("estrada", (34, 0, 0.03), (30, 4.0, 0.06), terra, 0)
    bpy.ops.mesh.primitive_torus_add(major_radius=20.5, minor_radius=1.6, location=(0, 0, -1.15))
    an = bpy.context.object
    an.scale = (1, 1, 0.95)
    aplicar(an, terra)

    # ---------- soldados patrulhando o adarve (caminho em cima da muralha) e na frente da portaria
    farda = "#5d6b3a"
    for lado in range(4):
        rotor = vazio("patrulha%d" % lado, (0, 0, 0))
        for p in soldado((12.0, 0, Z + 3.25), farda):
            filho(p, rotor)
        # cada soldado anda de um canto a outro do seu lado do muro (vai e volta)
        a0 = lado * math.pi / 2
        driver(rotor, "rotation_euler", 2, "%f+0.55*sin(frame*0.045+%d)" % (a0, lado))
    for lado in (-1, 1):
        for p in soldado((14.6, lado * 1.9, Z), farda):
            pass

    # ---------- tanque dando a volta pela estrada de terra
    pista = vazio("pistaTanque", (0, 0, 0))
    verde, escuro, metal = mat("verdeTanque", "#5d6b3a", 0.6), mat("esteira", "#2f3322", 0.8), mat("metalTanque", "#4a4a44", 0.4, 0.6)
    tz = 0.1
    pecas = [
        caixa("casco", (0, 20.5, tz + 0.75), (4.2, 2.4, 0.9), verde, 0.12),
        caixa("esteiraE", (0, 19.15, tz + 0.45), (4.6, 0.6, 0.9), escuro, 0.25),
        caixa("esteiraD", (0, 21.85, tz + 0.45), (4.6, 0.6, 0.9), escuro, 0.25),
        cilindro("torreTanque", (-0.25, 20.5, tz + 1.55), 1.0, 0.7, verde, 10, bevel=0.1, raio2=0.82),
        cilindro("canoTanque", (1.9, 20.5, tz + 1.6), 0.11, 2.6, metal, 10, rot=(0, math.radians(90), 0)),
    ]
    for p in pecas:
        filho(p, pista)
    driver(pista, "rotation_euler", 2, "frame*0.022")
    return Z


# ---------------------------------------------------------------- luz, câmera, render
def cena_render(Z, quadro_unico, saida):
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = 24 if quadro_unico else 12
    cena.cycles.use_denoising = True
    cena.cycles.max_bounces = 4
    cena.render.use_persistent_data = True
    cena.render.resolution_x, cena.render.resolution_y = (1280, 720) if quadro_unico else (960, 540)
    cena.view_settings.view_transform = "AgX"
    cena.view_settings.look = "AgX - Punchy"
    mundo = bpy.data.worlds.new("ceu")
    cena.world = mundo
    mundo.use_nodes = True
    nt = mundo.node_tree
    nt.nodes["Background"].inputs["Color"].default_value = (0.42, 0.62, 0.95, 1)
    nt.nodes["Background"].inputs["Strength"].default_value = 0.75
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(52), 0, math.radians(-150)))
    sol = bpy.context.object
    sol.data.energy = 4.5
    sol.data.angle = math.radians(4)
    sol.data.color = (1.0, 0.95, 0.85)
    # câmera girando devagar em volta da vila, vista de cima em 3/4 (como a câmera do gênero)
    alvo = vazio("alvo", (0, 0, Z + 3))
    braco = vazio("bracoCamera", (0, 0, 0))
    bpy.ops.object.camera_add(location=(44, -30, 34))
    cam = bpy.context.object
    filho(cam, braco)
    tr = cam.constraints.new("TRACK_TO")
    tr.target = alvo
    tr.track_axis = "TRACK_NEGATIVE_Z"
    tr.up_axis = "UP_Y"
    cam.data.lens = 42
    cena.camera = cam
    driver(braco, "rotation_euler", 2, "0.15-frame*0.0065")
    cena.frame_start, cena.frame_end = 1, QUADROS
    cena.render.fps = 24
    if quadro_unico:
        cena.frame_set(30)
        cena.render.filepath = os.path.join(saida, "vila_quadro.png")
        bpy.ops.render.render(write_still=True)
    else:
        os.makedirs(os.path.join(saida, "quadros"), exist_ok=True)
        cena.render.filepath = os.path.join(saida, "quadros", "q_")
        cena.render.image_settings.file_format = "PNG"
        bpy.ops.render.render(animation=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    quadro = "--quadro" in args
    args = [a for a in args if not a.startswith("--")]
    saida = os.path.abspath(args[0] if args else "saida_vila")
    nid = args[1] if len(args) > 1 else "br"
    na = dict(NACOES[nid])
    na["img"] = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "bandeiras", nid + ".png")
    os.makedirs(saida, exist_ok=True)
    limpar()
    try:
        bpy.context.preferences.filepaths.use_scripts_auto_execute = True
    except Exception:
        pass
    Z = centro_vila(na)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(saida, "centro_vila.blend"))
    cena_render(Z, quadro, saida)
    if not quadro and subprocess.call(["which", "ffmpeg"], stdout=subprocess.DEVNULL) == 0:
        mp4 = os.path.join(saida, "centro_vila.mp4")
        subprocess.call(["ffmpeg", "-y", "-loglevel", "error", "-framerate", "24", "-i", os.path.join(saida, "quadros", "q_%04d.png"),
                         "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "20", "-movflags", "+faststart", mp4])
        print("vídeo:", mp4)


if __name__ == "__main__":
    main()
