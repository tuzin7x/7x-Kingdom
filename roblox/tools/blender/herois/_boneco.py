# 7x Kingdom — monta a estatueta de um comandante a partir do "look" do jogo (Data.luau).
# Estilo: cabeça grande, ombros largos, formas lisas, uniforme com detalhes dourados, pedestal de mármore.
# Materiais (até 8, um por peça no Roblox; o jogo repinta uniforme/chapeu/faixa com a cor do uniforme vestido):
#   pele, cabelo, uniforme, chapeu, faixa (fita do quepe / gravata / fitas das medalhas), ouro, escuro, marmore
import math

from base import mat
from _formas import anel, caixa_lisa, calota, disco, elipsoide, estrela, loft, tubo

PT = 1.0       # topo do pedestal (pés)
ZC = 4.62      # queixo
FAIXA_PADRAO = "#3a3626"


def _interp(tab, z):
    """tab = [(z, a, b, ...)] ordenado por z; interpola os valores."""
    if z <= tab[0][0]:
        return tab[0][1:]
    for (z0, *a), (z1, *b) in zip(tab, tab[1:]):
        if z0 <= z <= z1:
            f = (z - z0) / (z1 - z0)
            return [x + (y - x) * f for x, y in zip(a, b)]
    return tab[-1][1:]


def _frente(tab, x, z, folga=0.0):
    """y da superfície da frente (-Y) de um sólido de anéis, na altura z e posição x."""
    rx, ry, cx, cy = (list(_interp(tab, z)) + [0, 0])[:4]
    k = max(0.0, 1 - ((x - cx) / rx) ** 2)
    return cy - ry * math.sqrt(k) - folga


class Boneco:
    def __init__(self, heroi):
        self.h = heroi
        L = dict(heroi["look"])
        self.L = L
        r = heroi["rarity"]
        self.r = r
        self.terno = bool(L.get("suit"))
        self.arabe = L.get("hat") == "keffiyeh"
        self.chapeu_tipo = L.get("hat", "none")
        papel = heroi.get("role", "")
        self.aponta = "Ataque" in papel or "Emboscada" in papel
        # materiais
        self.m_pele = mat("pele", L.get("skin", "#f0c9a8"), 0.55)
        self.m_cabelo = mat("cabelo", L.get("hair", "#5a4a3a"), 0.7)
        self.m_uni = mat("uniforme", L.get("uniform", "#56603e"), 0.75)
        self.m_chapeu = mat("chapeu", L.get("hatColor", "#444444"), 0.65)
        fx = L.get("tie") if self.terno else L.get("band")
        self.m_faixa = mat("faixa", fx or ("#7a1f1f" if self.terno else FAIXA_PADRAO), 0.6)
        self.m_ouro = mat("ouro", "#e8bd4a", 0.28, 0.9)
        self.m_escuro = mat("escuro", "#2a221d", 0.35)
        self.m_marmore = mat("marmore", "#eee8dc", 0.3)
        # cabeça (anéis: dz a partir do queixo, rx, ry, cx, cy)
        red = 1.1 if L.get("round") else 1.0
        self.cabeca = [
            (-0.04, 0.17 * red, 0.12, 0, -0.16),
            (0.04, 0.30 * red, 0.24, 0, -0.12),
            (0.16, 0.42 * red, 0.38, 0, -0.06),
            (0.34, 0.50 * (1 + (red - 1) * 0.6), 0.49, 0, -0.02),
            (0.55, 0.53, 0.55, 0, 0),
            (0.78, 0.545, 0.565, 0, 0.01),
            (0.98, 0.52, 0.54, 0, 0.02),
            (1.13, 0.43, 0.45, 0, 0.03),
            (1.24, 0.28, 0.30, 0, 0.03),
            (1.30, 0.09, 0.10, 0, 0.03),
        ]
        # tronco (z absoluto, rx, ry, cx, cy)
        if self.terno:
            self.tronco = [(2.40, 0.64, 0.44, 0, 0), (2.80, 0.58, 0.40, 0, 0), (3.10, 0.58, 0.40, 0, -0.01),
                           (3.50, 0.64, 0.43, 0, -0.02), (3.85, 0.71, 0.44, 0, -0.02), (4.10, 0.74, 0.42, 0, -0.01),
                           (4.28, 0.66, 0.37, 0, 0), (4.40, 0.42, 0.29, 0, 0), (4.46, 0.24, 0.2, 0, 0)]
        else:
            self.tronco = [(2.80, 0.55, 0.37, 0, 0), (3.10, 0.57, 0.39, 0, -0.01), (3.50, 0.66, 0.43, 0, -0.02),
                           (3.85, 0.76, 0.45, 0, -0.02), (4.10, 0.80, 0.43, 0, -0.01), (4.28, 0.72, 0.38, 0, 0),
                           (4.40, 0.45, 0.30, 0, 0), (4.46, 0.25, 0.2, 0, 0)]

    # ------------------------------------------------------------ ajudas
    def sup_cab(self, x, dz, folga=0.0):
        tab = [(z, rx, ry, cx, cy) for z, rx, ry, cx, cy in self.cabeca]
        return _frente(tab, x, dz, folga)

    def sup_tronco(self, x, z, folga=0.0):
        return _frente(self.tronco, x, z, folga)

    # ------------------------------------------------------------ partes
    def pedestal(self):
        mm, mo = self.m_marmore, self.m_ouro
        disco("ped_base", (0, 0, 0.14), 1.82, 0.28, mm, 48, bevel=0.06)
        disco("ped_friso", (0, 0, 0.36), 1.68, 0.16, mo, 48, bevel=0.03)
        anel("ped_friso_aro", (0, 0, 0.29), 1.74, 0.045, mo, seg=48, seg2=4)
        anel("ped_friso_aro2", (0, 0, 0.44), 1.69, 0.035, mo, seg=48, seg2=4)
        disco("ped_corpo", (0, 0, 0.64), 1.56, 0.42, mm, 48, bevel=0.03)
        # caneluras douradas em volta do corpo
        for i in range(16):
            a = i / 16 * math.tau
            caixa_lisa("ped_canelura", (math.cos(a) * 1.565, math.sin(a) * 1.565, 0.64), (0.06, 0.06, 0.3), mo, 0.025,
                       rot=(0, 0, a), seg=1)
        disco("ped_topo", (0, 0, 0.92), 1.72, 0.16, mm, 48, bevel=0.05)
        anel("ped_topo_aro", (0, 0, 0.845), 1.72, 0.04, mo, seg=48, seg2=4)
        # placa na frente
        caixa_lisa("ped_placa", (0, -1.6, 0.64), (0.95, 0.08, 0.26), mo, 0.03)
        for sx in (-1, 1):
            elipsoide("ped_louro", (sx * 0.62, -1.6, 0.64), (0.1, 0.05, 0.13), mo, 12, 8)

    def pernas(self):
        mu, me = self.m_uni, self.m_escuro
        z0 = PT
        if self.arabe:
            # túnica longa até o chão
            loft("tunica", [(z0 + 0.04, 0.74, 0.6, 0, 0.02), (z0 + 0.5, 0.7, 0.55, 0, 0.01), (z0 + 1.2, 0.62, 0.47),
                            (z0 + 1.85, 0.56, 0.39)], mu, 28)
            for sx in (-1, 1):
                elipsoide("pe", (sx * 0.28, -0.42, z0 + 0.07), (0.15, 0.22, 0.08), me, 14, 8)
            return
        for sx in (-1, 1):
            fr = -0.06 if sx < 0 else 0.0  # pé direito um pouco à frente
            if self.terno:
                tubo("perna", [((sx * 0.27, 0, z0 + 1.78), 0.26), ((sx * 0.29, fr * 0.5, z0 + 1.0), 0.22),
                               ((sx * 0.3, fr, z0 + 0.28), 0.2)], mu, 18, pontas=(True, False))
                elipsoide("sapato", (sx * 0.31, fr - 0.13, z0 + 0.11), (0.16, 0.3, 0.12), me, 16, 10)
            else:
                # culote (alargado na coxa) e bota de montaria alta
                tubo("perna", [((sx * 0.27, 0, z0 + 1.8), 0.27), ((sx * 0.33, fr * 0.4 - 0.02, z0 + 1.38), 0.31),
                               ((sx * 0.31, fr * 0.7, z0 + 1.02), 0.2)], mu, 18, pontas=(True, False))
                tubo("bota", [((sx * 0.31, fr * 0.7, z0 + 1.05), 0.215), ((sx * 0.32, fr, z0 + 0.6), 0.18),
                              ((sx * 0.33, fr, z0 + 0.22), 0.165)], me, 18, pontas=(False, True))
                anel("bota_borda", (sx * 0.31, fr * 0.7, z0 + 1.03), 0.21, 0.035, me, seg=20, seg2=6)
                elipsoide("pe", (sx * 0.34, fr - 0.15, z0 + 0.12), (0.17, 0.31, 0.13), me, 16, 10)

    def tronco_(self):
        mu, mo, me, mf = self.m_uni, self.m_ouro, self.m_escuro, self.m_faixa
        loft("tronco", self.tronco, mu, 28)
        # ombros arredondados
        for sx in (-1, 1):
            if self.terno:
                elipsoide("ombro", (sx * 0.7, 0.0, 4.08), (0.26, 0.3, 0.24), mu, 18, 12)
            else:
                elipsoide("ombro", (sx * 0.78, 0.0, 4.1), (0.3, 0.32, 0.3), mu, 18, 12)
        # gola alta (colarinho branco no terno)
        loft("gola", [(4.34, 0.33, 0.27), (4.56, 0.31, 0.26)], self.m_marmore if self.terno else mu, 20)
        if self.terno:
            self._terno()
            return
        if self.arabe:
            self._arabe()
            return
        # aba da túnica abaixo do cinto
        loft("aba", [(PT + 1.36, 0.64, 0.47, 0, 0), (PT + 1.62, 0.6, 0.43), (PT + 1.85, 0.56, 0.38)], mu, 28)
        # cinto com fivela dourada
        loft("cinto", [(PT + 1.74, 0.6, 0.415), (PT + 1.95, 0.595, 0.41)], me, 28)
        caixa_lisa("fivela", (0, -0.43, PT + 1.845), (0.24, 0.06, 0.17), mo, 0.03)
        caixa_lisa("fivela_miolo", (0, -0.455, PT + 1.845), (0.12, 0.03, 0.07), me, 0.015)
        # talabarte cruzando o peito (ombro direito -> quadril esquerdo)
        pts = []
        for i in range(7):
            f = i / 6
            x = -0.5 + f * 0.92
            z = 4.22 - f * (4.22 - (PT + 1.86))
            pts.append(((x, self.sup_tronco(x, z, 0.015), z), 0.045))
        tubo("talabarte", pts, me, 8, achatar=0.45)
        # botões dourados da frente
        for z in (3.08, 3.42, 3.76, 4.1):
            elipsoide("botao", (0.04, self.sup_tronco(0.04, z, 0.0), z), (0.05, 0.035, 0.05), mo, 10, 6)
        # bolsos do peito com lapela e botão
        for sx in (-1, 1):
            x = sx * 0.34
            y = self.sup_tronco(x, 3.72, -0.02)
            caixa_lisa("bolso", (x, y, 3.68), (0.32, 0.07, 0.34), mu, 0.03, rot=(0, 0, sx * 0.3))
            caixa_lisa("bolso_aba", (x, y - 0.03, 3.83), (0.34, 0.06, 0.1), mu, 0.025, rot=(0, 0, sx * 0.3))
            elipsoide("bolso_botao", (x, y - 0.07, 3.81), (0.035, 0.02, 0.035), mo, 8, 6)
        # golas coloridas (fita do quepe)
        for sx in (-1, 1):
            caixa_lisa("gola_insignia", (sx * 0.2, -0.24, 4.46), (0.15, 0.06, 0.13), mf, 0.02, rot=(0, 0, -sx * 0.5))
        # dragonas: douradas a partir de épico, de pano com botão dourado nos demais
        for sx in (-1, 1):
            if self.r >= 2:
                caixa_lisa("dragona", (sx * 0.72, 0.0, 4.31), (0.44, 0.28, 0.07), mo, 0.03, rot=(0, -sx * 0.32, 0))
                elipsoide("franja", (sx * 0.95, 0.0, 4.2), (0.12, 0.17, 0.09), mo, 14, 8)
            else:
                caixa_lisa("platina", (sx * 0.7, 0.0, 4.32), (0.4, 0.2, 0.06), mf, 0.025, rot=(0, -sx * 0.32, 0))
                elipsoide("platina_botao", (sx * 0.55, 0.0, 4.39), (0.04, 0.04, 0.03), mo, 8, 6)
        self._medalhas()

    def _medalhas(self):
        mo, mf = self.m_ouro, self.m_faixa
        L, r = self.L, self.r
        # barra de fitas sobre o bolso esquerdo (do personagem = +X)
        if r >= 1 or L.get("medals"):
            linhas = 2 if (L.get("medals") or r >= 2) else 1
            for j in range(linhas):
                for i in range(3):
                    x = 0.22 + i * 0.1 + j * 0.05
                    z = 3.98 + j * 0.07
                    y = self.sup_tronco(x, z, 0.01)
                    caixa_lisa("fita", (x, y, z), (0.09, 0.04, 0.055), mf if (i + j) % 2 == 0 else mo, 0.01, rot=(0, 0, 0.3))
        if L.get("medals"):
            for i in range(3):
                x = 0.2 + i * 0.14
                y = self.sup_tronco(x, 3.55, 0.03)
                caixa_lisa("medalha_fita", (x, y + 0.01, 3.62), (0.08, 0.03, 0.12), mf, 0.01, rot=(0, 0, 0.3))
                disco("medalha", (x, y - 0.01, 3.5), 0.075, 0.03, mo, 14, rot=(math.pi / 2, 0, 0.3), bevel=0.01)
        if r >= 3 and not self.terno and not self.arabe:
            # medalha grande no peito direito
            x = -0.36
            y = self.sup_tronco(x, 3.98, 0.03)
            disco("comenda", (x, y, 3.98), 0.11, 0.03, mo, 16, rot=(math.pi / 2, 0, -0.3), bevel=0.01)
            anel("comenda_aro", (x, y - 0.01, 3.98), 0.11, 0.02, mo, rot=(math.pi / 2, 0, -0.3), seg=18, seg2=5)

    def _terno(self):
        mu, mm, mf, me = self.m_uni, self.m_marmore, self.m_faixa, self.m_escuro
        L = self.L
        # camisa branca em V e lapelas
        elipsoide("camisa", (0, self.sup_tronco(0, 3.95, -0.06), 3.98), (0.22, 0.08, 0.45), mm, 16, 12)
        for sx in (-1, 1):
            x = sx * 0.2
            caixa_lisa("lapela", (x, self.sup_tronco(x, 3.9, 0.02), 3.9), (0.17, 0.06, 0.8), mu, 0.03,
                       rot=(0, sx * 0.42, sx * 0.25))
        # gravata ou gravata-borboleta (charuto = o primeiro-ministro britânico)
        y = self.sup_tronco(0, 4.0, 0.03)
        if L.get("cigar"):
            for sx in (-1, 1):
                elipsoide("borboleta", (sx * 0.1, y - 0.02, 4.3), (0.1, 0.05, 0.065), mf, 12, 8, rot=(0, sx * 0.2, 0))
            elipsoide("borboleta_no", (0, y - 0.04, 4.3), (0.04, 0.04, 0.045), mf, 8, 6)
        else:
            elipsoide("gravata_no", (0, self.sup_tronco(0, 4.3, 0.02), 4.3), (0.06, 0.05, 0.06), mf, 10, 6)
            tubo("gravata", [((0, self.sup_tronco(0, 4.25, 0.02), 4.25), 0.05),
                             ((0, self.sup_tronco(0, 3.85, 0.03), 3.85), 0.075),
                             ((0, self.sup_tronco(0, 3.6, 0.03), 3.6), 0.06)], mf, 10, achatar=0.35)
        # botões e lenço
        for z in (3.1, 3.38):
            elipsoide("botao", (0.05, self.sup_tronco(0.05, z, 0.0), z), (0.045, 0.03, 0.045), me, 10, 6)
        x = 0.42
        caixa_lisa("lenco", (x, self.sup_tronco(x, 3.86, 0.0), 3.86), (0.16, 0.05, 0.08), mm, 0.02, rot=(0, 0.1, 0.35))
        if L.get("medals"):
            for i in range(2):
                x = 0.3 + i * 0.15
                y = self.sup_tronco(x, 3.95, 0.03)
                caixa_lisa("medalha_fita", (x, y + 0.01, 4.02), (0.08, 0.03, 0.1), mf, 0.01, rot=(0, 0, 0.3))
                disco("medalha", (x, y - 0.01, 3.9), 0.07, 0.03, self.m_ouro, 14, rot=(math.pi / 2, 0, 0.3), bevel=0.01)

    def _arabe(self):
        mo, mf = self.m_ouro, self.m_faixa
        # cinto dourado com adaga curva
        loft("cinto", [(PT + 1.76, 0.6, 0.42), (PT + 1.94, 0.595, 0.41)], mo, 28)
        tubo("adaga", [((0.05, -0.47, PT + 1.86), 0.065), ((0.12, -0.5, PT + 1.6), 0.06),
                       ((0.24, -0.49, PT + 1.42), 0.045), ((0.32, -0.46, PT + 1.38), 0.03)], mo, 10)
        elipsoide("adaga_cabo", (0.03, -0.48, PT + 2.02), (0.07, 0.06, 0.1), mo, 10, 8)
        # barra dourada na frente e na bainha da túnica, faixa escura no peito
        pts = [((0.0, self.sup_tronco(0.0, z, 0.0) if z > PT + 1.85 else -0.39 - (PT + 1.85 - z) * 0.11, z), 0.035)
               for z in (4.3, 3.8, 3.3, PT + 1.7, PT + 1.2, PT + 0.6, PT + 0.1)]
        tubo("barra", pts, mo, 8)
        loft("bainha", [(PT + 0.04, 0.755, 0.615, 0, 0.02), (PT + 0.14, 0.75, 0.61, 0, 0.02)], mo, 28)
        pts = []
        for i in range(7):
            f = i / 6
            x = 0.52 - f * 0.95
            zz = 4.2 - f * (4.2 - (PT + 2.0))
            pts.append(((x, self.sup_tronco(x, zz, 0.02), zz), 0.06))
        tubo("faixa_peito", pts, mf, 8, achatar=0.4)

    def bracos(self):
        mu, mp, mo, mm = self.m_uni, self.m_pele, self.m_ouro, self.m_marmore
        mang = 0.24 if self.arabe else 0.17  # punho largo na túnica
        # esquerdo (+X): mão no cinto
        S, E, W = (0.8, 0.02, 4.1), (1.22, 0.14, 3.42), (0.8, -0.02, PT + 2.0)
        tubo("braco", [(S, 0.21), (E, 0.18), (W, mang)], mu, 16, pontas=(True, False))
        self._punho(E, W, mang)
        elipsoide("mao", (0.71, -0.05, PT + 1.93), (0.13, 0.16, 0.17), mp, 14, 10, rot=(0, 0.5, 0))
        # direito (-X)
        if self.aponta:
            S, E, W = (-0.8, 0.02, 4.1), (-1.12, -0.38, 4.0), (-1.3, -0.95, 4.36)
            tubo("braco", [(S, 0.21), (E, 0.18), (W, mang)], mu, 16, pontas=(True, False))
            self._punho(E, W, mang)
            elipsoide("mao", (-1.36, -1.1, 4.44), (0.13, 0.15, 0.13), mp, 14, 10)
            tubo("dedo", [((-1.38, -1.15, 4.5), 0.05), ((-1.45, -1.38, 4.6), 0.042)], mp, 8)
            tubo("polegar", [((-1.28, -1.12, 4.5), 0.045), ((-1.3, -1.22, 4.56), 0.04)], mp, 8)
        else:
            S, E, W = (-0.8, 0.02, 4.1), (-1.06, 0.06, 3.36), (-0.97, -0.12, PT + 1.74)
            tubo("braco", [(S, 0.21), (E, 0.18), (W, mang)], mu, 16, pontas=(True, False))
            self._punho(E, W, mang)
            elipsoide("mao", (-0.95, -0.17, PT + 1.63), (0.14, 0.15, 0.15), mp, 14, 10)
            # mapa enrolado (ou documento) na mão
            a, b = (-0.92, -0.72, PT + 1.42), (-0.99, 0.28, PT + 1.78)
            tubo("mapa", [(a, 0.085), (b, 0.085)], mm, 14, pontas=(False, False))
            for p in (a, b):
                elipsoide("mapa_ponta", p, (0.09, 0.03, 0.09), mo, 12, 6, rot=(0.35, 0, 0))

    def _punho(self, E, W, raio):
        # punho com galão dourado a partir de épico
        m = self.m_ouro if self.r >= 2 and not self.terno and not self.arabe else self.m_uni
        d = [W[i] - E[i] for i in range(3)]
        n = math.sqrt(sum(c * c for c in d))
        d = [c / n for c in d]
        a = tuple(W[i] - d[i] * 0.14 for i in range(3))
        tubo("punho", [(a, raio + 0.025), (W, raio + 0.03)], m, 16, pontas=(False, False))

    def cabeca_(self):
        L = self.L
        mp, mc, me, mm = self.m_pele, self.m_cabelo, self.m_escuro, self.m_marmore
        z = ZC
        tubo("pescoco", [((0, 0.02, 4.3), 0.22), ((0, 0.02, z + 0.25), 0.21)], mp, 14, pontas=(False, False))
        loft("cabeca", [(z + dz, rx, ry, cx, cy) for dz, rx, ry, cx, cy in self.cabeca], mp, 28, subdiv=1)
        # orelhas e nariz
        for sx in (-1, 1):
            elipsoide("orelha", (sx * 0.545, 0.06, z + 0.6), (0.07, 0.12, 0.16), mp, 12, 8)
        elipsoide("nariz", (0, self.sup_cab(0, 0.47, -0.05), z + 0.47), (0.1, 0.1, 0.13), mp, 14, 10)
        # olhos de adulto: branco, íris escura com brilho e pálpebra de cima (olhar decidido); arcada e maçãs do rosto
        for sx in (-1, 1):
            x = sx * 0.2
            y = self.sup_cab(x, 0.63, -0.03)
            elipsoide("olho", (x, y, z + 0.63), (0.1, 0.045, 0.062), mm, 14, 8)
            elipsoide("olho", (x + sx * 0.005, y - 0.035, z + 0.628), (0.045, 0.02, 0.05), me, 12, 8)
            elipsoide("olho_brilho", (x - 0.015, y - 0.052, z + 0.645), (0.014, 0.008, 0.014), mm, 8, 6)
            elipsoide("olho", (x, y - 0.012, z + 0.672), (0.112, 0.05, 0.04), mp, 14, 8)
            elipsoide("olho", (x, self.sup_cab(x, 0.735, 0.012), z + 0.735), (0.15, 0.035, 0.04), mp, 14, 8)
            pts = []
            for k, (xx, dz) in enumerate(((0.07, 0.765), (0.2, 0.795), (0.33, 0.775))):
                pts.append(((sx * xx, self.sup_cab(sx * xx, dz, 0.02), z + dz), 0.04))
            tubo("sobrancelha", pts, mc, 8, achatar=0.55)
        # ponte do nariz e queixo
        tubo("nariz", [((0, self.sup_cab(0, 0.66, 0.0), z + 0.66), 0.05), ((0, self.sup_cab(0, 0.48, -0.08), z + 0.48), 0.065)], mp, 10)
        elipsoide("nariz", (0, self.sup_cab(0, 0.06, -0.01), z + 0.06), (0.13, 0.08, 0.09), mp, 12, 8)
        # boca firme
        bz = 0.24
        tubo("boca", [((-0.12, self.sup_cab(-0.12, bz + 0.015, 0.0), z + bz + 0.015), 0.018),
                      ((0.0, self.sup_cab(0.0, bz, 0.004), z + bz), 0.02),
                      ((0.12, self.sup_cab(0.12, bz + 0.015, 0.0), z + bz + 0.015), 0.018)], me, 8)
        # bigode
        must = L.get("must")
        if must:
            mz = 0.35
            if must == "small":
                elipsoide("bigode", (0, self.sup_cab(0, mz, -0.03), z + mz), (0.13, 0.06, 0.055), mc, 12, 8)
            else:
                big = must == "big"
                w, rr = (0.17, 0.095) if big else (0.12, 0.072)
                for sx in (-1, 1):
                    x = sx * w * 0.85
                    elipsoide("bigode", (x, self.sup_cab(x, mz - 0.02, -0.04), z + mz - 0.03),
                              (w, rr, rr * 0.9), mc, 14, 10, rot=(0, sx * (0.35 if big else 0.22), 0))
        self._oculos()
        self._fumo()
        self._cabelo()
        self._chapeu()

    def _oculos(self):
        L, z = self.L, ZC
        if not (L.get("glasses") or L.get("shades")):
            return
        me, mo = self.m_escuro, self.m_ouro
        aro = mo if L.get("shades") else me
        for sx in (-1, 1):
            x = sx * 0.2
            y = self.sup_cab(x, 0.63, 0.06)
            if L.get("shades"):
                elipsoide("lente", (x, y + 0.02, z + 0.61), (0.15, 0.04, 0.12), me, 14, 8)
            anel("aro", (x, y, z + 0.62), 0.14, 0.02, aro, rot=(math.pi / 2, 0, -sx * 0.15), seg=20, seg2=5,
                 escala=(1, 0.85 if L.get("shades") else 1, 1))
            tubo("haste", [((sx * 0.34, self.sup_cab(sx * 0.34, 0.65, 0.02), z + 0.65), 0.018),
                           ((sx * 0.55, 0.0, z + 0.66), 0.018)], aro, 6)
        tubo("ponte", [((-0.07, self.sup_cab(-0.07, 0.66, 0.07), z + 0.66), 0.018),
                       ((0.07, self.sup_cab(0.07, 0.66, 0.07), z + 0.66), 0.018)], aro, 6)

    def _fumo(self):
        L, z = self.L, ZC
        me, mm = self.m_escuro, self.m_marmore
        y0 = self.sup_cab(0.1, 0.24, 0.0)
        if L.get("cigar"):
            # charuto de lado, para aparecer de frente e no retrato
            a, b = (0.1, y0 + 0.03, z + 0.25), (0.46, y0 - 0.2, z + 0.2)
            tubo("charuto", [(a, 0.055), (b, 0.062)], me, 12, pontas=(True, False))
            tubo("cinza", [(b, 0.062), ((0.5, y0 - 0.225, z + 0.195), 0.06)], mm, 12, pontas=(False, True))
        elif L.get("pipe"):
            # cachimbo de sabugo saindo pelo canto da boca
            tubo("cachimbo", [((0.1, y0 + 0.02, z + 0.24), 0.03), ((0.3, y0 - 0.12, z + 0.12), 0.03),
                              ((0.42, y0 - 0.18, z + 0.1), 0.03)], me, 8)
            disco("fornilho", (0.46, y0 - 0.2, z + 0.2), 0.09, 0.26, mm, 14, bevel=0.02)
        elif L.get("holder"):
            # piteira longa apontando para cima, de lado
            a, b = (0.1, y0 + 0.02, z + 0.24), (0.5, y0 - 0.2, z + 0.5)
            tubo("piteira", [(a, 0.024), (b, 0.026)], me, 8)
            tubo("cigarro", [(b, 0.036), ((0.6, y0 - 0.25, z + 0.57), 0.036)], mm, 8)

    def _cabelo(self):
        L, z = self.L, ZC
        mc = self.m_cabelo
        hat = self.chapeu_tipo
        if self.arabe:
            return
        if L.get("bald"):
            for sx in (-1, 1):
                elipsoide("tufo", (sx * 0.5, 0.12, z + 0.72), (0.1, 0.24, 0.15), mc, 12, 8)
            calota("nuca", (0, 0.04, z + 0.66), (0.58, 0.6, 0.5), mc, [((0, 1, 0), 0.45), ((0, 0, -1), -0.25)], 24, 14)
            return
        if hat == "none":
            vol = 1.06 if L.get("volume") else 1.0
            calota("cabelo", (0, 0.02, z + 0.72), (0.6 * vol, 0.62 * vol, 0.66 * vol), mc,
                   [((0, 0.35, 0.94), 0.08)], 28, 18)
            if L.get("volume"):
                elipsoide("topete", (-0.08, -0.22, z + 1.26), (0.4, 0.32, 0.2), mc, 16, 10, rot=(0.3, 0, -0.15))
            else:
                elipsoide("topete", (-0.12, -0.2, z + 1.2), (0.34, 0.28, 0.14), mc, 16, 10, rot=(0.35, 0, -0.2))
            return
        # com chapéu: costeletas e nuca aparecendo
        for sx in (-1, 1):
            elipsoide("costeleta", (sx * 0.52, 0.08, z + 0.78), (0.08, 0.2, 0.15), mc, 12, 8)
        elipsoide("nuca", (0, 0.36, z + 0.78), (0.46, 0.22, 0.2), mc, 16, 10)

    def _chapeu(self):
        L, z = self.L, ZC
        mh, mf, mo, me, mm = self.m_chapeu, self.m_faixa, self.m_ouro, self.m_escuro, self.m_marmore
        hat = self.chapeu_tipo
        if hat == "peaked":
            zb = z + 0.98
            loft("quepe_fita", [(zb, 0.57, 0.59, 0, 0.02), (zb + 0.2, 0.585, 0.605, 0, 0.02)], mf, 28)
            loft("quepe", [(zb + 0.18, 0.58, 0.6, 0, 0.02), (zb + 0.34, 0.72, 0.75, 0, 0.04), (zb + 0.46, 0.8, 0.82, 0, 0.06),
                           (zb + 0.52, 0.74, 0.76, 0, 0.06), (zb + 0.55, 0.4, 0.42, 0, 0.06)], mh, 28)
            calota("pala", (0, -0.36, zb + 0.03), (0.56, 0.44, 0.07), me, [((0, -1, 0), 0.25)], 28, 10, rot=(-0.3, 0, 0))
            elipsoide("emblema", (0, -0.66, zb + 0.32), (0.1, 0.04, 0.09), mo, 12, 8, rot=(-0.4, 0, 0))
            anel("emblema_aro", (0, -0.665, zb + 0.32), 0.13, 0.022, mo, rot=(math.pi / 2 - 0.4, 0, 0), seg=18, seg2=5)
            pts = [((x, _frente([(0, 0.6, 0.625, 0, 0.02), (1, 0.6, 0.625, 0, 0.02)], x, 0.5), zb + 0.05), 0.025)
                   for x in (-0.48, -0.25, 0, 0.25, 0.48)]
            tubo("quepe_cordao", pts, mo, 8)
        elif hat == "kepi":
            zb = z + 0.95
            loft("quepi", [(zb, 0.57, 0.59, 0, 0.02), (zb + 0.56, 0.5, 0.52, 0, 0.1), (zb + 0.6, 0.44, 0.46, 0, 0.1),
                           (zb + 0.62, 0.2, 0.2, 0, 0.1)], mh, 28)
            loft("quepi_galao", [(zb - 0.01, 0.58, 0.6, 0, 0.02), (zb + 0.12, 0.575, 0.595, 0, 0.03)], mo, 28)
            loft("quepi_galao2", [(zb + 0.2, 0.56, 0.585, 0, 0.04), (zb + 0.25, 0.555, 0.58, 0, 0.045)], mo, 28)
            calota("pala", (0, -0.34, zb + 0.01), (0.5, 0.4, 0.06), me, [((0, -1, 0), 0.3)], 28, 10, rot=(-0.45, 0, 0))
            elipsoide("quepi_botao", (0, 0.1, zb + 0.63), (0.07, 0.07, 0.04), mo, 10, 6)
        elif hat == "beret":
            # boina de feltro: aro justo na testa e a copa macia caída para o lado direito (+X), cobrindo a orelha
            loft("boina", [(z + 0.93, 0.555, 0.575, 0, 0.02), (z + 1.02, 0.6, 0.62, 0.03, 0.02),
                           (z + 1.12, 0.67, 0.67, 0.09, 0.02), (z + 1.21, 0.68, 0.66, 0.13, 0.02),
                           (z + 1.29, 0.58, 0.58, 0.15, 0.02), (z + 1.34, 0.38, 0.4, 0.14, 0.02),
                           (z + 1.36, 0.12, 0.13, 0.13, 0.02)], mh, 32, tampa=(False, True))
            elipsoide("boina_caida", (0.52, 0.02, z + 1.1), (0.28, 0.48, 0.18), mh, 18, 10, rot=(0, 0.75, 0))
            loft("boina_aro", [(z + 0.92, 0.565, 0.585, 0, 0.02), (z + 1.0, 0.575, 0.595, 0, 0.02)], me, 32)
            elipsoide("boina_bico", (0.13, 0.02, z + 1.38), (0.05, 0.05, 0.05), mh, 8, 6)
            # distintivo no lado esquerdo da frente, sobre o aro
            elipsoide("boina_insignia", (-0.3, -0.53, z + 1.1), (0.1, 0.04, 0.12), mo, 12, 8, rot=(-0.25, 0, 0.5))
            elipsoide("boina_insignia2", (-0.3, -0.57, z + 1.1), (0.055, 0.03, 0.065), mm, 10, 8, rot=(-0.25, 0, 0.5))
        elif hat == "helmet":
            calota("capacete", (0, 0.03, z + 0.93), (0.67, 0.71, 0.62), mh, [((0, 0, 1), -0.02)], 28, 16)
            anel("capacete_aba", (0, 0.03, z + 0.94), 0.7, 0.065, mh, seg=32, seg2=8, escala=(1, 1.06, 0.55))
            tubo("jugular", [((-0.55, 0.05, z + 0.9), 0.02), ((-0.4, -0.1, z + 0.1), 0.02), ((0, -0.12, z - 0.05), 0.02),
                             ((0.4, -0.1, z + 0.1), 0.02), ((0.55, 0.05, z + 0.9), 0.02)], me, 6)
            # estrelas de patente na frente
            n = 3 if self.r >= 1 else 2
            for i in range(n):
                x = (i - (n - 1) / 2) * 0.17
                y = _frente([(0, 0.67, 0.71, 0, 0.03), (1, 0.67, 0.71, 0, 0.03)], x, 0.5) * 0.9
                estrela("estrela", (x, y - 0.02, z + 1.25), 0.07, 0.03, mm, rot=(math.pi / 2 - 0.5, 0, 0))
        elif hat == "garrison":
            calota("bibico", (0.1, 0.0, z + 1.14), (0.46, 0.72, 0.32), mh, [((0, 0, 1), -0.35)], 28, 16, rot=(0, -0.2, 0))
            tubo("bibico_vivo", [((0.12, -0.7, z + 1.16), 0.028), ((0.16, -0.3, z + 1.42), 0.028), ((0.17, 0.3, z + 1.42), 0.028),
                                 ((0.12, 0.7, z + 1.16), 0.028)], mo, 6)
            elipsoide("bibico_insignia", (-0.12, -0.6, z + 1.12), (0.06, 0.03, 0.07), mo, 10, 6, rot=(-0.3, 0, 0))
        elif hat == "bowler":
            calota("cartola", (0, 0.02, z + 1.04), (0.6, 0.64, 0.58), mh, [((0, 0, 1), 0.0)], 28, 16)
            loft("cartola_fita", [(z + 1.04, 0.61, 0.65, 0, 0.02), (z + 1.16, 0.6, 0.64, 0, 0.02)], me, 28)
            disco("cartola_aba", (0, 0.02, z + 1.04), 0.82, 0.05, mh, 32, bevel=0.02)
            anel("cartola_borda", (0, 0.02, z + 1.06), 0.82, 0.045, mh, seg=36, seg2=6, escala=(1, 1.04, 1))
        elif hat == "kalpak":
            loft("kalpak", [(z + 0.94, 0.58, 0.6, 0, 0.02), (z + 1.25, 0.64, 0.66, 0, 0.02), (z + 1.55, 0.62, 0.64, 0, 0.02),
                            (z + 1.63, 0.48, 0.5, 0, 0.02), (z + 1.66, 0.2, 0.2, 0, 0.02)], mh, 36, onda=0.035, ondas=14)
        elif hat == "pith":
            calota("capacete_colonial", (0, 0.02, z + 0.98), (0.64, 0.7, 0.66), mh, [((0, 0, 1), 0.0)], 28, 16)
            disco("colonial_aba", (0, 0.02, z + 0.92), 1.02, 0.12, mh, 32, bevel=0.02, raio2=0.64)
            loft("colonial_fita", [(z + 0.98, 0.65, 0.71, 0, 0.02), (z + 1.1, 0.64, 0.7, 0, 0.02)], mf, 28)
            elipsoide("colonial_botao", (0, 0.02, z + 1.64), (0.08, 0.08, 0.05), mh, 10, 6)
        elif hat == "keffiyeh":
            calota("kufiya", (0, 0.04, z + 0.72), (0.67, 0.7, 0.68), mh, [((0, 0, 1), 0.2)], 28, 18)
            for sx in (-1, 1):
                caixa_lisa("kufiya_lado", (sx * 0.6, 0.08, z + 0.42), (0.14, 0.7, 1.15), mh, 0.06, rot=(0, -sx * 0.12, 0))
            caixa_lisa("kufiya_costas", (0, 0.48, z + 0.38), (1.2, 0.16, 1.25), mh, 0.07, rot=(0.12, 0, 0))
            for k in range(2):
                anel("agal", (0, 0.04, z + 1.0 + k * 0.09), 0.655, 0.045, mf, seg=32, seg2=6, escala=(1, 1.05, 1))

    def montar(self, pedestal=True):
        if pedestal:
            self.pedestal()
        self.pernas()
        self.tronco_()
        self.bracos()
        self.cabeca_()
