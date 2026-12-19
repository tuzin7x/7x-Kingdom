# 7x Kingdom — fortalezas do mapa-múndi: Forte capturável, Capital do reino e base da nação rival (NPC).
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


def canhao(madeira, metal, s=1.0, elev=6):
    """Canhão antigo em carreta de madeira, na origem, apontando para -Y."""
    cx("carreta", (0, 0.25 * s, 0.38 * s), (0.8 * s, 1.5 * s, 0.42 * s), madeira, 0.05)
    for sx in (-1, 1):
        cilindro("roda", (sx * 0.5 * s, -0.25 * s, 0.36 * s), 0.36 * s, 0.14 * s, madeira, 8, rot=(0, math.pi / 2, 0),
                 bevel=0)
        cilindro("roda", (sx * 0.5 * s, 0.75 * s, 0.26 * s), 0.26 * s, 0.14 * s, madeira, 6, rot=(0, math.pi / 2, 0),
                 bevel=0)
    e = math.radians(elev)
    rot = (math.pi / 2 - e, 0, 0)
    d = (0, -math.cos(e), math.sin(e))
    p0 = (0, 0.1 * s, 0.78 * s)

    def ao_longo(t):
        return (0, p0[1] + d[1] * t * s, p0[2] + d[2] * t * s)
    cilindro("cano", ao_longo(0.55), 0.24 * s, 2.1 * s, metal, 8, rot=rot, raio2=0.17 * s, bevel=0)
    cilindro("boca", ao_longo(1.55), 0.22 * s, 0.22 * s, metal, 8, rot=rot, bevel=0)
    cilindro("anel", ao_longo(-0.1), 0.27 * s, 0.14 * s, metal, 8, rot=rot, bevel=0)
    esfera("culatra", ao_longo(-0.55), 0.13 * s, metal, 6, 4)


def balas(x, y, z0, m, s=0.22):
    """Pirâmide de balas de canhão."""
    for i, (dx, dy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        esfera("bala", (x + dx * s, y + dy * s, z0 + s), s, m, 6, 4)
    esfera("bala", (x, y, z0 + s * 2.4), s, m, 6, 4)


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


def casa(x, y, z0, w, d, h, parede, teto, madeira, escuro, ridge_x=False, roof_h=None, enxaimel=True,
         chamine=None, porta=True, janelas_n=None):
    """Casa de muros claros com vigas de madeira (enxaimel), telhado de duas águas e chaminé.
    ridge_x=True: cumeeira ao longo de X (fachada comprida para a frente, -Y)."""
    bloco("casa_parede", x, y, z0, w, d, h, parede, 0.06)
    rh = roof_h or min(w, d) * 0.45
    if ridge_x:
        telhado("casa_teto", x, y, z0 + h, d + 0.1, w + 0.1, rh, teto, rz=math.pi / 2, beiral=0.3)
    else:
        telhado("casa_teto", x, y, z0 + h, w + 0.1, d + 0.1, rh, teto, beiral=0.3)
    if enxaimel:
        for sx in (-1, 1):
            for sy in (-1, 1):
                cx("viga", (x + sx * (w / 2 + 0.02), y + sy * (d / 2 + 0.02), z0 + h / 2), (0.24, 0.24, h), madeira, 0)
        cx("viga", (x, y - d / 2 - 0.04, z0 + h - 0.12), (w + 0.1, 0.16, 0.2), madeira, 0)
        cx("viga", (x, y - d / 2 - 0.04, z0 + h * 0.5), (w + 0.1, 0.14, 0.16), madeira, 0)
    # fachada da frente (-Y): porta e janelas
    if porta:
        cx("porta", (x, y - d / 2 - 0.05, z0 + 0.8), (0.9, 0.14, 1.6), madeira, 0.03)
    nj = janelas_n if janelas_n is not None else max(1, int(w / 2.2))
    for i in range(nj):
        u = x - w / 2 + (i + 0.5) * w / nj
        if porta and abs(u - x) < 0.8:
            continue
        cx("janela", (u, y - d / 2 - 0.05, z0 + h * 0.62), (0.6, 0.12, 0.7), escuro, 0)
    # janelas laterais
    for sx in (-1, 1):
        cx("janela", (x + sx * (w / 2 + 0.05), y, z0 + h * 0.62), (0.12, 0.6, 0.7), escuro, 0)
    if chamine is not None:
        cxx, cyy = (x + w * 0.3, y + d * 0.1) if ridge_x else (x + w * 0.15, y + d * 0.3)
        bloco("chamine", cxx, cyy, z0 + h, 0.6, 0.6, rh + 0.6, chamine, 0.04)
        bloco("chamine_topo", cxx, cyy, z0 + h + rh + 0.6, 0.75, 0.75, 0.15, escuro, 0.02)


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


# ---------------------------------------------------------------- Forte capturável
def mapa_fort():
    pedra = mat("pedra", "#c9b994", 0.9)
    pedra2 = mat("pedra_escura", "#8c7f66", 0.9)
    ardosia = mat("ardosia", "#4a6585", 0.7)
    madeira = mat("madeira", "#6e4a2a", 0.8)
    telha = mat("telha", "#b65a3c", 0.75)
    reboco = mat("reboco", "#ece1c4", 0.8)
    escuro = mat("escuro", "#2d3135", 0.45, 0.5)
    patio = mat("patio", "#a39072", 1.0)

    # plataforma de terra/pedra com talude em volta e pátio calçado por cima
    tronco("plataforma", 0, 0, 0, 41.0, 41.0, 38.6, 38.6, 1.0, pedra2, 0.1)
    z0 = 1.0
    bloco("patio", 0, 0, z0, 34.6, 34.6, 0.06, patio, 0)

    H = 6.5            # altura da muralha acima do pátio
    A = 18.5           # meia distância entre os eixos das muralhas
    T = 2.4            # espessura
    zt = z0 + H
    lados = [  # (x0, y0, x1, y1, normal para fora)
        ((-A, A), (A, A), (0, 1)),       # fundo
        ((-A, -A), (-A, A), (-1, 0)),    # esquerda
        ((A, -A), (A, A), (1, 0)),       # direita
        ((-A, -A), (-5.5, -A), (0, -1)),  # frente, metade esquerda (até a portaria)
        ((5.5, -A), (A, -A), (0, -1)),    # frente, metade direita
    ]
    canhoes = []
    for (xa, ya), (xb, yb), (nx, ny) in lados:
        L = math.hypot(xb - xa, yb - ya)
        mx, my = (xa + xb) / 2, (ya + yb) / 2
        ao_x = abs(xb - xa) > abs(yb - ya)
        sx_, sy_ = (L, T) if ao_x else (T, L)
        # talude (base inclinada) por fora, corpo da muralha, cinta de mísulas e ameias
        tronco("muro_talude", mx + nx * 0.35, my + ny * 0.35, z0, sx_ + (0 if ao_x else 0.7), sy_ + (0.7 if ao_x else 0),
               sx_, sy_, 1.6, pedra2, 0.05)
        bloco("muro", mx, my, z0, sx_, sy_, H, pedra, 0.08)
        bloco("muro_cinta", mx + nx * 0.2, my + ny * 0.2, zt - 0.5, sx_ + (0 if ao_x else 0.4), sy_ + (0.4 if ao_x else 0),
              0.42, pedra2, 0.05)
        bloco("adarve", mx, my, zt, sx_ - (0 if not ao_x else 0.2), sy_ - (0 if ao_x else 0.2), 0.08, patio, 0)
        ox, oy = nx * (T / 2 + 0.05), ny * (T / 2 + 0.05)
        n = ameias_lin("ameia", xa + ox, ya + oy, xb + ox, yb + oy, zt, pedra)
        # parapeito baixo do lado de dentro
        ix, iy = -nx * (T / 2 - 0.15), -ny * (T / 2 - 0.15)
        bloco("parapeito", mx + ix, my + iy, zt, (L if ao_x else 0.3), (0.3 if ao_x else L), 0.45, pedra2, 0.03)
        # faixa decorativa e seteiras na face externa
        for k in range(1, int(L / 4.0)):
            f = k / int(L / 4.0)
            px, py = xa + (xb - xa) * f + nx * (T / 2 + 0.03), ya + (yb - ya) * f + ny * (T / 2 + 0.03)
            cx("seteira", (px, py, z0 + H * 0.55), (0.3 if ao_x else 0.12, 0.12 if ao_x else 0.3, 1.1), escuro, 0)
        # canhões nos vãos das ameias (dois por lado; um por meia-frente)
        ks = [n // 2] if L < 16 else [round(n * 0.3), round(n * 0.7)]
        for k in ks:
            f = k / n
            canhoes.append((xa + (xb - xa) * f, ya + (yb - ya) * f, math.atan2(ny, nx) + math.pi / 2))
    for px, py, rz in canhoes:
        montar(lambda: canhao(madeira, escuro, 0.9, 4), px, py, zt + 0.08, rz)

    # quatro torres de canto redondas com telhado cônico de ardósia
    for sx in (-1, 1):
        for sy in (-1, 1):
            torre_redonda(sx * A, sy * A, 0, 3.4, 9.6, pedra, pedra2, ardosia, escuro, ouro=None,
                          teto_alt=4.8, mastro=escuro)

    # portaria na frente (-Y): duas torres quadradas e o arco do portão aberto
    gy = -A
    for sx in (-1, 1):
        torre_quadrada(sx * 5.2, gy - 0.4, 0, 4.6, 9.5, pedra, pedra2, ardosia, escuro, teto_alt=4.0)
        coluna("mastro", sx * 5.2, gy - 0.4, 9.95 + 3.6, 0.06, 2.4, escuro, 6, bevel=0)
    parede_arco("arco", 0, gy - 0.4, z0, 6.0, 7.6, 4.2, 3.6, 2.6, pedra, n=8)
    # aduelas em volta do arco, na face da frente
    for i in range(9):
        a = math.pi * i / 8
        r = 2.1
        cx("aduela", (-math.cos(a) * r, gy - 2.55, z0 + 2.6 + math.sin(a) * r), (0.55, 0.2, 0.7), pedra2, 0.03,
           rot=(0, a - math.pi / 2, 0))
    bloco("arco_cinta", 0, gy - 0.4, z0 + 7.6, 6.6, 4.8, 0.4, pedra2, 0.05)
    ameias_lin("ameia", -2.9, gy - 2.7, 2.9, gy - 2.7, z0 + 8.0, pedra, passo=1.5)
    ameias_lin("ameia", -2.9, gy + 1.9, 2.9, gy + 1.9, z0 + 8.0, pedra, passo=1.5)
    # mata-cães (balcão de pedra sobre o portão) e grade levadiça erguida
    bloco("mata_caes", 0, gy - 2.75, z0 + 6.2, 4.0, 0.9, 1.0, pedra2, 0.05)
    for i in range(4):
        cx("misula", (-1.5 + i * 1.0, gy - 2.75, z0 + 5.95), (0.35, 0.7, 0.5), pedra2, 0.03)
    for i in range(5):
        cx("grade", (-1.4 + i * 0.7, gy - 1.2, z0 + 4.45), (0.12, 0.12, 0.9), escuro, 0)
    cx("grade", (0, gy - 1.2, z0 + 4.0), (3.4, 0.12, 0.14), escuro, 0)
    # folhas do portão abertas para dentro e piso do corredor
    porta_aberta(0, gy + 1.65, z0, 3.5, 3.6, madeira, escuro, -1)
    porta_aberta(0, gy + 1.65, z0, 3.5, 3.6, madeira, escuro, 1)
    bloco("corredor", 0, gy - 0.4, z0, 3.6, 4.4, 0.08, patio, 0)
    # rampa de acesso na frente (do chão até o portão), com muretas
    rampa("rampa", 0, -23.2, 0, gy - 2.5, 4.4, 0.05, z0, pedra2, zb=0)
    for sx in (-1, 1):
        bloco("rampa_mureta", sx * 2.4, -21.9, 0, 0.45, 2.6, 1.2, pedra, 0.04)
        coluna("marco", sx * 2.4, -23.1, 0, 0.32, 1.3, pedra2, 8, bevel=0.03)

    # rampas internas para subir à muralha (ao longo da frente, dos dois lados do portão)
    for sx in (-1, 1):
        rampa("rampa_adarve", sx * 3.6, -A + 2.3, sx * 13.0, -A + 2.3, 2.2, z0 + 0.05, zt, pedra2, zb=z0)
        bloco("rampa_topo", sx * 14.2, -A + 2.3, z0, 2.4, 2.2, H, pedra2, 0.05)
    # escada de madeira na muralha do fundo
    for i in range(10):
        cx("degrau", (8.0 + i * 0.55, A - 2.0, z0 + 0.3 + i * 0.62), (0.6, 1.5, 0.22), madeira, 0.02)

    # torre de menagem no centro (um pouco para trás), com torrinhas de canto
    kx, ky = 0.0, 4.5
    tronco("menagem_base", kx, ky, z0, 12.8, 12.8, 11.6, 11.6, 1.2, pedra2)
    bloco("menagem", kx, ky, z0 + 1.2, 10.4, 10.4, 7.6, pedra, 0.1)
    zk = z0 + 8.8
    bloco("menagem_cinta", kx, ky, zk, 11.4, 11.4, 0.5, pedra2, 0.06)
    for (xa, ya), (xb, yb) in (((-5.4, -5.4), (5.4, -5.4)), ((-5.4, 5.4), (5.4, 5.4)),
                               ((-5.4, -5.4), (-5.4, 5.4)), ((5.4, -5.4), (5.4, 5.4))):
        ameias_lin("ameia", kx + xa, ky + ya, kx + xb, ky + yb, zk + 0.5, pedra, tam=0.7, passo=1.5, prof=0.5)
    bloco("menagem_topo", kx, ky, zk + 0.5, 6.4, 6.4, 2.4, pedra, 0.08)
    bloco("menagem_topo_cinta", kx, ky, zk + 2.9, 7.0, 7.0, 0.3, pedra2, 0.04)
    telhado4("menagem_teto", kx, ky, zk + 3.2, 7.0, 7.0, 3.6, ardosia, topo=0.0, beiral=0.3)
    coluna("mastro", kx, ky, zk + 6.5, 0.08, 2.6, escuro, 6, bevel=0)
    esfera("mastro_ponta", (kx, ky, zk + 9.15), 0.18, escuro, 8, 5)
    for sx in (-1, 1):
        for sy in (-1, 1):
            tx, ty = kx + sx * 5.2, ky + sy * 5.2
            coluna("torrinha", tx, ty, z0 + 1.2, 1.35, 9.0, pedra, 12, bevel=0.03)
            coluna("torrinha_cinta", tx, ty, z0 + 10.2, 1.6, 0.35, pedra2, 12, bevel=0.03)
            coluna("torrinha_teto", tx, ty, z0 + 10.55, 1.75, 3.0, ardosia, 12, bevel=0.02, raio2=0.03)
    # porta da torre com escadaria e janelas
    caixa("menagem_porta", (kx, ky - 5.27, z0 + 2.9), (2.0, 0.2, 3.2), madeira, 0.04)
    caixa("menagem_porta_arco", (kx, ky - 5.25, z0 + 4.65), (2.6, 0.24, 0.4), pedra2, 0.03)
    for i in range(3):
        bloco("menagem_degrau", kx, ky - 6.0 - i * 0.5, z0, 3.4 + i * 0.4, 0.6, 1.2 - i * 0.4, pedra2, 0.03)
    for u in (-2.6, 2.6):
        cx("janela", (kx + u, ky - 5.25, z0 + 6.6), (0.6, 0.14, 1.4), escuro, 0)
        cx("janela", (kx + 5.25, ky + u, z0 + 6.6), (0.14, 0.6, 1.4), escuro, 0)
        cx("janela", (kx - 5.25, ky + u, z0 + 6.6), (0.14, 0.6, 1.4), escuro, 0)
    cx("janela", (kx, ky - 5.25, z0 + 6.2), (0.7, 0.14, 1.2), escuro, 0)

    # quartéis compridos dos dois lados do pátio (cumeeira ao longo de Y)
    for sx in (-1, 1):
        casa(sx * 12.6, -2.0, z0, 4.8, 11.0, 3.0, reboco, telha, madeira, escuro, roof_h=2.0, janelas_n=0,
             porta=False, chamine=pedra2)
        # portas e janelas viradas para o pátio (para dentro)
        fx = sx * 12.6 - sx * 2.45
        for v in (-5.5, -2.0, 1.5):
            cx("porta", (fx, v, z0 + 0.8), (0.14, 0.9, 1.6), madeira, 0.03)
            cx("janela", (fx, v - 1.4, z0 + 1.9), (0.12, 0.65, 0.7), escuro, 0)
            cx("janela", (fx, v + 1.4, z0 + 1.9), (0.12, 0.65, 0.7), escuro, 0)
        # telheiro com lenha encostado ao quartel
        bloco("telheiro_poste", sx * 9.4, 5.2, z0, 0.18, 0.18, 2.0, madeira, 0)
        bloco("telheiro_poste", sx * 9.4, 7.2, z0, 0.18, 0.18, 2.0, madeira, 0)
    # casas no fundo, atrás da torre de menagem (fachada comprida para a frente)
    for sx in (-1, 1):
        casa(sx * 11.5, 13.0, z0, 6.0, 4.2, 2.8, reboco, telha, madeira, escuro, ridge_x=True, roof_h=1.8,
             chamine=pedra2)
    # poço, carroça de feno, caixotes, barris e balas de canhão no pátio
    coluna("poco", -6.5, -9.0, z0, 1.0, 0.8, pedra2, 12, bevel=0.04)
    coluna("poco_agua", -6.5, -9.0, z0 + 0.6, 0.75, 0.22, escuro, 12, bevel=0)
    for sx in (-1, 1):
        cx("poco_poste", (-6.5 + sx * 0.85, -9.0, z0 + 1.4), (0.14, 0.14, 1.4), madeira, 0)
    telhado("poco_teto", -6.5, -9.0, z0 + 2.1, 2.2, 1.4, 0.6, telha, rz=math.pi / 2, beiral=0.05)
    for i, (x, y, rz) in enumerate(((6.0, -10.0, 0.2), (7.1, -9.6, -0.1), (6.5, -11.0, 0.5))):
        caixote(x, y, z0, 0.9, madeira, pedra2, rz)
    barril(5.0, -11.4, z0, madeira, escuro)
    barril(4.4, -10.6, z0, madeira, escuro)
    for x, y in ((-3.5, -12.5), (3.5, -12.5), (-9.0, 9.0)):
        balas(x, y, z0, escuro)
    # carroça
    cx("carroca", (-9.0, -12.5, z0 + 0.8), (1.6, 2.6, 0.5), madeira, 0.04, rot=(0, 0, 0.3))
    for sx in (-1, 1):
        cilindro("roda", (-9.0 + sx * 0.95 * math.cos(0.3), -12.5 + sx * 0.95 * math.sin(0.3), z0 + 0.55), 0.5, 0.14,
                 madeira, 10, rot=(0, math.pi / 2, 0.3), bevel=0.02)
    cx("carroca_lanca", (-9.0 + 1.7 * math.sin(0.3) * -1, -12.5 - 1.7 * math.cos(0.3), z0 + 0.6), (0.14, 1.8, 0.12),
       madeira, 0, rot=(0, 0, 0.3))
    cx("feno", (-9.0, -12.5, z0 + 1.35), (1.4, 2.2, 0.7), telha, 0.2, rot=(0, 0, 0.3))
    # canhões no pátio apontados para o portão
    for sx in (-1, 1):
        montar(lambda: canhao(madeira, escuro, 1.1, 10), sx * 4.5, -7.5, z0 + 0.06, sx * 0.15)
    return juntar("mapa_fort")


# ---------------------------------------------------------------- Capital do reino
def arvore(x, y, z0, folha, tronco_m, s=1.0):
    coluna("tronco", x, y, z0, 0.22 * s, 1.2 * s, tronco_m, 6, bevel=0)
    esfera("copa", (x, y, z0 + 1.9 * s), 1.05 * s, folha, 7, 5)
    esfera("copa", (x + 0.35 * s, y - 0.2 * s, z0 + 2.5 * s), 0.7 * s, folha, 6, 4)


def topiaria(x, y, z0, folha, s=1.0):
    coluna("topiaria", x, y, z0, 0.55 * s, 1.8 * s, folha, 8, bevel=0, raio2=0.05)


def pedestal(x, y, z0, base_m, fuste, s=1.0):
    """Pedestal de estátua (vazio: o jogo pode pôr estátuas por cima)."""
    bloco("pedestal_base", x, y, z0, 1.6 * s, 1.6 * s, 0.35 * s, base_m, 0.04)
    bloco("pedestal_fuste", x, y, z0 + 0.35 * s, 1.05 * s, 1.05 * s, 1.7 * s, fuste, 0.05)
    bloco("pedestal_topo", x, y, z0 + 2.05 * s, 1.4 * s, 1.4 * s, 0.28 * s, base_m, 0.04)


def poste_luz(x, y, z0, m, luz):
    coluna("poste", x, y, z0, 0.1, 2.4, m, 6, bevel=0)
    coluna("poste_base", x, y, z0, 0.22, 0.4, m, 6, bevel=0)
    esfera("lampiao", (x, y, z0 + 2.55), 0.25, luz, 6, 4)


def mapa_capital():
    pedra = mat("pedra", "#d4c5a2", 0.9)
    pedra2 = mat("pedra_escura", "#9c8e70", 0.9)
    marmore = mat("marmore", "#f3eee2", 0.45)
    ouro = mat("ouro", "#e4b847", 0.3, 0.9)
    cobre = mat("cobre", "#5fa08a", 0.5, 0.3)
    ardosia = mat("ardosia", "#3f5a7c", 0.7)
    jardim = mat("jardim", "#5b8c3a", 0.9)
    vidro = mat("vidro", "#3d6a88", 0.2, 0.3)

    A, T, H = 30.0, 3.0, 8.0
    tronco("plataforma", 0, 0, 0, 64.0, 64.0, 61.6, 61.6, 1.2, pedra2, 0.12)
    z0 = 1.2
    zt = z0 + H

    # muralha externa: talude, corpo, cinta de mísulas, ameias e parapeito
    lados = [((-A, A), (A, A), (0, 1)), ((-A, -A), (-A, A), (-1, 0)), ((A, -A), (A, A), (1, 0)),
             ((-A, -A), (-8.0, -A), (0, -1)), ((8.0, -A), (A, -A), (0, -1))]
    for (xa, ya), (xb, yb), (nx, ny) in lados:
        L = math.hypot(xb - xa, yb - ya)
        mx, my = (xa + xb) / 2, (ya + yb) / 2
        ao_x = abs(xb - xa) > abs(yb - ya)
        sx_, sy_ = (L, T) if ao_x else (T, L)
        tronco("muro_talude", mx + nx * 0.4, my + ny * 0.4, z0, sx_ + (0 if ao_x else 0.8), sy_ + (0.8 if ao_x else 0),
               sx_, sy_, 2.0, pedra2, 0.05)
        bloco("muro", mx, my, z0, sx_, sy_, H, pedra, 0.08)
        bloco("muro_faixa", mx + nx * 0.05, my + ny * 0.05, z0 + H * 0.5, sx_ + (0 if ao_x else 0.1),
              sy_ + (0.1 if ao_x else 0), 0.3, pedra2, 0.02)
        bloco("muro_cinta", mx + nx * 0.25, my + ny * 0.25, zt - 0.55, sx_ + (0 if ao_x else 0.5),
              sy_ + (0.5 if ao_x else 0), 0.47, pedra2, 0.05)
        ox, oy = nx * (T / 2 + 0.1), ny * (T / 2 + 0.1)
        ameias_lin("ameia", xa + ox, ya + oy, xb + ox, yb + oy, zt, pedra, tam=0.9, alt=1.0, passo=1.8, prof=0.7)
        ix, iy = -nx * (T / 2 - 0.15), -ny * (T / 2 - 0.15)
        bloco("parapeito", mx + ix, my + iy, zt, (L if ao_x else 0.3), (0.3 if ao_x else L), 0.5, pedra2, 0.03)
        nseteiras = int(L / 4.5)
        for k in range(1, nseteiras):
            f = k / nseteiras
            px, py = xa + (xb - xa) * f + nx * (T / 2 + 0.03), ya + (yb - ya) * f + ny * (T / 2 + 0.03)
            cx("seteira", (px, py, z0 + H * 0.72), (0.32 if ao_x else 0.12, 0.12 if ao_x else 0.32, 1.2), vidro, 0)

    # torres: quatro redondas nos cantos e torres quadradas no meio dos lados
    for sx in (-1, 1):
        for sy in (-1, 1):
            torre_redonda(sx * A, sy * A, 0, 4.2, 12.5, pedra, pedra2, ardosia, vidro, ouro=ouro, teto_alt=6.2,
                          n_ameias=12)
    for x, y in ((-A, -11), (A, -11), (-A, 11), (A, 11), (-12, A), (12, A), (-19.5, -A), (19.5, -A)):
        torre_quadrada(x, y, 0, 5.2, 11.0, pedra, pedra2, ardosia, vidro, teto_alt=4.2, ouro=ouro)

    # portão monumental (-Y): arco triunfal entre duas torres altas com cúpulas de cobre
    gy = -A
    for sx in (-1, 1):
        tx = sx * 8.0
        coluna("gt_talude", tx, gy, 0, 4.2, 2.0, pedra2, 16, bevel=0.04, raio2=3.6)
        coluna("gt_corpo", tx, gy, 2.0, 3.6, 12.0, pedra, 16, bevel=0.04)
        for zf in (6.0, 10.0):
            coluna("gt_faixa", tx, gy, zf, 3.7, 0.3, pedra2, 16, bevel=0)
        coluna("gt_misula", tx, gy, 13.5, 3.6, 0.5, pedra2, 16, bevel=0, raio2=4.0)
        coluna("gt_cinta", tx, gy, 14.0, 4.0, 0.45, pedra2, 16, bevel=0.03)
        ameias_anel("gt_ameia", tx, gy, 3.75, 14.45, pedra, 12)
        coluna("gt_tambor", tx, gy, 14.45, 2.7, 2.0, marmore, 16, bevel=0)
        for i in range(8):
            a = i / 8 * math.tau
            cx("gt_janela", (tx + math.cos(a) * 2.68, gy + math.sin(a) * 2.68, 15.45), (0.16, 0.55, 1.1), vidro, 0,
               rot=(0, 0, a))
        coluna("gt_anel", tx, gy, 16.45, 2.95, 0.3, pedra, 16, bevel=0)
        esfera("gt_cupula", (tx, gy, 16.75), 2.8, cobre, 16, 10, meia=True)
        coluna("gt_lanterna", tx, gy, 19.4, 0.45, 0.8, marmore, 8, bevel=0)
        coluna("gt_ponta", tx, gy, 20.2, 0.38, 1.4, ouro, 8, bevel=0, raio2=0.02)
        seteiras_anel("seteira", tx, gy, 3.62, 4.5, vidro, 3, a0=-math.pi / 2 - 0.9)
        seteiras_anel("seteira", tx, gy, 3.62, 8.5, vidro, 3, a0=-math.pi / 2 - 0.9)
    # corpo do arco: parede com vão em arco, pilastras, cornija, ático de mármore e troféus dourados
    parede_arco("arco", 0, gy, z0, 9.6, 10.2, 6.0, 5.0, 3.6, pedra, n=10)
    bloco("corredor", 0, gy, z0, 5.0, 6.2, 0.06, marmore, 0)
    for i in range(11):
        a = math.pi * i / 10
        r = 2.85
        cx("aduela", (-math.cos(a) * r, gy - 3.1, z0 + 3.6 + math.sin(a) * r), (0.6, 0.25, 0.85), marmore, 0.03,
           rot=(0, a - math.pi / 2, 0))
    cx("aduela_chave", (0, gy - 3.2, z0 + 6.55), (0.9, 0.35, 1.1), ouro, 0.03)
    for sx in (-1, 1):
        for u in (3.3, 4.5):
            coluna("gt_coluna", sx * u, gy - 3.35, z0, 0.36, 8.4, marmore, 12, bevel=0)
            bloco("gt_coluna_base", sx * u, gy - 3.35, z0, 0.9, 0.9, 0.5, pedra2, 0.03)
            bloco("gt_capitel", sx * u, gy - 3.35, z0 + 8.4, 0.95, 0.95, 0.4, marmore, 0.03)
        caixa("nicho", (sx * 3.9, gy - 3.08, z0 + 5.2), (1.0, 0.12, 1.8), vidro, 0.02)
    bloco("gt_entablamento", 0, gy - 0.25, z0 + 8.8, 10.6, 6.9, 0.8, marmore, 0.05)
    bloco("gt_cornija", 0, gy - 0.25, z0 + 9.6, 11.2, 7.4, 0.5, pedra2, 0.05)
    bloco("gt_atico", 0, gy - 0.2, z0 + 10.1, 9.0, 5.4, 2.0, marmore, 0.06)
    bloco("gt_atico_topo", 0, gy - 0.2, z0 + 12.1, 9.6, 5.9, 0.35, pedra2, 0.04)
    caixa("gt_placa", (0, gy - 2.95, z0 + 11.1), (5.0, 0.12, 1.2), ouro, 0.03)
    for sx in (-1, 1):
        coluna("gt_urna", sx * 4.2, gy - 2.5, z0 + 12.45, 0.4, 0.8, ouro, 8, bevel=0, raio2=0.2)
        esfera("gt_urna_tampa", (sx * 4.2, gy - 2.5, z0 + 13.35), 0.3, ouro, 8, 5)
    coluna("gt_mastro", 0, gy - 0.2, z0 + 12.45, 0.08, 4.5, pedra2, 6, bevel=0)
    # folhas do portão abertas (douradas) e grade erguida
    porta_aberta(0, gy + 3.05, z0, 5.0, 4.8, ouro, pedra2, -1)
    porta_aberta(0, gy + 3.05, z0, 5.0, 4.8, ouro, pedra2, 1)
    # escadaria/rampa de acesso e marcos
    rampa("rampa", 0, -35.2, 0, gy - 3.0, 6.0, 0.05, z0, pedra2, zb=0)
    for sx in (-1, 1):
        bloco("rampa_mureta", sx * 3.3, -33.6, 0, 0.6, 3.2, 1.6, pedra, 0.04)
        esfera("rampa_bola", (sx * 3.3, -35.0, 1.95), 0.4, ouro, 8, 5)
        bloco("rampa_pilar", sx * 3.3, -35.0, 0, 0.9, 0.9, 1.6, pedra2, 0.04)

    # pátio interno: avenida de mármore, chafariz, canteiros com sebes e topiarias, pedestais e postes
    bloco("avenida", 0, -17.0, z0, 5.0, 21.0, 0.06, marmore, 0)
    bloco("praca", 0, -17.0, z0, 11.0, 11.0, 0.05, marmore, 0)
    bloco("calcada", 0, -5.8, z0, 40.0, 3.4, 0.05, marmore, 0)
    # chafariz redondo em degraus com jato dourado
    coluna("chafariz_borda", 0, -17.0, z0, 4.0, 0.7, pedra, 20, bevel=0.05)
    coluna("chafariz_agua", 0, -17.0, z0 + 0.45, 3.55, 0.3, vidro, 20, bevel=0)
    coluna("chafariz_pe", 0, -17.0, z0, 0.9, 2.6, marmore, 10, bevel=0.03)
    coluna("chafariz_taca", 0, -17.0, z0 + 2.4, 1.8, 0.4, marmore, 16, bevel=0.03, raio2=2.1)
    coluna("chafariz_agua2", 0, -17.0, z0 + 2.75, 1.85, 0.1, vidro, 16, bevel=0)
    coluna("chafariz_pe2", 0, -17.0, z0 + 2.8, 0.45, 1.6, marmore, 8, bevel=0)
    esfera("chafariz_topo", (0, -17.0, z0 + 4.65), 0.55, ouro, 10, 6)
    # quatro canteiros (dois de cada lado da avenida)
    for sx in (-1, 1):
        for cy in (-23.0, -11.5):
            gx = sx * 13.5
            bloco("canteiro_borda", gx, cy, z0, 15.0, 8.6, 0.3, pedra, 0.04)
            bloco("canteiro", gx, cy, z0 + 0.3, 14.2, 7.8, 0.15, jardim, 0)
            # caminhos em cruz e um canteiro redondo no meio
            bloco("caminho", gx, cy, z0 + 0.3, 14.2, 0.9, 0.2, marmore, 0)
            bloco("caminho", gx, cy, z0 + 0.3, 0.9, 7.8, 0.2, marmore, 0)
            coluna("canteiro_roda", gx, cy, z0 + 0.3, 1.4, 0.35, pedra, 12, bevel=0)
            coluna("canteiro_flor", gx, cy, z0 + 0.65, 1.15, 0.2, jardim, 12, bevel=0)
            # sebes baixas em volta dos quadros
            for qx in (-1, 1):
                for qy in (-1, 1):
                    hx, hy = gx + qx * 3.8, cy + qy * 2.15
                    bloco("sebe", hx, hy - qy * 1.55, z0 + 0.45, 5.6, 0.5, 0.55, jardim, 0.12)
                    topiaria(gx + qx * 6.6, cy + qy * 3.4, z0 + 0.3, jardim, 0.9)
    # pedestais (vazios) ao longo da avenida e postes de luz
    for y in (-26.0, -9.0):
        for sx in (-1, 1):
            pedestal(sx * 3.6, y, z0, pedra2, marmore)
    for y in (-28.0, -21.5, -12.5, -7.5):
        for sx in (-1, 1):
            poste_luz(sx * 2.9, y, z0, pedra2, ouro)

    # palácio neoclássico: pódio, corpo central, pórtico com colunata, alas, torres de cúpula verde e cúpula dourada
    py = 11.0
    bloco("podio", 0, py, z0, 42.0, 25.0, 1.9, pedra, 0.1)
    bloco("podio_topo", 0, py, z0 + 1.9, 42.6, 25.6, 0.3, pedra2, 0.05)
    zp = z0 + 2.2
    for i in range(6):
        bloco("degrau", 0, py - 12.5 - 0.45 - i * 0.45, z0, 16.0 - i * 0.4, 0.9, 2.2 - i * 0.37, marmore, 0.03)
    for sx in (-1, 1):
        rampa("escada_mureta", sx * 8.5, py - 15.4, sx * 8.5, py - 12.5, 0.9, z0 + 0.6, zp + 0.7, pedra2, zb=z0)
        pedestal(sx * 8.5, py - 15.9, z0, pedra2, marmore, 0.9)
    # corpo central
    bx0, by0, bw, bd, bh = 0, py + 1.5, 24.0, 14.0, 9.0
    bloco("corpo_base", bx0, by0, zp, bw + 0.4, bd + 0.4, 0.7, pedra2, 0.05)
    bloco("corpo", bx0, by0, zp + 0.7, bw, bd, bh - 0.7, marmore, 0.08)
    bloco("corpo_faixa", bx0, by0, zp + 4.4, bw + 0.2, bd + 0.2, 0.3, pedra, 0.02)
    bloco("corpo_cornija", bx0, by0, zp + bh, bw + 0.8, bd + 0.8, 0.6, pedra, 0.05)
    bloco("corpo_platibanda", bx0, by0, zp + bh + 0.6, bw + 0.4, bd + 0.4, 0.7, marmore, 0.04)
    bloco("corpo_teto", bx0, by0, zp + bh + 0.6, bw - 0.4, bd - 0.4, 0.5, pedra2, 0)
    fy = by0 - bd / 2
    for i in range(10):
        x = -10.8 + i * 2.4
        if abs(x) < 7.5:
            continue
        cx("pilastra", (x - 1.2, fy - 0.08, zp + 4.8), (0.45, 0.2, 8.4), pedra, 0.02)
        cx("janela", (x, fy - 0.06, zp + 2.6), (1.0, 0.14, 2.2), vidro, 0)
        cx("janela", (x, fy - 0.06, zp + 6.6), (1.0, 0.14, 1.9), vidro, 0)
        cx("frontao_janela", (x, fy - 0.12, zp + 7.85), (1.4, 0.24, 0.25), pedra, 0.02)
    for i in range(5):
        y = by0 - 5.2 + i * 2.6
        for sx in (-1, 1):
            cx("janela", (sx * (bw / 2 + 0.06), y, zp + 2.6), (0.14, 1.0, 2.2), vidro, 0)
            cx("janela", (sx * (bw / 2 + 0.06), y, zp + 6.6), (0.14, 1.0, 1.9), vidro, 0)
    # pórtico: 8 colunas, entablamento e frontão triangular
    pcy = fy - 1.9
    bloco("portico_piso", 0, pcy + 0.5, zp, 16.6, 4.0, 0.3, marmore, 0.03)
    for i in range(8):
        x = -7.0 + i * 2.0
        bloco("coluna_base", x, pcy, zp + 0.3, 1.1, 1.1, 0.4, pedra, 0.03)
        coluna("coluna", x, pcy, zp + 0.7, 0.45, 7.3, marmore, 12, bevel=0)
        bloco("capitel", x, pcy, zp + 8.0, 1.15, 1.15, 0.45, pedra, 0.03)
    bloco("arquitrave", 0, pcy + 0.6, zp + 8.45, 16.6, 3.4, 0.6, marmore, 0.04)
    bloco("friso", 0, pcy + 0.6, zp + 9.05, 16.9, 3.6, 0.55, pedra, 0.04)
    telhado("frontao", 0, pcy + 0.6, zp + 9.6, 17.2, 3.6, 3.0, marmore)
    telhado("frontao_teto", 0, pcy + 0.75, zp + 9.65, 17.8, 3.6, 3.1, pedra2, beiral=0.05)
    esfera("acroterio", (0, pcy - 1.15, zp + 12.75), 0.45, ouro, 8, 5)
    for sx in (-1, 1):
        esfera("acroterio", (sx * 8.6, pcy - 1.15, zp + 9.95), 0.38, ouro, 8, 5)
    caixa("timpano", (0, pcy - 1.18, zp + 10.4), (3.0, 0.1, 0.9), ouro, 0.03)
    # portas do palácio
    caixa("porta", (0, fy - 0.08, zp + 2.3), (2.4, 0.16, 4.0), ouro, 0.04)
    for sx in (-1, 1):
        caixa("porta", (sx * 4.0, fy - 0.08, zp + 1.9), (1.6, 0.16, 3.2), vidro, 0.03)
        cx("janela", (sx * 4.0, fy - 0.08, zp + 6.4), (1.4, 0.16, 1.9), vidro, 0)
        cx("janela", (sx * 1.6, fy - 0.08, zp + 6.4), (1.2, 0.16, 1.9), vidro, 0)
    # alas laterais mais baixas com telhado de ardósia
    for sx in (-1, 1):
        wx = sx * 16.6
        bloco("ala_base", wx, py + 2.0, zp, 9.6, 12.4, 0.6, pedra2, 0.05)
        bloco("ala", wx, py + 2.0, zp + 0.6, 9.2, 12.0, 6.2, marmore, 0.08)
        bloco("ala_cornija", wx, py + 2.0, zp + 6.8, 9.8, 12.6, 0.45, pedra, 0.04)
        telhado4("ala_teto", wx, py + 2.0, zp + 7.25, 9.8, 12.6, 3.0, ardosia, topo=0.4, beiral=0.2)
        for k in range(3):
            x = wx - 2.8 + k * 2.8
            cx("janela", (x, py + 2.0 - 6.06, zp + 2.4), (1.0, 0.14, 2.0), vidro, 0)
            cx("janela", (x, py + 2.0 - 6.06, zp + 5.2), (1.0, 0.14, 1.5), vidro, 0)
        for k in range(2):
            bloco("lucarna", wx - 1.8 + k * 3.6, py - 2.2, zp + 7.25, 1.2, 1.2, 1.4, marmore, 0.04)
            telhado("lucarna_teto", wx - 1.8 + k * 3.6, py - 2.2, zp + 8.65, 1.5, 1.5, 0.6, ardosia, beiral=0.05)
            cx("janela", (wx - 1.8 + k * 3.6, py - 2.85, zp + 7.9), (0.6, 0.1, 0.8), vidro, 0)
    # torres laterais com cúpula de cobre (nas pontas da frente das alas)
    for sx in (-1, 1):
        tx, ty = sx * 21.4, py - 3.6
        coluna("tl_base", tx, ty, zp, 3.1, 1.0, pedra2, 16, bevel=0.03)
        coluna("tl_corpo", tx, ty, zp + 1.0, 2.7, 11.0, marmore, 16, bevel=0.03)
        for zf in (4.6, 8.6):
            coluna("tl_faixa", tx, ty, zp + zf, 2.8, 0.3, pedra, 16, bevel=0)
        coluna("tl_cornija", tx, ty, zp + 12.0, 3.1, 0.5, pedra, 16, bevel=0.03)
        coluna("tl_tambor", tx, ty, zp + 12.5, 2.2, 1.8, marmore, 16, bevel=0)
        for i in range(8):
            a = i / 8 * math.tau
            coluna("tl_coluninha", tx + math.cos(a) * 2.35, ty + math.sin(a) * 2.35, zp + 12.5, 0.18, 1.8, marmore, 6,
                   bevel=0)
            cx("tl_janela", (tx + math.cos(a + 0.39) * 2.18, ty + math.sin(a + 0.39) * 2.18, zp + 13.4),
               (0.14, 0.55, 1.1), vidro, 0, rot=(0, 0, a + 0.39))
        coluna("tl_anel", tx, ty, zp + 14.3, 2.6, 0.35, pedra, 16, bevel=0)
        esfera("tl_cupula", (tx, ty, zp + 14.65), 2.4, cobre, 16, 10, meia=True)
        coluna("tl_lanterna", tx, ty, zp + 16.95, 0.45, 0.8, marmore, 8, bevel=0)
        coluna("tl_ponta", tx, ty, zp + 17.75, 0.35, 1.5, ouro, 8, bevel=0, raio2=0.02)
        for k in range(3):
            a = -math.pi / 2 + (k - 1) * 0.7
            cx("janela", (tx + math.cos(a) * 2.66, ty + math.sin(a) * 2.66, zp + 3.0), (0.9, 0.14, 1.8),
                  vidro, 0.02, rot=(0, 0, a + math.pi / 2))
            caixa("janela", (tx + math.cos(a) * 2.66, ty + math.sin(a) * 2.66, zp + 7.0), (0.9, 0.14, 1.8),
                  vidro, 0.02, rot=(0, 0, a + math.pi / 2))
    # grande cúpula dourada: base, tambor com colunata, cúpula, lanterna e mastro vazio
    dz = zp + bh + 0.6
    bloco("cupula_base", 0, by0, dz, 13.6, 13.6, 1.2, pedra, 0.06)
    dz += 1.2
    coluna("tambor", 0, by0, dz, 5.6, 3.6, marmore, 24, bevel=0.03)
    for i in range(16):
        a = i / 16 * math.tau
        coluna("tambor_coluna", math.cos(a) * 6.05, by0 + math.sin(a) * 6.05, dz, 0.26, 3.3, marmore, 8, bevel=0)
        cx("tambor_janela", (math.cos(a + math.pi / 16) * 5.6, by0 + math.sin(a + math.pi / 16) * 5.6, dz + 1.8),
           (0.16, 0.9, 1.8), vidro, 0, rot=(0, 0, a + math.pi / 16))
    coluna("tambor_cinta", 0, by0, dz + 3.3, 6.5, 0.6, pedra, 24, bevel=0.03)
    coluna("tambor_alto", 0, by0, dz + 3.9, 5.5, 0.9, marmore, 24, bevel=0)
    esfera("cupula", (0, by0, dz + 4.8), 5.5, ouro, 24, 14, meia=True)
    dz += 0.5
    coluna("lanterna", 0, by0, dz + 9.6, 1.0, 1.8, marmore, 12, bevel=0.02)
    for i in range(6):
        a = i / 6 * math.tau
        cx("lanterna_janela", (math.cos(a) * 0.98, by0 + math.sin(a) * 0.98, dz + 10.5), (0.12, 0.45, 1.0), vidro, 0,
           rot=(0, 0, a))
    esfera("lanterna_cupula", (0, by0, dz + 11.4), 1.1, ouro, 12, 8, meia=True)
    coluna("mastro", 0, by0, dz + 12.4, 0.09, 2.6, pedra2, 6, bevel=0)
    esfera("mastro_ponta", (0, by0, dz + 15.05), 0.22, ouro, 8, 5)
    # urnas douradas nos cantos da platibanda
    for sx in (-1, 1):
        for sy in (-1, 1):
            coluna("urna", sx * (bw / 2 - 0.1), by0 + sy * (bd / 2 - 0.1), zp + bh + 1.3, 0.35, 0.7, ouro, 8, bevel=0,
                   raio2=0.18)

    # dependências nas laterais do pátio (cavalariças/quartéis) com telhado de ardósia
    for sx in (-1, 1):
        hx = sx * 24.2
        bloco("dep", hx, -14.0, z0, 5.2, 14.0, 3.6, pedra, 0.06)
        telhado("dep_teto", hx, -14.0, z0 + 3.6, 5.4, 14.2, 2.0, ardosia, beiral=0.3)
        for k in range(4):
            y = -19.5 + k * 3.6
            caixa("janela", (hx - sx * 2.66, y, z0 + 2.0), (0.14, 0.9, 1.2), vidro, 0)
        caixa("porta", (hx - sx * 2.66, -14.0, z0 + 1.2), (0.16, 1.6, 2.4), ouro, 0.03)
    # jardim dos fundos com árvores e pedestais
    for sx in (-1, 1):
        for k in range(4):
            arvore(sx * (25.0 - (k % 2) * 1.5), 3.0 + k * 5.6, z0, jardim, pedra2, 1.0)
        topiaria(sx * 23.0, -3.0, z0, jardim, 1.1)
        pedestal(sx * 13.0, -4.2, z0, pedra2, marmore, 0.9)
    for k in range(5):
        arvore(-16.0 + k * 8.0, 25.5, z0, jardim, pedra2, 0.9)
    um_segmento()
    return juntar("mapa_capital")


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


MODELOS = {"mapa_fort": mapa_fort, "mapa_capital": mapa_capital, "mapa_ai": mapa_ai}
