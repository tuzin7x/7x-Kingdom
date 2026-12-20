# 7x Kingdom — proporção heroica para as estatuetas (estilo dos jogos de estratégia do gênero): depois de montar o
# boneco, deforma as malhas: pernas mais longas, peito em V com ombros largos, braços e mãos maiores e a cabeça
# menor. Assim o comandante deixa de parecer um "chibi" e fica com cara de herói. O pedestal não muda.
import bpy
from mathutils import Vector

from _boneco import PT, ZC

HIP = PT + 1.8      # quadril do boneco original
NECK = 4.56         # topo da gola
SHO_Z = 4.1         # altura dos ombros
SHO_X = 0.78
LEG = 1.5           # pernas 50% mais longas
TOR = 1.2           # tronco 20% mais alto
HEAD = 0.8          # cabeça 20% menor
ARM = 1.38          # braços (e mãos) maiores

CABECA = {
    "cabeca", "cabelo", "orelha", "nariz", "olho", "olho_brilho", "sobrancelha", "boca", "bigode", "costeleta",
    "topete", "tufo", "nuca", "lente", "ponte", "haste", "aro", "charuto", "cigarro", "cinza", "cachimbo", "fornilho",
    "piteira", "agal",
}
CHAPEU = ("chapeu", "quepe", "capacete", "boina", "bibico", "quepi", "kepi", "cartola", "colonial", "kufiya",
          "kalpak", "emblema", "jugular", "pala", "fita", "estrela")
BRACO = {"braco", "punho", "mao", "dedo", "polegar", "mapa", "mapa_ponta", "adaga", "adaga_cabo", "bainha"}


def _grupo(nome):
    base = nome.split(".")[0]
    if base.startswith("ped_"):
        return "ped"
    if base in CABECA or base.startswith(CHAPEU):
        return "cab"
    if base in BRACO:
        return "braco"
    return "corpo"


def _tz(z):
    """altura nova de um ponto do corpo"""
    if z <= PT:
        return z
    pe = PT + 0.3  # pés e solas sem esticar (sapato continua colado na calça)
    k = ((HIP - PT) * LEG - 0.3) / (HIP - pe)
    if z <= pe:
        return z
    if z <= HIP:
        return pe + (z - pe) * k
    return PT + (HIP - PT) * LEG + (z - HIP) * TOR


def _largura(z):
    """alargamento do peito: 1 na cintura, máximo nos ombros (peito em V)"""
    if z <= PT + 1.95:
        return 1.0
    f = min(1.0, (z - (PT + 1.95)) / (SHO_Z - (PT + 1.95)))
    return 1.0 + 0.22 * f


def _corpo(p):
    w = _largura(p.z)
    x = p.x * w
    if p.z < HIP:
        # pernas mais grossas e base aberta (pés afastados, pose firme)
        t = (HIP - p.z) / (HIP - PT)
        lado = max(-1.0, min(1.0, p.x / 0.08))
        x = p.x * 1.15 + lado * 0.2 * t
        return Vector((x, p.y * 1.1, _tz(p.z)))
    return Vector((x, p.y * (1 + (w - 1) * 0.5), _tz(p.z)))


def heroico(capa=None, objs=None):
    # objs: só essas malhas (para montar vários bonecos na mesma cena); sem ele, todas as da cena
    objs = [o for o in (objs if objs is not None else bpy.context.scene.objects) if o.type == "MESH"]
    # aplica os chanfros antes de deformar (a deformação vale para a malha final)
    for o in objs:
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=md.name)
    chin_old = Vector((0, 0, ZC))
    chin_new = Vector((0, 0, _tz(NECK) + (ZC - NECK) * HEAD))
    for o in objs:
        g = _grupo(o.name)
        if g == "ped":
            continue
        mw = o.matrix_world
        inv = mw.inverted()
        for v in o.data.vertices:
            p = mw @ v.co
            if g == "cab":
                q = chin_new + (p - chin_old) * HEAD
            elif g == "braco":
                sx = 1 if p.x >= 0 else -1
                s_old = Vector((sx * SHO_X, 0, SHO_Z))
                s_new = _corpo(s_old)
                q = s_new + (p - s_old) * ARM
            else:
                q = _corpo(p)
            v.co = inv @ q
        o.data.update()

    if capa is not None:
        _capa(capa[0], capa[1])


def _capa(m_pano, m_ouro):
    """capa/manto preso nos ombros, caindo atrás até a panturrilha, com dobras que abrem embaixo"""
    import math
    z0, z1 = _tz(SHO_Z) + 0.22, PT + 0.75
    linhas, cols = 14, 26
    vs, fs = [], []
    for i in range(linhas + 1):
        f = i / linhas
        z = z0 + (z1 - z0) * f
        rx = 1.0 + 0.55 * f ** 0.8
        ry = 0.42 + 0.5 * f
        for j in range(cols + 1):
            a = math.radians(8 + j / cols * 164)
            onda = 1 + 0.07 * f * math.sin(j / cols * math.pi * 7)
            vs.append((math.cos(a) * rx * onda, 0.08 + math.sin(a) * ry * onda, z))
    for i in range(linhas):
        for j in range(cols):
            a = i * (cols + 1) + j
            fs.append((a, a + 1, a + cols + 2, a + cols + 1))
    me = bpy.data.meshes.new("capa")
    me.from_pydata(vs, [], fs)
    me.update()
    o = bpy.data.objects.new("capa", me)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(m_pano)
    for p in o.data.polygons:
        p.use_smooth = True
    sol = o.modifiers.new("espessura", "SOLIDIFY")
    sol.thickness = 0.06
    o.modifiers.new("lisa", "SUBSURF").levels = 1
    # broches dourados prendendo a capa
    for sx in (-1, 1):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.13, location=(sx * 0.62, -0.28, z0 - 0.1), segments=16, ring_count=10)
        b = bpy.context.object
        b.name = "capa_broche"
        b.scale = (1, 0.5, 1)
        b.data.materials.append(m_ouro)
        for p in b.data.polygons:
            p.use_smooth = True
