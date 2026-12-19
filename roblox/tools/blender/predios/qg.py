# 7x Kingdom — Quartel-General (QG): palácio de pedra clara com escadaria, colunata, alas laterais,
# torre do relógio com cúpula e telhados de ardósia. Frente em -Y (ver base.py). Cerca de 20 × 17 studs.
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import (bloco, caixa, cilindro, coluna, esfera, janelas, juntar, mat, telhado, telhado4)  # noqa: E402


def predio_hq():
    pedra = mat("pedra", "#e6dcc4", 0.85)
    pedra2 = mat("pedra_escura", "#b8ab8c", 0.9)
    marmore = mat("marmore", "#f4efe2", 0.45)
    ardosia = mat("ardosia", "#3f5a78", 0.7)
    madeira = mat("madeira", "#5a3a22", 0.8)
    vidro = mat("vidro", "#2a3a4a", 0.25, 0.3)
    ouro = mat("ouro", "#e2b84a", 0.3, 0.9)

    # terraço em dois degraus
    bloco("terraco", 0, 0.5, 0, 20, 15, 0.9, pedra2, 0.12)
    bloco("terraco2", 0, 0.8, 0.9, 18, 12.5, 0.6, pedra, 0.08)
    # escadaria larga na frente (-Y)
    for i in range(5):
        bloco("degrau", 0, -6.2 - i * 0.55 + 0.2, 0, 7.4 - i * 0.2, 1.2, 1.5 - i * 0.3, marmore, 0.03)
    for sx in (-1, 1):
        bloco("mureta", sx * 4.1, -7.2, 0, 0.8, 3.2, 1.7, pedra2, 0.06)
        esfera("pinha", (sx * 4.1, -6.0, 2.05), 0.38, ouro)

    z0 = 1.5
    # bloco central
    bloco("corpo", 0, 1.0, z0, 10, 7, 5.2, pedra, 0.08)
    bloco("cornija", 0, 1.0, z0 + 5.2, 10.6, 7.6, 0.45, pedra2, 0.06)
    telhado4("telhado", 0, 1.0, z0 + 5.65, 10.6, 7.6, 2.6, ardosia, topo=0.35, beiral=0.15)
    # pórtico com 6 colunas e frontão
    for i in range(6):
        x = -3.75 + i * 1.5
        coluna("base_col", x, -3.1, z0, 0.42, 0.3, pedra2, 12)
        coluna("coluna", x, -3.1, z0 + 0.3, 0.3, 4.2, marmore, 14, bevel=0.0)
        coluna("capitel", x, -3.1, z0 + 4.5, 0.42, 0.3, pedra2, 12)
    bloco("arquitrave", 0, -3.1, z0 + 4.8, 9.4, 1.3, 0.55, pedra, 0.05)
    # frontão: telhado girado 90° (cumeeira ao longo de X, 1,5 de fundo)
    telhado("frontao", 0, -3.1, z0 + 5.35, 1.5, 9.6, 1.7, pedra, rz=math.pi / 2)
    bloco("piso_portico", 0, -2.6, z0, 9.6, 2.4, 0.2, marmore, 0.03)
    # porta e janelas da fachada
    caixa("porta", (0, -2.48, z0 + 1.5), (1.8, 0.2, 3.0), madeira, 0.04)
    caixa("arco_porta", (0, -2.45, z0 + 3.15), (2.3, 0.22, 0.35), ouro, 0.03)
    janelas("janela", -4.2, 4.2, -2.48, z0 + 3.9, 6, 0.75, 1.0, vidro)
    janelas("janela", -4.2, 4.2, -2.48, z0 + 1.6, 6, 0.75, 1.5, vidro)

    # alas laterais mais baixas
    for sx in (-1, 1):
        cx = sx * 7.2
        bloco("ala", cx, 1.6, z0, 4.6, 6.0, 3.8, pedra, 0.08)
        bloco("ala_cornija", cx, 1.6, z0 + 3.8, 5.0, 6.4, 0.35, pedra2, 0.05)
        telhado("ala_telhado", cx, 1.6, z0 + 4.15, 5.0, 6.4, 1.8, ardosia, beiral=0.1)
        janelas("janela", cx - 1.6, cx + 1.6, -1.45, z0 + 2.2, 3, 0.7, 1.4, vidro)
        # torreão redondo na ponta da ala
        tx = sx * 9.3
        coluna("torreao", tx, -0.9, z0, 1.25, 4.8, pedra, 16)
        coluna("torreao_cinta", tx, -0.9, z0 + 4.8, 1.45, 0.35, pedra2, 16)
        coluna("torreao_teto", tx, -0.9, z0 + 5.15, 1.55, 2.6, ardosia, 16, raio2=0.05)
        esfera("torreao_ponta", (tx, -0.9, z0 + 7.85), 0.22, ouro)
        janelas("janela", -0.9 - 0.4, -0.9 + 0.4, tx - sx * 1.24, z0 + 3.0, 1, 0.5, 1.0, vidro, eixo="y")

    # torre do relógio atrás do pórtico
    tz = z0 + 7.0
    bloco("torre", 0, 2.2, z0 + 5.0, 3.6, 3.6, 5.2, pedra, 0.06)
    bloco("torre_cinta", 0, 2.2, tz + 3.2, 4.1, 4.1, 0.4, pedra2, 0.05)
    for sy, rz in ((-1, 0.0), (1, 0.0)):
        cilindro("mostrador", (0, 2.2 + sy * 1.88, tz + 1.8), 1.1, 0.12, marmore, 24, rot=(math.radians(90), 0, 0), bevel=0)
        cilindro("aro", (0, 2.2 + sy * 1.82, tz + 1.8), 1.22, 0.06, ouro, 24, rot=(math.radians(90), 0, 0), bevel=0)
        caixa("ponteiro", (0.25, 2.2 + sy * 1.96, tz + 2.05), (0.12, 0.05, 0.8), madeira, 0, rot=(0, math.radians(-35), 0))
        caixa("ponteiro", (0.0, 2.2 + sy * 1.96, tz + 1.55), (0.1, 0.05, 0.6), madeira, 0, rot=(0, math.radians(90), 0))
    for sx in (-1, 1):
        cilindro("mostrador", (sx * 1.88, 2.2, tz + 1.8), 1.1, 0.12, marmore, 24, rot=(0, math.radians(90), 0), bevel=0)
        cilindro("aro", (sx * 1.82, 2.2, tz + 1.8), 1.22, 0.06, ouro, 24, rot=(0, math.radians(90), 0), bevel=0)
    # tambor e cúpula dourada
    coluna("tambor", 0, 2.2, tz + 3.6, 1.6, 1.0, pedra, 20)
    esfera("cupula", (0, 2.2, tz + 4.6), 1.6, ardosia, 24, 12, meia=True)
    coluna("lanterna", 0, 2.2, tz + 6.1, 0.4, 0.8, ouro, 12)
    coluna("mastro", 0, 2.2, tz + 6.9, 0.06, 2.2, ouro, 8, bevel=0)

    return juntar("predio_hq")


MODELOS = {"predio_hq": predio_hq}
