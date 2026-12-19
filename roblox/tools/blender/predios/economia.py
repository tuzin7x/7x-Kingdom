# 7x Kingdom — prédios de economia: Fazenda, Siderúrgica, Poço de petróleo e Casa da Moeda.
# Frente em -Y (ver base.py). Cada um ocupa cerca de 14 × 14 studs, com até ~12 de altura.
import math
import os
import sys

import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import (bloco, caixa, cilindro, coluna, esfera, janelas, juntar, malha, mat, telhado)  # noqa: E402


# ---------------------------------------------------------------- ajudantes deste grupo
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


def prisma(nome, perfil, y0, y1, m, pos=(0, 0, 0), bevel=0.04):
    """Extruda um perfil (lista de pontos (x, z), polígono convexo) de y0 a y1."""
    n = len(perfil)
    vs = [(px, y0, pz) for px, pz in perfil] + [(px, y1, pz) for px, pz in perfil]
    fs = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    for i in range(n):
        j = (i + 1) % n
        fs.append((i, j, n + j, n + i))
    o = malha(nome, vs, fs, m, pos, bevel=bevel)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    return o


def telhado_perfil(nome, x, y, z0, perfil, comp, m_telha, m_oitao, esp=0.22, beiral=0.3, ext=0.25):
    """Telhado com oitão: o perfil (x, z) vai do beiral esquerdo ao direito passando pela cumeeira (ao longo
    de Y). O oitão (parede triangular/pentagonal) sai em m_oitao e as águas viram placas em m_telha que
    passam um pouco da parede (beiral)."""
    prisma(nome + "_oitao", perfil, -comp / 2, comp / 2, m_oitao, (x, y, z0), bevel=0.03)
    for (ax, az), (bx, bz) in zip(perfil, perfil[1:]):
        dx, dz = bx - ax, bz - az
        L = math.hypot(dx, dz)
        a = math.atan2(dz, dx)
        nx, nz = -dz / L, dx / L
        cx, cz = (ax + bx) / 2 + nx * esp / 2, (az + bz) / 2 + nz * esp / 2
        caixa(nome, (x + cx, y, z0 + cz), (L + ext, comp + beiral * 2, esp), m_telha, 0.04, rot=(0, -a, 0))


def cerca(nome, x0, y0, x1, y1, z0, m, passo=1.0, alt=0.9):
    """Cerca de tábuas: mourões a cada `passo` e duas travessas."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    n = max(1, round(L / passo))
    rz = math.atan2(dy, dx)
    for i in range(n + 1):
        f = i / n
        bloco(nome, x0 + dx * f, y0 + dy * f, z0, 0.18, 0.18, alt, m, 0.03, rz=rz)
    for h in (alt * 0.45, alt * 0.85):
        caixa(nome, ((x0 + x1) / 2, (y0 + y1) / 2, z0 + h), (L, 0.08, 0.14), m, 0.0, rot=(0, 0, rz))


# ================================================================ Fazenda
def predio_farm():
    terra = mat("terra", "#a48c5c", 0.95)
    solo = mat("solo", "#6b4a2e", 1.0)
    verm = mat("celeiro", "#b8392b", 0.8)
    branco = mat("branco", "#f2efe6", 0.6)
    telha = mat("telha", "#4a5468", 0.75)
    feno = mat("feno", "#e8c55a", 0.9)
    verde = mat("verde", "#6fa83e", 0.85)
    metal = mat("metal", "#d4d1c6", 0.4, 0.5)

    z0 = 0.3
    bloco("chao", 0, 0, 0, 14, 14, z0, terra, 0.12)

    # ---- celeiro (oitão para a frente, telhado holandês de duas inclinações)
    bx, by, W, D, H = 3.5, -0.9, 5.6, 6.8, 3.4
    fy = by - D / 2
    bloco("alicerce", bx, by, z0, W + 0.3, D + 0.3, 0.35, telha, 0.05)
    bloco("celeiro", bx, by, z0 + 0.35, W, D, H - 0.35, verm, 0.04)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bloco("quina", bx + sx * W / 2, by + sy * D / 2, z0 + 0.35, 0.3, 0.3, H - 0.35, branco, 0.03)
    bloco("cinta", bx, by, z0 + H - 0.25, W + 0.16, D + 0.16, 0.25, branco, 0.03)
    w2 = W / 2
    perfil = [(-w2, 0), (-w2 * 0.76, 1.45), (0, 2.5), (w2 * 0.76, 1.45), (w2, 0)]
    telhado_perfil("telhado", bx, by, z0 + H, perfil, D, telha, verm, beiral=0.35)
    # arremate branco na beira do oitão (frente e fundo)
    for yy in (fy - 0.06, by + D / 2 + 0.06):
        for (ax, az), (cx, cz) in zip(perfil, perfil[1:]):
            L = math.hypot(cx - ax, cz - az)
            a = math.atan2(cz - az, cx - ax)
            caixa("arremate", (bx + (ax + cx) / 2, yy, z0 + H + (az + cz) / 2 - 0.05), (L + 0.1, 0.1, 0.22), branco, 0, rot=(0, -a, 0))
    # portão de duas folhas com X branco
    pz = z0 + 0.35
    caixa("batente", (bx, fy - 0.05, pz + 1.5), (3.1, 0.1, 3.0), branco, 0.02)
    for sx in (-1, 1):
        cx = bx + sx * 0.7
        caixa("folha", (cx, fy - 0.12, pz + 1.42), (1.3, 0.1, 2.7), verm, 0.02)
        a = math.atan2(2.5, 1.1)
        for s in (-1, 1):
            caixa("x_porta", (cx, fy - 0.19, pz + 1.42), (2.6, 0.05, 0.14), branco, 0, rot=(0, s * a, 0))
        caixa("moldura_folha", (cx, fy - 0.19, pz + 1.42), (1.3, 0.05, 0.14), branco, 0)
    # porta do palheiro com feno aparecendo e viga da roldana
    caixa("palheiro_aro", (bx, fy - 0.05, z0 + H + 0.95), (1.4, 0.1, 1.3), branco, 0.02)
    caixa("palheiro", (bx, fy - 0.08, z0 + H + 0.9), (1.05, 0.1, 1.0), telha, 0.0)
    caixa("feno_saindo", (bx, fy - 0.1, z0 + H + 0.62), (0.95, 0.35, 0.45), feno, 0.1)
    caixa("viga_roldana", (bx, fy - 0.45, z0 + H + 2.15), (0.22, 1.0, 0.22), branco, 0.02)
    cilindro("roldana", (bx, fy - 0.85, z0 + H + 1.9), 0.16, 0.1, telha, 10, rot=(0, math.radians(90), 0), bevel=0)
    # janelas na lateral (+X) com cruz branca
    for yy in (by - 1.6, by + 1.6):
        caixa("janela_aro", (bx + w2 + 0.04, yy, z0 + 2.1), (0.08, 1.1, 1.0), branco, 0.02)
        caixa("janela", (bx + w2 + 0.08, yy, z0 + 2.1), (0.06, 0.8, 0.7), telha, 0)
        caixa("cruz", (bx + w2 + 0.12, yy, z0 + 2.1), (0.04, 0.1, 0.7), branco, 0)
        caixa("cruz", (bx + w2 + 0.12, yy, z0 + 2.1), (0.04, 0.8, 0.1), branco, 0)
    # caminho de terra batida até o portão
    bloco("caminho", bx, -5.9, z0, 2.8, 2.4, 0.04, solo, 0.0)

    # ---- silos com cúpula (fundo, à direita)
    for sx, sy, r, h in ((5.1, 4.9, 1.45, 7.4), (1.9, 5.4, 1.15, 5.8)):
        coluna("silo_base", sx, sy, z0, r + 0.15, 0.4, telha, 16)
        coluna("silo", sx, sy, z0 + 0.4, r, h, metal, 16, bevel=0)
        for f in (0.3, 0.8):
            coluna("silo_anel", sx, sy, z0 + 0.4 + h * f, r + 0.04, 0.12, metal, 16, bevel=0)
        coluna("silo_faixa", sx, sy, z0 + 0.4 + h * 0.52, r + 0.06, 0.45, verm, 16, bevel=0)
        coluna("silo_topo", sx, sy, z0 + 0.4 + h - 0.2, r + 0.08, 0.22, branco, 16, bevel=0)
        esfera("silo_cupula", (sx, sy, z0 + 0.4 + h), r + 0.02, telha, 16, 8, meia=True)
        coluna("silo_respiro", sx, sy, z0 + 0.4 + h + r - 0.1, 0.22, 0.35, metal, 8, bevel=0)
        # escada de marinheiro na frente do silo
        ly = sy - r - 0.08
        for s in (-1, 1):
            caixa("escada", (sx + s * 0.22, ly, z0 + 0.4 + h / 2), (0.06, 0.06, h), branco, 0)
        for i in range(int(h / 0.6)):
            caixa("degrau", (sx, ly, z0 + 0.8 + i * 0.6), (0.44, 0.05, 0.05), branco, 0)
    # duto do silo grande até o telhado do celeiro
    tubo("duto", (5.1 - 0.9, 4.9 - 1.0, z0 + 6.6), (bx + 0.9, by + D / 2 - 0.2, z0 + H + 1.6), 0.18, metal, 8)

    # ---- canteiros cercados (esquerda, ao fundo)
    fx0, fx1, fy0, fy1 = -6.5, -0.9, -1.4, 6.5
    bloco("canteiro", (fx0 + fx1) / 2, (fy0 + fy1) / 2, z0, fx1 - fx0, fy1 - fy0, 0.08, solo, 0.0)
    tipos = ["trigo", "repolho", "trigo", "milho", "repolho"]
    for i, t in enumerate(tipos):
        x = fx0 + 0.6 + i * 1.13
        bloco("leira", x, (fy0 + fy1) / 2, z0 + 0.08, 0.85, fy1 - fy0 - 0.5, 0.18, solo, 0.06)
        zc = z0 + 0.26
        if t == "trigo":
            for j in range(5):
                yy = fy0 + 0.95 + j * 1.45
                bloco("trigo", x, yy, zc, 0.72, 1.3, 0.62 + 0.08 * (j % 2), feno, 0.12)
        elif t == "repolho":
            for j in range(8):
                yy = fy0 + 0.7 + j * 0.92
                esfera("repolho", (x, yy, zc + 0.18), 0.3, verde, 8, 5)
        else:
            for j in range(7):
                yy = fy0 + 0.8 + j * 1.05
                bloco("milho", x, yy, zc, 0.38, 0.38, 1.15, verde, 0.06)
                bloco("espiga", x, yy, zc + 1.15, 0.22, 0.22, 0.25, feno, 0.05)
    # cerca branca na frente (com portão aberto) e na lateral esquerda
    cerca("cerca", fx0 - 0.3, fy0 - 0.4, -3.0, fy0 - 0.4, z0, branco)
    cerca("cerca", -1.9, fy0 - 0.4, fx1 + 0.3, fy0 - 0.4, z0, branco)
    cerca("cerca", fx0 - 0.3, fy0 - 0.4, fx0 - 0.3, fy1 + 0.3, z0, branco)
    caixa("porteira", (-2.9, fy0 - 0.95, z0 + 0.5), (0.08, 1.05, 0.5), branco, 0.0, rot=(0, 0, math.radians(-15)))

    # ---- feno: meda cônica e fardos redondos (frente, à esquerda)
    coluna("meda", -5.2, -4.6, z0, 1.25, 1.3, feno, 12, bevel=0.06)
    coluna("meda_topo", -5.2, -4.6, z0 + 1.3, 1.25, 1.3, feno, 12, raio2=0.15, bevel=0.04)
    coluna("meda_vara", -5.2, -4.6, z0 + 2.4, 0.06, 0.6, solo, 6, bevel=0)
    for (x, y, z, rz) in ((-2.9, -5.6, 0, 0.0), (-2.9, -4.1, 0, 0.0), (-2.9, -4.85, 1.3, 0.0), (-4.3, -6.3, 0, math.pi / 2)):
        cilindro("fardo", (x, y, z0 + z + 0.68), 0.68, 1.1, feno, 12, rot=(0, math.radians(90), rz), bevel=0.06)
        cilindro("fardo_cinta", (x, y, z0 + z + 0.68), 0.7, 0.08, branco, 12, rot=(0, math.radians(90), rz), bevel=0)
    # fardos ao lado do celeiro
    for y in (-3.3, -2.0):
        cilindro("fardo", (6.35, y, z0 + 0.6), 0.6, 1.0, feno, 12, rot=(math.radians(90), 0, 0), bevel=0.05)
    # carrinho de mão com feno
    bloco("carroca", 0.4, -4.1, z0 + 0.45, 1.4, 0.9, 0.45, verm, 0.04)
    bloco("carroca_feno", 0.4, -4.1, z0 + 0.9, 1.2, 0.75, 0.35, feno, 0.12)
    for s in (-1, 1):
        cilindro("roda", (0.4, -4.1 + s * 0.5, z0 + 0.4), 0.4, 0.1, branco, 12, rot=(math.radians(90), 0, 0), bevel=0)
    viga("timao", (-0.3, -4.1, z0 + 0.6), (-1.3, -4.1, z0 + 0.2), 0.1, branco)
    # cocho de água e uma árvore
    bloco("cocho", 1.3, -6.3, z0, 1.6, 0.6, 0.45, metal, 0.04)
    bloco("cocho_agua", 1.3, -6.3, z0 + 0.4, 1.4, 0.45, 0.06, telha, 0.0)
    coluna("tronco", -6.1, -6.1, z0, 0.18, 1.2, solo, 8, bevel=0)
    esfera("copa", (-6.1, -6.1, z0 + 1.7), 0.75, verde, 10, 6)
    esfera("copa", (-5.7, -6.2, z0 + 1.35), 0.5, verde, 8, 5)

    return juntar("predio_farm")


# ================================================================ Siderúrgica
def predio_steelmill():
    concreto = mat("concreto", "#8f897c", 0.95)
    tijolo = mat("tijolo", "#a4503a", 0.9)
    telha = mat("telha_metal", "#56657a", 0.6, 0.4)
    ferro = mat("ferro", "#33363a", 0.55, 0.6)
    brasa = mat("brasa", "#ff8a2a", 0.4, 0.0, 4.0)
    creme = mat("creme", "#e0cfa8", 0.8)
    aco = mat("aco", "#a9adb1", 0.35, 0.8)
    amarelo = mat("amarelo", "#e0b02a", 0.5, 0.3)

    z0 = 0.3
    bloco("patio", 0, 0, 0, 14, 14, z0, concreto, 0.12)

    # ---- galpão de tijolo com telhado em dente de serra
    hx, hy, HW, HD, HH = -1.4, 0.7, 8.8, 6.4, 4.4
    x0, x1 = hx - HW / 2, hx + HW / 2
    fy = hy - HD / 2
    bloco("rodape", hx, hy, z0, HW + 0.3, HD + 0.3, 0.5, creme, 0.05)
    bloco("galpao", hx, hy, z0 + 0.5, HW, HD, HH - 0.5, tijolo, 0.04)
    bloco("cornija", hx, hy, z0 + HH - 0.3, HW + 0.25, HD + 0.25, 0.3, creme, 0.04)
    n = 4
    tw = HW / n
    for i in range(n + 1):
        bloco("pilastra", x0 + i * tw, fy - 0.08, z0 + 0.5, 0.4, 0.3, HH - 0.8, creme, 0.03)
    for i in range(n):
        a = x0 + i * tw
        # dente: rampa subindo para +X, face de vidro virada para +X
        telhado_perfil("serra", 0, hy, z0 + HH, [(a, 0), (a + tw, 1.7)], HD, telha, tijolo, beiral=0.2, ext=0.15)
        caixa("claraboia", (a + tw + 0.03, hy, z0 + HH + 0.75), (0.08, HD * 0.86, 1.15), ferro, 0)
        for k in range(3):
            caixa("caixilho", (a + tw + 0.08, hy - HD * 0.43 + (k + 1) * HD * 0.86 / 4, z0 + HH + 0.75), (0.05, 0.08, 1.15), creme, 0)
        # janelas altas com verga
        cx = a + tw / 2
        caixa("janela_alta", (cx, fy - 0.03, z0 + 3.1), (1.2, 0.1, 1.2), ferro, 0)
        caixa("verga", (cx, fy - 0.06, z0 + 3.8), (1.5, 0.14, 0.22), creme, 0.02)
        caixa("caixilho", (cx, fy - 0.08, z0 + 3.1), (0.07, 0.05, 1.2), creme, 0)
        caixa("caixilho", (cx, fy - 0.08, z0 + 3.1), (1.2, 0.05, 0.07), creme, 0)
    # térreo: janela, boca do forno em brasa, janela, portão de aço
    cxs = [x0 + (i + 0.5) * tw for i in range(n)]
    for c in (cxs[0], cxs[2]):
        caixa("janela", (c, fy - 0.03, z0 + 1.45), (1.1, 0.1, 1.1), ferro, 0)
        caixa("peitoril", (c, fy - 0.08, z0 + 0.86), (1.3, 0.16, 0.12), creme, 0)
    caixa("forno_aro", (cxs[1], fy - 0.08, z0 + 1.35), (1.9, 0.2, 1.8), ferro, 0.04)
    caixa("forno_brasa", (cxs[1], fy - 0.14, z0 + 1.25), (1.4, 0.12, 1.35), brasa, 0)
    caixa("forno_verga", (cxs[1], fy - 0.18, z0 + 2.35), (2.2, 0.2, 0.25), creme, 0.03)
    caixa("portao", (cxs[3], fy - 0.04, z0 + 1.4), (1.7, 0.1, 2.3), aco, 0.02)
    for k in range(6):
        caixa("portao_friso", (cxs[3], fy - 0.1, z0 + 0.45 + k * 0.38), (1.7, 0.04, 0.05), ferro, 0)
    # janelas da lateral (+X)
    janelas("janela_lado", hy - 2.2, hy + 2.2, x1 + 0.03, z0 + 2.6, 3, 1.0, 1.3, ferro, eixo="y")
    janelas("janela_lado", hy - 2.2, hy + 2.2, x0 - 0.03, z0 + 2.6, 3, 1.0, 1.3, ferro, eixo="y")
    for sx, xx in ((1, x1), (-1, x0)):
        janelas("verga_lado", hy - 2.2, hy + 2.2, xx + sx * 0.06, z0 + 3.4, 3, 1.3, 0.2, creme, prof=0.14, eixo="y")

    # ---- chaminés listradas (fundo, à esquerda)
    for cx, cy, r, h in ((-4.6, 5.3, 0.85, 10.0), (-2.0, 5.6, 0.75, 8.6)):
        bloco("chamine_base", cx, cy, z0, 2.0, 2.0, 1.0, tijolo, 0.06)
        bloco("chamine_base_topo", cx, cy, z0 + 1.0, 2.15, 2.15, 0.2, creme, 0.04)
        coluna("chamine", cx, cy, z0 + 1.2, r, h, tijolo, 14, bevel=0, raio2=r * 0.72)
        for f in (0.55, 0.72):
            rr = r - (r * 0.28) * f
            coluna("chamine_faixa", cx, cy, z0 + 1.2 + h * f, rr + 0.04, 0.45, creme, 14, bevel=0)
        rt = r * 0.72
        coluna("chamine_boca", cx, cy, z0 + 1.2 + h - 0.1, rt + 0.12, 0.4, ferro, 14, bevel=0.02)
        coluna("chamine_fuligem", cx, cy, z0 + 1.2 + h + 0.25, rt - 0.05, 0.05, ferro, 14, bevel=0)

    # ---- alto-forno (direita, ao fundo) com carregador inclinado
    ax, ay = 5.0, 3.7
    coluna("forno_base", ax, ay, z0, 1.85, 0.8, concreto, 16, bevel=0.05)
    coluna("forno", ax, ay, z0 + 0.8, 1.45, 5.4, ferro, 16, bevel=0, raio2=1.2)
    coluna("forno_cinta", ax, ay, z0 + 1.7, 1.47, 0.35, brasa, 16, bevel=0)
    for zz in (z0 + 3.3, z0 + 4.8):
        coluna("forno_anel", ax, ay, zz, 1.38 - (zz - z0 - 0.8) * 0.045, 0.18, aco, 16, bevel=0)
    coluna("forno_topo", ax, ay, z0 + 6.2, 1.22, 1.1, ferro, 16, bevel=0, raio2=0.55)
    coluna("forno_boca", ax, ay, z0 + 7.3, 0.55, 0.5, aco, 12, bevel=0.02)
    # bica de gusa em brasa saindo do forno para a frente
    viga("bica", (ax - 0.6, ay - 1.3, z0 + 1.2), (ax - 0.9, ay - 2.6, z0 + 0.7), 0.35, ferro, esp2=0.25)
    viga("gusa", (ax - 0.6, ay - 1.35, z0 + 1.33), (ax - 0.9, ay - 2.65, z0 + 0.83), 0.2, brasa, esp2=0.08)
    # cano de gás do topo do forno até a chaminé menor, por cima do galpão
    pa, pb, pc = (ax, ay + 0.1, z0 + 7.6), (ax, 5.6, z0 + 8.2), (-1.6, 5.6, z0 + 8.2)
    tubo("cano_gas", pa, pb, 0.28, aco, 10)
    tubo("cano_gas", pb, pc, 0.28, aco, 10)
    esfera("cotovelo", pb, 0.33, aco, 10, 6)
    for px in (2.8, 0.6):
        viga("suporte_cano", (px, 5.6, z0), (px, 5.6, z0 + 8.0), 0.22, ferro)
        caixa("suporte_trave", (px, 5.6, z0 + 7.95), (0.25, 0.9, 0.2), ferro, 0)
    # carregador inclinado (skip) do monte de minério até a boca do forno
    s0, s1 = Vector((5.5, -1.7, z0 + 0.6)), Vector((5.05, 2.55, z0 + 7.5))
    lado = Vector((0.45, 0, 0))
    for s in (-1, 1):
        viga("trilho_skip", s0 + lado * s, s1 + lado * s, 0.14, amarelo)
    for k in range(9):
        p = s0 + (s1 - s0) * (k / 8)
        caixa("trave_skip", tuple(p), (1.0, 0.1, 0.1), amarelo, 0)
    for f in (0.35, 0.7):
        p = s0 + (s1 - s0) * f
        for s in (-1, 1):
            viga("perna_skip", (p.x + s * 0.45, p.y, z0), (p.x + s * 0.45, p.y, p.z), 0.12, amarelo)
    p = s0 + (s1 - s0) * 0.58
    caixa("cacamba", (p.x, p.y, p.z + 0.35), (0.75, 0.8, 0.55), ferro, 0.04)
    bloco("tremonha", 5.5, -2.2, z0, 1.4, 1.2, 0.9, ferro, 0.04)
    # monte de carvão ao lado
    for (x, y, r) in ((6.0, -4.4, 0.95), (5.2, -4.9, 0.75), (6.3, -5.5, 0.7), (5.6, -3.8, 0.6)):
        esfera("carvao", (x, y, z0), r, ferro, 8, 5, meia=True)

    # ---- trilhos com carro-panela de aço líquido
    for s in (-1, 1):
        caixa("trilho", (2.6, -3.75 + s * 0.38, z0 + 0.05), (8.4, 0.12, 0.1), aco, 0)
    for k in range(10):
        caixa("dormente", (-1.4 + k * 0.9, -3.75, z0 + 0.02), (0.3, 1.1, 0.05), ferro, 0)
    lx = 2.4
    bloco("carro", lx, -3.75, z0 + 0.25, 1.8, 1.0, 0.3, ferro, 0.04)
    for s in (-1, 1):
        for t in (-1, 1):
            cilindro("roda_carro", (lx + s * 0.6, -3.75 + t * 0.38, z0 + 0.22), 0.2, 0.1, aco, 10, rot=(math.radians(90), 0, 0), bevel=0)
    coluna("panela", lx, -3.75, z0 + 0.55, 0.55, 1.0, aco, 12, raio2=0.75, bevel=0.03)
    coluna("panela_borda", lx, -3.75, z0 + 1.5, 0.8, 0.12, ferro, 12, bevel=0)
    coluna("aco_liquido", lx, -3.75, z0 + 1.52, 0.65, 0.06, brasa, 12, bevel=0)

    # ---- pórtico rolante amarelo sobre o pátio de lingotes (frente, à esquerda)
    gx0, gx1, gy0, gy1, gz = -6.4, -0.6, -6.5, -4.4, 5.0
    for gx in (gx0, gx1):
        caixa("trilho_portico", (gx, (gy0 + gy1) / 2, z0 + 0.1), (0.3, gy1 - gy0 + 1.0, 0.2), ferro, 0.02)
        for gy in (gy0, gy1):
            viga("perna_portico", (gx, gy, z0 + 0.2), (gx, (gy0 + gy1) / 2 + (gy - (gy0 + gy1) / 2) * 0.35, gz), 0.28, amarelo, 0.03)
        caixa("cabeceira", (gx, (gy0 + gy1) / 2, gz + 0.15), (0.45, 1.3, 0.4), amarelo, 0.04)
        caixa("truque", (gx, (gy0 + gy1) / 2, z0 + 0.35), (0.5, gy1 - gy0 + 0.4, 0.3), amarelo, 0.03)
    for s in (-1, 1):
        caixa("viga_portico", ((gx0 + gx1) / 2, (gy0 + gy1) / 2 + s * 0.3, gz + 0.45), (gx1 - gx0 + 0.6, 0.22, 0.5), amarelo, 0.03)
    tx = -2.6
    caixa("carro_ponte", (tx, (gy0 + gy1) / 2, gz + 0.85), (0.9, 1.0, 0.45), ferro, 0.04)
    for s in (-1, 1):
        caixa("cabo", (tx + s * 0.15, (gy0 + gy1) / 2, gz - 0.7), (0.04, 0.04, 2.6), ferro, 0)
    caixa("moitao", (tx, (gy0 + gy1) / 2, gz - 2.1), (0.45, 0.35, 0.35), amarelo, 0.04)
    caixa("garra", (tx, (gy0 + gy1) / 2, gz - 2.45), (1.6, 0.5, 0.12), ferro, 0.02)

    # ---- pilhas de lingotes (cruzadas em camadas); a pilha da direita ainda em brasa no topo
    def pilha(px, py, camadas, quente):
        for c in range(camadas):
            m = brasa if (quente and c == camadas - 1) else aco
            for k in range(3):
                off = (k - 1) * 0.5
                if c % 2 == 0:
                    caixa("lingote", (px, py + off, z0 + 0.2 + c * 0.38), (1.4, 0.42, 0.34), m, 0.05)
                else:
                    caixa("lingote", (px + off, py, z0 + 0.2 + c * 0.38), (0.42, 1.4, 0.34), m, 0.05)

    pilha(-5.0, -5.4, 4, False)
    pilha(-3.4, -5.6, 3, False)
    pilha(-1.6, -6.0, 3, True)
    pilha(-4.3, -3.6, 2, False)

    return juntar("predio_steelmill")


# ================================================================ Poço de petróleo
def predio_oilwell():
    terra = mat("terra", "#8a7a58", 0.95)
    branco = mat("branco", "#e6e2d6", 0.5, 0.2)
    verm = mat("vermelho", "#b8322b", 0.6)
    ferro = mat("ferro", "#3a3b3e", 0.5, 0.6)
    amarelo = mat("amarelo", "#e0b02a", 0.5, 0.3)
    oleo = mat("oleo", "#121214", 0.1, 0.2)
    azul = mat("azul", "#2f4f7a", 0.5, 0.3)
    tijolo = mat("tijolo", "#c9b48a", 0.9)

    z0 = 0.3
    bloco("chao", 0, 0, 0, 14, 14, z0, terra, 0.12)

    # ---- cavalo-mecânico (balancim), viga ao longo de X com a cabeça para +X
    def balancim(px, py, s, ang):
        bloco("skid", px, py, z0, 5.4 * s, 1.3 * s, 0.3 * s, ferro, 0.04)
        zb = z0 + 3.2 * s
        # tripé (sansão)
        for t in (-1, 1):
            viga("sansao", (px, py + t * 0.6 * s, z0 + 0.3 * s), (px, py + t * 0.12 * s, zb - 0.2 * s), 0.2 * s, verm, 0.02)
        viga("sansao_tras", (px - 1.3 * s, py, z0 + 0.3 * s), (px, py, zb - 0.25 * s), 0.18 * s, verm, 0.02)
        caixa("mancal", (px, py, zb - 0.15 * s), (0.4 * s, 0.4 * s, 0.3 * s), ferro, 0.02)
        # viga balancim inclinada
        L = 4.6 * s
        ca, sa = math.cos(ang), math.sin(ang)
        bxc = px + 0.3 * s
        caixa("balancim", (bxc, py, zb + 0.1 * s), (L, 0.32 * s, 0.42 * s), ferro, 0.03, rot=(0, -ang, 0))
        # cabeça de cavalo (arco) na ponta +X
        ex, ez = bxc + ca * L / 2, zb + 0.1 * s + sa * L / 2
        R = 1.0 * s
        cx = ex - 0.35 * s
        pts = [(cx - 0.25 * s, ez + 0.55 * s)]
        for k in range(8):
            a = math.radians(50 - k * 17)
            pts.append((cx + R * math.cos(a), ez + R * math.sin(a)))
        pts.append((cx - 0.25 * s, pts[-1][1]))
        prisma("cabeca", pts, py - 0.24 * s, py + 0.24 * s, verm, bevel=0.03)
        # haste polida e cabeça do poço
        rx = cx + R
        caixa("cabresto", (rx + 0.02, py, ez - 0.4 * s), (0.04, 0.04, 0.8 * s), ferro, 0)
        tubo("haste", (rx, py, ez - 0.8 * s), (rx, py, z0 + 0.9 * s), 0.05 * s, branco, 6)
        coluna("poco_base", rx, py, z0, 0.38 * s, 0.25 * s, ferro, 10)
        coluna("poco", rx, py, z0 + 0.25 * s, 0.2 * s, 0.75 * s, amarelo, 10)
        tubo("poco_t", (rx - 0.5 * s, py, z0 + 0.6 * s), (rx + 0.5 * s, py, z0 + 0.6 * s), 0.12 * s, amarelo, 8)
        cilindro("volante", (rx, py - 0.3 * s, z0 + 0.6 * s), 0.18 * s, 0.05, verm, 10, rot=(math.radians(90), 0, 0), bevel=0)
        # poça de óleo em volta do poço
        coluna("poca", rx + 0.3 * s, py - 0.4 * s, z0, 0.9 * s, 0.03, oleo, 14, bevel=0)
        # caixa de redução, manivelas com contrapeso e bielas até a ponta traseira da viga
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
        # motor com protetor de correia
        bloco("motor", gx - 0.2 * s, py + 0.95 * s, z0, 0.7 * s, 0.55 * s, 0.6 * s, amarelo, 0.04)
        caixa("correia", (gx, py + 0.6 * s, gz - 0.1 * s), (0.8 * s, 0.12 * s, 0.7 * s), amarelo, 0.03)
        return rx

    r1 = balancim(-1.8, -3.5, 1.0, math.radians(6))
    r2 = balancim(-1.0, 1.5, 0.8, math.radians(-8))

    # ---- tanques brancos com faixa vermelha
    def tanque(tx, ty, r, h):
        coluna("tanque_base", tx, ty, z0, r + 0.25, 0.25, tijolo, 20, bevel=0.03)
        coluna("tanque", tx, ty, z0 + 0.25, r, h, branco, 20, bevel=0)
        coluna("tanque_faixa", tx, ty, z0 + 0.25 + h * 0.55, r + 0.04, h * 0.18, verm, 20, bevel=0)
        coluna("tanque_aba", tx, ty, z0 + 0.25 + h, r + 0.12, 0.18, ferro, 20, bevel=0.02)
        coluna("tanque_teto", tx, ty, z0 + 0.43 + h, r + 0.05, 0.6, branco, 20, bevel=0.02, raio2=r * 0.35)
        coluna("tanque_respiro", tx, ty, z0 + 1.03 + h, 0.2, 0.3, ferro, 8, bevel=0)
        # guarda-corpo no topo (postes e corrimão) no trecho da frente, onde chega a escada
        topo = []
        for k in range(8):
            a = math.radians(-120 + k * 14)
            p = (tx + math.cos(a) * (r - 0.05), ty + math.sin(a) * (r - 0.05))
            caixa("guarda", (p[0], p[1], z0 + h + 0.7), (0.06, 0.06, 0.55), amarelo, 0)
            topo.append(p)
        for p, q in zip(topo, topo[1:]):
            viga("guarda_corrimao", (p[0], p[1], z0 + h + 0.97), (q[0], q[1], z0 + h + 0.97), 0.06, amarelo)
        # escada inclinada encostada no costado (lado da frente)
        a0, a1 = math.radians(-150), math.radians(-60)
        p0 = Vector((tx + math.cos(a0) * (r + 0.25), ty + math.sin(a0) * (r + 0.25), z0))
        p1 = Vector((tx + math.cos(a1) * (r + 0.25), ty + math.sin(a1) * (r + 0.25), z0 + h + 0.4))
        viga("escada", p0, p1, 0.12, ferro, esp2=0.12)
        viga("escada_corrimao", p0 + Vector((0, 0, 0.7)), p1 + Vector((0, 0, 0.7)), 0.06, amarelo)
        for k in range(1, 5):
            f = k / 5
            q = p0 + (p1 - p0) * f
            caixa("escada_poste", (q.x, q.y, q.z + 0.35), (0.05, 0.05, 0.7), amarelo, 0)

    tanque(4.4, 3.9, 2.0, 4.3)
    tanque(4.8, -1.3, 1.6, 3.3)

    # ---- dutos amarelos sobre suportes baixos, ligando os poços aos tanques
    zp = z0 + 0.45
    rotas = [
        [(r1 + 0.5, -3.5), (4.8, -3.5), (4.8, -2.85)],
        [(r2 + 0.4, 1.5), (2.0, 1.5), (2.0, 3.9), (2.45, 3.9)],
        [(4.4, 1.85), (4.4, 0.35)],
    ]
    for rota in rotas:
        for (ax, ay), (bx, by) in zip(rota, rota[1:]):
            tubo("duto", (ax, ay, zp), (bx, by, zp), 0.16, amarelo, 8)
            L = math.hypot(bx - ax, by - ay)
            for k in range(1, int(L / 1.4) + 1):
                f = k / (int(L / 1.4) + 1)
                bloco("suporte", ax + (bx - ax) * f, ay + (by - ay) * f, z0, 0.3, 0.3, 0.3, ferro, 0.02)
        for (ax, ay) in rota[1:-1]:
            esfera("cotovelo", (ax, ay, zp), 0.21, amarelo, 8, 5)
    cilindro("valvula", (4.4, 1.1, zp + 0.35), 0.28, 0.06, verm, 12, bevel=0)
    tubo("valvula_haste", (4.4, 1.1, zp), (4.4, 1.1, zp + 0.35), 0.05, ferro, 6)
    cilindro("valvula", (3.4, -3.5, zp + 0.35), 0.24, 0.06, verm, 12, bevel=0)
    tubo("valvula_haste", (3.4, -3.5, zp), (3.4, -3.5, zp + 0.35), 0.05, ferro, 6)

    # ---- torre de perfuração vermelha e branca (fundo, à esquerda)
    dx, dy, dh = -4.5, 4.6, 10.6
    rb, rt = 1.6, 0.35
    cantos = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for c in cantos:
        viga("perna_torre", (dx + c[0] * rb, dy + c[1] * rb, z0), (dx + c[0] * rt, dy + c[1] * rt, z0 + dh), 0.22, verm, 0.02)
        coluna("sapata", dx + c[0] * rb, dy + c[1] * rb, z0, 0.3, 0.3, ferro, 8, bevel=0.02)
    niveis = [0.12, 0.3, 0.48, 0.66, 0.84]
    for i, f in enumerate(niveis + [1.0]):
        r = rb + (rt - rb) * f
        z = z0 + dh * f
        for k in range(4):
            a, b = cantos[k], cantos[(k + 1) % 4]
            viga("trave_torre", (dx + a[0] * r, dy + a[1] * r, z), (dx + b[0] * r, dy + b[1] * r, z), 0.13, branco if i % 2 else verm)
    for i in range(len(niveis)):
        fa = niveis[i]
        fb = niveis[i + 1] if i + 1 < len(niveis) else 1.0
        ra, rb2 = rb + (rt - rb) * fa, rb + (rt - rb) * fb
        za, zb2 = z0 + dh * fa, z0 + dh * fb
        for k in range(4):
            a, b = cantos[k], cantos[(k + 1) % 4]
            viga("diagonal", (dx + a[0] * ra, dy + a[1] * ra, za), (dx + b[0] * rb2, dy + b[1] * rb2, zb2), 0.08, branco)
    # piso de sonda, coroa e cabo
    bloco("piso_sonda", dx, dy, z0 + 1.1, 3.0, 3.0, 0.25, ferro, 0.04)
    for s in (-1, 1):
        caixa("guarda_piso", (dx, dy - 1.5, z0 + 1.65), (3.0, 0.06, 0.06), amarelo, 0)
        caixa("guarda_poste", (dx + s * 1.45, dy - 1.5, z0 + 1.5), (0.06, 0.06, 0.4), amarelo, 0)
    bloco("coroa", dx, dy, z0 + dh, 1.1, 1.1, 0.45, ferro, 0.04)
    bloco("coroa_topo", dx, dy, z0 + dh + 0.45, 0.7, 0.5, 0.25, amarelo, 0.03)
    caixa("cabo", (dx, dy, z0 + dh / 2 + 1.2), (0.05, 0.05, dh - 2.5), ferro, 0)
    caixa("catarina", (dx, dy, z0 + 4.0), (0.45, 0.3, 0.6), amarelo, 0.03)
    coluna("cano_sonda", dx, dy, z0 + 1.35, 0.12, 2.3, branco, 8, bevel=0)
    esfera("luz_topo", (dx, dy, z0 + dh + 0.85), 0.18, verm, 8, 5)
    # rampa de canos e canos deitados ao lado da torre
    viga("rampa", (dx + 1.5, dy - 1.4, z0 + 1.2), (dx + 3.4, dy - 2.2, z0 + 0.1), 0.5, ferro, esp2=0.12)
    for k in range(4):
        tubo("cano_deitado", (dx + 2.0, dy + 0.1 + k * 0.28 - 0.4, z0 + 0.15 + (k % 2) * 0.12),
             (dx + 4.6, dy + 0.1 + k * 0.28 - 0.4, z0 + 0.15 + (k % 2) * 0.12), 0.12, branco, 8)

    # ---- casa de bombas de tijolo com telhado vermelho (esquerda)
    hx, hy = -5.5, -0.2
    bloco("casa", hx, hy, z0, 2.4, 3.0, 2.2, tijolo, 0.05)
    bloco("casa_rodape", hx, hy, z0, 2.55, 3.15, 0.35, ferro, 0.04)
    telhado_perfil("casa_telhado", hx, hy, z0 + 2.2, [(-1.2, 0), (0, 1.1), (1.2, 0)], 3.0, verm, tijolo, esp=0.18, beiral=0.25)
    caixa("casa_porta", (hx + 1.22, hy - 0.3, z0 + 0.95), (0.1, 0.9, 1.6), ferro, 0.02)
    caixa("casa_janela", (hx, hy - 1.52, z0 + 1.35), (0.9, 0.1, 0.7), ferro, 0.02)
    caixa("casa_verga", (hx, hy - 1.55, z0 + 1.78), (1.1, 0.12, 0.14), branco, 0)
    coluna("casa_exaustor", hx - 0.5, hy + 0.8, z0 + 2.5, 0.18, 1.2, ferro, 8, bevel=0)

    # ---- tambores de óleo azuis (frente, à direita)
    def tambor(x, y, deitado=False, z=0.0):
        if deitado:
            cilindro("tambor", (x, y, z0 + z + 0.38), 0.38, 1.0, azul, 12, rot=(0, math.radians(90), 0), bevel=0.02)
            for o in (-0.3, 0.3):
                cilindro("tambor_aro", (x + o, y, z0 + z + 0.38), 0.4, 0.06, ferro, 12, rot=(0, math.radians(90), 0), bevel=0)
        else:
            coluna("tambor", x, y, z0 + z, 0.38, 1.0, azul, 12, bevel=0.02)
            for o in (0.3, 0.7):
                coluna("tambor_aro", x, y, z0 + z + o, 0.4, 0.06, ferro, 12, bevel=0)
            coluna("tambor_tampa", x, y, z0 + z + 1.0, 0.3, 0.02, oleo, 12, bevel=0)

    bloco("palete", 4.9, -5.4, z0, 2.6, 1.8, 0.18, tijolo, 0.03)
    for (x, y) in ((4.2, -5.0), (5.0, -5.0), (5.8, -5.0), (4.6, -5.8), (5.4, -5.8)):
        tambor(x, y, z=0.18)
    tambor(4.6, -5.4, z=1.18)
    tambor(2.6, -6.2, deitado=True)
    tambor(1.7, -5.7)
    coluna("poca2", 2.4, -6.0, z0, 0.6, 0.03, oleo, 12, bevel=0)

    return juntar("predio_oilwell")


# ================================================================ Casa da Moeda
def predio_mint():
    marmore = mat("marmore", "#f3eddd", 0.45)
    pedra = mat("pedra", "#d2c7ac", 0.85)
    telha = mat("telha", "#a83a2e", 0.7)
    ouro = mat("ouro", "#e2b84a", 0.3, 0.9)
    madeira = mat("madeira", "#7a5a32", 0.8)
    aco = mat("aco", "#7d8288", 0.35, 0.8)
    vidro = mat("vidro", "#2a3a4a", 0.25, 0.3)
    verde = mat("verde", "#5f9a3e", 0.85)

    z0 = 0.3
    bloco("praca", 0, 0, 0, 14, 14, z0, pedra, 0.12)
    # pódio com escadaria na frente
    py0, py1, ph = -3.1, 6.1, 1.1
    bloco("podio", 0, (py0 + py1) / 2, z0, 11.2, py1 - py0, ph, pedra, 0.08)
    bloco("podio_friso", 0, (py0 + py1) / 2, z0 + ph - 0.15, 11.4, py1 - py0 + 0.2, 0.15, marmore, 0.03)
    zt = z0 + ph
    for i in range(5):
        bloco("degrau", 0, py0 - 0.25 * (i + 1), z0, 6.4, 0.5 * (i + 1), ph * (5 - i) / 5, marmore, 0.03)
    for sx in (-1, 1):
        bloco("mureta", sx * 3.5, py0 - 1.25, z0, 0.6, 2.5, ph + 0.25, pedra, 0.05)
        bloco("mureta_topo", sx * 3.5, py0 - 1.25, z0 + ph + 0.25, 0.75, 2.6, 0.12, marmore, 0.03)

    # cela (corpo do templo)
    cy0, cy1, chh = -0.6, 5.4, 4.6
    cyc = (cy0 + cy1) / 2
    bloco("cela_base", 0, cyc, zt, 8.9, cy1 - cy0 + 0.2, 0.4, pedra, 0.04)
    bloco("cela", 0, cyc, zt + 0.4, 8.6, cy1 - cy0, chh - 0.4, marmore, 0.05)
    # janelas laterais com moldura de ouro e pilastras
    for sx in (-1, 1):
        for k in range(4):
            y = cy0 + 0.5 + k * (cy1 - cy0 - 1.0) / 3
            bloco("pilastra", sx * 4.32, y, zt + 0.4, 0.15, 0.45, chh - 0.4, pedra, 0)
        for k in range(3):
            y = cy0 + 0.5 + (k + 0.5) * (cy1 - cy0 - 1.0) / 3
            caixa("janela_ouro", (sx * 4.31, y, zt + 2.4), (0.1, 0.95, 2.0), ouro, 0)
            caixa("janela", (sx * 4.35, y, zt + 2.4), (0.08, 0.7, 1.75), vidro, 0)
            caixa("janela_verga", (sx * 4.36, y, zt + 3.55), (0.15, 1.15, 0.2), pedra, 0.02)
    # porta-cofre redonda na fachada
    fy = cy0
    vz = zt + 1.55
    cilindro("cofre_moldura", (0, fy - 0.08, vz), 1.5, 0.16, pedra, 24, rot=(math.radians(90), 0, 0), bevel=0.03)
    cilindro("cofre_aro", (0, fy - 0.18, vz), 1.32, 0.12, ouro, 24, rot=(math.radians(90), 0, 0), bevel=0.02)
    cilindro("cofre", (0, fy - 0.3, vz), 1.18, 0.24, aco, 24, rot=(math.radians(90), 0, 0), bevel=0.04)
    cilindro("cofre_miolo", (0, fy - 0.45, vz), 0.55, 0.1, aco, 20, rot=(math.radians(90), 0, 0), bevel=0.02)
    cilindro("cofre_eixo", (0, fy - 0.55, vz), 0.16, 0.2, ouro, 12, rot=(math.radians(90), 0, 0), bevel=0.02)
    for k in range(3):
        a = k * math.pi / 3
        caixa("cofre_raio", (0, fy - 0.58, vz), (1.6, 0.08, 0.1), ouro, 0.0, rot=(0, a, 0))
    for k in range(3):
        a = k * math.pi / 3
        for s in (-1, 1):
            esfera("cofre_pega", (s * 0.8 * math.cos(a), fy - 0.58, vz + s * 0.8 * math.sin(a)), 0.1, ouro, 8, 5)
    for k in range(10):
        a = k * math.tau / 10
        cilindro("cofre_rebite", (math.cos(a) * 0.95, fy - 0.43, vz + math.sin(a) * 0.95), 0.07, 0.06, ouro, 6, rot=(math.radians(90), 0, 0), bevel=0)
    for s in (-1, 1):
        caixa("dobradica", (1.25, fy - 0.3, vz + s * 0.6), (0.3, 0.2, 0.25), aco, 0.03)
    # placas de ouro (nichos) nas laterais da fachada
    for sx in (-1, 1):
        caixa("nicho", (sx * 2.9, fy - 0.04, zt + 2.0), (0.9, 0.1, 1.9), vidro, 0.02)
        caixa("nicho_aro", (sx * 2.9, fy - 0.02, zt + 2.0), (1.1, 0.06, 2.1), ouro, 0.02)

    # pórtico: colunas com vão maior no meio (para ver o cofre)
    coly = -2.35
    zc = zt + 0.25
    colh = 4.15
    bloco("piso_portico", 0, (coly + cy0) / 2 - 0.2, zt, 9.2, cy0 - coly + 1.2, 0.25, marmore, 0.03)
    for x in (-3.9, -2.6, -1.35, 1.35, 2.6, 3.9):
        coluna("col_base", x, coly, zc, 0.42, 0.28, pedra, 12, bevel=0)
        coluna("coluna", x, coly, zc + 0.28, 0.3, colh - 0.56, marmore, 12, bevel=0, raio2=0.27)
        coluna("col_anel", x, coly, zc + colh - 0.4, 0.3, 0.1, ouro, 12, bevel=0)
        bloco("capitel", x, coly, zc + colh - 0.28, 0.75, 0.75, 0.28, pedra, 0.04)
    ze = zc + colh
    ey0, ey1 = coly - 0.6, cy1 + 0.2
    bloco("arquitrave", 0, (ey0 + ey1) / 2, ze, 9.4, ey1 - ey0, 0.55, marmore, 0.04)
    caixa("friso_ouro", (0, ey0 - 0.03, ze + 0.32), (9.4, 0.08, 0.16), ouro, 0)
    for sx in (-1, 1):
        caixa("friso_ouro", (sx * 4.73, (ey0 + ey1) / 2, ze + 0.32), (0.08, ey1 - ey0, 0.16), ouro, 0)
    bloco("cornija", 0, (ey0 + ey1) / 2, ze + 0.55, 9.8, ey1 - ey0 + 0.4, 0.22, pedra, 0.04)
    zr = ze + 0.77
    telhado_perfil("telhado", 0, (ey0 + ey1) / 2, zr, [(-4.9, 0), (0, 1.9), (4.9, 0)], ey1 - ey0 + 0.4, telha, marmore,
                   esp=0.24, beiral=0.25)
    # moeda de ouro no frontão
    fz = ey0 - 0.2 - 0.25
    cilindro("moeda", (0, fz, zr + 0.75), 0.6, 0.12, ouro, 20, rot=(math.radians(90), 0, 0), bevel=0.02)
    cilindro("moeda_miolo", (0, fz - 0.08, zr + 0.75), 0.4, 0.06, ouro, 20, rot=(math.radians(90), 0, 0), bevel=0.01)
    for sx in (-1, 1):
        caixa("ramo", (sx * 1.1, fz + 0.02, zr + 0.55), (0.9, 0.08, 0.14), ouro, 0.02, rot=(0, sx * math.radians(-18), 0))
    # acrotérios dourados
    esfera("acroterio", (0, ey0 - 0.1, zr + 2.05), 0.22, ouro, 10, 6)
    for sx in (-1, 1):
        esfera("acroterio", (sx * 4.8, ey0 - 0.1, zr + 0.2), 0.18, ouro, 10, 6)

    # tambor e cúpula dourada atrás do frontão
    dyc = 3.4
    coluna("tambor", 0, dyc, zr + 0.6, 1.75, 1.9, marmore, 20, bevel=0.02)
    for k in range(10):
        a = k * math.tau / 10
        bloco("tambor_pilar", math.cos(a) * 1.75, dyc + math.sin(a) * 1.75, zr + 0.75, 0.22, 0.22, 1.6, pedra, 0, rz=a)
    coluna("tambor_cinta", 0, dyc, zr + 2.5, 1.9, 0.2, pedra, 20, bevel=0.02)
    esfera("cupula", (0, dyc, zr + 2.7), 1.65, ouro, 20, 10, meia=True)
    coluna("lanterna", 0, dyc, zr + 4.3, 0.35, 0.45, marmore, 10, bevel=0.02)
    esfera("pinaculo", (0, dyc, zr + 4.95), 0.2, ouro, 8, 5)

    # caixotes de moedas (frente, à esquerda) e barras de ouro (frente, à direita)
    def caixote(x, y, rz=0.0, cheio=True):
        bloco("caixote", x, y, z0, 1.2, 0.95, 0.75, madeira, 0.05, rz=rz)
        for s in (-1, 1):
            caixa("caixote_ripa", (x + s * 0.45 * math.cos(rz), y + s * 0.45 * math.sin(rz), z0 + 0.38), (0.12, 1.0, 0.8), pedra, 0.0, rot=(0, 0, rz))
        if cheio:
            bloco("moedas", x, y, z0 + 0.72, 1.05, 0.8, 0.12, ouro, 0.04, rz=rz)
            for (ox, oy) in ((-0.2, 0.1), (0.15, -0.15), (0.3, 0.2)):
                cilindro("moeda_solta", (x + ox, y + oy, z0 + 0.9), 0.16, 0.05, ouro, 10, rot=(math.radians(15), 0, 0), bevel=0)

    caixote(-4.9, -5.0)
    caixote(-5.3, -6.2, math.radians(12))
    bloco("caixote_tampa", -3.8, -6.2, z0, 1.2, 0.95, 0.12, madeira, 0.03, rz=math.radians(-25))
    for (x, y) in ((-3.7, -5.3), (-3.4, -5.6), (-3.9, -6.6)):
        cilindro("moeda_chao", (x, y, z0 + 0.03), 0.17, 0.05, ouro, 10, bevel=0)

    def barras(x, y):
        for c, nb in enumerate((3, 2, 1)):
            for k in range(nb):
                off = (k - (nb - 1) / 2) * 0.55
                coluna("barra", x + off, y, z0 + c * 0.3, 0.32, 0.3, ouro, 4, bevel=0, raio2=0.24)

    barras(4.8, -5.0)
    barras(5.2, -6.3)
    caixote(3.6, -6.3, math.radians(-10))

    # canteiros com sebes e árvores podadas nas laterais da escadaria
    for sx in (-1, 1):
        bloco("canteiro", sx * 6.25, 1.4, z0, 1.3, 9.0, 0.4, pedra, 0.04)
        bloco("grama", sx * 6.25, 1.4, z0 + 0.4, 1.1, 8.8, 0.05, verde, 0.0)
        for k in range(6):
            esfera("sebe", (sx * 6.25, -2.4 + k * 1.5, z0 + 0.8), 0.5, verde, 8, 5)
        coluna("vaso", sx * 4.4, -6.3, z0, 0.35, 0.5, pedra, 10, bevel=0.03)
        coluna("topiaria", sx * 4.4, -6.3, z0 + 0.5, 0.42, 1.3, verde, 10, raio2=0.05, bevel=0.02)
        # postes de luz dourados ao pé da escada
        coluna("poste_base", sx * 3.5, -4.0, z0 + ph + 0.37, 0.12, 0.1, aco, 8, bevel=0)
        coluna("poste", sx * 3.5, -4.0, z0 + ph + 0.37, 0.06, 1.4, aco, 8, bevel=0)
        esfera("lampada", (sx * 3.5, -4.0, z0 + ph + 1.9), 0.2, ouro, 10, 6)

    return juntar("predio_mint")


MODELOS = {
    "predio_farm": predio_farm,
    "predio_steelmill": predio_steelmill,
    "predio_oilwell": predio_oilwell,
    "predio_mint": predio_mint,
}
