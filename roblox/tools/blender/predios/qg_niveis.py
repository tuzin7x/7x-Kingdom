# 7x Kingdom — peças comuns dos prédios por nível (janelas, colunas, balaustradas, sacos de areia, jipe...),
# importadas por economia_niveis.py, servicos_niveis.py e militar_niveis.py. Os QGs ficam em qg_castelo.py.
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



# Os QGs por faixa (predio_hq_1 a predio_hq_5) agora são castelos: veja predios/qg_castelo.py.
# Este arquivo guarda só as peças comuns que outros prédios usam.
MODELOS = {}
