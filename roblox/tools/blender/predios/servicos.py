# 7x Kingdom — prédios de serviço: Hospital, Centro de Pesquisa, Armazém e Embaixada.
# Cada função recebe a faixa t (1..5) e monta o prédio no estilo comum (_estilo.py), frente em -Y. Lote de
# 14 × 14 studs (o Centro de Pesquisa usa 12 × 14). Aqui fica o modelo genérico (faixa 3); servicos_niveis.py
# registra predio_<tipo>_1 … _5. Cruz VERDE de saúde (a vermelha é símbolo protegido). Sem bandeiras nacionais.
import math
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(AQUI))
sys.path.insert(0, AQUI)
from base import cilindro, coluna, esfera, juntar, mat  # noqa: E402
from _estilo import (RX, Paleta, arbusto, arvore, bandeirinhas, barra, barril, barris, bx, caixote, caixotes,  # noqa: E402
                     calcada, casa, cerca, chamine_pedra, coluna_classica, corpo, cupula, cx, disco, estatua,
                     fonte, frontao, janela, janelas, lenha, mastro, montar, plato, porta, poste_luz,
                     telhado_conico, telhado_piramide, telhado_telhas, toldo, viga)
from militar import barraca  # noqa: E402


def caminhao(P, verde, lona, x, y, z0, rz=0.0, s=1.0):
    """Caminhão de carga com cabine, capô e carroceria de lona, de frente para -Y."""
    def f():
        for sy in (-1.0, 0.2, 0.9):
            for sx in (-1, 1):
                disco("caminhao_roda", sx * 0.62, sy, 0.32, 0.32, 0.22, P.metal, lados=10)
        bx("caminhao_chassi", 0, 0, 0.3, 1.1, 3.2, 0.25, P.metal, 0.03)
        bx("caminhao_capo", 0, -1.35, 0.55, 1.0, 0.6, 0.5, verde, 0.08)
        bx("caminhao_cabine", 0, -0.7, 0.55, 1.2, 0.8, 0.95, verde, 0.08)
        cx("caminhao_vidro", (0, -1.11, 1.25), (1.0, 0.04, 0.35), P.luz, 0)
        bx("caminhao_carroceria", 0, 0.65, 0.55, 1.3, 1.9, 0.35, verde, 0.04)
        cilindro("caminhao_lona", (0, 0.65, 1.05), 0.6, 1.9, lona, 10, rot=(RX, 0, 0), bevel=0.02)
        bx("caminhao_lona_base", 0, 0.65, 0.88, 1.2, 1.9, 0.2, lona, 0.02)
    montar(f, x, y, z0, rz, s)


def cruz_verde(m, face_y, x, z, s=1.0, deitada=False, zt=0.0, y=0.0):
    """Cruz verde de saúde: em pé numa fachada (plano y) ou deitada no telhado (altura zt)."""
    if deitada:
        cx("cruz", (x, y, zt), (1.4 * s, 0.45 * s, 0.06), m, 0)
        cx("cruz", (x, y, zt), (0.45 * s, 1.4 * s, 0.06), m, 0)
    else:
        cx("cruz", (x, face_y - 0.06, z), (0.9 * s, 0.08, 0.3 * s), m, 0)
        cx("cruz", (x, face_y - 0.06, z), (0.3 * s, 0.08, 0.9 * s), m, 0)


def maca(P, lona, x, y, z0, rz=0.0):
    def f():
        for sx in (-1, 1):
            for sy in (-1, 1):
                bx("maca_pe", sx * 0.3, sy * 0.8, 0, 0.06, 0.06, 0.4, P.metal, 0)
        bx("maca", 0, 0, 0.4, 0.7, 1.8, 0.1, lona, 0.03)
        bx("maca_travesseiro", 0, 0.65, 0.5, 0.5, 0.35, 0.12, lona, 0.04)
    montar(f, x, y, z0, rz)


# ================================================================ Hospital
def hospital(t):
    P = Paleta(t, telhado=["#6f7a50", "#b0443a", "#a8393a", "#9e3535", "#2f6a5a"][t - 1],
               parede=["#c4955e", "#f4efe2", "#b9583d", "#f0ebe0", "#f7f3ea"][t - 1])
    cruz = mat("cruz_verde", "#30b45a", 0.4, 0.0, 0.8)
    lona = mat("lona_branca", "#f2efe6", 0.85)
    z = plato(P)
    if t == 1:
        # hospital de campanha: barracas brancas com cruz verde, macas e uma cabana
        barraca(lona, P, -1.4, 2.4, z, larg=3.6, comp=5.0, alt=2.4)
        cruz_verde(cruz, 0, -1.4, 0, 0.9, deitada=True, zt=z + 2.45, y=2.4)
        barraca(lona, P, 3.8, 3.4, z, larg=2.4, comp=3.2, alt=1.8)
        casa(P, -4.4, -2.6, z, 2.8, 2.4, 2.0, eixo="x", porta_u=-4.4, jan_frente=1, jan_lado=1, chamine=(-0.9, 0.5))
        for k in range(3):
            maca(P, lona, 1.0 + k * 1.1, -2.0, z)
        caixotes(P, 4.8, -0.8, z, 3, 0.6)
        mastro(P, 4.8, -4.8, z, 3.2, m=lona)
        arvore(P, -5.2, 4.8, z, 1.0)
        arvore(P, 5.4, -5.6, z, 0.8)
        calcada(P, -1.4, -7.0, -1.4, -0.2, z, larg=1.4)
        return juntar("Hospital")
    # prédio principal
    bw = [0, 6.6, 8.0, 8.8, 9.4][t - 1]
    bd = [0, 4.4, 4.8, 5.0, 5.2][t - 1]
    andares = [0, 1, 2, 2, 3][t - 1]
    bh = [0, 2.7, 4.8, 5.2, 7.2][t - 1]
    by = 1.8
    top = corpo(P, -0.4, by, z, bw, bd, bh, andares=andares)
    ha = bh / andares
    for k in range(andares):
        zj = z + ha * k + ha * 0.58
        for i in range(4):
            u = -0.4 - bw / 2 + (i + 0.5) * bw / 4
            if k == 0 and abs(u + 0.4) < 1.2:
                continue
            janela(P, "-y", by - bd / 2, u, zj, 0.8, 1.0)
        janelas(P, "+x", -0.4 + bw / 2, by - bd / 2 + 0.4, by + bd / 2 - 0.4, 2, zj, l=0.8, a=1.0)
    # pavilhão de entrada com oitão, cruz verde e toldo
    ew, ed, eh = 3.0, 1.8, min(2.6, ha + 0.2)
    ey = by - bd / 2 - ed / 2 + 0.1
    etop = corpo(P, -0.4, ey, z, ew, ed, eh, cornija=True)
    telhado_telhas("entrada_telhado", -0.4, ey, etop - 0.05, ed + 0.2, ew, 1.1, P, eixo="y", beiral=0.3)
    cruz_verde(cruz, ey - ed / 2 - 0.2, -0.4, etop + 0.45, 0.6)
    porta(P, "-y", ey - ed / 2, -0.4, z + 0.05, l=1.3, a=min(1.9, eh - 0.4))
    if t <= 3:
        telhado_telhas("telhado", -0.4, by, top - 0.05, bw, bd, bd * 0.4, P, eixo="x")
        chamine_pedra(P, -0.4 - bw / 2 + 0.8, by + 0.7, top - 0.2, bd * 0.4 + 1.0)
    else:
        telhado_piramide("telhado", -0.4, by, top - 0.05, bw, bd, 1.6, P, beiral=0.4)
        # heliponto? não: cruz no círculo branco sobre a laje central
        coluna("cruz_disco", -0.4, by, top + 1.5, 0.9, 0.08, P.remate, 16, bevel=0)
        if t >= 5:
            coluna("cruz_anel", -0.4, by, top + 1.45, 1.05, 0.1, P.ouro, 16, bevel=0)
        cruz_verde(cruz, 0, -0.4, 0, 0.9, deitada=True, zt=top + 1.62, y=by)
    # alas laterais (faixa 4+)
    if t >= 4:
        casa(P, 4.6, -0.6, z, 2.8, 4.6, ha * 2 if t == 4 else ha * 2, andares=2, eixo="y", jan_frente=1, jan_lado=2)
        casa(P, -5.4, -0.6, z, 2.4, 4.6, ha * 2, andares=2, eixo="y", jan_frente=1, jan_lado=0)
    if t >= 5:
        # torreões de cúpula dourada nas pontas das alas
        for wx in (4.6, -5.4):
            cupula("cupula", wx, -2.4, z + ha * 2 + 0.9, 0.7, P, tambor=0.5)
    # jardim e vida
    if t == 2:
        cerca(P, -6.4, -6.5, 6.4, -6.5, z, alt=0.7, passo=1.3)
        for k in range(2):
            maca(P, lona, 3.8 + k * 1.0, -3.6, z)
        arvore(P, -5.0, -4.4, z, 1.0)
        arvore(P, 5.4, 5.0, z, 0.9)
    if t == 3:
        caminhao(P, mat("ambulancia", "#f4f2ec", 0.5), lona, 4.4, -3.8, z, rz=math.radians(-15))
    if t >= 3:
        for s in (-1, 1):
            poste_luz(P, -0.4 + s * 1.5, -6.2, z)
            arbusto(P, -0.4 + s * 2.8, -4.2, z)
    if t >= 4:
        fonte(P, -0.4, -4.6, z, 0.75)
    if t >= 5:
        estatua(P, 4.8, -5.2, z, 0.75)
        bandeirinhas(P, -6.4, -6.7, -2.0, -6.7, z, alt=2.0, n=4)
    calcada(P, -0.4, -7.0, -0.4, ey - ed / 2 - 0.1, z, larg=1.6)
    return juntar("Hospital")


# ================================================================ Centro de Pesquisa
def _telescopio(P, x, y, z0, s=1.0):
    def f():
        for k in range(3):
            a = k / 3 * math.tau
            barra("tripe", (math.cos(a) * 0.4, math.sin(a) * 0.4, 0), (0, 0, 0.9), 0.03, P.madeira, 4)
        cilindro("luneta", (0, -0.2, 1.15), 0.12, 1.1, P.ouro if P.t >= 3 else P.metal, 10, rot=(RX - 0.6, 0, 0), bevel=0)
        cilindro("luneta_ponta", (0, -0.62, 1.42), 0.16, 0.2, P.metal, 10, rot=(RX - 0.6, 0, 0), bevel=0)
    montar(f, x, y, z0, 0, s)


def _bobina(P, energia, x, y, z0, alt=1.6):
    """Bobina elétrica: base, coluna com anéis de cobre e esfera de energia."""
    bx("bobina_base", x, y, z0, 0.7, 0.7, 0.3, P.metal, 0.04)
    coluna("bobina", x, y, z0 + 0.3, 0.14, alt, P.metal, 8, bevel=0)
    for k in range(int(alt / 0.22)):
        coluna("bobina_anel", x, y, z0 + 0.4 + k * 0.22, 0.24, 0.08, P.ouro if P.t >= 3 else P.madeira, 10, bevel=0)
    coluna("bobina_toro", x, y, z0 + 0.3 + alt, 0.42, 0.14, P.metal, 12, bevel=0.05)
    esfera("bobina_energia", (x, y, z0 + 0.55 + alt), 0.22, energia, 10, 6)


def _observatorio(P, x, y, z0, r, alt):
    m = P.parede if P.t <= 3 else P.remate
    coluna("observatorio", x, y, z0, r, alt, m, 16, bevel=0.04)
    coluna("observatorio_cinta", x, y, z0 + alt, r + 0.15, 0.2, P.ouro if P.t >= 4 else P.remate, 16, bevel=0.02)
    esfera("observatorio_cupula", (x, y, z0 + alt + 0.15), r, P.ouro if P.t >= 5 else mat("cupula_metal", "#d9dde2", 0.3, 0.6), 16, 8, meia=True)
    # fenda e luneta saindo
    cx("observatorio_fenda", (x, y - r * 0.45, z0 + alt + r * 0.6), (0.4, r * 0.9, 0.1), P.metal, 0, rot=(0.7, 0, 0))
    cilindro("observatorio_luneta", (x, y - r * 0.75, z0 + alt + r * 0.75), 0.14, 1.0, P.metal, 8, rot=(RX - 0.7, 0, 0), bevel=0)
    janela(P, "-y", y - r + 0.08, x, z0 + alt * 0.5, 0.5, 0.7, venezianas=False)
    porta(P, "+x", x + r - 0.1, y, z0 + 0.05, l=0.8, a=1.4, dupla=False, lampioes=False)


def lab(t):
    P = Paleta(t, telhado=["#6a5a48", "#4a6a8a", "#3f5f8f", "#3a5a8c", "#2f4f8f"][t - 1],
               parede=["#c4955e", "#efe6cf", "#b5553c", "#e6e2d6", "#f2efe6"][t - 1])
    energia = mat("energia", "#7fe8ff", 0.3, 0.0, 1.2)
    L, Pr = 12.0, 14.0
    z = plato(P, L, Pr)
    if t == 1:
        casa(P, -1.6, 2.6, z, 4.2, 3.4, 2.3, eixo="x", porta_u=-1.6, jan_frente=2, jan_lado=1, chamine=(1.3, 0.6))
        _telescopio(P, 3.0, 1.0, z, 1.2)
        # quadro-negro e caixotes de peças
        for sx in (-1, 1):
            bx("quadro_pe", -2.0 + sx * 0.6, -2.6, z, 0.08, 0.08, 1.5, P.madeira, 0)
        cx("quadro", (-2.0, -2.6, z + 1.1), (1.4, 0.06, 0.9), mat("quadro", "#24392e", 0.8), 0.02)
        caixotes(P, 3.4, -3.6, z, 3, 0.55)
        barris(P, -4.6, -4.6, z, 2, 0.8)
        arvore(P, -4.4, -1.2, z, 0.9)
        arvore(P, 4.4, 5.6, z, 1.0, pinheiro=True)
        arbusto(P, 1.2, 0.0, z)
        cerca(P, -5.6, -6.5, -2.4, -6.5, z, alt=0.7, passo=1.1)
        # catavento no telhado
        coluna("catavento", -1.6 + 1.6, 2.6, z + 2.3 + 1.4, 0.04, 0.8, P.metal, 4, bevel=0)
        cx("catavento_seta", (-0.0, 2.6, z + 4.4), (0.7, 0.05, 0.12), P.metal, 0)
        calcada(P, -1.6, -7.0, -1.6, 0.8, z, larg=1.2)
        return juntar("CentroPesquisa")
    bw = [0, 5.4, 6.4, 7.0, 7.4][t - 1]
    bd = [0, 4.0, 4.4, 4.6, 4.8][t - 1]
    andares = [0, 1, 2, 2, 2][t - 1]
    bh = [0, 2.6, 4.6, 5.0, 5.6][t - 1]
    bx0, by = -1.6, 3.0
    roof = casa(P, bx0, by, z, bw, bd, bh, andares=andares, eixo="x", porta_u=bx0, jan_frente=3, jan_lado=1,
                chamine=(-bw / 2 + 0.7, 0.6))
    # observatório (direita)
    if t >= 3:
        _observatorio(P, 3.6, 2.0, z, [0, 0, 1.3, 1.5, 1.6][t - 1], [0, 0, 2.0, 2.6, 3.2][t - 1])
    else:
        _telescopio(P, 3.4, 2.4, z, 1.2)
    # bobinas elétricas
    nb = [0, 1, 1, 2, 2][t - 1]
    for k in range(nb):
        _bobina(P, energia, -4.0 + k * 1.4, -2.6, z, [0, 1.4, 1.8, 2.2, 2.6][t - 1])
    # antena parabólica (4+) e foguetinho na plataforma (5)
    if t >= 4:
        coluna("antena_pe", 3.4, -2.6, z, 0.25, 1.4, P.metal, 8, bevel=0.02)
        cilindro("antena_prato", (3.4, -2.85, z + 2.0), 0.9, 0.22, P.remate, 16, rot=(RX - 0.7, 0, 0), bevel=0.04, raio2=0.3)
        barra("antena_haste", (3.4, -2.85, z + 2.0), (3.4, -3.4, z + 2.6), 0.04, P.metal, 4)
    if t >= 5:
        bx("plataforma", -0.6, -4.4, z, 1.8, 1.8, 0.25, P.pedra, 0.04)
        coluna("foguete", -0.6, -4.4, z + 0.5, 0.32, 2.4, P.remate, 12, bevel=0.03)
        coluna("foguete_ponta", -0.6, -4.4, z + 2.9, 0.32, 0.8, P.telhado, 12, bevel=0.02, raio2=0.02)
        coluna("foguete_faixa", -0.6, -4.4, z + 1.8, 0.33, 0.2, P.ouro, 12, bevel=0)
        for k in range(3):
            a = k / 3 * math.tau
            cx("foguete_aleta", (-0.6 + math.cos(a) * 0.4, -4.4 + math.sin(a) * 0.4, z + 0.75), (0.08, 0.4, 0.6),
               P.telhado, 0.02, rot=(0, 0, a + RX))
        barra("foguete_torre", (-1.4, -4.0, z + 0.25), (-1.4, -4.0, z + 3.4), 0.08, P.metal, 4)
    # vida
    caixotes(P, 4.4, -5.2, z, 2 if t < 3 else 3, 0.55)
    if t <= 2:
        arvore(P, -4.4, -0.6, z, 1.0)
        arvore(P, 4.6, 5.6, z, 0.9, pinheiro=True)
        arbusto(P, 1.0, -1.2, z)
        cerca(P, -5.6, -6.5, -2.4, -6.5, z, alt=0.7, passo=1.1)
    if t >= 3:
        for s in (-1, 1):
            poste_luz(P, bx0 + s * 1.4, -6.2, z)
    if t >= 4:
        arbusto(P, -4.4, 0.0, z)
        arbusto(P, 1.4, 0.0, z)
    if t >= 5:
        bandeirinhas(P, -5.4, -6.7, -2.4, -6.7, z, alt=2.0, n=4)
    calcada(P, bx0, -7.0, bx0, by - bd / 2 - 0.2, z, larg=1.4)
    return juntar("CentroPesquisa")


# ================================================================ Armazém
def _guindaste(P, x, y, z0, alt, lanca=3.0, rz=0.0):
    """Guindaste de lança com contrapeso e gancho com caixote (madeira até a faixa 3, metal dourado depois)."""
    m = P.madeira if P.t <= 3 else P.ouro

    def f():
        bx("guindaste_base", 0, 0, 0, 0.9, 0.9, 0.3, P.pedra, 0.04)
        coluna("guindaste_mastro", 0, 0, 0.3, 0.14, alt, m, 8, bevel=0)
        barra("guindaste_lanca", (0, 0, alt * 0.85), (0, -lanca, alt + 0.3), 0.08, m, 6)
        barra("guindaste_tirante", (0, 0, alt + 0.3), (0, -lanca, alt + 0.3), 0.03, P.metal, 4)
        bx("guindaste_contrapeso", 0, 0.5, alt * 0.75, 0.5, 0.6, 0.5, P.pedra, 0.04)
        barra("guindaste_cabo", (0, -lanca, alt + 0.3), (0, -lanca, alt - 1.2), 0.025, P.metal, 4)
        bx("guindaste_carga", 0, -lanca, alt - 1.8, 0.6, 0.6, 0.6, P.madeira, 0.04)
    montar(f, x, y, z0, rz)


def depot(t):
    P = Paleta(t, telhado=["#8a5a34", "#b5452f", "#a8402e", "#9a3a2c", "#8e3329"][t - 1],
               parede=["#b8834e", "#efe2c2", "#b2553c", "#e4d6b6", "#efe5cf"][t - 1])
    verde = mat("blindado", "#5a6b3c", 0.6, 0.3)
    lona = mat("lona", "#8a8a5a", 0.9)
    saca = mat("saca", "#d8c49a", 0.9)
    z = plato(P)
    gw = [5.2, 6.6, 8.0, 8.6, 9.2][t - 1]
    gd = [3.8, 4.4, 5.0, 5.2, 5.4][t - 1]
    gh = [2.2, 2.6, 3.0, 3.4, 4.0][t - 1]
    gx, gy = -1.0, 3.2
    bx("patio", 0.0, -3.4, z, 12.6, 6.4, 0.04, P.chao, 0.02)
    top = corpo(P, gx, gy, z, gw, gd, gh)
    telhado_telhas("armazem_telhado", gx, gy, top - 0.05, gw, gd, gd * 0.4, P, eixo="x", beiral=0.45)
    janelas(P, "+x", gx + gw / 2, gy - gd / 2 + 0.5, gy + gd / 2 - 0.5, 1, z + gh * 0.65, l=0.8, a=0.8)
    # portões de carga (2 a 3) com plataforma
    fy = gy - gd / 2
    np_ = 1 if t == 1 else 2 if t <= 3 else 3
    for k in range(np_):
        u = gx + (k - (np_ - 1) / 2) * (gw / np_)
        cx("portao_batente", (u, fy - 0.05, z + 1.05), (1.7, 0.12, 1.9), P.remate if t >= 2 else P.madeira, 0.03)
        cx("portao", (u, fy - 0.1, z + 1.0), (1.4, 0.08, 1.7), P.madeira, 0.02)
        for zz in (0.5, 1.0, 1.5):
            cx("portao_ripa", (u, fy - 0.15, z + zz), (1.4, 0.04, 0.08), P.metal if t >= 3 else P.madeira, 0)
        cx("portao_lampiao", (u, fy - 0.2, z + 2.1), (0.22, 0.22, 0.26), P.luz, 0.02)
    if t >= 2:
        bx("plataforma", gx, fy - 0.8, z, gw - 0.4, 1.4, 0.5, P.pedra, 0.05)
        bx("plataforma_borda", gx, fy - 1.45, z + 0.42, gw - 0.4, 0.16, 0.12, P.remate if t >= 3 else P.madeira, 0.02)
        toldo(P, "-y", fy, gx, z + gh - 0.2, gw - 0.6, 1.2, 7)
    if t >= 4:
        # torre do relógio no meio da fachada
        tz = top + gd * 0.4 - 0.4
        corpo(P, gx, gy, top - 0.6, 1.6, 1.6, gd * 0.4 + 1.2)
        disco("relogio", gx, gy - 0.86, top + gd * 0.4 + 0.1, 0.5, 0.1, P.ouro, eixo="y", lados=16)
        disco("relogio_mostrador", gx, gy - 0.91, top + gd * 0.4 + 0.1, 0.4, 0.06, P.remate, eixo="y", lados=16)
        telhado_piramide("relogio_teto", gx, gy, top + gd * 0.4 + 0.85, 1.8, 1.8, 1.2, P, beiral=0.2)
        coluna("relogio_ponta", gx, gy, top + gd * 0.4 + 2.0, 0.05, 0.6, P.ouro, 6, bevel=0)
    # mercadorias: caixotes, sacas, barris
    caixotes(P, -5.4, -1.2, z, [2, 3, 4, 5, 6][t - 1], 0.65)
    for k in range([2, 3, 4, 5, 6][t - 1]):
        esfera("saca", (-1.6 + (k % 3) * 0.6, -3.6 + (k // 3) * 0.55, z + 0.25), 0.32, saca, 8, 5)
    barris(P, 3.6, -1.6, z, [2, 3, 3, 4, 5][t - 1], 0.85)
    if t >= 3:
        _guindaste(P, 4.8, 1.2, z, [0, 0, 3.2, 3.8, 4.2][t - 1], 2.4, rz=math.radians(-40))
        poste_luz(P, 1.6, -6.2, z)
    if t >= 4:
        caminhao(P, verde, lona, 3.0, -4.6, z, rz=math.radians(-80))
    elif t >= 2:
        # carroça de carga
        def f():
            bx("carroca", 0, 0, 0.45, 1.2, 1.8, 0.3, P.madeira, 0.04)
            for s in (-1, 1):
                disco("carroca_roda", s * 0.72, 0.2, 0.42, 0.42, 0.12, P.madeira, lados=10)
            caixote(P, 0, -0.3, 0.75, 0.55)
            esfera("carroca_saca", (0, 0.45, 0.95), 0.3, saca, 8, 5)
        montar(f, 3.4, -4.6, z, math.radians(-30))
    if t <= 2:
        arvore(P, 5.4, 5.2, z, 1.0)
        arvore(P, -5.8, 5.4, z, 0.9, pinheiro=True)
        lenha(P, 5.4, 2.4, z, 3, math.pi / 2)
        cerca(P, -6.5, -6.5, -2.6, -6.5, z, alt=0.7, passo=1.2)
    if t >= 5:
        bandeirinhas(P, -6.4, -6.7, 1.0, -6.7, z, alt=2.1, n=6)
        estatua(P, 5.4, -5.6, z, 0.75)
    calcada(P, gx, -7.0, gx, fy - 1.5 if t >= 2 else fy - 0.2, z, larg=2.0)
    return juntar("Armazem")


# ================================================================ Embaixada
def embassy(t):
    P = Paleta(t, telhado=["#5a7a5a", "#3f7a6a", "#2f7a6a", "#2a6f66", "#246a62"][t - 1],
               parede=["#c4955e", "#f1e4c4", "#b85a40", "#ece0c2", "#f6efe0"][t - 1])
    cores = [mat("bandeira_azul", "#3d6ab0", 0.8), mat("bandeira_amarela", "#e9c14a", 0.8), P.telhado,
             mat("bandeira_branca", "#f4f1e8", 0.8), mat("bandeira_vermelha", "#c8402f", 0.8)]
    z = plato(P)
    by = 2.0
    if t <= 2:
        bw, bd, bh = (5.6, 4.0, 2.4) if t == 1 else (6.6, 4.4, 2.8)
        casa(P, -0.4, by, z, bw, bd, bh, eixo="x", porta_u=-0.4, jan_frente=2, jan_lado=1, chamine=(bw / 2 - 0.8, 0.6))
        # alpendre com colunas de madeira
        for s in (-1, 1):
            bx("alpendre_pilar", -0.4 + s * 1.2, by - bd / 2 - 1.0, z, 0.2, 0.2, 2.0, P.madeira, 0.02)
        cx("alpendre_teto", (-0.4, by - bd / 2 - 0.55, z + 2.1), (3.0, 1.3, 0.14), P.telhado, 0.03, rot=(-0.2, 0, 0))
    else:
        bw = [0, 0, 7.6, 8.4, 9.0][t - 1]
        bd = [0, 0, 4.6, 5.0, 5.2][t - 1]
        bh = [0, 0, 4.4, 5.0, 5.6][t - 1]
        top = corpo(P, -0.4, by, z, bw, bd, bh, andares=2)
        ha = bh / 2
        for k in range(2):
            zj = z + ha * k + ha * 0.58
            for i in range(4):
                u = -0.4 - bw / 2 + (i + 0.5) * bw / 4
                if abs(u + 0.4) < 1.4:
                    continue
                janela(P, "-y", by - bd / 2, u, zj, 0.8, 1.1)
            janelas(P, "+x", -0.4 + bw / 2, by - bd / 2 + 0.4, by + bd / 2 - 0.4, 2, zj, l=0.8, a=1.1)
        telhado_telhas("telhado", -0.4, by, top - 0.05, bw, bd, bd * 0.38, P, eixo="x")
        # pórtico com colunas e frontão
        ncol = 2 if t == 3 else 4
        py = by - bd / 2 - 1.2
        for i in range(ncol):
            xx = -0.4 - 1.5 + i * 3.0 / (ncol - 1)
            coluna_classica(P, xx, py, z, bh - 0.2, 0.22)
        bx("portico_laje", -0.4, by - bd / 2 - 0.6, z + bh - 0.25, 4.0, 1.6, 0.35, P.remate, 0.04)
        frontao(P, -0.4, by - bd / 2 - 0.6, z + bh + 0.1, 4.0, 1.7, 1.2, medalhao=P.ouro if t >= 4 else None)
        porta(P, "-y", by - bd / 2, -0.4, z + 0.05, l=1.3, a=2.0, lampioes=False)
        if t >= 4:
            cupula("cupula", -0.4, by + 0.4, top + bd * 0.38 - 0.4, [0, 0, 0, 1.2, 1.4][t - 1], P, tambor=0.8)
    # fileira de mastros das nações amigas (cores lisas)
    nm = [2, 3, 3, 4, 5][t - 1]
    for i in range(nm):
        xx = -5.6 + i * (11.2 / max(1, nm - 1)) if nm > 1 else 0
        if abs(xx + 0.4) < 1.4:
            continue
        mastro(P, xx, -5.4, z, [2.8, 3.2, 3.8, 4.2, 4.6][t - 1], m=cores[i % len(cores)])
    # jardim
    if t >= 3:
        for s in (-1, 1):
            bx("canteiro", -0.4 + s * 3.4, -2.6, z, 2.4, 1.4, 0.3, P.pedra, 0.04)
            bx("canteiro_terra", -0.4 + s * 3.4, -2.6, z + 0.3, 2.2, 1.2, 0.05, P.grama, 0.01)
            for k in range(3):
                arbusto(P, -0.4 + s * 3.4 - 0.7 + k * 0.7, -2.6, z + 0.3, 0.8)
        for s in (-1, 1):
            poste_luz(P, -0.4 + s * 1.4, -6.2, z)
    else:
        arvore(P, -5.2, 4.6, z, 1.0)
        arvore(P, 5.0, 4.8, z, 0.9)
        cerca(P, -6.5, -6.5, -1.6, -6.5, z, alt=0.7, passo=1.2)
        cerca(P, 0.8, -6.5, 6.5, -6.5, z, alt=0.7, passo=1.2)
    if t >= 4:
        fonte(P, -0.4, -4.0, z, 0.8)
        arvore(P, -5.4, 4.8, z, 0.9)
        arvore(P, 5.0, 5.0, z, 0.9)
    if t >= 5:
        for s in (-1, 1):
            estatua(P, -0.4 + s * 2.0, -1.2, z, 0.7)
    calcada(P, -0.4, -7.0, -0.4, by - bd / 2 - 0.2, z, larg=1.8)
    return juntar("Embaixada")


MODELOS = {
    "predio_hospital": lambda: hospital(3),
    "predio_lab": lambda: lab(3),
    "predio_depot": lambda: depot(3),
    "predio_embassy": lambda: embassy(3),
}
