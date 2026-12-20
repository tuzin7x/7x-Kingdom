# 7x Kingdom — pontos de coleta do mapa-múndi: Fazenda Abandonada (comida), Ferro-Velho (aço), Campo de
# Petróleo, Mina de Ouro e Jazida de Diamantes (gemas). Cada um fica numa ilhota de terreno natural (terra,
# borda de grama, pedras e arbustos) de cerca de 15 × 15 studs, com até ~9 de altura. Frente em -Y (base.py).
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Euler, Vector

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import (aplicar, bloco, caixa, cilindro, coluna, esfera, juntar, malha, mat, telhado)  # noqa: E402
import predios._estilo as E  # noqa: E402
from predios._estilo import bx, cx  # noqa: E402
from mapa._estilo_mapa import ilha_coleta, materiais_base, pas_moinho  # noqa: E402


# ---------------------------------------------------------------- ajudantes (copiados de predios/economia.py)
def _normais(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()


def viga(nome, p0, p1, esp, m, bevel=0.0, esp2=None):
    """Barra de seção quadrada (esp × esp2) ligando os pontos p0 e p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_euler()
    return caixa(nome, tuple((p0 + p1) / 2), (esp, esp2 or esp, d.length), m, bevel, rot=tuple(rot))


def tubo(nome, p0, p1, raio, m, lados=10, bevel=0.0):
    """Cano (cilindro) ligando os pontos p0 e p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_euler()
    return cilindro(nome, tuple((p0 + p1) / 2), raio, d.length, m, lados, rot=tuple(rot), bevel=bevel)


def prisma(nome, perfil, y0, y1, m, pos=(0, 0, 0), bevel=0.04, rz=0.0):
    """Extruda um perfil (lista de pontos (x, z), polígono convexo) de y0 a y1."""
    n = len(perfil)
    vs = [(px, y0, pz) for px, pz in perfil] + [(px, y1, pz) for px, pz in perfil]
    fs = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    for i in range(n):
        j = (i + 1) % n
        fs.append((i, j, n + j, n + i))
    o = malha(nome, vs, fs, m, pos, rz=rz, bevel=bevel)
    _normais(o)
    return o


# ---------------------------------------------------------------- terreno natural
def rocha(nome, pos, tam, m, rng, rz=None, irregular=0.2):
    """Pedra low poly (icosfera deformada), facetada."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1, location=pos)
    o = bpy.context.object
    o.name = nome
    for v in o.data.vertices:
        v.co = v.co * (1 + rng.uniform(-irregular, irregular))
    o.scale = tam
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.rotation_euler = (rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15), rng.uniform(0, math.tau) if rz is None else rz)
    return aplicar(o, m, 0)


def lampiao(nome, x, y, z, alt, m_poste, m_luz, m_ferro, lado=(1, 0)):
    """Poste de madeira com braço e lanterna acesa pendurada."""
    bloco(nome + "_poste", x, y, z, 0.2, 0.2, alt, m_poste, 0.03)
    bx, by = x + lado[0] * 0.55, y + lado[1] * 0.55
    caixa(nome + "_braco", ((x + bx) / 2, (y + by) / 2, z + alt - 0.15), (abs(lado[0]) * 0.7 + 0.12, abs(lado[1]) * 0.7 + 0.12, 0.12), m_poste, 0.02)
    viga(nome + "_mao", (x, y, z + alt - 0.6), (x + lado[0] * 0.35, y + lado[1] * 0.35, z + alt - 0.15), 0.08, m_poste)
    caixa(nome + "_alca", (bx, by, z + alt - 0.32), (0.04, 0.04, 0.25), m_ferro, 0)
    caixa(nome + "_tampa", (bx, by, z + alt - 0.48), (0.34, 0.34, 0.1), m_ferro, 0.02)
    caixa(nome + "_luz", (bx, by, z + alt - 0.72), (0.26, 0.26, 0.36), m_luz, 0.03)
    caixa(nome + "_fundo", (bx, by, z + alt - 0.93), (0.3, 0.3, 0.07), m_ferro, 0.02)


# ================================================================ Ferro-Velho (aço)
def tambor(nome, x, y, z, m, m_aro, deitado=None, r=0.32, h=0.85):
    """Tambor de óleo de 200 L com dois aros; deitado = ângulo em Z quando está caído."""
    if deitado is None:
        coluna(nome, x, y, z, r, h, m, 12, bevel=0.02)
        for f in (0.33, 0.67):
            coluna(nome + "_aro", x, y, z + h * f - 0.03, r + 0.025, 0.06, m_aro, 12, bevel=0)
        coluna(nome + "_tampa", x + r * 0.45, y, z + h, 0.06, 0.05, m_aro, 6, bevel=0)
    else:
        rot = (0, math.radians(90), deitado)
        cilindro(nome, (x, y, z + r), r, h, m, 12, rot=rot, bevel=0.02)
        for f in (-0.17, 0.17):
            dx, dy = math.cos(deitado) * h * f, math.sin(deitado) * h * f
            cilindro(nome + "_aro", (x + dx, y + dy, z + r), r + 0.025, 0.06, m_aro, 12, rot=rot, bevel=0)


def pneu(nome, pos, m, rot=(0, 0, 0), R=0.42, r=0.17):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=12, minor_segments=6,
                                     location=pos, rotation=rot)
    o = bpy.context.object
    o.name = nome
    return aplicar(o, m, 0)


def monte_sucata(nome, cx, cy, z, raio, alt, mats, rng, pecas=18):
    """Monte de sucata: morro de chapas amassadas com canos, chapas e vigas espetados."""
    m_base = mats[0]
    rocha(nome, (cx, cy, z), (raio, raio * 0.85, alt), m_base, rng, irregular=0.12)
    rocha(nome, (cx + raio * 0.35, cy - raio * 0.2, z), (raio * 0.7, raio * 0.6, alt * 0.75), mats[1], rng, irregular=0.15)
    for k in range(pecas):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.1, 0.75) * raio
        px, py = cx + math.cos(a) * d, cy + math.sin(a) * d * 0.85
        # altura da superfície do morro (elipsoide) naquele ponto
        pz = z + alt * math.sqrt(max(0.0, 1 - (d / raio) ** 2)) * 0.9
        m = mats[k % len(mats)]
        tipo = k % 4
        rot = (rng.uniform(-0.8, 0.8), rng.uniform(-0.8, 0.8), rng.uniform(0, math.tau))
        if tipo == 0:
            caixa(nome + "_chapa", (px, py, pz), (rng.uniform(0.8, 1.4), rng.uniform(0.5, 0.9), 0.08), m, 0.02, rot=rot)
        elif tipo == 1:
            cilindro(nome + "_cano", (px, py, pz), rng.uniform(0.1, 0.18), rng.uniform(1.0, 1.8), m, 8, rot=rot, bevel=0)
        elif tipo == 2:
            caixa(nome + "_barra", (px, py, pz), (0.16, 0.16, rng.uniform(1.0, 2.0)), m, 0.0, rot=rot)
        else:
            caixa(nome + "_bloco", (px, py, pz), (rng.uniform(0.4, 0.7),) * 2 + (rng.uniform(0.3, 0.5),), m, 0.04, rot=rot)


# ================================================================ Campo de Petróleo
def cavalo_mecanico(px, py, z0, s, ang, ferro, verm, branco, oleo):
    """Cavalo-mecânico (balancim) com a cabeça para +X. Devolve (x, y) da cabeça do poço."""
    bloco("skid", px, py, z0, 5.4 * s, 1.3 * s, 0.3 * s, ferro, 0.04)
    zb = z0 + 3.2 * s
    for t in (-1, 1):
        viga("sansao", (px, py + t * 0.6 * s, z0 + 0.3 * s), (px, py + t * 0.12 * s, zb - 0.2 * s), 0.2 * s, verm, 0.02)
    viga("sansao_tras", (px - 1.3 * s, py, z0 + 0.3 * s), (px, py, zb - 0.25 * s), 0.18 * s, verm, 0.02)
    caixa("mancal", (px, py, zb - 0.15 * s), (0.4 * s, 0.4 * s, 0.3 * s), ferro, 0.02)
    L = 4.6 * s
    ca, sa = math.cos(ang), math.sin(ang)
    bxc = px + 0.3 * s
    caixa("balancim", (bxc, py, zb + 0.1 * s), (L, 0.32 * s, 0.42 * s), ferro, 0.03, rot=(0, -ang, 0))
    ex, ez = bxc + ca * L / 2, zb + 0.1 * s + sa * L / 2
    R = 1.0 * s
    cx = ex - 0.35 * s
    pts = [(cx - 0.25 * s, ez + 0.55 * s)]
    for k in range(8):
        a = math.radians(50 - k * 17)
        pts.append((cx + R * math.cos(a), ez + R * math.sin(a)))
    pts.append((cx - 0.25 * s, pts[-1][1]))
    prisma("cabeca", pts, py - 0.24 * s, py + 0.24 * s, verm, bevel=0.03)
    rx = cx + R
    caixa("cabresto", (rx + 0.02, py, ez - 0.4 * s), (0.04, 0.04, 0.8 * s), ferro, 0)
    tubo("haste", (rx, py, ez - 0.8 * s), (rx, py, z0 + 0.9 * s), 0.05 * s, branco, 6)
    coluna("poco_base", rx, py, z0, 0.38 * s, 0.25 * s, ferro, 10)
    coluna("poco", rx, py, z0 + 0.25 * s, 0.2 * s, 0.75 * s, verm, 10)
    tubo("poco_t", (rx - 0.5 * s, py, z0 + 0.6 * s), (rx + 0.5 * s, py, z0 + 0.6 * s), 0.12 * s, ferro, 8)
    cilindro("volante", (rx, py - 0.3 * s, z0 + 0.6 * s), 0.18 * s, 0.05, verm, 10, rot=(math.radians(90), 0, 0), bevel=0)
    gx = px - 1.7 * s
    bloco("redutor", gx, py, z0 + 0.3 * s, 0.9 * s, 0.7 * s, 0.9 * s, ferro, 0.04)
    gz = z0 + 0.85 * s
    tx, tz = bxc - ca * L / 2, zb + 0.1 * s - sa * L / 2
    for t in (-1, 1):
        yy = py + t * 0.5 * s
        mx, mz = gx - 0.75 * s, gz - 0.3 * s
        viga("manivela", (gx, yy, gz), (mx, yy, mz), 0.22 * s, ferro, 0.0, esp2=0.12 * s)
        caixa("contrapeso", (mx - 0.15 * s, yy, mz + 0.05 * s), (0.85 * s, 0.18 * s, 0.6 * s), verm, 0.04, rot=(0, math.radians(20), 0))
        viga("biela", (mx + 0.1 * s, yy, mz), (tx, yy, tz), 0.1 * s, ferro)
    caixa("equalizador", (tx, py, tz), (0.18 * s, 1.1 * s, 0.18 * s), ferro, 0)
    bloco("motor", gx - 0.2 * s, py + 0.95 * s, z0, 0.7 * s, 0.55 * s, 0.6 * s, branco, 0.04)
    caixa("correia", (gx, py + 0.6 * s, gz - 0.1 * s), (0.8 * s, 0.12 * s, 0.7 * s), verm, 0.03)
    return rx, py


# ================================================================ Mina de Ouro
def vagonete(nome, x, y, z, rz, m_ferro, m_ouro, rng):
    """Vagonete de mina sobre trilhos (ao longo de Y antes de girar rz) cheio de ouro."""
    perfil = [(-0.5, 0), (0.5, 0), (0.7, 0.75), (-0.7, 0.75)]
    prisma(nome, perfil, -0.65, 0.65, m_ferro, (x, y, z + 0.3), bevel=0.05, rz=rz)
    caixa(nome + "_aro", (x, y, z + 1.07), (1.5, 1.42, 0.08), m_ferro, 0.02, rot=(0, 0, rz))
    for sx in (-1, 1):
        for sy in (-1, 1):
            c, s = math.cos(rz), math.sin(rz)
            ox, oy = sx * 0.45, sy * 0.45
            cilindro(nome + "_roda", (x + ox * c - oy * s, y + ox * s + oy * c, z + 0.22), 0.2, 0.1, m_ferro, 10,
                     rot=(0, math.radians(90), rz), bevel=0)
    rocha(nome + "_carga", (x, y, z + 1.0), (0.62, 0.58, 0.38), m_ouro, rng, irregular=0.15)
    for _ in range(5):
        rocha(nome + "_pepita", (x + rng.uniform(-0.4, 0.4), y + rng.uniform(-0.4, 0.4), z + 1.2 + rng.uniform(0, 0.15)),
              (0.16, 0.14, 0.12), m_ouro, rng)


def ferramenta(nome, x, y, z, rz, incl, m_cabo, m_ferro, tipo="picareta"):
    """Picareta ou pá encostada (incl = inclinação em radianos)."""
    L = 1.3
    top = (x + math.sin(incl) * L * math.cos(rz), y + math.sin(incl) * L * math.sin(rz), z + math.cos(incl) * L)
    viga(nome + "_cabo", (x, y, z), top, 0.07, m_cabo)
    if tipo == "picareta":
        caixa(nome + "_ferro", top, (0.8, 0.08, 0.1), m_ferro, 0.02, rot=(0, incl, rz + math.pi / 2))
    else:
        caixa(nome + "_ferro", (x, y, z + 0.15), (0.3, 0.04, 0.38), m_ferro, 0.02, rot=(0, incl, rz + math.pi / 2))


# ================================================================ Jazida de Diamantes (gemas)
def cristal(nome, base, alt, raio, inc, rz, m, lados=6):
    """Cristal: prisma hexagonal com ponta, inclinado inc radianos na direção rz."""
    ponta = min(raio * 1.7, alt * 0.45)
    corpo = alt - ponta
    vs = []
    for z, r in ((-0.4, raio * 0.85), (corpo, raio)):
        for i in range(lados):
            a = i / lados * math.tau + 0.3
            vs.append((math.cos(a) * r, math.sin(a) * r, z))
    vs.append((0, 0, alt))
    n = lados
    fs = [tuple(range(n))[::-1]]
    for i in range(n):
        j = (i + 1) % n
        fs.append((i, j, n + j, n + i))
        fs.append((n + i, n + j, 2 * n))
    M = Euler((inc, 0, rz)).to_matrix()
    vs = [tuple(M @ Vector(v) + Vector(base)) for v in vs]
    o = malha(nome, vs, fs, m, bevel=0.0)
    _normais(o)
    return o


def drusa(nome, x, y, z, s, m, rng, n=5, dir_=None):
    """Aglomerado de cristais: um grande no meio e outros inclinados para fora."""
    base_inc = 0.15 if dir_ is None else 0.35
    rz0 = rng.uniform(0, math.tau) if dir_ is None else dir_
    cristal(nome, (x, y, z), 3.2 * s, 0.42 * s, base_inc, rz0, m)
    for k in range(n - 1):
        a = rz0 + math.pi + (k - (n - 2) / 2) * 1.1 + rng.uniform(-0.3, 0.3) if dir_ is not None else k / (n - 1) * math.tau + rng.uniform(-0.4, 0.4)
        d = rng.uniform(0.25, 0.45) * s
        # inclina para fora: a direção da inclinação no Euler é (0,-1) girado por rz → rz = a + 90°
        cristal(nome, (x + math.cos(a) * d, y + math.sin(a) * d, z), rng.uniform(1.2, 2.2) * s, rng.uniform(0.2, 0.3) * s,
                rng.uniform(0.45, 0.8), a + math.pi / 2, m)


# ================================================================ Fazenda (comida)
def mapa_node_food():
    rng = random.Random(11)
    B = materiais_base("#d6b46c")
    P = E.Paleta(4, telhado="#3d4f66", parede="#cf3b2c", remate="#f4ecd8")
    zt = ilha_coleta(B, seed=11)
    trigo = mat("trigo", "#f4c843", 0.8)

    # trigal na frente, à esquerda: três fileiras roliças com espigas por cima
    for i in range(3):
        y = -1.2 - i * 1.45
        cilindro("trigo", (-2.5, y, zt + 0.3), 0.55, 5.0, trigo, 12, rot=(0, math.pi / 2, 0), bevel=0.06)
        for j in range(7):
            esfera("espiga", (-4.6 + j * 0.7, y + rng.uniform(-0.15, 0.15), zt + 0.85), 0.2, trigo, 6, 4)

    # celeiro vermelho de pilastras claras, telhado de telhas azul-ardósia e portão na frente
    bx_, by_, W, D = 2.6, -0.2, 4.4, 4.8
    top = E.corpo(P, bx_, by_, zt, W, D, 3.0)
    E.telhado_telhas("telhado", bx_, by_, top - 0.05, D, W, 1.9, P, eixo="y", beiral=0.4)
    E.porta(P, "-y", by_ - D / 2, bx_, zt + 0.05, l=1.9, a=2.1)
    E.janela(P, "-y", by_ - D / 2, bx_, top + 0.7, l=0.8, a=0.7, arco=False)
    E.janelas(P, "+x", bx_ + W / 2, by_ - D / 2 + 0.4, by_ + D / 2 - 0.4, 2, zt + 1.8)

    # silo de cúpula vermelha atrás do celeiro
    sx, sy = 3.4, 4.1
    coluna("silo_base", sx, sy, zt, 1.5, 0.4, P.pedra, 16, bevel=0.05)
    coluna("silo", sx, sy, zt + 0.4, 1.3, 5.6, P.remate, 16, bevel=0.03)
    for f in (0.3, 0.6):
        coluna("silo_anel", sx, sy, zt + 0.4 + 5.6 * f, 1.35, 0.14, P.pedra, 16, bevel=0)
    coluna("silo_faixa", sx, sy, zt + 4.6, 1.37, 0.5, P.parede, 16, bevel=0)
    esfera("silo_cupula", (sx, sy, zt + 6.0), 1.35, P.parede, 16, 8, meia=True)
    esfera("silo_pomo", (sx, sy, zt + 7.45), 0.22, P.ouro, 10, 6)

    # moinho: base de pedra, torre clara afinando, chapéu cônico vermelho e quatro pás com velas
    wx, wy = -2.9, 3.2
    coluna("moinho_base", wx, wy, zt, 1.45, 1.4, P.pedra, 12, bevel=0.06, raio2=1.3)
    coluna("moinho", wx, wy, zt + 1.4, 1.15, 4.3, P.remate, 12, bevel=0.03, raio2=0.85)
    bx("moinho_porta", wx, wy - 1.3, zt, 0.8, 0.2, 1.3, P.madeira, 0.03)
    cx("moinho_janela", (wx, wy - 0.98, zt + 3.4), (0.45, 0.12, 0.6), P.luz, 0.02)
    E.telhado_conico("moinho_teto", wx, wy, zt + 5.65, 1.25, 1.9, P, m=P.parede)
    pas_moinho(wx, wy - 1.05, zt + 5.3, 3.5, P.remate, P.madeira, P.ouro)

    # fardos de feno, árvore e flores
    for x, y, rz in ((0.8, -4.4, 0.3), (4.7, -3.7, -0.4)):
        cilindro("fardo", (x, y, zt + 0.6), 0.6, 1.2, trigo, 12, rot=(0, math.pi / 2, rz), bevel=0.08)
    E.arvore(P, -5.2, 0.5, zt, 1.4)
    return juntar("mapa_node_food")


# ================================================================ Ferro-Velho (aço)
def mapa_node_steel():
    rng = random.Random(21)
    B = materiais_base("#a3a5a8")
    zt = ilha_coleta(B, seed=21)
    ferro = mat("ferro", "#4a5058", 0.5, 0.6)
    ferrugem = mat("ferrugem", "#a8643c", 0.7, 0.3)
    amarelo = mat("amarelo", "#f2b51d", 0.5, 0.2)
    verm = mat("vermelho", "#d2453a", 0.5, 0.2)
    azul = mat("azul", "#3f7fc8", 0.5, 0.2)
    aco = mat("aco", "#d5e0ea", 0.25, 0.9)
    fogo = mat("fogo", "#ff8a2a", 0.5, emissao=3.0)

    # cubos de carro prensados, coloridos, com vincos escuros
    for x, y, z, m_, rz in ((-3.6, -2.4, 0, verm, 0.2), (-1.5, -2.9, 0, azul, -0.15), (-2.6, -2.6, 1.8, amarelo, 0.45),
                            (-4.6, -0.3, 0, B["grama"], 0.5)):
        bx("cubo", x, y, zt + z, 2.0, 2.0, 1.8, m_, 0.16, rz=rz, seg=2)
        for k in (0.35, 0.7):
            cx("vinco", (x, y, zt + z + 1.8 * k), (2.06, 2.06, 0.08), ferro, 0.0, rot=(0, 0, rz))
    # monte de sucata com engrenagem gigante encostada
    monte_sucata("sucata", -1.0, 2.6, zt, 2.6, 2.1, [ferrugem, ferro, aco], rng, pecas=12)
    ex, ey, ez = 0.3, 0.9, zt + 1.55
    cilindro("engrenagem", (ex, ey, ez), 1.3, 0.4, aco, 20, rot=(math.radians(70), 0, -0.5), bevel=0.04)
    for k in range(10):
        a = k / 10 * math.tau
        dx, dz = math.cos(a) * 1.45, math.sin(a) * 1.45
        c, s = math.cos(-0.5), math.sin(-0.5)
        cx("dente", (ex + dx * c, ey + dx * s, ez + dz * 0.94), (0.4, 0.4, 0.36), aco, 0.04, rot=(math.radians(70), 0, -0.5))
    coluna("engrenagem_cubo", ex, ey, ez - 0.2, 0.4, 0.5, ferro, 10, bevel=0.04)
    # pneus e tambores
    for k in range(2):
        pneu("pneu", (4.6, -3.0, zt + 0.3 + k * 0.58), ferro, R=0.78, r=0.3)
    tambor("tambor", 5.4, -1.2, zt, verm, ferro, r=0.55, h=1.5)
    tambor("tambor", 4.2, -1.0, zt, azul, ferro, r=0.55, h=1.5)
    # pilha de lingotes de aço brilhando
    for i in range(3):
        bx("lingote", 1.2, -3.4 - i * 0.95, zt, 2.4, 0.85, 0.6, aco, 0.12, seg=2)
    bx("lingote", 1.2, -4.35, zt + 0.6, 2.2, 0.85, 0.55, aco, 0.12, seg=2)
    # forno com a boca acesa e chaminé
    coluna("forno_base", 4.4, 1.6, zt, 1.4, 0.4, B["pedra"], 12, bevel=0.05)
    coluna("forno", 4.4, 1.6, zt + 0.4, 1.2, 2.2, ferrugem, 12, bevel=0.06, raio2=1.0)
    coluna("chamine", 4.4, 1.6, zt + 2.6, 0.4, 2.8, ferro, 10, bevel=0.03)
    coluna("chamine_boca", 4.4, 1.6, zt + 5.3, 0.55, 0.3, ferro, 10, bevel=0.03)
    cx("forno_boca", (4.4, 0.45, zt + 1.1), (1.1, 0.2, 0.8), fogo, 0.04)
    # guindaste amarelo com o ímã por cima da sucata
    gx, gy = 2.6, 5.0
    bx("guindaste_base", gx, gy, zt, 2.0, 2.0, 0.8, ferro, 0.08)
    bx("guindaste_torre", gx, gy, zt + 0.8, 1.1, 1.1, 7.4, amarelo, 0.06)
    for k in range(4):
        z = zt + 1.6 + k * 1.7
        cx("guindaste_x", (gx, gy - 0.58, z), (0.1, 0.06, 1.9), ferro, 0, rot=(0, 0.55, 0))
    d = (-0.84, -0.54)
    top = (gx, gy, zt + 8.4)
    ponta = (gx + d[0] * 6.0, gy + d[1] * 6.0, zt + 8.6)
    viga("lanca", (gx - d[0] * 1.2, gy - d[1] * 1.2, zt + 8.3), ponta, 0.6, amarelo, 0.06)
    bx("contrapeso", gx - d[0] * 1.3, gy - d[1] * 1.3, zt + 7.8, 1.3, 1.3, 0.9, ferro, 0.08, rz=math.atan2(d[1], d[0]))
    mx, my = gx + d[0] * 5.4, gy + d[1] * 5.4
    caixa("cabo", (mx, my, zt + 7.0), (0.08, 0.08, 3.2), ferro, 0)
    coluna("ima", mx, my, zt + 5.0, 0.95, 0.45, ferro, 14, bevel=0.06)
    cx("guindaste_cabine", (gx + 0.9, gy, zt + 1.4), (1.0, 1.3, 1.2), amarelo, 0.08)
    return juntar("mapa_node_steel")


# ================================================================ Campo de Petróleo
def mapa_node_oil():
    B = materiais_base("#5b4a3c")
    zt = ilha_coleta(B, seed=31)
    ferro = mat("ferro", "#3d4249", 0.5, 0.6)
    verm = mat("vermelho", "#d23a2e", 0.5, 0.2)
    branco = mat("branco", "#f4f0e6", 0.5)
    oleo = mat("oleo", "#15110e", 0.08, 0.2)
    fogo = mat("fogo", "#ff8a2a", 0.5, emissao=3.0)
    amarelo = mat("amarelo", "#f0b429", 0.5, 0.2)

    # torre de perfuração vermelha com plataformas brancas e luz vermelha na ponta
    dx, dy, H = -3.0, 2.6, 10.5
    def canto(sx, sy, h):
        k = 1.7 - 1.35 * h / H
        return (dx + sx * k, dy + sy * k, zt + h)
    for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        viga("perna", canto(sx, sy, 0), canto(sx, sy, H), 0.3, verm, 0.03)
    for h0, h1 in ((0.3, 3.4), (3.4, 7.0), (7.0, 10.2)):
        for (ax, ay), (bx2, by2) in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((-1, -1), (-1, 1))):
            viga("travessa", canto(ax, ay, h0), canto(bx2, by2, h1), 0.12, verm)
            viga("travessa", canto(bx2, by2, h0), canto(ax, ay, h1), 0.12, verm)
    for h in (3.4, 7.0):
        s = 2 * (1.7 - 1.35 * h / H) + 0.5
        bx("plataforma", dx, dy, zt + h - 0.15, s, s, 0.3, branco, 0.08)
    bx("coroa", dx, dy, zt + H, 1.3, 1.3, 0.9, verm, 0.08)
    esfera("luz_alto", (dx, dy, zt + H + 1.2), 0.3, fogo, 10, 6)
    # cavalo-mecânico (bomba) na frente
    rx, ry = cavalo_mecanico(-0.4, -2.4, zt, 0.95, 0.15, ferro, verm, branco, oleo)
    # tanque branco de faixa vermelha, teto baixo e corrimão
    tx, ty = 3.6, 2.4
    coluna("tanque_base", tx, ty, zt, 2.15, 0.25, B["pedra"], 20, bevel=0.04)
    coluna("tanque", tx, ty, zt + 0.25, 2.0, 3.4, branco, 20, bevel=0.05)
    coluna("tanque_faixa", tx, ty, zt + 2.0, 2.04, 0.6, verm, 20, bevel=0)
    coluna("tanque_teto", tx, ty, zt + 3.65, 2.06, 0.6, branco, 20, bevel=0.03, raio2=0.6)
    for i in range(12):
        a = i / 12 * math.tau
        coluna("corrimao", tx + math.cos(a) * 1.9, ty + math.sin(a) * 1.9, zt + 3.65, 0.04, 0.45, ferro, 4, bevel=0)
    for i in range(6):
        a = -math.pi / 2 - 0.6 + i * 0.3
        cx("degrau", (tx + math.cos(a) * 2.12, ty + math.sin(a) * 2.12, zt + 0.6 + i * 0.5), (0.2, 0.6, 0.07), ferro, 0,
           rot=(0, 0, a))
    tubo("cano", (rx, ry, zt + 0.6), (tx - 1.4, ty - 1.4, zt + 0.6), 0.14, ferro, 8)
    # queimador com a chama acesa
    coluna("queimador", 5.0, -2.0, zt, 0.25, 5.6, ferro, 8, bevel=0)
    coluna("chama", 5.0, -2.0, zt + 5.6, 0.45, 1.3, fogo, 7, bevel=0, raio2=0.04)
    # poça de óleo e tambores
    coluna("poca", -1.8, -4.4, zt - 0.02, 1.5, 0.08, oleo, 16, bevel=0.02)
    for x, y, m_ in ((-4.6, -1.6, verm), (-5.2, -0.1, amarelo), (-3.8, -2.9, verm)):
        tambor("tambor", x, y, zt, m_, ferro, r=0.55, h=1.5)
    tambor("tambor", -4.0, 1.2, zt, amarelo, ferro, deitado=0.7, r=0.5, h=1.4)
    return juntar("mapa_node_oil")


# ================================================================ Mina de Ouro
def mapa_node_gold():
    rng = random.Random(41)
    B = materiais_base("#e3c06a")
    zt = ilha_coleta(B, seed=41)
    rocha_m = mat("rocha", "#b08a64", 0.9)
    madeira = mat("madeira", "#7a5230", 0.85)
    escuro = mat("escuro", "#1a1410", 0.9)
    ferro = mat("ferro", "#5a6068", 0.5, 0.6)
    luz = mat("lanterna", "#ffd27a", 0.4, emissao=1.5)
    ouro = B["ouro"]

    # morro arredondado com tufos de grama no alto e veios de ouro na encosta
    for (x, y, r, sz) in ((-0.8, 3.4, 4.5, 0.85), (3.4, 2.6, 3.2, 0.8), (-4.4, 1.8, 2.8, 0.85)):
        esfera("morro", (x, y, zt - 0.4), r, rocha_m, 20, 12).scale = (1, 1, sz)
    esfera("morro_grama", (-1.2, 4.0, zt + 3.25), 1.9, B["grama"], 14, 8).scale = (1, 1, 0.5)
    esfera("morro_grama", (3.4, 2.9, zt + 2.0), 1.3, B["grama"], 12, 8).scale = (1, 1, 0.5)
    hc = Vector((-0.8, 3.4, zt - 0.4))
    for d in ((-0.55, -0.67, 0.45), (0.5, -0.6, 0.55), (-0.15, -0.5, 0.75), (0.8, -0.52, 0.28), (-0.85, -0.3, 0.4)):
        v = Vector(d).normalized()
        p = hc + Vector((v.x * 4.5, v.y * 4.5, v.z * 4.5 * 0.85))
        rocha("veio", tuple(p), (0.45, 0.4, 0.35), ouro, rng)
    # boca da mina escorada com lanterna
    bx("boca", -0.6, -0.4, zt, 2.4, 1.2, 2.6, escuro, 0.1)
    for sx in (-1.85, 0.65):
        bx("esteio", sx, -1.0, zt, 0.5, 0.5, 3.1, madeira, 0.06)
    bx("verga", -0.6, -1.0, zt + 3.0, 3.7, 0.6, 0.55, madeira, 0.06)
    caixa("lanterna", (-0.6, -1.4, zt + 2.6), (0.4, 0.4, 0.5), luz, 0.04)
    # trilhos com dormentes e o vagonete cheio de pepitas
    for sx in (-0.5, 0.5):
        caixa("trilho", (-0.6 + sx, -3.8, zt + 0.12), (0.12, 5.2, 0.12), ferro, 0)
    for i in range(7):
        caixa("dormente", (-0.6, -1.6 - i * 0.75, zt + 0.04), (1.6, 0.3, 0.1), madeira, 0.02)
    vagonete("vagonete", -0.6, -3.6, zt + 0.1, 0.0, ferro, ouro, rng)
    # monte de ouro e picareta encostada
    rocha("monte_ouro", (3.2, -3.0, zt + 0.2), (1.1, 1.0, 0.75), ouro, rng)
    for _ in range(6):
        rocha("pepita", (3.2 + rng.uniform(-1.3, 1.3), -3.0 + rng.uniform(-1.2, 1.2), zt + 0.1), (0.22, 0.2, 0.16), ouro, rng)
    ferramenta("picareta", 4.6, -1.6, zt, 2.4, 0.35, madeira, ferro)
    ferramenta("pa", 1.6, -1.4, zt, 0.6, 0.3, madeira, ferro, tipo="pa")
    return juntar("mapa_node_gold")


# ================================================================ Jazida de Diamantes (gemas)
def mapa_node_gems():
    rng = random.Random(51)
    B = materiais_base("#66739a")
    zt = ilha_coleta(B, seed=51)
    basalto = mat("basalto", "#4d4a63", 0.85)
    azul = mat("cristal", "#3fc8ff", 0.12, 0.1)
    roxo = mat("cristal_roxo", "#b15cff", 0.12, 0.1)
    brilho = mat("diamante", "#7fe3ff", 0.1, 0.0, emissao=0.8)
    madeira = mat("madeira", "#6a4a2a", 0.85)
    lona = mat("lona", "#efe3c2", 0.9)

    # rocha escura arredondada de onde brotam os cristais
    for (x, y, r, sz) in ((0, 0.6, 2.9, 0.9), (2.4, -0.4, 1.9, 0.85), (-2.4, 1.4, 1.8, 0.85)):
        esfera("rocha", (x, y, zt - 0.5), r, basalto, 18, 10).scale = (1, 1, sz)
    drusa("cristal", 0, 0.6, zt + 1.2, 1.5, azul, rng, n=5)
    drusa("cristal", -2.0, 1.6, zt + 0.6, 0.95, roxo, rng, n=4)
    drusa("cristal", 2.0, -0.4, zt + 0.6, 0.85, azul, rng, n=3)
    drusa("cristal", 1.0, 2.4, zt + 0.5, 0.7, roxo, rng, n=3)
    # diamante gigante flutuando no alto (octaedro aceso)
    r, cz = 1.0, zt + 7.0
    vs = [(r, 0, 0), (-r, 0, 0), (0, r, 0), (0, -r, 0), (0, 0, r * 1.25), (0, 0, -r * 1.25)]
    fs = [(0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)]
    malha("diamante", vs, fs, brilho, pos=(0, 0.6, cz), rz=0.4, bevel=0)
    # vagonete de gemas nos trilhos
    for sx in (-0.45, 0.45):
        caixa("trilho", (4.0 + sx, -2.2, zt + 0.1), (0.1, 4.4, 0.1), basalto, 0)
    prisma("vagao", [(-0.7, 0), (0.7, 0), (0.85, 0.85), (-0.85, 0.85)], -0.85, 0.85, madeira, (4.0, -2.8, zt + 0.25), bevel=0.05)
    for k, m_ in enumerate((azul, roxo, azul)):
        cristal("gema", (4.0 - 0.35 + k * 0.35, -2.8 + rng.uniform(-0.3, 0.3), zt + 1.0), 0.8, 0.18, 0.3, k * 2.0, m_)
    # barraca de garimpo e lampião
    montar_tenda(lona, madeira, -4.2, -2.4, zt, 0.5)
    lampiao("lampiao", 1.6, -4.4, zt, 2.4, madeira, brilho, basalto, lado=(0, -1))
    return juntar("mapa_node_gems")


def montar_tenda(lona, madeira, x, y, z, rz):
    """Barraquinha de lona clara (duas águas até o chão) com a entrada para -Y."""
    w, c, a = 1.3, 1.6, 1.9
    vs = [(-w, -c, 0), (w, -c, 0), (0, -c, a), (-w, c, 0), (w, c, 0), (0, c, a)]
    fs = [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (3, 0, 2, 5)]
    malha("tenda", vs, fs, lona, pos=(x, y, z), rz=rz, bevel=0.05)
    c_, s_ = math.cos(rz), math.sin(rz)
    for yy in (-c - 0.05, c + 0.05):
        coluna("tenda_vara", x - yy * s_, y + yy * c_, z, 0.06, a + 0.3, madeira, 6, bevel=0)


MODELOS = {
    "mapa_node_food": mapa_node_food,
    "mapa_node_steel": mapa_node_steel,
    "mapa_node_oil": mapa_node_oil,
    "mapa_node_gold": mapa_node_gold,
    "mapa_node_gems": mapa_node_gems,
}
