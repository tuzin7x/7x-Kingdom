# 7x Kingdom — ícones 3D dos recursos e itens (estilo "objeto brilhante" dos jogos de estratégia):
# cada ícone é montado aqui por script, fotografado com a mesma luz de estúdio das cartas
# (../cartas/render.py: luz quente, contorno frio, traço escuro) e gravado como PNG 256×256 com fundo transparente.
# Uso:  python icones.py <pasta_saida> [nome ...] [--amostras N]
import math
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, ".."))
sys.path.insert(0, os.path.join(AQUI, "..", "cartas"))

import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

from base import caixa, cilindro, esfera, limpar, malha, mat  # noqa: E402
from render import foto  # noqa: E402


def vidro(nome, cor, transm=0.55, emissao=0.25):
    m = mat(nome, cor, 0.04, 0.0)
    b = m.node_tree.nodes["Principled BSDF"]
    if "Transmission Weight" in b.inputs:
        b.inputs["Transmission Weight"].default_value = transm
    b.inputs["IOR"].default_value = 1.9
    r, g, bl = (int(cor[i:i + 2], 16) / 255 for i in (1, 3, 5))
    b.inputs["Emission Color"].default_value = (r ** 2.2, g ** 2.2, bl ** 2.2, 1)
    b.inputs["Emission Strength"].default_value = emissao
    return m


def liso(o):
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def gema(nome, pos, r, m, rot=(0, 0, 0), lados=8):
    """lapidação brilhante numa malha só: mesa, coroa, cintura e pavilhão"""
    vs, fs = [], []
    for i in range(lados):
        a = i / lados * math.tau + math.pi / lados
        vs.append((math.cos(a) * r * 0.58, math.sin(a) * r * 0.58, r * 0.38))
    for i in range(lados):
        a = i / lados * math.tau
        vs.append((math.cos(a) * r, math.sin(a) * r, 0.0))
    vs.append((0, 0, -r * 0.9))
    fs.append(list(range(lados)))
    for i in range(lados):
        j = (i + 1) % lados
        fs.append([i, lados + j, lados + i] if False else [lados + i, lados + j, i])
        fs.append([i, lados + j, j])
        fs.append([lados + j, lados + i, 2 * lados])
    o = malha(nome, vs, fs, m, pos, 0, 0)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    o.rotation_euler = rot
    return [o]


def estrela(nome, pos, r, esp, m, rot=(0, 0, 0), pontas=5):
    vs = []
    for k in (0, 1):
        for i in range(pontas * 2):
            a = i / (pontas * 2) * math.tau + math.pi / 2
            rr = r if i % 2 == 0 else r * 0.45
            vs.append((math.cos(a) * rr, math.sin(a) * rr, k * esp))
    n = pontas * 2
    fs = [list(range(n))[::-1], list(range(n, 2 * n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
    o = malha(nome, vs, fs, m, pos, 0, 0.015)
    o.rotation_euler = rot
    return o


# ---------------------------------------------------------------- ícones
def diamante():
    azul = vidro("gema", "#2fc4ff", 0.0, 0.18)
    azul2 = vidro("gema2", "#7a5cff", 0.0, 0.18)
    ps = gema("g1", (0, -0.2, 1.0), 1.0, azul, (0, 0, 0.15), 10)
    ps += gema("g2", (1.05, 0.6, 0.48), 0.5, azul2, (0, 0, 0.4))
    ps += gema("g3", (-1.0, 0.55, 0.42), 0.42, azul, (0, 0, 0.2))
    return ps


def ouro():
    m = mat("ouro", "#f2c14e", 0.25, 1.0)
    m2 = mat("ouro_escuro", "#c8902a", 0.3, 1.0)
    ps = []
    for (x, y, n) in ((0, 0.2, 7), (0.95, -0.15, 4), (-0.9, 0.0, 5)):
        for i in range(n):
            ps.append(cilindro("moeda", (x + math.sin(i * 1.7) * 0.04, y + math.cos(i * 2.3) * 0.04, 0.08 + i * 0.17), 0.55, 0.15, m if i % 2 == 0 else m2, 28, bevel=0.03))
    ps.append(cilindro("moeda_solta", (0.3, -0.85, 0.3), 0.5, 0.14, m, 28, rot=(math.radians(70), 0, math.radians(20)), bevel=0.03))
    ps.append(estrela("cunho", (0, 0.2, 0.08 + 6 * 0.17 + 0.07), 0.32, 0.03, m2))
    return ps


def comida():
    saco = mat("saco", "#c79a5b", 0.9)
    corda = mat("corda", "#7a4e24", 0.8)
    trigo = mat("trigo", "#f0c64a", 0.5)
    caule = mat("caule", "#c9a33a", 0.6)
    s = esfera("saco", (0, 0, 0.95), 1.0, saco, 24, 16)
    s.scale = (1.0, 0.9, 0.95)
    ps = [s]
    ps.append(liso(cilindro("gargalo", (0, 0, 1.95), 0.42, 0.5, saco, 16, bevel=0, raio2=0.55)))
    ps.append(liso(cilindro("amarra", (0, 0, 1.85), 0.47, 0.12, corda, 16, bevel=0.03)))
    for i in range(7):
        a = (i - 3) * 0.2
        x, z = math.sin(a) * 0.9, 2.2 + math.cos(a) * 0.7
        ps.append(cilindro("caule", (math.sin(a) * 0.4, 0, 2.2 + math.cos(a) * 0.35), 0.03, 0.8, caule, 6, rot=(0, a, 0), bevel=0))
        e = esfera("espiga", (x, (i % 2) * 0.1, z), 0.16, trigo, 10, 8)
        e.scale = (0.8, 0.8, 1.9)
        e.rotation_euler = (0, a, 0)
        ps.append(e)
    return ps


def aco():
    m = mat("aco", "#a9b8c8", 0.25, 1.0)
    m2 = mat("aco2", "#7f8fa3", 0.3, 1.0)
    ps = []
    for (x, y, z, mm) in ((-0.75, 0, 0.3, m), (0.75, 0, 0.3, m2), (0, 0, 0.9, m)):
        o = cilindro("lingote", (x, y, z), 0.85, 0.6, mm, 4, rot=(0, 0, math.radians(45)), bevel=0.05, raio2=0.62)
        o.scale = (1.0, 0.62, 1.0)
        ps.append(o)
    return ps


def petroleo():
    corpo = mat("barril", "#2f5f9e", 0.4, 0.3)
    aro = mat("aro", "#1d2a3a", 0.35, 0.6)
    faixa = mat("faixa", "#f2c14e", 0.4)
    oleo = mat("oleo", "#121212", 0.05)
    ps = [liso(cilindro("barril", (0, 0, 1.2), 0.9, 2.4, corpo, 32, bevel=0.05))]
    for z in (0.35, 1.2, 2.05):
        ps.append(liso(cilindro("aro", (0, 0, z), 0.93, 0.1 if z != 1.2 else 0.32, aro if z != 1.2 else faixa, 32, bevel=0.02)))
    ps.append(liso(cilindro("tampa", (0.4, 0, 2.42), 0.16, 0.08, aro, 16, bevel=0.01)))
    g = esfera("gota", (1.1, -0.7, 0.45), 0.4, oleo, 20, 14)
    ps.append(g)
    ps.append(liso(cilindro("ponta", (1.1, -0.7, 0.95), 0.37, 0.7, oleo, 20, bevel=0, raio2=0.0)))
    poca = cilindro("poca", (0.5, -0.9, 0.02), 0.7, 0.04, oleo, 20, bevel=0)
    poca.scale = (1.4, 0.8, 1)
    ps.append(poca)
    return ps


def bau():
    madeira = mat("madeira", "#9a5a2a", 0.7)
    ouro = mat("ouro", "#f2c14e", 0.25, 1.0)
    ps = [caixa("corpo", (0, 0, 0.6), (2.4, 1.5, 1.2), madeira, 0.06)]
    tampa = cilindro("tampa", (0, 0, 1.2), 0.75, 2.4, madeira, 20, rot=(0, math.radians(90), 0), bevel=0.04)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(tampa.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if (tampa.matrix_world @ v.co).z < 1.19], context="VERTS")
    bm.to_mesh(tampa.data)
    bm.free()
    ps.append(liso(tampa))
    for x in (-0.95, 0.95):
        ps.append(caixa("cinta", (x, 0, 0.6), (0.2, 1.56, 1.24), ouro, 0.03))
        arco = cilindro("cinta_tampa", (x, 0, 1.2), 0.79, 0.2, ouro, 20, rot=(0, math.radians(90), 0), bevel=0.02)
        bm = bmesh.new()
        bm.from_mesh(arco.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if (arco.matrix_world @ v.co).z < 1.19], context="VERTS")
        bm.to_mesh(arco.data)
        bm.free()
        ps.append(liso(arco))
    ps.append(caixa("fechadura", (0, -0.8, 1.15), (0.45, 0.14, 0.55), ouro, 0.05))
    ps.append(caixa("borda", (0, 0, 1.2), (2.46, 1.56, 0.12), ouro, 0.03))
    # brilho saindo da fresta
    luz = mat("luz_brilho", "#fff2a8", 0.5, 0, 6.0)
    ps.append(caixa("fresta", (0, -0.79, 1.27), (1.9, 0.02, 0.05), luz, 0))
    return ps


def acelerar():
    madeira = mat("madeira", "#8a5228", 0.6)
    ouro = mat("ouro", "#f2c14e", 0.25, 1.0)
    vd = vidro("vidro", "#cfefff", 0.85, 0.05)
    areia = mat("areia", "#f5b942", 0.7, 0, 0.3)
    ps = []
    for z in (0.12, 2.68):
        ps.append(liso(cilindro("disco", (0, 0, z), 0.95, 0.24, madeira, 24, bevel=0.04)))
        ps.append(liso(cilindro("friso", (0, 0, z + (0.14 if z < 1 else -0.14)), 0.85, 0.06, ouro, 24, bevel=0)))
    for i in range(3):
        a = i / 3 * math.tau + 0.5
        ps.append(liso(cilindro("haste", (math.cos(a) * 0.78, math.sin(a) * 0.78, 1.4), 0.08, 2.4, ouro, 10, bevel=0)))
    ps.append(liso(cilindro("vidro_cima", (0, 0, 1.85), 0.65, 1.0, vd, 24, bevel=0, raio2=0.08)))
    ps[-1].rotation_euler = (math.pi, 0, 0)
    ps.append(liso(cilindro("vidro_baixo", (0, 0, 0.95), 0.65, 1.0, vd, 24, bevel=0, raio2=0.08)))
    ps.append(liso(cilindro("areia_baixo", (0, 0, 0.58), 0.55, 0.42, areia, 24, bevel=0, raio2=0.2)))
    ps.append(liso(cilindro("areia_cima", (0, 0, 1.62), 0.3, 0.45, areia, 24, bevel=0, raio2=0.04)))
    ps.append(liso(cilindro("fio", (0, 0, 1.15), 0.025, 0.5, areia, 6, bevel=0)))
    return ps


def livro():
    capa = mat("capa", "#2f6fb0", 0.5)
    folhas = mat("folhas", "#f3ead2", 0.8)
    ouro = mat("ouro", "#f2c14e", 0.25, 1.0)
    ps = [caixa("capa", (0, 0, 0.35), (2.0, 2.6, 0.7), capa, 0.06)]
    ps.append(caixa("folhas", (0.06, 0, 0.35), (1.9, 2.45, 0.56), folhas, 0.02))
    for (x, y) in ((0.85, 1.15), (0.85, -1.15)):
        ps.append(caixa("canto", (x, y, 0.35), (0.34, 0.34, 0.74), ouro, 0.04))
    ps.append(caixa("lombada", (-0.95, 0, 0.35), (0.18, 2.62, 0.74), ouro, 0.04))
    ps.append(estrela("estrela", (0.1, 0, 0.69), 0.55, 0.06, ouro))
    return ps


def pergaminho():
    papel = mat("papel", "#efdcae", 0.8)
    pau = mat("pau", "#6b3f1e", 0.6)
    cera = mat("cera", "#c0262d", 0.35)
    fita = mat("fita", "#b0202a", 0.5)
    ps = [caixa("folha", (0, 0, 0.12), (2.0, 2.2, 0.06), papel, 0.02)]
    for y in (1.1, -1.1):
        ps.append(liso(cilindro("rolo", (0, y, 0.32), 0.3, 2.2, papel, 20, rot=(0, math.radians(90), 0), bevel=0.02)))
        for x in (1.2, -1.2):
            ps.append(liso(cilindro("ponta", (x, y, 0.32), 0.12, 0.3, pau, 12, rot=(0, math.radians(90), 0), bevel=0.02)))
    ps.append(liso(cilindro("selo", (0.2, -0.1, 0.22), 0.42, 0.14, cera, 20, bevel=0.06)))
    ps.append(liso(cilindro("selo_marca", (0.2, -0.1, 0.3), 0.24, 0.04, mat("cera2", "#8e1a20", 0.4), 6, bevel=0)))
    ps.append(caixa("fita", (0.55, -0.55, 0.16), (0.18, 0.9, 0.03), fita, 0, rot=(0, 0, math.radians(-30))))
    ps.append(caixa("fita2", (-0.1, -0.6, 0.16), (0.18, 0.9, 0.03), fita, 0, rot=(0, 0, math.radians(25))))
    return ps


def escudo():
    azul = mat("campo", "#2f6fb0", 0.45, 0.2)
    ouro = mat("ouro", "#f2c14e", 0.25, 1.0)
    branco = mat("estrela", "#f8f4e6", 0.4)

    def contorno(esc):
        pts = []
        for i in range(0, 21):
            t = i / 20
            x = -1 + 2 * t
            pts.append((x * esc, 1.2 * esc))
        for i in range(1, 21):  # lado direito descendo em curva até a ponta
            t = i / 20
            pts.append((math.cos(t * math.pi / 2) * esc, (1.2 - 2.6 * math.sin(t * math.pi / 2) ** 1.3) * esc))
        for i in range(1, 20):
            t = 1 - i / 20
            pts.append((-math.cos(t * math.pi / 2) * esc, (1.2 - 2.6 * math.sin(t * math.pi / 2) ** 1.3) * esc))
        return pts

    def placa(nome, esc, esp, y0, m):
        c = contorno(esc)
        n = len(c)
        vs = [(x, y0, z) for (x, z) in c] + [(x, y0 + esp, z) for (x, z) in c]
        fs = [list(range(n))[::-1], list(range(n, 2 * n))]
        fs += [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
        o = malha(nome, vs, fs, m, (0, 0, 1.5), 0, 0.03)
        return o

    ps = [placa("aro", 1.0, 0.3, 0.0, ouro), placa("campo", 0.84, 0.3, -0.06, azul)]
    st = estrela("estrela", (0, -0.1, 1.72), 0.55, 0.1, branco, (math.radians(90), 0, 0))
    ps.append(st)
    return ps


def alfinete():
    verm = mat("pino", "#d8342c", 0.3)
    mapa = mat("mapa", "#7fb158", 0.8)
    agua = mat("agua", "#4aa3d8", 0.3)
    ps = [liso(cilindro("ilha", (0, 0, 0.1), 1.3, 0.2, mapa, 32, bevel=0.05))]
    ps.append(liso(cilindro("mar", (0, 0, 0.05), 1.55, 0.1, agua, 32, bevel=0.03)))
    ps.append(esfera("cabeca", (0, 0, 2.0), 0.6, verm, 24, 16))
    ps.append(liso(cilindro("ponta", (0, 0, 1.0), 0.45, 1.4, verm, 20, bevel=0, raio2=0.0)))
    ps[-1].rotation_euler = (math.pi, 0, 0)
    ps.append(esfera("furo", (0, -0.45, 2.15), 0.2, mat("branco", "#ffffff", 0.3), 12, 8))
    return ps


def dado():
    branco = mat("dado", "#f5f1e6", 0.3)
    preto = mat("pinta", "#c0262d", 0.3)
    ps = [caixa("dado", (0, 0, 1.0), (2, 2, 2), branco, 0.28)]
    ps[0].modifiers["chanfro"].segments = 4
    # 1 em cima, 2 na frente (-Y), 3 do lado (+X)
    ps.append(esfera("p", (0, 0, 1.86), 0.26, preto, 16, 10))
    for (x, z) in ((-0.45, 1.45), (0.45, 0.55)):
        ps.append(esfera("p", (x, -0.87, z), 0.24, preto, 16, 10))
    for (y, z) in ((-0.5, 1.5), (0, 1.0), (0.5, 0.5)):
        ps.append(esfera("p", (0.87, y, z), 0.24, preto, 16, 10))
    return ps


ICONES = {
    "icone_gems": diamante, "icone_gold": ouro, "icone_food": comida, "icone_steel": aco, "icone_oil": petroleo,
    "icone_bau": bau, "icone_speed": acelerar, "icone_xp": livro, "icone_token": pergaminho, "icone_shield": escudo,
    "icone_tp": alfinete, "icone_tpr": dado,
}


VISTA = {"icone_gems": (0.2, -1.0, 0.3)}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    amostras = 48
    if "--amostras" in args:
        i = args.index("--amostras")
        amostras = int(args[i + 1])
        del args[i:i + 2]
    saida, nomes = args[0], args[1:] or list(ICONES)
    os.makedirs(saida, exist_ok=True)
    for n in nomes:
        limpar()
        ICONES[n]()
        bpy.context.view_layer.update()
        malhas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        pts = [o.matrix_world @ Vector(c) for o in malhas for c in o.bound_box]
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        print("ok", foto(malhas, os.path.join(saida, n + ".png"), lo, hi, lo.z, False, False, amostras, 256, VISTA.get(n, (0.45, -1.0, 0.55))), flush=True)


if __name__ == "__main__":
    main()
