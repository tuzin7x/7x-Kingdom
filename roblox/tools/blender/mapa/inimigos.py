# 7x Kingdom — mapa-múndi: acampamentos inimigos (milícia, comboio, casamata, colosso), o chefão do dia
# (trem blindado) e o vilarejo libertado. Frente em -Y (ver base.py), chão em z = 0, 1 unidade = 1 stud.
# Os acampamentos ficam sobre uma mancha de terra queimada com um aro vermelho-escuro discreto, para serem
# lidos como hostis de longe. Tudo genérico: sem bandeiras, textos, símbolos nacionais ou insígnias.
# Os mastros vazios ficam nos pontos onde o World.luau põe a flâmula vermelha (o jogo coloca o pano).
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import (aplicar, caixa, cilindro, coluna, esfera, juntar, malha, mat)  # noqa: E402


# ---------------------------------------------------------------- utilidades deste arquivo
def cx(nome, pos, tam, m, bevel=0.04, rot=(0, 0, 0), seg=1):
    """Caixa com chanfro de poucos segmentos (detalhes pequenos e repetidos, poupa triângulos)."""
    o = caixa(nome, pos, tam, m, bevel, rot)
    for md in o.modifiers:
        md.segments = seg
    return o


def montar(func, x, y, z=0.0, rz=0.0):
    """Roda func() (que monta algo na origem, de frente para -Y) e move/gira tudo o que ela criou."""
    antes = set(bpy.context.scene.objects)
    func()
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, "Z")
    for o in list(bpy.context.scene.objects):
        if o not in antes:
            o.matrix_world = M @ o.matrix_world


def toro(nome, pos, raio, espessura, m, rot=(0, 0, 0), lados=8):
    bpy.ops.mesh.primitive_torus_add(major_radius=raio, minor_radius=espessura, major_segments=lados,
                                     minor_segments=3, location=pos, rotation=rot)
    o = bpy.context.object
    o.name = nome
    return aplicar(o, m, 0)


def esc(nome, pos, raio, m, seg=8, aneis=5, sz=1.0, meia=False):
    """Esfera de poucos lados, achatada em Z por sz (copas, pedras, cabeças)."""
    o = esfera(nome, pos, raio, m, seg, aneis, meia)
    o.scale = (1, 1, sz)
    return o


def sacos(x0, y0, x1, y1, z0, m, m2=None, camadas=2, comp=0.85):
    """Fileira de sacos de areia de (x0,y0) a (x1,y1), em camadas desencontradas."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    rz = math.atan2(dy, dx)
    n = max(1, round(L / comp))
    for c in range(camadas):
        k = n - (c % 2)
        for i in range(k):
            f = (i + 0.5 + (c % 2) * 0.5) / n
            mm = m2 if (m2 is not None and (i + c) % 2) else m
            cx("saco", (x0 + dx * f, y0 + dy * f, z0 + 0.17 + c * 0.3), (comp * 0.98, 0.5, 0.34), mm, 0.12,
               rot=(0, 0, rz))


def arco_sacos(x, y, raio, a0, a1, z0, m, m2=None, camadas=2, comp=0.85):
    """Arco de sacos de areia em volta de (x, y), do ângulo a0 ao a1 (rad)."""
    n = max(2, round(abs(a1 - a0) * raio / comp))
    for c in range(camadas):
        k = n - (c % 2)
        for i in range(k):
            a = a0 + (a1 - a0) * (i + 0.5 + (c % 2) * 0.5) / n
            mm = m2 if (m2 is not None and (i + c) % 2) else m
            cx("saco", (x + math.cos(a) * raio, y + math.sin(a) * raio, z0 + 0.17 + c * 0.3),
               (comp * 1.02, 0.5, 0.34), mm, 0.12, rot=(0, 0, a + math.pi / 2))


def arame(x0, y0, x1, y1, z0, poste, fio, passo=0.34):
    """Cerca de arame farpado em espiral (concertina) com estacas de madeira."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    rz = math.atan2(dy, dx)
    n = max(2, int(L / 2.2) + 1)
    for i in range(n):
        f = i / (n - 1)
        coluna("estaca", x0 + dx * f, y0 + dy * f, z0, 0.08, 1.1, poste, 6, bevel=0)
    m = max(2, int(L / passo))
    for i in range(m):
        f = (i + 0.5) / m
        toro("concertina", (x0 + dx * f, y0 + dy * f, z0 + 0.45), 0.38, 0.03, fio,
             rot=(0, math.pi / 2 + 0.25, rz))
    caixa("fio", ((x0 + x1) / 2, (y0 + y1) / 2, z0 + 0.95), (L, 0.04, 0.04), fio, 0, rot=(0, 0, rz))


def caixote(x, y, z0, s, m, faixa, rz=0.0):
    """Caixote de munição com tampa."""
    cx("caixote", (x, y, z0 + s * 0.3), (s, s * 0.6, s * 0.6), m, 0.05, rot=(0, 0, rz))
    cx("tampa", (x, y, z0 + s * 0.62), (s * 1.04, s * 0.64, s * 0.06), faixa, 0.02, rot=(0, 0, rz))


def tambor(x, y, z0, m, faixa, deitado=False, rz=0.0):
    if deitado:
        r = (math.pi / 2, 0, rz)
        cilindro("tambor", (x, y, z0 + 0.32), 0.32, 0.95, m, 10, rot=r, bevel=0.02)
        for d in (-0.18, 0.18):
            cilindro("aro", (x + math.sin(rz) * d * -1, y + math.cos(rz) * d, z0 + 0.32), 0.335, 0.06, faixa, 10,
                     rot=r, bevel=0)
        return
    coluna("tambor", x, y, z0, 0.32, 0.95, m, 10, bevel=0.02)
    coluna("aro", x, y, z0 + 0.3, 0.335, 0.06, faixa, 10, bevel=0)
    coluna("aro", x, y, z0 + 0.65, 0.335, 0.06, faixa, 10, bevel=0)


def ruido(rng, n=3):
    """Função suave de ângulo (soma de senos com fases sorteadas) para bordas irregulares."""
    fases = [(rng.uniform(0, math.tau), rng.uniform(0.5, 1.0)) for _ in range(n)]
    return lambda a: sum(math.sin(a * (k + 2) + f) * p / (k + 2) for k, (f, p) in enumerate(fases))


def mancha(nome, x, y, z0, rx, ry, alt, m, n=28, irreg=0.12, seed=1, bevel=0.08):
    """Placa baixa de contorno irregular (chão de terra, grama, cinzas): prisma com topo plano."""
    rng = random.Random(seed)
    f = ruido(rng)
    vs = []
    for i in range(n):
        a = i / n * math.tau
        k = 1 + irreg * f(a) * 2.2
        vs.append((math.cos(a) * rx * k, math.sin(a) * ry * k, 0))
    vs += [(px, py, alt) for px, py, _ in vs]
    fs = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        fs.append((i, j, n + j, n + i))
    return malha(nome, vs, fs, m, (x, y, z0), bevel=bevel)


def mancha_lateral(x, y, z, rx, rz_, lado, inclin, m, seed=1):
    """Mancha irregular fina colada numa face lateral (normal ±Y inclinada para cima em inclin rad)."""
    o = mancha("camo", 0, 0, 0, rx, rz_, 0.05, m, n=9, irreg=0.22, seed=seed, bevel=0)
    o.rotation_euler = ((-math.pi / 2 + inclin) if lado > 0 else (math.pi / 2 - inclin), 0, 0)
    o.location = (x, y, z)
    return o


def mancha_normal(pos, normal, rx, ry, m, seed=1):
    """Mancha irregular fina com a face virada para a direção normal (camuflagem em superfícies curvas)."""
    o = mancha("camo", 0, 0, -0.02, rx, ry, 0.07, m, n=10, irreg=0.22, seed=seed, bevel=0)
    o.rotation_euler = Vector(normal).normalized().to_track_quat("Z", "Y").to_euler()
    o.location = pos
    return o


def chao_hostil(raio, terra, aro, cinza, seed=3, manchas=5):
    """Mancha de terra queimada com aro vermelho-escuro discreto e borrões de cinza. Topo em z ≈ 0.24."""
    mancha("aro", 0, 0, 0, raio, raio, 0.12, aro, n=32, irreg=0.045, seed=seed, bevel=0.05)
    mancha("terra", 0, 0, 0, raio - 0.55, raio - 0.55, 0.24, terra, n=32, irreg=0.045, seed=seed, bevel=0.1)
    rng = random.Random(seed + 10)
    for i in range(manchas):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.35, 0.7) * raio
        r = rng.uniform(0.7, 1.4)
        mancha("cinza", math.cos(a) * d, math.sin(a) * d, 0.2, r, r * rng.uniform(0.6, 1.0), 0.06, cinza,
               n=10, irreg=0.2, seed=seed + i, bevel=0)
    return 0.24


def mastro(x, y, z0, alt, madeira, metal):
    """Mastro vazio (o jogo pendura a flâmula), com base de pedras e ponta de metal."""
    coluna("mastro_base", x, y, z0, 0.35, 0.3, metal, 6, bevel=0.03, raio2=0.25)
    coluna("mastro", x, y, z0 + 0.3, 0.09, alt, madeira, 6, bevel=0)
    coluna("mastro_ponta", x, y, z0 + 0.3 + alt, 0.12, 0.25, metal, 6, bevel=0, raio2=0.02)


def arco(nome, x, y, z0, larg, comp, alt, m, lados=8, bevel=0.03):
    """Abóbada (meio cilindro elíptico) ao longo de Y: lonas de caminhão, telhados curvos."""
    pts = [(-math.cos(math.pi * i / lados) * larg / 2, alt * math.sin(math.pi * i / lados)) for i in range(lados + 1)]
    c = comp / 2
    vs = [(px, -c, pz) for px, pz in pts] + [(px, c, pz) for px, pz in pts]
    n = lados + 1
    fs = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1)), (0, n, 2 * n - 1, n - 1)]
    for i in range(lados):
        fs.append((i + 1, i, n + i, n + i + 1))
    return malha(nome, vs, fs, m, (x, y, z0), bevel=bevel)


def tronco_piramide(nome, x, y, z0, cx_, cy_, alt, m, ix, iy, bevel=0.05, rz=0.0):
    """Bloco com laterais inclinadas (blindagem): base cx_ × cy_, topo encolhido ix/iy de cada lado."""
    a, b = cx_ / 2, cy_ / 2
    vs = [(-a, -b, 0), (a, -b, 0), (a, b, 0), (-a, b, 0),
          (-a + ix, -b + iy, alt), (a - ix, -b + iy, alt), (a - ix, b - iy, alt), (-a + ix, b - iy, alt)]
    fs = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return malha(nome, vs, fs, m, (x, y, z0), rz=rz, bevel=bevel)


def soldado(farda, pele, escuro, arma=True, s=1.0):
    """Soldado simples de pé na origem, de frente para -Y (cerca de 1,8 de altura)."""
    for sx in (-1, 1):
        cx("perna", (sx * 0.13 * s, 0, 0.38 * s), (0.2 * s, 0.24 * s, 0.76 * s), farda, 0.04)
        cx("bota", (sx * 0.13 * s, -0.04 * s, 0.07 * s), (0.22 * s, 0.32 * s, 0.14 * s), escuro, 0.03)
        cx("braco", (sx * 0.38 * s, 0, 1.05 * s), (0.16 * s, 0.2 * s, 0.6 * s), farda, 0.04, rot=(0.2, sx * -0.1, 0))
    cx("tronco", (0, 0, 1.08 * s), (0.56 * s, 0.32 * s, 0.66 * s), farda, 0.06)
    cx("cinto", (0, 0, 0.8 * s), (0.6 * s, 0.36 * s, 0.1 * s), escuro, 0.02)
    esc("cabeca", (0, 0, 1.56 * s), 0.17 * s, pele, 8, 5)
    esc("capacete", (0, 0, 1.62 * s), 0.23 * s, farda, 8, 4, sz=0.8, meia=True)
    if arma:
        cx("fuzil", (0.22 * s, -0.22 * s, 1.1 * s), (0.07 * s, 0.07 * s, 1.15 * s), escuro, 0, rot=(0.3, 0.5, 0))


def fogueira(madeira, pedra, fogo, escuro):
    """Fogueira com anel de pedras, lenha em pirâmide, chamas e um caldeirão no tripé."""
    for i in range(9):
        a = i / 9 * math.tau
        cx("pedra", (math.cos(a) * 0.75, math.sin(a) * 0.75, 0.12), (0.32, 0.26, 0.24), pedra, 0.07,
           rot=(0, 0, a + 0.3))
    coluna("brasa", 0, 0, 0, 0.55, 0.08, fogo, 8, bevel=0)
    for i in range(4):
        a = i / 4 * math.tau + 0.4
        cilindro("lenha", (math.cos(a) * 0.25, math.sin(a) * 0.25, 0.35), 0.08, 0.9, madeira, 6,
                 rot=(math.sin(a) * 0.6, -math.cos(a) * 0.6, 0), bevel=0)
    coluna("chama", 0, 0, 0.05, 0.38, 1.0, fogo, 6, bevel=0, raio2=0.02)
    coluna("chama", 0.18, 0.1, 0.05, 0.22, 0.7, fogo, 5, bevel=0, raio2=0.02)
    coluna("chama", -0.16, -0.08, 0.05, 0.2, 0.6, fogo, 5, bevel=0, raio2=0.02)
    # tripé com caldeirão ao lado
    for i in range(3):
        a = i / 3 * math.tau
        cx("tripe", (1.3 + math.cos(a) * 0.3, math.sin(a) * 0.3, 0.6), (0.06, 0.06, 1.3), madeira, 0,
           rot=(math.sin(a) * 0.35, -math.cos(a) * 0.35, 0))
    coluna("caldeirao", 1.3, 0, 0.35, 0.28, 0.4, escuro, 8, bevel=0.03, raio2=0.22)


def tenda(lona, escuro, madeira, larg=2.6, comp=3.2, alt=1.9):
    """Barraca canadense (duas águas até o chão) de frente para -Y, com a entrada aberta."""
    w, c = larg / 2, comp / 2
    vs = [(-w, -c, 0), (w, -c, 0), (0, -c, alt), (-w, c, 0), (w, c, 0), (0, c, alt)]
    fs = [(5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (3, 0, 2, 5)]
    malha("tenda", vs, fs, lona, bevel=0.04)
    # fundo e entrada escura, abas abertas para os lados
    malha("tenda_fundo", [(-w * 0.95, 0, 0), (w * 0.95, 0, 0), (0, 0, alt * 0.95)], [(0, 1, 2)], escuro,
          pos=(0, -c + 0.05, 0), bevel=0)
    for sx in (-1, 1):
        malha("aba", [(0, 0, 0), (sx * w * 0.55, -0.45, 0), (0, 0, alt)], [(0, 1, 2), (2, 1, 0)], lona,
              pos=(sx * w * 0.02, -c, 0), bevel=0)
    coluna("vara", 0, -c - 0.02, 0, 0.05, alt + 0.25, madeira, 5, bevel=0)
    coluna("vara", 0, c + 0.02, 0, 0.05, alt + 0.25, madeira, 5, bevel=0)
    cx("cumeeira", (0, 0, alt + 0.02), (0.08, comp + 0.1, 0.08), madeira, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("estaca", (sx * (w + 0.35), sy * (c - 0.3), 0.15), (0.06, 0.06, 0.3), madeira, 0)


# ---------------------------------------------------------------- milícia rebelde
def mapa_mon_militia():
    terra = mat("terra", "#6f5a43", 1.0)
    aro = mat("aro", "#6b1f1a", 0.9)
    lona = mat("lona", "#7d7550", 0.9)
    madeira = mat("madeira", "#6b4a2a", 0.85)
    saco = mat("saco", "#b8a57a", 1.0)
    escuro = mat("escuro", "#2f2c27", 0.85)
    fogo = mat("fogo", "#ff8a2a", 0.5, emissao=3.0)
    farda = mat("farda", "#5c5640", 0.85)

    z0 = chao_hostil(7.5, terra, aro, escuro, seed=5, manchas=4)

    # duas barracas canadenses e uma barraca de comando maior no fundo
    montar(lambda: tenda(lona, escuro, madeira), -2.8, 1.4, z0, 0.35)
    montar(lambda: tenda(lona, escuro, madeira, 2.4, 3.0, 1.8), 3.2, -0.6, z0, -0.55)

    def tenda_comando():
        cx("parede", (0, 0, 0.6), (3.6, 2.8, 1.2), lona, 0.05)
        w, c, a = 1.95, 1.55, 1.3
        malha("teto", [(-w, -c, 0), (w, -c, 0), (w, c, 0), (-w, c, 0), (-w + 0.6, 0, a), (w - 0.6, 0, a)],
              [(0, 1, 5, 4), (2, 3, 4, 5), (1, 2, 5), (3, 0, 4), (3, 2, 1, 0)], lona, pos=(0, 0, 1.2), bevel=0.04)
        cx("porta", (0, -1.42, 0.55), (0.9, 0.06, 1.1), escuro, 0)
        for sx in (-1, 1):
            coluna("poste", sx * 1.9, -1.6, 0, 0.05, 1.5, madeira, 5, bevel=0)
        cx("toldo", (0, -1.95, 1.35), (2.8, 0.9, 0.06), lona, 0.02, rot=(-0.25, 0, 0))
        # mesa com mapa (folha clara) na frente da barraca
        cx("mesa", (1.0, -2.6, 0.7), (1.2, 0.7, 0.08), madeira, 0.02)
        for sx in (-1, 1):
            cx("pe_mesa", (1.0 + sx * 0.5, -2.6, 0.33), (0.07, 0.6, 0.66), madeira, 0)
        cx("mapa", (1.0, -2.6, 0.75), (0.8, 0.5, 0.02), saco, 0)
    montar(tenda_comando, 2.3, 4.2, z0, -0.2)

    # fogueira no centro com troncos de sentar
    montar(lambda: fogueira(madeira, escuro, fogo, escuro), -0.3, -2.9, z0)
    for a in (0.6, 2.3, 4.1):
        cilindro("banco", (-0.3 + math.cos(a) * 1.75, -2.9 + math.sin(a) * 1.75, z0 + 0.22), 0.22, 1.3, madeira, 8,
                 rot=(math.pi / 2, 0, a + math.pi / 2), bevel=0.02)

    # soldados: um de guarda na frente, um no fundo e dois junto ao fogo
    montar(lambda: soldado(farda, saco, escuro), 1.7, -4.6, z0, 0.2)
    montar(lambda: soldado(farda, saco, escuro), -1.8, 3.9, z0, 2.6)
    montar(lambda: soldado(farda, saco, escuro, arma=False), -1.9, -1.6, z0, -2.2)
    montar(lambda: soldado(farda, saco, escuro, arma=False), 1.3, -2.2, z0, 2.0)

    # trincheira de sacos de areia na frente e na lateral
    arco_sacos(0, 0, 6.4, math.radians(222), math.radians(285), z0, saco, terra, camadas=2)
    arco_sacos(0, 0, 6.3, math.radians(300), math.radians(345), z0, saco, terra, camadas=2)
    # metralhadora atrás dos sacos
    cx("mg_corpo", (1.3, -5.6, z0 + 0.95), (0.25, 0.8, 0.25), escuro, 0.03)
    cilindro("mg_cano", (1.3, -6.3, z0 + 0.98), 0.06, 0.9, escuro, 6, rot=(math.pi / 2, 0, 0), bevel=0)
    for sx in (-1, 1):
        cx("mg_pe", (1.3 + sx * 0.2, -5.7, z0 + 0.5), (0.05, 0.05, 0.9), escuro, 0, rot=(0.2, sx * 0.3, 0))

    # caixotes, tambores e cavalete de fuzis
    caixote(-4.7, -0.3, z0, 0.9, madeira, farda, 0.2)
    caixote(-3.8, -0.7, z0, 0.8, madeira, farda, -0.3)
    caixote(-4.3, -0.5, z0 + 0.55, 0.75, madeira, farda, 0.5)

    def vigia():
        a, h = 0.75, 3.3
        for sx in (-1, 1):
            for sy in (-1, 1):
                cx("perna", (sx * a, sy * a, h / 2), (0.18, 0.18, h), madeira, 0.02, rot=(sy * 0.04, -sx * 0.04, 0))
        for sy in (-1, 1):
            cx("x", (0, sy * a, h * 0.45), (0.08, 0.08, h * 0.75), madeira, 0, rot=(0, 0.55, 0))
            cx("x", (0, sy * a, h * 0.45), (0.08, 0.08, h * 0.75), madeira, 0, rot=(0, -0.55, 0))
        cx("piso", (0, 0, h + 0.08), (2.0, 2.0, 0.16), madeira, 0.03)
        for sx, sy, l, w in ((0, -1, 2.0, 0.1), (0, 1, 2.0, 0.1), (-1, 0, 0.1, 2.0), (1, 0, 0.1, 2.0)):
            cx("parapeito", (sx * 0.95, sy * 0.95, h + 0.45), (l, w, 0.6), lona, 0.02)
        for sx in (-1, 1):
            for sy in (-1, 1):
                cx("pilar", (sx * 0.9, sy * 0.9, h + 0.95), (0.1, 0.1, 1.6), madeira, 0)
        cilindro("teto", (0, 0, h + 2.0), 1.65, 0.7, lona, 4, rot=(0, 0, math.pi / 4), bevel=0.02, raio2=0.05)
        for sx in (-1, 1):
            cx("escada", (sx * 0.28, -a - 0.45, h / 2), (0.07, 0.07, h + 0.2), madeira, 0, rot=(-0.14, 0, 0))
        for i in range(5):
            hh = 0.5 + i * 0.6
            cx("degrau", (0, -a - 0.45 - (h / 2 - hh) * 0.14, hh), (0.56, 0.06, 0.06), madeira, 0)
        montar(lambda: soldado(farda, saco, escuro), 0.2, 0.1, h + 0.16, 0.3)
    montar(vigia, -4.4, -2.9, z0, 0.5)
    caixote(5.2, 2.2, z0, 0.9, madeira, farda, 0.4)
    tambor(4.6, 3.1, z0, farda, escuro)
    tambor(5.3, 3.4, z0, aro, escuro)
    tambor(4.9, 1.2, z0, farda, escuro, deitado=True, rz=0.9)
    for sx in (-1, 1):
        cx("cavalete", (-4.2 + sx * 0.6, 3.6, z0 + 0.45), (0.08, 0.08, 0.9), madeira, 0, rot=(0, sx * 0.15, 0))
    cx("cavalete_barra", (-4.2, 3.6, z0 + 0.85), (1.4, 0.08, 0.08), madeira, 0)
    for i in range(4):
        cx("fuzil", (-4.65 + i * 0.3, 3.75, z0 + 0.5), (0.06, 0.06, 1.0), escuro, 0, rot=(-0.25, 0, 0))
    # varal com roupa estendida entre duas estacas
    for x, y in ((-5.9, 0.6), (-5.4, 3.0)):
        coluna("estaca_varal", x, y, z0, 0.05, 1.6, madeira, 5, bevel=0)
    rz_v = math.atan2(2.4, 0.5)
    cx("varal", (-5.65, 1.8, z0 + 1.5), (2.45, 0.03, 0.03), escuro, 0, rot=(0, 0, rz_v))
    for i, m_ in enumerate((lona, saco, farda)):
        f = 0.25 + i * 0.25
        cx("roupa", (-5.9 + 0.5 * f, 0.6 + 2.4 * f, z0 + 1.2), (0.5, 0.04, 0.55), m_, 0, rot=(0, 0, rz_v))
    # mastro vazio no canto do fundo (o jogo pendura a flâmula vermelha)
    mastro(-4.8, 4.6, z0, 6.5, madeira, escuro)
    return juntar("mapa_mon_militia")


# ---------------------------------------------------------------- comboio de suprimentos
def caminhao(verde, lona, escuro, vidro, madeira):
    """Caminhão militar de 3 eixos com lona sobre a carroceria, na origem, de frente para -Y."""
    cx("chassi", (0, 0.2, 0.95), (1.7, 6.0, 0.3), escuro, 0.03)
    for y in (-2.0, 1.2, 2.35):
        for sx in (-1, 1):
            cilindro("pneu", (sx * 1.0, y, 0.55), 0.55, 0.42, escuro, 12, rot=(0, math.pi / 2, 0), bevel=0.06)
            cilindro("roda", (sx * 1.2, y, 0.55), 0.28, 0.06, verde, 8, rot=(0, math.pi / 2, 0), bevel=0)
    # capô, para-lamas e grade
    cx("capo", (0, -2.35, 1.5), (1.6, 1.3, 0.75), verde, 0.1, seg=2)
    cx("grade", (0, -3.02, 1.45), (1.3, 0.08, 0.6), escuro, 0.02)
    for sx in (-1, 1):
        cx("paralama", (sx * 1.0, -2.1, 1.2), (0.6, 1.4, 0.14), verde, 0.05, rot=(0.12, 0, 0))
        cx("estribo", (sx * 1.05, -1.1, 0.95), (0.5, 0.7, 0.08), escuro, 0.02)
        cilindro("farol", (sx * 0.62, -3.05, 1.75), 0.13, 0.12, vidro, 8, rot=(math.pi / 2, 0, 0), bevel=0)
    cx("parachoque", (0, -3.15, 1.0), (2.1, 0.2, 0.22), escuro, 0.03)
    # cabine com para-brisa, janelas e teto
    cx("cabine", (0, -1.05, 1.85), (2.1, 1.3, 1.45), verde, 0.1, seg=2)
    cx("teto_cabine", (0, -1.05, 2.62), (2.15, 1.4, 0.12), verde, 0.04)
    cx("para_brisa", (0, -1.72, 2.1), (1.75, 0.06, 0.6), vidro, 0.02)
    for sx in (-1, 1):
        cx("janela", (sx * 1.06, -1.05, 2.1), (0.06, 0.8, 0.5), vidro, 0.02)
        cx("espelho", (sx * 1.25, -1.55, 2.2), (0.08, 0.06, 0.3), escuro, 0)
    # carroceria com laterais baixas, lona em abóbada e cintas
    cx("piso", (0, 1.4, 1.25), (2.3, 3.7, 0.2), verde, 0.04)
    for sx in (-1, 1):
        cx("lateral", (sx * 1.1, 1.4, 1.6), (0.1, 3.7, 0.55), verde, 0.03)
    cx("tampa", (0, 3.22, 1.6), (2.3, 0.1, 0.55), verde, 0.03)
    arco("lona", 0, 1.4, 1.85, 2.3, 3.6, 1.25, lona, 8, bevel=0.04)
    for y in (0.15, 1.4, 2.65):
        arco("cinta", 0, 1.4 + (y - 1.4), 1.83, 2.38, 0.14, 1.3, escuro, 8, bevel=0)
    # estepe atrás da cabine e galões
    cilindro("estepe", (0, -0.25, 2.1), 0.45, 0.3, escuro, 12, rot=(math.pi / 2, 0, 0), bevel=0.04)
    for i in range(2):
        cx("galao", (1.25, 0.6 + i * 0.4, 1.35), (0.18, 0.32, 0.45), verde, 0.03)


def mapa_mon_convoy():
    terra = mat("terra", "#70593f", 1.0)
    aro = mat("aro", "#6b1f1a", 0.9)
    verde = mat("verde", "#5c5139", 0.7, 0.1)
    lona = mat("lona", "#8a7f5c", 0.95)
    escuro = mat("escuro", "#2d2b27", 0.85)
    vidro = mat("vidro", "#7f9fb0", 0.2, 0.2)
    madeira = mat("madeira", "#7a5432", 0.85)
    ferrugem = mat("ferrugem", "#8b3d24", 0.6, 0.3)

    z0 = chao_hostil(7.5, terra, aro, escuro, seed=8, manchas=3)

    # dois caminhões parados em coluna, na diagonal
    montar(lambda: caminhao(verde, lona, escuro, vidro, madeira), -2.7, 0.6, z0, 0.4)
    montar(lambda: caminhao(verde, lona, escuro, vidro, madeira), 2.9, -1.0, z0, 0.15)

    # pilhas de caixotes descarregados e tambores de combustível
    for x, y, z, rz in ((-3.6, -4.0, 0, 0.1), (-2.6, -4.3, 0, -0.1), (-3.1, -3.4, 0, 0.5), (-3.1, -4.1, 0.6, 0.2),
                        (-4.6, -2.9, 0, 0.3)):
        caixote(x, y, z0 + z, 1.0, madeira, verde, rz)
    cx("estrado", (-3.2, -3.9, z0 + 0.03), (2.6, 1.8, 0.08), madeira, 0.02)
    for i, (x, y) in enumerate(((4.3, 2.0), (5.0, 1.8), (4.65, 2.55), (5.35, 2.45), (4.0, 2.75))):
        tambor(x, y, z0, ferrugem if i % 2 == 0 else verde, escuro)
    tambor(3.7, 1.0, z0, ferrugem, escuro, deitado=True, rz=1.2)
    tambor(5.9, 0.9, z0, ferrugem, escuro, deitado=True, rz=0.2)
    # bomba manual de combustível em cima de um tambor
    cx("bomba", (5.0, 1.8, z0 + 1.2), (0.12, 0.12, 0.5), escuro, 0)
    cx("bomba_alavanca", (5.0, 1.8, z0 + 1.45), (0.5, 0.06, 0.06), escuro, 0, rot=(0, 0.4, 0))

    # barreira de sacos de areia e um posto de guarda com metralhadora
    arco_sacos(0, 0, 6.3, math.radians(195), math.radians(250), z0, lona, terra, camadas=2)
    arco_sacos(0, 0, 6.3, math.radians(20), math.radians(70), z0, lona, terra, camadas=2)
    cx("mg_corpo", (-5.0, -2.7, z0 + 0.95), (0.8, 0.25, 0.25), escuro, 0.03, rot=(0, 0, 0.5))
    cilindro("mg_cano", (-5.6, -3.0, z0 + 0.98), 0.06, 0.9, escuro, 6, rot=(math.pi / 2, 0, -1.07), bevel=0)
    # guardas e cancela listrada de posto de controle na frente
    montar(lambda: soldado(verde, lona, escuro), -0.6, -4.6, z0, 0.3)
    montar(lambda: soldado(verde, lona, escuro), 1.0, 3.6, z0, 2.8)
    for x in (-1.2, 2.6):
        cx("cancela_poste", (x, -5.6, z0 + 0.55), (0.3, 0.3, 1.1), verde, 0.03)
    cx("cancela_contrapeso", (-1.45, -5.6, z0 + 1.05), (0.5, 0.35, 0.35), escuro, 0.03)
    for i in range(6):
        cx("cancela", (-0.95 + i * 0.6, -5.6, z0 + 1.0), (0.6, 0.12, 0.12), ferrugem if i % 2 == 0 else lona, 0)
    # rede de camuflagem esticada entre postes sobre os tambores
    for x, y in ((3.4, 1.2), (6.0, 1.1), (3.6, 3.5), (5.8, 3.3)):
        coluna("poste_rede", x, y, z0, 0.06, 1.9, madeira, 5, bevel=0)
    malha("rede", [(-1.35, -1.15, 0), (1.3, -1.2, 0), (1.15, 1.15, 0), (-1.2, 1.15, 0), (0, 0, 0.35)],
          [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (4, 1, 0), (4, 2, 1), (4, 3, 2), (4, 0, 3)], verde,
          pos=(4.7, 2.3, z0 + 1.85), bevel=0)
    # mastro vazio (flâmula) no canto do fundo à direita
    mastro(4.6, 4.4, z0, 6.5, madeira, escuro)
    return juntar("mapa_mon_convoy")


# ---------------------------------------------------------------- casamata de concreto
def mapa_mon_bunker():
    terra = mat("terra", "#6c5842", 1.0)
    aro = mat("aro", "#6b1f1a", 0.9)
    concreto = mat("concreto", "#8d8b82", 0.9)
    escuro = mat("escuro", "#2a2824", 0.85)
    saco = mat("saco", "#b5a37a", 1.0)
    musgo = mat("musgo", "#636a42", 0.95)
    madeira = mat("madeira", "#6b4a2a", 0.85)
    fio = mat("fio", "#55554f", 0.5, 0.6)

    z0 = chao_hostil(7.5, terra, aro, escuro, seed=11, manchas=4)
    bx, by = 0.0, 0.6
    # base octogonal com a seteira de frente e a cúpula achatada por cima
    r = 3.7
    ap = r * math.cos(math.pi / 8)
    cilindro("colar", (bx, by, z0 + 0.2), r + 0.45, 0.4, concreto, 8, rot=(0, 0, math.pi / 8), bevel=0.12)
    cilindro("base", (bx, by, z0 + 1.0), r, 1.6, concreto, 8, rot=(0, 0, math.pi / 8), bevel=0.1)
    cupula = esfera("cupula", (bx, by, z0 + 1.75), r - 0.05, concreto, 16, 10, meia=True)
    cupula.scale = (1, 1, 0.5)
    # manchas de camuflagem pintadas na cúpula e na base
    R, cz = r - 0.05, z0 + 1.75
    rng = random.Random(31)
    for i in range(12):
        th = i / 12 * math.tau + rng.uniform(-0.2, 0.2)
        ph = rng.uniform(0.45, 1.05) if i % 2 else rng.uniform(0.2, 0.5)
        nrm = Vector((math.cos(ph) * math.cos(th), math.cos(ph) * math.sin(th), 2 * math.sin(ph))).normalized()
        p = Vector((bx + R * math.cos(ph) * math.cos(th), by + R * math.cos(ph) * math.sin(th),
                    cz + 0.5 * R * math.sin(ph))) - nrm * 0.07
        mancha_normal(p, nrm, rng.uniform(0.55, 0.8), rng.uniform(0.35, 0.5), musgo, seed=40 + i)
    for k in (1, 2, 3, 5, 6):
        a = -math.pi / 2 + k * math.pi / 4
        mancha_normal((bx + ap * math.cos(a), by + ap * math.sin(a), z0 + 0.95 + 0.15 * (k % 2)),
                      (math.cos(a), math.sin(a), 0), 0.75, 0.45, musgo, seed=60 + k)
    # seteira larga com a pala de concreto por cima e o canhão saindo
    zs = z0 + 1.15
    cx("seteira", (bx, by - ap, zs), (2.9, 0.4, 0.5), escuro, 0.02)
    cx("pala", (bx, by - ap - 0.35, zs + 0.5), (3.5, 0.9, 0.35), concreto, 0.08, rot=(0.15, 0, 0), seg=2)
    for sx in (-1, 1):
        cx("pala_lado", (bx + sx * 1.6, by - ap - 0.3, zs), (0.3, 0.75, 0.75), concreto, 0.06)
    esc("mantelete", (bx, by - ap + 0.05, zs), 0.42, escuro, 10, 6)
    cilindro("cano", (bx, by - ap - 1.5, zs + 0.02), 0.17, 3.0, escuro, 10, rot=(math.pi / 2, 0, 0), bevel=0.02)
    cilindro("cano_base", (bx, by - ap - 0.35, zs + 0.02), 0.27, 0.6, escuro, 10, rot=(math.pi / 2, 0, 0), bevel=0.02)
    cilindro("freio", (bx, by - ap - 3.0, zs + 0.02), 0.24, 0.4, escuro, 10, rot=(math.pi / 2, 0, 0), bevel=0.02)
    # seteiras menores nas faces diagonais
    for k in (-1, 1):
        a = -math.pi / 2 + k * math.pi / 4
        cx("seteira2", (bx + math.cos(a) * ap, by + math.sin(a) * ap, zs + 0.1), (1.2, 0.3, 0.3), escuro, 0,
           rot=(0, 0, a + math.pi / 2))
    # torre de observação no topo: cúpula pequena com visor, periscópio e respiro
    coluna("torreta", bx + 0.6, by + 0.5, z0 + 3.2, 0.75, 0.6, concreto, 10, bevel=0.06)
    esc("torreta_teto", (bx + 0.6, by + 0.5, z0 + 3.8), 0.75, concreto, 10, 5, sz=0.5, meia=True)
    cx("visor", (bx + 0.6, by - 0.2, z0 + 3.55), (0.7, 0.2, 0.14), escuro, 0)
    coluna("periscopio", bx - 0.9, by + 0.9, z0 + 3.0, 0.1, 1.2, escuro, 6, bevel=0)
    cx("periscopio_topo", (bx - 0.9, by + 0.85, z0 + 4.25), (0.16, 0.3, 0.16), escuro, 0.02)
    coluna("respiro", bx - 1.5, by - 0.2, z0 + 2.4, 0.16, 1.1, fio, 8, bevel=0)
    cilindro("respiro_chapeu", (bx - 1.5, by - 0.2, z0 + 3.55), 0.28, 0.12, fio, 8, bevel=0)
    # entrada nos fundos: trincheira com escada e porta blindada
    cx("porta", (bx + 1.6, by + ap + 0.05, z0 + 0.95), (1.0, 0.2, 1.4), escuro, 0.03)
    cx("trincheira", (bx + 1.6, by + ap + 1.4, z0 + 0.02), (1.3, 2.4, 0.06), escuro, 0)
    sacos(bx + 0.8, by + ap + 0.3, bx + 0.8, by + ap + 2.6, z0, saco, terra, camadas=2)
    sacos(bx + 2.4, by + ap + 0.3, bx + 2.4, by + ap + 2.6, z0, terra, saco, camadas=2)
    # sacos de areia na frente, dos dois lados do cano
    arco_sacos(bx, by, 5.2, math.radians(200), math.radians(255), z0, saco, terra, camadas=2)
    arco_sacos(bx, by, 5.2, math.radians(285), math.radians(340), z0, terra, saco, camadas=2)
    # ninho de metralhadora à direita
    arco_sacos(4.4, 2.8, 1.2, math.radians(-120), math.radians(170), z0, saco, terra, camadas=2, comp=0.7)
    cx("mg_corpo", (4.4, 2.6, z0 + 0.85), (0.25, 0.8, 0.25), escuro, 0.03, rot=(0, 0, -0.5))
    cilindro("mg_cano", (4.75, 2.0, z0 + 0.88), 0.06, 0.9, escuro, 6, rot=(math.pi / 2, 0, -0.5), bevel=0)
    # dentes de dragão (pirâmides de concreto) à esquerda
    for i, (x, y) in enumerate(((-5.4, -1.2), (-5.7, 0.3), (-5.5, 1.8), (-4.6, -2.6), (-4.6, 3.1))):
        coluna("dente", x, y, z0, 0.6, 0.9, concreto, 4, bevel=0.04, raio2=0.12)
    # cerca de arame farpado na frente
    arame(-4.8, -5.0, -0.8, -6.3, z0, madeira, fio)
    arame(0.8, -6.3, 4.8, -5.0, z0, madeira, fio)
    # caixotes de munição perto da entrada
    caixote(-2.6, 4.6, z0, 0.9, madeira, fio, 0.3)
    caixote(-1.7, 5.0, z0, 0.8, madeira, fio, -0.2)
    caixote(-2.2, 4.8, z0 + 0.55, 0.7, madeira, fio, 0.1)
    # mastro vazio (flâmula) à esquerda do fundo
    mastro(-3.5, 2.5 + 0.9, z0, 6.0, madeira, fio)
    return juntar("mapa_mon_bunker")


# ---------------------------------------------------------------- colosso (supertanque)
def supertanque(blind, escuro, metal):
    """Tanque superpesado exagerado com torre principal, torre traseira e duas torretas de metralhadora.
    Na origem, de frente para -Y. Cerca de 7 × 11,5 × 5."""
    # esteiras largas com rodas, rodas-guia e saias laterais
    for sx in (-1, 1):
        x = sx * 2.75
        cx("esteira", (x, 0, 0.95), (1.5, 11.0, 1.9), escuro, 0.55, seg=3)
        for i in range(7):
            cilindro("roda", (x + sx * 0.76, -3.9 + i * 1.3, 0.75), 0.58, 0.14, metal, 12,
                     rot=(0, math.pi / 2, 0), bevel=0.03)
            cilindro("cubo", (x + sx * 0.84, -3.9 + i * 1.3, 0.75), 0.2, 0.1, escuro, 8, rot=(0, math.pi / 2, 0), bevel=0)
        for y in (-5.1, 5.1):
            cilindro("roda_guia", (x + sx * 0.76, y, 1.15), 0.45, 0.14, metal, 10, rot=(0, math.pi / 2, 0), bevel=0.03)
        cx("saia", (x + sx * 0.1, 0, 2.0), (1.6, 10.2, 0.9), blind, 0.08, seg=2)
        for i in range(5):
            cx("saia_placa", (x + sx * 0.92, -4.0 + i * 2.0, 1.95), (0.06, 1.85, 0.75), blind, 0.02)
    # casco central com glacis inclinado e traseira
    cx("casco", (0, 0.3, 1.7), (4.2, 9.6, 1.6), blind, 0.12, seg=2)
    malha("glacis", [(-2.1, -5.7, 0.9), (2.1, -5.7, 0.9), (2.1, -4.4, 2.5), (-2.1, -4.4, 2.5),
                     (-2.1, -4.4, 0.9), (2.1, -4.4, 0.9)],
          [(0, 1, 2, 3), (4, 5, 1, 0), (5, 4, 3, 2), (0, 3, 4), (1, 5, 2)], blind, bevel=0.06)
    cx("convés", (0, 0.2, 2.6), (6.9, 10.0, 0.3), blind, 0.1, seg=2)
    # elos de esteira reserva presos no glacis
    for i in range(4):
        cx("elo", (-1.2 + i * 0.8, -5.0, 2.0), (0.65, 0.5, 0.18), escuro, 0.03, rot=(-0.65, 0, 0))
    for sx in (-1, 1):
        cilindro("farol", (sx * 1.7, -5.15, 2.55), 0.17, 0.2, metal, 8, rot=(math.pi / 2, 0, 0), bevel=0)
        cx("gancho", (sx * 1.4, -5.55, 1.2), (0.25, 0.3, 0.2), escuro, 0.03)
    # torretas de metralhadora nos cantos da frente
    for sx in (-1, 1):
        x, y = sx * 2.4, -3.6
        coluna("torreta", x, y, 2.75, 0.75, 0.6, blind, 10, bevel=0.06, raio2=0.62)
        esc("torreta_teto", (x, y, 3.35), 0.62, blind, 10, 4, sz=0.45, meia=True)
        cilindro("mg", (x, y - 1.0, 3.05), 0.08, 1.2, escuro, 6, rot=(math.pi / 2, 0, 0), bevel=0)
    # torre principal enorme (blindagem inclinada) com canhão longo
    tronco_piramide("torre", 0, -0.6, 2.75, 4.4, 4.8, 1.7, blind, 0.5, 0.6, bevel=0.1)
    cx("torre_nicho", (0, 2.1, 3.6), (3.2, 1.2, 1.1), blind, 0.1)
    cx("mantelete", (0, -3.25, 3.55), (1.5, 0.7, 1.05), blind, 0.1, seg=2)
    cilindro("cano", (0, -6.3, 3.6), 0.3, 6.0, metal, 12, rot=(math.pi / 2, 0, 0), bevel=0.02, raio2=0.24)
    cilindro("cano_luva", (0, -4.4, 3.6), 0.38, 1.4, metal, 12, rot=(math.pi / 2, 0, 0), bevel=0.02)
    cilindro("freio", (0, -9.35, 3.6), 0.42, 0.7, escuro, 10, rot=(math.pi / 2, 0, 0), bevel=0.04)
    cilindro("coaxial", (0.65, -3.9, 3.35), 0.07, 0.9, escuro, 6, rot=(math.pi / 2, 0, 0), bevel=0)
    coluna("cupula_cmd", -1.0, 0.4, 4.45, 0.5, 0.4, blind, 10, bevel=0.05)
    coluna("escotilha", -1.0, 0.4, 4.85, 0.42, 0.1, escuro, 10, bevel=0.02)
    coluna("escotilha", 0.9, 0.9, 4.45, 0.38, 0.1, escuro, 10, bevel=0.02)
    for i in range(3):
        cx("visor", (-1.0 + i * 1.0, -2.95, 4.2), (0.35, 0.08, 0.1), escuro, 0)
    # torre traseira elevada com canhão curto, por cima da torre principal
    cx("pedestal", (0, 3.8, 2.9), (2.6, 2.6, 0.6), blind, 0.08)
    coluna("torre2", 0, 3.8, 3.5, 1.3, 0.9, blind, 12, bevel=0.08, raio2=1.1)
    cx("mantelete2", (0, 2.6, 3.95), (0.8, 0.5, 0.6), blind, 0.06)
    cilindro("cano2", (0, 1.4, 4.05), 0.18, 2.4, metal, 10, rot=(math.pi / 2, 0, 0), bevel=0.02)
    coluna("escotilha2", 0.4, 4.1, 4.4, 0.35, 0.1, escuro, 10, bevel=0.02)
    # escapamentos, caixas de ferramenta e tambores extras na traseira
    for sx in (-1, 1):
        cilindro("escape", (sx * 1.3, 5.45, 2.4), 0.24, 1.0, escuro, 8, rot=(0, math.pi / 2, 0), bevel=0.02)
        cx("caixa_ferr", (sx * 2.75, 2.0, 2.95), (0.9, 2.2, 0.4), blind, 0.05)
        coluna("tanque_extra", sx * 2.6, 4.6, 2.75, 0.38, 0.9, metal, 10, bevel=0.03)
    cx("antena_base", (2.0, 0.8, 4.5), (0.2, 0.2, 0.2), escuro, 0)
    coluna("antena", 2.0, 0.8, 4.6, 0.03, 2.6, escuro, 5, bevel=0)


def ourico(x, y, z0, m, s=1.0, rz=0.0):
    """Ouriço tcheco (barreira antitanque de três vigas cruzadas)."""
    for rot in ((0.95, 0, rz), (-0.95, 0, rz), (0, 0.95, rz + 0.8)):
        cx("ourico", (x, y, z0 + 0.55 * s), (0.18 * s, 0.18 * s, 1.6 * s), m, 0.02, rot=rot)


def mapa_mon_colossus():
    terra = mat("terra", "#5f4c39", 1.0)
    aro = mat("aro", "#6b1f1a", 0.9)
    blind = mat("blindagem", "#6a3a2c", 0.6, 0.25)
    escuro = mat("escuro", "#262421", 0.6, 0.3)
    metal = mat("metal", "#4c4b47", 0.4, 0.6)
    ferrugem = mat("ferrugem", "#5a3a26", 0.8, 0.2)
    cinza = mat("cinza", "#3a3530", 1.0)
    fogo = mat("fogo", "#ff7a22", 0.5, emissao=3.0)

    z0 = chao_hostil(9.0, terra, aro, cinza, seed=17, manchas=6)
    # crateras de bombardeio (anel de terra escura com miolo de cinza)
    for x, y, r in ((-5.4, -3.6, 1.2), (5.6, -4.6, 1.0), (-6.0, 3.2, 0.9)):
        cilindro("cratera", (x, y, z0 + 0.08), r + 0.5, 0.16, terra, 10, bevel=0.06, raio2=r)
        cilindro("cratera_fundo", (x, y, z0 + 0.03), r, 0.06, cinza, 10, bevel=0)

    # o supertanque, levemente girado
    montar(lambda: supertanque(blind, escuro, metal), 0.3, 0.6, z0, 0.38)

    # carcaça queimada de um caminhão, tombada, com fogo
    def carcaca():
        cx("cab", (0, -1.2, 0.85), (1.9, 1.3, 1.3), ferrugem, 0.08, rot=(0, 0.25, 0))
        cx("chassi", (0, 0.6, 0.55), (1.6, 3.6, 0.3), cinza, 0.03, rot=(0, 0.25, 0))
        cx("carroceria", (0.1, 1.0, 0.9), (2.0, 2.6, 0.5), ferrugem, 0.04, rot=(0, 0.25, 0))
        for y in (-1.1, 1.5):
            cilindro("pneu", (-0.9, y, 0.4), 0.45, 0.35, escuro, 10, rot=(0, math.pi / 2, 0), bevel=0.04)
        for i in range(3):
            cx("costela", (0.1, 0.0 + i * 1.0, 1.6), (2.1, 0.1, 0.1), escuro, 0, rot=(0, 0.25 + (i - 1) * 0.2, 0))
        coluna("chama", 0.2, -1.2, 1.4, 0.45, 1.2, fogo, 6, bevel=0, raio2=0.02)
        coluna("chama", 0.5, 1.0, 1.1, 0.3, 0.8, fogo, 5, bevel=0, raio2=0.02)
    montar(carcaca, 6.0, 1.8, z0, -0.5)

    # vigas retorcidas e entulho de um muro destruído no fundo
    for x, y, rot in ((-4.2, 6.2, (0.3, 0.2, 0.4)), (-2.6, 6.8, (0.0, -0.5, 1.2)), (-5.6, 5.0, (0.6, 0, -0.3))):
        cx("viga", (x, y, z0 + 0.45), (0.25, 3.0, 0.3), ferrugem, 0.02, rot=rot)
    for i, (x, y, h) in enumerate(((-6.6, 1.0, 1.4), (-6.9, -0.2, 0.9), (-6.2, 2.0, 0.7))):
        cx("muro", (x, y, z0 + h / 2), (0.6, 1.1, h), cinza, 0.05, rot=(0, 0.08 * i, 0.2))
    rng = random.Random(4)
    for i in range(16):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(4.6, 7.6)
        s = rng.uniform(0.25, 0.55)
        cx("entulho", (math.cos(a) * d, math.sin(a) * d, z0 + s * 0.3), (s, s * 0.8, s * 0.6),
           cinza if i % 3 else ferrugem, 0.05, rot=(rng.uniform(0, 0.6), rng.uniform(0, 0.6), rng.uniform(0, 3)))
    # ouriços tchecos e tambores queimados
    ourico(-3.6, -6.6, z0, metal, 1.0, 0.3)
    ourico(-1.0, -7.4, z0, metal, 1.0, -0.4)
    ourico(4.2, -6.8, z0, metal, 1.0, 0.9)
    tambor(-6.7, -1.6, z0, ferrugem, escuro)
    tambor(-6.2, -2.3, z0, ferrugem, escuro, deitado=True, rz=0.7)
    coluna("chama", -6.7, -1.6, z0 + 0.95, 0.25, 0.7, fogo, 5, bevel=0, raio2=0.02)
    # mastro vazio (flâmula) no canto do fundo à esquerda
    mastro(-5.6, 4.8, z0, 7.5, escuro, metal)
    return juntar("mapa_mon_colossus")


# ---------------------------------------------------------------- trem blindado (chefão do dia)
def truque(x, comp, escuro, metal, zr):
    """Truques (rodas e longarinas) de um vagão com centro em x e comprimento comp, sobre trilhos em ±1.1."""
    cx("longarina", (x, 0, zr + 0.75), (comp - 0.4, 2.7, 0.35), escuro, 0.04)
    for sy in (-1, 1):
        cx("lateral_truque", (x, sy * 1.3, zr + 0.5), (comp - 1.0, 0.16, 0.45), escuro, 0.03)
        n = max(2, int(comp / 1.8))
        for k in range(n):
            wx = x - (comp - 1.8) / 2 + k * (comp - 1.8) / (n - 1)
            cilindro("roda", (wx, sy * 1.12, zr + 0.42), 0.42, 0.18, metal, 12, rot=(math.pi / 2, 0, 0), bevel=0.02)
            cilindro("cubo", (wx, sy * 1.25, zr + 0.42), 0.14, 0.1, escuro, 8, rot=(math.pi / 2, 0, 0), bevel=0)
    for sx in (-1, 1):
        cx("engate", (x + sx * (comp / 2 - 0.05), 0, zr + 0.75), (0.5, 0.3, 0.2), escuro, 0.02)
        for sy in (-1, 1):
            cilindro("para_choque", (x + sx * (comp / 2 + 0.05), sy * 0.95, zr + 0.85), 0.16, 0.3, metal, 8,
                     rot=(0, math.pi / 2, 0), bevel=0.02)


def mapa_boss():
    lastro = mat("lastro", "#77705f", 1.0)
    madeira = mat("madeira", "#4f3b29", 0.9)
    metal = mat("metal", "#7f807b", 0.35, 0.7)
    escuro = mat("escuro", "#2b2e27", 0.6, 0.3)
    blind = mat("blindagem", "#56604c", 0.6, 0.25)
    camo = mat("camuflagem", "#7d6a44", 0.8, 0.1)
    aro = mat("aro", "#7a2219", 0.7)
    luz = mat("luz", "#ffd98a", 0.3, emissao=2.5)

    L = 30.0
    # leito de brita com taludes, dormentes e trilhos
    tronco_piramide("leito", 0, 0, 0, L, 5.6, 0.4, lastro, 0.0, 0.7, bevel=0.06)
    n = 28
    for i in range(n):
        cx("dormente", (-L / 2 + 0.55 + i * (L - 1.1) / (n - 1), 0, 0.47), (0.55, 3.4, 0.16), madeira, 0)
    for sy in (-1, 1):
        cx("trilho", (0, sy * 1.1, 0.63), (L, 0.16, 0.18), metal, 0.02)
        cx("trilho_base", (0, sy * 1.1, 0.56), (L, 0.32, 0.05), metal, 0)
    zr = 0.72  # topo do trilho

    # ---- locomotiva blindada (frente para +X): x de 3.6 a 14.6
    lx, lc = 9.1, 11.0
    truque(lx, lc, escuro, metal, zr)
    zd = zr + 0.95
    tronco_piramide("casco_loco", lx - 0.2, 0, zd, lc - 0.4, 3.5, 1.5, blind, 0.25, 0.35, bevel=0.06)
    # caldeira blindada (meio cilindro facetado) da cabine até a frente
    cilindro("caldeira", (lx + 1.3, 0, zd + 1.55), 1.25, 6.6, blind, 8, rot=(0, math.pi / 2, 0), bevel=0.05)
    for k in range(4):
        cilindro("cinta", (lx - 1.4 + k * 1.8, 0, zd + 1.55), 1.31, 0.14, escuro, 8, rot=(0, math.pi / 2, 0), bevel=0)
    # nariz inclinado e limpa-trilhos em cunha
    malha("nariz", [(0, -1.5, 0), (0, 1.5, 0), (0, 1.25, 2.2), (0, -1.25, 2.2), (1.0, -1.2, 0), (1.0, 1.2, 0),
                    (0.55, 0.9, 1.4), (0.55, -0.9, 1.4)],
          [(0, 4, 7, 3), (4, 5, 6, 7), (5, 1, 2, 6), (3, 7, 6, 2), (0, 1, 5, 4), (3, 2, 1, 0)], blind,
          pos=(lx + 4.75, 0, zd), bevel=0.05)
    malha("limpa_trilhos", [(0, -1.5, 0.75), (0, 1.5, 0.75), (1.1, 0, 0.1), (0, -1.5, 0.05), (0, 1.5, 0.05)],
          [(0, 2, 1), (3, 2, 0), (1, 2, 4), (3, 0, 1, 4), (4, 2, 3)], escuro, pos=(lx + 5.55, 0, zr - 0.1), bevel=0.03)
    cilindro("farol", (lx + 5.3, 0, zd + 2.35), 0.26, 0.3, luz, 10, rot=(0, math.pi / 2, 0), bevel=0)
    cilindro("farol_aro", (lx + 5.18, 0, zd + 2.35), 0.34, 0.12, escuro, 10, rot=(0, math.pi / 2, 0), bevel=0)
    # faixa de aviso vermelha no nariz
    cx("faixa", (lx + 5.05, 0, zd + 0.9), (0.06, 2.9, 0.3), aro, 0, rot=(0, -0.5, 0))
    # chaminé blindada, domos e apito
    coluna("chamine", lx + 3.4, 0, zd + 2.5, 0.42, 1.1, escuro, 8, bevel=0.03, raio2=0.5)
    coluna("chamine_boca", lx + 3.4, 0, zd + 3.55, 0.55, 0.2, escuro, 8, bevel=0.02)
    esc("domo", (lx + 1.5, 0, zd + 2.7), 0.45, blind, 8, 4, sz=0.8, meia=True)
    esc("domo", (lx - 0.2, 0, zd + 2.7), 0.4, blind, 8, 4, sz=0.8, meia=True)
    # cabine blindada atrás, com seteiras e teto inclinado
    tronco_piramide("cabine", lx - 3.6, 0, zd + 1.45, 3.2, 3.5, 2.0, blind, 0.25, 0.3, bevel=0.06)
    tronco_piramide("cabine_teto", lx - 3.6, 0, zd + 3.45, 2.9, 3.0, 0.35, blind, 0.3, 0.3, bevel=0.04)
    for sy in (-1, 1):
        for k in range(2):
            cx("seteira", (lx - 4.3 + k * 1.3, sy * 1.6, zd + 2.6), (0.6, 0.12, 0.18), escuro, 0)
        # manchas de camuflagem nas laterais, na caldeira e na cabine; faixa vermelha no topo do casco
        mancha_lateral(lx + 1.8, sy * (1.75 - 0.35 * 0.7 / 1.5), zd + 0.7, 1.3, 0.45, sy, 0.229, camo, seed=1 + sy)
        mancha_lateral(lx - 1.6, sy * (1.75 - 0.35 * 0.8 / 1.5), zd + 0.8, 0.8, 0.4, sy, 0.229, camo, seed=4 + sy)
        mancha_lateral(lx - 3.3, sy * (1.75 - 0.15 * 1.2), zd + 2.65, 0.9, 0.5, sy, 0.149, camo, seed=7 + sy)
        al = 0.85
        mancha_normal((lx + 0.9, sy * 1.25 * math.sin(al), zd + 1.55 + 1.25 * math.cos(al)),
                      (0, sy * math.sin(al), math.cos(al)), 1.1, 0.45, camo, seed=10 + sy)
        cx("faixa_lat", (lx - 0.2, sy * (1.75 - 0.35 * 1.3 / 1.5 + 0.03), zd + 1.3), (lc - 1.2, 0.05, 0.16), aro, 0,
           rot=(sy * 0.229, 0, 0))
    cilindro("cupula_mg", (lx - 3.6, 0.5, zd + 3.95), 0.45, 0.3, blind, 10, bevel=0.03)
    cilindro("mg", (lx - 3.0, 0.2, zd + 4.0), 0.06, 0.9, escuro, 6, rot=(0, math.pi / 2, -0.4), bevel=0)

    # ---- vagão de artilharia: x de -4.8 a 3.0, torre com canhão grande
    ax_, ac = -0.9, 7.8
    truque(ax_, ac, escuro, metal, zr)
    tronco_piramide("casco_art", ax_, 0, zd, ac - 0.3, 3.6, 1.7, blind, 0.15, 0.4, bevel=0.06)
    cx("teto_art", (ax_, 0, zd + 1.75), (ac - 0.7, 2.7, 0.12), escuro, 0.03)
    for sy in (-1, 1):
        mancha_lateral(ax_ - 1.7, sy * (1.8 - 0.4 * 0.85 / 1.7), zd + 0.85, 1.2, 0.55, sy, 0.231, camo, seed=13 + sy)
        mancha_lateral(ax_ + 2.3, sy * (1.8 - 0.4 * 0.7 / 1.7), zd + 0.7, 0.8, 0.4, sy, 0.231, camo, seed=16 + sy)
        cx("faixa_lat", (ax_, sy * (1.8 - 0.4 * 1.5 / 1.7 + 0.03), zd + 1.5), (ac - 1.0, 0.05, 0.16), aro, 0,
           rot=(sy * 0.231, 0, 0))
        for k in range(3):
            cx("rebite", (ax_ - 2.6 + k * 2.6, sy * 1.66, zd + 1.4), (0.12, 0.05, 0.12), escuro, 0)
    # torre giratória girada para a frente-direita da câmera
    tx, tz = ax_ + 0.8, zd + 1.8
    coluna("anel_torre", tx, 0, tz, 1.75, 0.25, escuro, 12, bevel=0.03)

    def torre_art():
        coluna("torre", 0, 0, 0, 1.6, 1.25, blind, 12, bevel=0.08, raio2=1.35)
        cx("torre_frente", (0, -1.3, 0.62), (1.6, 0.8, 1.0), blind, 0.08)
        cx("mantelete", (0, -1.8, 0.62), (0.9, 0.4, 0.7), blind, 0.06)
        cilindro("canhao", (0, -4.3, 0.75), 0.22, 4.6, metal, 10, rot=(math.pi / 2 - 0.08, 0, 0), bevel=0.02,
                 raio2=0.18)
        cilindro("freio_boca", (0, -6.6, 0.93), 0.3, 0.5, escuro, 10, rot=(math.pi / 2 - 0.08, 0, 0), bevel=0.03)
        coluna("escotilha", 0.5, 0.4, 1.25, 0.38, 0.1, escuro, 10, bevel=0.02)
        coluna("periscopio", -0.6, 0.3, 1.25, 0.1, 0.35, escuro, 6, bevel=0)
    montar(torre_art, tx, 0, tz + 0.25, 0.75)
    # caixotes de munição na plataforma traseira
    cx("caixa_mun", (ax_ - 2.7, 0.6, zd + 1.98), (0.8, 0.6, 0.45), camo, 0.03)
    cx("caixa_mun", (ax_ - 2.7, -0.4, zd + 1.98), (0.8, 0.6, 0.45), camo, 0.03, rot=(0, 0, 0.2))

    # ---- vagão antiaéreo: x de -13.6 a -5.8, caixa aberta com canhões quádruplos
    vx, vc = -9.7, 7.8
    truque(vx, vc, escuro, metal, zr)
    cx("piso_aa", (vx, 0, zd + 0.15), (vc - 0.3, 3.5, 0.3), escuro, 0.04)
    for sy in (-1, 1):
        cx("parede_aa", (vx, sy * 1.65, zd + 0.85), (vc - 0.3, 0.2, 1.4), blind, 0.05)
        mancha_lateral(vx + 1.2, sy * 1.75, zd + 0.8, 1.3, 0.45, sy, 0.0, camo, seed=19 + sy)
        mancha_lateral(vx - 2.3, sy * 1.75, zd + 0.95, 0.8, 0.4, sy, 0.0, camo, seed=22 + sy)
        cx("faixa_lat", (vx, sy * 1.77, zd + 1.42), (vc - 0.5, 0.05, 0.16), aro, 0)
    for sx in (-1, 1):
        cx("parede_aa", (vx + sx * (vc / 2 - 0.25), 0, zd + 0.85), (0.2, 3.5, 1.4), blind, 0.05)
    # reparo com quatro canos apontando para o céu
    coluna("reparo", vx + 0.6, 0, zd + 0.3, 1.0, 0.5, escuro, 10, bevel=0.04)

    def quadrupla():
        cx("berco", (0, 0, 0.55), (1.3, 1.1, 0.7), blind, 0.06)
        cx("escudo", (0, -0.75, 0.75), (1.9, 0.12, 0.9), blind, 0.04, rot=(-0.35, 0, 0))
        e = math.radians(55)
        for sx in (-1, 1):
            for sz in (0, 1):
                px, pz = sx * 0.35, 0.6 + sz * 0.32
                cilindro("cano_aa", (px, -1.2 * math.cos(e), pz + 1.2 * math.sin(e)), 0.07, 2.6, metal, 6,
                         rot=(math.pi / 2 - e, 0, 0), bevel=0)
            cx("assento", (sx * 0.85, 0.5, 0.5), (0.35, 0.4, 0.12), escuro, 0)
    montar(quadrupla, vx + 0.6, 0, zd + 0.8, 0.5)
    # caixas de munição empilhadas e holofote no canto
    for k, (x, y) in enumerate(((vx - 2.6, 0.9), (vx - 2.6, 0.1), (vx - 2.6, -0.7), (vx + 2.8, -0.9))):
        cx("caixa_mun", (x, y, zd + 0.55), (0.7, 0.6, 0.5), camo, 0.03, rot=(0, 0, 0.1 * k))
    cx("holofote_base", (vx + 2.8, 0.8, zd + 0.6), (0.4, 0.4, 0.6), escuro, 0.02)
    cilindro("holofote", (vx + 2.8, 0.8, zd + 1.1), 0.35, 0.4, escuro, 10, rot=(math.radians(60), 0, 0.3), bevel=0.02)
    cilindro("holofote_luz", (vx + 2.8, 0.62, zd + 1.22), 0.27, 0.06, luz, 10, rot=(math.radians(60), 0, 0.3), bevel=0)
    return juntar("mapa_boss")


# ---------------------------------------------------------------- vilarejo libertado
def telhado_lajes(larg, comp, alt, m, beiral=0.35, esp=0.18, cumeeira=None):
    """Telhado de duas águas feito de duas lajes (deixa as empenas da parede à mostra), na origem, com a
    cumeeira ao longo de Y; z = 0 é o topo da parede."""
    a = math.atan2(alt, larg / 2)
    w = larg / 2 + beiral
    lr = w / math.cos(a)
    for sx in (-1, 1):
        cxx = sx * w / 2 - sx * math.sin(a) * esp / 2
        czz = alt - w * math.tan(a) / 2 - math.cos(a) * esp / 2
        cx("laje", (cxx, 0, czz + esp * 0.5), (lr, comp + 2 * beiral, esp), m, 0.04, rot=(0, sx * a, 0))
    if cumeeira is not None:
        cx("cumeeira", (0, 0, alt + esp * 0.55), (0.24, comp + 2 * beiral + 0.04, 0.2), cumeeira, 0.03)


def empena(larg, alt, y, m, esp=0.12):
    """Triângulo de parede (oitão) no plano y, com a base em z = 0."""
    w = larg / 2
    vs = [(-w, -esp / 2, 0), (w, -esp / 2, 0), (0, -esp / 2, alt), (-w, esp / 2, 0), (w, esp / 2, 0), (0, esp / 2, alt)]
    fs = [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (3, 0, 2, 5)]
    return malha("empena", vs, fs, m, (0, y, 0), bevel=0)


def casa(parede, telha, madeira, pedra, larg=3.0, comp=3.6, alt=2.0, ra=1.5, cumeeira_x=False, chamine=1,
         enxaimel=True):
    """Casinha de campo na origem, porta para -Y. cumeeira_x=True põe a cumeeira paralela à frente."""
    cx("alicerce", (0, 0, 0.15), (larg + 0.25, comp + 0.25, 0.3), pedra, 0.05)
    cx("parede", (0, 0, 0.3 + alt / 2), (larg, comp, alt), parede, 0.04)
    zt = 0.3 + alt
    if enxaimel:
        for sx in (-1, 1):
            for sy in (-1, 1):
                cx("esteio", (sx * (larg / 2 + 0.02), sy * (comp / 2 + 0.02), 0.3 + alt / 2), (0.18, 0.18, alt), madeira, 0)
        cx("frechal", (0, -comp / 2 - 0.03, zt - 0.08), (larg + 0.1, 0.14, 0.16), madeira, 0)
        cx("frechal", (0, comp / 2 + 0.03, zt - 0.08), (larg + 0.1, 0.14, 0.16), madeira, 0)
        for sx in (-1, 1):
            cx("frechal", (sx * (larg / 2 + 0.03), 0, zt - 0.08), (0.14, comp + 0.1, 0.16), madeira, 0)
            cx("mao_francesa", (sx * (larg / 2 + 0.04), comp * 0.25, 0.3 + alt * 0.5), (0.1, 0.1, alt * 1.1),
               madeira, 0, rot=(0.6, 0, 0))

    def teto():
        L, C = (comp, larg) if cumeeira_x else (larg, comp)
        telhado_lajes(L, C, ra, telha, cumeeira=telha)
        for sy in (-1, 1):
            empena(L - 0.02, ra - 0.04, sy * (C / 2 - 0.01), parede)
    montar(teto, 0, 0, zt, math.pi / 2 if cumeeira_x else 0.0)
    # porta, janelas com venezianas e floreira
    cx("porta", (larg * -0.18, -comp / 2 - 0.04, 0.3 + 0.75), (0.7, 0.12, 1.5), madeira, 0.03)
    cx("degrau", (larg * -0.18, -comp / 2 - 0.3, 0.15), (1.0, 0.5, 0.3), pedra, 0.03)
    cx("janela", (larg * 0.25, -comp / 2 - 0.04, 0.3 + alt * 0.6), (0.6, 0.1, 0.6), madeira, 0.02)
    cx("floreira", (larg * 0.25, -comp / 2 - 0.12, 0.3 + alt * 0.6 - 0.38), (0.75, 0.2, 0.15), madeira, 0.02)
    for sx in (-1, 1):
        for k in (-1, 1) if comp > 3 else (0,):
            cx("janela", (sx * (larg / 2 + 0.04), k * comp * 0.22, 0.3 + alt * 0.6), (0.1, 0.6, 0.6), madeira, 0.02)
    if not cumeeira_x:
        cx("janela_oitao", (0, -comp / 2 - 0.04, zt + ra * 0.35), (0.45, 0.1, 0.45), madeira, 0.02)
    if chamine:
        hx = larg * 0.25 if not cumeeira_x else larg * 0.3
        hy = comp * 0.2 if not cumeeira_x else comp * 0.15
        cx("chamine", (hx, hy, zt + ra * 0.55), (0.5, 0.5, ra * 1.3), pedra, 0.04)
        cx("chamine_topo", (hx, hy, zt + ra * 1.22), (0.62, 0.62, 0.14), pedra, 0.03)


def arvore(folha, madeira, s=1.0, pinho=False):
    """Árvore na origem: copa redonda de três bolas ou pinheiro de três cones."""
    coluna("tronco", 0, 0, 0, 0.17 * s, 1.3 * s, madeira, 6, bevel=0, raio2=0.12 * s)
    if pinho:
        for k, (r, h) in enumerate(((1.1, 1.6), (0.85, 1.4), (0.55, 1.2))):
            coluna("pinho", 0, 0, (0.9 + k * 0.85) * s, r * s, h * s, folha, 8, bevel=0, raio2=0.05 * s)
        return
    esc("copa", (0, 0, 2.1 * s), 1.15 * s, folha, 8, 6)
    esc("copa", (0.6 * s, 0.3 * s, 1.75 * s), 0.8 * s, folha, 8, 6)
    esc("copa", (-0.5 * s, -0.35 * s, 1.85 * s), 0.75 * s, folha, 8, 6)


def cerca(x0, y0, x1, y1, z0, m, passo=1.3):
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    rz = math.atan2(dy, dx)
    n = max(1, round(L / passo))
    for i in range(n + 1):
        f = i / n
        cx("mourao", (x0 + dx * f, y0 + dy * f, z0 + 0.4), (0.14, 0.14, 0.8), m, 0)
    for h in (0.35, 0.65):
        cx("ripa", ((x0 + x1) / 2, (y0 + y1) / 2, z0 + h), (L, 0.07, 0.1), m, 0, rot=(0, 0, rz))


def mapa_village():
    grama = mat("grama", "#86ad55", 1.0)
    terra = mat("terra", "#b39468", 1.0)
    parede = mat("parede", "#ece1c6", 0.8)
    telha = mat("telha", "#b5552f", 0.7)
    madeira = mat("madeira", "#6a4528", 0.85)
    pedra = mat("pedra", "#8f8b80", 0.9)
    folha = mat("folha", "#4f8236", 0.9)
    trigo = mat("trigo", "#d8b65a", 0.9)

    # base de grama, praça e caminhos de terra
    mancha("base", 0, 0, 0, 12.0, 12.0, 0.18, grama, n=36, irreg=0.05, seed=21, bevel=0.08)
    z0 = 0.18
    mancha("praca", 0, 0.4, z0 - 0.03, 3.4, 3.0, 0.06, terra, n=18, irreg=0.08, seed=22, bevel=0)
    cx("caminho", (0.3, -7.2, z0 + 0.0), (1.7, 9.0, 0.06), terra, 0, rot=(0, 0, 0.04))
    cx("caminho", (-6.2, 0.2, z0 + 0.0), (6.0, 1.5, 0.06), terra, 0, rot=(0, 0, -0.08))
    cx("caminho", (7.0, -0.4, z0 + 0.0), (8.6, 1.5, 0.06), terra, 0, rot=(0, 0, 0.1))
    cx("caminho", (0, 4.2, z0 + 0.0), (1.6, 3.0, 0.06), terra, 0)
    z1 = z0 + 0.03

    # poço no meio da praça
    coluna("poco", 0, 0.3, z1, 0.8, 0.75, pedra, 10, bevel=0.05)
    coluna("poco_agua", 0, 0.3, z1 + 0.5, 0.6, 0.3, madeira, 10, bevel=0)
    for sx in (-1, 1):
        cx("poco_poste", (sx * 0.72, 0.3, z1 + 1.15), (0.14, 0.14, 1.6), madeira, 0)
    montar(lambda: telhado_lajes(1.6, 1.4, 0.55, telha, beiral=0.15, esp=0.12), 0, 0.3, z1 + 1.95, math.pi / 2)
    cilindro("sarilho", (0, 0.3, z1 + 1.55), 0.1, 1.5, madeira, 6, rot=(0, math.pi / 2, 0), bevel=0)
    cx("manivela", (0.85, 0.3, z1 + 1.4), (0.06, 0.06, 0.35), madeira, 0)
    coluna("balde", 0.9, -0.3, z1, 0.18, 0.3, madeira, 8, bevel=0.02)
    # bancos e canteiro na praça
    for a in (0.9, 2.3):
        cx("banco", (math.cos(a) * 2.3, 0.4 + math.sin(a) * 2.0, z1 + 0.3), (1.2, 0.35, 0.1), madeira, 0.02,
           rot=(0, 0, a + math.pi / 2))
        for k in (-1, 1):
            cx("banco_pe", (math.cos(a) * 2.3 + k * 0.45 * -math.sin(a), 0.4 + math.sin(a) * 2.0 + k * 0.45 * math.cos(a),
                            z1 + 0.13), (0.1, 0.3, 0.26), madeira, 0, rot=(0, 0, a + math.pi / 2))

    # salão comunitário no fundo (sem símbolos religiosos): pórtico, janelas altas e lanternim de sino
    def salao():
        cx("alicerce", (0, 0, 0.25), (5.2, 7.2, 0.5), pedra, 0.06)
        cx("parede", (0, 0, 0.5 + 1.6), (4.8, 6.8, 3.2), parede, 0.05)
        for sx in (-1, 1):
            for sy in (-1, 1):
                cx("cunhal", (sx * 2.42, sy * 3.42, 2.1), (0.3, 0.3, 3.2), pedra, 0.03)
            for k in range(3):
                cx("janela_alta", (sx * 2.45, -1.8 + k * 1.8, 2.3), (0.1, 0.7, 1.5), madeira, 0.02)
                cx("arco_janela", (sx * 2.47, -1.8 + k * 1.8, 3.15), (0.1, 0.9, 0.2), pedra, 0.02)

        def teto():
            telhado_lajes(4.8, 6.8, 2.2, telha, beiral=0.35, esp=0.2, cumeeira=telha)
            for sy in (-1, 1):
                empena(4.78, 2.16, sy * 3.39, parede)
        montar(teto, 0, 0, 3.7)
        cx("oculo", (0, -3.45, 4.5), (0.8, 0.1, 0.8), madeira, 0.03)
        # pórtico com colunas e frontão
        cx("portico_piso", (0, -4.0, 0.2), (3.2, 1.4, 0.4), pedra, 0.04)
        for sx in (-1, 1):
            coluna("coluna", sx * 1.25, -4.4, 0.4, 0.16, 2.3, pedra, 8, bevel=0)
        cx("verga", (0, -4.1, 2.85), (3.0, 1.1, 0.3), pedra, 0.04)
        montar(lambda: (telhado_lajes(3.0, 1.1, 0.7, telha, beiral=0.12, esp=0.14),
                        empena(2.98, 0.68, -0.55, parede)), 0, -4.1, 3.0)
        cx("porta", (0, -3.45, 1.5), (1.3, 0.12, 2.0), madeira, 0.03)
        # lanternim quadrado na cumeeira, com telhado em pirâmide e esfera na ponta
        cx("lanternim", (0, -2.2, 5.6), (1.3, 1.3, 1.6), parede, 0.04)
        for k in range(4):
            a = k * math.pi / 2
            cx("abertura", (math.sin(a) * 0.66, -2.2 - math.cos(a) * 0.66, 5.85), (0.55, 0.1, 0.7), madeira, 0,
               rot=(0, 0, a))
        cilindro("lanternim_teto", (0, -2.2, 6.85), 1.1, 0.9, telha, 4, rot=(0, 0, math.pi / 4), bevel=0.02,
                 raio2=0.05)
        esc("pinha", (0, -2.2, 7.4), 0.16, pedra, 8, 5)
        coluna("chamine", 1.5, 2.0, 4.2, 0.28, 2.2, pedra, 6, bevel=0)
    montar(salao, 0, 7.0, z0)

    # casinhas em volta da praça (duas com telhado de palha)
    montar(lambda: casa(parede, telha, madeira, pedra, 3.0, 3.6, 2.0, 1.5), -6.1, 4.6, z0, 0.25)
    montar(lambda: casa(parede, trigo, madeira, pedra, 3.4, 3.0, 1.8, 1.4, cumeeira_x=True), -7.6, -1.2, z0, math.pi / 2)
    montar(lambda: casa(parede, telha, madeira, pedra, 2.8, 3.4, 2.0, 1.4, chamine=1), -3.0, -7.0, z0, 0.12)
    montar(lambda: casa(parede, telha, madeira, pedra, 3.6, 3.0, 2.1, 1.5, cumeeira_x=True), 3.4, -7.2, z0, -0.15)
    montar(lambda: casa(parede, trigo, madeira, pedra, 3.0, 3.4, 1.9, 1.5), 6.9, -3.0, z0, -math.pi / 2)
    montar(lambda: casa(parede, telha, madeira, pedra, 2.8, 3.0, 1.9, 1.3, enxaimel=False), 5.0, 3.4, z0, -0.35)

    # plantações com cercas: trigo à direita do fundo, horta e trigo à esquerda da frente
    def campo(w, d, linhas, cores):
        cx("solo", (0, 0, 0.04), (w, d, 0.08), terra, 0)
        for i in range(linhas):
            x = -w / 2 + (i + 0.5) * w / linhas
            cx("leira", (x, 0, 0.2), (w / linhas * 0.6, d - 0.5, 0.3), cores[i % len(cores)], 0.06)
        for sx in (-1, 1):
            cerca(sx * (w / 2 + 0.2), -d / 2 - 0.2, sx * (w / 2 + 0.2), d / 2 + 0.2, 0, madeira)
        cerca(-w / 2 - 0.2, d / 2 + 0.2, w / 2 + 0.2, d / 2 + 0.2, 0, madeira)
    montar(lambda: campo(4.4, 4.0, 6, (trigo,)), 7.6, 7.4, z0, 0.35)
    montar(lambda: campo(4.6, 3.6, 6, (folha, folha, folha, trigo, trigo, trigo)), -7.6, -6.6, z0, 0.3)
    # medas de feno e uma carroça
    for x, y in ((9.4, 4.3), (10.0, 3.0)):
        coluna("feno", x, y, z0, 0.6, 1.1, trigo, 8, bevel=0.03, raio2=0.15)

    def carroca():
        cx("carroca", (0, 0, 0.75), (1.2, 2.0, 0.3), madeira, 0.03)
        for sx in (-1, 1):
            cx("grade", (sx * 0.58, 0, 1.0), (0.06, 2.0, 0.35), madeira, 0)
            cilindro("roda", (sx * 0.75, 0.3, 0.55), 0.5, 0.1, madeira, 10, rot=(0, math.pi / 2, 0), bevel=0)
            cx("varal", (sx * 0.4, -1.6, 0.6), (0.08, 1.6, 0.08), madeira, 0, rot=(-0.2, 0, 0))
        cx("carga", (0, 0.3, 1.1), (1.0, 1.2, 0.45), trigo, 0.1)
    montar(carroca, 3.2, -3.4, z1, 0.9)
    # pilha de lenha e caixotes junto às casas
    for i in range(3):
        for j in range(3 - i):
            cilindro("lenha", (-4.3 + j * 0.3 + i * 0.15, 5.9 - 1.2, z0 + 0.15 + i * 0.26), 0.14, 1.0, madeira, 6,
                     rot=(math.pi / 2, 0, 0), bevel=0)
    cx("caixote", (6.4, -0.9, z1 + 0.3), (0.6, 0.6, 0.6), madeira, 0.04, rot=(0, 0, 0.3))
    cx("caixote", (6.9, -0.7, z1 + 0.25), (0.5, 0.5, 0.5), madeira, 0.04, rot=(0, 0, -0.2))
    # cercas de jardim na frente
    cerca(-1.0, -9.6, -4.8, -9.4, z0, madeira)
    cerca(1.6, -9.6, 5.4, -9.7, z0, madeira)

    # árvores na borda (redondas e pinheiros)
    for x, y, s, p in ((-10.2, 2.6, 1.0, False), (-9.6, 6.2, 1.1, True), (-3.6, 10.2, 0.9, False),
                       (3.2, 10.4, 1.0, True), (10.4, -2.6, 1.0, False), (9.6, -6.6, 0.9, True),
                       (-10.0, -3.6, 0.85, True), (-0.2, -10.8, 0.8, False), (6.4, -9.2, 0.85, False),
                       (-5.6, 8.6, 0.8, False), (10.6, 0.4, 0.75, True)):
        montar(lambda s=s, p=p: arvore(folha, madeira, s, p), x, y, z0)
    # arbustos e flores pelo caminho
    for x, y in ((-1.6, -4.4), (1.9, -4.2), (-4.6, 2.6), (3.2, 1.6), (-2.6, 4.6), (2.4, 5.0)):
        esc("arbusto", (x, y, z0 + 0.25), 0.45, folha, 8, 5, sz=0.75)
    return juntar("mapa_village")


MODELOS = {
    "mapa_mon_militia": mapa_mon_militia,
    "mapa_mon_convoy": mapa_mon_convoy,
    "mapa_mon_bunker": mapa_mon_bunker,
    "mapa_mon_colossus": mapa_mon_colossus,
    "mapa_boss": mapa_boss,
    "mapa_village": mapa_village,
}
