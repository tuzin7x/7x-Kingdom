# 7x Kingdom — Quartel-General (QG) por faixa de nível: o jogo procura predio_hq_<faixa> (faixa 1 a 5) e cai
# no predio_hq genérico (qg.py) se não achar. Todos cabem no mesmo lote do predio_hq (cerca de 21 × 17 studs)
# e crescem de um posto de comando de madeira e pedra (faixa 1) até um palácio imperial de cúpula dourada
# (faixa 5). Frente em -Y (ver base.py). Sem bandeiras, textos ou símbolos nacionais (mastros vazios).
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import (aplicar, bloco, caixa, cilindro, coluna, esfera, juntar, mat, telhado, telhado4)  # noqa: E402


# ---------------------------------------------------------------- utilidades deste arquivo
def cx(nome, pos, tam, m, bevel=0.04, rot=(0, 0, 0), seg=1):
    """Caixa com chanfro de um segmento só (detalhes pequenos e repetidos, poupa triângulos)."""
    o = caixa(nome, pos, tam, m, bevel, rot)
    for md in o.modifiers:
        md.segments = seg
    return o


def bx(nome, x, y, z0, sx, sy, sz, m, bevel=0.04, rz=0.0):
    """Como bloco() (apoiado em z0), mas com chanfro de um segmento."""
    return cx(nome, (x, y, z0 + sz / 2), (sx, sy, sz), m, bevel, rot=(0, 0, rz))


def montar(func, x, y, z=0.0, rz=0.0):
    """Roda func() (que monta algo na origem, de frente para -Y) e move/gira tudo o que ela criou."""
    antes = set(bpy.context.scene.objects)
    func()
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, "Z")
    for o in list(bpy.context.scene.objects):
        if o not in antes:
            o.matrix_world = M @ o.matrix_world


def barra(nome, p0, p1, r, m, lados=6):
    """Cilindro fino ligando dois pontos (treliça, cabos, mastros inclinados)."""
    a, b = Vector(p0), Vector(p1)
    d = b - a
    rot = d.to_track_quat("Z", "Y").to_euler()
    return cilindro(nome, tuple((a + b) / 2), r, d.length, m, lados, rot=tuple(rot), bevel=0)


def telhado_placas(nome, x, y, z0, comp, vao, alt, m, m_empena, beiral=0.4, esp=0.22, eixo="x"):
    """Telhado de duas águas com placas grossas (beiral saliente) sobre empenas triangulares em m_empena.
    comp = comprimento ao longo da cumeeira, vao = largura atravessada. eixo='x': cumeeira ao longo de X
    (empenas nas laterais); eixo='y': cumeeira ao longo de Y (empenas na frente e no fundo)."""
    if eixo == "x":
        telhado(nome + "_empena", x, y, z0, vao, comp, alt, m_empena, rz=math.pi / 2)
    else:
        telhado(nome + "_empena", x, y, z0, vao, comp, alt, m_empena)
    half = vao / 2
    a = math.atan2(alt, half)
    L = math.hypot(half, alt) + beiral
    for s in (-1, 1):
        # meio da água, puxado para baixo (beiral) e para fora (espessura)
        u = s * half / 2 + s * math.cos(a) * beiral / 2 + s * math.sin(a) * esp / 2
        w = alt / 2 - math.sin(a) * beiral / 2 + math.cos(a) * esp / 2
        if eixo == "x":
            cx(nome, (x, y + u, z0 + w), (comp + beiral * 1.2, L, esp), m, 0.05, rot=(-s * a, 0, 0))
        else:
            cx(nome, (x + u, y, z0 + w), (L, comp + beiral * 1.2, esp), m, 0.05, rot=(0, s * a, 0))
    t = (comp + beiral * 1.3, 0.4, 0.3) if eixo == "x" else (0.4, comp + beiral * 1.3, 0.3)
    cx(nome + "_cumeeira", (x, y, z0 + alt + esp * 0.7), t, m, 0.06)


def telhado4x(nome, x, y, z0, larg, prof, alt, m, topo=0.3, beiral=0.0):
    """Telhado de quatro águas com a cumeeira ao longo de X (larg em X, prof em Y)."""
    o = telhado4(nome, x, y, z0, prof, larg, alt, m, topo=topo, beiral=beiral)
    o.rotation_euler = (0, 0, math.pi / 2)
    return o


def janela(x, y, z, l, a, vidro, moldura, eixo="x", n=-1, travessa=True, verga=None):
    """Janela com moldura, vidro e peitoril. eixo='x': fachada no plano y (normal n·Y); eixo='y': plano x.
    verga = material de uma verga (lintel) por cima."""
    def p(u, v, w):  # u ao longo da fachada, v para fora, w altura
        return (u, y + n * v, w) if eixo == "x" else (y + n * v, u, w)

    def t(a_, b_, c_):
        return (a_, b_, c_) if eixo == "x" else (b_, a_, c_)
    cx("moldura", p(x, 0.04, z), t(l + 0.24, 0.12, a + 0.24), moldura, 0.03)
    cx("vidro", p(x, 0.08, z), t(l, 0.1, a), vidro, 0)
    cx("peitoril", p(x, 0.12, z - a / 2 - 0.12), t(l + 0.44, 0.24, 0.12), moldura, 0.03)
    if verga is not None:
        cx("verga", p(x, 0.12, z + a / 2 + 0.2), t(l + 0.5, 0.24, 0.22), verga, 0.03)
    if travessa:
        cx("travessa", p(x, 0.13, z), t(0.08, 0.06, a), moldura, 0)
        cx("travessa", p(x, 0.13, z + a * 0.1), t(l, 0.06, 0.08), moldura, 0)


def fileira_janelas(x0, x1, n, y, z, l, a, vidro, moldura, eixo="x", lado=-1, travessa=False, verga=None):
    for i in range(n):
        janela(x0 + (x1 - x0) * (i + 0.5) / n, y, z, l, a, vidro, moldura, eixo, lado, travessa, verga)


def coluna_classica(x, y, z0, alt, r, m_fuste, m_base, lados=12):
    """Coluna com plinto quadrado, fuste afunilado e capitel."""
    cx("plinto", (x, y, z0 + 0.12), (r * 2.9, r * 2.9, 0.24), m_base, 0.03)
    coluna("col_base", x, y, z0 + 0.24, r * 1.25, 0.16, m_base, lados, bevel=0)
    coluna("col_fuste", x, y, z0 + 0.4, r, alt - 0.8, m_fuste, lados, bevel=0, raio2=r * 0.86)
    coluna("col_colar", x, y, z0 + alt - 0.4, r * 1.05, 0.12, m_base, lados, bevel=0, raio2=r * 1.3)
    cx("abaco", (x, y, z0 + alt - 0.14), (r * 2.8, r * 2.8, 0.28), m_base, 0.03)


def balaustrada(x0, y0, x1, y1, z0, m, m2=None, alt=0.75, passo=0.42):
    """Balaustrada: corrimão, rodapé e balaústres; pilares nas pontas."""
    m2 = m2 or m
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    rz = math.atan2(dy, dx)
    cm = ((x0 + x1) / 2, (y0 + y1) / 2)
    cx("rodape", (cm[0], cm[1], z0 + 0.08), (L, 0.36, 0.16), m2, 0.03, rot=(0, 0, rz))
    cx("corrimao", (cm[0], cm[1], z0 + alt - 0.08), (L + 0.1, 0.4, 0.16), m2, 0.03, rot=(0, 0, rz))
    n = max(2, int(L / passo))
    for i in range(n):
        f = (i + 0.5) / n
        coluna("balaustre", x0 + dx * f, y0 + dy * f, z0 + 0.16, 0.09, alt - 0.32, m, 6, bevel=0, raio2=0.06)
    for px, py in ((x0, y0), (x1, y1)):
        bx("pilarete", px, py, z0, 0.42, 0.42, alt + 0.1, m2, 0.03)


def poste_luz(x, y, z0, metal, lanterna, topo, alt=3.0):
    """Poste de rua com lanterna."""
    coluna("poste_base", x, y, z0, 0.18, 0.4, metal, 8, bevel=0.02)
    coluna("poste", x, y, z0 + 0.4, 0.07, alt - 0.4, metal, 6, bevel=0)
    cx("lanterna", (x, y, z0 + alt + 0.25), (0.36, 0.36, 0.5), lanterna, 0.02)
    cilindro("lanterna_teto", (x, y, z0 + alt + 0.62), 0.32, 0.25, topo, 4, rot=(0, 0, math.pi / 4), bevel=0, raio2=0.03)


def sacos(x0, y0, x1, y1, z0, m, camadas=2, comp=0.85):
    """Fileira de sacos de areia de (x0,y0) a (x1,y1), em camadas desencontradas."""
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
    """Anel de sacos de areia em volta de (x, y); abertura = ângulo (rad) da passagem."""
    n = max(6, round(math.tau * raio / comp))
    for c in range(camadas):
        for i in range(n):
            a = (i + 0.5 * (c % 2)) / n * math.tau
            if abertura is not None and abs((a - abertura + math.pi) % math.tau - math.pi) < 0.5:
                continue
            cx("saco", (x + math.cos(a) * raio, y + math.sin(a) * raio, z0 + 0.17 + c * 0.3),
               (comp * 1.02, 0.5, 0.34), m, 0.12, rot=(0, 0, a + math.pi / 2))


def caixote(x, y, z0, s, m, faixa, rz=0.0):
    cx("caixote", (x, y, z0 + s * 0.3), (s, s * 0.6, s * 0.6), m, 0.05, rot=(0, 0, rz))
    cx("tampa", (x, y, z0 + s * 0.62), (s * 1.04, s * 0.64, s * 0.06), faixa, 0.02, rot=(0, 0, rz))


def tambor(x, y, z0, m, faixa):
    coluna("tambor", x, y, z0, 0.32, 0.95, m, 10, bevel=0.02)
    coluna("aro", x, y, z0 + 0.3, 0.335, 0.06, faixa, 10, bevel=0)
    coluna("aro", x, y, z0 + 0.65, 0.335, 0.06, faixa, 10, bevel=0)


def mastro_trelica(x, y, z0, alt, m, r=0.28, passo=0.9):
    """Mastro de rádio em treliça triangular (três montantes e diagonais em zigue-zague)."""
    pts = [(x + math.cos(a) * r, y + math.sin(a) * r) for a in (math.pi / 2, math.pi / 2 + math.tau / 3,
                                                               math.pi / 2 + 2 * math.tau / 3)]
    for px, py in pts:
        barra("montante", (px, py, z0), (px, py, z0 + alt), 0.05, m, 5)
    n = int(alt / passo)
    for i in range(n):
        za, zb = z0 + i * passo, z0 + (i + 1) * passo
        for k in range(3):
            pa, pb = pts[k], pts[(k + 1) % 3]
            barra("diagonal", (pa[0], pa[1], za), (pb[0], pb[1], zb), 0.025, m, 4)
    coluna("mastro_ponta", x, y, z0 + alt, 0.06, 1.6, m, 6, bevel=0)
    esfera("mastro_bola", (x, y, z0 + alt + 1.65), 0.12, m, 8, 5)


def jipe(verde, escuro, vidro, s=1.0):
    """Jipe na origem, de frente para -Y."""
    cx("chassi", (0, 0, 0.6 * s), (1.5 * s, 3.0 * s, 0.5 * s), verde, 0.1, seg=2)
    cx("capo", (0, -0.85 * s, 0.92 * s), (1.4 * s, 1.2 * s, 0.22 * s), verde, 0.08)
    cx("grade", (0, -1.52 * s, 0.75 * s), (1.2 * s, 0.08 * s, 0.4 * s), escuro, 0.02)
    cx("para_brisa", (0, -0.2 * s, 1.25 * s), (1.4 * s, 0.07 * s, 0.6 * s), vidro, 0.02, rot=(math.radians(-10), 0, 0))
    cx("banco", (0, 0.55 * s, 0.98 * s), (1.2 * s, 0.5 * s, 0.32 * s), escuro, 0.05)
    cx("estepe_sup", (0, 1.53 * s, 0.85 * s), (0.4 * s, 0.1 * s, 0.4 * s), verde, 0.02)
    cilindro("estepe", (0, 1.62 * s, 0.95 * s), 0.36 * s, 0.22 * s, escuro, 12, rot=(math.pi / 2, 0, 0))
    for sx in (-1, 1):
        for sy in (-1, 1):
            cilindro("pneu", (sx * 0.78 * s, sy * 0.95 * s, 0.38 * s), 0.38 * s, 0.28 * s, escuro, 12,
                     rot=(0, math.pi / 2, 0), bevel=0.05)
        cilindro("farol", (sx * 0.45 * s, -1.56 * s, 0.98 * s), 0.1 * s, 0.06 * s, vidro, 8, rot=(math.pi / 2, 0, 0), bevel=0)
    coluna("antena", 0.6 * s, 1.3 * s, 0.85 * s, 0.025 * s, 1.6 * s, escuro, 5, bevel=0)


def guarda(farda, pele, arma):
    """Sentinela simples (bonequinho) na origem, de frente para -Y, com fuzil ao ombro."""
    for sx in (-1, 1):
        cx("perna", (sx * 0.14, 0, 0.42), (0.22, 0.26, 0.84), farda, 0.03)
        cx("bota", (sx * 0.14, -0.04, 0.08), (0.24, 0.34, 0.16), arma, 0.03)
        cx("braco", (sx * 0.42, 0, 1.2), (0.18, 0.22, 0.66), farda, 0.03)
    cx("tronco", (0, 0, 1.22), (0.66, 0.38, 0.78), farda, 0.05)
    cx("cinto", (0, 0, 0.9), (0.68, 0.4, 0.1), arma, 0.02)
    esfera("cabeca", (0, 0, 1.82), 0.2, pele, 8, 6)
    esfera("capacete", (0, 0, 1.86), 0.25, farda, 10, 6, meia=True)
    coluna("aba", 0, 0, 1.84, 0.3, 0.05, farda, 10, bevel=0)
    cx("fuzil", (0.42, -0.16, 1.45), (0.07, 0.09, 1.15), arma, 0.0, rot=(math.radians(8), 0, 0))


def fonte(x, y, z0, pedra, marmore, agua, ouro, r=1.5):
    """Chafariz: bacia octogonal, coluna central com taça e jatos d'água."""
    coluna("bacia", x, y, z0, r, 0.6, pedra, 12, bevel=0.04)
    coluna("bacia_borda", x, y, z0 + 0.6, r + 0.08, 0.12, marmore, 12, bevel=0.02)
    coluna("agua", x, y, z0 + 0.5, r - 0.12, 0.12, agua, 12, bevel=0)
    coluna("fonte_pe", x, y, z0 + 0.5, 0.26, 0.8, marmore, 10, bevel=0, raio2=0.2)
    coluna("taca", x, y, z0 + 1.2, 0.25, 0.4, marmore, 12, bevel=0, raio2=0.8)
    coluna("taca_agua", x, y, z0 + 1.55, 0.72, 0.08, agua, 12, bevel=0)
    coluna("jato", x, y, z0 + 1.6, 0.13, 1.1, agua, 8, bevel=0, raio2=0.03)
    esfera("fonte_bola", (x, y, z0 + 1.7), 0.17, ouro, 8, 5)
    for i in range(4):
        a = i / 4 * math.tau + math.pi / 4
        c, s_ = math.cos(a), math.sin(a)
        p0 = (x + c * 0.7, y + s_ * 0.7, z0 + 1.6)
        p1 = (x + c * 0.98, y + s_ * 0.98, z0 + 1.42)
        p2 = (x + c * 1.12, y + s_ * 1.12, z0 + 0.6)
        barra("queda", p0, p1, 0.08, agua, 6)
        barra("queda", p1, p2, 0.08, agua, 6)


def pedestal(x, y, z0, m, m2, alt=1.8):
    """Pedestal de estátua (vazio)."""
    bx("pedestal_base", x, y, z0, 1.3, 1.3, 0.35, m2, 0.04)
    bx("pedestal", x, y, z0 + 0.35, 0.95, 0.95, alt - 0.7, m, 0.04)
    bx("pedestal_topo", x, y, z0 + alt - 0.35, 1.2, 1.2, 0.35, m2, 0.04)


def arvore(x, y, z0, tronco, folha, s=1.0):
    coluna("tronco", x, y, z0, 0.14 * s, 1.2 * s, tronco, 6, bevel=0)
    esfera("copa", (x, y, z0 + 1.7 * s), 0.85 * s, folha, 10, 6)
    esfera("copa", (x + 0.35 * s, y - 0.2 * s, z0 + 2.25 * s), 0.55 * s, folha, 8, 5)


# ---------------------------------------------------------------- faixa 1: posto de comando de campanha
def predio_hq_1():
    terra = mat("terra", "#9a7b52", 1.0)
    pedra = mat("pedra_escura", "#b8ab8c", 0.9)
    madeira = mat("madeira_clara", "#a7774a", 0.8)
    madeira2 = mat("madeira", "#5a3a22", 0.8)
    ardosia = mat("ardosia", "#3f5a78", 0.7)
    saco = mat("saco", "#c9b583", 1.0)
    vidro = mat("vidro", "#2a3a4a", 0.25, 0.3)
    metal = mat("metal", "#4a4a44", 0.45, 0.6)

    # chão de terra batida do lote
    bloco("chao", 0, 0.2, 0, 20.4, 15.6, 0.3, terra, 0.15)
    g = 0.3
    # alicerce de pedra e casarão de dois andares (térreo de pedra, sobrado de madeira)
    bloco("alicerce", 0, 1.8, g, 9.8, 6.8, 0.5, pedra, 0.08)
    z0 = g + 0.5
    bloco("terreo", 0, 1.8, z0, 9, 6, 2.6, pedra, 0.06)
    bx("viga", 0, 1.8, z0 + 2.6, 9.6, 6.6, 0.3, madeira2, 0.04)
    bloco("sobrado", 0, 1.8, z0 + 2.9, 9.4, 6.4, 2.4, madeira, 0.05)
    # pedras salientes nos cantos do térreo
    for sx in (-1, 1):
        for sy in (-1, 1):
            for k in range(3):
                bx("cunhal", sx * (4.45 - (k % 2) * 0.12), 1.8 + sy * 2.95, z0 + 0.1 + k * 0.82,
                   0.55 + (k % 2) * 0.3, 0.55, 0.7, pedra, 0.06)
    # enxaimel: esteios escuros no sobrado
    for x in (-4.6, -1.6, 1.6, 4.6):
        cx("esteio", (x, -1.45, z0 + 4.1), (0.28, 0.14, 2.4), madeira2, 0.03)
    cx("frechal", (0, -1.45, z0 + 5.15), (9.5, 0.14, 0.25), madeira2, 0.03)
    for sx in (-1, 1):
        for yy in (-1.3, 1.8, 4.9):
            cx("esteio", (sx * 4.75, yy, z0 + 4.1), (0.14, 0.28, 2.4), madeira2, 0.03)
        for y0_, y1_ in ((-1.3, 1.8), (1.8, 4.9)):
            barra("mao_francesa", (sx * 4.77, y0_, z0 + 3.0), (sx * 4.77, y1_, z0 + 5.1), 0.08, madeira2, 4)
    # porta, janelas
    cx("batente", (0, -1.22, z0 + 1.25), (1.7, 0.12, 2.5), madeira, 0.03)
    cx("porta", (0, -1.3, z0 + 1.15), (1.3, 0.12, 2.3), madeira2, 0.03)
    for x in (-2.9, 2.9):
        janela(x, -1.2, z0 + 1.4, 1.1, 1.1, vidro, madeira2)
    for x in (-3.1, 0, 3.1):
        janela(x, -1.4, z0 + 4.15, 0.9, 1.0, vidro, madeira2)
    for sx in (-1, 1):
        janela(0.2, sx * 4.5, z0 + 1.4, 1.0, 1.0, vidro, madeira2, eixo="y", n=sx)
        janela(3.35, sx * 4.7, z0 + 4.1, 0.9, 0.9, vidro, madeira2, eixo="y", n=sx)
    # telhado de ardósia com empenas de madeira e janelinha no oitão
    telhado_placas("telhado", 0, 1.8, z0 + 5.3, 9.4, 6.4, 2.5, ardosia, madeira, beiral=0.45)
    for sx in (-1, 1):
        janela(1.8, sx * 4.7, z0 + 6.1, 0.6, 0.6, vidro, madeira2, eixo="y", n=sx, travessa=False)
    bloco("chamine", 3.0, 3.4, z0 + 4.5, 0.9, 0.9, 4.6, pedra, 0.05)
    bx("chamine_topo", 3.0, 3.4, z0 + 9.1, 1.1, 1.1, 0.25, pedra, 0.04)

    # varanda de madeira na frente
    bloco("varanda", 0, -2.6, g, 7.2, 2.6, 0.5, madeira2, 0.05)
    bx("degrau", 0, -4.2, g, 2.4, 0.6, 0.25, madeira2, 0.04)
    for x in (-3.3, -1.1, 1.1, 3.3):
        bx("pilar", x, -3.65, z0, 0.26, 0.26, 2.5, madeira, 0.04)
    for x0_, x1_ in ((-3.3, -1.1), (1.1, 3.3)):
        cx("guarda_corpo", ((x0_ + x1_) / 2, -3.65, z0 + 0.85), (x1_ - x0_, 0.12, 0.12), madeira, 0.02)
        for k in range(4):
            cx("ripa", (x0_ + (x1_ - x0_) * (k + 0.5) / 4, -3.65, z0 + 0.45), (0.1, 0.08, 0.8), madeira, 0)
    for sx in (-1, 1):
        cx("guarda_corpo", (sx * 3.45, -2.5, z0 + 0.85), (0.12, 2.3, 0.12), madeira, 0.02)
    cx("viga_varanda", (0, -3.65, z0 + 2.55), (7.4, 0.28, 0.3), madeira2, 0.03)
    inc = math.atan2(0.55, 2.8)
    cx("telhado_varanda", (0, -2.65, z0 + 2.95), (7.9, 3.0, 0.18), ardosia, 0.04, rot=(inc, 0, 0))
    # bancada e caixotes na varanda
    caixote(-2.4, -2.2, z0, 0.8, madeira, madeira2)
    tambor(2.5, -2.3, z0, metal, madeira2)

    # barraco do rádio e mastro de treliça (esquerda, atrás)
    bloco("barraco", -7.6, 2.6, g, 3.2, 3.0, 2.3, madeira, 0.05)
    cx("telhado_barraco", (-7.6, 2.6, g + 2.55), (3.7, 3.5, 0.18), ardosia, 0.04, rot=(math.radians(-9), 0, 0))
    cx("porta_barraco", (-7.6, 1.07, g + 0.95), (0.9, 0.1, 1.8), madeira2, 0.02)
    janela(2.6, -9.2, g + 1.4, 0.7, 0.6, vidro, madeira2, eixo="y", n=-1, travessa=False)
    bx("base_mastro", -7.6, 5.6, g, 1.0, 1.0, 0.4, pedra, 0.04)
    mastro_trelica(-7.6, 5.6, g + 0.4, 9.2, metal)
    topo = (-7.6, 5.6, g + 8.4)
    for ax, ay in ((-9.9, 7.6), (-4.4, 7.4), (-10.0, 2.6)):
        barra("estai", topo, (ax, ay, g), 0.025, metal, 4)
        bx("ancora", ax, ay, g, 0.3, 0.3, 0.15, pedra, 0.02)
    barra("antena_fio", (-7.6, 5.6, g + 9.0), (-4.6, 1.8, z0 + 7.9), 0.03, metal, 4)
    cx("dipolo", (-7.6, 5.6, g + 9.0), (2.4, 0.08, 0.08), metal, 0)
    # lenha empilhada ao lado do barraco
    for k, (dy, dz) in enumerate(((0, 0), (0.45, 0), (0.22, 0.38))):
        cilindro("tora", (-9.5, 0.6 + dy, g + 0.22 + dz), 0.22, 1.6, madeira2, 7, rot=(0, math.pi / 2, 0), bevel=0)

    # barraca de lona (dormitório) com estacas
    def barraca():
        telhado("lona", 0, 0, 0, 2.6, 3.2, 1.9, saco, beiral=0.0)
        cx("porta_lona", (0, -1.62, 0.65), (0.8, 0.06, 1.3), madeira2, 0)
        coluna("vara", 0, -1.7, 0, 0.05, 2.1, madeira2, 5, bevel=0)
        for sx in (-1, 1):
            for sy in (-1, 1):
                barra("corda", (sx * 1.3, sy * 1.6, 0.1), (sx * 1.9, sy * 2.0, 0.0), 0.02, madeira2, 3)
    montar(barraca, -7.4, -1.7, g, math.radians(-90))

    # galpão aberto (direita) com caixotes e tambores
    for x in (5.9, 9.1):
        for y in (1.0, 5.4):
            bx("pilar", x, y, g, 0.26, 0.26, 2.6 if y < 3 else 3.0, madeira2, 0.03)
    cx("telhado_galpao", (7.5, 3.2, g + 3.0), (3.9, 5.2, 0.18), ardosia, 0.04, rot=(math.radians(5), 0, 0))
    caixote(6.6, 4.4, g, 1.0, madeira, madeira2)
    caixote(6.6, 4.4, g + 0.62, 0.9, madeira, madeira2, rz=0.2)
    caixote(8.2, 4.6, g, 1.0, madeira, madeira2, rz=-0.1)
    tambor(8.4, 2.0, g, metal, madeira2)
    tambor(7.6, 1.7, g, metal, madeira2)
    caixote(4.9, -2.9, g, 0.9, madeira, madeira2, rz=0.3)
    caixote(5.0, -1.9, g, 0.8, madeira, madeira2, rz=-0.2)

    # ninho de metralhadora com sacos de areia (frente, esquerda)
    anel_sacos(-6.6, -4.9, 1.45, g, saco, camadas=2, abertura=math.pi / 2)
    barra("mg_cano", (-6.6, -4.6, g + 0.85), (-6.6, -5.9, g + 0.95), 0.06, metal, 6)
    cx("mg_corpo", (-6.6, -4.4, g + 0.85), (0.22, 0.6, 0.24), metal, 0.02)
    for a in (0.3, math.pi - 0.3, -math.pi / 2):
        barra("tripe", (-6.6, -4.6, g + 0.8), (-6.6 + math.cos(a) * 0.6, -4.6 + math.sin(a) * 0.6, g), 0.035, metal, 4)
    # mureta de sacos de areia (frente, direita)
    sacos(3.8, -6.2, 8.4, -6.2, g, saco, camadas=2)
    sacos(8.4, -6.2, 8.4, -4.0, g, saco, camadas=2)
    caixote(6.0, -5.2, g, 0.9, madeira, madeira2)
    # caminho de pedras até a varanda
    for k, (x, y) in enumerate(((0.2, -5.1), (-0.3, -5.9), (0.25, -6.7), (-0.15, -7.4))):
        bx("lajota", x, y, g, 1.0, 0.65, 0.06, pedra, 0.03, rz=0.2 * (k % 2) - 0.1)
    # cerca de madeira no fundo e nas laterais
    for x in range(-10, 11, 2):
        bx("mourao", x * 0.99, 7.7, g, 0.18, 0.18, 1.2, madeira2, 0.02)
    cx("tabua_cerca", (0, 7.7, g + 0.95), (19.8, 0.1, 0.16), madeira, 0)
    cx("tabua_cerca", (0, 7.7, g + 0.5), (19.8, 0.1, 0.16), madeira, 0)
    for sx in (-1, 1):
        for y in (-1.3, 0.7, 2.7, 4.7, 6.7):
            bx("mourao", sx * 9.9, y, g, 0.18, 0.18, 1.2, madeira2, 0.02)
        cx("tabua_cerca", (sx * 9.9, 3.2, g + 0.95), (0.1, 9.0, 0.16), madeira, 0)
        cx("tabua_cerca", (sx * 9.9, 3.2, g + 0.5), (0.1, 9.0, 0.16), madeira, 0)

    return juntar("predio_hq_1")


# ---------------------------------------------------------------- faixa 2: prefeitura de tijolos com relógio
def predio_hq_2():
    tijolo = mat("tijolo", "#a8553a", 0.85)
    pedra = mat("pedra", "#e6dcc4", 0.85)
    ardosia = mat("ardosia", "#3f5a78", 0.7)
    madeira = mat("madeira", "#5a3a22", 0.8)
    vidro = mat("vidro", "#2a3a4a", 0.25, 0.3)
    ouro = mat("ouro", "#e2b84a", 0.3, 0.9)
    metal = mat("metal", "#3a3a38", 0.45, 0.6)
    grama = mat("grama", "#5f8f3a", 0.95)

    # calçada de pedra do lote e canteiros de grama
    bloco("calcada", 0, 0.2, 0, 20.8, 15.8, 0.5, pedra, 0.12)
    g = 0.5
    bx("gramado", 8.4, 0.6, g, 3.6, 13.2, 0.08, grama, 0.03)
    bx("gramado", -6.4, -4.4, g, 6.2, 4.4, 0.08, grama, 0.03)

    # bloco principal (dois andares) sobre embasamento
    MX, MY = 1.4, 2.0
    bloco("embasamento", MX, MY, g, 10.4, 7.9, 0.6, pedra, 0.06)
    z0 = g + 0.6
    bloco("corpo", MX, MY, z0, 10, 7.5, 7.0, tijolo, 0.06)
    bx("cinta", MX, MY, z0 + 3.3, 10.2, 7.7, 0.25, pedra, 0.03)
    bx("cornija", MX, MY, z0 + 7.0, 10.6, 8.1, 0.4, pedra, 0.05)
    # cunhais de pedra nos cantos
    for sx in (-1, 1):
        for sy in (-1, 1):
            for k in range(8):
                w = 0.5 + (k % 2) * 0.25
                bx("cunhal", MX + sx * (5.0 - w / 2 + 0.06), MY + sy * 3.78, z0 + k * 0.87 + 0.05, w, 0.18, 0.72, pedra, 0.03)
    # telhado mansarda com duas águas-furtadas na frente
    telhado4x("telhado", MX, MY, z0 + 7.4, 10.4, 7.9, 1.8, ardosia, topo=0.55)
    for sx in (-1, 1):
        dx_ = MX + sx * 3.2
        bx("agua_furtada", dx_, -1.25, z0 + 7.3, 1.2, 1.2, 1.4, pedra, 0.03)
        cx("vidro_af", (dx_, -1.87, z0 + 8.0), (0.7, 0.06, 0.8), vidro, 0)
        telhado("telhadinho", dx_, -1.25, z0 + 8.7, 1.4, 1.4, 0.7, ardosia)
    # avant-corpo central com frontão
    bloco("avant", MX, -2.15, z0, 4.2, 0.9, 7.0, tijolo, 0.05)
    bx("avant_cornija", MX, -2.1, z0 + 7.0, 4.7, 1.3, 0.4, pedra, 0.04)
    telhado("frontao", MX, -2.1, z0 + 7.4, 4.7, 1.3, 1.5, pedra)
    cilindro("oculo", (MX, -2.78, z0 + 7.95), 0.42, 0.1, vidro, 14, rot=(math.pi / 2, 0, 0), bevel=0)
    cilindro("oculo_aro", (MX, -2.76, z0 + 7.95), 0.54, 0.08, ouro, 14, rot=(math.pi / 2, 0, 0), bevel=0)
    # porta em arco com moldura de pedra
    cx("moldura_porta", (MX, -2.62, z0 + 1.35), (2.2, 0.14, 2.7), pedra, 0.03)
    cx("porta", (MX, -2.7, z0 + 1.25), (1.6, 0.12, 2.5), madeira, 0.03)
    cilindro("arco_porta", (MX, -2.66, z0 + 2.7), 1.1, 0.16, pedra, 14, rot=(math.pi / 2, 0, 0), bevel=0)
    cilindro("bandeira_porta", (MX, -2.72, z0 + 2.7), 0.8, 0.12, vidro, 14, rot=(math.pi / 2, 0, 0), bevel=0)
    cx("marquise", (MX, -3.0, z0 + 3.0), (2.6, 0.9, 0.18), pedra, 0.04)
    janela(MX, -2.6, z0 + 5.0, 1.0, 1.6, vidro, pedra, travessa=True, verga=pedra)
    # janelas do bloco principal
    for x in (MX - 3.9, MX - 2.7, MX + 2.7, MX + 3.9):
        janela(x, -1.75, z0 + 1.7, 0.75, 1.5, vidro, pedra, verga=pedra)
        janela(x, -1.75, z0 + 5.0, 0.75, 1.5, vidro, pedra, verga=pedra)
    for y in (MY - 1.6, MY + 1.6):
        janela(y, MX + 5.0, z0 + 1.7, 0.75, 1.5, vidro, pedra, eixo="y", n=1, verga=pedra)
        janela(y, MX + 5.0, z0 + 5.0, 0.75, 1.5, vidro, pedra, eixo="y", n=1, verga=pedra)
    # escadaria da frente
    for i in range(3):
        bx("degrau", MX, -3.0 - i * 0.45, g, 3.6 + i * 0.5, 0.9 + i * 0.0, 0.6 - i * 0.2, pedra, 0.03)

    # torre do relógio
    TY = 2.8
    bloco("torre", MX, TY, z0 + 6.0, 3.0, 3.0, 5.4, tijolo, 0.05)
    bx("torre_cinta", MX, TY, z0 + 11.4, 3.4, 3.4, 0.35, pedra, 0.04)
    tz = z0 + 10.2
    for sy in (-1, 1):
        cilindro("mostrador", (MX, TY + sy * 1.52, tz), 0.9, 0.1, pedra, 20, rot=(math.pi / 2, 0, 0), bevel=0)
        cilindro("aro", (MX, TY + sy * 1.5, tz), 1.02, 0.08, ouro, 20, rot=(math.pi / 2, 0, 0), bevel=0)
        cx("ponteiro", (MX + 0.15, TY + sy * 1.6, tz + 0.22), (0.1, 0.04, 0.6), madeira, 0, rot=(0, math.radians(-35), 0))
        cx("ponteiro", (MX - 0.2, TY + sy * 1.6, tz), (0.45, 0.04, 0.08), madeira, 0)
    for sx in (-1, 1):
        cilindro("mostrador", (MX + sx * 1.52, TY, tz), 0.9, 0.1, pedra, 20, rot=(0, math.pi / 2, 0), bevel=0)
        cilindro("aro", (MX + sx * 1.5, TY, tz), 1.02, 0.08, ouro, 20, rot=(0, math.pi / 2, 0), bevel=0)
    # campanário aberto com sino
    bz = z0 + 11.75
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx("pilar_sino", MX + sx * 1.25, TY + sy * 1.25, bz, 0.5, 0.5, 1.5, pedra, 0.04)
    coluna("sino", MX, TY, bz + 0.35, 0.45, 0.8, ouro, 12, bevel=0.02, raio2=0.25)
    bx("torre_laje", MX, TY, bz + 1.5, 3.4, 3.4, 0.3, pedra, 0.04)
    cilindro("torre_teto", (MX, TY, bz + 1.8 + 1.1), 2.35, 2.2, ardosia, 4, rot=(0, 0, math.pi / 4), bevel=0.02, raio2=0.05)
    esfera("torre_bola", (MX, TY, bz + 4.05), 0.2, ouro, 10, 6)
    coluna("torre_ponta", MX, TY, bz + 4.1, 0.05, 0.8, ouro, 6, bevel=0)

    # ala lateral (esquerda), mais baixa
    WX, WY = -6.4, 3.2
    bloco("ala_base", WX, WY, g, 6.3, 6.3, 0.4, pedra, 0.05)
    bloco("ala", WX, WY, g + 0.4, 6.0, 6.0, 5.0, tijolo, 0.06)
    bx("ala_cinta", WX, WY, g + 2.85, 6.2, 6.2, 0.22, pedra, 0.03)
    bx("ala_cornija", WX, WY, g + 5.4, 6.5, 6.5, 0.35, pedra, 0.04)
    telhado4("ala_telhado", WX, WY, g + 5.75, 6.5, 6.5, 1.9, ardosia, topo=0.2)
    fileira_janelas(WX - 2.6, WX + 2.6, 3, WY - 3.0, g + 1.75, 0.75, 1.3, vidro, pedra, verga=pedra)
    fileira_janelas(WX - 2.6, WX + 2.6, 3, WY - 3.0, g + 4.2, 0.75, 1.2, vidro, pedra, verga=pedra)
    for yy in (WY - 1.4, WY + 1.4):
        janela(yy, WX - 3.0, g + 1.75, 0.75, 1.3, vidro, pedra, eixo="y", n=-1, verga=pedra)
        janela(yy, WX - 3.0, g + 4.2, 0.75, 1.2, vidro, pedra, eixo="y", n=-1, verga=pedra)
    bloco("chamine", WX + 1.4, WY + 1.6, g + 5.5, 0.8, 0.8, 2.8, tijolo, 0.04)
    bx("chamine_topo", WX + 1.4, WY + 1.6, g + 8.3, 1.0, 1.0, 0.2, pedra, 0.03)

    # postes de luz, mastro (vazio), bancos e árvores
    for x, y in ((MX - 2.8, -4.4), (MX + 2.8, -4.4), (-9.4, -6.6), (6.4, -6.6)):
        poste_luz(x, y, g, metal, vidro, metal, 3.0)
    bx("mastro_base", 8.4, -4.6, g, 1.1, 1.1, 0.4, pedra, 0.04)
    bx("mastro_base", 8.4, -4.6, g + 0.4, 0.75, 0.75, 0.3, pedra, 0.04)
    coluna("mastro", 8.4, -4.6, g + 0.7, 0.08, 8.5, metal, 8, bevel=0)
    esfera("mastro_bola", (8.4, -4.6, g + 9.25), 0.16, ouro, 10, 6)
    for x, y, rz in ((-6.4, -5.8, 0.0), (8.4, -0.8, math.pi / 2)):
        def banco():
            cx("banco_assento", (0, 0, 0.45), (1.6, 0.5, 0.1), madeira, 0.02)
            cx("banco_encosto", (0, 0.22, 0.75), (1.6, 0.08, 0.4), madeira, 0.02)
            for sx in (-1, 1):
                cx("banco_pe", (sx * 0.65, 0, 0.22), (0.1, 0.5, 0.44), metal, 0)
        montar(banco, x, y, g + 0.08, rz)
    arvore(8.4, 3.6, g + 0.08, madeira, grama, 1.1)
    arvore(8.6, 6.0, g + 0.08, madeira, grama, 0.95)
    arvore(-8.6, -3.4, g + 0.08, madeira, grama, 0.9)
    # sebes em volta dos gramados
    bx("sebe", 8.4, -5.9, g, 3.4, 0.5, 0.6, grama, 0.12)
    bx("sebe", -4.1, -4.4, g, 0.5, 4.0, 0.6, grama, 0.12)

    return juntar("predio_hq_2")


# ---------------------------------------------------------------- faixa 3: quartel-general de pedra
def predio_hq_3():
    pedra = mat("pedra", "#e6dcc4", 0.85)
    pedra2 = mat("pedra_escura", "#b8ab8c", 0.9)
    marmore = mat("marmore", "#f4efe2", 0.45)
    ardosia = mat("ardosia", "#3f5a78", 0.7)
    vidro = mat("vidro", "#2a3a4a", 0.25, 0.3)
    ouro = mat("ouro", "#e2b84a", 0.3, 0.9)
    verde = mat("verde", "#5d6b3a", 0.8)
    metal = mat("metal", "#3a3a38", 0.45, 0.6)

    bloco("patio", 0, 0.2, 0, 21, 16, 0.6, pedra2, 0.12)
    g = 0.6
    bloco("terraco", 0, 1.6, g, 19, 11.6, 0.5, pedra, 0.08)
    z0 = g + 0.5
    # escada do terraço
    for i in range(2):
        bx("degrau", 0, -4.55 - i * 0.4, g, 6.4 + i * 0.4, 0.8, 0.5 - i * 0.25, marmore, 0.03)

    # bloco central
    bloco("corpo", 0, 2.0, z0, 9, 7, 6.2, pedra, 0.06)
    bx("embasamento", 0, 2.0, z0, 9.2, 7.2, 0.5, pedra2, 0.04)
    bx("cinta", 0, 2.0, z0 + 3.1, 9.15, 7.15, 0.22, pedra2, 0.03)
    bx("cornija", 0, 2.0, z0 + 6.2, 9.7, 7.7, 0.45, pedra2, 0.05)
    telhado4x("telhado", 0, 2.0, z0 + 6.65, 9.7, 7.7, 1.6, ardosia, topo=0.2)
    fileira_janelas(-4.0, 4.0, 5, -1.5, z0 + 1.7, 0.7, 1.4, vidro, pedra2, verga=pedra2)
    fileira_janelas(-4.0, 4.0, 5, -1.5, z0 + 4.6, 0.7, 1.3, vidro, pedra2, verga=pedra2)
    # pórtico de 4 colunas com frontão
    bx("piso_portico", 0, -2.45, z0, 8.2, 2.1, 0.22, marmore, 0.03)
    for x in (-3.3, -1.1, 1.1, 3.3):
        coluna_classica(x, -2.75, z0 + 0.22, 4.4, 0.32, marmore, pedra2)
    bx("arquitrave", 0, -2.45, z0 + 4.62, 8.0, 1.9, 0.55, pedra, 0.04)
    bx("friso", 0, -2.45, z0 + 5.17, 8.3, 2.05, 0.2, pedra2, 0.03)
    telhado("frontao", 0, -2.45, z0 + 5.37, 8.3, 2.05, 1.5, pedra)
    cx("porta", (0, -1.55, z0 + 1.6), (1.7, 0.14, 2.8), metal, 0.03)
    cx("porta_moldura", (0, -1.5, z0 + 1.7), (2.2, 0.12, 3.2), pedra2, 0.03)
    cx("porta_verga", (0, -1.6, z0 + 3.2), (2.4, 0.2, 0.3), ouro, 0.03)
    # cúpula pequena sobre tambor com janelas
    DY = 2.4
    coluna("tambor", 0, DY, z0 + 6.6, 1.9, 2.8, pedra, 16, bevel=0.03)
    coluna("tambor_cinta", 0, DY, z0 + 9.4, 2.1, 0.3, pedra2, 16, bevel=0.02)
    for i in range(8):
        a = i / 8 * math.tau + math.pi / 8
        cx("janela_tambor", (math.cos(a) * 1.88, DY + math.sin(a) * 1.88, z0 + 8.6), (0.12, 0.5, 0.9), vidro, 0,
           rot=(0, 0, a))
    esfera("cupula", (0, DY, z0 + 9.7), 1.9, ardosia, 20, 10, meia=True)
    coluna("lanterna", 0, DY, z0 + 11.5, 0.42, 0.7, ouro, 10, bevel=0.02)
    coluna("lanterna_teto", 0, DY, z0 + 12.2, 0.5, 0.5, ouro, 10, bevel=0, raio2=0.05)
    coluna("ponta", 0, DY, z0 + 12.7, 0.05, 0.8, ouro, 6, bevel=0)

    # duas alas
    for sx in (-1, 1):
        cxw = sx * 7.0
        bloco("ala", cxw, 2.6, z0, 5, 6, 4.8, pedra, 0.06)
        bx("ala_base", cxw, 2.6, z0, 5.2, 6.2, 0.45, pedra2, 0.04)
        bx("ala_cornija", cxw, 2.6, z0 + 4.8, 5.5, 6.5, 0.4, pedra2, 0.05)
        telhado4("ala_telhado", cxw, 2.6, z0 + 5.2, 5.5, 6.5, 1.6, ardosia, topo=0.3)
        fileira_janelas(cxw - 2.0, cxw + 2.0, 3, -0.4, z0 + 1.6, 0.7, 1.3, vidro, pedra2, verga=pedra2)
        fileira_janelas(cxw - 2.0, cxw + 2.0, 3, -0.4, z0 + 3.7, 0.7, 1.0, vidro, pedra2)
        for x in (cxw - 2.45, cxw + 2.45):
            bx("pilastra", x, -0.45, z0 + 0.45, 0.4, 0.15, 4.35, pedra2, 0.02)
        for yy in (1.2, 4.0):
            janela(yy, cxw + sx * 2.5, z0 + 1.6, 0.7, 1.3, vidro, pedra2, eixo="y", n=sx, verga=pedra2)
            janela(yy, cxw + sx * 2.5, z0 + 3.7, 0.7, 1.0, vidro, pedra2, eixo="y", n=sx)
    # antena de rádio sobre a ala direita, com parabólica
    bx("antena_base", 8.0, 4.3, z0 + 5.4, 1.0, 1.0, 0.6, pedra2, 0.03)
    mastro_trelica(8.0, 4.3, z0 + 6.0, 8.0, metal, r=0.25, passo=0.8)
    cilindro("parabolica", (8.0, 3.8, z0 + 10.2), 0.12, 0.3, metal, 12, rot=(math.radians(70), 0, 0), bevel=0, raio2=0.8)
    cilindro("parabolica_face", (8.0, 3.67, z0 + 10.25), 0.72, 0.06, pedra, 12, rot=(math.radians(70), 0, 0), bevel=0)
    barra("parabolica_braco", (8.0, 4.1, z0 + 10.1), (8.0, 3.3, z0 + 10.4), 0.04, metal, 4)
    cx("dipolo", (8.0, 4.3, z0 + 13.0), (2.0, 0.07, 0.07), metal, 0)

    # jipe estacionado, postes e floreiras
    montar(lambda: jipe(verde, metal, vidro, 1.15), 6.6, -5.9, g, math.radians(-75))
    for sx in (-1, 1):
        poste_luz(sx * 3.9, -5.7, g, metal, vidro, metal, 3.0)
        for x in (sx * 5.2, sx * 8.8):
            bx("floreira", x, -3.55, z0, 1.0, 1.0, 0.6, pedra2, 0.04)
            esfera("arbusto", (x, -3.55, z0 + 0.95), 0.55, verde, 10, 6)
    # mureta na beira do terraço
    for sx in (-1, 1):
        cx("mureta", (sx * 6.5, -4.05, z0 + 0.25), (5.6, 0.35, 0.5), pedra2, 0.03)
    # guarita de sentinela na entrada do pátio
    bx("guarita", -7.4, -6.2, g, 1.5, 1.5, 2.3, pedra, 0.05)
    cx("guarita_vao", (-7.4, -6.93, g + 1.05), (0.9, 0.1, 1.7), metal, 0.02)
    cx("guarita_janela", (-6.63, -6.2, g + 1.5), (0.1, 0.8, 0.6), vidro, 0)
    telhado4("guarita_teto", -7.4, -6.2, g + 2.3, 1.9, 1.9, 0.8, ardosia, topo=0.0)
    bx("cancela_base", -5.8, -7.0, g, 0.4, 0.4, 0.9, pedra2, 0.03)
    cx("cancela", (-4.3, -7.0, g + 0.8), (3.0, 0.12, 0.12), ouro, 0.02)

    return juntar("predio_hq_3")


# ---------------------------------------------------------------- faixa 4: grande QG neoclássico
def predio_hq_4():
    pedra = mat("pedra", "#e6dcc4", 0.85)
    pedra2 = mat("pedra_escura", "#b8ab8c", 0.9)
    marmore = mat("marmore", "#f4efe2", 0.45)
    ardosia = mat("ardosia", "#3f5a78", 0.7)
    vidro = mat("vidro", "#2a3a4a", 0.25, 0.3)
    ouro = mat("ouro", "#e2b84a", 0.3, 0.9)
    agua = mat("agua", "#3f8fd0", 0.15, 0.1)
    verde = mat("verde", "#4f6234", 0.8)

    bloco("praca", 0, 0.2, 0, 21.2, 16.4, 0.4, pedra2, 0.12)
    g = 0.4
    bloco("terraco", 0, 2.25, g, 19, 11.4, 1.2, pedra, 0.08)
    bx("terraco_borda", 0, 2.25, g + 1.2, 19.2, 11.6, 0.18, pedra2, 0.03)
    z0 = g + 1.38
    # escadaria larga
    for i in range(5):
        bx("degrau", 0, -3.55 - i * 0.42, g, 7.6 + i * 0.3, 0.9, 1.38 - i * 0.27, marmore, 0.03)
    for sx in (-1, 1):
        bx("mureta_escada", sx * 4.2, -4.4, g, 0.7, 2.6, 1.6, pedra2, 0.04)
        bx("mureta_escada", sx * 4.2, -3.4, g + 1.6, 0.9, 0.9, 0.3, pedra, 0.03)
        esfera("pinha", (sx * 4.2, -3.4, g + 2.2), 0.34, ouro, 10, 6)

    # bloco central
    CY = 2.4
    bloco("corpo", 0, CY, z0, 10, 7, 7.2, pedra, 0.06)
    bx("embasamento", 0, CY, z0, 10.2, 7.2, 0.6, pedra2, 0.04)
    bx("cinta", 0, CY, z0 + 3.6, 10.15, 7.15, 0.25, pedra2, 0.03)
    bx("cornija", 0, CY, z0 + 7.2, 10.7, 7.7, 0.5, pedra2, 0.05)
    bx("atico", 0, CY, z0 + 7.7, 9.6, 6.6, 0.8, pedra, 0.04)
    telhado4x("telhado", 0, CY, z0 + 8.5, 9.8, 6.8, 1.0, ardosia, topo=0.5)
    # pórtico de 6 colunas e frontão grande
    bx("piso_portico", 0, -1.85, z0, 10.0, 2.0, 0.22, marmore, 0.03)
    for i in range(6):
        coluna_classica(-4.0 + i * 1.6, -2.3, z0 + 0.22, 5.6, 0.36, marmore, pedra2, 14)
    bx("arquitrave", 0, -1.85, z0 + 5.82, 9.9, 2.0, 0.6, pedra, 0.04)
    bx("friso", 0, -1.85, z0 + 6.42, 10.3, 2.15, 0.25, pedra2, 0.03)
    telhado("frontao", 0, -1.85, z0 + 6.67, 10.3, 2.15, 2.0, pedra)
    telhado("frontao_fundo", 0, -2.0, z0 + 6.75, 8.6, 1.95, 1.55, pedra2)
    cilindro("medalhao", (0, -2.95, z0 + 7.3), 0.5, 0.12, ouro, 16, rot=(math.pi / 2, 0, 0), bevel=0)
    cx("porta", (0, -1.17, z0 + 1.9), (2.0, 0.14, 3.4), ouro, 0.03)
    cx("porta_moldura", (0, -1.12, z0 + 2.0), (2.6, 0.12, 3.8), pedra2, 0.03)
    for x in (-3.2, 3.2):
        janela(x, -1.1, z0 + 2.0, 0.9, 2.0, vidro, pedra2, verga=pedra2)
    for x in (-3.2, 0, 3.2):
        janela(x, -1.1, z0 + 5.2, 0.9, 1.5, vidro, pedra2)
    # cúpula grande: tambor com pilastras e janelas, cúpula, lanterna
    DY = 2.8
    coluna("tambor_base", 0, DY, z0 + 8.3, 3.0, 0.7, pedra2, 20, bevel=0.03)
    coluna("tambor", 0, DY, z0 + 9.0, 2.6, 2.4, pedra, 20, bevel=0.03)
    for i in range(10):
        a = i / 10 * math.tau
        cx("pilastra_tambor", (math.cos(a) * 2.62, DY + math.sin(a) * 2.62, z0 + 10.2), (0.18, 0.32, 2.4), pedra2, 0.02,
           rot=(0, 0, a))
        b = a + math.pi / 10
        cx("janela_tambor", (math.cos(b) * 2.58, DY + math.sin(b) * 2.58, z0 + 10.25), (0.12, 0.55, 1.2), vidro, 0,
           rot=(0, 0, b))
    coluna("tambor_cornija", 0, DY, z0 + 11.4, 2.85, 0.35, pedra2, 20, bevel=0.02)
    esfera("cupula", (0, DY, z0 + 11.75), 2.6, ardosia, 24, 12, meia=True)
    for i in range(8):
        a = i / 8 * math.tau
        # nervuras douradas da cúpula (segmentos ao longo do meridiano)
        pts = [(math.cos(a) * 2.64 * math.cos(t), DY + math.sin(a) * 2.64 * math.cos(t), z0 + 11.75 + 2.64 * math.sin(t))
               for t in (0.0, 0.45, 0.9, 1.3)]
        for p0, p1 in zip(pts, pts[1:]):
            barra("nervura", p0, p1, 0.07, ouro, 4)
    coluna("lanterna", 0, DY, z0 + 14.2, 0.55, 0.9, pedra, 10, bevel=0.02)
    coluna("lanterna_teto", 0, DY, z0 + 15.1, 0.65, 0.7, ouro, 10, bevel=0, raio2=0.05)
    esfera("lanterna_bola", (0, DY, z0 + 15.9), 0.18, ouro, 8, 5)
    coluna("ponta", 0, DY, z0 + 15.9, 0.05, 0.9, ouro, 6, bevel=0)

    # alas e torres de canto
    for sx in (-1, 1):
        wx = sx * 6.7
        bloco("ala", wx, 3.0, z0, 3.6, 6.4, 5.6, pedra, 0.06)
        bx("ala_cornija", wx, 3.0, z0 + 5.6, 3.9, 6.7, 0.4, pedra2, 0.04)
        telhado("ala_telhado", wx, 3.0, z0 + 6.0, 3.9, 6.7, 1.4, ardosia, beiral=0.1)
        fileira_janelas(wx - 1.2, wx + 1.2, 2, -0.2, z0 + 1.8, 0.7, 1.5, vidro, pedra2, verga=pedra2)
        fileira_janelas(wx - 1.2, wx + 1.2, 2, -0.2, z0 + 4.3, 0.7, 1.2, vidro, pedra2)
        for ty in (-1.0, 6.6):
            tx = sx * 8.6
            bloco("torre", tx, ty, z0, 2.8, 2.8, 9.2, pedra, 0.06)
            bx("torre_base", tx, ty, z0, 3.0, 3.0, 0.6, pedra2, 0.04)
            bx("torre_cinta", tx, ty, z0 + 5.8, 3.0, 3.0, 0.25, pedra2, 0.03)
            bx("torre_cornija", tx, ty, z0 + 9.2, 3.2, 3.2, 0.4, pedra2, 0.04)
            for k in range(4):
                a = k * math.pi / 2
                ox, oy = math.cos(a), math.sin(a)
                bx("torre_canto", tx + 1.3 * (1 if k in (0, 1) else -1), ty + 1.3 * (1 if k in (1, 2) else -1),
                   z0 + 9.6, 0.4, 0.4, 0.5, pedra, 0.03)
            janela(tx, ty - 1.4, z0 + 2.6, 0.8, 1.6, vidro, pedra2, verga=pedra2)
            janela(tx, ty - 1.4, z0 + 7.2, 0.7, 1.5, vidro, pedra2, travessa=False)
            janela(ty, tx + sx * 1.4, z0 + 7.2, 0.7, 1.5, vidro, pedra2, eixo="y", n=sx, travessa=False)
            coluna("torre_tambor", tx, ty, z0 + 9.6, 1.05, 0.8, pedra, 12, bevel=0.02)
            esfera("torre_cupula", (tx, ty, z0 + 10.4), 1.05, ardosia, 14, 8, meia=True)
            coluna("torre_ponta", tx, ty, z0 + 11.4, 0.12, 0.8, ouro, 6, bevel=0, raio2=0.02)

    # chafarizes dos dois lados da escadaria, guardas e sebes
    for sx in (-1, 1):
        fonte(sx * 6.6, -5.6, g, pedra2, marmore, agua, ouro, 1.55)
        montar(lambda: guarda(verde, pedra2, ardosia), sx * 3.2, -6.4, g)
        montar(lambda: guarda(verde, pedra2, ardosia), sx * 4.9, -3.0, z0)
        bx("sebe", sx * 6.8, -3.05, z0, 3.0, 0.7, 0.7, verde, 0.15)
        for x in (sx * 9.3,):
            bx("vaso", x, -3.05, z0, 0.8, 0.8, 0.5, pedra2, 0.03)
            esfera("topiaria", (x, -3.05, z0 + 0.95), 0.48, verde, 10, 6)

    return juntar("predio_hq_4")


# ---------------------------------------------------------------- faixa 5: palácio de comando imperial
def predio_hq_5():
    marmore = mat("marmore", "#f4efe2", 0.45)
    pedra = mat("pedra", "#e6dcc4", 0.85)
    pedra2 = mat("pedra_escura", "#b8ab8c", 0.9)
    ouro = mat("ouro", "#e2b84a", 0.3, 0.9)
    ardosia = mat("ardosia", "#3f5a78", 0.7)
    vidro = mat("vidro", "#2a3a4a", 0.25, 0.3)
    verde = mat("verde", "#4f7a34", 0.85)
    luz = mat("luz", "#fff2c0", 0.3, 0.0, emissao=3.0)

    bloco("praca", 0, 0.2, 0, 21.6, 16.8, 0.4, pedra2, 0.12)
    g = 0.4
    bloco("terraco", 0, 2.7, g, 18.4, 11.0, 1.4, pedra, 0.08)
    bx("terraco_borda", 0, 2.7, g + 1.4, 18.6, 11.2, 0.2, marmore, 0.03)
    z0 = g + 1.6
    # escadaria monumental
    for i in range(6):
        bx("degrau", 0, -2.85 - i * 0.4, g, 6.8 + i * 0.25, 0.9, 1.6 - i * 0.26, marmore, 0.03)
    for sx in (-1, 1):
        bx("mureta_escada", sx * 3.7, -3.85, g, 0.7, 2.6, 1.8, pedra2, 0.04)
        pedestal(sx * 3.7, -5.6, g, marmore, pedra2, 1.9)
        # balaustrada na beira do terraço
        balaustrada(sx * 3.9, -2.65, sx * 9.0, -2.65, z0, marmore, pedra)

    # jardins ornamentais (parterres) na frente, com espelho d'água e topiarias
    for sx in (-1, 1):
        jx, jy = sx * 7.4, -5.6
        bx("canteiro", jx, jy, g, 5.6, 4.6, 0.12, pedra, 0.03)
        for (ax, ay, bw, bd) in ((0, 2.05, 5.4, 0.45), (0, -2.05, 5.4, 0.45), (2.55, 0, 0.45, 3.65), (-2.55, 0, 0.45, 3.65)):
            bx("sebe", jx + ax, jy + ay, g + 0.12, bw, bd, 0.55, verde, 0.12)
        for qx in (-1, 1):
            for qy in (-1, 1):
                bx("sebe_quadra", jx + qx * 1.35, jy + qy * 1.0, g + 0.12, 1.5, 1.1, 0.35, verde, 0.1)
        coluna("espelho_aro", jx, jy, g + 0.12, 0.85, 0.3, marmore, 16, bevel=0.02)
        coluna("espelho", jx, jy, g + 0.3, 0.72, 0.16, vidro, 16, bevel=0)
        for qx in (-1, 1):
            for qy in (-1, 1):
                coluna("topiaria", jx + qx * 2.55, jy + qy * 2.05, g + 0.67, 0.38, 1.3, verde, 8, bevel=0, raio2=0.02)
        # holofote no canto do jardim
        hx, hy = sx * 9.6, -7.6

        def holofote():
            coluna("holofote_base", 0, 0, 0, 0.6, 0.4, ardosia, 10, bevel=0.03)
            coluna("holofote_eixo", 0, 0, 0.4, 0.2, 0.5, pedra2, 8, bevel=0)
            for k in (-1, 1):
                cx("garfo", (k * 0.55, 0, 1.05), (0.12, 0.26, 1.0), ardosia, 0.02)
            cilindro("holofote", (0, 0, 1.3), 0.5, 1.0, ardosia, 14, rot=(math.radians(50), 0, 0), bevel=0.03)
            cilindro("lente", (0, -0.39, 1.63), 0.44, 0.08, luz, 14, rot=(math.radians(50), 0, 0), bevel=0)
        montar(holofote, hx, hy, g, sx * math.radians(-20))

    # bloco central
    CY = 3.0
    bloco("corpo", 0, CY, z0, 10.4, 7.6, 8.2, marmore, 0.06)
    bx("embasamento", 0, CY, z0, 10.6, 7.8, 0.7, pedra2, 0.04)
    bx("cinta", 0, CY, z0 + 4.0, 10.55, 7.75, 0.3, pedra, 0.03)
    bx("cornija", 0, CY, z0 + 8.2, 11.1, 8.3, 0.55, pedra, 0.05)
    bx("atico", 0, CY, z0 + 8.75, 10.2, 7.4, 0.9, marmore, 0.04)
    telhado4x("telhado", 0, CY, z0 + 9.65, 10.4, 7.6, 0.8, ardosia, topo=0.6)
    # pórtico gigante de 8 colunas com frontão
    bx("piso_portico", 0, -1.6, z0, 10.6, 1.9, 0.25, marmore, 0.03)
    for i in range(8):
        coluna_classica(-4.55 + i * 1.3, -1.95, z0 + 0.25, 6.6, 0.34, marmore, pedra, 14)
    bx("arquitrave", 0, -1.6, z0 + 6.85, 10.6, 1.9, 0.65, marmore, 0.04)
    bx("friso", 0, -1.6, z0 + 7.5, 11.0, 2.05, 0.3, ouro, 0.03)
    telhado("frontao", 0, -1.6, z0 + 7.8, 11.0, 2.05, 2.3, marmore)
    telhado("frontao_fundo", 0, -1.7, z0 + 7.9, 9.3, 1.95, 1.8, pedra)
    esfera("acroterio", (0, -1.6, z0 + 10.25), 0.3, ouro, 10, 6)
    for sx in (-1, 1):
        esfera("acroterio", (sx * 5.3, -1.6, z0 + 8.1), 0.28, ouro, 10, 6)
    cx("porta", (0, -0.75, z0 + 2.1), (2.2, 0.14, 3.8), ouro, 0.03)
    cx("porta_moldura", (0, -0.7, z0 + 2.2), (2.9, 0.12, 4.3), pedra, 0.03)
    for x in (-3.25, 3.25):
        janela(x, -0.8, z0 + 2.2, 0.9, 2.2, vidro, pedra, verga=ouro)
    for x in (-3.25, 0, 3.25):
        janela(x, -0.8, z0 + 5.8, 0.9, 1.7, vidro, pedra)

    # grande cúpula dourada: base, tambor com colunata, cúpula com nervuras e lanterna
    DY = 3.4
    bz = z0 + 9.4
    coluna("tambor_base", 0, DY, bz, 3.7, 1.0, pedra, 24, bevel=0.03)
    coluna("tambor_piso", 0, DY, bz + 1.0, 3.6, 0.2, pedra2, 24, bevel=0.02)
    coluna("tambor", 0, DY, bz + 1.2, 2.9, 2.8, marmore, 24, bevel=0.02)
    for i in range(16):
        a = i / 16 * math.tau
        coluna("col_tambor", math.cos(a) * 3.3, DY + math.sin(a) * 3.3, bz + 1.2, 0.17, 2.8, marmore, 6, bevel=0)
        b = a + math.pi / 16
        cx("janela_tambor", (math.cos(b) * 2.88, DY + math.sin(b) * 2.88, bz + 2.6), (0.12, 0.5, 1.5), vidro, 0,
           rot=(0, 0, b))
    coluna("tambor_cornija", 0, DY, bz + 4.0, 3.65, 0.4, pedra, 24, bevel=0.02)
    coluna("tambor_atico", 0, DY, bz + 4.4, 3.2, 0.5, marmore, 24, bevel=0.02)
    esfera("cupula", (0, DY, bz + 4.9), 3.15, ouro, 32, 16, meia=True)
    for i in range(12):
        a = i / 12 * math.tau
        pts = [(math.cos(a) * 3.2 * math.cos(t), DY + math.sin(a) * 3.2 * math.cos(t),
                bz + 4.9 + 3.2 * math.sin(t)) for t in (0.0, 0.4, 0.8, 1.15, 1.35)]
        for p0, p1 in zip(pts, pts[1:]):
            barra("nervura", p0, p1, 0.08, pedra, 4)
    lz = bz + 4.9 + 3.0
    coluna("lanterna_base", 0, DY, lz, 0.95, 0.25, marmore, 12, bevel=0.02)
    for i in range(8):
        a = i / 8 * math.tau
        coluna("col_lanterna", math.cos(a) * 0.75, DY + math.sin(a) * 0.75, lz + 0.25, 0.09, 1.2, marmore, 6, bevel=0)
    coluna("lanterna_nucleo", 0, DY, lz + 0.25, 0.5, 1.2, vidro, 10, bevel=0)
    coluna("lanterna_cornija", 0, DY, lz + 1.45, 0.95, 0.2, marmore, 12, bevel=0.02)
    esfera("lanterna_cupula", (0, DY, lz + 1.65), 0.85, ouro, 14, 8, meia=True)
    coluna("lanterna_ponta", 0, DY, lz + 2.4, 0.14, 1.4, ouro, 8, bevel=0, raio2=0.02)
    esfera("lanterna_bola", (0, DY, lz + 2.65), 0.2, ouro, 8, 5)

    # alas com colunata na frente
    for sx in (-1, 1):
        wx = sx * 7.0
        bloco("ala", wx, 3.6, z0, 4.0, 6.6, 6.4, pedra, 0.06)
        bx("ala_cornija", wx, 3.6, z0 + 6.4, 4.3, 6.9, 0.4, marmore, 0.04)
        telhado4("ala_telhado", wx, 3.6, z0 + 6.8, 4.0, 6.6, 1.2, ardosia, topo=0.4)
        fileira_janelas(wx - 1.3, wx + 1.3, 2, 0.3, z0 + 2.0, 0.8, 1.8, vidro, pedra2, verga=pedra2)
        fileira_janelas(wx - 1.3, wx + 1.3, 2, 0.3, z0 + 4.8, 0.8, 1.4, vidro, pedra2)
        # colunata
        bx("piso_colunata", wx, -0.55, z0, 4.2, 1.7, 0.2, marmore, 0.03)
        for k in range(4):
            coluna_classica(wx - 1.65 + k * 1.1, -1.0, z0 + 0.2, 4.6, 0.24, marmore, pedra, 10)
        bx("entabl_colunata", wx, -0.55, z0 + 4.8, 4.3, 1.8, 0.5, marmore, 0.04)
        balaustrada(wx - 2.0, -1.2, wx + 2.0, -1.2, z0 + 5.3, marmore, pedra, alt=0.6)

    # torres altas de canto com cúpulas douradas
    for sx in (-1, 1):
        for ty in (-1.2, 7.0):
            tx = sx * 9.1
            coluna("torre_base", tx, ty, z0, 1.75, 1.0, pedra2, 16, bevel=0.04)
            coluna("torre", tx, ty, z0 + 1.0, 1.45, 10.0, marmore, 16, bevel=0.03)
            for zz in (4.5, 8.0):
                coluna("torre_cinta", tx, ty, z0 + zz, 1.58, 0.28, pedra, 16, bevel=0.02)
            for zz, h in ((2.8, 1.6), (6.3, 1.4), (9.6, 1.2)):
                for a in (-math.pi / 2, -math.pi / 2 + sx * 1.2):
                    cx("janela_torre", (tx + math.cos(a) * 1.44, ty + math.sin(a) * 1.44, z0 + zz), (0.14, 0.5, h), vidro, 0,
                       rot=(0, 0, a))
            # mirante com colunas
            coluna("mirante_piso", tx, ty, z0 + 11.0, 1.8, 0.3, pedra, 16, bevel=0.02)
            for i in range(8):
                a = i / 8 * math.tau
                coluna("col_mirante", tx + math.cos(a) * 1.3, ty + math.sin(a) * 1.3, z0 + 11.3, 0.11, 1.6, marmore, 6,
                       bevel=0)
            coluna("mirante_nucleo", tx, ty, z0 + 11.3, 0.95, 1.6, vidro, 12, bevel=0)
            coluna("mirante_teto", tx, ty, z0 + 12.9, 1.6, 0.3, pedra, 16, bevel=0.02)
            esfera("torre_cupula", (tx, ty, z0 + 13.2), 1.4, ouro, 16, 10, meia=True)
            coluna("torre_lanterna", tx, ty, z0 + 14.5, 0.3, 0.5, marmore, 8, bevel=0)
            coluna("torre_ponta", tx, ty, z0 + 15.0, 0.16, 1.1, ouro, 8, bevel=0, raio2=0.02)

    # holofotes no alto das alas
    for sx in (-1, 1):
        def holofote2():
            coluna("holofote_base", 0, 0, 0, 0.4, 0.3, ardosia, 10, bevel=0.03)
            cilindro("holofote", (0, 0, 0.8), 0.42, 0.8, ardosia, 12, rot=(math.radians(55), 0, 0), bevel=0.03)
            cilindro("lente", (0, -0.33, 1.03), 0.37, 0.06, luz, 12, rot=(math.radians(55), 0, 0), bevel=0)
        montar(holofote2, sx * 7.0, 5.6, z0 + 7.6, sx * math.radians(-25))

    return juntar("predio_hq_5")


MODELOS = {
    "predio_hq_1": predio_hq_1,
    "predio_hq_2": predio_hq_2,
    "predio_hq_3": predio_hq_3,
    "predio_hq_4": predio_hq_4,
    "predio_hq_5": predio_hq_5,
}
