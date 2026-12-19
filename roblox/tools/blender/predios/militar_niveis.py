# 7x Kingdom — prédios militares por faixa de nível: o jogo procura predio_<tipo>_<faixa> e cai no
# predio_<tipo> genérico (militar.py) se não achar. Aqui ficam a versão do começo (faixa 1, níveis 1–4) e a
# do fim (faixa 5, nível 20+) de cada um; a versão genérica continua valendo para as faixas do meio.
# Mesmo lote do genérico: 14 × 14 studs (o posto de defesa é a peça de muralha de 8 × 17).
# Frente em -Y (ver base.py). Sem textos, bandeiras, insígnias ou símbolos nacionais.
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(AQUI))
sys.path.insert(0, AQUI)
from base import (aplicar, bloco, caixa, cilindro, coluna, esfera, juntar, malha, mat, telhado)  # noqa: E402
from economia import cerca, prisma, tubo  # noqa: E402
from militar import (anel_sacos, arame, caixote, canhao_campanha, cx, janela, jipe, montar, sacos,  # noqa: E402
                     tambor, toro)
from qg_niveis import barra, mastro_trelica, telhado_placas  # noqa: E402

RX = math.pi / 2  # gira um cilindro para deitar o eixo em Y (rot=(RX, 0, 0)) ou em X (rot=(0, RX, 0))


# ---------------------------------------------------------------- ajudantes deste arquivo
def montar_r(func, x, y, z=0.0, rz=0.0, rx=0.0):
    """Como montar(), mas também inclina em X (rx > 0 levanta a frente, -Y): veículo subindo rampa."""
    antes = set(bpy.context.scene.objects)
    func()
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(rx, 4, "X")
    for o in list(bpy.context.scene.objects):
        if o not in antes:
            o.matrix_world = M @ o.matrix_world


def prisma_x(nome, perfil, x0, x1, m, pos=(0, 0, 0), bevel=0.04):
    """Extruda um perfil convexo (lista de pontos (y, z)) de x0 a x1 (o prisma() do economia.py, deitado em X)."""
    n = len(perfil)
    vs = [(x0, py, pz) for py, pz in perfil] + [(x1, py, pz) for py, pz in perfil]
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


def roda(nome, x, y, z, r, larg, m, lados=10, bevel=0.0):
    """Roda com o eixo em X."""
    return cilindro(nome, (x, y, z), r, larg, m, lados, rot=(0, RX, 0), bevel=bevel)


def barraca(lona, pau, escuro, larg=2.4, comp=3.2, alt=1.9, parede=0.35, corda=0.6):
    """Barraca de lona na origem: cumeeira ao longo de Y, boca aberta para -Y, paredinhas baixas,
    mastros, cordas esticadas e estacas."""
    w = larg / 2
    prisma("barraca", [(-w, 0), (w, 0), (w, parede), (0, alt), (-w, parede)], -comp / 2, comp / 2, lona, bevel=0.03)
    yb = -comp / 2 - 0.02
    malha("barraca_boca", [(-w * 0.42, yb, 0.0), (w * 0.42, yb, 0.0), (0, yb, alt * 0.8)], [(0, 1, 2)], escuro, bevel=0)
    for s in (-1, 1):
        tubo("barraca_aba", (s * w * 0.5, yb - 0.06, 0.06), (s * 0.08, yb - 0.06, alt * 0.84), 0.07, lona, 6)
    # costura da cumeeira, mastros e cordas
    cx("barraca_cumeeira", (0, 0, alt + 0.02), (0.12, comp + 0.04, 0.08), pau, 0)
    for sy in (-1, 1):
        yy = sy * (comp / 2 + 0.06)
        coluna("barraca_mastro", 0, yy, 0, 0.05, alt + 0.22, pau, 6, bevel=0)
        p = (0, sy * (comp / 2 + corda + 0.15), 0.04)
        barra("barraca_corda", (0, yy, alt + 0.12), p, 0.015, pau, 4)
        cx("barraca_estaca", p, (0.08, 0.08, 0.18), pau, 0)
    for sx in (-1, 1):
        for f in (-0.32, 0.32):
            p1 = (sx * (w + corda), f * comp, 0.04)
            barra("barraca_corda", (sx * w, f * comp, parede), p1, 0.015, pau, 4)
            cx("barraca_estaca", p1, (0.08, 0.08, 0.18), pau, 0)


def boneco(madeira, palha):
    """Boneco de treino de baioneta: poste, saco de palha com cinta, cabeça e braços de pau."""
    cx("boneco_base", (0, 0, 0.05), (0.7, 0.7, 0.1), madeira, 0.02)
    coluna("boneco_pe", 0, 0, 0.1, 0.06, 0.9, madeira, 6, bevel=0)
    coluna("boneco_corpo", 0, 0, 0.75, 0.24, 0.75, palha, 8, bevel=0.03, raio2=0.19)
    coluna("boneco_cinta", 0, 0, 1.08, 0.24, 0.07, madeira, 8, bevel=0)
    esfera("boneco_cabeca", (0, 0, 1.68), 0.17, palha, 8, 5)
    cx("boneco_braco", (0, 0, 1.3), (1.0, 0.1, 0.1), madeira, 0)


def caminhao(verde, escuro, lona, vidro, s=1.0):
    """Caminhão de tropa na origem, de frente para -Y: cabine com capô, carroceria e lona arqueada."""
    cx("chassi", (0, 0.2 * s, 0.62 * s), (1.4 * s, 4.4 * s, 0.24 * s), escuro, 0.03)
    cx("capo", (0, -1.55 * s, 1.0 * s), (1.25 * s, 1.0 * s, 0.6 * s), verde, 0.08, seg=2)
    cx("cabine", (0, -0.62 * s, 1.3 * s), (1.6 * s, 1.0 * s, 1.15 * s), verde, 0.08, seg=2)
    cx("cabine_teto", (0, -0.62 * s, 1.92 * s), (1.65 * s, 1.05 * s, 0.1 * s), lona, 0.03)
    cx("para_brisa", (0, -1.14 * s, 1.5 * s), (1.35 * s, 0.05 * s, 0.42 * s), vidro, 0)
    for sx in (-1, 1):
        cx("vidro_lado", (sx * 0.81 * s, -0.6 * s, 1.52 * s), (0.04 * s, 0.6 * s, 0.38 * s), vidro, 0)
        cx("paralama", (sx * 0.72 * s, -1.55 * s, 0.86 * s), (0.42 * s, 1.1 * s, 0.1 * s), verde, 0.03)
        cilindro("farol", (sx * 0.45 * s, -2.07 * s, 1.08 * s), 0.11 * s, 0.08 * s, vidro, 8, rot=(RX, 0, 0), bevel=0)
    cx("grade", (0, -2.06 * s, 0.98 * s), (0.95 * s, 0.06 * s, 0.48 * s), escuro, 0.02)
    cx("parachoque", (0, -2.15 * s, 0.6 * s), (1.6 * s, 0.14 * s, 0.14 * s), escuro, 0.02)
    # carroceria com tábuas laterais e lona arqueada por cima
    cx("carroceria", (0, 1.15 * s, 0.95 * s), (1.75 * s, 2.9 * s, 0.42 * s), verde, 0.05)
    perfil = [(-0.86, 0), (0.86, 0), (0.86, 0.62), (0.6, 0.98), (0, 1.1), (-0.6, 0.98), (-0.86, 0.62)]
    prisma("lona", [(px * s, pz * s) for px, pz in perfil], -1.4 * s, 1.4 * s, lona, pos=(0, 1.15 * s, 1.14 * s),
           bevel=0.03)
    for k in range(3):
        cx("lona_arco", (0, (0.25 + k * 0.9) * s, 1.75 * s), (1.78 * s, 0.08 * s, 0.08 * s), verde, 0)
    for y in (-1.5, 0.75, 1.75):
        for sx in (-1, 1):
            roda("pneu", sx * 0.74 * s, y * s, 0.42 * s, 0.42 * s, 0.32 * s, escuro, 12, bevel=0.03)


def tanque_leve(verde, escuro, metal, s=1.0):
    """Tanque leve dos primeiros tempos na origem, de frente para -Y: casco alto, esteiras de lagarta altas
    nas laterais, torrinha octogonal com canhão curto e a cauda de apoio atrás."""
    cx("casco", (0, 0.1 * s, 0.95 * s), (1.1 * s, 2.6 * s, 0.85 * s), verde, 0.06)
    cx("frente", (0, -1.25 * s, 0.85 * s), (1.0 * s, 0.5 * s, 0.7 * s), verde, 0.05, rot=(math.radians(-30), 0, 0))
    cx("motor", (0, 1.0 * s, 1.42 * s), (0.9 * s, 0.9 * s, 0.14 * s), verde, 0.03)
    for sx in (-1, 1):
        # lagarta: placa arredondada + sapatas escuras
        prisma_x("lagarta", [(-1.6 * s, 0.55 * s), (-1.25 * s, 0.05 * s), (1.35 * s, 0.05 * s), (1.6 * s, 0.4 * s),
                             (1.45 * s, 1.0 * s), (-1.4 * s, 1.15 * s)], sx * 0.56 * s, sx * 0.92 * s, escuro,
                 bevel=0.06)
        cx("lagarta_chapa", (sx * 0.95 * s, -0.05 * s, 0.68 * s), (0.08 * s, 2.5 * s, 0.6 * s), verde, 0.03)
        for k in range(4):
            roda("roda", sx * 0.96 * s, (-0.9 + k * 0.62) * s, 0.42 * s, 0.17 * s, 0.06 * s, metal, 8)
        roda("polia", sx * 0.75 * s, -1.3 * s, 0.7 * s, 0.28 * s, 0.36 * s, metal, 10)
    coluna("torre", 0, -0.25 * s, 1.37 * s, 0.52 * s, 0.62 * s, verde, 8, bevel=0.04, raio2=0.46 * s)
    coluna("torre_cupula", 0, -0.25 * s, 1.99 * s, 0.32 * s, 0.22 * s, verde, 8, bevel=0.03, raio2=0.2 * s)
    cilindro("cano", (0, -1.05 * s, 1.68 * s), 0.08 * s, 1.0 * s, metal, 8, rot=(RX, 0, 0), bevel=0)
    cx("mantelete", (0, -0.72 * s, 1.68 * s), (0.3 * s, 0.2 * s, 0.3 * s), verde, 0.03)
    # cauda de apoio (para atravessar trincheiras)
    for sx in (-1, 1):
        barra("cauda", (sx * 0.35 * s, 1.35 * s, 0.9 * s), (sx * 0.35 * s, 2.15 * s, 0.25 * s), 0.05 * s, escuro, 5)
    cx("cauda_trave", (0, 2.15 * s, 0.25 * s), (0.8 * s, 0.1 * s, 0.1 * s), escuro, 0)


def tanque_pesado(verde, escuro, metal, s=1.0, com_torre=True):
    """Tanque pesado na origem, de frente para -Y: casco largo de glacis inclinado, saias laterais, torre de
    chapas e canhão longo com freio de boca. com_torre=False deixa só o anel (tanque na linha de montagem)."""
    prisma_x("casco", [(-2.55 * s, 0.55 * s), (-2.75 * s, 0.95 * s), (-1.9 * s, 1.45 * s), (2.35 * s, 1.45 * s),
                       (2.5 * s, 0.6 * s)], -1.0 * s, 1.0 * s, verde, bevel=0.06)
    for sx in (-1, 1):
        cx("esteira", (sx * 1.28 * s, -0.1 * s, 0.48 * s), (0.62 * s, 5.2 * s, 0.9 * s), escuro, 0.28, seg=2)
        cx("saia", (sx * 1.62 * s, -0.1 * s, 0.92 * s), (0.08 * s, 4.4 * s, 0.6 * s), verde, 0.03)
        cx("paralama", (sx * 1.3 * s, -0.1 * s, 1.24 * s), (0.72 * s, 5.0 * s, 0.08 * s), verde, 0.02)
        for y in (-2.45, 2.25):
            roda("polia", sx * 1.3 * s, y * s, 0.5 * s, 0.3 * s, 0.66 * s, metal, 10)
        for k in range(4):
            roda("roda", sx * 1.3 * s, (-1.5 + k * 1.0) * s, 0.36 * s, 0.3 * s, 0.66 * s, metal, 8)
        cx("caixa_lado", (sx * 1.3 * s, 1.5 * s, 1.42 * s), (0.5 * s, 1.1 * s, 0.32 * s), verde, 0.04)
        cx("escape", (sx * 0.6 * s, 2.45 * s, 1.2 * s), (0.25 * s, 0.2 * s, 0.4 * s), escuro, 0.03)
    for k in range(3):
        cx("elo_reserva", ((k - 1) * 0.5 * s, -2.32 * s, 1.08 * s), (0.42 * s, 0.1 * s, 0.24 * s), escuro, 0.02,
           rot=(math.radians(-50), 0, 0))
    cilindro("anel_torre", (0, 0.1 * s, 1.5 * s), 0.95 * s, 0.1 * s, escuro, 12, bevel=0)
    if not com_torre:
        return
    torre_pesada(verde, escuro, metal, s, (0, 0.1 * s, 1.55 * s))


def torre_pesada(verde, escuro, metal, s=1.0, pos=(0, 0, 0)):
    """Torre do tanque pesado (separada para poder ficar pendurada no guindaste)."""
    x, y, z = pos
    prisma_x("torre", [(-1.15 * s, 0), (1.25 * s, 0), (1.3 * s, 0.7 * s), (-0.85 * s, 0.8 * s)], x - 0.95 * s,
             x + 0.95 * s, verde, pos=(0, y, z), bevel=0.06)
    cx("torre_cesto", (x, y + 1.45 * s, z + 0.4 * s), (1.5 * s, 0.4 * s, 0.5 * s), verde, 0.03)
    cx("mantelete", (x, y - 1.25 * s, z + 0.4 * s), (0.8 * s, 0.3 * s, 0.55 * s), verde, 0.05)
    cilindro("cano", (x, y - 3.0 * s, z + 0.42 * s), 0.13 * s, 3.4 * s, metal, 10, rot=(RX, 0, 0), bevel=0)
    cilindro("freio_boca", (x, y - 4.75 * s, z + 0.42 * s), 0.2 * s, 0.4 * s, metal, 10, rot=(RX, 0, 0), bevel=0)
    coluna("cupula", x + 0.45 * s, y + 0.3 * s, z + 0.75 * s, 0.28 * s, 0.25 * s, escuro, 10, bevel=0.02)
    cx("escotilha", (x - 0.4 * s, y + 0.4 * s, z + 0.8 * s), (0.5 * s, 0.5 * s, 0.08 * s), escuro, 0.02)


def holofote(metal, luz, s=1.0, elev=0.3):
    """Holofote numa forquilha na origem, apontado para -Y e um pouco para cima, com a lente acesa."""
    coluna("holofote_pe", 0, 0, 0, 0.14 * s, 0.35 * s, metal, 8, bevel=0)
    cx("holofote_garfo_base", (0, 0, 0.37 * s), (0.95 * s, 0.14 * s, 0.07 * s), metal, 0)
    for sx in (-1, 1):
        cx("holofote_garfo", (sx * 0.45 * s, 0, 0.6 * s), (0.07 * s, 0.14 * s, 0.5 * s), metal, 0)
    rot = (RX - elev, 0, 0)
    d = (0, -math.cos(elev), math.sin(elev))
    c = (0, 0, 0.75 * s)
    cilindro("holofote_corpo", c, 0.38 * s, 0.7 * s, metal, 12, rot=rot, bevel=0.02)
    cilindro("holofote_lente", (c[0], c[1] + d[1] * 0.36 * s, c[2] + d[2] * 0.36 * s), 0.32 * s, 0.04 * s, luz, 12,
             rot=rot, bevel=0)
    cilindro("holofote_tampa", (c[0], c[1] - d[1] * 0.4 * s, c[2] - d[2] * 0.4 * s), 0.22 * s, 0.14 * s, metal, 8,
             rot=rot, bevel=0)


def granada_grande(x, y, z, m, ponta, comp=1.1, r=0.22, eixo="x"):
    """Projétil de artilharia pesada deitado (corpo de latão e ogiva)."""
    if eixo == "x":
        cilindro("granada_corpo", (x - comp * 0.15, y, z), r, comp * 0.7, m, 10, rot=(0, RX, 0), bevel=0)
        cilindro("granada_ogiva", (x + comp * 0.35, y, z), r, comp * 0.3, ponta, 10, rot=(0, RX, 0), bevel=0, raio2=r * 0.25)
    else:
        cilindro("granada_corpo", (x, y + comp * 0.15, z), r, comp * 0.7, m, 10, rot=(RX, 0, 0), bevel=0)
        cilindro("granada_ogiva", (x, y - comp * 0.35, z), r, comp * 0.3, ponta, 10, rot=(RX, 0, 0), bevel=0, raio2=r * 0.25)


def granada_pe(x, y, z0, m, ponta, alt=1.0, r=0.2):
    """Projétil grande em pé."""
    coluna("granada_corpo", x, y, z0, r, alt * 0.7, m, 10, bevel=0)
    coluna("granada_ogiva", x, y, z0 + alt * 0.7, r, alt * 0.3, ponta, 10, bevel=0, raio2=r * 0.2)


def rede_camuflagem(nome, x, y, z, larg, prof, m, alt=0.5):
    """Rede de camuflagem esticada (lona caída nas bordas) em cima de postes."""
    w, p = larg / 2, prof / 2
    malha(nome, [(-w, -p, -alt), (w, -p, -alt), (w, p, -alt), (-w, p, -alt), (-w * 0.55, -p * 0.5, 0),
                 (w * 0.55, -p * 0.5, 0), (w * 0.55, p * 0.5, 0), (-w * 0.55, p * 0.5, 0)],
          [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], m, pos=(x, y, z), bevel=0)


def lampiao(x, y, z0, madeira, metal, vidro, alt=2.4):
    """Poste de madeira com lampião pendurado num braço."""
    cx("lampiao_poste", (x, y, z0 + alt / 2), (0.14, 0.14, alt), madeira, 0.02)
    cx("lampiao_braco", (x, y - 0.3, z0 + alt - 0.1), (0.08, 0.7, 0.08), madeira, 0)
    cx("lampiao", (x, y - 0.55, z0 + alt - 0.45), (0.22, 0.22, 0.3), vidro, 0.02)
    coluna("lampiao_teto", x, y - 0.55, z0 + alt - 0.3, 0.17, 0.12, metal, 4, bevel=0, raio2=0.02)


def escada_mao(x, y, z0, alt, m, eixo="y", n=-1):
    """Escada de mão encostada numa parede: eixo='y' encosta numa face de normal n·Y."""
    incl = 0.18
    for s in (-1, 1):
        if eixo == "y":
            barra("escada", (x + s * 0.28, y + n * (alt * incl), z0), (x + s * 0.28, y, z0 + alt), 0.04, m, 4)
        else:
            barra("escada", (x + n * (alt * incl), y + s * 0.28, z0), (x, y + s * 0.28, z0 + alt), 0.04, m, 4)
    for i in range(int(alt / 0.45)):
        f = (i + 0.7) / (alt / 0.45)
        if eixo == "y":
            cx("degrau", (x, y + n * alt * incl * (1 - f), z0 + alt * f), (0.6, 0.05, 0.05), m, 0)
        else:
            cx("degrau", (x + n * alt * incl * (1 - f), y, z0 + alt * f), (0.05, 0.6, 0.05), m, 0)


def mastro_vazio(x, y, z0, alt, pedra, metal, ponta):
    """Mastro sem bandeira com base de dois degraus (nada de símbolos)."""
    bloco("mastro_base", x, y, z0, 1.2, 1.2, 0.3, pedra, 0.05)
    bloco("mastro_base2", x, y, z0 + 0.3, 0.7, 0.7, 0.25, ponta, 0.04)
    coluna("mastro", x, y, z0 + 0.55, 0.09, alt, metal, 8, bevel=0)
    esfera("mastro_ponta", (x, y, z0 + 0.6 + alt), 0.2, ponta, 10, 6)
    caixa("mastro_verga", (x, y, z0 + alt - 0.2), (1.2, 0.07, 0.07), metal, 0)


# ================================================================ quartel (infantaria)
def predio_barracks_1():
    """Faixa 1: acampamento de barracas de lona, cabana de toras, bonecos de treino e cerca de madeira."""
    terra = mat("terra", "#a88d62", 1.0)
    lona = mat("lona", "#7a7a4c", 0.9)
    madeira = mat("madeira", "#6b4a2a", 0.8)
    tabua = mat("tabua", "#a47a48", 0.8)
    palha = mat("palha", "#d6b765", 1.0)
    pedra = mat("pedra", "#8f8a7c", 0.9)
    saco = mat("saco", "#c2b088", 1.0)
    escuro = mat("escuro", "#2c3238", 0.5, 0.2)

    bloco("base", 0, 0, 0, 14, 14, 0.3, terra, 0.1)
    z0 = 0.3
    # trilha batida do portão até a cabana
    bloco("trilha", 0, -2.6, z0, 1.6, 8.2, 0.03, saco, 0.0)

    # cabana de toras no fundo à esquerda, cumeeira ao longo de X
    hx, hy, hw, hd, hh = -3.3, 4.4, 6.0, 3.6, 2.3
    bloco("alicerce", hx, hy, z0, hw + 0.5, hd + 0.5, 0.25, pedra, 0.05)
    zb = z0 + 0.25
    bloco("miolo", hx, hy, zb, hw - 0.2, hd - 0.2, hh, madeira, 0.02)
    n = 6
    passo = hh / n
    for i in range(n):
        z = zb + passo * (i + 0.5)
        for sy in (-1, 1):
            cilindro("tora", (hx, hy + sy * (hd / 2 - 0.12), z), 0.2, hw + 0.5, madeira, 8, rot=(0, RX, 0), bevel=0)
        for sx in (-1, 1):
            cilindro("tora", (hx + sx * (hw / 2 - 0.12), hy, z + passo * 0.25), 0.2, hd + 0.5, madeira, 8,
                     rot=(RX, 0, 0), bevel=0)
    zt = zb + hh
    telhado_placas("telhado", hx, hy, zt, hw + 0.2, hd + 0.2, 1.5, tabua, madeira, beiral=0.35, esp=0.2, eixo="x")
    # porta com alpendre e janelas de venezianas abertas
    fy = hy - hd / 2 - 0.25
    cx("porta", (hx + 0.6, fy - 0.02, zb + 0.95), (1.0, 0.12, 1.9), tabua, 0.03)
    cx("porta_batente", (hx + 0.6, fy + 0.02, zb + 1.02), (1.3, 0.1, 2.1), madeira, 0.02)
    for k in range(3):
        cx("porta_tabua", (hx + 0.6, fy - 0.1, zb + 0.4 + k * 0.6), (0.9, 0.05, 0.1), madeira, 0)
    for x in (hx - 1.7, hx + 2.3):
        cx("janela_vao", (x, fy, zb + 1.35), (0.8, 0.1, 0.7), escuro, 0)
        cx("janela_moldura", (x, fy + 0.02, zb + 1.35), (1.0, 0.08, 0.9), tabua, 0.02)
        for s in (-1, 1):
            cx("veneziana", (x + s * 0.68, fy - 0.12, zb + 1.35), (0.42, 0.06, 0.8), tabua, 0.02, rot=(0, 0, s * 0.5))
    # alpendre: dois esteios e uma água de tábuas
    for sx in (-1, 1):
        cx("esteio", (hx + 0.6 + sx * 1.0, fy - 1.15, zb + 1.0), (0.16, 0.16, 2.0), madeira, 0.02)
    cx("alpendre", (hx + 0.6, fy - 0.6, zb + 2.12), (2.5, 1.5, 0.12), tabua, 0.03, rot=(math.radians(12), 0, 0))
    bloco("degrau", hx + 0.6, fy - 0.5, z0, 1.6, 0.8, 0.22, madeira, 0.03)
    cx("banco", (hx - 0.9, fy - 0.4, zb + 0.35), (1.3, 0.4, 0.1), tabua, 0.02)
    for sx in (-1, 1):
        cx("banco_pe", (hx - 0.9 + sx * 0.5, fy - 0.4, zb + 0.15), (0.1, 0.35, 0.3), madeira, 0)
    # chaminé de pedra na ponta esquerda
    for k in range(5):
        cx("chamine", (hx - hw / 2 - 0.3, hy + 0.5, zb + 0.4 + k * 0.85), (0.8 - k * 0.05, 0.8 - k * 0.05, 0.8),
           pedra, 0.08)
    cx("chamine", (hx - hw / 2 - 0.3, hy + 0.5, zt + 1.55), (0.55, 0.55, 0.6), pedra, 0.06)

    # barracas: duas no fundo à direita (boca para -Y) e duas à esquerda viradas para o pátio (+X)
    for x in (1.6, 4.7):
        montar(lambda: barraca(lona, madeira, escuro, 2.4, 3.2, 1.9, corda=0.5), x, 4.5, z0)
    for y in (-0.4, -3.9):
        montar(lambda: barraca(lona, madeira, escuro, 2.4, 2.8, 1.8, corda=0.4), -4.9, y, z0, RX)
    # sacos de dormir/mochilas na frente das barracas
    for x in (1.6, 4.7):
        cx("mochila", (x - 0.8, 2.4, z0 + 0.2), (0.4, 0.3, 0.4), saco, 0.08)
        cilindro("colchonete", (x + 0.7, 2.5, z0 + 0.12), 0.12, 0.8, lona, 8, rot=(0, RX, 0), bevel=0)

    # fogueira com pedras, lenha e toras de banco em volta
    fx, fy_ = -1.9, -1.7
    for k in range(8):
        a = k / 8 * math.tau
        cx("pedra_fogo", (fx + math.cos(a) * 0.55, fy_ + math.sin(a) * 0.55, z0 + 0.1), (0.3, 0.26, 0.2), pedra, 0.06,
           rot=(0, 0, a))
    for a in (0.3, 1.4, 2.5):
        cilindro("lenha", (fx, fy_, z0 + 0.12), 0.07, 0.8, madeira, 6, rot=(RX, 0, a), bevel=0)
    for sx in (-1, 1):
        cx("tripe_fogo", (fx + sx * 0.4, fy_, z0 + 0.6), (0.05, 0.05, 1.2), escuro, 0, rot=(0, sx * 0.3, 0))
    coluna("panela", fx, fy_, z0 + 0.5, 0.22, 0.3, escuro, 8, bevel=0.02)
    for a, r in ((-0.3, 1.4), (1.9, 1.35)):
        cilindro("tora_banco", (fx + math.cos(a) * r, fy_ + math.sin(a) * r, z0 + 0.2), 0.2, 1.4, madeira, 8,
                 rot=(RX, 0, a + RX), bevel=0)

    # campo de treino: bonecos de baioneta, muro de toras para saltar e pórtico de cordas
    for x in (1.5, 2.9, 4.3):
        montar(lambda: boneco(madeira, palha), x, -0.4, z0)
    for k in range(3):
        cilindro("muro_tora", (1.6, -3.3, z0 + 0.2 + k * 0.36), 0.19, 2.6, madeira, 8, rot=(0, RX, 0), bevel=0)
    for sx in (-1, 1):
        cx("muro_estaca", (1.6 + sx * 1.15, -3.55, z0 + 0.6), (0.14, 0.14, 1.2), madeira, 0)
        cx("muro_estaca", (1.6 + sx * 1.15, -3.05, z0 + 0.6), (0.14, 0.14, 1.2), madeira, 0)
    px_, py_ = 5.0, -3.4
    for sx in (-1, 1):
        for sy in (-1, 1):
            barra("portico_perna", (px_ + sx * 1.3, py_ + sy * 0.6, z0), (px_ + sx * 1.3, py_, z0 + 3.2), 0.09, madeira, 6)
    cilindro("portico_trave", (px_, py_, z0 + 3.2), 0.11, 2.9, madeira, 8, rot=(0, RX, 0), bevel=0)
    for k, x in enumerate((px_ - 0.7, px_, px_ + 0.7)):
        coluna("corda", x, py_, z0 + 0.5 + k * 0.3, 0.035, 2.7 - k * 0.3, palha, 5, bevel=0)
    # alvo de palha encostado num cavalete
    cx("alvo_pe", (5.6, -0.6, z0 + 0.6), (0.12, 0.12, 1.2), madeira, 0)
    cilindro("alvo", (5.6, -0.68, z0 + 1.15), 0.45, 0.14, palha, 12, rot=(RX, 0, 0), bevel=0.02)
    cilindro("alvo_centro", (5.6, -0.77, z0 + 1.15), 0.15, 0.04, escuro, 10, rot=(RX, 0, 0), bevel=0)

    # cavalete de fuzis na frente da cabana
    rx_, ry_ = -0.6, 1.4
    for sx in (-1, 1):
        cx("cavalete_pe", (rx_ + sx * 0.7, ry_, z0 + 0.5), (0.1, 0.4, 1.0), madeira, 0)
    cx("cavalete_trave", (rx_, ry_, z0 + 0.95), (1.6, 0.1, 0.1), madeira, 0)
    cx("cavalete_base", (rx_, ry_, z0 + 0.1), (1.6, 0.5, 0.08), madeira, 0)
    for k in range(5):
        cx("fuzil", (rx_ - 0.56 + k * 0.28, ry_ - 0.08, z0 + 0.62), (0.07, 0.07, 1.05), escuro, 0, rot=(0.18, 0, 0))
    # caixotes, sacos e barril d'água
    caixote(0.5, 2.0, z0, 0.9, tabua, madeira, rz=0.2)
    caixote(0.6, 2.05, z0 + 0.6, 0.7, tabua, madeira, rz=-0.1)
    tambor(-0.2, 2.4, z0, madeira, escuro)
    for k in range(3):
        cx("saco_mant", (-6.0 + k * 0.5, 1.6, z0 + 0.2), (0.45, 0.4, 0.4), saco, 0.12)
    lampiao(-1.4, 1.2, z0, madeira, escuro, palha)

    # cerca de varas em volta com portão de toras na frente
    cerca("cerca", -6.75, -6.75, -1.2, -6.75, z0, madeira, passo=1.4, alt=0.9)
    cerca("cerca", 1.2, -6.75, 6.75, -6.75, z0, madeira, passo=1.4, alt=0.9)
    cerca("cerca", 6.75, -6.75, 6.75, 6.75, z0, madeira, passo=1.6, alt=0.9)
    cerca("cerca", -6.75, -6.75, -6.75, 6.75, z0, madeira, passo=1.6, alt=0.9)
    cerca("cerca", -6.75, 6.75, 6.75, 6.75, z0, madeira, passo=1.6, alt=0.9)
    for sx in (-1, 1):
        cilindro("portao_tora", (sx * 1.2, -6.75, z0 + 1.35), 0.17, 2.7, madeira, 8, bevel=0)
    cilindro("portao_trave", (0, -6.75, z0 + 2.6), 0.15, 3.0, madeira, 8, rot=(0, RX, 0), bevel=0)
    lampiao(1.45, -6.0, z0, madeira, escuro, palha, alt=2.5)
    sacos(-1.4, -6.1, -3.2, -6.1, z0, saco, camadas=2)
    return juntar("predio_barracks_1")


def predio_barracks_5():
    """Faixa 5: grande quartel de tijolo em U (dois andares), pórtico central com torreta, pátio de formatura,
    torre de vigia de alvenaria, caminhões de tropa e muro com cancela."""
    pedra = mat("pedra", "#8f8a7c", 0.9)
    patio = mat("patio", "#b3aa94", 1.0)
    tijolo = mat("tijolo", "#a2593b", 0.85)
    creme = mat("creme", "#ebe1c6", 0.7)
    telha = mat("telha", "#56653f", 0.7)
    escuro = mat("escuro", "#2c3238", 0.35, 0.3)
    oliva = mat("oliva", "#5a6b3c", 0.7)
    saco = mat("saco", "#b9a77a", 1.0)

    bloco("base", 0, 0, 0, 14, 14, 0.35, pedra, 0.1)
    z0 = 0.35
    bloco("patio", 1.7, -1.8, z0, 9.9, 9.6, 0.05, patio, 0.0)
    # linhas de formatura pintadas
    for x in (-2.5, 2.3):
        bloco("faixa", x, -3.2, z0 + 0.05, 0.14, 5.0, 0.02, creme, 0)
    for y in (-5.7, -0.7):
        bloco("faixa", -0.1, y, z0 + 0.05, 4.94, 0.14, 0.02, creme, 0)
    for i in range(4):
        for j in range(3):
            bloco("marca", -1.7 + i * 1.07, -4.8 + j * 1.3, z0 + 0.05, 0.3, 0.3, 0.02, creme, 0)

    h1, h2 = 2.7, 2.5

    def corpo(cx_, cy_, w, d, eixo_teto):
        """Bloco de dois andares: alicerce de pedra, tijolo, cintas creme e telhado de placas."""
        bloco("alicerce", cx_, cy_, z0, w + 0.3, d + 0.3, 0.45, pedra, 0.06)
        bloco("parede", cx_, cy_, z0 + 0.45, w, d, h1 + h2, tijolo, 0.06)
        bloco("cinta", cx_, cy_, z0 + 0.45 + h1 - 0.1, w + 0.15, d + 0.15, 0.25, creme, 0.04)
        bloco("cornija", cx_, cy_, z0 + 0.45 + h1 + h2 - 0.25, w + 0.25, d + 0.25, 0.3, creme, 0.04)
        zt_ = z0 + 0.45 + h1 + h2 + 0.05
        if eixo_teto == "x":
            telhado_placas("telhado", cx_, cy_, zt_, w, d, 1.7, telha, tijolo, beiral=0.35, esp=0.2, eixo="x")
        else:
            telhado_placas("telhado", cx_, cy_, zt_, d, w, 1.6, telha, tijolo, beiral=0.35, esp=0.2, eixo="y")
        return zt_

    # bloco do fundo (alojamento principal), cumeeira ao longo de X
    bx_, by_, bw, bd = 0.0, 4.75, 13.2, 3.6
    zt = corpo(bx_, by_, bw, bd, "x")
    fy = by_ - bd / 2
    zj1, zj2 = z0 + 0.45 + 1.35, z0 + 0.45 + h1 + 1.2
    for x in (-5.7, -4.4, -3.1, 2.4, 3.7, 5.0, 6.1):
        if x < -4.0:
            continue  # escondidas pela ala esquerda
        janela(x, fy, zj1, 0.75, 1.1, escuro, creme, travessa=False)
        janela(x, fy, zj2, 0.75, 1.1, escuro, creme, travessa=False)
    for x in (-3.1, -1.8, 1.9):
        janela(x, fy, zj2, 0.75, 1.1, escuro, creme, travessa=False)
    janela(-3.1, fy, zj1, 0.75, 1.1, escuro, creme, travessa=False)
    for y in (by_ - 0.8, by_ + 0.8):
        janela(y, bx_ + bw / 2, zj1, 0.75, 1.1, escuro, creme, eixo="y", n=1, travessa=False)
        janela(y, bx_ + bw / 2, zj2, 0.75, 1.1, escuro, creme, eixo="y", n=1, travessa=False)
    # mansardas na água da frente e chaminés
    for x in (-3.4, 3.2, 5.4):
        bloco("mansarda", x, fy + 0.75, zt + 0.1, 0.9, 0.9, 0.95, creme, 0.04)
        caixa("mansarda_vidro", (x, fy + 0.28, zt + 0.62), (0.5, 0.06, 0.5), escuro, 0)
        telhado("mansarda_teto", x, fy + 0.7, zt + 1.05, 1.1, 1.1, 0.45, telha, beiral=0.05)
    for x in (-5.2, 4.3):
        bloco("chamine", x, by_ + 0.9, zt + 0.5, 0.6, 0.6, 1.9, tijolo, 0.04)
        bloco("chamine_topo", x, by_ + 0.9, zt + 2.4, 0.75, 0.75, 0.18, creme, 0.03)

    # pavilhão central saliente, três andares, frontão e torreta
    pw, pd = 3.6, bd + 1.2
    py = by_ - 0.6
    ph = h1 + h2 + 1.5
    bloco("pav_alicerce", bx_, py, z0, pw + 0.3, pd + 0.3, 0.45, pedra, 0.06)
    bloco("pav", bx_, py, z0 + 0.45, pw, pd, ph, creme, 0.06)
    for sx in (-1, 1):
        bloco("pav_cunhal", bx_ + sx * (pw / 2 - 0.15), py - pd / 2 - 0.05, z0 + 0.45, 0.4, 0.2, ph, tijolo, 0.03)
    zp = z0 + 0.45 + ph
    bloco("pav_cornija", bx_, py, zp - 0.25, pw + 0.3, pd + 0.3, 0.3, creme, 0.04)
    telhado_placas("pav_teto", bx_, py, zp + 0.05, pd, pw, 1.4, telha, creme, beiral=0.3, esp=0.2, eixo="y")
    pfy = py - pd / 2
    cilindro("oculo", (bx_, pfy - 0.3, zp + 0.55), 0.3, 0.1, escuro, 12, rot=(RX, 0, 0), bevel=0)
    cilindro("oculo_aro", (bx_, pfy - 0.27, zp + 0.55), 0.42, 0.08, tijolo, 12, rot=(RX, 0, 0), bevel=0)
    # porta, colunas e sacada
    caixa("porta", (bx_, pfy - 0.06, z0 + 0.45 + 1.1), (1.4, 0.14, 2.2), escuro, 0.03)
    caixa("porta_moldura", (bx_, pfy - 0.03, z0 + 0.45 + 1.2), (1.8, 0.1, 2.45), tijolo, 0.03)
    for sx in (-1, 1):
        coluna("coluna", bx_ + sx * 1.3, pfy - 1.0, z0 + 0.45, 0.16, 2.6, creme, 10, bevel=0)
    bloco("sacada", bx_, pfy - 0.55, z0 + 3.05, 3.2, 1.2, 0.25, creme, 0.05)
    for k in range(9):
        coluna("balaustre", bx_ - 1.4 + k * 0.35, pfy - 1.08, z0 + 3.3, 0.05, 0.5, creme, 5, bevel=0)
    cx("corrimao", (bx_, pfy - 1.08, z0 + 3.82), (3.0, 0.12, 0.08), creme, 0)
    janela(bx_, pfy, zj2 + 0.3, 1.0, 1.4, escuro, tijolo)
    janela(bx_, pfy, zp - 1.0, 0.8, 0.8, escuro, tijolo, travessa=False)
    for i in range(3):
        bloco("degrau", bx_, pfy - 1.2 - i * 0.35, z0, 3.2 + i * 0.3, 0.55, 0.45 - i * 0.14, pedra, 0.03)
    # torreta no alto do pavilhão (relógio sem números = só um sino aberto)
    tz = zp + 1.0
    bloco("torreta", bx_, py + 0.4, tz, 1.2, 1.2, 1.3, creme, 0.04)
    for sx in (-1, 1):
        caixa("torreta_vao", (bx_ + sx * 0.0, py + 0.4 - 0.6 * sx, tz + 0.75), (0.5, 0.08, 0.7), escuro, 0)
    caixa("torreta_vao", (bx_ + 0.6, py + 0.4, tz + 0.75), (0.08, 0.5, 0.7), escuro, 0)
    bloco("torreta_cornija", bx_, py + 0.4, tz + 1.3, 1.45, 1.45, 0.15, tijolo, 0.03)
    coluna("torreta_teto", bx_, py + 0.4, tz + 1.45, 1.05, 1.2, telha, 4, bevel=0.02, raio2=0.04)
    o = bpy.context.object
    o.rotation_euler = (0, 0, math.pi / 4)
    coluna("torreta_ponta", bx_, py + 0.4, tz + 2.6, 0.04, 0.7, escuro, 5, bevel=0)

    # ala esquerda, oitão para a frente, janelas voltadas para o pátio (+X)
    wx, wy, ww, wd = -4.95, -0.4, 3.3, 6.4
    corpo(wx, wy, ww, wd, "y")
    for y in (-2.6, -1.0, 0.6, 2.0):
        janela(y, wx + ww / 2, zj1, 0.7, 1.05, escuro, creme, eixo="y", n=1, travessa=False)
        janela(y, wx + ww / 2, zj2, 0.7, 1.05, escuro, creme, eixo="y", n=1, travessa=False)
    wfy = wy - wd / 2
    caixa("porta", (wx, wfy - 0.06, z0 + 0.45 + 1.0), (1.2, 0.14, 2.0), escuro, 0.03)
    caixa("porta_moldura", (wx, wfy - 0.03, z0 + 0.45 + 1.08), (1.55, 0.1, 2.25), creme, 0.03)
    bloco("degrau", wx, wfy - 0.45, z0, 1.9, 0.8, 0.3, pedra, 0.04)
    janela(wx, wfy, zj2, 0.75, 1.1, escuro, creme)
    cilindro("oculo", (wx, wfy - 0.08, zt + 0.6), 0.28, 0.12, escuro, 12, rot=(RX, 0, 0), bevel=0)
    cilindro("oculo_aro", (wx, wfy - 0.05, zt + 0.6), 0.38, 0.08, creme, 12, rot=(RX, 0, 0), bevel=0)

    # torre de vigia de alvenaria no canto da frente à esquerda, com guarita fechada e holofote
    vx, vy = -5.45, -5.45
    bloco("torre_base", vx, vy, z0, 2.0, 2.0, 0.5, pedra, 0.06)
    bloco("torre", vx, vy, z0 + 0.5, 1.6, 1.6, 6.2, tijolo, 0.05)
    for h in (2.4, 4.6):
        bloco("torre_cinta", vx, vy, z0 + h, 1.75, 1.75, 0.18, creme, 0.03)
    caixa("torre_porta", (vx, vy - 0.82, z0 + 1.4), (0.75, 0.1, 1.5), escuro, 0.02)
    caixa("seteira", (vx + 0.82, vy, z0 + 3.5), (0.1, 0.25, 0.7), escuro, 0)
    caixa("seteira", (vx, vy - 0.82, z0 + 3.5), (0.25, 0.1, 0.7), escuro, 0)
    zg = z0 + 6.7
    bloco("guarita_piso", vx, vy, zg, 2.7, 2.7, 0.25, creme, 0.05)
    for k in range(4):
        a = k * RX
        cx("misula", (vx + math.cos(a) * 0.95, vy + math.sin(a) * 0.95, zg - 0.3), (0.3, 0.3, 0.5), creme, 0.03)
    bloco("guarita_peitoril", vx, vy, zg + 0.25, 2.5, 2.5, 0.75, tijolo, 0.04)
    bloco("guarita_vidro", vx, vy, zg + 1.0, 2.3, 2.3, 0.8, escuro, 0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bloco("guarita_pilar", vx + sx * 1.12, vy + sy * 1.12, zg + 1.0, 0.25, 0.25, 0.8, creme, 0.02)
    bloco("guarita_teto", vx, vy, zg + 1.8, 3.0, 3.0, 0.22, creme, 0.05)
    coluna("guarita_teto2", vx, vy, zg + 2.02, 1.4, 0.55, telha, 4, bevel=0.02, raio2=0.5)
    bpy.context.object.rotation_euler = (0, 0, math.pi / 4)
    montar(lambda: holofote(escuro, creme, 0.8, elev=0.2), vx + 0.3, vy - 0.3, zg + 2.57, -0.5)

    # mastro sem bandeira no pátio e palanque de revista
    mastro_vazio(-0.1, -1.9, z0 + 0.05, 8.2, pedra, escuro, creme)
    bloco("palanque", -0.1, 1.6, z0, 2.6, 1.2, 0.5, pedra, 0.05)
    bloco("palanque_topo", -0.1, 1.6, z0 + 0.5, 2.8, 1.35, 0.12, creme, 0.03)

    # dois caminhões de tropa estacionados à direita
    for x in (3.6, 5.6):
        montar(lambda: caminhao(oliva, escuro, saco, escuro, 1.0), x, 0.35, z0 + 0.05)
    tambor(6.2, -2.5, z0 + 0.05, oliva, escuro)
    tambor(6.25, -3.15, z0 + 0.05, oliva, escuro)
    caixote(5.5, -2.8, z0 + 0.05, 0.8, oliva, escuro, rz=0.2)

    # muro da frente com cancela e guarita, muro lateral direito
    gy = -6.5
    for xa, xb in ((-4.4, 0.6), (3.8, 6.8)):
        bloco("muro", (xa + xb) / 2, gy, z0, xb - xa, 0.45, 0.9, tijolo, 0.05)
        bloco("muro_topo", (xa + xb) / 2, gy, z0 + 0.9, xb - xa + 0.1, 0.55, 0.12, creme, 0.03)
    bloco("muro", 6.6, -1.9, z0, 0.45, 9.4, 0.9, tijolo, 0.05)
    bloco("muro_topo", 6.6, -1.9, z0 + 0.9, 0.55, 9.5, 0.12, creme, 0.03)
    for x in (0.6, 3.8):
        bloco("pilar_portao", x, gy, z0, 0.8, 0.8, 2.2, tijolo, 0.05)
        bloco("pilar_capitel", x, gy, z0 + 2.2, 0.95, 0.95, 0.18, creme, 0.03)
        coluna("pilar_luz", x, gy, z0 + 2.38, 0.18, 0.3, escuro, 8, bevel=0)
        esfera("pilar_globo", (x, gy, z0 + 2.85), 0.22, creme, 10, 6)
    # cancela listrada
    bloco("cancela_pe", 1.25, gy - 0.1, z0, 0.35, 0.35, 0.95, escuro, 0.03)
    for k in range(6):
        cx("cancela", (1.45 + k * 0.38, gy - 0.1, z0 + 0.95), (0.38, 0.1, 0.12), tijolo if k % 2 else creme, 0)
    bloco("guarita", 4.85, -5.7, z0, 1.3, 1.3, 2.1, oliva, 0.05)
    telhado("guarita_teto", 4.85, -5.7, z0 + 2.1, 1.6, 1.6, 0.5, telha, beiral=0.05)
    janela(4.85, -5.7 - 0.65, z0 + 1.4, 0.6, 0.5, escuro, creme, travessa=False)
    # ninho de sacos de areia ao lado do portão
    anel_sacos(-1.2, -5.4, 1.0, z0 + 0.05, saco, camadas=2, abertura=math.pi / 2)
    cx("tripe", (-1.2, -5.4, z0 + 0.6), (0.1, 0.1, 0.5), escuro, 0)
    cilindro("metralhadora", (-1.2, -5.8, z0 + 0.9), 0.07, 1.1, escuro, 8, rot=(math.radians(80), 0, 0), bevel=0)
    # postes de luz do pátio
    for x, y in ((-2.8, -6.0), (2.9, -2.0)):
        coluna("poste", x, y, z0, 0.07, 3.2, escuro, 6, bevel=0)
        caixa("poste_braco", (x, y - 0.25, z0 + 3.2), (0.06, 0.55, 0.06), escuro, 0)
        coluna("luminaria", x, y - 0.5, z0 + 2.95, 0.22, 0.25, escuro, 8, bevel=0, raio2=0.08)
    return juntar("predio_barracks_5")


# ================================================================ base de artilharia
def predio_artillery_1():
    """Faixa 1: uma peça de campanha num ninho de sacos de areia, abrigo de toras, armão de munição e
    caixotes sob rede de camuflagem."""
    terra = mat("terra", "#a88d62", 1.0)
    saco = mat("saco", "#b9a77a", 1.0)
    saco2 = mat("saco2", "#a3926a", 1.0)
    verde = mat("verde", "#56603e", 0.6, 0.2)
    escuro = mat("escuro", "#2c2e2a", 0.45, 0.5)
    madeira = mat("madeira", "#7a5230", 0.8)
    latao = mat("latao", "#d4a73a", 0.35, 0.8)
    rede = mat("rede", "#6b7448", 0.9)

    bloco("base", 0, 0, 0, 14, 14, 0.3, terra, 0.1)
    z0 = 0.3

    # ninho principal: estrado de tábuas e anel de sacos com a passagem para o fundo
    gx, gy = 0.4, -1.4
    coluna("estrado", gx, gy, z0, 3.0, 0.1, madeira, 16, bevel=0.02)
    for k in range(7):
        cx("tabua", (gx, gy - 2.4 + k * 0.8, z0 + 0.11), (5.2 - abs(k - 3) * 0.9, 0.06, 0.02), saco2, 0)
    anel_sacos(gx, gy, 3.05, z0, saco, saco2, camadas=3, abertura=math.pi / 2, comp=0.95)
    montar(lambda: canhao_campanha(verde, escuro, 1.25, elev=22), gx, gy - 0.1, z0 + 0.1, 0.12)
    # munição pronta dentro do ninho
    caixote(gx + 1.7, gy + 1.0, z0 + 0.1, 0.8, madeira, verde, rz=0.5)
    caixote(gx - 1.9, gy + 0.6, z0 + 0.1, 0.8, madeira, verde, rz=-0.4)
    for i in range(3):
        coluna("granada", gx - 1.6 + i * 0.3, gy + 1.5, z0 + 0.1, 0.12, 0.6, latao, 8, bevel=0, raio2=0.07)
    for i in range(4):
        cilindro("estojo", (gx + 1.2 + i * 0.12, gy - 1.6, z0 + 0.18), 0.08, 0.45, latao, 8,
                 rot=(RX, 0, 0.8 + i * 0.6), bevel=0)

    # trincheira rasa de tábuas ligando o ninho ao abrigo, com sacos dos dois lados
    for k in range(6):
        cx("passarela", (gx - 0.6 - k * 0.55, gy + 3.1 + k * 0.35, z0 + 0.06), (0.9, 0.35, 0.06), madeira, 0.02,
           rot=(0, 0, -0.55))
    sacos(gx - 0.1, gy + 3.5, gx - 2.7, gy + 5.2, z0, saco2, saco, camadas=1)
    sacos(gx - 1.2, gy + 2.7, gx - 3.7, gy + 4.2, z0, saco2, saco, camadas=1)

    # abrigo de toras semienterrado no fundo à esquerda
    ax, ay = -4.6, 4.4
    malha("abrigo_monte", [(-2.2, -1.6, 0), (2.2, -1.6, 0), (2.2, 1.9, 0), (-2.2, 1.9, 0), (-1.5, -1.0, 1.3),
                           (1.5, -1.0, 1.3), (1.5, 1.3, 1.3), (-1.5, 1.3, 1.3)],
          [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], terra, pos=(ax, ay, z0), bevel=0.08)
    for k in range(7):
        cilindro("tora_teto", (ax - 1.5 + k * 0.5, ay - 0.3, z0 + 1.42), 0.18, 3.0, madeira, 8, rot=(RX, 0, 0), bevel=0)
    for sx in (-1, 1):
        cx("abrigo_esteio", (ax + sx * 0.75, ay - 1.65, z0 + 0.65), (0.22, 0.22, 1.3), madeira, 0.03)
    cilindro("abrigo_verga", (ax, ay - 1.65, z0 + 1.38), 0.16, 2.2, madeira, 8, rot=(0, RX, 0), bevel=0)
    cx("abrigo_porta", (ax, ay - 1.62, z0 + 0.62), (1.3, 0.1, 1.25), escuro, 0)
    sacos(ax - 2.2, ay - 1.9, ax - 1.0, ay - 1.9, z0, saco, saco2, camadas=3)
    sacos(ax + 1.0, ay - 1.9, ax + 2.2, ay - 1.9, z0, saco, saco2, camadas=3)
    coluna("chamine_abrigo", ax + 1.0, ay + 0.6, z0 + 1.4, 0.08, 0.8, escuro, 6, bevel=0)

    # armão de munição (carreta de duas rodas com cofre e lança) no fundo à direita
    lx, ly = 4.6, 4.6

    def armao():
        cx("armao_cofre", (0, 0, 1.0), (1.6, 1.0, 0.75), verde, 0.06, seg=2)
        cx("armao_tampa", (0, 0, 1.42), (1.7, 1.1, 0.1), verde, 0.03)
        for sx in (-1, 1):
            roda("armao_roda", sx * 0.98, 0, 0.62, 0.62, 0.14, madeira, 14, bevel=0.02)
            roda("armao_cubo", sx * 1.08, 0, 0.62, 0.15, 0.12, escuro, 8)
        cx("armao_eixo", (0, 0, 0.62), (1.9, 0.14, 0.14), escuro, 0)
        barra("armao_lanca", (0, -0.5, 0.75), (0, -2.6, 0.25), 0.06, madeira, 6)
        cx("armao_balancim", (0, -2.55, 0.28), (1.0, 0.08, 0.08), madeira, 0)
    montar(armao, lx, ly, z0, math.radians(-70))

    # depósito à direita: caixotes empilhados e granadas sob a rede de camuflagem
    dx_, dy_ = 4.9, 0.0
    for (x, y, z, rz) in ((-0.7, -0.6, 0, 0.0), (0.4, -0.6, 0, 0.05), (-0.15, -0.6, 0.6, 0.1), (-0.5, 0.6, 0, -0.1),
                          (0.6, 0.6, 0, 0.0)):
        caixote(dx_ + x, dy_ + y, z0 + z, 1.0, madeira, verde, rz=rz)
    cx("estrado", (dx_ + 0.2, dy_ + 1.75, z0 + 0.04), (1.3, 1.0, 0.08), madeira, 0.02)
    for i in range(3):
        for j in range(2 - (i == 2)):
            cilindro("granada", (dx_ + 0.2, dy_ + 1.45 + i * 0.3 - 0.0, z0 + 0.2 + j * 0.27), 0.13, 0.9, latao, 8,
                     rot=(0, RX, 0), bevel=0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            coluna("poste_rede", dx_ + sx * 1.6, dy_ + sy * 1.6, z0, 0.06, 2.3, madeira, 6, bevel=0)
    rede_camuflagem("rede", dx_, dy_, z0 + 2.4, 3.8, 3.9, rede, alt=0.55)
    for k in range(6):
        a = k / 6 * math.tau + 0.4
        cx("rede_tufo", (dx_ + math.cos(a) * 0.9, dy_ + math.sin(a) * 0.9, z0 + 2.38), (0.6, 0.5, 0.12), verde, 0.04,
           rot=(0, 0, a))

    # posto de observação à frente esquerda: luneta num tripé atrás de sacos
    ox, oy = -4.6, -4.4
    anel_sacos(ox, oy, 1.1, z0, saco, saco2, camadas=2, abertura=math.pi / 2)
    for k in range(3):
        a = k / 3 * math.tau + 0.5
        barra("tripe", (ox + math.cos(a) * 0.4, oy + math.sin(a) * 0.4, z0), (ox, oy, z0 + 1.1), 0.03, escuro, 4)
    cilindro("luneta", (ox, oy - 0.2, z0 + 1.2), 0.08, 0.9, escuro, 8, rot=(math.radians(80), 0, 0), bevel=0)
    # ninho de morteiro na frente à direita, crateras e moitas
    mx_, my_ = 4.6, -4.7
    anel_sacos(mx_, my_, 1.25, z0, saco2, saco, camadas=2, abertura=math.pi / 2)
    cx("morteiro_placa", (mx_, my_ + 0.2, z0 + 0.05), (0.7, 0.7, 0.1), escuro, 0.02)
    cilindro("morteiro", (mx_, my_ - 0.1, z0 + 0.6), 0.1, 1.1, verde, 10, rot=(math.radians(-35), 0, 0), bevel=0)
    for sx in (-1, 1):
        barra("morteiro_bipe", (mx_, my_ - 0.35, z0 + 0.8), (mx_ + sx * 0.35, my_ - 0.6, z0), 0.03, escuro, 4)
    for k in range(4):
        coluna("granada_m", mx_ + 0.6, my_ + 0.4 - k * 0.2, z0, 0.07, 0.38, latao, 6, bevel=0, raio2=0.03)
    for (kx, ky, r) in ((-2.8, -5.6, 0.75), (1.4, -4.9, 0.55), (-5.8, 2.6, 0.6)):
        toro("cratera", (kx, ky, z0 + 0.02), r, 0.16, saco2, lados=10)
        coluna("cratera_fundo", kx, ky, z0, r * 0.8, 0.03, escuro, 10, bevel=0)
    for (bx_, by_, r) in ((-6.2, -6.2, 0.55), (6.2, -6.3, 0.45), (-6.3, -2.4, 0.5), (6.1, 6.1, 0.5), (-1.6, 6.3, 0.5)):
        esfera("moita", (bx_, by_, z0), r, rede, 8, 6, meia=True)
        esfera("moita", (bx_ + r * 0.6, by_ + 0.1, z0), r * 0.7, rede, 8, 6, meia=True)
    # balizas de alcance e arame na frente
    for x in (-2.6, 3.4):
        coluna("baliza", x, -6.4, z0, 0.08, 1.1, madeira, 6, bevel=0)
        coluna("baliza_ponta", x, -6.4, z0 + 1.1, 0.1, 0.25, latao, 6, bevel=0)
    arame(-1.6, -6.45, 2.4, -6.45, z0, madeira, escuro)
    tambor(-6.0, 0.6, z0, verde, escuro)
    tambor(-5.4, 0.2, z0, verde, escuro)
    caixote(-6.0, -0.6, z0, 0.8, madeira, verde, rz=0.3)
    return juntar("predio_artillery_1")


def predio_artillery_5():
    """Faixa 5: bateria fortificada de concreto com um canhão ferroviário pesado nos trilhos (via ao longo de X,
    cano apontado para -X), casamata com antiaérea, paiol abobadado, pilhas de projéteis e torre de direção
    de tiro."""
    concreto = mat("concreto", "#8a877a", 0.9)
    concreto2 = mat("concreto2", "#6e6b61", 0.9)
    cascalho = mat("cascalho", "#b3a98f", 1.0)
    verde = mat("verde", "#56603e", 0.6, 0.2)
    escuro = mat("escuro", "#2c2e2a", 0.45, 0.5)
    latao = mat("latao", "#d4a73a", 0.35, 0.8)
    madeira = mat("madeira", "#7a5230", 0.8)
    metal = mat("metal", "#8d9094", 0.35, 0.8)

    bloco("base", 0, 0, 0, 14, 14, 0.4, concreto, 0.1)
    z0 = 0.4
    bloco("cascalho", 0, 0, z0, 13.4, 13.4, 0.04, cascalho, 0.0)

    # via férrea ao longo de X: lastro, dormentes e trilhos
    ty = -0.7
    bloco("lastro", 0, ty, z0, 14.0, 2.9, 0.14, concreto2, 0.04)
    for k in range(18):
        bloco("dormente", -6.6 + k * 0.78, ty, z0 + 0.14, 0.3, 2.3, 0.12, madeira, 0.02)
    zr = z0 + 0.26
    for sy in (-1, 1):
        bloco("trilho", 0, ty + sy * 0.72, zr, 14.0, 0.12, 0.14, metal, 0.0)
    zr += 0.14

    # canhão ferroviário (montado ao longo de Y e girado): dois truques de três eixos, viga-mestra com
    # passadiços, sapatas estabilizadoras, berço e cano longo elevado
    def canhao_ferroviario():
        for py in (-2.7, 3.5):
            cx("truque", (0, py, 0.72), (1.9, 2.6, 0.45), escuro, 0.05)
            for k in (-0.85, 0, 0.85):
                for sx in (-1, 1):
                    roda("roda_trem", sx * 0.72, py + k, 0.38, 0.38, 0.14, metal, 12)
                cx("caixa_eixo", (0, py + k, 0.4), (1.7, 0.18, 0.18), escuro, 0)
            cx("pino_truque", (0, py, 1.05), (0.8, 0.8, 0.2), escuro, 0.03)
        prisma_x("viga_mestra", [(-4.4, 1.15), (-4.0, 1.75), (-3.2, 2.5), (4.4, 2.5), (5.0, 1.75), (4.6, 1.15)],
                 -1.15, 1.15, verde, bevel=0.06)
        for sx in (-1, 1):
            cx("viga_faixa", (sx * 1.17, 0.3, 1.85), (0.05, 7.6, 0.12), escuro, 0)
            cx("passadico", (sx * 1.35, 0.3, 2.45), (0.5, 8.4, 0.08), escuro, 0.02)
            for k in range(8):
                coluna("guarda_poste", sx * 1.55, -3.4 + k * 1.05, 2.49, 0.03, 0.6, escuro, 4, bevel=0)
            cx("guarda_corpo", (sx * 1.55, 0.3, 3.08), (0.05, 7.6, 0.05), escuro, 0)
            for py in (-1.4, 2.4):
                barra("estabilizador", (sx * 1.1, py, 1.4), (sx * 2.4, py, -0.25), 0.1, verde, 6)
                cx("sapata", (sx * 2.45, py, -0.28), (0.7, 0.7, 0.1), escuro, 0.02)
        cz, cy = 3.5, 1.4
        for sx in (-1, 1):
            prisma_x("munhoeira", [(-1.5, 2.5), (1.7, 2.5), (0.6, 4.0), (-0.5, 4.0)], sx * 0.7, sx * 1.05, verde,
                     bevel=0.04)
        el = math.radians(24)
        d = (0, -math.cos(el), math.sin(el))
        rot = (RX - el, 0, 0)

        def p(t, up=0.0):
            return (0, cy + d[1] * t - up * math.sin(el) * 0, cz + d[2] * t + up)
        cilindro("berco", p(0.6), 0.62, 3.8, verde, 12, rot=rot, bevel=0.04)
        cilindro("jaqueta", p(3.2), 0.48, 1.8, escuro, 12, rot=rot, bevel=0.02)
        cilindro("cano", p(6.6), 0.4, 5.4, escuro, 12, rot=rot, bevel=0, raio2=0.28)
        cilindro("boca", p(9.35), 0.34, 0.3, escuro, 12, rot=rot, bevel=0.02)
        for up in (0.62, -0.62):
            cilindro("recuperador", p(1.0, up), 0.16, 2.8, verde, 8, rot=rot, bevel=0)
        cilindro("culatra", p(-1.55), 0.55, 0.7, escuro, 12, rot=rot, bevel=0.03)
        roda("munhao", 0, cy, cz, 0.3, 2.2, metal, 10)
        # guindaste de munição na traseira e projétil na bandeja
        coluna("guindaste_mun", 0.7, 4.3, 2.5, 0.09, 2.0, escuro, 6, bevel=0)
        barra("guindaste_braco", (0.7, 4.3, 4.4), (0.2, 3.0, 4.0), 0.06, escuro, 5)
        coluna("guindaste_cabo", 0.2, 3.0, 3.25, 0.02, 0.75, escuro, 4, bevel=0)
        granada_grande(0.0, 3.0, 3.1, latao, escuro, comp=1.2, r=0.22, eixo="y")
        cx("bandeja", (0, 3.4, 2.75), (0.6, 1.4, 0.08), escuro, 0.02)
        # escada de acesso ao passadiço
        for k in range(5):
            cx("degrau_trem", (-1.55, 4.6 - k * 0.0, 0.5 + k * 0.42), (0.5, 0.3, 0.06), escuro, 0)
    montar(canhao_ferroviario, 0.9, ty, zr, -RX)

    # muretas de concreto dos dois lados da via (o fosso do canhão)
    for y in (ty - 3.05, ty + 3.15):
        prisma_x("mureta", [(-0.55, 0), (0.55, 0), (0.35, 1.1), (-0.35, 1.1)], -6.4, 2.2, concreto, pos=(0, y, z0),
                 bevel=0.08)
        for k in range(4):
            cx("mureta_marca", (-5.6 + k * 2.4, y, z0 + 1.11), (0.25, 0.5, 0.04), concreto2, 0)

    # casamata da frente à direita, com antiaérea dupla no teto
    cbx, cby = 4.5, -5.2
    bloco("casamata", cbx, cby, z0, 4.0, 2.6, 1.9, concreto, 0.25)
    bloco("casamata_laje", cbx, cby, z0 + 1.9, 4.5, 3.1, 0.5, concreto2, 0.18)
    caixa("seteira", (cbx, cby - 1.32, z0 + 1.25), (2.6, 0.1, 0.32), escuro, 0.02)
    caixa("seteira", (cbx + 2.02, cby, z0 + 1.25), (0.1, 1.4, 0.32), escuro, 0.02)
    caixa("aba", (cbx, cby - 1.5, z0 + 1.52), (3.0, 0.35, 0.12), concreto2, 0.03)
    caixa("porta_casamata", (cbx - 2.02, cby + 0.3, z0 + 0.8), (0.1, 0.9, 1.5), metal, 0.02)
    za = z0 + 2.4
    coluna("aa_anel", cbx, cby, za, 1.15, 0.4, concreto, 14, bevel=0.05)
    coluna("aa_base", cbx, cby, za, 0.5, 0.6, verde, 10, bevel=0.03)
    cx("aa_berco", (cbx, cby, za + 0.8), (0.9, 0.7, 0.4), verde, 0.04)
    for sx in (-1, 1):
        cilindro("aa_cano", (cbx + sx * 0.25, cby - 0.75, za + 1.25), 0.06, 1.7, escuro, 8,
                 rot=(math.radians(40), 0, 0), bevel=0)
        cx("aa_escudo", (cbx + sx * 0.5, cby - 0.35, za + 0.95), (0.08, 0.5, 0.5), verde, 0.02)

    # paiol abobadado no fundo à direita, porta blindada virada para a via
    px_, py_ = 4.6, 5.0
    bloco("paiol_base", px_, py_, z0, 3.8, 3.6, 0.9, concreto, 0.08)
    cilindro("paiol_abobada", (px_, py_, z0 + 0.9), 1.9, 3.6, concreto, 14, rot=(RX, 0, 0), bevel=0.04)
    cilindro("paiol_testa", (px_, py_ - 1.8, z0 + 0.9), 2.05, 0.3, concreto2, 14, rot=(RX, 0, 0), bevel=0.04)
    caixa("paiol_porta", (px_, py_ - 1.98, z0 + 1.0), (1.6, 0.1, 1.9), metal, 0.03)
    for k in range(4):
        caixa("paiol_porta_reforco", (px_, py_ - 2.05, z0 + 0.3 + k * 0.48), (1.6, 0.06, 0.08), escuro, 0)
    coluna("respiro", px_ + 0.9, py_ + 0.6, z0 + 2.4, 0.14, 0.6, metal, 8, bevel=0)
    coluna("respiro_chapeu", px_ + 0.9, py_ + 0.6, z0 + 3.0, 0.26, 0.12, metal, 8, bevel=0, raio2=0.1)
    # vagonete com projéteis num trilho estreito na frente do paiol
    for sy in (-1, 1):
        bloco("trilho_vag", 1.6, 2.75 + sy * 0.3, z0 + 0.04, 4.6, 0.08, 0.06, metal, 0)
    for k in range(7):
        bloco("dormente_vag", -0.4 + k * 0.7, 2.75, z0 + 0.04, 0.18, 0.9, 0.04, madeira, 0)
    cx("vagonete", (2.2, 2.75, z0 + 0.45), (1.3, 0.85, 0.25), escuro, 0.03)
    for sy in (-1, 1):
        for sx in (-1, 1):
            cilindro("vag_roda", (2.2 + sx * 0.4, 2.75 + sy * 0.33, z0 + 0.22), 0.16, 0.06, metal, 8, rot=(RX, 0, 0),
                     bevel=0)
    for k in range(3):
        granada_grande(2.2, 2.5 + k * 0.25, z0 + 0.72, latao, escuro, comp=1.1, r=0.11)

    # pilhas de projéteis pesados em estrados, no fundo entre a torre e o paiol
    for sx_ in (-2.6, -0.4):
        cx("estrado", (sx_, 4.9, z0 + 0.06), (1.6, 1.5, 0.12), madeira, 0.02)
        for c in range(3):
            for i in range(4 - c):
                granada_grande(sx_, 4.42 + c * 0.16 + i * 0.32, z0 + 0.34 + c * 0.27, latao, escuro, comp=1.3, r=0.15)
    for k in range(5):
        granada_pe(-3.2 + k * 0.48, 6.3, z0, latao, escuro, alt=1.0, r=0.17)

    # torre de direção de tiro no fundo à esquerda, com telêmetro largo e antena
    fx, fy = -5.4, 4.8
    bloco("torre_dt", fx, fy, z0, 2.2, 2.4, 4.6, concreto, 0.18)
    bloco("torre_dt_cab", fx, fy, z0 + 4.6, 2.6, 2.8, 1.1, concreto2, 0.12)
    caixa("visor", (fx, fy - 1.42, z0 + 5.15), (2.1, 0.1, 0.3), escuro, 0)
    caixa("visor", (fx + 1.32, fy, z0 + 5.15), (0.1, 2.2, 0.3), escuro, 0)
    bloco("torre_dt_laje", fx, fy, z0 + 5.7, 2.9, 3.1, 0.3, concreto, 0.08)
    cilindro("telemetro", (fx, fy - 0.2, z0 + 6.3), 0.13, 2.8, verde, 10, rot=(0, RX, 0), bevel=0.01)
    for sx in (-1, 1):
        cilindro("telemetro_ponta", (fx + sx * 1.42, fy - 0.2, z0 + 6.3), 0.18, 0.2, escuro, 10, rot=(0, RX, 0), bevel=0)
    cx("telemetro_pe", (fx, fy - 0.2, z0 + 6.1), (0.4, 0.4, 0.4), escuro, 0.02)
    coluna("antena", fx - 0.9, fy + 1.0, z0 + 6.0, 0.03, 2.6, metal, 4, bevel=0)
    caixa("porta_dt", (fx + 0.5, fy - 1.22, z0 + 0.85), (0.9, 0.1, 1.6), metal, 0.02)
    escada_mao(fx + 1.12, fy - 0.2, z0, 4.6, metal, eixo="x", n=1)
    # caixotes, projéteis em pé e sacos na frente à esquerda
    for (x, y, z, rz) in ((-5.9, -4.9, 0, 0.1), (-5.0, -5.0, 0, -0.1), (-5.5, -4.9, 0.6, 0.0), (-3.9, -5.0, 0, 0.2)):
        caixote(x, y, z0 + z, 0.95, madeira, verde, rz=rz)
    for k in range(4):
        granada_pe(-2.6 + k * 0.45, -5.0, z0, latao, escuro, alt=1.0, r=0.17)
    sacos(-6.6, -6.2, -1.0, -6.2, z0, cascalho, camadas=2)
    # dentes de dragão na frente
    for x in (0.2, 1.4):
        coluna("dente", x, -6.4, z0, 0.42, 0.7, concreto2, 4, bevel=0.03, raio2=0.08)
    return juntar("predio_artillery_5")


# ================================================================ fábrica de tanques
def predio_tankfactory_1():
    """Faixa 1: oficina-garagem de tábuas com telhado de zinco, um tanque leve saindo pela porta, talha de
    tripé erguendo um motor, bancada e tambores."""
    concreto = mat("concreto", "#8a8478", 0.9)
    madeira = mat("madeira", "#6b4a2a", 0.8)
    tabua = mat("tabua", "#9c7448", 0.8)
    telha = mat("telha_metal", "#62738a", 0.5, 0.4)
    escuro = mat("escuro", "#2f3322", 0.6, 0.3)
    verde = mat("verde", "#5d6b3a", 0.6, 0.1)
    metal = mat("metal", "#55585a", 0.4, 0.6)
    amarelo = mat("amarelo", "#e2b84a", 0.45, 0.3)

    bloco("base", 0, 0, 0, 14, 14, 0.3, concreto, 0.1)
    z0 = 0.3
    # garagem de tábuas, oitão com o portão para a frente (-Y)
    gx, gy, gw, gd, gh = -1.6, 2.4, 7.0, 6.4, 3.0
    fy = gy - gd / 2
    bloco("piso", gx, gy, z0, gw + 0.3, gd + 0.3, 0.15, concreto, 0.03)
    bloco("galpao", gx, gy, z0 + 0.15, gw, gd, gh, tabua, 0.04)
    # tábuas verticais (mata-juntas) nas faces da frente e da direita, e esteios de canto
    for k in range(13):
        x = gx - gw / 2 + 0.27 + k * (gw - 0.54) / 12
        if abs(x - gx) < 2.2:
            continue
        cx("mata_junta", (x, fy - 0.03, z0 + 0.15 + gh / 2), (0.08, 0.06, gh), madeira, 0)
    for k in range(12):
        y = gy - gd / 2 + 0.27 + k * (gd - 0.54) / 11
        cx("mata_junta", (gx + gw / 2 + 0.03, y, z0 + 0.15 + gh / 2), (0.06, 0.08, gh), madeira, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bloco("esteio", gx + sx * gw / 2, gy + sy * gd / 2, z0, 0.26, 0.26, gh + 0.15, madeira, 0.03)
    zt = z0 + 0.15 + gh
    telhado_placas("telhado", gx, gy, zt, gd + 0.1, gw + 0.1, 1.9, telha, tabua, beiral=0.3, esp=0.14, eixo="y")
    # ondulações do zinco nas duas águas (nervuras descendo a água)
    a = math.atan2(1.9, (gw + 0.1) / 2)
    L = math.hypot((gw + 0.1) / 2, 1.9) + 0.25
    for s in (-1, 1):
        for k in range(9):
            yy = gy - gd / 2 + 0.25 + k * (gd - 0.5) / 8
            cx("onda", (gx + s * (gw + 0.1) / 4 + s * 0.08, yy, zt + 0.95 + 0.14 / math.cos(a) - 0.02),
               (L, 0.08, 0.06), telha, 0, rot=(0, s * a, 0))
    coluna("chamine_lata", gx + 2.0, gy + 1.4, zt + 0.6, 0.12, 1.8, metal, 8, bevel=0)
    coluna("chamine_chapeu", gx + 2.0, gy + 1.4, zt + 2.4, 0.26, 0.15, metal, 8, bevel=0, raio2=0.08)
    # portão: vão escuro e duas folhas de tábuas com travessas em Z, abertas
    pw, ph = 3.8, 2.6
    caixa("vao", (gx, fy - 0.02, z0 + 0.15 + ph / 2), (pw, 0.1, ph), escuro, 0)
    cx("verga", (gx, fy - 0.08, z0 + 0.15 + ph + 0.12), (pw + 0.5, 0.18, 0.24), madeira, 0.03)
    for sx in (-1, 1):
        hx_ = gx + sx * pw / 2
        ang = sx * math.radians(70)
        cxp = hx_ + sx * math.cos(math.radians(70)) * pw / 4
        cyp = fy - math.sin(math.radians(70)) * pw / 4 - 0.08
        cx("folha", (cxp, cyp, z0 + 0.15 + ph / 2), (pw / 2, 0.1, ph), tabua, 0.03, rot=(0, 0, -ang))
        for h in (0.4, ph - 0.4):
            cx("folha_trav", (cxp - sx * 0.04, cyp - 0.06, z0 + 0.15 + h), (pw / 2 - 0.1, 0.06, 0.16), madeira, 0,
               rot=(0, 0, -ang))
    # janelas da lateral direita (com vidro escuro e caixilho)
    for y in (gy - 1.4, gy + 1.4):
        janela(y, gx + gw / 2 + 0.03, z0 + 2.0, 1.0, 0.8, escuro, madeira, eixo="y", n=1)
    # lâmpada sobre o portão
    cx("luminaria_braco", (gx, fy - 0.4, z0 + 0.15 + ph + 0.55), (0.06, 0.7, 0.06), metal, 0)
    coluna("luminaria", gx, fy - 0.72, z0 + ph + 0.4, 0.25, 0.22, metal, 8, bevel=0, raio2=0.08)

    # puxado lateral aberto (bancada de trabalho) à direita
    lx = gx + gw / 2 + 1.3
    for y in (gy - 2.6, gy + 0.2):
        coluna("puxado_esteio", lx + 1.1, y, z0, 0.1, 2.3, madeira, 6, bevel=0)
    cx("puxado_teto", (lx + 0.2, gy - 1.2, z0 + 2.45), (2.5, 3.4, 0.1), telha, 0.02, rot=(0, math.radians(16), 0))
    cx("bancada", (lx + 0.1, gy - 1.2, z0 + 0.85), (1.0, 2.6, 0.12), tabua, 0.02)
    for sy in (-1, 1):
        for sx in (-1, 1):
            cx("bancada_pe", (lx + 0.1 + sx * 0.4, gy - 1.2 + sy * 1.15, z0 + 0.4), (0.1, 0.1, 0.8), madeira, 0)
    cx("morsa", (lx + 0.2, gy - 2.1, z0 + 1.05), (0.3, 0.25, 0.25), metal, 0.02)
    cx("caixa_ferr", (lx + 0.1, gy - 0.6, z0 + 1.05), (0.5, 0.35, 0.28), amarelo, 0.02)
    cx("painel_ferr", (lx - 0.38, gy - 1.2, z0 + 1.7), (0.06, 2.0, 0.9), tabua, 0.02)
    for k in range(5):
        cx("ferramenta", (lx - 0.33, gy - 1.9 + k * 0.35, z0 + 1.7), (0.05, 0.08, 0.55), metal, 0)

    # tanque leve saindo da garagem
    montar(lambda: tanque_leve(verde, escuro, metal, 1.15), gx, fy - 0.9, z0 + 0.15, 0.0)

    # talha de tripé erguendo um motor sobre caixotes (frente à direita)
    tpx, tpy = 3.6, -3.6
    for k in range(3):
        a = k / 3 * math.tau + 0.3
        barra("tripe_tora", (tpx + math.cos(a) * 1.3, tpy + math.sin(a) * 1.3, z0), (tpx, tpy, z0 + 3.6), 0.09, madeira, 6)
    cx("talha", (tpx, tpy, z0 + 3.2), (0.25, 0.2, 0.35), metal, 0.02)
    coluna("corrente", tpx, tpy, z0 + 2.0, 0.03, 1.1, metal, 4, bevel=0)
    cx("motor", (tpx, tpy, z0 + 1.6), (0.9, 1.2, 0.7), metal, 0.06, seg=2)
    cx("motor_tampa", (tpx, tpy, z0 + 2.0), (0.6, 1.0, 0.12), escuro, 0.03)
    roda("motor_polia", tpx + 0.5, tpy - 0.3, z0 + 1.6, 0.25, 0.1, escuro, 10)
    caixote(tpx - 0.2, tpy + 0.1, z0, 1.0, tabua, madeira)

    # esteiras sobressalentes, rodas, tambores e uma bomba de combustível manual
    for k in range(3):
        cx("esteira_res", (-5.6, -2.6 + k * 0.05, z0 + 0.08 + k * 0.14), (0.7, 2.2, 0.12), escuro, 0.03,
           rot=(0, 0, 0.1 * k))
    for k in range(3):
        roda("roda_res", -4.3, -4.5 + k * 0.32, z0 + 0.45, 0.45, 0.12, metal, 10)
    tambor(-5.8, -5.3, z0, verde, escuro)
    tambor(-5.1, -5.6, z0, amarelo, escuro)
    tambor(-5.9, -4.6, z0, verde, escuro)
    bloco("bomba", 1.4, -5.8, z0, 0.6, 0.5, 1.3, verde, 0.05)
    cx("bomba_visor", (1.4, -6.06, z0 + 0.95), (0.36, 0.04, 0.3), amarelo, 0)
    coluna("bomba_topo", 1.4, -5.8, z0 + 1.3, 0.24, 0.4, amarelo, 8, bevel=0.02)
    coluna("bomba_tampa", 1.4, -5.8, z0 + 1.7, 0.28, 0.1, verde, 8, bevel=0)
    cx("bomba_manivela", (1.75, -5.8, z0 + 1.0), (0.08, 0.06, 0.5), escuro, 0, rot=(0, 0.4, 0))
    tubo("mangueira", (1.4, -6.05, z0 + 0.8), (0.9, -6.4, z0 + 0.05), 0.05, escuro, 6)
    # tábuas empilhadas e carrinho de ferramentas
    for k in range(4):
        cx("tabuas", (-1.4, -6.0 + 0.0, z0 + 0.06 + k * 0.12), (2.4, 0.8, 0.1), tabua, 0.01, rot=(0, 0, 0.04 * k))
    cx("carrinho", (5.6, -1.6, z0 + 0.6), (0.9, 0.6, 0.5), amarelo, 0.04)
    for sx in (-1, 1):
        roda("carrinho_roda", 5.6 + sx * 0.5, -1.6, z0 + 0.2, 0.2, 0.08, escuro, 8)
    cx("carrinho_alca", (5.6, -2.0, z0 + 0.95), (0.7, 0.05, 0.05), metal, 0)
    caixote(5.5, 0.2, z0, 0.9, tabua, madeira, rz=0.3)
    # marcas de esteira no chão saindo do portão (sapatas)
    for sx in (-1, 1):
        for k in range(9):
            caixa("rastro", (gx + sx * 0.75, -1.9 - k * 0.45, z0 + 0.01), (0.5, 0.16, 0.02), escuro, 0)
    # cerca simples no fundo
    cerca("cerca", -6.8, 6.8, 6.8, 6.8, z0, madeira, passo=1.7, alt=1.0)
    cerca("cerca", 6.8, -6.8, 6.8, 6.8, z0, madeira, passo=1.7, alt=1.0)
    return juntar("predio_tankfactory_1")


def predio_tankfactory_5():
    """Faixa 5: enorme pavilhão de montagem com telhado em dente de serra, ponte rolante externa erguendo uma
    torre, tanques pesados enfileirados, pista de testes com rampa, escritório e chaminés gêmeas."""
    concreto = mat("concreto", "#8a8478", 0.9)
    tijolo = mat("tijolo", "#9a4f35", 0.85)
    creme = mat("creme", "#e0cfa8", 0.7)
    telha = mat("telha_metal", "#62738a", 0.5, 0.4)
    vidro = mat("vidro", "#8fb4c9", 0.15, 0.2)
    amarelo = mat("amarelo", "#e2b84a", 0.45, 0.3)
    escuro = mat("escuro", "#2f3322", 0.6, 0.3)
    verde = mat("verde", "#5d6b3a", 0.6, 0.1)

    bloco("base", 0, 0, 0, 14, 14, 0.35, concreto, 0.1)
    z0 = 0.35
    # pavilhão de montagem
    gx, gy, gw, gd, gh = -1.72, 3.15, 10.2, 7.3, 5.4
    fy = gy - gd / 2
    bloco("alicerce", gx, gy, z0, gw + 0.3, gd + 0.3, 0.4, concreto, 0.05)
    bloco("pavilhao", gx, gy, z0 + 0.4, gw, gd, gh, tijolo, 0.08)
    bloco("faixa_alta", gx, gy, z0 + 0.4 + gh - 1.6, gw + 0.06, gd + 0.06, 1.3, creme, 0.04)
    zt = z0 + 0.4 + gh
    bloco("cornija", gx, gy, zt - 0.3, gw + 0.25, gd + 0.25, 0.3, creme, 0.04)
    # janelas em fita na faixa alta (frente e lado +X)
    for k in range(9):
        x = gx - gw / 2 + 0.6 + k * (gw - 1.2) / 8
        caixa("fita", (x, fy - 0.05, zt - 1.0), (0.8, 0.1, 0.75), vidro, 0)
    for k in range(6):
        y = gy - gd / 2 + 0.6 + k * (gd - 1.2) / 5
        caixa("fita", (gx + gw / 2 + 0.05, y, zt - 1.0), (0.1, 0.85, 0.75), vidro, 0)
    # dente de serra: 4 dentes com a face de vidro para a frente
    nd = 4
    dd = gd / nd
    ha = 1.7
    for i in range(nd):
        y0 = fy + i * dd
        w = gw / 2
        malha("dente", [(-w, 0, 0), (w, 0, 0), (w, 0, ha), (-w, 0, ha), (-w, dd, 0), (w, dd, 0)],
              [(0, 1, 2, 3), (3, 2, 5, 4), (0, 3, 4), (1, 5, 2), (0, 4, 5, 1)], telha, pos=(gx, y0, zt), bevel=0.04)
        caixa("claraboia", (gx, y0 - 0.04, zt + ha / 2 + 0.05), (gw - 0.6, 0.1, ha - 0.5), vidro, 0)
        for k in range(8):
            caixa("caixilho", (gx - gw / 2 + 0.3 + k * (gw - 0.6) / 7, y0 - 0.09, zt + ha / 2 + 0.05),
                  (0.1, 0.08, ha - 0.5), escuro, 0)
        for sx in (-1, 1):
            malha("empena", [(0, 0, 0), (0, 0, ha), (0, dd, 0)], [(0, 1, 2)] if sx < 0 else [(0, 2, 1)], tijolo,
                  pos=(gx + sx * (w + 0.01), y0, zt), bevel=0)
    # três portões grandes com faixas de aviso e pilastras entre eles
    pw, ph = 2.6, 3.4
    for i, px in enumerate((gx - 3.3, gx, gx + 3.3)):
        caixa("portal", (px, fy - 0.06, z0 + 0.4 + ph / 2 + 0.15), (pw + 0.5, 0.14, ph + 0.3), creme, 0.04)
        caixa("portao", (px, fy - 0.14, z0 + 0.4 + ph / 2), (pw, 0.12, ph), escuro if i != 1 else verde, 0.03)
        for k in range(7):
            caixa("faixa_aviso", (px - pw / 2 + 0.2 + k * (pw - 0.4) / 6, fy - 0.16, z0 + 0.4 + ph + 0.33),
                  (0.3, 0.1, 0.34), amarelo if k % 2 == 0 else escuro, 0, rot=(0, math.radians(30), 0))
    # portão do meio aberto: vão escuro com um casco lá dentro
    caixa("vao", (gx, fy - 0.2, z0 + 0.4 + ph / 2), (pw - 0.1, 0.06, ph - 0.1), escuro, 0)
    for x in (gx - 5.0, gx - 1.65, gx + 1.65, gx + 5.0):
        bloco("pilastra", x, fy - 0.1, z0 + 0.4, 0.45, 0.3, gh - 0.3, creme, 0.04)
    # trilhos dos portões
    for px in (gx - 3.3, gx, gx + 3.3):
        for sx in (-1, 1):
            caixa("trilho", (px + sx * 0.9, fy - 1.0, z0 + 0.02), (0.1, 2.0, 0.04), escuro, 0)

    # chaminés gêmeas atrás à esquerda
    for x in (-6.0, -4.5):
        coluna("chamine_base", x, 6.0, zt, 0.75, 0.8, concreto, 10, bevel=0.04)
        coluna("chamine", x, 6.0, zt + 0.8, 0.55, 6.2, tijolo, 12, bevel=0.02, raio2=0.42)
        coluna("chamine_cinta", x, 6.0, zt + 4.0, 0.53, 0.25, creme, 12, bevel=0)
        coluna("chamine_boca", x, 6.0, zt + 7.0, 0.5, 0.35, escuro, 12, bevel=0.02)

    # escritório de três andares à direita
    ox, oy, ow, od = 5.4, 3.4, 2.6, 5.8
    oh = 6.6
    bloco("escritorio", ox, oy, z0, ow, od, oh, creme, 0.06)
    bloco("escritorio_base", ox, oy, z0, ow + 0.15, od + 0.15, 0.6, tijolo, 0.04)
    for h in (2.3, 4.5):
        bloco("escritorio_cinta", ox, oy, z0 + h, ow + 0.12, od + 0.12, 0.18, tijolo, 0.03)
    bloco("escritorio_platibanda", ox, oy, z0 + oh, ow + 0.2, od + 0.2, 0.35, tijolo, 0.04)
    for fz in (1.4, 3.5, 5.6):
        for y in (oy - 2.0, oy - 0.65, oy + 0.65, oy + 2.0):
            janela(y, ox + ow / 2, z0 + fz, 0.8, 1.0, vidro, tijolo, eixo="y", n=1, travessa=False)
        janela(ox, oy - od / 2, z0 + fz, 0.9, 1.0, vidro, tijolo, travessa=False)
    bloco("caixa_dagua", ox, oy + 1.4, z0 + oh + 0.35, 1.3, 1.3, 1.0, telha, 0.05)

    # ponte rolante (pórtico) sobre o pátio, rodando em trilhos ao longo de Y
    cg_y = -2.6
    xl, xr = -6.3, 2.9
    hz = 7.6
    for xp in (xl, xr):
        caixa("trilho_ponte", (xp, -3.6, z0 + 0.03), (0.16, 6.4, 0.06), escuro, 0)
        cx("truque_ponte", (xp, cg_y, z0 + 0.3), (0.6, 2.2, 0.5), amarelo, 0.04)
        for sy in (-1, 1):
            barra("perna_ponte", (xp, cg_y + sy * 0.85, z0 + 0.55), (xp, cg_y, z0 + hz), 0.16, amarelo, 6)
        cx("perna_trave", (xp, cg_y, z0 + 3.5), (0.16, 1.0, 0.16), amarelo, 0)
    for dy in (-0.32, 0.32):
        cx("viga_ponte", ((xl + xr) / 2, cg_y + dy, z0 + hz + 0.3), (xr - xl + 0.8, 0.22, 0.6), amarelo, 0.03)
    for k in range(11):
        cx("viga_trav", (xl + k * (xr - xl) / 10, cg_y, z0 + hz + 0.3), (0.08, 0.6, 0.5), escuro, 0)
    cx("cabine_ponte", (xr - 0.6, cg_y - 0.7, z0 + hz - 0.4), (0.9, 0.8, 0.8), escuro, 0.04)
    caixa("cabine_ponte_vidro", (xr - 0.6, cg_y - 1.12, z0 + hz - 0.35), (0.7, 0.05, 0.45), vidro, 0)
    # carro da ponte com cabos e a torre de um tanque pendurada sobre o casco do meio
    hx = -1.75
    cx("carro_ponte", (hx, cg_y, z0 + hz + 0.75), (1.0, 1.0, 0.4), escuro, 0.03)
    for dx in (-0.2, 0.2):
        coluna("cabo", hx + dx, cg_y, z0 + 4.2, 0.025, hz - 3.5, escuro, 4, bevel=0)
    cx("moitao", (hx, cg_y, z0 + 4.1), (0.6, 0.3, 0.35), amarelo, 0.03)
    for sx in (-1, 1):
        barra("linga", (hx, cg_y, z0 + 3.95), (hx + sx * 0.6, cg_y + 0.1, z0 + 3.4), 0.025, escuro, 4)
    torre_pesada(verde, escuro, escuro, 0.76, (hx, cg_y - 0.05, z0 + 2.75))

    # tanques pesados enfileirados no pátio (o do meio ainda sem torre)
    for x, com in ((-5.0, True), (-1.75, False), (1.5, True)):
        montar(lambda: tanque_pesado(verde, escuro, escuro, 0.76, com_torre=com), x, -2.7, z0)

    # pista de testes à direita: faixa de concreto, rampa e um tanque subindo
    px = 5.4
    bloco("pista", px, -2.9, z0, 2.6, 7.8, 0.06, concreto, 0.02)
    for sx in (-1, 1):
        for k in range(5):
            bloco("pista_borda", px + sx * 1.38, -6.4 + k * 1.75, z0, 0.15, 0.9, 0.18, amarelo if k % 2 else escuro, 0.02)
    prisma_x("rampa", [(-1.9, 0), (-0.6, 0.9), (0.4, 0.9), (1.5, 0)], px - 1.15, px + 1.15, concreto,
             pos=(0, -2.2, z0 + 0.06), bevel=0.04)
    montar_r(lambda: tanque_pesado(verde, escuro, escuro, 0.6), px, -4.4, z0 + 0.32, 0.0, rx=math.radians(-14))
    for sx in (-1, 1):
        caixa("rastro", (px + sx * 0.55, -6.2, z0 + 0.07), (0.35, 1.0, 0.02), escuro, 0)
    # chapas de blindagem empilhadas e tambores
    for k in range(4):
        cx("chapa", (-5.9, 0.3 - 0.0, z0 + 0.08 + k * 0.16), (1.5, 1.2, 0.14), telha, 0.02, rot=(0, 0, 0.05 * k))
    tambor(3.3, 0.0, z0, verde, escuro)
    tambor(3.95, -0.1, z0, amarelo, escuro)
    return juntar("predio_tankfactory_5")


# ================================================================ posto de defesa (muralha 8 × 17)
def _aterro(terra):
    """Aterro comprido ao longo de Y, igual ao do posto genérico (8 × 17, topo em z = 0.45)."""
    malha("aterro", [(-4, -8.5, 0), (4, -8.5, 0), (4, 8.5, 0), (-4, 8.5, 0), (-3.7, -8.2, 0.45),
                     (3.7, -8.2, 0.45), (3.7, 8.2, 0.45), (-3.7, 8.2, 0.45)],
          [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (3, 2, 1, 0)], terra, bevel=0.05)
    return 0.45


def predio_defense_1():
    """Faixa 1: paliçada de troncos apontados com passarela de tiro, portão com torrinha de vigia, sacos de
    areia e cavalos de frisa do lado de fora (+X)."""
    terra = mat("terra", "#8f7a5a", 1.0)
    madeira = mat("madeira", "#6b4a2a", 0.8)
    tora = mat("tora", "#8a6238", 0.85)
    tabua = mat("tabua", "#a47a48", 0.8)
    saco = mat("saco", "#b9a77a", 1.0)
    saco2 = mat("saco2", "#a3926a", 1.0)
    metal = mat("metal", "#3a3a36", 0.4, 0.6)
    oliva = mat("oliva", "#5c6b4a", 0.8)
    z0 = _aterro(terra)

    # paliçada ao longo de Y (x = 1.9), aberta no meio para o portão
    px = 1.9
    k = 0
    y = -8.0
    while y <= 8.01:
        if abs(y) > 1.15:
            h = 2.6 + 0.25 * math.sin(k * 2.3) + 0.15 * math.sin(k * 0.7)
            coluna("tronco", px + 0.05 * math.sin(k * 1.7), y, z0, 0.2, h, tora, 7, bevel=0)
            coluna("ponta", px + 0.05 * math.sin(k * 1.7), y, z0 + h, 0.2, 0.45, tora, 7, bevel=0, raio2=0.02)
        y += 0.4
        k += 1
    for (ya, yb) in ((-8.1, -1.0), (1.0, 8.1)):
        for h in (0.9, 2.1):
            cx("amarra", (px - 0.25, (ya + yb) / 2, z0 + h), (0.14, yb - ya, 0.18), madeira, 0.02)
    # passarela de tiro por dentro (-X) sobre esteios, com escadas
    zp = z0 + 1.35
    for (ya, yb) in ((-7.8, -1.2), (1.2, 7.8)):
        cx("passarela", (px - 0.95, (ya + yb) / 2, zp), (1.3, yb - ya, 0.12), tabua, 0.02)
        n = int((yb - ya) / 1.6) + 1
        for i in range(n):
            yy = ya + 0.1 + i * (yb - ya - 0.2) / (n - 1)
            for xx in (px - 1.5, px - 0.4):
                cx("esteio", (xx, yy, z0 + 0.65), (0.14, 0.14, 1.3), madeira, 0)
            cx("trave", (px - 0.95, yy, zp - 0.14), (1.3, 0.14, 0.14), madeira, 0)
    for yy in (-5.2, 4.6):
        escada_mao(px - 1.6, yy, z0, 1.35, madeira, eixo="x", n=-1)

    # portão de duas folhas meio abertas e torrinha de vigia por cima
    for sy in (-1, 1):
        a = math.radians(60)
        cxp = px - math.sin(a) * 0.5
        cyp = sy * (1.0 - math.cos(a) * 0.5)
        cx("folha", (cxp, cyp, z0 + 1.15), (0.12, 1.0, 2.3), tabua, 0.02, rot=(0, 0, sy * a))
        for h in (0.5, 1.8):
            cx("folha_trav", (cxp - 0.07, cyp, z0 + h), (0.06, 1.0, 0.14), madeira, 0, rot=(0, 0, sy * a))
    for xx in (px - 0.9, px + 0.5):
        for sy in (-1, 1):
            cx("torre_poste", (xx, sy * 1.15, z0 + 2.3), (0.22, 0.22, 4.6), madeira, 0.03)
    zt = z0 + 3.0
    cx("torre_piso", (px - 0.2, 0, zt), (1.9, 2.8, 0.14), tabua, 0.02)
    for sy in (-1, 1):
        cx("torre_parapeito", (px - 0.2, sy * 1.35, zt + 0.45), (1.9, 0.1, 0.8), tabua, 0.02)
    cx("torre_parapeito", (px + 0.72, 0, zt + 0.45), (0.1, 2.8, 0.8), tabua, 0.02)
    telhado("torre_teto", px - 0.2, 0, z0 + 4.6, 2.3, 3.2, 0.9, oliva, beiral=0.1)
    cx("verga_portao", (px, 0, z0 + 2.45), (0.3, 2.6, 0.25), madeira, 0.02)
    # metralhadora na torrinha
    cx("mg_tripe", (px + 0.4, 0, zt + 0.5), (0.1, 0.1, 0.4), metal, 0)
    cilindro("mg", (px + 0.85, 0, zt + 0.8), 0.06, 1.0, metal, 6, rot=(0, RX + 0.1, 0), bevel=0)

    # sacos de areia por fora, em trechos, e um ninho no canto da frente
    for (ya, yb) in ((-7.6, -3.6), (-2.9, -1.4), (1.4, 3.6), (4.4, 7.6)):
        sacos(px + 0.6, ya, px + 0.6, yb, z0, saco, saco2, camadas=2)
    anel_sacos(-1.6, -6.6, 1.1, z0, saco, saco2, camadas=2, abertura=math.pi / 2)
    caixote(-1.6, -6.6, z0, 0.8, tabua, oliva)
    # estacas apontadas inclinadas para fora, entre os sacos e os cavalos de frisa
    for i in range(14):
        yy = -7.4 + i * 1.12
        if abs(yy) < 1.3:
            continue
        barra("abatis", (px + 0.95, yy, z0), (px + 1.7, yy + 0.15, z0 + 0.8), 0.06, tora, 5)
    # sacos de areia na passarela, perto do portão, e lampiões
    sacos(px - 0.5, 1.5, px - 0.5, 3.2, zp + 0.06, saco, saco2, camadas=1, comp=0.6)
    lampiao(px - 1.4, -1.4, z0, madeira, metal, saco, alt=2.2)
    # cavalos de frisa do lado de fora
    for yc in (-5.6, 5.4):
        cilindro("frisa_eixo", (3.3, yc, z0 + 0.55), 0.12, 2.6, tora, 7, rot=(RX, 0, 0), bevel=0)
        for i in range(5):
            yy = yc - 1.0 + i * 0.5
            a = 0.8 if i % 2 else -0.8
            cx("frisa_estaca", (3.3, yy, z0 + 0.55), (0.08, 0.08, 1.4), madeira, 0, rot=(0, a, 0))
    # arame farpado na ponta da frente
    arame(-3.4, -8.0, 1.4, -8.0, z0, madeira, metal)
    # por dentro: abrigo de lona inclinado, caixotes, barril e fogueira apagada
    for yy in (2.6, 5.6):
        cx("abrigo_poste", (-3.0, yy, z0 + 0.7), (0.12, 0.12, 1.4), madeira, 0)
    cx("abrigo_lona", (-2.15, 4.1, z0 + 1.15), (1.9, 3.4, 0.07), oliva, 0.02, rot=(0, math.radians(-22), 0))
    caixote(-2.5, 3.2, z0, 0.8, tabua, oliva, rz=0.2)
    caixote(-2.4, 4.4, z0, 0.8, tabua, oliva, rz=-0.1)
    caixote(-2.45, 3.8, z0 + 0.5, 0.7, tabua, oliva, rz=0.1)
    tambor(-2.8, -2.6, z0, oliva, metal)
    tambor(-2.2, -3.1, z0, madeira, metal)
    for k in range(6):
        a = k / 6 * math.tau
        cx("pedra", (-2.4 + math.cos(a) * 0.45, 0.4 + math.sin(a) * 0.45, z0 + 0.08), (0.24, 0.2, 0.16), metal, 0.04)
    for a in (0.4, 1.6):
        cilindro("lenha", (-2.4, 0.4, z0 + 0.1), 0.06, 0.6, madeira, 6, rot=(RX, 0, a), bevel=0)
    return juntar("predio_defense_1")


def predio_defense_5():
    """Faixa 5: muralha grossa de concreto com face externa inclinada, fortins octogonais nas pontas com
    cúpulas blindadas, bastião central com canhão, torre de observação e holofotes acesos."""
    terra = mat("terra", "#8f7a5a", 1.0)
    concreto = mat("concreto", "#a19d8f", 0.9)
    concreto2 = mat("concreto2", "#7d796c", 0.9)
    metal = mat("metal", "#3a3a36", 0.4, 0.6)
    oliva = mat("oliva", "#5c6b4a", 0.6, 0.2)
    escuro = mat("escuro", "#16181a", 0.8)
    saco = mat("saco", "#b9a77a", 1.0)
    luz = mat("luz", "#fff2b0", 0.3, 0.0, 0.8)
    z0 = _aterro(terra)

    # muralha ao longo de Y com a face de fora (+X) inclinada
    wx0, wx1, wh = -1.0, 2.6, 4.0
    prisma("sapata", [(wx0 - 0.3, 0), (wx1 + 0.35, 0), (wx1 + 0.2, 0.5), (wx0 - 0.3, 0.5)], -6.4, 6.4, concreto2,
           pos=(0, 0, z0), bevel=0.06)
    prisma("muralha", [(wx0, 0), (wx1, 0), (wx1 - 1.0, wh), (wx0, wh)], -6.2, 6.2, concreto, pos=(0, 0, z0 + 0.5),
           bevel=0.1)
    zw = z0 + 0.5 + wh
    bloco("passarela", (wx0 + wx1 - 1.0) / 2, 0, zw, wx1 - 1.0 - wx0 + 0.2, 12.4, 0.15, concreto2, 0.04)
    # ameias na borda de fora e mureta na de dentro
    for i in range(11):
        y = -5.0 + i * 1.0
        if abs(y) < 1.6:
            continue
        bloco("ameia", wx1 - 1.25, y, zw + 0.15, 0.55, 0.62, 0.75, concreto, 0.06)
    bloco("mureta", wx0 + 0.15, 0, zw + 0.15, 0.3, 12.2, 0.45, concreto, 0.04)
    # seteiras na face inclinada
    ang = math.atan2(1.0, wh)
    for y in (-4.6, -3.0, 3.0, 4.6):
        z = z0 + 0.5 + 2.6
        xf = wx1 - (2.6 / wh) * 1.0 + 0.03
        caixa("seteira", (xf, y, z), (0.08, 0.9, 0.3), escuro, 0, rot=(0, -ang, 0))
        caixa("aba", (xf + 0.1, y, z + 0.28), (0.3, 1.2, 0.1), concreto2, 0.02, rot=(0, -ang, 0))
    # juntas de fôrma e manchas de camuflagem na face de fora
    for h in (1.4, 2.8):
        xf = wx1 - (h / wh) * 1.0 + 0.02
        caixa("junta", (xf, 0, z0 + 0.5 + h), (0.05, 12.3, 0.06), concreto2, 0, rot=(0, -ang, 0))
    for (y, h, l) in ((-3.8, 1.0, 1.6), (-1.9, 3.3, 1.1), (3.6, 1.2, 1.4), (5.0, 3.2, 0.9)):
        xf = wx1 - (h / wh) * 1.0 + 0.03
        cx("camuflagem", (xf, y, z0 + 0.5 + h), (0.04, l, 0.55), oliva, 0, rot=(0.3, -ang, 0))
    # contrafortes e portas blindadas na face de dentro (-X)
    for y in (-4.0, 0.0, 4.0):
        prisma("contraforte", [(wx0 - 0.6, 0), (wx0, 0), (wx0, 3.4), (wx0 - 0.15, 3.4)], y - 0.3, y + 0.3,
               concreto2, pos=(0, 0, z0 + 0.5), bevel=0.04)
    for y in (-2.1, 2.1):
        caixa("porta", (wx0 - 0.04, y, z0 + 1.4), (0.1, 1.0, 1.8), metal, 0.02)
        caixa("porta_moldura", (wx0 - 0.02, y, z0 + 1.5), (0.08, 1.3, 2.1), concreto2, 0.02)
    # escadaria de concreto subindo para a passarela
    for i in range(9):
        bloco("degrau", wx0 - 0.75, -5.8 + i * 0.42, z0, 1.3, 0.45, 0.5 + i * 0.5, concreto2, 0.03)

    # fortins octogonais nas duas pontas com cúpula blindada, canos duplos e holofote
    for sy in (-1, 1):
        fx, fy = 0.8, sy * 6.45
        coluna("fortim_base", fx, fy, z0, 2.0, 0.5, concreto2, 8, bevel=0.06)
        coluna("fortim", fx, fy, z0 + 0.5, 1.8, 4.6, concreto, 8, bevel=0.12)
        coluna("fortim_coroa", fx, fy, z0 + 5.1, 1.95, 0.45, concreto2, 8, bevel=0.06)
        for k in range(5):
            a = (k - 2) * 0.62
            caixa("seteira", (fx + math.cos(a) * 1.78, fy + math.sin(a) * 1.78, z0 + 2.6), (0.12, 0.6, 0.25), escuro, 0,
                  rot=(0, 0, a))
        zc = z0 + 5.55
        coluna("cupula_anel", fx, fy, zc, 1.15, 0.35, metal, 12, bevel=0.03)
        esfera("cupula", (fx, fy, zc + 0.35), 1.05, oliva, 14, 8, meia=True)
        for dy in (-0.22, 0.22):
            cilindro("cano", (fx + 1.6, fy + dy, zc + 0.6), 0.08, 1.6, metal, 8, rot=(0, RX, 0), bevel=0)
        cilindro("escotilha", (fx - 0.3, fy, zc + 1.35), 0.3, 0.12, metal, 10)
        montar(lambda: holofote(metal, luz, 0.75, elev=0.25), fx - 1.0, fy + sy * 0.7, zc, math.radians(55 if sy < 0 else 80))

    # bastião central saliente (+X) com torre de canhão pesado (o cano não passa da borda do aterro)
    bxx, byy = 1.8, 0.0
    coluna("bastiao", bxx, byy, z0, 1.5, 4.2, concreto, 8, bevel=0.12)
    coluna("bastiao_coroa", bxx, byy, z0 + 4.2, 1.62, 0.4, concreto2, 8, bevel=0.06)
    for k in range(3):
        a = (k - 1) * 0.7
        caixa("seteira", (bxx + math.cos(a) * 1.48, byy + math.sin(a) * 1.48, z0 + 2.0), (0.12, 0.55, 0.25), escuro, 0,
              rot=(0, 0, a))
    zb = z0 + 4.6
    coluna("torre_anel", bxx - 0.4, byy, zb, 1.05, 0.3, metal, 12, bevel=0.03)
    prisma_x("torre_canhao", [(-0.9, 0), (0.9, 0), (0.7, 0.85), (-0.7, 0.85)], bxx - 1.4, bxx + 0.5, oliva,
             pos=(0, byy, zb + 0.3), bevel=0.08)
    cx("mantelete", (bxx + 0.6, byy, zb + 0.7), (0.3, 0.7, 0.5), oliva, 0.04)
    cilindro("canhao", (bxx + 1.35, byy, zb + 0.72), 0.14, 1.3, metal, 10, rot=(0, RX, 0), bevel=0)
    cilindro("canhao_boca", (bxx + 2.0, byy, zb + 0.72), 0.19, 0.22, metal, 10, rot=(0, RX, 0), bevel=0)
    cilindro("periscopio", (bxx - 0.8, byy + 0.4, zb + 1.3), 0.1, 0.35, metal, 6, bevel=0)

    # torre de observação atrás da muralha, com o holofote grande
    ox, oy = -2.6, 2.8
    bloco("obs_base", ox, oy, z0, 2.0, 2.0, 0.4, concreto2, 0.06)
    bloco("obs", ox, oy, z0 + 0.4, 1.5, 1.5, 6.6, concreto, 0.1)
    caixa("obs_porta", (ox + 0.77, oy, z0 + 1.3), (0.08, 0.8, 1.6), metal, 0.02)
    for h in (2.8, 5.0):
        caixa("obs_fresta", (ox + 0.77, oy, z0 + h), (0.08, 0.25, 0.6), escuro, 0)
    zo = z0 + 7.0
    bloco("obs_cab", ox, oy, zo, 2.4, 2.4, 0.9, concreto, 0.08)
    caixa("obs_visor", (ox + 1.22, oy, zo + 0.5), (0.08, 1.9, 0.3), escuro, 0)
    caixa("obs_visor", (ox, oy - 1.22, zo + 0.5), (1.9, 0.08, 0.3), escuro, 0)
    bloco("obs_laje", ox, oy, zo + 0.9, 2.8, 2.8, 0.25, concreto2, 0.06)
    montar(lambda: holofote(metal, luz, 1.1, elev=0.35), ox, oy, zo + 1.15, math.radians(40))
    coluna("antena", ox - 1.0, oy + 1.0, zo + 1.15, 0.03, 2.8, metal, 4, bevel=0)
    for k in range(4):
        cx("antena_braco", (ox - 1.0, oy + 1.0, zo + 2.2 + k * 0.4), (0.7 - k * 0.12, 0.04, 0.04), metal, 0)

    # dentes de dragão do lado de fora (+X)
    for y in (-7.6, -5.7, -3.8, 3.8, 5.7, 7.6):
        coluna("dente", 3.35, y, z0, 0.42, 0.75, concreto2, 4, bevel=0.03, raio2=0.07)
    for y in (-2.4, 2.4):
        coluna("dente", 3.45, y, z0, 0.36, 0.6, concreto2, 4, bevel=0.03, raio2=0.06)
    # concertina na ponta da frente
    arame(-3.4, -7.95, 1.6, -7.95, z0, metal, metal)
    # por dentro: sacos de areia, caixotes, gerador e holofote de chão
    sacos(-3.4, -1.2, -3.4, 1.2, z0, saco, camadas=2)
    caixote(-3.0, 5.6, z0, 0.9, oliva, metal, rz=0.2)
    caixote(-2.9, 6.5, z0, 0.9, oliva, metal, rz=-0.1)
    bloco("gerador", -3.0, -3.0, z0, 1.1, 1.6, 0.9, oliva, 0.05)
    coluna("gerador_escape", -2.8, -2.5, z0 + 0.9, 0.07, 0.5, metal, 6, bevel=0)
    return juntar("predio_defense_5")


# ================================================================ centro de comando
def predio_command_1():
    """Faixa 1: barraca de comando de campanha com toldo, mesa de mapas ao ar livre, estação de rádio com
    mastro e antena de fio, barraca de suprimentos e sacos de areia."""
    terra = mat("terra", "#a88d62", 1.0)
    lona = mat("lona", "#7d7c50", 0.9)
    saco = mat("saco", "#bba982", 1.0)
    madeira = mat("madeira", "#6b4a2a", 0.8)
    escuro = mat("escuro", "#2c3238", 0.5, 0.2)
    papel = mat("papel", "#e8dcb2", 0.8)
    metal = mat("metal", "#9a9ea2", 0.35, 0.7)
    verde = mat("verde", "#4f5a3a", 0.6, 0.1)

    bloco("base", 0, 0, 0, 14, 14, 0.3, terra, 0.1)
    z0 = 0.3

    # barraca de comando (cumeeira ao longo de X), paredes retas de lona
    tx, ty, tw, td = -1.2, 3.4, 7.2, 4.4
    hw_, hr = 1.7, 3.1
    prisma_x("barraca", [(-td / 2, 0), (td / 2, 0), (td / 2, hw_), (0, hr), (-td / 2, hw_)], tx - tw / 2, tx + tw / 2,
             lona, pos=(0, ty, z0), bevel=0.04)
    cx("cumeeira", (tx, ty, z0 + hr + 0.03), (tw + 0.1, 0.14, 0.1), madeira, 0)
    for sx in (-1, 0, 1):
        coluna("mastro", tx + sx * (tw / 2 + 0.06), ty, z0, 0.06, hr + 0.3, madeira, 6, bevel=0)
    # costuras/faixas nas águas
    a = math.atan2(hr - hw_, td / 2)
    for k in range(4):
        x = tx - tw / 2 + 0.9 + k * (tw - 1.8) / 3
        for s in (-1, 1):
            cx("costura", (x, ty + s * td / 4, z0 + (hr + hw_) / 2 + 0.04), (0.08, math.hypot(td / 2, hr - hw_), 0.04),
               saco, 0, rot=(-s * a, 0, 0))
    # porta aberta na frente e janelas de tela
    fy = ty - td / 2
    caixa("porta", (tx, fy - 0.02, z0 + 0.8), (1.6, 0.08, 1.6), escuro, 0)
    cilindro("aba_enrolada", (tx, fy - 0.1, z0 + 1.65), 0.1, 1.8, lona, 8, rot=(0, RX, 0), bevel=0)
    for s in (-1, 1):
        caixa("janela_tela", (tx + s * 2.4, fy - 0.02, z0 + 1.0), (0.9, 0.06, 0.55), escuro, 0)
        cilindro("janela_aba", (tx + s * 2.4, fy - 0.08, z0 + 1.32), 0.07, 1.0, lona, 6, rot=(0, RX, 0), bevel=0)
    # toldo inclinado na frente sobre dois paus
    cx("toldo", (tx, fy - 0.85, z0 + 1.75), (3.4, 1.8, 0.06), lona, 0.02, rot=(math.radians(-8), 0, 0))
    for s in (-1, 1):
        coluna("pau_toldo", tx + s * 1.6, fy - 1.7, z0, 0.05, 1.95, madeira, 6, bevel=0)
        barra("corda", (tx + s * 1.6, fy - 1.7, z0 + 1.9), (tx + s * 2.3, fy - 2.4, z0 + 0.03), 0.015, madeira, 4)
    # cordas e estacas nas laterais da barraca
    for s in (-1, 1):
        for k in range(3):
            x = tx - tw / 2 + 0.8 + k * (tw - 1.6) / 2
            p1 = (x, ty + s * (td / 2 + 0.7), z0 + 0.03)
            if s < 0 and abs(x - tx) < 1.5:
                continue
            barra("corda", (x, ty + s * td / 2, z0 + hw_), p1, 0.015, madeira, 4)
            cx("estaca", p1, (0.08, 0.08, 0.18), madeira, 0)

    # mesa de mapas ao ar livre na frente da barraca, com bancos
    mx, my = tx, fy - 2.6
    cx("mesa", (mx, my, z0 + 0.9), (2.6, 1.5, 0.1), madeira, 0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            barra("mesa_pe", (mx + sx * 1.1, my + sy * 0.5, z0 + 0.85), (mx + sx * 1.05, my + sy * 0.72, z0), 0.05,
                  madeira, 4)
    cx("mapa", (mx, my, z0 + 0.96), (2.3, 1.25, 0.02), papel, 0)
    for (dx, dy, m) in ((-0.6, 0.2, verde), (-0.2, -0.3, verde), (0.5, 0.1, escuro), (0.8, -0.35, escuro),
                        (0.1, 0.35, saco)):
        cx("peca", (mx + dx, my + dy, z0 + 1.02), (0.14, 0.14, 0.1), m, 0)
    for k in range(3):
        cx("linha", (mx - 0.3 + k * 0.35, my - 0.05, z0 + 0.975), (0.04, 0.9, 0.005), escuro, 0, rot=(0, 0, 0.3 * k))
    cx("regua", (mx + 0.4, my + 0.45, z0 + 0.98), (0.9, 0.08, 0.02), madeira, 0, rot=(0, 0, 0.2))
    cx("lampiao_mesa", (mx - 1.05, my + 0.5, z0 + 1.1), (0.18, 0.18, 0.28), papel, 0.02)
    for (dx, dy) in ((-0.8, -1.1), (0.3, -1.1), (1.6, 0.2)):
        cx("banco", (mx + dx, my + dy, z0 + 0.45), (0.5, 0.4, 0.06), madeira, 0.02)
        for s in (-1, 1):
            cx("banco_pe", (mx + dx + s * 0.18, my + dy, z0 + 0.22), (0.05, 0.36, 0.44), madeira, 0, rot=(0, s * 0.3, 0))

    # estação de rádio à direita: mesa com aparelhos, gerador de manivela e telefone de campanha
    rx, ry = 4.4, 1.6
    cx("mesa_radio", (rx, ry, z0 + 0.85), (1.9, 1.0, 0.1), madeira, 0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("mesa_radio_pe", (rx + sx * 0.85, ry + sy * 0.4, z0 + 0.4), (0.08, 0.08, 0.8), madeira, 0)
    cx("radio", (rx - 0.3, ry + 0.1, z0 + 1.2), (0.9, 0.55, 0.6), verde, 0.04)
    cx("radio_painel", (rx - 0.3, ry - 0.18, z0 + 1.2), (0.78, 0.04, 0.48), escuro, 0)
    for k in range(3):
        cilindro("botao", (rx - 0.6 + k * 0.3, ry - 0.21, z0 + 1.1), 0.06, 0.05, papel, 8, rot=(RX, 0, 0), bevel=0)
    cx("radio2", (rx + 0.55, ry + 0.15, z0 + 1.08), (0.6, 0.5, 0.36), verde, 0.03)
    cx("fone", (rx + 0.5, ry - 0.25, z0 + 0.95), (0.3, 0.1, 0.08), escuro, 0)
    toro("fone_aro", (rx + 0.5, ry - 0.25, z0 + 1.0), 0.14, 0.025, escuro, rot=(RX, 0, 0))
    coluna("antena_radio", rx - 0.65, ry + 0.3, z0 + 1.5, 0.02, 1.2, metal, 4, bevel=0)
    # gerador de manivela num tripé
    gx_, gy_ = rx + 0.4, ry - 1.2
    for k in range(3):
        a = k / 3 * math.tau
        barra("gerador_pe", (gx_ + math.cos(a) * 0.35, gy_ + math.sin(a) * 0.35, z0), (gx_, gy_, z0 + 0.6), 0.03, metal, 4)
    cx("gerador", (gx_, gy_, z0 + 0.75), (0.4, 0.3, 0.32), verde, 0.03)
    for s in (-1, 1):
        cx("manivela", (gx_ + s * 0.28, gy_, z0 + 0.85), (0.05, 0.05, 0.3), metal, 0, rot=(0, 0, 0))
    # carretel de fio telefônico
    for s in (-1, 1):
        cx("carretel_pe", (rx + 1.3, ry - 0.9 + s * 0.25, z0 + 0.3), (0.08, 0.08, 0.6), madeira, 0)
    roda("carretel", rx + 1.3, ry - 0.9, z0 + 0.5, 0.28, 0.4, escuro, 10)
    for s in (-1, 1):
        roda("carretel_aba", rx + 1.3 + s * 0.2, ry - 0.9, z0 + 0.5, 0.36, 0.04, madeira, 10)
    # mastro telescópico com estais e antena de fio até o mastro de madeira do outro lado
    ax_, ay_ = 5.6, 4.6
    coluna("mastro_antena", ax_, ay_, z0, 0.1, 3.5, metal, 8, bevel=0)
    coluna("mastro_antena2", ax_, ay_, z0 + 3.5, 0.07, 3.3, metal, 8, bevel=0)
    for k in range(3):
        a = k / 3 * math.tau + 0.4
        p = (ax_ + math.cos(a) * 1.3, ay_ + math.sin(a) * 1.3, z0 + 0.03)
        barra("estai", (ax_, ay_, z0 + 5.5), p, 0.012, metal, 4)
        cx("estaca", p, (0.1, 0.1, 0.18), madeira, 0)
    bx_, by_ = -6.2, 6.0
    coluna("poste_antena", bx_, by_, z0, 0.12, 5.4, madeira, 6, bevel=0)
    cx("poste_trave", (bx_, by_, z0 + 5.2), (0.7, 0.1, 0.1), madeira, 0)
    barra("fio_antena", (bx_, by_, z0 + 5.25), (ax_, ay_, z0 + 6.6), 0.02, escuro, 4)
    barra("fio_descida", ((bx_ + ax_) / 2 + 2.0, (by_ + ay_) / 2, z0 + 5.8), (rx - 0.65, ry + 0.3, z0 + 2.6), 0.015,
          escuro, 4)

    # barraca de suprimentos à esquerda da frente (boca para +X) com caixotes
    montar(lambda: barraca(lona, madeira, escuro, 2.6, 3.0, 2.0, corda=0.45), -4.9, -2.4, z0, RX)
    for (x, y, z, rz) in ((-3.4, -1.4, 0, 0.1), (-3.5, -0.5, 0, -0.2), (-3.45, -0.95, 0.6, 0.0)):
        caixote(x, y, z0 + z, 0.9, madeira, verde, rz=rz)
    tambor(-5.8, -5.4, z0, verde, escuro)
    tambor(-5.2, -5.7, z0, verde, escuro)
    for k in range(4):
        cx("galao", (-4.4 + k * 0.32, -5.6, z0 + 0.3), (0.28, 0.16, 0.6), verde, 0.03)

    # ninho de sacos de areia com metralhadora na frente à direita e mureta de sacos na entrada
    anel_sacos(4.4, -4.2, 1.2, z0, saco, camadas=2, abertura=math.pi / 2)
    cx("tripe", (4.4, -4.2, z0 + 0.55), (0.1, 0.1, 0.5), escuro, 0)
    cilindro("metralhadora", (4.4, -4.6, z0 + 0.85), 0.07, 1.1, escuro, 8, rot=(math.radians(80), 0, 0), bevel=0)
    sacos(-2.6, -6.4, -0.9, -6.4, z0, saco, camadas=2)
    sacos(0.9, -6.4, 2.6, -6.4, z0, saco, camadas=2)
    lampiao(1.2, -5.9, z0, madeira, escuro, papel, alt=2.4)
    lampiao(2.8, 1.2, z0, madeira, escuro, papel, alt=2.4)
    # motocicleta de estafeta com carro lateral, estacionada na frente
    def moto():
        for y in (-0.55, 0.55):
            roda("moto_roda", 0, y, 0.32, 0.3, 0.1, escuro, 12)
        cx("moto_tanque", (0, -0.1, 0.62), (0.22, 0.6, 0.22), verde, 0.05)
        cx("moto_selim", (0, 0.3, 0.68), (0.2, 0.35, 0.08), escuro, 0.02)
        barra("moto_garfo", (0, -0.55, 0.32), (0, -0.4, 0.8), 0.03, metal, 4)
        cx("moto_guidao", (0, -0.4, 0.82), (0.55, 0.04, 0.04), metal, 0)
        cx("moto_motor", (0, 0.0, 0.38), (0.2, 0.4, 0.22), metal, 0.03)
        prisma("moto_carro", [(-0.25, 0), (0.25, 0), (0.3, 0.35), (-0.3, 0.35)], -0.55, 0.6, verde,
               pos=(0.75, 0, 0.25), bevel=0.06)
        roda("moto_roda", 1.05, 0.15, 0.27, 0.25, 0.1, escuro, 10)
        cx("moto_braco", (0.4, 0.1, 0.3), (0.6, 0.06, 0.06), metal, 0)
    montar(moto, -1.6, -5.0, z0, math.radians(-35))
    # lanterna de sinais num tripé
    for k in range(3):
        a = k / 3 * math.tau
        barra("sinal_pe", (-3.6 + math.cos(a) * 0.35, -4.3 + math.sin(a) * 0.35, z0), (-3.6, -4.3, z0 + 1.1), 0.03,
              madeira, 4)
    cilindro("sinal", (-3.6, -4.38, z0 + 1.28), 0.2, 0.4, verde, 10, rot=(RX, 0, 0), bevel=0.02)
    cilindro("sinal_lente", (-3.6, -4.59, z0 + 1.28), 0.16, 0.03, papel, 10, rot=(RX, 0, 0), bevel=0)
    caixote(1.2, -3.6, z0, 0.8, madeira, verde, rz=0.4)
    caixote(2.0, -3.4, z0, 0.8, madeira, verde, rz=0.1)
    # bicicleta do estafeta encostada na mesa de rádio
    for s in (-1, 1):
        roda("bici_roda", 3.1, ry + s * 0.45, z0 + 0.38, 0.36, 0.05, escuro, 12)
    barra("bici_quadro", (3.1, ry - 0.45, z0 + 0.38), (3.1, ry + 0.2, z0 + 0.8), 0.03, verde, 4)
    barra("bici_quadro", (3.1, ry + 0.45, z0 + 0.38), (3.1, ry + 0.2, z0 + 0.8), 0.03, verde, 4)
    barra("bici_quadro", (3.1, ry - 0.45, z0 + 0.38), (3.1, ry - 0.35, z0 + 0.85), 0.03, verde, 4)
    cx("bici_guidao", (3.1, ry - 0.35, z0 + 0.88), (0.45, 0.04, 0.04), escuro, 0)
    return juntar("predio_command_1")


def predio_command_5():
    """Faixa 5: centro de comando fortificado meio enterrado num aterro, torre de operações envidraçada,
    radar parabólico, radome, mastros de antena com luzes de balizamento e entrada de abrigo blindada."""
    concreto = mat("concreto", "#a09d91", 0.9)
    concreto2 = mat("concreto2", "#77746a", 0.9)
    oliva = mat("oliva", "#5f6a45", 0.7, 0.1)
    metal = mat("metal", "#c0c4c8", 0.35, 0.7)
    vidro = mat("vidro", "#2b3440", 0.2, 0.3)
    terra = mat("terra", "#7d8a52", 1.0)
    saco = mat("saco", "#b9a77a", 1.0)
    luz = mat("luz", "#ff5a3c", 0.4, 0.0, 0.9)

    bloco("base", 0, 0, 0, 14, 14, 0.35, concreto2, 0.1)
    z0 = 0.35
    # aterro gramado cobrindo a metade de trás
    ay0, ay1, ah = -1.2, 6.9, 2.2
    malha("aterro", [(-6.9, ay0, 0), (6.9, ay0, 0), (6.9, ay1, 0), (-6.9, ay1, 0), (-5.6, ay0 + 1.5, ah),
                     (5.6, ay0 + 1.5, ah), (5.6, ay1 - 0.6, ah), (-5.6, ay1 - 0.6, ah)],
          [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], terra, pos=(0, 0, z0), bevel=0.1)
    zA = z0 + ah

    # bloco de comando saindo do aterro: concreto chanfrado com frestas
    cx_, cy_, cw, cd, ch = -0.6, 3.6, 8.6, 4.0, 2.4
    bloco("comando", cx_, cy_, zA - 0.3, cw, cd, ch + 0.3, concreto, 0.25)
    zC = zA + ch
    bloco("comando_laje", cx_, cy_, zC, cw + 0.5, cd + 0.5, 0.45, concreto2, 0.15)
    for k in range(6):
        x = cx_ - cw / 2 + 0.9 + k * (cw - 1.8) / 5
        if abs(x - cx_) < 1.8:
            continue
        caixa("fresta", (x, cy_ - cd / 2 - 0.03, zA + 1.2), (0.9, 0.1, 0.3), vidro, 0)
        caixa("fresta_aba", (x, cy_ - cd / 2 - 0.15, zA + 1.45), (1.1, 0.3, 0.1), concreto2, 0.02)
    for y in (cy_ - 1.0, cy_ + 1.0):
        caixa("fresta", (cx_ + cw / 2 + 0.03, y, zA + 1.2), (0.1, 0.9, 0.3), vidro, 0)

    # torre de operações no meio, com faixa envidraçada inclinada no topo
    ox, oy = cx_, cy_ - 0.6
    bloco("torre_ops", ox, oy, zA - 0.3, 3.0, 2.8, 4.6, concreto, 0.15)
    zo = zA + 4.3
    bloco("torre_ops_cinta", ox, oy, zo - 0.15, 3.3, 3.1, 0.2, concreto2, 0.04)
    prisma("torre_ops_vidro", [(-1.6, 0), (1.6, 0), (1.85, 1.1), (-1.85, 1.1)], oy - 1.4, oy + 1.4, vidro,
           pos=(ox, 0, zo + 0.05), bevel=0.02)
    prisma_x("torre_ops_vidro2", [(-1.5, 0), (1.5, 0), (1.75, 1.1), (-1.75, 1.1)], ox - 1.55, ox + 1.55, vidro,
             pos=(0, oy, zo + 0.05), bevel=0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            barra("torre_ops_pilar", (ox + sx * 1.55, oy + sy * 1.35, zo + 0.05), (ox + sx * 1.82, oy + sy * 1.62, zo + 1.15),
                  0.06, concreto2, 4)
    bloco("torre_ops_teto", ox, oy, zo + 1.15, 4.1, 3.9, 0.3, concreto2, 0.08)
    bloco("torre_ops_casinha", ox + 0.8, oy + 0.6, zo + 1.45, 1.1, 1.0, 0.7, concreto, 0.05)
    for (dx, dy, h) in ((-1.4, -1.3, 2.6), (-1.0, 1.4, 1.8)):
        coluna("chicote", ox + dx, oy + dy, zo + 1.45, 0.03, h, metal, 4, bevel=0)
    esfera("luz_torre", (ox - 1.4, oy - 1.3, zo + 4.1), 0.12, luz, 8, 5)

    # radar parabólico grande à direita sobre um pedestal, virado para a frente/direita
    rx, ry = 4.2, 3.0

    def radar():
        coluna("radar_pedestal", 0, 0, 0, 0.9, 1.6, concreto, 12, bevel=0.06, raio2=0.7)
        coluna("radar_giro", 0, 0, 1.6, 0.6, 0.35, oliva, 12, bevel=0.03)
        cx("radar_garfo", (0, 0.1, 2.25), (1.0, 0.5, 0.9), oliva, 0.05)
        el = math.radians(32)
        a = -(RX + el)
        m_ = (0, -math.cos(el), math.sin(el))
        c = (0, -0.1, 3.4)

        def ao_longo(t):
            return (c[0], c[1] + m_[1] * t, c[2] + m_[2] * t)
        bpy.ops.mesh.primitive_cone_add(vertices=24, radius1=1.9, radius2=0.42, depth=0.7, location=c,
                                        rotation=(a, 0, 0))
        o = bpy.context.object
        o.name = "radar_prato"
        aplicar(o, metal, 0.02)
        cilindro("radar_aro", ao_longo(0.35), 1.95, 0.12, oliva, 24, rot=(a, 0, 0), bevel=0)
        for k in range(4):
            ang = k / 4 * math.tau + math.pi / 4
            p0 = ao_longo(0.4)
            off = (math.cos(ang) * 1.75, math.sin(ang) * 1.75)
            # hastes do alimentador: do aro até a cabeça
            base = (p0[0] + off[0], p0[1] + off[1] * math.sin(el), p0[2] + off[1] * math.cos(el))
            barra("radar_haste", base, ao_longo(1.7), 0.025, oliva, 4)
        esfera("radar_cabeca", ao_longo(1.75), 0.2, oliva, 8, 5)
        cx("radar_contrapeso", (0, 0.75, 3.0), (0.8, 0.5, 0.6), oliva, 0.04)
    montar(radar, rx, ry, zA, math.radians(25))

    # radome (esfera de proteção da antena) no canto de trás à esquerda, sobre o aterro
    dx_, dy_ = -4.9, 4.6
    coluna("radome_base", dx_, dy_, zA, 1.35, 1.0, concreto, 12, bevel=0.05)
    esfera("radome", (dx_, dy_, zA + 1.6), 1.55, metal, 18, 12)
    coluna("radome_cinta", dx_, dy_, zA + 1.0, 1.42, 0.25, concreto2, 16, bevel=0)

    # mastros de antena em treliça com luzes de balizamento
    for (mx, my, alt) in ((-6.0, 6.3, 10.2), (2.4, 6.2, 8.2)):
        bloco("mastro_base", mx, my, zA - 0.4, 0.9, 0.9, 0.5, concreto, 0.05)
        mastro_trelica(mx, my, zA + 0.1, alt, metal, r=0.3, passo=0.95)
        esfera("baliza", (mx, my, zA + 0.1 + alt + 1.9), 0.16, luz, 8, 5)
        for f in (0.5, 0.85):
            esfera("baliza", (mx + 0.3, my, zA + 0.1 + alt * f), 0.11, luz, 6, 4)
        for k in range(3):
            a = k / 3 * math.tau + 0.9
            p = (mx + math.cos(a) * 0.85, my + math.sin(a) * 0.55, zA + 0.03)
            barra("estai", (mx, my, zA + 0.1 + alt * 0.75), p, 0.012, metal, 4)
    for k in range(4):
        cx("antena_braco", (2.4, 6.2, zA + 6.2 + k * 0.55), (1.6 - k * 0.3, 0.05, 0.05), metal, 0)

    # entrada do abrigo: pórtico blindado no talude da frente, muros de ala e rampa
    ex, ey = -0.6, ay0 + 0.5
    prisma_x("portico", [(-1.2, 0), (1.0, 0), (1.0, 3.0), (-0.6, 3.0)], ex - 2.1, ex + 2.1, concreto,
             pos=(0, ey, z0), bevel=0.15)
    bloco("portico_laje", ex, ey + 0.2, z0 + 3.0, 4.6, 2.2, 0.4, concreto2, 0.1)
    caixa("portico_vao", (ex, ey - 1.21, z0 + 1.15), (2.6, 0.1, 2.3), vidro, 0)
    for sx in (-1, 1):
        caixa("porta_blast", (ex + sx * 0.66, ey - 1.3, z0 + 1.1), (1.22, 0.14, 2.15), oliva, 0.04)
        for k in range(3):
            caixa("porta_reforco", (ex + sx * 0.66, ey - 1.39, z0 + 0.4 + k * 0.7), (1.1, 0.05, 0.1), concreto2, 0)
        cx("porta_dobradica", (ex + sx * 1.3, ey - 1.35, z0 + 1.1), (0.12, 0.12, 2.0), metal, 0)
        prisma("muro_ala", [(-0.25, 0), (0.25, 0), (0.25, 2.6), (-0.25, 2.6)], -4.0, 0.0, concreto2,
               pos=(ex + sx * 2.35, ey - 1.0, z0), bevel=0.06)
    caixa("luz_portico", (ex, ey - 1.25, z0 + 2.6), (0.5, 0.15, 0.14), luz, 0)
    bloco("rampa", ex, ey - 3.3, z0, 4.4, 4.4, 0.06, concreto, 0.02)
    for k in range(6):
        bloco("faixa_rampa", ex, ey - 1.8 - k * 0.6, z0 + 0.06, 3.4, 0.12, 0.01, concreto2, 0)
    # cancela e guarita na entrada da rampa
    bloco("guarita", ex + 3.6, -5.2, z0, 1.4, 1.4, 2.0, concreto, 0.08)
    bloco("guarita_teto", ex + 3.6, -5.2, z0 + 2.0, 1.8, 1.8, 0.2, concreto2, 0.04)
    caixa("guarita_vidro", (ex + 3.6, -5.92, z0 + 1.35), (1.0, 0.06, 0.55), vidro, 0)
    caixa("guarita_vidro", (ex + 4.32, -5.2, z0 + 1.35), (0.06, 1.0, 0.55), vidro, 0)
    bloco("cancela_pe", ex + 2.6, -5.9, z0, 0.35, 0.35, 0.95, concreto2, 0.03)
    for k in range(7):
        cx("cancela", (ex + 2.4 - k * 0.4, -5.9, z0 + 0.95), (0.4, 0.1, 0.12), luz if k % 2 else metal, 0)

    # ninhos de sacos de areia nos cantos da frente, jipe, gerador e tanques de combustível
    for (nx, ny) in ((-5.6, -5.4), (5.6, -0.3)):
        anel_sacos(nx, ny, 1.0, z0, saco, camadas=2, abertura=math.pi / 2)
        cx("tripe", (nx, ny, z0 + 0.55), (0.1, 0.1, 0.5), oliva, 0)
        cilindro("metralhadora", (nx, ny - 0.4, z0 + 0.85), 0.07, 1.1, oliva, 8, rot=(math.radians(80), 0, 0), bevel=0)
    montar(lambda: jipe(oliva, vidro, vidro, 1.0), -4.2, -2.6, z0, math.radians(30))
    bloco("gerador", 5.6, -3.4, z0, 1.3, 2.0, 1.1, oliva, 0.06)
    for k in range(3):
        caixa("gerador_grade", (6.27, -4.0 + k * 0.6, z0 + 0.6), (0.04, 0.4, 0.6), concreto2, 0)
    coluna("gerador_escape", 5.4, -2.7, z0 + 1.1, 0.08, 0.7, metal, 6, bevel=0)
    for y in (-5.4, -6.3):
        cilindro("tanque_comb", (5.3, y, z0 + 0.55), 0.4, 2.0, metal, 12, rot=(0, RX, 0), bevel=0.03)
        for sx in (-1, 1):
            cx("tanque_berco", (5.3 + sx * 0.6, y, z0 + 0.18), (0.15, 0.7, 0.36), concreto2, 0)
    # postes de iluminação
    for x in (-2.9, 1.7):
        coluna("poste", x, -6.4, z0, 0.07, 3.0, concreto2, 6, bevel=0)
        caixa("poste_braco", (x, -6.2, z0 + 3.0), (0.06, 0.5, 0.06), concreto2, 0)
        coluna("luminaria", x, -5.95, z0 + 2.75, 0.22, 0.25, metal, 8, bevel=0, raio2=0.08)
    return juntar("predio_command_5")


MODELOS = {
    "predio_barracks_1": predio_barracks_1,
    "predio_barracks_5": predio_barracks_5,
    "predio_artillery_1": predio_artillery_1,
    "predio_artillery_5": predio_artillery_5,
    "predio_tankfactory_1": predio_tankfactory_1,
    "predio_tankfactory_5": predio_tankfactory_5,
    "predio_defense_1": predio_defense_1,
    "predio_defense_5": predio_defense_5,
    "predio_command_1": predio_command_1,
    "predio_command_5": predio_command_5,
}
