# 7x Kingdom — ícones do Arsenal (equipamentos dos comandantes), desenhados em vetor com o Pillow.
# Gera em tools/arte/png (o mesmo lugar da arte da interface: a versão web copia sozinha e o
# tools/enviar_modelos.py --arte envia ao Roblox e grava os IDs em src/shared/ImageIds.luau):
#   arsenal_slot_<slot>      8 casas de equipamento (weapon, head, body, feet, offhand, accessory, accessory2, accessory3)
#   arsenal_raridade_<r>     5 molduras de raridade (comum, incomum, raro, epico, lendario), miolo transparente
#   arsenal_joia_<stat>      6 joias/insígnias (atk, def, hp, speed, gather, hunt)
#   arsenal_mat_<material>   6 materiais da forja (aco, couro, lona, latao, circuito, polvora)
#   arsenal_forja            ícone do prédio/aba do Arsenal (bigorna e martelo)
# Estilo: 128×128, fundo transparente, formas lisas com degradê de cima para baixo, brilho na borda de cima,
# sombra na de baixo, traço escuro e fio dourado por fora (legível no painel azul-petróleo).
# Uso:  python3 tools/arte/arsenal_icones.py [pasta_saida] [--folha arquivo.png]
import math
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "png")
LADO = 128
SS = 4  # desenha 4× maior e reduz (bordas lisas)
N = LADO * SS

OURO = "#e9b949"
TRACO = "#1d1712"


def hexrgb(c):
    c = c.lstrip("#")
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, f):
    a, b = hexrgb(a), hexrgb(b)
    return "#%02x%02x%02x" % tuple(int(round(a[i] + (b[i] - a[i]) * f)) for i in range(3))


def lighten(c, f):
    return mix(c, "#ffffff", f)


def darken(c, f):
    return mix(c, "#000000", f)


def P(x, y):
    """coordenada em 'unidades' 0..128 → pixel da tela grande"""
    return (x * SS, y * SS)


def pts(lista):
    return [P(x, y) for x, y in lista]


def nova_mascara():
    return Image.new("L", (N, N), 0)


def mascara(desenho):
    m = nova_mascara()
    desenho(ImageDraw.Draw(m))
    return m


def degrade(m, cima, baixo, radial=False, centro=(0.35, 0.3)):
    """camada RGBA com degradê (vertical ou radial) recortada pela máscara"""
    caixa = m.getbbox()
    if not caixa:
        return Image.new("RGBA", (N, N), (0, 0, 0, 0))
    x0, y0, x1, y1 = caixa
    a, b = np.array(hexrgb(cima), float), np.array(hexrgb(baixo), float)
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    if radial:
        cx, cy = x0 + (x1 - x0) * centro[0], y0 + (y1 - y0) * centro[1]
        r = max(x1 - x0, y1 - y0) * 0.85
        f = np.clip(np.hypot(xx - cx, yy - cy) / r, 0, 1)
    else:
        f = np.clip((yy - y0) / max(1, y1 - y0), 0, 1)
    rgb = a[None, None, :] * (1 - f[..., None]) + b[None, None, :] * f[..., None]
    out = np.dstack([rgb, np.array(m, float)]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def chapado(m, cor, alfa=255):
    lay = Image.new("RGBA", (N, N), hexrgb(cor) + (0,))
    lay.putalpha(m.point(lambda v: v * alfa // 255))
    return lay


def borda(m, dx, dy, larg=1.0):
    """faixa da máscara na borda virada para (−dx, −dy): o que some ao deslocar a máscara por (dx, dy)"""
    s = ImageChops.offset(m, int(dx * SS * larg), int(dy * SS * larg))
    return ImageChops.subtract(m, s).filter(ImageFilter.GaussianBlur(SS * 0.6))


class Icone:
    def __init__(self):
        self.img = Image.new("RGBA", (N, N), (0, 0, 0, 0))

    def forma(self, m, cima, baixo=None, radial=False, brilho=0.45, sombra=0.35, luz=(2.2, 2.2), centro=(0.35, 0.3)):
        """pinta uma peça: degradê, brilho em cima/esquerda e sombra embaixo/direita"""
        baixo = baixo or darken(cima, 0.35)
        self.img.alpha_composite(degrade(m, cima, baixo, radial, centro))
        if brilho:
            self.img.alpha_composite(chapado(borda(m, luz[0], luz[1]), lighten(cima, 0.6), int(255 * brilho)))
        if sombra:
            self.img.alpha_composite(chapado(borda(m, -luz[0], -luz[1]), darken(baixo, 0.45), int(255 * sombra)))
        return m

    def tinta(self, m, cor, alfa=255):
        self.img.alpha_composite(chapado(m, cor, alfa))

    def linha(self, lista, cor, larg, alfa=255):
        m = mascara(lambda d: d.line(pts(lista), fill=255, width=int(larg * SS), joint="curve"))
        self.tinta(m, cor, alfa)

    def final(self, traco=2.2, ouro=1.6, sombra=True):
        """traço escuro e fio dourado em volta de tudo, sombra suave embaixo, reduz para 128×128"""
        a = self.img.getchannel("A").point(lambda v: 255 if v > 90 else 0)
        d1 = dilata(a, traco)
        d2 = dilata(a, traco + ouro)
        base = Image.new("RGBA", (N, N), (0, 0, 0, 0))
        if sombra:
            sm = ImageChops.offset(d2, 0, int(2.5 * SS)).filter(ImageFilter.GaussianBlur(SS * 2.2))
            base.alpha_composite(chapado(sm, "#000000", 110))
        base.alpha_composite(degrade(d2, "#ffe7a1", "#b07d1e"))
        base.alpha_composite(chapado(d1, TRACO))
        base.alpha_composite(self.img)
        return base.resize((LADO, LADO), Image.LANCZOS)


def dilata(m, raio):
    """dilatação redonda (raio em unidades) por desfoque + limiar: borda lisa"""
    r = raio * SS
    b = m.filter(ImageFilter.GaussianBlur(r * 0.5))
    # limiar baixo = cresce ~raio; mantém o antisserrilhado
    arr = np.array(b, float)
    arr = np.clip((arr - 8) * 6, 0, 255)
    out = Image.fromarray(arr.astype(np.uint8), "L")
    return ImageChops.lighter(out, m)


def gira(m, graus, centro=(64, 64)):
    return m.rotate(graus, resample=Image.BICUBIC, center=P(*centro))


def ret(x0, y0, x1, y1, r=0):
    def f(d):
        if r:
            d.rounded_rectangle([P(x0, y0), P(x1, y1)], radius=r * SS, fill=255)
        else:
            d.rectangle([P(x0, y0), P(x1, y1)], fill=255)
    return mascara(f)


def elipse(x0, y0, x1, y1):
    return mascara(lambda d: d.ellipse([P(x0, y0), P(x1, y1)], fill=255))


def poli(lista):
    return mascara(lambda d: d.polygon(pts(lista), fill=255))


def uniao(*ms):
    out = ms[0]
    for m in ms[1:]:
        out = ImageChops.lighter(out, m)
    return out


def menos(a, b):
    return ImageChops.subtract(a, b)


def inter(a, b):
    return ImageChops.multiply(a, b)


# ============================== casas de equipamento ==============================

def slot_weapon():
    """fuzil de ferrolho na diagonal: coronha de madeira, cano de aço, ferrolho e bandoleira"""
    ic = Icone()
    ang = 40
    coronha = gira(poli([(2, 62), (10, 52), (46, 56), (56, 58), (56, 74), (36, 76), (14, 84), (4, 84)]), ang)
    guarda = gira(ret(52, 58, 100, 70, 3), ang)
    cano = gira(ret(56, 59.5, 126, 65.5, 2), ang)
    caixa = gira(ret(46, 53, 72, 67, 2), ang)
    ferrolho = gira(uniao(ret(60, 46, 64, 54), elipse(57, 41, 67, 50)), ang)
    gatilho = gira(mascara(lambda d: d.arc([P(48, 62), P(62, 80)], 0, 180, fill=255, width=int(3 * SS))), ang)
    alca = gira(mascara(lambda d: d.arc([P(22, 52), P(96, 100)], 15, 165, fill=255, width=int(3.4 * SS))), ang)
    ic.tinta(alca, "#6b4a2a")
    ic.forma(cano, "#a9b4c0", "#4d5661")
    ic.forma(coronha, "#d0904f", "#7a4a22")
    ic.forma(guarda, "#c08142", "#6e4220")
    ic.forma(caixa, "#7c8794", "#3e4650")
    ic.forma(ferrolho, "#d3dbe3", "#5f6873")
    ic.tinta(gatilho, "#3a3f46")
    # faixas de metal da coronha e da guarda, massa de mira na ponta
    for x in (26, 92):
        ic.tinta(gira(ret(x, 54, x + 4, 76), ang), "#3d4148", 230)
    ic.forma(gira(ret(118, 55, 122, 60), ang), "#7c8794", "#3e4650", brilho=0, sombra=0)
    return ic.final()


def slot_head():
    """capacete de aço: calota com aba, faixa de lona e jugular"""
    ic = Icone()
    calota = menos(elipse(20, 24, 108, 108), ret(0, 80, 128, 128))
    aba = elipse(10, 72, 118, 92)
    jug = mascara(lambda d: d.arc([P(34, 66), P(94, 112)], 20, 160, fill=255, width=int(3 * SS)))
    ic.tinta(jug, "#5a3e24")
    ic.forma(aba, "#7f9152", "#3f4a26")
    ic.forma(calota, "#93a660", "#4a5a2c", radial=True, centro=(0.35, 0.25))
    faixa = inter(calota, ret(0, 62, 128, 72))
    ic.tinta(faixa, "#5d6b39", 230)
    # brilho da calota e emblema dourado
    ic.tinta(elipse(38, 34, 58, 46), "#ffffff", 70)
    est = estrela(64, 50, 9, 4)
    ic.forma(est, "#ffe08a", "#c48f1e", brilho=0.3, sombra=0.2, luz=(1, 1))
    return ic.final()


def estrela(cx, cy, r, ri, n=5, giro=-90):
    lista = []
    for i in range(n * 2):
        rr = r if i % 2 == 0 else ri
        a = math.radians(giro + i * 180 / n)
        lista.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    return poli(lista)


def slot_body():
    """túnica de campanha: gola, bolsos, botões dourados e cinto"""
    ic = Icone()
    corpo = poli([(40, 18), (52, 14), (64, 22), (76, 14), (88, 18), (110, 34), (116, 70), (100, 74), (96, 56),
                  (96, 112), (32, 112), (32, 56), (28, 74), (12, 70), (18, 34)])
    ic.forma(corpo, "#8c9a5a", "#4c5730")
    gola = uniao(poli([(52, 14), (64, 22), (58, 36), (46, 22)]), poli([(76, 14), (64, 22), (70, 36), (82, 22)]))
    ic.forma(gola, "#a5b36d", "#5c6a37", brilho=0.3)
    ic.tinta(ret(63, 24, 65, 112), "#3f4826", 200)
    for x0 in (38, 70):
        bolso = ret(x0, 44, x0 + 20, 62, 2)
        ic.forma(bolso, "#7e8c4f", "#56623a", brilho=0.25, sombra=0.3)
        ic.tinta(ret(x0, 44, x0 + 20, 48, 1), "#5d6b39", 230)
    cinto = ret(32, 84, 96, 94, 1)
    ic.forma(cinto, "#7a5230", "#4a301a", brilho=0.3)
    fivela = ret(57, 82, 71, 96, 2)
    ic.forma(fivela, "#ffe08a", "#b98418", brilho=0.4, sombra=0.3, luz=(1, 1))
    ic.tinta(ret(61, 86, 67, 92), "#7a5230")
    for y in (30, 42, 56, 70):
        ic.forma(elipse(60.5, y, 67.5, y + 7), "#ffe08a", "#b98418", brilho=0.3, sombra=0.2, luz=(1, 1))
    return ic.final()


def slot_feet():
    """coturno de couro: cano com cadarço, sola grossa e biqueira"""
    ic = Icone()
    bota = poli([(34, 12), (70, 12), (72, 64), (104, 76), (114, 88), (114, 98), (22, 98), (24, 70), (30, 60)])
    bota = uniao(bota, elipse(84, 70, 116, 100))
    sola = uniao(ret(18, 96, 118, 110, 4))
    ic.forma(sola, "#3a3330", "#191513", brilho=0.25)
    ic.forma(bota, "#8a5a32", "#4a2c16")
    ic.tinta(ret(30, 12, 74, 20, 2), "#6a4226", 230)  # bainha do cano
    ic.tinta(inter(bota, ret(0, 84, 128, 90)), "#5c3a1f", 220)  # vira
    for i, y in enumerate(range(26, 64, 8)):
        ic.linha([(48, y), (64, y + 5)], "#e6d3a3", 2.2)
        ic.linha([(64, y), (48, y + 5)], "#e6d3a3", 2.2)
        ic.tinta(elipse(44, y - 1, 48, y + 3), "#d8c07a")
        ic.tinta(elipse(64, y - 1, 68, y + 3), "#d8c07a")
    ic.tinta(elipse(92, 76, 108, 86), "#ffffff", 55)
    for x in range(26, 116, 9):
        ic.tinta(ret(x, 105, x + 4, 110), "#0f0c0b", 200)
    return ic.final()


def slot_offhand():
    """binóculo de campanha: dois tubos, oculares, ponte e lentes azuis"""
    ic = Icone()
    for x0 in (14, 68):
        tubo = ret(x0, 40, x0 + 46, 104, 10)
        ic.forma(tubo, "#4a4f57", "#1f2328")
        ic.tinta(inter(tubo, ret(0, 58, 128, 86)), "#6b5132", 255)  # capa de couro
        ic.tinta(inter(tubo, ret(0, 60, 128, 62)), "#8a6a42", 200)
        ocular = ret(x0 + 8, 20, x0 + 38, 44, 6)
        ic.forma(ocular, "#5c626b", "#2a2e33")
        lente = elipse(x0 + 8, 86, x0 + 38, 106)
        ic.forma(lente, "#7fd3ff", "#1f5f9a", radial=True, centro=(0.3, 0.3), brilho=0.6, sombra=0.2)
        ic.tinta(elipse(x0 + 13, 89, x0 + 21, 95), "#ffffff", 190)
        ic.tinta(ret(x0 + 6, 82, x0 + 40, 85, 1), "#c9a24a", 230)  # aro dourado
    ponte = ret(56, 46, 72, 60, 3)
    ic.forma(ponte, "#6b717a", "#30353b")
    ic.forma(elipse(58, 24, 70, 36), "#c9a24a", "#7d5f1f", brilho=0.3, luz=(1, 1))  # foco
    return ic.final()


def medalha_fita(ic, cores):
    fita = poli([(40, 10), (88, 10), (80, 58), (64, 70), (48, 58)])
    ic.forma(fita, cores[0], darken(cores[0], 0.3), brilho=0.25)
    for i, c in enumerate(cores[1:]):
        ic.tinta(inter(fita, ret(52 + i * 12, 0, 58 + i * 12, 128)), c, 255)
    ic.tinta(inter(fita, ret(0, 10, 128, 14)), "#000000", 60)


def slot_accessory():
    """medalha: fita listrada e estrela dourada sobre disco"""
    ic = Icone()
    medalha_fita(ic, ["#c8322b", "#f2efe6", "#2f5d9a"])
    ic.forma(ret(52, 58, 76, 66, 2), "#ffe08a", "#b98418", luz=(1, 1))
    disco = elipse(32, 60, 96, 124)
    ic.forma(disco, "#ffe08a", "#b2780f", radial=True, centro=(0.35, 0.3))
    ic.tinta(menos(elipse(37, 65, 91, 119), elipse(40, 68, 88, 116)), "#9a6a12", 220)
    ic.forma(estrela(64, 92, 22, 9), "#fff3c4", "#d39a22", brilho=0.5, sombra=0.4, luz=(1.2, 1.2))
    return ic.final()


def slot_accessory2():
    """bússola de latão: caixa redonda, alça, mostrador creme e agulha vermelha e branca"""
    ic = Icone()
    alca = menos(elipse(50, 4, 78, 30), elipse(56, 10, 72, 24))
    ic.forma(alca, "#ffe08a", "#a8740f", luz=(1, 1))
    caixa = elipse(14, 20, 114, 120)
    ic.forma(caixa, "#f0c860", "#8a5c0c", radial=True)
    face = elipse(24, 30, 104, 110)
    ic.forma(face, "#fbf3dc", "#d9c9a0", brilho=0.1, sombra=0.5, luz=(-2, -2))
    for i in range(16):
        a = math.radians(i * 22.5)
        r0 = 30 if i % 4 == 0 else 34
        ic.linha([(64 + math.cos(a) * r0, 70 + math.sin(a) * r0), (64 + math.cos(a) * 38, 70 + math.sin(a) * 38)],
                 "#5a4a32", 2.4 if i % 4 == 0 else 1.4)
    ag = 35
    norte = gira(poli([(64, 38), (71, 70), (57, 70)]), ag, (64, 70))
    sul = gira(poli([(64, 102), (71, 70), (57, 70)]), ag, (64, 70))
    ic.forma(sul, "#f4f1ea", "#a9a59b", brilho=0.2, luz=(1, 1))
    ic.forma(norte, "#e5483a", "#8e1d14", brilho=0.3, luz=(1, 1))
    ic.forma(elipse(59, 65, 69, 75), "#ffe08a", "#9a6a12", luz=(1, 1))
    ic.tinta(elipse(34, 38, 60, 56), "#ffffff", 60)  # reflexo do vidro
    return ic.final()


def slot_accessory3():
    """cronômetro: caixa prateada, coroa e botões em cima, mostrador branco com ponteiro"""
    ic = Icone()
    ic.forma(ret(56, 6, 72, 16, 3), "#d9dee4", "#7d858f", luz=(1, 1))
    ic.forma(ret(59, 14, 69, 24, 1), "#b8bfc8", "#6a727c", luz=(1, 1))
    for s in (-1, 1):
        b = gira(ret(60, 14, 68, 22, 2), s * 40, (64, 70))
        ic.forma(b, "#c9cfd6", "#6a727c", luz=(1, 1))
    caixa = elipse(16, 22, 112, 118)
    ic.forma(caixa, "#e8edf2", "#6d7783", radial=True)
    face = elipse(25, 31, 103, 109)
    ic.forma(face, "#ffffff", "#dfe3e8", brilho=0.0, sombra=0.5, luz=(-2, -2))
    for i in range(12):
        a = math.radians(i * 30)
        r0 = 29 if i % 3 == 0 else 33
        ic.linha([(64 + math.cos(a) * r0, 70 + math.sin(a) * r0), (64 + math.cos(a) * 36, 70 + math.sin(a) * 36)],
                 "#2b2f36", 2.6 if i % 3 == 0 else 1.5)
    # arco de tempo vermelho (o que já passou)
    arco = mascara(lambda d: d.pieslice([P(36, 42), P(92, 98)], -90, 30, fill=255))
    ic.tinta(arco, "#e5483a", 70)
    ic.linha([(64, 70), (64 + math.cos(math.radians(30)) * 30, 70 + math.sin(math.radians(30)) * 30)], "#c8322b", 3)
    ic.linha([(64, 70), (64, 46)], "#2b2f36", 3.2)
    ic.forma(elipse(59, 65, 69, 75), "#3a3f46", "#15181c", luz=(1, 1))
    ic.tinta(elipse(34, 38, 58, 54), "#ffffff", 90)
    return ic.final()


# ============================== molduras de raridade ==============================

RARIDADES = {
    "comum": "#9aa3ad",
    "incomum": "#4caf50",
    "raro": "#2f8ae0",
    "epico": "#9b59d6",
    "lendario": "#e9b949",
}


def chanfro(x0, y0, x1, y1, c):
    return poli([(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y1 - c), (x0, y0 + c)])


def moldura(cor, nivel):
    """quadrado com quinas chanfradas, aro com relevo (claro em cima, escuro embaixo), miolo transparente"""
    img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    fora = chanfro(3, 3, 125, 125, 14)
    dentro = chanfro(13, 13, 115, 115, 9)
    aro = menos(fora, dentro)
    img.alpha_composite(chapado(menos(dilata(fora, 1.6), dentro), TRACO))
    img.alpha_composite(degrade(aro, lighten(cor, 0.35), darken(cor, 0.4)))
    # bisel: luz no alto/esquerda de fora, sombra na borda de dentro
    img.alpha_composite(chapado(inter(borda(fora, 2, 2), aro), lighten(cor, 0.75), 200))
    img.alpha_composite(chapado(inter(borda(fora, -2, -2), aro), darken(cor, 0.55), 170))
    img.alpha_composite(chapado(inter(borda(menos(nova_mascara().point(lambda v: 255), dentro), -2, -2), aro), darken(cor, 0.5), 200))
    img.alpha_composite(chapado(inter(borda(menos(nova_mascara().point(lambda v: 255), dentro), 2, 2), aro), lighten(cor, 0.5), 150))
    # fio fino de dentro e linha do meio do aro
    meio = menos(chanfro(7.5, 7.5, 120.5, 120.5, 12), chanfro(8.5, 8.5, 119.5, 119.5, 11.5))
    img.alpha_composite(chapado(meio, lighten(cor, 0.55), 120))
    img.alpha_composite(chapado(menos(dilata(dentro, 0.8), dentro), TRACO, 200))
    # tachas nas quinas (mais vistosas a cada raridade)
    for cx, cy in ((10, 10), (118, 10), (10, 118), (118, 118)):
        if nivel >= 2:
            r = 3.4 + nivel * 0.5
            g = elipse(cx - r, cy - r, cx + r, cy + r)
            img.alpha_composite(chapado(dilata(g, 1.0), TRACO))
            img.alpha_composite(degrade(g, "#fff3c4" if nivel >= 4 else lighten(cor, 0.7), darken(cor if nivel < 4 else OURO, 0.35)))
            img.alpha_composite(chapado(elipse(cx - r * 0.5, cy - r * 0.6, cx, cy - r * 0.1), "#ffffff", 170))
    if nivel >= 5:
        # coroa de pontas no meio de cima e de baixo (lendário)
        for cy, s in ((3, 1), (125, -1)):
            pt = poli([(52, cy), (58, cy - 7 * s), (64, cy - 2 * s), (70, cy - 7 * s), (76, cy), (64, cy + 5 * s)])
            img.alpha_composite(chapado(dilata(pt, 1.2), TRACO))
            img.alpha_composite(degrade(pt, "#fff3c4", "#b98418"))
    return img.resize((LADO, LADO), Image.LANCZOS)


# ============================== joias / insígnias ==============================

def lapidar(ic, contorno, cor, simbolo=None):
    """gema lapidada: mesa no meio e facetas em volta, cada uma com luz conforme a direção (luz de cima à esquerda)"""
    cx = sum(p[0] for p in contorno) / len(contorno)
    cy = sum(p[1] for p in contorno) / len(contorno)
    corpo = poli(contorno)
    ic.forma(corpo, lighten(cor, 0.15), darken(cor, 0.4), brilho=0, sombra=0)
    mesa = [(cx + (x - cx) * 0.55, cy + (y - cy) * 0.55) for x, y in contorno]
    luz = (-0.6, -0.8)
    n = len(contorno)
    for i in range(n):
        a, b = contorno[i], contorno[(i + 1) % n]
        c, d = mesa[(i + 1) % n], mesa[i]
        mx, my = (a[0] + b[0]) / 2 - cx, (a[1] + b[1]) / 2 - cy
        ln = math.hypot(mx, my) or 1
        f = (mx * luz[0] + my * luz[1]) / ln  # -1..1
        faceta = poli([a, b, c, d])
        tom = lighten(cor, 0.45 * f) if f > 0 else darken(cor, -0.45 * f)
        ic.tinta(faceta, tom, 235)
        ic.linha([a, d], lighten(cor, 0.5), 0.8, 120)
    m = poli(mesa)
    ic.forma(m, lighten(cor, 0.35), cor, brilho=0.35, sombra=0.15, luz=(1, 1))
    if simbolo is not None:
        ic.tinta(dilata(simbolo, 1.0), darken(cor, 0.55), 200)
        ic.tinta(simbolo, "#fff6dc", 240)
    # cintilação
    ic.tinta(poli([(cx - 20, cy - 26), (cx - 14, cy - 26), (cx - 24, cy - 14)]), "#ffffff", 150)
    sp = estrela(cx + 22, cy - 24, 6, 1.4, 4, 0)
    ic.tinta(sp, "#ffffff", 220)


def simb_espada(cx, cy):
    return uniao(gira(uniao(poli([(cx - 2.5, cy + 6), (cx + 2.5, cy + 6), (cx + 2.5, cy - 14), (cx, cy - 18), (cx - 2.5, cy - 14)]),
                            ret(cx - 8, cy + 5, cx + 8, cy + 8, 1), ret(cx - 2, cy + 8, cx + 2, cy + 15, 1)), 0, (cx, cy)))


def simb_escudo(cx, cy):
    return poli([(cx - 10, cy - 12), (cx + 10, cy - 12), (cx + 10, cy + 1), (cx, cy + 13), (cx - 10, cy + 1)])


def simb_cruz(cx, cy):
    return uniao(ret(cx - 3.5, cy - 11, cx + 3.5, cy + 11, 1), ret(cx - 11, cy - 3.5, cx + 11, cy + 3.5, 1))


def simb_seta(cx, cy):
    a = poli([(cx - 12, cy - 9), (cx - 3, cy - 9), (cx + 6, cy), (cx - 3, cy + 9), (cx - 12, cy + 9), (cx - 3, cy)])
    b = poli([(cx - 2, cy - 9), (cx + 4, cy - 9), (cx + 13, cy), (cx + 4, cy + 9), (cx - 2, cy + 9), (cx + 7, cy)])
    return uniao(a, b)


def simb_trigo(cx, cy):
    m = ret(cx - 1.2, cy - 4, cx + 1.2, cy + 14)
    for i in range(4):
        y = cy - 12 + i * 5
        m = uniao(m, gira(elipse(cx - 7, y - 2.2, cx - 0.5, y + 2.2), -30, (cx, y)), gira(elipse(cx + 0.5, y - 2.2, cx + 7, y + 2.2), 30, (cx, y)))
    return uniao(m, elipse(cx - 2, cy - 17, cx + 2, cy - 10))


def simb_mira(cx, cy):
    anel = menos(elipse(cx - 11, cy - 11, cx + 11, cy + 11), elipse(cx - 7.5, cy - 7.5, cx + 7.5, cy + 7.5))
    return uniao(anel, ret(cx - 1.3, cy - 15, cx + 1.3, cy - 4), ret(cx - 1.3, cy + 4, cx + 1.3, cy + 15),
                 ret(cx - 15, cy - 1.3, cx - 4, cy + 1.3), ret(cx + 4, cy - 1.3, cx + 15, cy + 1.3), elipse(cx - 2, cy - 2, cx + 2, cy + 2))


def poligono(cx, cy, r, n, giro=-90, ry=None):
    ry = ry or r
    return [(cx + math.cos(math.radians(giro + i * 360 / n)) * r, cy + math.sin(math.radians(giro + i * 360 / n)) * ry) for i in range(n)]


JOIAS = {
    # stat: (cor, contorno, símbolo)
    "atk": ("#d8352a", lambda: poligono(64, 64, 52, 4, -90, 58), simb_espada),        # losango vermelho
    "def": ("#2f7fe0", lambda: [(22, 18), (106, 18), (106, 66), (64, 116), (22, 66)], simb_escudo),  # escudo azul
    "hp": ("#3cb44b", lambda: poligono(64, 64, 52, 8, -112.5), simb_cruz),            # octógono verde
    "speed": ("#22c3d6", lambda: [(16, 30), (70, 30), (112, 64), (70, 98), (16, 98), (40, 64)], simb_seta),  # divisa ciano
    "gather": ("#f0a21a", lambda: poligono(64, 64, 54, 6, -90), simb_trigo),           # hexágono âmbar
    "hunt": ("#b8642a", lambda: [p for i in range(5) for p in (poligono(64, 66, 56, 5, -90)[i], poligono(64, 66, 34, 5, -54)[i])], simb_mira),  # estrela marrom
}


def joia(stat):
    cor, contorno, simbolo = JOIAS[stat]
    ic = Icone()
    pts_ = contorno()
    cx = sum(p[0] for p in pts_) / len(pts_)
    cy = sum(p[1] for p in pts_) / len(pts_)
    lapidar(ic, pts_, cor, simbolo(cx, cy))
    return ic.final()


# ============================== materiais da forja ==============================

def mat_aco():
    """lingote de aço temperado em perspectiva, com marca da fundição"""
    ic = Icone()
    for dy, dx in ((0, 0), (-26, 12)):
        topo = poli([(24 + dx, 62 + dy), (88 + dx, 62 + dy), (104 + dx, 50 + dy), (40 + dx, 50 + dy)])
        frente = poli([(14 + dx, 92 + dy), (98 + dx, 92 + dy), (88 + dx, 62 + dy), (24 + dx, 62 + dy)])
        lado = poli([(98 + dx, 92 + dy), (112 + dx, 80 + dy), (104 + dx, 50 + dy), (88 + dx, 62 + dy)])
        ic.forma(lado, "#4e6272", "#2c3943", brilho=0.15)
        ic.forma(frente, "#8fa6ba", "#53687a", brilho=0.3)
        ic.forma(topo, "#dbe7f1", "#a9bccc", brilho=0.4, sombra=0.1)
        ic.tinta(ret(48 + dx, 70 + dy, 66 + dx, 82 + dy, 2), "#3f505e", 150)
        ic.tinta(ret(30 + dx, 64 + dy, 92 + dx, 67 + dy), "#ffffff", 70)
    # brilho azulado da têmpera
    ic.tinta(poli([(70, 66), (88, 66), (95, 86), (77, 86)]), "#7fb8e8", 70)
    return ic.final()


def mat_couro():
    """peça de couro curtido com costura e borda irregular"""
    ic = Icone()
    contorno = [(20, 34), (36, 22), (52, 28), (70, 18), (92, 24), (108, 40), (104, 58), (112, 76), (100, 98), (78, 104),
                (60, 112), (40, 102), (20, 96), (24, 74), (14, 56)]
    pele = poli(contorno)
    ic.forma(pele, "#c4824a", "#6e3f1c", radial=True, centro=(0.4, 0.35))
    dentro = [(64 + (x - 64) * 0.78, 66 + (y - 66) * 0.78) for x, y in contorno]
    for i in range(len(dentro)):
        a, b = dentro[i], dentro[(i + 1) % len(dentro)]
        for k in range(3):
            f0, f1 = k / 3 + 0.05, k / 3 + 0.22
            ic.linha([(a[0] + (b[0] - a[0]) * f0, a[1] + (b[1] - a[1]) * f0), (a[0] + (b[0] - a[0]) * f1, a[1] + (b[1] - a[1]) * f1)], "#f0d2a0", 1.8, 230)
    # dobra
    dobra = poli([(70, 18), (92, 24), (108, 40), (86, 44)])
    ic.forma(dobra, "#a86a36", "#5a3214", brilho=0.3, sombra=0.4)
    ic.tinta(elipse(34, 40, 62, 56), "#ffffff", 45)
    return ic.final()


def mat_lona():
    """rolo de lona: cilindro deitado, ponta em espiral e duas tiras de couro"""
    ic = Icone()
    corpo = ret(28, 36, 108, 92, 6)
    ic.forma(corpo, "#e2d3a8", "#9c8a5a", brilho=0.35)
    for y in range(42, 90, 9):
        ic.linha([(34, y), (106, y)], "#b8a678", 1.2, 140)
    ponta = elipse(12, 36, 44, 92)
    ic.forma(ponta, "#efe3c0", "#b09d6c", brilho=0.3, sombra=0.4)
    for r in (13, 9, 5):
        anel = menos(elipse(28 - r, 64 - r * 1.7, 28 + r, 64 + r * 1.7), elipse(28 - r + 1.6, 64 - r * 1.7 + 1.6, 28 + r - 1.6, 64 + r * 1.7 - 1.6))
        ic.tinta(anel, "#8a7848", 220)
    for x in (56, 88):
        tira = ret(x, 32, x + 9, 96, 2)
        ic.forma(tira, "#7a5230", "#4a301a", brilho=0.3)
        ic.forma(ret(x - 1, 58, x + 10, 68, 1.5), "#ffe08a", "#b98418", luz=(1, 1))
        ic.tinta(ret(x + 2, 61, x + 7, 65), "#4a301a")
    return ic.final()


def mat_latao():
    """cartuchos de latão de artilharia em pé (um mais alto na frente), com aro e espoleta"""
    ic = Icone()

    def cartucho(x0, x1, ytop, ybot, claro):
        w = x1 - x0
        corpo = uniao(ret(x0, ytop + 10, x1, ybot, 3), poli([(x0, ytop + 12), (x1, ytop + 12), (x1 - w * 0.18, ytop), (x0 + w * 0.18, ytop)]))
        ic.forma(corpo, "#ffd86a" if claro else "#e6b54a", "#a86c10" if claro else "#7e520e", brilho=0.5)
        ic.forma(ret(x0 - 4, ybot - 2, x1 + 4, ybot + 8, 2), "#e8b448", "#8a5a10")
        ic.tinta(ret(x0 + w * 0.18, ytop + 14, x0 + w * 0.36, ybot - 6, 2), "#fff7d6", 150)
        ic.tinta(ret(x0, ytop + 30, x1, ytop + 33), "#8a5a10", 150)

    cartucho(66, 94, 22, 104, False)
    cartucho(30, 62, 10, 112, True)
    return ic.final()


def mat_circuito():
    """válvula eletrônica: bulbo de vidro, placas, filamento aceso, base preta com pinos"""
    ic = Icone()
    for x in (48, 58, 70, 80):
        ic.forma(ret(x - 1.6, 104, x + 1.6, 120, 1), "#d9dee4", "#7d858f", brilho=0.2, sombra=0.1)
    base = ret(34, 86, 94, 108, 4)
    ic.forma(base, "#3a3f46", "#121418")
    ic.tinta(ret(34, 92, 94, 95), "#c9a24a", 220)
    bulbo = uniao(elipse(28, 8, 100, 80), ret(36, 44, 92, 90, 6))
    ic.img.alpha_composite(degrade(bulbo, "#d6ecff", "#6f9cc0"))
    brilho = elipse(38, 30, 90, 84).filter(ImageFilter.GaussianBlur(9 * SS))
    ic.tinta(brilho, "#ff9a2e", 220)
    for x0 in (42, 72):
        ic.forma(ret(x0, 34, x0 + 14, 84, 2), "#8a929c", "#3c434b", brilho=0.25)
    ic.forma(ret(61, 30, 67, 86, 1), "#5d6670", "#262a30", brilho=0.1, sombra=0.1)
    ic.linha([(64, 34), (60, 44), (68, 54), (60, 64), (68, 74), (64, 82)], "#ffd27a", 3.2)
    ic.linha([(64, 34), (60, 44), (68, 54), (60, 64), (68, 74), (64, 82)], "#fffbe8", 1.2)
    ic.tinta(elipse(46, 12, 82, 26), "#c9d2dc", 200)  # espelho do getter
    ic.tinta(borda(bulbo, 3, 3), "#ffffff", 160)
    ic.tinta(ret(34, 22, 41, 70, 4), "#ffffff", 120)
    return ic.final()


def mat_polvora():
    """barril de pólvora: aduelas de madeira, aros de ferro e marca de chama"""
    ic = Icone()
    barril = uniao(elipse(22, 14, 106, 40), ret(18, 26, 110, 102, 20), elipse(22, 88, 106, 116))
    ic.forma(barril, "#b5773e", "#5e3516", brilho=0.35)
    for x in (38, 54, 74, 90):
        ic.tinta(inter(barril, ret(x, 0, x + 1.6, 128)), "#5a3216", 170)
    tampa = elipse(26, 16, 102, 38)
    ic.forma(tampa, "#d39a5c", "#8a5a2a", brilho=0.25, sombra=0.4, luz=(-1.5, -1.5))
    for y in (40, 84):
        aro = inter(barril, ret(0, y, 128, y + 8))
        ic.forma(aro, "#5d6670", "#262a30", brilho=0.4, sombra=0.2)
    # marca: chama dentro de um losango creme
    ic.forma(poli([(64, 50), (82, 64), (64, 80), (46, 64)]), "#f2e2b8", "#c9b07a", brilho=0.2, sombra=0.2, luz=(1, 1))
    chama = uniao(poli([(64, 52), (72, 66), (68, 76), (60, 76), (56, 66)]), elipse(57, 64, 71, 77))
    ic.forma(chama, "#ff7a2a", "#c8322b", brilho=0.3, luz=(1, 1))
    ic.tinta(uniao(poli([(64, 62), (67, 70), (64, 75), (61, 70)])), "#ffe08a")
    # grãos derramados na frente
    for i, (x, y) in enumerate(((30, 112), (40, 116), (88, 114), (98, 110), (50, 118))):
        ic.tinta(elipse(x - 3, y - 2, x + 3, y + 2), "#2b2622")
    return ic.final()


def forja():
    """ícone do prédio/aba do Arsenal: bigorna com martelo e faíscas"""
    ic = Icone()
    for x, y, r in ((30, 30, 5), (98, 26, 4), (82, 14, 3), (46, 16, 3)):
        ic.tinta(estrela(x, y, r * 1.6, r * 0.5, 4, 0), "#ffd27a", 240)
    cabo = gira(ret(58, 20, 66, 72, 3), -35, (62, 50))
    ic.forma(cabo, "#c98a4b", "#7a4a22")
    cabeca = gira(ret(44, 14, 82, 30, 3), -35, (62, 50))
    ic.forma(cabeca, "#9aa5b1", "#3e4650")
    bigorna = poli([(14, 56), (90, 56), (114, 62), (98, 70), (84, 70), (78, 84), (90, 98), (38, 98), (50, 84), (44, 70), (14, 66)])
    ic.forma(bigorna, "#7c8794", "#2c3138", brilho=0.5)
    ic.tinta(ret(16, 56, 92, 59), "#d3dbe3", 200)
    ic.forma(ret(30, 96, 98, 112, 3), "#8a5a32", "#4a2c16")
    ic.forma(ret(36, 52, 64, 57, 2), "#ff9a3a", "#d0451b", brilho=0.5, sombra=0.1, luz=(1, 1))  # barra em brasa
    return ic.final()


SLOTS = {
    "weapon": slot_weapon, "head": slot_head, "body": slot_body, "feet": slot_feet, "offhand": slot_offhand,
    "accessory": slot_accessory, "accessory2": slot_accessory2, "accessory3": slot_accessory3,
}
MATERIAIS = {"aco": mat_aco, "couro": mat_couro, "lona": mat_lona, "latao": mat_latao, "circuito": mat_circuito, "polvora": mat_polvora}


def gerar():
    out = {}
    for k, f in SLOTS.items():
        out["arsenal_slot_" + k] = f()
    for i, (k, c) in enumerate(RARIDADES.items()):
        out["arsenal_raridade_" + k] = moldura(c, i + 1)
    for k in JOIAS:
        out["arsenal_joia_" + k] = joia(k)
    for k, f in MATERIAIS.items():
        out["arsenal_mat_" + k] = f()
    out["arsenal_forja"] = forja()
    return out


def folha(imgs, caminho):
    """folha de conferência: cada ícone no painel azul-petróleo, solto e dentro da moldura de cada raridade"""
    nomes = list(imgs)
    col = 6
    cel = 150
    linhas = (len(nomes) + col - 1) // col + 1
    W, H = col * cel + 20, linhas * (cel + 18) + 20
    bg = Image.new("RGBA", (W, H), (13, 52, 62, 255))
    d = ImageDraw.Draw(bg)
    for i, n in enumerate(nomes):
        x, y = 10 + (i % col) * cel, 10 + (i // col) * (cel + 18)
        d.rounded_rectangle([x + 4, y + 4, x + cel - 6, y + cel - 6], 10, fill=(20, 72, 84, 255), outline=(201, 162, 74, 255), width=2)
        bg.alpha_composite(imgs[n], (x + 11, y + 11))
        d.text((x + 8, y + cel - 4), n.replace("arsenal_", ""), fill=(240, 230, 200, 255))
    # última linha: um ícone dentro de cada moldura (como vai aparecer no inventário)
    y = 10 + ((len(nomes) + col - 1) // col) * (cel + 18)
    amostra = ["arsenal_slot_weapon", "arsenal_slot_head", "arsenal_joia_atk", "arsenal_mat_latao", "arsenal_slot_accessory"]
    for i, r in enumerate(RARIDADES):
        x = 10 + i * cel
        fundo = Image.new("RGBA", (LADO, LADO), (0, 0, 0, 0))
        ImageDraw.Draw(fundo).rounded_rectangle([10, 10, 118, 118], 8, fill=hexrgb(mix(RARIDADES[r], "#0d343e", 0.65)) + (255,))
        bg.alpha_composite(fundo, (x + 11, y + 11))
        ic = imgs[amostra[i]].resize((96, 96), Image.LANCZOS)
        bg.alpha_composite(ic, (x + 11 + 16, y + 11 + 14))
        bg.alpha_composite(imgs["arsenal_raridade_" + r], (x + 11, y + 11))
    # tamanho real no jogo (48 px)
    x0 = 10 + 5 * cel
    for i, n in enumerate(["arsenal_slot_weapon", "arsenal_slot_feet", "arsenal_joia_def", "arsenal_mat_polvora"]):
        bg.alpha_composite(imgs[n].resize((48, 48), Image.LANCZOS), (x0 + (i % 2) * 60 + 10, y + 14 + (i // 2) * 60))
    bg.save(caminho)


def main():
    args = sys.argv[1:]
    sheet = None
    if "--folha" in args:
        i = args.index("--folha")
        sheet = args[i + 1]
        del args[i:i + 2]
    pasta = args[0] if args else SAIDA
    os.makedirs(pasta, exist_ok=True)
    imgs = gerar()
    for n, im in imgs.items():
        im.save(os.path.join(pasta, n + ".png"), optimize=True)
    print("ok", len(imgs), "ícones em", pasta)
    if sheet:
        folha(imgs, sheet)
        print("folha:", sheet)


if __name__ == "__main__":
    main()
