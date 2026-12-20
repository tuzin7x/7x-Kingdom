# 7x Kingdom — tropas em miniatura estilizada (marchas no mapa, desfile e quartel da cidade).
# tropa_<tipo>_<nível>: inf (infantaria), art (artilharia), tnk (blindados), níveis 1 a 3.
# Frente em -Y (ver base.py), chão em z = 0, 1 unidade = 1 stud. O jogo gira o modelo para olhar +X
# (como as unidades por código em Units.luau) e o ajusta à largura da unidade.
# Estilo: cabeças grandes, formas arredondadas e chanfradas, detalhes dourados nos níveis altos.
# Tudo genérico: sem insígnias nacionais, só uma estrela branca neutra nos blindados.
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import caixa, cilindro, coluna, esfera, juntar, malha, mat  # noqa: E402
from mapa.inimigos import cx, esc, montar  # noqa: E402

UNI = {1: ("#a99464", "#6f6a45"), 2: ("#5f7f3f", "#4a6431"), 3: ("#323a44", "#b3262b")}


def mats(nivel):
    uni, capac = UNI[nivel]
    return {
        "uni": mat("uniforme_%d" % nivel, uni, 0.85),
        "capac": mat("capacete_%d" % nivel, capac, 0.5, 0.25 if nivel < 3 else 0.0),
        "pele": mat("pele", "#f0c29c", 0.6),
        "couro": mat("couro", "#4a3322", 0.7),
        "metal": mat("metal", "#3a3e42", 0.35, 0.7),
        "madeira": mat("madeira", "#7a4c2a", 0.7),
        "ouro": mat("ouro", "#e0b443", 0.25, 1.0),
    }


# ---------------------------------------------------------------- soldado
def soldado(m, boina=False, medalha=False, escala=1.0):
    """Soldado de frente para -Y, na origem. ~2,9 de altura."""
    s = escala
    for sx in (-1, 1):
        cx("bota", (sx * 0.16 * s, -0.04 * s, 0.14 * s), (0.28 * s, 0.5 * s, 0.28 * s), m["couro"], 0.08, seg=2)
        cx("perna", (sx * 0.16 * s, 0, 0.55 * s), (0.27 * s, 0.32 * s, 0.6 * s), m["uni"], 0.06, seg=2)
    cx("tunica", (0, 0, 1.3 * s), (0.86 * s, 0.6 * s, 0.95 * s), m["uni"], 0.16, seg=3)
    cx("cinto", (0, 0, 0.95 * s), (0.9 * s, 0.64 * s, 0.14 * s), m["couro"], 0.04)
    cx("fivela", (0, -0.33 * s, 0.95 * s), (0.16 * s, 0.04 * s, 0.12 * s), m["ouro"], 0.01)
    cx("mochila", (0, 0.45 * s, 1.35 * s), (0.66 * s, 0.36 * s, 0.6 * s), m["couro"], 0.1, seg=2)
    if medalha:
        cx("medalha", (-0.22 * s, -0.31 * s, 1.5 * s), (0.14 * s, 0.04 * s, 0.16 * s), m["ouro"], 0.01)
    # braços: um segura a coronha, o outro o cano
    for sx, ang in ((-1, 0.9), (1, 0.6)):
        cilindro("braco", (sx * 0.48 * s, -0.18 * s, 1.35 * s), 0.13 * s, 0.7 * s, m["uni"], 8,
                 rot=(ang, 0, 0), bevel=0.02)
        esfera("mao", (sx * 0.4 * s, -0.48 * s, 1.18 * s), 0.12 * s, m["pele"], 8, 5)
    # fuzil atravessado à frente do peito, apontando para cima e para a frente
    cx("coronha", (0.05 * s, -0.5 * s, 1.15 * s), (0.12 * s, 0.9 * s, 0.16 * s), m["madeira"], 0.03,
       rot=(0.5, 0, 0.3))
    cilindro("cano", (-0.15 * s, -0.8 * s, 1.55 * s), 0.04 * s, 0.7 * s, m["metal"], 6, rot=(0.5 + math.pi / 2, 0, 0.3),
             bevel=0)
    # cabeça grande e capacete com aba (ou boina com distintivo)
    esfera("cabeca", (0, -0.02 * s, 2.15 * s), 0.42 * s, m["pele"], 14, 9)
    esfera("nariz", (0, -0.42 * s, 2.1 * s), 0.07 * s, m["pele"], 6, 4)
    if boina:
        esc("boina", (0.06 * s, 0.02 * s, 2.5 * s), 0.44 * s, m["capac"], 12, 6, sz=0.38)
        cx("distintivo", (-0.18 * s, -0.36 * s, 2.5 * s), (0.12 * s, 0.03 * s, 0.14 * s), m["ouro"], 0.01)
    else:
        esfera("capacete", (0, -0.02 * s, 2.32 * s), 0.47 * s, m["capac"], 14, 8, meia=True)
        coluna("aba", 0, -0.02 * s, 2.28 * s, 0.6 * s, 0.07 * s, m["capac"], 16, bevel=0.02)


def inf(nivel):
    m = mats(nivel)
    pos = ((0, -0.9), (-1.35, 0.6), (1.35, 0.6))
    for x, y in pos:
        montar(lambda: soldado(m, boina=nivel == 3, medalha=nivel >= 2), x, y)
    if nivel == 3:
        # porta-estandarte: pano azul com franja dourada
        pano = mat("estandarte", "#2f5fa8", 0.8)
        coluna("haste", 1.85, 0.9, 0, 0.05, 4.2, m["madeira"], 6, bevel=0)
        esfera("ponta", (1.85, 0.9, 4.3), 0.13, m["ouro"], 8, 5)
        cx("pano", (1.85, 0.4, 3.6), (0.05, 1.0, 0.75), pano, 0.02)
        cx("franja", (1.85, 0.4, 3.18), (0.06, 1.0, 0.08), m["ouro"], 0.01)
    return juntar("tropa_inf_%d" % nivel)


# ---------------------------------------------------------------- artilharia
def roda(x, y, z, r, larg, pneu, cubo, raios=0):
    cilindro("pneu", (x, y, z), r, larg, pneu, 16, rot=(0, math.pi / 2, 0), bevel=0.05)
    cilindro("cubo", (x, y, z), r * 0.45, larg + 0.06, cubo, 10, rot=(0, math.pi / 2, 0), bevel=0.02)
    for i in range(raios):
        a = i * math.pi / raios
        cx("raio", (x, y, z), (larg * 0.6, r * 1.7, 0.07), cubo, 0, rot=(a, 0, 0))


def art(nivel):
    m = mats(nivel)
    verde = mat("verde_%d" % nivel, ("#66704a", "#5a6a3c", "#55653f")[nivel - 1], 0.55, 0.3)
    escuro = mat("escuro", "#2b2a28", 0.7, 0.2)
    if nivel == 3:
        # caminhão lança-foguetes: cabine arredondada, capô, carroceria e rampa de foguetes
        vermelho = mat("ponta", "#d63a2f", 0.4)
        vidro = mat("vidro", "#1d2a36", 0.1, 0.3)
        cx("chassi", (0, 0.6, 0.85), (2.2, 5.6, 0.45), escuro, 0.06)
        cx("cabine", (0, -1.8, 1.75), (2.2, 1.5, 1.5), verde, 0.22, seg=3)
        cx("capo", (0, -3.0, 1.35), (1.9, 1.2, 0.8), verde, 0.18, seg=3)
        cx("para_brisa", (0, -2.56, 2.15), (1.8, 0.05, 0.5), vidro, 0.02)
        cx("grade", (0, -3.62, 1.3), (1.5, 0.06, 0.55), escuro, 0.02)
        for sx in (-1, 1):
            esfera("farol", (sx * 0.7, -3.62, 1.5), 0.14, m["ouro"], 8, 5)
        rampa = (0, 1.0, 2.2)
        cx("rampa", rampa, (2.1, 4.2, 0.3), verde, 0.06, rot=(0.42, 0, 0))
        for i in range(5):
            x = -0.84 + i * 0.42
            cilindro("foguete", (x, 0.9, 2.45), 0.13, 3.8, metalclaro(), 8, rot=(math.pi / 2 + 0.42, 0, 0), bevel=0)
            esfera("ogiva", (x, -0.85, 1.7), 0.15, vermelho, 8, 5)
        for y in (-2.2, 1.4, 2.6):
            for sx in (-1, 1):
                roda(sx * 1.15, y, 0.58, 0.58, 0.42, escuro, verde)
        return juntar("tropa_art_3")
    k = 1.3 if nivel == 2 else 1.0
    # escudo curvo, berço, cano com recuperador e freio de boca
    cx("escudo", (0, -0.4 * k, 1.25 * k), (2.3 * k, 0.18, 1.3 * k), verde, 0.06)
    cx("escudo_borda", (0, -0.42 * k, 1.92 * k), (2.4 * k, 0.24, 0.14), escuro, 0.03)
    cx("berco", (0, 0.2, 1.0 * k), (0.95 * k, 1.6 * k, 0.72 * k), verde, 0.12, seg=2)
    sobe = 0.5 if nivel == 2 else 0.15
    comp = (4.2 if nivel == 2 else 3.2) * k
    cy, cz = -comp / 2 * math.cos(sobe), 1.3 * k + comp / 2 * math.sin(sobe)
    cilindro("cano", (0, cy, cz), 0.21 * k, comp, m["metal"], 12, rot=(math.pi / 2 - sobe, 0, 0), bevel=0.02, raio2=0.17 * k)
    cilindro("recuperador", (0, -0.5 * k * math.cos(sobe), 1.3 * k + 0.5 * k * math.sin(sobe)), 0.35 * k, 0.6 * k,
             verde, 12, rot=(math.pi / 2 - sobe, 0, 0), bevel=0.04)
    fy, fz = -comp * math.cos(sobe), 1.3 * k + comp * math.sin(sobe)
    cilindro("freio", (0, fy, fz), 0.3 * k, 0.45 * k, escuro, 10, rot=(math.pi / 2 - sobe, 0, 0), bevel=0.04)
    for sx in (-1, 1):
        cx("conteira", (sx * 0.5 * k, 1.7 * k, 0.4), (0.3, 3.0 * k, 0.28), verde, 0.06, rot=(0.08, 0, -sx * 0.25))
        cx("pa", (sx * 0.85 * k, 3.1 * k, 0.25), (0.5, 0.15, 0.5), escuro, 0.03)
        roda(sx * 1.2 * k, 0.1, 0.72 * k, 0.72 * k, 0.4, escuro, verde, raios=3)
    # caixote de munição com tampa e um artilheiro ajoelhado ao lado
    caixote = mat("caixote", "#8a6a3a", 0.8)
    cx("caixote", (1.6 * k, 2.2 * k, 0.28), (0.7, 0.9, 0.55), caixote, 0.05)
    cx("tampa", (1.6 * k, 2.2 * k, 0.58), (0.74, 0.94, 0.08), m["madeira"], 0.02)
    montar(lambda: soldado(m, medalha=nivel == 2), -1.9 * k, 1.0 * k, 0, -0.6)
    return juntar("tropa_art_%d" % nivel)


def metalclaro():
    return mat("metal_claro", "#c9c6b8", 0.35, 0.6)


# ---------------------------------------------------------------- blindados
def tnk(nivel):
    m = mats(nivel)
    k = (0.8, 1.0, 1.2)[nivel - 1]
    blind = mat("blindagem_%d" % nivel, ("#7c7a52", "#5e6e3e", "#5d6e80")[nivel - 1], 0.55, 0.3)
    escuro = mat("esteira", "#2b2a28", 0.8, 0.2)
    rodas = mat("rodas", "#7a7666", 0.45, 0.6)
    branco = mat("estrela", "#f2efe4", 0.6)
    L, W = 4.4 * k, 2.7 * k
    # esteiras arredondadas com rodas, rodas-guia e para-lamas
    for sx in (-1, 1):
        x = sx * 1.42 * k
        cx("esteira", (x, 0, 0.55 * k), (0.72 * k, L, 1.0 * k), escuro, 0.38 * k, seg=4)
        for i in range(4):
            y = (-1.65 + i * 1.1) * k
            cilindro("roda", (x + sx * 0.37 * k, y, 0.52 * k), 0.33 * k, 0.12, rodas, 12, rot=(0, math.pi / 2, 0), bevel=0.03)
            cilindro("cubo", (x + sx * 0.43 * k, y, 0.52 * k), 0.12 * k, 0.08, escuro, 8, rot=(0, math.pi / 2, 0), bevel=0)
        cx("paralama", (x, 0, 1.12 * k), (0.86 * k, L + 0.5 * k, 0.12), blind, 0.04)
        if nivel == 3:
            cx("saia", (x + sx * 0.44 * k, 0, 0.85 * k), (0.1, 3.6 * k, 0.55 * k), blind, 0.03)
    # casco com glacis inclinado
    cx("casco", (0, 0.15 * k, 1.42 * k), (W * 0.78, L * 0.95, 0.7 * k), blind, 0.14, seg=3)
    y0, y1, za, zb = -2.25 * k, -3.0 * k, 1.07 * k, 1.77 * k
    hw = W * 0.39
    malha("glacis", [(-hw, y0, za), (hw, y0, za), (hw, y0, zb), (-hw, y0, zb), (-hw, y1, za), (hw, y1, za)],
          [(0, 1, 2, 3), (4, 5, 1, 0), (5, 4, 3, 2), (0, 3, 4), (1, 5, 2)], blind, bevel=0.06)
    for sx in (-1, 1):
        esfera("farol", (sx * 0.7 * k, -2.75 * k, 1.75 * k), 0.13 * k, m["ouro"] if nivel == 3 else rodas, 8, 5)
    # torre redonda com anel, mantelete, canhão e freio de boca
    tw = (1.9, 2.25, 2.6)[nivel - 1] * k
    tz = 1.77 * k
    coluna("torre", 0, 0.35 * k, tz, tw / 2, 0.85 * k, blind, 18, bevel=0.12, raio2=tw / 2 * 0.88)
    coluna("anel", 0, 0.35 * k, tz + 0.85 * k, tw / 2 * 0.8, 0.22 * k, blind, 18, bevel=0.06)
    cx("mantelete", (0, 0.35 * k - tw / 2 + 0.05, tz + 0.45 * k), (1.0 * k, 0.55 * k, 0.62 * k), blind, 0.14, seg=3)
    comp = (2.2, 3.2, 4.4)[nivel - 1] * k
    gy = 0.35 * k - tw / 2 - comp / 2
    r = (0.17, 0.17, 0.21)[nivel - 1] * k
    cilindro("canhao", (0, gy, tz + 0.45 * k), r, comp, m["metal"], 12, rot=(math.pi / 2, 0, 0), bevel=0.02)
    if nivel >= 2:
        cilindro("freio", (0, gy - comp / 2, tz + 0.45 * k), r * 1.6, 0.4 * k, m["metal"], 10, rot=(math.pi / 2, 0, 0), bevel=0.04)
    # estrela branca neutra nas laterais da torre
    for sx in (-1, 1):
        pts = []
        for i in range(10):
            a = math.pi / 2 + i * math.pi / 5
            rr = 0.3 * k if i % 2 == 0 else 0.12 * k
            pts.append((sx * (tw / 2 * 0.95), 0.35 * k + math.cos(a) * rr, tz + 0.45 * k + math.sin(a) * rr))
        malha("estrela", pts, [tuple(range(10))], branco, bevel=0)
    if nivel == 1:
        for i in range(-1, 2):
            esfera("rebite", (1.06 * k, i * 0.7 * k, 1.5 * k), 0.07, rodas, 6, 4)
    # caixas de carga atrás
    caixote = mat("caixote", "#8a6a3a", 0.8)
    cx("carga", (0, 2.05 * k, 1.95 * k), (1.6 * k, 0.6 * k, 0.45 * k), m["madeira"], 0.05)
    for sx in (-0.5, 0.5):
        cx("galao", (sx * k, 2.15 * k, 2.35 * k), (0.4 * k, 0.25 * k, 0.4 * k), blind, 0.04)
    # comandante saindo da escotilha com capacete de tanquista
    hx, hy = -0.3 * k, 0.85 * k
    top = tz + 1.07 * k
    coluna("escotilha", hx, hy, top, 0.38 * k, 0.1, escuro, 12, bevel=0.02)
    cx("ombros", (hx, hy, top + 0.25 * k), (0.62 * k, 0.5 * k, 0.4 * k), m["uni"], 0.12, seg=2)
    esfera("cabeca_cmd", (hx, hy, top + 0.72 * k), 0.3 * k, m["pele"], 12, 8)
    esfera("gorro", (hx, hy + 0.02, top + 0.8 * k), 0.33 * k, escuro, 12, 7, meia=True)
    if nivel >= 2:
        cx("oculos", (hx, hy - 0.27 * k, top + 0.95 * k), (0.48 * k, 0.12 * k, 0.12 * k), m["ouro"], 0.03)
    if nivel == 3:
        cilindro("antena", (-0.8 * k, 1.4 * k, tz + 1.9 * k), 0.035, 1.8, escuro, 5, bevel=0)
        cx("flamula", (-0.8 * k, 1.75 * k, tz + 2.6 * k), (0.03, 0.6, 0.38), m["ouro"], 0.01)
    return juntar("tropa_tnk_%d" % nivel)


def _fazer(tipo, nivel):
    return lambda: {"inf": inf, "art": art, "tnk": tnk}[tipo](nivel)


# as tropas agora vêm de herois/ (corpo dos comandantes): soldados.py (tropa_inf_N), blindados.py (tropa_tnk_N)
# e artilharia.py (tropa_art_N). Este arquivo fica como referência do estilo antigo, sem modelos exportados.
MODELOS = {}
