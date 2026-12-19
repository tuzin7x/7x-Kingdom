# 7x Kingdom — prédios de serviço por faixa de nível: o jogo procura predio_<tipo>_<faixa> e cai no
# predio_<tipo> genérico (servicos.py) se não achar. Aqui ficam a versão do começo (faixa 1, níveis 1–4) e a
# do fim (faixa 5, nível 20+) do hospital, do centro de pesquisa, do depósito e da embaixada; a versão
# genérica continua valendo para as faixas do meio. Cada um ocupa o mesmo lote do genérico (14 × 14 studs;
# o laboratório tem 12 × 14). Frente em -Y (ver base.py).
# Sem textos, bandeiras ou símbolos nacionais/religiosos (nada de cruz: o hospital usa faixas vermelhas lisas).
import math
import os
import sys

import bpy

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(AQUI))
sys.path.insert(0, AQUI)
from base import (aplicar, bloco, cilindro, coluna, esfera, juntar, mat, telhado, telhado4)  # noqa: E402
from economia import cerca, tubo  # noqa: E402
from economia_niveis import anel, telhado_x  # noqa: E402
from qg_niveis import (arvore, balaustrada, barra, bx, coluna_classica, cx, fonte, montar,  # noqa: E402
                       poste_luz, sacos)
from servicos import barril, caixote, maca  # noqa: E402

RX = math.pi / 2  # gira um cilindro para deitar o eixo em Y (rot=(RX, 0, 0)) ou em X (rot=(0, RX, 0))


# ---------------------------------------------------------------- ajudantes deste arquivo
def aro(nome, pos, R, r, m, eixo="x", seg=16):
    """Anel (toro) de raio R e espessura r: aro de roda de madeira, boia, anel de bobina."""
    rot = (0, RX, 0) if eixo == "x" else ((RX, 0, 0) if eixo == "y" else (0, 0, 0))
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=seg, minor_segments=4,
                                     location=pos, rotation=rot)
    o = bpy.context.object
    o.name = nome
    return aplicar(o, m, 0)


def roda_raios(x, y, z, R, madeira, ferro, eixo="x", n=6):
    """Roda de carroça: aro, cubo e raios (eixo da roda em X ou Y)."""
    aro("roda_aro", (x, y, z), R, 0.07, madeira, eixo)
    rot_cubo = (0, RX, 0) if eixo == "x" else (RX, 0, 0)
    cilindro("roda_cubo", (x, y, z), 0.13, 0.22, ferro, 8, rot=rot_cubo, bevel=0)
    for k in range(n // 2):
        a = k / (n // 2) * math.pi
        if eixo == "x":
            cx("roda_raio", (x, y, z), (0.05, R * 2 - 0.1, 0.07), madeira, 0, rot=(a, 0, 0))
        else:
            cx("roda_raio", (x, y, z), (R * 2 - 0.1, 0.05, 0.07), madeira, 0, rot=(0, a, 0))


def barraca(x, y, z0, sx, sy, parede, alt, lona, faixa, poste, corda, eixo="y", porta=None, escuro=None):
    """Barraca de lona: paredes baixas, telhado de duas águas, faixa lisa em volta e na cumeeira, mastros nas
    pontas e cordas esticadas até estacas. eixo = direção da cumeeira. porta='frente' abre um vão na face -Y."""
    bx("barraca_base", x, y, z0, sx + 0.2, sy + 0.2, 0.06, lona, 0.02)
    bloco("barraca_parede", x, y, z0, sx, sy, parede, lona, 0.05)
    bx("barraca_faixa", x, y, z0 + parede * 0.42, sx + 0.04, sy + 0.04, 0.24, faixa, 0.01)
    zt = z0 + parede
    if eixo == "y":
        telhado("barraca_teto", x, y, zt, sx, sy, alt, lona, beiral=0.18)
        cx("barraca_cumeeira", (x, y, zt + alt + 0.02), (0.36, sy + 0.42, 0.1), faixa, 0.02)
        pontas = [(x, y - sy / 2 - 0.18), (x, y + sy / 2 + 0.18)]
        fora = [(x, y - sy / 2 - 1.1), (x, y + sy / 2 + 1.1)]
    else:
        telhado("barraca_teto", x, y, zt, sy, sx, alt, lona, rz=RX, beiral=0.18)
        cx("barraca_cumeeira", (x, y, zt + alt + 0.02), (sx + 0.42, 0.36, 0.1), faixa, 0.02)
        pontas = [(x - sx / 2 - 0.18, y), (x + sx / 2 + 0.18, y)]
        fora = [(x - sx / 2 - 1.1, y), (x + sx / 2 + 1.1, y)]
    for (px, py), (fx, fy) in zip(pontas, fora):
        coluna("barraca_mastro", px, py, z0, 0.06, parede + alt + 0.45, poste, 6, bevel=0)
        esfera("barraca_pomo", (px, py, zt + alt + 0.5), 0.09, poste, 6, 4)
        barra("barraca_corda", (px, py, zt + alt + 0.3), (fx, fy, z0 + 0.05), 0.02, corda, 4)
        bx("barraca_estaca", fx, fy, z0, 0.1, 0.1, 0.25, poste, 0)
    if porta == "frente" and escuro is not None:
        yf = y - sy / 2
        h = parede + (alt * 0.55 if eixo == "y" else 0)
        cx("barraca_vao", (x, yf - 0.02, z0 + h / 2), (0.9, 0.06, h), escuro, 0)
        for s in (-1, 1):
            # abas amarradas para os lados
            cx("barraca_aba", (x + s * 0.55, yf - 0.1, z0 + h * 0.45), (0.4, 0.08, h * 0.9), lona, 0.02,
               rot=(0, s * 0.12, s * 0.5))


def ambulancia(branco, faixa, vidro, escuro, luz, s=1.0):
    """Ambulância moderna (furgão) na origem, de frente para -Y: baú alto, cabine, faixa lisa e giroflex."""
    cx("amb_bau", (0, 0.5 * s, 1.35 * s), (1.9 * s, 2.7 * s, 1.9 * s), branco, 0.12, seg=2)
    cx("amb_cabine", (0, -1.25 * s, 1.05 * s), (1.85 * s, 1.1 * s, 1.3 * s), branco, 0.12, seg=2)
    cx("amb_capo", (0, -2.0 * s, 0.72 * s), (1.8 * s, 0.6 * s, 0.65 * s), branco, 0.1)
    cx("amb_parabrisa", (0, -1.78 * s, 1.35 * s), (1.6 * s, 0.08 * s, 0.6 * s), vidro, 0.02, rot=(-0.3, 0, 0))
    for sx in (-1, 1):
        cx("amb_vidro_lado", (sx * 0.93 * s, -1.25 * s, 1.35 * s), (0.04, 0.7 * s, 0.45 * s), vidro, 0)
        cx("amb_farol", (sx * 0.62 * s, -2.31 * s, 0.82 * s), (0.36 * s, 0.05, 0.22 * s), luz, 0)
        for sy in (-1.45, 1.15):
            cilindro("amb_roda", (sx * 0.86 * s, sy * s, 0.42 * s), 0.42 * s, 0.32 * s, escuro, 10,
                     rot=(0, RX, 0), bevel=0.04)
    cx("amb_faixa", (0, 0.0, 0.95 * s), (1.94 * s, 5.0 * s, 0.26 * s), faixa, 0.02)
    cx("amb_faixa_alta", (0, 0.5 * s, 1.95 * s), (1.94 * s, 2.74 * s, 0.14 * s), faixa, 0.0)
    cx("amb_giroflex", (0, -1.25 * s, 1.78 * s), (1.0 * s, 0.32 * s, 0.18 * s), faixa, 0.04)
    cx("amb_para_choque", (0, -2.32 * s, 0.45 * s), (1.85 * s, 0.12 * s, 0.22 * s), escuro, 0.03)
    cx("amb_porta_tras", (0, 1.87 * s, 1.3 * s), (0.04, 0.04, 1.6 * s), escuro, 0)


def prato(nome, pos, R, prof, m, rot, aneis=4, lados=18, esp=0.12):
    """Prato parabólico côncavo (antena, radiotelescópio): boca de raio R virada para +Z antes de girar."""
    vs = [(0.0, 0.0, 0.0)]
    for i in range(1, aneis + 1):
        r = R * i / aneis
        z = prof * (i / aneis) ** 2
        for k in range(lados):
            a = k / lados * math.tau
            vs.append((math.cos(a) * r, math.sin(a) * r, z))
    fs = [(0, 1 + (k + 1) % lados, 1 + k) for k in range(lados)]
    for i in range(aneis - 1):
        b0, b1 = 1 + i * lados, 1 + (i + 1) * lados
        for k in range(lados):
            k2 = (k + 1) % lados
            fs.append((b0 + k, b0 + k2, b1 + k2, b1 + k))
    me = bpy.data.meshes.new(nome)
    me.from_pydata(vs, [], fs)
    me.update()
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    o.location = pos
    o.rotation_euler = rot
    bpy.context.view_layer.objects.active = o
    sol = o.modifiers.new("espessura", "SOLIDIFY")
    sol.thickness = esp
    sol.offset = -1
    return aplicar(o, m, 0)


def cupula_fatia(nome, pos, raio, m, manter, seg=20, aneis=10):
    """Cúpula (meia esfera) só com os vértices em que manter(x, y, z) é verdadeiro (coordenadas locais):
    serve para uma cúpula de vidro aberta na frente, mostrando o que tem dentro."""
    import bmesh
    o = esfera(nome, pos, raio, m, seg, aneis, meia=True)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    apagar = [v for v in bm.verts if not manter(v.co.x, v.co.y, v.co.z)]
    bmesh.ops.delete(bm, geom=apagar, context="VERTS")
    bm.to_mesh(o.data)
    bm.free()
    sol = o.modifiers.new("espessura", "SOLIDIFY")
    sol.thickness = 0.08
    return o


# ================================================================ Hospital
def predio_hospital_1():
    """Faixa 1: hospital de campanha — barracas brancas com faixa vermelha lisa, macas e carroça-ambulância."""
    terra = mat("terra", "#a08560", 1.0)
    lona = mat("lona_branca", "#f1eee4", 0.9)
    vermelho = mat("vermelho", "#d9332b", 0.55)
    madeira = mat("madeira", "#7a5230", 0.8)
    ferro = mat("ferro", "#2f3236", 0.5, 0.5)
    verde = mat("verde", "#5a8a3c", 0.95)
    saco = mat("saco", "#c9b583", 1.0)
    oliva = mat("oliva", "#5d6640", 0.8)

    z0 = 0.3
    bloco("chao", 0, 0, 0, 14, 14, z0, terra, 0.12)

    # ---- barraca-enfermaria grande ao fundo (cumeeira em X) com vestíbulo na frente
    wx, wy, wsx, wsy = -0.6, 3.7, 10.0, 4.4
    barraca(wx, wy, z0, wsx, wsy, 1.3, 2.1, lona, vermelho, madeira, ferro, eixo="x")
    # janelas com a aba enrolada em cima, nas duas laterais compridas
    for s in (-1, 1):
        for jx in (-3.6, -1.9, 1.9, 3.6):
            yj = wy + s * (wsy / 2 + 0.03)
            cx("janela_vao", (wx + jx, yj, z0 + 0.75), (0.9, 0.05, 0.5), ferro, 0)
            cilindro("aba_enrolada", (wx + jx, yj + s * 0.06, z0 + 1.08), 0.09, 1.0, lona, 8, rot=(0, RX, 0), bevel=0)
    # vestíbulo (barraquinha que sai da porta, cumeeira em Y) com a entrada virada para a rua
    barraca(wx, wy - wsy / 2 - 0.75, z0, 2.0, 1.6, 1.3, 1.3, lona, vermelho, madeira, ferro, eixo="y",
            porta="frente", escuro=ferro)
    # passarela de tábuas até o vestíbulo
    for i in range(11):
        cx("tabua", (wx, -6.6 + i * 0.62, z0 + 0.04), (1.3, 0.5, 0.08), madeira, 0.02)

    # ---- barraca menor (triagem) à esquerda, porta para a frente
    barraca(-4.7, -2.2, z0, 3.0, 3.6, 1.0, 1.6, lona, vermelho, madeira, ferro, eixo="y", porta="frente",
            escuro=ferro)

    # ---- macas: duas no chão na frente da enfermaria, uma no cavalete
    maca(-2.4, -0.4, z0, lona, ferro, rz=RX)
    maca(1.6, -0.6, z0, lona, ferro, rz=math.radians(84))
    maca(-4.7, -5.4, z0, lona, ferro, rz=RX)
    for k, sx in enumerate((-2.4, 1.6)):
        # travesseiro e cobertor vermelho lisos sobre a maca
        cx("travesseiro", (sx - 0.75, -0.4 - k * 0.2 + k * 0.02, z0 + 0.7), (0.32, 0.55, 0.12), lona, 0.04)
        cx("cobertor", (sx + 0.25, -0.4 - k * 0.12, z0 + 0.68), (1.1, 0.76, 0.08), vermelho, 0.02,
           rot=(0, 0, math.radians(84) - RX if k else 0))

    # ---- carroça-ambulância de duas rodas, toldo branco com faixa vermelha, varais para a rua
    def carroca():
        bx("carroca_chassi", 0, 0, 0.72, 1.5, 2.7, 0.18, madeira, 0.03)
        bx("carroca_caixa", 0, 0, 0.9, 1.5, 2.7, 0.8, oliva, 0.05)
        for sy in (-0.9, 0, 0.9):
            cx("carroca_ripa", (0, sy, 1.3), (1.56, 0.1, 0.8), madeira, 0)
        cilindro("carroca_toldo", (0, 0.05, 1.7), 0.76, 2.5, lona, 14, rot=(RX, 0, 0), bevel=0.03)
        cilindro("carroca_faixa", (0, 0.05, 1.7), 0.79, 0.45, vermelho, 14, rot=(RX, 0, 0), bevel=0)
        cilindro("carroca_boca", (0, -1.21, 1.7), 0.64, 0.04, ferro, 14, rot=(RX, 0, 0), bevel=0)
        for sx in (-1, 1):
            roda_raios(sx * 0.9, 0.2, 0.8, 0.74, madeira, ferro, "x")
            barra("varal", (sx * 0.45, -1.3, 0.85), (sx * 0.4, -3.1, 0.55), 0.05, madeira, 6)
        cx("varal_trave", (0, -2.7, 0.62), (0.9, 0.08, 0.08), madeira, 0)
        barra("carroca_pe", (0, 1.25, 0.75), (0, 1.35, 0.0), 0.05, madeira, 6)
    montar(carroca, 4.5, -2.3, z0, 0.0)

    # ---- varal de lençóis entre a enfermaria e a carroça
    for vx in (2.2, 6.3):
        coluna("varal_poste", vx, 0.6, z0, 0.06, 1.9, madeira, 6, bevel=0)
    barra("varal_fio", (2.2, 0.6, z0 + 1.8), (6.3, 0.6, z0 + 1.8), 0.015, ferro, 4)
    for k, lx in enumerate((2.8, 3.75, 4.7, 5.65)):
        cx("lencol", (lx, 0.6, z0 + 1.35), (0.8, 0.04, 0.9 - (k % 2) * 0.15), lona if k != 2 else vermelho, 0)

    # ---- caixa-d'água de madeira sobre pernas (fundo à direita)
    tx, ty = 5.9, 5.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            barra("perna", (tx + sx * 0.55, ty + sy * 0.55, z0), (tx + sx * 0.4, ty + sy * 0.4, z0 + 2.2), 0.06, madeira, 6)
    bx("plataforma", tx, ty, z0 + 2.2, 1.3, 1.3, 0.12, madeira, 0.02)
    coluna("tonel", tx, ty, z0 + 2.32, 0.6, 1.0, madeira, 12, bevel=0.03)
    for dz in (0.2, 0.8):
        coluna("tonel_aro", tx, ty, z0 + 2.32 + dz, 0.62, 0.06, ferro, 12, bevel=0)
    coluna("torneira_cano", tx - 0.4, ty - 0.4, z0 + 0.4, 0.04, 1.9, ferro, 6, bevel=0)
    bx("balde", tx - 0.4, ty - 0.55, z0, 0.3, 0.3, 0.3, ferro, 0.03)
    # lenha empilhada
    for i in range(3):
        for j in range(3 - i):
            cilindro("lenha", (5.9, 2.4 + (j - (2 - i) / 2) * 0.32, z0 + 0.16 + i * 0.28), 0.15, 1.2, madeira, 6,
                     rot=(0, RX, 0), bevel=0)

    # ---- suprimentos: caixotes oliva com faixa vermelha e barris d'água
    for (cx_, cy_, cz, rz) in ((-1.6, -4.7, 0, 0.1), (-0.6, -5.0, 0, -0.15), (-1.15, -4.85, 1, 0.3)):
        bx("caixa_med", cx_, cy_, z0 + cz * 0.7, 0.9, 0.7, 0.7, oliva, 0.04, rz=rz)
        bx("caixa_med_faixa", cx_, cy_, z0 + cz * 0.7 + 0.25, 0.94, 0.74, 0.18, vermelho, 0.0, rz=rz)
    barril(-6.2, 0.6, z0, oliva, ferro)
    barril(-6.2, 1.6, z0, oliva, ferro)
    # mesa de curativos com bacias, ao lado da triagem
    bx("mesa", -2.6, -2.9, z0 + 0.75, 1.6, 0.8, 0.08, madeira, 0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx("mesa_pe", -2.6 + sx * 0.7, -2.9 + sy * 0.32, z0, 0.08, 0.08, 0.75, madeira, 0)
    coluna("bacia", -3.0, -2.9, z0 + 0.83, 0.25, 0.12, lona, 10, bevel=0.02, raio2=0.18)
    coluna("bacia", -2.3, -2.9, z0 + 0.83, 0.2, 0.18, ferro, 10, bevel=0.02)

    # ---- fogueira com caldeirão no tripé
    fx, fy = 1.4, -4.6
    for k in range(8):
        a = k / 8 * math.tau
        esfera("pedra_fogo", (fx + math.cos(a) * 0.5, fy + math.sin(a) * 0.5, z0 + 0.05), 0.15, ferro, 6, 4)
    for k in range(3):
        a = k / 3 * math.tau
        barra("tripe", (fx + math.cos(a) * 0.65, fy + math.sin(a) * 0.65, z0), (fx, fy, z0 + 1.5), 0.04, madeira, 5)
        cilindro("tora", (fx, fy, z0 + 0.12), 0.08, 0.8, madeira, 6, rot=(0, RX, a), bevel=0)
    coluna("caldeirao", fx, fy, z0 + 0.55, 0.3, 0.4, ferro, 10, bevel=0.03, raio2=0.34)

    # ---- sacos de areia na beira esquerda e lanternas em postes
    sacos(-6.4, -6.4, -6.4, -3.8, z0, saco, 2)
    sacos(-6.4, -6.4, -3.6, -6.4, z0, saco, 2)
    sacos(2.6, -6.5, 6.4, -6.5, z0, saco, 1)
    for (px, py) in ((-2.0, 1.0), (3.0, -5.4)):
        coluna("poste", px, py, z0, 0.06, 2.4, madeira, 6, bevel=0)
        cx("braco", (px + 0.2, py, z0 + 2.35), (0.45, 0.06, 0.06), madeira, 0)
        cx("lanterna", (px + 0.38, py, z0 + 2.1), (0.22, 0.22, 0.32), vermelho, 0.02)

    # ---- capim e arbustos
    for (sx, sy, r) in ((-6.2, 6.2, 0.6), (-5.4, 6.4, 0.45), (6.4, -4.2, 0.5), (-6.3, -1.6, 0.45), (0.6, 6.5, 0.4)):
        esfera("arbusto", (sx, sy, z0 + r * 0.6), r, verde, 8, 5)
    return juntar("predio_hospital_1")


def predio_hospital_5():
    """Faixa 5: hospital grande e moderno — torre com heliponto, duas alas, átrio de vidro, ambulâncias e jardim."""
    branco = mat("branco", "#f4f2ec", 0.8)
    concreto = mat("concreto", "#b9b4a6", 0.9)
    vermelho = mat("vermelho", "#d9332b", 0.55)
    vidro = mat("vidro", "#7fb7c9", 0.2, 0.2)
    escuro = mat("escuro", "#2c2f33", 0.6, 0.4)
    verde = mat("verde", "#4f7a3a", 0.95)
    asfalto = mat("asfalto", "#5a5d62", 0.9)
    luz = mat("luz", "#ffd76a", 0.4, emissao=1.2)

    z0 = 0.4
    bloco("piso", 0, 0, 0, 14, 14, z0, concreto, 0.1)

    def fachada_vidro(x, y, w, d, z, n_and, h_and, faixa_topo=True):
        """Corpo branco com faixas de vidro corridas em cada andar e montantes na frente."""
        bloco("corpo", x, y, z, w, d, n_and * h_and, branco, 0.08)
        for k in range(n_and):
            zf = z + k * h_and + 0.75
            bx("vidro_faixa", x, y, zf, w + 0.1, d + 0.1, h_and - 1.25, vidro, 0.02)
            n = max(2, int(w / 1.1))
            for i in range(n + 1):
                cx("montante", (x - w / 2 + 0.15 + i * (w - 0.3) / n, y - d / 2 - 0.07, zf + (h_and - 1.25) / 2),
                   (0.1, 0.08, h_and - 1.25), branco, 0)
        zt = z + n_and * h_and
        bx("platibanda", x, y, zt, w + 0.3, d + 0.3, 0.45, branco, 0.05)
        if faixa_topo:
            bx("faixa_topo", x, y, zt + 0.1, w + 0.34, d + 0.34, 0.2, vermelho, 0.0)
        bx("laje", x, y, zt, w - 0.3, d - 0.3, 0.5, concreto, 0.02)
        bx("rodape", x, y, z, w + 0.2, d + 0.2, 0.45, concreto, 0.03)
        return zt + 0.5

    # ---- alas laterais (três andares) e torre central (quatro andares)
    zala = 0
    for s in (-1, 1):
        zala = fachada_vidro(s * 4.7, 2.0, 4.0, 7.6, z0, 3, 2.5)
        # aparelhos no telhado das alas
        bx("ar_cond", s * 4.6, 4.2, zala, 1.6, 1.2, 0.7, concreto, 0.05)
        coluna("ventoinha", s * 4.6, 4.2, zala + 0.7, 0.4, 0.06, escuro, 10, bevel=0)
        bx("ar_cond", s * 4.6, 2.4, zala, 1.6, 1.2, 0.7, concreto, 0.05)
        coluna("ventoinha", s * 4.6, 2.4, zala + 0.7, 0.4, 0.06, escuro, 10, bevel=0)
        bx("casa_maquinas", s * 5.2, -0.4, zala, 1.6, 1.8, 1.2, branco, 0.05)
        cx("casa_maquinas_porta", (s * 5.2, -1.31, zala + 0.5), (0.6, 0.04, 0.9), escuro, 0)
    ztorre = fachada_vidro(0, 2.9, 5.6, 5.6, z0, 4, 2.6, faixa_topo=False)

    # ---- heliponto no alto da torre: plataforma escura, anel branco (sem letras) e luzes na borda
    bx("heli_pe", 0, 2.9, ztorre, 4.4, 4.4, 0.4, escuro, 0.03)
    zh = ztorre + 0.4
    bx("heli_laje", 0, 2.9, zh, 5.8, 5.8, 0.25, asfalto, 0.05)
    zh += 0.25
    coluna("heli_anel", 0, 2.9, zh, 2.3, 0.04, branco, 32, bevel=0)
    coluna("heli_miolo", 0, 2.9, zh, 1.95, 0.06, asfalto, 32, bevel=0)
    coluna("heli_centro", 0, 2.9, zh, 0.55, 0.08, vermelho, 20, bevel=0)
    for k in range(12):
        a = k / 12 * math.tau
        coluna("heli_luz", math.cos(a) * 2.65, 2.9 + math.sin(a) * 2.65, zh, 0.1, 0.14, luz, 6, bevel=0)
    # guarda-corpo em volta e farol de sinalização no canto
    for s in (-1, 1):
        cx("heli_guarda", (s * 2.95, 2.9, zh + 0.3), (0.06, 5.9, 0.06), escuro, 0)
        cx("heli_guarda", (0, 2.9 + s * 2.95, zh + 0.3), (5.9, 0.06, 0.06), escuro, 0)
    coluna("farol_mastro", 2.6, 5.5, zh, 0.06, 1.5, escuro, 6, bevel=0)
    coluna("farol", 2.6, 5.5, zh + 1.5, 0.16, 0.3, vermelho, 8, bevel=0)
    esfera("farol_luz", (2.6, 5.5, zh + 1.9), 0.13, luz, 8, 5)
    # escada de acesso do telhado ao heliponto (lado de trás)
    for i in range(4):
        bx("heli_degrau", -1.8, 5.95, ztorre - 0.5 + i * 0.28, 1.0, 0.3, 0.12, escuro, 0)

    # ---- átrio de vidro na frente da torre com marquise vermelha sobre a entrada das ambulâncias
    bloco("atrio", 0, -0.55, z0, 5.2, 1.9, 3.4, vidro, 0.03)
    bx("atrio_teto", 0, -0.55, z0 + 3.4, 5.6, 2.2, 0.3, branco, 0.04)
    for i in range(6):
        cx("atrio_montante", (-2.5 + i, -1.52, z0 + 1.7), (0.1, 0.08, 3.4), branco, 0)
    cx("porta", (0, -1.53, z0 + 1.1), (1.6, 0.06, 2.2), escuro, 0)
    cx("marquise", (0, -2.7, z0 + 3.05), (6.4, 2.8, 0.22), vermelho, 0.05)
    cx("marquise_borda", (0, -4.08, z0 + 3.05), (6.4, 0.1, 0.36), branco, 0.02)
    for sx in (-2.9, 2.9):
        coluna("pilar_marquise", sx, -3.8, z0, 0.12, 2.95, escuro, 8, bevel=0)

    # ---- pista em U para as ambulâncias, canteiro central redondo com árvore
    bx("pista", 0, -4.4, z0, 9.6, 4.4, 0.04, asfalto, 0.0)
    for s in (-1, 1):
        bx("pista_lado", s * 3.4, -6.4, z0, 2.4, 1.2, 0.04, asfalto, 0.0)
        for i in range(3):
            cx("faixa_pista", (s * 3.4, -5.3 - i * 0.55, z0 + 0.05), (0.15, 0.32, 0.02), branco, 0)
    # faixa de pedestre na saída e canteiro baixo no meio do U
    for i in range(5):
        cx("faixa_zebra", (-1.6 + i * 0.8, -6.7, z0 + 0.05), (0.45, 0.6, 0.02), branco, 0)
    bx("canteiro_borda", 2.0, -2.9, z0, 1.6, 1.3, 0.3, concreto, 0.03)
    bx("canteiro", 2.0, -2.9, z0 + 0.3, 1.4, 1.1, 0.06, verde, 0)
    for dx in (-0.4, 0.4):
        esfera("arbusto", (2.0 + dx, -2.9, z0 + 0.6), 0.38, verde, 8, 5)

    # ---- ambulâncias: uma sob a marquise, outra estacionada na lateral
    montar(lambda: ambulancia(branco, vermelho, vidro, escuro, luz, 0.85), -1.0, -4.9, z0, math.radians(90))
    montar(lambda: ambulancia(branco, vermelho, vidro, escuro, luz, 0.85), 3.6, -4.85, z0, 0.0)

    # ---- jardins nas pontas da frente: grama, árvores, sebes e bancos
    for s in (-1, 1):
        bx("jardim", s * 5.95, -4.7, z0, 2.1, 4.6, 0.12, verde, 0.03)
        arvore(s * 5.9, -3.4, z0, escuro, verde, 0.85)
        bx("sebe", s * 5.95, -6.75, z0, 2.0, 0.5, 0.7, verde, 0.15)
        bx("banco", s * 5.6, -5.4, z0 + 0.35, 0.5, 1.2, 0.1, branco, 0.02)
        bx("banco_pe", s * 5.6, -5.4, z0, 0.4, 0.9, 0.35, escuro, 0.02)
        poste_luz(s * 4.4, -6.6, z0, escuro, luz, escuro, alt=2.6)
    # sebe no fundo
    bx("sebe", 0, 6.65, z0, 13.4, 0.6, 0.8, verde, 0.18)
    return juntar("predio_hospital_5")


# ================================================================ Centro de pesquisa
def predio_lab_1():
    """Faixa 1: oficina-laboratório de tijolo com chaminé, bancada ao ar livre e uma bobina de faíscas."""
    pedra = mat("pedra", "#8f8a7e", 0.95)
    tijolo = mat("tijolo", "#a5523a", 0.85)
    madeira = mat("madeira", "#6e4a2c", 0.8)
    telha = mat("ardosia", "#4a5560", 0.7)
    cobre = mat("cobre", "#c47c3e", 0.35, 0.8)
    escuro = mat("escuro", "#2b3036", 0.6, 0.3)
    arco = mat("arco", "#a6ecff", 0.3, emissao=2.5)
    janela_m = mat("janela", "#ffcf73", 0.4, emissao=0.8)

    z0 = 0.3
    bloco("piso", 0, 0, 0, 12, 14, z0, pedra, 0.1)
    # lajotas soltas no pátio (desenho de calçamento)
    for i in range(5):
        for j in range(3):
            if (i + j) % 2 == 0:
                cx("lajota", (-4.2 + j * 1.3 + (i % 2) * 0.6, -6.2 + i * 1.1, z0 + 0.03), (1.0, 0.8, 0.08), pedra, 0.03)

    # ---- oficina de tijolo (cumeeira em X), embasamento de pedra e cunhais
    ox, oy, ow, od, oh = -1.5, 2.8, 7.2, 5.0, 3.0
    bloco("embasamento", ox, oy, z0, ow + 0.24, od + 0.24, 0.45, pedra, 0.05)
    bloco("oficina", ox, oy, z0, ow, od, oh, tijolo, 0.05)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx("cunhal", ox + sx * ow / 2, oy + sy * od / 2, z0, 0.36, 0.36, oh, pedra, 0.03)
    bx("cinta", ox, oy, z0 + oh - 0.25, ow + 0.12, od + 0.12, 0.25, pedra, 0.02)
    telhado_x("telhado", ox, oy, z0 + oh, ow, od, 1.8, telha, tijolo, beiral=0.3)
    yf = oy - od / 2
    # porta de madeira com toldo, janelas acesas com verga em arco de tijolo claro
    cx("porta", (ox, yf - 0.05, z0 + 1.05), (1.2, 0.1, 2.1), madeira, 0.03)
    cx("porta_tabua", (ox, yf - 0.11, z0 + 1.05), (0.06, 0.04, 2.0), escuro, 0)
    cx("toldo", (ox, yf - 0.55, z0 + 2.45), (1.8, 1.1, 0.12), telha, 0.03, rot=(-0.3, 0, 0))
    for jx in (-3.5, -2.4, 0.6, 1.7):
        cx("janela", (ox + jx, yf - 0.04, z0 + 1.6), (0.7, 0.1, 1.1), janela_m, 0)
        cx("janela_cruz", (ox + jx, yf - 0.1, z0 + 1.6), (0.06, 0.04, 1.1), madeira, 0)
        cx("janela_trav", (ox + jx, yf - 0.1, z0 + 1.75), (0.7, 0.04, 0.06), madeira, 0)
        cx("verga", (ox + jx, yf - 0.08, z0 + 2.25), (0.9, 0.14, 0.2), pedra, 0.02)
        cx("peitoril", (ox + jx, yf - 0.1, z0 + 1.0), (0.85, 0.2, 0.08), pedra, 0.02)
    for sx in (-1, 1):
        for jy in (-1.0, 1.0):
            cx("janela", (ox + sx * (ow / 2 + 0.03), oy + jy, z0 + 1.6), (0.1, 0.7, 1.1), janela_m, 0)
            cx("verga", (ox + sx * (ow / 2 + 0.05), oy + jy, z0 + 2.25), (0.14, 0.9, 0.2), pedra, 0.02)
    # claraboia no telhado e para-raios de cobre na cumeeira
    cx("claraboia", (ox - 1.6, oy - 1.2, z0 + oh + 1.0), (1.4, 1.2, 0.1), janela_m, 0.02, rot=(-0.62, 0, 0))
    coluna("para_raios", ox - 3.2, oy, z0 + oh + 1.9, 0.04, 1.3, cobre, 6, bevel=0)
    esfera("para_raios_bola", (ox - 3.2, oy, z0 + oh + 3.25), 0.12, cobre, 8, 5)
    # chaminé alta de tijolo com coroa
    chx, chy = ox + 2.4, oy + 1.4
    bloco("chamine", chx, chy, z0, 1.0, 1.0, 7.2, tijolo, 0.04)
    for zc in (z0 + 4.6, z0 + 6.6):
        bx("chamine_anel", chx, chy, zc, 1.16, 1.16, 0.2, pedra, 0.02)
    bx("chamine_coroa", chx, chy, z0 + 7.2, 1.25, 1.25, 0.3, pedra, 0.03)
    bx("chamine_boca", chx, chy, z0 + 7.48, 0.6, 0.6, 0.06, escuro, 0)
    for k in range(3):
        esfera("fumaca", (chx + 0.2 + k * 0.35, chy + 0.1 * k, z0 + 8.0 + k * 0.55), 0.35 + k * 0.1, pedra, 8, 5)

    # ---- alpendre lateral de madeira com dínamo e volante (correia até a parede)
    ax, ay = 3.6, 3.2
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx("alpendre_pilar", ax + sx * 1.1, ay + sy * 1.8, z0, 0.18, 0.18, 2.4 if sy > 0 else 2.0, madeira, 0.02)
    cx("alpendre_teto", (ax, ay, z0 + 2.3), (2.7, 4.2, 0.14), telha, 0.03, rot=(-0.1, 0, 0))
    bx("alpendre_fundo", ax, ay + 1.85, z0, 2.3, 0.12, 2.3, madeira, 0.02)
    bx("dinamo_base", ax, ay + 0.2, z0, 1.6, 1.0, 0.35, escuro, 0.03)
    cilindro("dinamo", (ax - 0.2, ay + 0.2, z0 + 0.85), 0.42, 0.9, cobre, 12, rot=(0, RX, 0), bevel=0.04)
    for dx in (-0.45, 0.05):
        cilindro("dinamo_aro", (ax - 0.2 + dx + 0.2, ay + 0.2, z0 + 0.85), 0.45, 0.08, escuro, 12, rot=(0, RX, 0), bevel=0)
    aro("volante", (ax + 0.65, ay + 0.2, z0 + 1.05), 0.62, 0.09, escuro, "x")
    for k in range(3):
        cx("volante_raio", (ax + 0.65, ay + 0.2, z0 + 1.05), (0.05, 1.2, 0.07), escuro, 0, rot=(k * math.pi / 3, 0, 0))
    barra("correia", (ax + 0.65, ay + 0.2, z0 + 1.65), (ox + ow / 2, ay - 0.6, z0 + 2.4), 0.03, escuro, 4)
    # rolo de fio e garrafões
    aro("rolo_fio", (ax - 0.6, ay - 1.2, z0 + 0.45), 0.36, 0.13, cobre, "y", 12)
    for k in range(3):
        coluna("garrafao", ax + 0.9, ay - 0.9 + k * 0.45, z0, 0.18, 0.9, cobre, 8, bevel=0.03, raio2=0.12)

    # ---- bancada ao ar livre: tampo, morsa, frascos que brilham, lampião e caixotes
    bx_, by_ = -3.7, -1.3
    bx("bancada", bx_, by_, z0 + 0.9, 2.8, 1.0, 0.12, madeira, 0.03)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx("bancada_pe", bx_ + sx * 1.25, by_ + sy * 0.38, z0, 0.12, 0.12, 0.9, madeira, 0)
    bx("bancada_prateleira", bx_, by_, z0 + 0.3, 2.6, 0.9, 0.08, madeira, 0)
    bx("morsa", bx_ - 1.0, by_ - 0.3, z0 + 1.02, 0.35, 0.3, 0.28, escuro, 0.03)
    for k, (dx, dy) in enumerate(((-0.3, 0.1), (0.05, -0.15), (0.35, 0.15), (0.7, -0.1))):
        coluna("frasco", bx_ + dx, by_ + dy, z0 + 1.02, 0.11, 0.32 if k % 2 else 0.22, arco, 8, bevel=0)
        coluna("frasco_tampa", bx_ + dx, by_ + dy, z0 + 1.02 + (0.32 if k % 2 else 0.22), 0.06, 0.08, escuro, 6, bevel=0)
    coluna("lampiao_pe", bx_ + 1.1, by_ + 0.25, z0 + 1.02, 0.04, 0.6, escuro, 6, bevel=0)
    esfera("lampiao", (bx_ + 1.1, by_ + 0.25, z0 + 1.7), 0.14, janela_m, 8, 5)
    aro("bancada_bobina", (bx_ + 0.4, by_ + 0.32, z0 + 1.16), 0.13, 0.06, cobre, "y", 10)
    for (cx_, cy_, cz, rz) in ((-5.2, -3.3, 0, 0.1), (-4.25, -3.4, 0, -0.1), (-4.8, -3.35, 1, 0.25)):
        caixote(cx_, cy_, z0 + cz * 0.85, 0.85, madeira, escuro, rz)
    for k in range(3):
        coluna("tambor", -5.3, 0.4 + k * 0.75, z0, 0.32, 0.95, escuro, 10, bevel=0.02)

    # ---- bobina de faíscas (aparelho de alta tensão) cercada, com raios até a haste de terra
    tx, ty = 2.6, -2.8
    bx("bobina_estrado", tx, ty, z0, 1.9, 1.9, 0.3, madeira, 0.04)
    for k in range(3):
        aro("bobina_primaria", (tx, ty, z0 + 0.5 + k * 0.16), 0.7, 0.05, cobre, "z", 16)
    coluna("bobina_base", tx, ty, z0 + 0.3, 0.45, 0.25, escuro, 12, bevel=0.03)
    coluna("bobina_tubo", tx, ty, z0 + 0.55, 0.24, 2.6, cobre, 12, bevel=0.02)
    for k in range(6):
        coluna("bobina_espira", tx, ty, z0 + 0.8 + k * 0.38, 0.26, 0.06, escuro, 12, bevel=0)
    aro("bobina_toroide", (tx, ty, z0 + 3.25), 0.5, 0.2, cobre, "z", 16)
    esfera("bobina_topo", (tx, ty, z0 + 3.3), 0.24, cobre, 10, 6)
    # haste de terra e raios em zigue-zague (brilham)
    hx, hy = 4.6, -4.6
    coluna("haste_terra", hx, hy, z0, 0.06, 2.2, cobre, 6, bevel=0)
    esfera("haste_bola", (hx, hy, z0 + 2.3), 0.22, cobre, 10, 6)
    for desvio in ((0.25, -0.15, 0.35), (-0.2, 0.25, -0.3)):
        pts = [(tx + 0.55, ty - 0.2, z0 + 3.3)]
        for i in range(1, 4):
            f = i / 4
            pts.append((tx + 0.55 + (hx - tx - 0.75) * f + desvio[i - 1] * 0.6,
                        ty - 0.2 + (hy - ty + 0.2) * f - desvio[i - 1] * 0.4,
                        z0 + 3.3 - (1.0) * f + desvio[(i) % 3] * 0.5))
        pts.append((hx - 0.15, hy + 0.1, z0 + 2.35))
        for a, b in zip(pts, pts[1:]):
            barra("raio", a, b, 0.07, arco, 4)
    # pequenas faíscas em volta do toroide
    for k in range(5):
        a = k / 5 * math.tau
        barra("faisca", (tx + math.cos(a) * 0.65, ty + math.sin(a) * 0.65, z0 + 3.3),
              (tx + math.cos(a + 0.4) * 1.05, ty + math.sin(a + 0.4) * 1.05, z0 + 3.55 + (k % 2) * 0.3), 0.05, arco, 4)
    # cerquinha de madeira em volta do aparelho, cabo até o alpendre
    cerca("cerquinha", tx - 1.6, ty - 1.6, tx + 1.6, ty - 1.6, z0, madeira, passo=0.8, alt=0.7)
    cerca("cerquinha", tx - 1.6, ty - 1.6, tx - 1.6, ty + 1.4, z0, madeira, passo=0.8, alt=0.7)
    tubo("cabo", (tx + 0.4, ty + 0.9, z0 + 0.05), (ax - 0.4, ay - 1.85, z0 + 0.05), 0.06, escuro, 6)

    # ---- cerca de tábuas no fundo e carrinho de mão
    cerca("cerca", -5.8, 6.7, 5.8, 6.7, z0, madeira, passo=1.0, alt=1.0)
    bx("carrinho", 0.3, -5.6, z0 + 0.4, 0.9, 1.2, 0.4, madeira, 0.03, rz=0.3)
    cilindro("carrinho_roda", (0.12, -6.2, z0 + 0.25), 0.25, 0.1, escuro, 10, rot=(0, RX, 0.3), bevel=0)
    for s in (-1, 1):
        barra("carrinho_cabo", (0.3 + s * 0.35, -5.2, z0 + 0.55), (0.62 + s * 0.35, -4.4, z0 + 0.7), 0.04, madeira, 5)
    return juntar("predio_lab_1")


def predio_lab_5():
    """Faixa 5: instituto de pesquisa — torre com observatório no telhado, anexo de vidro, radiotelescópio
    e núcleo de reator brilhando dentro de uma cúpula de contenção aberta na frente."""
    branco = mat("branco", "#e8edf0", 0.55)
    concreto = mat("concreto", "#6a7680", 0.85)
    vidro = mat("vidro", "#3f7fb8", 0.15, 0.3, emissao=0.6)
    metal = mat("metal", "#b4b9be", 0.35, 0.8)
    escuro = mat("escuro", "#2b3440", 0.6, 0.3)
    neon = mat("neon", "#5cff7a", 0.3, emissao=2.5)
    vermelho = mat("vermelho", "#e0392f", 0.4, emissao=1.5)
    amarelo = mat("amarelo", "#e2b84a", 0.5, 0.3)

    z0 = 0.4
    bloco("piso", 0, 0, 0, 12, 14, z0, concreto, 0.1)

    # ---- torre principal (três andares, faixas de vidro corridas)
    tx, ty, tw, td, th = -2.5, 3.5, 6.6, 5.8, 8.4
    bloco("torre", tx, ty, z0, tw, td, th, branco, 0.1)
    bx("rodape", tx, ty, z0, tw + 0.2, td + 0.2, 0.45, concreto, 0.04)
    for k in range(3):
        zf = z0 + 0.9 + k * 2.8
        bx("vidro_faixa", tx, ty, zf, tw + 0.1, td + 0.1, 1.5, vidro, 0.02)
        bx("vidro_parapeito", tx, ty, zf - 0.2, tw + 0.22, td + 0.22, 0.2, escuro, 0.02)
        for i in range(8):
            cx("montante", (tx - tw / 2 + 0.4 + i * (tw - 0.8) / 7, ty - td / 2 - 0.07, zf + 0.75), (0.12, 0.08, 1.5),
               branco, 0)
    zt = z0 + th
    bx("platibanda", tx, ty, zt, tw + 0.3, td + 0.3, 0.4, escuro, 0.04)
    bx("laje", tx, ty, zt, tw - 0.3, td - 0.3, 0.45, concreto, 0.02)
    zt += 0.45
    # observatório no telhado: tambor, cúpula com fenda e telescópio
    ox, oy = tx - 0.6, ty + 0.4
    coluna("obs_base", ox, oy, zt, 2.1, 1.6, branco, 22, bevel=0.04)
    coluna("obs_cinta", ox, oy, zt + 1.45, 2.25, 0.3, concreto, 22, bevel=0.03)
    esfera("obs_cupula", (ox, oy, zt + 1.75), 2.0, branco, 22, 11, meia=True)
    for k in range(6):
        a = math.radians(6 + k * 15)
        cx("obs_fenda", (ox, oy - 2.0 * math.cos(a), zt + 1.75 + 2.0 * math.sin(a)), (0.7, 0.1, 0.58), escuro, 0,
           rot=(-a, 0, 0))
    cilindro("telescopio", (ox, oy - 1.35, zt + 3.3), 0.26, 1.9, metal, 12, rot=(math.radians(-45), 0, 0))
    cilindro("telescopio_boca", (ox, oy - 2.0, zt + 3.95), 0.3, 0.2, escuro, 12, rot=(math.radians(-45), 0, 0), bevel=0)
    # mastro de antena com luz vermelha e aparelhos
    mx, my = tx + 2.4, ty + 1.9
    for k in range(3):
        lado = 0.8 - k * 0.22
        for sx in (-1, 1):
            for sy in (-1, 1):
                coluna("trelica", mx + sx * lado / 2, my + sy * lado / 2, zt + k * 1.2, 0.05, 1.2, metal, 6, bevel=0)
        bx("trelica_anel", mx, my, zt + k * 1.2 + 1.1, lado + 0.1, lado + 0.1, 0.1, metal, 0)
    coluna("antena", mx, my, zt + 3.6, 0.05, 1.3, metal, 6, bevel=0)
    esfera("luz", (mx, my, zt + 5.0), 0.2, vermelho, 10, 6)
    bx("ar_cond", tx + 2.2, ty - 1.8, zt, 1.4, 1.1, 0.6, concreto, 0.04)
    coluna("ventoinha", tx + 2.2, ty - 1.8, zt + 0.6, 0.36, 0.06, escuro, 10, bevel=0)

    # ---- anexo de vidro na frente da torre: caixa envidraçada com grade branca e laje saliente
    ax, ay, aw, ad, ah = -2.6, -1.5, 5.6, 3.2, 3.6
    bloco("anexo", ax, ay, z0, aw, ad, ah, vidro, 0.03)
    bx("anexo_teto", ax, ay - 0.2, z0 + ah, aw + 0.5, ad + 0.8, 0.3, branco, 0.04)
    for i in range(8):
        cx("anexo_montante", (ax - aw / 2 + i * aw / 7, ay - ad / 2 - 0.05, z0 + ah / 2), (0.12, 0.1, ah), branco, 0)
    for i in range(5):
        cx("anexo_montante", (ax - aw / 2 - 0.05, ay - ad / 2 + i * ad / 4, z0 + ah / 2), (0.1, 0.12, ah), branco, 0)
    for zf in (z0 + 1.2, z0 + 2.4):
        cx("anexo_travessa", (ax, ay - ad / 2 - 0.06, zf), (aw, 0.1, 0.1), branco, 0)
        cx("anexo_travessa", (ax - aw / 2 - 0.06, ay, zf), (0.1, ad, 0.1), branco, 0)
    # plantas/bancadas visíveis lá dentro (silhuetas escuras) e porta
    cx("porta", (ax + 1.2, ay - ad / 2 - 0.07, z0 + 1.0), (1.3, 0.06, 2.0), escuro, 0)
    for s in (-1, 1):
        coluna("anexo_pilar", ax + 1.2 + s * 0.9, ay - ad / 2 - 0.7, z0, 0.07, ah, escuro, 6, bevel=0)
    bx("degrau", ax + 1.2, ay - ad / 2 - 0.75, 0, 2.2, 0.8, z0 + 0.08, concreto, 0.02)
    # painéis no telhado do anexo
    for i in range(3):
        cx("painel", (ax - 1.8 + i * 1.8, ay + 0.3, z0 + ah + 0.6), (1.5, 1.2, 0.08), escuro, 0.02,
           rot=(math.radians(-25), 0, 0))
        cx("painel_pe", (ax - 1.8 + i * 1.8, ay + 0.6, z0 + ah + 0.45), (0.1, 0.1, 0.5), metal, 0)

    # ---- radiotelescópio no fundo à direita: base, giro, garfo e prato côncavo com receptor
    rx, ry = 3.3, 4.1
    coluna("radio_base", rx, ry, z0, 1.5, 0.5, concreto, 16, bevel=0.04)
    coluna("radio_giro", rx, ry, z0 + 0.5, 0.9, 1.4, escuro, 14, bevel=0.03)
    zc = z0 + 2.9
    for s in (-1, 1):
        barra("radio_garfo", (rx + s * 0.7, ry, z0 + 1.9), (rx + s * 1.0, ry, zc), 0.14, metal, 8)
    cilindro("radio_eixo", (rx, ry, zc), 0.18, 2.2, metal, 8, rot=(0, RX, 0), bevel=0)
    inc = math.radians(48)
    prato("radio_prato", (rx, ry + 0.25, zc + 0.2), 2.2, 0.75, branco, (inc, 0, 0))
    # receptor no foco, preso por três hastes
    nrm = (0, -math.sin(inc), math.cos(inc))
    foco = (rx, ry + 0.25 + nrm[1] * 1.9, zc + 0.2 + nrm[2] * 1.9)
    for k in range(3):
        a = k / 3 * math.tau + 0.3
        bx_ = math.cos(a) * 2.0
        by0 = math.sin(a) * 2.0
        # ponto na borda do prato (gira em X pelo ângulo de inclinação)
        p = (rx + bx_, ry + 0.25 + by0 * math.cos(inc) - 0.6 * math.sin(inc), zc + 0.2 + by0 * math.sin(inc) + 0.6 * math.cos(inc))
        barra("radio_haste", p, foco, 0.04, metal, 5)
    esfera("radio_receptor", foco, 0.22, vermelho, 10, 6)

    # ---- reator na frente à direita: base de concreto com faixas de perigo, núcleo verde e cúpula aberta
    kx, ky, kr = 3.3, -3.4, 2.2
    coluna("reator_base", kx, ky, z0, kr + 0.25, 0.9, concreto, 24, bevel=0.04)
    for k in range(12):
        a = k / 12 * math.tau
        cx("reator_perigo", (kx + math.cos(a) * (kr + 0.27), ky + math.sin(a) * (kr + 0.27), z0 + 0.45),
           (0.08, 0.5, 0.7), amarelo if k % 2 == 0 else escuro, 0, rot=(0, 0.35, a))
    zb = z0 + 0.9
    coluna("reator_anel", kx, ky, zb, kr + 0.05, 0.25, metal, 24, bevel=0.02)
    # núcleo: coluna que brilha com anéis de contenção
    coluna("nucleo_pe", kx, ky, zb, 0.8, 0.5, escuro, 14, bevel=0.03)
    coluna("nucleo", kx, ky, zb + 0.5, 0.48, 2.0, neon, 14, bevel=0)
    esfera("nucleo_topo", (kx, ky, zb + 2.55), 0.55, neon, 12, 8)
    for k in range(3):
        aro("nucleo_aro", (kx, ky, zb + 0.9 + k * 0.6), 0.62, 0.08, metal, "z", 16)
    for k in range(4):
        a = k / 4 * math.tau + math.pi / 4
        barra("nucleo_suporte", (kx + math.cos(a) * 0.75, ky + math.sin(a) * 0.75, zb + 0.5),
              (kx + math.cos(a) * 0.62, ky + math.sin(a) * 0.62, zb + 2.3), 0.05, metal, 5)
    # cúpula de vidro só na metade de trás (a frente fica aberta) e nervuras de metal por cima
    cupula_fatia("reator_cupula", (kx, ky, zb + 0.25), kr, vidro, lambda x, y, z: y > -0.6 or z > kr * 0.82)
    for k in range(10):
        a = k / 10 * math.tau
        pts = []
        for i in range(6):
            t = i / 5 * (math.pi / 2)
            r = kr * math.cos(t) + 0.04
            pts.append((kx + math.cos(a) * r, ky + math.sin(a) * r, zb + 0.25 + kr * math.sin(t)))
        for p0, p1 in zip(pts, pts[1:]):
            barra("reator_nervura", p0, p1, 0.07, metal, 5)
    coluna("reator_coroa", kx, ky, zb + 0.25 + kr - 0.12, 0.45, 0.3, metal, 12, bevel=0.03)
    esfera("reator_luz", (kx, ky, zb + 0.25 + kr + 0.3), 0.15, vermelho, 8, 5)

    # ---- tubulação do reator até a torre, sobre suportes
    for (px, py) in ((2.6, -0.8), (1.4, -0.8)):
        bx("suporte_tubo", px, py, z0, 0.3, 0.3, 1.1, escuro, 0.02)
    tubo("tubo", (kx - 0.6, ky + kr - 0.3, z0 + 1.2), (2.6, -0.8, z0 + 1.2), 0.16, metal, 10)
    tubo("tubo", (2.6, -0.8, z0 + 1.2), (0.2, -0.8, z0 + 1.2), 0.16, metal, 10)
    tubo("tubo", (0.2, -0.8, z0 + 1.2), (0.2, 0.7, z0 + 1.2), 0.16, metal, 10)
    # transformadores entre o reator e o radiotelescópio (caixas com aletas e isoladores)
    for k, gy in enumerate((0.2, 1.6)):
        bx("trafo", 4.9, gy, z0, 1.4, 1.1, 1.3, concreto, 0.05)
        for i in range(5):
            cx("trafo_aleta", (4.9 - 0.56 + i * 0.28, gy - 0.6, z0 + 0.65), (0.08, 0.12, 1.0), escuro, 0)
        for i in range(3):
            coluna("isolador", 4.6 + i * 0.3, gy, z0 + 1.3, 0.08, 0.45, branco, 6, bevel=0)
        cx("trafo_perigo", (4.2, gy, z0 + 0.65), (0.04, 0.5, 0.5), amarelo, 0)
    tubo("cabo", (4.0, 0.2, z0 + 0.1), (0.7, 0.2, z0 + 0.1), 0.08, escuro, 6)

    # ---- cerca de segurança em volta do reator e postes de luz
    for k in range(9):
        a = math.radians(-160 + k * 30)
        r = kr + 0.45
        coluna("cerca_poste", kx + math.cos(a) * r, ky + math.sin(a) * r, z0, 0.04, 1.0, metal, 5, bevel=0)
    for k in range(8):
        a0, a1 = math.radians(-160 + k * 30), math.radians(-130 + k * 30)
        r = kr + 0.45
        for zz in (0.45, 0.95):
            barra("cerca_fio", (kx + math.cos(a0) * r, ky + math.sin(a0) * r, z0 + zz),
                  (kx + math.cos(a1) * r, ky + math.sin(a1) * r, z0 + zz), 0.02, metal, 4)
    for (px, py) in ((-5.4, -5.8), (0.6, -6.4), (-5.5, -0.3)):
        coluna("poste", px, py, z0, 0.07, 2.9, escuro, 6, bevel=0)
        cx("luminaria", (px, py, z0 + 2.95), (0.55, 0.3, 0.15), branco, 0.03)
    # faixas amarelas no chão (rota de serviço) e tanques de gás
    for i in range(6):
        cx("faixa_chao", (-4.4 + i * 0.75, -5.3, z0 + 0.01), (0.4, 0.9, 0.02), amarelo, 0)
    for k in range(3):
        coluna("cilindro_gas", -5.4 + k * 0.5, -4.0, z0, 0.2, 1.2, amarelo if k != 1 else branco, 8, bevel=0.03)
        esfera("cilindro_gas_topo", (-5.4 + k * 0.5, -4.0, z0 + 1.2), 0.2, escuro, 8, 4)
    return juntar("predio_lab_5")


# ================================================================ Depósito de suprimentos
def predio_depot_1():
    """Faixa 1: galpão de madeira com portas abertas, alpendre com feno e barris, caixotes e cerca."""
    terra = mat("terra", "#9a7b52", 1.0)
    madeira = mat("madeira", "#a8875a", 0.85)
    madeira2 = mat("madeira_escura", "#6b4a2a", 0.85)
    telhado_m = mat("telhado", "#b5452f", 0.7, 0.3)
    metal = mat("metal", "#3e4144", 0.5, 0.5)
    oliva = mat("oliva", "#4a5536", 0.7, 0.2)
    lona = mat("lona", "#8c8a5c", 0.95)
    feno = mat("feno", "#d8b65e", 1.0)

    z0 = 0.3
    bloco("chao", 0, 0, 0, 14, 14, z0, terra, 0.12)

    # ---- galpão de tábuas sobre sapatas, cumeeira em X, portas duplas abertas na frente
    gx, gy, gw, gd, gh = -1.4, 3.1, 8.0, 5.2, 3.0
    zg = z0 + 0.3
    for sx in range(5):
        for sy in (-1, 1):
            bx("sapata", gx - gw / 2 + 0.3 + sx * (gw - 0.6) / 4, gy + sy * (gd / 2 - 0.3), z0, 0.5, 0.5, 0.3, madeira2, 0.03)
    bloco("galpao", gx, gy, zg, gw, gd, gh, madeira, 0.04)
    yf = gy - gd / 2
    for i in range(15):
        x = gx - gw / 2 + 0.25 + i * (gw - 0.5) / 14
        if abs(x - gx) > 1.3:
            cx("mata_junta", (x, yf - 0.04, zg + gh / 2), (0.1, 0.08, gh), madeira2, 0)
    for sx in (-1, 1):
        for i in range(7):
            cx("mata_junta", (gx + sx * (gw / 2 + 0.04), gy - gd / 2 + 0.35 + i * (gd - 0.7) / 6, zg + gh / 2),
               (0.08, 0.1, gh), madeira2, 0)
        bx("cunhal", gx + sx * gw / 2, yf, zg, 0.26, 0.26, gh, madeira2, 0.02)
        bx("cunhal", gx + sx * gw / 2, gy + gd / 2, zg, 0.26, 0.26, gh, madeira2, 0.02)
        # janelinha com venezianas na lateral
        cx("janela", (gx + sx * (gw / 2 + 0.06), gy, zg + 2.0), (0.06, 0.8, 0.7), metal, 0)
        for dy in (-0.62, 0.62):
            cx("veneziana", (gx + sx * (gw / 2 + 0.1), gy + dy, zg + 2.0), (0.06, 0.42, 0.8), madeira2, 0.01)
    bx("viga_topo", gx, gy, zg + gh, gw + 0.2, gd + 0.2, 0.2, madeira2, 0.03)
    telhado_x("telhado", gx, gy, zg + gh + 0.2, gw, gd + 0.2, 1.9, telhado_m, madeira, beiral=0.35)
    # vão escuro das portas e as duas folhas abertas com travessas em Z
    cx("vao", (gx, yf - 0.02, zg + 1.25), (2.5, 0.06, 2.5), metal, 0)
    cx("verga", (gx, yf - 0.08, zg + 2.6), (2.9, 0.14, 0.22), madeira2, 0.02)
    for s in (-1, 1):
        a = s * math.radians(70)
        hx, hy = gx + s * 1.25, yf - 0.05
        # a folha gira na dobradiça (hx, hy) e fica aberta para fora, a 70° da fachada
        cxp, cyp = hx + s * 0.6 * math.cos(math.radians(70)), hy - 0.6 * math.sin(math.radians(70))
        cx("folha", (cxp, cyp, zg + 1.25), (1.2, 0.1, 2.5), madeira, 0.02, rot=(0, 0, a))
        for dz in (-0.9, 0.9):
            cx("folha_trav", (cxp, cyp - 0.03, zg + 1.25 + dz), (1.2, 0.1, 0.16), madeira2, 0, rot=(0, 0, a))
        cx("folha_diag", (cxp, cyp - 0.04, zg + 1.25), (0.14, 0.1, 2.0), madeira2, 0, rot=(0, s * 0.5, a))
    # rampa de tábuas até a porta e caixotes lá dentro
    cx("rampa", (gx, yf - 0.7, z0 + 0.15), (2.4, 1.4, 0.1), madeira2, 0.02, rot=(0.2, 0, 0))
    caixote(gx - 0.6, yf + 0.7, zg, 0.9, madeira, madeira2)
    caixote(gx + 0.5, yf + 0.9, zg, 0.9, madeira, madeira2, 0.2)
    caixote(gx - 0.5, yf + 0.8, zg + 0.9, 0.8, madeira, madeira2, -0.1)
    # lampião sobre a porta
    cx("lampiao_braco", (gx, yf - 0.3, zg + 2.95), (0.06, 0.6, 0.06), metal, 0)
    cx("lampiao", (gx, yf - 0.55, zg + 2.75), (0.22, 0.22, 0.3), feno, 0.02)

    # ---- alpendre aberto à direita: telhado de uma água, fardos de feno e barris
    ax, ay = 4.6, 3.1
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx("alpendre_pilar", ax + sx * 1.45, ay + sy * 2.2, z0, 0.22, 0.22, 2.6 if sy > 0 else 2.2, madeira2, 0.02)
    cx("alpendre_teto", (ax, ay, z0 + 2.55), (3.5, 5.0, 0.14), telhado_m, 0.03, rot=(-0.08, 0, 0))
    for sy in (-1, 1):
        cx("alpendre_viga", (ax, ay + sy * 2.2, z0 + 2.3 + sy * 0.17), (3.2, 0.18, 0.18), madeira2, 0)
    for (fx, fy, fz) in ((4.0, 4.4, 0), (5.1, 4.4, 0), (4.0, 3.5, 0), (5.1, 3.5, 0), (4.55, 4.0, 1), (5.1, 2.6, 0)):
        bx("fardo", fx, fy, z0 + fz * 0.7, 1.0, 0.8, 0.7, feno, 0.08)
        for dx in (-0.25, 0.25):
            cx("fardo_corda", (fx + dx, fy, z0 + fz * 0.7 + 0.35), (0.04, 0.82, 0.72), madeira2, 0)
    for (bx_, by_) in ((3.8, 1.5), (4.6, 1.5), (5.4, 1.5)):
        barril(bx_, by_, z0, oliva, metal)
    barril(4.2, 1.5, z0 + 1.2, oliva, metal, deitado=True)

    # ---- pátio: pilhas de caixotes, sacos, carga sob lona e carroça com caixotes
    t = 0.95
    for (cx_, cy_, cz, rz) in ((-5.6, -1.2, 0, 0.0), (-4.6, -1.2, 0, 0.1), (-5.6, -2.2, 0, 0.0),
                               (-5.1, -1.6, 1, 0.2), (-5.5, -2.2, 1, 0.0), (-4.5, -2.4, 0, -0.2)):
        caixote(cx_, cy_, z0 + cz * t, t if cz == 0 else 0.85, madeira, madeira2, rz)
    for i in range(4):
        cx("saco", (-2.5 + i * 0.55, -1.4, z0 + 0.2), (0.5, 0.8, 0.4), lona, 0.15)
    for i in range(3):
        cx("saco", (-2.25 + i * 0.55, -1.4, z0 + 0.58), (0.5, 0.8, 0.4), lona, 0.15)
    bx("palete", -5.3, -4.4, z0, 1.6, 1.3, 0.18, madeira2, 0.02)
    bx("carga_lona", -5.3, -4.4, z0 + 0.18, 1.5, 1.2, 1.0, lona, 0.18)
    for dx in (-0.4, 0.4):
        cx("carga_corda", (-5.3 + dx, -4.4, z0 + 0.7), (0.05, 1.24, 1.04), madeira2, 0)

    def carroca():
        bx("carroca", 0, 0, 0.75, 1.6, 2.6, 0.15, madeira2, 0.03)
        for sx in (-1, 1):
            cx("carroca_lado", (sx * 0.78, 0, 1.1), (0.08, 2.6, 0.55), madeira, 0.02)
        cx("carroca_fundo", (0, 1.28, 1.1), (1.6, 0.08, 0.55), madeira, 0.02)
        caixote(-0.3, 0.5, 0.9, 0.75, madeira, madeira2, 0.1)
        caixote(0.35, -0.3, 0.9, 0.7, madeira, madeira2, -0.2)
        coluna("carroca_barril", 0.3, 0.7, 0.9, 0.3, 0.8, oliva, 10, bevel=0.03)
        for sx in (-1, 1):
            roda_raios(sx * 0.92, 0.1, 0.72, 0.68, madeira2, metal, "x")
            barra("varal", (sx * 0.45, -1.3, 0.85), (sx * 0.38, -3.0, 0.5), 0.05, madeira2, 6)
        cx("varal_trave", (0, -2.6, 0.58), (0.85, 0.08, 0.08), madeira2, 0)
    montar(carroca, 2.4, -2.2, z0, math.radians(-25))

    # ---- barris e tambores perto da entrada, carrinho de mão
    for (bx_, by_) in ((-1.6, -4.6), (-0.7, -4.8), (-1.2, -5.6)):
        barril(bx_, by_, z0, oliva, metal)
    barril(0.4, -5.6, z0, oliva, metal, deitado=True)
    cx("carrinho", (5.0, -3.3, z0 + 0.5), (0.8, 1.1, 0.35), metal, 0.04, rot=(0, 0, 0.5))
    cilindro("carrinho_roda", (4.7, -3.8, z0 + 0.25), 0.25, 0.1, metal, 10, rot=(0, RX, 0.5), bevel=0)
    for sd in (-1, 1):
        barra("carrinho_cabo", (5.1 + sd * 0.3, -3.0, z0 + 0.6), (5.5 + sd * 0.3, -2.3, z0 + 0.7), 0.04, madeira2, 5)

    # ---- cerca de tábuas em volta do lote, com o portão aberto na frente
    cerca("cerca", -6.7, -6.7, -1.6, -6.7, z0, madeira2, passo=1.0)
    cerca("cerca", 1.6, -6.7, 6.7, -6.7, z0, madeira2, passo=1.0)
    cerca("cerca", -6.7, -6.7, -6.7, 6.7, z0, madeira2, passo=1.0)
    cerca("cerca", 6.7, -6.7, 6.7, 6.7, z0, madeira2, passo=1.0)
    cerca("cerca", -6.7, 6.7, 6.7, 6.7, z0, madeira2, passo=1.0)
    for s in (-1, 1):
        bx("portao_poste", s * 1.6, -6.7, z0, 0.3, 0.3, 1.6, madeira2, 0.03)
        esfera("portao_pomo", (s * 1.6, -6.7, z0 + 1.7), 0.15, madeira2, 8, 5)
        # folha do portão aberta para dentro
        cx("portao", (s * 1.6 - s * 0.35, -6.0, z0 + 0.6), (0.1, 1.4, 0.9), madeira, 0.02, rot=(0, 0, s * -0.4))
    # trilha de terra pisada (rodeiras) do portão até o galpão
    for s in (-1, 1):
        cx("rodeira", (s * 0.6 - 0.4, -4.0, z0 + 0.01), (0.35, 5.4, 0.02), madeira2, 0)
    return juntar("predio_depot_1")


def predio_depot_5():
    """Faixa 5: complexo de armazéns — armazém grande com docas, ramal ferroviário com vagão, guindaste
    pórtico sobre pilhas de contêineres, guindaste de torre e tanques de combustível."""
    concreto = mat("concreto", "#9a968a", 0.9)
    ferrugem = mat("telhado", "#b5452f", 0.7, 0.3)
    amarelo = mat("amarelo", "#e2b84a", 0.5, 0.3)
    metal = mat("metal", "#4f5357", 0.45, 0.7)
    oliva = mat("oliva", "#4a5536", 0.7, 0.2)
    azul = mat("azul", "#3f6a8a", 0.6, 0.3)
    branco = mat("branco", "#e3e0d6", 0.8)
    madeira2 = mat("madeira_escura", "#6b4a2a", 0.85)

    z0 = 0.3
    bloco("piso", 0, 0, 0, 14, 14, z0, concreto, 0.1)

    def conteiner(x, y, z, m, rz=0.0, comp=3.0):
        """Contêiner com frisos verticais nas laterais e portas na ponta."""
        cx("cont", (x, y, z + 0.65), (comp, 1.3, 1.3), m, 0.04, rot=(0, 0, rz))
        c, s_ = math.cos(rz), math.sin(rz)
        n = int(comp / 0.5)
        for i in range(n):
            u = -comp / 2 + 0.25 + i * (comp - 0.5) / (n - 1)
            for lado in (-1, 1):
                cx("cont_friso", (x + c * u - s_ * lado * 0.67, y + s_ * u + c * lado * 0.67, z + 0.65),
                   (0.1, 0.06, 1.18), m, 0, rot=(0, 0, rz))
        for lado in (-1, 1):
            cx("cont_trava", (x + c * lado * (comp / 2 + 0.02), y + s_ * lado * (comp / 2 + 0.02), z + 0.65),
               (0.05, 0.9, 1.1), metal, 0, rot=(0, 0, rz))

    # ---- armazém grande ao fundo: paredes claras com nervuras, telhado de chapa e lanternim
    wx, wy, ww, wd, wh = -1.9, 3.7, 10.0, 5.8, 4.6
    zw = z0 + 1.0
    bloco("embasamento", wx, wy, z0, ww + 0.2, wd + 0.2, 1.0, concreto, 0.05)
    bloco("armazem", wx, wy, zw, ww, wd, wh, branco, 0.05)
    for sx in (-1, 1):
        for i in range(8):
            cx("nervura", (wx + sx * (ww / 2 + 0.04), wy - wd / 2 + 0.4 + i * (wd - 0.8) / 7, zw + wh / 2),
               (0.08, 0.12, wh), concreto, 0)
    bx("cinta", wx, wy, zw + wh - 0.4, ww + 0.1, wd + 0.1, 0.4, ferrugem, 0.02)
    telhado_x("telhado", wx, wy, zw + wh, ww, wd, 1.6, ferrugem, branco, beiral=0.3)
    # lanternim (ventilação) ao longo da cumeeira
    bx("lanternim", wx, wy, zw + wh + 1.55, ww - 1.6, 0.9, 0.5, metal, 0.03)
    telhado_x("lanternim_teto", wx, wy, zw + wh + 2.05, ww - 1.4, 1.3, 0.35, ferrugem, metal, beiral=0.1, esp=0.12)
    yf = wy - wd / 2
    # três portões de enrolar com moldura amarela, doca de carga e marquise
    for k in range(3):
        px = wx - 3.2 + k * 3.2
        bx("portao_moldura", px, yf - 0.05, zw, 2.6, 0.16, 3.0, amarelo, 0.03)
        bx("portao", px, yf - 0.12, zw, 2.2, 0.14, 2.8, metal, 0.02)
        for i in range(6):
            cx("portao_friso", (px, yf - 0.2, zw + 0.25 + i * 0.45), (2.1, 0.04, 0.07), concreto, 0)
        for dx in (-0.9, 0.9):
            cx("batente", (px + dx, yf - 1.66, z0 + 0.6), (0.3, 0.14, 0.5), madeira2, 0.02)
    bloco("doca", wx, yf - 0.8, z0, ww - 0.2, 1.6, 1.0, concreto, 0.05)
    cx("doca_borda", (wx, yf - 1.62, z0 + 0.88), (ww - 0.2, 0.08, 0.22), amarelo, 0)
    cx("marquise", (wx, yf - 0.9, zw + 3.45), (ww - 0.4, 1.9, 0.14), ferrugem, 0.03, rot=(math.radians(-8), 0, 0))
    for sx in (-4.4, 0.0, 4.4):
        barra("mao_francesa", (wx + sx, yf - 0.02, zw + 2.7), (wx + sx, yf - 1.5, zw + 3.3), 0.06, metal, 5)
    # paletes com caixas na doca
    for (px, py) in ((wx - 4.4, yf - 0.9), (wx + 1.7, yf - 0.9), (wx + 4.3, yf - 0.8)):
        bx("palete", px, py, zw, 1.1, 0.9, 0.15, madeira2, 0.02)
        bx("palete_carga", px, py, zw + 0.15, 1.0, 0.8, 0.7, oliva, 0.05)
        cx("palete_cinta", (px, py, zw + 0.5), (1.04, 0.84, 0.1), amarelo, 0)

    # ---- tanques de combustível à direita, dentro de uma mureta de contenção
    bx("mureta", 5.35, 3.6, z0, 3.1, 6.4, 0.08, concreto, 0.02)
    for (bx0, by0, sx0, sy0) in ((5.35, 0.45, 3.1, 0.2), (5.35, 6.75, 3.1, 0.2), (3.85, 3.6, 0.2, 6.4), (6.85, 3.6, 0.2, 6.4)):
        bx("mureta_parede", bx0, by0, z0, sx0, sy0, 0.5, concreto, 0.02)
    for k, (tx, ty, tr, th) in enumerate(((5.35, 5.1, 1.35, 3.6), (5.35, 2.0, 1.2, 2.8))):
        coluna("tanque", tx, ty, z0, tr, th, branco, 20, bevel=0.04)
        for f in (0.3, 0.7):
            coluna("tanque_faixa", tx, ty, z0 + th * f, tr + 0.03, 0.2, ferrugem if k == 0 else azul, 20, bevel=0)
        coluna("tanque_teto", tx, ty, z0 + th, tr, 0.4, branco, 20, bevel=0.03, raio2=0.25)
        # escada vertical e guarda-corpo no topo
        for dz in range(int(th / 0.4)):
            cx("tanque_degrau", (tx - tr - 0.12, ty, z0 + 0.3 + dz * 0.4), (0.06, 0.45, 0.05), metal, 0)
        for d in (-0.22, 0.22):
            cx("tanque_corrimao", (tx - tr - 0.12, ty + d, z0 + th / 2 + 0.3), (0.06, 0.05, th + 0.6), metal, 0)
        anel("tanque_guarda", tx, ty, z0 + th + 0.05, tr - 0.05, 0.45, 0.05, metal, 14)
    tubo("duto", (4.5, 5.1, z0 + 0.5), (4.5, 1.0, z0 + 0.5), 0.12, metal, 8)
    tubo("duto", (4.5, 1.0, z0 + 0.5), (4.5, -0.4, z0 + 0.5), 0.12, metal, 8)
    tubo("duto", (4.5, -0.4, z0 + 0.5), (4.5, -0.4, z0 + 1.5), 0.12, metal, 8)
    cx("bomba", (4.5, -0.6, z0 + 1.0), (0.7, 0.5, 1.0), amarelo, 0.04)

    # ---- pilhas de contêineres no meio à esquerda
    cores = (oliva, azul, ferrugem, azul, oliva, ferrugem)
    pilhas = ((-5.0, -1.2, 3), (-5.0, -2.6, 2), (-1.9, -1.2, 2), (-1.9, -2.6, 1))
    k = 0
    for (px, py, n) in pilhas:
        for z in range(n):
            conteiner(px, py, z0 + z * 1.3, cores[k % len(cores)])
            k += 1
    # guindaste pórtico amarelo atravessando as pilhas (pernas em X, viga em X)
    gz = z0 + 5.0
    for gxp in (-6.8, -0.2):
        for gyp in (-3.6, -0.3):
            bx("portico_perna", gxp, gyp, z0, 0.35, 0.35, 5.0, amarelo, 0.03)
            bx("portico_truque", gxp, gyp, z0, 0.6, 0.9, 0.4, metal, 0.03)
        cx("portico_trave", (gxp, -1.95, gz - 0.2), (0.45, 3.7, 0.4), amarelo, 0.03)
        barra("portico_diag", (gxp, -3.5, z0 + 0.5), (gxp, -1.95, gz - 0.4), 0.08, amarelo, 5)
        barra("portico_diag", (gxp, -0.4, z0 + 0.5), (gxp, -1.95, gz - 0.4), 0.08, amarelo, 5)
    for gyp in (-2.6, -1.3):
        cx("portico_viga", (-3.5, gyp, gz + 0.2), (7.2, 0.4, 0.6), amarelo, 0.03)
    bx("portico_carro", -3.0, -1.95, gz + 0.5, 1.4, 1.8, 0.8, amarelo, 0.04)
    bx("portico_cabine", -3.0, -2.95, gz - 0.4, 0.9, 0.7, 0.8, metal, 0.04)
    for d in (-0.4, 0.4):
        barra("portico_cabo", (-3.0 + d, -1.95, gz + 0.5), (-3.0 + d, -1.95, z0 + 3.45), 0.03, metal, 4)
    cx("portico_spreader", (-3.0, -1.95, z0 + 3.35), (3.0, 0.9, 0.18), amarelo, 0.02)

    # ---- guindaste de torre à direita: mastro treliçado, lança e contêiner suspenso
    cxr, cyr = 2.0, -2.0
    bx("torre_base", cxr, cyr, z0, 1.4, 1.4, 0.5, concreto, 0.04)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx("torre_montante", cxr + sx * 0.4, cyr + sy * 0.4, z0 + 0.5, 0.12, 0.12, 7.0, amarelo, 0.0)
    for i in range(7):
        z = z0 + 0.5 + i * 1.0
        for sx in (-1, 1):
            barra("torre_diag", (cxr + sx * 0.4, cyr - 0.4, z), (cxr + sx * 0.4, cyr + 0.4, z + 1.0), 0.04, amarelo, 4)
            barra("torre_diag", (cxr - 0.4, cyr + sx * 0.4, z + 1.0), (cxr + 0.4, cyr + sx * 0.4, z), 0.04, amarelo, 4)
    zt = z0 + 7.5
    bx("torre_cabine", cxr + 0.75, cyr - 0.1, zt - 0.2, 0.9, 1.0, 0.9, amarelo, 0.04)
    cx("torre_vidro", (cxr + 0.75, cyr - 0.62, zt + 0.3), (0.7, 0.04, 0.45), metal, 0)
    bx("torre_giro", cxr, cyr, zt, 1.0, 1.0, 0.4, metal, 0.03)
    # lança virada para o ramal (carregando o vagão) e contralança com contrapeso
    vx, ry = 1.4, -5.6
    rz = math.atan2(ry - cyr, vx + 1.6 - cxr)
    c, s_ = math.cos(rz), math.sin(rz)
    L1, L2 = 5.2, 2.2
    cx("lanca", (cxr + c * L1 / 2, cyr + s_ * L1 / 2, zt + 0.6), (L1, 0.45, 0.45), amarelo, 0.02, rot=(0, 0, rz))
    cx("contralanca", (cxr - c * L2 / 2, cyr - s_ * L2 / 2, zt + 0.6), (L2, 0.6, 0.35), amarelo, 0.02, rot=(0, 0, rz))
    bx("contrapeso", cxr - c * (L2 - 0.4), cyr - s_ * (L2 - 0.4), zt + 0.1, 0.8, 0.8, 0.6, concreto, 0.03, rz=rz)
    coluna("torre_ponta", cxr, cyr, zt + 0.4, 0.15, 1.6, amarelo, 6, bevel=0, raio2=0.05)
    barra("tirante", (cxr, cyr, zt + 1.95), (cxr + c * L1 * 0.95, cyr + s_ * L1 * 0.95, zt + 0.8), 0.03, metal, 4)
    barra("tirante", (cxr, cyr, zt + 1.95), (cxr - c * (L2 - 0.2), cyr - s_ * (L2 - 0.2), zt + 0.75), 0.03, metal, 4)
    hx, hy = vx + 1.6, ry
    bx("lanca_carro", hx, hy, zt + 0.25, 0.5, 0.5, 0.2, metal, 0.02, rz=rz)
    for d in (-0.5, 0.5):
        barra("gancho_cabo", (hx, hy, zt + 0.25), (hx + d, hy, z0 + 3.75), 0.03, metal, 4)
    conteiner(hx, hy, z0 + 2.45, azul)

    # ---- ramal ferroviário na frente: lastro, dormentes, trilhos, para-choque e vagão-plataforma
    ry = -5.6
    bx("lastro", 0, ry, z0, 14, 2.0, 0.12, concreto, 0.03)
    for i in range(22):
        cx("dormente", (-6.7 + i * 0.64, ry, z0 + 0.17), (0.3, 1.8, 0.1), madeira2, 0)
    for d in (-0.5, 0.5):
        cx("trilho", (0, ry + d, z0 + 0.28), (14, 0.1, 0.12), metal, 0)
    bx("para_choque", -6.5, ry, z0 + 0.1, 0.5, 1.5, 0.9, ferrugem, 0.04)
    for d in (-0.4, 0.4):
        cilindro("para_choque_mola", (-6.15, ry + d, z0 + 0.75), 0.12, 0.3, metal, 8, rot=(0, RX, 0), bevel=0)
    bx("vagao", vx, ry, z0 + 0.75, 6.6, 1.9, 0.3, metal, 0.03)
    for d in (-2.3, 2.3):
        bx("truque", vx + d, ry, z0 + 0.3, 1.4, 1.4, 0.4, metal, 0.03)
        for e in (-0.4, 0.4):
            for l in (-0.55, 0.55):
                cilindro("vagao_roda", (vx + d + e, ry + l, z0 + 0.6), 0.3, 0.12, metal, 10, rot=(RX, 0, 0), bevel=0)
    conteiner(vx - 1.6, ry, z0 + 1.05, ferrugem)

    # ---- faixas amarelas no chão e postes de luz
    for i in range(6):
        cx("faixa_chao", (-6.6 + i * 1.3, -4.1, z0 + 0.01), (0.7, 0.12, 0.02), amarelo, 0)
    for (px, py) in ((6.5, -3.7), (-6.7, 0.4)):
        coluna("poste", px, py, z0, 0.08, 4.0, metal, 6, bevel=0)
        cx("luminaria", (px, py, z0 + 4.05), (0.6, 0.35, 0.18), amarelo, 0.03)
    return juntar("predio_depot_5")


# ================================================================ Embaixada (aliança)
def predio_embassy_1():
    """Faixa 1: consulado pequeno — vila de dois andares com telhado de telha, varanda, cerca de ferro e jardim."""
    pedra = mat("pedra", "#efe3c6", 0.8)
    pedra2 = mat("pedra_escura", "#c4b58f", 0.85)
    marmore = mat("marmore", "#f7f3ea", 0.4)
    telha = mat("telha", "#b5562f", 0.75)
    madeira = mat("madeira", "#5a3e26", 0.75)
    vidro = mat("vidro", "#2b3a4c", 0.2, 0.3)
    grama = mat("grama", "#5f8f45", 0.95)
    ferro = mat("ferro", "#2e2f31", 0.45, 0.6)

    bloco("gramado", 0, 0, 0, 14, 14, 0.25, grama, 0.1)
    g = 0.25
    # caminho de pedra do portão à porta e pátio na frente da casa
    bx("caminho", 0, -3.6, g, 1.6, 6.2, 0.06, pedra2, 0.02)
    bx("patio", 0, -0.2, g, 5.2, 1.4, 0.06, pedra2, 0.02)
    for i in range(6):
        cx("caminho_junta", (0, -6.2 + i * 1.0, g + 0.065), (1.5, 0.05, 0.01), marmore, 0)

    # ---- vila: térreo e andar de cima, cornija, telhado de quatro águas com chaminé
    vx, vy, vw, vd, vh = -0.4, 2.8, 7.4, 4.8, 4.8
    z0 = g + 0.4
    bx("alicerce", vx, vy, g, vw + 0.3, vd + 0.3, 0.4, pedra2, 0.04)
    bloco("casa", vx, vy, z0, vw, vd, vh, pedra, 0.06)
    bx("friso", vx, vy, z0 + 2.35, vw + 0.14, vd + 0.14, 0.2, marmore, 0.02)
    bx("cornija", vx, vy, z0 + vh, vw + 0.4, vd + 0.4, 0.3, marmore, 0.04)
    telhado4("telhado", vx, vy, z0 + vh + 0.3, vw + 0.4, vd + 0.4, 1.9, telha, topo=0.35, beiral=0.25)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx("cunhal", vx + sx * vw / 2, vy + sy * vd / 2, z0, 0.36, 0.36, vh, marmore, 0.03)
    bx("chamine", vx + 2.2, vy + 1.0, z0 + vh, 0.7, 0.7, 2.6, pedra2, 0.03)
    bx("chamine_topo", vx + 2.2, vy + 1.0, z0 + vh + 2.6, 0.9, 0.9, 0.2, marmore, 0.02)
    yf = vy - vd / 2

    def janela_v(x, z, lado="f"):
        """Janela com venezianas abertas (frente ou laterais)."""
        if lado == "f":
            cx("janela", (x, yf - 0.04, z), (0.75, 0.1, 1.2), vidro, 0)
            cx("janela_moldura", (x, yf - 0.06, z + 0.7), (0.95, 0.14, 0.16), marmore, 0.02)
            cx("janela_peitoril", (x, yf - 0.08, z - 0.66), (0.95, 0.2, 0.1), marmore, 0.02)
            for d in (-1, 1):
                cx("veneziana", (x + d * 0.6, yf - 0.06, z), (0.4, 0.06, 1.2), madeira, 0.01)
        else:
            sx = 1 if lado == "d" else -1
            for jy in (-1.1, 1.1):
                cx("janela", (vx + sx * (vw / 2 + 0.03), vy + jy, z), (0.1, 0.75, 1.2), vidro, 0)
                cx("janela_moldura", (vx + sx * (vw / 2 + 0.05), vy + jy, z + 0.7), (0.14, 0.95, 0.16), marmore, 0.02)
                for d in (-1, 1):
                    cx("veneziana", (vx + sx * (vw / 2 + 0.06), vy + jy + d * 0.6, z), (0.06, 0.4, 1.2), madeira, 0.01)

    for x in (vx - 2.6, vx - 1.5, vx + 1.5, vx + 2.6):
        janela_v(x, z0 + 1.25)
        janela_v(x, z0 + 3.55)
    for lado in ("d", "e"):
        janela_v(0, z0 + 1.25, lado)
        janela_v(0, z0 + 3.55, lado)

    # ---- alpendre de entrada: duas colunas, laje com balaústres e porta de madeira
    py = yf - 0.8
    bx("alpendre_piso", vx, py + 0.1, g, 2.8, 1.8, 0.4, marmore, 0.03)
    for sx in (-1, 1):
        coluna_classica(vx + sx * 1.1, py - 0.45, z0, 2.4, 0.16, marmore, pedra2, 10)
    bx("alpendre_laje", vx, py + 0.1, z0 + 2.4, 3.0, 2.0, 0.25, marmore, 0.03)
    balaustrada(vx - 1.35, py - 0.8, vx + 1.35, py - 0.8, z0 + 2.65, marmore, pedra2, alt=0.65, passo=0.38)
    cx("porta", (vx, yf - 0.05, z0 + 1.05), (1.1, 0.12, 2.1), madeira, 0.03)
    cx("porta_bandeira", (vx, yf - 0.05, z0 + 2.25), (1.1, 0.1, 0.25), vidro, 0)
    cx("porta_sacada", (vx, yf - 0.05, z0 + 3.55), (0.95, 0.12, 1.7), vidro, 0)
    for i in range(3):
        bx("degrau", vx, py - 1.05 - i * 0.3, g, 2.4, 0.32, 0.3 - i * 0.1, marmore, 0.02)
    # mastro único vazio ao lado da entrada (sem bandeira)
    coluna("mastro_base", -3.0, -1.4, g, 0.25, 0.3, pedra2, 10)
    coluna("mastro", -3.0, -1.4, g + 0.3, 0.06, 5.2, marmore, 8, bevel=0)
    esfera("mastro_ponta", (-3.0, -1.4, g + 5.6), 0.14, telha, 8, 5)

    # ---- anexo térreo à direita (escritório do consulado)
    ax, ay = 4.9, 3.3
    bloco("anexo", ax, ay, z0, 2.6, 3.6, 2.6, pedra, 0.05)
    bx("anexo_cornija", ax, ay, z0 + 2.6, 2.9, 3.9, 0.2, marmore, 0.03)
    telhado4("anexo_telhado", ax, ay, z0 + 2.8, 2.9, 3.9, 1.0, telha, topo=0.4, beiral=0.15)
    cx("anexo_porta", (ax, ay - 1.83, z0 + 0.95), (0.9, 0.1, 1.9), madeira, 0.02)
    for d in (-1, 1):
        cx("anexo_janela", (ax + 1.33, ay + d * 0.8, z0 + 1.4), (0.08, 0.6, 1.0), vidro, 0)

    # ---- cerca da frente: mureta de pedra, pilares e grade de ferro; portão aberto no meio
    yc = -6.6
    for s in (-1, 1):
        x0, x1 = s * 1.3, s * 6.7
        bx("mureta", (x0 + x1) / 2, yc, g, abs(x1 - x0), 0.4, 0.45, pedra2, 0.03)
        cx("grade_trave", ((x0 + x1) / 2, yc, g + 1.25), (abs(x1 - x0), 0.06, 0.06), ferro, 0)
        n = int(abs(x1 - x0) / 0.3)
        for i in range(n):
            x = x0 + (x1 - x0) * (i + 0.5) / n
            coluna("grade", x, yc, g + 0.45, 0.025, 0.95, ferro, 4, bevel=0)
            coluna("grade_ponta", x, yc, g + 1.4, 0.045, 0.14, ferro, 4, bevel=0, raio2=0.0)
        for px in (s * 3.6, s * 6.7):
            bx("pilar", px, yc, g, 0.5, 0.5, 1.5, pedra, 0.03)
            bx("pilar_topo", px, yc, g + 1.5, 0.62, 0.62, 0.12, marmore, 0.02)
        # pilar do portão com bola no alto e folha do portão aberta para dentro
        bx("pilar_portao", s * 1.3, yc, g, 0.6, 0.6, 1.9, pedra, 0.03)
        bx("pilar_portao_topo", s * 1.3, yc, g + 1.9, 0.74, 0.74, 0.14, marmore, 0.02)
        esfera("pilar_bola", (s * 1.3, yc, g + 2.3), 0.26, marmore, 10, 6)
        hx = s * 1.0
        a = s * math.radians(-60)
        cxp, cyp = hx - s * 0.5 * math.cos(math.radians(60)), yc + 0.5 * math.sin(math.radians(60))
        cx("portao_trave", (cxp, cyp, g + 1.3), (1.0, 0.05, 0.06), ferro, 0, rot=(0, 0, a))
        cx("portao_trave", (cxp, cyp, g + 0.25), (1.0, 0.05, 0.06), ferro, 0, rot=(0, 0, a))
        for i in range(4):
            f = (i + 0.5) / 4 - 0.5
            coluna("portao_barra", cxp + math.cos(a) * f, cyp + math.sin(a) * f, g + 0.2, 0.025, 1.2, ferro, 4, bevel=0)
    # sebes nas laterais e no fundo
    for s in (-1, 1):
        bx("sebe", s * 6.65, -0.2, g, 0.6, 12.4, 0.9, grama, 0.2)
    bx("sebe", 0, 6.65, g, 12.7, 0.6, 0.9, grama, 0.2)

    # ---- jardim: canteiros de flores, árvores, banco e postes de luz
    for s in (-1, 1):
        bx("canteiro", s * 2.6, -3.6, g, 2.4, 1.0, 0.3, pedra2, 0.03)
        bx("canteiro_terra", s * 2.6, -3.6, g + 0.3, 2.2, 0.8, 0.04, madeira, 0)
        for k in range(5):
            esfera("flor", (s * 2.6 - 0.85 + k * 0.42, -3.6 + (k % 2) * 0.16 - 0.08, g + 0.5), 0.2,
                   telha if k % 2 == 0 else marmore, 6, 4)
        poste_luz(s * 1.2, -5.6, g, ferro, marmore, ferro, alt=2.2)
    arvore(-5.2, -3.6, g, madeira, grama, 1.0)
    arvore(5.2, -2.4, g, madeira, grama, 0.9)
    arvore(-5.4, 0.6, g, madeira, grama, 0.8)
    for (sx_, sy_, r) in ((-4.2, -5.6, 0.45), (4.5, -5.5, 0.5), (3.2, -1.2, 0.4)):
        esfera("arbusto", (sx_, sy_, g + r * 0.7), r, grama, 8, 5)
    bx("banco", 4.6, -4.2, g + 0.4, 1.4, 0.5, 0.1, madeira, 0.02)
    for d in (-0.55, 0.55):
        bx("banco_pe", 4.6 + d, -4.2, g, 0.12, 0.45, 0.4, ferro, 0)
    cx("banco_encosto", (4.6, -3.98, g + 0.75), (1.4, 0.08, 0.4), madeira, 0.02)
    return juntar("predio_embassy_1")


def predio_embassy_5():
    """Faixa 5: palácio da embaixada — pódio, colunata com frontão, cúpula grande sobre tambor com colunas,
    alas laterais com balaustrada, fileira de mastros vazios, chafariz e portão cerimonial."""
    pedra = mat("pedra", "#efe3c6", 0.8)
    pedra2 = mat("pedra_escura", "#c4b58f", 0.85)
    marmore = mat("marmore", "#f7f3ea", 0.4)
    cobre = mat("cobre", "#3f8f7a", 0.55, 0.3)
    vidro = mat("vidro", "#2b3a4c", 0.2, 0.3)
    ouro = mat("ouro", "#e2b84a", 0.3, 0.9)
    sebe = mat("sebe", "#3f6f3a", 0.95)
    agua = mat("agua", "#5aa6d6", 0.1, 0.1)

    bloco("praca", 0, 0, 0, 14, 14, 0.3, pedra2, 0.1)
    g = 0.3
    # pódio (terraço alto) com borda de mármore
    py0, pd = 3.1, 7.6
    bloco("podio", 0, py0, g, 13.7, pd, 0.9, pedra2, 0.06)
    bx("podio_borda", 0, py0, g + 0.82, 13.9, pd + 0.2, 0.16, marmore, 0.03)
    z0 = g + 0.9

    # ---- alas laterais com terraço de balaústres e vasos
    for s in (-1, 1):
        ax, ay, aw, ad, ah = s * 5.0, 3.6, 3.6, 5.0, 4.6
        bloco("ala", ax, ay, z0, aw, ad, ah, pedra, 0.06)
        bx("ala_friso", ax, ay, z0 + 2.2, aw + 0.12, ad + 0.12, 0.2, marmore, 0.02)
        bx("ala_cornija", ax, ay, z0 + ah, aw + 0.3, ad + 0.3, 0.3, marmore, 0.03)
        yfa = ay - ad / 2
        balaustrada(ax - aw / 2 + 0.1, yfa + 0.05, ax + aw / 2 - 0.1, yfa + 0.05, z0 + ah + 0.3, marmore, pedra2, alt=0.6)
        balaustrada(ax + s * (aw / 2 - 0.1), yfa + 0.05, ax + s * (aw / 2 - 0.1), ay + ad / 2 - 0.1, z0 + ah + 0.3,
                    marmore, pedra2, alt=0.6)
        for x in (ax - 0.9, ax + 0.9):
            for zc in (z0 + 1.2, z0 + 3.4):
                cx("janela", (x, yfa - 0.04, zc), (0.75, 0.1, 1.4), vidro, 0)
                cx("verga", (x, yfa - 0.08, zc + 0.85), (1.0, 0.14, 0.22), marmore, 0.02)
                cx("peitoril", (x, yfa - 0.08, zc - 0.78), (0.95, 0.18, 0.1), marmore, 0.02)
        for jy in (2.4, 4.6):
            for zc in (z0 + 1.2, z0 + 3.4):
                cx("janela", (ax + s * (aw / 2 + 0.03), jy, zc), (0.1, 0.75, 1.4), vidro, 0)
        coluna("vaso", ax + s * (aw / 2 - 0.25), yfa + 0.1, z0 + ah + 0.95, 0.2, 0.35, ouro, 8, bevel=0, raio2=0.12)
        bx("ala_teto", ax, ay + 0.2, z0 + ah + 0.3, aw - 0.6, ad - 0.8, 0.15, pedra2, 0.02)
        for sx in (-1, 1):
            bx("ala_cunhal", ax + sx * aw / 2, yfa, z0, 0.36, 0.36, ah, marmore, 0.03)

    # ---- bloco central: corpo alto, telhado de quatro águas de cobre
    cw, cy, cd, ch = 6.8, 3.4, 5.6, 6.2
    bloco("centro", 0, cy, z0, cw, cd, ch, pedra, 0.06)
    bx("centro_friso", 0, cy, z0 + 3.0, cw + 0.14, cd + 0.14, 0.22, marmore, 0.02)
    bx("centro_cornija", 0, cy, z0 + ch, cw + 0.5, cd + 0.5, 0.4, marmore, 0.04)
    telhado4("centro_telhado", 0, cy, z0 + ch + 0.4, cw + 0.5, cd + 0.5, 1.4, cobre, topo=0.3, beiral=0.05)
    yfc = cy - cd / 2
    for x in (-2.55, -0.85, 0.85, 2.55):
        cx("janela_alta", (x, yfc - 0.04, z0 + 4.4), (0.8, 0.1, 1.7), vidro, 0)
    cx("porta", (0, yfc - 0.05, z0 + 1.5), (1.6, 0.14, 3.0), vidro, 0.02)
    cx("porta_moldura", (0, yfc - 0.09, z0 + 3.15), (2.1, 0.16, 0.3), ouro, 0.02)
    for x in (-2.0, 2.0):
        cx("porta_lado", (x, yfc - 0.05, z0 + 1.3), (0.9, 0.12, 2.4), vidro, 0.02)

    # ---- colunata de seis colunas, entablamento e frontão triangular com medalhão
    yc = yfc - 1.5
    bx("colunata_piso", 0, yc + 0.7, z0, cw + 0.6, 1.9, 0.2, marmore, 0.03)
    for i in range(6):
        coluna_classica(-2.9 + i * 1.16, yc, z0 + 0.2, 5.4, 0.24, marmore, pedra2, 12)
    bx("arquitrave", 0, yc + 0.7, z0 + 5.6, cw + 0.6, 1.9, 0.4, marmore, 0.03)
    bx("friso_ouro", 0, yc - 0.27, z0 + 6.05, cw + 0.6, 0.06, 0.18, ouro, 0)
    bx("cornija_portico", 0, yc + 0.7, z0 + 6.0, cw + 0.9, 2.2, 0.35, marmore, 0.03)
    zf = z0 + 6.35
    telhado("frontao", 0, yc + 0.7, zf, cw + 0.7, 2.0, 1.7, marmore)
    telhado("frontao_teto", 0, yc + 1.0, zf + 0.06, cw + 0.95, 2.4, 1.78, cobre)
    cilindro("medalhao", (0, yc - 0.33, zf + 0.65), 0.42, 0.08, ouro, 16, rot=(RX, 0, 0), bevel=0)
    for sx in (-1, 1):
        esfera("acroterio", (sx * (cw / 2 + 0.2), yc - 0.2, zf + 0.15), 0.18, ouro, 8, 5)
    esfera("acroterio", (0, yc - 0.2, zf + 1.85), 0.2, ouro, 8, 5)

    # ---- grande escadaria do pódio até a praça
    for i in range(5):
        bx("escadaria", 0, yc - 0.55 - i * 0.36, g, 6.0 + i * 0.3, 0.4, 0.9 - i * 0.18, marmore, 0.02)
    for s in (-1, 1):
        bx("escadaria_muro", s * 3.4, yc - 1.25, g, 0.4, 1.8, 0.9, pedra2, 0.03)
        esfera("escadaria_urna", (s * 3.4, yc - 1.95, g + 1.15), 0.22, ouro, 8, 5)

    # ---- cúpula: tambor com anel de colunas, cúpula de cobre com nervuras douradas e lanterna
    dy = cy + 0.6
    zt = z0 + ch + 0.4
    coluna("tambor_base", 0, dy, zt, 2.5, 1.1, pedra2, 24, bevel=0.03)
    coluna("tambor", 0, dy, zt + 1.1, 2.0, 2.2, pedra, 24, bevel=0.03)
    for k in range(12):
        a = k / 12 * math.tau
        coluna("tambor_coluna", math.cos(a) * 2.25, dy + math.sin(a) * 2.25, zt + 1.1, 0.12, 2.2, marmore, 8, bevel=0)
        if k % 2 == 0:
            cx("tambor_janela", (math.cos(a + 0.26) * 2.02, dy + math.sin(a + 0.26) * 2.02, zt + 2.2), (0.12, 0.45, 1.1),
               vidro, 0, rot=(0, 0, a + 0.26))
    coluna("tambor_cinta", 0, dy, zt + 3.3, 2.5, 0.35, marmore, 24, bevel=0.03)
    esfera("cupula", (0, dy, zt + 3.65), 2.2, cobre, 24, 12, meia=True)
    for k in range(8):
        a = k / 8 * math.tau
        pts = []
        for i in range(6):
            t = i / 5 * (math.pi / 2) * 0.92
            pts.append((math.cos(a) * (2.23 * math.cos(t)), dy + math.sin(a) * (2.23 * math.cos(t)),
                        zt + 3.65 + 2.23 * math.sin(t)))
        for p0, p1 in zip(pts, pts[1:]):
            barra("cupula_nervura", p0, p1, 0.05, ouro, 4)
    coluna("lanterna", 0, dy, zt + 5.75, 0.5, 0.8, marmore, 10, bevel=0.02)
    for k in range(6):
        a = k / 6 * math.tau
        cx("lanterna_janela", (math.cos(a) * 0.5, dy + math.sin(a) * 0.5, zt + 6.15), (0.06, 0.22, 0.45), vidro, 0,
           rot=(0, 0, a))
    coluna("lanterna_teto", 0, dy, zt + 6.55, 0.6, 0.5, cobre, 10, bevel=0, raio2=0.1)
    coluna("ponta", 0, dy, zt + 7.0, 0.12, 0.9, ouro, 8, bevel=0, raio2=0.02)
    esfera("ponta_bola", (0, dy, zt + 7.05), 0.18, ouro, 8, 5)

    # ---- praça da frente: chafariz, fileira de mastros vazios, canteiros e postes
    fonte(0, -3.9, g, pedra2, marmore, agua, ouro, r=1.45)
    for s in (-1, 1):
        for x in (2.9, 4.2, 5.5):
            mx_ = s * x
            coluna("mastro_base", mx_, -1.4, g, 0.26, 0.3, marmore, 10, bevel=0.02)
            coluna("mastro", mx_, -1.4, g + 0.3, 0.06, 5.4, marmore, 8, bevel=0)
            esfera("mastro_ponta", (mx_, -1.4, g + 5.8), 0.14, ouro, 8, 5)
        # canteiros de sebe com topiarias
        bx("canteiro", s * 4.6, -4.0, g, 3.2, 2.2, 0.25, marmore, 0.03)
        bx("gramado", s * 4.6, -4.0, g + 0.25, 3.0, 2.0, 0.08, sebe, 0)
        for x in (3.6, 5.6):
            coluna("topiaria_pe", s * x, -4.0, g + 0.3, 0.08, 0.4, pedra2, 6, bevel=0)
            esfera("topiaria", (s * x, -4.0, g + 1.0), 0.45, sebe, 10, 6)
            esfera("topiaria", (s * x, -4.0, g + 1.65), 0.28, sebe, 8, 5)
        bx("sebe", s * 4.6, -2.65, g, 3.2, 0.4, 0.55, sebe, 0.12)
        poste_luz(s * 2.2, -5.4, g, vidro, ouro, vidro, alt=2.6)

    # ---- portão cerimonial: dois pilares altos com urnas, arco de ferro dourado e folhas abertas; grade na frente
    yp = -6.6
    for s in (-1, 1):
        bx("portal_pilar_base", s * 1.7, yp, g, 1.0, 1.0, 0.5, pedra2, 0.03)
        bx("portal_pilar", s * 1.7, yp, g + 0.5, 0.8, 0.8, 3.0, pedra, 0.03)
        bx("portal_pilar_topo", s * 1.7, yp, g + 3.5, 1.0, 1.0, 0.25, marmore, 0.03)
        coluna("portal_urna", s * 1.7, yp, g + 3.75, 0.3, 0.5, ouro, 10, bevel=0, raio2=0.18)
        esfera("portal_chama", (s * 1.7, yp, g + 4.4), 0.2, ouro, 8, 5)
        # folha do portão aberta para dentro, com barras douradas
        a = s * math.radians(-65)
        cxp = s * 1.25 - s * 0.6 * math.cos(math.radians(65))
        cyp = yp + 0.6 * math.sin(math.radians(65))
        for zz in (g + 0.3, g + 1.6, g + 2.4):
            cx("portao_trave", (cxp, cyp, zz), (1.2, 0.06, 0.07), ouro, 0, rot=(0, 0, a))
        for i in range(5):
            f = (i + 0.5) / 5 - 0.5
            coluna("portao_barra", cxp + math.cos(a) * f * 1.2, cyp + math.sin(a) * f * 1.2, g + 0.25, 0.03, 2.3,
                   vidro, 4, bevel=0)
            esfera("portao_ponta", (cxp + math.cos(a) * f * 1.2, cyp + math.sin(a) * f * 1.2, g + 2.6), 0.06, ouro, 6, 4)
        # grade de ferro com pontas douradas sobre mureta, do portão até o canto
        x0, x1 = s * 2.2, s * 6.75
        bx("mureta", (x0 + x1) / 2, yp, g, abs(x1 - x0), 0.45, 0.5, pedra, 0.03)
        cx("grade_trave", ((x0 + x1) / 2, yp, g + 1.5), (abs(x1 - x0), 0.06, 0.07), vidro, 0)
        n = int(abs(x1 - x0) / 0.32)
        for i in range(n):
            x = x0 + (x1 - x0) * (i + 0.5) / n
            coluna("grade", x, yp, g + 0.5, 0.025, 1.2, vidro, 4, bevel=0)
            coluna("grade_ponta", x, yp, g + 1.7, 0.05, 0.16, ouro, 4, bevel=0, raio2=0.0)
        bx("grade_pilar", s * 4.5, yp, g, 0.45, 0.45, 1.9, pedra, 0.03)
        bx("grade_pilar", s * 6.75, yp, g, 0.45, 0.45, 1.9, pedra, 0.03)
    # arco de ferro sobre o portão (meia-lua de barras) com medalhão no topo
    pts = []
    for i in range(9):
        t = i / 8 * math.pi
        pts.append((math.cos(t) * 1.7, yp, g + 3.75 + math.sin(t) * 1.0))
    for p0, p1 in zip(pts, pts[1:]):
        barra("portal_arco", p0, p1, 0.07, ouro, 5)
    cilindro("portal_medalhao", (0, yp, g + 4.75), 0.32, 0.08, ouro, 14, rot=(RX, 0, 0), bevel=0)
    # caminho de mármore do portão ao chafariz e à escadaria
    bx("caminho", 0, -5.6, g, 2.4, 2.4, 0.04, marmore, 0)
    bx("caminho", 0, -1.9, g, 2.4, 1.6, 0.04, marmore, 0)
    return juntar("predio_embassy_5")


MODELOS = {
    "predio_hospital_1": predio_hospital_1,
    "predio_hospital_5": predio_hospital_5,
    "predio_lab_1": predio_lab_1,
    "predio_lab_5": predio_lab_5,
    "predio_depot_1": predio_depot_1,
    "predio_depot_5": predio_depot_5,
    "predio_embassy_1": predio_embassy_1,
    "predio_embassy_5": predio_embassy_5,
}
