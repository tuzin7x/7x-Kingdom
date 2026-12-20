# 7x Kingdom — estilo comum dos pontos do mapa-múndi (coleta, acampamentos inimigos, vilarejo), na mesma
# linguagem dos prédios (predios/_estilo.py): cartoon 3D caprichado, chanfros, pedra clara com remates
# dourados, cores vivas e silhuetas fortes. O arquivo começa com "_" para o modelos.py não carregá-lo
# como grupo de modelos.
#   - ilha_coleta: "bolo" de três camadas (barranco de terra, grama e meio-fio de pedra clara com quatro
#     tachas douradas) com o pátio na cor do recurso; pedras e moitas floridas em volta. Igual ao chão que o
#     jogo monta por código (WorldArt.pad), para o modelo e o fallback combinarem.
#   - chao_inimigo: terra queimada com aro vermelho vivo contornado de escuro (lido como hostil de longe).
#   - mastro_inimigo: mastro escuro com pomo dourado (o jogo pendura o estandarte vermelho).
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import cilindro, coluna, esfera, mat  # noqa: E402
from predios._estilo import bx, cx  # noqa: E402

PEDRA = "#dcc8a0"  # mesma pedra clara do castelo do QG (Castle.luau / predios)
OURO = "#f0c04a"


def materiais_base(patio):
    """Materiais do chão de um ponto de coleta (5): terra, grama, pedra, ouro e pátio."""
    return {
        "terra": mat("terra", "#7a5536", 1.0),
        "grama": mat("grama", "#74b04a", 0.9),
        "pedra": mat("pedra", PEDRA, 0.85),
        "ouro": mat("ouro", OURO, 0.3, 0.9),
        "patio": mat("patio", patio, 0.95),
    }


def ilha_coleta(B, raio=7.5, seed=1, flores=None):
    """Chão de um ponto de coleta. B = materiais_base(). Devolve a altura do pátio (z do topo)."""
    rng = random.Random(seed)
    lados = 24 if raio < 9 else 32
    um_seg(coluna("ilha_terra", 0, 0, 0, raio, 0.36, B["terra"], lados, bevel=0.08, raio2=raio - 0.22))
    um_seg(coluna("ilha_grama", 0, 0, 0.3, raio - 0.18, 0.18, B["grama"], lados, bevel=0.06))
    # meio-fio de pedra clara: blocos chanfrados em anel, tachas douradas nos quatro pontos cardeais
    R = raio - 0.62
    n = max(22, round(3 * raio))
    for i in range(n):
        a = (i + 0.5) / n * math.tau
        comp = math.tau * R / n - 0.1
        cx("meio_fio", (math.cos(a) * R, math.sin(a) * R, 0.6), (0.62, comp, 0.32), B["pedra"], 0.07,
           rot=(0, 0, a), seg=1)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        esfera("tacha", (math.cos(a) * R, math.sin(a) * R, 0.8), 0.2, B["ouro"], 8, 5)
    zt = 0.66
    um_seg(coluna("patio", 0, 0, 0.4, R - 0.3, zt - 0.4, B["patio"], lados, bevel=0.04))
    # pedras e moitas na beira da grama
    folha = mat("folha", "#4f8f3a", 0.9)
    flor = flores or mat("flor", "#ff7aa8", 0.6)
    for i in range(6):
        a = i / 6 * math.tau + rng.uniform(-0.2, 0.2) + 0.3
        r = raio - 0.1
        x, y = math.cos(a) * r, math.sin(a) * r
        if i % 2 == 0:
            esfera("seixo", (x, y, 0.36), rng.uniform(0.38, 0.52), B["pedra"], 8, 5).scale = (1.2, 1, 0.75)
        else:
            esfera("moita", (x, y, 0.62), 0.55, folha, 9, 6)
            esfera("moita", (x + 0.35 * math.cos(a + 1.6), y + 0.35 * math.sin(a + 1.6), 0.52), 0.4, folha, 8, 5)
            if i != 3:
                esfera("flor", (x, y, 1.12), 0.15, flor, 6, 4)
    return zt


def um_seg(o):
    """Chanfro de um segmento só (poupa triângulos nos discos grandes)."""
    for md in o.modifiers:
        md.segments = 1
    return o


def chao_inimigo(raio=7.5, seed=3):
    """Terra queimada com aro vermelho vivo contornado de escuro e borrões de cinza. Devolve o z do topo."""
    rng = random.Random(seed)
    contorno = mat("aro_escuro", "#3b1612", 0.9)
    aro = mat("aro_vivo", "#d32f2f", 0.6)
    terra = mat("terra_queimada", "#5b4636", 1.0)
    um_seg(coluna("aro_escuro", 0, 0, 0, raio, 0.16, contorno, 28, bevel=0.05))
    um_seg(coluna("aro", 0, 0, 0.04, raio - 0.25, 0.26, aro, 28, bevel=0.08))
    um_seg(coluna("terra", 0, 0, 0.06, raio - 1.05, 0.28, terra, 28, bevel=0.06))
    cinza = mat("cinza", "#3e3a36", 1.0)
    for i in range(4):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.3, 0.6) * raio
        r = rng.uniform(0.6, 1.1)
        coluna("cinza", math.cos(a) * d, math.sin(a) * d, 0.3, r, 0.05, cinza, 10, bevel=0)
    return 0.34


def mastro_inimigo(x, y, z0, alt, escuro, ouro):
    """Mastro vazio com base de pedras e pomo dourado (o jogo pendura o estandarte vermelho)."""
    coluna("mastro_base", x, y, z0, 0.38, 0.32, escuro, 8, bevel=0.04, raio2=0.28)
    coluna("mastro", x, y, z0 + 0.3, 0.1, alt, escuro, 8, bevel=0)
    esfera("mastro_pomo", (x, y, z0 + 0.3 + alt + 0.15), 0.28, ouro, 10, 6)


def tacha_ouro(x, y, z, ouro, r=0.18):
    esfera("tacha", (x, y, z), r, ouro, 10, 6)


def pas_moinho(x, y, z, comp, vela, vara, ouro, n=4, rot0=0.3):
    """Pás de moinho viradas para -Y em volta do cubo (x, y, z): vara de madeira e vela clara."""
    cilindro("eixo", (x, y + 0.3, z), 0.22, 0.9, vara, 10, rot=(math.pi / 2, 0, 0), bevel=0.02)
    esfera("cubo", (x, y - 0.25, z), 0.34, ouro, 12, 8)
    for i in range(n):
        a = rot0 + i / n * math.tau
        ca, sa = math.cos(a), math.sin(a)
        L = comp
        cx("vara", (x + ca * L / 2, y - 0.3, z + sa * L / 2), (L, 0.12, 0.14), vara, 0.02, rot=(0, -a, 0))
        cx("vela", (x + ca * (L * 0.58), y - 0.36, z + sa * (L * 0.58)), (L * 0.72, 0.06, 0.9), vela, 0.03,
           rot=(0, -a, 0))


def caixa_tampa(nome, x, y, z0, s, m, faixa, rz=0.0):
    """Caixote chanfrado com cintas (faixa)."""
    bx(nome, x, y, z0, s, s, s, m, 0.06, rz=rz, seg=2)
    for f in (0.2, 0.8):
        cx(nome + "_cinta", (x, y, z0 + s * f), (s + 0.04, s + 0.04, 0.1), faixa, 0.0, rot=(0, 0, rz))
