# 7x Kingdom — prédios de economia por faixa de nível: o jogo procura predio_<tipo>_<faixa> e cai no
# predio_<tipo> genérico (economia.py) se não achar. Aqui ficam a versão do começo (faixa 1, níveis 1–4) e a
# do fim (faixa 5, nível 20+) de cada um; a versão genérica continua valendo para as faixas do meio.
# Todos ocupam o mesmo lote de 14 × 14 studs do genérico. Frente em -Y (ver base.py).
# Sem textos, bandeiras ou símbolos nacionais.
import math
import os
import sys

from mathutils import Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(AQUI))
sys.path.insert(0, AQUI)
from base import (bloco, caixa, cilindro, coluna, esfera, juntar, mat, telhado)  # noqa: E402
from economia import cerca, prisma, telhado_perfil, tubo, viga  # noqa: E402
from qg_niveis import (arvore, balaustrada, barra, bx, coluna_classica, cx, fonte, montar,  # noqa: E402
                       poste_luz, telhado_placas)

RX = math.pi / 2  # gira um cilindro para deitar o eixo em Y (rot=(RX, 0, 0)) ou em X (rot=(0, RX, 0))


# ---------------------------------------------------------------- ajudantes deste arquivo
def roda(nome, x, y, z, r, larg, m, eixo="x", lados=12, bevel=0.03):
    """Roda/disco com o eixo em X (padrão) ou em Y."""
    rot = (0, RX, 0) if eixo == "x" else (RX, 0, 0)
    return cilindro(nome, (x, y, z), r, larg, m, lados, rot=rot, bevel=bevel)


def caibro_agua(nome, x, y, z_alto, z_baixo, larg, prof, m, esp=0.18, eixo="y"):
    """Telhado de uma água: placa de largura larg (X) que desce de z_alto (fundo, +Y) a z_baixo (frente, -Y)
    ao longo da profundidade prof (Y), centrada em (x, y). eixo='x': desce para +X ao longo de prof (X) e
    larg fica em Y."""
    a = math.atan2(z_alto - z_baixo, prof)
    L = math.hypot(prof, z_alto - z_baixo)
    if eixo == "x":
        return cx(nome, (x, y, (z_alto + z_baixo) / 2 + esp / 2), (L, larg, esp), m, 0.04, rot=(0, a, 0))
    return cx(nome, (x, y, (z_alto + z_baixo) / 2 + esp / 2), (larg, L, esp), m, 0.04, rot=(a, 0, 0))


def barril(x, y, z0, m, aro, tampa=None, s=1.0):
    """Barril de madeira (ou tambor) em pé com dois aros."""
    coluna("barril", x, y, z0, 0.34 * s, 0.9 * s, m, 10, bevel=0.03, raio2=0.3 * s)
    for f in (0.2, 0.72):
        coluna("barril_aro", x, y, z0 + f * 0.9 * s, 0.35 * s - f * 0.04 * s, 0.07 * s, aro, 10, bevel=0)
    if tampa is not None:
        coluna("barril_tampa", x, y, z0 + 0.9 * s, 0.26 * s, 0.02, tampa, 10, bevel=0)


def pilha_barras(x, y, z0, m, camadas=3, n0=4, comp=0.62):
    """Pirâmide de barras de ouro (trapézio deitado ao longo de Y), camadas cruzadas como no cofre."""
    perfil = [(-0.17, 0), (0.17, 0), (0.13, 0.17), (-0.13, 0.17)]
    for c in range(camadas):
        n = n0 - c
        for k in range(n):
            off = (k - (n - 1) / 2) * 0.38
            prisma("barra_ouro", perfil, -comp / 2, comp / 2, m, (x + off, y, z0 + c * 0.17), bevel=0.0)


def anel(nome, x, y, z0, r, alt, esp, m, n=20):
    """Anel oco (parede fina) feito de n placas em volta de (x, y): borda de tanque, guarda-corpo cheio."""
    lado = 2 * r * math.tan(math.pi / n) + 0.02
    for k in range(n):
        a = k / n * math.tau
        cx(nome, (x + math.cos(a) * r, y + math.sin(a) * r, z0 + alt / 2), (esp, lado, alt), m, 0.0, rot=(0, 0, a))


def chama(x, y, z, m, s=1.0):
    """Labareda estilizada (cones e bola que brilham)."""
    coluna("chama", x, y, z + 0.1 * s, 0.36 * s, 1.0 * s, m, 8, bevel=0, raio2=0.02)
    esfera("chama_bola", (x, y, z + 0.22 * s), 0.38 * s, m, 8, 5)
    coluna("chama2", x + 0.12 * s, y - 0.05 * s, z + 0.2 * s, 0.18 * s, 1.05 * s, m, 6, bevel=0, raio2=0.01)
    coluna("chama3", x - 0.1 * s, y + 0.08 * s, z + 0.1 * s, 0.16 * s, 0.75 * s, m, 6, bevel=0, raio2=0.01)


def telhado_x(nome, x, y, z0, comp, vao, alt, m_telha, m_oitao, esp=0.2, beiral=0.3):
    """Telhado de duas águas com a cumeeira ao longo de X (oitões nas laterais ±X) e beiral saliente."""
    telhado_placas(nome, x, y, z0, comp, vao, alt, m_telha, m_oitao, beiral=beiral, esp=esp, eixo="x")


# ================================================================ Fazenda — faixa 1: sítio de família
def predio_farm_1():
    terra = mat("terra", "#a48c5c", 0.95)
    solo = mat("solo", "#6b4a2e", 1.0)
    madeira = mat("madeira", "#8f5f36", 0.85)
    palha = mat("palha", "#dcb85e", 0.95)
    pedra = mat("pedra", "#9c968a", 0.9)
    verde = mat("verde", "#6fa83e", 0.85)
    branco = mat("branco", "#efe6d0", 0.7)
    verm = mat("celeiro", "#b8392b", 0.8)

    z0 = 0.3
    bloco("chao", 0, 0, 0, 14, 14, z0, terra, 0.12)
    # gramado quase todo o lote; o terreiro de terra batida fica na frente do paiol
    for (gx, gy, sx, sy) in ((-3.6, 0.2, 6.6, 13.4), (3.6, 4.6, 6.6, 4.6), (5.4, -4.4, 3.0, 5.0)):
        bloco("grama", gx, gy, z0, sx, sy, 0.05, verde, 0.0)
    bloco("caminho", 1.9, -5.0, z0, 1.6, 4.0, 0.03, solo, 0.0)

    # ---- paiol pequeno de tábuas com telhado de palha (oitão para a frente)
    bxc, byc, W, D, H = 2.6, 1.0, 4.0, 4.2, 2.3
    fy = byc - D / 2
    bloco("alicerce", bxc, byc, z0, W + 0.3, D + 0.3, 0.35, pedra, 0.05)
    bloco("paiol", bxc, byc, z0 + 0.35, W, D, H - 0.35, madeira, 0.03)
    # mata-juntas escuras (tábuas) na frente e na lateral +X
    for k in range(7):
        xx = bxc - W / 2 + 0.3 + k * (W - 0.6) / 6
        cx("ripa", (xx, fy - 0.04, z0 + 0.35 + (H - 0.35) / 2), (0.07, 0.06, H - 0.4), solo, 0)
    for k in range(6):
        yy = byc - D / 2 + 0.3 + k * (D - 0.6) / 5
        cx("ripa", (bxc + W / 2 + 0.04, yy, z0 + 0.35 + (H - 0.35) / 2), (0.06, 0.07, H - 0.4), solo, 0)
    w2 = W / 2
    telhado_perfil("telhado", bxc, byc, z0 + H, [(-w2, 0), (0, 1.9), (w2, 0)], D, palha, madeira, esp=0.38, beiral=0.4,
                   ext=0.5)
    cx("cumeeira", (bxc, byc, z0 + H + 2.2), (0.36, D + 0.9, 0.3), palha, 0.12)
    # porta de duas folhas com travessa em Z
    pz = z0 + 0.35
    cx("batente", (bxc, fy - 0.05, pz + 0.85), (1.9, 0.1, 1.75), solo, 0.02)
    for sx in (-1, 1):
        cxp = bxc + sx * 0.42
        cx("folha", (cxp, fy - 0.11, pz + 0.8), (0.78, 0.08, 1.6), madeira, 0.02)
        for zz in (0.25, 1.35):
            cx("travessa", (cxp, fy - 0.16, pz + zz), (0.78, 0.05, 0.12), solo, 0)
        cx("diagonal", (cxp, fy - 0.16, pz + 0.8), (1.25, 0.05, 0.12), solo, 0, rot=(0, sx * math.radians(55), 0))
    # janelinha do sótão com feno
    cx("sotao", (bxc, fy - 0.03, z0 + H + 0.6), (0.7, 0.1, 0.6), solo, 0.02)
    cx("feno_sotao", (bxc, fy - 0.1, z0 + H + 0.42), (0.6, 0.25, 0.25), palha, 0.06)
    # janela com postigo na lateral
    cx("janela", (bxc + w2 + 0.05, byc + 0.6, z0 + 1.4), (0.06, 0.7, 0.6), solo, 0.01)
    cx("postigo", (bxc + w2 + 0.3, byc + 1.15, z0 + 1.4), (0.5, 0.06, 0.62), madeira, 0.01,
       rot=(0, 0, math.radians(-60)))
    # telheiro de lenha na lateral (+X)
    for yy in (byc - 1.6, byc + 1.6):
        bx("esteio", bxc + w2 + 1.3, yy, z0, 0.16, 0.16, 1.5, madeira, 0.02)
    caibro_agua("telheiro", bxc + w2 + 0.75, byc, z0 + 2.0, z0 + 1.45, 3.8, 1.5, palha, esp=0.2, eixo="x")
    montar(lambda: [cilindro("lenha", (0, 0.0, 0.17 + r * 0.3), 0.15, 0.9, madeira, 6, rot=(0, RX, 0), bevel=0)
                    for r in range(3)], bxc + w2 + 0.65, byc - 0.8, z0, math.pi / 2)
    montar(lambda: [cilindro("lenha", (0, 0.0, 0.17 + r * 0.3), 0.15, 0.9, madeira, 6, rot=(0, RX, 0), bevel=0)
                    for r in range(2)], bxc + w2 + 0.65, byc + 0.4, z0, math.pi / 2)

    # ---- casinha caiada com telhado de palha (frente, à esquerda)
    hx, hy, HW, HD, HH = -3.8, -3.6, 3.4, 2.6, 1.8
    bloco("casa_alicerce", hx, hy, z0, HW + 0.2, HD + 0.2, 0.3, pedra, 0.04)
    bloco("casa", hx, hy, z0 + 0.3, HW, HD, HH - 0.3, branco, 0.04)
    telhado_x("casa_telhado", hx, hy, z0 + HH, HW, HD, 1.4, palha, branco, esp=0.32, beiral=0.35)
    cx("casa_porta", (hx + 0.5, hy - HD / 2 - 0.04, z0 + 0.95), (0.6, 0.08, 1.2), madeira, 0.02)
    for xx in (hx - 0.8,):
        cx("casa_janela", (xx, hy - HD / 2 - 0.04, z0 + 1.15), (0.55, 0.08, 0.5), solo, 0.01)
        cx("casa_floreira", (xx, hy - HD / 2 - 0.15, z0 + 0.82), (0.7, 0.22, 0.16), madeira, 0.02)
        for k in range(3):
            esfera("flor", (xx - 0.22 + k * 0.22, hy - HD / 2 - 0.15, z0 + 0.95), 0.1, verm, 6, 4)
    cx("casa_janela_lado", (hx - HW / 2 - 0.04, hy, z0 + 1.15), (0.08, 0.5, 0.5), solo, 0.01)
    bloco("casa_chamine", hx - 1.1, hy + 0.5, z0 + 1.6, 0.45, 0.45, 1.7, pedra, 0.03)
    # banco e varal
    bx("banco", hx + 1.4, hy - 1.8, z0, 0.9, 0.3, 0.4, madeira, 0.02)

    # ---- uma roça de trigo e verduras com cerca de varas (fundo, à esquerda)
    fx0, fx1, fy0, fy1 = -6.3, -1.0, 0.0, 6.2
    bloco("roca", (fx0 + fx1) / 2, (fy0 + fy1) / 2, z0 + 0.05, fx1 - fx0, fy1 - fy0, 0.06, solo, 0.0)
    for i in range(4):
        x = fx0 + 0.75 + i * 1.25
        bx("leira", x, (fy0 + fy1) / 2, z0 + 0.1, 0.8, fy1 - fy0 - 0.5, 0.14, solo, 0.05)
        zc = z0 + 0.24
        if i < 2:
            for j in range(4):
                bx("trigo", x, fy0 + 0.95 + j * 1.45, zc, 0.66, 1.25, 0.55 + 0.08 * (j % 2), palha, 0.1)
        else:
            for j in range(7):
                esfera("repolho", (x, fy0 + 0.65 + j * 0.82, zc + 0.15), 0.27, verde, 8, 5)
    # espantalho no meio do trigo
    sxp, syp = fx0 + 1.4, 3.2
    bx("espantalho_vara", sxp, syp, z0 + 0.2, 0.1, 0.1, 2.0, madeira, 0)
    cx("espantalho_braco", (sxp, syp, z0 + 1.65), (1.3, 0.08, 0.08), madeira, 0)
    cx("espantalho_roupa", (sxp, syp, z0 + 1.4), (0.55, 0.3, 0.75), verm, 0.06)
    esfera("espantalho_cabeca", (sxp, syp, z0 + 2.05), 0.2, palha, 8, 5)
    coluna("espantalho_chapeu", sxp, syp, z0 + 2.15, 0.34, 0.05, palha, 10, bevel=0)
    coluna("espantalho_copa", sxp, syp, z0 + 2.18, 0.17, 0.22, palha, 8, bevel=0, raio2=0.1)
    # cerca de varas (madeira crua) com porteira aberta
    cerca("cerca", fx0 - 0.25, fy0 - 0.3, -3.0, fy0 - 0.3, z0, madeira, passo=1.2, alt=0.8)
    cerca("cerca", -2.0, fy0 - 0.3, fx1 + 0.25, fy0 - 0.3, z0, madeira, passo=1.2, alt=0.8)
    cerca("cerca", fx1 + 0.25, fy0 - 0.3, fx1 + 0.25, fy1 + 0.25, z0, madeira, passo=1.2, alt=0.8)
    cerca("cerca", fx0 - 0.25, fy0 - 0.3, fx0 - 0.25, fy1 + 0.25, z0, madeira, passo=1.2, alt=0.8)
    cerca("cerca", fx0 - 0.25, fy1 + 0.25, fx1 + 0.25, fy1 + 0.25, z0, madeira, passo=1.2, alt=0.8)
    cx("porteira", (-2.6, fy0 - 0.75, z0 + 0.45), (0.08, 0.95, 0.45), madeira, 0, rot=(0, 0, math.radians(-25)))

    # ---- poço de pedra com sarilho e telhadinho (terreiro)
    wx, wy = 0.3, -1.6
    coluna("poco", wx, wy, z0, 0.6, 0.7, pedra, 12, bevel=0.04)
    coluna("poco_agua", wx, wy, z0 + 0.62, 0.45, 0.06, solo, 12, bevel=0)
    for sx in (-1, 1):
        bx("poco_esteio", wx + sx * 0.55, wy, z0 + 0.5, 0.12, 0.12, 1.3, madeira, 0.02)
    roda("sarilho", wx, wy, z0 + 1.45, 0.1, 1.1, madeira, lados=8, bevel=0)
    telhado("poco_telhado", wx, wy, z0 + 1.8, 1.5, 1.2, 0.5, palha, rz=math.pi / 2)
    caixa("balde", (wx + 0.65, wy - 0.4, z0 + 0.18), (0.28, 0.28, 0.32), madeira, 0.03)

    # ---- meda de feno, carrinho de mão e cocho
    coluna("meda", 5.6, -3.4, z0, 0.95, 1.0, palha, 10, bevel=0.06)
    coluna("meda_topo", 5.6, -3.4, z0 + 1.0, 0.95, 1.1, palha, 10, raio2=0.12, bevel=0.04)
    coluna("meda_vara", 5.6, -3.4, z0 + 1.9, 0.05, 0.5, madeira, 6, bevel=0)
    bx("carrinho", 3.8, -5.4, z0 + 0.35, 1.0, 0.7, 0.35, madeira, 0.03)
    bx("carrinho_feno", 3.8, -5.4, z0 + 0.7, 0.85, 0.55, 0.22, palha, 0.08)
    roda("carrinho_roda", 4.4, -5.4, z0 + 0.3, 0.3, 0.08, madeira, lados=10, bevel=0)
    for sy in (-1, 1):
        viga("carrinho_braco", (3.4, -5.4 + sy * 0.3, z0 + 0.5), (2.8, -5.4 + sy * 0.32, z0 + 0.4), 0.07, madeira)
    bx("cocho", 0.0, -3.4, z0, 1.2, 0.5, 0.4, madeira, 0.03)
    bx("cocho_agua", 0.0, -3.4, z0 + 0.36, 1.0, 0.36, 0.05, pedra, 0.0)

    # ---- galinhas no terreiro
    for (gx, gy, rz) in ((1.0, -4.3, 0.4), (0.4, -4.9, -0.8), (2.9, -2.8, 2.2)):
        def galinha():
            cx("galinha", (0, 0, 0.22), (0.24, 0.36, 0.24), branco, 0.06)
            cx("galinha_cabeca", (0, -0.2, 0.42), (0.14, 0.14, 0.18), branco, 0.04)
            cx("galinha_crista", (0, -0.2, 0.54), (0.05, 0.12, 0.07), verm, 0)
            cx("galinha_bico", (0, -0.3, 0.42), (0.05, 0.08, 0.05), palha, 0)
            cx("galinha_rabo", (0, 0.2, 0.36), (0.16, 0.12, 0.18), branco, 0.03)
        montar(galinha, gx, gy, z0, rz)

    # ---- árvores (uma macieira) e moitas
    arvore(5.6, 5.4, z0, madeira, verde, 1.2)
    for (ax, ay) in ((5.0, 5.0), (6.1, 5.9), (5.4, 6.2)):
        esfera("maca", (ax, ay, z0 + 1.6), 0.12, verm, 6, 4)
    arvore(-6.0, -6.0, z0, madeira, verde, 0.8)
    for (mx, my, r) in ((6.3, 1.0, 0.45), (-1.0, -6.4, 0.4), (6.3, -6.2, 0.5)):
        esfera("moita", (mx, my, z0 + 0.2), r, verde, 8, 5)

    return juntar("predio_farm_1")


# ================================================================ Fazenda — faixa 5: grande propriedade
def predio_farm_5():
    terra = mat("terra", "#a48c5c", 0.95)
    solo = mat("solo", "#6b4a2e", 1.0)
    verm = mat("celeiro", "#b8392b", 0.8)
    branco = mat("branco", "#f2efe6", 0.6)
    telha = mat("telha", "#4a5468", 0.75)
    feno = mat("feno", "#e8c55a", 0.9)
    verde = mat("verde", "#6fa83e", 0.85)
    metal = mat("metal", "#c6d6da", 0.3, 0.5)  # aço galvanizado dos silos e vidro da estufa

    z0 = 0.3
    bloco("chao", 0, 0, 0, 14, 14, z0, terra, 0.12)

    # ---- celeirão de telhado holandês, com lanternim no alto
    bxc, byc, W, D, H = 1.0, 1.2, 6.2, 6.6, 4.0
    fy = byc - D / 2
    bloco("alicerce", bxc, byc, z0, W + 0.3, D + 0.3, 0.4, telha, 0.05)
    bloco("celeiro", bxc, byc, z0 + 0.4, W, D, H - 0.4, verm, 0.04)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx("quina", bxc + sx * W / 2, byc + sy * D / 2, z0 + 0.4, 0.32, 0.32, H - 0.4, branco, 0.03)
    bx("cinta", bxc, byc, z0 + H - 0.25, W + 0.16, D + 0.16, 0.25, branco, 0.03)
    w2 = W / 2
    perfil = [(-w2, 0), (-w2 * 0.78, 1.75), (0, 3.0), (w2 * 0.78, 1.75), (w2, 0)]
    telhado_perfil("telhado", bxc, byc, z0 + H, perfil, D, telha, verm, beiral=0.35)
    for yy in (fy - 0.06, byc + D / 2 + 0.06):
        for (ax, az), (qx, qz) in zip(perfil, perfil[1:]):
            L = math.hypot(qx - ax, qz - az)
            a = math.atan2(qz - az, qx - ax)
            cx("arremate", (bxc + (ax + qx) / 2, yy, z0 + H + (az + qz) / 2 - 0.05), (L + 0.1, 0.1, 0.22), branco, 0,
               rot=(0, -a, 0))
    # lanternim (respiro) com telhadinho e cata-vento sem símbolo
    zl = z0 + H + 3.0
    for yy in (byc - 1.6, byc + 1.6):
        bx("lanternim", bxc, yy, zl - 0.2, 1.0, 1.0, 0.9, branco, 0.03)
        for sx in (-1, 1):
            cx("veneziana", (bxc + sx * 0.52, yy, zl + 0.25), (0.04, 0.7, 0.55), telha, 0)
        cilindro("lanternim_teto", (bxc, yy, zl + 0.95), 0.95, 0.6, telha, 4, rot=(0, 0, math.pi / 4), bevel=0,
                 raio2=0.05)
        coluna("cata_vento", bxc, yy, zl + 1.2, 0.03, 0.8, telha, 5, bevel=0)
    cx("cata_vento_seta", (bxc, byc - 1.6, zl + 1.85), (0.06, 0.7, 0.14), feno, 0)
    # portão grande de duas folhas com X
    pz = z0 + 0.4
    cx("batente", (bxc, fy - 0.05, pz + 1.6), (3.3, 0.1, 3.2), branco, 0.02)
    for sx in (-1, 1):
        cxp = bxc + sx * 0.75
        cx("folha", (cxp, fy - 0.12, pz + 1.5), (1.4, 0.1, 2.9), verm, 0.02)
        a = math.atan2(2.7, 1.2)
        for s in (-1, 1):
            cx("x_porta", (cxp, fy - 0.19, pz + 1.5), (2.8, 0.05, 0.14), branco, 0, rot=(0, s * a, 0))
        cx("moldura_folha", (cxp, fy - 0.19, pz + 1.5), (1.4, 0.05, 0.14), branco, 0)
    cx("palheiro_aro", (bxc, fy - 0.05, z0 + H + 1.1), (1.5, 0.1, 1.4), branco, 0.02)
    cx("palheiro", (bxc, fy - 0.08, z0 + H + 1.05), (1.15, 0.1, 1.1), telha, 0.0)
    cx("feno_saindo", (bxc, fy - 0.12, z0 + H + 0.75), (1.0, 0.4, 0.5), feno, 0.1)
    cx("viga_roldana", (bxc, fy - 0.5, z0 + H + 2.35), (0.22, 1.1, 0.22), branco, 0.02)
    # janelas laterais (+X) com cruz
    for yy in (byc - 2.0, byc, byc + 2.0):
        cx("janela_aro", (bxc + w2 + 0.04, yy, z0 + 2.3), (0.08, 1.0, 1.0), branco, 0.02)
        cx("janela", (bxc + w2 + 0.08, yy, z0 + 2.3), (0.06, 0.74, 0.74), telha, 0)
        cx("cruz", (bxc + w2 + 0.12, yy, z0 + 2.3), (0.04, 0.09, 0.74), branco, 0)
        cx("cruz", (bxc + w2 + 0.12, yy, z0 + 2.3), (0.04, 0.74, 0.09), branco, 0)
    bloco("caminho", bxc, -5.0, z0, 3.0, 3.8, 0.04, solo, 0.0)

    # ---- três silos altos com elevador de grãos
    silos = ((5.55, 5.4, 1.25, 9.6), (5.55, 2.75, 1.15, 8.4), (5.55, 0.25, 1.05, 7.2))
    for sx, sy, r, h in silos:
        coluna("silo_base", sx, sy, z0, r + 0.15, 0.4, telha, 16)
        coluna("silo", sx, sy, z0 + 0.4, r, h, metal, 16, bevel=0)
        for f in (0.2, 0.45, 0.7, 0.92):
            coluna("silo_anel", sx, sy, z0 + 0.4 + h * f, r + 0.04, 0.1, branco, 16, bevel=0)
        coluna("silo_faixa", sx, sy, z0 + 0.4 + h * 0.56, r + 0.06, 0.45, verm, 16, bevel=0)
        cilindro("silo_teto", (sx, sy, z0 + 0.4 + h + 0.45), r + 0.1, 0.9, metal, 16, raio2=0.25, bevel=0)
        coluna("silo_respiro", sx, sy, z0 + 0.4 + h + 0.85, 0.24, 0.35, telha, 8, bevel=0)
        ly = sy - r - 0.08
        for s in (-1, 1):
            cx("escada", (sx + r + 0.06, sy + s * 0.22, z0 + 0.4 + h / 2), (0.06, 0.06, h), branco, 0)
        for i in range(int(h / 0.7)):
            cx("degrau", (sx + r + 0.06, sy, z0 + 0.8 + i * 0.7), (0.05, 0.44, 0.05), branco, 0)
    # torre do elevador atrás do celeiro, com casa de máquinas e bicas para cada silo
    ex, ey, eh = 2.9, 5.9, 12.6
    bx("elevador_base", ex, ey, z0, 1.4, 1.4, 0.8, telha, 0.04)
    bx("elevador", ex, ey, z0 + 0.8, 0.9, 0.9, eh - 0.8, metal, 0.03)
    for k in range(5):
        bx("elevador_cinta", ex, ey, z0 + 2.5 + k * 2.0, 1.0, 1.0, 0.12, branco, 0)
    bx("casa_maquinas", ex, ey, z0 + eh, 1.7, 1.5, 1.2, verm, 0.04)
    cilindro("casa_maquinas_teto", (ex, ey, z0 + eh + 1.45), 1.35, 0.5, telha, 4, rot=(0, 0, math.pi / 4), bevel=0,
             raio2=0.25)
    for sx, sy, r, h in silos:
        tubo("bica", (ex + 0.6, ey, z0 + eh + 0.2), (sx - 0.1, sy, z0 + 0.4 + h + 0.95), 0.13, metal, 8)
    tubo("bica_celeiro", (ex - 0.5, ey - 0.4, z0 + eh), (bxc + 0.4, byc + D / 2 - 0.4, z0 + H + 2.4), 0.13, metal, 8)

    # ---- campo cercado de trigo, milho e repolho (frente, à esquerda)
    fx0, fx1, fy0, fy1 = -6.6, -1.4, -6.5, -0.9
    bloco("campo", (fx0 + fx1) / 2, (fy0 + fy1) / 2, z0, fx1 - fx0, fy1 - fy0, 0.08, solo, 0.0)
    for i, tipo in enumerate(("trigo", "milho", "repolho", "trigo")):
        x = fx0 + 0.65 + i * 1.3
        bx("leira", x, (fy0 + fy1) / 2, z0 + 0.08, 0.9, fy1 - fy0 - 0.4, 0.16, solo, 0.05)
        zc = z0 + 0.24
        if tipo == "milho":
            for j in range(6):
                yy = fy0 + 0.6 + j * 0.86
                bx("milho", x, yy, zc, 0.36, 0.36, 1.15, verde, 0.05)
                bx("espiga", x, yy, zc + 1.15, 0.2, 0.2, 0.25, feno, 0.04)
        elif tipo == "repolho":
            for j in range(7):
                esfera("repolho", (x, fy0 + 0.55 + j * 0.74, zc + 0.16), 0.28, verde, 8, 5)
        else:
            for j in range(4):
                bx("trigo", x, fy0 + 0.75 + j * 1.3, zc, 0.74, 1.15, 0.62 + 0.08 * (j % 2), feno, 0.1)
    cerca("cerca", fx0 - 0.3, fy1 + 0.3, fx1 + 0.3, fy1 + 0.3, z0, branco)
    cerca("cerca", fx0 - 0.3, fy0 - 0.3, fx0 - 0.3, fy1 + 0.3, z0, branco)
    cerca("cerca", fx0 - 0.3, fy0 - 0.3, fx1 + 0.3, fy0 - 0.3, z0, branco)
    cerca("cerca", fx1 + 0.3, fy0 - 0.3, fx1 + 0.3, fy1 - 1.6, z0, branco)

    # ---- moinho de vento (cata-vento de bomba d'água) em torre de treliça, com caixa d'água
    wx, wy, wh = -5.0, 4.7, 9.0
    rb, rt = 0.95, 0.28
    cantos = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for c in cantos:
        viga("perna_moinho", (wx + c[0] * rb, wy + c[1] * rb, z0), (wx + c[0] * rt, wy + c[1] * rt, z0 + wh), 0.14,
             metal)
        bx("sapata", wx + c[0] * rb, wy + c[1] * rb, z0, 0.35, 0.35, 0.2, telha, 0.02)
    niveis = [0.25, 0.5, 0.75]
    for f in niveis:
        r = rb + (rt - rb) * f
        z = z0 + wh * f
        for k in range(4):
            a, b = cantos[k], cantos[(k + 1) % 4]
            viga("trave_moinho", (wx + a[0] * r, wy + a[1] * r, z), (wx + b[0] * r, wy + b[1] * r, z), 0.07, metal)
    for i in range(len(niveis) + 1):
        fa = 0 if i == 0 else niveis[i - 1]
        fb = niveis[i] if i < len(niveis) else 1.0
        ra, rb2 = rb + (rt - rb) * fa, rb + (rt - rb) * fb
        for k in (0, 1):
            a, b = cantos[k], cantos[(k + 1) % 4]
            viga("x_moinho", (wx + a[0] * ra, wy + a[1] * ra, z0 + wh * fa),
                 (wx + b[0] * rb2, wy + b[1] * rb2, z0 + wh * fb), 0.05, metal)
    bx("plataforma", wx, wy, z0 + wh - 0.1, 0.9, 0.9, 0.12, telha, 0.02)
    # rotor de muitas pás virado para a frente (-Y) e leme atrás
    hz = z0 + wh + 0.45
    hy = wy - 0.55
    cx("cabecote", (wx, wy, hz), (0.4, 0.9, 0.4), telha, 0.04)
    roda("cubo", wx, hy, hz, 0.24, 0.25, telha, eixo="y", lados=10)
    npas = 14
    pontas = []
    for k in range(npas):
        a = k / npas * math.tau
        r = 0.95
        cx("pa", (wx + math.cos(a) * r, hy - 0.05, hz + math.sin(a) * r), (0.3, 0.04, 1.25), branco, 0,
           rot=(0, math.pi / 2 - a, math.radians(12)))
        pontas.append((wx + math.cos(a) * 1.5, hy - 0.05, hz + math.sin(a) * 1.5))
    for p, q in zip(pontas, pontas[1:] + pontas[:1]):
        viga("aro_rotor", p, q, 0.05, verm)
    viga("leme_haste", (wx, wy + 0.3, hz), (wx, wy + 1.5, hz + 0.1), 0.08, metal)
    cx("leme", (wx, wy + 1.55, hz + 0.15), (0.05, 0.9, 0.75), verm, 0.02)
    tubo("bomba", (wx, wy, z0 + 0.2), (wx, wy, z0 + wh - 0.1), 0.04, telha, 6)
    # caixa d'água em pernas, ao lado
    tx, ty = -2.9, 5.5
    for c in cantos:
        bx("perna_caixa", tx + c[0] * 0.55, ty + c[1] * 0.55, z0, 0.14, 0.14, 1.6, telha, 0.02)
    coluna("caixa_agua", tx, ty, z0 + 1.6, 0.85, 1.3, metal, 14, bevel=0.02)
    coluna("caixa_aro", tx, ty, z0 + 2.3, 0.88, 0.1, verm, 14, bevel=0)
    coluna("caixa_teto", tx, ty, z0 + 2.9, 0.92, 0.45, telha, 14, bevel=0.02, raio2=0.1)
    tubo("cano_agua", (wx + 0.3, wy, z0 + 0.6), (tx - 0.6, ty, z0 + 0.6), 0.07, telha, 6)

    # ---- estufa de vidro (frente, à esquerda) com canteiros dentro
    gx, gy, GL, GD, GH = -4.55, 1.75, 4.0, 2.5, 1.5
    bloco("estufa_mureta", gx, gy, z0, GL, GD, 0.45, branco, 0.04)
    bloco("estufa", gx, gy, z0 + 0.45, GL - 0.1, GD - 0.1, GH - 0.45, metal, 0.0)
    telhado("estufa_teto", gx, gy, z0 + GH, GD, GL, 1.1, metal, rz=math.pi / 2)
    n = 6
    for k in range(n + 1):
        xx = gx - GL / 2 + k * GL / n
        for sy in (-1, 1):
            cx("montante", (xx, gy + sy * (GD / 2 - 0.02), z0 + 0.45 + (GH - 0.45) / 2), (0.07, 0.07, GH - 0.45), branco,
               0)
        a = math.atan2(1.1, GD / 2)
        L = math.hypot(1.1, GD / 2)
        for sy in (-1, 1):
            cx("caibro", (xx, gy + sy * GD / 4, z0 + GH + 0.55 + 0.03), (0.07, L, 0.07), branco, 0, rot=(-sy * a, 0, 0))
    for sy in (-1, 1):
        cx("frechal", (gx, gy + sy * (GD / 2 - 0.02), z0 + GH), (GL, 0.08, 0.08), branco, 0)
    cx("cumeeira_estufa", (gx, gy, z0 + GH + 1.12), (GL + 0.1, 0.12, 0.1), branco, 0)
    for sx in (-1, 1):
        for zz in (0.95,):
            cx("travessa_lado", (gx + sx * (GL / 2 - 0.02), gy, z0 + zz), (0.07, GD, 0.07), branco, 0)
    cx("estufa_porta", (gx + GL / 2 + 0.03, gy, z0 + 0.95), (0.06, 0.8, 1.3), branco, 0.01)
    # mudinhas aparecendo pelo vidro (vasos em fileira na frente)
    for k in range(5):
        esfera("muda", (gx - 1.6 + k * 0.8, gy - GD / 2 - 0.3, z0 + 0.35), 0.22, verde, 8, 5)
        bx("vaso", gx - 1.6 + k * 0.8, gy - GD / 2 - 0.3, z0, 0.3, 0.3, 0.22, verm, 0.02)

    # ---- trator com carreta de feno (frente, no caminho)
    def trator():
        cx("chassi", (0, 0, 0.75), (0.7, 2.2, 0.4), verm, 0.06)
        cx("capo", (0, -0.45, 1.15), (0.62, 1.2, 0.55), verm, 0.08)
        cx("grade", (0, -1.07, 1.05), (0.56, 0.06, 0.6), telha, 0.02)
        coluna("escape", 0.18, -0.6, 1.4, 0.06, 0.8, telha, 6, bevel=0)
        cx("banco", (0, 0.65, 1.25), (0.45, 0.4, 0.12), telha, 0.03)
        cx("encosto", (0, 0.85, 1.45), (0.45, 0.08, 0.35), telha, 0.03)
        barra("coluna_volante", (0, 0.2, 1.1), (0, 0.4, 1.55), 0.03, telha, 5)
        cilindro("volante", (0, 0.42, 1.58), 0.2, 0.04, telha, 10, rot=(math.radians(-30), 0, 0), bevel=0)
        for sx in (-1, 1):
            roda("roda_tras", sx * 0.72, 0.55, 0.75, 0.75, 0.42, telha, lados=14)
            roda("calota_tras", sx * 0.95, 0.55, 0.75, 0.38, 0.05, feno, lados=10, bevel=0)
            cx("paralama", (sx * 0.72, 0.55, 1.55), (0.5, 1.2, 0.08), verm, 0.02)
            roda("roda_frente", sx * 0.45, -0.85, 0.42, 0.42, 0.2, telha, lados=12)
            roda("calota_frente", sx * 0.56, -0.85, 0.42, 0.2, 0.04, feno, lados=8, bevel=0)
        cilindro("farol", (0, -1.1, 1.38), 0.08, 0.06, feno, 8, rot=(RX, 0, 0), bevel=0)
        # carreta atrás
        viga("engate", (0, 1.05, 0.6), (0, 1.75, 0.6), 0.1, telha)
        cx("carreta", (0, 2.9, 0.75), (1.4, 2.2, 0.15), verm, 0.03)
        for sx in (-1, 1):
            cx("carreta_lado", (sx * 0.68, 2.9, 0.95), (0.06, 2.2, 0.3), verm, 0.01)
            roda("roda_carreta", sx * 0.78, 2.9, 0.38, 0.38, 0.16, telha, lados=10)
        for k in range(2):
            for c in range(2):
                cx("fardo_q", (-0.3 + c * 0.6, 2.4 + k * 1.0, 1.1 + 0.0), (0.55, 0.9, 0.5), feno, 0.08)
        cx("fardo_q", (0, 2.9, 1.6), (0.55, 0.9, 0.5), feno, 0.08)
    montar(trator, 1.3, -5.2, z0, math.radians(-25))
    # fardos redondos empilhados e cocho
    for (x, y, z) in ((5.9, -2.2, 0), (5.9, -3.4, 0), (5.9, -2.8, 1.0)):
        cilindro("fardo", (x, y, z0 + z + 0.55), 0.55, 1.0, feno, 12, rot=(0, RX, 0), bevel=0.05)
        cilindro("fardo_cinta", (x, y, z0 + z + 0.55), 0.57, 0.07, branco, 12, rot=(0, RX, 0), bevel=0)
    bx("cocho", 4.4, -6.3, z0, 1.6, 0.6, 0.45, metal, 0.03)
    bx("cocho_agua", 4.4, -6.3, z0 + 0.4, 1.4, 0.45, 0.06, telha, 0.0)
    # árvores
    arvore(6.2, -6.0, z0, solo, verde, 0.7)
    arvore(-6.2, 3.6, z0, solo, verde, 0.6)

    return juntar("predio_farm_5")


# ================================================================ Siderúrgica — faixa 1: forja do ferreiro
def predio_steelmill_1():
    terra = mat("terra", "#8f7f62", 0.95)
    pedra = mat("pedra", "#9a948a", 0.9)
    madeira = mat("madeira", "#7a5230", 0.8)
    reboco = mat("reboco", "#e0cfa8", 0.85)
    telha = mat("telha", "#a0523a", 0.75)
    ferro = mat("ferro", "#33363a", 0.55, 0.6)
    brasa = mat("brasa", "#ff8a2a", 0.4, 0.0, 4.0)
    tijolo = mat("tijolo", "#a4503a", 0.9)

    z0 = 0.3
    bloco("chao", 0, 0, 0, 14, 14, z0, terra, 0.12)
    bloco("calcamento", 2.6, 0.6, z0, 7.4, 6.6, 0.06, pedra, 0.02)

    # ---- oficina de enxaimel (reboco e madeira) com telhado de telha
    hx, hy, HW, HD, HH = -2.9, 2.6, 6.4, 4.4, 2.8
    fy = hy - HD / 2
    bloco("alicerce", hx, hy, z0, HW + 0.3, HD + 0.3, 0.5, pedra, 0.05)
    bloco("oficina", hx, hy, z0 + 0.5, HW, HD, HH - 0.5, reboco, 0.03)
    # enxaimel na frente e na lateral esquerda
    zt = z0 + 0.5
    for k in range(5):
        xx = hx - HW / 2 + 0.12 + k * (HW - 0.24) / 4
        cx("esteio", (xx, fy - 0.05, zt + (HH - 0.5) / 2), (0.22, 0.1, HH - 0.5), madeira, 0.02)
    cx("frechal", (hx, fy - 0.05, z0 + HH - 0.1), (HW + 0.1, 0.12, 0.22), madeira, 0.02)
    cx("baldrame", (hx, fy - 0.05, zt + 0.1), (HW + 0.1, 0.12, 0.2), madeira, 0.02)
    for k in (0, 3):
        xa = hx - HW / 2 + 0.12 + k * (HW - 0.24) / 4
        xb = hx - HW / 2 + 0.12 + (k + 1) * (HW - 0.24) / 4
        L = math.hypot(xb - xa, HH - 0.7)
        a = math.atan2(HH - 0.7, xb - xa)
        cx("mao_francesa", ((xa + xb) / 2, fy - 0.06, zt + (HH - 0.5) / 2), (L, 0.08, 0.14), madeira, 0, rot=(0, -a, 0))
    for yy in (hy - HD / 2 + 0.12, hy, hy + HD / 2 - 0.12):
        cx("esteio", (hx + HW / 2 + 0.05, yy, zt + (HH - 0.5) / 2), (0.1, 0.22, HH - 0.5), madeira, 0.02)
    cx("frechal", (hx + HW / 2 + 0.05, hy, z0 + HH - 0.1), (0.12, HD + 0.1, 0.22), madeira, 0.02)
    telhado_x("telhado", hx, hy, z0 + HH, HW + 0.2, HD, 1.9, telha, reboco, esp=0.22, beiral=0.4)
    # porta larga aberta com brilho do fogo lá dentro
    dxp = hx + 0.75
    cx("porta_vao", (dxp, fy - 0.03, zt + 0.95), (1.5, 0.1, 1.9), ferro, 0)
    cx("brilho_dentro", (dxp, fy - 0.05, zt + 0.35), (1.3, 0.08, 0.5), brasa, 0)
    for sx in (-1, 1):
        cx("porta_folha", (dxp + sx * 1.05, fy - 0.35, zt + 0.95), (0.08, 0.7, 1.85), madeira, 0.02,
           rot=(0, 0, sx * math.radians(20)))
    for xx in (hx - 2.0,):
        cx("janela", (xx, fy - 0.04, zt + 1.25), (0.8, 0.08, 0.75), ferro, 0)
        cx("janela_brilho", (xx, fy - 0.06, zt + 1.1), (0.6, 0.06, 0.3), brasa, 0)
        for sx in (-1, 1):
            cx("postigo", (xx + sx * 0.62, fy - 0.08, zt + 1.25), (0.4, 0.06, 0.8), madeira, 0.01)
    cx("janela_lado", (hx - HW / 2 - 0.04, hy, zt + 1.25), (0.08, 0.8, 0.75), ferro, 0)
    bloco("chamine_casa", hx - 1.6, hy + 1.0, z0 + HH, 0.6, 0.6, 2.3, tijolo, 0.03)
    # lenha empilhada encostada na lateral esquerda
    for r in range(3):
        for k in range(5 - r):
            cilindro("lenha", (hx - HW / 2 - 0.45, hy - 1.2 + k * 0.38 + r * 0.19, z0 + 0.2 + r * 0.32), 0.17, 0.8,
                     madeira, 6, rot=(0, RX, 0), bevel=0)

    # ---- telheiro aberto nos fundos (bancada e ferramentas) e fornalha ao ar livre com chaminé de tijolo
    sx0, sx1, sy0, sy1 = 1.2, 6.2, 2.9, 4.6
    for xx in (sx0, (sx0 + sx1) / 2, sx1):
        for yy, hh in ((sy0, 2.8), (sy1, 3.3)):
            bx("esteio_telheiro", xx, yy, z0, 0.25, 0.25, hh, madeira, 0.03)
    for yy, zz in ((sy0, z0 + 2.8), (sy1, z0 + 3.3)):
        cx("viga_telheiro", ((sx0 + sx1) / 2, yy, zz), (sx1 - sx0 + 0.3, 0.25, 0.22), madeira, 0.02)
    caibro_agua("telheiro", (sx0 + sx1) / 2, (sy0 + sy1) / 2, z0 + 3.45, z0 + 2.95, sx1 - sx0 + 0.9, sy1 - sy0 + 1.0,
                telha, esp=0.2)
    bx("bancada", 2.6, sy1 - 0.45, z0 + 0.8, 2.2, 0.7, 0.12, madeira, 0.02)
    for sx in (-1, 1):
        bx("bancada_pe", 2.6 + sx * 0.95, sy1 - 0.45, z0, 0.14, 0.6, 0.8, madeira, 0)
    bx("torno", 2.0, sy1 - 0.45, z0 + 0.92, 0.25, 0.3, 0.25, ferro, 0.02)
    for k in range(5):
        cx("ferramenta", (2.0 + k * 0.4, sy1 - 0.12, z0 + 2.2), (0.07, 0.05, 0.75), ferro, 0)
    for k in range(4):
        coluna("barra_pe", 5.2 + (k % 2) * 0.25, 3.6 + (k // 2) * 0.3, z0, 0.06, 1.6, ferro, 6, bevel=0)
    # fornalha
    fx, fyy = 4.3, 1.5
    bloco("fornalha", fx, fyy, z0, 2.0, 1.5, 0.95, pedra, 0.06)
    bx("fornalha_borda", fx, fyy, z0 + 0.95, 2.15, 1.65, 0.15, tijolo, 0.03)
    bx("braseiro", fx, fyy - 0.1, z0 + 1.0, 1.2, 0.9, 0.14, brasa, 0.03)
    for (ox, oy, r) in ((-0.3, -0.25, 0.22), (0.25, -0.1, 0.26), (0.0, -0.4, 0.18), (0.35, -0.45, 0.15)):
        esfera("carvao_aceso", (fx + ox, fyy + oy, z0 + 1.1), r, brasa, 8, 4, meia=True)
    cx("boca_fornalha", (fx, fyy - 0.76, z0 + 0.45), (0.7, 0.06, 0.45), ferro, 0)
    cx("boca_brilho", (fx, fyy - 0.78, z0 + 0.38), (0.5, 0.06, 0.28), brasa, 0)
    # coifa piramidal só na metade de trás (deixa as brasas à vista) e chaminé alta
    cilindro("coifa", (fx, fyy + 0.45, z0 + 2.2), 0.95, 0.9, tijolo, 4, rot=(0, 0, math.pi / 4), bevel=0.02,
             raio2=0.48)
    for sx in (-1, 1):
        bx("coifa_pilar", fx + sx * 0.75, fyy + 0.6, z0 + 1.1, 0.3, 0.3, 0.7, tijolo, 0.02)
    bx("chamine", fx, fyy + 0.45, z0 + 2.6, 0.8, 0.8, 4.4, tijolo, 0.04)
    for zz in (z0 + 4.4, z0 + 6.1):
        bx("chamine_cinta", fx, fyy + 0.45, zz, 0.92, 0.92, 0.14, pedra, 0.02)
    bx("chamine_topo", fx, fyy + 0.45, z0 + 7.0, 1.0, 1.0, 0.22, pedra, 0.03)
    bx("chamine_boca", fx, fyy + 0.45, z0 + 7.22, 0.55, 0.55, 0.06, brasa, 0)
    # fole de couro ao lado da fornalha, com alavanca
    prisma("fole", [(0, 0), (1.3, 0.12), (1.3, 0.42), (0, 0.55)], -0.35, 0.35, ferro, (fx - 2.6, fyy + 0.1, z0 + 0.7),
           bevel=0.02)
    cx("fole_tampa", (fx - 1.95, fyy + 0.1, z0 + 1.32), (1.35, 0.75, 0.08), madeira, 0.02, rot=(0, math.radians(-8), 0))
    bx("fole_cavalete", fx - 1.95, fyy + 0.1, z0, 0.9, 0.6, 0.7, madeira, 0.03)
    viga("fole_alavanca", (fx - 2.65, fyy + 0.1, z0 + 1.4), (fx - 3.25, fyy + 0.1, z0 + 2.1), 0.08, madeira)
    tubo("fole_bico", (fx - 1.3, fyy + 0.1, z0 + 0.95), (fx - 0.95, fyy + 0.1, z0 + 0.85), 0.07, ferro, 6)
    # roda de carroça encostada esperando o aro de ferro
    roda("roda_conserto", 6.45, 1.0, z0 + 0.72, 0.7, 0.1, madeira, lados=12)
    roda("roda_aro", 6.45, 1.0, z0 + 0.72, 0.74, 0.06, ferro, lados=12, bevel=0)

    # ---- bigorna no cepo, com ferro em brasa, e tina de têmpera
    ax, ay = 3.2, -0.6
    coluna("cepo", ax, ay, z0, 0.38, 0.6, madeira, 10, bevel=0.03)
    bx("bigorna_pe", ax, ay, z0 + 0.6, 0.35, 0.3, 0.25, ferro, 0.02)
    bx("bigorna", ax, ay, z0 + 0.85, 0.75, 0.32, 0.22, ferro, 0.03)
    cilindro("bigorna_bico", (ax - 0.55, ay, z0 + 0.98), 0.14, 0.4, ferro, 6, rot=(0, -RX, 0), raio2=0.02, bevel=0)
    cx("ferro_brasa", (ax + 0.1, ay - 0.05, z0 + 1.1), (0.5, 0.07, 0.05), brasa, 0)
    cx("tenaz", (ax + 0.55, ay - 0.05, z0 + 1.1), (0.5, 0.05, 0.04), ferro, 0, rot=(0, 0, math.radians(10)))
    cx("martelo_cabo", (ax + 0.05, ay + 0.12, z0 + 1.0), (0.05, 0.4, 0.05), madeira, 0)
    cx("martelo", (ax + 0.05, ay + 0.3, z0 + 1.02), (0.14, 0.1, 0.1), ferro, 0)
    barril(5.5, -0.3, z0, madeira, ferro, ferro, s=1.0)
    barril(6.1, -1.0, z0, madeira, ferro, ferro, s=0.8)

    # ---- pátio: rebolo, cavalete de barras, monte de carvão e carroça com minério
    gx, gy = 0.0, -2.6
    for sx in (-1, 1):
        bx("rebolo_pe", gx + sx * 0.3, gy, z0, 0.12, 0.6, 0.85, madeira, 0.02)
    roda("rebolo", gx, gy, z0 + 0.8, 0.45, 0.2, pedra, lados=12)
    roda("rebolo_eixo", gx, gy, z0 + 0.8, 0.06, 0.8, ferro, lados=6, bevel=0)
    viga("rebolo_pedal", (gx, gy - 0.3, z0 + 0.1), (gx, gy - 0.7, z0 + 0.25), 0.06, madeira)
    # cavalete com barras de ferro encostadas
    bx("cavalete", 2.3, -3.6, z0, 2.0, 0.3, 0.9, madeira, 0.02)
    for k in range(6):
        viga("barra_ferro", (1.5 + k * 0.3, -3.2, z0), (1.55 + k * 0.3, -3.55, z0 + 1.3), 0.08, ferro)
    for (cxx, cyy, r) in ((5.5, -3.3, 0.85), (4.8, -3.8, 0.6), (5.9, -4.1, 0.55)):
        esfera("carvao", (cxx, cyy, z0), r, ferro, 8, 5, meia=True)
    # carroça de mão com pedras de minério
    def carroca():
        cx("carroca", (0, 0, 0.75), (1.3, 1.0, 0.45), madeira, 0.04)
        for (ox, oy) in ((-0.3, -0.2), (0.25, 0.1), (0.0, 0.25), (0.3, -0.25)):
            esfera("minerio", (ox, oy, 0.98), 0.24, tijolo, 6, 4)
        for sy in (-1, 1):
            roda("carroca_roda", 0.2, sy * 0.6, 0.45, 0.45, 0.08, madeira, eixo="y", lados=10, bevel=0)
            viga("carroca_varal", (-0.6, sy * 0.35, 0.6), (-1.6, sy * 0.3, 0.25), 0.08, madeira)
    montar(carroca, -2.2, -4.4, z0, math.radians(-30))
    # carvoaria: monte de terra abafando a lenha, com respiros em brasa
    kx, ky = -4.8, -1.6
    esfera("carvoaria", (kx, ky, z0), 1.35, terra, 12, 6, meia=True)
    coluna("carvoaria_topo", kx, ky, z0 + 1.25, 0.25, 0.12, brasa, 8, bevel=0)
    for k in range(3):
        a = k / 3 * math.tau + 0.4
        esfera("respiro", (kx + math.cos(a) * 1.0, ky + math.sin(a) * 1.0, z0 + 0.85), 0.1, brasa, 6, 4)
    for k in range(4):
        a = k / 4 * math.tau
        viga("tora_carvoaria", (kx + math.cos(a) * 1.3, ky + math.sin(a) * 1.3, z0 + 0.05),
             (kx + math.cos(a) * 1.55, ky + math.sin(a) * 1.55, z0 + 0.55), 0.12, madeira)
    # sacos de carvão e pilha de toras
    for (sx_, sy_) in ((-3.0, -2.6), (-2.6, -3.0), (-3.2, -3.2)):
        esfera("saco_carvao", (sx_, sy_, z0 + 0.25), 0.3, ferro, 8, 5)
    for r in range(3):
        for k in range(4 - r):
            cilindro("tora", (-5.6 + k * 0.42 + r * 0.21, -4.6, z0 + 0.2 + r * 0.34), 0.19, 1.4, madeira, 7,
                     rot=(RX, 0, 0), bevel=0)
    # cocho de pedra com bomba d'água
    bx("cocho", -0.8, -5.6, z0, 1.6, 0.6, 0.5, pedra, 0.04)
    bx("cocho_agua", -0.8, -5.6, z0 + 0.45, 1.4, 0.42, 0.04, ferro, 0)
    bx("bomba", -1.75, -5.6, z0, 0.25, 0.25, 1.1, ferro, 0.02)
    viga("bomba_alavanca", (-1.75, -5.6, z0 + 1.05), (-2.2, -5.6, z0 + 1.35), 0.06, ferro)
    viga("bomba_bica", (-1.75, -5.6, z0 + 0.85), (-1.45, -5.6, z0 + 0.8), 0.08, ferro)
    # pilha de ferraduras/peças prontas num caixote e cerca baixa de pedra ao fundo
    bx("caixote", -0.6, -0.9, z0, 0.8, 0.6, 0.5, madeira, 0.03)
    for k in range(3):
        roda("ferradura", -0.8 + k * 0.2, -0.9, z0 + 0.58, 0.14, 0.05, ferro, eixo="y", lados=8, bevel=0)
    for (x0, x1) in ((-6.6, -0.2),):
        for k in range(9):
            bx("muro", x0 + 0.35 + k * 0.72, 6.3, z0, 0.7, 0.5, 0.55 + 0.1 * (k % 2), pedra, 0.08)

    return juntar("predio_steelmill_1")


# ================================================================ Siderúrgica — faixa 5: usina siderúrgica
def predio_steelmill_5():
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

    # ---- laminação: galpão longo de tijolo com lanternim envidraçado
    hx, hy, HW, HD, HH = -3.0, 1.0, 7.6, 5.4, 5.0
    x0, x1 = hx - HW / 2, hx + HW / 2
    fy = hy - HD / 2
    bloco("rodape", hx, hy, z0, HW + 0.3, HD + 0.3, 0.6, creme, 0.05)
    bloco("galpao", hx, hy, z0 + 0.6, HW, HD, HH - 0.6, tijolo, 0.04)
    bx("cornija", hx, hy, z0 + HH - 0.3, HW + 0.3, HD + 0.3, 0.3, creme, 0.04)
    telhado_x("telhado", hx, hy, z0 + HH, HW - 0.1, HD, 1.2, telha, tijolo, esp=0.2, beiral=0.35)
    # lanternim (monitor) envidraçado sobre a cumeeira
    zm = z0 + HH + 0.9
    bx("lanternim", hx, hy, zm, HW - 1.0, 1.6, 1.0, creme, 0.03)
    for sy in (-1, 1):
        cx("lanternim_vidro", (hx, hy + sy * 0.82, zm + 0.5), (HW - 1.4, 0.06, 0.6), ferro, 0)
        for k in range(7):
            cx("lanternim_caixilho", (hx - (HW - 1.4) / 2 + k * (HW - 1.4) / 6, hy + sy * 0.86, zm + 0.5),
               (0.06, 0.05, 0.6), creme, 0)
    telhado_x("lanternim_teto", hx, hy, zm + 1.0, HW - 0.8, 1.6, 0.5, telha, creme, esp=0.15, beiral=0.2)
    # fachada: pilastras, janelas altas e três bocas da laminação em brasa
    n = 4
    tw = HW / n
    for i in range(n + 1):
        bx("pilastra", x0 + i * tw, fy - 0.08, z0 + 0.6, 0.42, 0.3, HH - 0.9, creme, 0.03)
    for i in range(n):
        c = x0 + (i + 0.5) * tw
        cx("janela_alta", (c, fy - 0.03, z0 + 3.6), (1.3, 0.1, 1.4), ferro, 0)
        cx("verga", (c, fy - 0.06, z0 + 4.4), (1.6, 0.14, 0.22), creme, 0.02)
        cx("caixilho", (c, fy - 0.08, z0 + 3.6), (0.07, 0.05, 1.4), creme, 0)
        cx("caixilho", (c, fy - 0.08, z0 + 3.6), (1.3, 0.05, 0.07), creme, 0)
        if i < 3:
            cx("boca_aro", (c, fy - 0.08, z0 + 1.45), (1.5, 0.18, 1.7), ferro, 0.03)
            cx("boca_brasa", (c, fy - 0.14, z0 + 1.35), (1.1, 0.12, 1.3), brasa, 0)
        else:
            cx("portao", (c, fy - 0.04, z0 + 1.55), (1.5, 0.1, 2.1), aco, 0.02)
            for k in range(5):
                cx("portao_friso", (c, fy - 0.1, z0 + 0.7 + k * 0.4), (1.5, 0.04, 0.05), ferro, 0)
    for sx, xx in ((1, x1), (-1, x0)):
        for k in range(3):
            yy = hy - 1.8 + k * 1.8
            cx("janela_lado", (xx + sx * 0.03, yy, z0 + 3.2), (0.1, 1.0, 1.4), ferro, 0)
            cx("verga_lado", (xx + sx * 0.06, yy, z0 + 4.0), (0.14, 1.3, 0.2), creme, 0.02)
    # chapa em brasa saindo da laminação para o pátio, sobre os rolos
    for k in range(6):
        roda("rolo", hx - 2.0 + 0.0, fy - 0.5 - k * 0.45, z0 + 0.35, 0.12, 1.4, aco, lados=8, bevel=0)
    cx("chapa_brasa", (hx - 2.0, fy - 1.3, z0 + 0.5), (1.1, 1.6, 0.06), brasa, 0)
    bx("mesa_rolos", hx - 2.0, fy - 1.3, z0, 1.6, 2.8, 0.22, ferro, 0.03)

    # ---- quatro chaminés listradas atrás da laminação
    for cx_, cy_, r, h in ((-6.0, 5.7, 0.8, 12.6), (-4.2, 6.0, 0.9, 13.6), (-2.3, 5.7, 0.8, 12.4), (-0.5, 6.0, 0.7, 11.0)):
        bloco("chamine_base", cx_, cy_, z0, 1.8, 1.8, 1.0, tijolo, 0.05)
        bx("chamine_base_topo", cx_, cy_, z0 + 1.0, 1.95, 1.95, 0.2, creme, 0.03)
        coluna("chamine", cx_, cy_, z0 + 1.2, r, h, tijolo, 12, bevel=0, raio2=r * 0.7)
        for f in (0.62, 0.8):
            rr = r - (r * 0.3) * f
            coluna("chamine_faixa", cx_, cy_, z0 + 1.2 + h * f, rr + 0.04, 0.45, creme, 12, bevel=0)
        rt = r * 0.7
        coluna("chamine_boca", cx_, cy_, z0 + 1.2 + h - 0.1, rt + 0.12, 0.4, ferro, 12, bevel=0.02)
        coluna("chamine_brilho", cx_, cy_, z0 + 1.2 + h + 0.22, rt - 0.05, 0.06, brasa, 12, bevel=0)

    # ---- alto-forno grande com tubulações, pela direita
    ax, ay = 4.4, 2.9
    coluna("forno_base", ax, ay, z0, 2.1, 1.0, concreto, 16, bevel=0.05)
    coluna("forno", ax, ay, z0 + 1.0, 1.7, 6.6, ferro, 16, bevel=0, raio2=1.35)
    coluna("forno_cinta", ax, ay, z0 + 1.8, 1.73, 0.4, brasa, 16, bevel=0)
    coluna("forno_anel_vento", ax, ay, z0 + 3.0, 1.95, 0.45, aco, 16, bevel=0.02)
    for zz in (z0 + 4.5, z0 + 6.0):
        coluna("forno_anel", ax, ay, zz, 1.65 - (zz - z0 - 1.0) * 0.05, 0.18, aco, 16, bevel=0)
    coluna("forno_topo", ax, ay, z0 + 7.6, 1.36, 1.3, ferro, 16, bevel=0, raio2=0.65)
    coluna("forno_plataforma", ax, ay, z0 + 8.7, 1.5, 0.18, amarelo, 16, bevel=0)
    coluna("forno_boca", ax, ay, z0 + 8.88, 0.65, 0.8, aco, 12, bevel=0.02)
    # tubos de alívio subindo do topo e a descida de gás até o coletor de pó
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        p0 = (ax + math.cos(a) * 0.9, ay + math.sin(a) * 0.9, z0 + 8.2)
        p1 = (ax + math.cos(a) * 0.55, ay + math.sin(a) * 0.55, z0 + 11.4)
        tubo("alivio", p0, p1, 0.16, aco, 8)
        coluna("alivio_tampa", p1[0], p1[1], p1[2], 0.22, 0.25, ferro, 8, bevel=0)
    pc = (6.1, 6.0, z0 + 6.0)
    tubo("descida", (ax + 0.3, ay + 0.4, z0 + 10.6), (pc[0], pc[1], z0 + 10.6), 0.3, aco, 10)
    tubo("descida", (pc[0], pc[1], z0 + 10.6), (pc[0], pc[1], pc[2] + 1.6), 0.3, aco, 10)
    esfera("cotovelo", (pc[0], pc[1], z0 + 10.6), 0.34, aco, 10, 6)
    coluna("coletor", pc[0], pc[1], z0 + 3.2, 0.75, 2.8, ferro, 12, bevel=0.02)
    coluna("coletor_cone", pc[0], pc[1], z0 + 1.6, 0.2, 1.6, ferro, 12, bevel=0, raio2=0.75)
    for c in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        viga("coletor_perna", (pc[0] + c[0] * 0.75, pc[1] + c[1] * 0.4, z0), (pc[0] + c[0] * 0.5, pc[1] + c[1] * 0.3,
                                                                              z0 + 3.4), 0.14, amarelo)
    coluna("coletor_topo", pc[0], pc[1], z0 + 6.0, 0.75, 0.6, ferro, 12, bevel=0, raio2=0.3)
    # regeneradores (cowpers) de ar quente atrás do forno
    for sx_ in (1.0, 2.75):
        sy_ = 6.1
        coluna("cowper_base", sx_, sy_, z0, 0.95, 0.5, concreto, 14, bevel=0.03)
        coluna("cowper", sx_, sy_, z0 + 0.5, 0.82, 7.4, aco, 14, bevel=0)
        for f in (0.3, 0.6, 0.9):
            coluna("cowper_anel", sx_, sy_, z0 + 0.5 + 7.4 * f, 0.85, 0.12, ferro, 14, bevel=0)
        esfera("cowper_cupula", (sx_, sy_, z0 + 7.9), 0.82, aco, 14, 8, meia=True)
    tubo("ar_quente", (1.0, 6.1 - 0.8, z0 + 3.2), (1.0, ay + 1.3, z0 + 3.2), 0.24, ferro, 10)
    tubo("ar_quente", (0.8, ay + 1.3, z0 + 3.2), (ax - 1.85, ay + 0.6, z0 + 3.2), 0.24, ferro, 10)
    tubo("ar_quente2", (2.75, 6.1 - 0.8, z0 + 3.2), (ax - 1.0, ay + 1.6, z0 + 3.2), 0.24, ferro, 10)
    # gasoduto alto que passa por cima da laminação até as chaminés
    tubo("gasoduto", (pc[0], pc[1] - 0.6, z0 + 5.2), (pc[0], 4.4, z0 + 9.0), 0.26, aco, 10)
    tubo("gasoduto", (pc[0], 4.4, z0 + 9.0), (-4.2, 4.4, z0 + 9.0), 0.26, aco, 10)
    esfera("cotovelo", (pc[0], 4.4, z0 + 9.0), 0.3, aco, 10, 6)
    tubo("gasoduto_desce", (-4.2, 4.4, z0 + 9.0), (-4.2, 5.2, z0 + 8.0), 0.22, aco, 10)
    for px in (2.3, -1.4):
        viga("cavalete_gas", (px, 4.4, z0), (px, 4.4, z0 + 8.8), 0.22, ferro)
        cx("cavalete_trave", (px, 4.4, z0 + 8.75), (0.3, 0.9, 0.2), ferro, 0)

    # ---- galeria inclinada da correia transportadora até a boca do forno
    s0, s1 = Vector((6.0, -4.6, z0 + 1.2)), Vector((5.0, 1.9, z0 + 9.4))
    d = s1 - s0
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_euler()
    caixa("galeria", tuple((s0 + s1) / 2 + Vector((0, 0, 0.4))), (0.8, 0.7, d.length), telha, 0.04, rot=tuple(rot))
    viga("correia", s0 + Vector((0, 0, -0.02)), s1 + Vector((0, 0, -0.02)), 0.7, ferro, esp2=0.16)
    for k in range(1, 8):
        p = s0 + d * (k / 8)
        caixa("galeria_janela", tuple(p + Vector((0.42, 0, 0.4))), (0.06, 0.45, 0.3), amarelo, 0, rot=tuple(rot))
    for f in (0.25, 0.55, 0.82):
        p = s0 + d * f
        for s in (-1, 1):
            viga("perna_galeria", (p.x + s * 0.4, p.y, z0), (p.x + s * 0.4, p.y, p.z - 0.15), 0.14, amarelo)
        cx("trave_galeria", (p.x, p.y, p.z - 0.15), (1.0, 0.18, 0.16), amarelo, 0)
        for zf in (0.35, 0.7):
            cx("trave_galeria_baixa", (p.x, p.y, z0 + (p.z - z0) * zf), (0.9, 0.1, 0.1), amarelo, 0)
        if f > 0.3:
            for s in (-1, 1):
                viga("x_galeria", (p.x - 0.4, p.y, z0 + (p.z - z0) * (0.35 if s < 0 else 0.7)),
                     (p.x + 0.4, p.y, z0 + (p.z - z0) * (0.7 if s < 0 else 0.35)), 0.06, amarelo)
    bx("tremonha", 6.0, -5.4, z0, 1.5, 1.3, 1.3, ferro, 0.04)
    cilindro("tremonha_funil", (6.0, -5.4, z0 + 1.6), 0.8, 0.6, ferro, 4, rot=(0, 0, math.pi / 4), bevel=0,
             raio2=1.15)
    for (x, y, r) in ((4.6, -6.1, 0.9), (4.0, -5.2, 0.7), (4.9, -4.8, 0.6), (3.6, -6.3, 0.55)):
        esfera("minerio", (x, y, z0), r, tijolo, 8, 5, meia=True)

    # ---- piso de corrida: calha de gusa em brasa e carro-torpedo nos trilhos
    rx = 2.0
    for s in (-1, 1):
        cx("trilho", (rx + s * 0.4, -2.2, z0 + 0.05), (0.12, 9.4, 0.1), aco, 0)
    for k in range(13):
        cx("dormente", (rx, -6.6 + k * 0.72, z0 + 0.02), (1.1, 0.28, 0.05), ferro, 0)
    # calha do furo de corrida até a panela
    p0, p1 = (ax - 1.5, ay - 0.8, z0 + 1.6), (rx + 0.4, 0.6, z0 + 1.9)
    viga("calha", p0, p1, 0.4, ferro, esp2=0.3)
    viga("gusa", (p0[0], p0[1], p0[2] + 0.14), (p1[0], p1[1], p1[2] + 0.14), 0.24, brasa, esp2=0.08)
    coluna("jorro", rx, 0.45, z0 + 1.2, 0.12, 0.75, brasa, 8, bevel=0)
    bx("carro_panela", rx, 0.4, z0 + 0.2, 1.3, 1.6, 0.3, ferro, 0.03)
    coluna("panela", rx, 0.4, z0 + 0.5, 0.5, 0.75, aco, 12, raio2=0.62, bevel=0.03)
    coluna("panela_aco", rx, 0.4, z0 + 1.22, 0.55, 0.06, brasa, 12, bevel=0)
    # carro-torpedo
    ty = -3.2
    bx("torpedo_chassi", rx, ty, z0 + 0.3, 1.1, 3.6, 0.25, ferro, 0.03)
    for s in (-1, 1):
        bx("truque", rx, ty + s * 1.2, z0 + 0.1, 1.0, 0.9, 0.3, ferro, 0.03)
        for t in (-1, 1):
            roda("roda_torpedo", rx + t * 0.42, ty + s * 1.2 + 0.25, z0 + 0.25, 0.2, 0.1, aco, lados=8, bevel=0)
            roda("roda_torpedo", rx + t * 0.42, ty + s * 1.2 - 0.25, z0 + 0.25, 0.2, 0.1, aco, lados=8, bevel=0)
    cilindro("torpedo", (rx, ty, z0 + 1.15), 0.62, 1.8, aco, 14, rot=(RX, 0, 0), bevel=0.02)
    for s in (-1, 1):
        cilindro("torpedo_ponta", (rx, ty + s * 1.25, z0 + 1.15), 0.62, 0.7, aco, 14,
                 rot=(-s * RX, 0, 0), raio2=0.25, bevel=0)
        cilindro("torpedo_cinta", (rx, ty + s * 0.55, z0 + 1.15), 0.65, 0.12, ferro, 14, rot=(RX, 0, 0), bevel=0)
    bx("torpedo_boca", rx, ty, z0 + 1.6, 0.6, 0.5, 0.25, ferro, 0.02)
    bx("torpedo_brilho", rx, ty, z0 + 1.84, 0.42, 0.34, 0.04, brasa, 0)

    # ---- pátio de lingotes com pórtico rolante (frente, à esquerda)
    gx0, gx1, gy0, gy1, gz = -6.5, -0.3, -6.5, -4.2, 5.4
    for gx in (gx0, gx1):
        cx("trilho_portico", (gx, (gy0 + gy1) / 2, z0 + 0.1), (0.3, gy1 - gy0 + 1.0, 0.2), ferro, 0.02)
        for gy in (gy0, gy1):
            viga("perna_portico", (gx, gy, z0 + 0.2), (gx, (gy0 + gy1) / 2 + (gy - (gy0 + gy1) / 2) * 0.35, gz), 0.3,
                 amarelo, 0.03)
        cx("cabeceira", (gx, (gy0 + gy1) / 2, gz + 0.15), (0.45, 1.3, 0.4), amarelo, 0.04)
        cx("truque_portico", (gx, (gy0 + gy1) / 2, z0 + 0.35), (0.5, gy1 - gy0 + 0.4, 0.3), amarelo, 0.03)
    for s in (-1, 1):
        cx("viga_portico", ((gx0 + gx1) / 2, (gy0 + gy1) / 2 + s * 0.3, gz + 0.45), (gx1 - gx0 + 0.6, 0.22, 0.5),
           amarelo, 0.03)
    tx = -2.4
    cx("carro_ponte", (tx, (gy0 + gy1) / 2, gz + 0.85), (0.9, 1.0, 0.45), ferro, 0.04)
    cx("cabine_ponte", (tx + 0.8, (gy0 + gy1) / 2 - 0.6, gz - 0.2), (0.6, 0.6, 0.6), amarelo, 0.04)
    for s in (-1, 1):
        cx("cabo", (tx + s * 0.15, (gy0 + gy1) / 2, gz - 0.6), (0.04, 0.04, 2.4), ferro, 0)
    cx("moitao", (tx, (gy0 + gy1) / 2, gz - 1.9), (0.45, 0.35, 0.35), amarelo, 0.04)
    cx("garra", (tx, (gy0 + gy1) / 2, gz - 2.25), (1.6, 0.5, 0.12), ferro, 0.02)
    # placa em brasa pendurada na garra
    cx("placa_brasa", (tx, (gy0 + gy1) / 2, gz - 2.5), (1.4, 0.45, 0.3), brasa, 0.03)

    def pilha(px, py, camadas, quentes):
        for c in range(camadas):
            m = brasa if c >= camadas - quentes else aco
            for k in range(3):
                off = (k - 1) * 0.5
                if c % 2 == 0:
                    cx("lingote", (px, py + off, z0 + 0.2 + c * 0.38), (1.4, 0.42, 0.34), m, 0.05)
                else:
                    cx("lingote", (px + off, py, z0 + 0.2 + c * 0.38), (0.42, 1.4, 0.34), m, 0.05)

    pilha(-5.4, -5.4, 5, 0)
    pilha(-3.8, -5.6, 4, 1)
    pilha(-0.9, -5.7, 3, 2)
    pilha(-5.6, -3.4, 3, 0)
    # bobinas de aço prontas
    for (x, y) in ((-3.6, -3.2), (-2.6, -3.2), (-1.6, -3.2)):
        roda("bobina", x, y, z0 + 0.5, 0.5, 0.7, aco, eixo="y", lados=14)
        roda("bobina_miolo", x, y, z0 + 0.5, 0.2, 0.72, ferro, eixo="y", lados=8, bevel=0)

    return juntar("predio_steelmill_5")


# ================================================================ Poço de petróleo — faixa 1: sonda de madeira
def predio_oilwell_1():
    terra = mat("terra", "#8a7a58", 0.95)
    verde = mat("verde", "#6f9a45", 0.9)
    madeira = mat("madeira", "#7e5634", 0.85)
    tabua = mat("tabua", "#b8925a", 0.8)
    ferro = mat("ferro", "#3a3b3e", 0.5, 0.6)
    oleo = mat("oleo", "#121214", 0.1, 0.2)
    telha = mat("zinco", "#8a5c40", 0.7, 0.3)
    lona = mat("lona", "#ddd0a8", 0.95)

    z0 = 0.3
    bloco("chao", 0, 0, 0, 14, 14, z0, terra, 0.12)
    for (gx, gy, sx, sy) in ((-4.8, 3.0, 4.2, 7.8), (4.4, 5.0, 5.0, 3.8), (-5.6, -5.2, 2.6, 3.2)):
        bloco("grama", gx, gy, z0, sx, sy, 0.05, verde, 0.0)

    # ---- torre de sondagem de madeira (pirâmide de caibros)
    dx, dy, dh = -1.6, 2.4, 8.2
    rb, rt = 1.5, 0.32
    bloco("piso_sonda", dx, dy, z0, 3.6, 3.6, 0.3, tabua, 0.04)
    for k in range(7):
        cx("tabua_piso", (dx - 1.55 + k * 0.52, dy, z0 + 0.31), (0.06, 3.6, 0.03), madeira, 0)
    cantos = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for c in cantos:
        viga("perna", (dx + c[0] * rb, dy + c[1] * rb, z0 + 0.3), (dx + c[0] * rt, dy + c[1] * rt, z0 + dh), 0.24,
             madeira, 0.02)
    niveis = [0.2, 0.42, 0.62, 0.8]
    for f in niveis + [1.0]:
        r = rb + (rt - rb) * f
        z = z0 + 0.3 + (dh - 0.3) * f
        for k in range(4):
            a, b = cantos[k], cantos[(k + 1) % 4]
            viga("trave", (dx + a[0] * r, dy + a[1] * r, z), (dx + b[0] * r, dy + b[1] * r, z), 0.14, tabua)
    for i in range(len(niveis)):
        fa = 0 if i == 0 else niveis[i - 1]
        fb = niveis[i]
        ra, rb2 = rb + (rt - rb) * fa, rb + (rt - rb) * fb
        za, zb = z0 + 0.3 + (dh - 0.3) * fa, z0 + 0.3 + (dh - 0.3) * fb
        for k in range(4):
            a, b = cantos[k], cantos[(k + 1) % 4]
            viga("diagonal", (dx + a[0] * ra, dy + a[1] * ra, za), (dx + b[0] * rb2, dy + b[1] * rb2, zb), 0.09, tabua)
    # coroa, roldana e cabo
    bx("coroa", dx, dy, z0 + dh, 1.0, 1.0, 0.3, madeira, 0.03)
    roda("roldana", dx, dy, z0 + dh + 0.5, 0.32, 0.12, ferro, lados=10)
    cx("cabo", (dx, dy - 0.3, z0 + dh / 2 + 0.6), (0.04, 0.04, dh - 1.2), ferro, 0)
    cx("ferramenta_sonda", (dx, dy - 0.3, z0 + 1.6), (0.14, 0.14, 1.2), ferro, 0.02)
    coluna("boca_poco", dx, dy - 0.3, z0 + 0.3, 0.25, 0.4, ferro, 8, bevel=0.02)
    # balancim de madeira (perfuração a cabo) com poste sansão e roda de correia
    sxp, syp = dx + 2.6, dy - 0.3
    for t in (-1, 1):
        viga("sansao", (sxp + t * 0.6, syp, z0), (sxp, syp, z0 + 2.4), 0.22, madeira, 0.02)
    cx("balancim", (dx + 1.7, syp, z0 + 2.55), (3.6, 0.3, 0.32), madeira, 0.03, rot=(0, math.radians(4), 0))
    roda("roda_correia", sxp + 1.9, syp - 0.1, z0 + 1.35, 1.1, 0.2, madeira, eixo="y", lados=14)
    roda("roda_cubo", sxp + 1.9, syp - 0.1, z0 + 1.35, 0.2, 0.4, ferro, eixo="y", lados=8)
    for k in range(4):
        a = k * math.pi / 4
        cx("raio_roda", (sxp + 1.9, syp - 0.22, z0 + 1.35), (2.0, 0.06, 0.1), tabua, 0, rot=(0, a, 0))
    viga("biela", (sxp + 1.9 - 0.6, syp - 0.3, z0 + 1.35), (sxp + 0.9, syp - 0.3, z0 + 2.5), 0.1, madeira)
    for t in (-1, 1):
        bx("mancal_roda", sxp + 1.9, syp - 0.1 + t * 0.35, z0, 0.3, 0.2, 1.4, madeira, 0.02)

    # ---- casa de máquinas de tábuas com caldeira e chaminé fina
    ex, ey = 4.8, 2.0
    bloco("casa_maquinas", ex, ey, z0, 2.6, 2.6, 2.0, tabua, 0.04)
    for k in range(6):
        cx("ripa", (ex - 1.3 - 0.04, ey - 1.1 + k * 0.44, z0 + 1.0), (0.06, 0.07, 1.95), madeira, 0)
        cx("ripa", (ex - 1.1 + k * 0.44, ey - 1.34, z0 + 1.0), (0.07, 0.06, 1.95), madeira, 0)
    caibro_agua("casa_teto", ex, ey, z0 + 2.5, z0 + 2.0, 3.0, 3.0, telha, esp=0.12)
    cx("correia", (ex - 1.9, syp - 0.1, z0 + 1.4), (1.8, 0.06, 0.1), ferro, 0, rot=(0, math.radians(-6), 0))
    cx("casa_porta", (ex + 0.4, ey - 1.34, z0 + 0.8), (0.7, 0.06, 1.4), madeira, 0.01)
    coluna("chamine_vapor", ex + 0.6, ey + 0.7, z0 + 2.2, 0.16, 3.2, ferro, 8, bevel=0)
    coluna("chamine_vapor_topo", ex + 0.6, ey + 0.7, z0 + 5.3, 0.24, 0.2, ferro, 8, bevel=0)
    cilindro("caldeira", (ex, ey + 2.0, z0 + 0.65), 0.55, 1.8, ferro, 12, rot=(0, RX, 0), bevel=0.02)
    for sx in (-1, 1):
        bx("caldeira_pe", ex + sx * 0.6, ey + 2.0, z0, 0.3, 0.8, 0.2, tabua, 0.02)
    coluna("caldeira_cano", ex + 0.5, ey + 2.0, z0 + 1.1, 0.1, 1.2, ferro, 6, bevel=0)

    # ---- tanque pequeno de aduelas de madeira com aros
    tx, ty, tr, th = 3.6, -3.4, 1.2, 1.8
    bloco("tanque_estrado", tx, ty, z0, 2.8, 2.8, 0.2, tabua, 0.03)
    coluna("tanque", tx, ty, z0 + 0.2, tr, th, madeira, 16, bevel=0.02)
    for f in (0.15, 0.5, 0.85):
        coluna("tanque_aro", tx, ty, z0 + 0.2 + th * f, tr + 0.03, 0.08, ferro, 16, bevel=0)
    coluna("tanque_teto", tx, ty, z0 + 0.2 + th, tr + 0.12, 0.55, tabua, 16, bevel=0.02, raio2=0.2)
    viga("tanque_escada", (tx - 1.5, ty - 0.5, z0), (tx - 1.0, ty - 0.4, z0 + th + 0.2), 0.1, madeira)
    viga("tanque_escada", (tx - 1.5, ty - 0.1, z0), (tx - 1.0, ty, z0 + th + 0.2), 0.1, madeira)
    for k in range(5):
        f = (k + 0.5) / 5
        cx("degrau", (tx - 1.5 + 0.5 * f, ty - 0.25, z0 + (th + 0.2) * f), (0.07, 0.4, 0.05), madeira, 0)
    # cano baixo do poço até o tanque, sobre calços de madeira
    rota = [(dx, dy - 1.9), (dx, -0.4), (tx - 1.4, -0.4), (tx - 1.4, ty + 0.2), (tx - tr, ty + 0.2)]
    for (ax, ay), (qx, qy) in zip(rota, rota[1:]):
        tubo("cano", (ax, ay, z0 + 0.35), (qx, qy, z0 + 0.35), 0.1, ferro, 6)
        L = math.hypot(qx - ax, qy - ay)
        for k in range(1, int(L / 1.5) + 1):
            f = k / (int(L / 1.5) + 1)
            bx("calco", ax + (qx - ax) * f, ay + (qy - ay) * f, z0, 0.35, 0.35, 0.25, madeira, 0.02)
    for (ax, ay) in rota[1:-1]:
        esfera("cotovelo", (ax, ay, z0 + 0.35), 0.14, ferro, 6, 4)
    # poças de óleo
    coluna("poca", dx + 0.6, dy - 2.2, z0, 0.9, 0.03, oleo, 12, bevel=0)
    coluna("poca", tx - 1.2, ty - 1.2, z0, 0.55, 0.03, oleo, 10, bevel=0)

    # ---- barracas de lona dos sondadores (frente, à esquerda)
    for (bxp, byp, rz) in ((-4.6, -3.4, 0.0), (-2.0, -4.85, math.radians(-12))):
        def barraca():
            telhado("barraca", 0, 0, 0, 2.0, 2.4, 1.5, lona)
            cx("barraca_porta", (0, -1.21, 0.5), (0.6, 0.04, 0.9), madeira, 0)
            coluna("barraca_mastro", 0, -1.25, 0, 0.04, 1.65, madeira, 5, bevel=0)
            for s in (-1, 1):
                viga("barraca_corda", (0, -1.25, 1.55), (s * 0.5, -1.9, 0.0), 0.02, madeira)
        montar(barraca, bxp, byp, z0, rz)
    # fogueira com caldeirão
    for k in range(5):
        a = k / 5 * math.tau
        esfera("pedra_fogueira", (-3.3 + math.cos(a) * 0.4, -1.4 + math.sin(a) * 0.4, z0), 0.14, ferro, 6, 4, meia=True)
    for k in range(3):
        a = k / 3 * math.tau
        viga("tripe", (-3.3 + math.cos(a) * 0.55, -1.4 + math.sin(a) * 0.55, z0), (-3.3, -1.4, z0 + 1.1), 0.05,
             madeira)
    coluna("caldeirao", -3.3, -1.4, z0 + 0.3, 0.22, 0.3, ferro, 8, bevel=0.02, raio2=0.26)

    # ---- barris de madeira de óleo, pilha de tábuas e carrinho de mão
    for (x, y) in ((0.6, -4.8), (1.3, -5.2), (0.9, -5.8), (1.7, -6.1)):
        barril(x, y, z0, madeira, ferro, oleo, s=0.9)
    cilindro("barril_deitado", (2.4, -4.7, z0 + 0.32), 0.32, 0.85, madeira, 10, rot=(0, RX, 0), bevel=0.03)
    for o in (-0.28, 0.28):
        roda("barril_aro", 2.4 + o, -4.7, z0 + 0.32, 0.34, 0.07, ferro, lados=10, bevel=0)
    for c in range(3):
        for k in range(4):
            cx("tabua_pilha", (-0.6 + k * 0.42, 5.8 if c % 2 == 0 else 5.8, z0 + 0.08 + c * 0.14), (0.38, 2.2, 0.12),
               tabua, 0.01)
    bx("cavalete_tabua", 5.6, -1.2, z0, 0.2, 1.4, 0.7, madeira, 0.02)
    for k in range(4):
        viga("cano_reserva", (5.0, -1.6 + k * 0.25, z0 + 0.82), (6.6, -1.6 + k * 0.25, z0 + 0.82), 0.1, ferro)
    # carroção de madeira carregado de barris (sem cavalo) e caixotes
    def carrocao():
        cx("carrocao", (0, 0, 0.95), (1.5, 2.8, 0.14), tabua, 0.02)
        for sx in (-1, 1):
            cx("carrocao_lado", (sx * 0.72, 0, 1.2), (0.08, 2.8, 0.4), madeira, 0.01)
            for sy in (-1, 1):
                roda("carrocao_roda", sx * 0.85, sy * 0.9, 0.55, 0.55, 0.1, madeira, lados=12)
                roda("carrocao_cubo", sx * 0.92, sy * 0.9, 0.55, 0.12, 0.12, ferro, lados=6, bevel=0)
        for sy in (-1, 1):
            cx("carrocao_eixo", (0, sy * 0.9, 0.55), (1.7, 0.1, 0.1), madeira, 0)
        viga("carrocao_lanca", (0, -1.4, 0.8), (0, -2.8, 0.35), 0.1, madeira)
        cx("carrocao_canga", (0, -2.8, 0.38), (1.0, 0.1, 0.1), madeira, 0)
        for (bx_, by_) in ((-0.33, -0.85), (0.33, -0.85), (-0.33, 0.0), (0.33, 0.0)):
            barril(bx_, by_, 1.02, madeira, ferro, oleo, s=0.85)
        cilindro("barril_deitado", (0, 0.95, 1.35), 0.3, 1.2, madeira, 10, rot=(0, RX, 0), bevel=0.03)
    montar(carrocao, -5.2, 1.4, z0, math.radians(15))
    for (kx, ky, kz) in ((-5.6, 4.4, 0), (-4.8, 4.6, 0), (-5.2, 4.5, 0.62)):
        bx("caixote", kx, ky, z0 + kz, 0.7, 0.7, 0.62, tabua, 0.03)
        cx("caixote_ripa", (kx, ky - 0.36, z0 + kz + 0.31), (0.7, 0.04, 0.1), madeira, 0)
    # lampião num poste perto da torre
    bx("poste_lampiao", 0.6, -1.4, z0, 0.14, 0.14, 2.2, madeira, 0.02)
    cx("lampiao_braco", (0.85, -1.4, z0 + 2.1), (0.5, 0.08, 0.08), madeira, 0)
    cx("lampiao", (1.05, -1.4, z0 + 1.85), (0.22, 0.22, 0.3), lona, 0.02)
    # moitas
    for (mx, my, r) in ((-6.2, 6.0, 0.5), (6.2, 6.2, 0.45), (-6.3, -0.6, 0.4), (6.3, -6.2, 0.5), (-1.0, 6.4, 0.35)):
        esfera("moita", (mx, my, z0 + 0.15), r, verde, 8, 5)

    return juntar("predio_oilwell_1")


# ================================================================ Poço de petróleo — faixa 5: refinaria
def predio_oilwell_5():
    piso = mat("piso", "#9a9488", 0.95)
    branco = mat("branco", "#e6e2d6", 0.5, 0.2)
    verm = mat("vermelho", "#b8322b", 0.6)
    ferro = mat("ferro", "#3a3b3e", 0.5, 0.6)
    amarelo = mat("amarelo", "#e0b02a", 0.5, 0.3)
    aco = mat("aco", "#b4b8bc", 0.3, 0.8)
    fogo = mat("fogo", "#ff7a1a", 0.4, 0.0, 1.5)
    azul = mat("azul", "#2f4f7a", 0.5, 0.3)

    z0 = 0.3
    bloco("piso", 0, 0, 0, 14, 14, z0, piso, 0.12)
    # faixas amarelas das ruas internas
    for (x, y, sx, sy) in ((0.0, -1.0, 13.4, 0.12), (0.4, -3.0, 0.12, 7.6)):
        bx("faixa", x, y, z0, sx, sy, 0.02, amarelo, 0)

    def plataforma(x, y, z, r, m_grade):
        """Plataforma redonda em volta de uma coluna, com guarda-corpo."""
        coluna("plataforma", x, y, z, r + 0.45, 0.1, ferro, 14, bevel=0)
        n = 10
        pts = []
        for k in range(n):
            a = k / n * math.tau
            p = (x + math.cos(a) * (r + 0.4), y + math.sin(a) * (r + 0.4))
            cx("guarda_poste", (p[0], p[1], z + 0.35), (0.05, 0.05, 0.6), m_grade, 0)
            pts.append(p)
        for p, q in zip(pts, pts[1:] + pts[:1]):
            viga("guarda", (p[0], p[1], z + 0.62), (q[0], q[1], z + 0.62), 0.05, m_grade)

    # ---- torres de destilação (fundo, à esquerda)
    torres = ((-5.3, 4.9, 0.9, 12.8), (-3.2, 5.6, 0.7, 10.4), (-4.9, 2.4, 0.58, 8.2))
    for (x, y, r, h) in torres:
        coluna("torre_base", x, y, z0, r + 0.35, 0.6, piso, 14, bevel=0.03)
        coluna("torre", x, y, z0 + 0.6, r, h, aco, 14, bevel=0)
        esfera("torre_topo", (x, y, z0 + 0.6 + h), r, aco, 14, 6, meia=True)
        for f in (0.33, 0.66, 0.97):
            plataforma(x, y, z0 + 0.6 + h * f, r, amarelo)
        for f in (0.15, 0.5, 0.83):
            coluna("torre_anel", x, y, z0 + 0.6 + h * f, r + 0.03, 0.1, ferro, 14, bevel=0)
        # escada de marinheiro na frente
        ly = y - r - 0.12
        for s in (-1, 1):
            cx("escada", (x + s * 0.2, ly, z0 + 0.6 + h / 2), (0.05, 0.05, h), ferro, 0)
        for k in range(int(h / 0.8)):
            cx("degrau", (x, ly, z0 + 1.0 + k * 0.8), (0.4, 0.04, 0.04), ferro, 0)
        # linha de topo descendo até o cano de baixo
        tubo("linha_topo", (x + r * 0.6, y, z0 + 0.6 + h + r * 0.6), (x + r + 0.5, y, z0 + 0.6 + h + 0.2), 0.12, aco, 8)
        tubo("linha_topo", (x + r + 0.5, y, z0 + 0.6 + h + 0.2), (x + r + 0.5, y, z0 + 2.8), 0.12, aco, 8)
    # forno de aquecimento de tijolo (caixa vermelha) com chaminé alta
    fx, fy = -1.3, 5.2
    bloco("forno", fx, fy, z0, 2.4, 1.8, 3.0, verm, 0.05)
    bx("forno_topo", fx, fy, z0 + 3.0, 2.6, 2.0, 0.2, ferro, 0.03)
    for k in range(3):
        cx("forno_janela", (fx - 0.7 + k * 0.7, fy - 0.92, z0 + 0.8), (0.4, 0.06, 0.3), fogo, 0)
    for k in range(4):
        bx("forno_nervura", fx - 1.05 + k * 0.7, fy - 0.92, z0, 0.12, 0.1, 3.0, ferro, 0)
    coluna("forno_chamine", fx + 0.5, fy + 0.2, z0 + 3.2, 0.35, 6.4, ferro, 10, bevel=0, raio2=0.28)
    for zz in (z0 + 7.0, z0 + 8.4):
        coluna("forno_chamine_faixa", fx + 0.5, fy + 0.2, zz, 0.33, 0.4, branco, 10, bevel=0)

    # ---- tubovia (rack de canos) atravessando o pátio
    ry, rz_ = 1.0, z0 + 2.6
    for xx in (-6.2, -4.2, -2.2, -0.2, 1.8):
        for s in (-1, 1):
            bx("rack_pilar", xx, ry + s * 0.5, z0, 0.18, 0.18, rz_ - z0 + 0.6, ferro, 0.02)
        cx("rack_trave", (xx, ry, rz_), (0.22, 1.25, 0.18), ferro, 0)
        cx("rack_trave", (xx, ry, rz_ + 0.6), (0.22, 1.25, 0.18), ferro, 0)
    for k, (m, rr) in enumerate(((amarelo, 0.14), (aco, 0.12), (verm, 0.12), (azul, 0.14))):
        yy = ry - 0.42 + k * 0.28
        tubo("rack_cano", (-6.6, yy, rz_ + 0.12 + rr), (2.6, yy, rz_ + 0.12 + rr), rr, m, 8)
    for k, (m, rr) in enumerate(((aco, 0.16), (branco, 0.12))):
        yy = ry - 0.25 + k * 0.45
        tubo("rack_cano", (-6.6, yy, rz_ + 0.72 + rr), (2.6, yy, rz_ + 0.72 + rr), rr, m, 8)
    # descidas do rack até os tanques
    tubo("descida", (2.6, 1.14, rz_ + 0.26), (3.2, 1.14, rz_ + 0.26), 0.12, verm, 8)
    tubo("descida", (3.2, 1.14, rz_ + 0.26), (3.2, 1.14, z0 + 0.6), 0.12, verm, 8)

    # ---- tanques grandes de teto flutuante (direita)
    def tanque(tx, ty, r, h, faixa):
        coluna("tanque_base", tx, ty, z0, r + 0.25, 0.25, piso, 22, bevel=0.03)
        coluna("tanque", tx, ty, z0 + 0.25, r, h, branco, 22, bevel=0)
        coluna("tanque_faixa", tx, ty, z0 + 0.25 + h * 0.6, r + 0.04, h * 0.16, faixa, 22, bevel=0)
        # teto flutuante: o topo do cilindro fica abaixo da borda (anel oco por cima)
        zt_ = z0 + 0.25 + h
        anel("tanque_borda", tx, ty, zt_ - 0.02, r - 0.05, 0.45, 0.12, branco, 22)
        anel("tanque_aba", tx, ty, zt_ + 0.43, r - 0.03, 0.08, 0.2, ferro, 22)
        coluna("tanque_teto_miolo", tx, ty, zt_, r * 0.35, 0.1, aco, 14, bevel=0)
        for k in range(8):
            a = k / 8 * math.tau
            viga("tanque_teto_raio", (tx + math.cos(a) * r * 0.35, ty + math.sin(a) * r * 0.35, zt_ + 0.03),
                 (tx + math.cos(a) * (r - 0.15), ty + math.sin(a) * (r - 0.15), zt_ + 0.03), 0.06, ferro)
        for k in range(10):
            a = k / 10 * math.tau
            bx("tanque_nervura", tx + math.cos(a) * (r + 0.02), ty + math.sin(a) * (r + 0.02), z0 + 0.25, 0.14, 0.14, h,
               branco, 0.02, rz=a)
        # escada em espiral subindo pelo costado (lado da frente)
        a0, a1 = math.radians(-160), math.radians(-40)
        n = 6
        for k in range(n):
            fa, fb = k / n, (k + 1) / n
            aa, ab = a0 + (a1 - a0) * fa, a0 + (a1 - a0) * fb
            pa = (tx + math.cos(aa) * (r + 0.3), ty + math.sin(aa) * (r + 0.3), z0 + 0.25 + h * fa)
            pb = (tx + math.cos(ab) * (r + 0.3), ty + math.sin(ab) * (r + 0.3), z0 + 0.25 + h * fb)
            viga("tanque_escada", pa, pb, 0.3, ferro, esp2=0.08)
            viga("tanque_corrimao", (pa[0], pa[1], pa[2] + 0.6), (pb[0], pb[1], pb[2] + 0.6), 0.05, amarelo)
        coluna("tanque_respiro", tx + r * 0.4, ty + r * 0.3, z0 + 0.25 + h - 0.1, 0.18, 0.6, ferro, 8, bevel=0)

    tanque(4.3, 4.3, 2.4, 3.8, verm)
    tanque(4.7, -1.0, 1.8, 3.2, azul)

    # ---- esferas de gás sobre pernas (frente, à direita)
    for (sx_, sy_, r) in ((1.9, -4.6, 1.25), (4.9, -5.0, 1.45)):
        zc = z0 + r + 1.1
        for k in range(6):
            a = k / 6 * math.tau
            px, py = sx_ + math.cos(a) * r * 0.85, sy_ + math.sin(a) * r * 0.85
            bx("esfera_perna", px, py, z0, 0.18, 0.18, zc - z0, ferro, 0.02)
        for k in range(6):
            a, b = k / 6 * math.tau, (k + 1) / 6 * math.tau
            viga("esfera_trava", (sx_ + math.cos(a) * r * 0.85, sy_ + math.sin(a) * r * 0.85, z0 + 0.3),
                 (sx_ + math.cos(b) * r * 0.85, sy_ + math.sin(b) * r * 0.85, zc - 0.4), 0.05, ferro)
        esfera("esfera_gas", (sx_, sy_, zc), r, branco, 16, 10)
        coluna("esfera_cinta", sx_, sy_, zc - 0.1, r + 0.02, 0.2, azul, 16, bevel=0)
        coluna("esfera_topo", sx_, sy_, zc + r - 0.08, 0.3, 0.2, ferro, 8, bevel=0)
        viga("esfera_escada", (sx_ - r - 0.4, sy_ - 0.3, z0), (sx_ - 0.2, sy_ - 0.3, zc + r), 0.25, amarelo,
             esp2=0.08)

    # ---- tocha (flare) alta com chama (frente, à esquerda)
    flx, fly, flh = -5.6, -5.4, 12.0
    bx("tocha_base", flx, fly, z0, 1.2, 1.2, 0.5, piso, 0.04)
    coluna("tocha", flx, fly, z0 + 0.5, 0.25, flh, ferro, 10, bevel=0)
    for k in range(5):
        coluna("tocha_faixa", flx, fly, z0 + 0.5 + flh * (0.15 + k * 0.17), 0.27, flh * 0.08, verm if k % 2 else branco,
               10, bevel=0)
    coluna("tocha_ponta", flx, fly, z0 + 0.5 + flh, 0.35, 0.4, aco, 10, bevel=0.02)
    chama(flx, fly, z0 + 0.95 + flh, fogo, s=1.8)
    for (ax, ay) in ((-3.6, -6.6), (-6.7, -3.2), (-3.8, -3.6)):
        barra("estai", (flx, fly, z0 + flh * 0.7), (ax, ay, z0 + 0.1), 0.02, ferro, 4)
    tubo("linha_tocha", (flx + 0.3, fly + 0.2, z0 + 0.4), (flx + 0.3, ry - 0.42, z0 + 0.4), 0.12, amarelo, 8)
    tubo("linha_tocha", (flx + 0.3, ry - 0.42, z0 + 0.4), (flx + 0.3, ry - 0.42, rz_ + 0.26), 0.12, amarelo, 8)

    # ---- cavalo-mecânico pequeno ainda bombeando (lembrança do poço original)
    def balancim():
        bx("skid", 0, 0, 0, 3.2, 0.8, 0.2, ferro, 0.03)
        for t in (-1, 1):
            viga("sansao", (0, t * 0.35, 0.2), (0, t * 0.08, 1.8), 0.13, verm, 0.02)
        cx("viga", (0.2, 0, 2.0), (2.8, 0.2, 0.26), ferro, 0.02, rot=(0, math.radians(-6), 0))
        prisma("cabeca", [(1.4, 1.75), (1.9, 1.95), (2.05, 2.3), (1.9, 2.6), (1.4, 2.45)], -0.15, 0.15, verm, bevel=0.02)
        tubo("haste", (2.05, 0, 1.8), (2.05, 0, 0.5), 0.03, branco, 6)
        coluna("poco", 2.05, 0, 0, 0.14, 0.55, amarelo, 8, bevel=0)
        bx("redutor", -1.0, 0, 0.2, 0.55, 0.45, 0.55, ferro, 0.03)
        cx("contrapeso", (-1.4, 0, 0.55), (0.55, 0.5, 0.4), verm, 0.03)
        viga("biela", (-1.3, 0.3, 0.6), (-1.2, 0.3, 1.85), 0.06, ferro)
    montar(balancim, -2.6, -3.4, z0, 0.0)

    # ---- casa de controle e caminhão-tanque na plataforma de carga
    bloco("casa_controle", -1.0, -6.0, z0, 2.6, 1.6, 1.8, branco, 0.04)
    bx("casa_controle_teto", -1.0, -6.0, z0 + 1.8, 2.8, 1.8, 0.16, azul, 0.02)
    for k in range(3):
        cx("casa_janela", (-1.8 + k * 0.8, -6.82, z0 + 1.2), (0.55, 0.06, 0.45), azul, 0)
    cx("casa_porta", (0.0, -6.82, z0 + 0.7), (0.5, 0.06, 1.3), ferro, 0)
    # válvulas e bombas no chão perto dos tanques
    for (vx, vy) in ((2.4, 2.2), (2.4, -1.6), (6.6, 1.6)):
        bx("bomba", vx, vy, z0, 0.7, 0.5, 0.5, azul, 0.03)
        roda("bomba_volante", vx, vy - 0.3, z0 + 0.7, 0.2, 0.05, verm, eixo="y", lados=10, bevel=0)
        tubo("bomba_haste", (vx, vy, z0 + 0.5), (vx, vy - 0.3, z0 + 0.7), 0.04, ferro, 6)

    return juntar("predio_oilwell_5")


# ================================================================ Casa da Moeda — faixa 1: casa de contagem
def predio_mint_1():
    pedra = mat("pedra", "#cbbf9f", 0.85)
    cinza = mat("cantaria", "#8e8a80", 0.9)
    telha = mat("telha", "#a83a2e", 0.7)
    madeira = mat("madeira", "#7a5a32", 0.8)
    aco = mat("aco", "#4c5258", 0.4, 0.8)
    ouro = mat("ouro", "#e2b84a", 0.3, 0.9)
    vidro = mat("vidro", "#2a3a4a", 0.25, 0.3)
    verde = mat("verde", "#5f9a3e", 0.85)

    z0 = 0.3
    bloco("praca", 0, 0, 0, 14, 14, z0, cinza, 0.12)
    for (gx, gy, sx, sy) in ((-4.6, 4.6, 4.6, 4.4), (5.0, 4.8, 3.8, 4.0), (-5.0, -4.6, 3.6, 4.4), (5.2, -5.4, 3.2, 2.8)):
        bloco("grama", gx, gy, z0, sx, sy, 0.05, verde, 0.0)
    bloco("calcada", 0.4, -3.8, z0, 4.6, 6.0, 0.06, pedra, 0.02)

    # ---- casa de pedra de um pavimento
    hx, hy, HW, HD, HH = 0.0, 2.2, 6.2, 4.4, 3.0
    fy = hy - HD / 2
    bloco("embasamento", hx, hy, z0, HW + 0.3, HD + 0.3, 0.45, cinza, 0.05)
    bloco("casa", hx, hy, z0 + 0.45, HW, HD, HH - 0.45, pedra, 0.04)
    # cunhais (pedras de canto alternadas)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for k in range(4):
                bx("cunhal", hx + sx * (HW / 2 - 0.12 + 0.06 * (k % 2)), hy + sy * (HD / 2 - 0.12 + 0.06 * ((k + 1) % 2)),
                   z0 + 0.5 + k * 0.62, 0.42 + 0.12 * (k % 2), 0.42 + 0.12 * ((k + 1) % 2), 0.5, cinza, 0.05)
    bx("cimalha", hx, hy, z0 + HH - 0.2, HW + 0.2, HD + 0.2, 0.2, cinza, 0.03)
    telhado_x("telhado", hx, hy, z0 + HH, HW + 0.1, HD, 1.8, telha, pedra, esp=0.22, beiral=0.35)
    bloco("chamine", hx + 2.0, hy + 1.0, z0 + HH + 0.4, 0.6, 0.6, 2.2, cinza, 0.03)
    bx("chamine_topo", hx + 2.0, hy + 1.0, z0 + HH + 2.6, 0.75, 0.75, 0.15, cinza, 0.02)
    # porta reforçada de madeira com cravos de ferro e verga de pedra
    zp = z0 + 0.45
    cx("porta_moldura", (hx, fy - 0.05, zp + 1.05), (1.4, 0.12, 2.1), cinza, 0.03)
    cx("porta", (hx, fy - 0.1, zp + 0.98), (1.05, 0.1, 1.9), madeira, 0.02)
    for zz in (0.45, 1.0, 1.55):
        cx("porta_cinta", (hx, fy - 0.16, zp + zz), (1.05, 0.04, 0.1), aco, 0)
        for k in range(3):
            esfera("cravo", (hx - 0.35 + k * 0.35, fy - 0.18, zp + zz), 0.04, aco, 6, 3)
    esfera("macaneta", (hx + 0.38, fy - 0.2, zp + 1.0), 0.06, ouro, 6, 4)
    # janelas gradeadas com postigos
    for xx in (hx - 2.0, hx + 2.0):
        cx("janela_moldura", (xx, fy - 0.04, zp + 1.3), (1.0, 0.1, 1.1), cinza, 0.02)
        cx("janela", (xx, fy - 0.08, zp + 1.3), (0.75, 0.08, 0.85), vidro, 0)
        for k in range(4):
            cx("grade", (xx - 0.28 + k * 0.19, fy - 0.14, zp + 1.3), (0.04, 0.04, 0.85), aco, 0)
        cx("peitoril", (xx, fy - 0.12, zp + 0.68), (1.1, 0.22, 0.1), cinza, 0.02)
        for sx in (-1, 1):
            cx("postigo", (xx + sx * 0.66, fy - 0.1, zp + 1.3), (0.38, 0.06, 0.9), madeira, 0.01)
    for sx in (-1, 1):
        for yy in (hy - 0.9, hy + 0.9):
            cx("janela_lado", (hx + sx * (HW / 2 + 0.04), yy, zp + 1.3), (0.08, 0.7, 0.8), vidro, 0)
            for k in range(3):
                cx("grade", (hx + sx * (HW / 2 + 0.1), yy - 0.2 + k * 0.2, zp + 1.3), (0.04, 0.04, 0.8), aco, 0)
    # alpendre sobre a porta
    for sx in (-1, 1):
        bx("alpendre_pilar", hx + sx * 0.95, fy - 1.15, z0, 0.16, 0.16, 2.6, madeira, 0.02)
        viga("alpendre_mao", (hx + sx * 0.95, fy - 1.15, z0 + 2.2), (hx + sx * 0.95, fy - 0.1, z0 + 2.8), 0.1, madeira)
    cx("alpendre_viga", (hx, fy - 1.15, z0 + 2.65), (2.2, 0.18, 0.18), madeira, 0.02)
    caibro_agua("alpendre", hx, fy - 0.6, z0 + 3.1, z0 + 2.65, 2.6, 1.4, telha, esp=0.14)
    bx("degrau", hx, fy - 0.45, z0, 1.6, 0.6, 0.3, cinza, 0.03)

    # ---- cofre de ferro grande, ao lado da casa, com segredo dourado
    def cofre():
        bx("cofre_pe", 0, 0, 0, 1.6, 1.2, 0.18, aco, 0.03)
        bx("cofre", 0, 0, 0.18, 1.4, 1.1, 1.75, aco, 0.08)
        cx("cofre_porta", (0, -0.57, 1.05), (1.15, 0.06, 1.5), aco, 0.04)
        cx("cofre_friso", (0, -0.61, 1.05), (1.0, 0.03, 1.35), ouro, 0.0)
        cx("cofre_porta2", (0, -0.63, 1.05), (0.92, 0.04, 1.27), aco, 0.03)
        roda("cofre_segredo", 0, -0.68, 1.3, 0.2, 0.06, ouro, eixo="y", lados=12, bevel=0)
        roda("cofre_segredo_miolo", 0, -0.72, 1.3, 0.08, 0.05, aco, eixo="y", lados=8, bevel=0)
        for a in (0, math.pi / 2):
            cx("cofre_manopla", (0.0, -0.7, 0.78), (0.5, 0.04, 0.07), ouro, 0, rot=(0, a, 0))
        for s in (-1, 1):
            cx("dobradica", (-0.6, -0.6, 1.05 + s * 0.5), (0.12, 0.1, 0.2), ouro, 0)
        cx("cofre_topo", (0, 0, 1.97), (1.5, 1.2, 0.08), ouro, 0.02)
    montar(cofre, 3.0, -1.3, z0, math.radians(-15))
    # sacos de moedas e bancada de contagem com balança
    for (sx_, sy_, s) in ((4.3, -2.0, 1.0), (4.0, -2.7, 0.8), (4.8, -2.8, 0.9)):
        esfera("saco", (sx_, sy_, z0 + 0.32 * s), 0.38 * s, pedra, 8, 6)
        coluna("saco_boca", sx_, sy_, z0 + 0.62 * s, 0.13 * s, 0.18 * s, pedra, 6, bevel=0, raio2=0.2 * s)
        esfera("saco_moedas", (sx_, sy_, z0 + 0.82 * s), 0.12 * s, ouro, 6, 4)
    bx("mesa", -1.9, -2.3, z0 + 0.7, 1.6, 0.8, 0.1, madeira, 0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx("mesa_pe", -1.9 + sx * 0.7, -2.3 + sy * 0.32, z0, 0.1, 0.1, 0.7, madeira, 0)
    coluna("balanca_pe", -2.3, -2.3, z0 + 0.8, 0.05, 0.6, ouro, 6, bevel=0)
    cx("balanca_braco", (-2.3, -2.3, z0 + 1.4), (0.7, 0.04, 0.04), ouro, 0)
    for sx in (-1, 1):
        coluna("balanca_prato", -2.3 + sx * 0.33, -2.3, z0 + 1.05, 0.15, 0.04, ouro, 8, bevel=0)
    for k in range(3):
        coluna("pilha_moedas", -1.6 + k * 0.25, -2.4 + (k % 2) * 0.15, z0 + 0.8, 0.09, 0.08 + k * 0.06, ouro, 8, bevel=0)
    bx("banquinho", -1.9, -1.6, z0, 0.4, 0.4, 0.45, madeira, 0.02)
    # baú de ferro e madeira num carrinho de mão
    def carrinho():
        cx("carrinho", (0, 0, 0.5), (1.0, 0.7, 0.12), madeira, 0.02)
        roda("carrinho_roda", 0.55, 0, 0.3, 0.3, 0.08, madeira, lados=10, bevel=0)
        for sy in (-1, 1):
            viga("carrinho_braco", (0.3, sy * 0.3, 0.5), (-0.9, sy * 0.33, 0.45), 0.07, madeira)
            bx("carrinho_pe", -0.3, sy * 0.3, 0, 0.08, 0.08, 0.45, madeira, 0)
        cx("bau", (0, 0, 0.8), (0.8, 0.5, 0.45), madeira, 0.03)
        cx("bau_tampa", (0, 0, 1.08), (0.84, 0.54, 0.12), aco, 0.03)
        for sx in (-1, 1):
            cx("bau_cinta", (sx * 0.25, 0, 0.82), (0.07, 0.54, 0.5), aco, 0)
        cx("bau_fecho", (0, -0.27, 0.95), (0.1, 0.04, 0.12), ouro, 0)
    montar(carrinho, -3.8, -5.6, z0, math.radians(20))

    # ---- muro baixo de pedra com sebe na frente, lampião e árvores
    for (x0, x1) in ((-6.6, -2.0), (2.6, 6.6)):
        L = x1 - x0
        bx("muro", (x0 + x1) / 2, -6.5, z0, L, 0.45, 0.55, cinza, 0.04)
        bx("muro_topo", (x0 + x1) / 2, -6.5, z0 + 0.55, L + 0.1, 0.55, 0.1, pedra, 0.02)
        for k in range(int(L / 0.7)):
            esfera("sebe", (x0 + 0.35 + k * 0.7, -6.0, z0 + 0.35), 0.38, verde, 8, 5)
    for sx in (-1, 1):
        bx("pilar_portao", 0.3 + sx * 2.3, -6.5, z0, 0.6, 0.6, 1.0, cinza, 0.04)
        esfera("pilar_bola", (0.3 + sx * 2.3, -6.5, z0 + 1.2), 0.22, pedra, 8, 5)
    poste_luz(2.0, -4.6, z0, aco, ouro, aco, alt=2.2)
    arvore(-5.0, 4.6, z0, madeira, verde, 1.1)
    arvore(5.4, 5.0, z0, madeira, verde, 0.9)
    arvore(-5.6, -3.6, z0, madeira, verde, 0.75)
    for (mx, my, r) in ((-3.6, 0.6, 0.45), (3.6, 0.8, 0.45), (5.6, -0.4, 0.4)):
        esfera("moita", (mx, my, z0 + 0.25), r, verde, 8, 5)

    return juntar("predio_mint_1")


# ================================================================ Casa da Moeda — faixa 5: casa da moeda nacional
def predio_mint_5():
    marmore = mat("marmore", "#f3eddd", 0.45)
    pedra = mat("pedra", "#d2c7ac", 0.85)
    ouro = mat("ouro", "#e2b84a", 0.3, 0.9)
    aco = mat("aco", "#7d8288", 0.35, 0.8)
    vidro = mat("vidro", "#2a3a4a", 0.25, 0.3)
    verde = mat("verde", "#5f9a3e", 0.85)
    agua = mat("agua", "#5a9ccf", 0.15, 0.1)
    escuro = mat("escuro", "#2e3540", 0.6, 0.3)

    z0 = 0.3
    bloco("praca", 0, 0, 0, 14, 14, z0, pedra, 0.12)
    # pódio largo com escadaria monumental
    py0, py1, ph = -2.4, 6.7, 1.3
    bloco("podio", 0, (py0 + py1) / 2, z0, 13.0, py1 - py0, ph, pedra, 0.08)
    bx("podio_friso", 0, (py0 + py1) / 2, z0 + ph - 0.15, 13.2, py1 - py0 + 0.2, 0.15, marmore, 0.03)
    zt = z0 + ph
    for i in range(6):
        bx("degrau", 0, py0 - 0.25 * (i + 1), z0, 6.6, 0.5 * (i + 1), ph * (6 - i) / 6, marmore, 0.03)
    for sx in (-1, 1):
        bx("mureta", sx * 3.65, py0 - 1.5, z0, 0.7, 3.0, ph + 0.3, pedra, 0.05)
        bx("mureta_topo", sx * 3.65, py0 - 1.5, z0 + ph + 0.3, 0.85, 3.1, 0.12, marmore, 0.03)
        # leões estilizados viraram vasos dourados (nada de símbolos)
        coluna("vaso_mureta", sx * 3.65, py0 - 2.6, z0 + ph + 0.42, 0.22, 0.5, ouro, 10, bevel=0.02, raio2=0.32)

    # ---- alas laterais (mais baixas) com janelas altas e balaustrada
    wy0, wy1, wh = 0.2, 6.3, 4.2
    for sx in (-1, 1):
        wxc = sx * 4.55
        bx("ala_base", wxc, (wy0 + wy1) / 2, zt, 3.3, wy1 - wy0 + 0.2, 0.4, pedra, 0.04)
        bloco("ala", wxc, (wy0 + wy1) / 2, zt + 0.4, 3.1, wy1 - wy0, wh - 0.4, marmore, 0.05)
        bx("ala_cornija", wxc, (wy0 + wy1) / 2, zt + wh, 3.4, wy1 - wy0 + 0.3, 0.3, pedra, 0.04)
        balaustrada(wxc - 1.5, wy0 - 0.05, wxc + 1.5, wy0 - 0.05, zt + wh + 0.3, marmore, pedra, alt=0.6)
        balaustrada(wxc + sx * 1.6, wy0, wxc + sx * 1.6, wy1, zt + wh + 0.3, marmore, pedra, alt=0.6)
        esfera("ala_cupula", (wxc, (wy0 + wy1) / 2 + 0.6, zt + wh + 0.3), 0.9, ouro, 12, 6, meia=True)
        coluna("ala_pinaculo", wxc, (wy0 + wy1) / 2 + 0.6, zt + wh + 1.15, 0.08, 0.5, ouro, 6, bevel=0)
        # janelas da frente e da lateral com frontão dourado
        for xx in (wxc - 0.75, wxc + 0.75):
            cx("janela_ouro", (xx, wy0 - 0.03, zt + 2.2), (0.9, 0.08, 1.95), ouro, 0)
            cx("janela", (xx, wy0 - 0.07, zt + 2.2), (0.68, 0.08, 1.7), vidro, 0)
            cx("janela_verga", (xx, wy0 - 0.1, zt + 3.35), (1.1, 0.16, 0.2), pedra, 0.02)
        for k in range(3):
            yy = wy0 + 1.0 + k * 2.0
            cx("janela_ouro", (wxc + sx * 1.56, yy, zt + 2.2), (0.08, 0.9, 1.95), ouro, 0)
            cx("janela", (wxc + sx * 1.6, yy, zt + 2.2), (0.08, 0.68, 1.7), vidro, 0)
            cx("janela_verga", (wxc + sx * 1.63, yy, zt + 3.35), (0.16, 1.1, 0.2), pedra, 0.02)

    # ---- bloco central alto
    cy0, cy1, chh = -0.3, 6.3, 5.6
    bloco("centro_base", 0, (cy0 + cy1) / 2, zt, 6.4, cy1 - cy0 + 0.2, 0.4, pedra, 0.04)
    bloco("centro", 0, (cy0 + cy1) / 2, zt + 0.4, 6.0, cy1 - cy0, chh - 0.4, marmore, 0.05)
    # porta-cofre redonda gigante na fachada
    vz = zt + 1.85
    fy = cy0
    roda("cofre_moldura", 0, fy - 0.08, vz, 1.75, 0.16, pedra, eixo="y", lados=24)
    roda("cofre_aro", 0, fy - 0.18, vz, 1.55, 0.12, ouro, eixo="y", lados=24, bevel=0.02)
    roda("cofre", 0, fy - 0.3, vz, 1.4, 0.24, aco, eixo="y", lados=24, bevel=0.04)
    roda("cofre_miolo", 0, fy - 0.45, vz, 0.65, 0.1, aco, eixo="y", lados=20, bevel=0.02)
    roda("cofre_eixo", 0, fy - 0.55, vz, 0.2, 0.2, ouro, eixo="y", lados=12, bevel=0.02)
    for k in range(3):
        cx("cofre_raio", (0, fy - 0.58, vz), (1.9, 0.08, 0.12), ouro, 0.0, rot=(0, k * math.pi / 3, 0))
    for k in range(12):
        a = k * math.tau / 12
        roda("cofre_rebite", math.cos(a) * 1.1, fy - 0.43, vz + math.sin(a) * 1.1, 0.07, 0.06, ouro, eixo="y", lados=6,
             bevel=0)
    for sx in (-1, 1):
        cx("nicho_aro", (sx * 2.2, fy - 0.02, zt + 2.3), (0.95, 0.06, 2.4), ouro, 0.02)
        cx("nicho", (sx * 2.2, fy - 0.05, zt + 2.3), (0.75, 0.08, 2.2), vidro, 0.02)

    # ---- pórtico de oito colunas com frontão
    coly = -1.6
    zc = zt + 0.25
    colh = 4.9
    bx("piso_portico", 0, (coly + cy0) / 2 - 0.3, zt, 7.6, cy0 - coly + 1.4, 0.25, marmore, 0.03)
    for x in (-3.3, -2.35, -1.45, -0.55, 0.55, 1.45, 2.35, 3.3):
        if abs(x) < 1:
            continue  # vão central para ver o cofre
        coluna_classica(x, coly, zc, colh, 0.27, marmore, pedra, 12)
        coluna("col_anel", x, coly, zc + colh - 0.55, 0.26, 0.1, ouro, 12, bevel=0)
    ze = zc + colh
    ey0, ey1 = coly - 0.5, cy1 + 0.1
    bx("arquitrave", 0, (ey0 + ey1) / 2, ze, 7.8, ey1 - ey0, 0.6, marmore, 0.04)
    cx("friso_ouro", (0, ey0 - 0.03, ze + 0.35), (7.8, 0.08, 0.16), ouro, 0)
    for k in range(9):
        cx("triglifo", (-3.6 + k * 0.9, ey0 - 0.05, ze + 0.32), (0.22, 0.08, 0.4), pedra, 0)
    bx("cornija", 0, (ey0 + ey1) / 2, ze + 0.6, 8.2, ey1 - ey0 + 0.3, 0.22, pedra, 0.04)
    zr = ze + 0.82
    telhado_perfil("frontao", 0, (ey0 + ey1) / 2, zr, [(-4.1, 0), (0, 1.7), (4.1, 0)], ey1 - ey0 + 0.3, aco,
                   marmore, esp=0.24, beiral=0.2)
    fz = ey0 - 0.15 - 0.2
    roda("moeda", 0, fz, zr + 0.7, 0.55, 0.12, ouro, eixo="y", lados=20, bevel=0.02)
    roda("moeda_miolo", 0, fz - 0.08, zr + 0.7, 0.36, 0.06, ouro, eixo="y", lados=20, bevel=0.01)
    for sx in (-1, 1):
        cx("ramo", (sx * 1.15, fz + 0.02, zr + 0.5), (1.1, 0.08, 0.14), ouro, 0.02, rot=(0, sx * math.radians(-16), 0))
    esfera("acroterio", (0, ey0 - 0.1, zr + 1.95), 0.24, ouro, 10, 6)
    for sx in (-1, 1):
        esfera("acroterio", (sx * 4.0, ey0 - 0.1, zr + 0.22), 0.2, ouro, 10, 6)
    # telhado plano do bloco central com balaustrada
    balaustrada(-3.0, cy1 - 0.2, 3.0, cy1 - 0.2, zt + chh, marmore, pedra, alt=0.6)

    # ---- tambor com colunata e grande cúpula dourada
    dyc = 3.4
    zd = zt + chh
    coluna("tambor_base", 0, dyc, zd, 2.6, 0.5, pedra, 24, bevel=0.03)
    coluna("tambor", 0, dyc, zd + 0.5, 2.0, 2.4, marmore, 20, bevel=0.02)
    for k in range(14):
        a = k * math.tau / 14
        coluna("col_tambor", math.cos(a) * 2.35, dyc + math.sin(a) * 2.35, zd + 0.5, 0.13, 2.2, marmore, 8, bevel=0)
        cx("janela_tambor", (math.cos(a + math.tau / 28) * 2.0, dyc + math.sin(a + math.tau / 28) * 2.0, zd + 1.7),
           (0.1, 0.4, 1.1), vidro, 0, rot=(0, 0, a + math.tau / 28))
    coluna("tambor_cinta", 0, dyc, zd + 2.7, 2.55, 0.3, pedra, 24, bevel=0.02)
    coluna("tambor_cinta_ouro", 0, dyc, zd + 3.0, 2.25, 0.15, ouro, 24, bevel=0)
    esfera("cupula", (0, dyc, zd + 3.1), 2.15, ouro, 24, 12, meia=True)
    for k in range(12):
        a = k * math.tau / 12
        # nervuras da cúpula
        for f in (0.25, 0.55, 0.8):
            ang = f * math.pi / 2
            r = 2.17 * math.cos(ang)
            esfera("nervura", (math.cos(a) * r, dyc + math.sin(a) * r, zd + 3.1 + 2.17 * math.sin(ang)), 0.09, marmore,
                   6, 3)
    coluna("lanterna_base", 0, dyc, zd + 5.15, 0.6, 0.2, marmore, 12, bevel=0)
    for k in range(6):
        a = k * math.tau / 6
        coluna("lanterna_col", math.cos(a) * 0.45, dyc + math.sin(a) * 0.45, zd + 5.35, 0.06, 0.8, marmore, 6, bevel=0)
    coluna("lanterna_miolo", 0, dyc, zd + 5.35, 0.32, 0.8, vidro, 10, bevel=0)
    coluna("lanterna_teto", 0, dyc, zd + 6.15, 0.55, 0.15, marmore, 12, bevel=0)
    esfera("lanterna_cupula", (0, dyc, zd + 6.3), 0.45, ouro, 12, 6, meia=True)
    coluna("pinaculo", 0, dyc, zd + 6.7, 0.1, 0.9, ouro, 6, bevel=0, raio2=0.02)
    esfera("pinaculo_bola", (0, dyc, zd + 6.9), 0.14, ouro, 8, 5)

    # ---- pilhas de barras de ouro em paletes (frente, dos dois lados da escadaria)
    for (px, py) in ((-5.6, -3.4), (-4.5, -4.6), (-5.7, -5.8)):
        bx("palete", px, py, z0, 1.6, 0.85, 0.16, aco, 0.02)
        pilha_barras(px, py, z0 + 0.16, ouro, camadas=3, n0=4)
    # caminhão-forte (frente, à direita), porta traseira aberta e barras sendo carregadas
    def caminhao():
        cx("chassi", (0, 0, 0.55), (1.6, 3.8, 0.3), escuro, 0.04)
        cx("bau", (0, 0.45, 1.55), (1.7, 2.7, 1.75), aco, 0.08)
        for k in range(4):
            cx("bau_friso", (0, -0.75 + k * 0.8, 1.55), (1.74, 0.06, 1.75), escuro, 0)
        for sx in (-1, 1):
            cx("bau_janela", (sx * 0.86, 0.9, 2.0), (0.04, 0.35, 0.2), vidro, 0)
            for k in range(6):
                esfera("rebite", (sx * 0.86, -0.75 + k * 0.6, 0.95), 0.04, escuro, 6, 3)
        cx("faixa_ouro", (0, 0.45, 1.15), (1.76, 2.72, 0.14), ouro, 0)
        cx("cabine", (0, -1.3, 1.35), (1.65, 1.0, 1.35), aco, 0.08)
        cx("capo", (0, -1.95, 1.0), (1.5, 0.6, 0.7), aco, 0.06)
        cx("para_brisa", (0, -1.81, 1.72), (1.4, 0.06, 0.5), vidro, 0.01, rot=(math.radians(-12), 0, 0))
        for sx in (-1, 1):
            cx("janela_cabine", (sx * 0.83, -1.3, 1.7), (0.04, 0.6, 0.45), vidro, 0)
            cilindro("farol", (sx * 0.55, -2.27, 1.1), 0.12, 0.08, ouro, 8, rot=(RX, 0, 0), bevel=0)
        cx("grade", (0, -2.26, 0.95), (0.9, 0.04, 0.45), escuro, 0)
        cx("para_choque", (0, -2.3, 0.6), (1.7, 0.12, 0.18), escuro, 0.02)
        for sx in (-1, 1):
            for yy in (-1.4, 0.6, 1.3):
                roda("pneu", sx * 0.78, yy, 0.45, 0.45, 0.32, escuro, lados=12, bevel=0.04)
                roda("calota", sx * 0.95, yy, 0.45, 0.2, 0.04, aco, lados=8, bevel=0)
        # porta traseira aberta e barras lá dentro
        cx("porta_tras", (0.85, 1.95, 1.55), (0.05, 0.8, 1.6), aco, 0.03, rot=(0, 0, math.radians(70)))
        cx("vao_tras", (0, 1.82, 1.55), (1.4, 0.04, 1.45), escuro, 0)
        pilha_barras(0, 1.5, 0.75, ouro, camadas=2, n0=3)
    montar(caminhao, 4.6, -4.9, z0, math.radians(-90))
    bx("palete", 4.3, -6.6, z0, 1.6, 0.8, 0.16, aco, 0.02)
    pilha_barras(4.3, -6.6, z0 + 0.16, ouro, camadas=2, n0=4)

    # ---- canteiros com sebes nas laterais, postes ao pé da escada e chafariz baixo à esquerda
    for sx in (-1, 1):
        bx("canteiro", sx * 6.35, 2.2, zt, 1.1, 8.6, 0.35, pedra, 0.03)
        bx("grama", sx * 6.35, 2.2, zt + 0.35, 0.95, 8.4, 0.05, verde, 0)
        for k in range(6):
            esfera("sebe", (sx * 6.35, -1.6 + k * 1.5, zt + 0.75), 0.45, verde, 8, 5)
        poste_luz(sx * 3.65, -5.6, z0, aco, ouro, aco, alt=2.6)
    fonte(-2.3, -5.9, z0, pedra, marmore, agua, ouro, r=0.95)

    return juntar("predio_mint_5")


MODELOS = {
    "predio_farm_1": predio_farm_1,
    "predio_farm_5": predio_farm_5,
    "predio_steelmill_1": predio_steelmill_1,
    "predio_steelmill_5": predio_steelmill_5,
    "predio_oilwell_1": predio_oilwell_1,
    "predio_oilwell_5": predio_oilwell_5,
    "predio_mint_1": predio_mint_1,
    "predio_mint_5": predio_mint_5,
}
