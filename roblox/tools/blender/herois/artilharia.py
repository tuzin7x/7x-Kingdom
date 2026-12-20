# 7x Kingdom — artilharia das três épocas, no lugar das peças de blocos de mapa/tropas.py:
#   tropa_art_1  1ª Guerra: canhão de campanha com rodas raiadas de madeira, escudo, conteira única e pá
#   tropa_art_2  2ª Guerra: obuseiro com pneus, escudo inclinado, freio de boca e conteiras abertas
#   tropa_art_3  Guerra Fria: caminhão 6x6 lança-foguetes (cabine arredondada, caixa de tubos erguida)
# O artilheiro tem o corpo dos comandantes (soldados.py) e segura uma granada de latão.
# Frente em -Y, chão em z = 0, 1 unidade = 1 stud. Tudo genérico, sem insígnias nacionais.
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import juntar, mat  # noqa: E402
from _formas import anel, caixa_lisa, calota, disco, elipsoide, loft, tubo  # noqa: E402
from soldados import PT, Soldado, _braco_novo  # noqa: E402
from blindados import RX, RY, prisma  # noqa: E402


# ---------------------------------------------------------------- artilheiro
class Artilheiro(Soldado):
    """Soldado sem fuzil: leva uma granada de latão entre as mãos, pronta para carregar a peça."""

    def _fuzil(self):
        d, e = _braco_novo(self.mao_d), _braco_novo(self.mao_e)
        eixo = (e - d).normalized()
        latao = mat("latao", "#c99a3c", 0.3, 0.9)
        ponta = mat("metal", "#3a3e42", 0.35, 0.75)
        a, b = d - eixo * 0.25, e + eixo * 0.2
        tubo("granada", [(a, 0.19), (b, 0.19)], latao, 14)
        tubo("granada_ponta", [(b, 0.19), (b + eixo * 0.28, 0.12), (b + eixo * 0.45, 0.02)], ponta, 14)
        disco("granada_culote", tuple(a - eixo * 0.02), 0.21, 0.05, latao, 16, rot=_rot(eixo), bevel=0.01)


def _rot(eixo):
    return Vector((0, 0, 1)).rotation_difference(eixo).to_euler()


def artilheiro(nivel, x, y, rz, escala, var=0):
    antes = set(bpy.context.scene.objects)
    Artilheiro(nivel, var).montar()
    novos = [o for o in bpy.context.scene.objects if o not in antes and o.type == "MESH"]
    M = Matrix.Translation((x, y, -PT * escala)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Scale(escala, 4)
    for o in novos:
        o.matrix_world = M @ o.matrix_world
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=md.name)
        if len(o.data.polygons) > 200:
            dm = o.modifiers.new("reduzir", "DECIMATE")
            dm.ratio = 0.35
            bpy.ops.object.modifier_apply(modifier=dm.name)


# ---------------------------------------------------------------- peças comuns
def roda_raiada(x, y, z, r, madeira, ferro, raios=12):
    anel("roda_aro", (x, y, z), r - 0.05, 0.07, ferro, rot=RX, seg=28, seg2=5, escala=(1, 1, 1))
    anel("roda_cambota", (x, y, z), r - 0.15, 0.06, madeira, rot=RX, seg=28, seg2=5)
    disco("roda_cubo", (x, y, z), 0.15, 0.3, madeira, 12, rot=RX, bevel=0.03)
    disco("roda_tampa", (x + math.copysign(0.17, x), y, z), 0.08, 0.06, ferro, 10, rot=RX, bevel=0.01)
    for k in range(raios):
        a = k / raios * math.tau
        tubo("roda_raio", [((x, y + math.cos(a) * 0.14, z + math.sin(a) * 0.14), 0.035),
                           ((x, y + math.cos(a) * (r - 0.17), z + math.sin(a) * (r - 0.17)), 0.028)], madeira, 5)


def pneu(x, y, z, r, larg, borracha, aro, cubo, sulcos=True):
    disco("pneu", (x, y, z), r, larg, borracha, 20, rot=RX, bevel=0.08)
    disco("pneu_aro", (x + math.copysign(larg * 0.42, x), y, z), r * 0.58, 0.08, aro, 16, rot=RX, bevel=0.03)
    disco("pneu_cubo", (x + math.copysign(larg * 0.5, x), y, z), r * 0.22, 0.1, cubo, 10, rot=RX, bevel=0.02)
    for k in range(6):
        a = k / 6 * math.tau
        elipsoide("pneu_porca", (x + math.copysign(larg * 0.48, x), y + math.cos(a) * r * 0.36, z + math.sin(a) * r * 0.36),
                  (0.03, 0.03, 0.03), cubo, 5, 3)
    if sulcos:
        for k in range(16):
            a = k / 16 * math.tau
            caixa_lisa("pneu_garra", (x, y + math.cos(a) * r, z + math.sin(a) * r), (larg * 0.8, 0.07, 0.06), borracha,
                       0.01, rot=(a, 0, 0))


def cano(p0, p1, r0, r1, m, n=12):
    tubo("cano", [(Vector(p0), r0), (Vector(p1), r1)], m, n)


# ---------------------------------------------------------------- 1ª Guerra
def art1():
    verde = mat("verde_1", "#6b6f45", 0.6, 0.3)
    verde2 = mat("verde_1b", "#565a36", 0.65, 0.3)
    madeira = mat("madeira", "#7a4c2a", 0.7)
    ferro = mat("metal", "#3a3e42", 0.35, 0.75)
    caixote = mat("caixote", "#8a6a3a", 0.8)
    latao = mat("latao", "#c99a3c", 0.3, 0.9)
    eixo_z, rw = 0.78, 0.78
    for sx in (-1, 1):
        roda_raiada(sx * 0.95, 0.0, eixo_z, rw, madeira, ferro)
    tubo("eixo", [((-1.0, 0, eixo_z), 0.07), ((1.0, 0, eixo_z), 0.07)], ferro, 8)
    # escudo: placa larga levemente inclinada, com recorte embaixo para o cano e friso em cima
    caixa_lisa("escudo", (0, -0.25, 1.45), (1.75, 0.06, 0.95), verde, 0.03, rot=(0.12, 0, 0))
    caixa_lisa("escudo_baixo", (0, -0.3, 0.72), (1.25, 0.06, 0.45), verde, 0.03, rot=(0.05, 0, 0))
    tubo("escudo_friso", [((-0.88, -0.19, 1.93), 0.035), ((0.88, -0.19, 1.93), 0.035)], verde2, 6)
    for sx in (-1, 1):
        caixa_lisa("escudo_reforco", (sx * 0.86, -0.25, 1.45), (0.06, 0.08, 0.95), verde2, 0.01, rot=(0.12, 0, 0))
    # berço com o cilindro de recuo embaixo do cano, culatra atrás
    gz = 1.08
    tubo("berco", [((0, 0.55, gz - 0.16), 0.15), ((0, -1.1, gz - 0.16), 0.14)], verde2, 12)
    cano((0, 0.35, gz), (0, -2.3, gz), 0.11, 0.09, ferro)
    disco("cano_boca", (0, -2.32, gz), 0.115, 0.08, ferro, 12, rot=RY, bevel=0.02)
    caixa_lisa("culatra", (0, 0.5, gz), (0.3, 0.32, 0.3), ferro, 0.05)
    tubo("culatra_alavanca", [((0.15, 0.55, gz), 0.025), ((0.35, 0.68, gz - 0.12), 0.025)], ferro, 6)
    anel("volante_elevacao", (0.32, 0.25, gz - 0.3), 0.12, 0.022, ferro, rot=RX, seg=14, seg2=4)
    # conteira única (caixa de madeira e ferro) até a pá no chão
    tubo("conteira", [((0, 0.1, eixo_z), 0.16), ((0, 1.4, 0.48), 0.14), ((0, 2.7, 0.16), 0.11)], verde, 10, achatar=0.7)
    caixa_lisa("pa", (0, 2.85, 0.18), (0.5, 0.08, 0.32), ferro, 0.02, rot=(-0.4, 0, 0))
    anel("argola", (0, 2.6, 0.32), 0.09, 0.025, ferro, rot=RX, seg=12, seg2=4)
    # caixote de granadas aberto ao lado
    caixa_lisa("caixote", (1.55, 1.2, 0.25), (0.62, 0.85, 0.5), caixote, 0.04)
    caixa_lisa("caixote_tampa", (1.85, 1.2, 0.58), (0.06, 0.85, 0.45), madeira, 0.02, rot=(0, -0.5, 0))
    for k in range(3):
        tubo("granada_caixote", [((1.42 + k * 0.13, 1.0, 0.5), 0.05), ((1.42 + k * 0.13, 1.32, 0.5), 0.05)], latao, 8)
    artilheiro(1, -1.95, -0.35, -0.35, 0.42)
    return juntar("tropa_art_1")


# ---------------------------------------------------------------- 2ª Guerra
def art2():
    verde = mat("verde_2", "#5a6a3c", 0.6, 0.3)
    verde2 = mat("verde_2b", "#48562f", 0.65, 0.3)
    borracha = mat("borracha", "#1f1e1c", 0.9)
    ferro = mat("metal", "#3a3e42", 0.35, 0.75)
    caixote = mat("caixote", "#8a6a3a", 0.8)
    latao = mat("latao", "#c99a3c", 0.3, 0.9)
    eixo_z = 0.68
    for sx in (-1, 1):
        pneu(sx * 1.05, 0.05, eixo_z, 0.66, 0.34, borracha, verde, ferro)
    tubo("eixo", [((-1.0, 0.05, eixo_z), 0.08), ((1.0, 0.05, eixo_z), 0.08)], ferro, 8)
    # escudo em duas abas inclinadas, com o vão do cano no meio
    for sx in (-1, 1):
        caixa_lisa("escudo", (sx * 0.55, -0.3, 1.45), (0.95, 0.07, 1.05), verde, 0.03, rot=(0.25, 0, sx * -0.12))
    caixa_lisa("escudo_topo", (0, -0.24, 1.98), (2.0, 0.07, 0.12), verde2, 0.02, rot=(0.25, 0, 0))
    # cano erguido, mais longo, com freio de boca e os dois equilibradores
    sobe = 0.3
    gz, gy = 1.2, 0.25
    dirc = Vector((0, -math.cos(sobe), math.sin(sobe)))
    base = Vector((0, gy, gz))
    tubo("berco", [(base + dirc * -0.4 + Vector((0, 0, -0.18)), 0.17), (base + dirc * 1.4 + Vector((0, 0, -0.18)), 0.16)],
         verde2, 12)
    cano(base + dirc * -0.6, base + dirc * 3.4, 0.13, 0.11, ferro)
    tubo("freio", [(base + dirc * 3.35, 0.18), (base + dirc * 3.75, 0.18)], ferro, 12)
    for sx in (-1, 1):
        caixa_lisa("freio_fenda", tuple(base + dirc * 3.55 + Vector((sx * 0.18, 0, 0))), (0.04, 0.18, 0.12), borracha, 0.01,
                   rot=(sobe, 0, 0))
        tubo("equilibrador", [((sx * 0.32, 0.2, 0.85), 0.07), ((sx * 0.3, -0.35, 1.55), 0.06)], verde2, 8)
    caixa_lisa("culatra", tuple(base + dirc * -0.7), (0.36, 0.4, 0.36), ferro, 0.05, rot=(sobe, 0, 0))
    # conteiras abertas em "V" com pás
    for sx in (-1, 1):
        tubo("conteira", [((sx * 0.25, 0.3, eixo_z), 0.14), ((sx * 0.75, 1.8, 0.35), 0.12), ((sx * 1.15, 3.0, 0.14), 0.1)],
             verde, 10, achatar=0.75)
        caixa_lisa("pa", (sx * 1.2, 3.15, 0.2), (0.55, 0.08, 0.38), ferro, 0.02, rot=(-0.45, 0, sx * -0.25))
    # caixote com granadas e estojos
    caixa_lisa("caixote", (-1.6, 1.4, 0.25), (0.7, 0.9, 0.5), caixote, 0.04)
    for k in range(4):
        tubo("granada_caixote", [((-1.82 + k * 0.15, 1.12, 0.52), 0.055), ((-1.82 + k * 0.15, 1.6, 0.52), 0.055)], latao, 8)
    artilheiro(2, 1.6, 1.2, 0.6, 0.42, var=1)
    return juntar("tropa_art_2")


# ---------------------------------------------------------------- Guerra Fria
def art3():
    verde = mat("verde_3", "#55653f", 0.6, 0.3)
    verde2 = mat("verde_3b", "#46542f", 0.65, 0.3)
    escuro = mat("escuro", "#2b2a28", 0.7, 0.2)
    borracha = mat("borracha", "#1f1e1c", 0.9)
    ferro = mat("metal", "#3a3e42", 0.35, 0.75)
    vidro = mat("vidro", "#9fd3f0", 0.1, 0.3)
    ouro = mat("ouro", "#e0b443", 0.25, 1.0)
    vermelho = mat("ponta", "#d63a2f", 0.4)
    lona = mat("lona", "#6b6a52", 0.9)
    # chassi e rodas (6x6)
    caixa_lisa("chassi", (0, 0.5, 0.95), (1.6, 6.4, 0.35), escuro, 0.05)
    for y in (-2.25, 1.05, 2.45):
        for sx in (-1, 1):
            pneu(sx * 1.18, y, 0.62, 0.6, 0.42, borracha, verde2, ferro)
    # cabine arredondada com para-brisa, portas, capô em degrau, grade e para-lamas curvos
    caixa_lisa("cabine", (0, -1.55, 1.95), (2.2, 1.45, 1.45), verde, 0.28, seg=4)
    caixa_lisa("capo", (0, -2.75, 1.48), (1.95, 1.2, 0.72), verde, 0.22, seg=4)
    caixa_lisa("para_brisa", (0, -2.26, 2.25), (1.85, 0.06, 0.55), vidro, 0.04, rot=(-0.12, 0, 0))
    caixa_lisa("para_brisa_moldura", (0, -2.25, 2.25), (0.08, 0.08, 0.6), verde2, 0.02, rot=(-0.12, 0, 0))
    for sx in (-1, 1):
        caixa_lisa("janela", (sx * 1.1, -1.55, 2.25), (0.05, 0.8, 0.5), vidro, 0.03)
        caixa_lisa("porta", (sx * 1.11, -1.5, 1.55), (0.04, 0.95, 0.6), verde2, 0.02)
        tubo("retrovisor_haste", [((sx * 1.1, -2.1, 2.3), 0.025), ((sx * 1.45, -2.2, 2.45), 0.025)], escuro, 5)
        caixa_lisa("retrovisor", (sx * 1.5, -2.2, 2.45), (0.06, 0.12, 0.26), escuro, 0.02)
        calota("paralama", (sx * 1.18, -2.25, 0.62), (0.5, 0.78, 0.78), verde, [((0, 0, 1), 0.05)], 20, 10)
        disco("farol", (sx * 0.72, -3.36, 1.55), 0.15, 0.1, ouro, 14, rot=RY, bevel=0.02)
    for k in range(5):
        caixa_lisa("grade", (-0.48 + k * 0.24, -3.36, 1.32), (0.08, 0.05, 0.5), escuro, 0.01)
    caixa_lisa("para_choque", (0, -3.45, 0.95), (2.1, 0.18, 0.2), escuro, 0.04)
    # carroceria e a caixa de tubos erguida, com as bocas dos foguetes atrás e as ogivas na frente
    caixa_lisa("carroceria", (0, 1.6, 1.35), (2.25, 3.6, 0.32), verde2, 0.05)
    sobe = 0.5
    piv = Vector((0, 2.9, 1.55))
    dirc = Vector((0, -math.cos(sobe), math.sin(sobe)))
    centro = piv + dirc * 1.6 + Vector((0, 0, 0.55))
    caixa_lisa("lancador", tuple(centro), (1.7, 3.6, 0.95), verde, 0.08, rot=(-sobe, 0, 0))
    traz = centro - dirc * 1.8
    frente = centro + dirc * 1.8
    up = Vector((0, math.sin(sobe), math.cos(sobe)))
    for i in range(5):
        for j in range(3):
            off = Vector((-0.64 + i * 0.32, 0, 0)) + up * (-0.28 + j * 0.28)
            disco("lancador_boca", tuple(traz + off - dirc * 0.01), 0.12, 0.06, escuro, 12, rot=(math.pi / 2 - sobe, 0, 0),
                  bevel=0)
            elipsoide("ogiva", tuple(frente + off + dirc * 0.05), (0.11, 0.11, 0.11), vermelho, 10, 6)
    for sx in (-1, 1):
        tubo("macaco", [((sx * 0.6, 2.1, 1.5), 0.08), (tuple(centro + Vector((sx * 0.6, 0.35, -0.5))), 0.07)], ferro, 8)
    caixa_lisa("lona_dobrada", (0, -0.55, 2.0), (1.9, 0.45, 0.3), lona, 0.12)
    tubo("antena", [((0.85, -1.2, 2.65), 0.025), ((0.9, -1.0, 4.0), 0.012)], escuro, 5)
    return juntar("tropa_art_3")


MODELOS = {"tropa_art_1": art1, "tropa_art_2": art2, "tropa_art_3": art3}
