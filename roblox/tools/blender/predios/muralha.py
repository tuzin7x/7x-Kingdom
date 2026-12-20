# 7x Kingdom — muralha da cidade em peças (estilo castelo de castelo.py): o jogo põe "muralha_reta" em pedaços
# de 16 studs ao longo de cada lance, "muralha_torre" nos cantos e no meio dos lances e "muralha_portao" no
# portão leste (CityScene.luau). Medidas iguais às da muralha por código (o cerco e os guardas usam):
# muralha de 4,2 × 7 com o caminho de ronda em 7,55; torres do portão com topo em 12,8; viga do portão em 11,7.
# Frente (lado de fora) em -Y.
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import cilindro, juntar, malha  # noqa: E402
from castelo import (_normais, ameias_lin, blocos_face, bx, cil, cx, estandarte, janela_arco,  # noqa: E402
                     paleta, rng_de, telhado_conico, tocha, torre_redonda, tronco)


def muralha_reta(nome="muralha_reta"):
    """Pedaço reto de 16 studs (ao longo de X): talude, corpo em blocos, fiada, friso dourado, caminho de
    ronda com ameias por fora e parapeito por dentro, estandarte no meio da face de fora."""
    P = paleta()
    rng = rng_de(nome)
    L = 16.0
    tronco("talude", 0, -0.2, 0, L, 5.6, L, 4.6, 1.6, P["pedra2"], 0.05)
    bx("muro", 0, 0, 0, L, 4.2, 7.0, P["pedra"], 0.05)
    blocos_face(P, -L / 2, L / 2, 1.7, 6.2, -2.1, rng, "x", -1, 0.3)
    blocos_face(P, -L / 2, L / 2, 1.7, 6.2, 2.1, rng, "x", 1, 0.25)
    for s in (-1, 1):
        cx("fiada", (0, s * 2.12, 4.2), (L, 0.16, 0.35), P["pedra2"], 0.02)
        cx("friso", (0, s * 2.2, 6.55), (L, 0.1, 0.22), P["ouro"], 0)
    bx("ronda", 0, 0, 6.85, L, 4.9, 0.7, P["pedra3"], 0.05)
    ameias_lin(P, -L / 2 + 0.2, -1.95, L / 2 - 0.2, -1.95, 7.55, tam=2.0, alt=1.4, passo=4.0, prof=1.0)
    bx("parapeito", 0, 2.05, 7.55, L, 0.7, 0.8, P["pedra"], 0.04)
    estandarte(P, 0, -2.1, 6.3, 2.2, 3.4)
    estandarte(P, 0, 2.1, 6.3, 2.2, 3.4, n=1)
    return juntar(nome)


def muralha_torre(nome="muralha_torre"):
    """Torre redonda de canto: talude, corpo com fiadas e janelas acesas, mata-cães com friso dourado,
    terraço com ameias e uma torrinha de telhado cônico do lado de fora (as sirenes ficam do lado de dentro)."""
    P = paleta()
    r, h = 7.5, 13.0
    cil("talude", 0, 0, 0, r + 1.2, 1.2, P["pedra2"], 20, 0.04)
    cil("talude2", 0, 0, 1.2, r + 0.6, 1.0, P["pedra2"], 20, 0.03, r2=r)
    cil("corpo", 0, 0, 2.2, r, h - 2.2, P["pedra"], 20, 0.03)
    for zf in (h * 0.36, h * 0.68):
        cil("fiada", 0, 0, zf, r + 0.1, 0.4, P["pedra2"], 20)
    cil("misula", 0, 0, h - 0.6, r, 0.6, P["pedra2"], 20, r2=r + 0.7)
    cil("terraco", 0, 0, h, r + 0.7, 1.2, P["pedra3"], 20, 0.04)
    cil("friso", 0, 0, h + 0.15, r + 0.73, 0.3, P["ouro"], 20)
    for i in range(10):
        a = (i + 0.5) / 10 * math.tau
        cx("ameia", (math.cos(a) * (r + 0.1), math.sin(a) * (r + 0.1), h + 2.0), (1.8, 1.8, 1.6), P["pedra"], 0.06,
           rot=(0, 0, a))
    import bpy
    from castelo import girar_novos
    for a in (-math.pi / 2, -math.pi / 2 + 0.9, math.pi / 2):
        px, py = math.cos(a) * (r - 0.02), math.sin(a) * (r - 0.02)
        antes = set(bpy.context.scene.objects)
        janela_arco(P, px, py, h * 0.55, 1.1, 1.8, "x", -1)
        girar_novos(antes, px, py, a + math.pi / 2)
    # torrinha do lado de fora (-Y)
    torre_redonda(P, 0, -2.8, h + 1.2, 2.1, 3.4, lados=12, teto_alt=5.2, janelas=1, mastro=2.4, cintas=1)
    return juntar(nome)


def muralha_portao(nome="muralha_portao"):
    """Portão: duas torres quadradas em blocos com torrinhas cônicas nas quinas de fora, viga com brasão e
    ameias, arco de aduelas com tímpanos, estandartes e tochas. Vão de 16 studs ao longo de X."""
    P = paleta()
    rng = rng_de(nome)
    for s in (-1, 1):
        tx = s * 9.5
        bx("torre_base", tx, 0, 0, 6.4, 8.4, 1.6, P["pedra2"], 0.08)
        bx("torre", tx, 0, 0, 5.0, 7.0, 12.0, P["pedra"], 0.06)
        blocos_face(P, tx - 2.5, tx + 2.5, 1.7, 11.0, -3.5, rng, "x", -1, 0.35)
        blocos_face(P, tx - 2.5, tx + 2.5, 1.7, 11.0, 3.5, rng, "x", 1, 0.3)
        cx("fiada", (tx, 0, 4.2), (5.2, 7.2, 0.35), P["pedra2"], 0.02)
        cx("friso", (tx, 0, 11.1), (5.3, 7.3, 0.25), P["ouro"], 0)
        bx("torre_topo", tx, 0, 12.0, 5.8, 7.8, 0.8, P["pedra3"], 0.05)
        ameias_lin(P, tx - 1.8, -3.5, tx + 1.8, -3.5, 12.8, tam=1.2, alt=1.2, passo=1.8, prof=0.8)
        # torrinha na quina de fora
        qx = tx + s * 2.3
        cil("guarita_misula", qx, -3.6, 10.2, 0.3, 1.4, P["pedra2"], 10, r2=0.9)
        cil("guarita", qx, -3.6, 11.6, 0.9, 2.4, P["pedra"], 10)
        telhado_conico(P, qx, -3.6, 14.0, 1.05, 2.4, 10)
        janela_arco(P, tx - s * 0.9, -3.5, 8.8, 0.9, 1.5)
        janela_arco(P, tx, 3.5, 8.8, 0.9, 1.5, n=1)
        estandarte(P, tx + s * 0.5, -3.55, 9.6, 2.6, 4.6)
        tocha(P, tx - s * 3.2, -4.6, 0, 2.6)
        tocha(P, tx - s * 3.2, 4.6, 0, 2.2)
    # viga com friso e brasão, ameias por fora
    bx("viga", 0, 0, 9.5, 22.0, 4.0, 2.2, P["pedra2"], 0.05)
    cx("viga_friso", (0, 0, 9.62), (22.0, 4.2, 0.25), P["ouro"], 0)
    ameias_lin(P, -8.4, -1.85, 8.4, -1.85, 11.7, tam=1.1, alt=0.7, passo=2.8, prof=0.5)
    cilindro("brasao", (0, -2.1, 10.6), 0.85, 0.3, P["ouro"], 16, rot=(math.radians(90), 0, 0), bevel=0)
    cilindro("brasao_miolo", (0, -2.22, 10.6), 0.6, 0.2, P["telhado"], 16, rot=(math.radians(90), 0, 0), bevel=0)
    # arco segmentado sob a viga (dos dois lados) e tímpanos
    R = 12.2
    cy = 9.5 - R
    amax = math.asin(8 / R)
    for fy in (-1.9, 1.9):
        for i in range(7):
            a = -amax + (i + 0.5) / 7 * amax * 2
            xx, zz = math.sin(a) * (R + 0.4), cy + math.cos(a) * (R + 0.4)
            m = P["ouro"] if i == 3 else (P["pedra3"] if i % 2 == 0 else P["pedra2"])
            cx("aduela", (xx, fy, zz), (2.2, 0.6, 0.9), m, 0.04, rot=(0, a, 0))
    for s in (-1, 1):
        vs = []
        for yy in (-2.0, 2.0):
            vs += [(s * 8.0, yy, 6.9), (s * 8.0, yy, 9.5), (s * 1.8, yy, 9.5)]
        fs = [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]
        _normais(malha("timpano", vs, fs, P["pedra"], (0, 0, 0), 0.0, 0.0))
    return juntar(nome)


MODELOS = {"muralha_reta": muralha_reta, "muralha_torre": muralha_torre, "muralha_portao": muralha_portao}
