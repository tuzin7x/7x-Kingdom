# 7x Kingdom — Forte e Capital do mapa-múndi no estilo castelo (castelo.py): pedra clara em blocos, torres
# redondas de telhado cônico (material "telhado": o jogo repinta na cor do dono), ameias, frisos dourados,
# estandartes, janelas acesas e portões em arco. Escala 1:1 com o jogo (forte com 44 de largura, Capital
# com 70) e frente (portão) em -Y. Na Capital o pórtico, as torres laterais (topo em 24) e o pátio seguem
# as posições que o jogo usa para os estandartes, holofotes, tapete, pódio da fama e monumento.
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import cilindro, esfera, juntar, malha  # noqa: E402
from castelo import (_normais, leve, ameias_lin, bandeira, blocos_face, bloco_pedra, bx, canteiro, chafariz,  # noqa: E402
                     cil, cx, duas_aguas, escadaria, estandarte, janela_arco, muralha, paleta, parapeito,
                     portao_arco, portaria, rng_de, telhado_conico, tocha, topiaria, torre_quadrada,
                     torre_redonda, tronco)

FRENTE = (math.radians(90), 0, 0)


def canhao(P, x, y, z0, rz=0.0):
    """Canhão de bronze num reparo de madeira, apontado para -Y (girado por rz)."""
    c, s = math.cos(rz), math.sin(rz)
    bx("reparo", x, y, z0, 0.9, 1.6, 0.5, P["madeira"], 0.04, rz=rz)
    for k in (-1, 1):
        cilindro("roda", (x + c * k * 0.55, y + s * k * 0.55, z0 + 0.35), 0.35, 0.15, P["madeira"], 8,
                 rot=(0, math.radians(90), rz), bevel=0)
    cilindro("cano", (x - s * 0.5, y + c * -0.5, z0 + 0.75), 0.22, 1.9, P["ouro"], 10,
             rot=(math.radians(90), 0, rz), bevel=0)


def quartel(P, rng, x, y, z0, w, d, h, eixo="y", n=1):
    """Casa de pedra com telhado de duas águas, porta e janelas acesas no lado de dentro do pátio."""
    bloco_pedra(P, "quartel", x, y, z0, w, d, h, rng, "fd", dens=0.2, quinas=False, friso=False)
    duas_aguas("quartel_teto", x, y, z0 + h, w, d, 2.0, P["telhado"], 0.3, eixo)
    if eixo == "y":
        fx = x + n * w / 2
        portao_arco(P, fx, y, z0, 1.1, 1.5, prof=0.3, eixo="y", n=n)
        for k in (-1, 1):
            janela_arco(P, y + k * d * 0.3, fx, z0 + h * 0.55, 0.55, 0.8, "y", n)
    else:
        fy = y + n * d / 2
        portao_arco(P, x, fy, z0, 1.1, 1.5, prof=0.3, eixo="x", n=n)
        for k in (-1, 1):
            janela_arco(P, x + k * w * 0.3, fy, z0 + h * 0.55, 0.55, 0.8, "x", n)


def portal(P, rng, y, z0, vao, h_viga, prof):
    """Portão monumental de passagem aberta (o tapete da Capital passa por ele): duas torres quadradas em
    blocos com torrinhas cônicas, viga com brasão e ameias, arco segmentado com tímpanos."""
    tw, td = 5.2, prof + 2.4
    th = h_viga + 2.6
    for s in (-1, 1):
        tx = s * (vao / 2 + tw / 2)
        bx("portal_base", tx, y, z0, tw + 1.2, td + 1.2, 1.4, P["pedra2"], 0.08)
        bx("portal_torre", tx, y, z0, tw, td, th, P["pedra"], 0.06)
        blocos_face(P, tx - tw / 2, tx + tw / 2, z0 + 1.5, z0 + th - 1.0, y - td / 2, rng, "x", -1, 0.35)
        blocos_face(P, y - td / 2, y + td / 2, z0 + 1.5, z0 + th - 1.0, tx + s * tw / 2, rng, "y", s, 0.3)
        cx("portal_fiada", (tx, y, z0 + th * 0.36), (tw + 0.2, td + 0.2, 0.35), P["pedra2"], 0.02)
        cx("portal_friso", (tx, y, z0 + th - 0.9), (tw + 0.3, td + 0.3, 0.25), P["ouro"], 0)
        bx("portal_topo", tx, y, z0 + th, tw + 0.8, td + 0.8, 0.8, P["pedra3"], 0.05)
        ameias_lin(P, tx - tw / 2 + 0.3, y - td / 2, tx + tw / 2 - 0.3, y - td / 2, z0 + th + 0.8, tam=1.1, alt=1.1,
                   passo=1.7, prof=0.7)
        ameias_lin(P, tx + s * tw / 2, y - td / 2 + 1.2, tx + s * tw / 2, y + td / 2 - 0.3, z0 + th + 0.8, tam=1.1,
                   alt=1.1, passo=1.7, prof=0.7)
        qx = tx + s * (tw / 2 - 0.1)
        cil("guarita_misula", qx, y - td / 2, z0 + th - 2.4, 0.3, 1.4, P["pedra2"], 10, r2=0.95)
        cil("guarita", qx, y - td / 2, z0 + th - 1.0, 0.95, 2.6, P["pedra"], 10)
        telhado_conico(P, qx, y - td / 2, z0 + th + 1.6, 1.1, 2.6, 10, mastro=1.6)
        janela_arco(P, tx - s * 0.8, y - td / 2, z0 + th * 0.62, 0.9, 1.5)
        estandarte(P, tx + s * 0.4, y - td / 2 - 0.05, z0 + th * 0.5, 2.4, 3.6)
        tocha(P, s * (vao / 2 - 0.6), y - td / 2 - 1.2, z0, 2.2)
    # viga com friso e brasão; ameias por fora
    L = vao + 1.0
    bx("viga", 0, y, z0 + h_viga, L, prof, 2.2, P["pedra2"], 0.05)
    cx("viga_friso", (0, y, z0 + h_viga + 0.12), (L, prof + 0.2, 0.25), P["ouro"], 0)
    ameias_lin(P, -vao / 2 + 0.4, y - prof / 2 + 0.25, vao / 2 - 0.4, y - prof / 2 + 0.25, z0 + h_viga + 2.2, tam=1.0,
               alt=0.8, passo=2.4, prof=0.5)
    cilindro("brasao", (0, y - prof / 2 - 0.1, z0 + h_viga + 1.1), 0.85, 0.3, P["ouro"], 16, rot=FRENTE, bevel=0)
    cilindro("brasao_miolo", (0, y - prof / 2 - 0.22, z0 + h_viga + 1.1), 0.6, 0.2, P["telhado"], 16, rot=FRENTE,
             bevel=0)
    # arco segmentado sob a viga e tímpanos (dos dois lados)
    c = vao / 2
    flecha = 2.4
    R = (c * c + flecha * flecha) / (2 * flecha)
    cz = z0 + h_viga - R
    amax = math.asin(c / R)
    for fy in (-1, 1):
        yy = y + fy * (prof / 2 - 0.1)
        for i in range(7):
            a = -amax + (i + 0.5) / 7 * amax * 2
            m = P["ouro"] if i == 3 else (P["pedra3"] if i % 2 == 0 else P["pedra2"])
            cx("aduela", (math.sin(a) * (R + 0.4), yy, cz + math.cos(a) * (R + 0.4)), (c * 0.3, 0.6, 0.9), m, 0.04,
               rot=(0, a, 0))
    zt = z0 + h_viga
    for s in (-1, 1):
        vs = []
        for yy in (y - prof / 2, y + prof / 2):
            vs += [(s * c, yy, zt - flecha), (s * c, yy, zt), (s * c * 0.25, yy, zt)]
        fs = [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]
        _normais(malha("timpano", vs, fs, P["pedra"], (0, 0, 0), 0.0, 0.0))
    return z0 + th


# ---------------------------------------------------------------- forte
def mapa_fort(nome="mapa_fort"):
    """Forte de pedra: plataforma com talude, muralha com ameias, quatro torres redondas de telhado cônico
    (bandeiras nas da frente), torres quadradas no meio dos lados, portaria com torres de flanco, torreão
    com torre de menagem e torrinha, quartéis, canhões e pátio com canteiros."""
    leve(True)
    P = paleta()
    rng = rng_de(nome)
    A, H, T = 18.5, 6.0, 2.2
    tronco("plataforma", 0, 0, 0, 41.6, 41.6, 39.6, 39.6, 1.0, P["pedra2"], 0.08)
    z0 = 1.0
    bx("gramado", 0, 0, z0 - 0.05, 2 * A - T + 0.2, 2 * A - T + 0.2, 0.1, P["verde"], 0)
    bx("caminho", 0, -9.5, z0, 3.4, 16.0, 0.1, P["pedra3"], 0)
    bx("praca", 0, 1.0, z0, 18.0, 6.0, 0.1, P["pedra3"], 0)

    # muralha (frente aberta no meio para a portaria)
    muralha(P, -A, A, A, z0, H, T, rng, "x", 1, dens=0.2)
    muralha(P, -A, A, -A, z0, H, T, rng, "y", -1, dens=0.2)
    muralha(P, -A, A, A, z0, H, T, rng, "y", 1)
    muralha(P, -A, -5.2, -A, z0, H, T, rng, "x", -1)
    muralha(P, 5.2, A, -A, z0, H, T, rng, "x", -1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            frente = sy < 0
            torre_redonda(P, sx * A, sy * A, 0, 3.2, 11.0, lados=14, teto_alt=6.8, janelas=2 if frente else 1,
                          mastro=2.6 if frente else 0.0, cintas=2)
        torre_quadrada(P, sx * A, 1.5, z0, 4.4, 8.4, rng, teto_alt=3.8)
    torre_quadrada(P, 0, A, z0, 4.4, 8.4, rng, teto_alt=3.8)
    portaria(P, 0, -A, z0, 9.0, 8.2, 4.4, rng, r_torre=1.8, h_torre=10.4, mastro=2.0)

    # torreão: corpo em blocos, ameias, portão, janelas, estandartes, torre de menagem e torrinha
    ky = 5.0
    top = bloco_pedra(P, "torreao", 0, ky, z0, 13.0, 10.0, 8.0, rng, "fd")
    parapeito(P, 0, ky, top, 13.0, 10.0, 0.8, "fdet")
    portao_arco(P, 0, ky - 5.0, z0, 2.4, 2.6)
    for k in (-1, 1):
        janela_arco(P, k * 4.4, ky - 5.0, z0 + 5.6, 0.9, 1.4)
        janela_arco(P, ky + k * 2.5, 6.5, z0 + 5.0, 0.8, 1.3, "y", 1)
        estandarte(P, k * 2.2, ky - 5.05, top - 0.6, 1.5, 2.6)
    t2 = torre_quadrada(P, -2.4, ky + 1.2, top, 5.2, 6.4, rng, teto_alt=4.6)
    janela_arco(P, -2.4, ky + 1.2 - 2.6, top + 3.6, 0.8, 1.3)
    bandeira(P, -2.4, ky + 1.2, t2 + 0.6, 3.2, 2.2, rz=0.3)
    torre_redonda(P, 6.6, ky - 5.0, z0, 1.9, 11.0, lados=12, teto_alt=4.2, janelas=2, mastro=0.0, cintas=2)
    escadaria(P, 0, ky - 5.0, z0, z0 + 0.6, 3.4, 0.45)

    # quartéis encostados nas muralhas laterais, canhões, canteiros e tochas
    for sx in (-1, 1):
        quartel(P, rng, sx * 12.6, -7.5, z0, 4.4, 9.0, 3.0, "y", -sx)
        canhao(P, sx * 6.5, -12.5, z0, 0.0)
        canteiro(P, sx * 4.0, -8.0, z0, 2.0, 6.0)
        tocha(P, sx * 2.6, -1.8, z0, 1.6)
        for k in range(2):
            cil("barril", sx * 10.0 + k * 0.9, 10.0, z0, 0.45, 1.0, P["madeira"], 8)
    chafariz(P, 0, -6.0, z0, 1.0)
    leve(False)
    return juntar(nome)


# ---------------------------------------------------------------- capital
def mapa_capital(nome="mapa_capital"):
    """Capital: grande cidadela com muralha alta, torres redondas e quadradas, portão monumental de
    passagem aberta e, no meio, o palácio-castelo com pórtico de colunas, alas, torrinhas, duas torres
    laterais de cúpula e a grande cúpula dourada com lanterna acesa."""
    leve(True)
    P = paleta()
    rng = rng_de(nome)
    A, H, T = 31.0, 7.0, 3.0
    # plataforma baixa: o tapete, a guarda de honra e o pódio do jogo ficam no chão
    tronco("plataforma", 0, 0, 0, 66.0, 66.0, 64.0, 64.0, 0.35, P["pedra2"], 0.05)
    z0 = 0.35
    bx("gramado", 0, 0, z0 - 0.05, 2 * A - T + 0.2, 2 * A - T + 0.2, 0.08, P["verde"], 0)
    bx("avenida", 0, -21.0, z0, 7.0, 20.0, 0.08, P["pedra3"], 0)
    bx("calcada", 0, -14.8, z0, 40.0, 3.0, 0.08, P["pedra3"], 0)

    # muralha e torres
    muralha(P, -A, A, A, z0, H, T, rng, "x", 1, dens=0.15)
    muralha(P, -A, A, -A, z0, H, T, rng, "y", -1, dens=0.2)
    muralha(P, -A, A, A, z0, H, T, rng, "y", 1)
    muralha(P, -A, -7.0, -A, z0, H, T, rng, "x", -1)
    muralha(P, 7.0, A, -A, z0, H, T, rng, "x", -1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            frente = sy < 0
            torre_redonda(P, sx * A, sy * A, 0, 3.8, 14.0, lados=16, teto_alt=8.6, janelas=2 if frente else 1,
                          mastro=3.0, cintas=3)
        torre_redonda(P, sx * A, 0, 0, 2.8, 11.5, lados=14, teto_alt=6.0, janelas=1, mastro=0.0, cintas=2)
        torre_quadrada(P, sx * 19.0, -A, z0, 5.0, 10.0, rng, teto_alt=4.4)
        torre_quadrada(P, sx * 15.0, A, z0, 5.0, 10.0, rng, teto_alt=4.4)
    portal(P, rng, -A, z0, 9.0, 8.6, T + 0.6)

    # palácio: terraço com escadaria na frente
    bx("terraco", 0, 0, 0, 32.0, 26.0, 1.2, P["pedra2"], 0.08)
    bx("terraco_piso", 0, 0, 1.1, 31.4, 25.4, 0.12, P["pedra3"], 0.03)
    escadaria(P, 0, -13.0, z0, 1.2, 10.0, 0.5)
    zp = 1.2
    by = 1.0
    top = bloco_pedra(P, "palacio", 0, by, zp, 22.0, 16.0, 11.0, rng, "fd", dens=0.22)
    parapeito(P, 0, by, top, 22.0, 16.0, 0.8, "fdet")
    for i in range(4):
        janela_arco(P, -7.5 + i * 5.0, by - 8.0, zp + 8.0, 1.2, 2.0)
        janela_arco(P, by - 5.0 + i * 3.4, 11.0, zp + 6.5, 1.1, 1.8, "y", 1)
    portao_arco(P, 0, by - 8.0, zp, 2.8, 3.4)
    # pórtico: oito colunas, entablamento com friso dourado, frontão na cor do dono e brasão
    for i in range(8):
        x = -10.5 + i * 3.0
        bx("coluna_base", x, -8.5, zp, 1.3, 1.3, 0.5, P["pedra2"], 0.04)
        cil("coluna", x, -8.5, zp + 0.5, 0.6, 10.0, P["pedra3"], 12)
        bx("capitel", x, -8.5, zp + 10.4, 1.4, 1.4, 0.6, P["pedra3"], 0.04)
    bx("entablamento", 0, -8.5, 12.2, 25.0, 3.0, 1.2, P["pedra3"], 0.05)
    cx("entablamento_friso", (0, -8.5, 12.7), (25.2, 3.2, 0.3), P["ouro"], 0)
    duas_aguas("frontao", 0, -8.5, 13.4, 25.0, 3.0, 2.6, P["telhado"], 0.2, "x")
    cilindro("brasao", (0, -10.2, 14.3), 0.95, 0.3, P["ouro"], 16, rot=FRENTE, bevel=0)
    cilindro("brasao_miolo", (0, -10.32, 14.3), 0.65, 0.2, P["telhado"], 16, rot=FRENTE, bevel=0)
    for sx in (-1, 1):
        esfera("acroterio", (sx * 12.3, -8.5, 13.75), 0.4, P["ouro"], 8, 5)
    # alas com telhado de duas águas e torrinha cônica na quina da frente
    for sx in (-1, 1):
        ax = sx * 13.5
        at = bloco_pedra(P, "ala", ax, -0.5, zp, 5.0, 12.0, 7.4, rng, "fd", dens=0.2, quinas=False)
        duas_aguas("ala_teto", ax, -0.5, at, 5.0, 12.0, 2.6, P["telhado"], 0.3, "y")
        janela_arco(P, ax, -6.5, zp + 4.6, 1.0, 1.7)
        torre_redonda(P, sx * 15.6, -6.6, zp, 1.8, 10.5, lados=12, teto_alt=4.4, janelas=1, mastro=1.4, cintas=1)
    # torres laterais altas com cúpula (topo em 24: os holofotes do jogo ficam ali)
    for sx in (-1, 1):
        tx, ty = sx * 13.0, 7.0
        cil("tl_base", tx, ty, zp, 2.8, 1.0, P["pedra2"], 16, 0.03)
        cil("tl_corpo", tx, ty, zp + 1.0, 2.5, 18.1, P["pedra"], 16, 0.03)
        for zf in (8.0, 14.0):
            cil("tl_fiada", tx, ty, zf, 2.58, 0.3, P["pedra2"], 16)
        cil("tl_cornija", tx, ty, 20.3, 3.0, 0.9, P["pedra3"], 16, 0.03)
        cil("tl_friso", tx, ty, 20.45, 3.04, 0.2, P["ouro"], 16)
        esfera("tl_cupula", (tx, ty, 21.2), 2.8, P["telhado"], 16, 10, meia=True)
        for zj in (11.0, 16.5):
            janela_arco(P, tx, ty - 2.48, zj, 0.8, 1.4)
    # grande cúpula dourada: base, tambor com colunas douradas e janelas acesas, cúpula, lanterna acesa
    cz = top - 0.3
    cil("cupula_base", 0, by, cz, 6.6, 1.0, P["pedra3"], 24, 0.03)
    cil("tambor", 0, by, cz + 1.0, 5.9, 5.0, P["pedra"], 24, 0.03)
    for i in range(10):
        a = i / 10 * math.tau
        cil("tambor_coluna", math.cos(a) * 6.15, by + math.sin(a) * 6.15, cz + 1.0, 0.35, 5.0, P["ouro"], 8)
        aj = a + math.pi / 10
        cx("tambor_janela", (math.cos(aj) * 5.9, by + math.sin(aj) * 5.9, cz + 3.4), (0.16, 1.0, 2.0), P["luz"], 0,
           rot=(0, 0, aj))
    cil("tambor_cornija", 0, by, cz + 6.0, 6.6, 0.5, P["pedra3"], 24, 0.03)
    esfera("cupula", (0, by, cz + 6.5), 6.0, P["ouro"], 24, 12, meia=True)
    cil("lanterna", 0, by, cz + 12.2, 1.1, 1.6, P["pedra3"], 12)
    cil("lanterna_luz", 0, by, cz + 12.4, 1.15, 1.0, P["luz"], 12)
    cil("lanterna_anel", 0, by, cz + 13.8, 1.3, 0.35, P["ouro"], 12)
    esfera("lanterna_cupula", (0, by, cz + 14.15), 1.0, P["ouro"], 12, 6, meia=True)
    cil("remate", 0, by, cz + 15.0, 0.12, 1.4, P["ouro"], 6, r2=0.0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            esfera("urna", (sx * 10.6, by + sy * 7.6, top + 1.0), 0.35, P["ouro"], 8, 5)

    # pátio: canteiros e topiarias (o lugar do pódio da fama em x=-20 e do monumento em x=+18 fica livre),
    # tochas ao longo do tapete, quartéis junto às muralhas laterais e jardim dos fundos
    for sx in (-1, 1):
        for cy in (-18.0, -26.0):
            canteiro(P, sx * 8.0, cy, z0, 4.0, 5.4)
        for y in (-16.5, -22.0, -27.5):
            tocha(P, sx * 4.6, y, z0, 1.8)
        quartel(P, rng, sx * 25.2, 12.0, z0, 4.6, 14.0, 3.4, "y", -sx)
        chafariz(P, sx * 22.0, -6.0, z0, 1.3)
        for k in range(4):
            topiaria(P, sx * (6.0 + k * 4.5), 21.5, z0, 1.2)
    leve(False)
    return juntar(nome)


MODELOS = {"mapa_fort": mapa_fort, "mapa_capital": mapa_capital}
