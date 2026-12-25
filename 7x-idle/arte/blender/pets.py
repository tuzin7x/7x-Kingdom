# 7x Idle — mascotes (pets) com proporção realista, virados para a direita (+X), 384×384 transparente:
#   pet_dog.png (pastor de guerra com peitoral e placa), pet_falcon.png (falcão com capuz de latão),
#   pet_bear.png (urso com bornal do exército), pet_horse.png (cavalo de guerra com caparazão)
# Formas lisas por seções; pelagem sugerida por cor variando com a altura + ruído + relevo fino.
# Uso: python3 pets.py <pasta_saida> [dog falcon bear horse] [--amostras 64]
import math
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import _kit as K  # noqa: E402
from _kit import V, cordao, quadro, trs  # noqa: E402

TAM = 384


# ------------------------------------------------------------------ pelagem
def _hex(c):
    return tuple((int(c[i:i + 2], 16) / 255) ** 2.2 for i in (1, 3, 5)) + (1,)


def pelo(nome, paradas, eixo="Z", rough=0.75, ruido=0.08, escala=55.0, relevo=0.35, sheen=0.5, listras=None):
    """cor por faixa ao longo de um eixo do objeto (paradas = [(pos, '#cor'), ...]), borrada por ruído,
    com relevo fino de pelo. listras = (escala, '#cor', força): faixas (peito do falcão)."""
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = rough
    b.inputs["Sheen Weight"].default_value = sheen
    b.inputs["Sheen Roughness"].default_value = 0.4
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 9.0
    nz.inputs["Detail"].default_value = 4.0
    nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
    nt.links.new(tc.outputs["Object"], sep.inputs["Vector"])
    soma = nt.nodes.new("ShaderNodeMath")
    soma.operation = "MULTIPLY_ADD"
    sub = nt.nodes.new("ShaderNodeMath")
    sub.operation = "SUBTRACT"
    nt.links.new(nz.outputs["Fac"], sub.inputs[0])
    sub.inputs[1].default_value = 0.5
    nt.links.new(sub.outputs[0], soma.inputs[0])
    soma.inputs[1].default_value = ruido
    nt.links.new(sep.outputs[eixo], soma.inputs[2])
    rp = nt.nodes.new("ShaderNodeValToRGB")
    lo, hi = paradas[0][0], paradas[-1][0]
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = lo
    mr.inputs["From Max"].default_value = hi
    nt.links.new(soma.outputs[0], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], rp.inputs["Fac"])
    els = rp.color_ramp.elements
    els[0].position, els[0].color = 0.0, _hex(paradas[0][1])
    els[1].position, els[1].color = 1.0, _hex(paradas[-1][1])
    for pos, cor in paradas[1:-1]:
        e = els.new((pos - lo) / (hi - lo))
        e.color = _hex(cor)
    cor_out = rp.outputs["Color"]
    # variação fina (mechas)
    nz2 = nt.nodes.new("ShaderNodeTexNoise")
    nz2.inputs["Scale"].default_value = escala
    nz2.inputs["Detail"].default_value = 8.0
    nt.links.new(tc.outputs["Object"], nz2.inputs["Vector"])
    mx = nt.nodes.new("ShaderNodeMix")
    mx.data_type = "RGBA"
    mx.blend_type = "MULTIPLY"
    mx.inputs["Factor"].default_value = 0.35
    nt.links.new(cor_out, mx.inputs["A"])
    nt.links.new(nz2.outputs["Color"], mx.inputs["B"])
    cor_out = mx.outputs["Result"]
    if listras:
        wv = nt.nodes.new("ShaderNodeTexWave")
        wv.wave_type = "BANDS"
        wv.bands_direction = "Z"
        wv.inputs["Scale"].default_value = listras[0]
        wv.inputs["Distortion"].default_value = 6.0
        wv.inputs["Detail"].default_value = 2.0
        nt.links.new(tc.outputs["Object"], wv.inputs["Vector"])
        rr = nt.nodes.new("ShaderNodeValToRGB")
        rr.color_ramp.elements[0].position = 0.55
        rr.color_ramp.elements[1].position = 0.75
        nt.links.new(wv.outputs["Fac"], rr.inputs["Fac"])
        ml = nt.nodes.new("ShaderNodeMix")
        ml.data_type = "RGBA"
        ml.inputs["B"].default_value = _hex(listras[1])
        mf = nt.nodes.new("ShaderNodeMath")
        mf.operation = "MULTIPLY"
        mf.inputs[1].default_value = listras[2]
        nt.links.new(rr.outputs["Color"], mf.inputs[0])
        nt.links.new(mf.outputs[0], ml.inputs["Factor"])
        nt.links.new(cor_out, ml.inputs["A"])
        cor_out = ml.outputs["Result"]
    nt.links.new(cor_out, b.inputs["Base Color"])
    if relevo:
        bp = nt.nodes.new("ShaderNodeBump")
        bp.inputs["Strength"].default_value = relevo
        bp.inputs["Distance"].default_value = 0.003
        nz3 = nt.nodes.new("ShaderNodeTexNoise")
        nz3.inputs["Scale"].default_value = escala * 4
        nz3.inputs["Detail"].default_value = 10.0
        nt.links.new(tc.outputs["Object"], nz3.inputs["Vector"])
        nt.links.new(nz3.outputs["Fac"], bp.inputs["Height"])
        nt.links.new(bp.outputs["Normal"], b.inputs["Normal"])
    m.diffuse_color = _hex(paradas[0][1])
    return m


def pelagem(o, comp=0.02, n=3000, filhos=20, direcao=(-1.0, 0.0, -0.4), normal=0.35, raio=0.0008, peso=None,
            aspero=0.004, aglom=0.25, semente=1):
    """pelos de verdade (partículas de cabelo) penteados na direção dada; peso(p) -> 0..1 controla a densidade"""
    if peso is not None:
        vg = o.vertex_groups.new(name="pelo")
        for v in o.data.vertices:
            w = max(0.0, min(1.0, peso(v.co)))
            if w > 0:
                vg.add([v.index], w, "REPLACE")
    md = o.modifiers.new("pelo", "PARTICLE_SYSTEM")
    psys = o.particle_systems[-1]
    psys.seed = semente
    ps = psys.settings
    ps.type = "HAIR"
    ps.count = n
    ps.hair_length = comp
    ps.use_advanced_hair = True
    # com "advanced", o comprimento vem da velocidade: normal + direção, escalados pelo comprimento
    d = Vector(direcao).normalized()
    ps.normal_factor = normal * comp
    ps.object_align_factor = tuple(d * comp)
    ps.child_type = "INTERPOLATED"
    ps.child_percent = 4
    ps.rendered_child_count = filhos
    ps.child_length = 1.0
    ps.clump_factor = aglom
    ps.roughness_1 = aspero
    ps.roughness_1_size = 1.0
    ps.roughness_endpoint = aspero * 0.6
    ps.length_random = 0.35
    ps.radius_scale = raio
    ps.root_radius = 1.0
    ps.tip_radius = 0.15
    ps.render_step = 3
    ps.display_step = 2
    ps.material = 1
    if peso is not None:
        psys.vertex_group_density = "pelo"
    return psys


def mats_comuns():
    return dict(
        couro=K.mat("couro", "#5c3a21", 0.5, 0.0, cor2="#432914", coat=0.2),
        ouro=K.mat("ouro", "#d9a548", 0.24, 1.0, ruido=0.06),
        aco=K.mat("aco", "#b8bec6", 0.3, 1.0, ruido=0.08),
        olho=K.mat("olho", "#1a0f08", 0.05, 0.0, coat=1.0),
        unha=K.mat("unha", "#d8ccb0", 0.4, 0.0),
        nariz=K.mat("nariz", "#141210", 0.25, 0.0, coat=0.5),
        lona=K.mat("lona", "#6b6a45", 0.85, 0.0, cor2="#56553a"),
        pano=K.mat("pano", "#7a1a1a", 0.75, 0.0, sheen=0.5, cor2="#651414"),
        latao=K.mat("latao", "#c99a45", 0.28, 1.0, ruido=0.06),
    )


def perna(nome, pts, m, n=16):
    return K.tubo(nome, pts, m, n, subdiv=1)


# ------------------------------------------------------------------ ajudas de corpo
def secao_em(cam, x):
    """interpola (z, w, h) de um caminho de seções no x dado (caminho ao longo de +X)"""
    pts = [(c[0][0], c[0][2] + (c[3][1] if len(c) > 3 else 0), c[1], c[2]) for c in cam]
    for a, b in zip(pts, pts[1:]):
        if a[0] <= x <= b[0]:
            t = (x - a[0]) / (b[0] - a[0])
            return tuple(a[i] + (b[i] - a[i]) * t for i in (1, 2, 3))
    return pts[-1][1:]


def cinta(nome, cam, x, m, folga=0.012, r=0.011, incl=0.0, a0=0.0, a1=1.0, n=48):
    z, w, h = secao_em(cam, x)
    pts = []
    for i in range(n + 1 if a1 - a0 < 1 else n):
        a = (a0 + (a1 - a0) * i / n) * math.tau
        zz = z + math.sin(a) * (h + folga)
        pts.append(V(x + incl * (zz - z), math.cos(a) * (w + folga), zz))
    o = cordao(nome, pts, r, m, ciclico=(a1 - a0 >= 1))
    o.data.bevel_resolution = 2
    return o


def sela(nome, cam, x0, x1, m, mo, ang=70, folga=0.012, rebite=True):
    """placa curva sobre o lombo, de x0 a x1, cobrindo ±ang graus a partir do topo"""
    def f(u, v):
        x = x0 + (x1 - x0) * u
        z, w, h = secao_em(cam, x)
        a = math.radians(-ang + 2 * ang * v)
        return (x, math.sin(a) * (w + folga), z + math.cos(a) * (h + folga))
    s = K.Sup(f, fora=lambda p: V(0, p.y, 0.3))
    s.malha(nome, 20, 16, m, espessura=0.008, dentro=False)
    borda = s.borda(v=0.0, n=20) + s.borda(u=1.0, n=16)[1:] + s.borda(v=1.0, n=20)[::-1][1:] + s.borda(u=0.0, n=16)[::-1][1:]
    cordao(nome + "_friso", borda, 0.0065, mo, ciclico=True)
    if rebite:
        K.rebites(s, [(u, v) for u in (0.1, 0.5, 0.9) for v in (0.1, 0.9)], 0.0075, mo, 0.004)
    return s


# ------------------------------------------------------------------ cão (pastor de guerra)
def cachorro():
    c = mats_comuns()
    corpo = pelo("pelo_corpo", [(0.40, "#c58d4d"), (0.47, "#a8733a"), (0.53, "#2b2018"), (0.7, "#17110c")], "Z",
                 rough=0.85, sheen=0.3, relevo=0.5)
    cara = pelo("pelo_cara", [(0.5, "#b07a42"), (0.58, "#9c6833"), (0.63, "#2a1f17"), (0.7, "#120f0d")], "X",
                rough=0.85, sheen=0.3, relevo=0.4)
    perna_m = pelo("pelo_perna", [(0.0, "#caa066"), (0.3, "#b8864a"), (0.5, "#a06c38")], "Z", rough=0.85, sheen=0.3,
                   relevo=0.5)
    escuro = pelo("pelo_escuro", [(0.0, "#2a1f17"), (1.0, "#16110d")], "Z", rough=0.85, sheen=0.3)
    # tronco e pescoço (x para a frente): (centro, meia-largura, meia-altura)
    cam = [((-0.40, 0, 0.49), 0.035, 0.04), ((-0.37, 0, 0.475), 0.075, 0.085), ((-0.31, 0, 0.47), 0.11, 0.11),
           ((-0.2, 0, 0.485), 0.11, 0.095), ((-0.09, 0, 0.495), 0.11, 0.085), ((0.02, 0, 0.478), 0.13, 0.112),
           ((0.14, 0, 0.462), 0.135, 0.158), ((0.25, 0, 0.47), 0.125, 0.155), ((0.32, 0, 0.5), 0.1, 0.115)]
    oc = K.secoes("corpo", cam, corpo, 26, 2)
    pelagem(oc, 0.016, 3500, direcao=(-1.0, 0, -0.35), peso=lambda p: 0.0 if (-0.08 < p.x < 0.22 and p.z > 0.55) else 1.0)
    pesc = [((0.24, 0, 0.55), 0.1, 0.1), ((0.33, 0, 0.6), 0.088, 0.105), ((0.4, 0, 0.69), 0.076, 0.085),
            ((0.45, 0, 0.77), 0.068, 0.07)]
    op = K.secoes("pescoco", pesc, corpo, 22, 2)
    pelagem(op, 0.022, 1500, direcao=(-0.6, 0, -1.0), semente=2)
    # cabeça em cunha: crânio, stop e focinho forte
    cab = [((0.415, 0, 0.815), 0.03, 0.035), ((0.44, 0, 0.82), 0.06, 0.06), ((0.5, 0, 0.822), 0.066, 0.06),
           ((0.555, 0, 0.81), 0.05, 0.048, (0, -0.004)), ((0.6, 0, 0.797), 0.04, 0.04, (0, -0.008)),
           ((0.645, 0, 0.79), 0.033, 0.033, (0, -0.01)), ((0.672, 0, 0.788), 0.022, 0.024, (0, -0.01))]
    oh = K.secoes("cabeca", cab, cara, 22, 2)
    pelagem(oh, 0.008, 1200, direcao=(-1, 0, 0), normal=0.2, semente=3, aspero=0.001)
    K.esfera("nariz", (0.676, 0, 0.787), (0.016, 0.02, 0.014), c["nariz"], 16, 10)
    K.secoes("mandibula", [((0.49, 0, 0.785), 0.045, 0.03), ((0.57, 0, 0.768), 0.03, 0.017), ((0.645, 0, 0.765), 0.02, 0.01)],
             cara, 16, 1)
    for s in (-1, 1):
        K.esfera("olho", (0.548, s * 0.04, 0.838), (0.011, 0.009, 0.0095), c["olho"], 14, 8, rot=(0, 0, s * 0.5))
        # sobrancelha (leve saliência)
        K.esfera("sobrancelha", (0.545, s * 0.042, 0.852), (0.018, 0.01, 0.007), cara, 12, 6)
        # orelhas grandes em pé: chapa triangular com espessura, abertas para os lados
        with quadro(trs((0.47, s * 0.04, 0.865), (math.radians(-s * 18), math.radians(-12), math.radians(s * 10)))):
            K.chapa("orelha", [(-0.03, 0.0), (0.03, 0.0), (0.008, 0.1), (-0.004, 0.098)], 0.012, escuro, bevel=0.005)
            with quadro(trs((0, -s * 0.006, 0))):
                K.chapa("orelha_dentro", [(-0.02, 0.01), (0.02, 0.01), (0.004, 0.08), (-0.002, 0.078)], 0.004,
                        pelo("pelo_orelha", [(0.0, "#7a5536"), (1.0, "#5a3d27")], "Z"), bevel=0.0)
    # ombros e coxas (massa muscular)
    for s in (-1, 1):
        om = K.esfera("ombro", (0.25, s * 0.085, 0.47), (0.085, 0.05, 0.12), corpo, 18, 12, rot=(0, math.radians(-20), 0))
        cx = K.esfera("coxa", (-0.27, s * 0.075, 0.45), (0.115, 0.055, 0.12), corpo, 18, 12, rot=(0, math.radians(15), 0))
        pelagem(om, 0.014, 500, direcao=(-0.3, 0, -1), semente=11 + s)
        pelagem(cx, 0.016, 700, direcao=(-0.5, 0, -1), semente=13 + s)
    # pernas: dianteiras retas; traseiras com joelho e jarrete
    for s in (-1, 1):
        y = s * 0.075
        fx = 0.03 if s < 0 else -0.02  # a pata de perto um pouco à frente
        pd = perna("pata_d", [((0.25, y, 0.42), 0.05), ((0.235 + fx * 0.5, y, 0.32), 0.036), ((0.24 + fx, y, 0.16), 0.027),
                         ((0.245 + fx, y, 0.1), 0.023), ((0.265 + fx, y, 0.04), 0.022)], perna_m)
        K.esfera("pe_d", (0.28 + fx, y, 0.022), (0.036, 0.027, 0.022), perna_m, 14, 8)
        hx = -0.02 if s > 0 else 0.02
        pt = perna("pata_t", [((-0.27, y, 0.45), 0.07), ((-0.19 + hx, y, 0.32), 0.045), ((-0.3 + hx, y, 0.16), 0.026),
                         ((-0.305 + hx, y, 0.1), 0.022), ((-0.29 + hx, y, 0.04), 0.021)], perna_m)
        K.esfera("pe_t", (-0.275 + hx, y, 0.021), (0.034, 0.025, 0.021), perna_m, 14, 8)
        for ob, sem in ((pd, 4), (pt, 5)):
            pelagem(ob, 0.008, 900, direcao=(-0.2, 0, -1.0), semente=sem + (s > 0), aspero=0.002)
        for xx in (0.305 + fx, -0.25 + hx):
            for k in range(3):
                K.esfera("unha", (xx, y + (k - 1) * 0.012, 0.01), (0.007, 0.0045, 0.0045), c["nariz"], 8, 6)
    # rabo peludo até o jarrete
    orb = K.tubo("rabo", [((-0.37, 0, 0.52), 0.022), ((-0.43, 0, 0.45), 0.028), ((-0.46, 0, 0.33), 0.03),
                          ((-0.45, 0, 0.22), 0.024), ((-0.41, 0, 0.16), 0.01)], escuro, 14, subdiv=1)
    pelagem(orb, 0.04, 900, direcao=(-0.3, 0, -1.0), normal=0.5, semente=9, aspero=0.006, aglom=0.5)
    # equipamento: coleira com tachas, peitoral, cintas, placa de aço no lombo
    K.toro("coleira", (0.415, 0, 0.715), 0.1, 0.015, c["couro"], rot=(0, math.radians(-42), 0), esc=(1, 0.95, 1), seg=36, seg2=8)
    for i in range(12):
        a = i / 12 * math.tau
        p = V(0.415, 0, 0.715) + trs(rot=(0, math.radians(-42), 0)).to_3x3() @ V(math.cos(a) * 0.113, math.sin(a) * 0.108, 0)
        K.esfera("tacha", p, (0.007, 0.007, 0.007), c["ouro"], 10, 6)
    cinta("cinta", cam, 0.17, c["couro"], incl=-0.15)
    cinta("cinta", cam, -0.02, c["couro"], incl=0.1)
    K.secoes("peitoral", [((0.31, 0, 0.42), 0.105, 0.05), ((0.345, 0, 0.52), 0.095, 0.05)], c["couro"], 20, 1)
    sela("placa", cam, -0.06, 0.2, c["aco"], c["ouro"], ang=62)
    z, w, h = secao_em(cam, 0.07)
    K.esfera("emblema", (0.07, -0.05, z + h + 0.018), (0.026, 0.012, 0.026), c["ouro"], 16, 10, rot=(math.radians(-25), 0, 0))
    # bolsinha lateral
    with quadro(trs((0.05, -0.13, 0.43), (math.radians(8), 0, 0))):
        K.caixa("bolsa", (0, 0, 0), (0.08, 0.03, 0.07), c["couro"], 0.01)
        K.caixa("bolsa_aba", (0, -0.012, 0.025), (0.084, 0.02, 0.03), c["couro"], 0.006)
        K.esfera("bolsa_botao", (0, -0.025, 0.02), (0.006, 0.004, 0.006), c["ouro"], 8, 6)
    return dict(yaw=24, pitch=6, ocupa=0.86)


# ------------------------------------------------------------------ urso (com bornal do exército)
def urso():
    c = mats_comuns()
    corpo = pelo("urso_corpo", [(0.25, "#2e1d12"), (0.55, "#4a2f1b"), (0.85, "#6a4526"), (1.15, "#8a6236")], "Z",
                 rough=0.9, sheen=0.4, relevo=0.6, ruido=0.12)
    cara = pelo("urso_cara", [(0.62, "#5a3a20"), (0.82, "#6e4a2a"), (0.9, "#9a7448"), (1.0, "#b08a5a")], "X",
                rough=0.9, sheen=0.4, relevo=0.4)
    perna_m = pelo("urso_perna", [(0.0, "#22160d"), (0.4, "#33210f"), (0.7, "#4a2f1b")], "Z", rough=0.9, sheen=0.4,
                   relevo=0.6)
    # tronco com corcova nos ombros
    cam = [((-0.82, 0, 0.72), 0.08, 0.1), ((-0.76, 0, 0.72), 0.2, 0.22), ((-0.62, 0, 0.71), 0.29, 0.3),
           ((-0.38, 0, 0.71), 0.33, 0.33), ((-0.1, 0, 0.73), 0.35, 0.36), ((0.16, 0, 0.77), 0.33, 0.38),
           ((0.36, 0, 0.79), 0.29, 0.33), ((0.5, 0, 0.8), 0.22, 0.25)]
    oc = K.secoes("corpo", cam, corpo, 28, 2)
    pelagem(oc, 0.045, 5000, direcao=(-1.0, 0, -0.6), normal=0.4, aspero=0.008, aglom=0.45,
            peso=lambda p: 0.0 if (-0.42 < p.x < 0.18 and p.z > 0.95) else 1.0)
    pesc = [((0.42, 0, 0.8), 0.23, 0.26), ((0.58, 0, 0.82), 0.19, 0.21), ((0.68, 0, 0.84), 0.165, 0.17)]
    op = K.secoes("pescoco", pesc, corpo, 24, 2)
    pelagem(op, 0.05, 1600, direcao=(-1.0, 0, -0.3), normal=0.5, aspero=0.008, aglom=0.45, semente=2)
    cab = [((0.62, 0, 0.86), 0.13, 0.13), ((0.7, 0, 0.865), 0.185, 0.155), ((0.79, 0, 0.865), 0.165, 0.14),
           ((0.86, 0, 0.85), 0.11, 0.1, (0, -0.01)), ((0.93, 0, 0.83), 0.08, 0.075, (0, -0.02)),
           ((0.99, 0, 0.82), 0.062, 0.058, (0, -0.025)), ((1.02, 0, 0.815), 0.045, 0.045, (0, -0.025))]
    oh = K.secoes("cabeca", cab, cara, 24, 2)
    pelagem(oh, 0.014, 1500, direcao=(-1, 0, 0), normal=0.3, semente=3, aspero=0.002)
    K.esfera("nariz", (1.03, 0, 0.8), (0.035, 0.045, 0.03), c["nariz"], 16, 10)
    K.secoes("mandibula", [((0.75, 0, 0.77), 0.1, 0.05), ((0.9, 0, 0.75), 0.06, 0.03), ((0.98, 0, 0.755), 0.04, 0.02)],
             cara, 16, 1)
    for s in (-1, 1):
        K.esfera("olho", (0.865, s * 0.085, 0.905), (0.013, 0.011, 0.012), c["olho"], 14, 8)
        o = K.esfera("orelha", (0.69, s * 0.135, 1.0), (0.04, 0.03, 0.055), cara, 16, 10, rot=(s * 0.5, 0, 0))
        pelagem(o, 0.012, 150, direcao=(0, 0, 1), semente=20 + s)
    # pernas grossas (colunas) e patas com garras
    for s in (-1, 1):
        y = s * 0.2
        fx = 0.08 if s < 0 else -0.05
        pd = perna("pata_d", [((0.3, y, 0.7), 0.15), ((0.3 + fx * 0.4, y, 0.42), 0.12), ((0.33 + fx, y, 0.18), 0.1),
                              ((0.35 + fx, y, 0.08), 0.095)], perna_m, 18)
        K.esfera("pe_d", (0.4 + fx, y, 0.05), (0.14, 0.1, 0.055), perna_m, 18, 10)
        hx = -0.06 if s > 0 else 0.04
        pt = perna("pata_t", [((-0.55, y * 0.95, 0.7), 0.19), ((-0.45 + hx, y, 0.42), 0.14), ((-0.55 + hx, y, 0.18), 0.1),
                              ((-0.53 + hx, y, 0.08), 0.09)], perna_m, 18)
        K.esfera("pe_t", (-0.47 + hx, y, 0.045), (0.17, 0.095, 0.05), perna_m, 18, 10)
        for ob, sem in ((pd, 4), (pt, 6)):
            pelagem(ob, 0.04, 1300, direcao=(-0.3, 0, -1.0), semente=sem + (s > 0), aspero=0.008, aglom=0.4)
        for xx, k0 in ((0.52 + fx, 0.0), (-0.31 + hx, 0.0)):
            for k in range(5):
                yy = y + (k - 2) * 0.035
                K.tubo("garra", [((xx, yy, 0.04), 0.012), ((xx + 0.03, yy, 0.025), 0.008), ((xx + 0.045, yy, 0.006), 0.003)],
                       c["unha"], 8)
    K.tubo("rabo", [((-0.8, 0, 0.8), 0.04), ((-0.86, 0, 0.75), 0.03)], corpo, 10)
    # arreio: cintas no peito, bornal de lona com fivelas, cobertor enrolado nas costas, placa na testa
    cinta("cinta", cam, 0.12, c["couro"], folga=0.04, r=0.016, incl=-0.1)
    cinta("cinta", cam, -0.45, c["couro"], folga=0.045, r=0.016, incl=0.1)
    with quadro(trs((-0.05, -0.36, 0.6), (math.radians(10), 0, 0))):
        K.caixa("bornal", (0, 0, 0), (0.32, 0.1, 0.24), c["lona"], 0.025, seg=3)
        K.caixa("bornal_aba", (0, -0.03, 0.08), (0.33, 0.07, 0.12), c["lona"], 0.02, seg=3)
        for x in (-0.09, 0.09):
            K.caixa("bornal_tira", (x, -0.068, 0.02), (0.035, 0.012, 0.2), c["couro"], 0.004)
            K.caixa("bornal_fivela", (x, -0.076, -0.03), (0.045, 0.01, 0.035), c["latao"], 0.004)
        with quadro(trs((0, -0.07, 0.07))):
            K.cilindro("bornal_insignia", (0, 0, 0), 0.03, 0.008, c["latao"], lados=24, rot=(math.pi / 2, 0, 0), bevel=0.002)
    K.tubo("bornal_alca", [((-0.15, -0.34, 0.68), 0.014), ((-0.1, -0.3, 0.98), 0.014), ((0.0, -0.05, 1.12), 0.014)],
           c["couro"], 8)
    z, w, h = secao_em(cam, -0.15)
    K.tubo("cobertor", [((-0.38, -0.2, z + h + 0.02), 0.075), ((-0.38, 0.2, z + h + 0.02), 0.075)], c["lona"], 18,
           pontas=(False, False))
    for yy in (-0.2, 0.2):
        K.cilindro("cobertor_ponta", (-0.38, yy, z + h + 0.02), 0.074, 0.01, K.mat("lona_ponta", "#4f4e33", 0.9),
                   lados=24, rot=(math.pi / 2, 0, 0))
    for yy in (-0.1, 0.1):
        K.toro("cobertor_tira", (-0.38, yy, z + h + 0.02), 0.079, 0.008, c["couro"], rot=(math.pi / 2, 0, 0), seg=24, seg2=6)
    sela("placa", cam, -0.38, 0.1, c["aco"], c["ouro"], ang=40, folga=0.05)
    # testeira de aço com friso dourado e emblema
    def f(u, v):
        x = 0.66 + 0.2 * u
        a = math.radians(-55 + 110 * v)
        rr = 0.155 - 0.05 * u
        return (x, math.sin(a) * rr, 0.865 + math.cos(a) * (0.15 - 0.045 * u) + 0.01)
    s_ = K.Sup(f, fora=lambda p: V(0, p.y, 1))
    s_.malha("testeira", 14, 14, c["aco"], espessura=0.007, dentro=False)
    cordao("testeira_friso", s_.borda(v=0.0, n=14) + s_.borda(u=1.0, n=14)[1:] + s_.borda(v=1.0, n=14)[::-1][1:] +
           s_.borda(u=0.0, n=14)[::-1][1:], 0.007, c["ouro"], ciclico=True)
    p = s_.mundo(0.45, 0.5, 0.006)
    K.esfera("testeira_emblema", p, (0.025, 0.025, 0.012), c["ouro"], 14, 8)
    return dict(yaw=22, pitch=6, ocupa=0.84)


# ------------------------------------------------------------------ falcão (capuz de latão, asas meio abertas)
def _pena(nome, raiz, dir_, larg, comp, A, B, n, m, curva=0.0):
    """pena chata: contorno de folha no plano da asa (raiz, direção em coords (a, b) da asa)"""
    da, db = dir_
    L = math.hypot(da, db)
    da, db = da / L, db / L
    pa, pb = -db, da  # perpendicular no plano
    vs_top, vs_bot = [], []
    k = 10
    cont = []
    for i in range(k + 1):
        t = i / k
        w = larg * math.sin(math.pi * min(1, t * 1.15) ** 0.8) * (1 - 0.35 * t)
        cont.append((t, w))
    pts = [(t, w) for t, w in cont] + [(t, -w * 0.6) for t, w in reversed(cont[1:-1])]
    vs = []
    for t, w in pts:
        a = raiz[0] + da * comp * t + pa * w
        b = raiz[1] + db * comp * t + pb * w
        off = curva * (t ** 2) * comp
        vs.append((a, b, off))
    esp = 0.0025
    P = [A * a + B * b + n * (off) for a, b, off in vs]
    nn = len(P)
    verts = [p - n * esp / 2 for p in P] + [p + n * esp / 2 for p in P]
    faces = [tuple(range(nn))[::-1], tuple(range(nn, 2 * nn))] + [(i, (i + 1) % nn, (i + 1) % nn + nn, i + nn) for i in range(nn)]
    o = K._novo(nome, [K.M() @ v for v in verts], faces, m, suave=False)
    md = o.modifiers.new("chanfro", "BEVEL")
    md.width = 0.001
    md.segments = 1
    return o


def _asa(lado, ombro, A, B, m_pena, m_cob):
    """asa: coberteiras por cima e penas primárias (mão) e secundárias (antebraço) em leque"""
    A = A.normalized()
    B = (B - A * B.dot(A)).normalized()
    n = A.cross(B)
    O = V(*ombro)
    with quadro(Matrix.Translation(O)):
        # secundárias ao longo do antebraço
        for i in range(10):
            a = 0.02 + i * 0.018
            ang = math.radians(95 - i * 3)
            _pena("pena_sec", (a, 0.01), (math.cos(ang), math.sin(ang)), 0.016, 0.12 - i * 0.002, A, B, n, m_pena,
                  curva=0.05 * lado)
        # primárias da mão (leque)
        for i in range(9):
            t = i / 8
            a = 0.2 + 0.07 * (1 - t)
            ang = math.radians(8 + 70 * t)
            _pena("pena_pri", (a, 0.012 + 0.02 * t), (math.cos(ang), math.sin(ang)), 0.017, 0.2 - 0.07 * t, A, B, n, m_pena,
                  curva=0.08 * lado)
        # coberteiras: duas fileiras de penas menores sobre as raízes
        for fila, (bb, cc, ll) in enumerate(((0.0, 0.07, 0.06), (0.0, 0.045, 0.04))):
            for i in range(9 - fila * 2):
                a = 0.015 + i * 0.03
                _pena("cobert", (a, bb), (0.25, 1.0), 0.02, cc + 0.01 * (i < 6), A, B, n * 1.0, m_cob, curva=0.02 * lado)
        # osso/borda de ataque (braço) — volume liso
        pts = [((A * 0.0 + B * 0.01), 0.022), ((A * 0.1 + B * 0.012), 0.017), ((A * 0.2 + B * 0.012), 0.013),
               ((A * 0.27 + B * 0.015), 0.009)]
        K.tubo("asa_braco", [(tuple(p), r) for p, r in pts], m_cob, 12, achatar=0.5)


def falcao():
    c = mats_comuns()
    escuro = "#39404a"
    corpo = pelo("falcao_corpo", [(-0.03, escuro), (0.0, "#4a525c"), (0.03, "#e9dfc8"), (0.08, "#f3ead6")], "X",
                 rough=0.7, sheen=0.4, relevo=0.25, escala=90, listras=(46.0, "#4a4540", 0.55), ruido=0.03)
    cabeca = pelo("falcao_cabeca", [(0.355, "#f2ead8"), (0.372, "#e8dcc4"), (0.38, "#2c323a"), (0.43, "#20252c")], "Z",
                  rough=0.7, sheen=0.4, relevo=0.2, escala=120, ruido=0.004)
    pena_sob = pelo("falcao_asa_sob", [(0.0, "#d9cdb5"), (0.6, "#c4b69a")], "Z", rough=0.65, sheen=0.3, relevo=0.1,
                    listras=(40.0, "#4a4440", 0.8))
    pena_top = pelo("falcao_asa_top", [(0.2, "#2e353e"), (0.6, "#46505c")], "Z", rough=0.6, sheen=0.3, relevo=0.1,
                    listras=(45.0, "#1e232a", 0.4))
    amarelo = K.mat("amarelo", "#e8b62a", 0.4, 0.0, coat=0.3)
    bico = K.mat("bico", "#3a4552", 0.25, 0.0, coat=0.6)
    # corpo inclinado (cauda embaixo/atrás, peito para a frente)
    cam = [((-0.085, 0, 0.095), 0.032, 0.027), ((-0.05, 0, 0.14), 0.064, 0.056), ((-0.01, 0, 0.21), 0.08, 0.075),
           ((0.02, 0, 0.27), 0.074, 0.07), ((0.035, 0, 0.32), 0.056, 0.054), ((0.045, 0, 0.355), 0.042, 0.04)]
    K.secoes("corpo", cam, corpo, 22, 2)
    # cabeça, olhos e bico curvo
    K.esfera("cabeca", (0.052, 0, 0.385), (0.044, 0.038, 0.04), cabeca, 24, 16)
    K.esfera("bochecha", (0.06, 0, 0.368), (0.036, 0.034, 0.028), cabeca, 20, 12)
    for s in (-1, 1):
        K.esfera("olho_aro", (0.075, s * 0.027, 0.391), (0.012, 0.007, 0.012), amarelo, 14, 8)
        K.esfera("olho", (0.077, s * 0.03, 0.391), (0.009, 0.006, 0.009), c["olho"], 14, 8)
        # "bigode" escuro do falcão-peregrino
        K.esfera("bigode", (0.07, s * 0.031, 0.368), (0.009, 0.004, 0.017), K.mat("bigode", "#232830", 0.7), 10, 8,
                 rot=(0, math.radians(15), 0))
    K.esfera("cera", (0.09, 0, 0.383), (0.012, 0.012, 0.01), amarelo, 12, 8)
    K.tubo("bico", [((0.093, 0, 0.383), 0.011), ((0.106, 0, 0.379), 0.008), ((0.113, 0, 0.368), 0.005),
                    ((0.109, 0, 0.358), 0.0018)], bico, 12, achatar=0.8)
    # capuz de latão (meio-capacete) com friso e penacho vermelho
    def capuz(u, v):
        ph = math.radians(200 * u - 100)   # ao redor (de lado a lado por trás)
        th = math.radians(10 + 70 * v)     # do topo para baixo
        return (0.048 - math.sin(th) * math.cos(ph) * 0.048, math.sin(th) * math.sin(ph) * 0.043,
                0.388 + math.cos(th) * 0.047)
    sc = K.Sup(capuz, fora=lambda p: V(p.x - 0.05, p.y, p.z - 0.385))
    sc.malha("capuz", 24, 10, c["latao"], espessura=0.003, dentro=False)
    cordao("capuz_friso", sc.borda(v=1.0, n=24), 0.0035, c["ouro"])
    K.tubo("capuz_crista", [((0.03, 0, 0.437), 0.006), ((0.05, 0, 0.44), 0.006)], c["ouro"], 8)
    for i in range(5):
        dy = (i - 2) * 0.004
        K.tubo("penacho", [((0.04, dy, 0.435), 0.004), ((0.03, dy * 1.5, 0.47), 0.005), ((0.005, dy * 2, 0.49), 0.003)],
               K.mat("penacho", "#b02a24", 0.7, sheen=0.6), 8)
    # cauda em leque (barrada)
    for i in range(7):
        ang = math.radians(-8 + (i - 3) * 4)
        y = (i - 3) * 0.008
        d = V(-0.42, 0, -0.9).normalized()
        with quadro(trs((-0.075, y, 0.1), (0, 0, 0))):
            _pena("cauda", (0.0, 0.0), (1.0, 0.04 * (i - 3)), 0.02, 0.17, d, V(0, 1, 0), d.cross(V(0, 1, 0)), pena_top)
    # pernas amarelas, anilhas de latão, piós de couro, garras no poleiro
    for s in (-1, 1):
        y = s * 0.025
        K.tubo("perna_pena", [((-0.01, y, 0.13), 0.018), ((0.0, y, 0.08), 0.014)], corpo, 10)
        K.tubo("tarso", [((0.0, y, 0.085), 0.0075), ((0.008, y, 0.04), 0.0065)], amarelo, 10)
        K.cilindro("anilha", (0.004, y, 0.062), 0.0095, 0.012, c["latao"], lados=16, bevel=0.0015)
        K.tubo("pio", [((0.002, y, 0.062), 0.0025), ((-0.01, y * 1.3, 0.03), 0.0025), ((-0.025, y * 1.5, -0.01), 0.0022)],
               c["couro"], 6)
        for k, ang in enumerate((-35, 0, 35)):
            a = math.radians(ang)
            pts = [((0.008, y, 0.04), 0.0045), ((0.008 + math.cos(a) * 0.03, y + math.sin(a) * 0.012, 0.032), 0.004),
                   ((0.012 + math.cos(a) * 0.04, y + math.sin(a) * 0.016, 0.018), 0.003)]
            K.tubo("dedo", pts, amarelo, 8)
            K.tubo("garra", [((0.012 + math.cos(a) * 0.04, y + math.sin(a) * 0.016, 0.018), 0.0028),
                             ((0.01 + math.cos(a) * 0.044, y + math.sin(a) * 0.017, 0.005), 0.001)], c["nariz"], 6)
        K.tubo("dedo_tras", [((0.008, y, 0.04), 0.004), ((-0.02, y, 0.025), 0.0032)], amarelo, 8)
    # poleiro: barra de madeira com ponteiras de latão
    mad = K.mat("madeira", "#6b4024", 0.5, 0.0, cor2="#4e2c16", coat=0.3)
    K.tubo("poleiro", [((0.02, -0.13, 0.012), 0.016), ((0.02, 0.13, 0.012), 0.016)], mad, 16, pontas=(False, False))
    for yy in (-0.13, 0.13):
        K.esfera("poleiro_ponta", (0.02, yy, 0.012), (0.022, 0.018, 0.022), c["latao"], 14, 10)
    # asas meio abertas, erguidas (a de perto mostra o lado de baixo, barrado)
    _asa(-1, (0.0, -0.045, 0.31), V(-0.38, -0.5, 0.78), V(-0.85, 0.15, -0.35), pena_sob, pena_sob)
    _asa(1, (0.0, 0.045, 0.31), V(-0.38, 0.5, 0.78), V(-0.85, -0.15, -0.35), pena_top, pena_top)
    return dict(yaw=30, pitch=4, ocupa=0.86)


# ------------------------------------------------------------------ cavalo de guerra (caparazão, testeira, peitoral)
def cavalo():
    c = mats_comuns()
    pelo_c = pelo("cavalo_pelo", [(0.3, "#1c120c"), (0.62, "#24170f"), (0.78, "#5a311a"), (1.2, "#6e3c1f"), (1.7, "#5e321a")],
                  "Z", rough=0.45, sheen=0.3, relevo=0.15, escala=70, ruido=0.04)
    cara = pelo("cavalo_cara", [(1.0, "#2a1810"), (1.25, "#5a311a"), (1.4, "#6e3c1f")], "X", rough=0.45, sheen=0.3,
                relevo=0.1)
    crina = pelo("crina", [(0.0, "#140d09"), (2.0, "#1c120c")], "Z", rough=0.5, sheen=0.6)
    casco = K.mat("casco", "#2a2420", 0.35, 0.0, coat=0.4)
    capa = K.mat("caparazao", "#6a0c10", 0.75, 0.0, sheen=0.05, cor2="#560a0c", verso="#2e0606", spec=0.15)
    capa_b = K.mat("caparazao_barra", "#d9a548", 0.3, 1.0)
    # tronco (x para a frente)
    cam = [((-0.88, 0, 1.2), 0.1, 0.12), ((-0.8, 0, 1.19), 0.24, 0.26), ((-0.6, 0, 1.18), 0.29, 0.32),
           ((-0.3, 0, 1.17), 0.3, 0.33), ((0.0, 0, 1.18), 0.32, 0.36), ((0.3, 0, 1.21), 0.3, 0.38),
           ((0.55, 0, 1.24), 0.26, 0.35), ((0.72, 0, 1.28), 0.19, 0.27)]
    K.secoes("corpo", cam, pelo_c, 28, 2)
    # pescoço (alto, arqueado) e cabeça
    pesc = [((0.48, 0, 1.36), 0.21, 0.33), ((0.68, 0, 1.52), 0.165, 0.28), ((0.83, 0, 1.7), 0.13, 0.21),
            ((0.95, 0, 1.85), 0.1, 0.13)]
    K.secoes("pescoco", pesc, pelo_c, 24, 2)
    cab = [((0.92, 0, 1.94), 0.06, 0.07), ((0.98, 0, 1.91), 0.1, 0.12), ((1.07, 0, 1.82), 0.098, 0.115),
           ((1.17, 0, 1.7), 0.078, 0.092), ((1.27, 0, 1.59), 0.068, 0.078), ((1.34, 0, 1.51), 0.075, 0.08),
           ((1.39, 0, 1.46), 0.062, 0.062)]
    K.secoes("cabeca", cab, cara, 24, 2)
    K.esfera("ganacha", (1.02, 0, 1.79), (0.11, 0.1, 0.12), cara, 18, 12, rot=(0, math.radians(-30), 0))
    K.esfera("focinho", (1.36, 0, 1.475), (0.07, 0.068, 0.06), cara, 18, 12)
    K.esfera("beico", (1.33, 0, 1.435), (0.06, 0.05, 0.03), cara, 14, 8)  # bochecha/mandíbula
    for s in (-1, 1):
        K.esfera("olho", (1.08, s * 0.085, 1.85), (0.018, 0.012, 0.016), c["olho"], 14, 8)
        K.esfera("narina", (1.4, s * 0.04, 1.49), (0.016, 0.01, 0.012), c["nariz"], 10, 6)
        K.secoes("orelha", [((0.97, s * 0.05, 1.98), 0.025, 0.018), ((0.96, s * 0.055, 2.05), 0.018, 0.012),
                            ((0.955, s * 0.055, 2.1), 0.003, 0.003)], cara, 12, 1)
    # pernas finas com jarrete, boleto e casco
    for s in (-1, 1):
        y = s * 0.16
        fx = 0.12 if s < 0 else -0.04
        perna("pata_d", [((0.55, y, 1.0), 0.09), ((0.56 + fx * 0.3, y, 0.75), 0.07), ((0.57 + fx * 0.6, y, 0.55), 0.052),
                         ((0.57 + fx, y, 0.32), 0.04), ((0.58 + fx, y, 0.2), 0.044), ((0.61 + fx, y, 0.1), 0.036)], pelo_c, 16)
        K.cilindro("casco", (0.625 + fx, y, 0.045), 0.06, 0.09, casco, r2=0.045, lados=20)
        hx = -0.08 if s > 0 else 0.05
        perna("pata_t", [((-0.6, y, 1.0), 0.15), ((-0.52 + hx * 0.3, y, 0.82), 0.1), ((-0.68 + hx * 0.6, y, 0.56), 0.055),
                         ((-0.67 + hx, y, 0.32), 0.04), ((-0.66 + hx, y, 0.2), 0.044), ((-0.63 + hx, y, 0.1), 0.036)],
              pelo_c, 16)
        K.cilindro("casco", (-0.615 + hx, y, 0.045), 0.06, 0.09, casco, r2=0.045, lados=20)
    # cauda longa (pelos) e crina saindo por baixo da crineira
    ob = K.tubo("cauda", [((-0.86, 0, 1.26), 0.045), ((-0.96, 0, 1.15), 0.05), ((-1.0, 0, 0.9), 0.05), ((-0.98, 0, 0.6), 0.04),
                          ((-0.95, 0, 0.45), 0.02)], crina, 14, subdiv=1)
    pelagem(ob, 0.08, 1500, direcao=(-0.1, 0, -1), normal=0.3, raio=0.0012, aspero=0.012, aglom=0.6, semente=5)
    om = K.secoes("crina_base", [((0.52, 0, 1.68), 0.035, 0.03), ((0.7, 0, 1.79), 0.035, 0.03), ((0.86, 0, 1.92), 0.03, 0.025),
                                 ((0.94, 0, 1.99), 0.02, 0.02)], crina, 12, 1)
    pelagem(om, 0.07, 900, direcao=(-0.3, 1.0, -0.8), normal=0.2, raio=0.0011, aspero=0.008, aglom=0.6, semente=6)
    # caparazão: pano que cobre o lombo e cai dos lados com barra recortada e friso dourado
    def f(u, v):
        x = -0.86 + 1.5 * u
        z, w, h = secao_em(cam, max(-0.85, min(0.7, x)))
        lado = -1 if v < 0.5 else 1
        t = abs(v - 0.5) * 2  # 0 no topo, 1 na barra
        fundo = 0.6 + 0.05 * abs(math.sin(u * math.pi * 11))
        if t < 0.45:
            a = (t / 0.45) * math.radians(95)
            return (x, lado * math.sin(a) * (w + 0.03), z + math.cos(a) * (h + 0.03))
        k = (t - 0.45) / 0.55
        y0 = (w + 0.03) * math.sin(math.radians(95))
        z0 = z + math.cos(math.radians(95)) * (h + 0.03)
        onda = 0.035 * math.sin(u * math.pi * 16) * k
        return (x, lado * (y0 + 0.07 * k + onda), z0 + (fundo - z0) * k)
    sc = K.Sup(f, fora=lambda p: V(0, p.y, p.z - 1.0))
    oc = sc.malha("caparazao", 60, 40, capa, espessura=0.008, dentro=False)
    cordao("caparazao_friso", sc.borda(v=1.0, n=120, off=0.006), 0.01, capa_b)
    cordao("caparazao_friso", sc.borda(v=0.0, n=120, off=0.006), 0.01, capa_b)
    cordao("caparazao_faixa", sc.borda(v=0.93, n=120, off=0.008), 0.007, capa_b)
    cordao("caparazao_faixa", sc.borda(v=0.07, n=120, off=0.008), 0.007, capa_b)
    # brasões dourados nas laterais
    for s in (-1, 1):
        for x in (-0.45, 0.25):
            z, w, h = secao_em(cam, x)
            with quadro(trs((x, s * (w + 0.075), 0.98), (math.pi / 2, 0, 0))):
                K.cilindro("brasao", (0, 0, 0), 0.1, 0.01, capa_b, lados=32, bevel=0.003)
                K.cilindro("brasao_miolo", (0, 0, -0.008 * s), 0.075, 0.01, K.mat("esmalte", "#1c3466", 0.3, coat=0.6), lados=32)
            with quadro(trs((x, s * (w + 0.09), 0.98), (0, 0, 0))):
                cont = []
                for i in range(10):
                    a = i / 10 * math.tau + math.pi / 2
                    ra = 0.055 if i % 2 == 0 else 0.022
                    cont.append((math.cos(a) * ra, math.sin(a) * ra))
                K.chapa("brasao_estrela", cont, 0.008, capa_b, bevel=0.002)
    # sela de couro com arção dourado e estribo
    z, w, h = secao_em(cam, 0.1)
    topo = z + h + 0.04
    K.secoes("sela", [((-0.12, 0, topo + 0.03), 0.17, 0.05), ((0.1, 0, topo - 0.005), 0.2, 0.05),
                      ((0.3, 0, topo + 0.05), 0.15, 0.06)], c["couro"], 20, 1)
    K.toro("arcao", (0.3, 0, topo + 0.07), 0.08, 0.012, c["ouro"], rot=(0, math.pi / 2, 0), seg=24, seg2=6, esc=(1, 1.3, 1))
    for s in (-1, 1):
        K.tubo("loro", [((0.1, s * 0.3, topo - 0.05), 0.008), ((0.12, s * 0.36, 0.72), 0.008)], c["couro"], 6)
        K.toro("estribo", (0.12, s * 0.37, 0.68), 0.045, 0.008, c["ouro"], rot=(math.pi / 2, 0, 0), seg=20, seg2=6,
               esc=(1, 1.3, 1))
    # crineira: lâminas de aço sobre o pescoço
    for i in range(6):
        t = i / 5
        x = 0.55 + 0.38 * t
        zc = 1.48 + 0.42 * t
        with quadro(trs((x, 0, zc), (0, math.radians(-40 - 10 * t), 0))):
            def g(u, v, t=t):
                a = math.radians(-70 + 140 * u)
                r = 0.2 - 0.09 * t
                return (-0.07 + 0.14 * v, math.sin(a) * r, math.cos(a) * r * 0.9)
            sl = K.Sup(g, fora=lambda p: V(0, p.y, p.z))
            sl.malha("crineira", 20, 3, c["aco"], espessura=0.006, dentro=False)
            cordao("crineira_friso", sl.borda(v=1.0, n=20, off=0.004), 0.006, c["ouro"])
    # testeira (chanfron) cobrindo a frente da cara, com friso, rebites e ponta
    def h_(u, v):
        x = 0.96 + 0.36 * u
        z, w, h = secao_em(cab_x, x)
        a = math.radians(-58 + 116 * v)
        return (x, math.sin(a) * (w + 0.012), z + math.cos(a) * (h + 0.012))
    cab_x = [((p[0][0], 0, p[0][2] + (p[3][1] if len(p) > 3 else 0)), p[1], p[2]) for p in cab]
    st = K.Sup(h_, fora=lambda p: V(0, p.y, 1))
    st.malha("testeira", 18, 14, c["aco"], espessura=0.006, dentro=False)
    borda = st.borda(v=0.0, n=18) + st.borda(u=1.0, n=14)[1:] + st.borda(v=1.0, n=18)[::-1][1:] + st.borda(u=0.0, n=14)[::-1][1:]
    cordao("testeira_friso", borda, 0.007, c["ouro"], ciclico=True)
    K.rebites(st, [(u, v) for u in (0.15, 0.5, 0.85) for v in (0.15, 0.85)], 0.007, c["ouro"], 0.003)
    p = st.mundo(0.18, 0.5, 0.0)
    K.cilindro("testeira_ponta", p + V(0.0, 0, 0.03), 0.018, 0.08, c["ouro"], r2=0.002, lados=12,
               rot=(0, math.radians(-30), 0))
    K.esfera("testeira_joia", st.mundo(0.5, 0.5, 0.006), (0.02, 0.02, 0.02), c["ouro"], 14, 8)
    # rédeas
    K.tubo("redea", [((1.3, -0.07, 1.55), 0.007), ((1.1, -0.12, 1.55), 0.007), ((0.6, -0.12, 1.62), 0.007),
                     ((0.38, -0.05, topo + 0.08), 0.007)], c["couro"], 6)
    return dict(yaw=22, pitch=4, ocupa=0.9)


PETS = {"dog": cachorro, "falcon": falcao, "bear": urso, "horse": cavalo}


def gerar(nome, saida, amostras):
    K.reiniciar()
    cfg = PETS[nome]()
    lo, hi = K.caixa_cena()
    c = (lo + hi) / 2
    K.estudio(TAM * 2, TAM * 2, amostras, max(0.5, (hi - lo).length * 0.55), alvo=c)
    cam = K.camera_orto(c, 1.0, yaw=cfg["yaw"], pitch=cfg["pitch"])
    K.enquadrar(cam, 0.72)
    arq = os.path.join(saida, "pet_%s.png" % nome)
    K.render(arq)
    K.encaixar(arq, TAM, cfg.get("final", 0.9))
    K.nitidez(arq, 1.0, 40)
    K.contorno(arq, raio=2, forca=0.75)
    return arq


def main():
    a = K.args()
    amostras = 64
    if "--amostras" in a:
        i = a.index("--amostras")
        amostras = int(a[i + 1])
        del a[i:i + 2]
    a = [x for x in a if not x.startswith("--")]
    saida = os.path.abspath(a[0] if a else os.path.join(K.AQUI, "..", "png"))
    os.makedirs(saida, exist_ok=True)
    for n in (a[1:] or list(PETS)):
        t0 = time.time()
        gerar(n, saida, amostras)
        print("ok", n, "%.0fs" % (time.time() - t0), flush=True)


if __name__ == "__main__":
    main()
