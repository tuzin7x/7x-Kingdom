# 7x Kingdom — prédios de serviço: hospital de campanha, centro de pesquisa, depósito de suprimentos e
# embaixada (aliança). Frente em -Y (ver base.py). Cerca de 14 × 14 studs (o laboratório tem 12 × 14).
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import (bloco, caixa, cilindro, coluna, esfera, janelas, juntar, mat, telhado, telhado4)  # noqa: E402

R90 = math.radians(90)


# ---------------------------------------------------------------- peças pequenas reaproveitadas
def cruz(nome, x, y, z, tam, esp, m, plano="xy"):
    """Cruz de dois braços iguais. plano 'xy' = deitada (telhado); 'xz' = em pé numa fachada voltada para Y."""
    b = tam / 3
    if plano == "xy":
        caixa(nome, (x, y, z), (tam, b, esp), m, 0.02)
        caixa(nome, (x, y, z + 0.005), (b, tam, esp + 0.01), m, 0.02)
    else:
        caixa(nome, (x, y, z), (tam, esp, b), m, 0.02)
        caixa(nome, (x, y - 0.005, z), (b, esp + 0.01, tam), m, 0.02)


def roda(nome, x, y, z, raio, larg, m):
    """Roda de veículo com eixo ao longo de X."""
    cilindro(nome, (x, y, z), raio, larg, m, 10, rot=(0, R90, 0), bevel=0.04)


def caixote(x, y, z0, t, madeira, ripa, rz=0.0):
    """Caixote de madeira com ripas em X nas faces da frente e de trás."""
    bloco("caixote", x, y, z0, t, t, t, madeira, 0.05, rz=rz)
    c, s = math.cos(rz), math.sin(rz)
    for lado in (-1, 1):
        ox, oy = -s * lado * (t / 2 + 0.01), c * lado * (t / 2 + 0.01)
        for a in (45, -45):
            caixa("ripa", (x + ox, y + oy, z0 + t / 2), (t * 1.25, 0.06, 0.14), ripa, 0.0,
                  rot=(0, math.radians(a), rz))
        caixa("ripa", (x + ox, y + oy, z0 + t - 0.08), (t, 0.07, 0.14), ripa, 0.0, rot=(0, 0, rz))
        caixa("ripa", (x + ox, y + oy, z0 + 0.08), (t, 0.07, 0.14), ripa, 0.0, rot=(0, 0, rz))


def barril(x, y, z0, cor, aro, deitado=False):
    """Barril de metal com dois aros."""
    if deitado:
        cilindro("barril", (x, y, z0 + 0.45), 0.45, 1.2, cor, 12, rot=(0, R90, 0), bevel=0.05)
        for dx in (-0.35, 0.35):
            cilindro("aro", (x + dx, y, z0 + 0.45), 0.48, 0.08, aro, 12, rot=(0, R90, 0), bevel=0)
    else:
        coluna("barril", x, y, z0, 0.45, 1.2, cor, 12, bevel=0.05)
        for dz in (0.28, 0.92):
            coluna("aro", x, y, z0 + dz - 0.04, 0.48, 0.08, aro, 12, bevel=0)
        coluna("tampa", x, y, z0 + 1.2, 0.1, 0.05, aro, 8, bevel=0)


def maca(x, y, z0, lona, ferro, rz=0.0):
    """Maca de campanha: quatro pés, duas varas e lona."""
    c, s = math.cos(rz), math.sin(rz)

    def p(dx, dy):
        return x + dx * c - dy * s, y + dx * s + dy * c

    for dx in (-0.35, 0.35):
        px, py = p(dx, 0)
        caixa("vara", (px, py, z0 + 0.55), (0.08, 2.4, 0.08), ferro, 0.0, rot=(0, 0, rz))
        for dy in (-0.9, 0.9):
            qx, qy = p(dx, dy)
            caixa("pe", (qx, qy, z0 + 0.27), (0.08, 0.08, 0.55), ferro, 0.0)
    caixa("lona_maca", (x, y, z0 + 0.6), (0.72, 1.9, 0.06), lona, 0.0, rot=(0, 0, rz))


def sebe(x, y, sx, sy, verde, alt=0.9):
    bloco("sebe", x, y, 0, sx, sy, alt, verde, 0.2)


# ---------------------------------------------------------------- hospital de campanha
def predio_hospital():
    branco = mat("branco", "#f4f2ec", 0.8)
    concreto = mat("concreto", "#b9b4a6", 0.9)
    vermelho = mat("vermelho", "#d9332b", 0.55)
    lona = mat("lona", "#8c9160", 0.95)
    vidro = mat("vidro", "#7fb7c9", 0.2, 0.2)
    escuro = mat("escuro", "#2c2f33", 0.6, 0.4)
    verde = mat("verde", "#4f7a3a", 0.95)
    lencol = mat("lencol", "#e6e9ea", 0.9)

    z0 = 0.4
    bloco("piso", 0, 0, 0, 14, 14, z0, concreto, 0.1)

    # prédio principal: dois andares, telhado plano com platibanda
    bx, by, bw, bd, bh = 1.6, 2.4, 9.6, 6.2, 5.6
    bloco("corpo", bx, by, z0, bw, bd, bh, branco, 0.08)
    bloco("rodape", bx, by, z0, bw + 0.2, bd + 0.2, 0.5, concreto, 0.05)
    for f in (1, 2):
        bloco("faixa", bx, by, z0 + f * 2.8 - 0.3, bw + 0.16, bd + 0.16, 0.28, vidro, 0.03)
    bloco("platibanda", bx, by, z0 + bh, bw + 0.3, bd + 0.3, 0.45, branco, 0.06)
    bloco("laje", bx, by, z0 + bh, bw - 0.4, bd - 0.4, 0.5, concreto, 0.02)
    yf = by - bd / 2 - 0.04
    for zj in (z0 + 1.55, z0 + 4.35):
        janelas("janela", bx - bw / 2 + 0.6, bx - 1.6, yf, zj, 2, 0.9, 1.2, vidro)
        janelas("janela", bx + 1.9, bx + bw / 2 - 0.5, yf, zj, 2, 0.9, 1.2, vidro)
        janelas("janela", by - bd / 2 + 0.6, by + bd / 2 - 0.6, bx + bw / 2 + 0.04, zj, 3, 0.9, 1.2, vidro, eixo="y")
        janelas("janela", by - bd / 2 + 0.6, by + bd / 2 - 0.6, bx - bw / 2 - 0.04, zj, 3, 0.9, 1.2, vidro, eixo="y")
    # cruz verde de saúde no telhado sobre um disco branco (a cruz vermelha é símbolo protegido) (visível de cima)
    zt = z0 + bh + 0.5
    coluna("disco", bx - 0.6, by + 0.2, zt, 2.4, 0.1, branco, 24, bevel=0)
    cruz("cruz_teto", bx - 0.6, by + 0.2, zt + 0.15, 3.3, 0.1, verde)
    # caixa-d'água e aparelhos no telhado
    for i, dx in enumerate((-0.5, 0.5)):
        coluna("caixa_agua_pe", bx + 3.0 + dx, by + 1.6, zt, 0.08, 1.0, escuro, 6, bevel=0)
    coluna("caixa_agua", bx + 3.0, by + 1.6, zt + 1.0, 0.9, 1.1, branco, 14)
    coluna("caixa_agua_tampa", bx + 3.0, by + 1.6, zt + 2.1, 0.95, 0.3, vermelho, 14, raio2=0.2)
    bloco("ar_cond", bx + 3.2, by - 1.4, zt, 1.2, 0.9, 0.6, concreto, 0.05)
    coluna("ventoinha", bx + 3.2, by - 1.4, zt + 0.6, 0.32, 0.06, escuro, 10, bevel=0)

    # pavilhão de entrada com oitão branco, beiral vermelho e cruz na fachada
    ex, ey = bx - 0.3, by - bd / 2 - 1.3
    bloco("entrada", ex, ey, z0, 4.2, 2.8, 3.3, branco, 0.06)
    telhado("entrada_telhado", ex, ey, z0 + 3.3, 4.2, 2.8, 1.7, vermelho, rz=0.0, beiral=0.2)
    # oitão da frente (triângulo branco embutido sob o telhado)
    telhado("oitao", ex, ey - 1.64, z0 + 3.3, 4.1, 0.08, 1.52, branco)
    cruz("cruz_fachada", ex, ey - 1.72, z0 + 3.95, 1.0, 0.08, verde, plano="xz")
    caixa("porta", (ex, ey - 1.42, z0 + 1.15), (1.8, 0.1, 2.3), vidro, 0.02)
    caixa("porta_div", (ex, ey - 1.47, z0 + 1.15), (0.08, 0.06, 2.3), branco, 0.0)
    # marquise vermelha e degraus
    caixa("marquise", (ex, ey - 1.95, z0 + 2.75), (3.4, 1.2, 0.16), vermelho, 0.04, rot=(math.radians(-8), 0, 0))
    for sx in (-1, 1):
        coluna("pilar_marquise", ex + sx * 1.5, ey - 2.4, z0, 0.08, 2.65, escuro, 6, bevel=0)
    bloco("degrau", ex, ey - 1.8, 0, 3.0, 0.8, z0 + 0.1, concreto, 0.03)

    # baia de ambulância: cobertura de lona sobre pilares, à direita
    ax, ay = 4.9, -4.0
    for sx in (-1, 1):
        bloco("baia_faixa", ax + sx * 1.45, ay - 0.4, z0, 0.12, 4.6, 0.02, branco, 0.0)
        coluna("pilar_baia", ax + sx * 1.55, -2.9, z0, 0.09, 3.3, escuro, 6, bevel=0)
    # telhado de uma água encostado na fachada
    caixa("baia_teto", (ax, -1.85, z0 + 3.55), (3.6, 2.5, 0.14), vermelho, 0.04, rot=(math.radians(-9), 0, 0))
    caixa("baia_viga", (ax, -2.9, z0 + 3.3), (3.3, 0.12, 0.12), escuro, 0.0)
    # ambulância apontando para a rua (-Y)
    zr = z0 + 0.45
    caixa("amb_bau", (ax, ay + 0.6, zr + 1.0), (1.9, 2.6, 1.7), branco, 0.12)
    caixa("amb_cabine", (ax, ay - 1.15, zr + 0.7), (1.8, 1.1, 1.2), branco, 0.12)
    caixa("amb_capo", (ax, ay - 1.85, zr + 0.4), (1.7, 0.5, 0.6), branco, 0.1)
    caixa("amb_parabrisa", (ax, ay - 1.6, zr + 1.0), (1.5, 0.08, 0.5), vidro, 0.02, rot=(math.radians(-15), 0, 0))
    caixa("amb_faixa", (ax, ay + 0.6, zr + 0.6), (1.95, 2.65, 0.25), vermelho, 0.02)
    for sx in (-1, 1):
        # cruz nas laterais do baú
        caixa("amb_cruz", (ax + sx * 0.97, ay + 0.6, zr + 1.3), (0.04, 0.7, 0.23), verde, 0.0)
        caixa("amb_cruz", (ax + sx * 0.97, ay + 0.6, zr + 1.3), (0.04, 0.23, 0.7), verde, 0.0)
        caixa("amb_farol", (ax + sx * 0.6, ay - 2.11, zr + 0.45), (0.3, 0.05, 0.2), lencol, 0.0)
        for sy in (-1.3, 1.1):
            roda("amb_roda", ax + sx * 0.85, ay + sy, z0 + 0.4, 0.4, 0.3, escuro)
    caixa("amb_sirene", (ax, ay - 1.15, zr + 1.4), (0.7, 0.3, 0.2), vermelho, 0.05)
    caixa("amb_para_choque", (ax, ay - 2.12, zr + 0.1), (1.8, 0.1, 0.2), escuro, 0.03)

    # barracas de campanha à esquerda, com cruz verde sobre quadrado branco no teto
    for ty in (-3.9, 0.9):
        tx = -4.7
        bloco("barraca_base", tx, ty, z0, 3.2, 4.0, 0.08, lona, 0.0)
        bloco("barraca_parede", tx, ty, z0, 3.0, 3.8, 0.9, lona, 0.04)
        telhado("barraca_teto", tx, ty, z0 + 0.9, 3.0, 3.8, 1.5, lona, beiral=0.15)
        # porta aberta na frente
        caixa("barraca_porta", (tx, ty - 1.92, z0 + 0.85), (1.0, 0.06, 1.6), escuro, 0.0)
        # remendo branco com cruz nas duas águas
        ang = math.atan2(1.5, 1.65)
        for sx in (-1, 1):
            rot = (0, sx * ang, 0)
            px = tx + sx * 0.84
            nx, nz = sx * math.sin(ang), math.cos(ang)
            caixa("barraca_selo", (px + nx * 0.03, ty, z0 + 1.66 + nz * 0.03), (0.9, 1.1, 0.04), lencol, 0.0, rot=rot)
            caixa("barraca_cruz", (px + nx * 0.06, ty, z0 + 1.66 + nz * 0.06), (0.24, 0.75, 0.04), verde, 0.0, rot=rot)
            caixa("barraca_cruz", (px + nx * 0.065, ty, z0 + 1.66 + nz * 0.065), (0.75, 0.24, 0.04), verde, 0.0, rot=rot)
        for sy in (-1, 1):
            coluna("estaca", tx, ty + sy * 2.05, z0, 0.06, 2.6, escuro, 6, bevel=0)

    # macas na frente das barracas e na porta
    maca(-2.3, -5.6, z0, lencol, escuro, rz=math.radians(90))
    maca(-2.4, -3.0, z0, lencol, escuro, rz=math.radians(80))
    maca(1.5, -5.9, z0, lencol, escuro, rz=math.radians(90))

    # caixas de suprimento com cruz
    for (cx, cy) in ((-6.0, 3.9), (-5.2, 3.9)):
        bloco("caixa_med", cx, cy + 0.4, z0, 0.7, 0.7, 0.6, branco, 0.04)
        caixa("caixa_med_cruz", (cx, cy + 0.04, z0 + 0.3), (0.35, 0.02, 0.12), verde, 0.0)
        caixa("caixa_med_cruz", (cx, cy + 0.04, z0 + 0.3), (0.12, 0.02, 0.35), verde, 0.0)

    # jardim: sebes no fundo e arbustos
    sebe(0.6, 6.3, 11.6, 0.9, verde)
    for (sx, sy) in ((-6.0, 6.2), (6.0, 6.2), (-1.8, -6.2)):
        esfera("arbusto", (sx, sy, z0 + 0.6), 0.75, verde, 10, 6)
    return juntar("predio_hospital")


# ---------------------------------------------------------------- centro de pesquisa
def predio_lab():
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

    # bloco principal (dois volumes encaixados), faixas de vidro corridas
    bx, by, bw, bd, bh = -1.3, 1.9, 7.6, 7.4, 6.4
    bloco("corpo", bx, by, z0, bw, bd, bh, branco, 0.1)
    bloco("rodape", bx, by, z0, bw + 0.2, bd + 0.2, 0.45, concreto, 0.05)
    for zf in (z0 + 1.2, z0 + 3.9):
        bloco("vidro_faixa", bx, by, zf, bw + 0.1, bd + 0.1, 1.5, vidro, 0.03)
        bloco("vidro_parapeito", bx, by, zf - 0.22, bw + 0.24, bd + 0.24, 0.22, escuro, 0.03)
        for i in range(7):
            x = bx - bw / 2 + 0.55 + i * (bw - 1.1) / 6
            caixa("montante", (x, by - bd / 2 - 0.08, zf + 0.75), (0.12, 0.1, 1.5), branco, 0.0)
    bloco("platibanda", bx, by, z0 + bh, bw + 0.3, bd + 0.3, 0.35, escuro, 0.05)
    bloco("laje", bx, by, z0 + bh, bw - 0.3, bd - 0.3, 0.4, concreto, 0.02)
    zt = z0 + bh + 0.4
    # claraboias inclinadas (dente de serra) no telhado
    for i in range(3):
        caixa("claraboia", (bx - 2.0 + i * 1.5, by + 2.0, zt + 0.4), (1.1, 2.2, 0.08), vidro, 0.02,
              rot=(0, math.radians(35), 0))
        caixa("claraboia_aba", (bx - 2.0 + i * 1.5 + 0.32, by + 2.0, zt + 0.4), (0.08, 2.2, 0.9), branco, 0.02)
    # torre de antena treliçada com luz no topo
    tx, ty = bx - 2.4, by - 1.8
    for k in range(3):
        lado = 0.9 - k * 0.25
        z = zt + k * 1.2
        for sx in (-1, 1):
            for sy in (-1, 1):
                coluna("trelica", tx + sx * lado / 2, ty + sy * lado / 2, z, 0.05, 1.2, metal, 6, bevel=0)
        bloco("trelica_anel", tx, ty, z + 1.1, lado + 0.1, lado + 0.1, 0.1, vermelho if k == 1 else metal, 0.0)
    coluna("antena", tx, ty, zt + 3.6, 0.05, 1.2, metal, 6, bevel=0)
    esfera("luz", (tx, ty, zt + 4.85), 0.2, vermelho, 10, 6)
    # antena parabólica no telhado
    dx, dy = bx + 1.6, by - 1.2
    coluna("disco_base", dx, dy, zt, 0.45, 0.5, escuro, 10)
    coluna("disco_haste", dx, dy, zt + 0.5, 0.12, 0.9, metal, 8, bevel=0)
    cilindro("disco", (dx, dy - 0.1, zt + 1.75), 1.25, 0.35, branco, 20, rot=(math.radians(55), 0, 0), raio2=0.4)
    cilindro("disco_foco", (dx, dy - 0.55, zt + 2.05), 0.04, 1.2, metal, 6, rot=(math.radians(55), 0, 0), bevel=0)
    esfera("disco_ponta", (dx, dy - 0.95, zt + 2.35), 0.12, vermelho, 8, 5)
    # duas antenas finas de rádio
    for (ax, ay) in ((bx + 3.2, by + 3.0), (bx + 2.6, by + 3.2)):
        coluna("antena_fina", ax, ay, zt, 0.04, 2.4, metal, 6, bevel=0)

    # entrada envidraçada com marquise na frente
    ex, ey = bx - 1.0, by - bd / 2 - 1.0
    bloco("hall", ex, ey, z0, 3.4, 2.0, 2.8, vidro, 0.03)
    bloco("hall_teto", ex, ey - 0.3, z0 + 2.8, 4.2, 2.8, 0.25, branco, 0.06)
    for sx in (-1, 1):
        bloco("hall_moldura", ex + sx * 1.7, ey, z0, 0.2, 2.05, 2.8, branco, 0.02)
        coluna("hall_pilar", ex + sx * 1.9, ey - 1.5, z0, 0.08, 2.8, escuro, 6, bevel=0)
    caixa("porta", (ex, ey - 1.03, z0 + 1.1), (1.4, 0.06, 2.2), escuro, 0.02)
    bloco("degrau", ex, ey - 1.5, 0, 3.0, 0.8, z0 + 0.1, concreto, 0.03)

    # observatório com cúpula branca e fenda aberta (frente à direita)
    ox, oy = 3.4, -3.6
    coluna("obs_base", ox, oy, z0, 2.0, 2.6, branco, 20, bevel=0.05)
    coluna("obs_cinta", ox, oy, z0 + 2.4, 2.15, 0.3, concreto, 20, bevel=0.03)
    esfera("obs_cupula", (ox, oy, z0 + 2.7), 1.9, branco, 20, 10, meia=True)
    # fenda: faixa escura do topo até a borda, voltada para a câmera
    for k in range(6):
        a = math.radians(6 + k * 15)
        r = 1.9
        caixa("obs_fenda", (ox, oy - r * math.cos(a), z0 + 2.7 + r * math.sin(a)), (0.6, 0.1, 0.56), escuro, 0.0,
              rot=(-a, 0, 0))
    # telescópio saindo pela fenda
    cilindro("telescopio", (ox, oy - 1.3, z0 + 4.2), 0.24, 1.7, metal, 10, rot=(math.radians(-45), 0, 0))
    caixa("obs_porta", (ox, oy - 1.98, z0 + 1.0), (0.9, 0.12, 1.8), escuro, 0.02)
    # escada de acesso
    bloco("obs_degrau", ox, oy - 2.3, 0, 1.4, 0.6, z0 + 0.1, concreto, 0.03)

    # tanques de vidro com líquido verde (frente à esquerda)
    for i, gx in enumerate((-4.8, -3.4)):
        gy = -5.6
        coluna("tanque_base", gx, gy, z0, 0.62, 0.35, escuro, 12)
        coluna("tanque_liquido", gx, gy, z0 + 0.35, 0.45, 1.7, neon, 12, bevel=0)
        coluna("tanque_tampa", gx, gy, z0 + 2.05, 0.62, 0.3, escuro, 12)
        for k in range(3):
            a = k / 3 * math.tau + 0.5
            coluna("tanque_haste", gx + math.cos(a) * 0.55, gy + math.sin(a) * 0.55, z0 + 0.35, 0.05, 1.7, metal, 6, bevel=0)
        cilindro("tanque_cano", (gx, gy + 0.9, z0 + 2.2), 0.08, 1.4, metal, 6, rot=(R90, 0, 0), bevel=0)

    # geradores ao lado direito (fundo): caixas com grade, ventoinha e tubos
    for k, gy in enumerate((1.6, 4.6)):
        gx = 4.1
        bloco("gerador", gx, gy, z0, 2.4, 2.2, 1.6, amarelo, 0.08)
        bloco("gerador_base", gx, gy, z0, 2.6, 2.4, 0.25, escuro, 0.04)
        for i in range(4):
            caixa("grade", (gx - 1.22, gy - 0.7 + i * 0.47, z0 + 0.9), (0.06, 0.25, 1.0), escuro, 0.0)
        coluna("ventoinha_aro", gx + 0.3, gy, z0 + 1.6, 0.7, 0.12, escuro, 14)
        coluna("ventoinha", gx + 0.3, gy, z0 + 1.72, 0.55, 0.05, metal, 14, bevel=0)
        coluna("escape", gx - 0.6, gy + 0.7, z0 + 1.6, 0.12, 0.9, escuro, 8, bevel=0)
    # cabos/tubos entre geradores e prédio
    cilindro("tubo", (bx + bw / 2 + 1.0, 3.1, z0 + 0.9), 0.12, 2.0, metal, 8, rot=(0, R90, 0), bevel=0)
    cilindro("tubo", (bx + bw / 2 + 0.6, 3.1, z0 + 0.45), 0.12, 0.9, metal, 8, bevel=0)

    # postes de luz e faixas amarelas no chão
    for (px, py) in ((-5.4, -2.0), (1.0, -6.4)):
        coluna("poste", px, py, z0, 0.07, 2.8, escuro, 6, bevel=0)
        caixa("luminaria", (px, py, z0 + 2.85), (0.5, 0.3, 0.15), branco, 0.03)
    for i in range(4):
        caixa("faixa_chao", (0.2 + i * 0.7 - 1.0, -6.2, z0 + 0.01), (0.35, 0.9, 0.02), amarelo, 0.0)
    return juntar("predio_lab")


# ---------------------------------------------------------------- depósito de suprimentos
def predio_depot():
    madeira = mat("madeira", "#a8875a", 0.85)
    madeira2 = mat("madeira_escura", "#6b4a2a", 0.85)
    ferrugem = mat("telhado", "#b5452f", 0.7, 0.3)
    concreto = mat("concreto", "#9a968a", 0.9)
    metal = mat("metal", "#5b5f63", 0.45, 0.7)
    amarelo = mat("amarelo", "#e2b84a", 0.5, 0.3)
    oliva = mat("oliva", "#4a5536", 0.7, 0.2)
    lona = mat("lona", "#8c8a5c", 0.95)

    z0 = 0.3
    bloco("piso", 0, 0, 0, 14, 14, z0, concreto, 0.1)

    # galpão de madeira com base de pedra, ripas verticais e telhado de chapa ondulada
    gx, gy, gw, gd, gh = 0.0, 2.6, 11.6, 6.6, 4.4
    zg = z0 + 1.0  # o galpão fica na altura da plataforma de carga
    bloco("embasamento", gx, gy, z0, gw + 0.3, gd + 0.3, 1.0, concreto, 0.06)
    bloco("galpao", gx, gy, zg, gw, gd, gh, madeira, 0.05)
    for i in range(13):
        x = gx - gw / 2 + 0.3 + i * (gw - 0.6) / 12
        caixa("mata_junta", (x, gy - gd / 2 - 0.04, zg + gh / 2), (0.12, 0.08, gh), madeira2, 0.0)
    for sx in (-1, 1):
        for i in range(6):
            y = gy - gd / 2 + 0.4 + i * (gd - 0.8) / 5
            caixa("mata_junta", (gx + sx * (gw / 2 + 0.04), y, zg + gh / 2), (0.08, 0.12, gh), madeira2, 0.0)
        bloco("cunhal", gx + sx * (gw / 2), gy - gd / 2, zg, 0.3, 0.3, gh, madeira2, 0.03)
    bloco("viga_topo", gx, gy, zg + gh, gw + 0.3, gd + 0.3, 0.3, madeira2, 0.04)
    zr = zg + gh + 0.3
    telhado("telhado", gx, gy, zr, gd + 0.3, gw + 0.3, 2.4, ferrugem, rz=math.pi / 2, beiral=0.3)
    # ondulação da chapa: frisos ao longo da queda d'água (nas duas águas)
    ang = math.atan2(2.4, (gd + 0.9) / 2)
    comp = math.hypot(2.4, (gd + 0.9) / 2)
    for sy in (-1, 1):
        for i in range(11):
            x = gx - gw / 2 + 0.2 + i * (gw - 0.4) / 10
            caixa("friso", (x, gy + sy * (gd + 0.9) / 4, zr + 1.2 + 0.06), (0.1, comp, 0.08), ferrugem, 0.0,
                  rot=(-sy * ang, 0, 0))
    caixa("cumeeira", (gx, gy, zr + 2.45), (gw + 0.9, 0.35, 0.2), metal, 0.04)
    # oitões fechados com janela redonda (laterais)
    for sx in (-1, 1):
        cilindro("oculo", (gx + sx * (gw / 2 + 0.38), gy, zr + 0.8), 0.45, 0.1, metal, 12, rot=(0, R90, 0), bevel=0)
    # janelas altas nas laterais
    janelas("janela", gy - 2.0, gy + 2.0, gx + gw / 2 + 0.06, zg + 3.2, 2, 1.1, 0.8, metal, eixo="y")
    janelas("janela", gy - 2.0, gy + 2.0, gx - gw / 2 - 0.06, zg + 3.2, 2, 1.1, 0.8, metal, eixo="y")

    # plataforma de carga na frente, com dois portões de aço emoldurados de amarelo
    fy = gy - gd / 2
    bloco("plataforma", gx, fy - 1.1, z0, gw - 0.4, 2.2, 1.0, concreto, 0.05)
    caixa("plataforma_borda", (gx, fy - 2.22, z0 + 0.85), (gw - 0.4, 0.1, 0.3), amarelo, 0.02)
    for sx in (-1, 1):
        px = gx + sx * 2.7
        bloco("portao_moldura", px, fy - 0.05, zg, 3.5, 0.2, 3.5, amarelo, 0.04)
        bloco("portao", px, fy - 0.12, zg, 3.0, 0.15, 3.25, metal, 0.02)
        for i in range(6):
            caixa("portao_friso", (px, fy - 0.22, zg + 0.3 + i * 0.5), (2.9, 0.04, 0.08), concreto, 0.0)
        # para-choques de borracha da doca
        for dx in (-1.2, 1.2):
            caixa("batente", (px + dx, fy - 2.24, z0 + 0.5), (0.35, 0.15, 0.5), madeira2, 0.03)
    # toldo de chapa sobre a doca, com mãos-francesas
    caixa("toldo", (gx, fy - 1.0, zg + 3.85), (gw - 0.6, 2.0, 0.12), ferrugem, 0.03, rot=(math.radians(-10), 0, 0))
    for sx in (-5.0, 0.0, 5.0):
        caixa("mao_francesa", (gx + sx, fy - 0.55, zg + 3.35), (0.12, 0.12, 1.2), madeira2, 0.0,
              rot=(math.radians(45), 0, 0))
    # escada lateral da plataforma
    for i in range(3):
        bloco("degrau", gx, fy - 2.45 - i * 0.35, z0, 1.6, 0.4, 1.0 - (i + 1) * 0.3, concreto, 0.02)
    # luminária sobre o meio
    caixa("lampada", (gx, fy - 0.2, zg + 3.65), (0.5, 0.4, 0.2), amarelo, 0.03)

    # pilha de caixotes à esquerda (frente)
    t = 1.0
    for (cx, cy, cz, rz) in ((-5.6, -3.4, 0, 0.0), (-4.5, -3.4, 0, 0.0), (-5.6, -4.5, 0, 0.0),
                             (-4.5, -4.6, 0, 0.15), (-5.05, -3.45, 1, 0.0), (-5.6, -4.5, 1, 0.1),
                             (-5.3, -3.9, 2, 0.3), (-3.6, -5.7, 0, -0.2)):
        caixote(cx, cy, z0 + cz * t, t * (0.95 if cz < 2 else 0.85), madeira, madeira2, rz)
    # palete com caixas cobertas por lona
    bloco("palete", -5.2, -6.1, z0, 1.6, 1.2, 0.18, madeira2, 0.02)
    bloco("carga_lona", -5.2, -6.1, z0 + 0.18, 1.5, 1.1, 0.9, lona, 0.15)

    # barris à direita: em pé e deitados
    for (bx, by) in ((3.6, -4.0), (4.55, -4.0), (5.5, -4.0), (4.05, -4.9), (5.0, -4.9), (5.95, -4.9)):
        barril(bx, by, z0, oliva, metal)
    barril(4.55, -4.45, z0 + 1.2, oliva, metal)
    barril(5.3, -6.0, z0, oliva, metal, deitado=True)
    barril(3.9, -6.1, z0, oliva, metal, deitado=True)
    caixa("calco", (5.3, -6.0, z0 + 0.1), (1.4, 0.2, 0.2), madeira2, 0.02)

    # empilhadeira amarela no meio do pátio, garfo virado para a doca
    fx, fyy = 0.6, -4.6
    zr0 = z0 + 0.35
    bloco("emp_chassi", fx, fyy, zr0, 1.4, 1.9, 0.8, amarelo, 0.1)
    bloco("emp_contrapeso", fx, fyy - 0.95, zr0, 1.4, 0.5, 1.0, metal, 0.12)
    bloco("emp_banco", fx, fyy - 0.35, zr0 + 0.8, 0.7, 0.6, 0.35, madeira2, 0.08)
    for sx in (-1, 1):
        coluna("emp_haste", fx + sx * 0.6, fyy - 0.6, zr0 + 0.8, 0.05, 1.5, metal, 6, bevel=0)
        coluna("emp_haste", fx + sx * 0.6, fyy + 0.5, zr0 + 0.8, 0.05, 1.5, metal, 6, bevel=0)
        bloco("emp_torre", fx + sx * 0.45, fyy + 1.05, zr0 - 0.2, 0.14, 0.14, 2.6, metal, 0.02)
        caixa("emp_garfo", (fx + sx * 0.35, fyy + 1.65, z0 + 0.15), (0.16, 1.2, 0.08), metal, 0.0)
        roda("emp_roda", fx + sx * 0.75, fyy + 0.55, z0 + 0.35, 0.35, 0.3, metal)
        roda("emp_roda", fx + sx * 0.75, fyy - 0.6, z0 + 0.3, 0.3, 0.3, metal)
    bloco("emp_teto", fx, fyy, zr0 + 2.3, 1.35, 1.35, 0.1, amarelo, 0.03)
    caixa("emp_carro", (fx, fyy + 1.05, zr0 + 0.5), (1.1, 0.12, 0.9), metal, 0.02)
    caixa("emp_volante", (fx, fyy + 0.2, zr0 + 1.25), (0.4, 0.06, 0.4), madeira2, 0.0, rot=(math.radians(-40), 0, 0))
    # caixote no garfo
    caixote(fx, fyy + 1.7, z0 + 0.22, 0.85, madeira, madeira2)

    # puxadinho lateral (escritório) à direita, atrás
    bloco("escritorio", 6.2, 5.2, z0, 1.6, 3.0, 2.6, madeira2, 0.04)
    telhado("escritorio_teto", 6.2, 5.2, z0 + 2.6, 1.8, 3.2, 0.5, ferrugem, beiral=0.1)
    caixa("escritorio_porta", (7.02, 4.6, z0 + 0.95), (0.08, 0.7, 1.6), metal, 0.0)
    return juntar("predio_depot")


# ---------------------------------------------------------------- embaixada (aliança)
def predio_embassy():
    pedra = mat("pedra", "#efe3c6", 0.8)
    pedra2 = mat("pedra_escura", "#c4b58f", 0.85)
    marmore = mat("marmore", "#f7f3ea", 0.4)
    verde = mat("cobre", "#3f8f7a", 0.55, 0.3)
    vidro = mat("vidro", "#2b3a4c", 0.2, 0.3)
    madeira = mat("madeira", "#4a3420", 0.75)
    ouro = mat("ouro", "#e2b84a", 0.3, 0.9)
    sebe_m = mat("sebe", "#3f6f3a", 0.95)

    # terraço e caminho central
    bloco("terraco", 0, 1.6, 0, 13.6, 10.4, 0.6, pedra2, 0.1)
    bloco("caminho", 0, -4.7, 0, 2.4, 4.4, 0.12, marmore, 0.03)
    for i in range(4):
        bloco("degrau", 0, -3.15 - i * 0.4, 0, 4.0 + i * 0.4, 0.6, 0.8 - i * 0.2, marmore, 0.03)
    z0 = 0.6

    # palacete de dois andares
    bx, by, bw, bd, bh = 0.0, 2.4, 10.4, 6.0, 5.6
    bloco("corpo", bx, by, z0, bw, bd, bh, pedra, 0.08)
    bloco("embasamento", bx, by, z0, bw + 0.2, bd + 0.2, 0.6, pedra2, 0.05)
    bloco("friso", bx, by, z0 + 2.75, bw + 0.16, bd + 0.16, 0.25, marmore, 0.03)
    bloco("cornija", bx, by, z0 + bh, bw + 0.5, bd + 0.5, 0.4, marmore, 0.06)
    telhado4("telhado", bx, by, z0 + bh + 0.4, bw + 0.5, bd + 0.5, 2.0, verde, topo=0.0, beiral=0.1)
    # cunhais (pilastras de canto)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bloco("cunhal", bx + sx * bw / 2, by + sy * bd / 2, z0, 0.5, 0.5, bh, marmore, 0.04)
    yf = by - bd / 2 - 0.04
    # janelas altas com verga e peitoril (dois andares), deixando o centro para o pórtico
    for x in (-4.3, -3.0, 3.0, 4.3):
        for zc in (z0 + 1.55, z0 + 4.25):
            caixa("janela", (x, yf, zc), (0.75, 0.12, 1.5), vidro, 0.02)
            caixa("verga", (x, yf - 0.04, zc + 0.88), (0.95, 0.14, 0.2), marmore, 0.02)
            caixa("peitoril", (x, yf - 0.06, zc - 0.82), (0.95, 0.2, 0.1), marmore, 0.02)
    for sx in (-1, 1):
        janelas("janela", by - 1.8, by + 1.8, bx + sx * (bw / 2 + 0.04), z0 + 1.55, 3, 0.75, 1.5, vidro, eixo="y")
        janelas("janela", by - 1.8, by + 1.8, bx + sx * (bw / 2 + 0.04), z0 + 4.25, 3, 0.75, 1.5, vidro, eixo="y")

    # pórtico de 4 colunas com sacada (varanda) em cima
    py = by - bd / 2 - 1.2
    bloco("piso_portico", 0, py + 0.1, z0, 5.2, 2.6, 0.2, marmore, 0.03)
    for i in range(4):
        x = -1.95 + i * 1.3
        coluna("base_col", x, py - 0.5, z0 + 0.2, 0.36, 0.25, pedra2, 12)
        coluna("coluna", x, py - 0.5, z0 + 0.45, 0.26, 2.35, marmore, 14, bevel=0)
        coluna("capitel", x, py - 0.5, z0 + 2.8, 0.36, 0.22, pedra2, 12)
    bloco("laje_sacada", 0, py + 0.1, z0 + 3.0, 5.4, 2.8, 0.35, marmore, 0.05)
    # balaústres da sacada
    zs = z0 + 3.35
    for i in range(13):
        x = -2.4 + i * 0.4
        coluna("balaustre", x, py - 1.15, zs, 0.08, 0.6, marmore, 6, bevel=0, raio2=0.05)
    for sx in (-1, 1):
        for i in range(5):
            coluna("balaustre", sx * 2.55, py - 0.75 + i * 0.4, zs, 0.08, 0.6, marmore, 6, bevel=0, raio2=0.05)
    caixa("corrimao", (0, py - 1.15, zs + 0.65), (5.3, 0.22, 0.12), pedra2, 0.03)
    for sx in (-1, 1):
        caixa("corrimao", (sx * 2.55, py - 0.1, zs + 0.65), (0.22, 2.2, 0.12), pedra2, 0.03)
    # porta da frente e porta-janela da sacada
    caixa("porta", (0, yf, z0 + 1.35), (1.5, 0.14, 2.5), madeira, 0.03)
    caixa("porta_arco", (0, yf - 0.03, z0 + 2.7), (1.8, 0.16, 0.22), ouro, 0.02)
    caixa("porta_sacada", (0, yf, zs + 1.05), (1.3, 0.12, 2.1), vidro, 0.02)
    for sx in (-1, 1):
        caixa("porta_sacada_lado", (sx * 1.3, yf, zs + 0.9), (0.7, 0.12, 1.7), vidro, 0.02)
    # frontão sobre a fachada central, com óculo
    caixa("ressalto", (0, yf - 0.1, z0 + bh / 2), (4.0, 0.2, bh), pedra, 0.04)
    zc = z0 + bh + 0.4
    # cumeeira ao longo de Y: o triângulo fica virado para a frente; o telhado verde entra no telhado principal
    telhado("frontao", 0, yf - 0.6, zc, 4.4, 0.8, 1.35, marmore)
    telhado("frontao_teto", 0, yf + 0.62, zc + 0.08, 4.9, 3.0, 1.5, verde)
    cilindro("oculo", (0, yf - 1.02, zc + 0.5), 0.3, 0.06, ouro, 14, rot=(R90, 0, 0), bevel=0)

    # cúpula sobre tambor com anel de janelas, atrás
    dy = by + 0.6
    zt = z0 + bh + 0.4
    coluna("tambor", 0, dy, zt + 0.8, 1.9, 1.6, pedra, 20)
    for k in range(10):
        a = k / 10 * math.tau
        caixa("tambor_janela", (math.cos(a) * 1.92, dy + math.sin(a) * 1.92, zt + 1.65), (0.12, 0.4, 0.8), vidro, 0.0,
              rot=(0, 0, a))
    coluna("tambor_cinta", 0, dy, zt + 2.4, 2.1, 0.3, marmore, 20)
    esfera("cupula", (0, dy, zt + 2.7), 1.85, verde, 20, 10, meia=True)
    coluna("lanterna", 0, dy, zt + 4.45, 0.35, 0.6, marmore, 10)
    coluna("ponta", 0, dy, zt + 5.05, 0.25, 0.9, ouro, 10, raio2=0.02)

    # jardim: sebes baixas dos dois lados do caminho, topiarias e canteiros
    for sx in (-1, 1):
        sebe(sx * 3.65, -4.25, 3.3, 0.7, sebe_m, 0.75)
        sebe(sx * 6.35, -5.35, 0.7, 2.9, sebe_m, 0.75)
        coluna("vaso", sx * 1.6, -5.9, 0, 0.35, 0.5, pedra2, 10)
        esfera("topiaria", (sx * 1.6, -5.9, 1.0), 0.55, sebe_m, 12, 8)
        for x in (3.6, 5.4):
            esfera("arbusto", (sx * x, -5.4, 0.4), 0.5, sebe_m, 10, 6)
        # canteiros nas laterais do terraço
        bloco("canteiro", sx * 6.15, 2.4, z0, 0.8, 5.0, 0.5, sebe_m, 0.15)
    # mastros vazios em fileira na frente (sem bandeiras)
    for x in (-4.6, -2.8, 2.8, 4.6):
        coluna("mastro_base", x, -6.5, 0, 0.3, 0.35, pedra2, 10)
        coluna("mastro", x, -6.5, 0.35, 0.07, 5.6, marmore, 8, bevel=0)
        esfera("mastro_ponta", (x, -6.5, 6.0), 0.16, ouro, 10, 6)
    # postes de luz nos cantos da escadaria, sobre o terraço
    for sx in (-1, 1):
        coluna("poste", sx * 2.7, -3.2, z0, 0.07, 2.0, madeira, 6, bevel=0)
        esfera("lampiao", (sx * 2.7, -3.2, z0 + 2.15), 0.22, ouro, 10, 6)
    return juntar("predio_embassy")


MODELOS = {
    "predio_hospital": predio_hospital,
    "predio_lab": predio_lab,
    "predio_depot": predio_depot,
    "predio_embassy": predio_embassy,
}
