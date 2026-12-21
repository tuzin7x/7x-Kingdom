# Cenários da batalha no estilo 3D do 7x Kingdom (Blender por script, mesmo traço escuro das fotos das tropas).
# Cada região tem 2 camadas que emendam dos lados (o jogo rola em paralaxe):
#   bg_<r>_far.png  — morros, árvores e construções ao fundo (céu transparente; o jogo pinta o céu)
#   bg_<r>_near.png — o chão do campo de batalha, com sacos de areia, arame, crateras, caixas
# Uso: python3 idle/art3d/cenario.py pasta_saida [região] [amostras]
import math
import os
import random
import sys

import bpy

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'roblox', 'tools', 'blender'))
from base import caixa, cilindro, esfera, limpar, mat  # noqa: E402

W = 64.0  # largura (unidades) de uma volta do cenário: o que sai pela direita volta pela esquerda

REG = {
    1: dict(nome='campos', chao='#6fae45', chao2='#5c9a3a', terra='#b98a52', morro='#7cc05a', morro2='#5fa244',
            folha='#4f9a3a', folha2='#3d8030', tronco='#6a4628', pedra='#9a9aa6', extra='moinho'),
    2: dict(nome='neve', chao='#eef3f8', chao2='#dfe7f0', terra='#a7b4c4', morro='#f4f7fb', morro2='#c8d4e2',
            folha='#2f5d48', folha2='#244a3a', tronco='#4e3826', pedra='#8a94a6', extra='pinheiro'),
    3: dict(nome='deserto', chao='#e6c27a', chao2='#d8b064', terra='#c49450', morro='#e9c98a', morro2='#d6aa62',
            folha='#6f9a3a', folha2='#55802c', tronco='#8a6234', pedra='#b8946a', extra='tenda'),
    4: dict(nome='ruinas', chao='#8c8a80', chao2='#7a786e', terra='#6a5a48', morro='#8e9aa4', morro2='#76828c',
            folha='#5a7a44', folha2='#486834', tronco='#5a4430', pedra='#a09a90', extra='predio'),
    5: dict(nome='fortaleza', chao='#5a4a46', chao2='#4a3c3a', terra='#3a2e2c', morro='#6a5050', morro2='#503a3c',
            folha='#4a3a30', folha2='#3a2e26', tronco='#3a2a20', pedra='#6a6070', extra='bunker'),
}


def rep(fn, x, *a, **k):
    # cria a peça em x e nas cópias de x ± W: as bordas da imagem emendam
    for dx in (-W, 0.0, W):
        fn(x + dx, *a, **k)


def arvore(x, y, s, R, m_folha, m_folha2, m_tronco):
    if R['extra'] == 'pinheiro':
        cilindro('t', (x, y, 0.6 * s), 0.25 * s, 1.2 * s, m_tronco, lados=8)
        for i, (r, z) in enumerate(((1.6, 1.0), (1.25, 2.0), (0.85, 2.9))):
            cilindro('p', (x, y, (z + 0.55) * s), r * s, 1.3 * s, m_folha if i % 2 == 0 else m_folha2, lados=10, raio2=0.05 * s)
        return
    if R['extra'] == 'tenda':  # deserto: palmeira simples
        cilindro('t', (x, y, 1.6 * s), 0.22 * s, 3.2 * s, m_tronco, lados=8)
        for k in range(5):
            a = k / 5 * math.tau
            caixa('f', (x + math.cos(a) * 0.9 * s, y + math.sin(a) * 0.9 * s, 3.2 * s), (2.0 * s, 0.6 * s, 0.15 * s), m_folha,
                  bevel=0.05, rot=(0, 0.35, a))
        return
    cilindro('t', (x, y, 0.8 * s), 0.28 * s, 1.6 * s, m_tronco, lados=8)
    esfera('c', (x, y, 2.2 * s), 1.25 * s, m_folha, seg=12, aneis=8)
    esfera('c2', (x + 0.6 * s, y - 0.3 * s, 1.9 * s), 0.8 * s, m_folha2, seg=10, aneis=6)


def far(r, R):
    rnd = random.Random(100 + r)
    m_morro, m_morro2 = mat('morro', R['morro'], 0.9), mat('morro2', R['morro2'], 0.9)
    m_f, m_f2, m_t = mat('folha', R['folha'], 0.8), mat('folha2', R['folha2'], 0.8), mat('tronco', R['tronco'], 0.9)
    m_p = mat('pedra', R['pedra'], 0.9)
    caixa('campo', (W / 2, 24, -0.3), (W * 3, 34, 0.6), mat('campo', R['chao2'], 0.95), bevel=0)
    # morros ao fundo (duas fileiras)
    for i in range(7):
        x = i * W / 7 + rnd.uniform(-2, 2)
        rep(lambda X: esfera('m', (X, 30, -6), 1, m_morro2, seg=20, aneis=12) and None, x)
    for o in list(bpy.data.objects):
        if o.name.startswith('m'):
            o.scale = (rnd.uniform(9, 13), 6, rnd.uniform(9, 13) * 0.9)
    for i in range(9):
        x = i * W / 9 + rnd.uniform(-1.5, 1.5)
        s = rnd.uniform(6, 9)

        def morro(X, s=s):
            o = esfera('n', (X, 20, -4), 1, m_morro, seg=20, aneis=12)
            o.scale = (s * 1.3, 5, s * 0.75)
        rep(morro, x)
    # árvores e construções
    for i in range(16):
        x = i * W / 16 + rnd.uniform(-1.2, 1.2)
        s = rnd.uniform(0.9, 1.4)
        rep(lambda X, s=s: arvore(X, 12 + rnd.random() * 3, s, R, m_f, m_f2, m_t), x)
    ex = R['extra']
    for i in range(2):
        x = W * (0.25 + 0.5 * i)
        if ex == 'moinho':
            m_b, m_tel = mat('branco', '#efe6d4', 0.7), mat('telha', '#b04a3a', 0.7)

            def moinho(X):
                # casa de fazenda com telhado de duas águas e chaminé
                caixa('ca', (X, 14, 1.6), (4.2, 3, 3.2), m_b, bevel=0.08)
                for sg in (-1, 1):
                    caixa('te', (X + sg * 1.05, 14, 3.75), (2.6, 3.4, 0.35), m_tel, bevel=0.05, rot=(0, sg * 0.62, 0))
                caixa('ch', (X + 1.2, 14, 4.4), (0.5, 0.5, 1.4), m_tel, bevel=0.03)
                caixa('po', (X, 12.45, 0.8), (0.9, 0.1, 1.6), mat('porta', '#7a4a2a', 0.8), bevel=0.02)
                for sg in (-1, 1):
                    caixa('ja', (X + sg * 1.4, 12.45, 1.9), (0.7, 0.1, 0.7), mat('vidro', '#5a7a9a', 0.4), bevel=0.02)
            rep(moinho, x)
        elif ex == 'predio':
            m_pr, m_jan = mat('predio', '#b0a294', 0.9), mat('janela', '#3a3640', 0.9)

            def predio(X):
                h = rnd.uniform(5, 8)
                caixa('pr', (X, 15, h / 2), (5, 3, h), m_pr)
                for j in range(int(h // 2)):
                    for kk in (-1.3, 0, 1.3):
                        caixa('ja', (X + kk, 13.45, 1.2 + j * 2), (0.7, 0.1, 0.9), m_jan, bevel=0.02)
            rep(predio, x)
            rep(predio, x + 6)
        elif ex == 'bunker':
            m_c, m_l = mat('concreto', '#7a7480', 0.9), mat('luz', '#ff5a3a', 0.5, emissao=4)

            def torre(X):
                caixa('to', (X, 14, 3), (2.2, 2.2, 6), m_c)
                caixa('tl', (X, 12.85, 5.2), (1.4, 0.1, 0.5), m_l, bevel=0.02)
                cilindro('ch', (X + 3, 15, 4), 0.6, 8, m_c, lados=10)
            rep(torre, x)
        elif ex == 'tenda':
            m_ten = mat('lona', '#c8b48a', 0.9)

            def tenda(X):
                cilindro('te', (X, 13, 1.2), 2.2, 2.4, m_ten, lados=4, raio2=0.05)
            rep(tenda, x)
            rep(tenda, x + 4)
        else:  # neve: rochas
            def rocha(X):
                esfera('ro', (X, 13, 0.5), 1.6, m_p, seg=8, aneis=6)
            rep(rocha, x)


def near(r, R):
    rnd = random.Random(200 + r)
    m_c, m_c2, m_t = mat('chao', R['chao'], 0.95), mat('chao2', R['chao2'], 0.95), mat('terra', R['terra'], 0.95)
    m_saco, m_mad = mat('saco', '#cdb88a', 0.9), mat('madeira', '#7a5232', 0.85)
    m_ferro, m_cx = mat('ferro', '#3a3a40', 0.5, 0.6), mat('caixa', '#8a6a3a', 0.85)
    m_barril = mat('barril', '#4a6a3a', 0.6, 0.2)
    m_p = mat('pedra', R['pedra'], 0.9)
    # faixa de chão e a estrada de terra onde as tropas ficam
    caixa('chao', (W / 2, -7, -0.5), (W * 3, 36, 1.0), m_c, bevel=0)
    caixa('estrada', (W / 2, 0.5, 0.02), (W * 3, 4.2, 0.08), m_t, bevel=0)
    for i in range(60):
        x = rnd.uniform(0, W)
        y = rnd.choice((rnd.uniform(-16, -2.8), rnd.uniform(3, 8)))
        rep(lambda X, y=y: esfera('tufo', (X, y, 0.0), rnd.uniform(0.25, 0.5), m_c2, seg=8, aneis=5), x)
    # sacos de areia ao fundo da estrada
    for i in range(5):
        x0 = i * W / 5 + rnd.uniform(0, 4)

        def sacos(X):
            for k in range(6):
                for lv in range(2):
                    caixa('sa', (X + k * 0.95 + lv * 0.45, 4.2, 0.3 + lv * 0.5), (0.9, 0.6, 0.45), m_saco, bevel=0.15)
        rep(sacos, x0)
    # ouriços de aço, crateras, caixas e barris
    for i in range(6):
        x = rnd.uniform(0, W)
        y = rnd.uniform(5, 7.5)

        def ourico(X, y=y):
            for a in (0.0, 1.05, 2.1):
                caixa('ou', (X, y, 0.6), (0.18, 0.18, 1.8), m_ferro, bevel=0.02, rot=(0.9, 0, a))
        rep(ourico, x)
    for i in range(5):
        x = rnd.uniform(0, W)
        y = rnd.choice((-3.6, -6.0, -9.0, -14.0))

        def cratera(X, y=y):
            o = cilindro('cr', (X, y, 0.05), 1.3, 0.12, mat('fundo', '#8a6a48', 0.95), lados=14, raio2=1.0)
            cilindro('cb', (X, y, 0.12), 1.5, 0.25, m_c2, lados=14, raio2=1.1)
            return o
        rep(cratera, x)
    for i in range(4):
        x = rnd.uniform(0, W)

        def caixas(X):
            caixa('cx', (X, 5.0, 0.45), (0.9, 0.9, 0.9), m_cx, bevel=0.06)
            caixa('cx2', (X + 0.6, 5.3, 1.25), (0.7, 0.7, 0.7), m_cx, bevel=0.06)
            cilindro('ba', (X - 1.2, 5.2, 0.55), 0.38, 1.1, m_barril, lados=12)
        rep(caixas, x)
    # cerca de madeira com arame no fundo
    for i in range(int(W // 3)):
        x = i * 3.0

        def poste(X):
            caixa('po', (X, 8.5, 0.7), (0.2, 0.2, 1.4), m_mad, bevel=0.03)
            caixa('ar', (X + 1.5, 8.5, 1.0), (3.0, 0.05, 0.05), m_ferro, bevel=0)
            caixa('ar2', (X + 1.5, 8.5, 0.55), (3.0, 0.05, 0.05), m_ferro, bevel=0)
        rep(poste, x)
    for i in range(14):
        x = rnd.uniform(0, W)
        rep(lambda X: esfera('pe', (X, rnd.uniform(-15, -3), 0.1), rnd.uniform(0.3, 0.6), m_p, seg=7, aneis=5), x)


def render(arq, larg, alt, z_alvo, alto_vis, inclina, amostras):
    cena = bpy.context.scene
    cena.render.engine = 'CYCLES'
    cena.cycles.device = 'CPU'
    cena.cycles.samples = amostras
    cena.cycles.use_denoising = True
    cena.render.resolution_x, cena.render.resolution_y = larg, alt
    cena.render.film_transparent = True
    cena.view_settings.view_transform = 'Standard'
    cena.view_settings.exposure = 0.2
    mundo = bpy.data.worlds.new('ceu')
    cena.world = mundo
    mundo.use_nodes = True
    bg = mundo.node_tree.nodes['Background']
    bg.inputs['Color'].default_value = (0.7, 0.8, 1.0, 1)
    bg.inputs['Strength'].default_value = 0.7
    sol_d = bpy.data.lights.new('sol', 'SUN')
    sol_d.energy = 3.2
    sol_d.angle = 0.35
    sol = bpy.data.objects.new('sol', sol_d)
    sol.rotation_euler = (math.radians(50), 0, math.radians(-30))
    cena.collection.objects.link(sol)
    cena.render.use_freestyle = True
    cena.render.line_thickness_mode = 'ABSOLUTE'
    cena.render.line_thickness = 1.6
    vl = cena.view_layers[0]
    ls = vl.freestyle_settings.linesets[0] if vl.freestyle_settings.linesets else vl.freestyle_settings.linesets.new('c')
    ls.select_silhouette, ls.select_border, ls.select_crease = True, False, False
    if ls.linestyle is None:
        ls.linestyle = bpy.data.linestyles.new('t')
    ls.linestyle.color = (0.1, 0.07, 0.05)
    ls.linestyle.thickness = 1.6
    cam_d = bpy.data.cameras.new('cam')
    cam_d.type = 'ORTHO'
    cam_d.ortho_scale = W
    cam = bpy.data.objects.new('cam', cam_d)
    cena.collection.objects.link(cam)
    cena.camera = cam
    a = math.radians(inclina)
    # câmera olhando para +Y, um pouco de cima; o centro da imagem fica em z_alvo
    cam.rotation_euler = (math.pi / 2 - a, 0, 0)
    cam.location = (W / 2, -60 * math.cos(a), z_alvo + 60 * math.sin(a))
    cena.render.filepath = arq
    bpy.ops.render.render(write_still=True)


def main():
    out = sys.argv[1]
    regs = [int(sys.argv[2])] if len(sys.argv) > 2 and sys.argv[2] != 'all' else list(REG)
    amostras = int(sys.argv[3]) if len(sys.argv) > 3 else 24
    os.makedirs(out, exist_ok=True)
    for r in regs:
        R = REG[r]
        limpar()
        far(r, R)
        # largura 64 un. em 1536 px; altura 768 px = 32 un. visíveis
        render(os.path.join(out, f'bg_{r}_far.png'), 1536, 576, 6, 24, 8, amostras)
        limpar()
        near(r, R)
        render(os.path.join(out, f'bg_{r}_near.png'), 1536, 480, 0.5, 20, 28, amostras)
        print('região', r, 'ok')


main()
