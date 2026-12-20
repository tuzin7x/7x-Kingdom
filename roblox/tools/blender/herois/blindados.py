# 7x Kingdom — blindados das três épocas, no lugar dos tanques de mapa/tropas.py (que eram o mesmo tanque em
# três tamanhos). Cada nível tem a silhueta da sua época, sem copiar um modelo real nem levar insígnia nacional
# (só a estrela branca neutra):
#   tropa_tnk_1  1ª Guerra: carro leve de torre octogonal, roda-guia alta na frente, longarinas rebitadas e cauda
#   tropa_tnk_2  2ª Guerra: tanque médio de casco inclinado, rodas grandes, torre fundida e canhão com freio de boca
#   tropa_tnk_3  Guerra Fria: carro de combate baixo, saias laterais, torre em cúpula, canhão longo com evacuador,
#                lança-fumígenos, holofote e antena com flâmula
# O tanquista na escotilha usa o corpo dos comandantes (soldados.py), com capacete acolchoado ou de comunicação.
# Frente em -Y, chão em z = 0, 1 unidade = 1 stud (o jogo ajusta o tamanho à largura da unidade).
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import juntar, mat  # noqa: E402
from _boneco import PT, Boneco  # noqa: E402
from _formas import _objeto, anel, caixa_lisa, calota, disco, elipsoide, estrela, loft, tubo  # noqa: E402
from soldados import Soldado  # noqa: E402

RX = (0, math.pi / 2, 0)  # cilindro deitado no eixo X (rodas)
RY = (math.pi / 2, 0, 0)  # cilindro deitado no eixo Y (canos)


# ---------------------------------------------------------------- formas
def prisma(nome, perfil, x0, x1, m, bevel=0.04):
    """Perfil (y, z) no sentido anti-horário visto de +X, extrudado de x0 a x1; cantos chanfrados, faces planas."""
    n = len(perfil)
    vs = [(x0, y, z) for y, z in perfil] + [(x1, y, z) for y, z in perfil]
    fs = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    fs += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    o = _objeto(nome, vs, fs, m, suave=False)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    bm.to_mesh(o.data)
    bm.free()
    if bevel > 0:
        md = o.modifiers.new("chanfro", "BEVEL")
        md.width = bevel
        md.segments = 2
        md.limit_method = "ANGLE"
    return o


def _casco(pontos):
    """Envoltória convexa (y, z), anti-horária."""
    pts = sorted(set(pontos))
    def cruz(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    baixo, cima = [], []
    for p in pts:
        while len(baixo) >= 2 and cruz(baixo[-2], baixo[-1], p) <= 0:
            baixo.pop()
        baixo.append(p)
    for p in reversed(pts):
        while len(cima) >= 2 and cruz(cima[-2], cima[-1], p) <= 0:
            cima.pop()
        cima.append(p)
    return baixo[:-1] + cima[:-1]


def esteira(x, largura, rodas, m, passo=0.24, garra=0.06):
    """Lagarta: a volta por fora das rodas (círculos (y, z, r)), com as garras dos elos marcadas no contorno."""
    amostras = []
    for y, z, r in rodas:
        r2 = r + 0.08
        for i in range(32):
            a = i / 32 * math.tau
            amostras.append((round(y + math.cos(a) * r2, 4), round(z + math.sin(a) * r2, 4)))
    casco = _casco(amostras)
    # reamostra o contorno no passo dos elos, alternando garra para fora
    seg = [(casco[i], casco[(i + 1) % len(casco)]) for i in range(len(casco))]
    total = sum(math.dist(a, b) for a, b in seg)
    n = max(24, int(total / passo) * 2)
    perfil = []
    for k in range(n):
        d = k / n * total
        for a, b in seg:
            L = math.dist(a, b)
            if d <= L or (a, b) == seg[-1]:
                t = d / L if L else 0
                p = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
                nrm = Vector((b[1] - a[1], -(b[0] - a[0]))).normalized() if L else Vector((0, 0))
                g = garra if k % 2 == 0 else 0.0
                perfil.append((p[0] + nrm.x * g, p[1] + nrm.y * g))
                break
            d -= L
    return prisma("esteira", perfil, x - largura / 2, x + largura / 2, m, bevel=0)


def roda(x, y, z, r, larg, aro, cubo, borracha=None, lado=1):
    disco("roda", (x, y, z), r, larg, aro, 16, rot=RX, bevel=0.03)
    if borracha is not None:
        anel("roda_borracha", (x + lado * larg * 0.1, y, z), r * 0.93, r * 0.09, borracha, rot=RX, seg=16, seg2=4)
    disco("roda_cubo", (x + lado * larg * 0.5, y, z), r * 0.38, 0.1, cubo, 10, rot=RX, bevel=0.0)


def rebites(pts, m, r=0.045):
    for p in pts:
        elipsoide("rebite", p, (r, r, r), m, 5, 3)


# ---------------------------------------------------------------- tanquista
class Tanquista(Soldado):
    """Soldado da cintura para cima (as pernas ficam dentro da torre): sem mochila nem fuzil, as mãos na borda
    da escotilha, capacete acolchoado de couro com óculos (1ª e 2ª Guerra) ou de comunicação (Guerra Fria)."""

    def __init__(self, nivel, var=0):
        super().__init__(min(nivel, 3), var)
        self.chapeu_tipo = "tanquista" if nivel < 3 else "comunicacao"
        self.m_couro = mat("couro_tanquista", "#4a3322", 0.6)
        self.mao_d, self.mao_e = (-0.78, -0.5, 3.05), (0.8, -0.42, 3.15)

    def pernas(self):
        pass

    def tronco_(self):
        Boneco.tronco_(self)

    def _fuzil(self):
        pass

    def _chapeu(self):
        z = 4.62
        mc, me, mo = self.m_couro, self.m_escuro, self.m_ouro
        if self.chapeu_tipo == "comunicacao":
            # capacete liso com conchas nas orelhas e microfone
            calota("capacete", (0, 0.04, z + 0.9), (0.64, 0.68, 0.62), self.m_equip, [((0, 0, 1), -0.05)], 28, 14)
            for sx in (-1, 1):
                disco("capacete_concha", (sx * 0.6, 0.05, z + 0.72), 0.22, 0.14, me, 16, rot=RX, bevel=0.03)
            tubo("capacete_microfone", [((-0.62, -0.05, z + 0.62), 0.025), ((-0.45, -0.45, z + 0.3), 0.025),
                                       ((-0.15, -0.6, z + 0.28), 0.025)], me, 6)
            elipsoide("capacete_microfone_ponta", (-0.12, -0.6, z + 0.28), (0.06, 0.05, 0.05), me, 8, 6)
            return
        # gorro de couro acolchoado: calota com gomos, abas nas orelhas e óculos de proteção na testa
        calota("capacete", (0, 0.04, z + 0.86), (0.62, 0.66, 0.6), mc, [((0, 0, 1), -0.08)], 28, 14)
        for k in (-1, 0, 1):
            tubo("capacete_gomo", [((k * 0.22, -0.6, z + 0.86), 0.05), ((k * 0.24, -0.25, z + 1.38), 0.05),
                                   ((k * 0.22, 0.35, z + 1.36), 0.05), ((k * 0.2, 0.66, z + 0.9), 0.05)], mc, 8)
        for sx in (-1, 1):
            elipsoide("capacete_aba", (sx * 0.56, 0.06, z + 0.62), (0.12, 0.26, 0.3), mc, 12, 8)
        tubo("capacete_tira", [((-0.62, 0.02, z + 1.0), 0.04), ((-0.4, -0.5, z + 1.06), 0.04),
                               ((0.4, -0.5, z + 1.06), 0.04), ((0.62, 0.02, z + 1.0), 0.04)], me, 8, achatar=0.6)
        for sx in (-1, 1):
            anel("capacete_oculos", (sx * 0.2, -0.56, z + 1.1), 0.15, 0.035, mo, rot=(math.pi / 2 - 0.25, 0, 0),
                 seg=18, seg2=5)
            disco("capacete_lente", (sx * 0.2, -0.55, z + 1.1), 0.13, 0.03, mat("vidro_oculos", "#6fa7c4", 0.1, 0.4),
                  16, rot=(math.pi / 2 - 0.25, 0, 0), bevel=0)


def tanquista(nivel, x, y, z, escala, rz=0.0, var=0):
    """Monta o tanquista com a cintura em (x, y, z); reduz as malhas antes de juntar com o tanque."""
    antes = set(bpy.context.scene.objects)
    Tanquista(nivel, var).montar()
    novos = [o for o in bpy.context.scene.objects if o not in antes and o.type == "MESH"]
    cintura = 3.95  # altura do cinto no boneco já com a proporção heroica
    M = Matrix.Translation((x, y, z - cintura * escala)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Scale(escala, 4)
    for o in novos:
        o.matrix_world = M @ o.matrix_world
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=md.name)
        if len(o.data.polygons) > 200:
            dm = o.modifiers.new("reduzir", "DECIMATE")
            dm.ratio = 0.35
            bpy.ops.object.modifier_apply(modifier=dm.name)
    # some o que ficou abaixo da escotilha (tronco de baixo), só para economizar triângulos
    for o in novos:
        if max((o.matrix_world @ v.co).z for v in o.data.vertices) < z - 0.15:
            bpy.data.objects.remove(o, do_unlink=True)


def escotilha(x, y, z, r, m, tampa_m, lado=1):
    anel("escotilha", (x, y, z + 0.04), r, 0.06, m, seg=20, seg2=6)
    # tampa aberta, em pé atrás do tanquista
    disco("escotilha_tampa", (x + lado * 0.1, y + r + 0.05, z + r * 0.85), r * 0.95, 0.07, tampa_m, 18,
          rot=(math.pi / 2 - 0.35, 0, 0), bevel=0.02)


def estrela_lados(x, y, z, r, m):
    for sx in (-1, 1):
        estrela("estrela", (sx * x, y, z), r, 0.02, m, rot=(math.pi / 2, 0, sx * math.pi / 2))


# ---------------------------------------------------------------- 1ª Guerra
def tnk1():
    blind = mat("blindagem_1", "#7a6c48", 0.7, 0.25)
    blind2 = mat("blindagem_1b", "#5f5436", 0.75, 0.25)
    lag = mat("esteira", "#2b2a28", 0.8, 0.3)
    ferro = mat("metal", "#3a3e42", 0.35, 0.75)
    madeira = mat("madeira", "#7a4c2a", 0.7)
    branco = mat("estrela", "#f2efe4", 0.6)
    # lagartas: roda-guia alta e grande na frente, roda motriz atrás, rodinhas embaixo
    rodas_l = [(-2.0, 1.0, 0.62), (1.95, 0.72, 0.48), (-1.1, 0.3, 0.22), (1.2, 0.3, 0.22)]
    for sx in (-1, 1):
        x = sx * 0.98
        esteira(x, 0.52, rodas_l, lag)
        disco("roda_guia", (x + sx * 0.27, -2.0, 1.0), 0.5, 0.08, madeira, 16, rot=RX, bevel=0.02)
        disco("roda_cubo", (x + sx * 0.32, -2.0, 1.0), 0.16, 0.08, ferro, 10, rot=RX, bevel=0.01)
        for k in range(6):
            a = k / 6 * math.pi
            tubo("roda_raio", [((x + sx * 0.3, -2.0 + math.cos(a) * 0.44, 1.0 + math.sin(a) * 0.44), 0.03),
                               ((x + sx * 0.3, -2.0 - math.cos(a) * 0.44, 1.0 - math.sin(a) * 0.44), 0.03)], ferro, 5)
        disco("roda", (x + sx * 0.27, 1.95, 0.72), 0.38, 0.08, ferro, 14, rot=RX, bevel=0.02)
        # longarina rebitada sobre a lagarta (a viga da suspensão dos carros da época)
        xl = x + sx * 0.3
        prisma("longarina", [(-1.55, 0.42), (1.45, 0.42), (1.6, 0.95), (-1.25, 1.22)],
               xl - 0.04, xl + 0.04, blind2, bevel=0.015)
        rebites([(xl + sx * 0.05, -1.2 + k * 0.5, 0.52) for k in range(6)], ferro, 0.04)
        rebites([(xl + sx * 0.05, -1.0 + k * 0.5, 1.02 - k * 0.02) for k in range(5)], ferro, 0.04)
    # casco estreito e alto: nariz inclinado, teto em degraus
    perfil = [(-2.45, 0.7), (2.15, 0.7), (2.15, 1.45), (1.4, 1.75), (-0.75, 1.75), (-1.55, 1.5), (-2.5, 1.15)]
    prisma("casco", perfil, -0.72, 0.72, blind, bevel=0.05)
    caixa_lisa("casco_visor", (0, -2.05, 1.38), (0.9, 0.12, 0.28), blind2, 0.03, rot=(0.45, 0, 0))
    for sx in (-1, 1):
        caixa_lisa("casco_fresta", (sx * 0.25, -2.14, 1.4), (0.2, 0.06, 0.05), lag, 0.01, rot=(0.45, 0, 0))
    rebites([(sx * 0.74, y, z) for sx in (-1, 1) for y in (-1.8, -1.0, -0.2, 0.6, 1.4) for z in (0.85, 1.55)], ferro)
    # cauda (para cruzar trincheiras)
    for sx in (-1, 1):
        prisma("cauda", [(2.1, 0.75), (2.1, 1.25), (3.05, 0.55), (3.05, 0.35)], sx * 0.5 - 0.05, sx * 0.5 + 0.05, blind2,
               bevel=0.015)
    caixa_lisa("cauda_trave", (0, 3.0, 0.45), (1.1, 0.1, 0.18), blind2, 0.02)
    # torre octogonal com cúpula, canhão curto e mantelete redondo
    tz, ty = 1.75, -0.25
    disco("torre", (0, ty, tz + 0.42), 0.68, 0.84, blind, 8, bevel=0.04, raio2=0.6)
    calota("torre_cupula", (0, ty, tz + 0.84), (0.6, 0.6, 0.22), blind2, [((0, 0, 1), 0.0)], 8, 6)
    disco("torre_respiro", (0, ty, tz + 1.12), 0.2, 0.1, blind2, 8, bevel=0.02)
    rebites([(math.cos(a) * 0.64, ty + math.sin(a) * 0.64, tz + h) for a in [i * math.pi / 4 + math.pi / 8 for i in range(8)]
             for h in (0.15, 0.68)], ferro, 0.035)
    elipsoide("mantelete", (0, ty - 0.62, tz + 0.45), (0.22, 0.16, 0.22), blind2, 12, 8)
    tubo("canhao", [((0, ty - 0.7, tz + 0.45), 0.075), ((0, ty - 1.45, tz + 0.45), 0.07)], ferro, 10)
    disco("canhao_boca", (0, ty - 1.45, tz + 0.45), 0.09, 0.08, ferro, 10, rot=RY, bevel=0.01)
    estrela_lados(0.66, ty, tz + 0.42, 0.22, branco)
    escotilha(0.0, ty + 0.15, tz + 1.12, 0.28, lag, blind2)
    # tanquista saindo da cúpula
    tanquista(1, 0.0, ty + 0.12, tz + 1.12, 0.27)
    return juntar("tropa_tnk_1")


# ---------------------------------------------------------------- 2ª Guerra
def tnk2():
    blind = mat("blindagem_2", "#5e6e3e", 0.6, 0.3)
    blind2 = mat("blindagem_2b", "#4c5a32", 0.65, 0.3)
    lag = mat("esteira", "#2b2a28", 0.8, 0.3)
    borracha = mat("borracha", "#1f1e1c", 0.9)
    ferro = mat("metal", "#3a3e42", 0.35, 0.75)
    rodas_m = mat("rodas", "#55613a", 0.6, 0.3)
    madeira = mat("madeira", "#7a4c2a", 0.7)
    branco = mat("estrela", "#f2efe4", 0.6)
    ouro = mat("ouro", "#e0b443", 0.25, 1.0)
    ys = [-1.95, -0.98, 0.0, 0.98, 1.95]
    rodas_l = [(-2.75, 0.85, 0.36), (2.75, 0.8, 0.38)] + [(y, 0.5, 0.46) for y in ys]
    for sx in (-1, 1):
        x = sx * 1.38
        esteira(x, 0.66, rodas_l, lag)
        for y in ys:
            roda(x + sx * 0.36, y, 0.5, 0.45, 0.1, rodas_m, ferro, borracha, sx)
        roda(x + sx * 0.36, -2.75, 0.85, 0.32, 0.1, ferro, ferro, None, sx)
        roda(x + sx * 0.36, 2.75, 0.8, 0.3, 0.1, rodas_m, ferro, borracha, sx)
        # para-lama inclinado sobre a lagarta
        caixa_lisa("paralama", (x, 0, 1.32), (0.84, 6.1, 0.08), blind2, 0.02)
        caixa_lisa("paralama_frente", (x, -3.12, 1.18), (0.84, 0.5, 0.08), blind2, 0.02, rot=(-0.5, 0, 0))
    # casco: glacis bem inclinado, laterais altas e traseira em degrau
    perfil = [(-2.95, 0.6), (2.85, 0.6), (2.9, 1.25), (2.55, 1.62), (-1.55, 1.62), (-3.05, 0.95)]
    prisma("casco", perfil, -1.05, 1.05, blind, bevel=0.06)
    prisma("casco_lateral", [(-1.6, 1.3), (2.6, 1.3), (2.55, 1.595), (-1.55, 1.595)], -1.38, 1.38, blind, bevel=0.04)
    # metralhadora do casco, faróis, ganchos e ferramentas
    elipsoide("casco_bola", (0.55, -2.15, 1.32), (0.18, 0.14, 0.18), blind2, 12, 8)
    tubo("metralhadora", [((0.55, -2.25, 1.33), 0.035), ((0.55, -2.65, 1.3), 0.035)], ferro, 6)
    for sx in (-1, 1):
        disco("farol", (sx * 0.8, -2.6, 1.28), 0.12, 0.14, ouro, 12, rot=(math.pi / 2 - 0.5, 0, 0), bevel=0.02)
        anel("gancho", (sx * 0.7, -3.0, 0.75), 0.12, 0.035, ferro, rot=RX, seg=12, seg2=4)
    tubo("pa_cabo", [((-1.0, 0.3, 1.64), 0.03), ((-1.0, 1.6, 1.64), 0.03)], madeira, 6)
    caixa_lisa("pa", (-1.0, 1.75, 1.64), (0.22, 0.3, 0.03), ferro, 0.01)
    # tambores de combustível atrás
    for sx in (-1, 1):
        disco("tambor", (sx * 0.6, 2.95, 1.25), 0.24, 0.7, blind2, 14, rot=RX, bevel=0.03)
        for dx in (-0.22, 0.22):
            anel("tambor_aro", (sx * 0.6 + dx, 2.95, 1.25), 0.245, 0.02, ferro, rot=RX, seg=16, seg2=4)
    # torre fundida arredondada, mantelete, canhão longo com freio de boca
    tz, ty = 1.62, 0.15
    loft("torre", [(tz, 1.02, 1.2, 0, ty + 0.1), (tz + 0.35, 1.05, 1.24, 0, ty + 0.12), (tz + 0.68, 0.94, 1.12, 0, ty + 0.18),
                   (tz + 0.86, 0.7, 0.86, 0, ty + 0.22), (tz + 0.92, 0.35, 0.45, 0, ty + 0.24)], blind, 28)
    anel("torre_anel", (0, ty + 0.1, tz + 0.02), 1.02, 0.06, blind2, seg=28, seg2=4, escala=(1, 1.17, 1))
    caixa_lisa("mantelete", (0, ty - 1.0, tz + 0.42), (0.72, 0.34, 0.5), blind2, 0.1, seg=3)
    tubo("canhao", [((0, ty - 1.1, tz + 0.42), 0.12), ((0, ty - 2.2, tz + 0.42), 0.105),
                    ((0, ty - 3.75, tz + 0.42), 0.095)], ferro, 12)
    disco("canhao_freio", (0, ty - 3.85, tz + 0.42), 0.17, 0.32, ferro, 12, rot=RY, bevel=0.03)
    for sx in (-1, 1):
        caixa_lisa("canhao_freio_fenda", (sx * 0.17, ty - 3.85, tz + 0.42), (0.04, 0.16, 0.14), lag, 0.01)
    estrela_lados(1.0, ty + 0.15, tz + 0.4, 0.28, branco)
    # cúpula do comandante e periscópio
    cx, cy = 0.38, ty + 0.55
    disco("cupula", (cx, cy, tz + 0.98), 0.34, 0.22, blind2, 16, bevel=0.04)
    caixa_lisa("periscopio", (-0.4, ty + 0.1, tz + 0.95), (0.16, 0.2, 0.16), lag, 0.02)
    escotilha(cx, cy, tz + 1.09, 0.27, lag, blind2)
    # caixa de material atrás da torre
    caixa_lisa("carga", (0, ty + 1.35, tz + 0.35), (1.3, 0.35, 0.4), madeira, 0.04)
    tanquista(2, cx, cy, tz + 1.09, 0.36, var=1)
    return juntar("tropa_tnk_2")


# ---------------------------------------------------------------- Guerra Fria
def tnk3():
    blind = mat("blindagem_3", "#5d6e80", 0.55, 0.35)
    blind2 = mat("blindagem_3b", "#4a5868", 0.6, 0.35)
    lag = mat("esteira", "#2b2a28", 0.8, 0.3)
    borracha = mat("borracha", "#1f1e1c", 0.9)
    ferro = mat("metal", "#3a3e42", 0.35, 0.75)
    branco = mat("estrela", "#f2efe4", 0.6)
    ouro = mat("ouro", "#e0b443", 0.25, 1.0)
    vidro = mat("vidro", "#9fd3f0", 0.1, 0.3)
    ys = [-2.35, -1.42, -0.48, 0.48, 1.42, 2.35]
    rodas_l = [(-3.1, 0.8, 0.34), (3.15, 0.85, 0.42)] + [(y, 0.45, 0.42) for y in ys]
    for sx in (-1, 1):
        x = sx * 1.62
        esteira(x, 0.72, rodas_l, lag)
        for y in ys:
            roda(x + sx * 0.39, y, 0.45, 0.4, 0.1, blind2, ferro, borracha, sx)
        roda(x + sx * 0.39, 3.15, 0.85, 0.36, 0.1, ferro, ferro, None, sx)
        # saia lateral cobrindo a metade de cima das rodas, com o friso de borracha embaixo
        caixa_lisa("saia", (x + sx * 0.5, -0.1, 1.05), (0.07, 6.3, 0.62), blind, 0.02)
        caixa_lisa("saia_borracha", (x + sx * 0.5, -0.1, 0.7), (0.05, 6.3, 0.12), borracha, 0.01)
        for k in range(5):
            caixa_lisa("saia_junta", (x + sx * 0.54, -2.6 + k * 1.25, 1.05), (0.03, 0.05, 0.6), blind2, 0.01)
        caixa_lisa("paralama", (x, -0.1, 1.38), (0.9, 6.6, 0.07), blind2, 0.02)
    # casco baixo e largo com glacis inclinado
    perfil = [(-3.35, 0.55), (3.3, 0.55), (3.35, 1.15), (3.1, 1.42), (-2.15, 1.42), (-3.5, 0.95)]
    prisma("casco", perfil, -1.2, 1.2, blind, bevel=0.06)
    prisma("casco_lateral", [(-2.15, 1.2), (3.1, 1.2), (3.05, 1.395), (-2.15, 1.395)], -1.62, 1.62, blind, bevel=0.03)
    for sx in (-1, 1):
        disco("farol", (sx * 1.15, -2.95, 1.35), 0.11, 0.12, ouro, 12, rot=RY, bevel=0.02)
        caixa_lisa("farol_grade", (sx * 1.15, -3.02, 1.35), (0.28, 0.04, 0.26), ferro, 0.01)
    caixa_lisa("motor_grade", (0, 2.4, 1.45), (1.9, 1.0, 0.06), blind2, 0.02)
    for k in range(6):
        caixa_lisa("motor_fenda", (0, 2.0 + k * 0.16, 1.49), (1.7, 0.05, 0.03), lag, 0.005)
    # torre em cúpula baixa
    tz, ty = 1.42, 0.25
    loft("torre", [(tz, 1.4, 1.62, 0, ty + 0.2), (tz + 0.3, 1.38, 1.6, 0, ty + 0.22), (tz + 0.6, 1.15, 1.34, 0, ty + 0.28),
                   (tz + 0.78, 0.72, 0.86, 0, ty + 0.32), (tz + 0.84, 0.25, 0.3, 0, ty + 0.34)], blind, 32)
    anel("torre_anel", (0, ty + 0.2, tz + 0.02), 1.4, 0.06, blind2, seg=32, seg2=4, escala=(1, 1.16, 1))
    caixa_lisa("mantelete", (0, ty - 1.32, tz + 0.38), (0.62, 0.3, 0.46), blind2, 0.08, seg=3)
    # canhão longo: luva térmica em faixas, evacuador de fumaça no meio, boca simples
    gz = tz + 0.38
    tubo("canhao", [((0, ty - 1.4, gz), 0.13), ((0, ty - 5.9, gz), 0.11)], ferro, 12)
    for k in range(3):
        anel("canhao_luva", (0, ty - 1.9 - k * 0.9, gz), 0.145, 0.03, blind2, rot=RY, seg=16, seg2=4)
    elipsoide("canhao_evacuador", (0, ty - 3.7, gz), (0.2, 0.55, 0.2), blind2, 14, 10)
    disco("canhao_boca", (0, ty - 5.92, gz), 0.13, 0.12, ferro, 12, rot=RY, bevel=0.02)
    # lança-fumígenos dos dois lados, holofote infravermelho à direita do canhão
    for sx in (-1, 1):
        for k in range(3):
            tubo("fumigeno", [((sx * (0.95 + k * 0.12), ty - 0.95 + k * 0.06, tz + 0.5), 0.05),
                              ((sx * (1.05 + k * 0.12), ty - 1.2 + k * 0.06, tz + 0.62), 0.05)], ferro, 8)
    caixa_lisa("holofote", (0.7, ty - 1.05, tz + 0.95), (0.42, 0.34, 0.38), blind2, 0.06)
    disco("holofote_vidro", (0.7, ty - 1.23, tz + 0.95), 0.15, 0.03, vidro, 16, rot=RY, bevel=0)
    estrela_lados(1.36, ty + 0.25, tz + 0.32, 0.26, branco)
    # cesto de carga atrás da torre, metralhadora na cúpula, antena com flâmula
    caixa_lisa("cesto", (0, ty + 1.95, tz + 0.4), (1.9, 0.5, 0.42), blind2, 0.03)
    caixa_lisa("cesto_lona", (0, ty + 1.95, tz + 0.62), (1.7, 0.42, 0.14), mat("lona", "#6b6a52", 0.9), 0.06)
    cx, cy = -0.5, ty + 0.55
    disco("cupula", (cx, cy, tz + 0.88), 0.36, 0.2, blind2, 16, bevel=0.04)
    tubo("metralhadora", [((cx + 0.25, cy - 0.25, tz + 1.05), 0.035), ((cx + 0.25, cy - 1.0, tz + 1.08), 0.03)], ferro, 6)
    caixa_lisa("metralhadora_caixa", (cx + 0.25, cy - 0.2, tz + 1.05), (0.14, 0.26, 0.14), ferro, 0.02)
    escotilha(cx, cy, tz + 0.98, 0.28, lag, blind2, lado=-1)
    tubo("antena", [((1.0, ty + 1.1, tz + 0.8), 0.03), ((1.05, ty + 1.2, tz + 3.0), 0.015)], lag, 5)
    caixa_lisa("flamula", (1.05, ty + 1.48, tz + 2.75), (0.02, 0.5, 0.3), ouro, 0.01)
    tanquista(3, cx, cy, tz + 0.98, 0.38, var=2)
    return juntar("tropa_tnk_3")


MODELOS = {"tropa_tnk_1": tnk1, "tropa_tnk_2": tnk2, "tropa_tnk_3": tnk3}
