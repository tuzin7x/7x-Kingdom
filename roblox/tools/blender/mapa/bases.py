# 7x Kingdom — a cidade de quem joga vista no mapa-múndi, em 4 fases de crescimento (segue o nível do QG):
#   mapa_base_1  QG 1–4   paliçada de toras, salão de madeira, cabanas, torre de vigia, fogueira e roças fora
#   mapa_base_2  QG 5–9   muralha de pedra, torres de telhado pontudo, portaria, prefeitura, casas e quartel
#   mapa_base_3  QG 10–16 fortaleza com ameias, torre de menagem, fábrica com chaminés, quartel e canhões
#   mapa_base_4  QG 17+   cidadela de muralha dupla, palácio com cúpula e colunata, torres com cúpulas,
#                         torres de holofote e jardins
# Frente (portão) em -Y (ver base.py). O material "telhado" é repintado pelo jogo na cor do dono (azul para
# você, vermelho para inimigos...), por isso o padrão é um cinza-azulado neutro. Sem bandeiras, textos ou
# símbolos nacionais: o jogo põe a bandeira por cima (os mastros ficam vazios de propósito).
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import (bloco, caixa, cilindro, coluna, esfera, juntar, malha, mat, telhado, telhado4)  # noqa: E402

COR_TELHADO = "#6f7d8f"   # cinza-azulado neutro (o jogo troca pela cor do dono)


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
    """Pirâmide truncada retangular (base w0 × d0, topo w1 × d1): talude, plataforma, pódio."""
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
    """Parede maciça (larg × prof × alt) com um vão em arco pleno embaixo (largura vao, ombreira h0)."""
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


def muralha(lados, z0, H, T, pedra, pedra2, piso, escuro, ameias=True, passo=1.6, tam=0.8, talude=1.4,
            seteiras=4.0):
    """Trechos retos de muralha: talude por fora, corpo, cinta, ameias (ou parapeito liso), adarve e seteiras.
    lados = [((x0, y0), (x1, y1), (nx, ny)), ...] com (nx, ny) a normal para fora.
    Devolve [(xa, ya, xb, yb, nx, ny, n_ameias)] para pôr canhões nos vãos."""
    zt = z0 + H
    out = []
    for (xa, ya), (xb, yb), (nx, ny) in lados:
        L = math.hypot(xb - xa, yb - ya)
        mx, my = (xa + xb) / 2, (ya + yb) / 2
        ao_x = abs(xb - xa) > abs(yb - ya)
        sx_, sy_ = (L, T) if ao_x else (T, L)
        tronco("muro_talude", mx + nx * 0.3, my + ny * 0.3, z0, sx_ + (0 if ao_x else 0.6), sy_ + (0.6 if ao_x else 0),
               sx_, sy_, talude, pedra2, 0.05)
        bloco("muro", mx, my, z0, sx_, sy_, H, pedra, 0.07)
        # cinta só na metade de fora (encostada na face de dentro ela fazia uma faixa preta no render)
        ct = T / 2 + 0.36
        bloco("muro_cinta", mx + nx * (T / 4 + 0.18), my + ny * (T / 4 + 0.18), zt - 0.45,
              (L if ao_x else ct), (ct if ao_x else L), 0.38, pedra2, 0.04)
        bloco("adarve", mx, my, zt, sx_ - (0.16 if not ao_x else 0.2), sy_ - (0.16 if ao_x else 0.2), 0.06, piso, 0)
        ox, oy = nx * (T / 2 - tam * 0.35), ny * (T / 2 - tam * 0.35)
        n = 0
        if ameias:
            n = ameias_lin("ameia", xa + ox, ya + oy, xb + ox, yb + oy, zt, pedra, tam=tam, alt=tam * 1.1,
                           passo=passo, prof=tam * 0.7)
        else:
            bloco("parapeito", mx + ox, my + oy, zt, (L if ao_x else tam * 0.6), (tam * 0.6 if ao_x else L),
                  0.6, pedra, 0.04)
        ix, iy = -nx * (T / 2 - 0.12), -ny * (T / 2 - 0.12)
        bloco("parapeito_dentro", mx + ix, my + iy, zt, (L if ao_x else 0.24), (0.24 if ao_x else L), 0.35, pedra2,
              0)
        if seteiras:
            k_n = int(L / seteiras)
            for k in range(1, k_n):
                f = k / k_n
                px, py = xa + (xb - xa) * f + nx * (T / 2 + 0.03), ya + (yb - ya) * f + ny * (T / 2 + 0.03)
                cx("seteira", (px, py, z0 + H * 0.55), (0.28 if ao_x else 0.12, 0.12 if ao_x else 0.28, 0.9),
                   escuro, 0)
        out.append((xa, ya, xb, yb, nx, ny, n))
    return out


def lados_quadrado(A, porta):
    """Os cinco trechos de um recinto quadrado de meia largura A com um vão de meia largura `porta` na frente."""
    return [((-A, A), (A, A), (0, 1)), ((-A, -A), (-A, A), (-1, 0)), ((A, -A), (A, A), (1, 0)),
            ((-A, -A), (-porta, -A), (0, -1)), ((porta, -A), (A, -A), (0, -1))]


# ---------------------------------------------------------------- peças reaproveitadas
def torre_redonda(x, y, z0, r, h, pedra, pedra2, teto, escuro, teto_alt=None, lados=14, n_ameias=10,
                  seteiras=True, mastro=None, ameias=True):
    """Torre redonda: talude, corpo, cinta de mísulas, ameias e telhado cônico pontudo por cima."""
    coluna("torre_talude", x, y, z0, r * 1.16, 1.2, pedra2, lados, bevel=0.03, raio2=r)
    coluna("torre_corpo", x, y, z0 + 1.2, r, h - 1.2, pedra, lados, bevel=0.03)
    coluna("torre_faixa", x, y, z0 + h * 0.45, r + 0.07, 0.25, pedra2, lados, bevel=0)
    zt = z0 + h
    coluna("torre_misula", x, y, zt - 0.45, r, 0.45, pedra2, lados, bevel=0, raio2=r + 0.4)
    coluna("torre_cinta", x, y, zt, r + 0.4, 0.4, pedra2, lados, bevel=0.03)
    ta = teto_alt or r * 1.7
    if ameias:
        ameias_anel("torre_ameia", x, y, r + 0.18, zt + 0.4, pedra, n_ameias)
        coluna("torre_tambor", x, y, zt + 0.4, r * 0.82, 1.2, pedra, lados, bevel=0)
        zr = zt + 1.5
        rr = r + 0.25
    else:
        zr = zt + 0.4
        rr = r + 0.6
    coluna("torre_teto", x, y, zr, rr, ta, teto, lados, bevel=0.02, raio2=0.04)
    topo = zr + ta
    if mastro is not None:
        coluna("mastro", x, y, topo - 0.3, 0.07, 2.0, mastro, 6, bevel=0)
    if seteiras:
        seteiras_anel("seteira", x, y, r + 0.02, z0 + h * 0.3, escuro, 3, a0=math.pi / 4)
        seteiras_anel("seteira", x, y, r + 0.02, z0 + h * 0.68, escuro, 3, a0=-math.pi / 4)
    return topo


def torre_quadrada(x, y, z0, s, h, pedra, pedra2, teto, escuro, teto_alt=3.5, ouro=None):
    """Torre quadrada com talude, cinta, ameias nos cantos e telhado em pirâmide."""
    tronco("tq_talude", x, y, z0, s + 0.7, s + 0.7, s, s, 1.1, pedra2)
    bloco("tq_corpo", x, y, z0 + 1.1, s, s, h - 1.1, pedra, 0.07)
    zt = z0 + h
    bloco("tq_cinta", x, y, zt, s + 0.6, s + 0.6, 0.4, pedra2, 0.05)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("tq_ameia", (x + sx * (s / 2 + 0.02), y + sy * (s / 2 + 0.02), zt + 0.8), (0.8, 0.8, 0.8), pedra, 0)
    telhado4("tq_teto", x, y, zt + 0.4, s + 0.1, s + 0.1, teto_alt, teto, topo=0.0, beiral=0.3)
    if ouro is not None:
        esfera("tq_ponta", (x, y, zt + 0.4 + teto_alt), 0.22, ouro, 8, 4)
    for sx in (-1, 1):
        cx("seteira", (x + sx * (s / 2 + 0.02), y, z0 + h * 0.62), (0.12, 0.28, 0.9), escuro, 0)
    cx("seteira", (x, y - s / 2 - 0.02, z0 + h * 0.62), (0.28, 0.12, 0.9), escuro, 0)
    return zt + 0.4 + teto_alt


def canhao(madeira, metal, s=1.0, elev=6):
    """Canhão antigo em carreta de madeira, na origem, apontando para -Y."""
    cx("carreta", (0, 0.25 * s, 0.38 * s), (0.8 * s, 1.5 * s, 0.42 * s), madeira, 0.05)
    for sx in (-1, 1):
        cilindro("roda", (sx * 0.5 * s, -0.25 * s, 0.36 * s), 0.36 * s, 0.14 * s, madeira, 8,
                 rot=(0, math.pi / 2, 0), bevel=0)
        cilindro("roda", (sx * 0.5 * s, 0.75 * s, 0.26 * s), 0.26 * s, 0.14 * s, madeira, 6,
                 rot=(0, math.pi / 2, 0), bevel=0)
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
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        esfera("bala", (x + dx * s, y + dy * s, z0 + s), s, m, 6, 4)
    esfera("bala", (x, y, z0 + s * 2.4), s, m, 6, 4)


def caixote(x, y, z0, s, m, faixa, rz=0.0):
    cx("caixote", (x, y, z0 + s * 0.35), (s, s * 0.7, s * 0.7), m, 0.05, rot=(0, 0, rz))
    cx("tampa", (x, y, z0 + s * 0.72), (s * 1.04, s * 0.74, s * 0.06), faixa, 0.02, rot=(0, 0, rz))


def barril(x, y, z0, m, aro, r=0.32, h=0.8):
    coluna("barril", x, y, z0, r, h, m, 8, bevel=0.03)
    coluna("aro", x, y, z0 + h * 0.22, r + 0.02, 0.07, aro, 8, bevel=0)
    coluna("aro", x, y, z0 + h * 0.72, r + 0.02, 0.07, aro, 8, bevel=0)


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


def casa(x, y, z0, w, d, h, parede, teto, madeira, escuro, ridge_x=False, roof_h=None, enxaimel=True,
         chamine=None, porta=True, janelas_n=None, frente=-1):
    """Casa de muros claros com vigas de madeira (enxaimel), telhado de duas águas e chaminé.
    ridge_x=True: cumeeira ao longo de X. frente=-1: porta virada para -Y; frente=1: para +Y."""
    bloco("casa_parede", x, y, z0, w, d, h, parede, 0.05)
    rh = roof_h or min(w, d) * 0.45
    if ridge_x:
        telhado("casa_teto", x, y, z0 + h, d + 0.1, w + 0.1, rh, teto, rz=math.pi / 2, beiral=0.25)
    else:
        telhado("casa_teto", x, y, z0 + h, w + 0.1, d + 0.1, rh, teto, beiral=0.25)
    fy = y + frente * (d / 2 + 0.04)
    if enxaimel:
        for sx in (-1, 1):
            for sy in (-1, 1):
                cx("viga", (x + sx * (w / 2 + 0.02), y + sy * (d / 2 + 0.02), z0 + h / 2), (0.2, 0.2, h), madeira, 0)
        cx("viga", (x, fy, z0 + h - 0.1), (w + 0.08, 0.14, 0.18), madeira, 0)
        cx("viga", (x, fy, z0 + h * 0.5), (w + 0.08, 0.12, 0.14), madeira, 0)
    if porta:
        cx("porta", (x, fy, z0 + 0.7), (0.8, 0.14, 1.4), madeira, 0.03)
    nj = janelas_n if janelas_n is not None else max(1, int(w / 2.0))
    for i in range(nj):
        u = x - w / 2 + (i + 0.5) * w / nj
        if porta and abs(u - x) < 0.7:
            continue
        cx("janela", (u, fy, z0 + h * 0.66), (0.5, 0.12, 0.6), escuro, 0)
    for sx in (-1, 1):
        cx("janela", (x + sx * (w / 2 + 0.04), y, z0 + h * 0.66), (0.12, 0.5, 0.6), escuro, 0)
    if chamine is not None:
        cxx, cyy = (x + w * 0.3, y - frente * d * 0.12) if ridge_x else (x + w * 0.15, y - frente * d * 0.3)
        bloco("chamine", cxx, cyy, z0 + h, 0.5, 0.5, rh + 0.5, chamine, 0.03)
        bloco("chamine_topo", cxx, cyy, z0 + h + rh + 0.5, 0.62, 0.62, 0.12, escuro, 0.02)


def porta_aberta(x, y, z0, larg, alt, m, ferro, lado, abre=math.radians(72)):
    """Folha de portão aberta para dentro (+Y). lado = -1 (esquerda) ou 1 (direita)."""
    hx = x + lado * larg / 2
    ang = (math.pi - abre) if lado > 0 else abre
    cxp = hx + math.cos(ang) * larg / 4
    cyp = y + math.sin(ang) * larg / 4
    cx("folha", (cxp, cyp, z0 + alt / 2), (larg / 2, 0.2, alt), m, 0.04, rot=(0, 0, ang))
    for h in (0.25, 0.75):
        cx("ferragem", (cxp, cyp, z0 + alt * h), (larg / 2 + 0.02, 0.24, 0.12), ferro, 0, rot=(0, 0, ang))


def torre_vigia(x, y, z0, alt, madeira, teto, tabua, lado=1.9):
    """Torre de vigia de madeira com quatro pernas, travessas em X, guarita e telhado em pirâmide."""
    a = lado / 2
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
        for r in (0.7, -0.7):
            cx("x", (x, y + sy * a, z0 + alt * 0.49), (0.1, 0.1, alt * 0.5), madeira, 0, rot=(0, r, 0))
    for sx in (-1, 1):
        for r in (0.7, -0.7):
            cx("x", (x + sx * a, y, z0 + alt * 0.49), (0.1, 0.1, alt * 0.5), madeira, 0, rot=(r, 0, 0))
    zt = z0 + alt
    p = lado + 0.9
    cx("piso", (x, y, zt + 0.1), (p, p, 0.2), tabua, 0.04)
    for sx, sy, l, w in ((0, -1, p, 0.14), (0, 1, p, 0.14), (-1, 0, 0.14, p), (1, 0, 0.14, p)):
        cx("parapeito", (x + sx * (p / 2 - 0.07), y + sy * (p / 2 - 0.07), zt + 0.55), (l, w, 0.7), tabua, 0.03)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("pilar", (x + sx * (p / 2 - 0.1), y + sy * (p / 2 - 0.1), zt + 1.05), (0.14, 0.14, 1.8), madeira, 0)
    telhado4("telhado_vigia", x, y, zt + 1.9, p + 0.2, p + 0.2, 1.3, teto, topo=0.0, beiral=0.2)
    return zt + 3.2


def arvore(x, y, z0, folha, tronco_m, s=1.0):
    coluna("tronco", x, y, z0, 0.2 * s, 1.1 * s, tronco_m, 6, bevel=0)
    esfera("copa", (x, y, z0 + 1.75 * s), 0.95 * s, folha, 7, 4)
    esfera("copa", (x + 0.32 * s, y - 0.18 * s, z0 + 2.3 * s), 0.62 * s, folha, 5, 4)


def pinheiro(x, y, z0, folha, tronco_m, s=1.0):
    coluna("tronco", x, y, z0, 0.16 * s, 0.7 * s, tronco_m, 6, bevel=0)
    coluna("pinho", x, y, z0 + 0.55 * s, 0.85 * s, 1.3 * s, folha, 7, bevel=0, raio2=0.3 * s)
    coluna("pinho", x, y, z0 + 1.45 * s, 0.62 * s, 1.2 * s, folha, 7, bevel=0, raio2=0.02)


def topiaria(x, y, z0, folha, s=1.0):
    coluna("topiaria", x, y, z0, 0.45 * s, 1.5 * s, folha, 7, bevel=0, raio2=0.05)


# ---------------------------------------------------------------- fase 1: acampamento de paliçada (QG 1–4)
def palicada(x0, y0, x1, y1, z0, tora, base_m, alt=2.6, passo=0.5):
    """Paliçada de toras pontudas sobre um aterro baixo, com duas travessas por dentro.
    Monte os trechos em sentido anti-horário (visto de cima): o lado de dentro fica à esquerda."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    rz = math.atan2(dy, dx)
    n = max(2, int(L / passo))
    bloco("aterro", (x0 + x1) / 2, (y0 + y1) / 2, z0, L + 0.4, 1.1, 0.35, base_m, 0.15, rz=rz)
    for i in range(n):
        f = (i + 0.5) / n
        h = alt * (0.9 + 0.1 * ((i * 7) % 3) / 2)
        x, y = x0 + dx * f, y0 + dy * f
        coluna("tora", x, y, z0 + 0.2, 0.25, h, tora, 6, bevel=0)
        coluna("tora_ponta", x, y, z0 + 0.2 + h, 0.25, 0.5, tora, 6, bevel=0, raio2=0.02)
    nx, ny = -math.sin(rz), math.cos(rz)
    for hz in (1.0, 2.1):
        cx("travessa", ((x0 + x1) / 2 + nx * 0.3, (y0 + y1) / 2 + ny * 0.3, z0 + hz), (L, 0.16, 0.2), tora, 0,
           rot=(0, 0, rz))


def cabana(x, y, z0, r, h, parede, palha, madeira, escuro, ang_porta=-math.pi / 2):
    """Cabana redonda de pau a pique com telhado cônico de palha; porta virada para ang_porta."""
    coluna("cabana", x, y, z0, r, h, parede, 10, bevel=0.03)
    coluna("cabana_rodape", x, y, z0, r + 0.06, 0.25, madeira, 10, bevel=0)
    coluna("cabana_palha", x, y, z0 + h - 0.15, r + 0.5, r * 1.35, palha, 10, bevel=0.02, raio2=0.08)
    coluna("cabana_pino", x, y, z0 + h - 0.15 + r * 1.3, 0.12, 0.45, madeira, 6, bevel=0)
    px, py = x + math.cos(ang_porta) * r, y + math.sin(ang_porta) * r
    cx("porta", (px, py, z0 + 0.65), (0.16, 0.7, 1.3), escuro, 0.02, rot=(0, 0, ang_porta))


def fogueira(x, y, z0, pedras, lenha, fogo):
    """Fogueira: roda de pedras, lenha em pirâmide e chamas."""
    for i in range(8):
        a = i / 8 * math.tau
        cx("pedra_fogo", (x + math.cos(a) * 0.62, y + math.sin(a) * 0.62, z0 + 0.12), (0.32, 0.26, 0.24), pedras,
           0.06, rot=(0, 0, a))
    for i in range(4):
        a = i / 4 * math.tau + 0.4
        cx("lenha", (x + math.cos(a) * 0.18, y + math.sin(a) * 0.18, z0 + 0.3), (0.12, 0.12, 0.8), lenha, 0,
           rot=(math.sin(a) * 0.6, -math.cos(a) * 0.6, 0))
    coluna("chama", x, y, z0 + 0.1, 0.38, 1.0, fogo, 6, bevel=0, raio2=0.02)
    coluna("chama", x + 0.15, y - 0.1, z0 + 0.1, 0.24, 0.7, fogo, 5, bevel=0, raio2=0.02)
    coluna("chama", x - 0.14, y + 0.12, z0 + 0.1, 0.22, 0.6, fogo, 5, bevel=0, raio2=0.02)


def roca(x0, y0, x1, y1, z0, solo, planta, alt=0.32, passo=0.55, ao_x=True, tufos=False, bevel=0.12):
    """Roça: canteiro de terra arada com fileiras de plantas (ao_x: fileiras ao longo de X).
    tufos=True: plantas em moitas separadas (horta) em vez de fileiras corridas (trigal)."""
    bloco("roca_solo", (x0 + x1) / 2, (y0 + y1) / 2, z0, x1 - x0, y1 - y0, 0.1, solo, 0.04)
    comp = (x1 - x0) if ao_x else (y1 - y0)
    larg = (y1 - y0) if ao_x else (x1 - x0)
    n = max(1, int(larg / passo))
    for i in range(n):
        v = (y0 if ao_x else x0) + (i + 0.5) * larg / n
        if tufos:
            m_ = max(1, int((comp - 0.2) / 0.6))
            for k in range(m_):
                u = (x0 if ao_x else y0) + 0.1 + (k + 0.5) * (comp - 0.2) / m_
                px, py = (u, v) if ao_x else (v, u)
                cx("horta", (px, py, z0 + 0.1 + alt / 2), (0.42, 0.42, alt), planta, bevel)
        else:
            px, py = ((x0 + x1) / 2, v) if ao_x else (v, (y0 + y1) / 2)
            sx_, sy_ = (comp - 0.25, passo * 0.5) if ao_x else (passo * 0.5, comp - 0.25)
            cx("trigo", (px, py, z0 + 0.1 + alt / 2), (sx_, sy_, alt), planta, 0.14)


def cerca(x0, y0, x1, y1, z0, m, passo=1.1, alt=0.75):
    """Cerca rústica: estacas e duas réguas."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    rz = math.atan2(dy, dx)
    n = max(1, int(L / passo))
    for i in range(n + 1):
        f = i / n
        cx("estaca", (x0 + dx * f, y0 + dy * f, z0 + alt / 2), (0.14, 0.14, alt), m, 0)
    for h in (0.35, 0.65):
        cx("regua", ((x0 + x1) / 2, (y0 + y1) / 2, z0 + alt * h), (L, 0.07, 0.09), m, 0, rot=(0, 0, rz))


def mapa_base_1():
    terra = mat("terra", "#9a8358", 1.0)
    madeira = mat("madeira", "#6b4828", 0.85)
    tabua = mat("tabua", "#b08a55", 0.8)
    teto = mat("telhado", COR_TELHADO, 0.7)
    palha = mat("palha", "#dcb54e", 0.95)
    verde = mat("verde", "#5e8f3a", 0.9)
    escuro = mat("escuro", "#33302c", 0.6)
    fogo = mat("fogo", "#ff9b3d", 0.5, emissao=3.0)

    # monte de terra baixo; tudo fica em cima dele
    tronco("monte", 0, 0, 0, 22.0, 22.0, 21.0, 21.0, 0.4, terra, 0.1)
    z0 = 0.4
    XA, YF, YB = 7.0, -7.4, 6.0     # paliçada: x de -XA a XA, y de YF (frente) a YB (fundo)
    G = 1.8                          # meia largura do vão do portão

    # paliçada (anti-horário visto de cima)
    palicada(-XA, YF, -G - 0.3, YF, z0, madeira, terra)
    palicada(G + 0.3, YF, XA, YF, z0, madeira, terra)
    palicada(XA, YF, XA, YB, z0, madeira, terra)
    palicada(XA, YB, -XA, YB, z0, madeira, terra)
    palicada(-XA, YB, -XA, YF, z0, madeira, terra)
    # guaritas de madeira dos dois lados do portão e travessa por cima do vão
    for sx in (-1, 1):
        torre_vigia(sx * (G + 0.75), YF + 0.15, z0, 3.0, madeira, teto, tabua, lado=1.1)
    cx("portal", (0, YF, z0 + 3.05), (2 * G + 1.6, 0.3, 0.3), madeira, 0.03)
    cx("portal", (0, YF, z0 + 2.7), (2 * G + 0.4, 0.22, 0.22), madeira, 0.02)
    porta_aberta(0, YF + 0.25, z0, 2 * G, 2.4, tabua, escuro, -1, abre=math.radians(68))
    porta_aberta(0, YF + 0.25, z0, 2 * G, 2.4, tabua, escuro, 1, abre=math.radians(68))
    rampa("rampa", 0, -11.0, 0, YF - 0.6, 3.0, 0.02, z0, terra, zb=0)
    # torre de vigia alta no canto do fundo à direita
    torre_vigia(4.9, 3.8, z0, 4.6, madeira, teto, tabua, lado=1.9)

    # salão de madeira (fachada comprida virada para a frente) com alpendre e cumeeira com cruz de tábuas
    hx, hy, hw, hd, hh = -0.6, 1.8, 6.4, 4.0, 2.2
    bloco("salao_base", hx, hy, z0, hw + 0.4, hd + 0.4, 0.3, madeira, 0.05)
    bloco("salao", hx, hy, z0 + 0.3, hw, hd, hh, tabua, 0.05)
    for sx in (-1, 1):
        for sy in (-1, 1):
            coluna("salao_esteio", hx + sx * hw / 2, hy + sy * hd / 2, z0 + 0.3, 0.2, hh, madeira, 6, bevel=0)
    for zz in (0.9, 1.7):
        cx("salao_tora", (hx, hy - hd / 2 - 0.05, z0 + 0.3 + zz), (hw, 0.14, 0.16), madeira, 0)
    zr = z0 + 0.3 + hh
    rh = 2.2
    telhado("salao_teto", hx, hy, zr, hd + 0.1, hw + 0.1, rh, teto, rz=math.pi / 2, beiral=0.45)
    cx("cumeeira", (hx, hy, zr + rh + 0.38), (hw + 0.9, 0.22, 0.2), madeira, 0)
    for sx in (-1, 1):
        ex = hx + sx * (hw / 2 + 0.58)
        for r in (0.6, -0.6):
            cx("cruz", (ex, hy, zr + rh + 0.4), (0.14, 0.16, 1.3), madeira, 0, rot=(r, 0, 0))
    # alpendre na frente (cumeeira ao longo de Y, o triângulo olha para a frente)
    ay = hy - hd / 2 - 0.85
    for sx in (-1, 1):
        coluna("alpendre_poste", hx + sx * 1.05, ay - 0.45, z0, 0.12, 2.05, madeira, 6, bevel=0)
    telhado("alpendre_teto", hx, ay + 0.1, z0 + 2.0, 2.5, 2.0, 0.85, teto, beiral=0.1)
    cx("porta", (hx, hy - hd / 2 - 0.06, z0 + 1.15), (1.1, 0.14, 1.7), madeira, 0.03)
    for i in range(2):
        bloco("degrau", hx, ay - 0.9 - i * 0.35, z0, 1.8 - i * 0.3, 0.35, 0.2 - i * 0.1, madeira, 0.02)
    for u in (-2.4, 2.4):
        cx("janela", (hx + u, hy - hd / 2 - 0.06, z0 + 1.6), (0.6, 0.12, 0.6), escuro, 0)
        cx("veneziana", (hx + u - 0.45, hy - hd / 2 - 0.08, z0 + 1.6), (0.24, 0.1, 0.7), madeira, 0)
        cx("veneziana", (hx + u + 0.45, hy - hd / 2 - 0.08, z0 + 1.6), (0.24, 0.1, 0.7), madeira, 0)
    # chaminé de pedra na lateral
    bloco("chamine", hx - hw / 2 - 0.15, hy + 0.6, z0, 0.8, 0.8, hh + rh * 0.6 + 0.5, escuro, 0.05)

    # cabanas redondas (esquerda) e celeiro sobre palafitas (direita)
    cabana(-4.9, -3.9, z0, 1.25, 1.7, tabua, palha, madeira, escuro, ang_porta=0.0)
    cabana(-5.1, -0.6, z0, 1.1, 1.6, tabua, palha, madeira, escuro, ang_porta=0.2)
    cabana(4.9, -1.4, z0, 1.15, 1.6, tabua, palha, madeira, escuro, ang_porta=math.pi)
    gx, gy = 4.4, -4.6
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("palafita", (gx + sx * 0.9, gy + sy * 0.6, z0 + 0.35), (0.2, 0.2, 0.7), madeira, 0)
    bloco("celeiro", gx, gy, z0 + 0.7, 2.3, 1.7, 1.4, tabua, 0.04)
    telhado("celeiro_teto", gx, gy, z0 + 2.1, 1.7, 2.3, 1.0, palha, rz=math.pi / 2, beiral=0.25)
    cx("porta", (gx - 1.17, gy, z0 + 1.35), (0.12, 0.6, 0.9), escuro, 0)
    rampa("celeiro_rampa", gx - 2.4, gy, gx - 1.15, gy, 0.6, z0, z0 + 0.7, madeira, zb=z0)

    # fogueira no meio do pátio, com troncos de sentar em volta
    fx, fy = -0.4, -3.6
    fogueira(fx, fy, z0, escuro, madeira, fogo)
    for a in (0.3, 2.0, 3.6, 5.0):
        cilindro("banco", (fx + math.cos(a) * 1.5, fy + math.sin(a) * 1.5, z0 + 0.2), 0.2, 1.0, madeira, 6,
                 rot=(math.pi / 2, 0, a), bevel=0)

    # lenha empilhada, fardos de feno, barris, caixotes e um boneco de treino
    for i in range(3):
        for k in range(4 - i):
            cilindro("lenha", (-5.6 + k * 0.38 + i * 0.19, 4.6, z0 + 0.17 + i * 0.3), 0.16, 1.4, madeira, 6,
                     rot=(math.pi / 2, 0, 0), bevel=0)
    for x, y, z in ((-3.6, 4.6, 0), (-3.0, 4.9, 0), (-3.3, 4.75, 0.55)):
        cx("feno", (x, y, z0 + z + 0.27), (0.55, 0.9, 0.55), palha, 0.1, rot=(0, 0, 0.2))
    for x, y in ((2.6, 4.9), (3.1, 5.2)):
        barril(x, y, z0, madeira, escuro, r=0.28, h=0.7)
    caixote(2.2, -5.6, z0, 0.7, tabua, madeira, 0.2)
    caixote(2.9, -5.9, z0, 0.6, tabua, madeira, -0.3)
    for x in (-2.6, -3.6):
        cx("boneco_poste", (x, -6.1, z0 + 0.8), (0.12, 0.12, 1.6), madeira, 0)
        cx("boneco_braco", (x, -6.1, z0 + 1.25), (0.8, 0.1, 0.1), madeira, 0)
        cx("boneco", (x, -6.1, z0 + 1.15), (0.36, 0.3, 0.6), palha, 0.12)

    # roças fora da paliçada: trigal e horta no fundo, trigal na direita, árvores na esquerda
    solo = madeira
    roca(-10.0, 6.9, -3.6, 10.1, z0, solo, palha, ao_x=True, tufos=True, alt=0.5, bevel=0)
    roca(-3.0, 6.9, 3.2, 10.1, z0, solo, verde, ao_x=True, tufos=True)
    roca(3.8, 6.9, 10.0, 10.1, z0, solo, verde, ao_x=False, alt=0.25)
    roca(7.9, -6.6, 10.0, 5.6, z0, solo, palha, ao_x=False, passo=0.62, tufos=True, alt=0.5, bevel=0)
    roca(-8.6, -10.2, -3.4, -8.4, z0, solo, verde, ao_x=True, tufos=True, alt=0.3)
    # carroça de toras e pilha de lenha do lado de fora, à direita do portão
    cx("carroca", (5.6, -9.2, z0 + 0.7), (2.4, 1.3, 0.35), tabua, 0.04, rot=(0, 0, 0.15))
    for sx in (-1, 1):
        for k in (-0.8, 0.8):
            cilindro("roda", (5.6 + k * math.cos(0.15) - sx * 0.7 * math.sin(0.15), -9.2 + k * math.sin(0.15) + sx * 0.7 * math.cos(0.15), z0 + 0.45),
                     0.42, 0.12, madeira, 8, rot=(math.pi / 2, 0, 0.15), bevel=0)
    for i in range(3):
        cilindro("tora_carga", (5.6, -9.2 - 0.35 + i * 0.35, z0 + 1.05), 0.17, 2.6, madeira, 6,
                 rot=(0, math.pi / 2, 0.15), bevel=0)
    cx("carroca_lanca", (3.9, -9.45, z0 + 0.6), (1.4, 0.12, 0.12), madeira, 0, rot=(0, 0, 0.15))
    cerca(10.4, -6.8, 10.4, 10.4, z0, madeira)
    cerca(-10.4, 10.4, 10.4, 10.4, z0, madeira)
    cerca(-10.4, -1.0, -10.4, 10.4, z0, madeira)
    for x, y, s in ((-9.1, 1.2, 1.0), (-9.3, -2.2, 0.85), (-8.9, -5.6, 1.0), (-9.4, 4.4, 0.8)):
        pinheiro(x, y, z0, verde, madeira, s)
    arvore(-9.6, -9.4, z0, verde, madeira, 0.8)
    arvore(9.3, -9.6, z0, verde, madeira, 0.8)
    for x, y in ((-2.6, -9.9), (2.6, -10.1), (-10.0, -7.6)):
        esfera("moita", (x, y, z0 + 0.25), 0.5, verde, 6, 4)
    for x, y, z in ((8.1, -7.4, 0), (8.8, -7.6, 0)):
        cx("feno", (x, y, z0 + z + 0.27), (0.55, 0.9, 0.55), palha, 0.1, rot=(0, 0, 0.6))
    um_segmento()
    return juntar("mapa_base_1")


# ---------------------------------------------------------------- fase 2: vila murada de pedra (QG 5–9)
def torre_conica(x, y, z0, r, h, pedra, pedra2, teto, escuro, teto_alt=3.2, lados=12):
    """Torre redonda simples de muralha: talude, corpo liso, cinta e telhado cônico pontudo com beiral."""
    coluna("tc_talude", x, y, z0, r * 1.15, 1.0, pedra2, lados, bevel=0.03, raio2=r)
    coluna("tc_corpo", x, y, z0 + 1.0, r, h - 1.0, pedra, lados, bevel=0.03)
    coluna("tc_cinta", x, y, z0 + h, r + 0.22, 0.35, pedra2, lados, bevel=0.03)
    coluna("tc_teto", x, y, z0 + h + 0.3, r + 0.5, teto_alt, teto, lados, bevel=0.02, raio2=0.04)
    seteiras_anel("seteira", x, y, r + 0.02, z0 + h * 0.62, escuro, 3, a0=-math.pi / 2 - 0.7)
    return z0 + h + 0.3 + teto_alt


def barraca_feira(x, y, z0, madeira, toldo, mercadoria, rz=0.0):
    """Barraca de feira: bancada, quatro postes e toldo inclinado; caixotes na bancada."""
    def monta():
        cx("bancada", (0, -0.2, 0.45), (1.6, 0.7, 0.12), madeira, 0.02)
        for sx in (-1, 1):
            for sy, h in ((-1, 1.5), (1, 1.8)):
                cx("poste", (sx * 0.75, sy * 0.45, h / 2), (0.1, 0.1, h), madeira, 0)
        cx("toldo", (0, 0, 1.72), (1.9, 1.3, 0.08), toldo, 0.02, rot=(-0.24, 0, 0))
        for u in (-0.45, 0.0, 0.45):
            cx("mercadoria", (u, -0.25, 0.62), (0.34, 0.34, 0.22), mercadoria, 0.04)
    montar(monta, x, y, z0, rz)


def mapa_base_2():
    pedra = mat("pedra", "#cdbf9c", 0.9)
    pedra2 = mat("pedra_escura", "#8f8169", 0.9)
    teto = mat("telhado", COR_TELHADO, 0.7)
    reboco = mat("reboco", "#ece2c6", 0.8)
    madeira = mat("madeira", "#6e4a2a", 0.8)
    telha = mat("telha", "#b65a3c", 0.75)
    escuro = mat("escuro", "#2f3236", 0.5, 0.3)
    verde = mat("verde", "#5e8f3a", 0.9)
    patio = pedra2   # pátio calçado escuro: contrasta com a muralha clara

    tronco("plataforma", 0, 0, 0, 25.0, 25.0, 23.8, 23.8, 0.8, pedra2, 0.1)
    z0 = 0.8
    A, T, H, G = 9.8, 1.4, 3.4, 2.4
    # muralha de pedra com parapeito de ameias espaçadas e seteiras
    muralha(lados_quadrado(A, G), z0, H, T, pedra, pedra2, patio, escuro, ameias=True, passo=1.9, tam=0.6,
            talude=1.0, seteiras=3.6)
    # torres redondas nos cantos com telhado cônico pontudo
    for sx in (-1, 1):
        for sy in (-1, 1):
            torre_conica(sx * A, sy * A, z0, 1.75, 5.6, pedra, pedra2, teto, escuro, teto_alt=3.4)
    # portaria: bloco com arco, cinta, telhado de duas águas e duas guaritas redondas na frente
    gy = -A
    parede_arco("portaria", 0, gy, z0, 2 * G + 0.6, 5.2, T + 1.6, 2.6, 1.8, pedra, n=8)
    bloco("portaria_cinta", 0, gy, z0 + 5.2, 2 * G + 1.0, T + 2.0, 0.35, pedra2, 0.04)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("portaria_ameia", (sx * (G + 0.15), gy + sy * (T / 2 + 0.85), z0 + 5.85), (0.6, 0.6, 0.6), pedra, 0)
    telhado4("portaria_teto", 0, gy, z0 + 5.55, 2 * G - 0.2, T + 1.2, 2.4, teto, topo=0.0, beiral=0.2)
    for i in range(9):
        a = math.pi * i / 8
        cx("aduela", (-math.cos(a) * 1.5, gy - (T + 1.6) / 2 - 0.08, z0 + 1.8 + math.sin(a) * 1.5), (0.45, 0.18, 0.55),
           pedra2, 0.03, rot=(0, a - math.pi / 2, 0))
    cx("janela", (0, gy - (T + 1.6) / 2 - 0.05, z0 + 4.15), (0.5, 0.12, 0.8), escuro, 0)
    for sx in (-1, 1):
        tx = sx * (G + 0.3)
        coluna("guarita", tx, gy - 1.3, z0 + 2.2, 0.75, 3.2, pedra, 10, bevel=0.02)
        coluna("guarita_misula", tx, gy - 1.3, z0 + 1.4, 0.2, 0.8, pedra2, 10, bevel=0, raio2=0.75)
        coluna("guarita_cinta", tx, gy - 1.3, z0 + 5.4, 0.9, 0.25, pedra2, 10, bevel=0)
        coluna("guarita_teto", tx, gy - 1.3, z0 + 5.65, 1.05, 2.0, teto, 10, bevel=0.02, raio2=0.03)
        cx("seteira", (tx, gy - 2.06, z0 + 3.9), (0.24, 0.12, 0.7), escuro, 0)
    porta_aberta(0, gy + 1.1, z0, 2.6, 2.6, madeira, escuro, -1)
    porta_aberta(0, gy + 1.1, z0, 2.6, 2.6, madeira, escuro, 1)
    bloco("corredor", 0, gy, z0, 2.6, T + 1.7, 0.07, pedra2, 0)
    rampa("rampa", 0, -12.9, 0, gy - (T + 1.6) / 2, 3.2, 0.03, z0, pedra2, zb=0)
    # escadas de pedra para subir à muralha (fundo e laterais)
    for sx in (-1, 1):
        rampa("escada", sx * 4.0, A - 1.35, sx * 8.2, A - 1.35, 1.2, z0 + 0.05, z0 + H, pedra2, zb=z0)

    # rua de pedra do portão até a prefeitura e pracinha com poço
    bloco("rua", 0, -4.6, z0, 2.4, 9.0, 0.06, pedra, 0)
    coluna("praca", 0, -3.2, z0, 2.6, 0.08, pedra, 16, bevel=0)
    coluna("poco", 0, -3.2, z0, 0.75, 0.7, pedra2, 10, bevel=0.03)
    coluna("poco_agua", 0, -3.2, z0 + 0.55, 0.55, 0.2, escuro, 10, bevel=0)
    for sx in (-1, 1):
        cx("poco_poste", (sx * 0.6, -3.2, z0 + 1.15), (0.12, 0.12, 1.1), madeira, 0)
    telhado("poco_teto", 0, -3.2, z0 + 1.65, 1.6, 1.0, 0.5, telha, rz=math.pi / 2, beiral=0.05)

    # prefeitura de pedra com torre do relógio na frente (o topo mais alto da vila)
    px, py, pw, pd, ph = 0.0, 3.6, 8.0, 5.0, 4.0
    bloco("pref_base", px, py, z0, pw + 0.4, pd + 0.4, 0.5, pedra2, 0.05)
    bloco("pref", px, py, z0 + 0.5, pw, pd, ph - 0.5, pedra, 0.07)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for k in range(3):
                cx("cunhal", (px + sx * (pw / 2 + 0.01), py + sy * (pd / 2 + 0.01), z0 + 1.0 + k * 1.05),
                   (0.5, 0.5, 0.45), pedra2, 0.02)
    bloco("pref_cornija", px, py, z0 + ph, pw + 0.5, pd + 0.5, 0.3, pedra2, 0.04)
    telhado("pref_teto", px, py, z0 + ph + 0.3, pd + 0.2, pw + 0.2, 2.5, teto, rz=math.pi / 2, beiral=0.3)
    for u in (-2.8, -1.6, 1.6, 2.8):
        cx("janela", (px + u, py - pd / 2 - 0.05, z0 + 2.4), (0.6, 0.12, 1.2), escuro, 0)
        cx("janela_arco", (px + u, py - pd / 2 - 0.05, z0 + 3.1), (0.75, 0.16, 0.2), pedra2, 0)
    for v in (-1.2, 1.2):
        for sx in (-1, 1):
            cx("janela", (px + sx * (pw / 2 + 0.05), py + v, z0 + 2.4), (0.12, 0.6, 1.2), escuro, 0)
    for sx in (-1, 1):
        bloco("pref_chamine", px + sx * 2.6, py + 1.2, z0 + ph, 0.6, 0.6, 2.4, pedra2, 0.03)
    # torre do relógio saindo da fachada
    ty = py - pd / 2 + 0.6
    bloco("relogio_torre", px, ty, z0, 2.4, 2.4, 6.0, pedra, 0.07)
    bloco("relogio_cinta", px, ty, z0 + 6.00, 2.8, 2.8, 0.3, pedra2, 0.04)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("sineira_pilar", (px + sx * 1.1, ty + sy * 1.1, z0 + 6.95), (0.4, 0.4, 1.6), pedra, 0.03)
    cilindro("sino", (px, ty, z0 + 7.00), 0.45, 0.7, escuro, 8, bevel=0, raio2=0.25)
    bloco("sineira_topo", px, ty, z0 + 7.75, 2.8, 2.8, 0.3, pedra2, 0.04)
    telhado4("relogio_teto", px, ty, z0 + 8.05, 2.8, 2.8, 2.4, teto, topo=0.0, beiral=0.2)
    coluna("mastro", px, ty, z0 + 10.30, 0.06, 1.6, escuro, 6, bevel=0)
    cilindro("relogio", (px, ty - 1.24, z0 + 4.9), 0.7, 0.12, reboco, 12, rot=(math.pi / 2, 0, 0), bevel=0)
    cilindro("relogio_aro", (px, ty - 1.21, z0 + 4.9), 0.82, 0.1, pedra2, 12, rot=(math.pi / 2, 0, 0), bevel=0)
    cx("ponteiro", (px, ty - 1.32, z0 + 5.1), (0.08, 0.04, 0.45), escuro, 0)
    cx("ponteiro", (px + 0.15, ty - 1.32, z0 + 4.9), (0.32, 0.04, 0.07), escuro, 0)
    cx("pref_porta", (px, ty - 1.24, z0 + 1.2), (1.1, 0.14, 1.9), madeira, 0.03)
    cx("pref_porta_arco", (px, ty - 1.24, z0 + 2.25), (1.4, 0.18, 0.25), pedra2, 0.02)
    for i in range(3):
        bloco("degrau", px, ty - 1.45 - i * 0.35, z0, 2.4 - i * 0.3, 0.35, 0.45 - i * 0.15, pedra2, 0.02)
    cx("janela", (px, ty - 1.24, z0 + 3.25), (0.5, 0.12, 0.8), escuro, 0)

    # quartel pequeno (direita), com telhado da cor do dono e pátio de treino
    qx, qy = 6.0, -0.6
    bloco("quartel", qx, qy, z0, 3.2, 6.6, 2.4, pedra, 0.06)
    bloco("quartel_base", qx, qy, z0, 3.4, 6.8, 0.4, pedra2, 0.04)
    telhado("quartel_teto", qx, qy, z0 + 2.4, 3.3, 6.7, 1.5, teto, beiral=0.3)
    for v in (-2.0, 0.0, 2.0):
        cx("janela", (qx - 1.65, qy + v + 0.6, z0 + 1.55), (0.12, 0.5, 0.6), escuro, 0)
    cx("porta", (qx - 1.65, qy - 0.4, z0 + 0.8), (0.14, 0.9, 1.6), madeira, 0.03)
    cx("porta", (qx, qy - 3.35, z0 + 0.8), (0.9, 0.14, 1.6), madeira, 0.03)
    # bonecos de treino e cavalete de armas
    for v in (-6.2, -4.9):
        cx("boneco_poste", (qx + 0.6, v, z0 + 0.75), (0.12, 0.12, 1.5), madeira, 0)
        cx("boneco_braco", (qx + 0.6, v, z0 + 1.2), (0.7, 0.1, 0.1), madeira, 0)
        cx("boneco", (qx + 0.6, v, z0 + 1.1), (0.34, 0.3, 0.55), reboco, 0.1)
    cx("cavalete", (qx - 1.4, -5.6, z0 + 0.5), (0.12, 1.6, 0.12), madeira, 0)
    for k in range(4):
        cx("lanca", (qx - 1.4, -6.2 + k * 0.4, z0 + 0.7), (0.06, 0.06, 1.4), escuro, 0, rot=(0.25, 0, 0))

    # casas de enxaimel com telha de barro (esquerda, fundo) e oficina
    casa(-6.4, -5.6, z0, 3.4, 2.6, 2.2, reboco, telha, madeira, escuro, ridge_x=True, chamine=pedra2)
    casa(-6.6, -1.7, z0, 2.8, 3.0, 2.4, reboco, telha, madeira, escuro, chamine=pedra2, frente=-1)
    casa(-6.4, 2.4, z0, 3.2, 2.6, 2.0, reboco, telha, madeira, escuro, ridge_x=True)
    casa(-6.0, 6.9, z0, 3.6, 2.4, 2.2, reboco, telha, madeira, escuro, ridge_x=True, chamine=pedra2)
    casa(6.2, 6.6, z0, 3.4, 2.8, 2.3, reboco, telha, madeira, escuro, ridge_x=True, chamine=pedra2)
    casa(-3.0, -7.0, z0, 2.2, 2.0, 1.9, reboco, telha, madeira, escuro, janelas_n=0)
    # barracas de feira junto da rua, carroça, barris e caixotes
    barraca_feira(-2.6, -3.6, z0, madeira, telha, reboco, rz=-math.pi / 2)
    barraca_feira(2.6, -5.0, z0, madeira, reboco, telha, rz=math.pi / 2)
    for x, y in ((3.0, -7.0), (3.5, -7.4), (-3.1, 5.6 - 6.9)):
        barril(x, y, z0, madeira, escuro, r=0.28, h=0.7)
    caixote(2.6, -2.6, z0, 0.7, madeira, pedra2, 0.3)
    caixote(3.3, -2.3, z0, 0.6, madeira, pedra2, -0.2)
    for x, y, z in ((-3.4, 7.6, 0), (-2.8, 7.8, 0), (-3.1, 7.7, 0.55)):
        cx("feno", (x, y, z0 + z + 0.27), (0.55, 0.9, 0.55), reboco, 0.1, rot=(0, 0, 0.2))
    # árvores, canteiros e uma horta
    for x, y, sc in ((-4.2, 1.2, 0.75), (4.2, 1.4, 0.75), (-3.4, 8.3, 0.65), (3.2, 7.9, 0.7), (8.0, 3.0, 0.7)):
        arvore(x, y, z0, verde, madeira, sc)
    roca(-8.4, 4.2, -4.6, 5.4, z0, madeira, verde, ao_x=True, tufos=True, alt=0.28)
    for sx in (-1, 1):
        bloco("canteiro", sx * 1.9, -1.6, z0, 1.2, 1.2, 0.3, pedra, 0.03)
        esfera("moita", (sx * 1.9, -1.6, z0 + 0.55), 0.5, verde, 6, 4)
        arvore(sx * 3.0, -12.0, 0, verde, madeira, 0.8)
        esfera("moita", (sx * 5.0, -12.2, 0.3), 0.6, verde, 6, 4)
    um_segmento()
    return juntar("mapa_base_2")


# ---------------------------------------------------------------- fase 3: fortaleza industrial (QG 10–16)
def chamine_fabrica(x, y, z0, h, tijolo, pedra, escuro, r=0.65):
    """Chaminé alta de tijolo com base de pedra, anéis e boca escura."""
    bloco("chamine_base", x, y, z0, r * 2.6, r * 2.6, 1.2, pedra, 0.05)
    coluna("chamine", x, y, z0 + 1.2, r, h - 1.2, tijolo, 10, bevel=0.02, raio2=r * 0.72)
    for f in (0.45, 0.75):
        coluna("chamine_anel", x, y, z0 + h * f, r * (1 - 0.28 * f) + 0.06, 0.22, escuro, 10, bevel=0)
    coluna("chamine_boca", x, y, z0 + h - 0.35, r * 0.78, 0.4, escuro, 10, bevel=0)
    return z0 + h + 0.05


def fabrica(x, y, z0, w, d, h, tijolo, pedra, escuro, madeira, dentes=3):
    """Galpão de fábrica de tijolo com telhado em dente de serra (claraboias viradas para trás)."""
    bloco("fab_base", x, y, z0, w + 0.3, d + 0.3, 0.4, pedra, 0.04)
    bloco("fab", x, y, z0, w, d, h, tijolo, 0.06)
    bloco("fab_cinta", x, y, z0 + h - 0.3, w + 0.2, d + 0.2, 0.3, pedra, 0.03)
    # dentes de serra ao longo de Y: rampa subindo para trás e face vertical envidraçada
    passo = d / dentes
    for i in range(dentes):
        y0 = y - d / 2 + i * passo
        vs = [(-w / 2, 0, 0), (w / 2, 0, 0), (w / 2, passo, 0), (-w / 2, passo, 0), (-w / 2, passo, 1.3),
              (w / 2, passo, 1.3)]
        fs = [(0, 1, 5, 4), (1, 2, 5), (2, 3, 4, 5), (3, 0, 4), (3, 2, 1, 0)]
        malha("fab_serra", vs, fs, escuro, (x, y0, z0 + h), 0, 0.03)
        cx("fab_claraboia", (x, y0 + passo - 0.06, z0 + h + 0.6), (w - 0.6, 0.1, 0.8), pedra, 0)
    for v in range(dentes * 2):
        yy = y - d / 2 + (v + 0.5) * d / (dentes * 2)
        for sx in (-1, 1):
            cx("janela", (x + sx * (w / 2 + 0.04), yy, z0 + h * 0.55), (0.12, 0.55, 1.1), escuro, 0)
    cx("fab_portao", (x, y - d / 2 - 0.05, z0 + 1.2), (1.8, 0.14, 2.4), madeira, 0.03)
    for u in (-1.5, 1.5):
        cx("janela", (x + u, y - d / 2 - 0.05, z0 + h * 0.6), (0.6, 0.12, 1.0), escuro, 0)


def mapa_base_3():
    pedra = mat("pedra", "#cbbc98", 0.9)
    pedra2 = mat("pedra_escura", "#8a7d64", 0.9)
    teto = mat("telhado", COR_TELHADO, 0.7)
    reboco = mat("reboco", "#ebe0c2", 0.8)
    tijolo = mat("tijolo", "#a24f35", 0.85)
    escuro = mat("escuro", "#2e3135", 0.45, 0.5)
    madeira = mat("madeira", "#6e4a2a", 0.8)
    verde = mat("verde", "#5b8a3a", 0.9)
    patio = pedra2

    tronco("plataforma", 0, 0, 0, 29.0, 29.0, 27.6, 27.6, 1.0, pedra2, 0.1)
    z0 = 1.0
    A, T, H, G = 11.0, 2.0, 4.4, 2.6
    zt = z0 + H
    trechos = muralha(lados_quadrado(A, G + 1.2), z0, H, T, pedra, pedra2, patio, escuro, ameias=True, passo=1.5,
                      tam=0.75, talude=1.4, seteiras=3.6)
    # canhões nos vãos das ameias (dois nos lados e no fundo, um em cada meia-frente)
    for xa, ya, xb, yb, nx, ny, n in trechos:
        L = math.hypot(xb - xa, yb - ya)
        ks = [n // 2] if L < 12 else [round(n * 0.33), round(n * 0.67)]
        for k in ks:
            f = k / n
            px, py = xa + (xb - xa) * f - nx * 0.2, ya + (yb - ya) * f - ny * 0.2
            montar(lambda: canhao(madeira, escuro, 0.75, 4), px, py, zt + 0.06, math.atan2(ny, nx) + math.pi / 2)
    # torres redondas de canto com ameias e telhado cônico
    for sx in (-1, 1):
        for sy in (-1, 1):
            torre_redonda(sx * A, sy * A, 0, 2.3, 7.4, pedra, pedra2, teto, escuro, teto_alt=3.4, n_ameias=10)
    # portaria: duas torres quadradas e o arco do portão aberto com mata-cães
    gy = -A
    for sx in (-1, 1):
        torre_quadrada(sx * (G + 1.7), gy - 0.3, 0, 3.4, 7.6, pedra, pedra2, teto, escuro, teto_alt=3.0)
    parede_arco("arco", 0, gy - 0.3, z0, 2 * G + 0.4, 5.8, T + 1.6, 2.8, 2.1, pedra, n=8)
    bloco("arco_cinta", 0, gy - 0.3, z0 + 5.8, 2 * G + 0.8, T + 2.0, 0.35, pedra2, 0.04)
    ameias_lin("ameia", -G, gy - 0.3 - (T + 1.6) / 2 + 0.2, G, gy - 0.3 - (T + 1.6) / 2 + 0.2, z0 + 6.15, pedra,
               tam=0.6, alt=0.7, passo=1.25, prof=0.45)
    bloco("mata_caes", 0, gy - 2.25, z0 + 4.4, 2.8, 0.7, 0.8, pedra2, 0.04)
    for i in range(3):
        cx("misula", (-1.0 + i * 1.0, gy - 2.25, z0 + 4.2), (0.3, 0.55, 0.4), pedra2, 0.02)
    for i in range(9):
        a = math.pi * i / 8
        cx("aduela", (-math.cos(a) * 1.62, gy - 0.3 - (T + 1.6) / 2 - 0.08, z0 + 2.1 + math.sin(a) * 1.62),
           (0.45, 0.18, 0.55), pedra2, 0.03, rot=(0, a - math.pi / 2, 0))
    porta_aberta(0, gy + 1.3, z0, 2.8, 3.0, madeira, escuro, -1)
    porta_aberta(0, gy + 1.3, z0, 2.8, 3.0, madeira, escuro, 1)
    bloco("corredor", 0, gy - 0.3, z0, 2.8, T + 1.7, 0.07, pedra, 0)
    rampa("rampa", 0, -15.0, 0, gy - 2.1, 3.4, 0.03, z0, pedra2, zb=0)
    for sx in (-1, 1):
        bloco("rampa_mureta", sx * 1.95, -14.0, 0, 0.4, 2.0, 1.0, pedra, 0.03)
        # ninhos de sacos de areia dos dois lados da rampa
        sacos(sx * 2.6, -14.6, sx * 5.0, -14.6, 0, reboco, camadas=2)
        sacos(sx * 5.0, -14.6, sx * 5.6, -13.4, 0, reboco, camadas=2)
    # escadas para subir à muralha
    for sx in (-1, 1):
        rampa("escada", sx * 4.6, A - 1.7, sx * 9.0, A - 1.7, 1.4, z0 + 0.05, zt, pedra2, zb=z0)

    # avenida de pedra do portão à torre de menagem
    bloco("avenida", 0, -5.2, z0, 3.0, 10.4, 0.06, pedra, 0)

    # torre de menagem: base em talude, corpo com ameias, torreão central e torrinhas nos cantos
    kx, ky = -1.6, 4.4
    tronco("menagem_base", kx, ky, z0, 8.8, 8.8, 8.0, 8.0, 0.9, pedra2)
    bloco("menagem", kx, ky, z0 + 0.9, 7.4, 7.4, 6.3, pedra, 0.08)
    zk = z0 + 7.2
    bloco("menagem_cinta", kx, ky, zk, 8.2, 8.2, 0.45, pedra2, 0.05)
    for (xa, ya), (xb, yb) in (((-3.9, -3.9), (3.9, -3.9)), ((-3.9, 3.9), (3.9, 3.9)),
                               ((-3.9, -3.9), (-3.9, 3.9)), ((3.9, -3.9), (3.9, 3.9))):
        ameias_lin("ameia", kx + xa, ky + ya, kx + xb, ky + yb, zk + 0.45, pedra, tam=0.6, alt=0.7, passo=1.3,
                   prof=0.45)
    bloco("menagem_topo", kx, ky, zk + 0.45, 4.6, 4.6, 2.6, pedra, 0.07)
    bloco("menagem_topo_cinta", kx, ky, zk + 3.05, 5.2, 5.2, 0.3, pedra2, 0.04)
    telhado4("menagem_teto", kx, ky, zk + 3.35, 5.2, 5.2, 3.0, teto, topo=0.0, beiral=0.3)
    coluna("mastro", kx, ky, zk + 6.2, 0.07, 1.6, escuro, 6, bevel=0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            tx, ty = kx + sx * 3.7, ky + sy * 3.7
            coluna("torrinha", tx, ty, zk - 1.6, 0.75, 2.6, pedra, 10, bevel=0.02)
            coluna("torrinha_misula", tx, ty, zk - 2.4, 0.2, 0.8, pedra2, 10, bevel=0, raio2=0.75)
            coluna("torrinha_teto", tx, ty, zk + 1.0, 0.95, 1.8, teto, 10, bevel=0.02, raio2=0.03)
    for u in (-1.2, 1.2):
        cx("janela", (kx + u, ky - 2.32, zk + 1.7), (0.5, 0.12, 0.9), escuro, 0)
    cx("menagem_porta", (kx, ky - 3.74, z0 + 2.2), (1.6, 0.16, 2.4), madeira, 0.03)
    cx("menagem_porta_arco", (kx, ky - 3.74, z0 + 3.55), (2.0, 0.2, 0.3), pedra2, 0.02)
    for i in range(3):
        bloco("degrau", kx, ky - 4.5 - i * 0.4, z0, 2.8 - i * 0.3, 0.4, 0.9 - i * 0.3, pedra2, 0.02)
    for u in (-2.2, 2.2):
        cx("janela", (kx + u, ky - 3.74, z0 + 5.2), (0.6, 0.14, 1.3), escuro, 0)
        cx("janela", (kx - 3.74, ky + u, z0 + 5.2), (0.14, 0.6, 1.3), escuro, 0)
        cx("janela", (kx + 3.74, ky + u, z0 + 5.2), (0.14, 0.6, 1.3), escuro, 0)

    # fábrica de tijolo com telhado em dente de serra e duas chaminés altas (fundo, à direita)
    fabrica(6.6, 4.8, z0, 4.6, 6.6, 3.4, tijolo, pedra, escuro, madeira, dentes=3)
    chamine_fabrica(5.6, 9.0, z0, 11.6, tijolo, pedra, escuro)
    chamine_fabrica(7.8, 9.0, z0, 10.2, tijolo, pedra, escuro, r=0.55)
    # caixa-d'água em pernas ao lado da fábrica
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("caixa_perna", (9.2 + sx * 0.55, 0.6 + sy * 0.55, z0 + 1.6), (0.16, 0.16, 3.2), escuro, 0)
    coluna("caixa_dagua", 9.2, 0.6, z0 + 3.2, 0.95, 1.4, madeira, 10, bevel=0.03)
    coluna("caixa_teto", 9.2, 0.6, z0 + 4.6, 1.05, 0.6, escuro, 10, bevel=0, raio2=0.1)
    # trilho de vagonete com carvão saindo da fábrica
    for sx in (-1, 1):
        cx("trilho", (6.6 + sx * 0.4, 0.3, z0 + 0.05), (0.08, 2.6, 0.08), escuro, 0)
    cx("vagonete", (6.6, 0.0, z0 + 0.45), (1.0, 1.3, 0.6), escuro, 0.05)
    cx("carvao", (6.6, 0.0, z0 + 0.8), (0.8, 1.1, 0.2), pedra2, 0.08)

    # quartel comprido (esquerda) com telhado da cor do dono e pátio de formatura
    qx, qy = -8.0, -3.4
    bloco("quartel_base", qx, qy, z0, 3.4, 8.4, 0.4, pedra2, 0.04)
    bloco("quartel", qx, qy, z0, 3.2, 8.2, 2.8, reboco, 0.06)
    telhado("quartel_teto", qx, qy, z0 + 2.8, 3.3, 8.3, 1.7, teto, beiral=0.3)
    for v in (-3.0, -1.0, 1.0, 3.0):
        cx("janela", (qx + 1.64, qy + v, z0 + 1.7), (0.12, 0.6, 0.7), escuro, 0)
    for v in (-2.0, 2.0):
        cx("porta", (qx + 1.64, qy + v, z0 + 0.85), (0.14, 0.9, 1.7), madeira, 0.03)
    for v in (-2.6, 0.0, 2.6):
        bloco("quartel_chamine", qx - 0.6, qy + v, z0 + 2.8, 0.5, 0.5, 1.8, tijolo, 0.03)
    # mastro de formatura (vazio) e fileira de caixotes de munição
    for x, y, rz in ((-5.0, -7.4, 0.1), (-4.2, -7.6, -0.2), (-4.6, -7.5, 0.0)):
        caixote(x, y, z0, 0.7, madeira, escuro, rz)
    caixote(-4.6, -7.5, z0 + 0.5, 0.6, madeira, escuro, 0.4)
    for x, y in ((-5.6, -1.0), (4.2, -8.4)):
        balas(x, y, z0, escuro)
    # canhões de campanha no pátio apontados para o portão
    for sx in (-1, 1):
        montar(lambda: canhao(madeira, escuro, 0.95, 10), sx * 3.2, -5.2, z0 + 0.06, sx * 0.2)

    # casas de enxaimel com telha de barro (muitas: frente e fundo)
    casa(4.4, -8.0, z0, 3.0, 2.4, 2.2, reboco, tijolo, madeira, escuro, ridge_x=True, chamine=pedra2)
    casa(8.2, -8.0, z0, 3.0, 2.4, 2.4, reboco, tijolo, madeira, escuro, ridge_x=True)
    casa(4.4, -4.6, z0, 2.6, 2.8, 2.2, reboco, tijolo, madeira, escuro, chamine=pedra2)
    casa(8.2, -4.4, z0, 3.0, 2.8, 2.0, reboco, tijolo, madeira, escuro, ridge_x=True, chamine=pedra2)
    casa(-8.6, 3.4, z0, 2.4, 2.4, 2.4, reboco, tijolo, madeira, escuro, chamine=pedra2, janelas_n=0)
    casa(-8.4, 7.4, z0, 2.8, 3.0, 2.2, reboco, tijolo, madeira, escuro, ridge_x=True)
    casa(2.4, 9.0, z0, 2.4, 2.0, 2.0, reboco, tijolo, madeira, escuro, ridge_x=True, porta=False, janelas_n=1)
    casa(-4.4, 9.2, z0, 2.6, 1.8, 1.9, reboco, tijolo, madeira, escuro, ridge_x=True, porta=False, janelas_n=1)
    # árvores e canteiros
    for x, y, sc in ((-4.6, -8.8, 0.7), (1.8, 1.6, 0.6), (-5.6, 1.0, 0.6), (9.4, -1.8, 0.6), (-1.6, 9.4, 0.6)):
        arvore(x, y, z0, verde, madeira, sc)
    for sx in (-1, 1):
        bloco("canteiro", sx * 2.1, -1.6, z0, 1.0, 1.0, 0.3, pedra, 0.03)
        esfera("moita", (sx * 2.1, -1.6, z0 + 0.5), 0.45, verde, 6, 4)
        arvore(sx * 7.0, -13.2, 0, verde, madeira, 0.85)
    um_segmento()
    return juntar("mapa_base_3")


# ---------------------------------------------------------------- fase 4: cidadela (QG 17+)
def torre_cupula(x, y, z0, r, h, pedra, pedra2, marmore, teto, ouro, escuro, lados=12):
    """Torre redonda com ameias, tambor de mármore com janelas e cúpula (na cor do dono) com pináculo dourado."""
    coluna("tq_talude", x, y, z0, r * 1.16, 1.2, pedra2, lados, bevel=0, raio2=r)
    coluna("tq_corpo", x, y, z0 + 1.2, r, h - 1.2, pedra, lados, bevel=0.03)
    coluna("tq_faixa", x, y, z0 + h * 0.45, r + 0.07, 0.25, pedra2, lados, bevel=0)
    zt = z0 + h
    coluna("tq_misula", x, y, zt - 0.45, r, 0.45, pedra2, lados, bevel=0, raio2=r + 0.4)
    coluna("tq_cinta", x, y, zt, r + 0.4, 0.4, pedra2, lados, bevel=0)
    ameias_anel("tq_ameia", x, y, r + 0.18, zt + 0.4, pedra, 10)
    rt = r * 0.72
    coluna("tq_tambor", x, y, zt + 0.4, rt, 1.3, marmore, lados, bevel=0)
    for i in range(4):
        a = i / 4 * math.tau + math.pi / 4
        cx("tq_janela", (x + math.cos(a) * rt, y + math.sin(a) * rt, zt + 1.05), (0.14, 0.4, 0.7), escuro, 0,
           rot=(0, 0, a))
    coluna("tq_anel", x, y, zt + 1.7, rt + 0.18, 0.22, pedra2, lados, bevel=0)
    esfera("tq_cupula", (x, y, zt + 1.9), rt + 0.08, teto, 14, 8, meia=True)
    zc = zt + 1.9 + rt + 0.08
    coluna("tq_pinaculo", x, y, zc - 0.1, 0.22, 0.4, ouro, 6, bevel=0)
    coluna("tq_pinaculo", x, y, zc + 0.3, 0.16, 1.0, ouro, 6, bevel=0, raio2=0.02)
    seteiras_anel("seteira", x, y, r + 0.02, z0 + h * 0.7, escuro, 3, a0=-math.pi / 4)
    return zc + 1.3


def torre_holofote(x, y, z0, alt, ang, metal, luz, pedra2):
    """Torre de holofote de treliça de aço: quatro pernas inclinadas, travessas em X, plataforma com
    guarda-corpo e holofote apontado para fora (direção ang) e para o alto."""
    b, t = 0.75, 0.42
    for sx in (-1, 1):
        for sy in (-1, 1):
            p0 = (x + sx * b, y + sy * b, z0)
            p1 = (x + sx * t, y + sy * t, z0 + alt)
            mx_, my_, mz_ = [(p0[i] + p1[i]) / 2 for i in range(3)]
            L = math.dist(p0, p1)
            cx("hol_perna", (mx_, my_, mz_), (0.14, 0.14, L), metal, 0,
               rot=(sy * math.atan2(b - t, alt), -sx * math.atan2(b - t, alt), 0))
    for k in range(2):
        f0, f1 = k / 2, (k + 1) / 2
        za, zb = z0 + alt * f0, z0 + alt * f1
        wa, wb = b + (t - b) * f0, b + (t - b) * f1
        wm = (wa + wb) / 2
        L = math.hypot(2 * wm, zb - za)
        ang_x = math.atan2(zb - za, 2 * wm)
        for sy in (-1, 1):
            for r in (ang_x, -ang_x):
                cx("hol_x", (x, y + sy * wm, (za + zb) / 2), (L, 0.07, 0.07), metal, 0, rot=(0, r, 0))
        for sx in (-1, 1):
            for r in (ang_x, -ang_x):
                cx("hol_x", (x + sx * wm, y, (za + zb) / 2), (0.07, L, 0.07), metal, 0, rot=(r, 0, 0))
    zt = z0 + alt
    cx("hol_piso", (x, y, zt + 0.06), (1.5, 1.5, 0.12), metal, 0.02)
    for sx, sy, l, w in ((0, -1, 1.5, 0.06), (0, 1, 1.5, 0.06), (-1, 0, 0.06, 1.5), (1, 0, 0.06, 1.5)):
        cx("hol_guarda", (x + sx * 0.72, y + sy * 0.72, zt + 0.5), (l, w, 0.06), metal, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("hol_pilarete", (x + sx * 0.72, y + sy * 0.72, zt + 0.3), (0.06, 0.06, 0.5), metal, 0)
    # holofote: forquilha, tambor e lente acesa
    coluna("hol_base", x, y, zt + 0.12, 0.22, 0.3, metal, 8, bevel=0)
    e = math.radians(28)
    d = (math.cos(ang) * math.cos(e), math.sin(ang) * math.cos(e), math.sin(e))
    c = (x, y, zt + 0.75)
    rot = (math.pi / 2 - e, 0, ang + math.pi / 2)
    cilindro("hol_tambor", c, 0.42, 0.75, metal, 10, rot=rot, bevel=0, raio2=0.5)
    cilindro("hol_lente", (c[0] + d[0] * 0.4, c[1] + d[1] * 0.4, c[2] + d[2] * 0.4), 0.44, 0.08, luz, 10, rot=rot,
             bevel=0)
    for s_ in (-1, 1):
        cx("hol_forquilha", (x + math.cos(ang + math.pi / 2) * 0.5 * s_, y + math.sin(ang + math.pi / 2) * 0.5 * s_,
                             zt + 0.5), (0.08, 0.08, 0.6), metal, 0)
    return zt + 1.2


def poste_luz(x, y, z0, m, luz, alt=1.9):
    coluna("poste_base", x, y, z0, 0.16, 0.3, m, 6, bevel=0)
    coluna("poste", x, y, z0, 0.06, alt, m, 6, bevel=0)
    esfera("lampiao", (x, y, z0 + alt + 0.15), 0.2, luz, 5, 3)


def canteiro_jardim(x, y, z0, w, d, borda, folha, topi=True):
    """Canteiro francês: borda de pedra, gramado, sebes baixas em volta e topiarias nos cantos."""
    bloco("canteiro_borda", x, y, z0, w, d, 0.22, borda, 0.03)
    bloco("canteiro", x, y, z0 + 0.22, w - 0.3, d - 0.3, 0.06, folha, 0)
    for sy in (-1, 1):
        bloco("sebe", x, y + sy * (d / 2 - 0.45), z0 + 0.22, w - 1.4, 0.4, 0.45, folha, 0)
    for sx in (-1, 1):
        bloco("sebe", x + sx * (w / 2 - 0.45), y, z0 + 0.22, 0.4, d - 1.4, 0.45, folha, 0)
    if topi:
        for sx in (-1, 1):
            for sy in (-1, 1):
                topiaria(x + sx * (w / 2 - 0.45), y + sy * (d / 2 - 0.45), z0 + 0.22, folha, 0.8)
    coluna("canteiro_roda", x, y, z0 + 0.22, 0.7, 0.3, borda, 10, bevel=0)
    esfera("canteiro_flor", (x, y, z0 + 0.6), 0.5, folha, 7, 4)


def mapa_base_4():
    pedra = mat("pedra", "#d4c6a3", 0.9)
    pedra2 = mat("pedra_escura", "#988a6d", 0.9)
    marmore = mat("marmore", "#f2ede1", 0.45)
    ouro = mat("ouro", "#e4b847", 0.3, 0.9)
    teto = mat("telhado", COR_TELHADO, 0.7)
    jardim = mat("jardim", "#5b8c3a", 0.9)
    escuro = mat("escuro", "#2c333d", 0.4, 0.5)
    luz = mat("luz", "#fff1b8", 0.3, emissao=2.5)

    tronco("plataforma", 0, 0, 0, 34.0, 34.0, 32.8, 32.8, 1.2, pedra2, 0.12)
    z0 = 1.2

    # muralha externa baixa com bastiões redondos nos cantos (cada um com uma torre de holofote)
    A2, T2, H2, G2 = 14.6, 1.2, 2.0, 2.8
    muralha(lados_quadrado(A2, G2), z0, H2, T2, pedra, pedra2, pedra2, escuro, ameias=True, passo=1.8, tam=0.5,
            talude=0.8, seteiras=0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx, by = sx * A2, sy * A2
            coluna("bastiao_talude", bx, by, 0, 2.4, 1.6, pedra2, 12, bevel=0.03, raio2=2.15)
            coluna("bastiao", bx, by, 1.6, 2.15, 1.9, pedra, 12, bevel=0.03)
            coluna("bastiao_cinta", bx, by, 3.5, 2.35, 0.3, pedra2, 12, bevel=0.03)
            ameias_anel("bastiao_ameia", bx, by, 2.15, 3.8, pedra, 10, tam=0.55, alt=0.55)
            torre_holofote(bx, by, 3.8, 5.6, math.atan2(sy, sx), escuro, luz, pedra2)
    # portão externo: pilares com bolas douradas e grades de ferro abertas
    for sx in (-1, 1):
        bloco("pilar_portao", sx * (G2 + 0.3), -A2, z0, 1.2, 1.6, 3.2, pedra, 0.05)
        bloco("pilar_topo", sx * (G2 + 0.3), -A2, z0 + 3.2, 1.4, 1.8, 0.3, pedra2, 0.04)
        esfera("pilar_bola", (sx * (G2 + 0.3), -A2, z0 + 3.85), 0.42, ouro, 8, 5)
    porta_aberta(0, -A2 + 0.5, z0, 2 * G2 - 0.4, 2.4, escuro, ouro, -1, abre=math.radians(80))
    porta_aberta(0, -A2 + 0.5, z0, 2 * G2 - 0.4, 2.4, escuro, ouro, 1, abre=math.radians(80))
    rampa("rampa", 0, -17.2, 0, -A2 - 0.7, 4.4, 0.03, z0, pedra2, zb=0)
    for sx in (-1, 1):
        bloco("rampa_mureta", sx * 2.45, -16.2, 0, 0.45, 2.2, 1.1, pedra, 0.03)

    # muralha interna alta com ameias, torres de cúpula nos cantos e portaria monumental
    A, T, H, G = 10.6, 2.0, 5.0, 2.6
    zt = z0 + H
    muralha(lados_quadrado(A, G + 1.0), z0, H, T, pedra, pedra2, pedra2, escuro, ameias=True, passo=1.6, tam=0.75,
            talude=1.4, seteiras=5.0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            torre_cupula(sx * A, sy * A, 0, 2.3, 8.6, pedra, pedra2, marmore, teto, ouro, escuro)
    gy = -A
    for sx in (-1, 1):
        torre_cupula(sx * (G + 1.5), gy - 0.4, 0, 1.8, 8.0, pedra, pedra2, marmore, teto, ouro, escuro, lados=12)
    parede_arco("arco", 0, gy - 0.3, z0, 2 * G + 0.2, 6.4, T + 1.8, 2.8, 2.3, pedra, n=8)
    bloco("arco_cinta", 0, gy - 0.3, z0 + 6.4, 2 * G + 0.6, T + 2.2, 0.35, pedra2, 0.04)
    ameias_lin("ameia", -G, gy - 0.3 - (T + 1.8) / 2 + 0.2, G, gy - 0.3 - (T + 1.8) / 2 + 0.2, z0 + 6.75, pedra,
               tam=0.6, alt=0.7, passo=1.25, prof=0.45)
    fy = gy - 0.3 - (T + 1.8) / 2
    for i in range(9):
        a = math.pi * i / 8
        cx("aduela", (-math.cos(a) * 1.62, fy - 0.08, z0 + 2.3 + math.sin(a) * 1.62), (0.45, 0.18, 0.55), marmore,
           0, rot=(0, a - math.pi / 2, 0))
    cx("aduela_chave", (0, fy - 0.12, z0 + 3.95), (0.6, 0.26, 0.75), ouro, 0.03)
    cx("placa", (0, fy - 0.06, z0 + 5.1), (2.6, 0.12, 0.8), marmore, 0.03)
    porta_aberta(0, gy + 1.4, z0, 2.8, 3.2, ouro, escuro, -1)
    porta_aberta(0, gy + 1.4, z0, 2.8, 3.2, ouro, escuro, 1)
    bloco("corredor", 0, gy - 0.3, z0, 2.8, T + 1.9, 0.07, marmore, 0)

    # anel entre as muralhas: alameda de pedra e jardins com árvores nos lados e no fundo
    bloco("alameda", 0, -12.8, z0, 4.2, 3.6, 0.06, marmore, 0)
    for sx in (-1, 1):
        bloco("gramado", sx * 8.6, -12.8, z0, 9.6, 2.4, 0.08, jardim, 0)
        for k in range(4):
            topiaria(sx * (4.6 + k * 2.6), -12.8, z0 + 0.08, jardim, 0.9)
        bloco("gramado", sx * 12.85, 1.0, z0, 2.2, 22.0, 0.08, jardim, 0)
        for k in range(5):
            arvore(sx * 12.6, -7.8 + k * 4.2, z0, jardim, pedra2, 0.85)
    bloco("gramado", 0, 12.85, z0, 23.0, 2.2, 0.08, jardim, 0)
    for k in range(5):
        arvore(-8.4 + k * 4.2, 12.6, z0, jardim, pedra2, 0.85)
    for sx in (-1, 1):
        poste_luz(sx * 2.0, -13.6, z0, escuro, luz)
        poste_luz(sx * 2.45, -17.1, 1.1, escuro, luz, alt=1.2)

    # pátio de honra: avenida de mármore, chafariz, canteiros franceses e postes de luz
    bloco("avenida", 0, -5.2, z0, 2.8, 9.4, 0.06, marmore, 0)
    cy = -5.3
    coluna("chafariz_borda", 0, cy, z0, 1.9, 0.55, pedra, 16, bevel=0.04)
    coluna("chafariz_agua", 0, cy, z0 + 0.35, 1.65, 0.25, escuro, 16, bevel=0)
    coluna("chafariz_pe", 0, cy, z0, 0.45, 1.8, marmore, 8, bevel=0.02)
    coluna("chafariz_taca", 0, cy, z0 + 1.7, 0.9, 0.3, marmore, 12, bevel=0.02, raio2=1.05)
    esfera("chafariz_topo", (0, cy, z0 + 2.3), 0.35, ouro, 8, 5)
    for sx in (-1, 1):
        canteiro_jardim(sx * 5.2, -6.9, z0, 5.6, 3.2, pedra, jardim)
        canteiro_jardim(sx * 5.2, -2.9, z0, 5.6, 3.2, pedra, jardim, topi=False)
        for v in (-8.0, -4.8, -1.8):
            poste_luz(sx * 1.75, v, z0, escuro, luz)

    # palácio: pódio, bloco central com colunata e frontão, alas com telhado de quatro águas e grande cúpula
    by, bd = 4.8, 7.0
    tronco("podio", 0, by - 0.3, z0, 17.4, 8.8, 17.0, 8.4, 0.7, pedra2, 0.05)
    zp = z0 + 0.7
    bw, bh = 7.4, 6.0
    bloco("palacio", 0, by, zp, bw, bd, bh, marmore, 0.08)
    bloco("palacio_base", 0, by, zp, bw + 0.2, bd + 0.2, 0.6, pedra, 0.04)
    bloco("palacio_cornija", 0, by, zp + bh, bw + 0.5, bd + 0.5, 0.4, pedra, 0.05)
    for sx in (-1, 1):
        cx("palacio_pilastra", (sx * (bw / 2 + 0.02), by - bd / 2 - 0.02, zp + bh / 2), (0.5, 0.5, bh), pedra, 0.03)
    # alas
    ww, wd, wh = 4.6, 5.6, 4.4
    for sx in (-1, 1):
        wx = sx * (bw / 2 + ww / 2 - 0.1)
        bloco("ala", wx, by + 0.3, zp, ww, wd, wh, marmore, 0.07)
        bloco("ala_base", wx, by + 0.3, zp, ww + 0.2, wd + 0.2, 0.5, pedra, 0.04)
        bloco("ala_cornija", wx, by + 0.3, zp + wh, ww + 0.4, wd + 0.4, 0.3, pedra, 0.04)
        telhado4("ala_teto", wx, by + 0.3, zp + wh + 0.3, ww + 0.3, wd + 0.3, 2.0, teto, topo=0.35, beiral=0.15)
        for k in range(2):
            u = wx - 1.1 + k * 2.2
            cx("janela", (u, by + 0.3 - wd / 2 - 0.05, zp + 1.6), (0.8, 0.12, 1.5), escuro, 0)
            cx("janela", (u, by + 0.3 - wd / 2 - 0.05, zp + 3.4), (0.8, 0.12, 1.1), escuro, 0)
            cx("janela_frontao", (u, by + 0.3 - wd / 2 - 0.07, zp + 2.55), (1.0, 0.14, 0.18), pedra, 0)
        for v in (-1.4, 0.0, 1.4):
            cx("janela", (wx + sx * (ww / 2 + 0.04), by + 0.3 + v, zp + 2.2), (0.12, 0.7, 1.5), escuro, 0)
        # lucarna (janelinha de sótão) com telhadinho
        ly = by + 0.3 - wd / 2 + 0.45
        cx("lucarna", (wx, ly, zp + wh + 0.75), (0.9, 0.7, 0.9), marmore, 0.03)
        cx("janela", (wx, ly - 0.36, zp + wh + 0.8), (0.45, 0.06, 0.5), escuro, 0)
        telhado("lucarna_teto", wx, ly, zp + wh + 1.2, 1.0, 0.8, 0.45, teto, beiral=0.05)
        coluna("urna", wx + sx * (ww / 2 - 0.2), by + 0.3 - wd / 2 + 0.2, zp + wh + 0.3, 0.25, 0.6, ouro, 8, bevel=0,
               raio2=0.14)
    # colunata (pórtico) com frontão triangular na frente do bloco central
    pyf = by - bd / 2
    for i in range(6):
        u = -2.75 + i * 1.1
        coluna("coluna", u, pyf - 1.6, zp, 0.24, 4.8, marmore, 10, bevel=0)
        bloco("coluna_base", u, pyf - 1.6, zp, 0.6, 0.6, 0.3, pedra, 0.02)
        bloco("capitel", u, pyf - 1.6, zp + 4.8, 0.62, 0.62, 0.25, pedra, 0.02)
    bloco("portico_piso", 0, pyf - 0.9, zp, 7.0, 2.0, 0.12, pedra, 0.02)
    bloco("entablamento", 0, pyf - 0.9, zp + 5.05, 7.0, 2.1, 0.6, marmore, 0.04)
    telhado("portico_teto", 0, pyf - 0.9, zp + 5.65, 7.0, 2.1, 1.4, teto, beiral=0.15)
    telhado("frontao", 0, pyf - 1.98, zp + 5.7, 6.5, 0.1, 1.25, marmore)
    esfera("frontao_medalhao", (0, pyf - 2.04, zp + 6.15), 0.3, ouro, 8, 5)
    cx("palacio_porta", (0, pyf - 0.05, zp + 1.5), (1.6, 0.14, 2.8), ouro, 0.03)
    for u in (-2.2, 2.2):
        cx("janela", (u, pyf - 0.05, zp + 1.7), (0.8, 0.12, 1.8), escuro, 0)
        cx("janela", (u, pyf - 0.05, zp + 4.1), (0.8, 0.12, 1.2), escuro, 0)
    for i in range(4):
        bloco("escadaria", 0, pyf - 2.2 - i * 0.4, z0, 6.6 - i * 0.2, 0.4, 0.7 - i * 0.17, pedra, 0.02)
    # balaustrada no alto do bloco central
    for sx in (-1, 1):
        for sy in (-1, 1):
            coluna("urna", sx * (bw / 2), by + sy * (bd / 2), zp + bh + 0.4, 0.25, 0.6, ouro, 8, bevel=0, raio2=0.14)
    # grande cúpula dourada: base, tambor com colunata, cúpula, lanterna e pináculo
    dz = zp + bh + 0.4
    bloco("cupula_base", 0, by, dz, 6.4, 6.4, 0.8, pedra, 0.05)
    dz += 0.8
    coluna("tambor", 0, by, dz, 2.6, 2.6, marmore, 16, bevel=0.02)
    for i in range(12):
        a = i / 12 * math.tau
        coluna("tambor_coluna", math.cos(a) * 2.85, by + math.sin(a) * 2.85, dz, 0.16, 2.4, marmore, 6, bevel=0)
        cx("tambor_janela", (math.cos(a + math.pi / 12) * 2.6, by + math.sin(a + math.pi / 12) * 2.6, dz + 1.3),
           (0.14, 0.55, 1.3), escuro, 0, rot=(0, 0, a + math.pi / 12))
    coluna("tambor_cinta", 0, by, dz + 2.4, 3.1, 0.35, pedra, 16, bevel=0.02)
    coluna("tambor_alto", 0, by, dz + 2.75, 2.75, 0.3, marmore, 16, bevel=0)
    esfera("cupula", (0, by, dz + 3.05), 2.75, ouro, 18, 10, meia=True)
    for i in range(8):
        a = i / 8 * math.tau
        # nervuras da cúpula (arcos de pedra clara)
        for k in range(3):
            t0 = (k + 0.5) / 3.5 * math.pi / 2
            rr = 2.78
            cx("nervura", (math.cos(a) * rr * math.cos(t0), by + math.sin(a) * rr * math.cos(t0),
                           dz + 3.05 + rr * math.sin(t0)), (0.12, 0.16, 0.95), marmore, 0,
               rot=(0, -t0, a))
    lz = dz + 3.05 + 2.6
    coluna("lanterna", 0, by, lz, 0.55, 1.1, marmore, 8, bevel=0)
    for i in range(4):
        a = i / 4 * math.tau + math.pi / 4
        cx("lanterna_janela", (math.cos(a) * 0.55, by + math.sin(a) * 0.55, lz + 0.55), (0.12, 0.3, 0.6), escuro, 0,
           rot=(0, 0, a))
    esfera("lanterna_cupula", (0, by, lz + 1.1), 0.62, ouro, 10, 6, meia=True)
    coluna("pinaculo", 0, by, lz + 1.6, 0.14, 1.3, ouro, 6, bevel=0, raio2=0.02)

    # canteiros e árvores atrás das torres do palácio (fundo do pátio interno)
    for sx in (-1, 1):
        topiaria(sx * 8.8, 0.2, z0, jardim, 1.0)
        topiaria(sx * 8.8, -0.9, z0, jardim, 0.8)
    um_segmento()
    return juntar("mapa_base_4")


MODELOS = {"mapa_base_1": mapa_base_1, "mapa_base_2": mapa_base_2, "mapa_base_3": mapa_base_3,
           "mapa_base_4": mapa_base_4}
