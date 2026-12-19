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


def telhado_perfil(nome, x, y, z0, perfil, comp, m_telha, m_oitao, esp=0.2, beiral=0.25, ext=0.22):
    """Telhado com oitão: perfil (x, z) do beiral esquerdo ao direito passando pela cumeeira (ao longo de Y)."""
    prisma(nome + "_oitao", perfil, -comp / 2, comp / 2, m_oitao, (x, y, z0), bevel=0.03)
    for (ax, az), (bx, bz) in zip(perfil, perfil[1:]):
        dx, dz = bx - ax, bz - az
        L = math.hypot(dx, dz)
        a = math.atan2(dz, dx)
        nx, nz = -dz / L, dx / L
        cx, cz = (ax + bx) / 2 + nx * esp / 2, (az + bz) / 2 + nz * esp / 2
        caixa(nome, (x + cx, y, z0 + cz), (L + ext, comp + beiral * 2, esp), m_telha, 0.04, rot=(0, -a, 0))


def cerca(nome, x0, y0, x1, y1, z0, m, passo=1.0, alt=0.8, falha=()):
    """Cerca de tábuas: mourões a cada `passo` e duas travessas (os vãos listados em `falha` ficam sem travessa)."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    n = max(1, round(L / passo))
    rz = math.atan2(dy, dx)
    for i in range(n + 1):
        f = i / n
        bloco(nome, x0 + dx * f, y0 + dy * f, z0, 0.16, 0.16, alt, m, 0.03, rz=rz)
    for i in range(n):
        if i in falha:
            continue
        f = (i + 0.5) / n
        for h in (alt * 0.42, alt * 0.82):
            caixa(nome, (x0 + dx * f, y0 + dy * f, z0 + h), (L / n, 0.07, 0.12), m, 0.0, rot=(0, 0, rz))


# ---------------------------------------------------------------- terreno natural
def solido(nome, aneis, m, bevel=0.04):
    """Sólido feito de anéis de pontos (x, y, z), todos com o mesmo número de pontos, tampado nas pontas."""
    n = len(aneis[0])
    vs = [p for a in aneis for p in a]
    k = len(aneis)
    fs = [tuple(range(n))[::-1], tuple(range((k - 1) * n, k * n))]
    for j in range(k - 1):
        for i in range(n):
            i2 = (i + 1) % n
            fs.append((j * n + i, j * n + i2, (j + 1) * n + i2, (j + 1) * n + i))
    o = malha(nome, vs, fs, m, bevel=bevel)
    _normais(o)
    return o


def contorno(n, raio, rng, var=0.05):
    """Raios de um contorno irregular (suavizado) com n pontos."""
    rs = [raio * (1 + rng.uniform(-var, var)) for _ in range(n)]
    return [(rs[i - 1] + 2 * rs[i] + rs[(i + 1) % n]) / 4 for i in range(n)]


def anel(cx, cy, z, rs, enc=0.0, esc=1.0):
    n = len(rs)
    return [(cx + math.cos(i / n * math.tau) * (r * esc - enc), cy + math.sin(i / n * math.tau) * (r * esc - enc), z)
            for i, r in enumerate(rs)]


def raio_em(rs, ang):
    """Raio do contorno no ângulo ang (radianos), interpolado."""
    n = len(rs)
    t = (ang % math.tau) / math.tau * n
    i = int(t) % n
    f = t - int(t)
    return rs[i] * (1 - f) + rs[(i + 1) % n] * f


def mancha(nome, x, y, z, raio, m, rng, alt=0.05, n=12, var=0.18, esc=(1.0, 1.0), bevel=0.02):
    """Mancha achatada de contorno irregular (terra batida, poça, cascalho) apoiada em z."""
    rs = contorno(n, raio, rng, var)
    base = [(x + (px - x) * esc[0], y + (py - y) * esc[1], pz) for px, py, pz in anel(x, y, z, rs)]
    topo = [(x + (px - x) * esc[0], y + (py - y) * esc[1], pz) for px, py, pz in anel(x, y, z + alt, rs, enc=min(0.06, alt))]
    return solido(nome, [base, topo], m, bevel)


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


def arbusto(nome, x, y, z, s, m, rng):
    """Moita de três bolas facetadas."""
    rocha(nome, (x, y, z + s * 0.5), (s * 0.8, s * 0.8, s * 0.7), m, rng, irregular=0.12)
    for _ in range(2):
        a = rng.uniform(0, math.tau)
        rocha(nome, (x + math.cos(a) * s * 0.6, y + math.sin(a) * s * 0.6, z + s * 0.32),
              (s * 0.55, s * 0.55, s * 0.48), m, rng, irregular=0.12)


def arvore(nome, x, y, z, h, m_tronco, m_folha, rng):
    coluna(nome + "_tronco", x, y, z, 0.2, h * 0.55, m_tronco, 7, bevel=0, raio2=0.13)
    rocha(nome + "_copa", (x, y, z + h * 0.62), (h * 0.3, h * 0.3, h * 0.27), m_folha, rng, irregular=0.12)
    rocha(nome + "_copa", (x + h * 0.12, y - h * 0.08, z + h * 0.86), (h * 0.22, h * 0.22, h * 0.2), m_folha, rng, irregular=0.12)
    rocha(nome + "_copa", (x - h * 0.16, y + h * 0.06, z + h * 0.5), (h * 0.2, h * 0.2, h * 0.18), m_folha, rng, irregular=0.12)


def ilha(m_terra, m_grama, rng, raio=7.4, alt=0.5, n=26):
    """Ilhota de terreno: barranco de terra com tampo de grama que passa um pouco da borda.
    Devolve (z do topo da grama, raios do contorno)."""
    rs = contorno(n, raio, rng, 0.04)
    solido("ilha_terra", [anel(0, 0, 0, rs), anel(0, 0, alt * 0.6, rs, enc=0.25), anel(0, 0, alt, rs, enc=0.5)], m_terra, 0.06)
    zt = alt + 0.16
    solido("ilha_grama", [anel(0, 0, alt - 0.1, rs, enc=0.3), anel(0, 0, zt, rs, enc=0.46)], m_grama, 0.06)
    return zt, rs


def borda(rs, zt, m_pedra, m_folha, rng, pedras=(), arbustos=()):
    """Pedras meio enterradas no barranco e moitas na beira da grama, nos ângulos (graus) pedidos."""
    for a in pedras:
        r = math.radians(a)
        d = raio_em(rs, r) - 0.35
        s = rng.uniform(0.45, 0.8)
        rocha("pedra_borda", (math.cos(r) * d, math.sin(r) * d, zt * 0.45), (s * 1.2, s, s * 0.8), m_pedra, rng)
        if rng.random() < 0.6:
            d2 = d - 0.5
            r2 = r + rng.uniform(-0.12, 0.12)
            rocha("pedra_borda", (math.cos(r2) * d2, math.sin(r2) * d2, zt + 0.05), (s * 0.5, s * 0.45, s * 0.35), m_pedra, rng)
    for a in arbustos:
        r = math.radians(a)
        d = raio_em(rs, r) - 1.05
        arbusto("moita", math.cos(r) * d, math.sin(r) * d, zt - 0.05, rng.uniform(0.6, 0.9), m_folha, rng)


def tufos(rs, zt, m, rng, n=10, rmin=2.0, livre=None):
    """Tufinhos de capim espalhados (onde livre(x, y) for verdadeiro)."""
    k = 0
    tent = 0
    while k < n and tent < 200:
        tent += 1
        a = rng.uniform(0, math.tau)
        d = rng.uniform(rmin, raio_em(rs, a) - 1.0)
        x, y = math.cos(a) * d, math.sin(a) * d
        if livre and not livre(x, y):
            continue
        for j in range(3):
            caixa("tufo", (x + (j - 1) * 0.12, y + rng.uniform(-0.08, 0.08), zt + 0.12), (0.08, 0.08, 0.3 + 0.1 * (j % 2)), m, 0,
                  rot=(rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), rng.uniform(0, 3)))
        k += 1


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


def caixote(nome, x, y, z, s, m, m_ripa, rz=0.0):
    """Caixote de madeira com ripas em X nas faces."""
    bloco(nome, x, y, z, s, s, s, m, 0.04, rz=rz)
    c, si = math.cos(rz), math.sin(rz)
    for nx, ny in ((0, -1), (0, 1), (-1, 0), (1, 0)):
        ox, oy = (nx * c - ny * si) * (s / 2 + 0.02), (nx * si + ny * c) * (s / 2 + 0.02)
        rr = rz + (0 if ny else math.pi / 2)
        caixa(nome + "_ripa", (x + ox, y + oy, z + s / 2), (s * 1.3, 0.04, 0.1), m_ripa, 0, rot=(0, math.radians(45), rr))
        caixa(nome + "_ripa", (x + ox, y + oy, z + s / 2), (s * 1.3, 0.04, 0.1), m_ripa, 0, rot=(0, math.radians(-45), rr))


# ================================================================ Fazenda Abandonada (comida)
def mapa_node_food():
    rng = random.Random(11)
    grama = mat("grama", "#7cb04a", 0.95)
    terra = mat("terra", "#8c6440", 1.0)
    pedra = mat("pedra", "#8f9196", 0.9)
    trigo = mat("trigo", "#e6c24e", 0.85)
    madeira = mat("madeira", "#7a5232", 0.85)
    verm = mat("celeiro", "#b33a2b", 0.8)
    branco = mat("branco", "#ece6d6", 0.6)
    folha = mat("folha", "#4c8a33", 0.9)

    zt, rs = ilha(terra, grama, rng)

    # ---- trigal (frente, à esquerda): canteiro de terra com fileiras de trigo ao longo de Y
    fx0, fx1, fy0, fy1 = -4.7, -0.7, -3.9, 1.3
    bloco("canteiro", (fx0 + fx1) / 2, (fy0 + fy1) / 2, zt - 0.05, fx1 - fx0 + 0.3, fy1 - fy0 + 0.3, 0.14, terra, 0.04)
    for i in range(5):
        x = fx0 + 0.4 + i * 0.8
        colhido = i == 3  # uma fileira já colhida (só a palha baixa)
        h = 0.22 if colhido else 0.72 + 0.06 * (i % 2)
        bloco("trigo", x, (fy0 + fy1) / 2, zt + 0.05, 0.6, fy1 - fy0 - 0.2, h, trigo, 0.12)
        if not colhido:
            # espigas soltas por cima para quebrar a silhueta
            for j in range(6):
                yy = fy0 + 0.45 + j * 0.86 + rng.uniform(-0.1, 0.1)
                caixa("espiga", (x + rng.uniform(-0.12, 0.12), yy, zt + 0.05 + h + 0.08), (0.36, 0.5, 0.22), trigo, 0,
                      rot=(0, 0, rng.uniform(-0.4, 0.4)))
    # meda pequena na fileira colhida
    coluna("meda", fx0 + 0.4 + 3 * 0.8, fy0 + 1.2, zt + 0.2, 0.42, 0.7, trigo, 8, bevel=0.03, raio2=0.1)
    # espantalho no meio do trigal
    sx, sy = fx0 + 0.4 + 1.5 * 0.8 + 0.4, -1.0
    bloco("esp_poste", sx, sy, zt, 0.14, 0.14, 2.4, madeira, 0.02)
    caixa("esp_braco", (sx, sy, zt + 1.85), (1.7, 0.12, 0.12), madeira, 0.02)
    caixa("esp_camisa", (sx, sy, zt + 1.6), (0.75, 0.42, 0.75), verm, 0.08)
    caixa("esp_mangas", (sx, sy, zt + 1.85), (1.4, 0.3, 0.3), verm, 0.06)
    for s in (-1, 1):
        caixa("esp_mao", (sx + s * 0.85, sy, zt + 1.78), (0.18, 0.16, 0.3), trigo, 0.03, rot=(0, s * 0.4, 0))
    caixa("esp_palha", (sx, sy, zt + 1.12), (0.5, 0.3, 0.3), trigo, 0.06)
    esfera("esp_cabeca", (sx, sy, zt + 2.27), 0.27, trigo, 8, 6)
    coluna("esp_aba", sx, sy, zt + 2.42, 0.5, 0.06, madeira, 10, bevel=0)
    coluna("esp_chapeu", sx, sy, zt + 2.46, 0.27, 0.3, madeira, 8, bevel=0.02, raio2=0.2)
    # cerca em volta do trigal (frente e esquerda), com um trecho quebrado
    cerca("cerca", fx0 - 0.3, fy0 - 0.35, fx1 + 0.4, fy0 - 0.35, zt, madeira, falha=(2,))
    cerca("cerca", fx0 - 0.3, fy0 - 0.35, fx0 - 0.3, fy1 + 0.3, zt, madeira)
    caixa("tabua_caida", (fx0 + 2.6, fy0 - 0.75, zt + 0.05), (1.0, 0.1, 0.12), madeira, 0, rot=(0, 0, 0.5))

    # ---- terra arada (frente, à direita): sulcos ao longo de Y com brotos
    ax0, ax1, ay0, ay1 = 0.4, 4.6, -4.5, -1.5
    bloco("arado", (ax0 + ax1) / 2, (ay0 + ay1) / 2, zt - 0.06, ax1 - ax0, ay1 - ay0, 0.12, terra, 0.05)
    for i in range(6):
        x = ax0 + 0.36 + i * 0.7
        prisma("sulco", [(-0.3, 0), (0.3, 0), (0.12, 0.26), (-0.12, 0.26)], ay0 + 0.15, ay1 - 0.15, terra, (x, 0, zt + 0.06), bevel=0.0)
        if i % 2 == 0:
            for j in range(4):
                caixa("broto", (x, ay0 + 0.5 + j * 0.7, zt + 0.42), (0.18, 0.18, 0.22), folha, 0.03, rot=(0, 0, 0.7))
    # arado de mão abandonado no canto
    viga("arado_cabo", (ax1 - 0.2, ay0 + 0.4, zt + 0.15), (ax1 + 0.6, ay0 + 1.4, zt + 0.9), 0.1, madeira)
    caixa("arado_lamina", (ax1 - 0.25, ay0 + 0.35, zt + 0.15), (0.4, 0.12, 0.3), pedra, 0.02, rot=(0, 0, 0.9))

    # ---- celeiro vermelho (fundo, à direita), oitão e portão virados para a frente
    bx, by, W, D, H = 3.1, 2.4, 3.6, 4.2, 2.3
    fy = by - D / 2
    bloco("alicerce", bx, by, zt - 0.05, W + 0.25, D + 0.25, 0.3, pedra, 0.04)
    bloco("celeiro", bx, by, zt + 0.25, W, D, H - 0.25, verm, 0.04)
    for qx in (-1, 1):
        for qy in (-1, 1):
            bloco("quina", bx + qx * W / 2, by + qy * D / 2, zt + 0.25, 0.22, 0.22, H - 0.25, branco, 0.03)
    w2 = W / 2
    perfil = [(-w2, 0), (-w2 * 0.74, 1.05), (0, 1.85), (w2 * 0.74, 1.05), (w2, 0)]
    telhado_perfil("telhado", bx, by, zt + H, perfil, D, pedra, verm, beiral=0.25)
    # tábuas faltando no telhado (abandonado): buracos escuros
    a_up = math.atan2(1.85 - 1.05, w2 * 0.74)
    nxu, nzu = -math.sin(a_up), math.cos(a_up)
    caixa("buraco", (bx - w2 * 0.37 + nxu * 0.21, by + 0.7, zt + H + 1.45 + nzu * 0.21), (0.6, 0.9, 0.03), madeira, 0, rot=(0, -a_up, 0))
    for yy in (fy - 0.05, by + D / 2 + 0.05):
        for (a0, b0), (a1, b1) in zip(perfil, perfil[1:]):
            L = math.hypot(a1 - a0, b1 - b0)
            a = math.atan2(b1 - b0, a1 - a0)
            caixa("arremate", (bx + (a0 + a1) / 2, yy, zt + H + (b0 + b1) / 2 - 0.04), (L + 0.08, 0.08, 0.16), branco, 0, rot=(0, -a, 0))
    pz = zt + 0.25
    caixa("batente", (bx, fy - 0.04, pz + 1.0), (2.0, 0.08, 2.0), branco, 0.02)
    for s in (-1, 1):
        cx = bx + s * 0.45
        caixa("folha_porta", (cx, fy - 0.1, pz + 0.95), (0.84, 0.08, 1.8), verm, 0.02)
        a = math.atan2(1.7, 0.75)
        for t in (-1, 1):
            caixa("x_porta", (cx, fy - 0.15, pz + 0.95), (1.85, 0.04, 0.1), branco, 0, rot=(0, t * a, 0))
    caixa("palheiro", (bx, fy - 0.05, zt + H + 0.6), (0.8, 0.08, 0.7), madeira, 0.02)
    caixa("palheiro_aro", (bx, fy - 0.03, zt + H + 0.6), (1.0, 0.06, 0.9), branco, 0.02)
    caixa("feno_saindo", (bx, fy - 0.12, zt + H + 0.4), (0.7, 0.3, 0.3), trigo, 0.08)
    for yy in (by - 1.0, by + 1.0):
        caixa("janela_aro", (bx + w2 + 0.03, yy, zt + 1.5), (0.06, 0.8, 0.75), branco, 0.02)
        caixa("janela", (bx + w2 + 0.06, yy, zt + 1.5), (0.05, 0.6, 0.55), madeira, 0)
    # pátio de terra batida na frente do celeiro
    mancha("patio", bx - 0.4, fy - 0.9, zt - 0.03, 1.3, terra, rng, alt=0.06, esc=(1.4, 0.7))

    # ---- silo (atrás, à esquerda do celeiro)
    sx, sy, r, h = 0.3, 4.3, 0.95, 5.4
    coluna("silo_base", sx, sy, zt - 0.05, r + 0.15, 0.35, pedra, 14)
    coluna("silo", sx, sy, zt + 0.3, r, h, branco, 14, bevel=0)
    for f in (0.25, 0.5, 0.75):
        coluna("silo_anel", sx, sy, zt + 0.3 + h * f, r + 0.04, 0.12, pedra, 14, bevel=0)
    coluna("silo_faixa", sx, sy, zt + 0.3 + h - 0.6, r + 0.05, 0.4, verm, 14, bevel=0)
    esfera("silo_cupula", (sx, sy, zt + 0.3 + h), r + 0.03, verm, 14, 8, meia=True)
    coluna("silo_respiro", sx, sy, zt + 0.3 + h + r - 0.1, 0.18, 0.3, pedra, 8, bevel=0)
    ly = sy - r - 0.06
    for s in (-1, 1):
        caixa("escada", (sx + s * 0.2, ly, zt + 0.3 + h / 2), (0.06, 0.06, h), madeira, 0)
    for i in range(int(h / 0.55)):
        caixa("degrau", (sx, ly, zt + 0.7 + i * 0.55), (0.4, 0.05, 0.05), madeira, 0)
    tubo("duto", (sx + 0.6, sy - 0.6, zt + h - 0.2), (bx - w2 + 0.1, by + 0.8, zt + H + 1.0), 0.14, pedra, 8)

    # ---- fardos redondos de feno e carroça
    for (x, y, z, rz) in ((-1.3, 2.2, 0, 0.3), (-0.2, 2.6, 0, 0.1), (-0.75, 2.4, 0.95, 0.2)):
        cilindro("fardo", (x, y, zt + z + 0.52), 0.52, 0.9, trigo, 12, rot=(0, math.radians(90), rz), bevel=0.06)
    caixa("fardo_quadrado", (-2.5, 2.9, zt + 0.3), (1.0, 0.6, 0.55), trigo, 0.06, rot=(0, 0, 0.4))
    caixa("fardo_quadrado", (-2.4, 2.85, zt + 0.82), (0.9, 0.55, 0.5), trigo, 0.06, rot=(0, 0, 0.2))
    cx, cy = 5.4, -0.4
    bloco("carroca", cx, cy, zt + 0.45, 0.9, 1.5, 0.4, madeira, 0.03)
    bloco("carroca_feno", cx, cy, zt + 0.85, 0.8, 1.35, 0.4, trigo, 0.12)
    for s in (-1, 1):
        cilindro("roda", (cx + s * 0.5, cy + 0.15, zt + 0.42), 0.42, 0.08, madeira, 10, rot=(0, math.radians(90), 0), bevel=0)
        viga("timao", (cx + s * 0.25, cy - 0.7, zt + 0.55), (cx + s * 0.25, cy - 1.7, zt + 0.12), 0.08, madeira)
    # cocho de água
    bloco("cocho", 5.2, 1.4 + 0.2, zt, 0.6, 1.3, 0.4, madeira, 0.03)

    # ---- árvore, pedras e moitas
    arvore("arvore", -3.6, 4.3, zt, 4.2, madeira, folha, rng)
    arvore("arvore", -5.6, 1.9, zt, 3.0, madeira, folha, rng)
    borda(rs, zt, pedra, folha, rng, pedras=(15, 70, 135, 200, 250, 300, 335), arbustos=(40, 100, 165, 228, 285))
    tufos(rs, zt, grama, rng, 10, livre=lambda x, y: not (-5.2 < x < 5 and -4.8 < y < 4.8 and (x < -0.2 or y < -1.2)))
    return juntar("mapa_node_food")



# ================================================================ Ferro-Velho (aço)
def viga_i(nome, x, y, z, comp, rz, m, h=0.42, w=0.34):
    """Perfil I deitado (comprimento ao longo de X antes de girar rz), apoiado em z."""
    caixa(nome, (x, y, z + 0.04), (comp, w, 0.08), m, 0.0, rot=(0, 0, rz))
    caixa(nome, (x, y, z + h - 0.04), (comp, w, 0.08), m, 0.0, rot=(0, 0, rz))
    caixa(nome, (x, y, z + h / 2), (comp, 0.08, h - 0.1), m, 0.0, rot=(0, 0, rz))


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


def mapa_node_steel():
    rng = random.Random(23)
    grama = mat("grama", "#7aac4a", 0.95)
    terra = mat("terra", "#857058", 1.0)
    pedra = mat("pedra", "#8b8d92", 0.9)
    ferrugem = mat("ferrugem", "#9c5630", 0.85, 0.3)
    aco = mat("aco", "#6c737b", 0.55, 0.35)
    amarelo = mat("amarelo", "#e8b21e", 0.55, 0.2)
    escuro = mat("escuro", "#2e2e30", 0.8)
    folha = mat("folha", "#4c8a33", 0.9)

    zt, rs = ilha(terra, grama, rng)
    # pátio de cascalho cobrindo quase toda a ilha
    mancha("patio", 0.2, 0.0, zt - 0.04, 5.4, terra, rng, alt=0.08, n=16, var=0.1)
    for _ in range(14):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(1.0, 5.0)
        rocha("cascalho", (math.cos(a) * d, math.sin(a) * d, zt + 0.04), (0.16, 0.14, 0.08), pedra, rng)

    # ---- montes de sucata
    monte_sucata("sucata", -1.8, 0.1, zt, 2.6, 2.1, [ferrugem, aco, ferrugem, escuro], rng, 30)
    monte_sucata("sucata2", 2.2, -2.9, zt, 1.6, 1.3, [aco, ferrugem, aco], rng, 10)

    # ---- guindaste de esteira com eletroímã (fundo, à direita)
    gx, gy = 3.5, 2.7
    alvo = Vector((-1.6, 0.0))
    d = (alvo - Vector((gx, gy))).normalized()
    ang = math.atan2(d.y, d.x)
    lado = Vector((-d.y, d.x))
    for s in (-1, 1):
        p = Vector((gx, gy)) + lado * s * 0.85
        bloco("esteira", p.x, p.y, zt, 3.0, 0.62, 0.62, escuro, 0.22, rz=ang)
        for k in range(4):
            q = p + d * (-1.05 + k * 0.7) + lado * s * 0.33
            cilindro("roda", (q.x, q.y, zt + 0.31), 0.2, 0.06, aco, 8, rot=(math.radians(90), 0, ang), bevel=0)
    bloco("chassi", gx, gy, zt + 0.35, 1.6, 1.4, 0.35, escuro, 0.04, rz=ang)
    coluna("giro", gx, gy, zt + 0.7, 0.75, 0.2, aco, 14, bevel=0)
    zc = zt + 0.9
    bloco("plataforma", gx, gy, zc, 2.6, 1.7, 0.3, amarelo, 0.06, rz=ang)
    cab = Vector((gx, gy)) + d * 0.55 + lado * 0.45
    bloco("cabine", cab.x, cab.y, zc + 0.3, 1.1, 0.75, 1.25, amarelo, 0.06, rz=ang)
    jan = cab + d * 0.56
    caixa("vidro", (jan.x, jan.y, zc + 1.15), (0.05, 0.6, 0.5), escuro, 0, rot=(0, 0, ang))
    caixa("vidro", (cab.x + lado.x * 0.38, cab.y + lado.y * 0.38, zc + 1.15), (0.7, 0.05, 0.45), escuro, 0, rot=(0, 0, ang))
    caixa("teto_cabine", (cab.x, cab.y, zc + 1.6), (1.2, 0.85, 0.1), escuro, 0.02, rot=(0, 0, ang))
    mot = Vector((gx, gy)) - d * 0.45 - lado * 0.25
    bloco("motor", mot.x, mot.y, zc + 0.3, 1.2, 0.9, 0.85, amarelo, 0.06, rz=ang)
    for k in range(4):
        q = mot + lado * (0.47) + d * (-0.4 + k * 0.27)
        caixa("grade", (q.x, q.y, zc + 0.75), (0.08, 0.04, 0.5), escuro, 0, rot=(0, 0, ang))
    ct = Vector((gx, gy)) - d * 1.25
    bloco("contrapeso", ct.x, ct.y, zc + 0.25, 0.5, 1.6, 0.8, escuro, 0.06, rz=ang)
    tubo("escape", (mot.x - lado.x * 0.25, mot.y - lado.y * 0.25, zc + 1.1), (mot.x - lado.x * 0.25, mot.y - lado.y * 0.25, zc + 1.7), 0.07, escuro, 6)
    # lança treliçada até a ponta sobre o monte
    piv = Vector((gx, gy, zc + 0.55)) + Vector((d.x, d.y, 0)) * 0.95 - Vector((lado.x, lado.y, 0)) * 0.2
    ponta = Vector((alvo.x + d.x * 0.3, alvo.y + d.y * 0.3, zt + 7.1))
    eixo = (ponta - piv).normalized()
    l3 = Vector((lado.x, lado.y, 0))
    nrm = eixo.cross(l3).normalized()
    if nrm.z < 0:
        nrm = -nrm
    cantos = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    def ponto(t, c):
        w = 0.42 * (1 - t) + 0.16 * t
        hgt = 0.34 * (1 - t) + 0.14 * t
        return piv + (ponta - piv) * t + l3 * c[0] * w + nrm * c[1] * hgt
    for c in cantos:
        viga("lanca", ponto(0, c), ponto(1, c), 0.12, amarelo)
    N = 8
    for k in range(N):
        t0, t1 = k / N, (k + 1) / N
        for i in range(4):
            c0, c1 = cantos[i], cantos[(i + 1) % 4]
            viga("trelica", ponto(t0, c0), ponto(t1, c1), 0.06, amarelo)
        for i in range(4):
            viga("anel", ponto(t1, cantos[i]), ponto(t1, cantos[(i + 1) % 4]), 0.06, amarelo)
    caixa("ponta_lanca", tuple(ponta + eixo * 0.12), (0.4, 0.4, 0.3), escuro, 0.03)
    cilindro("polia", tuple(ponta + eixo * 0.2), 0.22, 0.12, aco, 10, rot=(math.radians(90), 0, ang + math.pi / 2), bevel=0)
    # cavalete (pórtico) atrás da cabine e cabos de sustentação até a ponta
    cav = Vector((gx, gy, zc + 2.6)) - Vector((d.x, d.y, 0)) * 0.6
    for s in (-1, 1):
        base = Vector((gx, gy, zc + 0.3)) - Vector((d.x, d.y, 0)) * 0.9 + l3 * s * 0.6
        viga("cavalete", base, cav + l3 * s * 0.15, 0.12, amarelo)
        base2 = Vector((gx, gy, zc + 0.3)) + Vector((d.x, d.y, 0)) * 0.2 + l3 * s * 0.6
        viga("cavalete", base2, cav + l3 * s * 0.15, 0.1, amarelo)
    tubo("cabo_sust", tuple(cav), tuple(ponta), 0.035, escuro, 6)
    tubo("cabo_sust", tuple(cav), tuple(ct.to_3d() + Vector((0, 0, zc + 1.0))), 0.035, escuro, 6)
    tubo("cabo_lanca", tuple(cav + Vector((0, 0, -0.3))), tuple(piv + (ponta - piv) * 0.55), 0.03, escuro, 6)
    # cabo do ímã e eletroímã com sucata grudada
    zm = zt + 3.4
    mx, my = ponta.x + eixo.x * 0.2, ponta.y + eixo.y * 0.2
    tubo("cabo", (mx, my, ponta.z), (mx, my, zm + 0.6), 0.04, escuro, 6)
    for s in (-1, 1):
        tubo("corrente", (mx, my, zm + 0.62), (mx + s * 0.5, my, zm + 0.25), 0.03, escuro, 6)
    coluna("ima", mx, my, zm - 0.1, 0.85, 0.35, aco, 16, bevel=0.04)
    coluna("ima_tampa", mx, my, zm + 0.25, 0.65, 0.12, amarelo, 16, bevel=0.02)
    coluna("ima_nucleo", mx, my, zm - 0.2, 0.55, 0.1, escuro, 16, bevel=0)
    caixa("grudada", (mx + 0.2, my - 0.1, zm - 0.3), (1.0, 0.5, 0.06), ferrugem, 0.02, rot=(0.2, 0.1, 0.5))
    cilindro("grudada", (mx - 0.25, my + 0.15, zm - 0.32), 0.08, 0.9, ferrugem, 6, rot=(0.15, math.radians(90), 2.1), bevel=0)

    # ---- carcaça de carro dos anos 40 (frente, à esquerda), sem uma roda e meio afundada
    cx, cy, ca = -3.5, -2.9, math.radians(28)
    dv = Vector((math.cos(ca), math.sin(ca)))
    lv = Vector((-dv.y, dv.x))
    zc0 = zt + 0.3
    bloco("carro", cx, cy, zc0, 3.0, 1.35, 0.55, ferrugem, 0.18, rz=ca)
    cap = Vector((cx, cy)) + dv * 0.95
    bloco("capo", cap.x, cap.y, zc0 + 0.5, 1.15, 1.0, 0.28, ferrugem, 0.14, rz=ca)
    hab = Vector((cx, cy)) - dv * 0.35
    prisma("cabine_carro", [(-0.8, 0), (0.75, 0), (0.45, 0.6), (-0.55, 0.6)], -0.6, 0.6, ferrugem,
           (hab.x, hab.y, zc0 + 0.53), bevel=0.08, rz=ca)
    for s in (-1, 1):
        for t, w in ((0.0, 0.55), (-0.62, 0.38)):
            q = hab + dv * (t + 0.05) + lv * s * 0.61
            caixa("janela_carro", (q.x, q.y, zc0 + 0.83), (w, 0.04, 0.32), escuro, 0, rot=(0, 0, ca))
    q = hab + dv * 0.56
    caixa("parabrisa", (q.x, q.y, zc0 + 0.83), (0.04, 1.0, 0.4), escuro, 0, rot=(0, -0.45, ca))
    for s in (-1, 1):
        for t in (1.0, -1.0):
            q = Vector((cx, cy)) + dv * t + lv * s * 0.62
            bloco("paralama", q.x, q.y, zc0 - 0.1, 0.95, 0.3, 0.55, ferrugem, 0.14, rz=ca)
            if not (s == 1 and t == 1.0):
                q2 = Vector((cx, cy)) + dv * t + lv * s * 0.72
                cilindro("pneu_carro", (q2.x, q2.y, zc0 + 0.05), 0.33, 0.24, escuro, 10, rot=(math.radians(90), 0, ca), bevel=0.04)
    q = Vector((cx, cy)) + dv * 1.55
    caixa("grade_carro", (q.x, q.y, zc0 + 0.4), (0.1, 0.8, 0.4), aco, 0.03, rot=(0, 0, ca))
    for s in (-1, 1):
        q2 = q + lv * s * 0.45 - dv * 0.08
        cilindro("farol", (q2.x, q2.y, zc0 + 0.62), 0.13, 0.12, aco, 8, rot=(0, math.radians(90), ca), bevel=0)
    q = Vector((cx, cy)) - lv * 0.95 + dv * 0.2
    caixa("porta_caida", (q.x, q.y, zt + 0.06), (0.75, 0.6, 0.06), ferrugem, 0.02, rot=(0, 0, ca + 0.3))
    pneu("pneu_solto", (cx + 1.6, cy - 1.1, zt + 0.15), escuro, rot=(0, 0, 0))

    # ---- pilha de vigas I (esquerda, ao fundo) sobre calços
    vx, vy, va = 0.4, 4.9, math.radians(-30)
    for t in (-1.1, 1.1):
        q = Vector((vx, vy)) + Vector((math.cos(va), math.sin(va))) * t
        bloco("calco", q.x, q.y, zt, 0.3, 1.7, 0.25, escuro, 0.03, rz=va)
    pv = Vector((-math.sin(va), math.cos(va)))
    for k in range(3):
        q = Vector((vx, vy)) + pv * (-0.5 + k * 0.5)
        viga_i("viga_i", q.x, q.y, zt + 0.25, 3.4, va, aco)
    for k in range(2):
        q = Vector((vx, vy)) + pv * (-0.25 + k * 0.5)
        viga_i("viga_i", q.x, q.y, zt + 0.67, 3.0, va + 0.06, ferrugem)

    # ---- barracão de zinco (fundo, ao centro)
    hx, hy = -3.4, 3.9
    bloco("barracao", hx, hy, zt, 2.4, 1.6, 1.6, aco, 0.03)
    for k in range(7):
        caixa("onda", (hx - 1.05 + k * 0.35, hy - 0.81, zt + 0.8), (0.1, 0.04, 1.55), pedra, 0)
    telhado("barracao_teto", hx, hy, zt + 1.6, 1.6, 2.4, 0.5, ferrugem, rz=math.pi / 2, beiral=0.15)
    caixa("porta_barracao", (hx + 0.5, hy - 0.83, zt + 0.6), (0.6, 0.05, 1.15), escuro, 0)
    caixa("janela_barracao", (hx - 0.5, hy - 0.83, zt + 1.05), (0.6, 0.05, 0.4), escuro, 0)

    # ---- tambores de óleo e pneus (direita)
    tambor("tambor", 5.4, -0.9, zt, amarelo, escuro)
    tambor("tambor", 5.7, -0.1, zt, ferrugem, escuro)
    tambor("tambor", 4.85, -0.25, zt, aco, escuro)
    tambor("tambor", 5.2, -0.55, zt + 0.85, ferrugem, escuro)
    tambor("tambor", 4.6, -1.5, zt, amarelo, escuro, deitado=0.6)
    coluna("vazamento", 4.2, -1.9, zt - 0.02, 0.5, 0.05, escuro, 10, bevel=0)
    for k in range(4):
        pneu("pneu", (-5.3 + (k % 2) * 0.05, 1.0, zt + 0.17 + k * 0.32), escuro)
    pneu("pneu", (-4.6, 0.2, zt + 0.17), escuro)

    # ---- cerca de arame (postes e duas linhas) na frente, com portão aberto
    for (x0, y0, x1, y1) in ((-5.6, -4.6, -1.4, -5.8), (1.0, -5.9, 4.4, -4.9)):
        n = 4
        for k in range(n + 1):
            f = k / n
            bloco("poste_cerca", x0 + (x1 - x0) * f, y0 + (y1 - y0) * f, zt, 0.14, 0.14, 1.2, aco, 0.02)
        for h in (0.5, 1.05):
            tubo("arame", (x0, y0, zt + h), (x1, y1, zt + h), 0.025, escuro, 4)

    borda(rs, zt, pedra, folha, rng, pedras=(20, 60, 140, 175, 215, 300, 330), arbustos=(95, 125, 195, 250, 350))
    return juntar("mapa_node_steel")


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


def mapa_node_oil():
    rng = random.Random(37)
    grama = mat("grama", "#78a848", 0.95)
    terra = mat("terra", "#5e4c3a", 1.0)
    pedra = mat("pedra", "#8a8a8c", 0.9)
    ferro = mat("ferro", "#4a4d52", 0.45, 0.6)
    verm = mat("vermelho", "#c23a2c", 0.6)
    branco = mat("branco", "#e9e5da", 0.5)
    oleo = mat("oleo", "#141214", 0.12, 0.4)
    folha = mat("folha", "#4c8a33", 0.9)

    zt, rs = ilha(terra, grama, rng)
    mancha("patio", -0.3, -0.2, zt - 0.04, 5.0, terra, rng, alt=0.08, n=16, var=0.12, esc=(1.05, 1.0))

    # ---- torre de perfuração (fundo, à esquerda): subestrutura, piso, treliça de 4 pernas e coroa
    dx, dy = -2.9, 2.5
    zp = zt + 1.0
    for qx in (-1, 1):
        for qy in (-1, 1):
            bloco("sub_perna", dx + qx * 1.35, dy + qy * 1.35, zt, 0.35, 0.35, 1.0, ferro, 0.03)
    for qy in (-1, 1):
        viga("sub_x", (dx - 1.35, dy + qy * 1.35, zt + 0.1), (dx + 1.35, dy + qy * 1.35, zp - 0.1), 0.1, ferro)
        viga("sub_x", (dx - 1.35, dy + qy * 1.35, zp - 0.1), (dx + 1.35, dy + qy * 1.35, zt + 0.1), 0.1, ferro)
    bloco("piso", dx, dy, zp - 0.2, 3.3, 3.3, 0.22, ferro, 0.04)
    Htor = 6.5
    b0, b1 = 1.25, 0.32
    def canto(qx, qy, f):
        b = b0 * (1 - f) + b1 * f
        return (dx + qx * b, dy + qy * b, zp + Htor * f)
    cs = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for c in cs:
        viga("perna", canto(c[0], c[1], 0), canto(c[0], c[1], 1), 0.2, verm, 0.02)
    niveis = [0, 0.2, 0.38, 0.54, 0.68, 0.8, 0.9, 1.0]
    for a, b in zip(niveis, niveis[1:]):
        for i in range(4):
            c0, c1 = cs[i], cs[(i + 1) % 4]
            viga("anel", canto(c0[0], c0[1], b), canto(c1[0], c1[1], b), 0.1, verm)
            if i != 0 or a > 0.1:  # deixa a frente aberta embaixo (porta da sonda)
                viga("x", canto(c0[0], c0[1], a), canto(c1[0], c1[1], b), 0.07, branco)
                viga("x", canto(c1[0], c1[1], a), canto(c0[0], c0[1], b), 0.07, branco)
    ztop = zp + Htor
    bloco("coroa", dx, dy, ztop, 1.0, 1.0, 0.4, ferro, 0.04)
    bloco("coroa_teto", dx, dy, ztop + 0.4, 0.6, 1.1, 0.12, verm, 0.02)
    for s in (-1, 1):
        cilindro("polia_coroa", (dx, dy + s * 0.25, ztop + 0.25), 0.25, 0.08, branco, 10, rot=(0, math.radians(90), 0), bevel=0)
    # plataforma de serviço (varanda do torrista)
    zv = zp + Htor * 0.6
    bv = b0 * 0.4 + b1 * 0.6
    bloco("varanda", dx, dy - bv - 0.3, zv, 1.4, 0.6, 0.08, ferro, 0.02)
    # cabo, catarina e haste no meio da torre
    tubo("cabo", (dx, dy, ztop), (dx, dy, zp + 3.4), 0.03, ferro, 6)
    bloco("catarina", dx, dy, zp + 2.8, 0.42, 0.42, 0.6, verm, 0.04)
    tubo("haste_perf", (dx, dy, zp + 2.8), (dx, dy, zp), 0.07, branco, 8)
    coluna("mesa_rot", dx, dy, zp, 0.45, 0.14, ferro, 12, bevel=0)
    # casinha do sondador ao lado do piso e escada até o piso
    bloco("casinha", dx + 2.3, dy + 0.4, zt, 1.4, 1.6, 1.5, branco, 0.04)
    bloco("casinha_teto", dx + 2.3, dy + 0.4, zt + 1.5, 1.6, 1.8, 0.14, verm, 0.03)
    caixa("casinha_porta", (dx + 2.3, dy - 0.42, zt + 0.6), (0.5, 0.05, 1.0), ferro, 0)
    caixa("casinha_janela", (dx + 3.01, dy + 0.5, zt + 1.0), (0.05, 0.6, 0.4), ferro, 0)
    for s in (-1, 1):
        viga("escada_corr", (dx + s * 0.45 + 0.3, dy - 3.0, zt + 0.05), (dx + s * 0.45 + 0.3, dy - 1.65, zp - 0.1), 0.08, ferro)
    for k in range(5):
        f = (k + 0.5) / 5
        caixa("degrau", (dx + 0.3, dy - 3.0 + 1.35 * f, zt + (zp - zt) * f), (0.85, 0.24, 0.05), ferro, 0)
    # tubos de perfuração deitados num cavalete
    for k in range(4):
        tubo("tubos_perf", (dx - 1.9, dy - 1.0 - 1.2 + k * 0.0, zt + 0.3 + (k % 2) * 0.17), (dx - 1.9 + 0.0, dy + 1.8, zt + 0.3 + (k % 2) * 0.17), 0.09, ferro, 8)
    for yy in (dy - 1.8, dy + 1.3):
        bloco("cavalete", dx - 1.9, yy, zt, 0.7, 0.2, 0.25, verm, 0.02)

    # ---- cavalo-mecânico (frente, à esquerda)
    wx, wy = cavalo_mecanico(-2.4, -2.5, zt, 0.82, math.radians(7), ferro, verm, branco, oleo)
    mancha("poca", wx + 0.4, wy - 0.4, zt - 0.02, 0.75, oleo, rng, alt=0.06)
    mancha("poca", -3.6, -1.3, zt - 0.02, 0.5, oleo, rng, alt=0.06)

    # ---- tanque grande (fundo, à direita) e tanque pequeno
    def tanque(tx, ty, r, h, m_corpo, m_faixa):
        coluna("tanque_base", tx, ty, zt - 0.05, r + 0.22, 0.25, pedra, 20, bevel=0.03)
        coluna("tanque", tx, ty, zt + 0.2, r, h, m_corpo, 20, bevel=0)
        coluna("tanque_faixa", tx, ty, zt + 0.2 + h * 0.55, r + 0.04, h * 0.2, m_faixa, 20, bevel=0)
        coluna("tanque_aba", tx, ty, zt + 0.2 + h, r + 0.1, 0.15, ferro, 20, bevel=0.02)
        coluna("tanque_teto", tx, ty, zt + 0.35 + h, r + 0.04, r * 0.28, m_corpo, 20, bevel=0.02, raio2=r * 0.3)
        coluna("respiro", tx, ty, zt + 0.35 + h + r * 0.28, 0.16, 0.25, ferro, 8, bevel=0)
    tx, ty, tr, th = 3.3, 2.5, 1.9, 3.1
    tanque(tx, ty, tr, th, branco, verm)
    # escada em espiral pela frente do costado e guarda-corpo no topo
    passos = 14
    for k in range(passos):
        f = k / (passos - 1)
        a = math.radians(-175 + f * 110)
        p = (tx + math.cos(a) * (tr + 0.22), ty + math.sin(a) * (tr + 0.22))
        caixa("degrau_tanque", (p[0], p[1], zt + 0.35 + f * (th - 0.1)), (0.45, 0.22, 0.05), ferro, 0, rot=(0, 0, a))
        if k % 3 == 0 or k == passos - 1:
            p2 = (tx + math.cos(a) * (tr + 0.42), ty + math.sin(a) * (tr + 0.42))
            caixa("guarda", (p2[0], p2[1], zt + 0.65 + f * (th - 0.1)), (0.05, 0.05, 0.6), ferro, 0)
    topo = []
    for k in range(9):
        a = math.radians(-70 + k * 15)
        p = (tx + math.cos(a) * (tr - 0.05), ty + math.sin(a) * (tr - 0.05))
        caixa("guarda", (p[0], p[1], zt + th + 0.6), (0.05, 0.05, 0.5), ferro, 0)
        topo.append(p)
    for p, q in zip(topo, topo[1:]):
        viga("corrimao", (p[0], p[1], zt + th + 0.85), (q[0], q[1], zt + th + 0.85), 0.05, ferro)
    t2x, t2y, t2r, t2h = 5.55, -0.4, 0.85, 1.9
    tanque(t2x, t2y, t2r, t2h, verm, branco)

    # ---- oleoduto: da cabeça do poço até o tanque, sobre suportes
    zc = zt + 0.45
    rota = [(wx + 0.45, wy, zt + 0.5), (1.4, wy, zc), (1.4, 0.0, zc), (tx - 0.6, 0.0, zc), (tx - 0.6, ty - tr - 0.05, zc)]
    for p, q in zip(rota, rota[1:]):
        tubo("duto", p, q, 0.12, branco, 8)
        coluna("junta", q[0], q[1], q[2] - 0.17, 0.17, 0.34, verm, 8, bevel=0)
    for p, q in zip(rota[1:], rota[2:]):
        n = max(1, int(math.dist(p, q) / 1.3))
        for k in range(1, n):
            f = k / n
            bloco("suporte", p[0] + (q[0] - p[0]) * f, p[1] + (q[1] - p[1]) * f, zt, 0.2, 0.2, 0.33, ferro, 0.02)
    tubo("duto", (tx + tr * 0.7, ty - tr * 0.7, zt + 0.5), (t2x - 0.2, t2y + t2r - 0.05, zt + 0.5), 0.1, branco, 8)
    cilindro("valvula", (1.4, -1.25, zc + 0.3), 0.22, 0.05, verm, 10, bevel=0)
    tubo("valvula_haste", (1.4, -1.25, zc), (1.4, -1.25, zc + 0.3), 0.03, ferro, 6)

    # ---- tambores (frente, ao centro), um caído vazando
    for (x, y, m) in ((1.0, -4.3, verm), (1.65, -4.55, ferro), (1.35, -3.75, verm), (0.4, -4.75, branco)):
        tambor("tambor", x, y, zt, m, ferro)
    tambor("tambor", 1.3, -4.2, zt + 0.85, ferro, verm)
    tambor("tambor", 2.6, -4.2, zt, verm, ferro, deitado=-0.4)
    mancha("poca", 3.1, -3.9, zt - 0.02, 0.6, oleo, rng, alt=0.06)
    caixote("caixote", -0.5, -4.4, zt, 0.6, ferro, verm, rz=0.3)

    borda(rs, zt, pedra, folha, rng, pedras=(10, 55, 110, 160, 205, 245, 290, 330), arbustos=(35, 85, 135, 185, 270, 315))
    return juntar("mapa_node_oil")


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


def mapa_node_gold():
    rng = random.Random(41)
    grama = mat("grama", "#7cae4a", 0.95)
    terra = mat("terra", "#9a7648", 1.0)
    pedra = mat("pedra", "#8c7d6c", 0.9)
    madeira = mat("madeira", "#7a5232", 0.85)
    ouro = mat("ouro", "#f5c434", 0.35, 0.8, emissao=0.12)
    ferro = mat("ferro", "#4a453f", 0.55, 0.45)
    luz = mat("lanterna", "#ffd27a", 0.4, emissao=4.0)
    folha = mat("folha", "#4c8a33", 0.9)

    zt, rs = ilha(terra, grama, rng)

    # ---- morro de rocha no fundo, com a boca da mina virada para a frente
    for (x, y, z, sx, sy, sz) in ((0.2, 3.5, zt, 3.4, 2.6, 4.2), (-3.0, 3.0, zt, 2.6, 2.2, 3.0),
                                  (3.4, 2.9, zt, 2.4, 2.2, 3.2), (-1.4, 4.8, zt + 0.5, 2.4, 1.6, 3.4),
                                  (1.8, 4.9, zt, 2.0, 1.6, 2.8), (-4.9, 1.4, zt, 1.5, 1.4, 1.6),
                                  (5.1, 1.0, zt, 1.4, 1.3, 1.5), (-2.2, 1.6, zt, 1.4, 1.2, 1.8),
                                  (2.6, 1.4, zt, 1.4, 1.2, 1.9)):
        rocha("morro", (x, y, z), (sx, sy, sz), pedra, rng, irregular=0.14)
    # topo do morro com grama e moitas
    rocha("morro_grama", (0.0, 3.9, zt + 3.4), (1.9, 1.5, 0.75), grama, rng, irregular=0.1)
    rocha("morro_grama", (-2.9, 3.3, zt + 2.3), (1.3, 1.1, 0.5), grama, rng, irregular=0.1)
    arbusto("moita", 0.6, 4.2, zt + 3.7, 0.7, folha, rng)
    arbusto("moita", -3.2, 3.6, zt + 2.55, 0.55, folha, rng)
    arbusto("moita", 3.4, 3.4, zt + 2.6, 0.6, folha, rng)
    # veios de ouro aparecendo na rocha
    for (x, y, z) in ((-1.9, 1.3, zt + 1.6), (2.2, 1.1, zt + 1.5), (-2.6, 1.9, zt + 2.4), (3.0, 1.6, zt + 2.6),
                      (1.4, 1.5, zt + 3.0), (-0.9, 1.6, zt + 3.3), (4.6, 0.6, zt + 1.0), (-4.4, 0.9, zt + 1.1)):
        rocha("veio", (x, y, z), (0.3, 0.22, 0.2), ouro, rng)
    # boca da mina: buraco escuro e moldura de troncos com mãos-francesas
    mx, my = 0.0, 1.15
    bloco("buraco", mx, my + 0.6, zt - 0.05, 2.0, 1.6, 2.5, ferro, 0.05)
    bloco("chao_mina", mx, my - 0.2, zt - 0.04, 2.4, 1.4, 0.08, terra, 0.02)
    for s in (-1, 1):
        bloco("esteio", mx + s * 1.1, my, zt, 0.36, 0.36, 2.6, madeira, 0.05)
        viga("mao_francesa", (mx + s * 1.1, my - 0.05, zt + 1.85), (mx + s * 0.55, my - 0.05, zt + 2.55), 0.16, madeira, 0.02)
    caixa("verga", (mx, my, zt + 2.75), (3.0, 0.45, 0.4), madeira, 0.05)
    caixa("verga2", (mx, my - 0.05, zt + 3.08), (2.4, 0.4, 0.26), madeira, 0.04)
    for k in range(5):
        caixa("telhadinho", (mx - 1.2 + k * 0.6, my - 0.2, zt + 3.3), (0.56, 1.1, 0.1), madeira, 0.02, rot=(math.radians(-14), 0, 0))
    caixa("placa", (mx, my - 0.26, zt + 2.42), (0.9, 0.06, 0.3), madeira, 0.02)  # tabuleta sem texto
    # escoras dentro do túnel
    bloco("esteio_int", mx - 0.85, my + 0.9, zt, 0.25, 0.25, 2.3, madeira, 0.03)
    bloco("esteio_int", mx + 0.85, my + 0.9, zt, 0.25, 0.25, 2.3, madeira, 0.03)
    caixa("verga_int", (mx, my + 0.9, zt + 2.2), (1.9, 0.25, 0.25), madeira, 0.03)

    # ---- trilhos saindo da mina até a frente
    ry0, ry1 = my + 1.0, -5.6
    for k in range(int((ry0 - ry1) / 0.6) + 1):
        yy = ry0 - k * 0.6
        caixa("dormente", (mx, yy, zt + 0.05), (1.4, 0.26, 0.1), madeira, 0.02, rot=(0, 0, rng.uniform(-0.06, 0.06)))
    for s in (-1, 1):
        caixa("trilho", (mx + s * 0.45, (ry0 + ry1) / 2, zt + 0.15), (0.1, ry0 - ry1, 0.12), ferro, 0.0)
    bloco("batente", mx, ry1 + 0.15, zt, 1.3, 0.3, 0.55, madeira, 0.04)
    vagonete("vagonete", mx, -2.6, zt + 0.1, 0.0, ferro, ouro, rng)
    # monte de ouro despejado ao lado do fim dos trilhos e pepitas espalhadas
    rocha("monte_ouro", (-1.9, -4.3, zt), (1.0, 0.85, 0.85), ouro, rng, irregular=0.12)
    for _ in range(7):
        rocha("pepita", (-1.9 + rng.uniform(-0.5, 0.5), -4.3 + rng.uniform(-0.4, 0.4), zt + 0.55 + rng.uniform(0, 0.25)),
              (0.24, 0.2, 0.16), ouro, rng)
    for _ in range(9):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.6, 1.4)
        rocha("pepita", (-1.9 + math.cos(a) * d, -4.3 + math.sin(a) * d, zt + 0.05), (0.18, 0.15, 0.12), ouro, rng)
    for (x, y) in ((1.2, -0.6), (-1.1, -1.4), (0.9, -4.6)):
        rocha("pepita", (x, y, zt + 0.05), (0.2, 0.17, 0.13), ouro, rng)
    # caixotes e ferramentas
    caixote("caixote", -2.2, -0.3, zt, 0.7, madeira, ferro, rz=0.2)
    caixote("caixote", -2.0, 0.45, zt, 0.6, madeira, ferro, rz=-0.3)
    caixote("caixote", -2.15, -0.15, zt + 0.7, 0.55, madeira, ferro, rz=0.5)
    ferramenta("picareta", 1.6, 0.55, zt, math.pi / 2, 0.3, madeira, ferro)
    ferramenta("pa", 1.9, 0.6, zt, math.pi / 2 + 0.3, 0.25, madeira, ferro, tipo="pa")
    # carrinho de mão com minério
    wx, wy = -3.6, -1.6
    prisma("carrinho", [(-0.4, 0), (0.4, 0), (0.55, 0.4), (-0.55, 0.4)], -0.3, 0.3, ferro, (wx, wy, zt + 0.3), bevel=0.03, rz=0.6)
    rocha("carrinho_carga", (wx, wy, zt + 0.7), (0.42, 0.3, 0.2), ouro, rng)
    cilindro("carrinho_roda", (wx + 0.45 * math.cos(0.6), wy + 0.45 * math.sin(0.6), zt + 0.22), 0.22, 0.1, ferro, 10, rot=(0, math.radians(90), 0.6 + math.pi / 2), bevel=0)

    # ---- calha de lavagem (direita, à frente): calha inclinada sobre cavaletes, caixa de cascalho
    sx0, sy0 = 3.9, 0.0
    ca = math.radians(-8)
    L = 4.2
    zc0, zc1 = zt + 1.5, zt + 0.7
    for k, f in enumerate((0.1, 0.5, 0.9)):
        yy = sy0 - L * f
        zz = zc0 + (zc1 - zc0) * f
        for s in (-1, 1):
            viga("cavalete", (sx0 + s * 0.55, yy, zt), (sx0 + s * 0.3, yy, zz - 0.15), 0.12, madeira)
        caixa("travessa", (sx0, yy, zz - 0.18), (0.9, 0.12, 0.12), madeira, 0)
    p0, p1 = Vector((sx0, sy0, zc0)), Vector((sx0, sy0 - L, zc1))
    viga("calha_fundo", p0, p1, 0.7, madeira, 0.02, esp2=0.08)
    for s in (-1, 1):
        viga("calha_lado", p0 + Vector((s * 0.35, 0, 0.15)), p1 + Vector((s * 0.35, 0, 0.15)), 0.06, madeira, esp2=0.3)
    for k in range(6):
        f = (k + 0.5) / 6
        q = p0 + (p1 - p0) * f
        caixa("ripa_calha", (q.x, q.y, q.z + 0.07), (0.62, 0.05, 0.06), ferro, 0)
        if k % 2:
            rocha("pepita", (q.x + rng.uniform(-0.2, 0.2), q.y, q.z + 0.1), (0.08, 0.08, 0.06), ouro, rng)
    bloco("caixa_cascalho", sx0, sy0 + 0.5, zt, 1.3, 1.1, 1.55, madeira, 0.04)
    rocha("cascalho", (sx0, sy0 + 0.5, zt + 1.55), (0.5, 0.42, 0.2), pedra, rng)
    bloco("bacia", sx0, sy0 - L - 0.3, zt, 1.1, 0.9, 0.45, madeira, 0.04)

    # ---- lampiões acesos
    lampiao("lampiao", mx - 1.9, my - 0.4, zt, 2.6, madeira, luz, ferro, lado=(1, 0))
    lampiao("lampiao", mx + 1.9, my - 0.4, zt, 2.6, madeira, luz, ferro, lado=(-1, 0))
    lampiao("lampiao", mx - 1.1, -3.4, zt, 2.2, madeira, luz, ferro, lado=(1, 0))

    borda(rs, zt, pedra, folha, rng, pedras=(15, 165, 200, 235, 265, 300, 335), arbustos=(185, 220, 250, 285, 320, 350))
    tufos(rs, zt, grama, rng, 8, livre=lambda x, y: y < 0.5 and abs(x) > 1.2 and not (3 < x < 5))
    return juntar("mapa_node_gold")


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


def mapa_node_gems():
    rng = random.Random(53)
    grama = mat("grama", "#6fa24a", 0.95)
    terra = mat("terra", "#6a5848", 1.0)
    rocha_m = mat("rocha", "#4a4f5e", 0.85)
    cristal_m = mat("cristal", "#1f78f0", 0.4, 0.0, emissao=0.35)
    lona = mat("lona", "#d6c49a", 0.9)
    madeira = mat("madeira", "#76502f", 0.85)
    luz = mat("lanterna", "#ffc966", 0.4, emissao=4.0)
    folha = mat("folha", "#4c8a33", 0.9)

    zt, rs = ilha(terra, grama, rng)

    # ---- afloramento de rocha escura (fundo/centro)
    for (x, y, z, sx, sy, sz) in ((0.4, 2.8, zt - 0.2, 2.8, 2.3, 2.4), (-2.6, 2.4, zt - 0.2, 2.0, 1.8, 1.8),
                                  (3.2, 1.8, zt - 0.2, 1.9, 1.7, 1.7), (-0.8, 4.6, zt - 0.2, 2.2, 1.6, 2.0),
                                  (2.4, 4.4, zt - 0.2, 1.6, 1.4, 1.5), (-4.4, 0.6, zt - 0.2, 1.2, 1.1, 1.0),
                                  (4.6, -1.4, zt - 0.2, 1.0, 1.0, 0.9), (-4.0, 3.8, zt - 0.2, 1.3, 1.1, 1.3)):
        rocha("afloramento", (x, y, z), (sx, sy, sz), rocha_m, rng, irregular=0.16)
    # cristais grandes saindo da rocha
    cristal("cristal_mestre", (0.4, 2.6, zt + 1.2), 5.9, 0.75, 0.12, 0.4, cristal_m)
    for (a, d, h, r, inc) in ((0.2, 0.7, 3.6, 0.45, 0.55), (2.3, 0.75, 4.2, 0.5, 0.5), (4.0, 0.8, 3.0, 0.4, 0.7),
                              (5.2, 0.6, 2.6, 0.35, 0.8)):
        cristal("cristal", (0.4 + math.cos(a) * d, 2.6 + math.sin(a) * d, zt + 0.7), h, r, inc, a + math.pi / 2, cristal_m)
    drusa("drusa", -2.6, 2.4, zt + 0.9, 0.9, cristal_m, rng, n=5)
    drusa("drusa", 3.2, 1.8, zt + 0.8, 0.85, cristal_m, rng, n=5)
    drusa("drusa", -0.8, 4.7, zt + 1.2, 0.75, cristal_m, rng, n=4)
    drusa("drusa", 2.5, 4.5, zt + 0.7, 0.6, cristal_m, rng, n=4)
    # cristais menores espalhados pelo chão
    for (x, y, s) in ((4.6, -1.4, 0.5), (-4.4, 0.6, 0.5), (1.9, -1.2, 0.35), (-1.2, -0.2, 0.3), (5.2, 1.8, 0.35),
                      (-4.0, 3.8, 0.45), (0.6, -4.8, 0.3)):
        drusa("drusa_peq", x, y, zt + 0.25 + (0.5 if s >= 0.45 else 0), s, cristal_m, rng, n=3)
    # lascas no chão
    for _ in range(10):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(1.5, 5.5)
        cristal("lasca", (math.cos(a) * d, math.sin(a) * d, zt - 0.05), 0.35, 0.1, rng.uniform(0.6, 1.3), rng.uniform(0, 6), cristal_m)

    # ---- barraca do garimpeiro (frente, à esquerda), aberta para a frente
    tx, ty = -3.3, -2.4
    W, D, H = 2.4, 2.8, 2.0
    telhado("barraca", tx, ty, zt, W, D, H, lona)
    # abertura escura e abas dobradas
    vs = [(-0.65, 0, 0), (0.65, 0, 0), (0, 0, 1.35)]
    malha("abertura", [(tx + vx, ty - D / 2 - 0.02, zt + vz) for vx, _, vz in vs], [(0, 1, 2)], rocha_m, bevel=0)
    for s in (-1, 1):
        aba = [(tx + s * 0.62, ty - D / 2 - 0.03, zt), (tx + s * 1.3, ty - D / 2 - 0.55, zt), (tx + s * 0.02, ty - D / 2 - 0.03, zt + 1.36)]
        o = malha("aba", aba, [(0, 1, 2)], lona, bevel=0)
        sol = o.modifiers.new("esp", "SOLIDIFY")
        sol.thickness = 0.05
    for yy in (ty - D / 2 - 0.1, ty + D / 2 + 0.1):
        bloco("vara", tx, yy, zt, 0.1, 0.1, H + 0.35, madeira, 0.0)
    caixa("cumeeira", (tx, ty, zt + H + 0.03), (0.08, D + 0.3, 0.08), madeira, 0)
    for (sx, sy) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        p = (tx + sx * 0.3 * 0, ty + sy * (D / 2 + 0.1), zt + H + 0.25)
        q = (tx + sx * 0.4, ty + sy * (D / 2 + 0.9), zt + 0.05)
        tubo("corda", p, q, 0.025, madeira, 4)
        bloco("estaca", q[0], q[1], zt - 0.1, 0.08, 0.08, 0.3, madeira, 0)
    for sx in (-1, 1):
        for f in (0.25, 0.75):
            yy = ty - D / 2 + D * f
            tubo("corda", (tx + sx * W / 2, yy, zt + 0.05), (tx + sx * (W / 2 + 0.6), yy, zt + 0.05), 0.02, madeira, 4)
    bloco("saco_dormir", tx + 0.2, ty - 0.2, zt, 0.6, 1.4, 0.2, madeira, 0.08)

    # ---- fogueira na frente da barraca
    fx, fy = -1.4, -3.9
    for k in range(8):
        a = k / 8 * math.tau
        rocha("pedra_fogueira", (fx + math.cos(a) * 0.5, fy + math.sin(a) * 0.5, zt + 0.05), (0.16, 0.14, 0.12), rocha_m, rng)
    for k in range(3):
        a = k / 3 * math.tau + 0.3
        viga("lenha", (fx + math.cos(a) * 0.4, fy + math.sin(a) * 0.4, zt + 0.05), (fx, fy, zt + 0.45), 0.1, madeira)
    cristal("chama", (fx, fy, zt + 0.1), 0.8, 0.22, 0.0, 0.0, luz, lados=5)
    cristal("chama", (fx + 0.12, fy + 0.08, zt + 0.1), 0.55, 0.15, 0.3, 1.0, luz, lados=5)
    cristal("chama", (fx - 0.12, fy - 0.05, zt + 0.1), 0.5, 0.14, 0.3, 3.5, luz, lados=5)
    # tronco de sentar
    cilindro("tronco_banco", (fx + 0.2, fy - 1.0, zt + 0.22), 0.22, 1.1, madeira, 8, rot=(0, math.radians(90), 0.2), bevel=0.02)

    # ---- caixotes com cristais, carrinho, picareta e lampião
    caixote("caixote", 1.6, -3.4, zt, 0.75, madeira, madeira, rz=0.3)
    for k in range(4):
        cristal("cristal_caixa", (1.6 + rng.uniform(-0.2, 0.2), -3.4 + rng.uniform(-0.2, 0.2), zt + 0.6), 0.6, 0.12,
                rng.uniform(0.1, 0.5), rng.uniform(0, 6), cristal_m)
    caixote("caixote", 2.4, -3.0, zt, 0.6, madeira, madeira, rz=-0.2)
    caixote("caixote", 2.1, -3.1, zt + 0.6, 0.5, madeira, madeira, rz=0.1)
    ferramenta("picareta", -0.5, -1.0, zt, 0.9, 0.4, madeira, rocha_m)
    ferramenta("pa", 0.9, -1.4, zt, 1.4, 0.3, madeira, rocha_m, tipo="pa")
    lampiao("lampiao", -1.7, 0.2, zt, 2.4, madeira, luz, rocha_m, lado=(1, 0))
    lampiao("lampiao", 2.2, -1.7, zt, 2.2, madeira, luz, rocha_m, lado=(-1, 0))
    # bateia e peneira perto da barraca
    coluna("bateia", -4.7, -4.0 + 0.5, zt, 0.4, 0.12, madeira, 10, bevel=0.02, raio2=0.3)

    borda(rs, zt, rocha_m, folha, rng, pedras=(5, 50, 100, 150, 200, 235, 275, 310, 345), arbustos=(30, 75, 125, 170, 290, 330))
    tufos(rs, zt, grama, rng, 8, livre=lambda x, y: y < 0.5 and not (-5 < x < -1.5 and -4.5 < y < -0.8))
    return juntar("mapa_node_gems")

MODELOS = {
    "mapa_node_food": mapa_node_food,
    "mapa_node_steel": mapa_node_steel,
    "mapa_node_oil": mapa_node_oil,
    "mapa_node_gold": mapa_node_gold,
    "mapa_node_gems": mapa_node_gems,
}
