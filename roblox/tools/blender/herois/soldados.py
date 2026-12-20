# 7x Kingdom — soldados com o mesmo corpo dos comandantes (proporção heroica, rosto de adulto), no lugar dos
# bonecos de blocos: capacete (ou boina), fuzil em "apresentar armas", mochila com cobertor enrolado, cantil,
# cartucheiras e perneiras.
#   tropa_inf_<nível>: a infantaria (3 soldados; no nível 3, um deles leva o estandarte) — substitui o
#                      tropa_inf de mapa/tropas.py
#   soldado:           um soldado sozinho; o jogo repinta a peça "uniforme" com a cor de quem chama B.soldier
# Frente em -Y, chão em z = 0. Tudo genérico: sem insígnias nacionais.
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import juntar, mat  # noqa: E402
from _boneco import PT, Boneco  # noqa: E402
from _formas import anel, calota, caixa_lisa, disco, elipsoide, loft, tubo  # noqa: E402
import _heroico as H  # noqa: E402

NIVEL = {
    1: {"uniform": "#a99464", "hatColor": "#6f6a45", "hat": "brodie", "band": "#6a5c3c"},
    2: {"uniform": "#5f7f3f", "hatColor": "#4a6431", "hat": "helmet", "band": "#4d4632"},
    3: {"uniform": "#323a44", "hatColor": "#b3262b", "hat": "beret", "band": "#2a2f36"},
}
PELE = ("#f0c9a8", "#d9a77f", "#b98260", "#8d5a3c")
CABELO = ("#3a2c22", "#6a4a30", "#1e1a17", "#8a6a44")

# mãos (no boneco original, antes da proporção heroica): direita (-X) no punho da coronha, perto do quadril;
# esquerda (+X) na telha, na altura do peito — o fuzil cruza o corpo na diagonal
MAO_D = (-0.45, -0.6, 3.0)
COT_D = (-1.0, -0.2, 3.38)
MAO_E = (0.36, -0.72, 3.86)
COT_E = (1.06, -0.38, 3.56)


def _braco_novo(p):
    """mesma conta do grupo "braco" de _heroico: posição do ponto depois da proporção heroica"""
    p = Vector(p)
    sx = 1 if p.x >= 0 else -1
    s_old = Vector((sx * H.SHO_X, 0, H.SHO_Z))
    return H._corpo(s_old) + (p - s_old) * H.ARM


class Soldado(Boneco):
    def __init__(self, nivel, var=0, porta=False):
        look = dict(NIVEL[nivel])
        look["skin"] = PELE[var % len(PELE)]
        look["hair"] = CABELO[var % len(CABELO)]
        if var % 3 == 1:
            look["must"] = "small"
        super().__init__({"id": "soldado", "rarity": 0, "role": "", "look": look})
        self.nivel = nivel
        self.porta = porta
        # materiais com nome próprio por nível e por variação (mat() reaproveita pelo nome)
        self.m_pele = mat("pele_%d" % (var % len(PELE)), look["skin"], 0.55)
        self.m_cabelo = mat("cabelo_%d" % (var % len(CABELO)), look["hair"], 0.7)
        self.m_uni = mat("uniforme_%d" % nivel, look["uniform"], 0.75)
        self.m_chapeu = mat("chapeu_%d" % nivel, look["hatColor"], 0.65)
        self.m_faixa = mat("faixa_%d" % nivel, look["band"], 0.6)
        self.m_madeira = mat("madeira", "#7a4c2a", 0.6)
        self.m_metal = mat("metal", "#3a3e42", 0.35, 0.75)
        self.m_equip = self.m_chapeu if nivel < 3 else self.m_escuro

    # calça reta, perneiras enroladas e coturno
    def pernas(self):
        mu, me, mf = self.m_uni, self.m_escuro, self.m_faixa
        z0 = PT
        for sx in (-1, 1):
            fr = -0.06 if sx < 0 else 0.0
            tubo("perna", [((sx * 0.27, 0, z0 + 1.8), 0.27), ((sx * 0.31, fr * 0.4 - 0.02, z0 + 1.3), 0.25),
                           ((sx * 0.31, fr * 0.7, z0 + 0.72), 0.2)], mu, 16, pontas=(True, False))
            tubo("perneira", [((sx * 0.31, fr * 0.7, z0 + 0.8), 0.2), ((sx * 0.32, fr, z0 + 0.5), 0.18),
                              ((sx * 0.33, fr, z0 + 0.26), 0.17)], mf, 16, pontas=(False, True))
            for k in range(3):
                anel("perneira_volta", (sx * 0.315, fr * (0.75 + k * 0.1), z0 + 0.34 + k * 0.16), 0.18 - k * 0.004,
                     0.018, mf, rot=(0.25 * sx, 0, 0), seg=18, seg2=4)
            elipsoide("pe", (sx * 0.34, fr - 0.14, z0 + 0.12), (0.17, 0.3, 0.13), me, 16, 10)

    def tronco_(self):
        super().tronco_()
        me, mq, mu = self.m_escuro, self.m_equip, self.m_uni
        # cartucheiras no cinto
        for sx in (-1, 1):
            for k in (0.2, 0.42):
                x = sx * k
                caixa_lisa("cartucheira", (x, self.sup_tronco(x, PT + 1.85, 0.06), PT + 1.84), (0.18, 0.12, 0.2), me,
                           0.03, rot=(0, 0, sx * 0.35))
        # cantil no quadril esquerdo e baioneta embainhada no direito
        elipsoide("cantil", (0.66, 0.12, PT + 1.55), (0.12, 0.2, 0.24), mq, 14, 10)
        tubo("bainha_baioneta", [((-0.62, 0.1, PT + 1.8), 0.05), ((-0.66, 0.16, PT + 1.15), 0.035)], me, 8)
        # mochila com cobertor enrolado em cima e alças
        caixa_lisa("mochila", (0, 0.62, 3.55), (0.95, 0.4, 0.95), mq, 0.12, seg=3)
        caixa_lisa("mochila_aba", (0, 0.84, 3.78), (0.85, 0.06, 0.45), mq, 0.04)
        tubo("cobertor", [((-0.62, 0.6, 4.15), 0.15), ((0.62, 0.6, 4.15), 0.15)], mu, 14)
        for sx in (-1, 1):
            tubo("alca", [((sx * 0.38, 0.42, 4.05), 0.04), ((sx * 0.4, 0.05, 4.3), 0.04),
                          ((sx * 0.4, self.sup_tronco(sx * 0.4, 3.9, 0.02), 3.9), 0.04),
                          ((sx * 0.38, self.sup_tronco(sx * 0.38, 3.2, 0.02), 3.2), 0.04)], me, 6, achatar=0.5)

    def bracos(self):
        mu, mp = self.m_uni, self.m_pele
        for S, E, W in (((0.8, 0.02, 4.1), COT_E, MAO_E), ((-0.8, 0.02, 4.1), COT_D, MAO_D)):
            tubo("braco", [(S, 0.21), (E, 0.18), (W, 0.17)], mu, 16, pontas=(True, False))
            self._punho(E, W, 0.17)
        elipsoide("mao", MAO_E, (0.15, 0.15, 0.13), mp, 14, 10)
        elipsoide("mao", MAO_D, (0.14, 0.15, 0.15), mp, 14, 10)

    def _chapeu(self):
        z = 4.62
        mh, me = self.m_chapeu, self.m_escuro
        hat = self.chapeu_tipo
        if hat == "brodie":
            # capacete raso de aba larga
            calota("capacete", (0, 0.03, z + 0.98), (0.62, 0.66, 0.46), mh, [((0, 0, 1), -0.02)], 28, 14)
            disco("capacete_aba", (0, 0.03, z + 0.97), 0.9, 0.05, mh, 32, bevel=0.02)
            tubo("jugular", [((-0.55, 0.05, z + 0.95), 0.02), ((-0.4, -0.1, z + 0.1), 0.02), ((0, -0.12, z - 0.05), 0.02),
                             ((0.4, -0.1, z + 0.1), 0.02), ((0.55, 0.05, z + 0.95), 0.02)], me, 6)
        elif hat == "helmet":
            # capacete redondo com rede
            calota("capacete", (0, 0.03, z + 0.93), (0.67, 0.71, 0.62), mh, [((0, 0, 1), -0.02)], 28, 16)
            anel("capacete_aba", (0, 0.03, z + 0.94), 0.7, 0.065, mh, seg=32, seg2=8, escala=(1, 1.06, 0.55))
            for k in range(3):
                anel("capacete_rede", (0, 0.03, z + 1.12 + k * 0.14), 0.66 - k * 0.1 - k * k * 0.03, 0.016, me,
                     seg=28, seg2=4, escala=(1, 1.06, 1))
            tubo("jugular", [((-0.55, 0.05, z + 0.9), 0.02), ((-0.4, -0.1, z + 0.1), 0.02), ((0, -0.12, z - 0.05), 0.02),
                             ((0.4, -0.1, z + 0.1), 0.02), ((0.55, 0.05, z + 0.9), 0.02)], me, 6)
        else:
            super()._chapeu()

    def montar(self, pedestal=False):
        antes = set(bpy.context.scene.objects)
        super().montar(pedestal=False)
        novos = [o for o in bpy.context.scene.objects if o not in antes]
        H.heroico(None, objs=novos)
        self._fuzil()

    # fuzil montado depois da proporção heroica, preso entre as duas mãos já no lugar novo
    def _fuzil(self):
        md, mt = self.m_madeira, self.m_metal
        d = _braco_novo(MAO_D)
        e = _braco_novo(MAO_E)
        eixo = (e - d).normalized()
        fr = Vector((0, -0.04, 0))
        p = lambda t: d + eixo * t + fr  # noqa: E731
        dist = (e - d).length
        if self.porta:
            # porta-estandarte: haste comprida no lugar do fuzil, com o pano azul e franja dourada
            pano, mo = mat("estandarte", "#2f5fa8", 0.8), self.m_ouro
            a, b = p(-1.2), p(dist + 3.6)
            tubo("haste", [(a, 0.06), (b, 0.06)], md, 10)
            elipsoide("ponta", tuple(b + eixo * 0.15), (0.14, 0.14, 0.2), mo, 10, 8)
            topo = b - eixo * 0.25
            ca = topo + Vector((2.3, 0.0, -0.1))
            caixa_lisa("pano", tuple((topo + ca) / 2 + Vector((0, 0, -0.75))), (2.3, 0.06, 1.5), pano, 0.03)
            caixa_lisa("franja", tuple((topo + ca) / 2 + Vector((0, 0, -1.54))), (2.3, 0.08, 0.12), mo, 0.02)
            return
        # coronha (mais grossa atrás), caixa da culatra com ferrolho, telha de madeira, cano e massa de mira
        tubo("coronha", [(p(-0.95), 0.2), (p(-0.5), 0.16), (p(0.05), 0.1)], md, 12, achatar=0.55)
        tubo("culatra", [(p(0.05), 0.11), (p(0.6), 0.11)], mt, 10)
        tubo("ferrolho", [(p(0.35), 0.03), (p(0.35) + Vector((-0.22, -0.12, 0.02)), 0.03)], mt, 6)
        elipsoide("ferrolho_bola", tuple(p(0.35) + Vector((-0.24, -0.13, 0.02))), (0.05, 0.05, 0.05), mt, 8, 6)
        tubo("telha", [(p(0.6), 0.11), (p(dist + 0.55), 0.09)], md, 10, achatar=0.8)
        tubo("cano", [(p(dist + 0.5), 0.055), (p(dist + 1.95), 0.05)], mt, 8)
        anel("bracadeira", tuple(p(dist + 0.5)), 0.1, 0.025, mt, rot=_rot(eixo), seg=12, seg2=4)
        if self.nivel >= 2:
            tubo("baioneta", [(p(dist + 1.85), 0.03), (p(dist + 2.6), 0.008)], mt, 6, achatar=0.4)
        # bandoleira (correia do fuzil) pendurada
        tubo("bandoleira", [(p(-0.6) + Vector((0, 0.06, -0.05)), 0.022), (p(dist * 0.5) + Vector((0, 0.1, -0.35)), 0.022),
                            (p(dist + 0.4) + Vector((0, 0.06, -0.05)), 0.022)], self.m_escuro, 6, achatar=0.4)


def _rot(eixo):
    """rotação (euler XYZ) que leva o eixo Z ao vetor dado"""
    q = Vector((0, 0, 1)).rotation_difference(eixo)
    return tuple(q.to_euler())


def _otimizar(raiz, alvo):
    """reduz os triângulos das peças já juntadas (vários soldados por modelo e muitos modelos no mapa)"""
    for o in raiz.children:
        if o.type != "MESH" or len(o.data.polygons) < 300:
            continue
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=md.name)
        dm = o.modifiers.new("reduzir", "DECIMATE")
        dm.ratio = alvo
        bpy.ops.object.modifier_apply(modifier=dm.name)


def soldado(nivel, x=0.0, y=0.0, rz=0.0, escala=1.0, var=0, porta=False):
    antes = set(bpy.context.scene.objects)
    Soldado(nivel, var, porta).montar()
    novos = [o for o in bpy.context.scene.objects if o not in antes]
    M = Matrix.Translation((x, y, -PT * escala)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Scale(escala, 4)
    for o in novos:
        o.matrix_world = M @ o.matrix_world


def _inf(nivel):
    def f():
        # mesmo tamanho dos soldados antigos (~2,9 de altura) e mesma formação em triângulo
        s = 0.42
        soldado(nivel, 0, -0.9, 0, s, var=0)
        soldado(nivel, -1.35, 0.6, 0.12, s, var=1)
        soldado(nivel, 1.35, 0.6, -0.12, s, var=2, porta=nivel == 3)
        raiz = juntar("tropa_inf_%d" % nivel)
        _otimizar(raiz, 0.3)
        return raiz
    return f


def _sozinho():
    soldado(2)
    raiz = juntar("soldado")
    _otimizar(raiz, 0.4)
    return raiz


MODELOS = {"tropa_inf_%d" % n: _inf(n) for n in (1, 2, 3)}
MODELOS["soldado"] = _sozinho
