# 7x Kingdom — Marco da Nação: o monumento famoso de cada país, como decoração da cidade.
# decor_landmark_<nação>: br (Cristo no morro), us (estátua da tocha), su (torre do Kremlin),
# uk (torre do relógio), fr (torre de ferro). Frente em -Y (ver base.py), chão em z = 0, 1 unidade = 1 stud.
# Cabem num quadrado de ~7 studs (o jogo ajusta a largura). Peças "_brilho" (chama, joia, relógios) viram Neon.
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from base import caixa, cilindro, coluna, esfera, juntar, malha, mat, telhado4  # noqa: E402
from mapa.inimigos import cx, esc  # noqa: E402


def estrela_solida(nome, x, y, z, r1, r2, esp, m, pontas=5, plano="xz"):
    """Estrela extrudada (espessura esp). plano xz: de pé, virada para -Y; xy: deitada."""
    vs, n = [], pontas * 2
    for k in (-1, 1):
        for i in range(n):
            a = math.pi / 2 + i * math.pi / pontas
            r = r1 if i % 2 == 0 else r2
            if plano == "xz":
                vs.append((math.cos(a) * r, k * esp / 2, math.sin(a) * r))
            else:
                vs.append((math.cos(a) * r, math.sin(a) * r, k * esp / 2))
    fs = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    for i in range(n):
        j = (i + 1) % n
        fs.append((i, j, n + j, n + i))
    return malha(nome, vs, fs, m, (x, y, z), bevel=0)


def relogio(x, y, z, r, face, aro, ponteiro, eixo="y", sinal=-1):
    """Mostrador redondo com aro e ponteiros numa fachada (normal no eixo dado)."""
    rot = (math.pi / 2, 0, 0) if eixo == "y" else (0, math.pi / 2, 0)
    off = (0, sinal * 0.06, 0) if eixo == "y" else (sinal * 0.06, 0, 0)
    cilindro("aro", (x, y, z), r + 0.12, 0.1, aro, 20, rot=rot, bevel=0.02)
    cilindro("mostrador", (x + off[0], y + off[1], z), r, 0.1, face, 20, rot=rot, bevel=0)
    d = 0.12
    if eixo == "y":
        cx("ponteiro", (x, y + sinal * d, z + r * 0.3), (0.08, 0.04, r * 0.6), ponteiro, 0)
        cx("ponteiro", (x + r * 0.22, y + sinal * d, z), (r * 0.45, 0.04, 0.08), ponteiro, 0)
    else:
        cx("ponteiro", (x + sinal * d, y, z + r * 0.3), (0.04, 0.08, r * 0.6), ponteiro, 0)
        cx("ponteiro", (x + sinal * d, y + r * 0.22, z), (0.04, r * 0.45, 0.08), ponteiro, 0)


def quatro_relogios(cx0, cy0, z, meia, r, face, aro, ponteiro):
    relogio(cx0, cy0 - meia, z, r, face, aro, ponteiro, "y", -1)
    relogio(cx0, cy0 + meia, z, r, face, aro, ponteiro, "y", 1)
    relogio(cx0 - meia, cy0, z, r, face, aro, ponteiro, "x", -1)
    relogio(cx0 + meia, cy0, z, r, face, aro, ponteiro, "x", 1)


# ---------------------------------------------------------------- Brasil
def landmark_br():
    grama = mat("grama", "#5f8f3a", 0.9)
    rocha = mat("rocha", "#86806e", 0.9)
    pedra = mat("pedra_sabao", "#ece8dc", 0.55)
    base = mat("pedestal", "#cfc8b4", 0.7)
    luz = mat("holofote", "#ffe7a0", 0.3, emissao=2.0)
    # morro: tronco de cone de rocha com mata por cima e pedras soltas
    coluna("morro", 0, 0, 0, 3.4, 2.6, rocha, 10, bevel=0.2, raio2=1.6)
    esc("mata", (-1.2, -0.6, 1.6), 1.6, grama, 10, 6, sz=0.7)
    esc("mata", (1.4, 0.9, 1.4), 1.5, grama, 10, 6, sz=0.7)
    esc("mata", (0.3, 1.7, 1.2), 1.3, grama, 10, 6, sz=0.6)
    esc("mata", (1.6, -1.4, 0.9), 1.1, grama, 10, 6, sz=0.6)
    for x, y, r in ((-2.4, 1.4, 0.6), (2.6, 0.2, 0.5), (-1.8, -2.2, 0.45)):
        esc("pedra", (x, y, 0.4), r, rocha, 7, 4, sz=0.8)
    # pedestal art déco em degraus
    z = 2.6
    cx("degrau", (0, 0, z + 0.15), (1.9, 1.9, 0.3), base, 0.05)
    cx("pedestal", (0, 0, z + 1.0), (1.3, 1.3, 1.4), base, 0.08)
    cx("capitel", (0, 0, z + 1.8), (1.6, 1.6, 0.2), base, 0.04)
    for sx in (-1, 1):
        cx("holofote", (sx * 0.8, -0.95, z + 0.4), (0.3, 0.2, 0.25), luz, 0.03)
    # figura: túnica alargando para baixo, braços abertos com mangas caídas, cabeça
    z += 1.9
    coluna("tunica", 0, 0, z, 0.75, 3.6, pedra, 14, bevel=0.06, raio2=0.5)
    cx("peito", (0, 0, z + 3.9), (1.15, 0.8, 0.9), pedra, 0.15, seg=3)
    for sx in (-1, 1):
        cx("braco", (sx * 1.9, 0, z + 4.1), (2.9, 0.5, 0.48), pedra, 0.12, seg=2)
        cx("manga", (sx * 1.5, 0, z + 3.75), (1.9, 0.42, 0.42), pedra, 0.12, seg=2)
        esfera("mao", (sx * 3.45, 0, z + 4.1), 0.25, pedra, 10, 6)
    coluna("pescoco", 0, 0, z + 4.3, 0.22, 0.3, pedra, 10, bevel=0.02)
    esfera("cabeca", (0, -0.05, z + 4.95), 0.42, pedra, 14, 9)
    esc("cabelo", (0, 0.1, z + 5.0), 0.46, pedra, 12, 7, sz=1.05)
    return juntar("decor_landmark_br")


# ---------------------------------------------------------------- Estados Unidos
def landmark_us():
    granito = mat("granito", "#c9c0a8", 0.8)
    granito2 = mat("granito_escuro", "#a89f88", 0.8)
    cobre = mat("cobre", "#5fa89a", 0.45, 0.35)
    chama = mat("chama", "#ffc94a", 0.3, emissao=3.0)
    ouro = mat("ouro", "#e0b443", 0.25, 1.0)
    # forte em estrela e pedestal com colunas embutidas
    estrela_solida("forte", 0, 0, 0.3, 3.5, 2.4, 0.6, granito2, pontas=8, plano="xy")
    cx("embasamento", (0, 0, 1.2), (3.6, 3.6, 1.2), granito, 0.08)
    cx("pedestal", (0, 0, 2.9), (2.8, 2.8, 2.2), granito, 0.08)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("pilastra", (sx * 1.2, sy * 1.42, 2.9), (0.3, 0.12, 2.0), granito2, 0.02)
            cx("pilastra", (sx * 1.42, sy * 1.2, 2.9), (0.12, 0.3, 2.0), granito2, 0.02)
    cx("cornija", (0, 0, 4.1), (3.2, 3.2, 0.3), granito2, 0.05)
    cx("topo", (0, 0, 4.55), (2.3, 2.3, 0.6), granito, 0.06)
    # estátua: túnica com dobras, braço direito erguido com a tocha, tábua no esquerdo, coroa de raios
    z = 4.85
    coluna("tunica", 0, 0, z, 1.0, 1.6, cobre, 14, bevel=0.05, raio2=0.82)
    coluna("tunica", 0, 0, z + 1.6, 0.82, 2.4, cobre, 14, bevel=0.05, raio2=0.62)
    for i in range(6):
        a = i * math.pi / 3 + 0.3
        cx("dobra", (math.cos(a) * 0.82, math.sin(a) * 0.82, z + 1.4), (0.14, 0.14, 2.6), cobre, 0.04,
           rot=(0, 0.12 * math.cos(a), a))
    cx("manto", (0.1, 0.15, z + 3.6), (1.3, 0.9, 1.0), cobre, 0.2, seg=3, rot=(0, 0.25, 0))
    coluna("pescoco", 0, 0, z + 4.1, 0.25, 0.3, cobre, 10, bevel=0.02)
    esfera("cabeca", (0, -0.05, z + 4.7), 0.42, cobre, 14, 9)
    coluna("diadema", 0, -0.02, z + 4.95, 0.46, 0.14, cobre, 14, bevel=0.02)
    for i in range(7):
        a = -math.pi / 2 + (i - 3) * 0.36
        cilindro("raio", (math.cos(a) * 0.62, math.sin(a) * 0.62, z + 5.25), 0.06, 0.8, cobre, 5,
                 rot=(math.sin(a) * 0.9, -math.cos(a) * 0.9, 0), bevel=0, raio2=0.01)
    # braço erguido
    cilindro("braco", (0.72, 0.05, z + 5.0), 0.2, 2.6, cobre, 10, rot=(0, -0.16, 0), bevel=0.03)
    cilindro("tocha", (0.92, 0.05, z + 6.45), 0.17, 0.6, cobre, 10, bevel=0.02, raio2=0.26)
    coluna("tocha_borda", 0.92, 0.05, z + 6.72, 0.32, 0.12, ouro, 12, bevel=0.02)
    esc("chama", (0.92, 0.05, z + 7.15), 0.32, chama, 10, 6, sz=1.6)
    # tábua no braço esquerdo
    cx("antebraco", (-0.75, -0.25, z + 3.3), (0.32, 0.32, 1.2), cobre, 0.08, rot=(0.5, 0, 0))
    cx("tabua", (-0.9, -0.45, z + 3.4), (0.2, 0.75, 1.25), cobre, 0.04, rot=(0.25, 0, 0.15))
    return juntar("decor_landmark_us")


# ---------------------------------------------------------------- União Soviética
def landmark_su():
    tijolo = mat("tijolo", "#b8433a", 0.85)
    tijolo2 = mat("tijolo_escuro", "#94352e", 0.85)
    branco = mat("pedra_branca", "#f0ece0", 0.6)
    verde = mat("telhado", "#3f7a55", 0.6, 0.2)
    ouro = mat("ouro", "#e0b443", 0.25, 1.0)
    rubi = mat("rubi", "#ff3b30", 0.2, emissao=2.5)
    face = mat("mostrador", "#1f2a44", 0.4)
    portao = mat("portao", "#3a2a20", 0.7)
    # corpo da torre com portão em arco e frisos brancos
    cx("base", (0, 0, 2.2), (4.2, 4.2, 4.4), tijolo, 0.06)
    cx("portao", (0, -2.08, 1.3), (1.6, 0.1, 2.6), portao, 0.02)
    cilindro("arco", (0, -2.07, 2.6), 0.8, 0.12, portao, 16, rot=(math.pi / 2, 0, 0), bevel=0)
    for z in (1.4, 3.0):
        cx("friso", (0, 0, z), (4.3, 4.3, 0.14), tijolo2, 0.02)
    cx("cornija", (0, 0, 4.55), (4.6, 4.6, 0.3), branco, 0.05)
    # andar do relógio com pináculos brancos nos cantos
    cx("andar", (0, 0, 6.2), (3.4, 3.4, 3.0), tijolo, 0.06)
    for sx in (-1, 1):
        for sy in (-1, 1):
            coluna("pinaculo", sx * 1.85, sy * 1.85, 4.7, 0.22, 1.2, branco, 8, bevel=0.02, raio2=0.04)
            esfera("bola", (sx * 1.85, sy * 1.85, 6.0), 0.12, ouro, 8, 5)
    quatro_relogios(0, 0, 6.3, 1.72, 1.0, face, ouro, ouro)
    cx("cornija", (0, 0, 7.85), (3.8, 3.8, 0.3), branco, 0.05)
    # tambores octogonais, arcadas e tenda verde
    coluna("tambor", 0, 0, 8.0, 1.45, 1.6, tijolo, 8, bevel=0.04)
    for i in range(8):
        a = i * math.pi / 4 + math.pi / 8
        cx("arcada", (math.cos(a) * 1.35, math.sin(a) * 1.35, 8.8), (0.45, 0.1, 0.9), branco, 0.02,
           rot=(0, 0, a + math.pi / 2))
    coluna("anel", 0, 0, 9.6, 1.6, 0.25, branco, 8, bevel=0.03)
    coluna("tambor2", 0, 0, 9.85, 1.1, 1.1, tijolo2, 8, bevel=0.04)
    coluna("tenda", 0, 0, 10.95, 1.15, 4.4, verde, 8, bevel=0.03, raio2=0.08)
    for i in range(8):
        a = i * math.pi / 4
        cx("nervura", (math.cos(a) * 0.62, math.sin(a) * 0.62, 13.1), (0.08, 0.08, 4.4), ouro, 0,
           rot=(math.sin(a) * 0.24, -math.cos(a) * 0.24, 0))
    coluna("haste", 0, 0, 15.3, 0.07, 0.7, ouro, 6, bevel=0)
    estrela_solida("joia", 0, 0, 16.5, 0.75, 0.32, 0.22, rubi)
    estrela_solida("joia_aro", 0, 0.02, 16.5, 0.85, 0.38, 0.16, ouro)
    return juntar("decor_landmark_su")


# ---------------------------------------------------------------- Reino Unido
def landmark_uk():
    arenito = mat("arenito", "#d6bd84", 0.8)
    arenito2 = mat("arenito_escuro", "#b99c62", 0.8)
    ardosia = mat("telhado", "#3c4a52", 0.6, 0.15)
    ouro = mat("ouro", "#e0b443", 0.25, 1.0)
    face = mat("mostrador_brilho", "#f6f1dc", 0.4, emissao=0.6)
    vidro = mat("vidro", "#2c3e50", 0.2, 0.3)
    cx("embasamento", (0, 0, 0.3), (4.0, 4.0, 0.6), arenito2, 0.05)
    cx("fuste", (0, 0, 5.1), (3.3, 3.3, 9.0), arenito, 0.05)
    # nervuras verticais e janelas góticas em todas as faces
    for i in range(4):
        a = i * math.pi / 2
        ca, sa = math.cos(a), math.sin(a)
        for k in (-1.1, -0.37, 0.37, 1.1):
            px, py = ca * 1.68 - sa * k, sa * 1.68 + ca * k
            cx("nervura", (px, py, 5.0), (0.16 if ca == 0 else 0.12, 0.12 if ca == 0 else 0.16, 8.6), arenito2, 0.02)
        for k in (-0.74, 0, 0.74):
            for z in (3.0, 5.4, 7.8):
                px, py = ca * 1.67 - sa * k, sa * 1.67 + ca * k
                cx("janela", (px, py, z), (0.36 if ca == 0 else 0.06, 0.06 if ca == 0 else 0.36, 1.2), vidro, 0.01)
    cx("cornija", (0, 0, 9.8), (3.8, 3.8, 0.4), arenito2, 0.05)
    cx("relogio_andar", (0, 0, 11.4), (3.6, 3.6, 2.8), arenito, 0.06)
    quatro_relogios(0, 0, 11.4, 1.82, 1.15, face, ouro, mat("ponteiro", "#1f1d1a", 0.5))
    cx("friso_ouro", (0, 0, 12.95), (3.9, 3.9, 0.3), ouro, 0.03)
    # campanário com arcadas e pináculos de canto
    cx("campanario", (0, 0, 14.0), (2.8, 2.8, 1.8), arenito2, 0.05)
    for i in range(4):
        a = i * math.pi / 2
        for k in (-0.7, 0, 0.7):
            px, py = math.cos(a) * 1.42 - math.sin(a) * k, math.sin(a) * 1.42 + math.cos(a) * k
            cx("arcada", (px, py, 14.0), (0.36 if math.cos(a) == 0 else 0.06, 0.06 if math.cos(a) == 0 else 0.36, 1.2), vidro, 0.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            coluna("pinaculo", sx * 1.55, sy * 1.55, 13.1, 0.18, 2.4, arenito, 6, bevel=0.02, raio2=0.03)
            esfera("bola", (sx * 1.55, sy * 1.55, 15.55), 0.1, ouro, 6, 4)
    # telhado pontudo e remate dourado
    telhado4("telhado", 0, 0, 14.9, 3.0, 3.0, 4.6, ardosia, topo=0.0)
    coluna("lanterna", 0, 0, 18.6, 0.35, 0.8, ouro, 8, bevel=0.02)
    coluna("agulha", 0, 0, 19.4, 0.12, 1.6, ouro, 6, bevel=0, raio2=0.02)
    esfera("bola", (0, 0, 21.0), 0.18, ouro, 8, 5)
    return juntar("decor_landmark_uk")


# ---------------------------------------------------------------- França
def landmark_fr():
    ferro = mat("ferro", "#8a6444", 0.5, 0.6)
    ferro2 = mat("ferro_escuro", "#6e4e34", 0.5, 0.6)
    pedra = mat("pedra", "#bdb6a2", 0.8)
    farol = mat("farol", "#fff3c4", 0.2, emissao=3.0)
    cx("praca", (0, 0, 0.12), (7.0, 7.0, 0.24), pedra, 0.04)

    def perna(sx, sy, x0, z0, x1, z1, esp):
        a = (sx * x0, sy * x0, z0)
        b = (sx * x1, sy * x1, z1)
        L = math.dist(a, b)
        mx, my, mz = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2)
        incl = math.atan2(math.hypot(b[0] - a[0], b[1] - a[1]), b[2] - a[2])
        rz = math.atan2(b[1] - a[1], b[0] - a[0])
        cx("perna", (mx, my, mz), (esp, esp, L), ferro, 0.04, rot=(0, incl, rz))

    # quatro pés de pedra e as pernas abertas
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx("pe", (sx * 2.9, sy * 2.9, 0.45), (1.0, 1.0, 0.5), pedra, 0.05)
            perna(sx, sy, 2.9, 0.6, 1.35, 6.0, 0.6)
            perna(sx, sy, 1.4, 6.3, 0.62, 11.4, 0.42)
    # arcos decorativos entre as pernas (meia-lua de segmentos)
    for i in range(4):
        a = i * math.pi / 2
        ca, sa = math.cos(a), math.sin(a)
        for k in range(9):
            t = (k + 0.5) / 9 * math.pi
            u, w = -math.cos(t) * 2.1, 2.5 + math.sin(t) * 1.6
            ang = math.atan2(math.cos(t) * 1.6, math.sin(t) * 2.1)
            o = cx("arco", (ca * 2.15 - sa * u, sa * 2.15 + ca * u, w), (0.75, 0.22, 0.22), ferro2, 0.02)
            o.rotation_euler = (0, -ang, a + math.pi / 2)
    # plataformas, treliça em X e o fuste superior
    cx("plataforma1", (0, 0, 6.05), (4.2, 4.2, 0.5), ferro2, 0.05)
    for i in range(4):
        a = i * math.pi / 2
        cx("grade", (math.cos(a) * 2.05, math.sin(a) * 2.05, 6.5), (0.06 if math.cos(a) else 4.1, 4.1 if math.cos(a) else 0.06, 0.4), ferro, 0)
    cx("plataforma2", (0, 0, 11.45), (2.0, 2.0, 0.4), ferro2, 0.04)
    coluna("fuste", 0, 0, 11.6, 0.72, 6.6, ferro, 4, bevel=0.03, raio2=0.32)
    for k in range(5):
        z = 12.3 + k * 1.2
        r = 0.66 - k * 0.07
        coluna("cinta", 0, 0, z, r + 0.08, 0.12, ferro2, 4, bevel=0)
    cx("topo", (0, 0, 18.3), (1.1, 1.1, 0.5), ferro2, 0.04)
    esfera("farol", (0, 0, 18.85), 0.3, farol, 10, 6)
    coluna("antena", 0, 0, 19.1, 0.07, 2.4, ferro2, 6, bevel=0)
    return juntar("decor_landmark_fr")


MODELOS = {
    "decor_landmark_br": landmark_br,
    "decor_landmark_us": landmark_us,
    "decor_landmark_su": landmark_su,
    "decor_landmark_uk": landmark_uk,
    "decor_landmark_fr": landmark_fr,
}
