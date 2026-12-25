# 7x Idle — herói "cavaleiro das trincheiras" (armadura de placas + casaco de campanha da 1ª Guerra),
# 3 classes (dps, tank, gun) × 3 quadros (idle, wind, strike) + máscara da armadura (região que o jogo tinge).
# Proporção heroica (~7,5 cabeças), elmo fechado com máscara de gás e lentes que brilham.
# Uso: python3 heroi.py <pasta_saida> [classe ...] [--quadro idle] [--amostras 64] [--rapido]
import math
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402,F401
from mathutils import Matrix, Quaternion, Vector  # noqa: E402

import _kit as K  # noqa: E402
from _kit import Sup, V, cordao, eixos, esfera, quadro, rebites, trs  # noqa: E402

W, H = 512, 640          # tela final de cada quadro
ESCALA = 2.62            # metros que cabem na altura da tela (mesma para tudo)
GIRO = 58                # graus: a frente (-Y) vira para a direita e um pouco para a câmera
PE_PX = (205, 618)       # onde fica o chão sob o herói (pixels)
ARMADURA = "armadura"    # nome do material que a máscara pinta de branco

L_BRACO, L_ANTE, L_MAO = 0.29, 0.265, 0.085
L_COXA, L_CANELA, TORNOZELO = 0.44, 0.42, 0.085


# ------------------------------------------------------------------ materiais
def materiais(cor_arm="#b8bec6", capa="#8e1f1f", capa_v="#3e0c0c"):
    mt = {}
    mt["arm"] = K.mat(ARMADURA, cor_arm, 0.3, 1.0, ruido=0.08)
    mt["ouro"] = K.mat("ouro", "#d9a548", 0.24, 1.0, ruido=0.06)
    mt["pano"] = K.mat("pano", "#34372c", 0.92, 0.0, sheen=0.12, cor2="#25271f")
    mt["bota"] = K.mat("bota", "#3b2717", 0.5, 0.0, cor2="#2a1a0e", coat=0.25)
    mt["couro"] = K.mat("couro", "#5c3a21", 0.55, 0.0, cor2="#432914", coat=0.15)
    mt["ferro"] = K.mat("ferro", "#6b7179", 0.38, 1.0, ruido=0.08)
    mt["aco"] = K.mat("aco", "#b8bec6", 0.3, 1.0, ruido=0.08)
    mt["lamina"] = K.mat("lamina", "#eef2f6", 0.26, 1.0, ruido=0.05, emis=(0.18, "#cfe6ff"))
    mt["madeira"] = K.mat("madeira", "#7a4a26", 0.42, 0.0, cor2="#55301a", coat=0.35)
    mt["lente"] = K.mat("lente", "#ffb347", 0.2, 0.0, emis=7.0)
    mt["capa"] = K.mat("capa", capa, 0.75, 0.0, sheen=0.3, cor2=capa, verso=capa_v, spec=0.25)
    mt["esmalte"] = K.mat("esmalte", "#1c3466", 0.3, 0.0, coat=0.6, ruido=0.05)
    mt["escuro"] = K.mat("escuro", "#1d1f22", 0.6)
    mt["pluma"] = K.mat("pluma", "#a8231f", 0.8, sheen=0.8, cor2="#7a1414")
    return mt


# ------------------------------------------------------------------ ajudas geométricas
def ik(S, T, l1, l2, polo):
    """dois ossos: ombro S, alvo T, polo (direção para onde o cotovelo aponta) -> (cotovelo, alvo_real)"""
    d = T - S
    dist = d.length
    dist_c = max(abs(l1 - l2) + 1e-3, min(l1 + l2 - 1e-3, dist))
    dr = d.normalized()
    T2 = S + dr * dist_c
    a = (l1 * l1 - l2 * l2 + dist_c * dist_c) / (2 * dist_c)
    h = math.sqrt(max(0.0, l1 * l1 - a * a))
    p = Vector(polo) - dr * Vector(polo).dot(dr)
    if p.length < 1e-5:
        p = Vector((0, -1, 0))
    p.normalize()
    return S + dr * a + p * h, T2


def sup_anel(aneis, expo=2.0, quilha=0.0, a0=0.0, a1=1.0):
    """superfície de anéis (z, rx, ry_frente, ry_tras, cx, cy) com seção superelíptica e quilha na frente.
    u vai de a0 a a1 (fração da volta, 0 = lado +X, 0.75 = frente -Y)."""
    def f(u, v):
        k = v * (len(aneis) - 1)
        j = min(int(k), len(aneis) - 2)
        t = k - j
        A, B = aneis[j], aneis[j + 1]
        z, rx, ryf, ryb, cx, cy = (A[i] * (1 - t) + B[i] * t for i in range(6))
        a = (a0 + (a1 - a0) * u) * math.tau
        c, s = math.cos(a), math.sin(a)
        e = 2.0 / expo
        cc = math.copysign(abs(c) ** e, c)
        ss = math.copysign(abs(s) ** e, s)
        y = ss * (ryf if s < 0 else ryb)
        if quilha and s < 0:
            y -= quilha * max(0.0, -s) ** 14
        return (cx + cc * rx, cy + y, z)
    ciclo = (a0 == 0.0 and a1 == 1.0)
    return Sup(f, ciclo_u=ciclo, fora=lambda p: Vector((p.x, p.y, 0)))


def placa_anel(nome, aneis, m, mo, nu=40, nv=None, expo=2.0, quilha=0.0, a0=0.0, a1=1.0, esp=0.006,
               friso=(True, True), r_friso=0.0045, rebite=0, tampa=(False, False), off=0.0):
    """placa curva (ou anel fechado) com friso dourado nas bordas de cima/baixo e rebites"""
    s = sup_anel(aneis, expo, quilha, a0, a1)
    nv = nv or max(2, (len(aneis) - 1) * 3)
    s.malha(nome, nu, nv, m, espessura=esp, tampa=tampa)
    ciclo = s.ciclo
    for v, fz in ((0.0, friso[0]), (1.0, friso[1])):
        if fz and mo is not None:
            cordao(nome + "_friso", s.borda(v=v, n=nu, off=off), r_friso, mo, ciclico=ciclo)
    if not ciclo and mo is not None and (friso[0] or friso[1]):
        for u in (0.0, 1.0):
            cordao(nome + "_friso", s.borda(u=u, n=12, off=off), r_friso * 0.8, mo)
    if rebite:
        uvs = [((i + 0.5) / rebite, 0.82) for i in range(rebite)] if ciclo else \
              [(0.08 + 0.84 * i / max(1, rebite - 1), 0.75) for i in range(rebite)]
        rebites(s, uvs, r_friso * 0.9, mo, off=0.002)
    return s


def afastar(o, capsulas, folga=0.012):
    """empurra os vértices de um pano para fora de cápsulas (a, b, raio) — no mundo"""
    me = o.data
    for v in me.vertices:
        p = v.co.copy()
        for a, b, r in capsulas:
            ab = b - a
            t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
            c = a + ab * t
            d = p - c
            if d.length < r + folga:
                if d.length < 1e-6:
                    d = Vector((0, 1, 0))
                p = c + d.normalized() * (r + folga)
        v.co = p
    me.update()


# ------------------------------------------------------------------ o herói
class Heroi:
    def __init__(self, cls, mt, pose):
        self.cls = cls
        self.mt = mt
        self.P = pose
        self.k_ombreira = {"dps": 0.92, "tank": 1.22, "gun": 1.0}[cls]
        self.capsulas = []

    # ---------------- quadros
    def montar(self):
        P = self.P
        piv = Vector((0, 0, 0.98))
        bac = P.get("bacia", {})
        self.Mb = trs((0, bac.get("dy", 0.0), bac.get("dz", 0.0))) @ \
            Matrix.Translation(piv) @ trs(rot=(0, 0, math.radians(bac.get("giro", 0)))) @ Matrix.Translation(-piv)
        tr = P.get("tronco", {})
        R = trs(rot=(math.radians(-tr.get("incl", 0)), math.radians(tr.get("lado", 0)), math.radians(tr.get("giro", 0))))
        self.Mt = self.Mb @ Matrix.Translation(piv) @ R @ Matrix.Translation(-piv)
        cab = P.get("cabeca", {})
        pesc = Vector((0, 0.0, 1.575))
        self.Mc = self.Mt @ Matrix.Translation(pesc) @ trs(rot=(math.radians(-cab.get("incl", 0)), 0,
                                                                 math.radians(cab.get("giro", 0))), esc=0.93)
        self.pernas()
        with quadro(self.Mb):
            self.cintura()
        with quadro(self.Mt):
            self.tronco()
        with quadro(self.Mc):
            self.elmo()
        self.bracos()
        with quadro(self.Mt):
            self.capa()

    # ---------------- pernas
    def pernas(self):
        mt = self.mt
        for s in (-1, 1):
            pe = PES[self.cls][0 if s < 0 else 1]
            A = Vector((pe[0], pe[1], TORNOZELO))
            yaw = math.radians(pe[2])
            Hj = self.Mb @ Vector((s * 0.1, 0.0, 0.93))
            frente_pe = Vector((math.sin(yaw), -math.cos(yaw), 0))
            Kn, A2 = ik(Hj, A, L_COXA, L_CANELA, frente_pe + Vector((0, 0, 0.0)))
            self.capsulas += [(Hj, Kn, 0.085), (Kn, A2, 0.07)]
            # coxa
            with quadro(eixos(Hj, Kn - Hj, frente_pe)):
                self.coxa(s)
            with quadro(eixos(Kn, A2 - Kn, frente_pe)):
                self.canela(s)
            with quadro(trs(A2, (0, 0, yaw))):
                self.pe(s)

    def coxa(self, s):
        mt = self.mt
        K.tubo("calca", [((0, 0, 0.06), 0.09), ((0, -0.004, -0.2), 0.08), ((0, 0, -L_COXA), 0.06)], mt["pano"], 18)
        # coxote: placa na frente e no lado de fora da coxa
        a0, a1 = (0.58, 1.04) if s > 0 else (0.46, 0.92)
        an = [(-0.36, 0.072, 0.077, 0.075, 0, 0), (-0.24, 0.085, 0.09, 0.087, 0, 0), (-0.10, 0.095, 0.098, 0.097, 0, 0)]
        placa_anel("coxote", an, mt["arm"], mt["ouro"], nu=26, a0=a0, a1=a1, rebite=3)
        # escarcelas (tassets): 3 lâminas penduradas na falda, sobre a frente e o lado da coxa
        for i in range(3):
            z1 = 0.035 - i * 0.05
            r = 0.104 + i * 0.004
            an = [(z1 - 0.062, r + 0.006, r + 0.012, r, 0, -0.004), (z1, r - 0.004, r + 0.002, r - 0.008, 0, 0.002)]
            placa_anel("escarcela", an, mt["arm"], mt["ouro"], nu=22, a0=a0 + 0.02, a1=a1 - 0.08, friso=(True, False),
                       rebite=3 if i == 0 else 0)

    def canela(self, s):
        mt = self.mt
        K.tubo("bota_cano", [((0, 0, 0.02), 0.06), ((0, 0.006, -0.14), 0.058), ((0, 0, -L_CANELA + 0.02), 0.043)],
               mt["bota"], 16)
        # grevas (fechadas), com barriga da perna atrás
        an = [(-0.385, 0.05, 0.053, 0.053, 0, 0), (-0.30, 0.054, 0.058, 0.062, 0, 0.0),
              (-0.17, 0.064, 0.067, 0.08, 0, 0.004), (-0.075, 0.067, 0.07, 0.072, 0, 0)]
        sg = placa_anel("greva", an, mt["arm"], mt["ouro"], nu=32, expo=2.1, quilha=0.012, rebite=0)
        cordao("greva_crista", [sg.mundo(0.75, v, 0.003) for v in (0.08, 0.3, 0.55, 0.8, 0.95)], 0.004, mt["ouro"])
        # joelheira (concha na frente + asa do lado de fora)
        K.esfera("joelheira", (0, -0.05, 0.0), (0.062, 0.042, 0.066), mt["arm"], 22, 14)
        K.toro("joelheira_aro", (0, -0.052, 0.0), 0.058, 0.0055, mt["ouro"], rot=(math.pi / 2, 0, 0), esc=(1, 1.12, 1))
        K.esfera("joelheira_botao", (0, -0.093, 0.0), (0.014, 0.01, 0.014), mt["ouro"], 12, 8)
        K.esfera("joelheira_asa", (s * 0.058, -0.012, 0.0), (0.016, 0.05, 0.055), mt["arm"], 16, 10)
        K.toro("joelheira_asa_aro", (s * 0.066, -0.012, 0.0), 0.045, 0.004, mt["ouro"], rot=(0, math.pi / 2, 0),
               esc=(1.1, 1, 1))
        for z in (0.075, -0.07):
            an = [(z - 0.022, 0.066, 0.07, 0.066, 0, 0), (z + 0.022, 0.07, 0.074, 0.07, 0, 0)]
            placa_anel("joelheira_lame", an, mt["arm"], mt["ouro"], nu=20, a0=0.5, a1=1.0, friso=(z < 0, z > 0))

    def pe(self, s):
        mt = self.mt
        # bota (sola + gáspea), pé virado para -Y
        cam = [((0, 0.05, -0.05), 0.040, 0.035), ((0, 0.01, -0.052), 0.048, 0.045), ((0, -0.06, -0.06), 0.05, 0.034),
               ((0, -0.13, -0.066), 0.045, 0.024), ((0, -0.17, -0.07), 0.032, 0.016)]
        K.secoes("bota", cam, mt["bota"], 18, 1)
        K.caixa("sola", (0, -0.055, -0.079), (0.1, 0.25, 0.012), mt["escuro"], 0.005)
        # escarpe: lâminas sobrepostas no peito do pé
        for i in range(4):
            y = -0.015 - i * 0.036
            z = -0.03 - i * 0.009
            r = 0.054 - i * 0.004
            K.esfera("escarpe", (0, y, z - 0.01), (r, 0.034, 0.036 - i * 0.003), mt["arm"], 18, 10)
            K.toro("escarpe_friso", (0, y - 0.02, z - 0.012), r * 0.92, 0.0028, mt["ouro"], rot=(math.radians(-62), 0, 0),
                   esc=(1, 1, 1), seg=20, seg2=5)
        K.esfera("escarpe_bico", (0, -0.155, -0.06), (0.036, 0.05, 0.022), mt["arm"], 18, 10)
        K.toro("escarpe_aro", (0, -0.005, -0.03), 0.05, 0.004, mt["ouro"], rot=(math.radians(-70), 0, 0), esc=(1, 1, 1))

    # ---------------- cintura (no quadro da bacia)
    def cintura(self):
        mt = self.mt
        # aba do casaco (atrás e dos lados, aberta na frente) — afastada das pernas depois
        def f(u, v):
            a = math.radians(-35 + 250 * u)
            z = 1.02 - v * (0.50 if self.cls != "tank" else 0.46)
            rx = 0.175 + 0.10 * v ** 1.2
            ry = 0.145 + 0.09 * v ** 1.2
            onda = 1 + 0.06 * v * math.sin(u * math.pi * 9)
            return (math.cos(a) * rx * onda, math.sin(a) * ry * onda + 0.035 * v * v, z)
        s = Sup(f, fora=lambda p: Vector((p.x, p.y, 0)))
        o = s.malha("aba_casaco", 48, 12, mt["pano"], espessura=0.007)
        afastar(o, [(a, b, r + 0.01) for a, b, r in self.capsulas])
        cordao("aba_barra", [o.data.vertices[12 * 49 + i].co.copy() for i in range(49)], 0.0045, mt["couro"])
        # faldas (lâminas da cintura)
        for i, (z0, z1) in enumerate(((1.0, 1.05), (0.955, 1.005), (0.91, 0.962))):
            k = i * 0.012
            an = [(z0, 0.182 + k, 0.158 + k, 0.15 + k, 0, 0), (z1, 0.172 + k * 0.6, 0.148 + k * 0.6, 0.142 + k * 0.6, 0, 0)]
            placa_anel("falda", an, mt["arm"], mt["ouro"], nu=48, expo=2.2, a0=0.5, a1=1.0, friso=(True, False),
                       rebite=7 if i == 0 else 0)
        # cinto com fivela
        an = [(1.035, 0.176, 0.152, 0.146, 0, 0), (1.075, 0.172, 0.148, 0.142, 0, 0)]
        sc = placa_anel("cinto", an, mt["couro"], None, nu=48, expo=2.2, esp=0.004, friso=(False, False))
        p = sc.mundo(0.75, 0.5, 0.004)
        with quadro(trs((0, -0.158, 1.055))):
            K.caixa("fivela", (0, 0, 0), (0.06, 0.012, 0.05), mt["ouro"], 0.004)
            K.caixa("fivela_miolo", (0, -0.006, 0), (0.03, 0.006, 0.026), mt["couro"], 0.002)
        # bolsas no cinto
        n_bolsas = 4 if self.cls == "gun" else 2
        for i in range(n_bolsas):
            a = math.radians(-60 + 35 * i) if self.cls == "gun" else math.radians([-35, 205][i])
            x, y = math.cos(a) * 0.19, math.sin(a) * 0.165
            with quadro(trs((x, y, 1.03), (0, 0, a + math.pi / 2))):
                K.caixa("bolsa", (0, 0, 0), (0.07, 0.04, 0.075), mt["couro"], 0.008)
                K.caixa("bolsa_aba", (0, -0.006, 0.026), (0.074, 0.044, 0.03), mt["couro"], 0.006)
                K.esfera("bolsa_botao", (0, -0.03, 0.02), (0.007, 0.004, 0.007), mt["ouro"], 8, 6)
        if self.cls == "dps":
            # bainha da espada na anca esquerda, inclinada para trás
            with quadro(trs((0.2, 0.06, 0.98), (math.radians(60), math.radians(-8), 0))):
                K.tubo("bainha", [((0, 0, 0), 0.02), ((0, 0, -0.55), 0.016)], mt["couro"], 10, achatar=0.45)
                K.cilindro("bainha_ponta", (0, 0, -0.56), 0.017, 0.06, mt["ouro"], r2=0.008, lados=12)
                K.cilindro("bainha_boca", (0, 0, -0.01), 0.022, 0.03, mt["ouro"], lados=12)

    # ---------------- tronco (no quadro do tronco)
    def tronco(self):
        mt, cls = self.mt, self.cls
        # corpo por baixo (casaco) e "deltoides"
        K.loft("casaco", [(0.98, 0.16, 0.13), (1.25, 0.18, 0.14), (1.47, 0.18, 0.12), (1.53, 0.09, 0.08)], mt["pano"], 24)
        for s in (-1, 1):
            K.esfera("ombro", (s * 0.2, 0.0, 1.45), (0.07, 0.072, 0.066), mt["pano"], 18, 12)
        K.tubo("pescoco", [((0, 0.0, 1.48), 0.058), ((0, 0.005, 1.62), 0.05)], mt["pano"], 16)
        # couraça: peito em V com quilha
        k = 1.12 if cls == "tank" else 1.06
        an = [(1.03, 0.158, 0.128, 0.118, 0, 0), (1.10, 0.152, 0.130, 0.116, 0, 0), (1.20, 0.172 * k, 0.150, 0.126, 0, 0),
              (1.30, 0.200 * k, 0.163, 0.134, 0, 0), (1.38, 0.208 * k, 0.160, 0.138, 0, 0), (1.45, 0.196 * k, 0.135, 0.126, 0, 0),
              (1.50, 0.15, 0.10, 0.1, 0, 0), (1.525, 0.10, 0.075, 0.08, 0, 0.0)]
        sc = sup_anel(an, 2.35, 0.022)
        sc.malha("couraca", 56, 28, mt["arm"], espessura=0.008)
        self.sc = sc
        cordao("couraca_friso", sc.borda(v=0.0, n=56, off=0.002), 0.0055, mt["ouro"], ciclico=True)
        # cava dos braços: friso nas laterais
        # nervuras douradas no peito (V) e rebites na barra de baixo
        for s in (-1, 1):
            pts = []
            for i in range(9):
                t = i / 8
                u = 0.75 + s * (0.02 + 0.13 * t)
                v = 0.10 + 0.62 * t
                pts.append(sc.mundo(u, v, 0.003))
            cordao("couraca_nervura", pts, 0.0038, mt["ouro"])
        cordao("couraca_quilha", [sc.mundo(0.75, v, 0.002) for v in (0.05, 0.2, 0.4, 0.6, 0.72)], 0.0035, mt["ouro"])
        rebites(sc, [((i + 0.5) / 22, 0.035) for i in range(22)], 0.0045, mt["ouro"], 0.003)
        # emblema no peito: estrela dourada dentro de um aro
        p = sc.mundo(0.75, 0.56, 0.006)
        n = (sc.m.to_3x3() @ sc.normal(0.75, 0.56)).normalized()
        q = Vector((0, 0, 1)).rotation_difference(n).to_matrix().to_4x4()
        q.translation = p
        with quadro(K.M().inverted() @ q):
            K.toro("emblema_aro", (0, 0, 0), 0.03, 0.005, mt["ouro"], seg=28, seg2=8)
            self._estrela("emblema", 0.026, 0.008, mt["ouro"])
        # gorjal: 3 lâminas no pescoço
        for i in range(3):
            z0 = 1.49 + i * 0.03
            r = 0.125 - i * 0.018
            an = [(z0, r + 0.012, r * 0.9 + 0.008, r * 0.92, 0, 0.0), (z0 + 0.042, r - 0.008, r * 0.86 - 0.006, r * 0.9 - 0.006, 0, 0.0)]
            placa_anel("gorjal", an, mt["arm"], mt["ouro"], nu=36, friso=(True, False), rebite=0)
        # bandoleira (atirador): do ombro direito ao quadril esquerdo, com cartuchos
        if cls == "gun":
            self._bandoleira()
        self.capsulas += [(self.Mt @ V(sx * 0.06, 0.0, 1.02), self.Mt @ V(sx * 0.07, 0.0, 1.40), 0.15) for sx in (-1, 1)]

    def _estrela(self, nome, r, esp, m, pontas=5):
        cont = []
        for i in range(pontas * 2):
            a = i / (pontas * 2) * math.tau + math.pi / 2
            rr = r if i % 2 == 0 else r * 0.45
            cont.append((math.cos(a) * rr, math.sin(a) * rr))
        with quadro(trs(rot=(math.pi / 2, 0, 0))):
            K.chapa(nome, cont, esp, m, bevel=0.0015)

    def _bandoleira(self):
        mt, sc = self.mt, self.sc
        pts, uv = [], []
        for i in range(13):
            t = i / 12
            u = 0.75 - 0.20 + 0.42 * t     # do ombro direito (-X) ao quadril esquerdo
            v = 0.97 - 0.86 * t
            uv.append((u, v))
            pts.append(sc.mundo(u, v, 0.012))
        cordao("bandoleira", pts, 0.012, mt["couro"], res=1)
        for i in range(2, 11):
            u, v = uv[i]
            p = sc.mundo(u, v, 0.03)
            n = (sc.m.to_3x3() @ sc.normal(u, v)).normalized()
            tang = (sc.mundo(*uv[i + 1], 0.03) - sc.mundo(*uv[i - 1], 0.03)).normalized()
            for j in (-1, 0, 1):
                c = p + tang * j * 0.011
                q = Vector((0, 0, 1)).rotation_difference(tang.cross(n)).to_matrix().to_4x4()
                q.translation = c
                with quadro(K.M().inverted() @ q):
                    K.cilindro("cartucho", (0, 0, 0), 0.0045, 0.03, mt["ouro"], lados=8)
                    K.cilindro("cartucho_ponta", (0, 0, 0.019), 0.0045, 0.008, mt["ouro"], r2=0.0015, lados=8)

    def ombreira(self, s):
        """espaldar em camadas: domo inclinado para fora + 3 lâminas caindo sobre o braço"""
        mt = self.mt
        k = self.k_ombreira
        S = Vector((s * 0.215, 0.0, 1.455))
        # meio caminho entre o tronco e o braço (a ombreira acompanha um pouco o braço)
        q = self.giro_braco.get(s, Quaternion())
        qm = Quaternion().slerp(q, 0.35)
        Mo = Matrix.Translation(S) @ qm.to_matrix().to_4x4() @ trs(rot=(0, math.radians(s * 48), 0))
        with quadro(Mo):
            def dom(rx, ry, rz, tmin, tmax, f0, f1, dz=0.0):
                def f(u, v):
                    t = math.radians(tmin + (tmax - tmin) * v)
                    ph = math.radians(f0 + (f1 - f0) * u)
                    return (math.sin(t) * math.cos(ph) * rx * k, math.sin(t) * math.sin(ph) * ry * k,
                            math.cos(t) * rz * k + dz)
                return Sup(f, ciclo_u=(f1 - f0 >= 360), fora=lambda p: Vector(p) - Vector((0, 0, -0.02)))
            d = dom(0.105, 0.118, 0.09, 2, 78, 0, 360)
            d.malha("ombreira", 40, 12, mt["arm"], espessura=0.008)
            cordao("ombreira_friso", d.borda(v=1.0, n=40, off=0.003), 0.0062, mt["ouro"], ciclico=True)
            rebites(d, [((i + 0.5) / 12, 0.86) for i in range(12)], 0.005, mt["ouro"], 0.003)
            # crista em cima (nervura)
            c0 = 0.0 if s > 0 else 0.5
            cordao("ombreira_crista", [d.mundo(c0, v, 0.004) for v in (0.05, 0.3, 0.55, 0.8)], 0.0045, mt["ouro"])
            for i in range(3):
                t0 = 74 + i * 15
                f0 = -95 if s > 0 else 85
                dd = dom(0.112 + i * 0.006, 0.124 + i * 0.006, 0.096 + i * 0.006, t0, t0 + 22, f0, f0 + 190)
                dd.malha("ombreira_lame", 30, 4, mt["arm"], espessura=0.006)
                cordao("ombreira_lame_friso", dd.borda(v=1.0, n=30, off=0.003), 0.005, mt["ouro"])
            if self.cls == "tank":
                # gola alta (haute-piece) protegendo o pescoço
                hp = Sup(lambda u, v: (-s * (0.075 * k - 0.012 * math.sin(u * math.pi)), (-0.5 + u) * 0.17 * k,
                                       0.07 * k + v * 0.07 * k - 0.025 * (2 * u - 1) ** 2), fora=lambda p: Vector((-s, 0, 0)))
                hp.malha("ombreira_gola", 16, 4, mt["arm"], espessura=0.007)
                cordao("ombreira_gola_friso", hp.borda(v=1.0, n=16, off=0.0), 0.005, mt["ouro"])

    # ---------------- braços e armas
    def bracos(self):
        """resolve a arma (quadro) e os dois braços por IK; constrói tudo"""
        P, mt = self.P, self.mt
        Sh = {s: self.Mt @ Vector((s * 0.215, 0.0, 1.45)) for s in (-1, 1)}
        self.giro_braco = {}
        arma = P["arma"]
        Wm = self.quadro_arma(arma)
        def resolver(s, g):
            S = Sh[s]
            polo = V(P.get("polo", {}).get(s, (s * 0.6, 0.5, -0.4)))
            if g[0] != "garra":
                E, Wr = ik(S, g[1], L_BRACO, L_ANTE, polo)
                return E, Wr, g[1], g[2], g[3]
            G, a, dica = g[1], g[2], g[3]
            E = S
            for _ in range(3):
                zdir = dica if dica is not None else (E - G)
                zdir = zdir - a * zdir.dot(a)
                zdir.normalize()
                Wr = G + zdir * L_MAO
                E, Wr2 = ik(S, Wr, L_BRACO, L_ANTE, polo)
            return E, Wr2, Wr, G - Wr2, a

        def maos_de(Wm):
            maos = dict(self.garras(Wm))
            for s in (-1, 1):
                if s not in maos:
                    livre = P["livre"]
                    maos[s] = ("livre", V(livre["pulso"]), V(livre["baixo"]), V(livre["frente"]))
            return maos
        # se a mão principal não alcança o cabo, a arma vem junto (a mão nunca solta a arma)
        for _ in range(6):
            maos = maos_de(Wm)
            E, Wr2, Wr, _b, _f = resolver(-1, maos[-1])
            delta = Wr2 - Wr
            if delta.length < 1e-3:
                break
            Wm.translation += delta * 1.05
        for s in (-1, 1):
            g = maos[s]
            E, Wr, _w, baixo, frente = resolver(s, g)
            S = Sh[s]
            Mu = eixos(S, E - S, (Wr - E))
            Mf = eixos(E, Wr - E, frente)
            Mh = eixos(Wr, baixo, frente)
            # rotação do braço em relação ao repouso (para a ombreira acompanhar)
            self.giro_braco[s] = (self.Mt.to_3x3().inverted() @ Mu.to_3x3()).to_quaternion()
            self.capsulas += [(S, E, 0.07), (E, Wr, 0.06)]
            with quadro(Mu):
                self.braco(s)
            with quadro(Mf):
                self.antebraco(s)
            with quadro(Mh):
                self.mao(s, g[0] == "garra")
        with quadro(self.Mt):
            for s in (-1, 1):
                self.ombreira(s)
        self.Wm = Wm.copy()
        with quadro(Wm):
            self.arma()
        if self.P.get("escudo"):
            self.escudo_montar()

    def braco(self, s):
        mt = self.mt
        K.tubo("manga", [((0, 0, 0.03), 0.064), ((0, 0, -0.15), 0.058), ((0, 0, -L_BRACO), 0.048)], mt["pano"], 16)
        an = [(-0.255, 0.055, 0.057, 0.055, 0, 0), (-0.17, 0.062, 0.064, 0.062, 0, 0), (-0.10, 0.066, 0.068, 0.066, 0, 0)]
        placa_anel("braçal", an, mt["arm"], mt["ouro"], nu=28, rebite=0)
        # cotoveleira (aponta para trás do cotovelo, +Y local)
        K.esfera("cotoveleira", (0, 0.022, -L_BRACO), (0.05, 0.05, 0.052), mt["arm"], 20, 12)
        K.esfera("cotoveleira_asa", (s * 0.045, 0.01, -L_BRACO), (0.014, 0.05, 0.05), mt["arm"], 14, 10)
        K.toro("cotoveleira_aro", (s * 0.052, 0.01, -L_BRACO), 0.042, 0.004, mt["ouro"], rot=(0, math.pi / 2, 0))
        K.esfera("cotoveleira_botao", (0, 0.07, -L_BRACO), (0.01, 0.008, 0.01), mt["ouro"], 10, 6)

    def antebraco(self, s):
        mt = self.mt
        K.tubo("manga_ante", [((0, 0, 0.0), 0.045), ((0, 0, -L_ANTE), 0.036)], mt["pano"], 14)
        an = [(-0.235, 0.045, 0.043, 0.043, 0, 0), (-0.15, 0.053, 0.05, 0.05, 0, 0), (-0.05, 0.056, 0.053, 0.053, 0, 0)]
        placa_anel("avambraco", an, mt["arm"], mt["ouro"], nu=28, rebite=4)

    def mao(self, s, fechada_em_cabo):
        mt = self.mt
        # punho da manopla (sino) cobrindo o pulso
        an = [(-0.035, 0.046, 0.05, 0.05, 0, 0), (0.035, 0.058, 0.064, 0.064, 0, 0)]
        placa_anel("manopla_punho", an, mt["arm"], mt["ouro"], nu=26, friso=(False, True))
        # costas da mão (placa), punho fechado (dedos em lâminas) e polegar
        K.caixa("mao", (s * 0.006, 0.0, -0.07), (0.052, 0.082, 0.08), mt["couro"], 0.016, seg=3)
        K.esfera("manopla_costas", (s * 0.024, 0.0, -0.058), (0.018, 0.045, 0.045), mt["arm"], 16, 10)
        for i in range(4):
            y = -0.03 + i * 0.02
            K.esfera("dedo", (-s * 0.004, y, -0.112), (0.03, 0.0105, 0.018), mt["arm"], 12, 8)
            K.esfera("dedo2", (-s * 0.024, y, -0.10), (0.012, 0.0105, 0.022), mt["couro"], 10, 6)
        K.tubo("polegar", [((-s * 0.01, -0.04, -0.045), 0.012), ((-s * 0.022, -0.052, -0.085), 0.011)], mt["arm"], 10)

    # ---------------- armas
    def quadro_arma(self, a):
        G = V(a["pos"])
        z = V(a["eixo"]).normalized()
        y = V(a.get("cima", (0, 0, 1)))
        y = (y - z * y.dot(z))
        if y.length < 1e-4:
            y = V(0, -1, 0) - z * V(0, -1, 0).dot(z)
        y.normalize()
        x = y.cross(z)
        m = Matrix((x, y, z)).transposed().to_4x4()
        m.translation = G
        return m

    def garras(self, Wm):
        """mãos que seguram a arma: s -> ("garra", ponto, eixo_do_cabo (polegar), dica_do_pulso)"""
        R = Wm.to_3x3()
        if self.cls == "dps":
            return {-1: ("garra", Wm.translation.copy(), (R @ V(0, 0, 1)).normalized(), None)}
        if self.cls == "tank":
            m = self.quadro_escudo()
            Rs = m.to_3x3()
            return {-1: ("garra", Wm.translation.copy(), (R @ V(0, 0, 1)).normalized(), None),
                    1: ("garra", m @ V(0, 0.045, 0), (Rs @ V(0, 0, 1)).normalized(), (Rs @ V(1, 0.3, 0)).normalized())}
        # fuzil: mão direita no delgado da coronha, esquerda na telha (por baixo)
        g2 = Wm @ V(0, -0.025, 0.36)
        return {-1: ("garra", Wm.translation.copy(), (R @ V(0, 0.45, 1)).normalized(), None),
                1: ("garra", g2, (R @ V(0, 0, 1)).normalized(), (R @ V(0.35, -1, -0.25)).normalized())}

    def arma(self):
        {"dps": self.espada, "tank": self.martelo, "gun": self.fuzil}[self.cls]()

    def espada(self, m_lamina=None, m_guarda=None):
        mt = self.mt
        ml = m_lamina or mt["lamina"]
        mg = m_guarda or mt["ouro"]
        # lâmina: seção losango com sulco (fuller), largura ao longo de Y, espessura em X
        L = 0.80
        def f(u, v):
            z = 0.075 + v * L
            w = 0.026 * (1 - 0.25 * v) * (1 - max(0, (v - 0.82) / 0.18) ** 1.6) + 0.0006
            t = 0.0055 * (1 - 0.5 * v) + 0.0005
            a = u * math.tau
            c, s_ = math.cos(a), math.sin(a)
            # losango arredondado
            y = math.copysign(abs(s_) ** 0.9, s_) * w
            x = math.copysign(abs(c) ** 0.6, c) * t
            # sulco no meio
            if abs(s_) < 0.35 and v < 0.7:
                x *= 0.55 + 0.45 * abs(s_) / 0.35
            return (x, y, z)
        Sup(f, ciclo_u=True).malha("lamina", 24, 30, ml, tampa=(True, False))
        # guarda em cruz com pontas curvas
        K.tubo("guarda", [((0, 0.11, 0.1), 0.009), ((0, 0.09, 0.08), 0.011), ((0, 0.0, 0.07), 0.016),
                          ((0, -0.09, 0.08), 0.011), ((0, -0.11, 0.1), 0.009)], mg, 12)
        K.esfera("guarda_miolo", (0, 0, 0.072), (0.018, 0.03, 0.022), mg, 16, 10)
        K.esfera("guarda_joia", (0.016, 0, 0.074), (0.006, 0.012, 0.012), mt["lente"], 12, 8)
        # punho de couro trançado (anéis) e pomo
        K.tubo("punho", [((0, 0, 0.06), 0.014), ((0, 0, -0.09), 0.013)], mt["couro"], 12)
        for i in range(6):
            K.toro("punho_fio", (0, 0, 0.045 - i * 0.025), 0.0135, 0.0025, mg, seg=14, seg2=5)
        K.esfera("pomo", (0, 0, -0.105), (0.02, 0.024, 0.024), mg, 16, 10)

    def martelo(self, m_cabeca=None):
        mt = self.mt
        mc = m_cabeca or mt["ferro"]
        # cabo longo de madeira com anéis de ferro e cabo de couro
        K.tubo("cabo", [((0, 0, -0.16), 0.017), ((0, 0, 0.66), 0.016)], mt["madeira"], 14)
        K.tubo("cabo_couro", [((0, 0, -0.08), 0.0195), ((0, 0, 0.1), 0.0195)], mt["couro"], 14)
        for z in (-0.16, 0.14, 0.3, 0.46):
            K.cilindro("cabo_anel", (0, 0, z), 0.021, 0.018, mt["ouro"], lados=16, bevel=0.003)
        K.esfera("cabo_pomo", (0, 0, -0.185), (0.026, 0.026, 0.03), mt["ouro"], 14, 10)
        # cabeça: bloco octogonal com face de golpe (-Y) e bico curvo (+Y)
        zc = 0.64
        with quadro(Matrix.Translation((0, 0, zc)) @ trs(esc=1.3) @ Matrix.Translation((0, 0, -zc))):
            self._martelo_cabeca(mc, zc)

    def _martelo_cabeca(self, mc, zc):
        mt = self.mt
        K.cilindro("cabeca", (0, -0.03, zc), 0.058, 0.17, mc, lados=8, rot=(math.pi / 2, 0, 0), bevel=0.006, suave=False)
        K.cilindro("cabeca_face", (0, -0.125, zc), 0.066, 0.03, mc, r2=0.06, lados=8, rot=(math.pi / 2, 0, 0), bevel=0.004,
                   suave=False)
        K.toro("cabeca_aro", (0, -0.105, zc), 0.06, 0.006, mt["ouro"], rot=(math.pi / 2, 0, 0), seg=8, seg2=6)
        K.toro("cabeca_aro2", (0, 0.045, zc), 0.058, 0.006, mt["ouro"], rot=(math.pi / 2, 0, 0), seg=8, seg2=6)
        K.secoes("cabeca_bico", [((0, 0.05, zc), 0.035, 0.04), ((0, 0.12, zc + 0.01), 0.022, 0.026),
                                 ((0, 0.19, zc - 0.01), 0.01, 0.012), ((0, 0.23, zc - 0.05), 0.002, 0.003)], mc, 12, 1)
        K.secoes("cabeca_ponta", [((0, -0.03, zc + 0.05), 0.03, 0.03), ((0, -0.03, zc + 0.12), 0.016, 0.016),
                                  ((0, -0.03, zc + 0.17), 0.002, 0.002)], mc, 12, 1)
        # placas laterais douradas com rebites
        for sx in (-1, 1):
            K.caixa("cabeca_placa", (sx * 0.056, -0.03, zc), (0.006, 0.1, 0.07), mt["ouro"], 0.003)
            for dy in (-0.07, 0.01):
                for dz in (-0.025, 0.025):
                    K.esfera("rebite", (sx * 0.06, dy, zc + dz), (0.005, 0.005, 0.005), mt["ouro"], 8, 6)

    def fuzil(self, m_metal=None):
        mt = self.mt
        mm = m_metal or mt["ferro"]
        # origem = delgado da coronha (mão direita); +Z = cano; +Y = em cima
        # coronha
        K.secoes("coronha", [((0, -0.07, -0.30), 0.02, 0.06), ((0, -0.055, -0.2), 0.019, 0.048),
                             ((0, -0.03, -0.08), 0.017, 0.032), ((0, -0.01, 0.0), 0.015, 0.022),
                             ((0, 0.0, 0.06), 0.016, 0.026)], mt["madeira"], 16, 1)
        K.caixa("coronha_chapa", (0, -0.07, -0.305), (0.04, 0.125, 0.012), mm, 0.004, rot=(0.05, 0, 0))
        # caixa da culatra, gatilho, carregador e ferrolho
        K.caixa("culatra", (0, 0.012, 0.13), (0.03, 0.034, 0.16), mm, 0.005)
        K.caixa("carregador", (0, -0.035, 0.12), (0.026, 0.06, 0.07), mm, 0.004, rot=(-0.12, 0, 0))
        K.toro("guarda_mato", (0, -0.03, 0.05), 0.022, 0.0035, mm, rot=(0, math.pi / 2, 0), seg=16, seg2=6)
        K.tubo("ferrolho", [((0, 0.03, 0.08), 0.005), ((-0.045, 0.02, 0.07), 0.005)], mm, 8)
        K.esfera("ferrolho_bola", (-0.05, 0.018, 0.068), (0.011, 0.011, 0.011), mm, 10, 8)
        # telha (madeira por baixo do cano) e cano
        K.secoes("telha", [((0, 0.0, 0.2), 0.017, 0.022), ((0, 0.0, 0.55), 0.016, 0.019), ((0, 0.004, 0.70), 0.013, 0.015)],
                 mt["madeira"], 14, 1)
        K.tubo("cano", [((0, 0.016, 0.2), 0.0095), ((0, 0.016, 0.82), 0.0085)], mm, 12)
        for z in (0.32, 0.55, 0.69):
            K.cilindro("bracadeira", (0, 0.008, z), 0.02, 0.014, mt["ouro"], lados=14, bevel=0.002)
        # alça e massa de mira
        K.caixa("alca", (0, 0.036, 0.25), (0.012, 0.012, 0.05), mm, 0.002)
        K.caixa("massa", (0, 0.03, 0.80), (0.004, 0.016, 0.01), mm, 0.001)
        # baioneta
        K.caixa("baioneta_cabo", (0, -0.006, 0.8), (0.012, 0.022, 0.05), mm, 0.003)
        def f(u, v):
            z = 0.83 + v * 0.26
            w = 0.012 * (1 - v ** 1.8) + 0.0006
            t = 0.0035 * (1 - 0.6 * v) + 0.0004
            a = u * math.tau
            c, s_ = math.cos(a), math.sin(a)
            return (math.copysign(abs(c) ** 0.7, c) * t, -0.008 + math.copysign(abs(s_) ** 0.9, s_) * w, z)
        Sup(f, ciclo_u=True).malha("baioneta", 16, 16, mt["lamina"], tampa=(True, False))
        # bandoleira do fuzil (alça de couro frouxa)
        pts = [V(0, -0.045, -0.2), V(0.012, -0.09, -0.05), V(0.016, -0.11, 0.15), V(0.012, -0.08, 0.4), V(0, -0.025, 0.55)]
        cordao("alca_fuzil", [K.M() @ p for p in pts], 0.0055, mt["couro"])

    def escudo(self, m_face=None, m_aro=None):
        """escudo redondo abaulado: origem no centro da face; frente = -Y local"""
        mt = self.mt
        mf = m_face or mt["esmalte"]
        R = 0.36
        def f(u, v):
            a = u * math.tau
            r = v * R
            return (math.cos(a) * r, -0.07 * (1 - (r / R) ** 2), math.sin(a) * r)
        s = Sup(f, ciclo_u=True, fora=lambda p: V(0, -1, 0))
        s.malha("escudo", 48, 10, mf, espessura=0.012, tampa=(True, False))
        K.toro("escudo_aro", (0, 0.002, 0), R, 0.016, m_aro or mt["aco"], rot=(math.pi / 2, 0, 0), seg=56, seg2=10)
        K.toro("escudo_aro2", (0, -0.012, 0), R - 0.03, 0.0055, mt["ouro"], rot=(math.pi / 2, 0, 0), seg=56, seg2=6)
        # bossa central e raios dourados
        K.esfera("escudo_bossa", (0, -0.072, 0), (0.075, 0.05, 0.075), m_aro or mt["aco"], 24, 12)
        K.toro("escudo_bossa_aro", (0, -0.07, 0), 0.075, 0.007, mt["ouro"], rot=(math.pi / 2, 0, 0), seg=32, seg2=6)
        K.esfera("escudo_bossa_ponta", (0, -0.125, 0), (0.016, 0.016, 0.016), mt["ouro"], 12, 8)
        for i in range(8):
            a = i / 8 * math.tau + math.pi / 8
            pts = []
            for k in range(6):
                r = 0.09 + k / 5 * (R - 0.13)
                pts.append(s.mundo(a / math.tau, r / R, 0.004))
            cordao("escudo_raio", pts, 0.005, mt["ouro"])
            for r in (0.12, R - 0.05):
                p = s.mundo(a / math.tau + 0.03, r / R, 0.003)
                K.esfera("rebite", K.M().inverted() @ p, (0.007, 0.007, 0.007), mt["ouro"], 8, 6)
        # alça por trás
        K.caixa("escudo_alca", (0, 0.03, 0), (0.025, 0.02, 0.14), mt["couro"], 0.005)

    def escudo_montar(self):
        with quadro(self.quadro_escudo()):
            self.escudo()

    def quadro_escudo(self):
        e = self.P["escudo"]
        C = V(e["centro"])
        n = V(e["frente"]).normalized()
        # quadro: -Y local = frente, Z local = cima
        up = V(0, 0, 1)
        up = (up - n * up.dot(n)).normalized()
        x = (-n).cross(up)
        m = Matrix((x, -n, up)).transposed().to_4x4()
        m.translation = C
        return m

    # ---------------- elmo (no quadro da cabeça: origem no alto do pescoço)
    def elmo(self):
        mt, cls = self.mt, self.cls
        c = V(0, 0.0, 0.105)
        # máscara (rosto fechado) — forma de cabeça, um pouco quadrada no queixo
        an = [(-0.01, 0.055, 0.06, 0.05, 0, -0.012), (0.03, 0.085, 0.095, 0.08, 0, -0.01), (0.08, 0.098, 0.112, 0.095, 0, -0.004),
              (0.13, 0.1, 0.112, 0.1, 0, 0.0), (0.18, 0.094, 0.1, 0.098, 0, 0.004), (0.215, 0.07, 0.08, 0.078, 0, 0.004),
              (0.235, 0.02, 0.03, 0.03, 0, 0.004)]
        sm = sup_anel(an, 2.2, 0.014)
        sm.malha("mascara", 40, 24, mt["arm"], tampa=(True, True))
        self.sm = sm
        # lentes redondas que brilham (aro dourado)
        for s in (-1, 1):
            u = 0.75 + s * 0.075
            p = sm.mundo(u, 0.49, 0.0)
            n = (sm.m.to_3x3() @ sm.normal(u, 0.49)).normalized()
            q = Vector((0, 0, 1)).rotation_difference(n).to_matrix().to_4x4()
            q.translation = p
            with quadro(K.M().inverted() @ q):
                K.toro("lente_aro", (0, 0, 0.004), 0.025, 0.0065, mt["ouro"], seg=24, seg2=8)
                K.esfera("lente", (0, 0, 0.0), (0.023, 0.023, 0.009), mt["lente"], 20, 10)
        # respirador: cone curto + filtro com nervuras
        p0 = sm.mundo(0.75, 0.2, -0.01)
        n0 = (sm.m.to_3x3() @ sm.normal(0.75, 0.2)).normalized()
        d = (n0 + K.M().to_3x3() @ V(0, 0, -0.35)).normalized()
        q = Vector((0, 0, 1)).rotation_difference(d).to_matrix().to_4x4()
        q.translation = p0
        with quadro(K.M().inverted() @ q):
            K.cilindro("respirador", (0, 0, 0.02), 0.04, 0.04, mt["arm"], r2=0.03, lados=24)
            K.toro("respirador_aro", (0, 0, 0.04), 0.031, 0.005, mt["ouro"], seg=20, seg2=6)
            K.cilindro("filtro", (0, 0, 0.065), 0.034, 0.05, mt["ferro"], lados=24, bevel=0.004)
            for z in (0.05, 0.065, 0.08):
                K.toro("filtro_nervura", (0, 0, z), 0.0345, 0.0028, mt["ferro"], seg=20, seg2=5)
            K.toro("filtro_aro", (0, 0, 0.091), 0.03, 0.0045, mt["ouro"], seg=20, seg2=6)
            K.cilindro("filtro_tampa", (0, 0, 0.092), 0.024, 0.006, mt["escuro"], lados=20)
        # mangueira do filtro descendo ao peito (atirador)
        # capacete (estilo Adrian): domo + aba larga inclinada + crista
        k = 1.06 if cls == "tank" else 1.0
        def dom(u, v):
            a = u * math.tau
            t = math.radians(90 * (1 - v))  # v=0 borda, v=1 topo
            rx, ry, rz = 0.122 * k, 0.138 * k, 0.098 * k
            return (math.cos(a) * math.sin(t + 0.0001) * rx, math.sin(a) * math.sin(t + 0.0001) * ry + 0.004,
                    0.178 + math.cos(t) * rz)
        sd = Sup(dom, ciclo_u=True)
        sd.malha("capacete", 48, 14, mt["arm"], espessura=0.007)
        # aba: anel inclinado (larga na frente e atrás)
        def aba(u, v):
            a = u * math.tau
            b = sd.p(u, 0.0)
            s_ = math.sin(a)
            larg = (0.03 + 0.03 * max(0, -s_) ** 1.5 + 0.035 * max(0, s_) ** 1.5) * k
            dirr = V(math.cos(a), math.sin(a), 0)
            return b + dirr * (larg * v) + V(0, 0, -0.018 * v - 0.014 * v * max(0, s_))
        sa = Sup(aba, ciclo_u=True, fora=lambda p: V(0, 0, 1))
        sa.malha("capacete_aba", 48, 3, mt["arm"], espessura=0.005)
        cordao("capacete_aba_friso", sa.borda(v=1.0, n=48, off=0.0), 0.0055, mt["ouro"], ciclico=True)
        cordao("capacete_base", sd.borda(v=0.04, n=48, off=0.002), 0.004, mt["ouro"], ciclico=True)
        # crista (pente) dourada de frente para trás
        alt = {"dps": 0.03, "tank": 0.05, "gun": 0.018}[cls]
        cont = []
        for i in range(11):
            t = i / 10
            ang = math.radians(-60 + 130 * t)
            y = math.sin(ang) * 0.14 * k
            z = 0.178 + math.cos(ang) * 0.098 * k
            cont.append((y, z - 0.004))
        for i in range(10, -1, -1):
            t = i / 10
            ang = math.radians(-60 + 130 * t)
            y = math.sin(ang) * (0.14 * k + alt * math.sin(math.pi * (t * 0.85 + 0.1)))
            z = 0.178 + math.cos(ang) * (0.098 * k + alt * math.sin(math.pi * (t * 0.85 + 0.1)))
            cont.append((y, z))
        with quadro(trs(rot=(0, 0, math.pi / 2))):
            K.chapa("crista", [(-x, z) for x, z in cont], 0.012, mt["ouro"], bevel=0.003)
        # emblema na frente do capacete
        p = sd.mundo(0.75, 0.35, 0.004)
        n = (sd.m.to_3x3() @ sd.normal(0.75, 0.35)).normalized()
        q = Vector((0, 0, 1)).rotation_difference(n).to_matrix().to_4x4()
        q.translation = p
        with quadro(K.M().inverted() @ q):
            K.cilindro("emblema_base", (0, 0, 0), 0.024, 0.006, mt["ouro"], lados=20, bevel=0.002)
            self._estrela("emblema", 0.02, 0.006, mt["ouro"])
        if cls == "tank":
            # penacho: plumas caindo para trás
            for i in range(13):
                ox = (i - 6) * 0.0045
                dz = 0.006 * math.sin(i * 1.7)
                pts = [((ox, -0.06, 0.31 * k), 0.012), ((ox * 1.2, 0.04, 0.345 * k + dz), 0.018),
                       ((ox * 1.6, 0.15, 0.33 + dz), 0.02), ((ox * 2.2, 0.24, 0.24 + dz), 0.016),
                       ((ox * 2.8, 0.28, 0.12 + dz), 0.011), ((ox * 3.2, 0.29, 0.02), 0.004)]
                K.tubo("pluma", pts, mt["pluma"], 10, subdiv=0)
        if cls == "gun":
            # óculos de lentes de latão presos na aba
            for s in (-1, 1):
                with quadro(trs((s * 0.045, -0.128, 0.2), (math.radians(-110), 0, 0))):
                    K.cilindro("oculos", (0, 0, 0), 0.024, 0.02, mt["ouro"], lados=20, bevel=0.002)
                    K.cilindro("oculos_vidro", (0, 0, 0.011), 0.018, 0.004, mt["lente"], lados=20)
            cordao("oculos_tira", [K.M() @ V(math.cos(a) * 0.126, math.sin(a) * 0.14, 0.2) for a in
                                   [math.radians(-90 + 360 * i / 40) for i in range(41)]], 0.006, mt["couro"])
            # lenço no pescoço
            K.loft("lenco", [(-0.035, 0.135, 0.125, 0, 0.0), (0.0, 0.118, 0.112, 0, 0.0), (0.012, 0.1, 0.1, 0, 0.0)],
                   mt["pluma"], 24)

    # ---------------- capa (no quadro do tronco)
    def capa(self):
        mt, cls = self.mt, self.cls
        if cls == "gun":
            return
        comp = {"dps": 0.72, "tank": 1.05}[cls]
        bal = self.P.get("capa", 0.0)
        def f(u, v):
            a = math.radians(15 + 150 * u)  # de +X para -X passando pelas costas (+Y)
            z = 1.49 - v * comp
            rx = 0.2 + 0.17 * v ** 0.8
            ry = 0.13 + 0.06 * v + (0.12 + bal) * v ** 1.6
            onda = 0.02 * v * math.sin(u * math.pi * 7)
            return (math.cos(a) * (rx + onda), math.sin(a) * (ry + onda * 0.5) + 0.02, z - 0.03 * v * math.sin(u * math.pi * 3))
        s = Sup(f, fora=lambda p: Vector((p.x, p.y, 0)))
        o = s.malha("capa", 36, 16, mt["capa"], espessura=0.008, dentro=False)
        afastar(o, [(a, b, r + 0.02) for a, b, r in self.capsulas])
        cordao("capa_barra", [o.data.vertices[(16) * 37 + i].co.copy() for i in range(37)], 0.006, mt["ouro"])
        for sx in (-1, 1):
            K.esfera("capa_broche", (sx * 0.17, -0.1, 1.47), (0.022, 0.012, 0.022), mt["ouro"], 14, 8)


# ------------------------------------------------------------------ poses (coordenadas locais: frente -Y, direita -X)
POSES = {
    "dps": {
        "idle": dict(bacia=dict(giro=-12, dz=-0.06),
                     tronco=dict(incl=4, giro=-8), cabeca=dict(incl=2, giro=8),
                     arma=dict(pos=(-0.13, -0.27, 1.06), eixo=(0.05, -0.62, 0.78), cima=(0, 0, 1)),
                     livre=dict(pulso=(0.2, -0.1, 1.08), baixo=(0.1, -0.6, -0.2), frente=(0, -0.3, 1)),
                     polo={-1: (-0.6, 0.5, -0.5), 1: (0.6, 0.6, -0.3)}),
        "wind": dict(bacia=dict(giro=10, dz=-0.07),
                     tronco=dict(incl=-2, giro=14, lado=-4), cabeca=dict(incl=0, giro=-8),
                     arma=dict(pos=(-0.24, 0.02, 1.60), eixo=(0.15, 0.55, 0.82)),
                     livre=dict(pulso=(0.18, -0.24, 1.22), baixo=(0, -0.7, 0.3), frente=(0, -0.2, 1)),
                     polo={-1: (-0.5, 0.2, -0.6), 1: (0.6, 0.4, -0.4)}, capa=0.04),
        "strike": dict(bacia=dict(giro=-22, dz=-0.10, dy=-0.04),
                       tronco=dict(incl=14, giro=-20, lado=3), cabeca=dict(incl=-6, giro=16),
                       arma=dict(pos=(-0.08, -0.5, 1.12), eixo=(0.3, -0.8, -0.5)),
                       livre=dict(pulso=(0.26, 0.12, 1.06), baixo=(0.2, 0.5, -0.5), frente=(0, 0.3, 1)),
                       polo={-1: (-0.6, 0.3, -0.6), 1: (0.6, 0.0, -0.5)}, capa=0.1),
    },
    "tank": {
        "idle": dict(bacia=dict(giro=-6, dz=-0.07),
                     tronco=dict(incl=3, giro=-6), cabeca=dict(incl=3, giro=4),
                     arma=dict(pos=(-0.27, -0.10, 1.0), eixo=(-0.05, -0.35, 0.94), cima=(0, -1, 0)),
                     escudo=dict(centro=(0.08, -0.36, 1.13), frente=(-0.25, -1, 0.05)),
                     polo={-1: (-0.6, 0.6, -0.4), 1: (0.6, 0.2, -0.6)}),
        "wind": dict(bacia=dict(giro=8, dz=-0.08),
                     tronco=dict(incl=-4, giro=12, lado=-3), cabeca=dict(incl=0, giro=-6),
                     arma=dict(pos=(-0.2, 0.04, 1.74), eixo=(0.05, 0.62, 0.78), cima=(0, 0, -1)),
                     escudo=dict(centro=(0.1, -0.34, 1.18), frente=(-0.2, -1, 0.1)),
                     polo={-1: (-0.6, 0.0, -0.6), 1: (0.6, 0.2, -0.6)}, capa=0.05),
        "strike": dict(bacia=dict(giro=-14, dz=-0.11, dy=-0.04),
                       tronco=dict(incl=16, giro=-14), cabeca=dict(incl=-4, giro=8),
                       arma=dict(pos=(-0.1, -0.52, 1.12), eixo=(0.05, -0.75, -0.66), cima=(0, 0.6, -0.8)),
                       escudo=dict(centro=(0.16, -0.26, 1.08), frente=(0.1, -1, 0.1)),
                       polo={-1: (-0.6, 0.4, -0.5), 1: (0.6, 0.2, -0.6)}, capa=0.1),
    },
    "gun": {
        "idle": dict(bacia=dict(giro=-10, dz=-0.06),
                     tronco=dict(incl=3, giro=-16), cabeca=dict(incl=2, giro=10),
                     arma=dict(pos=(-0.17, -0.12, 1.06), eixo=(0.25, -0.8, 0.55), cima=(0.2, 0.35, 1)),
                     polo={-1: (-0.6, 0.5, -0.5), 1: (0.7, 0.0, -0.6)}),
        "wind": dict(bacia=dict(giro=-18, dz=-0.07),
                     tronco=dict(incl=5, giro=-26, lado=-2), cabeca=dict(incl=6, giro=22),
                     arma=dict(pos=(-0.13, -0.20, 1.40), eixo=(0.04, -1, 0.0), cima=(0, 0, 1)),
                     polo={-1: (-0.8, 0.3, -0.5), 1: (0.6, -0.2, -0.8)}),
        "strike": dict(bacia=dict(giro=-18, dz=-0.065, dy=0.015),
                       tronco=dict(incl=1, giro=-26, lado=-2), cabeca=dict(incl=4, giro=22),
                       arma=dict(pos=(-0.13, -0.17, 1.415), eixo=(0.04, -1, 0.08), cima=(0, 0.08, 1)),
                       polo={-1: (-0.8, 0.3, -0.5), 1: (0.6, -0.2, -0.8)}),
    },
}

PES = {"dps": [(-0.14, -0.19, -4), (0.17, 0.19, 30)], "tank": [(-0.17, -0.13, -10), (0.18, 0.17, 26)],
       "gun": [(-0.14, -0.15, -6), (0.17, 0.17, 30)]}

CAPAS = {"dps": ("#8e1f1f", "#3e0c0c"), "tank": ("#1f3a73", "#0e1a36"), "gun": ("#5a4a2a", "#2e2616")}


def cena_heroi(cls, quadro_nome):
    K.reiniciar()
    capa, verso = CAPAS[cls]
    mt = materiais(capa=capa, capa_v=verso)
    h = Heroi(cls, mt, POSES[cls][quadro_nome])
    h.giro_braco = {}
    h.montar()
    # gira tudo: frente (-Y) para a direita da tela
    import bpy
    raiz = bpy.data.objects.new("raiz", None)
    bpy.context.collection.objects.link(raiz)
    raiz.rotation_euler = (0, 0, math.radians(GIRO))
    for o in list(bpy.context.scene.objects):
        if o is not raiz and o.parent is None and o.type in ("MESH", "CURVE"):
            o.parent = raiz
    return h


def preparar_camera(amostras):
    K.estudio(W * 2, H * 2, amostras, 1.0, alvo=(0, 0, 1.0))
    # mesmo enquadramento sempre: o ponto (0,0,0) cai em PE_PX
    dx = (PE_PX[0] - W / 2) / H * ESCALA
    dy = -(PE_PX[1] - H / 2) / H * ESCALA
    K.camera_orto((0, 0, 0), ESCALA, yaw=0, pitch=7, desloc=(dx, dy))


def pontos(h):
    """pontos úteis para o jogo (pixels na tela final): chão, topo do elmo, ponta da arma, boca do cano"""
    from bpy_extras.object_utils import world_to_camera_view
    cena = bpy.context.scene
    bpy.context.view_layer.update()
    R = trs(rot=(0, 0, math.radians(GIRO)))

    def px(p):
        q = world_to_camera_view(cena, cena.camera, R @ Vector(p))
        return [round(q.x * W, 1), round((1 - q.y) * H, 1)]
    d = {"pe": px((0, 0, 0)), "topo": px(h.Mc @ V(0, 0, 0.29))}
    Wm = h.Wm
    if h.cls == "dps":
        d["ponta"] = px(Wm @ V(0, 0, 0.875))
    elif h.cls == "tank":
        d["ponta"] = px(Wm @ V(0, -0.15, 0.64))
    else:
        d["cano"] = px(Wm @ V(0, 0.016, 0.83))
        d["ponta"] = px(Wm @ V(0, -0.008, 1.09))
    return d


def gerar(saida, classes, quadros, amostras):
    import json
    os.makedirs(saida, exist_ok=True)
    arq_p = os.path.join(saida, "hero_pontos.json")
    tab = json.load(open(arq_p)) if os.path.exists(arq_p) else {}
    for cls in classes:
        for qn in quadros:
            t0 = time.time()
            h = cena_heroi(cls, qn)
            preparar_camera(amostras)
            tab.setdefault(cls, {})[qn] = pontos(h)
            with open(arq_p, "w") as f:
                json.dump(tab, f, indent=1, sort_keys=True)
            arq = os.path.join(saida, "hero_%s_%s.png" % (cls, qn))
            K.render(arq)
            if os.environ.get("BRUTO"):
                import shutil
                shutil.copy(arq, arq.replace(".png", "_bruto.png"))
            K.reduzir(arq, (W, H))
            K.nitidez(arq, 1.0, 35)
            K.contorno(arq, raio=2)
            arm = os.path.join(saida, "hero_%s_%s_mask.png" % (cls, qn))
            K.render_mascara(arm, lambda n: n == ARMADURA)
            K.reduzir(arm, (W, H))
            print("ok", cls, qn, "%.0fs" % (time.time() - t0), flush=True)


def main():
    a = K.args()
    amostras = 64
    quadros = ["idle", "wind", "strike"]
    if "--amostras" in a:
        i = a.index("--amostras")
        amostras = int(a[i + 1])
        del a[i:i + 2]
    if "--quadro" in a:
        i = a.index("--quadro")
        quadros = a[i + 1].split(",")
        del a[i:i + 2]
    a = [x for x in a if not x.startswith("--")]
    saida = os.path.abspath(a[0] if a else os.path.join(K.AQUI, "..", "png"))
    classes = a[1:] or ["dps", "tank", "gun"]
    gerar(saida, classes, quadros, amostras)


if __name__ == "__main__":
    main()
