# 7x Kingdom — prédios militares: quartel, base de artilharia, fábrica de tanques, posto de defesa e
# centro de comando. Frente em -Y (ver base.py). Cerca de 14 × 14 studs (o posto de defesa tem 8 × 17).
# Tudo genérico: sem bandeiras, textos, símbolos nacionais ou insígnias.
import math
import os
import sys

import bpy
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import (aplicar, bloco, caixa, cilindro, coluna, esfera, juntar, malha, mat, telhado)  # noqa: E402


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


def toro(nome, pos, raio, espessura, m, rot=(0, 0, 0), lados=8):
    bpy.ops.mesh.primitive_torus_add(major_radius=raio, minor_radius=espessura, major_segments=lados,
                                     minor_segments=3, location=pos, rotation=rot)
    o = bpy.context.object
    o.name = nome
    return aplicar(o, m, 0)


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


def anel_sacos(x, y, raio, z0, m, m2=None, camadas=2, abertura=None, comp=0.85):
    """Anel de sacos de areia em volta de (x, y). abertura = ângulo (rad) onde fica a passagem."""
    n = max(6, round(math.tau * raio / comp))
    for c in range(camadas):
        for i in range(n):
            a = (i + 0.5 * (c % 2)) / n * math.tau
            if abertura is not None:
                d = (a - abertura + math.pi) % math.tau - math.pi
                if abs(d) < 0.45:
                    continue
            mm = m2 if (m2 is not None and (i + c) % 2) else m
            cx("saco", (x + math.cos(a) * raio, y + math.sin(a) * raio, z0 + 0.17 + c * 0.3),
               (comp * 1.02, 0.5, 0.34), mm, 0.12, rot=(0, 0, a + math.pi / 2))


def arame(x0, y0, x1, y1, z0, poste, fio, passo=0.32):
    """Cerca de arame farpado em espiral (concertina) com estacas de madeira."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    rz = math.atan2(dy, dx)
    n = max(2, int(L / 2.2) + 1)
    for i in range(n):
        f = i / (n - 1)
        coluna("estaca", x0 + dx * f, y0 + dy * f, z0, 0.09, 1.2, poste, 6, bevel=0)
    m = max(2, int(L / passo))
    for i in range(m):
        f = (i + 0.5) / m
        toro("concertina", (x0 + dx * f, y0 + dy * f, z0 + 0.5), 0.42, 0.035, fio,
             rot=(0, math.pi / 2 + 0.25, rz))
    caixa("fio", ((x0 + x1) / 2, (y0 + y1) / 2, z0 + 1.05), (L, 0.04, 0.04), fio, 0, rot=(0, 0, rz))


def caixote(x, y, z0, s, m, faixa, rz=0.0):
    """Caixote de munição com tampa e alças."""
    cx("caixote", (x, y, z0 + s * 0.3), (s, s * 0.6, s * 0.6), m, 0.05, rot=(0, 0, rz))
    cx("tampa", (x, y, z0 + s * 0.62), (s * 1.04, s * 0.64, s * 0.06), faixa, 0.02, rot=(0, 0, rz))


def tambor(x, y, z0, m, faixa):
    coluna("tambor", x, y, z0, 0.32, 0.95, m, 10, bevel=0.02)
    coluna("aro", x, y, z0 + 0.3, 0.335, 0.06, faixa, 10, bevel=0)
    coluna("aro", x, y, z0 + 0.65, 0.335, 0.06, faixa, 10, bevel=0)


def janela(x, y, z, l, a, vidro, moldura, eixo="x", n=-1, travessa=True):
    """Janela com moldura, vidro, peitoril e travessa. eixo='x': fachada no plano y (normal n·Y)."""
    def p(u, v, w):  # u ao longo da fachada, v para fora, w altura
        return (u, y + n * v, w) if eixo == "x" else (y + n * v, u, w)

    def t(a_, b_, c_):
        return (a_, b_, c_) if eixo == "x" else (b_, a_, c_)
    cx("moldura", p(x, 0.04, z), t(l + 0.24, 0.12, a + 0.24), moldura, 0.03)
    cx("vidro", p(x, 0.08, z), t(l, 0.1, a), vidro, 0)
    cx("peitoril", p(x, 0.12, z - a / 2 - 0.12), t(l + 0.44, 0.24, 0.12), moldura, 0.03)
    if travessa:
        cx("travessa", p(x, 0.13, z), t(0.08, 0.06, a), moldura, 0)
        cx("travessa", p(x, 0.13, z + a * 0.1), t(l, 0.06, 0.08), moldura, 0)


def canhao_campanha(verde, escuro, s=1.0, elev=28):
    """Canhão de campanha com escudo, rodas e flechas abertas, na origem, apontando para -Y."""
    e = math.radians(elev)
    cx("reparo", (0, 0.1 * s, 0.78 * s), (1.0 * s, 1.5 * s, 0.42 * s), verde, 0.08, seg=2)
    for sx in (-1, 1):
        cilindro("roda", (sx * 0.78 * s, 0, 0.62 * s), 0.62 * s, 0.2 * s, escuro, 14, rot=(0, math.pi / 2, 0), bevel=0.04)
        cilindro("cubo", (sx * 0.9 * s, 0, 0.62 * s), 0.2 * s, 0.14 * s, verde, 8, rot=(0, math.pi / 2, 0), bevel=0.02)
        # flechas abertas da carreta, descendo até o chão atrás
        a = sx * math.radians(14)
        cx("flecha", (sx * 0.42 * s, 1.55 * s, 0.4 * s), (0.22 * s, 2.5 * s, 0.24 * s), verde, 0.05,
           rot=(math.radians(-11), 0, a))
        cx("pa", (sx * 0.72 * s, 2.75 * s, 0.14 * s), (0.5 * s, 0.14 * s, 0.3 * s), escuro, 0.03, rot=(0, 0, a))
    cx("eixo", (0, 0, 0.62 * s), (1.5 * s, 0.18 * s, 0.18 * s), escuro, 0.03)
    # escudo com recorte em cima
    cx("escudo", (0, -0.42 * s, 1.28 * s), (1.9 * s, 0.1 * s, 1.0 * s), verde, 0.04, rot=(math.radians(-8), 0, 0), seg=2)
    for sx in (-1, 1):
        cx("escudo_asa", (sx * 0.62 * s, -0.47 * s, 1.92 * s), (0.62 * s, 0.1 * s, 0.4 * s), verde, 0.03,
           rot=(math.radians(-8), 0, 0))
    # cano elevado: eixo Z girado em torno de X por (90° - elevação) aponta para -Y e para cima
    rot = (math.pi / 2 - e, 0, 0)
    pv = (0, -0.1 * s, 1.25 * s)
    d = (0, -math.cos(e), math.sin(e))

    def ao_longo(t):
        return (pv[0], pv[1] + d[1] * t * s, pv[2] + d[2] * t * s)
    cilindro("cano", ao_longo(1.1), 0.15 * s, 2.9 * s, escuro, 12, rot=rot, raio2=0.11 * s)
    cilindro("recuperador", (pv[0], pv[1] + d[1] * 0.55 * s, pv[2] + d[2] * 0.55 * s + 0.2 * s), 0.13 * s,
             1.3 * s, verde, 10, rot=rot)
    cilindro("freio_boca", ao_longo(2.6), 0.17 * s, 0.32 * s, escuro, 10, rot=rot)
    cx("culatra", (0, 0.45 * s, 1.05 * s), (0.42 * s, 0.6 * s, 0.4 * s), escuro, 0.05, rot=(math.pi / 2 - e - math.pi / 2, 0, 0))


def tanque(verde, escuro, metal, s=1.0):
    """Tanque médio na origem, de frente para -Y (cano para -Y)."""
    cx("casco", (0, 0, 0.78 * s), (2.3 * s, 4.0 * s, 0.75 * s), verde, 0.12, seg=2)
    cx("glacis", (0, -2.0 * s, 0.68 * s), (2.2 * s, 0.7 * s, 0.6 * s), verde, 0.1, rot=(math.radians(-38), 0, 0), seg=2)
    cx("traseira", (0, 1.95 * s, 0.95 * s), (2.1 * s, 0.4 * s, 0.4 * s), escuro, 0.06)
    for sx in (-1, 1):
        cx("esteira", (sx * 1.3 * s, 0, 0.45 * s), (0.62 * s, 4.5 * s, 0.9 * s), escuro, 0.26, seg=2)
        for i in range(5):
            cilindro("roda", (sx * 1.63 * s, (-1.7 + i * 0.85) * s, 0.42 * s), 0.32 * s, 0.1 * s, metal, 12,
                     rot=(0, math.pi / 2, 0), bevel=0.02)
        cx("paralama", (sx * 1.3 * s, 0, 0.97 * s), (0.74 * s, 4.4 * s, 0.1 * s), verde, 0.04)
        cx("caixa_ferramenta", (sx * 1.3 * s, 1.2 * s, 1.15 * s), (0.5 * s, 1.0 * s, 0.28 * s), verde, 0.05)
    cilindro("torre", (0, 0.25 * s, 1.5 * s), 1.0 * s, 0.62 * s, verde, 12, bevel=0.1, raio2=0.8 * s)
    cx("mantelete", (0, -0.78 * s, 1.5 * s), (0.75 * s, 0.4 * s, 0.48 * s), verde, 0.08)
    cilindro("cano", (0, -2.05 * s, 1.55 * s), 0.11 * s, 2.5 * s, metal, 10, rot=(math.pi / 2, 0, 0))
    cilindro("freio", (0, -3.3 * s, 1.55 * s), 0.17 * s, 0.3 * s, metal, 10, rot=(math.pi / 2, 0, 0))
    cilindro("escotilha", (0.3 * s, 0.5 * s, 1.85 * s), 0.3 * s, 0.12 * s, escuro, 10)
    cilindro("periscopio", (-0.35 * s, 0.3 * s, 1.9 * s), 0.12 * s, 0.2 * s, escuro, 6, bevel=0)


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


def torre_vigia(x, y, z0, alt, madeira, telha, tabua, metal=None):
    """Torre de vigia de madeira com quatro pernas, travessas em X, guarita e escada."""
    a = 0.95
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("perna", (x + sx * a, y + sy * a, z0 + alt / 2), (0.24, 0.24, alt), madeira, 0.03,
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
    cx("piso", (x, y, zt + 0.1), (2.7, 2.7, 0.2), tabua, 0.04)
    for sx, sy, l, w in ((0, -1, 2.7, 0.14), (0, 1, 2.7, 0.14), (-1, 0, 0.14, 2.7), (1, 0, 0.14, 2.7)):
        cx("parapeito", (x + sx * 1.28, y + sy * 1.28, zt + 0.6), (l, w, 0.8), tabua, 0.03)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("pilar", (x + sx * 1.2, y + sy * 1.2, zt + 1.15), (0.14, 0.14, 1.9), madeira, 0)
    telhado("telhado_vigia", x, y, zt + 2.05, 3.0, 3.0, 1.0, telha, beiral=0.15)
    # escada encostada na frente
    for sx in (-1, 1):
        cx("escada", (x + sx * 0.3, y - a - 0.55, z0 + alt / 2), (0.08, 0.08, alt + 0.3), madeira, 0, rot=(-0.16, 0, 0))
    for i in range(int(alt / 0.7)):
        h = 0.5 + i * 0.7
        cx("degrau", (x, y - a - 0.55 - (alt / 2 - h) * 0.16, z0 + h), (0.62, 0.06, 0.06), madeira, 0)
    if metal is not None:
        # holofote
        cx("holofote_sup", (x + 0.9, y - 0.9, zt + 0.95), (0.08, 0.08, 0.35), metal, 0)
        cilindro("holofote", (x + 0.9, y - 1.0, zt + 1.2), 0.25, 0.4, metal, 10, rot=(math.radians(80), 0, 0.5))


# ---------------------------------------------------------------- quartel (infantaria)
def predio_barracks():
    pedra = mat("pedra", "#8f8a7c", 0.9)
    chao = mat("patio", "#c4ad80", 1.0)
    tijolo = mat("tijolo", "#a2593b", 0.85)
    creme = mat("creme", "#ebe1c6", 0.7)
    oliva = mat("oliva", "#5a6b3c", 0.7)
    madeira = mat("madeira", "#6b4a2a", 0.8)
    saco = mat("saco", "#b9a77a", 1.0)
    escuro = mat("escuro", "#2c3238", 0.35, 0.3)

    # base do terreno e pátio de formatura de terra batida
    bloco("base", 0, 0, 0, 14, 14, 0.35, pedra, 0.1)
    z0 = 0.35
    bloco("patio", 1.8, -2.6, z0, 9.0, 7.0, 0.06, chao, 0.0)
    for x in (-1.6, 5.2):
        bloco("faixa", x + 0.0, -2.6, z0 + 0.06, 0.16, 6.2, 0.02, creme, 0)
    bloco("faixa", 1.8, -5.6, z0 + 0.06, 7.0, 0.16, 0.02, creme, 0)
    bloco("faixa", 1.8, 0.3, z0 + 0.06, 7.0, 0.16, 0.02, creme, 0)

    # alojamento comprido no fundo, cumeeira ao longo de X
    hx, hy, hw, hd, hh = -1.0, 3.9, 11.0, 4.2, 2.9
    bloco("alicerce", hx, hy, z0, hw + 0.3, hd + 0.3, 0.45, pedra, 0.06)
    bloco("parede", hx, hy, z0 + 0.45, hw, hd, hh, tijolo, 0.06)
    bloco("cinta", hx, hy, z0 + 0.45 + hh - 0.25, hw + 0.15, hd + 0.15, 0.25, creme, 0.04)
    for i in range(6):
        px = hx - hw / 2 + 0.05 + i * (hw - 0.1) / 5
        bloco("pilastra", px, hy - hd / 2 - 0.05, z0 + 0.45, 0.35, 0.2, hh - 0.2, creme, 0.03)
    zt = z0 + 0.45 + hh
    telhado("telhado", hx, hy, zt, hd + 0.2, hw + 0.4, 1.9, oliva, rz=math.pi / 2, beiral=0.3)
    # empenas de tijolo e respiros na cumeeira
    for sx in (-1, 1):
        telhado("empena", hx + sx * (hw / 2 - 0.08), hy, zt, hd, 0.16, 1.75, tijolo, rz=math.pi / 2)
        janela(hy, hx + sx * (hw / 2), zt + 0.55, 0.5, 0.5, escuro, creme, eixo="y", n=sx, travessa=False)
    for i in range(3):
        bloco("respiro", hx - 3.5 + i * 3.5, hy, zt + 1.75, 0.9, 0.6, 0.5, oliva, 0.05)
        telhado("respiro_teto", hx - 3.5 + i * 3.5, hy, zt + 2.25, 0.7, 1.1, 0.3, oliva, rz=math.pi / 2, beiral=0.05)
    # chaminés de tijolo
    for x in (-5.0, 3.0):
        bloco("chamine", x, hy + 1.0, zt + 0.6, 0.6, 0.6, 1.9, tijolo, 0.04)
        bloco("chamine_topo", x, hy + 1.0, zt + 2.5, 0.75, 0.75, 0.18, creme, 0.03)
    # porta central com alpendre, janelas na fachada
    fy = hy - hd / 2
    caixa("porta", (hx, fy - 0.06, z0 + 0.45 + 1.0), (1.3, 0.14, 2.0), madeira, 0.03)
    caixa("porta_moldura", (hx, fy - 0.03, z0 + 0.45 + 1.08), (1.65, 0.1, 2.25), creme, 0.03)
    bloco("degrau", hx, fy - 0.5, z0, 2.2, 0.9, 0.3, pedra, 0.04)
    bloco("degrau", hx, fy - 0.35, z0 + 0.3, 1.9, 0.6, 0.15, pedra, 0.03)
    for sx in (-1, 1):
        coluna("poste_alpendre", hx + sx * 1.0, fy - 1.05, z0, 0.08, 2.7, madeira, 8, bevel=0)
    telhado("alpendre", hx, fy - 0.6, z0 + 2.7, 1.2, 2.6, 0.5, oliva, rz=math.pi / 2, beiral=0.1)
    for x in (-5.6, -4.1, -2.6, 0.6, 2.1, 3.6):
        janela(x, fy, z0 + 1.9, 0.75, 1.1, escuro, creme)

    # alojamento menor à esquerda, oitão para a frente (-Y)
    ax, ay, aw, ad, ah = -4.6, -2.6, 3.8, 5.6, 2.6
    bloco("alicerce", ax, ay, z0, aw + 0.3, ad + 0.3, 0.4, pedra, 0.06)
    bloco("parede", ax, ay, z0 + 0.4, aw, ad, ah, tijolo, 0.06)
    bloco("cinta", ax, ay, z0 + 0.4 + ah - 0.22, aw + 0.15, ad + 0.15, 0.22, creme, 0.04)
    za = z0 + 0.4 + ah
    telhado("telhado", ax, ay, za, aw + 0.2, ad + 0.2, 1.7, oliva, beiral=0.3)
    telhado("empena", ax, ay - ad / 2 + 0.08, za, aw, 0.16, 1.6, tijolo)
    janela(ax, ay - ad / 2, za + 0.55, 0.5, 0.5, escuro, creme, travessa=False)
    caixa("porta", (ax, ay - ad / 2 - 0.06, z0 + 0.4 + 0.95), (1.2, 0.14, 1.9), madeira, 0.03)
    caixa("porta_moldura", (ax, ay - ad / 2 - 0.03, z0 + 0.4 + 1.02), (1.55, 0.1, 2.1), creme, 0.03)
    bloco("degrau", ax, ay - ad / 2 - 0.45, z0, 1.8, 0.8, 0.3, pedra, 0.04)
    for y in (-4.2, -2.6, -1.0):
        janela(y, ax + aw / 2, z0 + 1.7, 0.75, 1.0, escuro, creme, eixo="y", n=1)

    # mastro (sem bandeira) no meio do pátio, com base de pedra e correntinha
    mx, my = 3.2, -0.6
    bloco("mastro_base", mx, my, z0, 1.2, 1.2, 0.3, pedra, 0.05)
    bloco("mastro_base2", mx, my, z0 + 0.3, 0.7, 0.7, 0.25, creme, 0.04)
    coluna("mastro", mx, my, z0 + 0.55, 0.09, 8.6, escuro, 8, bevel=0)
    esfera("mastro_ponta", (mx, my, z0 + 9.2), 0.2, creme, 10, 6)
    caixa("verga", (mx, my, z0 + 8.4), (1.2, 0.07, 0.07), escuro, 0)

    # cavaletes de treino e alvos de palha no pátio
    for i in range(3):
        x = -0.6 + i * 1.6
        for sx in (-1, 1):
            cx("cavalete_pe", (x + sx * 0.5, -4.6, z0 + 0.4), (0.12, 0.12, 0.8), madeira, 0)
        cx("cavalete", (x, -4.6, z0 + 0.82), (1.2, 0.14, 0.14), madeira, 0)
    for i in range(2):
        x = 5.6
        y = -1.8 - i * 1.6
        cx("alvo_pe", (x, y, z0 + 0.6), (0.12, 0.12, 1.2), madeira, 0)
        cilindro("alvo", (x, y - 0.08, z0 + 1.25), 0.45, 0.12, saco, 12, rot=(math.pi / 2, 0, 0), bevel=0.02)
        cilindro("alvo_centro", (x, y - 0.15, z0 + 1.25), 0.15, 0.04, creme, 10, rot=(math.pi / 2, 0, 0), bevel=0)

    # muro baixo da frente com portão e guarita
    gy = -6.6
    for xa, xb in ((-6.8, 0.3), (3.7, 6.8)):
        bloco("muro", (xa + xb) / 2, gy, z0, xb - xa, 0.4, 0.75, tijolo, 0.05)
        bloco("muro_topo", (xa + xb) / 2, gy, z0 + 0.75, xb - xa + 0.1, 0.5, 0.12, creme, 0.03)
    bloco("muro", 6.6, 0, z0, 0.4, 12.8, 0.75, tijolo, 0.05)
    bloco("muro_topo", 6.6, 0, z0 + 0.75, 0.5, 12.9, 0.12, creme, 0.03)
    for x in (0.6, 3.4):
        bloco("pilar_portao", x, gy, z0, 0.75, 0.75, 2.0, tijolo, 0.05)
        bloco("pilar_capitel", x, gy, z0 + 2.0, 0.9, 0.9, 0.18, creme, 0.03)
        coluna("pilar_ponta", x, gy, z0 + 2.18, 0.42, 0.4, creme, 4, bevel=0, raio2=0.05)
    # portão de grade de ferro, folhas meio abertas para dentro do pátio
    for x0, sx in ((0.98, 1), (3.02, -1)):
        a = math.radians(30)
        d = (sx * math.cos(a), math.sin(a))
        for i in range(6):
            t = 0.08 + i * 0.18
            coluna("grade", x0 + d[0] * t, gy + d[1] * t, z0, 0.035, 1.5, escuro, 5, bevel=0)
        for h in (0.3, 1.35):
            cx("grade_trave", (x0 + d[0] * 0.5, gy + d[1] * 0.5, z0 + h), (1.0, 0.06, 0.08), escuro, 0,
               rot=(0, 0, math.atan2(d[1], d[0])))
    # guarita de sentinela ao lado do portão
    bloco("guarita", 4.6, -5.6, z0, 1.3, 1.3, 2.1, oliva, 0.05)
    telhado("guarita_teto", 4.6, -5.6, z0 + 2.1, 1.6, 1.6, 0.5, tijolo, beiral=0.05)
    janela(4.6, -5.6 - 0.65, z0 + 1.4, 0.6, 0.5, escuro, creme, travessa=False)
    # sacos de areia na entrada
    sacos(-0.4, gy + 0.75, -2.8, gy + 0.75, z0, saco, camadas=2)
    sacos(-0.4, gy + 0.75, -0.4, gy + 2.2, z0, saco, camadas=2)
    sacos(5.6, -4.6, 5.6, -3.3, z0, saco, camadas=2)

    # torre de vigia no canto do fundo à direita
    torre_vigia(5.4, 4.6, z0, 5.4, madeira, oliva, madeira, escuro)
    # caixotes e tambores encostados no alojamento
    caixote(-6.2, 1.0, z0, 0.9, madeira, oliva)
    caixote(-6.1, 1.0, z0 + 0.6, 0.8, madeira, oliva, rz=0.3)
    tambor(-2.0, 1.2, z0, oliva, escuro)
    tambor(-1.4, 1.35, z0, oliva, escuro)
    return juntar("predio_barracks")


# ---------------------------------------------------------------- base de artilharia
def predio_artillery():
    concreto = mat("concreto", "#8a877a", 0.9)
    areia = mat("areia", "#c2a878", 1.0)
    saco = mat("saco", "#b9a77a", 1.0)
    saco2 = mat("saco2", "#a3926a", 1.0)
    verde = mat("verde", "#56603e", 0.6, 0.2)
    escuro = mat("escuro", "#2c2e2a", 0.45, 0.5)
    madeira = mat("madeira", "#7a5230", 0.8)
    latao = mat("latao", "#d4a73a", 0.35, 0.8)

    bloco("base", 0, 0, 0, 14, 14, 0.35, concreto, 0.1)
    z0 = 0.35
    bloco("terra", 0, -0.5, z0, 13.0, 12.0, 0.05, areia, 0.0)

    # duas casamatas circulares na frente, cada uma com um canhão de campanha
    for gx, gy, rz in ((-3.3, -2.6, -0.35), (3.3, -2.6, 0.35)):
        coluna("piso_casamata", gx, gy, z0, 2.85, 0.12, concreto, 20, bevel=0.03)
        anel_sacos(gx, gy, 2.75, z0 + 0.12, saco, saco2, camadas=2, abertura=math.pi / 2, comp=0.95)
        montar(lambda: canhao_campanha(verde, escuro, 1.05, elev=24), gx, gy - 0.2, z0 + 0.12, rz)
        # munição dentro da casamata
        caixote(gx + 1.5, gy + 1.0, z0 + 0.12, 0.8, madeira, verde, rz=0.5)
        for i in range(3):
            coluna("granada", gx - 1.5 + i * 0.3, gy + 1.2, z0 + 0.12, 0.12, 0.6, latao, 8, bevel=0, raio2=0.07)

    # obuseiro maior no centro do fundo, em plataforma de concreto
    coluna("plataforma", 0, 3.0, z0, 2.4, 0.3, concreto, 20, bevel=0.05)
    anel_sacos(0, 3.0, 2.55, z0 + 0.3, saco2, saco, camadas=2, abertura=math.pi / 2 + 1.2)
    montar(lambda: canhao_campanha(verde, escuro, 1.15, elev=40), 0, 3.4, z0 + 0.3, 0.0)

    # bunker de concreto com teto de camuflagem (esquerda do fundo)
    bx, by = -4.6, 4.3
    bloco("bunker", bx, by, z0, 3.6, 3.0, 2.0, concreto, 0.15)
    bloco("bunker_teto", bx, by, z0 + 2.0, 4.1, 3.5, 0.35, concreto, 0.12)
    malha("camuflagem", [(-2.2, -1.9, 0), (2.2, -1.9, 0), (2.2, 1.9, 0), (-2.2, 1.9, 0), (-1.2, -0.8, 0.6),
                         (1.2, -0.8, 0.6), (1.2, 0.8, 0.6), (-1.2, 0.8, 0.6)],
          [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (3, 2, 1, 0)], verde,
          pos=(bx, by, z0 + 2.35), bevel=0.05)
    caixa("seteira", (bx, by - 1.52, z0 + 1.45), (2.2, 0.1, 0.35), escuro, 0.02)
    caixa("porta_bunker", (bx + 1.82, by + 0.4, z0 + 0.8), (0.1, 0.9, 1.6), escuro, 0.02)
    sacos(bx - 1.9, by - 1.9, bx + 1.9, by - 1.9, z0, saco, saco2, camadas=2)
    coluna("periscopio", bx + 0.9, by + 0.6, z0 + 2.9, 0.1, 0.8, escuro, 6, bevel=0)

    # depósito de munição (direita do fundo): pilhas de caixotes e granadas de latão
    for i, (x, y, z, rz) in enumerate(((4.0, 4.6, 0, 0.0), (5.1, 4.6, 0, 0.0), (4.55, 4.6, 0.6, 0.1),
                                        (4.2, 5.6, 0, 0.0), (5.3, 5.6, 0, 0.05), (4.7, 5.6, 0.6, -0.1))):
        caixote(x, y, z0 + z, 1.0, madeira, verde, rz=rz)
    for i in range(4):
        for j in range(2):
            cilindro("granada", (5.9, 2.6 + i * 0.32, z0 + 0.15 + j * 0.28), 0.14, 1.0, latao, 8,
                     rot=(0, math.pi / 2, 0), bevel=0)
    cx("estrado", (5.9, 3.1, z0 + 0.02), (1.2, 1.5, 0.06), madeira, 0.02)
    sacos(3.3, 3.6, 6.5, 3.6, z0, saco2, saco, camadas=1)

    # poste com telêmetro e balizas de alcance listradas na frente
    coluna("telemetro_pe", -0.2, -0.8, z0, 0.06, 1.3, escuro, 6, bevel=0)
    cilindro("telemetro", (-0.2, -0.8, z0 + 1.4), 0.1, 1.2, verde, 8, rot=(0, math.pi / 2, 0), bevel=0.01)
    for i, x in enumerate((-5.6, -1.9, 1.9, 5.6)):
        coluna("baliza", x, -6.3, z0, 0.1, 1.2, madeira, 6, bevel=0)
        coluna("baliza_ponta", x, -6.3, z0 + 1.2, 0.12, 0.3, latao, 6, bevel=0)
    tambor(-6.0, 1.0, z0, verde, escuro)
    tambor(-5.4, 0.6, z0, verde, escuro)
    return juntar("predio_artillery")


# ---------------------------------------------------------------- fábrica de tanques
def predio_tankfactory():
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
    # galpão principal de tijolo
    gx, gy, gw, gd, gh = -1.4, 2.5, 10.6, 8.6, 4.6
    fy = gy - gd / 2
    bloco("alicerce", gx, gy, z0, gw + 0.3, gd + 0.3, 0.4, concreto, 0.05)
    bloco("galpao", gx, gy, z0 + 0.4, gw, gd, gh, tijolo, 0.08)
    zt = z0 + 0.4 + gh
    bloco("cornija", gx, gy, zt - 0.3, gw + 0.2, gd + 0.2, 0.3, creme, 0.04)
    # telhado em dente de serra: 3 dentes com a face de vidro voltada para a frente
    nd = 3
    dd = gd / nd
    ha = 1.9
    for i in range(nd):
        y0 = fy + i * dd
        w = gw / 2
        vs = [(-w, 0, 0), (w, 0, 0), (w, 0, ha), (-w, 0, ha), (-w, dd, 0), (w, dd, 0)]
        fs = [(0, 1, 2, 3), (3, 2, 5, 4), (0, 3, 4), (1, 5, 2), (0, 4, 5, 1)]
        malha("dente", vs, fs, telha, pos=(gx, y0, zt), bevel=0.04)
        caixa("claraboia", (gx, y0 - 0.04, zt + ha / 2 + 0.05), (gw - 0.6, 0.1, ha - 0.5), vidro, 0)
        for k in range(7):
            caixa("caixilho", (gx - gw / 2 + 0.3 + k * (gw - 0.6) / 6, y0 - 0.09, zt + ha / 2 + 0.05),
                  (0.1, 0.08, ha - 0.5), escuro, 0)
        # empenas de tijolo nas laterais do dente
        for sx in (-1, 1):
            malha("empena", [(0, 0, 0), (0, 0, ha), (0, dd, 0)], [(0, 1, 2)], tijolo,
                  pos=(gx + sx * (w + 0.01), y0, zt), bevel=0)
    # fachada: pilastras creme, portão grande de correr com faixas de aviso
    for i in range(5):
        x = gx - gw / 2 + 0.2 + i * (gw - 0.4) / 4
        if abs(x - gx) < 1:
            continue
        bloco("pilastra", x, fy - 0.08, z0 + 0.4, 0.45, 0.25, gh - 0.3, creme, 0.04)
    pw, ph = 4.8, 3.7
    caixa("portal", (gx, fy - 0.06, z0 + 0.4 + ph / 2 + 0.15), (pw + 0.6, 0.14, ph + 0.3), creme, 0.04)
    caixa("portao", (gx, fy - 0.14, z0 + 0.4 + ph / 2), (pw, 0.12, ph), escuro, 0.03)
    for k in range(6):
        caixa("nervura", (gx - pw / 2 + 0.4 + k * (pw - 0.8) / 5, fy - 0.22, z0 + 0.4 + ph / 2), (0.1, 0.06, ph - 0.2), verde, 0)
    for k in range(9):
        caixa("faixa_aviso", (gx - pw / 2 + 0.25 + k * (pw - 0.5) / 8, fy - 0.16, z0 + 0.4 + ph + 0.33),
              (0.32, 0.1, 0.36), amarelo if k % 2 == 0 else escuro, 0, rot=(0, math.radians(30), 0))
    caixa("verga", (gx, fy - 0.12, z0 + 0.4 + ph + 0.33), (pw + 0.4, 0.06, 0.48), escuro, 0.02)
    for x in (gx - 4.2, gx + 4.2):
        janela(x, fy, z0 + 2.9, 0.9, 1.6, vidro, creme)
    # janelas altas nas laterais (lado +X visível)
    for y in (gy - 2.6, gy, gy + 2.6):
        janela(y, gx + gw / 2, z0 + 3.2, 1.4, 1.2, vidro, creme, eixo="y", n=1)
    # trilhos saindo do portão
    for sx in (-1, 1):
        caixa("trilho", (gx + sx * 1.4, fy - 2.6, z0 + 0.03), (0.12, 5.0, 0.06), escuro, 0)

    # escritório anexo à direita, mais baixo, com telhado de duas águas
    ox, oy, ow, od, oh = 5.6, 0.2, 2.6, 4.4, 3.0
    bloco("escritorio", ox, oy, z0, ow, od, oh, creme, 0.06)
    bloco("escritorio_base", ox, oy, z0, ow + 0.15, od + 0.15, 0.5, tijolo, 0.04)
    telhado("escritorio_teto", ox, oy, z0 + oh, ow + 0.1, od + 0.1, 1.1, tijolo, beiral=0.2)
    janela(ox + 0.55, oy - od / 2, z0 + 1.9, 0.7, 1.0, vidro, tijolo)
    for y in (oy - 1.2, oy + 1.2):
        janela(y, ox + ow / 2, z0 + 1.9, 0.8, 1.0, vidro, tijolo, eixo="y", n=1)
    caixa("porta_esc", (ox - 0.55, oy - od / 2 - 0.06, z0 + 1.3), (0.8, 0.12, 1.6), escuro, 0.02)

    # chaminé alta de tijolo no fundo à direita
    coluna("chamine_base", 5.4, 5.2, z0, 1.0, 1.0, concreto, 10, bevel=0.04)
    coluna("chamine", 5.4, 5.2, z0 + 1.0, 0.75, 9.6, tijolo, 12, bevel=0.02, raio2=0.55)
    for h in (4.0, 7.5):
        coluna("chamine_cinta", 5.4, 5.2, z0 + h, 0.75 - 0.2 * (h - 1.0) / 9.6 + 0.07, 0.25, creme, 12, bevel=0)
    coluna("chamine_boca", 5.4, 5.2, z0 + 10.6, 0.68, 0.4, escuro, 12, bevel=0.02)

    # guindaste de torre treliçada amarela no canto da frente, com a lança sobre o pátio
    cxg, cyg = -5.75, -5.9
    bloco("guindaste_base", cxg, cyg, z0, 1.3, 1.3, 0.4, concreto, 0.06)
    hg = 6.6
    zb = z0 + 0.4
    for sx in (-1, 1):
        for sy in (-1, 1):
            bloco("montante", cxg + sx * 0.35, cyg + sy * 0.35, zb, 0.14, 0.14, hg, amarelo, 0.02)
    for k in range(5):
        h = zb + 0.65 + k * 1.3
        for sy in (-1, 1):
            cx("diagonal", (cxg, cyg + sy * 0.35, h), (0.08, 0.08, 1.35), amarelo, 0, rot=(0, (-1) ** k * 0.62, 0))
        for sx in (-1, 1):
            cx("diagonal", (cxg + sx * 0.35, cyg, h), (0.08, 0.08, 1.35), amarelo, 0, rot=((-1) ** k * 0.62, 0, 0))
    zt_g = zb + hg
    bloco("cabine", cxg + 0.55, cyg - 0.3, zt_g - 0.9, 0.8, 0.9, 0.85, escuro, 0.04)
    caixa("cabine_vidro", (cxg + 0.96, cyg - 0.3, zt_g - 0.45), (0.05, 0.6, 0.4), vidro, 0)
    bloco("giro", cxg, cyg, zt_g, 1.0, 1.0, 0.25, escuro, 0.03)
    # lança para +X e contralança curta com contrapeso
    for dy in (-0.22, 0.22):
        caixa("lanca", (cxg + 2.4, cyg + dy, zt_g + 0.4), (7.0, 0.12, 0.3), amarelo, 0.02)
    for k in range(9):
        caixa("lanca_trave", (cxg - 0.95 + k * 0.85, cyg, zt_g + 0.4), (0.08, 0.5, 0.08), amarelo, 0)
    bloco("contrapeso", cxg - 0.72, cyg, zt_g + 0.05, 0.7, 0.8, 0.7, concreto, 0.05)
    coluna("pico", cxg, cyg, zt_g + 0.25, 0.08, 1.4, amarelo, 6, bevel=0, raio2=0.04)
    for xe in (cxg + 5.6, cxg - 0.72):
        dx, dz = xe - cxg, (zt_g + 0.55) - (zt_g + 1.6)
        L = math.hypot(dx, dz)
        cilindro("tirante", ((cxg + xe) / 2, cyg, (zt_g + 1.6 + zt_g + 0.55) / 2), 0.025, L, escuro, 4,
                 rot=(0, math.atan2(dx, dz), 0), bevel=0)
    # carrinho, cabo, gancho e uma peça de motor pendurada
    hx_ = cxg + 2.7
    bloco("carrinho", hx_, cyg, zt_g + 0.05, 0.5, 0.55, 0.25, escuro, 0.03)
    coluna("cabo", hx_, cyg, z0 + 3.2, 0.03, zt_g - z0 - 3.15, escuro, 4, bevel=0)
    toro("gancho", (hx_, cyg, z0 + 3.1), 0.16, 0.05, escuro, rot=(math.pi / 2, 0, 0))
    for sx in (-1, 1):
        cx("linga", (hx_ + sx * 0.3, cyg, z0 + 2.75), (0.03, 0.03, 0.75), escuro, 0, rot=(0, sx * 0.45, 0))
    cx("motor", (hx_, cyg, z0 + 2.15), (1.2, 0.8, 0.6), telha, 0.06, seg=2)
    cilindro("motor_polia", (hx_ + 0.62, cyg, z0 + 2.15), 0.22, 0.12, escuro, 10, rot=(0, math.pi / 2, 0), bevel=0)

    # tanque pronto saindo da fábrica, na diagonal, e chapas de aço empilhadas
    montar(lambda: tanque(verde, escuro, escuro, 0.95), -2.0, -4.0, z0, math.radians(-28))
    for k in range(4):
        cx("chapa", (4.6, -4.8, z0 + 0.08 + k * 0.16), (2.0, 1.3, 0.14), telha, 0.02, rot=(0, 0, 0.05 * k))
    tambor(-6.2, -2.4, z0, verde, escuro)
    tambor(-5.5, -2.5, z0, amarelo, escuro)
    tambor(-6.0, -3.1, z0, verde, escuro)
    return juntar("predio_tankfactory")


# ---------------------------------------------------------------- posto de defesa (muralha)
def predio_defense():
    concreto = mat("concreto", "#a19d8f", 0.9)
    terra = mat("terra", "#8f7a5a", 1.0)
    saco = mat("saco", "#b9a77a", 1.0)
    madeira = mat("madeira", "#6b4a2a", 0.8)
    metal = mat("metal", "#3a3a36", 0.4, 0.6)
    oliva = mat("oliva", "#5c6b4a", 0.6, 0.2)
    escuro = mat("escuro", "#16181a", 0.8)
    concreto2 = mat("concreto2", "#7d796c", 0.9)

    # aterro comprido ao longo de Y (8 × 17)
    malha("aterro", [(-4, -8.5, 0), (4, -8.5, 0), (4, 8.5, 0), (-4, 8.5, 0), (-3.7, -8.2, 0.45),
                     (3.7, -8.2, 0.45), (3.7, 8.2, 0.45), (-3.7, 8.2, 0.45)],
          [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (3, 2, 1, 0)], terra, bevel=0.05)
    z0 = 0.45

    # casamata principal de concreto, cantos bem chanfrados e laje grossa
    bx, by, bw, bd, bh = -0.9, -0.6, 4.6, 7.0, 2.7
    bloco("casamata_base", bx, by, z0, bw + 0.5, bd + 0.5, 0.5, concreto2, 0.15)
    bloco("casamata", bx, by, z0 + 0.5, bw, bd, bh, concreto, 0.3)
    zt = z0 + 0.5 + bh
    bloco("laje", bx, by, zt, bw + 0.8, bd + 0.8, 0.55, concreto, 0.2)
    # seteiras com aba no lado +X (para fora) e na frente
    for y in (by - 2.3, by, by + 2.3):
        caixa("seteira", (bx + bw / 2 + 0.02, y, z0 + 2.0), (0.12, 1.3, 0.32), escuro, 0.02)
        caixa("aba", (bx + bw / 2 + 0.2, y, z0 + 2.32), (0.4, 1.6, 0.14), concreto2, 0.04)
    caixa("seteira", (bx, by - bd / 2 - 0.02, z0 + 2.0), (1.4, 0.12, 0.32), escuro, 0.02)
    caixa("aba", (bx, by - bd / 2 - 0.2, z0 + 2.32), (1.7, 0.4, 0.14), concreto2, 0.04)
    # porta blindada no fundo, lado -X
    caixa("porta", (bx - bw / 2 - 0.03, by + 2.2, z0 + 1.4), (0.12, 1.0, 1.8), metal, 0.03)
    caixa("porta_moldura", (bx - bw / 2 - 0.01, by + 2.2, z0 + 1.5), (0.1, 1.3, 2.1), concreto2, 0.03)
    # torre de metralhadora girando sobre a laje
    tx, ty = bx + 0.2, by - 1.0
    coluna("torre_base", tx, ty, zt + 0.55, 1.3, 0.45, concreto2, 16, bevel=0.06)
    coluna("torre", tx, ty, zt + 1.0, 1.1, 0.55, oliva, 14, bevel=0.06, raio2=0.95)
    esfera("cupula", (tx, ty, zt + 1.55), 0.95, oliva, 14, 8, meia=True)
    for dy in (-0.25, 0.25):
        cilindro("cano", (tx + 1.6, ty + dy, zt + 1.4), 0.09, 1.9, metal, 8, rot=(0, math.pi / 2, 0), bevel=0)
    cilindro("escotilha", (tx - 0.2, ty, zt + 2.45), 0.32, 0.12, metal, 10)
    # ninho de sacos de areia no fundo da laje com antena
    sacos(bx - 1.6, by + 1.4, bx + 1.6, by + 1.4, zt + 0.55, saco, camadas=2)
    sacos(bx + 1.6, by + 1.4, bx + 1.6, by + 3.4, zt + 0.55, saco, camadas=2)
    coluna("antena", bx - 1.6, by + 3.2, zt + 0.55, 0.04, 2.6, metal, 5, bevel=0)
    caixote(bx - 0.6, by + 2.6, zt + 0.55, 0.8, madeira, oliva)
    # respiros e escotilha na laje
    for (vx, vy) in ((bx - 1.5, by - 2.6), (bx + 1.4, by - 2.9)):
        coluna("respiro", vx, vy, zt + 0.55, 0.16, 0.6, metal, 8, bevel=0)
        coluna("respiro_chapeu", vx, vy, zt + 1.15, 0.28, 0.12, metal, 8, bevel=0, raio2=0.1)
    cx("escotilha_laje", (bx - 1.4, by + 0.2, zt + 0.6), (0.9, 0.9, 0.1), metal, 0.03)
    # faixas de camuflagem pintadas nas paredes
    for (y, z, l) in ((by - 1.4, z0 + 1.1, 1.6), (by + 1.5, z0 + 2.6, 2.0), (by + 2.9, z0 + 1.0, 1.0)):
        cx("camuflagem", (bx + bw / 2 + 0.01, y, z), (0.04, l, 0.5), oliva, 0.0, rot=(0.25, 0, 0))

    # casamata redonda pequena na frente (-Y), com anel de sacos
    px, py = 0.2, -6.4
    coluna("fortim", px, py, z0, 1.6, 1.7, concreto, 8, bevel=0.12)
    coluna("fortim_teto", px, py, z0 + 1.7, 1.85, 0.4, concreto2, 8, bevel=0.1)
    for k in range(4):
        a = -math.pi / 2 + (k - 1.5) * 0.7
        caixa("seteira", (px + math.cos(a) * 1.55, py + math.sin(a) * 1.55, z0 + 1.2), (0.12, 0.7, 0.22), escuro, 0.0,
              rot=(0, 0, a))
    anel_sacos(px, py, 2.1, z0, saco, camadas=1, abertura=math.pi / 2)

    # torre de vigia no fundo (+Y) com holofote
    torre_vigia(-1.6, 5.9, z0, 5.8, madeira, oliva, madeira, metal)
    # sacos de areia ao longo do lado de fora (+X)
    sacos(2.6, -4.6, 2.6, 4.2, z0, saco, camadas=2)
    # arame farpado na borda de fora (+X) e na frente
    arame(3.5, -8.0, 3.5, 8.0, z0, madeira, metal)
    arame(-3.4, -8.0, 2.8, -8.0, z0, madeira, metal)

    # ouriços tcheco (obstáculos anticarro) na frente
    def ourico():
        for r in ((0.6, 0, 0), (0, 0.6, 1.2), (0, -0.6, 2.4)):
            cx("viga", (0, 0, 0.55), (0.14, 0.14, 1.5), metal, 0.02, rot=(r[0] + 0.6, r[1] + 0.2, r[2]))
    for x, y, r in ((-2.6, -7.6, 0.2), (-1.4, -7.8, 0.9), (2.0, -7.6, 0.5)):
        montar(ourico, x, y, z0, r)
    # caixotes e tambores ao lado da porta
    caixote(-3.2, 2.6, z0, 0.9, madeira, oliva, rz=0.2)
    tambor(-3.3, 0.6, z0, oliva, metal)
    return juntar("predio_defense")


# ---------------------------------------------------------------- centro de comando
def predio_command():
    pedra = mat("pedra", "#8f8a7c", 0.9)
    tijolo = mat("tijolo", "#a0583a", 0.85)
    oliva = mat("oliva", "#6b7448", 0.8)
    creme = mat("creme", "#e9dfc2", 0.7)
    metal = mat("metal", "#c0c4c8", 0.35, 0.7)
    vidro = mat("vidro", "#2b3440", 0.2, 0.3)
    saco = mat("saco", "#b9a77a", 1.0)
    verde = mat("verde", "#4f5a3a", 0.6, 0.1)

    bloco("base", 0, 0, 0, 14, 14, 0.35, pedra, 0.1)
    z0 = 0.35
    # prédio principal: térreo de tijolo, andar de cima verde-oliva, laje plana com platibanda
    bx, by, bw, bd = -0.6, 2.0, 10.2, 6.2
    h1, h2 = 3.0, 2.8
    fy = by - bd / 2
    bloco("alicerce", bx, by, z0, bw + 0.4, bd + 0.4, 0.5, pedra, 0.06)
    bloco("terreo", bx, by, z0 + 0.5, bw, bd, h1, tijolo, 0.06)
    za = z0 + 0.5 + h1
    bloco("cinta", bx, by, za, bw + 0.35, bd + 0.35, 0.3, creme, 0.05)
    bloco("andar", bx, by, za + 0.3, bw, bd, h2, oliva, 0.06)
    zt = za + 0.3 + h2
    bloco("platibanda", bx, by, zt, bw + 0.4, bd + 0.4, 0.55, creme, 0.06)
    bloco("laje", bx, by, zt + 0.1, bw - 0.3, bd - 0.3, 0.5, pedra, 0.02)
    # torre central da entrada, mais alta
    bloco("torre_entrada", bx, fy + 0.2, z0 + 0.5, 3.2, 1.2, h1 + h2 + 0.6, creme, 0.06)
    bloco("torre_topo", bx, fy + 0.2, zt + 0.3, 3.5, 1.5, 0.5, oliva, 0.05)
    caixa("porta", (bx, fy - 0.42, z0 + 0.5 + 1.1), (1.4, 0.12, 2.2), vidro, 0.03)
    caixa("porta_divisao", (bx, fy - 0.5, z0 + 0.5 + 1.1), (0.08, 0.06, 2.2), creme, 0)
    janela(bx, fy - 0.4, za + 1.6, 1.4, 1.5, vidro, oliva)
    # marquise com colunas sobre a escada
    bloco("marquise", bx, fy - 1.3, z0 + 3.0, 3.6, 1.9, 0.3, creme, 0.05)
    bloco("marquise_borda", bx, fy - 1.3, z0 + 3.3, 3.7, 2.0, 0.12, oliva, 0.03)
    for sx in (-1, 1):
        coluna("pilar", bx + sx * 1.5, fy - 2.0, z0 + 0.5, 0.16, 2.5, creme, 10, bevel=0)
    for i in range(3):
        bloco("degrau", bx, fy - 1.0 - i * 0.4, z0, 3.0 + i * 0.3, 0.6 + 0.0, 0.5 - i * 0.16, pedra, 0.03)
    # janelas: térreo e andar
    for x in (bx - 4.0, bx - 2.6, bx + 2.6, bx + 4.0):
        janela(x, fy, z0 + 2.0, 0.8, 1.2, vidro, creme)
        janela(x, fy, za + 1.6, 0.8, 1.2, vidro, creme)
    for y in (by - 1.6, by, by + 1.6):
        janela(y, bx + bw / 2, z0 + 2.0, 0.8, 1.2, vidro, creme, eixo="y", n=1)
        janela(y, bx + bw / 2, za + 1.6, 0.8, 1.2, vidro, creme, eixo="y", n=1)

    # no telhado: sala de rádio, mastro treliçado com estais, antenas e radar
    rx, ry = bx - 2.8, by + 1.2
    bloco("sala_radio", rx, ry, zt + 0.6, 2.6, 2.2, 1.5, oliva, 0.05)
    bloco("sala_radio_teto", rx, ry, zt + 2.1, 2.9, 2.5, 0.2, creme, 0.03)
    janela(rx, ry - 1.1, zt + 1.4, 0.9, 0.6, vidro, creme, travessa=False)
    # mastro treliçado (três montantes + travessas)
    mx, my = bx - 2.8, by + 1.2
    zm = zt + 2.3
    altm = 10.9 - zm
    r = 0.32
    pts = [(mx + r * math.cos(a), my + r * math.sin(a)) for a in (0.3, 0.3 + math.tau / 3, 0.3 + 2 * math.tau / 3)]
    for (px, py) in pts:
        coluna("montante", px, py, zm, 0.04, altm, metal, 4, bevel=0)
    nseg = 6
    for k in range(nseg):
        h = zm + (k + 0.5) * altm / nseg
        for j in range(3):
            a, b = pts[j], pts[(j + 1) % 3]
            ang = math.atan2(b[1] - a[1], b[0] - a[0])
            caixa("trelica", ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, h), (r * 1.73, 0.04, 0.04), metal, 0, rot=(0, 0, ang))
    coluna("ponta", mx, my, zm + altm, 0.03, 0.9, metal, 4, bevel=0)
    esfera("luz", (mx, my, zm + altm + 0.95), 0.13, tijolo, 8, 5)
    for a in (0.5, 0.5 + math.tau / 3, 0.5 + 2 * math.tau / 3):
        caixa("antena_braco", (mx + math.cos(a) * 0.5, my + math.sin(a) * 0.5, zm + altm * 0.8), (1.0, 0.04, 0.04),
              metal, 0, rot=(0, 0, a))
    # estais finos do topo até a laje
    for a in (1.0, 1.0 + math.tau / 3, 1.0 + 2 * math.tau / 3):
        ex, ey = mx + math.cos(a) * 2.2, my + math.sin(a) * 1.6
        ztop = zm + altm * 0.7
        dx, dy, dz = mx - ex, my - ey, ztop - (zt + 0.6)
        L = math.sqrt(dx * dx + dy * dy + dz * dz)
        inc = math.acos(dz / L)
        az = math.atan2(dy, dx)
        cilindro("estai", ((mx + ex) / 2, (my + ey) / 2, (ztop + zt + 0.6) / 2), 0.015, L, metal, 4,
                 rot=(0, inc, az), bevel=0)
    # caixas de ventilação e claraboia na laje
    for (vx, vy) in ((bx + 0.2, by - 1.2), (bx - 0.6, by - 0.9)):
        bloco("ventilacao", vx, vy, zt + 0.6, 0.6, 0.6, 0.45, metal, 0.04)
    bloco("claraboia", bx + 0.8, by + 0.9, zt + 0.6, 1.4, 1.0, 0.25, creme, 0.04)
    caixa("claraboia_vidro", (bx + 0.8, by + 0.9, zt + 0.86), (1.1, 0.7, 0.04), vidro, 0)
    # antenas de chicote
    for (ax, ay, h) in ((bx + 0.6, by + 2.2, 3.2), (bx + 1.4, by + 2.4, 2.4)):
        coluna("chicote", ax, ay, zt + 0.6, 0.03, h, metal, 4, bevel=0)
        coluna("chicote_base", ax, ay, zt + 0.6, 0.1, 0.2, verde, 6, bevel=0)
    # radar parabólico apontado para a frente/cima
    dx_, dy_ = bx + 3.2, by + 0.6
    bloco("radar_base", dx_, dy_, zt + 0.6, 1.2, 1.2, 0.5, verde, 0.05)
    coluna("radar_eixo", dx_, dy_, zt + 1.1, 0.14, 0.9, metal, 8, bevel=0)
    # o cone tem a boca larga em -Z local; girado em X por -(90° + el) a boca fica para -Y e para cima
    el = math.radians(35)
    a = -(math.pi / 2 + el)
    m_ = (0, -math.cos(el), math.sin(el))
    c = (dx_, dy_ + 0.2, zt + 2.3)

    def ao_longo(t):
        return (c[0], c[1] + m_[1] * t, c[2] + m_[2] * t)
    bpy.ops.mesh.primitive_cone_add(vertices=20, radius1=1.35, radius2=0.3, depth=0.5, location=c, rotation=(a, 0, 0))
    o = bpy.context.object
    o.name = "radar_prato"
    aplicar(o, metal, 0.02)
    cilindro("radar_aro", ao_longo(0.25), 1.4, 0.1, verde, 20, rot=(a, 0, 0), bevel=0)
    cilindro("radar_haste", ao_longo(0.7), 0.04, 0.9, metal, 6, rot=(a, 0, 0), bevel=0)
    esfera("radar_cabeca", ao_longo(1.15), 0.13, verde, 8, 5)

    # sacos de areia ao lado da escada e ninho de metralhadora à esquerda da frente
    for sx in (-1, 1):
        sacos(bx + sx * 2.2, fy - 1.9, bx + sx * 4.4, fy - 1.9, z0, saco, camadas=2)
    anel_sacos(-5.0, -5.0, 1.3, z0, saco, camadas=2, abertura=math.pi / 2)
    cx("tripe", (-5.0, -5.0, z0 + 0.55), (0.1, 0.1, 0.5), verde, 0)
    cilindro("metralhadora", (-5.0, -5.4, z0 + 0.85), 0.07, 1.1, verde, 8, rot=(math.radians(80), 0, 0), bevel=0)
    # jipe estacionado na frente à direita e tambores de combustível
    montar(lambda: jipe(verde, vidro, vidro, 1.0), 4.3, -3.9, z0, math.radians(-30))
    tambor(6.0, -1.4, z0, verde, vidro)
    tambor(6.0, -0.7, z0, verde, vidro)
    tambor(5.4, -1.1, z0, tijolo, vidro)
    # gerador ao lado do prédio
    bloco("gerador", 5.8, 3.2, z0, 1.2, 2.0, 1.1, verde, 0.06)
    coluna("escape", 5.6, 3.9, z0 + 1.1, 0.08, 0.6, vidro, 6, bevel=0)
    # postes de luz na frente
    for x in (-3.0, 2.2):
        coluna("poste", x, -6.2, z0, 0.07, 3.0, vidro, 6, bevel=0)
        caixa("braco", (x, -6.0, z0 + 3.0), (0.06, 0.5, 0.06), vidro, 0)
        coluna("luminaria", x, -5.75, z0 + 2.75, 0.22, 0.25, metal, 8, bevel=0, raio2=0.08)
    return juntar("predio_command")


MODELOS = {
    "predio_barracks": predio_barracks,
    "predio_artillery": predio_artillery,
    "predio_tankfactory": predio_tankfactory,
    "predio_defense": predio_defense,
    "predio_command": predio_command,
}
