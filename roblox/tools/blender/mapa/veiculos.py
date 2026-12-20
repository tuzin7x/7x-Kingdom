# 7x Kingdom — blindados da Oficina no estilo desenho animado (Jipe Willys MB, Mark V, T-34, M48 Patton).
# veiculo_<id> (níveis 1 a 9) e veiculo_<id>_ouro (nível 10: faixas, emblemas, cubos e ponta do canhão dourados).
# São a versão "lisa" do que src/client/Vehicles.luau monta com peças: as medidas abaixo usam as MESMAS
# coordenadas do Luau (x para a direita, y para cima, frente em -z) e a função P() passa para o Blender
# (frente em -Y, chão em z = 0). O jogo gira o modelo meia volta para olhar para -Z, como as peças.
# Esteiras com pontas redondas, quinas chanfradas, torres fundidas, faróis acesos e um tripulante na escotilha.
import math
import os
import sys

import bmesh
import bpy

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import aplicar, caixa, cilindro, esfera, juntar, mat  # noqa: E402

COR = {"willys": "#76854f", "markv": "#8c7550", "t34": "#62764a", "m48": "#737d58"}


def P(x, y, z):
    """Luau (x, y, z), frente em -z  →  Blender, frente em -Y (o jogo gira meia volta)."""
    return (-x, z, y)


def escurece(cor, t):
    r, g, b = (int(cor[i:i + 2], 16) for i in (1, 3, 5))
    return "#%02x%02x%02x" % tuple(int(c * (1 - t)) for c in (r, g, b))


class Kit:
    """Mesmas peças do kit do Vehicles.luau (caixa, rampa, roda, cano, haste, bola, disco)."""

    def __init__(self, vid, ouro):
        cor = COR[vid]
        self.ouro_on = ouro
        self.cor = mat("blind_" + vid, cor, 0.55, 0.25)
        self.escuro = mat("escuro_" + vid, escurece(cor, 0.25), 0.6, 0.2)
        self.esteira = mat("esteira", "#2d2c29", 0.85, 0.1)
        self.metal = mat("metal", "#4a4d4f", 0.4, 0.6)
        self.ouro = mat("ouro", "#f2c14e", 0.25, 1.0) if ouro else mat("cubo", "#8c8a7c", 0.5, 0.5)
        self.luz = mat("luz", "#ffe9a8", 0.3, 0.0, 2.0)
        self.pele = mat("pele", "#f0c29c", 0.6)
        self.farda = mat("farda", "#55602f", 0.8)
        self.branco = mat("branco", "#f2f2ea", 0.6)

    def box(self, sx, sy, sz, x, y, z, m, rx=0.0, bev=0.06):
        o = caixa("caixa", P(x, y + sy / 2, z), (sx, sz, sy), m, bev)
        if rx:
            o.rotation_euler = (math.radians(-rx), 0, 0)
        return o

    def wedge(self, sx, sy, sz, x, y, z, m, rot=0, flip=False):
        hx, hy, hz = sx / 2, sy / 2, sz / 2
        vs = [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz), (-hx, hy, hz), (hx, hy, hz)]
        out = []
        for vx, vy, vz in vs:
            if rot == 180:
                vx, vz = -vx, -vz
            if flip:
                vx, vy = -vx, -vy
            out.append(P(vx + x, vy + y + sy / 2, vz + z))
        return solido("rampa", out, [(0, 1, 2, 3), (3, 2, 5, 4), (0, 3, 4), (1, 5, 2), (0, 4, 5, 1)], m, 0.04)

    def wheel(self, d, w, x, y, z, m, lados=18):
        return cilindro("roda", P(x, y, z), d / 2, w, m, lados, rot=(0, math.pi / 2, 0), bevel=min(0.05, w * 0.2))

    def barrel(self, d, ln, x, y, z, m):
        return cilindro("cano", P(x, y, z - ln / 2), d / 2, ln, m, 14, rot=(math.pi / 2, 0, 0), bevel=0.02)

    def rod(self, d, ln, x, y, z, m):
        return cilindro("haste", P(x, y, z), d / 2, ln, m, 14, rot=(math.pi / 2, 0, 0), bevel=0.02)

    def cyl(self, d, h, x, y, z, m, lados=20):
        return cilindro("cil", P(x, y + h / 2, z), d / 2, h, m, lados, bevel=min(0.05, h * 0.3))

    def ball(self, d, x, y, z, m, seg=16):
        return esfera("bola", P(x, y, z), d / 2, m, seg, max(6, seg // 2 + 1))

    def disc(self, d, th, x, y, z, m):
        return cilindro("disco", P(x, y, z), d / 2, th, m, 16, rot=(math.pi / 2, 0, 0), bevel=min(0.03, th * 0.3))

    def side(self, d, th, x, y, z, m):
        return cilindro("emblema", P(x, y, z), d / 2, th, m, 16, rot=(0, math.pi / 2, 0), bevel=0)


def solido(nome, vs, fs, m, bev):
    """Malha fechada com as normais acertadas e chanfro leve."""
    me = bpy.data.meshes.new(nome)
    me.from_pydata(vs, [], fs)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    return aplicar(o, m, bev)


def perfil(nome, pts, x, w, m, bev=0.05):
    """Contorno (z, y) do Luau puxado na largura w em volta de x (esteira, lateral do Mark V)."""
    n = len(pts)
    vs = [P(x - w / 2, y, z) for z, y in pts] + [P(x + w / 2, y, z) for z, y in pts]
    fs = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    fs += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return solido(nome, vs, fs, m, bev)


def arredonda(pts, r, passos=5):
    """Polígono convexo (z, y) com os cantos arredondados (contorno afastado r para fora)."""
    n = len(pts)
    area = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
    s = 1 if area > 0 else -1
    out = []
    for i in range(n):
        a, b, c = pts[i - 1], pts[i], pts[(i + 1) % n]
        # normal para fora de cada aresta (z, y): (dy, -dz) no sentido anti-horário
        n1 = math.atan2(-s * (b[0] - a[0]), s * (b[1] - a[1]))
        n2 = math.atan2(-s * (c[0] - b[0]), s * (c[1] - b[1]))
        d = (n2 - n1) % (2 * math.pi)
        if s < 0:
            d = d - 2 * math.pi if d > 0 else d
        for k in range(passos + 1):
            t = n1 + d * k / passos
            out.append((b[0] + r * math.cos(t), b[1] + r * math.sin(t)))
    return out


def estadio(comp, alt, z0=0.0, passos=8):
    """Contorno (z, y) de uma esteira: retângulo com as duas pontas em meio círculo."""
    r = alt / 2
    zs = comp / 2 - r
    pts = []
    for k in range(passos + 1):
        a = -math.pi / 2 + math.pi * k / passos
        pts.append((z0 + zs + r * math.cos(a), r + r * math.sin(a)))
    for k in range(passos + 1):
        a = math.pi / 2 + math.pi * k / passos
        pts.append((z0 - zs + r * math.cos(a), r + r * math.sin(a)))
    return pts


# ---------------------------------------------------------------- peças comuns
def track(o, x, ln, rodas, d, para_lama=True):
    H = d + 0.32
    w = 0.92
    lado = 1 if x > 0 else -1
    zs = (ln - H) / 2
    perfil("esteira", estadio(ln, H), x, w, o.esteira, 0.08)
    n = max(4, int(ln / 0.62))
    for i in range(n):
        o.box(w + 0.04, 0.07, 0.16, x, H - 0.03, -zs + i * (2 * zs) / (n - 1), o.metal, bev=0.02)
    xo = x + lado * (w / 2 + 0.04)
    passo = (2 * zs - d * 0.3) / max(1, rodas - 1)
    for i in range(rodas):
        z = -zs + d * 0.15 + i * passo
        o.wheel(d * 0.84, 0.12, xo, H / 2, z, o.escuro)
        o.wheel(d * 0.36, 0.16, xo + lado * 0.03, H / 2, z, o.ouro, 12)
    for z in (-zs, zs):
        o.wheel(H * 0.7, 0.14, xo, H / 2, z, o.esteira)
        o.wheel(H * 0.3, 0.18, xo + lado * 0.03, H / 2, z, o.ouro, 12)
    if para_lama:
        o.box(w + 0.16, 0.1, ln - H * 0.7, x, H + 0.04, 0, o.cor, bev=0.03)
        o.box(w + 0.16, 0.1, H * 0.5, x, H - 0.18, -zs - H * 0.22, o.cor, 35, bev=0.03)
        o.box(w + 0.16, 0.1, H * 0.5, x, H - 0.18, zs + H * 0.22, o.cor, -35, bev=0.03)
    return H


def crew(o, x, y, z):
    o.cyl(0.84, 0.14, x, y, z, o.esteira)
    o.cyl(0.52, 0.46, x, y + 0.06, z, o.farda)
    o.ball(0.52, x, y + 0.76, z, o.pele)
    esfera("capacete", P(x, y + 0.84, z + 0.03), 0.28, o.farda, 16, 9, meia=True)
    o.cyl(0.72, 0.05, x, y + 0.84, z + 0.03, o.farda)
    for sx in (-1, 1):
        o.ball(0.09, x + sx * 0.1, y + 0.76, z - 0.23, o.esteira, 8)
        o.ball(0.035, x + sx * 0.1 + 0.02, y + 0.785, z - 0.27, o.luz, 6)
    tampa = cilindro("tampa", P(x, y + 0.42, z + 0.5), 0.37, 0.07, o.cor, 16, rot=(math.pi / 2 - 0.45, 0, 0), bevel=0.02)
    return tampa


def lamp(o, x, y, z, d):
    o.disc(d * 1.3, d * 0.5, x, y, z, o.esteira)
    o.ball(d, x, y, z - d * 0.22, o.luz, 10)


def emblem(o, x, y, z, d):
    lado = 1 if x > 0 else -1
    if o.ouro_on:
        o.side(d, 0.08, x + lado * 0.02, y, z, o.ouro)
        o.side(d * 0.45, 0.1, x + lado * 0.04, y, z, o.luz)
    else:
        o.side(d, 0.06, x, y, z, o.branco)
        o.side(d * 0.5, 0.08, x + lado * 0.02, y, z, o.escuro)


# ---------------------------------------------------------------- veículos
def willys(o):
    top = o.ouro_on
    o.box(2.0, 0.35, 4.3, 0, 0.6, 0, o.esteira)
    o.box(2.2, 0.75, 2.6, 0, 0.85, 0.75, o.cor, bev=0.18)
    for sx in (-1, 1):
        o.rod(0.4, 2.6, sx * 0.9, 1.6, 0.75, o.cor)
    o.box(1.8, 0.4, 2.6, 0, 1.4, 0.75, o.cor)
    o.box(1.7, 0.95, 1.7, 0, 0.85, -1.25, o.cor, bev=0.25)
    o.box(1.7, 0.95, 0.12, 0, 0.75, -2.14, o.escuro, bev=0.04)
    for i in range(-3, 4):
        o.box(0.08, 0.7, 0.06, i * 0.2, 0.85, -2.21, o.esteira, bev=0.01)
    o.cyl(0.56, 0.04, 0, 1.8, -1.2, o.branco)
    lamp(o, -0.62, 1.42, -2.2, 0.3)
    lamp(o, 0.62, 1.42, -2.2, 0.3)
    cilindro("parachoque", P(0, 0.62, -2.3), 0.12, 2.3, o.esteira, 12, rot=(0, math.pi / 2, 0), bevel=0.03)
    for wx, wz in ((1.12, -1.35), (-1.12, -1.35), (1.12, 1.45), (-1.12, 1.45)):
        o.wheel(1.16, 0.5, wx, 0.58, wz, o.esteira, 20)
        o.wheel(0.62, 0.54, wx, 0.58, wz, o.cor)
        o.wheel(0.26, 0.58, wx, 0.58, wz, o.ouro, 10)
        sx = 1 if wx > 0 else -1
        fz = -1 if wz < 0 else 1
        o.box(0.62, 0.1, 1.2, wx + sx * 0.02, 1.3, wz, o.cor, bev=0.03)
        o.rod(0.16, 1.2, wx + sx * 0.32, 1.35, wz, o.cor)
        o.box(0.62, 0.1, 0.5, wx + sx * 0.02, 1.12, wz + fz * 0.78, o.cor, -fz * 40, bev=0.03)
    o.box(1.9, 0.08, 0.1, 0, 2.62, -0.35, o.escuro, bev=0.02)
    o.box(0.1, 0.9, 0.1, -0.9, 1.72, -0.35, o.escuro, bev=0.02)
    o.box(0.1, 0.9, 0.1, 0.9, 1.72, -0.35, o.escuro, bev=0.02)
    vidro = mat("vidro", "#9fc6dc", 0.1, 0.2)
    o.box(1.7, 0.8, 0.04, 0, 1.8, -0.35, vidro, bev=0.01)
    banco = o.escuro
    for sx in (-0.5, 0.5):
        o.box(0.75, 0.3, 0.7, sx, 1.8, 0.45, banco, bev=0.1)
        o.box(0.75, 0.75, 0.16, sx, 1.8, 0.85, banco, bev=0.06)
    o.disc(0.46, 0.06, -0.5, 2.25, -0.05, o.esteira)
    o.cyl(0.5, 0.5, -0.5, 1.9, 0.45, o.farda)
    o.ball(0.5, -0.5, 2.62, 0.45, o.pele)
    esfera("capacete", P(-0.5, 2.7, 0.48), 0.27, o.farda, 16, 9, meia=True)
    o.cyl(0.7, 0.05, -0.5, 2.7, 0.48, o.farda)
    for sx in (-1, 1):
        o.ball(0.09, -0.5 + sx * 0.1, 2.62, 0.22, o.esteira, 8)
        o.ball(0.035, -0.48 + sx * 0.1, 2.645, 0.18, o.luz, 6)
    o.disc(1.05, 0.36, 0, 1.5, 2.25, o.esteira)
    o.disc(0.56, 0.4, 0, 1.5, 2.25, o.cor)
    o.disc(0.22, 0.44, 0, 1.5, 2.25, o.ouro)
    for sx in (-1, 1):
        o.box(0.42, 0.62, 0.3, sx * 0.78, 1.0, 2.2, o.escuro, bev=0.06)
    o.cyl(0.05, 2.6, -0.95, 1.6, 1.9, o.esteira, 6)
    o.box(0.03, 0.34, 0.5, -0.95, 3.8, 2.15, o.ouro if top else o.branco, bev=0.01)
    if top:
        o.box(2.24, 0.12, 2.64, 0, 1.25, 0.75, o.ouro, bev=0.03)
        emblem(o, 1.11, 1.25, 0.9, 0.55)
        emblem(o, -1.11, 1.25, 0.9, 0.55)


def markv(o):
    top = o.ouro_on
    loop = [(2.8, 0.3), (-2.4, 0.3), (-4.1, 2.3), (-3.5, 3.05), (2.9, 3.05), (3.45, 1.6)]
    madeira = o.escuro
    for sx in (-1.45, 1.45):
        lado = 1 if sx > 0 else -1
        perfil("esteira", arredonda(loop, 0.25), sx, 0.88, o.esteira, 0.08)
        miolo = [(2.6, 0.62), (-2.25, 0.62), (-3.7, 2.3), (-3.25, 2.78), (2.65, 2.78), (3.1, 1.6)]
        perfil("lateral", arredonda(miolo, 0.12), sx + lado * 0.03, 0.9, o.cor, 0.06)
        for i in range(12):
            o.box(0.92, 0.07, 0.14, sx, 3.27, -3.0 + i * 0.52, o.metal, bev=0.02)
        for i in range(7):
            o.wheel(0.42, 0.1, sx + lado * 0.5, 0.95, -2.1 + i * 0.78, o.escuro)
            o.wheel(0.16, 0.14, sx + lado * 0.52, 0.95, -2.1 + i * 0.78, o.ouro, 10)
        for i in range(9):
            o.ball(0.09, sx + lado * 0.48, 2.5, -2.2 + i * 0.6, o.ouro if top else o.escuro, 6)
        o.box(0.7, 1.2, 1.3, sx + lado * 0.75, 1.15, -0.2, o.cor, bev=0.12)
        o.cyl(1.2, 1.2, sx + lado * 0.75, 1.15, -0.85, o.cor)
        o.wheel(0.36, 0.9, sx + lado * 0.8, 2.35, -0.5, o.cor)
        o.barrel(0.24, 1.3, sx + lado * 1.0, 1.75, -1.4, o.metal)
        o.barrel(0.34, 0.22, sx + lado * 1.0, 1.75, -1.35, o.ouro if top else o.escuro)
    o.box(2.1, 2.2, 5.4, 0, 0.6, 0.3, o.cor, bev=0.1)
    o.box(1.9, 0.75, 1.3, 0, 2.6, -1.9, o.cor)
    o.wheel(1.3, 1.9, 0, 3.35, -1.9, o.cor, 24)
    for i in (-1, 0, 1):
        o.box(0.3, 0.1, 0.05, i * 0.5, 3.05, -2.56, o.esteira, bev=0.01)
    o.box(1.4, 0.7, 1.2, 0, 2.6, 1.5, o.cor)
    o.wheel(1.2, 1.4, 0, 3.3, 1.5, o.cor, 24)
    crew(o, 0, 3.75, -1.75)
    o.box(0.15, 0.2, 6.2, -0.9, 3.05, -0.2, o.metal, bev=0.03)
    o.box(0.15, 0.2, 6.2, 0.9, 3.05, -0.2, o.metal, bev=0.03)
    o.wheel(0.45, 2.8, 0, 3.55, 2.6, madeira, 12)
    o.cyl(0.25, 0.9, 0.6, 2.8, 0.3, o.metal, 10)
    if top:
        o.box(2.12, 0.14, 5.42, 0, 2.6, 0.3, o.ouro, bev=0.03)
        emblem(o, 2.33, 1.75, 0.6, 0.62)
        emblem(o, -2.33, 1.75, 0.6, 0.62)


def t34(o):
    top = o.ouro_on
    track(o, -1.45, 6.8, 5, 1.2)
    track(o, 1.45, 6.8, 5, 1.2)
    o.box(2.0, 1.1, 6.0, 0, 0.45, 0.2, o.escuro)
    o.box(3.5, 0.72, 4.3, 0, 1.45, 0.75, o.cor, bev=0.2)
    o.wedge(3.5, 0.72, 1.9, 0, 1.45, -2.35, o.cor)
    o.wedge(3.5, 0.6, 1.0, 0, 1.45, 3.4, o.cor, 180)
    o.box(0.7, 0.12, 0.5, -0.8, 1.72, -2.2, o.escuro, -20, bev=0.03)
    o.ball(0.3, 0.85, 1.75, -2.45, o.escuro, 10)
    o.barrel(0.1, 0.5, 0.85, 1.75, -2.55, o.metal)
    lamp(o, -1.35, 1.75, -2.6, 0.32)
    o.cyl(2.6, 0.75, 0, 2.17, -0.1, o.cor, 28)
    esfera("domo", P(0, 2.92, -0.1), 1.3, o.cor, 28, 12, meia=True).scale = (1, 1, 0.38)
    o.box(1.6, 0.6, 0.9, 0, 2.2, 1.2, o.cor, bev=0.25)
    o.wheel(0.95, 1.1, 0, 2.55, -1.3, o.escuro, 20)
    o.barrel(0.28, 3.6, 0, 2.55, -1.5, o.metal)
    o.barrel(0.42, 0.42, 0, 2.55, -4.9, o.ouro if top else o.metal)
    crew(o, 0.45, 3.15, 0.25)
    o.cyl(0.7, 0.14, -0.55, 3.2, 0.35, o.escuro)
    tambor = o.farda
    for sx in (-1.1, 1.1):
        o.barrel(0.62, 1.1, sx, 2.0, 3.45, tambor)
    o.box(1.0, 0.4, 0.5, 1.15, 2.17, -1.0, tambor, bev=0.06)
    emblem(o, 1.31, 2.6, 0.3, 0.6)
    emblem(o, -1.31, 2.6, 0.3, 0.6)
    if top:
        o.cyl(2.68, 0.14, 0, 2.5, -0.1, o.ouro, 28)
        o.box(3.54, 0.1, 4.32, 0, 2.06, 0.75, o.ouro, bev=0.03)


def m48(o):
    top = o.ouro_on
    track(o, -1.62, 7.0, 6, 1.0)
    track(o, 1.62, 7.0, 6, 1.0)
    caixas = o.farda
    for sx in (-1.62, 1.62):
        for i in range(3):
            o.wheel(0.3, 0.5, sx, 1.42, -1.8 + i * 1.8, o.esteira, 12)
        o.box(0.75, 0.6, 1.4, sx * 1.12, 1.38, 1.6, caixas, bev=0.15)
    o.box(2.4, 1.0, 6.2, 0, 0.45, 0, o.escuro)
    o.box(3.4, 0.62, 4.8, 0, 1.38, 0.6, o.cor, bev=0.2)
    o.wheel(0.9, 3.4, 0, 1.55, -2.0, o.cor, 20)
    o.wedge(3.4, 0.42, 1.0, 0, 1.58, -2.3, o.cor)
    lamp(o, -1.3, 1.7, -2.5, 0.3)
    lamp(o, 1.3, 1.7, -2.5, 0.3)
    for i in range(7):
        o.box(2.4, 0.06, 0.12, 0, 2.0, 1.4 + i * 0.3, o.esteira, bev=0.01)
    o.cyl(3.0, 0.6, 0, 2.0, 0.0, o.cor, 30)
    esfera("domo", P(0, 2.6, 0.0), 1.5, o.cor, 30, 12, meia=True).scale = (1, 1, 0.55)
    o.box(2.0, 0.9, 0.9, 0, 2.15, 1.55, o.cor, bev=0.3)
    o.wheel(1.0, 1.3, 0, 2.5, -1.45, o.escuro, 20)
    o.barrel(0.26, 4.6, 0, 2.5, -1.6, o.metal)
    o.barrel(0.42, 0.7, 0, 2.5, -3.6, o.metal)
    o.barrel(0.36, 0.4, 0, 2.5, -6.1, o.ouro if top else o.metal)
    o.box(0.8, 0.12, 0.3, 0, 2.95, -1.3, o.escuro, bev=0.02)
    o.disc(0.7, 0.5, 0, 3.4, -1.45, o.escuro)
    o.ball(0.52, 0, 3.4, -1.66, o.luz, 14)
    o.cyl(0.95, 0.4, 0.62, 3.05, 0.45, o.cor)
    esfera("cupula", P(0.62, 3.45, 0.45), 0.47, o.escuro, 16, 8, meia=True)
    o.barrel(0.1, 0.9, 0.62, 3.55, 0.05, o.metal)
    crew(o, -0.62, 3.1, 0.55)
    o.cyl(0.05, 2.2, -1.0, 3.0, 1.3, o.esteira, 6)
    emblem(o, 1.52, 2.4, 0.2, 0.62)
    emblem(o, -1.52, 2.4, 0.2, 0.62)
    if top:
        o.cyl(3.08, 0.14, 0, 2.5, 0.0, o.ouro, 30)
        o.box(3.44, 0.1, 4.82, 0, 1.98, 0.6, o.ouro, bev=0.03)


FEITO = {"willys": willys, "markv": markv, "t34": t34, "m48": m48}


def _fazer(vid, ouro):
    def f():
        FEITO[vid](Kit(vid, ouro))
        return juntar("veiculo_%s%s" % (vid, "_ouro" if ouro else ""))
    return f


MODELOS = {}
for _v in FEITO:
    MODELOS["veiculo_" + _v] = _fazer(_v, False)
    MODELOS["veiculo_" + _v + "_ouro"] = _fazer(_v, True)
