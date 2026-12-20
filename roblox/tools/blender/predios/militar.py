# 7x Kingdom — prédios militares: Quartel, Base de artilharia, Fábrica de tanques e Gabinete de Guerra.
# Cada função recebe a faixa t (1..5) e monta o prédio no estilo comum (_estilo.py): lote de 14 × 14 studs,
# frente em -Y. Aqui fica o modelo genérico (faixa 3); militar_niveis.py registra predio_<tipo>_1 … _5.
# (A Fortificação junto da muralha tem modelo próprio, feito à parte.) Sem bandeiras nacionais nem símbolos:
# mastros e estandartes lisos na cor do dono.
import math
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(AQUI))
sys.path.insert(0, AQUI)
from base import cilindro, coluna, esfera, juntar, mat  # noqa: E402
from _estilo import (RX, Paleta, arbusto, arvore, bandeirinhas, barra, barril, barris, bx, caixote, caixotes,  # noqa: E402
                     calcada, casa, cerca, chamine_fabrica, chamine_pedra, coluna_classica, corpo, cupula, cx,
                     disco, estatua, janela, janelas, lenha, mastro, montar, plato, porta, poste_luz, prisma,
                     telhado_conico, telhado_piramide, telhado_telhas, toldo, viga)
from economia import _galpao  # noqa: E402


# ---------------------------------------------------------------- peças militares
def sacos_areia(areia, x0, y0, x1, y1, z0, camadas=2):
    """Fileira de sacos de areia em camadas desencontradas."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    rz = math.atan2(dy, dx)
    n = max(1, round(L / 0.7))
    for c in range(camadas):
        for i in range(n - (c % 2)):
            f = (i + 0.5 + (c % 2) * 0.5) / n
            cx("saco_areia", (x0 + dx * f, y0 + dy * f, z0 + 0.14 + c * 0.24), (0.72, 0.42, 0.26), areia, 0.1,
               rot=(0, 0, rz))


def anel_sacos(areia, x, y, r, z0, camadas=2, abertura=None):
    n = max(8, int(math.tau * r / 0.7))
    for c in range(camadas):
        for i in range(n):
            a = (i + (c % 2) * 0.5) / n * math.tau
            if abertura is not None and abs(math.atan2(math.sin(a - abertura), math.cos(a - abertura))) < 0.5:
                continue
            cx("saco_areia", (x + math.cos(a) * r, y + math.sin(a) * r, z0 + 0.14 + c * 0.24), (0.42, 0.74, 0.26),
               areia, 0.1, rot=(0, 0, a))


def canhao(P, verde, s=1.0, elev=20):
    """Canhão de campanha na origem apontando para -Y: rodas raiadas, escudo, cano e flechas."""
    def f():
        for sx in (-1, 1):
            disco("canhao_roda", sx * 0.62, 0, 0.55, 0.55, 0.12, P.madeira, lados=12)
            disco("canhao_cubo", sx * 0.7, 0, 0.55, 0.14, 0.12, P.metal, lados=8)
            disco("canhao_aro", sx * 0.62, 0, 0.55, 0.57, 0.06, P.metal, lados=12, bevel=0)
            barra("canhao_flecha", (sx * 0.25, 0.1, 0.5), (sx * 0.15, 1.7, 0.08), 0.08, verde, 4)
        cx("canhao_eixo", (0, 0, 0.55), (1.3, 0.16, 0.16), P.metal, 0)
        cx("canhao_escudo", (0, -0.25, 0.95), (1.1, 0.06, 0.7), verde, 0.02)
        a = math.radians(elev)
        cilindro("canhao_cano", (0, -0.75, 0.75 + math.sin(a) * 0.75), 0.13, 1.9, verde, 10,
                 rot=(RX - a, 0, 0), bevel=0, raio2=None)
        cilindro("canhao_culatra", (0, 0.15, 0.68), 0.2, 0.5, P.metal, 10, rot=(RX - a, 0, 0), bevel=0.02)
        cilindro("canhao_boca", (0, -1.65, 0.75 + math.sin(a) * 1.6), 0.16, 0.2, P.metal, 10, rot=(RX - a, 0, 0),
                 bevel=0)
    montar(f, 0, 0, 0, 0, s)


def obus(P, verde, s=1.0, elev=35):
    """Obus pesado em base giratória redonda, apontando para -Y."""
    def f():
        coluna("obus_base", 0, 0, 0, 1.1, 0.3, P.metal, 14, bevel=0.03)
        coluna("obus_giro", 0, 0, 0.3, 0.8, 0.25, verde, 14, bevel=0.02)
        for sx in (-1, 1):
            cx("obus_munhao", (sx * 0.45, 0, 0.9), (0.14, 0.9, 0.8), verde, 0.03)
        a = math.radians(elev)
        cilindro("obus_cano", (0, -1.1, 1.0 + math.sin(a) * 1.1), 0.2, 3.0, verde, 12, rot=(RX - a, 0, 0), bevel=0,
                 raio2=None)
        cilindro("obus_freio", (0, -2.45, 1.0 + math.sin(a) * 2.45), 0.26, 0.4, P.metal, 12, rot=(RX - a, 0, 0),
                 bevel=0.02)
        cilindro("obus_culatra", (0, 0.15, 0.95), 0.32, 0.7, P.metal, 12, rot=(RX - a, 0, 0), bevel=0.03)
        cx("obus_escudo", (0, -0.55, 1.15), (1.3, 0.08, 0.9), verde, 0.03)
    montar(f, 0, 0, 0, 0, s)


def tanque(P, verde, s=1.0, rz=0.0, x=0.0, y=0.0, z=0.0, modelo=2):
    """Tanque estilizado de frente para -Y (modelo 1: leve antigo, 2: médio, 3: pesado)."""
    def f():
        L, W = (2.6, 1.6) if modelo == 1 else (3.0, 1.9) if modelo == 2 else (3.4, 2.2)
        for sx in (-1, 1):
            cx("tanque_lagarta", (sx * (W / 2 - 0.22), 0, 0.38), (0.44, L, 0.62), P.metal, 0.18, seg=2)
            for k in range(4):
                disco("tanque_roda", sx * (W / 2 - 0.0), -L / 2 + 0.45 + k * (L - 0.9) / 3, 0.32, 0.2, 0.06, verde, lados=8,
                      bevel=0)
            cx("tanque_paralama", (sx * (W / 2 - 0.2), 0, 0.72), (0.52, L + 0.1, 0.08), verde, 0.02)
        cx("tanque_casco", (0, 0.05, 0.75), (W - 0.75, L - 0.3, 0.6), verde, 0.1, seg=2)
        cx("tanque_glacis", (0, -L / 2 + 0.35, 0.72), (W - 0.75, 0.7, 0.45), verde, 0.08, rot=(0.6, 0, 0))
        if modelo == 1:
            bx("tanque_torre", 0, 0.2, 1.05, 0.9, 1.0, 0.55, verde, 0.08)
            cilindro("tanque_cano", (0, -0.7, 1.32), 0.07, 1.1, P.metal, 8, rot=(RX, 0, 0), bevel=0)
        else:
            r = 0.62 if modelo == 2 else 0.75
            coluna("tanque_torre", 0, 0.15, 1.02, r, 0.5, verde, 12, bevel=0.06, raio2=r * 0.85)
            coluna("tanque_escotilha", 0.2, 0.35, 1.5, 0.2, 0.1, P.metal, 8, bevel=0.02)
            cl = 1.6 if modelo == 2 else 2.0
            cilindro("tanque_cano", (0, -r - cl / 2 + 0.2, 1.28), 0.09, cl, P.metal, 8, rot=(RX, 0, 0), bevel=0)
            cilindro("tanque_freio", (0, -r - cl + 0.25, 1.28), 0.13, 0.22, P.metal, 8, rot=(RX, 0, 0), bevel=0)
        esfera("tanque_estrela", (0, 0.15, 1.55 if modelo > 1 else 1.62), 0.1, P.ouro if P.t >= 3 else verde, 6, 4)
    montar(f, x, y, z, rz, s)


def barraca(lona, P, x, y, z0, larg=2.2, comp=2.8, alt=1.7, rz=0.0):
    """Barraca de lona (cumeeira em Y, boca para -Y)."""
    def f():
        from base import telhado
        telhado("barraca", 0, 0, 0, larg, comp, alt, lona)
        cx("barraca_boca", (0, -comp / 2 - 0.02, alt * 0.32), (larg * 0.35, 0.05, alt * 0.6), P.metal, 0)
        coluna("barraca_pau", 0, -comp / 2 - 0.05, 0, 0.05, alt + 0.3, P.madeira, 6, bevel=0)
        coluna("barraca_pau", 0, comp / 2 + 0.05, 0, 0.05, alt + 0.3, P.madeira, 6, bevel=0)
        for sy in (-1, 1):
            barra("barraca_corda", (0, sy * (comp / 2 + 0.05), alt + 0.2), (0, sy * (comp / 2 + 0.8), 0), 0.02, P.madeira, 4)
    montar(f, x, y, z0, rz)


def torre_vigia(P, x, y, z0, alt, telha=True):
    """Torre de vigia de madeira (faixas 1–2) ou de pedra com telhado cônico/piramidal (3+)."""
    t = P.t
    if t <= 2:
        for sx in (-1, 1):
            for sy in (-1, 1):
                barra("vigia_perna", (x + sx * 0.8, y + sy * 0.8, z0), (x + sx * 0.55, y + sy * 0.55, z0 + alt), 0.09,
                      P.madeira, 6)
        for f in (0.35, 0.7):
            for k in range(4):
                a0 = [(-1, -1), (1, -1), (1, 1), (-1, 1)][k]
                a1 = [(-1, -1), (1, -1), (1, 1), (-1, 1)][(k + 1) % 4]
                h = 0.8 - 0.25 * f
                barra("vigia_trava", (x + a0[0] * h, y + a0[1] * h, z0 + alt * f), (x + a1[0] * h, y + a1[1] * h, z0 + alt * f),
                      0.05, P.madeira, 4)
        bx("vigia_piso", x, y, z0 + alt, 1.6, 1.6, 0.16, P.madeira, 0.03)
        for sx, sy, lx, ly in ((0, -1, 1.6, 0.08), (0, 1, 1.6, 0.08), (-1, 0, 0.08, 1.6), (1, 0, 0.08, 1.6)):
            bx("vigia_parapeito", x + sx * 0.76, y + sy * 0.76, z0 + alt + 0.16, lx, ly, 0.5, P.madeira, 0.02)
        for sx in (-1, 1):
            for sy in (-1, 1):
                bx("vigia_esteio", x + sx * 0.7, y + sy * 0.7, z0 + alt + 0.16, 0.08, 0.08, 1.1, P.madeira, 0)
        telhado_piramide("vigia_teto", x, y, z0 + alt + 1.25, 1.6, 1.6, 0.8, P, beiral=0.25, faixas=2)
        return z0 + alt + 2.05
    r = 0.95 if t == 3 else 1.1
    coluna("torre_base", x, y, z0, r + 0.2, 0.5, P.pedra, 12, bevel=0.04)
    coluna("torre", x, y, z0 + 0.5, r, alt - 0.5, P.parede, 12, bevel=0.03)
    coluna("torre_cinta", x, y, z0 + alt, r + 0.25, 0.3, P.remate, 12, bevel=0.03)
    for i in range(8):
        a = i / 8 * math.tau
        cx("torre_ameia", (x + math.cos(a) * (r + 0.1), y + math.sin(a) * (r + 0.1), z0 + alt + 0.5), (0.35, 0.4, 0.4),
           P.remate, 0.03, rot=(0, 0, a))
    janela(P, "-y", y - r + 0.05, x, z0 + alt * 0.55, 0.4, 0.7, venezianas=False)
    janela(P, "+x", x + r - 0.05, y, z0 + alt * 0.75, 0.4, 0.7, venezianas=False)
    if telha:
        telhado_conico("torre_teto", x, y, z0 + alt + 0.3, r + 0.35, r * 1.6, P)
        return z0 + alt + 0.3 + r * 1.6
    return z0 + alt + 0.7


def boneco_treino(P, palha, x, y, z0):
    coluna("boneco_poste", x, y, z0, 0.06, 1.5, P.madeira, 6, bevel=0)
    coluna("boneco_saco", x, y, z0 + 0.6, 0.24, 0.65, palha, 8, bevel=0.04)
    esfera("boneco_cabeca", (x, y, z0 + 1.45), 0.17, palha, 8, 5)
    cx("boneco_braco", (x, y, z0 + 1.1), (0.9, 0.07, 0.07), P.madeira, 0)


# ================================================================ Quartel
def barracks(t):
    P = Paleta(t, telhado=["#5f6b3a", "#5a6e3c", "#566b3d", "#4f6a3f", "#3f6a46"][t - 1], chao="#c2a676")
    lona = mat("lona", "#7b8450", 0.9)
    palha = mat("palha", "#d9b862", 0.9)
    z = plato(P)
    # pátio de formatura (terra batida) no centro-frente
    bx("patio", 1.2, -2.4, z, 7.6, 6.0, 0.05, P.chao, 0.02)
    if t >= 3:
        for k in range(3):
            cx("patio_linha", (1.2, -4.6 + k * 1.6, z + 0.06), (6.4, 0.12, 0.02), P.remate, 0)
    if t == 1:
        barraca(lona, P, -4.0, 3.6, z, rz=0.0)
        barraca(lona, P, -1.2, 4.0, z, rz=0.1)
        barraca(lona, P, 4.4, 3.8, z, larg=2.6, comp=3.2, alt=2.0, rz=-0.1)
        casa(P, -4.2, -1.0, z, 3.0, 2.6, 2.0, eixo="x", porta_u=-4.2, jan_frente=1, jan_lado=1, chamine=(-1.0, 0.5))
        # fogueira
        for k in range(5):
            a = k / 5 * math.tau
            esfera("fogueira_pedra", (1.4 + math.cos(a) * 0.4, 0.6 + math.sin(a) * 0.4, z + 0.1), 0.14, P.pedra, 6, 4)
        coluna("fogueira", 1.4, 0.6, z, 0.25, 0.5, P.luz, 6, bevel=0, raio2=0.02)
        lenha(P, 2.3, 0.8, z, 2, 0.4)
    elif t == 2:
        casa(P, -2.0, 3.6, z, 8.0, 3.2, 2.5, eixo="x", porta_u=-2.0, jan_frente=3, jan_lado=1, chamine=(2.6, 0.6))
        barraca(lona, P, -4.6, -0.8, z, rz=math.pi / 2)
    else:
        # alojamento em L: bloco do fundo e ala da esquerda
        ah = [0, 0, 2.8, 4.6, 5.0][t - 1]
        andares = 1 if t == 3 else 2
        casa(P, 0.4, 4.0, z, 9.6, 3.6, ah, andares=andares, eixo="x", porta_u=0.4, jan_frente=4, jan_lado=1,
             chamine=(-3.2, 0.6))
        casa(P, -4.6, -0.6, z, 3.6, 5.4, ah, andares=andares, eixo="y", jan_frente=1, jan_lado=2, chamine=(0.6, 1.4))
        if t >= 4:
            # torre do relógio quadrada no meio do bloco do fundo
            tz = z + ah
            corpo(P, 0.4, 3.9, tz - 0.2, 2.0, 2.0, 2.2, cornija=True)
            disco("relogio", 0.4, 3.9 - 1.08, tz + 1.1, 0.55, 0.1, P.ouro, eixo="y", lados=16)
            disco("relogio_mostrador", 0.4, 3.9 - 1.14, tz + 1.1, 0.45, 0.06, P.remate, eixo="y", lados=16)
            cx("relogio_ponteiro", (0.4, 3.9 - 1.19, tz + 1.25), (0.06, 0.03, 0.32), P.metal, 0)
            cx("relogio_ponteiro", (0.5, 3.9 - 1.19, tz + 1.1), (0.24, 0.03, 0.06), P.metal, 0)
            telhado_piramide("relogio_teto", 0.4, 3.9, tz + 2.25, 2.2, 2.2, 1.6, P, beiral=0.25)
            coluna("relogio_ponta", 0.4, 3.9, tz + 3.8, 0.06, 0.8, P.ouro, 6, bevel=0)
            esfera("relogio_pomo", (0.4, 3.9, tz + 4.65), 0.16, P.ouro, 8, 5)
    # torre de vigia (fundo direita)
    if t >= 2:
        torre_vigia(P, 5.4, 1.2 if t >= 3 else 4.8, z, [0, 3.2, 4.2, 5.0, 5.6][t - 1])
    # bonecos de treino e cavaletes
    for k in range([2, 3, 3, 4, 4][t - 1]):
        boneco_treino(P, palha, -1.6 + k * 1.3, -5.6, z)
    # mastro no pátio
    mastro(P, 4.6, -3.6, z, [3.2, 3.8, 4.6, 5.2, 6.0][t - 1])
    # armas encostadas e caixotes
    caixotes(P, 4.8, -5.6, z, 2 if t < 3 else 3, 0.6)
    if t <= 2:
        cerca(P, -6.5, -6.5, 6.5, -6.5, z, alt=0.7, passo=1.3)
    if t >= 3:
        for s in (-1, 1):
            poste_luz(P, 1.2 + s * 3.4, -0.2, z)
    if t >= 4:
        sacos_areia(P.chao, -6.0, -6.4, -3.0, -6.4, z)
        for s in (-1, 1):
            arbusto(P, 1.2 + s * 1.4, 1.4, z, flores=t >= 5)
    if t >= 5:
        estatua(P, 1.2, -2.0, z, 0.9)
        bandeirinhas(P, -2.8, 1.4, 5.0, 1.4, z, alt=2.3, n=8)
    return juntar("Quartel")


# ================================================================ Base de artilharia
def artillery(t):
    P = Paleta(t, telhado=["#5d6640", "#596642", "#4f5f44", "#4a5c48", "#3d5c4a"][t - 1], chao="#b9a074")
    verde = mat("blindado", "#5a6b3c", 0.6, 0.3)
    areia = mat("areia", "#cbb383", 0.95)
    latao = mat("latao", "#d4a73a", 0.35, 0.8)
    z = plato(P)
    bx("patio", 0.6, -1.0, z, 12.0, 10.6, 0.04, P.chao, 0.02)
    if t <= 3:
        arvore(P, -6.0, -1.4, z, 0.9, pinheiro=True)
        arvore(P, 6.0, 2.4, z, 1.0, pinheiro=True)
        if t <= 2:
            arvore(P, 5.6, 5.4, z, 0.9, pinheiro=True)
    # ---- arsenal (fundo esquerda)
    if t == 1:
        # abrigo de toras com teto de terra e grama
        bx("abrigo", -4.0, 4.0, z, 3.4, 2.6, 1.3, P.madeira, 0.08)
        for k in range(5):
            cilindro("abrigo_tora", (-4.0, 4.0 - 1.1 + k * 0.55, z + 1.45), 0.16, 3.7, P.madeira, 6, rot=(0, RX, 0), bevel=0)
        bx("abrigo_teto", -4.0, 4.0, z + 1.6, 3.2, 2.6, 0.25, P.grama, 0.12)
        cx("abrigo_porta", (-4.0, 4.0 - 1.32, z + 0.55), (0.8, 0.06, 1.0), P.metal, 0)
    else:
        hw = [0, 4.4, 5.2, 5.8, 6.2][t - 1]
        casa(P, -3.6 - (hw - 4.4) * 0.15, 4.2, z, hw, 3.2, [0, 2.3, 2.7, 3.2, 3.6][t - 1], eixo="x",
             porta_u=-3.6, jan_frente=2, jan_lado=1)
    # ---- posição principal: plataforma/bastião com o canhão
    if t >= 4:
        # bastião de pedra com ameias
        bx("bastiao", 2.4, 0.6, z, 6.6, 6.6, 1.0, P.pedra, 0.1, seg=2)
        bx("bastiao_capa", 2.4, 0.6, z + 1.0, 6.8, 6.8, 0.16, P.remate, 0.04)
        for s in (-1, 1):
            for k in range(6):
                u = -2.8 + k * 1.12
                cx("ameia", (2.4 + u, 0.6 + s * 3.25, z + 1.4), (0.6, 0.4, 0.5), P.remate, 0.04)
                cx("ameia", (2.4 + s * 3.25, 0.6 + u, z + 1.4), (0.4, 0.6, 0.5), P.remate, 0.04)
        zc = z + 1.16
        bx("bastiao_piso", 2.4, 0.6, zc, 6.0, 6.0, 0.04, areia, 0)
        # rampa
        cx("bastiao_rampa", (-1.6, -1.6, z + 0.5), (1.6, 3.0, 0.2), P.pedra, 0.03, rot=(0.35, 0, 0.0))
    else:
        zc = z
        coluna("plataforma", 2.0, 0.6, z, 2.6, 0.2, areia if t <= 2 else P.pedra, 16, bevel=0.04)
        if t == 3:
            coluna("plataforma_anel", 2.0, 0.6, z + 0.2, 1.9, 0.05, P.metal, 16, bevel=0)
        anel_sacos(areia, 2.0, 0.6, 2.7, z + (0.2 if t <= 2 else 0.2), camadas=2 if t < 3 else 3, abertura=math.pi / 2)
    gx, gy = (2.4, 0.6) if t >= 4 else (2.0, 0.6)
    if t <= 2:
        montar(lambda: canhao(P, verde, 1.1), gx, gy, zc + 0.2, math.radians(-25))
    else:
        montar(lambda: obus(P, verde, [0, 0, 1.0, 1.15, 1.3][t - 1]), gx, gy, zc + (0.2 if t == 3 else 0.05), math.radians(-30))
    if t in (2, 5):
        # segunda peça
        if t == 2:
            anel_sacos(areia, -3.2, -3.0, 2.0, z, 2, abertura=-math.pi / 2)
            montar(lambda: canhao(P, verde, 0.95), -3.2, -3.0, z, math.radians(15))
        else:
            montar(lambda: canhao(P, verde, 1.1), -3.4, -3.0, z, math.radians(10))
            sacos_areia(areia, -5.2, -4.6, -1.6, -4.6, z, 2)
    if t in (3, 4):
        montar(lambda: canhao(P, verde, 1.0), -3.4, -3.0, z, math.radians(10))
        sacos_areia(areia, -5.0, -4.5, -1.8, -4.5, z, 2)
    if t == 1:
        sacos_areia(areia, -5.6, -1.0, -2.0, -1.0, z, 2)
    # ---- munição: caixotes e granadas de latão
    caixotes(P, -5.0, 0.6, z, 3 if t >= 2 else 2, 0.6)
    ng = [2, 3, 4, 5, 6][t - 1]
    for i in range(ng):
        coluna("granada", 5.0 + (i % 3) * 0.42, -4.6 + (i // 3) * 0.45, z, 0.16, 0.6, latao, 8, bevel=0.02)
        coluna("granada_ponta", 5.0 + (i % 3) * 0.42, -4.6 + (i // 3) * 0.45, z + 0.6, 0.16, 0.3, P.metal, 8, bevel=0,
               raio2=0.03)
    # ---- telêmetro/periscópio e mastro
    mastro(P, -5.8, -5.8, z, [2.8, 3.4, 4.0, 4.6, 5.2][t - 1])
    if t >= 3:
        poste_luz(P, -0.6, -6.2, z)
        torre_vigia(P, 5.4, 5.0, z, [0, 0, 2.8, 3.4, 4.0][t - 1])
    if t >= 5:
        estatua(P, 5.0, -2.0, z, 0.8)
        bandeirinhas(P, -6.4, -6.6, 1.0, -6.6, z, alt=2.0, n=6)
    return juntar("Artilharia")


# ================================================================ Fábrica de tanques
def tankfactory(t):
    P = Paleta(t, telhado=["#6a5a4a", "#5e6a74", "#56626e", "#4d5a6c", "#47567c"][t - 1])
    verde = mat("blindado", "#5a6b3c", 0.6, 0.3)
    amarelo = mat("listras", "#f2c230", 0.6)
    z = plato(P)
    # ---- galpão de montagem (fundo)
    gw = [5.6, 7.0, 8.6, 9.6, 10.4][t - 1]
    gd = [4.6, 5.0, 5.6, 6.0, 6.2][t - 1]
    gh = [2.6, 3.0, 3.6, 4.2, 4.6][t - 1]
    gx, gy = -0.8, 3.0
    bx("patio", -0.6, -3.4, z, 11.6, 6.2, 0.04, P.chao, 0.02)
    if t <= 2:
        arvore(P, 5.6, 5.4, z, 1.0)
        arvore(P, 5.8, 1.0, z, 0.8, pinheiro=True)
    if t <= 2:
        top = corpo(P, gx, gy, z, gw, gd, gh)
        telhado_telhas("oficina_telhado", gx, gy, top - 0.05, gw, gd, gd * 0.38, P, eixo="x")
        janelas(P, "+x", gx + gw / 2, gy - gd / 2 + 0.5, gy + gd / 2 - 0.5, 1, z + gh * 0.6, l=0.8, a=0.9)
    else:
        top, ta = _galpao(P, gx, gy, z, gw, gd, gh)
    # portão grande listrado com o vão escuro
    fy = gy - gd / 2
    pw, ph = min(3.4, gw * 0.48), min(gh - 0.4, 2.8)
    cx("portao_vao", (gx, fy - 0.03, z + ph / 2 + 0.05), (pw, 0.08, ph), P.metal, 0)
    cx("portao_moldura", (gx, fy - 0.06, z + ph + 0.2), (pw + 0.5, 0.14, 0.3), amarelo if t >= 2 else P.madeira, 0.03)
    for s in (-1, 1):
        cx("portao_moldura", (gx + s * (pw / 2 + 0.12), fy - 0.06, z + ph / 2 + 0.1), (0.24, 0.14, ph + 0.1),
           amarelo if t >= 2 else P.madeira, 0.03)
    if t >= 2:
        for k in range(5):
            cx("portao_listra", (gx - pw / 2 + 0.35 + k * (pw - 0.7) / 4, fy - 0.14, z + ph + 0.2), (0.18, 0.03, 0.3),
               P.metal, 0, rot=(0, 0.6, 0))
    if t >= 4:
        # engrenagem dourada sobre o portão
        disco("engrenagem", gx, fy - 0.1, z + ph + 0.95, 0.5, 0.12, P.ouro, eixo="y", lados=10)
        for k in range(8):
            a = k / 8 * math.tau
            cx("engrenagem_dente", (gx + math.cos(a) * 0.55, fy - 0.1, z + ph + 0.95 + math.sin(a) * 0.55),
               (0.2, 0.12, 0.2), P.ouro, 0, rot=(0, -a, 0))
    # ---- escritório (lado direito, frente)
    if t >= 3:
        casa(P, 4.6, -1.2, z, 3.2, 3.0, [0, 0, 2.4, 4.4, 4.8][t - 1], andares=1 if t == 3 else 2, eixo="y",
             porta_u=-1.2, porta_face="+x", jan_frente=1, jan_lado=1)
    if t >= 2:
        chamine_fabrica(P, gx - gw / 2 + 0.9, gy + gd / 2 + 0.4, z, [0, 6.0, 7.5, 8.5, 9.5][t - 1], 0.55)
    if t >= 5:
        chamine_fabrica(P, gx - gw / 2 + 2.6, gy + gd / 2 + 0.4, z, 8.8, 0.55)
    # ---- tanques prontos no pátio
    modelo = 1 if t <= 2 else 2 if t <= 4 else 3
    tanque(P, verde, 0.95, rz=math.radians(-20), x=gx - 0.2, y=-2.6, z=z, modelo=modelo)
    if t >= 2:
        tanque(P, verde, 0.85, rz=math.radians(10), x=-4.6, y=-3.4, z=z, modelo=modelo)
    if t >= 4:
        tanque(P, verde, 0.85, rz=math.radians(-40), x=2.2, y=-5.2, z=z, modelo=modelo)
    # ---- ponte rolante (faixa 4+) por cima do pátio, com torre pendurada
    if t >= 4:
        for s in (-1, 1):
            bx("ponte_pilar", -1.0 + s * 4.6, -1.2, z, 0.4, 0.4, 5.2, amarelo, 0.03)
            barra("ponte_mao", (-1.0 + s * 4.6, -1.2, z + 3.8), (-1.0 + s * 3.8, -1.2, z + 5.0), 0.08, amarelo, 4)
        bx("ponte_viga", -1.0, -1.2, z + 5.2, 9.8, 0.5, 0.5, amarelo, 0.04)
        bx("ponte_carro", 0.8, -1.2, z + 4.85, 0.9, 0.8, 0.4, P.metal, 0.03)
        barra("ponte_cabo", (0.8, -1.2, z + 4.85), (0.8, -1.2, z + 3.0), 0.03, P.metal, 4)
        coluna("ponte_torre", 0.8, -1.2, z + 2.4, 0.55, 0.55, verde, 12, bevel=0.06, raio2=0.45)
    # ---- caixotes, tambores, ferramentas
    caixotes(P, 5.2, -5.2, z, 2 if t < 3 else 3, 0.6)
    barris(P, -6.0, 0.6, z, 2 if t < 3 else 3, 0.8)
    if t == 1:
        # talha de madeira com motor pendurado
        for s in (-1, 1):
            barra("talha_perna", (3.6 + s * 0.8, -0.8, z), (3.6, -0.8, z + 2.6), 0.08, P.madeira, 6)
        barra("talha_cabo", (3.6, -0.8, z + 2.6), (3.6, -0.8, z + 1.2), 0.025, P.metal, 4)
        bx("talha_motor", 3.6, -0.8, z + 0.7, 0.6, 0.5, 0.5, P.metal, 0.04)
        caixote(P, 5.0, 1.0, z, 0.7)
    if t >= 3:
        poste_luz(P, 2.4, -6.2, z)
    if t >= 5:
        bandeirinhas(P, -6.4, -6.6, 1.2, -6.6, z, alt=2.2, n=6)
        estatua(P, 5.4, 3.4, z, 0.8)
    calcada(P, gx, -7.0, gx, fy - 0.1, z, larg=2.4)
    return juntar("FabricaTanques")


# ================================================================ Gabinete de Guerra
def _antena(P, x, y, z0, alt, luz=True):
    """Mastro de rádio de treliça com estais e luz vermelha no topo."""
    for k in range(3):
        a = k / 3 * math.tau
        barra("antena_perna", (x + math.cos(a) * 0.3, y + math.sin(a) * 0.3, z0), (x, y, z0 + alt), 0.04, P.metal, 4)
    for f in (0.3, 0.6):
        for k in range(3):
            a0, a1 = k / 3 * math.tau, (k + 1) / 3 * math.tau
            h = 0.3 * (1 - f)
            barra("antena_trava", (x + math.cos(a0) * h, y + math.sin(a0) * h, z0 + alt * f),
                  (x + math.cos(a1) * h, y + math.sin(a1) * h, z0 + alt * f), 0.025, P.metal, 4)
    if luz:
        esfera("antena_luz", (x, y, z0 + alt + 0.1), 0.14, mat("luz_vermelha", "#ff3b2f", 0.4, 0.0, 1.5), 8, 5)


def _mesa_mapa(P, papel, x, y, z0):
    bx("mesa_mapa", x, y, z0 + 0.5, 1.6, 1.0, 0.1, P.madeira, 0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx("mesa_pe", x + sx * 0.7, y + sy * 0.4, z0, 0.08, 0.08, 0.5, P.madeira, 0)
    cx("mapa", (x, y, z0 + 0.62), (1.4, 0.85, 0.02), papel, 0)
    for k in range(3):
        esfera("mapa_alfinete", (x - 0.4 + k * 0.35, y + (k % 2) * 0.2 - 0.1, z0 + 0.66), 0.05, P.telhado, 6, 4)


def command(t):
    P = Paleta(t, telhado=["#5f6b3a", "#5a6448", "#2f5a7a", "#2a4f7a", "#24477e"][t - 1],
               parede=["#b98c5a", "#efe1bf", "#a9503a", "#e4d6b4", "#f2e9d3"][t - 1], chao="#c9b994")
    lona = mat("lona", "#7b8450", 0.9)
    papel = mat("papel", "#efe6c8", 0.8)
    z = plato(P)
    if t == 1:
        # barraca de comando grande com toldo e mesa de mapas ao ar livre
        barraca(lona, P, -1.0, 2.6, z, larg=4.0, comp=4.6, alt=2.4, rz=0.0)
        for sx in (-1, 1):
            bx("toldo_pau", -1.0 + sx * 1.6, -0.8, z, 0.08, 0.08, 1.8, P.madeira, 0)
        cx("toldo_lona", (-1.0, -0.2, z + 1.9), (3.6, 1.6, 0.06), lona, 0, rot=(-0.25, 0, 0))
        _mesa_mapa(P, papel, -1.0, -0.6, z)
        _antena(P, 4.6, 4.2, z, 6.0)
        bx("radio", 3.6, 0.8, z, 1.0, 0.6, 0.7, P.metal, 0.04)
        cx("radio_luz", (3.6, 0.49, z + 0.5), (0.5, 0.03, 0.15), P.luz, 0)
        barraca(lona, P, 4.4, -3.4, z, larg=2.0, comp=2.4, alt=1.5, rz=math.pi / 2)
        caixotes(P, -4.8, -3.6, z, 3, 0.6)
        sacos_areia(P.chao, -6.0, -5.6, -2.0, -5.6, z, 2)
        mastro(P, 1.8, -4.8, z, 3.4)
        arvore(P, -5.0, 4.8, z, 1.0)
        return juntar("GabineteGuerra")
    # sobrado / palácio de comando
    bw = [0, 6.0, 7.0, 8.0, 8.6][t - 1]
    bd = [0, 4.4, 4.8, 5.2, 5.6][t - 1]
    bh = [0, 2.6, 4.6, 5.2, 5.8][t - 1]
    andares = 1 if t == 2 else 2
    by = 1.6
    top = corpo(P, -0.6, by, z, bw, bd, bh, andares=andares)
    ha = bh / andares
    for k in range(andares):
        zj = z + ha * k + ha * 0.58
        us = [-0.6 - bw / 2 + (i + 0.5) * bw / 4 for i in range(4)]
        for u in us:
            if k == 0 and abs(u + 0.6) < 1.0:
                continue
            janela(P, "-y", by - bd / 2, u, zj, 0.75, 1.0)
        janelas(P, "+x", -0.6 + bw / 2, by - bd / 2 + 0.4, by + bd / 2 - 0.4, 2, zj, l=0.75, a=1.0)
    porta(P, "-y", by - bd / 2, -0.6, z + 0.05, l=1.3, a=min(2.0, ha * 0.8))
    toldo(P, "-y", by - bd / 2, -0.6, z + min(2.0, ha * 0.8) + 0.55, 2.2, 0.9, 5)
    if t >= 3:
        # sacada com balaustrada no andar de cima, sobre o toldo
        bx("sacada", -0.6, by - bd / 2 - 0.45, z + ha - 0.15, 2.4, 0.9, 0.18, P.remate, 0.03)
        for k in range(7):
            coluna("sacada_balaustre", -1.7 + k * 0.37, by - bd / 2 - 0.82, z + ha + 0.03, 0.05, 0.45,
                   P.ouro if t >= 4 else P.remate, 6, bevel=0)
        cx("sacada_corrimao", (-0.6, by - bd / 2 - 0.82, z + ha + 0.5), (2.4, 0.1, 0.08), P.remate, 0)
    if t <= 3:
        telhado_telhas("telhado", -0.6, by, top - 0.05, bw, bd, bd * 0.4, P, eixo="x")
        roof_top = top + bd * 0.4
    else:
        telhado_piramide("telhado", -0.6, by, top - 0.05, bw, bd, 1.8, P, beiral=0.4)
        roof_top = top + 1.7
    chamine_pedra(P, -0.6 - bw / 2 + 0.8, by + 0.6, top - 0.2, 1.6 + (bd * 0.4 if t <= 3 else 1.0))
    # torre/cúpula de comando com relógio (4+), cúpula dourada e radar (5)
    if t >= 4:
        tx, ty = -0.6, by - 0.2
        corpo(P, tx, ty, top - 0.6, 2.2, 2.2, 2.0)
        disco("relogio", tx, ty - 1.15, top + 0.5, 0.6, 0.1, P.ouro, eixo="y", lados=16)
        disco("relogio_mostrador", tx, ty - 1.2, top + 0.5, 0.48, 0.06, P.remate, eixo="y", lados=16)
        cx("relogio_ponteiro", (tx, ty - 1.25, top + 0.66), (0.06, 0.03, 0.34), P.metal, 0)
        cx("relogio_ponteiro", (tx + 0.12, ty - 1.25, top + 0.5), (0.26, 0.03, 0.06), P.metal, 0)
        if t >= 5:
            cupula("cupula", tx, ty, top + 1.6, 1.05, P, tambor=0.6)
        else:
            telhado_conico("torre_teto", tx, ty, top + 1.6, 1.4, 1.6, P, lados=4)
    _antena(P, 4.6, 4.6, z, [0, 5.5, 7.0, 8.0, 9.0][t - 1])
    if t >= 5:
        # radar parabólico num pedestal
        coluna("radar_pe", 4.8, -1.4, z, 0.35, 1.6, P.metal, 8, bevel=0.02)
        cilindro("radar_prato", (4.8, -1.7, z + 2.3), 1.0, 0.25, P.remate, 16, rot=(RX - 0.6, 0, 0), bevel=0.04, raio2=0.3)
        barra("radar_haste", (4.8, -1.7, z + 2.3), (4.8, -2.4, z + 2.9), 0.04, P.metal, 4)
    # pátio: jipe? mesa de mapas, sacos de areia, mastros
    _mesa_mapa(P, papel, 3.8, -3.6, z) if t <= 3 else None
    for s in (-1, 1):
        sacos_areia(P.chao, -0.6 + s * 2.4 - 1.0, by - bd / 2 - 1.6, -0.6 + s * 2.4 + 1.0, by - bd / 2 - 1.6, z, 2) if t <= 3 else None
    mastro(P, -5.6, -4.6, z, [0, 3.8, 4.6, 5.2, 5.8][t - 1])
    if t >= 3:
        mastro(P, 5.6, -5.0, z, [0, 0, 4.6, 5.2, 5.8][t - 1])
        for s in (-1, 1):
            poste_luz(P, -0.6 + s * 1.6, -6.2, z)
    if t >= 4:
        for s in (-1, 1):
            arbusto(P, -0.6 + s * 3.0, -2.8, z, flores=True)
        caixotes(P, -5.4, 4.4, z, 3, 0.6)
    if t >= 5:
        estatua(P, 3.4, -4.6, z, 0.85)
        bandeirinhas(P, -6.4, -6.6, -2.4, -6.6, z, alt=2.2, n=4)
    calcada(P, -0.6, -7.0, -0.6, by - bd / 2 - 0.2, z, larg=1.6)
    return juntar("GabineteGuerra")


MODELOS = {
    "predio_barracks": lambda: barracks(3),
    "predio_artillery": lambda: artillery(3),
    "predio_tankfactory": lambda: tankfactory(3),
    "predio_command": lambda: command(3),
}
