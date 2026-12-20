# 7x Kingdom — fortalezas do mapa-múndi: base da nação rival (NPC). O Forte e a Capital
# estão em fortes_castelo.py.
# Frente (portão) em -Y (ver base.py). Forte ~44 × 44 × 16, Capital ~70 × 70 × 28, base rival ~26 × 26 × 12.
# Sem bandeiras, textos ou símbolos nacionais: o jogo põe a bandeira e as cores do dono por cima
# (os mastros ficam vazios de propósito).
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import (bloco, caixa, cilindro, coluna, esfera, juntar, malha, mat, telhado, telhado4)  # noqa: E402


# ---------------------------------------------------------------- utilidades deste arquivo
def cx(nome, pos, tam, m, bevel=0.04, rot=(0, 0, 0), seg=1):
    """Caixa com chanfro de poucos segmentos (para detalhes pequenos e repetidos, poupa triângulos)."""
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


def um_segmento():
    """Deixa todos os chanfros da cena com 1 segmento (mesmo visual de longe, bem menos triângulos)."""
    for o in bpy.context.scene.objects:
        for md in getattr(o, "modifiers", []):
            if md.type == "BEVEL":
                md.segments = 1


def _normais(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    return o


def tronco(nome, x, y, z0, w0, d0, w1, d1, h, m, bevel=0.06, rz=0.0):
    """Pirâmide truncada retangular (base w0 × d0, topo w1 × d1): talude de muralha, pódio, plataforma."""
    vs = [(-w0 / 2, -d0 / 2, 0), (w0 / 2, -d0 / 2, 0), (w0 / 2, d0 / 2, 0), (-w0 / 2, d0 / 2, 0),
          (-w1 / 2, -d1 / 2, h), (w1 / 2, -d1 / 2, h), (w1 / 2, d1 / 2, h), (-w1 / 2, d1 / 2, h)]
    fs = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return malha(nome, vs, fs, m, (x, y, z0), rz, bevel)


def rampa(nome, x0, y0, x1, y1, larg, z0, z1, m, zb=None, bevel=0.04):
    """Rampa maciça que sobe de (x0,y0) na altura z0 até (x1,y1) na altura z1, com fundo em zb."""
    zb = min(z0, z1) - 0.05 if zb is None else zb
    L = math.hypot(x1 - x0, y1 - y0)
    w = larg / 2
    vs = [(0, -w, zb), (L, -w, zb), (L, w, zb), (0, w, zb), (0, -w, z0), (L, -w, z1), (L, w, z1), (0, w, z0)]
    fs = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return malha(nome, vs, fs, m, (x0, y0, 0), math.atan2(y1 - y0, x1 - x0), bevel)


def parede_arco(nome, x, y, z0, larg, alt, prof, vao, h0, m, n=8, bevel=0.05, rz=0.0):
    """Parede maciça (larg × prof × alt) com um vão em arco pleno embaixo (largura vao, ombreira h0).
    O vão atravessa a parede de lado a lado (portão aberto)."""
    W, r = larg / 2, vao / 2
    arco = [(-r * math.cos(math.pi * i / n), h0 + r * math.sin(math.pi * i / n)) for i in range(n + 1)]
    topo = [(u * W / r, alt) for u, _ in arco]
    contorno = [(-W, 0), (-r, 0)] + arco + [(r, 0), (W, 0)] + topo[::-1]
    N = len(contorno)
    vs = [(u, -prof / 2, w) for u, w in contorno] + [(u, prof / 2, w) for u, w in contorno]
    ia = {i: 2 + i for i in range(n + 1)}
    it = {i: N - 1 - i for i in range(n + 1)}
    frente = [(0, 1, ia[0], it[0]), (n + 3, n + 4, it[n], ia[n])]
    frente += [(ia[i], ia[i + 1], it[i + 1], it[i]) for i in range(n)]
    fs = frente + [tuple(N + k for k in f[::-1]) for f in frente]
    fs += [(i, (i + 1) % N, N + (i + 1) % N, N + i) for i in range(N)]
    o = malha(nome, vs, fs, m, (x, y, z0), rz, bevel)
    return _normais(o)


def ameias_lin(nome, x0, y0, x1, y1, z0, m, tam=0.8, alt=0.9, passo=1.6, prof=0.6):
    """Ameias (dentes) de (x0,y0) a (x1,y1). Devolve n: os vãos ficam nas frações k/n (bom para canhões)."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    n = max(1, int(L / passo))
    rz = math.atan2(dy, dx)
    for i in range(n):
        f = (i + 0.5) / n
        cx(nome, (x0 + dx * f, y0 + dy * f, z0 + alt / 2), (tam, prof, alt), m, 0, rot=(0, 0, rz))
    return n


def ameias_anel(nome, x, y, raio, z0, m, n=10, tam=0.75, alt=0.85):
    for i in range(n):
        a = (i + 0.5) / n * math.tau
        cx(nome, (x + math.cos(a) * raio, y + math.sin(a) * raio, z0 + alt / 2), (0.55, tam, alt), m, 0,
           rot=(0, 0, a))


def seteiras_anel(nome, x, y, raio, z, m, n=4, a0=0.0, larg=0.3, alt=1.0):
    for i in range(n):
        a = a0 + i / n * math.tau
        cx(nome, (x + math.cos(a) * raio, y + math.sin(a) * raio, z), (0.2, larg, alt), m, 0, rot=(0, 0, a))


def torre_redonda(x, y, z0, r, h, pedra, pedra2, teto, escuro, ouro=None, teto_alt=None, lados=16, n_ameias=10,
                  seteiras=True, mastro=None):
    """Torre redonda: talude, corpo, cinta de mísulas, ameias e telhado cônico pontudo por cima."""
    coluna("torre_talude", x, y, z0, r * 1.18, 1.4, pedra2, lados, bevel=0.04, raio2=r)
    coluna("torre_corpo", x, y, z0 + 1.4, r, h - 1.4, pedra, lados, bevel=0.04)
    coluna("torre_faixa", x, y, z0 + h * 0.45, r + 0.08, 0.3, pedra2, lados, bevel=0)
    zt = z0 + h
    coluna("torre_misula", x, y, zt - 0.5, r, 0.5, pedra2, lados, bevel=0, raio2=r + 0.45)
    coluna("torre_cinta", x, y, zt, r + 0.45, 0.45, pedra2, lados, bevel=0.04)
    ameias_anel("torre_ameia", x, y, r + 0.2, zt + 0.45, pedra, n_ameias)
    # tambor do telhado (recuado) e cone de ardósia com beiral largo
    coluna("torre_tambor", x, y, zt + 0.45, r * 0.82, 1.3, pedra, lados, bevel=0)
    ta = teto_alt or r * 1.7
    coluna("torre_teto", x, y, zt + 1.6, r + 0.35, ta, teto, lados, bevel=0.03, raio2=0.04)
    coluna("torre_beiral", x, y, zt + 1.45, r + 0.4, 0.2, teto, lados, bevel=0)
    topo = zt + 1.6 + ta
    if ouro is not None:
        esfera("torre_ponta", (x, y, topo - 0.1), 0.28, ouro, 8, 4)
    if mastro is not None:
        coluna("mastro", x, y, topo - 0.3, 0.07, 2.2, mastro, 6, bevel=0)
    if seteiras:
        seteiras_anel("seteira", x, y, r + 0.02, z0 + h * 0.3, escuro, 4, a0=math.pi / 4)
        seteiras_anel("seteira", x, y, r + 0.02, z0 + h * 0.7, escuro, 4, a0=0.0)
    return topo


def torre_quadrada(x, y, z0, s, h, pedra, pedra2, teto, escuro, teto_alt=3.5, ouro=None):
    """Torre quadrada com talude, cinta, ameias nos cantos e telhado em pirâmide."""
    tronco("tq_talude", x, y, z0, s + 0.8, s + 0.8, s, s, 1.2, pedra2)
    bloco("tq_corpo", x, y, z0 + 1.2, s, s, h - 1.2, pedra, 0.08)
    zt = z0 + h
    bloco("tq_cinta", x, y, zt, s + 0.7, s + 0.7, 0.45, pedra2, 0.06)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("tq_ameia", (x + sx * (s / 2 + 0.05), y + sy * (s / 2 + 0.05), zt + 0.9), (0.9, 0.9, 0.9), pedra, 0)
    telhado4("tq_teto", x, y, zt + 0.45, s + 0.2, s + 0.2, teto_alt, teto, topo=0.0, beiral=0.3)
    if ouro is not None:
        esfera("tq_ponta", (x, y, zt + 0.45 + teto_alt), 0.25, ouro, 8, 4)
    for sx in (-1, 1):
        cx("seteira", (x + sx * (s / 2 + 0.02), y, z0 + h * 0.62), (0.12, 0.3, 1.0), escuro, 0)
    cx("seteira", (x, y - s / 2 - 0.02, z0 + h * 0.62), (0.3, 0.12, 1.0), escuro, 0)
    return zt + 0.45 + teto_alt


def caixote(x, y, z0, s, m, faixa, rz=0.0):
    cx("caixote", (x, y, z0 + s * 0.35), (s, s * 0.7, s * 0.7), m, 0.05, rot=(0, 0, rz))
    cx("tampa", (x, y, z0 + s * 0.72), (s * 1.04, s * 0.74, s * 0.06), faixa, 0.02, rot=(0, 0, rz))


def barril(x, y, z0, m, aro, r=0.35, h=0.9):
    coluna("barril", x, y, z0, r, h, m, 10, bevel=0.03)
    coluna("aro", x, y, z0 + h * 0.22, r + 0.02, 0.07, aro, 10, bevel=0)
    coluna("aro", x, y, z0 + h * 0.72, r + 0.02, 0.07, aro, 10, bevel=0)


def sacos(x0, y0, x1, y1, z0, m, camadas=2, comp=0.85):
    """Fileira de sacos de areia em camadas desencontradas."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    rz = math.atan2(dy, dx)
    n = max(1, round(L / comp))
    for c in range(camadas):
        for i in range(n - (c % 2)):
            f = (i + 0.5 + (c % 2) * 0.5) / n
            cx("saco", (x0 + dx * f, y0 + dy * f, z0 + 0.17 + c * 0.3), (comp * 0.98, 0.5, 0.34), m, 0.12,
               rot=(0, 0, rz))


def anel_sacos(x, y, raio, z0, m, camadas=2, abertura=None, comp=0.85):
    n = max(6, round(math.tau * raio / comp))
    for c in range(camadas):
        for i in range(n):
            a = (i + 0.5 * (c % 2)) / n * math.tau
            if abertura is not None:
                d = (a - abertura + math.pi) % math.tau - math.pi
                if abs(d) < 0.5:
                    continue
            cx("saco", (x + math.cos(a) * raio, y + math.sin(a) * raio, z0 + 0.17 + c * 0.3),
               (comp * 1.02, 0.5, 0.34), m, 0.12, rot=(0, 0, a + math.pi / 2))


def porta_aberta(x, y, z0, larg, alt, m, ferro, lado, abre=math.radians(72)):
    """Folha de portão de madeira aberta para dentro (+Y). lado = -1 (esquerda) ou 1 (direita)."""
    hx = x + lado * larg / 2
    # a folha começa na dobradiça e vai para o centro do vão, girada para dentro
    ang = (math.pi - abre) if lado > 0 else abre
    cxp = hx + math.cos(ang) * larg / 4
    cyp = y + math.sin(ang) * larg / 4
    cx("folha", (cxp, cyp, z0 + alt / 2), (larg / 2, 0.22, alt), m, 0.04, rot=(0, 0, ang))
    for h in (0.25, 0.75):
        cx("ferragem", (cxp, cyp, z0 + alt * h), (larg / 2 + 0.02, 0.26, 0.14), ferro, 0, rot=(0, 0, ang))


def torre_vigia(x, y, z0, alt, madeira, telha, tabua):
    """Torre de vigia de madeira com quatro pernas, travessas em X, guarita e telhado."""
    a = 0.95
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("perna", (x + sx * a, y + sy * a, z0 + alt / 2), (0.26, 0.26, alt), madeira, 0.03,
               rot=(sy * 0.05, -sx * 0.05, 0))
    for h in (alt * 0.3, alt * 0.68):
        for sy in (-1, 1):
            cx("travessa", (x, y + sy * a, z0 + h), (2 * a, 0.14, 0.14), madeira, 0)
        for sx in (-1, 1):
            cx("travessa", (x + sx * a, y, z0 + h), (0.14, 2 * a, 0.14), madeira, 0)
    for sy in (-1, 1):
        cx("x", (x, y + sy * a, z0 + alt * 0.49), (0.1, 0.1, alt * 0.48), madeira, 0, rot=(0, 0.78, 0))
        cx("x", (x, y + sy * a, z0 + alt * 0.49), (0.1, 0.1, alt * 0.48), madeira, 0, rot=(0, -0.78, 0))
    zt = z0 + alt
    cx("piso", (x, y, zt + 0.1), (2.8, 2.8, 0.2), tabua, 0.04)
    for sx, sy, l, w in ((0, -1, 2.8, 0.14), (0, 1, 2.8, 0.14), (-1, 0, 0.14, 2.8), (1, 0, 0.14, 2.8)):
        cx("parapeito", (x + sx * 1.33, y + sy * 1.33, zt + 0.6), (l, w, 0.8), tabua, 0.03)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("pilar", (x + sx * 1.25, y + sy * 1.25, zt + 1.15), (0.14, 0.14, 1.9), madeira, 0)
    telhado4("telhado_vigia", x, y, zt + 2.05, 3.0, 3.0, 1.3, telha, topo=0.0, beiral=0.2)


# (Forte e Capital do mapa: ver mapa/fortes_castelo.py)


# ---------------------------------------------------------------- base da nação rival (NPC)
def palicada(x0, y0, x1, y1, z0, tora, pedra, alt=3.2, passo=0.52):
    """Paliçada de toras pontudas sobre um alicerce baixo de pedra, com duas travessas por dentro."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    rz = math.atan2(dy, dx)
    n = max(2, int(L / passo))
    bloco("alicerce", (x0 + x1) / 2, (y0 + y1) / 2, z0, L + 0.6, 1.2, 0.5, pedra, 0.05, rz=rz)
    for i in range(n):
        f = (i + 0.5) / n
        h = alt * (0.92 + 0.08 * ((i * 7) % 3) / 2)
        x, y = x0 + dx * f, y0 + dy * f
        coluna("tora", x, y, z0 + 0.4, 0.27, h, tora, 6, bevel=0)
        coluna("tora_ponta", x, y, z0 + 0.4 + h, 0.27, 0.55, tora, 6, bevel=0, raio2=0.02)
    # travessas do lado de dentro (normal para dentro = esquerda da direção)
    nx, ny = -math.sin(rz), math.cos(rz)
    for hz in (1.2, 2.6):
        cx("travessa", ((x0 + x1) / 2 + nx * 0.32, (y0 + y1) / 2 + ny * 0.32, z0 + hz), (L, 0.18, 0.22), tora, 0,
           rot=(0, 0, rz))


def metralhadora(escuro):
    """Metralhadora pesada em tripé, na origem, apontando para -Y."""
    for a in (0.0, 2.1, -2.1):
        cx("tripe", (math.sin(a) * 0.3, math.cos(a) * 0.3, 0.28), (0.07, 0.07, 0.7), escuro, 0,
           rot=(math.cos(a) * 0.5, -math.sin(a) * 0.5, 0))
    cx("mg_corpo", (0, 0.05, 0.62), (0.28, 0.75, 0.26), escuro, 0.03)
    cilindro("mg_cano", (0, -0.65, 0.66), 0.07, 0.9, escuro, 6, rot=(math.pi / 2, 0, 0), bevel=0)
    cx("mg_escudo", (0, -0.28, 0.75), (0.75, 0.06, 0.5), escuro, 0.02)


def mapa_ai():
    terra = mat("terra", "#8b7550", 1.0)
    pedra = mat("pedra_cinza", "#7b766b", 0.9)
    madeira = mat("madeira", "#6a4a2c", 0.85)
    telha = mat("telha", "#7e3a2c", 0.75)
    tijolo = mat("tijolo", "#9b4b33", 0.85)
    escuro = mat("escuro", "#2e3135", 0.45, 0.5)
    saco = mat("saco", "#b7a477", 1.0)
    lona = mat("lona", "#5c653f", 0.9)

    tronco("monte", 0, 0, 0, 26.0, 26.0, 23.6, 23.6, 0.6, terra, 0.1)
    z0 = 0.6
    A = 10.6

    # frente de pedra (-Y) com portão em arco entre duas torres quadradas
    H, T = 3.4, 1.4
    for xa, xb in ((-A, -5.1), (5.1, A)):
        bloco("muro", (xa + xb) / 2, -A, z0, xb - xa, T, H, pedra, 0.06)
        tronco("muro_talude", (xa + xb) / 2, -A - 0.25, z0, xb - xa, T + 0.5, xb - xa, T, 1.0, pedra, 0.04)
        bloco("muro_cinta", (xa + xb) / 2, -A - T / 2 - 0.05, z0 + H - 0.75, xb - xa, 0.3, 0.3, madeira, 0.02)
        ameias_lin("ameia", xa, -A - 0.5, xb, -A - 0.5, z0 + H, pedra, tam=0.6, alt=0.7, passo=1.2, prof=0.45)
        bloco("adarve", (xa + xb) / 2, -A + 0.9, z0 + H - 0.9, xb - xa, 0.8, 0.15, madeira, 0)
    for sx in (-1, 1):
        torre_quadrada(sx * 3.6, -A, 0.0, 3.0, 6.2, pedra, pedra, telha, escuro, teto_alt=2.6)
    parede_arco("arco", 0, -A, z0, 4.4, 4.2, 2.0, 2.6, 1.7, pedra, n=8)
    bloco("arco_topo", 0, -A, z0 + 4.2, 4.6, 2.2, 0.3, madeira, 0.03)
    ameias_lin("ameia", -2.1, -A - 0.85, 2.1, -A - 0.85, z0 + 4.5, pedra, tam=0.6, alt=0.7, passo=1.3, prof=0.45)
    porta_aberta(0, -A + 0.95, z0, 2.5, 2.9, madeira, escuro, -1, abre=math.radians(65))
    porta_aberta(0, -A + 0.95, z0, 2.5, 2.9, madeira, escuro, 1, abre=math.radians(65))
    rampa("rampa", 0, -13.6, 0, -A - 1.0, 3.0, 0.05, z0, terra, zb=0)

    # paliçada de toras nos lados e no fundo
    palicada(-A, -A + 1.5, -A, A, z0, madeira, pedra)       # esquerda (de frente p/ trás)
    palicada(A, A, A, -A + 1.5, z0, madeira, pedra)          # direita
    palicada(-A, A, A, A, z0, madeira, pedra)                # fundo  (dentro = -Y)
    # torres de canto: redondas de pedra na frente, de vigia de madeira no fundo
    for sx in (-1, 1):
        torre_redonda(sx * A, -A, 0.0, 1.9, 5.4, pedra, pedra, telha, escuro, teto_alt=3.0, lados=12, n_ameias=8,
                      seteiras=False)
        torre_vigia(sx * (A - 0.9), A - 0.9, z0, 5.0, madeira, telha, madeira)

    # torre de menagem de pedra com torreão e telhado vermelho-escuro
    kx, ky = -3.2, 4.4
    tronco("menagem_base", kx, ky, z0, 8.0, 7.0, 7.4, 6.4, 0.8, pedra, 0.05)
    bloco("menagem", kx, ky, z0 + 0.8, 7.0, 6.0, 5.0, pedra, 0.08)
    bloco("menagem_cinta", kx, ky, z0 + 5.8, 7.6, 6.6, 0.35, madeira, 0.03)
    for (xa, ya), (xb, yb) in (((-3.7, -3.2), (3.7, -3.2)), ((-3.7, 3.2), (3.7, 3.2)),
                               ((-3.7, -3.2), (-3.7, 3.2)), ((3.7, -3.2), (3.7, 3.2))):
        ameias_lin("ameia", kx + xa, ky + ya, kx + xb, ky + yb, z0 + 6.15, pedra, tam=0.55, alt=0.65, passo=1.1,
                   prof=0.4)
    tx, ty = kx - 1.2, ky + 0.8
    bloco("torreao", tx, ty, z0 + 6.15, 3.4, 3.4, 3.0, pedra, 0.06)
    bloco("torreao_cinta", tx, ty, z0 + 9.15, 3.9, 3.9, 0.3, madeira, 0.03)
    telhado4("torreao_teto", tx, ty, z0 + 9.45, 3.9, 3.9, 2.0, telha, topo=0.0, beiral=0.25)
    coluna("mastro", tx, ty, z0 + 11.2, 0.06, 1.6, escuro, 6, bevel=0)
    caixa("menagem_porta", (kx + 1.0, ky - 3.05, z0 + 1.9), (1.4, 0.14, 2.2), madeira, 0.03)
    for u in (-2.2, 2.6):
        cx("seteira", (kx + u, ky - 3.04, z0 + 3.8), (0.35, 0.12, 1.0), escuro, 0)
    for v in (-1.5, 1.5):
        cx("seteira", (kx - 3.54, ky + v, z0 + 3.8), (0.12, 0.35, 1.0), escuro, 0)
        cx("seteira", (kx + 3.54, ky + v, z0 + 3.8), (0.12, 0.35, 1.0), escuro, 0)
    cx("seteira", (tx, ty - 1.74, z0 + 7.8), (0.4, 0.12, 0.9), escuro, 0)
    for i in range(3):
        bloco("degrau", kx + 1.0, ky - 3.3 - i * 0.4, z0, 2.0, 0.5, 0.75 - i * 0.25, pedra, 0.02)

    # oficina/fábrica de tijolo com teto de zinco e duas chaminés altas fumegantes
    fx, fy = 5.6, 4.6
    bloco("fabrica", fx, fy, z0, 5.0, 8.0, 3.4, tijolo, 0.06)
    bloco("fabrica_cinta", fx, fy, z0 + 3.1, 5.2, 8.2, 0.3, pedra, 0.03)
    telhado("fabrica_teto", fx, fy, z0 + 3.4, 5.2, 8.2, 1.6, escuro, beiral=0.2)
    telhado("lanternim", fx, fy, z0 + 4.85, 1.2, 5.0, 0.5, escuro, beiral=0.1)
    bloco("lanternim_base", fx, fy, z0 + 4.5, 0.9, 5.0, 0.4, escuro, 0)
    caixa("fabrica_portao", (fx - 2.55, fy - 1.0, z0 + 1.3), (0.14, 2.2, 2.6), madeira, 0.03)
    for v in (-3.0, 1.6, 3.0):
        cx("janela", (fx - 2.54, fy + v, z0 + 2.1), (0.12, 0.8, 1.1), escuro, 0)
    for u in (-1.2, 1.2):
        cx("janela", (fx + u, fy - 4.04, z0 + 2.1), (0.8, 0.12, 1.1), escuro, 0)
    for cxx, cyy, h in ((fx + 1.3, fy + 5.0, 11.0), (fx - 1.1, fy + 5.2, 9.6)):
        bloco("chamine_base", cxx, cyy, z0, 1.7, 1.7, 1.2, pedra, 0.05)
        coluna("chamine", cxx, cyy, z0 + 1.2, 0.7, h - 1.2, tijolo, 10, bevel=0.02, raio2=0.5)
        coluna("chamine_anel", cxx, cyy, z0 + h - 0.6, 0.62, 0.3, escuro, 10, bevel=0)
        coluna("chamine_boca", cxx, cyy, z0 + h - 0.15, 0.58, 0.3, escuro, 10, bevel=0)
        coluna("chamine_fuligem", cxx, cyy, z0 + h + 0.1, 0.42, 0.06, escuro, 10, bevel=0)
    # tanque de combustível deitado em berços
    for v in (-0.9, 0.9):
        bloco("berco", 7.2, -3.4 + v, z0, 1.6, 0.4, 0.6, pedra, 0.03)
    cilindro("tanque_comb", (7.2, -3.4, z0 + 1.15), 0.85, 3.2, escuro, 12, rot=(math.pi / 2, 0, 0), bevel=0.05)
    for v in (-1.0, 0.0, 1.0):
        cilindro("tanque_aro", (7.2, -3.4 + v, z0 + 1.15), 0.88, 0.1, madeira, 12, rot=(math.pi / 2, 0, 0), bevel=0)

    # barracas de lona e casebre de madeira
    for v in (-3.0, 0.4):
        telhado("barraca", -7.4, v, z0, 2.6, 3.0, 1.8, lona, rz=math.pi / 2, beiral=0.0)
        caixa("barraca_porta", (-7.4, v - 1.52, z0 + 0.55), (0.6, 0.06, 1.0), escuro, 0)
    bloco("casebre", 1.8, -1.8, z0, 3.2, 2.4, 2.0, madeira, 0.04)
    telhado("casebre_teto", 1.8, -1.8, z0 + 2.0, 2.6, 3.6, 1.0, telha, rz=math.pi / 2, beiral=0.2)
    caixa("casebre_porta", (1.8, -3.04, z0 + 0.8), (0.8, 0.12, 1.5), escuro, 0.02)

    # ninhos de metralhadora de sacos de areia dos dois lados da entrada e na frente do portão
    for sx in (-1, 1):
        anel_sacos(sx * 5.6, -6.6, 1.3, z0, saco, camadas=2, abertura=math.pi / 2)
        montar(lambda: metralhadora(escuro), sx * 5.6, -6.7, z0, 0.0)
        sacos(sx * 1.9, -12.3, sx * 5.6, -12.3, 0.0, saco, camadas=2)
        sacos(sx * 5.6, -12.3, sx * 6.6, -11.6, 0.0, saco, camadas=2)
    # caixotes, tambores e uma carroça de suprimentos
    for x, y, z, rz in ((-1.2, -6.0, 0, 0.1), (-0.2, -6.3, 0, -0.2), (-0.7, -6.1, 0.55, 0.3), (8.6, 1.0, 0, 0.0),
                        (8.4, 0.0, 0, 0.4)):
        caixote(x, y, z0 + z, 0.8, madeira, lona, rz)
    for x, y in ((-8.6, 3.6), (-8.0, 3.9), (-8.4, 4.6), (8.4, -6.4), (7.8, -6.8)):
        barril(x, y, z0, escuro, telha, r=0.3, h=0.8)
    return juntar("mapa_ai")


MODELOS = {"mapa_ai": mapa_ai}
