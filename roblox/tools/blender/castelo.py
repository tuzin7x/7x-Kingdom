# 7x Kingdom — peças de castelo no estilo dos jogos de estratégia para celular: pedra chanfrada em blocos com
# variação de tom, torres redondas com telhado cônico, ameias, frisos e remates dourados, estandartes, janelas
# com luz quente, portão em arco, escadarias e jardins. Usado pelo QG (predios/qg_niveis.py), pela muralha da
# cidade (predios/muralha.py) e pelos Fortes/Capital do mapa (mapa/fortes_castelo.py).
# Convenções de base.py: frente em -Y, chão em z = 0, uma peça por material. Materiais fixos (8 no máximo):
#   pedra, pedra_escura, pedra_clara, telhado (repintado com a cor do dono; também nos estandartes),
#   ouro, madeira, luz (janelas: vira Neon no jogo) e verde (jardins).
import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

from base import caixa, cilindro, coluna, esfera, malha, mat


# ---------------------------------------------------------------- materiais
def paleta(telhado="#2f62b8"):
    """Os oito materiais do estilo. telhado = cor padrão dos telhados e estandartes (o jogo repinta)."""
    return {
        "pedra": mat("pedra", "#dcc8a0", 0.85),
        "pedra2": mat("pedra_escura", "#a98f6c", 0.9),
        "pedra3": mat("pedra_clara", "#f1e5c8", 0.8),
        "telhado": mat("telhado", telhado, 0.6),
        "ouro": mat("ouro", "#f0c04a", 0.3, 0.85),
        "madeira": mat("madeira", "#6e4526", 0.8),
        "luz": mat("luz", "#ffbf52", 0.4, 0.0, 1.2),
        "verde": mat("verde", "#5f9a3c", 0.9),
    }


# ---------------------------------------------------------------- utilidades
# modo leve (objetos do mapa, vistos de longe): detalhes pequenos sem chanfro e metade dos blocos na fachada
LEVE = {"on": False}


def leve(on=True):
    LEVE["on"] = on


def cx(nome, pos, tam, m, bevel=0.04, rot=(0, 0, 0), seg=1):
    """Caixa com chanfro de um segmento (poupa triângulos nos detalhes repetidos)."""
    if LEVE["on"] and max(tam) < 3.0:
        bevel = 0
    o = caixa(nome, pos, tam, m, bevel, rot)
    for md in o.modifiers:
        md.segments = seg
    return o


def bx(nome, x, y, z0, sx, sy, sz, m, bevel=0.06, rz=0.0):
    """Caixa apoiada em z0, chanfro de um segmento."""
    return cx(nome, (x, y, z0 + sz / 2), (sx, sy, sz), m, bevel, rot=(0, 0, rz))


def cil(nome, x, y, z0, r, h, m, lados=16, bevel=0.0, r2=None):
    """Cilindro em pé apoiado em z0 (sem chanfro por padrão: barato)."""
    return coluna(nome, x, y, z0, r, h, m, lados, bevel=bevel, raio2=r2)


def montar(func, x, y, z=0.0, rz=0.0):
    """Roda func() (monta algo na origem, frente para -Y) e move/gira tudo o que ela criou."""
    antes = set(bpy.context.scene.objects)
    func()
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, "Z")
    for o in list(bpy.context.scene.objects):
        if o not in antes:
            o.matrix_world = M @ o.matrix_world


def girar_novos(antes, x, y, rz):
    """Gira em torno de (x, y) os objetos criados depois de 'antes'."""
    M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Translation((-x, -y, 0))
    for o in list(bpy.context.scene.objects):
        if o not in antes:
            o.matrix_world = M @ o.matrix_world


def _normais(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    return o


def tronco(nome, x, y, z0, w0, d0, w1, d1, h, m, bevel=0.06):
    """Pirâmide truncada retangular (talude, pódio)."""
    vs = [(-w0 / 2, -d0 / 2, 0), (w0 / 2, -d0 / 2, 0), (w0 / 2, d0 / 2, 0), (-w0 / 2, d0 / 2, 0),
          (-w1 / 2, -d1 / 2, h), (w1 / 2, -d1 / 2, h), (w1 / 2, d1 / 2, h), (-w1 / 2, d1 / 2, h)]
    fs = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return _normais(malha(nome, vs, fs, m, (x, y, z0), 0.0, bevel))


def piramide(nome, x, y, z0, larg, prof, alt, m, beiral=0.3):
    """Telhado em pirâmide (quatro águas até a ponta)."""
    w, d = larg / 2 + beiral, prof / 2 + beiral
    vs = [(-w, -d, 0), (w, -d, 0), (w, d, 0), (-w, d, 0), (0, 0, alt)]
    fs = [(3, 2, 1, 0), (0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)]
    return _normais(malha(nome, vs, fs, m, (x, y, z0), 0.0, 0.03))


def duas_aguas(nome, x, y, z0, larg, prof, alt, m, beiral=0.3, eixo="x"):
    """Telhado de duas águas maciço. eixo='x': cumeeira ao longo de X (empenas nas laterais)."""
    w, d = larg / 2 + beiral, prof / 2 + beiral
    if eixo == "x":
        vs = [(-w, -d, 0), (w, -d, 0), (w, d, 0), (-w, d, 0), (-w, 0, alt), (w, 0, alt)]
        fs = [(3, 2, 1, 0), (0, 1, 5, 4), (2, 3, 4, 5), (1, 2, 5), (3, 0, 4)]
    else:
        vs = [(-w, -d, 0), (w, -d, 0), (w, d, 0), (-w, d, 0), (0, -d, alt), (0, d, alt)]
        fs = [(3, 2, 1, 0), (1, 2, 5, 4), (3, 0, 4, 5), (0, 1, 4), (2, 3, 5)]
    return _normais(malha(nome, vs, fs, m, (x, y, z0), 0.0, 0.03))


# ---------------------------------------------------------------- pedra em blocos
def blocos_face(P, x0, x1, z0, z1, y, rng, eixo="x", n=-1, dens=0.32, curso=0.62):
    """Blocos salientes espalhados numa fachada (variação de tom): fachada plana em y (eixo='x', normal n·Y)
    ou em x (eixo='y', normal n·X). Fileiras desencontradas como alvenaria."""
    fila = 0
    z = z0 + 0.08
    while z + curso * 0.8 < z1:
        u = x0 + (0.5 if fila % 2 else 0.0) * 1.1
        while u < x1 - 0.5:
            L = rng.uniform(0.9, 1.6)
            if rng.random() < dens:
                lo, hi = max(u, x0 + 0.1), min(u + L - 0.08, x1 - 0.1)
                if hi - lo > 0.45:
                    m = P["pedra2"] if rng.random() < 0.55 else P["pedra3"]
                    c, w = (lo + hi) / 2, hi - lo
                    if eixo == "x":
                        cx("bloco", (c, y + n * 0.04, z + curso / 2), (w, 0.12, curso - 0.08), m, 0.035)
                    else:
                        cx("bloco", (y + n * 0.04, c, z + curso / 2), (0.12, w, curso - 0.08), m, 0.035)
            u += L
        z += curso
        fila += 1


def cunhais(P, x, y, z0, z1, sx=1, sy=-1, larg=0.7):
    """Pedras de canto alternadas (comprida/curta) numa quina (x, y) — dá cara de alvenaria."""
    z, k = z0, 0
    while z + 0.6 < z1:
        a = larg + (0.35 if k % 2 == 0 else 0.0)
        b = larg + (0.0 if k % 2 == 0 else 0.35)
        cx("cunhal", (x - sx * (a / 2 - 0.12), y + sy * 0.06, z + 0.3), (a, 0.24, 0.52), P["pedra2"], 0.05)
        cx("cunhal", (x + sx * 0.06, y - sy * (b / 2 - 0.12), z + 0.3), (0.24, b, 0.52), P["pedra2"], 0.05)
        z += 0.62
        k += 1


def bloco_pedra(P, nome, x, y, z0, sx, sy, sz, rng, faces="fd", dens=0.3, quinas=True, friso=True):
    """Corpo de pedra com rodapé, blocos salientes nas faces visíveis (f = frente -Y, d = direita +X,
    e = esquerda, t = fundo), cunhais e friso de cornija. Devolve o topo."""
    bx(nome, x, y, z0, sx, sy, sz, P["pedra"], 0.06)
    bx(nome + "_rodape", x, y, z0, sx + 0.3, sy + 0.3, 0.55, P["pedra2"], 0.06)
    if "f" in faces:
        blocos_face(P, x - sx / 2, x + sx / 2, z0 + 0.6, z0 + sz - 0.3, y - sy / 2, rng, "x", -1, dens)
    if "t" in faces:
        blocos_face(P, x - sx / 2, x + sx / 2, z0 + 0.6, z0 + sz - 0.3, y + sy / 2, rng, "x", 1, dens)
    if "d" in faces:
        blocos_face(P, y - sy / 2, y + sy / 2, z0 + 0.6, z0 + sz - 0.3, x + sx / 2, rng, "y", 1, dens)
    if "e" in faces:
        blocos_face(P, y - sy / 2, y + sy / 2, z0 + 0.6, z0 + sz - 0.3, x - sx / 2, rng, "y", -1, dens)
    if quinas:
        for qx, qy in ((-1, -1), (1, -1), (1, 1)):
            cunhais(P, x + qx * sx / 2, y + qy * sy / 2, z0 + 0.55, z0 + sz - 0.2, sx=qx, sy=qy)
    top = z0 + sz
    if friso:
        bx(nome + "_cornija", x, y, top - 0.05, sx + 0.45, sy + 0.45, 0.35, P["pedra3"], 0.06)
        bx(nome + "_friso", x, y, top - 0.38, sx + 0.12, sy + 0.12, 0.16, P["ouro"], 0.0)
        top += 0.3
    return top


def ameias_lin(P, x0, y0, x1, y1, z0, tam=0.7, alt=0.75, passo=1.3, prof=0.5, m=None):
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    n = max(1, int(round(L / passo)))
    rz = math.atan2(dy, dx)
    for i in range(n):
        f = (i + 0.5) / n
        cx("ameia", (x0 + dx * f, y0 + dy * f, z0 + alt / 2), (tam, prof, alt), m or P["pedra"], 0.05,
           rot=(0, 0, rz))
    return n


def parapeito(P, x, y, z0, sx, sy, alt=0.75, faces="fdet"):
    """Ameias em volta de um topo retangular (faces: f frente, d direita, e esquerda, t fundo)."""
    hx, hy = sx / 2 - 0.25, sy / 2 - 0.25
    if "f" in faces:
        ameias_lin(P, x - hx, y - hy, x + hx, y - hy, z0, alt=alt)
    if "t" in faces:
        ameias_lin(P, x - hx, y + hy, x + hx, y + hy, z0, alt=alt)
    if "e" in faces:
        ameias_lin(P, x - hx, y - hy + 1.0, x - hx, y + hy - 1.0, z0, alt=alt)
    if "d" in faces:
        ameias_lin(P, x + hx, y - hy + 1.0, x + hx, y + hy - 1.0, z0, alt=alt)


# ---------------------------------------------------------------- janelas, portas e estandartes
def _face(x, y, eixo, n):
    """Converte (u ao longo da fachada, v para fora, w altura) em coordenadas do mundo."""
    def p(u, v, w):
        return (u, y + n * v, w) if eixo == "x" else (y + n * v, u, w)

    def t(a, b, c):
        return (a, b, c) if eixo == "x" else (b, a, c)
    return p, t


def janela_arco(P, x, y, z, l, a, eixo="x", n=-1, moldura=True):
    """Janela em arco com luz quente: moldura de pedra clara, vidro aceso e peitoril. z = meio do retângulo."""
    p, t = _face(x, y, eixo, n)
    rot = (math.radians(90), 0, 0) if eixo == "x" else (0, math.radians(90), 0)
    if moldura:
        cx("jan_moldura", p(x, 0.05, z), t(l + 0.3, 0.12, a + 0.1), P["pedra3"], 0.03)
        cilindro("jan_moldura", p(x, 0.05, z + a / 2), (l + 0.3) / 2, 0.12, P["pedra3"], 10, rot=rot, bevel=0)
        cx("jan_peitoril", p(x, 0.12, z - a / 2 - 0.08), t(l + 0.5, 0.22, 0.14), P["pedra3"], 0.03)
    cx("jan_luz", p(x, 0.1, z), t(l, 0.1, a), P["luz"], 0)
    cilindro("jan_luz", p(x, 0.1, z + a / 2), l / 2, 0.1, P["luz"], 10, rot=rot, bevel=0)


def janelas_arco(P, x0, x1, nj, y, z, l, a, eixo="x", n=-1):
    for i in range(nj):
        janela_arco(P, x0 + (x1 - x0) * (i + 0.5) / nj, y, z, l, a, eixo, n)


def seteira(P, x, y, z, eixo="x", n=-1, a=0.9):
    p, t = _face(x, y, eixo, n)
    cx("seteira", p(x, 0.04, z), t(0.22, 0.1, a), P["luz"], 0)


def arco_pedra(P, x, y, zb, larg, prof, eixo="x", n=-1, k=9, esp=0.5):
    """Aduelas de um arco pleno (centro em zb, vão larg) alternando tons, com fecho dourado no alto."""
    r = larg / 2 + esp / 2
    corda = math.pi * r / k * 0.92
    for i in range(k):
        th = (i + 0.5) / k * math.pi
        m = P["ouro"] if i == k // 2 else (P["pedra2"] if i % 2 else P["pedra3"])
        u, w = x + math.cos(th) * r, zb + math.sin(th) * r
        if eixo == "x":
            cx("aduela", (u, y + n * 0.02, w), (esp, prof, corda), m, 0.04, rot=(0, -th, 0))
        else:
            cx("aduela", (y + n * 0.02, u, w), (prof, esp, corda), m, 0.04, rot=(th, 0, 0))


def portao_arco(P, x, y, z0, larg, alt, prof=0.6, eixo="x", n=-1, aberto=False):
    """Portão em arco: folha de madeira com ferragens douradas, arco de aduelas, soleira. alt = altura do
    ombro (o arco sobe mais larg/2)."""
    p, t = _face(x, y, eixo, n)
    rot = (math.radians(90), 0, 0) if eixo == "x" else (0, math.radians(90), 0)
    porta = P["madeira"]
    cx("portao_folha", p(x, 0.06, z0 + alt / 2), t(larg, 0.14, alt), porta, 0.02)
    cilindro("portao_folha", p(x, 0.06, z0 + alt), larg / 2, 0.14, porta, 14, rot=rot, bevel=0)
    if not aberto:
        for f in (-0.33, 0.0, 0.33):
            cx("portao_ferro", p(x, 0.15, z0 + alt * (0.5 + f)), t(larg * 0.96, 0.06, 0.12), P["ouro"], 0)
        cx("portao_meio", p(x, 0.15, z0 + (alt + larg / 2) / 2), t(0.1, 0.06, alt + larg / 2 - 0.1), P["madeira"], 0)
        esfera("portao_argola", p(x - 0.35, 0.2, z0 + alt * 0.5), 0.12, P["ouro"], 8, 4)
        esfera("portao_argola", p(x + 0.35, 0.2, z0 + alt * 0.5), 0.12, P["ouro"], 8, 4)
    # ombreiras e arco
    for s in (-1, 1):
        cx("portao_ombreira", p(x + s * (larg / 2 + 0.25), 0.03, z0 + alt / 2), t(0.5, prof, alt), P["pedra2"], 0.04)
    arco_pedra(P, x, y, z0 + alt, larg, prof, eixo, n)
    cx("portao_soleira", p(x, 0.35, z0 + 0.08), t(larg + 1.2, 0.8, 0.16), P["pedra3"], 0.03)


def estandarte(P, x, y, ztopo, l, a, eixo="x", n=-1, emblema=True):
    """Estandarte pendurado numa fachada: varão dourado, pano na cor do dono (material telhado) com ponta
    em V, barra e emblema dourados."""
    p, t = _face(x, y, eixo, n)
    rot = (0, math.radians(90), 0) if eixo == "x" else (math.radians(90), 0, 0)
    cilindro("est_varao", p(x, 0.22, ztopo), 0.07, l + 0.5, P["ouro"], 6, rot=rot, bevel=0)
    for s in (-1, 1):
        esfera("est_ponta", p(x + s * (l / 2 + 0.28), 0.22, ztopo), 0.11, P["ouro"], 6, 4)
    # pano: pentágono com ponta para baixo, com espessura
    e = 0.06
    h0 = a * 0.78
    pts = [(-l / 2, 0), (l / 2, 0), (l / 2, -h0), (0, -a), (-l / 2, -h0)]
    vs = []
    for v in (-e, e):
        for (u, w) in pts:
            vs.append(p(x + u, 0.2 + v, ztopo - 0.05 + w))
    fs = [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)]
    for i in range(5):
        j = (i + 1) % 5
        fs.append((i, i + 5, j + 5, j))
    _normais(malha("est_pano", vs, fs, P["telhado"], (0, 0, 0), 0.0, 0.0))
    cx("est_barra", p(x, 0.27, ztopo - 0.3), t(l, 0.04, 0.14), P["ouro"], 0)
    if emblema:
        o = cx("est_emblema", p(x, 0.28, ztopo - a * 0.48), t(l * 0.36, 0.05, l * 0.36), P["ouro"], 0.0)
        if eixo == "x":
            o.rotation_euler = (0, math.radians(45), 0)
        else:
            o.rotation_euler = (math.radians(45), 0, 0)


def bandeira(P, x, y, z0, alt, larg=1.6, rz=0.0):
    """Mastro dourado com galhardete ondulado (material telhado: pega a cor do dono)."""
    cil("mastro", x, y, z0, 0.06, alt, P["ouro"], 6)
    esfera("mastro_ponta", (x, y, z0 + alt + 0.08), 0.13, P["ouro"], 8, 4)
    h = larg * 0.55
    zt = z0 + alt - 0.1
    # pano em duas partes levemente dobradas (parece tremular)
    c, s = math.cos(rz), math.sin(rz)
    pts = []
    for (u, dv, w) in ((0, 0, 0), (larg * 0.5, 0.18, 0), (larg, -0.05, -h * 0.25), (larg, -0.05, -h * 0.75),
                       (larg * 0.5, 0.18, -h), (0, 0, -h)):
        pts.append((x + c * u - s * dv, y + s * u + c * dv, zt + w))
    vs = pts + [(px, py + 0.04, pz) for (px, py, pz) in pts]
    fs = [(0, 1, 4, 5), (1, 2, 3, 4), (11, 10, 7, 6), (10, 9, 8, 7), (0, 6, 7, 1), (1, 7, 8, 2), (2, 8, 9, 3),
          (3, 9, 10, 4), (4, 10, 11, 5), (5, 11, 6, 0)]
    _normais(malha("bandeira", vs, fs, P["telhado"], (0, 0, 0), 0.0, 0.0))


def escadaria(P, x, y, z0, z1, larg, passo=0.5, dy=-1, guardas=True):
    """Escadaria que desce de z1 (encostada em y) até z0, avançando no sentido dy; muretas com pinhas douradas."""
    n = max(2, int(round((z1 - z0) / 0.32)))
    hstep = (z1 - z0) / n
    for i in range(n):
        h = z1 - z0 - i * hstep
        bx("degrau", x, y + dy * (i + 0.5) * passo, z0, larg, passo + 0.02, h, P["pedra3"], 0.03)
    if guardas:
        comp = n * passo
        for s in (-1, 1):
            tronco("escada_mureta", x + s * (larg / 2 + 0.3), y + dy * comp / 2, z0, 0.6, comp, 0.6, comp,
                   z1 - z0 + 0.5, P["pedra2"], 0.04)
            cil("escada_pilar", x + s * (larg / 2 + 0.3), y + dy * (comp - 0.3), z0, 0.38, 1.1, P["pedra3"], 8, 0.03)
            esfera("escada_pinha", (x + s * (larg / 2 + 0.3), y + dy * (comp - 0.3), z0 + 1.35), 0.26, P["ouro"], 8, 5)
    return n * passo


# ---------------------------------------------------------------- torres
def telhado_conico(P, x, y, z0, r, alt, lados=16, ponta=True, mastro=0.0):
    """Cone de telhado com beiral largo, anel dourado na base e remate dourado. Devolve o topo."""
    cil("cone_beiral", x, y, z0 - 0.1, r + 0.25, 0.35, P["telhado"], lados, 0.0, r2=r + 0.05)
    cil("cone_teto", x, y, z0 + 0.25, r + 0.05, alt, P["telhado"], lados, 0.0, r2=0.03)
    cil("cone_friso", x, y, z0 - 0.22, r + 0.08, 0.14, P["ouro"], lados)
    topo = z0 + 0.25 + alt
    if ponta:
        esfera("cone_bola", (x, y, topo - 0.05), 0.2, P["ouro"], 8, 5)
        cil("cone_agulha", x, y, topo + 0.1, 0.08, 0.7, P["ouro"], 6, r2=0.0)
        topo += 0.8
    if mastro > 0:
        bandeira(P, x, y, topo - 0.2, mastro, rz=0.3)
    return topo


def torre_redonda(P, x, y, z0, r, h, lados=16, teto=True, teto_alt=None, janelas=2, mastro=1.6, ameias=False,
                  cintas=2, a_jan=-math.pi / 3):
    """Torre redonda: talude, corpo com cintas de pedra (fiadas), seteiras/janelas acesas viradas para a
    câmera, mísulas, parapeito e telhado cônico (ou ameias). Devolve o topo."""
    cil("torre_talude", x, y, z0, r * 1.16, 1.2, P["pedra2"], lados, 0.04, r2=r)
    cil("torre_corpo", x, y, z0 + 1.2, r, h - 1.2, P["pedra"], lados, 0.03)
    for i in range(cintas):
        zc = z0 + 1.2 + (h - 1.2) * (i + 1) / (cintas + 1)
        cil("torre_fiada", x, y, zc, r + 0.06, 0.22, P["pedra2"], lados)
    # janelas acesas na frente/direita
    for i in range(janelas):
        a = a_jan + (i - (janelas - 1) / 2) * 0.9
        zj = z0 + 1.2 + (h - 1.2) * (0.35 + 0.35 * (i % 2))
        px, py = x + math.cos(a) * (r - 0.02), y + math.sin(a) * (r - 0.02)
        antes = set(bpy.context.scene.objects)
        janela_arco(P, px, py, zj, 0.45, 0.8, "x", -1)
        girar_novos(antes, px, py, a + math.pi / 2)
    zt = z0 + h
    # mísulas (mata-cães) e parapeito
    cil("torre_misula", x, y, zt - 0.55, r, 0.55, P["pedra2"], lados, r2=r + 0.35)
    nm = max(8, int(r * 5))
    for i in range(nm):
        a = (i + 0.5) / nm * math.tau
        cx("misula", (x + math.cos(a) * (r + 0.12), y + math.sin(a) * (r + 0.12), zt - 0.5), (0.3, 0.28, 0.5),
           P["pedra3"], 0.0, rot=(0, 0, a))
    cil("torre_parapeito", x, y, zt, r + 0.38, 0.55, P["pedra"], lados, 0.03)
    cil("torre_friso", x, y, zt + 0.12, r + 0.41, 0.12, P["ouro"], lados)
    if teto:
        ta = teto_alt or r * 2.1
        return telhado_conico(P, x, y, zt + 0.55, r + 0.2, ta, lados, mastro=mastro)
    if ameias:
        n = max(6, int(r * 4))
        for i in range(n):
            a = (i + 0.5) / n * math.tau
            cx("ameia", (x + math.cos(a) * (r + 0.2), y + math.sin(a) * (r + 0.2), zt + 0.9), (0.4, 0.6, 0.7),
               P["pedra"], 0.04, rot=(0, 0, a))
    return zt + 0.55


def guarita(P, x, y, z0, r=0.7, h=1.6):
    """Torrinha (bartizana) pendurada numa quina: mísula cônica, corpo e cone pontudo."""
    cil("guarita_misula", x, y, z0 - 0.9, 0.15, 0.9, P["pedra2"], 10, r2=r)
    cil("guarita_corpo", x, y, z0, r, h, P["pedra"], 10)
    cil("guarita_friso", x, y, z0 + h - 0.15, r + 0.05, 0.12, P["ouro"], 10)
    cx("guarita_seteira", (x, y - r, z0 + h * 0.5), (0.18, 0.1, 0.6), P["luz"], 0)
    return telhado_conico(P, x, y, z0 + h, r + 0.05, r * 2.4, 10, ponta=True)


def torre_quadrada(P, x, y, z0, s, h, rng, teto_alt=None, cupula=False, faces="fd"):
    """Torre quadrada de pedra em blocos com guaritas nas quinas da frente e telhado em pirâmide."""
    top = bloco_pedra(P, "tq", x, y, z0, s, s, h, rng, faces, dens=0.28)
    ta = teto_alt or s * 0.9
    if cupula:
        return top
    piramide("tq_teto", x, y, top, s + 0.2, s + 0.2, ta, P["telhado"], 0.35)
    esfera("tq_bola", (x, y, top + ta), 0.22, P["ouro"], 8, 5)
    return top + ta


# ---------------------------------------------------------------- jardins e pátio
def sebe(P, x, y, z0, sx, sy, alt=0.6):
    bx("sebe", x, y, z0, sx, sy, alt, P["verde"], 0.12)


def topiaria(P, x, y, z0, s=1.0):
    cx("vaso", (x, y, z0 + 0.25 * s), (0.6 * s, 0.6 * s, 0.5 * s), P["pedra3"], 0.04)
    esfera("topiaria", (x, y, z0 + 0.95 * s), 0.5 * s, P["verde"], 10, 6)


def canteiro(P, x, y, z0, sx, sy):
    """Canteiro: moldura de pedra clara com sebe baixa e duas bolas de buxo."""
    bx("canteiro_borda", x, y, z0, sx, sy, 0.25, P["pedra3"], 0.04)
    sebe(P, x, y, z0 + 0.2, sx - 0.4, sy - 0.4, 0.4)
    for s in (-1, 1):
        if sx >= sy:
            esfera("buxo", (x + s * sx * 0.28, y, z0 + 0.85), 0.38, P["verde"], 8, 5)
        else:
            esfera("buxo", (x, y + s * sy * 0.28, z0 + 0.85), 0.38, P["verde"], 8, 5)


def chafariz(P, x, y, z0, r=1.2):
    """Chafariz: bacia octogonal de pedra, água acesa (luz azulada não: usa pedra clara) e taça dourada."""
    cil("chafariz_bacia", x, y, z0, r, 0.55, P["pedra3"], 8, 0.04)
    cil("chafariz_agua", x, y, z0 + 0.4, r - 0.18, 0.2, P["telhado"], 8)
    cil("chafariz_coluna", x, y, z0 + 0.5, 0.18, 1.2, P["pedra3"], 8)
    cil("chafariz_taca", x, y, z0 + 1.6, 0.15, 0.3, P["ouro"], 8, r2=0.5)
    esfera("chafariz_bola", (x, y, z0 + 2.05), 0.16, P["ouro"], 8, 4)


def tocha(P, x, y, z0, alt=1.4):
    """Poste de ferro com braseiro aceso."""
    cil("tocha_haste", x, y, z0, 0.07, alt, P["madeira"], 6)
    cil("tocha_cesto", x, y, z0 + alt, 0.12, 0.25, P["ouro"], 6, r2=0.22)
    esfera("tocha_fogo", (x, y, z0 + alt + 0.35), 0.2, P["luz"], 8, 5)


def rng_de(nome):
    """Gerador determinístico por modelo (mesmo modelo, mesmos blocos)."""
    return random.Random(sum(ord(c) * (i + 1) for i, c in enumerate(nome)))


# ---------------------------------------------------------------- muralhas e portarias
def muralha(P, x0, x1, y, z0, alt, esp, rng, eixo="x", n=-1, ameias=True, blocos=True, dens=0.3):
    """Lance reto de muralha de x0 a x1 no plano y (eixo='x') ou x (eixo='y'), face externa no sentido n:
    talude na base, blocos salientes por fora, friso, caminho de ronda e ameias na borda de fora."""
    p, t = _face(0, y, eixo, n)
    L, um = x1 - x0, (x0 + x1) / 2
    cx("muro", p(um, 0, z0 + alt / 2), t(L, esp, alt), P["pedra"], 0.06)
    cx("muro_talude", p(um, esp / 2 - 0.05, z0 + 0.4), t(L, 0.5, 0.8), P["pedra2"], 0.08)
    if blocos:
        if eixo == "x":
            blocos_face(P, x0, x1, z0 + 0.85, z0 + alt - 0.35, y + n * esp / 2, rng, "x", n, dens)
        else:
            blocos_face(P, x0, x1, z0 + 0.85, z0 + alt - 0.35, y + n * esp / 2, rng, "y", n, dens)
    cx("muro_cornija", p(um, 0.1, z0 + alt - 0.12), t(L, esp + 0.35, 0.3), P["pedra3"], 0.05)
    cx("muro_friso", p(um, esp / 2 + 0.16, z0 + alt - 0.36), t(L, 0.05, 0.12), P["ouro"], 0)
    if ameias:
        a = p(x0 + 0.4, esp / 2 - 0.1, 0)
        b = p(x1 - 0.4, esp / 2 - 0.1, 0)
        ameias_lin(P, a[0], a[1], b[0], b[1], z0 + alt + 0.03, tam=0.7, alt=0.7, passo=1.25, prof=0.4)
    return z0 + alt


def portaria(P, x, y, z0, larg, alt, prof, rng, r_torre=1.3, h_torre=None, teto=True, portao=None,
             banner=True, mastro=1.6):
    """Portaria com portão em arco no meio e duas torres redondas de flanco (frente em -Y)."""
    pl = portao or larg * 0.46
    top = bloco_pedra(P, "portaria", x, y, z0, larg, prof, alt, rng, "fd", dens=0.25, quinas=False)
    portao_arco(P, x, y - prof / 2, z0, pl, alt * 0.42, prof=0.6)
    parapeito(P, x, y, top, larg, prof, 0.7, "fd")
    ht = h_torre or alt + 1.5
    for s in (-1, 1):
        torre_redonda(P, x + s * (larg / 2 + r_torre * 0.55), y - prof * 0.15, z0, r_torre, ht, lados=14,
                      teto=teto, janelas=1, mastro=mastro if s > 0 else 0.0, cintas=1)
    if banner:
        zb = z0 + alt * 0.42 + pl / 2 + 0.7
        if top - zb > 1.2:
            estandarte(P, x, y - prof / 2 - 0.05, top - 0.25, pl * 0.7, top - zb - 0.1)
    for s in (-1, 1):
        tocha(P, x + s * (pl / 2 + 0.9), y - prof / 2 - 0.5, z0, 1.3)
    return top
