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
from _formas import anel, calota, caixa_lisa, disco, elipsoide, estrela, loft, tubo  # noqa: E402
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
# porta-estandarte: as duas mãos na mesma linha, quase em pé (direita embaixo, esquerda em cima)
MAO_D_P = (0.5, -0.62, 3.02)
MAO_E_P = (0.62, -0.66, 3.92)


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
        self.mao_d, self.mao_e = (MAO_D_P, MAO_E_P) if porta else (MAO_D, MAO_E)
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
        for S, E, W in (((0.8, 0.02, 4.1), COT_E, self.mao_e), ((-0.8, 0.02, 4.1), COT_D, self.mao_d)):
            tubo("braco", [(S, 0.21), (E, 0.18), (W, 0.17)], mu, 16, pontas=(True, False))
            self._punho(E, W, 0.17)
        elipsoide("mao", self.mao_e, (0.15, 0.15, 0.13), mp, 14, 10)
        elipsoide("mao", self.mao_d, (0.14, 0.15, 0.15), mp, 14, 10)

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

    # estandarte do regimento: haste com ponta de lança, pano carmesim ondulando com bordas e franja douradas,
    # medalhão no centro (coroa de louros em anel e estrela) nos dois lados, e cordões com borlas
    def _estandarte(self, p, eixo, dist):
        md, mo = self.m_madeira, self.m_ouro
        pano = mat("estandarte", "#a3202a", 0.85)
        fundo = mat("estandarte_medalhao", "#1d2f55", 0.7)
        a, b = p(-1.9), p(dist + 4.0)
        tubo("haste", [(a, 0.065), (b, 0.06)], md, 12)
        anel("haste_virola", tuple(a + eixo * 0.08), 0.075, 0.02, mo, rot=_rot(eixo), seg=12, seg2=4)
        elipsoide("haste_bola", tuple(b + eixo * 0.06), (0.11, 0.11, 0.09), mo, 12, 8)
        tubo("haste_lanca", [(b + eixo * 0.12, 0.09), (b + eixo * 0.3, 0.07), (b + eixo * 0.55, 0.004)], mo, 8, achatar=0.35)
        L, A = 2.3, 1.45  # comprimento (para +X) e altura do pano
        topo = b - eixo * 0.22
        def onda(u, v):
            return 0.17 * math.sin(1.366 * u) + 0.07 * math.sin(4.1 * u + 0.9 * v) * (u / L)

        def ponto(u, v, dy=0.0):
            # u: da haste para a ponta solta; v: de cima para baixo; dy: para a frente (-) ou para trás (+)
            x = 0.07 + u
            return topo + Vector((x, onda(u, v) + dy, -v - 0.07 * (u / L) ** 2 - 0.04 * v * (u / L)))

        def folha(nome, f, ns, nt, dy, m, esp):
            vs, fs = [], []
            for i in range(ns + 1):
                for j in range(nt + 1):
                    u, v = f(i / ns, j / nt)
                    vs.append(ponto(u, v, dy))
            for i in range(ns):
                for j in range(nt):
                    k = i * (nt + 1) + j
                    fs.append((k, k + nt + 1, k + nt + 2, k + 1))
            me = bpy.data.meshes.new(nome)
            me.from_pydata([tuple(x) for x in vs], [], fs)
            me.update()
            o = bpy.data.objects.new(nome, me)
            bpy.context.scene.collection.objects.link(o)
            o.data.materials.append(m)
            for pl in o.data.polygons:
                pl.use_smooth = True
            sd = o.modifiers.new("espessura", "SOLIDIFY")
            sd.thickness = esp
            sd.offset = 0
            return o

        def ret(u0, u1, v0, v1):
            return lambda s_, t_: (u0 + (u1 - u0) * s_, v0 + (v1 - v0) * t_)

        folha("pano", ret(0, L, 0, A), 24, 10, 0.0, pano, 0.05)
        # bordas douradas (os dois lados do pano) e a franja embaixo e na ponta solta
        bd = 0.09
        for lado in (-1, 1):
            dy = lado * 0.03
            folha("pano_borda", ret(0, L, 0.05, 0.05 + bd), 24, 1, dy, mo, 0.008)
            folha("pano_borda", ret(0, L, A - 0.05 - bd, A - 0.05), 24, 1, dy, mo, 0.008)
            folha("pano_borda", ret(L - 0.05 - bd, L - 0.05, 0.05, A - 0.05), 1, 8, dy, mo, 0.008)
            folha("pano_borda", ret(0.12, 0.12 + bd, 0.05, A - 0.05), 1, 8, dy, mo, 0.008)
        folha("pano_franja", ret(0, L, A, A + 0.14), 24, 1, 0.0, mo, 0.035)
        folha("pano_franja", ret(L, L + 0.12, 0, A + 0.14), 1, 8, 0.0, mo, 0.035)
        for k in range(12):
            u = 0.1 + k * (L - 0.1) / 11
            elipsoide("pano_borla", tuple(ponto(u, A + 0.18)), (0.035, 0.035, 0.05), mo, 8, 6)
        # medalhão no centro (onde o pano não inclina): disco azul-escuro, coroa de louros e estrela
        uc, vc = L / 2, A / 2
        for lado in (-1, 1):
            c = ponto(uc, vc, lado * 0.03)
            r = (math.pi / 2, 0, 0)
            disco("pano_medalhao", tuple(c), 0.36, 0.012, fundo, 28, rot=r, bevel=0.0)
            anel("pano_louros", tuple(c + Vector((0, lado * 0.008, 0))), 0.38, 0.045, mo, rot=r, seg=32, seg2=6,
                 escala=(1, 1, 0.45))
            for kk in range(14):
                ang = math.pi * (0.15 + 0.7 * (kk % 7) / 6) + (0 if kk < 7 else math.pi)
                q = c + Vector((math.cos(ang) * 0.38, lado * 0.02, math.sin(ang) * 0.38))
                elipsoide("pano_folha", tuple(q), (0.07, 0.02, 0.03), mo, 8, 6, rot=(0, -(ang + math.pi / 2), 0))
            estrela("pano_estrela", tuple(c + Vector((0, lado * 0.02, 0))), 0.22, 0.03, mo,
                    rot=(math.pi / 2, 0, 0 if lado < 0 else math.pi))
        # cordões dourados com borla pendurados do topo da haste
        for dx, dz in ((0.12, 0.0), (-0.05, -0.12)):
            q0 = topo + eixo * 0.12
            q1 = q0 + Vector((dx - 0.1, -0.16, -0.5 + dz))
            q2 = q0 + Vector((dx - 0.12, -0.12, -0.95 + dz))
            tubo("cordao", [(q0, 0.022), (q1, 0.022), (q2, 0.02)], mo, 6)
            elipsoide("cordao_borla", tuple(q2 + Vector((0, 0, -0.1))), (0.06, 0.06, 0.13), mo, 10, 8)

    # fuzil montado depois da proporção heroica, preso entre as duas mãos já no lugar novo
    def _fuzil(self):
        md, mt = self.m_madeira, self.m_metal
        d = _braco_novo(self.mao_d)
        e = _braco_novo(self.mao_e)
        eixo = (e - d).normalized()
        fr = Vector((0, -0.04, 0))
        p = lambda t: d + eixo * t + fr  # noqa: E731
        dist = (e - d).length
        if self.porta:
            self._estandarte(p, eixo, dist)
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
        if any(m and m.name.startswith("estandarte") for m in o.data.materials):
            continue  # o pano ondulado perde a forma se reduzir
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


_VAR = [0]


def soldado_leve(farda, escuro, altura=1.8, arma=True, nivel=1):
    """Soldado de pé na origem, de frente para -Y, com a farda dada e a altura dada, bem reduzido (para os
    enfeites do mapa e da cidade, vistos de longe): sem os detalhes miúdos e com 14% dos triângulos."""
    _VAR[0] += 1
    sd = Soldado(nivel, var=_VAR[0])
    sd.m_uni, sd.m_chapeu, sd.m_equip, sd.m_marmore = farda, farda, escuro, escuro
    if not arma:
        sd._fuzil = lambda: None
    antes = set(bpy.context.scene.objects)
    sd.montar()
    M = Matrix.Scale(altura / 6.9, 4) @ Matrix.Translation((0, 0, -PT))
    for o in [o for o in bpy.context.scene.objects if o not in antes and o.type == "MESH"]:
        # de longe não aparecem: voltas das perneiras, botões, alças, cartucheiras, dedos...
        if max(o.dimensions) < 0.45 and o.name.split(".")[0] not in ("olho", "nariz", "orelha", "mao", "boca"):
            bpy.data.objects.remove(o, do_unlink=True)
            continue
        o.matrix_world = M @ o.matrix_world
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=md.name)
        if len(o.data.polygons) > 40:
            dm = o.modifiers.new("reduzir", "DECIMATE")
            dm.ratio = 0.14
            bpy.ops.object.modifier_apply(modifier=dm.name)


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
