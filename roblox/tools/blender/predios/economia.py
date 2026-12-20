# 7x Kingdom — prédios de economia: Fazenda, Siderúrgica, Poço de petróleo e Casa da Moeda.
# Cada função recebe a faixa t (1..5) e monta o prédio no estilo comum (_estilo.py): lote de 14 × 14 studs,
# frente em -Y. Aqui fica o modelo genérico (faixa 3, usado se faltar o da faixa); economia_niveis.py registra
# predio_<tipo>_1 … predio_<tipo>_5. Sem textos, bandeiras ou símbolos nacionais.
import math
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(AQUI))
sys.path.insert(0, AQUI)
from base import cilindro, coluna, esfera, juntar, mat  # noqa: E402
from _estilo import (RX, Paleta, arbusto, arvore, barra, barril, barris, bandeirinhas, bx, caixote, caixotes,  # noqa: E402
                     calcada, casa, cerca, chamine_fabrica, chamine_pedra, coluna_classica, corpo, cupula, cx,
                     degraus, disco, estatua, fonte, frontao, janela, janelas, lenha, mastro, montar, plato, porta,
                     poste_luz, prisma, tanque_oleo, telhado_conico, telhado_piramide, telhado_telhas, toldo, viga)


# ================================================================ Fazenda
def _moinho(P, x, y, z0, alt, r, pas=2.6):
    """Moinho de vento: torre afunilada, chapéu cônico e quatro pás de treliça viradas para -Y."""
    t = P.t
    coluna("moinho_base", x, y, z0, r + 0.2, 0.4, P.pedra, 12, bevel=0.04)
    coluna("moinho", x, y, z0 + 0.4, r, alt - 0.4, P.parede if t >= 2 else P.madeira, 12, bevel=0.03, raio2=r * 0.72)
    coluna("moinho_cinta", x, y, z0 + alt - 0.1, r * 0.78, 0.2, P.ouro if t >= 4 else P.remate, 12, bevel=0)
    telhado_conico("moinho_chapeu", x, y, z0 + alt + 0.05, r * 0.85, r * 1.3, P, lados=12)
    porta(P, "-y", y - r * 0.92, x, z0 + 0.4, l=0.7, a=1.2, dupla=False, lampioes=False)
    janela(P, "-y", y - r * 0.8, x, z0 + alt * 0.62, 0.45, 0.6, venezianas=False, arco=False)
    hz = z0 + alt - 0.2
    hy = y - r * 0.8 - 0.35
    disco("moinho_eixo", x, hy, hz, 0.2, 0.5, P.metal, eixo="y")
    for k in range(4):
        a = k * math.pi / 2 + 0.35
        ca, sa = math.cos(a), math.sin(a)
        viga("moinho_vara", (x, hy - 0.2, hz), (x + ca * pas, hy - 0.2, hz + sa * pas), 0.12, P.madeira)
        # vela de pano (remate claro) presa na vara
        mx, mz = x + ca * pas * 0.58 - sa * 0.3, hz + sa * pas * 0.58 + ca * 0.3
        cx("moinho_vela", (mx, hy - 0.25, mz), (pas * 0.7, 0.05, 0.55), P.remate if t >= 3 else P.parede, 0,
           rot=(0, -a, 0))
    esfera("moinho_cubo", (x, hy - 0.35, hz), 0.22, P.ouro if t >= 3 else P.metal, 8, 5)


def _silo(P, x, y, z0, r, alt, metal=False):
    """Silo de tábuas/tijolo/pedra com cintas e telhado cônico (cúpula dourada na faixa 5)."""
    t = P.t
    m = P.madeira if t <= 2 else P.parede if t == 3 else P.remate
    coluna("silo_base", x, y, z0, r + 0.15, 0.4, P.pedra, 14, bevel=0.04)
    coluna("silo", x, y, z0 + 0.4, r, alt - 0.4, m, 14, bevel=0.03)
    for f in ([0.5] if t <= 2 else [0.33, 0.66]):
        coluna("silo_cinta", x, y, z0 + alt * f, r + 0.05, 0.16, P.ouro if t >= 4 else P.metal, 14, bevel=0)
    # escada na lateral +X
    for s in (-1, 1):
        cx("silo_escada", (x + r + 0.08, y + s * 0.2, z0 + alt / 2 + 0.2), (0.06, 0.06, alt - 0.4), P.metal, 0)
    for i in range(int(alt / 0.5)):
        cx("silo_degrau", (x + r + 0.08, y, z0 + 0.5 + i * 0.5), (0.06, 0.44, 0.05), P.metal, 0)
    if t >= 5:
        coluna("silo_beiral", x, y, z0 + alt, r + 0.22, 0.18, P.remate, 14, bevel=0.02)
        esfera("silo_cupula", (x, y, z0 + alt + 0.15), r + 0.05, P.ouro, 14, 7, meia=True)
        coluna("silo_ponta", x, y, z0 + alt + r + 0.05, 0.06, 0.6, P.ouro, 6, bevel=0)
        esfera("silo_pomo", (x, y, z0 + alt + r + 0.75), 0.14, P.ouro, 8, 5)
    else:
        telhado_conico("silo_teto", x, y, z0 + alt - 0.05, r + 0.15, r * 1.1, P, aneis=[2, 3, 3, 4, 4][t - 1], lados=14)


def _roca(P, trigo, x0, y0, x1, y1, z, n, verdura=True):
    """Canteiros: leiras de terra com trigo dourado e repolhos."""
    bx("roca", (x0 + x1) / 2, (y0 + y1) / 2, z, x1 - x0, y1 - y0, 0.08, P.chao, 0.02)
    w = (x1 - x0) / n
    for i in range(n):
        xx = x0 + (i + 0.5) * w
        bx("leira", xx, (y0 + y1) / 2, z + 0.08, w * 0.7, y1 - y0 - 0.4, 0.14, P.chao, 0.05)
        if not verdura or i % 3 != 2:
            k = max(2, int((y1 - y0 - 0.6) / 0.75))
            for j in range(k):
                yy = y0 + 0.5 + (j + 0.5) * (y1 - y0 - 1.0) / k
                bx("trigo", xx, yy, z + 0.2, w * 0.55, (y1 - y0 - 1.0) / k - 0.12, 0.42 + 0.08 * ((i + j) % 2), trigo, 0.08)
        else:
            k = max(2, int((y1 - y0 - 0.6) / 0.6))
            for j in range(k):
                yy = y0 + 0.4 + (j + 0.5) * (y1 - y0 - 0.8) / k
                esfera("repolho", (xx, yy, z + 0.36), w * 0.3, P.grama, 8, 5)


def _feno(P, trigo, x, y, z0, s=1.0, rolo=True):
    if rolo:
        disco("feno", x, y, z0 + 0.45 * s, 0.45 * s, 0.75 * s, trigo, eixo="x", lados=12, bevel=0.06)
    else:
        bx("fardo", x, y, z0, 0.9 * s, 0.55 * s, 0.5 * s, trigo, 0.08)


def _carroca(P, trigo, x, y, z0, rz=0.0):
    def f():
        bx("carroca", 0, 0, 0.45, 1.2, 1.8, 0.3, P.madeira, 0.04)
        for s in (-1, 1):
            cx("carroca_lado", (s * 0.58, 0, 0.9), (0.08, 1.8, 0.36), P.madeira, 0.02)
            disco("carroca_roda", s * 0.72, 0.2, 0.42, 0.42, 0.12, P.madeira, lados=10)
            disco("carroca_cubo", s * 0.79, 0.2, 0.42, 0.1, 0.06, P.metal, lados=6)
        viga("carroca_varal", (-0.3, -0.9, 0.6), (-0.3, -1.9, 0.35), 0.08, P.madeira)
        viga("carroca_varal", (0.3, -0.9, 0.6), (0.3, -1.9, 0.35), 0.08, P.madeira)
        bx("carroca_feno", 0, 0, 0.75, 1.0, 1.6, 0.4, trigo, 0.12)
    montar(f, x, y, z0, rz)


def farm(t):
    P = Paleta(t, telhado=["#a4523a", "#b9483a", "#b23a32", "#a83430", "#9e2f2c"][t - 1],
               parede=["#c4874e", "#f2e3c2", "#b5452f", "#c0402f", "#c8432f"][t - 1], chao="#8f6a42")
    trigo = mat("trigo", "#e6bf4c", 0.85)
    z = plato(P)
    # ---- celeiro: oitão para a frente (cumeeira em Y), porta grande com X
    bw = [4.2, 4.8, 5.2, 5.6, 6.0][t - 1]
    bd = [4.6, 5.2, 5.8, 6.2, 6.4][t - 1]
    bh = [2.3, 2.6, 3.0, 3.3, 3.6][t - 1]
    bxc, byc = 2.8 - (bw - 4.2) * 0.2, 1.8
    top = corpo(P, bxc, byc, z, bw, bd, bh)
    ta = bw * 0.5
    telhado_telhas("celeiro_telhado", bxc, byc, top - 0.05, bd, bw, ta, P, eixo="y", beiral=0.4)
    fy = byc - bd / 2
    pz = z + 0.05
    cx("celeiro_batente", (bxc, fy - 0.05, pz + 1.0), (2.1, 0.12, 2.0), P.remate if t >= 2 else P.madeira, 0.03)
    for s in (-1, 1):
        cxp = bxc + s * 0.47
        cx("celeiro_folha", (cxp, fy - 0.1, pz + 0.95), (0.88, 0.08, 1.8), P.madeira, 0.02)
        cx("celeiro_x", (cxp, fy - 0.16, pz + 0.95), (1.9, 0.05, 0.12), P.remate if t >= 2 else P.parede, 0,
           rot=(0, math.radians(62), 0))
        cx("celeiro_x", (cxp, fy - 0.16, pz + 0.95), (1.9, 0.05, 0.12), P.remate if t >= 2 else P.parede, 0,
           rot=(0, math.radians(-62), 0))
    # porta do feno no oitão com feno saindo e roldana
    cx("celeiro_sotao", (bxc, fy - 0.05, top + 0.55), (0.9, 0.12, 0.8), P.madeira, 0.02)
    bx("celeiro_feno", bxc, fy - 0.15, top + 0.15, 0.7, 0.3, 0.3, trigo, 0.06)
    viga("celeiro_roldana", (bxc, fy, top + ta - 0.25), (bxc, fy - 0.7, top + ta - 0.25), 0.12, P.madeira)
    janelas(P, "+x", bxc + bw / 2, byc - bd / 2 + 0.6, byc + bd / 2 - 0.6, 2 if t < 4 else 3, z + bh * 0.6, l=0.7, a=0.8)
    if t >= 3:
        # lanternim (cupulazinha de ventilação) na cumeeira
        bx("lanternim", bxc, byc + 0.4, top + ta - 0.25, 0.8, 0.8, 0.7, P.remate, 0.03)
        cx("lanternim_luz", (bxc, byc + 0.4 - 0.41, top + ta + 0.1), (0.4, 0.04, 0.35), P.luz, 0)
        telhado_conico("lanternim_teto", bxc, byc + 0.4, top + ta + 0.42, 0.65, 0.6, P, aneis=2, lados=4)
    # puxado lateral (faixa 2+): telheiro com lenha
    if t >= 2:
        lx = bxc - bw / 2 - 0.8
        for yy in (byc - 1.4, byc + 1.4):
            bx("telheiro_esteio", lx - 0.55, yy, z, 0.18, 0.18, 1.6, P.madeira, 0.02)
        cx("telheiro", (lx, byc, z + 1.85), (1.8, 3.4, 0.14), P.telhado, 0.03, rot=(0, math.radians(-18), 0))
        lenha(P, lx, byc - 0.6, z, 3, math.pi / 2)
        caixote(P, lx, byc + 0.8, z, 0.6)

    # ---- silos (fundo, direita)
    if t >= 2:
        _silo(P, 5.5, 4.8, z, [0, 0.9, 1.05, 1.1, 1.15][t - 1], [0, 3.6, 4.6, 5.4, 6.2][t - 1])
    if t >= 4:
        _silo(P, 5.5, 2.1, z, 0.95, [0, 0, 0, 4.6, 5.4][t - 1])

    # ---- moinho (fundo, esquerda) da faixa 3 em diante
    if t >= 3:
        _moinho(P, -4.4, 4.4, z, [0, 0, 3.8, 4.4, 5.0][t - 1], [0, 0, 1.0, 1.1, 1.2][t - 1],
                pas=[0, 0, 2.4, 2.7, 3.0][t - 1])
    else:
        arvore(P, -5.0, 4.8, z, 1.2)
        arvore(P, -3.4, 5.6, z, 0.9)

    # ---- roça (frente, esquerda) com cerca
    rx0, rx1 = -6.2, -1.4
    ry0, ry1 = -6.0, [-1.6, -1.0, -0.6, 0.2, 0.6][t - 1]
    _roca(P, trigo, rx0, ry0, rx1, ry1, z, [3, 4, 4, 5, 5][t - 1])
    cerca(P, rx0 - 0.2, ry0 - 0.25, rx1 + 0.2, ry0 - 0.25, z, alt=0.7, passo=1.2)
    cerca(P, rx1 + 0.2, ry0 - 0.25, rx1 + 0.2, ry1 + 0.2, z, alt=0.7, passo=1.2)
    if t >= 3:
        # espantalho virou estátua? não: espantalho com chapéu na roça
        pass
    sx, sy = (rx0 + rx1) / 2 - 0.4, (ry0 + ry1) / 2
    bx("espantalho_vara", sx, sy, z, 0.1, 0.1, 1.9, P.madeira, 0)
    cx("espantalho_braco", (sx, sy, z + 1.5), (1.2, 0.08, 0.08), P.madeira, 0)
    cx("espantalho_roupa", (sx, sy, z + 1.3), (0.5, 0.28, 0.65), P.telhado, 0.06)
    esfera("espantalho_cabeca", (sx, sy, z + 1.9), 0.2, trigo, 8, 5)
    coluna("espantalho_chapeu", sx, sy, z + 2.0, 0.34, 0.06, trigo, 10, bevel=0)
    coluna("espantalho_copa", sx, sy, z + 2.05, 0.18, 0.24, trigo, 8, bevel=0, raio2=0.1)

    # ---- terreiro (frente, direita): caminho, feno, carroça, poço
    calcada(P, bxc, -7.0, bxc, fy - 0.1, z, larg=1.6)
    _feno(P, trigo, 5.6, -1.4, z, 1.0)
    if t >= 2:
        _feno(P, trigo, 5.6, -2.5, z, 1.0)
        _carroca(P, trigo, 0.4, -4.4, z, rz=math.radians(-25))
    if t >= 4:
        _feno(P, trigo, 5.6, -1.95, z + 0.85, 1.0)
        for k in range(3):
            _feno(P, trigo, 4.0 + k * 1.0, -5.9, z, 1.0, rolo=False)
    # poço com telhadinho
    wx, wy = 5.0, -4.2
    coluna("poco", wx, wy, z, 0.55, 0.6, P.pedra, 12, bevel=0.04)
    coluna("poco_agua", wx, wy, z + 0.5, 0.42, 0.06, P.metal, 12, bevel=0)
    for s in (-1, 1):
        bx("poco_esteio", wx + s * 0.5, wy, z + 0.4, 0.1, 0.1, 1.2, P.madeira, 0.02)
    disco("poco_sarilho", wx, wy, z + 1.3, 0.1, 1.0, P.madeira, lados=8, bevel=0)
    telhado_telhas("poco_telhado", wx, wy, z + 1.55, 1.2, 1.1, 0.5, P, eixo="x", beiral=0.15, filas=2, pomos=False)
    # vida: barris, flores, bandeirinhas na festa da colheita (faixa 5)
    barris(P, 1.0, -1.4, z, 2 if t < 3 else 3, 0.8)
    if t >= 3:
        poste_luz(P, bxc + 1.3, -6.4, z)
        poste_luz(P, bxc - 1.3, -6.4, z)
    if t >= 4:
        arbusto(P, -0.6, -6.3, z)
        arbusto(P, 6.3, 0.2, z)
    if t >= 5:
        bandeirinhas(P, -0.6, -6.6, 6.4, -6.6, z, alt=2.3, n=9)
        estatua(P, -0.3, 1.2, z, 0.8)
    return juntar("Fazenda")


# ================================================================ Siderúrgica
def _bigorna(P, x, y, z0):
    bx("bigorna_tora", x, y, z0, 0.5, 0.5, 0.5, P.madeira, 0.05)
    bx("bigorna", x, y, z0 + 0.5, 0.7, 0.3, 0.22, P.metal, 0.04)
    bx("bigorna_bico", x + 0.42, y, z0 + 0.56, 0.25, 0.18, 0.12, P.metal, 0.03)


def _monte(nome, x, y, z0, r, m, n=4):
    """Monte de minério/carvão: bolotas achatadas."""
    for i in range(n):
        a = i / n * math.tau
        esfera(nome, (x + math.cos(a) * r * 0.45, y + math.sin(a) * r * 0.45, z0 + r * 0.25), r * 0.6, m, 8, 5)
    esfera(nome, (x, y, z0 + r * 0.45), r * 0.7, m, 8, 5)


def _galpao(P, x, y, z0, larg, prof, alt, lanternim=True):
    """Galpão industrial: corpo, janelões acesos e telhado com lanternim envidraçado na cumeeira."""
    top = corpo(P, x, y, z0, larg, prof, alt)
    janelas(P, "-y", y - prof / 2, x - larg / 2 + 0.4, x + larg / 2 - 0.4, max(2, int(larg / 1.7)), z0 + alt * 0.62,
            l=0.9, a=1.2, venezianas=False)
    janelas(P, "+x", x + larg / 2, y - prof / 2 + 0.4, y + prof / 2 - 0.4, max(1, int(prof / 1.8)), z0 + alt * 0.62,
            l=0.9, a=1.2, venezianas=False)
    ta = prof * 0.36
    telhado_telhas("galpao_telhado", x, y, top - 0.05, larg, prof, ta, P, eixo="x", beiral=0.4)
    if lanternim:
        bx("lanternim", x, y, top + ta - 0.35, larg * 0.62, 1.0, 0.75, P.remate if P.t >= 3 else P.madeira, 0.03)
        for s in (-1, 1):
            cx("lanternim_vidro", (x, y + s * 0.51, top + ta + 0.03), (larg * 0.58, 0.05, 0.45), P.luz, 0)
        telhado_telhas("lanternim_teto", x, y, top + ta + 0.38, larg * 0.62, 1.2, 0.4, P, eixo="x", beiral=0.2, filas=2,
                       pomos=False)
    return top, ta


def steelmill(t):
    P = Paleta(t, telhado=["#6f5a4a", "#5d6670", "#56606c", "#4c5a6e", "#46557a"][t - 1])
    brasa = mat("brasa", "#ff8a2a", 0.4, 0.0, 2.0)
    aco = mat("aco", "#a9b1ba", 0.35, 0.8)
    z = plato(P)
    # ---- oficina/galpão (fundo, centro-esquerda)
    gw = [5.0, 6.4, 7.6, 8.2, 8.6][t - 1]
    gd = [4.2, 4.6, 5.0, 5.4, 5.6][t - 1]
    gh = [2.4, 2.9, 3.4, 3.8, 4.2][t - 1]
    gx, gy = -1.6 - (gw - 5) * 0.15, 2.4
    bx("patio", 0.0, -3.6, z, 12.6, 6.2, 0.04, P.chao, 0.02)
    if t <= 2:
        top = casa(P, gx, gy, z, gw, gd, gh, eixo="x", jan_frente=0, jan_lado=1, beiral=0.4)
        chamine_pedra(P, gx - gw / 2 + 0.6, gy + 0.5, z + gh - 0.2, gw * 0.35 + 1.8, s=1.3)
    else:
        top, ta = _galpao(P, gx, gy, z, gw, gd, gh)
    # boca do forno em brasa na frente
    fy = gy - gd / 2
    cx("forno_moldura", (gx + gw * 0.18, fy - 0.08, z + 1.0), (1.9, 0.18, 1.9), P.pedra, 0.05)
    cx("forno_boca", (gx + gw * 0.18, fy - 0.14, z + 0.9), (1.3, 0.12, 1.3), brasa, 0.02)
    disco("forno_arco", gx + gw * 0.18, fy - 0.14, z + 1.55, 0.65, 0.12, brasa, eixo="y", lados=12, bevel=0)
    porta(P, "-y", fy, gx - gw * 0.25, z + 0.05, l=1.2, a=1.8, lampioes=t >= 3)

    # ---- chaminés altas (fundo)
    nch = [0, 1, 2, 2, 3][t - 1]
    for k in range(nch):
        chamine_fabrica(P, gx + gw / 2 - 0.8 - k * 1.9, gy + gd / 2 + 0.5, z, [0, 7, 8.5, 9.5, 10.5][t - 1] - k * 0.6, 0.62)

    # ---- forja ao ar livre com telheiro (faixas 1–2) ou alto-forno (3+), à direita
    if t <= 2:
        fx, fy2 = 4.0, 1.0
        for sx in (-1, 1):
            for sy in (-1, 1):
                bx("telheiro_esteio", fx + sx * 1.2, fy2 + sy * 1.1, z, 0.18, 0.18, 2.0, P.madeira, 0.02)
        telhado_telhas("telheiro", fx, fy2, z + 2.0, 2.9, 2.7, 0.8, P, eixo="x", beiral=0.2, filas=2, empena=P.madeira)
        bx("forja", fx, fy2 + 0.5, z, 1.4, 0.9, 0.8, P.pedra, 0.06)
        bx("forja_brasa", fx, fy2 + 0.5, z + 0.8, 1.0, 0.6, 0.08, brasa, 0.02)
        _bigorna(P, fx, fy2 - 0.6, z)
        barril(P, fx + 1.0, fy2 - 0.8, z, 0.9)
    else:
        ax, ay = 4.3, 1.6
        ar = [0, 0, 1.1, 1.3, 1.45][t - 1]
        ah = [0, 0, 4.2, 5.2, 6.2][t - 1]
        coluna("altoforno_base", ax, ay, z, ar + 0.4, 0.8, P.pedra, 14, bevel=0.05)
        coluna("altoforno", ax, ay, z + 0.8, ar, ah * 0.55, P.parede if t == 3 else P.remate, 14, bevel=0.04, raio2=ar * 1.05)
        coluna("altoforno_topo", ax, ay, z + 0.8 + ah * 0.55, ar * 1.05, ah * 0.35, P.metal, 14, bevel=0.03, raio2=ar * 0.6)
        coluna("altoforno_boca", ax, ay, z + 0.8 + ah * 0.9, ar * 0.62, 0.4, aco, 12, bevel=0.02)
        for f in (0.25, 0.5):
            coluna("altoforno_cinta", ax, ay, z + 0.8 + ah * f, ar + 0.08, 0.18, P.ouro if t >= 4 else P.metal, 14, bevel=0)
        # bica de aço líquido
        cx("altoforno_bica", (ax - ar - 0.3, ay - 0.3, z + 1.2), (0.8, 0.3, 0.14), P.metal, 0.02, rot=(0, 0.25, 0))
        coluna("panela", ax - ar - 0.8, ay - 0.3, z, 0.45, 0.7, P.metal, 12, bevel=0.03)
        coluna("panela_brasa", ax - ar - 0.8, ay - 0.3, z + 0.66, 0.36, 0.06, brasa, 12, bevel=0)
        # tubo do alto-forno até o galpão
        barra("altoforno_tubo", (ax, ay + ar * 0.5, z + 0.8 + ah * 0.82), (gx + gw / 2 - 0.4, gy + 0.6, z + gh + 1.4), 0.22, P.metal, 8)
        if t >= 4:
            # esteira inclinada levando minério ao topo
            viga("esteira", (ax + 0.2, ay - 4.5, z + 0.5), (ax + 0.2, ay - ar, z + 0.8 + ah * 0.88), 0.45, P.metal, 0.15)
            for k in range(3):
                f = (k + 0.5) / 3
                bx("esteira_pe", ax + 0.2, ay - 4.5 + (4.5 - ar) * f, z, 0.16, 0.16, 0.5 + (ah * 0.88 + 0.3) * f, P.metal, 0)
    # ---- pátio: minério, carvão, lingotes, trilho com vagonete
    _monte("carvao", -4.8, -3.8, z, 1.1, P.metal, 4)
    _monte("minerio", -2.6, -5.0, z, 0.9, mat("minerio", "#a0624a", 0.9), 3)
    nl = [2, 3, 4, 5, 6][t - 1]
    for i in range(nl):
        c, r = i % 3, i // 3
        bx("lingote", 1.6 + c * 0.6, -4.6, z + r * 0.24, 0.5, 1.0, 0.22, aco if (i + t) % 4 else brasa, 0.04)
    if t >= 3:
        for s in (-1, 1):
            cx("trilho", (s * 0.4 - 0.6, -2.6, z + 0.06), (0.08, 7.0, 0.1), P.metal, 0, rot=(0, 0, math.pi / 2))
        for i in range(8):
            cx("dormente", (-3.8 + i * 0.9, -2.6, z + 0.03), (0.3, 1.2, 0.06), P.madeira, 0)
        bx("vagonete", -1.2, -2.6, z + 0.25, 1.1, 0.8, 0.5, P.metal, 0.05)
        _monte("vagonete_carga", -1.2, -2.6, z + 0.7, 0.45, P.metal, 3)
        for s in (-1, 1):
            disco("vagonete_roda", -1.2 + s * 0.35, -2.6 - 0.42, z + 0.2, 0.17, 0.08, P.metal, eixo="y", lados=8)
    if t >= 3:
        poste_luz(P, 1.0, -6.3, z)
    if t >= 4:
        caixotes(P, 5.3, -2.0, z, 3, 0.65)
    if t >= 5:
        bandeirinhas(P, -6.3, -6.6, 6.3, -6.6, z, alt=2.2, n=9)
        estatua(P, 5.3, -5.2, z, 0.8)
    else:
        barris(P, 5.0, -5.6, z, 2 if t < 3 else 3, 0.8)
    calcada(P, -0.6, -7.0, -0.6, fy - 0.2, z, larg=1.4)
    return juntar("Siderurgica")


# ================================================================ Poço de petróleo
def _torre_perfuracao(P, x, y, z0, alt, base=1.6, m=None):
    """Torre de perfuração de treliça (madeira na faixa 1–2, metal na cor do dono depois)."""
    m = m or (P.madeira if P.t <= 2 else P.telhado)
    b, tp = base / 2, base * 0.16
    cantos = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for sx, sy in cantos:
        barra("torre_perna", (x + sx * b, y + sy * b, z0), (x + sx * tp, y + sy * tp, z0 + alt), 0.08, m, 6)
    n = [3, 4, 5, 5, 6][P.t - 1]
    for i in range(1, n + 1):
        f = i / (n + 0.6)
        h = b * (1 - f) + tp * f
        zz = z0 + alt * f
        for k in range(4):
            a0, a1 = cantos[k], cantos[(k + 1) % 4]
            barra("torre_anel", (x + a0[0] * h, y + a0[1] * h, zz), (x + a1[0] * h, y + a1[1] * h, zz), 0.05,
                  P.remate if (P.t >= 3 and i % 2) else m, 4)
        if i < n:
            f2 = (i + 1) / (n + 0.6)
            h2 = b * (1 - f2) + tp * f2
            for k in range(2):
                a0, a1 = cantos[k], cantos[(k + 1) % 4]
                barra("torre_x", (x + a0[0] * h, y + a0[1] * h, zz), (x + a1[0] * h2, y + a1[1] * h2, z0 + alt * f2), 0.035, m, 4)
    bx("torre_coroa", x, y, z0 + alt, tp * 2 + 0.5, tp * 2 + 0.5, 0.25, P.ouro if P.t >= 4 else P.metal, 0.03)
    disco("torre_roldana", x, y, z0 + alt + 0.4, 0.25, 0.1, P.metal, eixo="x", lados=10)
    barra("torre_cabo", (x, y, z0 + alt + 0.2), (x, y, z0 + 0.8), 0.025, P.metal, 4)
    bx("torre_plataforma", x, y, z0, base + 0.5, base + 0.5, 0.25, P.madeira, 0.03)


def _cavalinho(P, x, y, z0, s=1.0, rz=0.0):
    """Bomba de cavalinho: base, cavalete em A, balancim com cabeça de cavalo e contrapeso."""
    t = P.t
    mc = P.telhado if t >= 3 else P.madeira

    def f():
        bx("bomba_base", 0, 0, 0, 0.9, 3.0, 0.25, P.pedra, 0.04)
        for sx in (-1, 1):
            barra("bomba_perna", (sx * 0.35, -0.5, 0.25), (sx * 0.08, 0, 2.0), 0.07, mc, 6)
            barra("bomba_perna", (sx * 0.35, 0.5, 0.25), (sx * 0.08, 0, 2.0), 0.07, mc, 6)
        cx("bomba_balancim", (0, -0.1, 2.1), (0.22, 3.0, 0.3), mc, 0.03, rot=(0.12, 0, 0))
        prisma("bomba_cabeca", [(-0.15, 0), (0.15, 0), (0.15, 0.8), (-0.15, 0.8)], 0, 0.3, P.ouro if t >= 4 else P.metal,
               (0, -1.75, 1.6), bevel=0.02)
        cx("bomba_cabeca2", (0, -1.75, 2.05), (0.3, 0.45, 0.9), P.ouro if t >= 4 else P.metal, 0.06, rot=(0.12, 0, 0))
        disco("bomba_manivela", 0.25, 1.2, 0.85, 0.5, 0.12, P.metal, lados=10)
        bx("bomba_contrapeso", 0.33, 1.2, 0.35, 0.22, 0.9, 0.9, P.metal, 0.04)
        barra("bomba_biela", (0.32, 1.25, 1.1), (0.15, 1.3, 2.25), 0.05, P.metal, 4)
        barra("bomba_haste", (0, -1.9, 1.6), (0, -1.9, 0.25), 0.03, P.metal, 4)
        coluna("bomba_cabeca_poco", 0, -1.9, 0.2, 0.18, 0.35, P.metal, 8, bevel=0.02)
    montar(f, x, y, z0, rz, s)


def oilwell(t):
    P = Paleta(t, telhado=["#8a4a32", "#b3402f", "#c0392b", "#c0392b", "#b8322b"][t - 1], chao="#8a7a5e")
    oleo = mat("oleo", "#1a1714", 0.15, 0.3)
    branco = mat("tanque", "#eeeae0", 0.4, 0.3)
    z = plato(P)
    bx("patio", 0.6, -0.8, z, 11.2, 11.0, 0.04, P.chao, 0.02)
    # poça e manchas de óleo
    coluna("poca", -1.0, -0.4, z, 1.6, 0.04, oleo, 14, bevel=0)
    # ---- torre de perfuração (fundo, esquerda)
    _torre_perfuracao(P, -3.6, 2.8, z, [5.5, 6.5, 8.0, 9.0, 10.0][t - 1], [1.8, 2.0, 2.3, 2.5, 2.7][t - 1])
    # ---- casa de bombas (frente, esquerda)
    hw, hd, hh = [2.8, 3.2, 3.6, 4.0, 4.4][t - 1], 2.6, [1.9, 2.1, 2.4, 2.7, 3.0][t - 1]
    casa(P, -4.0, -3.8, z, hw, hd, hh, eixo="x", porta_u=-4.0 + hw * 0.2, jan_frente=1, jan_lado=1,
         chamine=(-hw / 2 + 0.5, 0.4) if t >= 2 else None, beiral=0.35)
    # ---- cavalinhos (centro)
    nb = [1, 1, 2, 2, 3][t - 1]
    for k in range(nb):
        _cavalinho(P, 0.2 + k * 1.6, -2.4 + k * 1.2, z, [0.8, 0.9, 1.0, 1.05, 1.1][t - 1], rz=math.radians(-90))
    # ---- tanques (direita)
    nt = [0, 1, 2, 3, 3][t - 1]
    pos = [(4.6, 4.2), (4.6, 0.6), (1.4, 4.6)]
    for k in range(nt):
        tx, ty = pos[k]
        tanque_oleo(P, tx, ty, z, [0, 1.2, 1.4, 1.5, 1.6][t - 1], [0, 2.0, 2.4, 2.8, 3.0][t - 1], branco,
                    P.ouro if t >= 5 else P.telhado)
    if t == 1:
        # tanque de madeira em cavalete
        for sx in (-1, 1):
            for sy in (-1, 1):
                bx("caixa_dagua_pe", 4.6 + sx * 0.7, 3.8 + sy * 0.7, z, 0.16, 0.16, 1.4, P.madeira, 0.02)
        coluna("caixa_dagua", 4.6, 3.8, z + 1.4, 1.0, 1.3, P.madeira, 12, bevel=0.03)
        for f in (0.25, 0.75):
            coluna("caixa_dagua_aro", 4.6, 3.8, z + 1.4 + 1.3 * f, 1.03, 0.08, P.metal, 12, bevel=0)
    # ---- dutos amarelos/dourados ligando bombas aos tanques
    md = P.ouro if t >= 4 else P.metal
    if t >= 2:
        barra("duto", (0.6, -2.4, z + 0.3), (4.6, -2.4, z + 0.3), 0.14, md, 8)
        barra("duto", (4.6, -2.4, z + 0.3), (4.6, 0.6 - 1.2, z + 0.3), 0.14, md, 8)
        for k in range(3):
            bx("duto_apoio", 1.6 + k * 1.2, -2.4, z, 0.2, 0.3, 0.2, P.pedra, 0.02)
        disco("duto_valvula", 3.2, -2.4, z + 0.75, 0.25, 0.08, P.telhado, eixo="x", lados=8)
        barra("duto_valvula_haste", (3.2, -2.4, z + 0.3), (3.2, -2.4, z + 0.75), 0.04, P.metal, 4)
    # ---- barris de óleo e caixotes
    for i in range([3, 4, 5, 6, 6][t - 1]):
        c, r = i % 3, i // 3
        coluna("tambor", 1.4 + c * 0.62, -5.6 + r * 0.62, z, 0.27, 0.8, P.telhado if (i % 2) else P.metal, 10, bevel=0.03)
        coluna("tambor_aro", 1.4 + c * 0.62, -5.6 + r * 0.62, z + 0.4, 0.28, 0.06, P.metal, 10, bevel=0)
    if t >= 3:
        caixotes(P, 4.8, -5.4, z, 3, 0.6)
        poste_luz(P, -1.6, -6.2, z)
    if t >= 4:
        # refinaria: coluna de destilação com plataformas
        rx, ry = 1.4, 2.0
        coluna("destilaria", rx, ry, z, 0.55, 5.5, branco, 12, bevel=0.03)
        for f in (0.3, 0.6, 0.9):
            coluna("destilaria_plataforma", rx, ry, z + 5.5 * f, 0.85, 0.1, P.metal, 12, bevel=0)
        coluna("destilaria_topo", rx, ry, z + 5.5, 0.55, 0.5, branco, 12, bevel=0, raio2=0.2)
        cx("destilaria_luz", (rx, ry - 0.86, z + 5.5 * 0.6 + 0.3), (0.2, 0.06, 0.2), P.luz, 0)
    if t >= 5:
        bandeirinhas(P, -6.3, -6.6, 6.3, -6.6, z, alt=2.2, n=9)
        estatua(P, 4.8, -2.9, z, 0.75)
    calcada(P, -2.5, -7.0, -2.5, -5.2, z, larg=1.2)
    if t <= 2:
        arvore(P, -6.0, 5.8, z, 0.9, pinheiro=True)
        arvore(P, 6.0, -6.0, z, 0.8)
    return juntar("Petroleo")


# ================================================================ Casa da Moeda
def _moeda(m, x, y, z, r=0.3, eixo="y"):
    disco("moeda", x, y, z, r, 0.08, m, eixo=eixo, lados=14, bevel=0.01)


def _barras(m, x, y, z0, camadas=3, n0=3):
    perfil = [(-0.16, 0), (0.16, 0), (0.12, 0.16), (-0.12, 0.16)]
    for c in range(camadas):
        n = n0 - c
        for k in range(n):
            prisma("barra_ouro", perfil, -0.3, 0.3, m, (x + (k - (n - 1) / 2) * 0.36, y, z0 + c * 0.16), bevel=0)


def _bau(P, ouro, x, y, z0, rz=0.0):
    def f():
        bx("bau", 0, 0, 0, 0.8, 0.5, 0.45, P.madeira, 0.04)
        disco("bau_tampa", 0, 0, 0.45, 0.25, 0.8, P.madeira, eixo="x", lados=10, bevel=0.02)
        for s in (-0.28, 0.28):
            cx("bau_cinta", (s, 0, 0.35), (0.08, 0.54, 0.75), ouro, 0)
        for k in range(4):
            _moeda(ouro, -0.25 + k * 0.17, -0.05, 0.75, 0.13, eixo="z")
    montar(f, x, y, z0, rz)


def mint(t):
    P = Paleta(t, telhado=["#8c5a34", "#a8463a", "#2f6a5a", "#2a5f8a", "#2b4f8f"][t - 1],
               parede=["#b88a58", "#efe3c4", "#c8b48e", "#ece3cc", "#f6f0e2"][t - 1])
    ouro = P.ouro if t >= 3 else mat("ouro", "#f0c04a", 0.3, 0.9)
    z = plato(P)
    if t <= 2:
        # casinha-cofre com porta reforçada, balança e baús de moedas
        hw, hd, hh = (4.6, 3.8, 2.3) if t == 1 else (5.6, 4.2, 2.8)
        top = casa(P, -0.4, 1.4, z, hw, hd, hh, eixo="x", porta_u=-0.4, jan_frente=2, jan_lado=1,
                   chamine=(hw / 2 - 0.7, 0.6))
        # placa com moeda de ouro sobre a porta
        disco("placa_moeda", -0.4, 1.4 - hd / 2 - 0.2, z + hh - 0.1, 0.42, 0.1, ouro, eixo="y", lados=16)
        if t == 2:
            toldo(P, "-y", 1.4 - hd / 2, -0.4 + hw * 0.32, z + 2.0, 1.4, 0.8, 4)
        _bau(P, ouro, 2.6, -2.2, z, 0.3)
        _bau(P, ouro, -3.4, -2.6, z, -0.2)
        caixotes(P, 4.8, 3.0, z, 3, 0.6)
        # balança na mesinha
        bx("mesa", -1.8, -3.6, z, 1.2, 0.7, 0.7, P.madeira, 0.03)
        coluna("balanca", -1.8, -3.6, z + 0.7, 0.04, 0.6, ouro, 6, bevel=0)
        cx("balanca_braco", (-1.8, -3.6, z + 1.3), (0.9, 0.05, 0.05), ouro, 0)
        for s in (-1, 1):
            coluna("balanca_prato", -1.8 + s * 0.42, -3.6, z + 1.05, 0.16, 0.04, ouro, 10, bevel=0)
        guarda = [(5.0, -4.5)]
        for gx2, gy2 in guarda:
            bx("guarita", gx2, gy2, z, 1.1, 1.1, 1.7, P.parede, 0.05)
            telhado_telhas("guarita_teto", gx2, gy2, z + 1.7, 1.1, 1.1, 0.55, P, eixo="x", beiral=0.2, filas=2, pomos=False)
            cx("guarita_janela", (gx2, gy2 - 0.56, z + 1.1), (0.5, 0.05, 0.4), P.luz, 0)
        arvore(P, -5.2, 4.6, z, 1.0)
        arvore(P, 5.2, 5.0, z, 0.9)
        arvore(P, -5.6, -0.6, z, 0.8, pinheiro=True)
        cerca(P, -6.5, -6.5, -1.4, -6.5, z, alt=0.7, passo=1.1)
        cerca(P, 0.6, -6.5, 6.5, -6.5, z, alt=0.7, passo=1.1)
        for k in range(3):
            arbusto(P, -2.6 + k * 1.1, 1.4 - 2.4, z, 0.8)
        calcada(P, -0.4, -7.0, -0.4, 1.4 - hd / 2 - 0.3, z, larg=1.4)
        return juntar("CasaDaMoeda")
    # ---- templo da moeda: pódio, cela, colunata e frontão com moeda de ouro
    pw, pd = [0, 0, 9.0, 10.0, 11.0][t - 1], [0, 0, 8.0, 9.0, 9.6][t - 1]
    ph = [0, 0, 0.6, 0.8, 1.0][t - 1]
    py = 1.0
    bx("podio", 0, py, z, pw, pd, ph, P.pedra, 0.08)
    bx("podio_capa", 0, py, z + ph - 0.12, pw + 0.2, pd + 0.2, 0.14, P.remate, 0.03)
    zp = z + ph
    # escadaria na frente
    ns = max(2, int(ph / 0.22))
    for i in range(ns):
        bx("escada", 0, py - pd / 2 - (i + 0.5) * 0.36, z, pw * 0.5, 0.4, ph - i * ph / ns, P.remate, 0.03)
    cw, cd, ch = pw - 2.4, pd - 3.2, [0, 0, 3.0, 3.6, 4.2][t - 1]
    cy = py + 0.9
    top = corpo(P, 0, cy, zp, cw, cd, ch, cantos=True)
    janelas(P, "+x", cw / 2, cy - cd / 2 + 0.5, cy + cd / 2 - 0.5, 2, zp + ch * 0.55, l=0.8, a=1.4)
    porta(P, "-y", cy - cd / 2, 0, zp, l=1.4, a=2.2, lampioes=False)
    # colunata na frente
    ncol = [0, 0, 4, 6, 6][t - 1]
    colY = py - pd / 2 + 0.7
    for i in range(ncol):
        xx = -cw / 2 - 0.4 + i * (cw + 0.8) / (ncol - 1)
        coluna_classica(P, xx, colY, zp, ch + 0.1, 0.24)
    # entablamento e telhado com frontão
    bx("entablamento", 0, (colY + cy + cd / 2) / 2, zp + ch, cw + 1.4, cy + cd / 2 - colY + 0.8, 0.45, P.remate, 0.04)
    if t >= 4:
        cx("entablamento_friso", (0, colY - 0.42, zp + ch + 0.22), (cw + 1.4, 0.06, 0.12), ouro, 0)
    frontao(P, 0, (colY + cy + cd / 2) / 2, zp + ch + 0.45, cw + 1.4, cy + cd / 2 - colY + 0.8, 1.6, medalhao=ouro)
    # cúpula dourada atrás (faixa 5) ou cofre-forte com moeda (4)
    if t >= 5:
        cupula("cupula", 0, cy + 1.2, zp + ch + 0.45 + 1.0, 1.5, P, tambor=0.9)
    # tesouro no pátio: barras e moedas, estátuas, guaritas
    _barras(ouro, -4.0, -4.6, z, 3, 3)
    if t >= 4:
        _barras(ouro, 4.0, -4.6, z, 3, 3)
        for s in (-1, 1):
            estatua(P, s * 5.6, py - pd / 2 + 0.2, z, 0.85)
    for s in (-1, 1):
        poste_luz(P, s * 1.6, -6.2, z)
    if t >= 4:
        for s in (-1, 1):
            arbusto(P, s * 3.2, -6.2, z)
    if t >= 5:
        fonte(P, 0, -5.3, z, 0.8)
        bandeirinhas(P, -6.3, -6.7, -2.0, -6.7, z, alt=2.2, n=4)
        bandeirinhas(P, 2.0, -6.7, 6.3, -6.7, z, alt=2.2, n=4)
    calcada(P, 0, -7.0, 0, py - pd / 2 - ns * 0.36, z, larg=1.8)
    return juntar("CasaDaMoeda")


MODELOS = {
    "predio_farm": lambda: farm(3),
    "predio_steelmill": lambda: steelmill(3),
    "predio_oilwell": lambda: oilwell(3),
    "predio_mint": lambda: mint(3),
}
