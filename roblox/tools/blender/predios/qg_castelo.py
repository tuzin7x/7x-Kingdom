# 7x Kingdom — Quartel-General (QG) em forma de castelo, por faixa de nível: o jogo procura predio_hq_<faixa>
# (1 a 5) e cai no predio_hq genérico (qg.py). Todos cabem no lote do QG (cerca de 21 × 18 studs) e evoluem
# de um fortim de madeira e pedra (faixa 1) até uma cidadela com torre central alta e cúpula dourada (faixa 5).
# Estilo e peças em castelo.py. Frente em -Y. Telhados e estandartes no material "telhado" (cor do dono).
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import esfera, juntar, mat  # noqa: E402
from castelo import (bandeira, bloco_pedra, bx, canteiro, chafariz, cil, cx, duas_aguas, escadaria,  # noqa: E402
                     estandarte, guarita, janela_arco, janelas_arco, muralha, paleta, parapeito, piramide,
                     portaria, portao_arco, rng_de, sebe, seteira, telhado_conico, tocha, topiaria,
                     torre_redonda, tronco)


def terraco(P, sx, sy, alt, z0=0.0):
    """Plataforma de pedra com talude e borda clara. Devolve o topo."""
    tronco("terraco", 0, 0, z0, sx, sy, sx - 0.6, sy - 0.6, alt, P["pedra2"], 0.06)
    bx("terraco_borda", 0, 0, z0 + alt - 0.2, sx - 0.4, sy - 0.4, 0.3, P["pedra3"], 0.05)
    return z0 + alt + 0.1


def janelas_torre(P, x, y, r, z, n=2, a0=-math.pi / 3):
    """Janelas acesas extras numa torre redonda (já feita), viradas para a câmera."""
    import bpy
    from castelo import girar_novos
    for i in range(n):
        a = a0 + (i - (n - 1) / 2) * 0.8
        px, py = x + math.cos(a) * (r - 0.02), y + math.sin(a) * (r - 0.02)
        antes = set(bpy.context.scene.objects)
        janela_arco(P, px, py, z, 0.45, 0.8, "x", -1)
        girar_novos(antes, px, py, a + math.pi / 2)


# ---------------------------------------------------------------- faixa 1: fortim de madeira e pedra
def predio_hq_1(nome="predio_hq_1"):
    P = paleta()
    terra = mat("terra", "#a88457", 1.0)
    tora = mat("tora", "#a0703f", 0.85)
    rng = rng_de(nome)
    bx("chao", 0, 0, 0, 20.6, 17.6, 0.35, terra, 0.15)
    g = 0.35
    # paliçada de toras pontudas (portão na frente)
    def toras(x0, y0, x1, y1):
        L = math.hypot(x1 - x0, y1 - y0)
        n = int(L / 0.56)
        for i in range(n):
            f = (i + 0.5) / n
            x, y = x0 + (x1 - x0) * f, y0 + (y1 - y0) * f
            h = 2.5 + rng.random() * 0.45
            cil("tora", x, y, g, 0.27, h, tora, 7)
            cil("tora_ponta", x, y, g + h, 0.27, 0.5, tora, 7, r2=0.02)
    X, Y0, Y1 = 9.4, -7.6, 7.6
    toras(-X, Y1, X, Y1)
    toras(-X, Y0, -X, Y1)
    toras(X, Y0, X, Y1)
    toras(-X, Y0, -1.9, Y0)
    toras(1.9, Y0, X, Y0)
    # portão: postes grossos, verga, telhadinho e folhas abertas
    for s in (-1, 1):
        cil("poste", s * 1.75, Y0, g, 0.38, 4.2, tora, 8)
        cil("poste_ponta", s * 1.75, Y0, g + 4.2, 0.38, 0.5, tora, 8, r2=0.05)
        cx("folha", (s * 1.75 - s * 0.1, Y0 + 0.9, g + 1.4), (0.18, 1.6, 2.6), P["madeira"], 0.03,
           rot=(0, 0, s * math.radians(20)))
        tocha(P, s * 2.5, Y0 - 0.7, g, 1.5)
    cx("verga", (0, Y0, g + 3.6), (4.2, 0.5, 0.45), P["madeira"], 0.04)
    duas_aguas("portao_teto", 0, Y0, g + 3.85, 4.0, 1.2, 0.9, P["telhado"], 0.25, eixo="x")
    estandarte(P, 0, Y0 - 0.3, g + 3.35, 1.2, 1.5)
    # torre de vigia de madeira no canto da frente à direita
    tx, ty = 7.4, -5.6
    for sx in (-1, 1):
        for sy in (-1, 1):
            cil("vigia_perna", tx + sx * 0.9, ty + sy * 0.9, g, 0.14, 5.0, tora, 6)
    bx("vigia_piso", tx, ty, g + 4.8, 2.4, 2.4, 0.25, P["madeira"], 0.04)
    for sx, sy, lx, ly in ((0, -1, 2.4, 0.12), (0, 1, 2.4, 0.12), (-1, 0, 0.12, 2.4), (1, 0, 0.12, 2.4)):
        bx("vigia_guarda", tx + sx * 1.15, ty + sy * 1.15, g + 5.05, lx, ly, 0.8, tora, 0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cil("vigia_esteio", tx + sx * 1.05, ty + sy * 1.05, g + 5.05, 0.08, 1.6, P["madeira"], 6)
    piramide("vigia_teto", tx, ty, g + 6.6, 2.4, 2.4, 1.4, P["telhado"], 0.25)
    tocha(P, tx - 0.8, ty - 0.8, g + 5.05, 0.9)
    # casa-forte: térreo de pedra em blocos e sobrado de madeira saliente, telhado em pirâmide
    kx, ky = -0.6, 2.2
    top = bloco_pedra(P, "forte", kx, ky, g, 6.6, 5.6, 3.6, rng, "fd", dens=0.35, friso=False)
    bx("sobrado_viga", kx, ky, top, 7.3, 6.3, 0.3, P["madeira"], 0.04)
    bx("sobrado", kx, ky, top + 0.3, 7.1, 6.1, 2.5, tora, 0.05)
    for u in (-3.5, -1.2, 1.2, 3.5):
        cx("esteio", (kx + u, ky - 3.07, top + 1.55), (0.26, 0.12, 2.5), P["madeira"], 0.02)
    for v in (-2.9, 0, 2.9):
        cx("esteio", (kx + 3.57, ky + v, top + 1.55), (0.12, 0.26, 2.5), P["madeira"], 0.02)
    for u in (-2.35, 0, 2.35):
        janela_arco(P, kx + u, ky - 3.05, top + 1.45, 0.6, 0.7, "x", -1, moldura=False)
    for v in (-1.45, 1.45):
        janela_arco(P, kx + 3.55, ky + v, top + 1.45, 0.6, 0.7, "y", 1, moldura=False)
    zt = top + 2.8
    piramide("forte_teto", kx, ky, zt, 7.1, 6.1, 3.2, P["telhado"], 0.5)
    esfera("forte_bola", (kx, ky, zt + 3.2), 0.22, P["ouro"], 8, 5)
    bandeira(P, kx, ky, zt + 3.2, 2.2, rz=0.4)
    portao_arco(P, kx, ky - 2.8, g, 1.5, 1.5, prof=0.5)
    estandarte(P, kx - 2.2, ky - 2.85, g + 3.2, 1.0, 1.9)
    estandarte(P, kx + 2.2, ky - 2.85, g + 3.2, 1.0, 1.9)
    for i in range(3):
        bx("degrau", kx, ky - 3.1 - i * 0.45 - 0.2, g, 2.4, 0.5, 0.3 * (3 - i), P["pedra3"], 0.03)
    # alpendre de lenha à esquerda, fogueira, caixotes e barris
    bx("alpendre", -6.6, 3.4, g, 3.2, 3.6, 2.0, tora, 0.05)
    duas_aguas("alpendre_teto", -6.6, 3.4, g + 2.0, 3.2, 3.6, 1.1, P["telhado"], 0.25, eixo="y")
    for i in range(6):
        a = i / 6 * math.tau
        cx("fogueira_pedra", (4.0 + math.cos(a) * 0.75, -2.6 + math.sin(a) * 0.75, g + 0.15), (0.4, 0.4, 0.3),
           P["pedra2"], 0.06)
    esfera("fogueira_fogo", (4.0, -2.6, g + 0.45), 0.42, P["luz"], 10, 6)
    for i, (x, y) in enumerate(((5.9, 2.2), (6.7, 3.0), (6.1, 3.3))):
        cx("caixote", (x, y, g + 0.4 + (0.8 if i == 2 else 0)), (0.8, 0.8, 0.8), tora, 0.05, rot=(0, 0, i * 0.5))
    for x, y in ((-5.8, -3.6), (-5.1, -4.1)):
        cil("barril", x, y, g, 0.38, 0.95, P["madeira"], 10, 0.03)
        cil("barril_aro", x, y, g + 0.6, 0.4, 0.1, P["ouro"], 10)
    # trilha de pedras do portão até a casa-forte
    for i in range(5):
        cx("laje", (rng.uniform(-0.3, 0.3), -6.4 + i * 1.1, g + 0.05), (1.0, 0.8, 0.1), P["pedra3"], 0.03,
           rot=(0, 0, rng.uniform(-0.4, 0.4)))
    return juntar(nome)


# ---------------------------------------------------------------- faixa 2: castelinho de pedra
def predio_hq_2(nome="predio_hq_2"):
    P = paleta()
    rng = rng_de(nome)
    z0 = terraco(P, 20.6, 17.4, 0.5)
    bx("patio", 0, 0.2, z0 - 0.08, 16.4, 12.6, 0.1, P["pedra3"], 0.02)
    X, YF, YB = 8.6, -6.8, 6.9
    h = 2.6
    muralha(P, -X, -2.4, YF, z0, h, 1.0, rng, "x", -1)
    muralha(P, 2.4, X, YF, z0, h, 1.0, rng, "x", -1)
    muralha(P, -X, X, YB, z0, h, 1.0, rng, "x", 1, blocos=False)
    muralha(P, YF, YB, -X, z0, h, 1.0, rng, "y", -1, blocos=False)
    muralha(P, YF, YB, X, z0, h, 1.0, rng, "y", 1)
    for sx in (-1, 1):
        torre_redonda(P, sx * X, YF, z0, 1.55, 5.0, teto_alt=3.0, janelas=1, mastro=1.5 if sx > 0 else 0)
        torre_redonda(P, sx * X, YB, z0, 1.25, 4.2, teto_alt=2.4, janelas=0, mastro=0)
    # portaria simples com portão em arco e ameias
    top = bloco_pedra(P, "portaria", 0, YF, z0, 5.0, 2.2, 4.0, rng, "fd", dens=0.3, quinas=False)
    portao_arco(P, 0, YF - 1.1, z0, 2.0, 1.7, prof=0.6)
    parapeito(P, 0, YF, top, 5.0, 2.2, 0.7, "fd")
    for s in (-1, 1):
        tocha(P, s * 1.9, YF - 1.7, z0, 1.3)
    # torre de menagem: três andares com blocos, guaritas, janelas acesas e telhado de duas águas
    ky = 2.4
    top = bloco_pedra(P, "menagem", 0, ky, z0, 8.4, 6.0, 6.6, rng, "fd", dens=0.32)
    janelas_arco(P, -3.0, 3.0, 3, ky - 3.0, z0 + 4.6, 0.65, 1.0)
    for u in (-2.8, 2.8):
        janela_arco(P, u, ky - 3.0, z0 + 2.1, 0.6, 0.9)
    janelas_arco(P, ky - 2.0, ky + 2.0, 2, 4.2, z0 + 4.6, 0.65, 1.0, "y", 1)
    portao_arco(P, 0, ky - 3.0, z0, 1.5, 1.7, prof=0.5)
    for i in range(3):
        bx("degrau", 0, ky - 3.2 - i * 0.45 - 0.2, z0, 2.4, 0.5, 0.25 * (3 - i), P["pedra3"], 0.03)
    estandarte(P, -1.6, ky - 3.08, z0 + 3.5, 0.9, 1.6)
    estandarte(P, 1.6, ky - 3.08, z0 + 3.5, 0.9, 1.6)
    parapeito(P, 0, ky, top, 8.4, 6.0, 0.7, "fdet")
    duas_aguas("menagem_teto", 0, ky, top, 6.6, 4.6, 2.8, P["telhado"], 0.2, eixo="x")
    for s in (-1, 1):
        esfera("teto_bola", (s * 3.55, ky, top + 2.8), 0.2, P["ouro"], 8, 5)
        guarita(P, s * 4.25, ky - 3.0, top - 1.2, 0.7, 1.7)
    bandeira(P, 0, ky, top + 2.8, 2.4, rz=0.4)
    # pátio: canteiros, poço e barris
    for s in (-1, 1):
        canteiro(P, s * 5.2, -3.8, z0, 3.0, 1.4)
    cil("poco", -5.4, 4.6, z0, 0.7, 0.8, P["pedra2"], 10, 0.03)
    cil("poco_agua", -5.4, 4.6, z0 + 0.55, 0.5, 0.2, P["telhado"], 10)
    duas_aguas("poco_teto", -5.4, 4.6, z0 + 1.9, 1.4, 1.2, 0.6, P["telhado"], 0.1, eixo="x")
    for s in (-1, 1):
        cil("poco_esteio", -5.4 + s * 0.6, 4.6, z0 + 0.6, 0.06, 1.3, P["madeira"], 6)
    # escadinha do terraço até a portaria
    escadaria(P, 0, -8.5, 0, z0, 3.0, 0.5, -1, guardas=False)
    return juntar(nome)


# ---------------------------------------------------------------- faixa 3: castelo
def predio_hq_3(nome="predio_hq_3"):
    P = paleta()
    rng = rng_de(nome)
    z0 = terraco(P, 20.6, 17.6, 1.0)
    bx("patio", 0, 0.3, z0 - 0.08, 16.0, 12.6, 0.1, P["pedra3"], 0.02)
    X, YF, YB = 8.6, -6.4, 7.2
    h = 2.9
    muralha(P, -X, -3.4, YF, z0, h, 1.1, rng, "x", -1)
    muralha(P, 3.4, X, YF, z0, h, 1.1, rng, "x", -1)
    muralha(P, -X, X, YB, z0, h, 1.1, rng, "x", 1, blocos=False)
    muralha(P, YF, YB, -X, z0, h, 1.1, rng, "y", -1, blocos=False)
    muralha(P, YF, YB, X, z0, h, 1.1, rng, "y", 1)
    for sx in (-1, 1):
        torre_redonda(P, sx * X, YF, z0, 1.6, 5.4, teto_alt=3.4, janelas=2, mastro=1.5)
        torre_redonda(P, sx * X, YB, z0, 1.4, 5.0, teto_alt=3.0, janelas=0, mastro=0)
    portaria(P, 0, YF, z0, 4.4, 4.2, 2.2, rng, r_torre=1.0, h_torre=5.0, mastro=0, banner=False)
    # torre de menagem com torre quadrada central
    ky = 2.6
    top = bloco_pedra(P, "menagem", 0, ky, z0, 10.6, 6.4, 6.8, rng, "fd", dens=0.3)
    janelas_arco(P, -4.2, 4.2, 4, ky - 3.2, z0 + 4.3, 0.65, 1.1)
    for u in (-3.4, 3.4):
        janela_arco(P, u, ky - 3.2, z0 + 1.9, 0.65, 1.0)
    janelas_arco(P, ky - 2.2, ky + 2.2, 2, 5.3, z0 + 4.3, 0.65, 1.1, "y", 1)
    portao_arco(P, 0, ky - 3.2, z0, 1.7, 1.9, prof=0.5)
    for s in (-1, 1):
        estandarte(P, s * 1.9, ky - 3.28, z0 + 3.6, 1.0, 1.9)
    parapeito(P, 0, ky, top, 10.6, 6.4, 0.7, "fdet")
    for s in (-1, 1):
        guarita(P, s * 5.35, ky - 3.2, top - 1.3, 0.75, 1.8)
        duas_aguas("ala_teto", s * 3.6, ky, top, 3.0, 5.0, 2.0, P["telhado"], 0.15, eixo="y")
    tz = top
    top2 = bloco_pedra(P, "torre", 0, ky + 0.2, tz, 4.2, 4.2, 5.2, rng, "fd", dens=0.25, quinas=True)
    janela_arco(P, 0, ky + 0.2 - 2.1, tz + 2.3, 0.8, 1.3)
    janela_arco(P, 0, 2.1, tz + 2.3, 0.8, 1.3, "y", 1)
    parapeito(P, 0, ky + 0.2, top2, 4.2, 4.2, 0.6, "fdet")
    piramide("torre_teto", 0, ky + 0.2, top2 + 0.2, 3.4, 3.4, 3.4, P["telhado"], 0.3)
    esfera("torre_bola", (0, ky + 0.2, top2 + 3.6), 0.25, P["ouro"], 8, 5)
    bandeira(P, 0, ky + 0.2, top2 + 3.6, 2.6, rz=0.4)
    # jardim do pátio: canteiros dos dois lados do caminho e topiarias
    for s in (-1, 1):
        canteiro(P, s * 4.6, -3.6, z0, 3.6, 1.6)
        topiaria(P, s * 2.1, -1.8, z0, 0.9)
    escadaria(P, 0, -8.5, 0, z0, 3.6, 0.38, -1)
    return juntar(nome)


# ---------------------------------------------------------------- faixa 4: grande castelo
def predio_hq_4(nome="predio_hq_4"):
    P = paleta()
    rng = rng_de(nome)
    z0 = terraco(P, 20.8, 17.8, 1.2)
    bx("patio", 0, 0.3, z0 - 0.08, 16.0, 12.8, 0.1, P["pedra3"], 0.02)
    X, YF, YB = 8.7, -6.5, 7.3
    h = 3.0
    muralha(P, -X, -3.7, YF, z0, h, 1.1, rng, "x", -1)
    muralha(P, 3.7, X, YF, z0, h, 1.1, rng, "x", -1)
    muralha(P, -X, X, YB, z0, h, 1.1, rng, "x", 1, blocos=False)
    muralha(P, YF, YB, -X, z0, h, 1.1, rng, "y", -1, blocos=False)
    muralha(P, YF, YB, X, z0, h, 1.1, rng, "y", 1)
    for sx in (-1, 1):
        torre_redonda(P, sx * X, YF, z0, 1.7, 6.0, teto_alt=3.8, janelas=2, mastro=1.5)
        torre_redonda(P, sx * X, YB, z0, 1.6, 6.4, teto_alt=3.8, janelas=1, mastro=1.3)
    portaria(P, 0, YF, z0, 4.6, 4.4, 2.3, rng, r_torre=1.1, h_torre=5.4, mastro=0, banner=False)
    # palácio: corpo central, alas e torre de menagem redonda alta com cúpula cônica
    ky = 2.8
    top = bloco_pedra(P, "palacio", 0, ky, z0, 7.4, 6.4, 8.2, rng, "fd", dens=0.28)
    janelas_arco(P, -2.6, 2.6, 3, ky - 3.2, z0 + 5.6, 0.7, 1.3)
    janelas_arco(P, -2.6, 2.6, 2, ky - 3.2, z0 + 2.4, 0.7, 1.1)
    portao_arco(P, 0, ky - 3.2, z0, 1.8, 2.0, prof=0.5)
    estandarte(P, 0, ky - 3.28, top - 0.4, 1.2, 1.6)
    parapeito(P, 0, ky, top, 7.4, 6.4, 0.7, "fdet")
    for s in (-1, 1):
        ax = s * 5.6
        atop = bloco_pedra(P, "ala", ax, ky + 0.6, z0, 3.8, 5.2, 6.0, rng, "fd", dens=0.28)
        janelas_arco(P, ax - 1.0, ax + 1.0, 2, ky + 0.6 - 2.6, z0 + 3.6, 0.6, 1.0)
        duas_aguas("ala_teto", ax, ky + 0.6, atop, 3.8, 5.2, 2.0, P["telhado"], 0.2, eixo="y")
        esfera("ala_bola", (ax, ky + 0.6 - 2.8, atop + 2.0), 0.18, P["ouro"], 8, 5)
        estandarte(P, ax, ky + 0.6 - 2.68, atop - 0.6, 1.0, 1.5)
        guarita(P, s * 3.7, ky - 3.2, top - 1.4, 0.75, 1.9)
    janelas_arco(P, ky - 1.6, ky + 2.6, 2, 7.5, z0 + 3.6, 0.6, 1.0, "y", 1)
    # torre de menagem redonda
    cz = top
    r = 2.3
    cil("donjon", 0, ky + 0.4, cz, r, 6.4, P["pedra"], 16, 0.03)
    for zz in (cz + 2.0, cz + 4.3):
        cil("donjon_fiada", 0, ky + 0.4, zz, r + 0.06, 0.22, P["pedra2"], 16)
    janelas_torre(P, 0, ky + 0.4, r, cz + 3.2, 3)
    zt = cz + 6.4
    cil("donjon_misula", 0, ky + 0.4, zt - 0.5, r, 0.5, P["pedra2"], 16, r2=r + 0.35)
    cil("donjon_parapeito", 0, ky + 0.4, zt, r + 0.38, 0.6, P["pedra"], 16, 0.03)
    cil("donjon_friso", 0, ky + 0.4, zt + 0.14, r + 0.41, 0.14, P["ouro"], 16)
    telhado_conico(P, 0, ky + 0.4, zt + 0.6, r + 0.25, 5.6, 16, mastro=2.8)
    # jardim com chafariz e canteiros
    chafariz(P, 0, -2.6, z0, 1.2)
    for s in (-1, 1):
        canteiro(P, s * 4.5, -3.8, z0, 3.4, 1.5)
        topiaria(P, s * 2.3, -4.2, z0, 0.9)
        topiaria(P, s * 2.3, -1.0, z0, 0.9)
    escadaria(P, 0, -8.6, 0, z0, 4.0, 0.36, -1)
    return juntar(nome)


# ---------------------------------------------------------------- faixa 5: cidadela
def predio_hq_5(nome="predio_hq_5"):
    P = paleta()
    rng = rng_de(nome)
    z0 = terraco(P, 21.0, 18.0, 1.2)
    bx("patio", 0, 0.3, z0 - 0.08, 16.2, 13.0, 0.1, P["pedra3"], 0.02)
    X, YF, YB = 8.8, -6.6, 7.4
    h = 3.1
    muralha(P, -X, -3.9, YF, z0, h, 1.1, rng, "x", -1)
    muralha(P, 3.9, X, YF, z0, h, 1.1, rng, "x", -1)
    muralha(P, -X, X, YB, z0, h, 1.1, rng, "x", 1, blocos=False)
    muralha(P, YF, YB, -X, z0, h, 1.1, rng, "y", -1, blocos=False)
    muralha(P, YF, YB, X, z0, h, 1.1, rng, "y", 1)
    for sx in (-1, 1):
        torre_redonda(P, sx * X, YF, z0, 1.8, 6.6, teto_alt=4.2, janelas=2, mastro=1.6, cintas=2)
        torre_redonda(P, sx * X, YB, z0, 1.7, 7.0, teto_alt=4.2, janelas=1, mastro=1.4, cintas=2)
    portaria(P, 0, YF, z0, 5.0, 4.6, 2.3, rng, r_torre=1.15, h_torre=5.6, mastro=0, banner=False)
    # segundo terraço (o palácio fica mais alto) com escadinha
    z1 = z0 + 0.9
    tronco("terraco2", 0, 3.0, z0, 15.0, 8.6, 14.6, 8.2, 0.9, P["pedra2"], 0.05)
    bx("terraco2_borda", 0, 3.0, z1 - 0.2, 14.8, 8.4, 0.3, P["pedra3"], 0.04)
    escadaria(P, 0, -1.3, z0, z1, 3.0, 0.4, -1, guardas=False)
    # palácio
    ky = 3.4
    top = bloco_pedra(P, "palacio", 0, ky, z1, 8.0, 6.2, 8.2, rng, "fd", dens=0.26)
    janelas_arco(P, -2.8, 2.8, 3, ky - 3.1, z1 + 5.8, 0.7, 1.35)
    janelas_arco(P, -2.8, 2.8, 2, ky - 3.1, z1 + 2.5, 0.7, 1.15)
    portao_arco(P, 0, ky - 3.1, z1, 1.9, 2.1, prof=0.5)
    janelas_arco(P, ky - 2.0, ky + 2.0, 2, 4.0, z1 + 5.8, 0.65, 1.2, "y", 1)
    parapeito(P, 0, ky, top, 8.0, 6.2, 0.7, "fdet")
    for s in (-1, 1):
        ax = s * 5.9
        atop = bloco_pedra(P, "ala", ax, ky + 0.4, z1, 3.8, 5.4, 6.4, rng, "fd", dens=0.26)
        janelas_arco(P, ax - 1.0, ax + 1.0, 2, ky + 0.4 - 2.7, z1 + 4.2, 0.6, 1.05)
        janelas_arco(P, ax - 1.0, ax + 1.0, 2, ky + 0.4 - 2.7, z1 + 1.9, 0.6, 0.95)
        duas_aguas("ala_teto", ax, ky + 0.4, atop, 3.8, 5.4, 2.2, P["telhado"], 0.2, eixo="y")
        esfera("ala_bola", (ax, ky + 0.4 - 2.9, atop + 2.2), 0.2, P["ouro"], 8, 5)
        estandarte(P, ax, ky + 0.4 - 2.78, atop - 0.7, 1.0, 1.7)
        guarita(P, s * 4.0, ky - 3.1, top - 1.4, 0.8, 2.0)
    janelas_arco(P, ky - 1.8, ky + 2.6, 2, 7.8, z1 + 4.2, 0.6, 1.05, "y", 1)
    # torre central alta: base quadrada, tambor octogonal com colunas douradas, cúpula dourada e lanterna
    cy = ky + 0.3
    t1 = bloco_pedra(P, "torre", 0, cy, top, 5.0, 5.0, 6.6, rng, "fd", dens=0.22)
    janela_arco(P, 0, cy - 2.5, top + 2.4, 0.9, 1.6)
    janela_arco(P, 2.5, cy, top + 2.4, 0.9, 1.6, "y", 1)
    estandarte(P, 0, cy - 2.56, t1 - 0.4, 1.5, 2.0)
    for qx in (-1, 1):
        guarita(P, qx * 2.55, cy - 2.55, t1 - 1.2, 0.65, 1.6)
    cil("tambor_base", 0, cy, t1, 2.5, 0.4, P["pedra3"], 8, 0.03)
    cil("tambor", 0, cy, t1 + 0.4, 2.15, 2.2, P["pedra"], 8, 0.03)
    for i in range(8):
        a = (i + 0.5) / 8 * math.tau
        cil("tambor_coluna", math.cos(a) * 2.2, cy + math.sin(a) * 2.2, t1 + 0.4, 0.15, 2.2, P["ouro"], 8)
    for i in range(4):
        a = -math.pi / 2 + (i - 1.5) * 0.78
        px, py = math.cos(a) * 2.12, cy + math.sin(a) * 2.12
        import bpy
        from castelo import girar_novos
        antes = set(bpy.context.scene.objects)
        janela_arco(P, px, py, t1 + 1.4, 0.5, 0.9, "x", -1, moldura=False)
        girar_novos(antes, px, py, a + math.pi / 2)
    cil("tambor_cornija", 0, cy, t1 + 2.6, 2.45, 0.3, P["pedra3"], 8, 0.03)
    cil("tambor_friso", 0, cy, t1 + 2.5, 2.28, 0.12, P["ouro"], 8)
    esfera("cupula", (0, cy, t1 + 2.9), 2.25, P["ouro"], 20, 10, meia=True)
    zl = t1 + 2.9 + 2.2
    cil("lanterna", 0, cy, zl - 0.1, 0.55, 0.9, P["pedra3"], 8)
    for i in range(4):
        a = i / 4 * math.tau - math.pi / 4
        cx("lanterna_luz", (math.cos(a) * 0.55, cy + math.sin(a) * 0.55, zl + 0.35), (0.12, 0.34, 0.5), P["luz"], 0,
           rot=(0, 0, a))
    cil("lanterna_teto", 0, cy, zl + 0.8, 0.7, 0.7, P["ouro"], 8, r2=0.05)
    esfera("lanterna_bola", (0, cy, zl + 1.55), 0.2, P["ouro"], 8, 5)
    bandeira(P, 0, cy, zl + 1.6, 2.6, larg=1.9, rz=0.4)
    # jardins: chafariz, canteiros, topiarias e tochas
    chafariz(P, 0, -3.6, z0, 1.1)
    for s in (-1, 1):
        canteiro(P, s * 4.7, -4.2, z0, 3.2, 1.4)
        canteiro(P, s * 4.7, -2.0, z0, 3.2, 1.2)
        topiaria(P, s * 2.0, -5.2, z0, 0.85)
        topiaria(P, s * 1.9, -1.9, z0, 0.85)
        tocha(P, s * 1.9, -1.0, z1 - 0.9, 1.6)
    escadaria(P, 0, -8.7, 0, z0, 4.4, 0.36, -1)
    return juntar(nome)


MODELOS = {
    "predio_hq_1": predio_hq_1,
    "predio_hq_2": predio_hq_2,
    "predio_hq_3": predio_hq_3,
    "predio_hq_4": predio_hq_4,
    "predio_hq_5": predio_hq_5,
}
