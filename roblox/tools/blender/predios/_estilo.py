# 7x Kingdom — estilo comum dos prédios da cidade (menos QG e muralha): cartoon 3D caprichado, chanfros,
# platô de pedra, telhados de telhas em fileiras, remates, janelas acesas e detalhes de vida.
# Cada prédio tem 5 faixas de nível (t = 1..5) que mudam o material e o porte:
#   1 madeira simples · 2 enxaimel (reboco e vigas) · 3 tijolo com cantaria · 4 pedra clara com ouro ·
#   5 pedra nobre com ornamentos dourados.
# Materiais (um por peça no Roblox, ~10 por prédio): pedra, chao, grama, parede, remate, telhado (pega a cor
# do dono), luz (janelas acesas, vira Neon), metal, madeira e ouro (faixa 3+). O arquivo começa com "_" para
# o modelos.py não tentar carregá-lo como grupo de modelos.
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import caixa, cilindro, coluna, esfera, malha, mat, telhado  # noqa: E402

RX = math.pi / 2
LOTE = 14.0  # lado do lote (studs)


# ---------------------------------------------------------------- formas básicas
def cx(nome, pos, tam, m, bevel=0.04, rot=(0, 0, 0), seg=1):
    """Caixa centrada com chanfro de poucos segmentos (poupa triângulos)."""
    o = caixa(nome, pos, tam, m, bevel, rot)
    for md in o.modifiers:
        md.segments = seg
    return o


def bx(nome, x, y, z0, sx, sy, sz, m, bevel=0.05, rz=0.0, seg=1):
    """Caixa apoiada em z0."""
    return cx(nome, (x, y, z0 + sz / 2), (sx, sy, sz), m, bevel, (0, 0, rz), seg)


def montar(func, x, y, z=0.0, rz=0.0, s=1.0):
    """Roda func() (monta algo na origem, de frente para -Y) e move/gira/escala tudo o que ela criou."""
    antes = set(bpy.context.scene.objects)
    func()
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Scale(s, 4)
    for o in list(bpy.context.scene.objects):
        if o not in antes:
            o.matrix_world = M @ o.matrix_world


def barra(nome, p0, p1, r, m, lados=6):
    """Cilindro fino ligando dois pontos."""
    a, b = Vector(p0), Vector(p1)
    d = b - a
    rot = d.to_track_quat("Z", "Y").to_euler()
    return cilindro(nome, tuple((a + b) / 2), r, d.length, m, lados, rot=tuple(rot), bevel=0)


def viga(nome, p0, p1, esp, m, esp2=None):
    """Barra de seção quadrada ligando p0 e p1."""
    a, b = Vector(p0), Vector(p1)
    d = b - a
    rot = d.to_track_quat("Z", "Y").to_euler()
    return cx(nome, tuple((a + b) / 2), (esp, esp2 or esp, d.length), m, 0.0, rot=tuple(rot))


def prisma(nome, perfil, y0, y1, m, pos=(0, 0, 0), bevel=0.03):
    """Extruda um perfil convexo (pontos (x, z)) de y0 a y1."""
    n = len(perfil)
    vs = [(px, y0, pz) for px, pz in perfil] + [(px, y1, pz) for px, pz in perfil]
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


def disco(nome, x, y, z, r, esp, m, eixo="x", lados=12, bevel=0.02):
    """Disco/roda com o eixo em X ou Y."""
    rot = (0, RX, 0) if eixo == "x" else (RX, 0, 0)
    return cilindro(nome, (x, y, z), r, esp, m, lados, rot=rot, bevel=bevel)


# ---------------------------------------------------------------- paleta por faixa
class Paleta:
    """Materiais do prédio na faixa t. telhado = cor padrão do telhado (o dono pode repintar)."""

    def __init__(self, t, telhado="#b8503a", parede=None, remate=None, chao=None):
        self.t = t
        pedra = ["#9a8f80", "#a39a8a", "#a8a090", "#b3ab98", "#bdb4a0"][t - 1]
        par = parede or ["#c99a5e", "#f0e2c0", "#b9583d", "#e7d9b8", "#f3ead4"][t - 1]
        rem = remate or ["#74492b", "#6a4227", "#eadfc4", "#fbf4e2", "#fffaf0"][t - 1]
        chao = chao or ["#9c8258", "#b9ab8c", "#c4b89c", "#d2c7ad", "#ddd3bb"][t - 1]
        self.pedra = mat("pedra", pedra, 0.9)
        self.chao = mat("chao", chao, 0.95)
        self.grama = mat("grama", "#6fae46", 0.9)
        self.parede = mat("parede", par, 0.85)
        self.remate = mat("remate", rem, 0.7)
        self.telhado = mat("telhado", telhado, 0.75)
        self.luz = mat("janela_luz", "#ffd27a", 0.4, 0.0, 0.6)
        self.metal = mat("metal", "#4a4f57", 0.45, 0.6)
        self.madeira = mat("madeira", "#8d5d34", 0.85)
        # ouro só a partir da faixa 3; antes, ferragens de ferro (o próprio metal)
        self.ouro = mat("ouro", "#f0c04a", 0.3, 0.9) if t >= 3 else self.metal
        # peitoris, vergas e moldura das janelas: madeira nas faixas 1–2, cantaria depois
        self.moldura = self.remate


# ---------------------------------------------------------------- platô de pedra
def plato(P, larg=LOTE, prof=LOTE, grama=True):
    """Platô do lote; devolve a altura do topo. Faixa 1: pedra bruta baixa; 2: pedras aparelhadas; 3: cantaria
    com degraus; 4: dois degraus e pilaretes; 5: dois degraus com remates dourados."""
    t = P.t
    h = [0.4, 0.5, 0.6, 0.7, 0.8][t - 1]
    w2, d2 = larg / 2, prof / 2
    if t >= 4:
        # degrau de baixo mais largo
        bx("plato_base", 0, 0, 0, larg, prof, 0.3, P.pedra, 0.1)
        bx("plato", 0, 0, 0.3, larg - 0.6, prof - 0.6, h - 0.3, P.pedra, 0.12, seg=2)
        w2, d2 = w2 - 0.3, d2 - 0.3
    else:
        bx("plato", 0, 0, 0, larg, prof, h, P.pedra, 0.12 if t > 1 else 0.18, seg=2)
    # pedras salientes nas faces (fileiras desencontradas)
    if t >= 2:
        z0 = 0.3 if t >= 4 else 0.0
        hh = h - z0
        filas = 2 if t >= 3 else 1
        for f in range(filas):
            zc = z0 + hh * (f + 0.5) / filas
            ah = hh / filas - 0.08
            for lado, comp in ((0, larg), (1, prof)):
                L = (w2 if lado == 0 else d2) * 2
                n = max(4, int(L / 1.5))
                for s in (-1, 1):
                    for i in range(n):
                        u = -L / 2 + (i + 0.5 + (0.5 if f % 2 else 0)) * L / n
                        if abs(u) > L / 2 - 0.5:
                            continue
                        lw = L / n - 0.12
                        if lado == 0:
                            cx("plato_pedra", (u, s * d2, zc), (lw, 0.14, ah), P.pedra, 0.04)
                        else:
                            cx("plato_pedra", (s * w2, u, zc), (0.14, lw, ah), P.pedra, 0.04)
    else:
        # pedras roliças em volta
        for i in range(18):
            a = i / 18 * math.tau
            r = 1.0 / max(abs(math.cos(a)), abs(math.sin(a)))
            esfera("plato_seixo", (math.cos(a) * w2 * r * 0.98, math.sin(a) * d2 * r * 0.98, 0.18), 0.32, P.pedra, 7, 4)
    # quinas: pilaretes (4) e remates dourados (5)
    if t >= 4:
        for sx in (-1, 1):
            for sy in (-1, 1):
                bx("plato_quina", sx * (w2 - 0.35), sy * (d2 - 0.35), 0.3, 0.9, 0.9, h - 0.3 + 0.35, P.pedra, 0.06)
                if t >= 5:
                    esfera("plato_pomo", (sx * (w2 - 0.35), sy * (d2 - 0.35), h + 0.55), 0.3, P.ouro, 10, 6)
                    bx("plato_capa", sx * (w2 - 0.35), sy * (d2 - 0.35), h + 0.35, 1.0, 1.0, 0.1, P.ouro, 0.02)
                else:
                    bx("plato_capa", sx * (w2 - 0.35), sy * (d2 - 0.35), h + 0.35, 1.0, 1.0, 0.14, P.remate, 0.03)
    if t >= 5:
        # friso dourado em volta do topo
        for s in (-1, 1):
            cx("plato_friso", (0, s * (d2 + 0.02), h - 0.12), (larg - 1.8, 0.06, 0.1), P.ouro, 0)
            cx("plato_friso", (s * (w2 + 0.02), 0, h - 0.12), (0.06, prof - 1.8, 0.1), P.ouro, 0)
    if grama:
        bx("plato_grama", 0, 0, h, larg - (1.6 if t >= 4 else 0.7), prof - (1.6 if t >= 4 else 0.7), 0.06, P.grama, 0.03)
    return h + (0.06 if grama else 0)


def degraus(P, x, y, z_topo, larg, n=None, m=None):
    """Escadinha na frente do platô (desce para -Y a partir da borda y)."""
    n = n or max(1, round(z_topo / 0.3))
    m = m or P.pedra
    a = z_topo / n
    for i in range(n):
        bx("degrau", x, y - (i + 0.5) * 0.42, 0, larg, 0.46, z_topo - i * a, m, 0.04)


def calcada(P, x0, y0, x1, y1, z, m=None, larg=1.8):
    """Caminho de lajes de (x0,y0) a (x1,y1)."""
    m = m or P.chao
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    rz = math.atan2(dy, dx)
    n = max(1, int(L / 0.9))
    for i in range(n):
        f = (i + 0.5) / n
        cx("laje", (x0 + dx * f, y0 + dy * f, z + 0.04), (L / n - 0.1, larg, 0.08), m, 0.03, rot=(0, 0, rz))


# ---------------------------------------------------------------- telhados
def telhado_telhas(nome, x, y, z0, comp, vao, alt, P, eixo="x", beiral=0.45, filas=None, empena=None, cumeeira=None,
                   pomos=None, m_telha=None):
    """Telhado de duas águas com telhas em fileiras (cada fileira levanta a borda de baixo, como escamas).
    comp ao longo da cumeeira; vao atravessado. eixo='x': cumeeira em X (empenas nas laterais); 'y': em Y."""
    t = P.t
    mt = m_telha or P.telhado
    empena = empena or P.parede
    filas = filas or [3, 4, 5, 5, 6][t - 1]
    if eixo == "x":
        telhado(nome + "_empena", x, y, z0, vao, comp, alt, empena, rz=math.pi / 2)
    else:
        telhado(nome + "_empena", x, y, z0, vao, comp, alt, empena)
    half = vao / 2
    a = math.atan2(alt, half)
    L = math.hypot(half, alt) + beiral
    esp = [0.2, 0.16, 0.15, 0.14, 0.14][t - 1]
    kick = 0.12
    lr = L / filas
    for s in (-1, 1):
        ex, ez = s * (half + beiral * math.cos(a)), -beiral * math.sin(a)
        du, dw = -s * math.cos(a), math.sin(a)
        nu, nw = s * math.sin(a), math.cos(a)
        for i in range(filas):
            tc = (i + 0.5) * lr + (0.12 if i < filas - 1 else 0)
            ln = lr * 1.28 if i < filas - 1 else lr + 0.1
            off = esp / 2 + ln / 2 * math.sin(kick) + 0.01 * i
            u = ex + du * tc + nu * off
            w = ez + dw * tc + nw * off
            ang = a + kick
            if eixo == "x":
                cx(nome, (x, y + u, z0 + w), (comp + beiral * 1.4, ln, esp), mt, 0.04, rot=(-s * ang, 0, 0))
            else:
                cx(nome, (x + u, y, z0 + w), (ln, comp + beiral * 1.4, esp), mt, 0.04, rot=(0, s * ang, 0))
    # cumeeira
    mc = cumeeira or (P.ouro if t >= 4 else P.remate if t >= 3 else mt)
    tam = (comp + beiral * 1.6, 0.42, 0.32) if eixo == "x" else (0.42, comp + beiral * 1.6, 0.32)
    cx(nome + "_cumeeira", (x, y, z0 + alt + 0.18), tam, mc, 0.07, seg=2)
    # testeiras (tábuas da beira da empena)
    if t <= 3:
        mb = P.remate if t >= 3 else P.madeira
        for e in (-1, 1):
            for s in (-1, 1):
                ang = s * a
                cxe = comp / 2 + beiral * 0.7
                if eixo == "x":
                    cx(nome + "_testeira", (x + e * cxe, y + s * half / 2, z0 + alt / 2 + 0.12),
                       (0.14, math.hypot(half, alt) + 0.3, 0.26), mb, 0.02, rot=(-ang, 0, 0))
                else:
                    cx(nome + "_testeira", (x + s * half / 2, y + e * cxe, z0 + alt / 2 + 0.12),
                       (math.hypot(half, alt) + 0.3, 0.14, 0.26), mb, 0.02, rot=(0, ang, 0))
    # pomos nas pontas da cumeeira
    if pomos or (pomos is None and t >= 4):
        for e in (-1, 1):
            px, py = (x + e * (comp / 2 + beiral * 0.6), y) if eixo == "x" else (x, y + e * (comp / 2 + beiral * 0.6))
            coluna(nome + "_pomo_haste", px, py, z0 + alt + 0.2, 0.06, 0.6, P.ouro, 6, bevel=0)
            esfera(nome + "_pomo", (px, py, z0 + alt + 0.85), 0.2, P.ouro, 10, 6)


def telhado_conico(nome, x, y, z0, r, alt, P, aneis=None, m=None, ponta=True, lados=12):
    """Telhado cônico de torre em anéis de telhas, com ponta (pináculo dourado da faixa 3 em diante)."""
    m = m or P.telhado
    aneis = aneis or [2, 3, 4, 4, 5][P.t - 1]
    for i in range(aneis):
        f0, f1 = i / aneis, (i + 1) / aneis
        r0 = r * (1 - f0) + 0.18
        r1 = r * (1 - f1) * 0.92 + (0.05 if i < aneis - 1 else 0)
        coluna(nome, x, y, z0 + alt * f0 - (0.08 if i else 0), r0, alt / aneis + 0.12, m, lados, bevel=0.02, raio2=r1)
    if ponta:
        mp = P.ouro if P.t >= 3 else P.madeira
        coluna(nome + "_haste", x, y, z0 + alt - 0.05, 0.06, 0.9, mp, 6, bevel=0)
        esfera(nome + "_pomo", (x, y, z0 + alt + 0.55), 0.18, mp, 10, 6)


def telhado_piramide(nome, x, y, z0, larg, prof, alt, P, m=None, beiral=0.35, faixas=None):
    """Telhado de quatro águas (pirâmide) em faixas de telhas empilhadas."""
    m = m or P.telhado
    faixas = faixas or [2, 3, 3, 4, 4][P.t - 1]
    for i in range(faixas):
        f0, f1 = i / faixas, (i + 1) / faixas
        w0, d0 = (larg / 2 + beiral) * (1 - f0), (prof / 2 + beiral) * (1 - f0)
        w1, d1 = (larg / 2 + beiral) * (1 - f1) * 0.9, (prof / 2 + beiral) * (1 - f1) * 0.9
        hz = alt / faixas + 0.1
        vs = [(-w0, -d0, 0), (w0, -d0, 0), (w0, d0, 0), (-w0, d0, 0), (-w1, -d1, hz), (w1, -d1, hz), (w1, d1, hz), (-w1, d1, hz)]
        fs = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        malha(nome, vs, fs, m, (x, y, z0 + alt * f0 - (0.06 if i else 0)), bevel=0.03)


def cupula(nome, x, y, z0, r, P, m=None, tambor=0.8, lanterna=True):
    """Cúpula sobre tambor com cinta e lanterninha (dourada da faixa 4 em diante)."""
    m = m or (P.ouro if P.t >= 4 else P.telhado)
    coluna(nome + "_tambor", x, y, z0, r + 0.1, tambor, P.remate, 16, bevel=0.03)
    coluna(nome + "_cinta", x, y, z0 + tambor, r + 0.25, 0.18, P.ouro if P.t >= 3 else P.remate, 16, bevel=0.02)
    for i in range(8):
        a = i / 8 * math.tau + math.pi / 8
        cx(nome + "_janela", (x + math.cos(a) * (r + 0.08), y + math.sin(a) * (r + 0.08), z0 + tambor / 2),
           (0.12, 0.34, tambor * 0.6), P.luz, 0, rot=(0, 0, a))
    esfera(nome, (x, y, z0 + tambor + 0.1), r, m, 16, 8, meia=True)
    if lanterna:
        coluna(nome + "_lanterna", x, y, z0 + tambor + r - 0.05, r * 0.22, 0.5, P.remate, 8, bevel=0.02)
        coluna(nome + "_ponta", x, y, z0 + tambor + r + 0.4, r * 0.25, 0.7, P.ouro, 8, bevel=0, raio2=0.02)
        esfera(nome + "_pomo", (x, y, z0 + tambor + r + 1.15), 0.14, P.ouro, 8, 5)


# ---------------------------------------------------------------- fachadas
def _face(face, plano, u, v, w):
    """Ponto numa fachada: u ao longo da fachada, v para fora, w altura."""
    if face == "-y":
        return (u, plano - v, w)
    if face == "+y":
        return (u, plano + v, w)
    if face == "+x":
        return (plano + v, u, w)
    return (plano - v, u, w)


def _tam(face, a, b, c):
    return (a, b, c) if face in ("-y", "+y") else (b, a, c)


def janela(P, face, plano, u, z, l=0.8, a=1.1, venezianas=None, arco=None):
    """Janela acesa com moldura, peitoril e verga; venezianas nas faixas 1–2, arco e fecho dourado nas 4–5."""
    t = P.t
    mm = P.moldura if t >= 3 else P.madeira
    cx("jan_moldura", _face(face, plano, u, 0.04, z), _tam(face, l + 0.26, 0.12, a + 0.26), mm, 0.03)
    cx("jan_vidro", _face(face, plano, u, 0.08, z), _tam(face, l, 0.08, a), P.luz, 0)
    cx("jan_cruz", _face(face, plano, u, 0.12, z), _tam(face, 0.07, 0.05, a), mm, 0)
    cx("jan_cruz", _face(face, plano, u, 0.12, z + a * 0.12), _tam(face, l, 0.05, 0.07), mm, 0)
    cx("jan_peitoril", _face(face, plano, u, 0.14, z - a / 2 - 0.1), _tam(face, l + 0.46, 0.26, 0.12), mm, 0.03)
    if venezianas if venezianas is not None else t <= 2:
        for s in (-1, 1):
            cx("jan_veneziana", _face(face, plano, u + s * (l / 2 + 0.26), 0.08, z), _tam(face, 0.34, 0.07, a + 0.1),
               P.telhado, 0.02)
    if arco if arco is not None else t >= 4:
        o = cilindro("jan_arco", _face(face, plano, u, 0.06, z + a / 2), l / 2 + 0.13, 0.13, mm, 12,
                     rot=(RX, 0, 0) if face in ("-y", "+y") else (0, RX, 0), bevel=0)
        cilindro("jan_arco_vidro", _face(face, plano, u, 0.09, z + a / 2), l / 2, 0.08, P.luz, 12,
                 rot=(RX, 0, 0) if face in ("-y", "+y") else (0, RX, 0), bevel=0)
        if t >= 5:
            cx("jan_fecho", _face(face, plano, u, 0.12, z + a / 2 + l / 2 + 0.05), _tam(face, 0.22, 0.1, 0.3), P.ouro, 0.02)
        return o
    cx("jan_verga", _face(face, plano, u, 0.12, z + a / 2 + 0.16), _tam(face, l + 0.5, 0.22, 0.18), mm, 0.03)


def janelas(P, face, plano, u0, u1, n, z, **kw):
    for i in range(n):
        janela(P, face, plano, u0 + (u1 - u0) * (i + 0.5) / n, z, **kw)


def porta(P, face, plano, u, z0, l=1.2, a=1.9, dupla=True, lampioes=True):
    """Porta com batente, folhas de madeira, ferragens (douradas na faixa 3+) e lampiões dos lados."""
    t = P.t
    mm = P.moldura if t >= 3 else P.madeira
    cx("porta_batente", _face(face, plano, u, 0.05, z0 + a / 2 + 0.1), _tam(face, l + 0.36, 0.14, a + 0.2), mm, 0.03)
    folhas = 2 if dupla else 1
    for k in range(folhas):
        uu = u + (k - (folhas - 1) / 2) * l / folhas
        cx("porta_folha", _face(face, plano, uu, 0.1, z0 + a / 2), _tam(face, l / folhas - 0.06, 0.08, a), P.madeira, 0.02)
        for zz in (0.3, a - 0.3):
            cx("porta_ferragem", _face(face, plano, uu, 0.15, z0 + zz), _tam(face, l / folhas - 0.14, 0.04, 0.1),
               P.ouro, 0)
    if t >= 3:
        # bandeira (arco) por cima
        cilindro("porta_arco", _face(face, plano, u, 0.06, z0 + a), l / 2 + 0.18, 0.14, mm, 12,
                 rot=(RX, 0, 0) if face in ("-y", "+y") else (0, RX, 0), bevel=0)
        cilindro("porta_arco_vidro", _face(face, plano, u, 0.1, z0 + a), l / 2 - 0.02, 0.08, P.luz, 12,
                 rot=(RX, 0, 0) if face in ("-y", "+y") else (0, RX, 0), bevel=0)
    if lampioes:
        for s in (-1, 1):
            p = _face(face, plano, u + s * (l / 2 + 0.45), 0.16, z0 + a * 0.8)
            cx("lampiao_braco", _face(face, plano, u + s * (l / 2 + 0.45), 0.1, z0 + a * 0.8 - 0.25), _tam(face, 0.08, 0.2, 0.08), P.metal, 0)
            cx("lampiao", p, (0.22, 0.22, 0.3), P.luz, 0.02)
            cilindro("lampiao_teto", (p[0], p[1], p[2] + 0.22), 0.2, 0.14, P.metal, 4, rot=(0, 0, math.pi / 4), bevel=0, raio2=0.02)


def toldo(P, face, plano, u, z, l, prof=0.9, listras=5):
    """Toldo listrado (cor do dono e remate claro) inclinado para fora."""
    a = math.atan2(0.45, prof)
    for i in range(listras):
        uu = u - l / 2 + (i + 0.5) * l / listras
        m = P.telhado if i % 2 == 0 else (P.remate if P.t >= 3 else P.parede)
        pos = _face(face, plano, uu, prof / 2, z - 0.22)
        if face in ("-y", "+y"):
            sgn = 1 if face == "-y" else -1
            cx("toldo", pos, (l / listras + 0.01, prof / math.cos(a), 0.06), m, 0, rot=(sgn * a, 0, 0))
        else:
            sgn = -1 if face == "+x" else 1
            cx("toldo", pos, (prof / math.cos(a), l / listras + 0.01, 0.06), m, 0, rot=(0, sgn * a, 0))
    # sanefa recortada
    for i in range(listras * 2):
        uu = u - l / 2 + (i + 0.5) * l / (listras * 2)
        m = P.telhado if (i // 2) % 2 == 0 else (P.remate if P.t >= 3 else P.parede)
        cx("toldo_sanefa", _face(face, plano, uu, prof, z - 0.5), _tam(face, l / (listras * 2) - 0.02, 0.05, 0.22), m, 0)


def corpo(P, x, y, z0, larg, prof, alt, andares=1, cantos=True, cornija=True, m=None):
    """Volume de paredes com rodapé de pedra, quinas (toras/vigas/cantaria/pilastras), cinta entre andares e
    cornija. Devolve a altura do topo das paredes."""
    t = P.t
    m = m or P.parede
    bx("corpo", x, y, z0, larg, prof, alt, m, 0.06)
    bx("rodape", x, y, z0, larg + 0.24, prof + 0.24, 0.45, P.pedra, 0.06)
    w2, d2 = larg / 2, prof / 2
    if cantos:
        for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            qx, qy = x + sx * w2, y + sy * d2
            if t == 1:
                # toras cruzadas nas quinas
                n = max(2, int(alt / 0.45))
                for i in range(n):
                    zz = z0 + 0.45 + (i + 0.5) * (alt - 0.45) / n
                    if i % 2:
                        cx("quina_tora", (qx, qy, zz), (0.5, 0.26, 0.26), P.madeira, 0.08)
                    else:
                        cx("quina_tora", (qx, qy, zz), (0.26, 0.5, 0.26), P.madeira, 0.08)
            elif t == 2:
                bx("quina_viga", qx, qy, z0 + 0.4, 0.3, 0.3, alt - 0.4, P.remate, 0.03)
            elif t == 3:
                # cantaria alternada
                n = max(3, int(alt / 0.55))
                for i in range(n):
                    zz = z0 + 0.45 + (i + 0.5) * (alt - 0.45) / n
                    lx, ly = (0.62, 0.36) if i % 2 else (0.36, 0.62)
                    cx("quina_pedra", (qx + sx * 0.04 + (sx * lx / 4 if i % 2 else 0), qy + sy * 0.04 + (0 if i % 2 else sy * ly / 4), zz),
                       (lx, ly, (alt - 0.45) / n - 0.06), P.remate, 0.03)
            else:
                bx("pilastra", qx, qy, z0 + 0.3, 0.5, 0.5, alt - 0.3, P.remate, 0.04)
                if t >= 5:
                    bx("pilastra_capitel", qx, qy, z0 + alt - 0.45, 0.62, 0.62, 0.18, P.ouro, 0.02)
    # enxaimel: vigas horizontais e diagonais nas faces visíveis (faixa 2)
    if t == 2:
        for zz in (z0 + 0.45, z0 + alt - 0.12):
            cx("viga", (x, y - d2 - 0.03, zz), (larg, 0.1, 0.2), P.remate, 0)
            cx("viga", (x + w2 + 0.03, y, zz), (0.1, prof, 0.2), P.remate, 0)
        nf = max(2, int(larg / 1.8))
        for i in range(1, nf):
            u = x - w2 + i * larg / nf
            cx("viga", (u, y - d2 - 0.03, z0 + alt / 2 + 0.15), (0.16, 0.1, alt - 0.5), P.remate, 0)
        nl = max(2, int(prof / 1.8))
        for i in range(1, nl):
            u = y - d2 + i * prof / nl
            cx("viga", (x + w2 + 0.03, u, z0 + alt / 2 + 0.15), (0.1, 0.16, alt - 0.5), P.remate, 0)
    # tábuas verticais (faixa 1): mata-juntas
    if t == 1:
        nf = max(3, int(larg / 0.7))
        for i in range(1, nf):
            u = x - w2 + i * larg / nf
            cx("ripa", (u, y - d2 - 0.02, z0 + alt / 2 + 0.2), (0.07, 0.05, alt - 0.5), P.madeira, 0)
        nl = max(3, int(prof / 0.7))
        for i in range(1, nl):
            u = y - d2 + i * prof / nl
            cx("ripa", (x + w2 + 0.02, u, z0 + alt / 2 + 0.2), (0.05, 0.07, alt - 0.5), P.madeira, 0)
    # cinta entre andares
    for k in range(1, andares):
        zz = z0 + alt * k / andares
        bx("cinta", x, y, zz - 0.1, larg + 0.16, prof + 0.16, 0.2, P.remate if t >= 2 else P.madeira, 0.03)
    if cornija:
        mc = P.remate if t >= 2 else P.madeira
        bx("cornija", x, y, z0 + alt - 0.05, larg + 0.36, prof + 0.36, 0.28, mc, 0.05)
        if t >= 5:
            bx("cornija_friso", x, y, z0 + alt - 0.2, larg + 0.2, prof + 0.2, 0.1, P.ouro, 0.01)
    return z0 + alt + (0.23 if cornija else 0)


def casa(P, x, y, z0, larg, prof, alt, telhado_alt=None, eixo="x", andares=1, jan_frente=None, jan_lado=None,
         porta_u=None, porta_face="-y", beiral=0.45, chamine=None, m_parede=None, jan_l=0.75, jan_a=1.05):
    """Casa completa: corpo, janelas acesas na frente (-Y) e no lado +X por andar, porta e telhado de telhas.
    eixo = direção da cumeeira. chamine = (dx, dy) relativo ao centro. Devolve a altura da cumeeira."""
    top = corpo(P, x, y, z0, larg, prof, alt, andares, m=m_parede)
    ha = alt / andares
    nf = jan_frente if jan_frente is not None else max(1, int(larg / 2.0))
    nl = jan_lado if jan_lado is not None else max(1, int(prof / 2.2))
    for k in range(andares):
        zj = z0 + ha * k + ha * 0.55 + (0.1 if k == 0 else 0)
        if porta_face == "-y" and k == 0 and porta_u is not None:
            # janelas da frente fogem da porta
            us = [x - larg / 2 + (i + 0.5) * larg / (nf + 1) for i in range(nf + 1)]
            us = sorted(us, key=lambda u: -abs(u - porta_u))[:nf]
            for u in us:
                if abs(u - porta_u) > 1.0:
                    janela(P, "-y", y - prof / 2, u, zj, jan_l, jan_a)
        elif nf:
            janelas(P, "-y", y - prof / 2, x - larg / 2 + 0.3, x + larg / 2 - 0.3, nf, zj, l=jan_l, a=jan_a)
        if nl:
            janelas(P, "+x", x + larg / 2, y - prof / 2 + 0.3, y + prof / 2 - 0.3, nl, zj, l=jan_l, a=jan_a)
    if porta_u is not None:
        if porta_face == "-y":
            porta(P, "-y", y - prof / 2, porta_u, z0 + 0.05, l=min(1.4, larg * 0.3), a=min(2.0, ha * 0.78))
        else:
            porta(P, "+x", x + larg / 2, porta_u, z0 + 0.05, l=min(1.4, prof * 0.3), a=min(2.0, ha * 0.78))
    ta = telhado_alt if telhado_alt is not None else (prof if eixo == "x" else larg) * 0.42
    comp, vao = (larg, prof) if eixo == "x" else (prof, larg)
    telhado_telhas("telhado", x, y, top - 0.05, comp, vao, ta, P, eixo=eixo, beiral=beiral, empena=m_parede or P.parede)
    if chamine:
        chamine_pedra(P, x + chamine[0], y + chamine[1], top - 0.1, ta + 0.9)
    return top + ta


def chamine_pedra(P, x, y, z0, alt, s=1.0):
    """Chaminé (pedra nas faixas 1–2, tijolo da parede/remate depois) com capa e boca escura."""
    m = P.pedra if P.t <= 2 else P.remate
    bx("chamine", x, y, z0, 0.6 * s, 0.6 * s, alt, m, 0.05)
    bx("chamine_capa", x, y, z0 + alt, 0.8 * s, 0.8 * s, 0.18, P.metal if P.t <= 2 else P.pedra, 0.04)
    bx("chamine_boca", x, y, z0 + alt + 0.18, 0.4 * s, 0.4 * s, 0.05, P.metal, 0)


def chamine_fabrica(P, x, y, z0, alt, r=0.7):
    """Chaminé alta redonda com cintas e boca."""
    m = P.parede if P.t == 3 else P.remate if P.t >= 4 else P.pedra
    coluna("chamine_fab_base", x, y, z0, r + 0.25, 0.8, P.pedra, 12, bevel=0.04)
    coluna("chamine_fab", x, y, z0 + 0.8, r, alt - 0.8, m, 12, bevel=0.02, raio2=r * 0.82)
    for f in (0.55, 0.85):
        coluna("chamine_fab_cinta", x, y, z0 + alt * f, r * (1 - 0.18 * f) + 0.1, 0.22,
               P.ouro if P.t >= 4 else P.remate if P.t >= 3 else P.metal, 12, bevel=0)
    coluna("chamine_fab_boca", x, y, z0 + alt - 0.05, r * 0.82 + 0.15, 0.35, P.metal, 12, bevel=0.03)


# ---------------------------------------------------------------- vida e enfeites
def caixote(P, x, y, z0, s=0.7, rz=0.0):
    bx("caixote", x, y, z0, s, s, s, P.madeira, 0.05, rz=rz)
    for f in (0.15, 0.85):
        cx("caixote_ripa", (x, y, z0 + s * f), (s + 0.04, s + 0.04, 0.08), P.madeira if P.t <= 2 else P.remate, 0,
           rot=(0, 0, rz))


def caixotes(P, x, y, z0, n=3, s=0.7, rz=0.0):
    pos = [(0, 0, 0), (s * 1.05, 0.1, 0), (0.45 * s, 0.05, s), (-s * 1.05, -0.05, 0), (s * 0.5, s * 1.05, 0), (-0.5 * s, 0.05, s)]
    for i in range(min(n, len(pos))):
        px, py, pz = pos[i]
        c, sn = math.cos(rz), math.sin(rz)
        caixote(P, x + px * c - py * sn, y + px * sn + py * c, z0 + pz, s, rz + (0.2 if i % 2 else 0))


def barril(P, x, y, z0, s=1.0):
    coluna("barril", x, y, z0, 0.32 * s, 0.85 * s, P.madeira, 10, bevel=0.03)
    for f in (0.18, 0.78):
        coluna("barril_aro", x, y, z0 + f * 0.85 * s, 0.335 * s, 0.07 * s, P.metal, 10, bevel=0)


def barris(P, x, y, z0, n=3, s=1.0):
    for i in range(n):
        barril(P, x + (i % 3) * 0.7 * s, y + (i // 3) * 0.7 * s, z0, s)


def sacos(P, x, y, z0, n=3, m=None, rz=0.0):
    m = m or P.chao
    for i in range(n):
        u = (i - (n - 1) / 2) * 0.55
        esfera("saco", (x + u * math.cos(rz), y + u * math.sin(rz), z0 + 0.22 + (0.32 if i == n // 2 and n > 2 else 0) * 0),
               0.3, m, 8, 5)


def arvore(P, x, y, z0, s=1.0, pinheiro=False):
    coluna("tronco", x, y, z0, 0.16 * s, 1.0 * s, P.madeira, 6, bevel=0)
    if pinheiro:
        for i in range(3):
            coluna("copa", x, y, z0 + (0.7 + i * 0.6) * s, (0.9 - i * 0.22) * s, 0.95 * s, P.grama, 8, bevel=0.02, raio2=0.05)
    else:
        esfera("copa", (x, y, z0 + 1.45 * s), 0.75 * s, P.grama, 10, 7)
        esfera("copa", (x + 0.38 * s, y - 0.2 * s, z0 + 1.2 * s), 0.52 * s, P.grama, 9, 6)
        esfera("copa", (x - 0.34 * s, y + 0.25 * s, z0 + 1.25 * s), 0.5 * s, P.grama, 9, 6)


def arbusto(P, x, y, z0, s=1.0, flores=True):
    esfera("arbusto", (x, y, z0 + 0.3 * s), 0.42 * s, P.grama, 9, 6)
    if flores:
        for i in range(3):
            a = i * 2.1
            esfera("flor", (x + math.cos(a) * 0.3 * s, y + math.sin(a) * 0.3 * s, z0 + 0.55 * s), 0.09 * s,
                   P.telhado if i % 2 == 0 else P.ouro if P.t >= 3 else P.remate, 6, 4)


def poste_luz(P, x, y, z0, alt=2.4):
    coluna("poste_base", x, y, z0, 0.16, 0.35, P.metal, 8, bevel=0.02)
    coluna("poste", x, y, z0 + 0.35, 0.06, alt - 0.35, P.metal, 6, bevel=0)
    cx("poste_lanterna", (x, y, z0 + alt + 0.2), (0.32, 0.32, 0.42), P.luz, 0.02)
    cilindro("poste_teto", (x, y, z0 + alt + 0.5), 0.3, 0.2, P.ouro if P.t >= 4 else P.metal, 4,
             rot=(0, 0, math.pi / 4), bevel=0, raio2=0.03)


def mastro(P, x, y, z0, alt, larg=1.2, comp=0.8, m=None):
    """Mastro com flâmula lisa na cor do dono (sem símbolos)."""
    coluna("mastro_base", x, y, z0, 0.22, 0.3, P.pedra, 8, bevel=0.02)
    coluna("mastro", x, y, z0 + 0.3, 0.06, alt, P.metal if P.t < 4 else P.remate, 6, bevel=0)
    esfera("mastro_pomo", (x, y, z0 + alt + 0.38), 0.12, P.ouro, 8, 5)
    m = m or P.telhado
    # flâmula ondulada em três gomos
    for i in range(3):
        cx("flamula", (x + 0.1 + (i + 0.5) * larg / 3, y + (0.06 if i == 1 else -0.03), z0 + alt - comp / 2 + 0.2),
           (larg / 3 + 0.02, 0.05, comp * (1 - i * 0.1)), m, 0, rot=(0, 0, (0.25 if i == 1 else -0.2)))


def bandeirinhas(P, x0, y0, x1, y1, z0, alt=2.2, n=8, flecha=0.35):
    """Varal de bandeirinhas triangulares entre dois postes (cor do dono alternando com ouro/remate)."""
    for px, py in ((x0, y0), (x1, y1)):
        coluna("bandeirinha_poste", px, py, z0, 0.06, alt + 0.1, P.madeira, 6, bevel=0)
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    rz = math.atan2(dy, dx)
    pts = []
    for i in range(n + 1):
        f = i / n
        pts.append((x0 + dx * f, y0 + dy * f, z0 + alt - flecha * 4 * f * (1 - f)))
    for i in range(n):
        a, b = pts[i], pts[i + 1]
        viga("bandeirinha_fio", a, b, 0.03, P.metal)
        mx, my, mz = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2
        m = P.telhado if i % 2 == 0 else (P.ouro if P.t >= 3 else P.remate)
        s = L / n * 0.42
        vs = [(-s, 0, 0), (s, 0, 0), (0, 0, -s * 1.5)]
        o = malha("bandeirinha", [(v[0], -0.02, v[2]) for v in vs] + [(v[0], 0.02, v[2]) for v in vs],
                  [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], m, (mx, my, mz - 0.02), rz=rz,
                  bevel=0)


def cerca(P, x0, y0, x1, y1, z0, alt=0.8, passo=1.0, m=None):
    """Cerca de madeira (faixas 1–2) ou mureta com grade (3+)."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    n = max(1, round(L / passo))
    rz = math.atan2(dy, dx)
    cm = ((x0 + x1) / 2, (y0 + y1) / 2)
    if P.t <= 2:
        m = m or P.madeira
        for i in range(n + 1):
            f = i / n
            bx("cerca_mourao", x0 + dx * f, y0 + dy * f, z0, 0.16, 0.16, alt, m, 0.03, rz=rz)
        for h in (alt * 0.45, alt * 0.82):
            cx("cerca_travessa", (cm[0], cm[1], z0 + h), (L, 0.07, 0.12), m, 0, rot=(0, 0, rz))
    else:
        cx("mureta", (cm[0], cm[1], z0 + 0.2), (L, 0.32, 0.4), P.pedra, 0.04, rot=(0, 0, rz))
        cx("mureta_capa", (cm[0], cm[1], z0 + 0.43), (L + 0.06, 0.4, 0.08), P.remate, 0.02, rot=(0, 0, rz))
        for i in range(n + 1):
            f = i / n
            bx("mureta_pilar", x0 + dx * f, y0 + dy * f, z0, 0.42, 0.42, alt + 0.15, P.pedra, 0.04, rz=rz)
            if P.t >= 4:
                esfera("mureta_pomo", (x0 + dx * f, y0 + dy * f, z0 + alt + 0.28), 0.14, P.ouro, 8, 5)
        cx("grade", (cm[0], cm[1], z0 + alt - 0.08), (L, 0.05, 0.06), P.metal, 0, rot=(0, 0, rz))
        nb = max(2, int(L / 0.3))
        for i in range(nb):
            f = (i + 0.5) / nb
            cx("grade_barra", (x0 + dx * f, y0 + dy * f, z0 + 0.45 + (alt - 0.5) / 2), (0.04, 0.04, alt - 0.5), P.metal, 0)


def fonte(P, x, y, z0, r=0.9):
    """Chafariz redondo com água (luz fraca não: água é o vidro azul do remate)."""
    agua = mat("agua", "#5fb8e0", 0.15)
    coluna("fonte_borda", x, y, z0, r, 0.4, P.remate, 16, bevel=0.04)
    coluna("fonte_agua", x, y, z0 + 0.3, r - 0.15, 0.12, agua, 16, bevel=0)
    coluna("fonte_pe", x, y, z0 + 0.3, 0.16, 0.7, P.remate, 8, bevel=0.02)
    coluna("fonte_taca", x, y, z0 + 0.95, 0.4, 0.15, P.ouro if P.t >= 4 else P.remate, 12, bevel=0.02, raio2=0.25)
    coluna("fonte_jato", x, y, z0 + 1.05, 0.08, 0.5, agua, 6, bevel=0)


def lenha(P, x, y, z0, n=3, rz=0.0):
    def f():
        for r in range(n):
            for k in range(n - r):
                cilindro("lenha", ((k - (n - r - 1) / 2) * 0.3, 0, 0.15 + r * 0.26), 0.14, 0.9, P.madeira, 6,
                         rot=(RX, 0, 0), bevel=0)
    montar(f, x, y, z0, rz)


def estatua(P, x, y, z0, s=1.0):
    """Estátua dourada genérica (soldado com estandarte) sobre pedestal."""
    bx("pedestal", x, y, z0, 0.9 * s, 0.9 * s, 0.8 * s, P.remate, 0.05)
    bx("pedestal_capa", x, y, z0 + 0.8 * s, 1.05 * s, 1.05 * s, 0.14 * s, P.pedra, 0.03)
    zz = z0 + 0.94 * s
    coluna("estatua_perna", x, y, zz, 0.18 * s, 0.6 * s, P.ouro, 8, bevel=0)
    coluna("estatua_corpo", x, y, zz + 0.55 * s, 0.24 * s, 0.6 * s, P.ouro, 8, bevel=0.02, raio2=0.2 * s)
    esfera("estatua_cabeca", (x, y, zz + 1.3 * s), 0.16 * s, P.ouro, 10, 6)
    coluna("estatua_lanca", x + 0.3 * s, y, zz, 0.035 * s, 1.9 * s, P.ouro, 6, bevel=0)
    cx("estatua_estandarte", (x + 0.55 * s, y, zz + 1.6 * s), (0.5 * s, 0.04, 0.4 * s), P.ouro, 0)


def coluna_classica(P, x, y, z0, alt, r=0.22, m=None):
    """Coluna com plinto, fuste afunilado e capitel (dourado na faixa 5)."""
    m = m or P.remate
    bx("col_plinto", x, y, z0, r * 2.8, r * 2.8, 0.22, P.pedra if P.t < 4 else m, 0.03)
    coluna("col_fuste", x, y, z0 + 0.22, r, alt - 0.5, m, 12, bevel=0, raio2=r * 0.86)
    coluna("col_colar", x, y, z0 + alt - 0.3, r * 0.95, 0.1, P.ouro if P.t >= 5 else m, 12, bevel=0, raio2=r * 1.3)
    bx("col_abaco", x, y, z0 + alt - 0.2, r * 2.7, r * 2.7, 0.2, P.ouro if P.t >= 5 else m, 0.03)


def frontao(P, x, y, z0, larg, prof, alt, m_tri=None, medalhao=None):
    """Frontão triangular (cumeeira em Y, oitão virado para -Y) com telhado de telhas e medalhão opcional."""
    telhado_telhas("frontao", x, y, z0, prof, larg, alt, P, eixo="y", beiral=0.25, empena=m_tri or P.remate)
    if medalhao is not None:
        disco("frontao_medalhao", x, y - prof / 2 - 0.05, z0 + alt * 0.42, alt * 0.28, 0.12, medalhao, eixo="y", lados=16)


def tanque_oleo(P, x, y, z0, r, alt, m_corpo, faixa=None):
    """Tanque cilíndrico com faixa, teto cônico baixo, escada em espiral (simplificada) e corrimão."""
    coluna("tanque_base", x, y, z0, r + 0.15, 0.25, P.pedra, 16, bevel=0.03)
    coluna("tanque", x, y, z0 + 0.25, r, alt, m_corpo, 16, bevel=0.04)
    coluna("tanque_faixa", x, y, z0 + 0.25 + alt * 0.55, r + 0.03, alt * 0.16, faixa or P.telhado, 16, bevel=0)
    coluna("tanque_teto", x, y, z0 + 0.25 + alt, r + 0.06, r * 0.32, m_corpo, 16, bevel=0.02, raio2=r * 0.25)
    coluna("tanque_tampa", x, y, z0 + 0.25 + alt + r * 0.3, r * 0.28, 0.12, P.metal, 10, bevel=0)
    n = 6
    for i in range(n):
        a = -math.pi / 2 + 0.3 + i * 0.32
        zz = z0 + 0.4 + (i + 0.5) * alt / n
        cx("tanque_degrau", (x + math.cos(a) * (r + 0.12), y + math.sin(a) * (r + 0.12), zz), (0.18, 0.5, 0.06), P.metal, 0,
           rot=(0, 0, a))
    for i in range(10):
        a = i / 10 * math.tau
        coluna("tanque_corrimao", x + math.cos(a) * (r - 0.05), y + math.sin(a) * (r - 0.05), z0 + 0.25 + alt, 0.03, 0.4,
               P.metal, 4, bevel=0)
