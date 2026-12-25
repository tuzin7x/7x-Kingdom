# 7x Idle — kit comum da arte por script (Blender/bpy): materiais, superfícies paramétricas, frisos,
# rebites, quadros de pose (matriz atual), luz de estúdio, câmera e render com máscara.
# Unidade = metro; Z para cima. As peças são montadas viradas para -Y (frente) e giradas no fim.
import math
import os
import sys
from contextlib import contextmanager

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))

# ------------------------------------------------------------------ matriz atual (pilha de quadros)
_PILHA = [Matrix.Identity(4)]


def M():
    return _PILHA[-1]


@contextmanager
def quadro(m):
    """tudo criado dentro do bloco é transformado por m (composto com o quadro de fora)"""
    _PILHA.append(_PILHA[-1] @ m)
    try:
        yield
    finally:
        _PILHA.pop()


def reiniciar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    del _PILHA[1:]
    _MATS.clear()


def V(*a):
    return Vector(a[0]) if len(a) == 1 else Vector(a)


def trs(pos=(0, 0, 0), rot=(0, 0, 0), esc=1.0):
    """matriz: translada, gira (X, depois Y, depois Z, em radianos) e escala"""
    R = (Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X"))
    S = Matrix.Diagonal((esc, esc, esc, 1)) if not isinstance(esc, (tuple, list)) else Matrix.Diagonal((*esc, 1))
    return Matrix.Translation(Vector(pos)) @ R @ S


def eixos(origem, baixo, frente):
    """quadro de um segmento: -Z local aponta para `baixo` (ao longo do osso), -Y local para `frente`"""
    zc = -Vector(baixo).normalized()
    f = Vector(frente)
    f = (f - zc * f.dot(zc))
    if f.length < 1e-5:
        f = Vector((0, -1, 0.001))
        f = f - zc * f.dot(zc)
    yc = -f.normalized()
    xc = yc.cross(zc)
    m = Matrix((xc, yc, zc)).transposed().to_4x4()
    m.translation = Vector(origem)
    return m


# ------------------------------------------------------------------ materiais
_MATS = {}


def _rgb(c):
    r, g, b = (int(c[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return (r ** 2.2, g ** 2.2, b ** 2.2, 1)


def mat(nome, cor, rough=0.5, metal=0.0, emis=0.0, ruido=0.0, coat=0.0, sheen=0.0, cor2=None, verso=None, spec=None):
    """Principled com ruído leve (desgaste pintado). cor2: segunda cor misturada pelo ruído.
    verso: cor do avesso (capa)."""
    if nome in _MATS:
        return _MATS[nome]
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = _rgb(cor)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if spec is not None:
        b.inputs["Specular IOR Level"].default_value = spec
    if coat:
        b.inputs["Coat Weight"].default_value = coat
        b.inputs["Coat Roughness"].default_value = 0.15
    if sheen:
        b.inputs["Sheen Weight"].default_value = sheen
    if emis:
        b.inputs["Emission Color"].default_value = _rgb(cor) if not isinstance(emis, tuple) else _rgb(emis[1])
        emis = emis if not isinstance(emis, tuple) else emis[0]
        b.inputs["Emission Strength"].default_value = emis
    if ruido > 0 or cor2 or verso:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        nz = nt.nodes.new("ShaderNodeTexNoise")
        nz.inputs["Scale"].default_value = 18.0
        nz.inputs["Detail"].default_value = 6.0
        nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
        if ruido > 0:
            mr = nt.nodes.new("ShaderNodeMapRange")
            mr.inputs["To Min"].default_value = max(0.02, rough - ruido)
            mr.inputs["To Max"].default_value = min(1.0, rough + ruido)
            nt.links.new(nz.outputs["Fac"], mr.inputs["Value"])
            nt.links.new(mr.outputs["Result"], b.inputs["Roughness"])
        cor_sock = None
        if cor2:
            mx = nt.nodes.new("ShaderNodeMix")
            mx.data_type = "RGBA"
            mx.inputs["A"].default_value = _rgb(cor)
            mx.inputs["B"].default_value = _rgb(cor2)
            rp = nt.nodes.new("ShaderNodeMapRange")
            rp.inputs["From Min"].default_value = 0.35
            rp.inputs["From Max"].default_value = 0.7
            nt.links.new(nz.outputs["Fac"], rp.inputs["Value"])
            nt.links.new(rp.outputs["Result"], mx.inputs["Factor"])
            cor_sock = mx.outputs["Result"]
        if verso:
            geo = nt.nodes.new("ShaderNodeNewGeometry")
            mv = nt.nodes.new("ShaderNodeMix")
            mv.data_type = "RGBA"
            if cor_sock is not None:
                nt.links.new(cor_sock, mv.inputs["A"])
            else:
                mv.inputs["A"].default_value = _rgb(cor)
            mv.inputs["B"].default_value = _rgb(verso)
            nt.links.new(geo.outputs["Backfacing"], mv.inputs["Factor"])
            cor_sock = mv.outputs["Result"]
        if cor_sock is not None:
            nt.links.new(cor_sock, b.inputs["Base Color"])
    m.diffuse_color = tuple(int(cor[i:i + 2], 16) / 255 for i in (1, 3, 5)) + (1,)
    _MATS[nome] = m
    return m


def _vincular(o, m):
    if m is not None:
        o.data.materials.append(m)
    return o


def _novo(nome, vs, fs, m, suave=True):
    me = bpy.data.meshes.new(nome)
    me.from_pydata([tuple(v) for v in vs], [], fs)
    me.validate()
    me.update()
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = suave
    return _vincular(o, m)


def _mods(o, espessura=0.0, subdiv=0, bevel=0.0, seg=2, dentro=True):
    if espessura:
        s = o.modifiers.new("casca", "SOLIDIFY")
        s.thickness = espessura
        s.offset = -1 if dentro else 1
        s.use_even_offset = True
    if bevel:
        b = o.modifiers.new("chanfro", "BEVEL")
        b.width = bevel
        b.segments = seg
        b.limit_method = "ANGLE"
        b.angle_limit = math.radians(35)
    if subdiv:
        s = o.modifiers.new("liso", "SUBSURF")
        s.levels = subdiv
        s.render_levels = subdiv
    return o


# ------------------------------------------------------------------ superfícies paramétricas
class Sup:
    """superfície f(u, v) -> ponto local, u e v em [0, 1]. ciclo_u: u fecha (tubo/anel)."""

    def __init__(self, f, ciclo_u=False, fora=None):
        self.f = f
        self.ciclo = ciclo_u
        self.fora = fora  # função p -> direção "para fora" (local), ou None (usa o centroide)
        self.m = M().copy()
        self._c = None

    def p(self, u, v):
        return Vector(self.f(u, v))

    def centro(self):
        if self._c is None:
            pts = [self.p(i / 6, j / 6) for i in range(7) for j in range(7)]
            self._c = sum(pts, Vector()) / len(pts)
        return self._c

    def normal(self, u, v):
        e = 1e-3
        p = self.p(u, v)
        du = self.p(min(u + e, 1), v) - self.p(max(u - e, 0), v)
        dv = self.p(u, min(v + e, 1)) - self.p(u, max(v - e, 0))
        n = du.cross(dv)
        if n.length < 1e-9:
            n = p - self.centro()
        n.normalize()
        ref = self.fora(p) if self.fora else (p - self.centro())
        if n.dot(Vector(ref)) < 0:
            n = -n
        return n

    def mundo(self, u, v, off=0.0):
        p = self.p(u, v) + self.normal(u, v) * off
        return self.m @ p

    def malha(self, nome, nu, nv, m, espessura=0.0, subdiv=0, tampa=(False, False), dentro=True, suave=True):
        cols = nu if self.ciclo else nu + 1
        vs, fs = [], []
        for j in range(nv + 1):
            for i in range(cols):
                vs.append(self.m @ self.p(i / nu, j / nv))
        for j in range(nv):
            for i in range(nu):
                a = j * cols + i
                b = j * cols + (i + 1) % cols if self.ciclo else a + 1
                fs.append((a, b, b + cols, a + cols))
        for k, (fazer, j) in enumerate(((tampa[0], 0), (tampa[1], nv))):
            if fazer and self.ciclo:
                c = sum((vs[j * cols + i] for i in range(cols)), Vector()) / cols
                vs.append(c)
                ci = len(vs) - 1
                for i in range(cols):
                    fs.append((ci, j * cols + i, j * cols + (i + 1) % cols))
        o = _novo(nome, vs, fs, m, suave)
        return _mods(o, espessura, subdiv, dentro=dentro)

    def borda(self, v=None, u=None, n=40, off=0.0, u0=0.0, u1=1.0, v0=0.0, v1=1.0):
        """pontos (mundo) ao longo de v fixo (varrendo u) ou de u fixo (varrendo v)"""
        if v is not None:
            return [self.mundo(u0 + (u1 - u0) * i / n, v, off) for i in range(n + (0 if self.ciclo and u0 == 0 and u1 == 1 else 1))]
        return [self.mundo(u, v0 + (v1 - v0) * i / n, off) for i in range(n + 1)]


def cordao(nome, pts, r, m, ciclico=False, res=3, raios=None):
    """friso/rolo ao longo de pontos já no mundo (curva com espessura redonda)"""
    cu = bpy.data.curves.new(nome, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = r
    cu.bevel_resolution = res
    cu.use_fill_caps = True
    sp = cu.splines.new("POLY")
    sp.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        sp.points[i].co = (p[0], p[1], p[2], 1)
        if raios:
            sp.points[i].radius = raios[i]
    sp.use_cyclic_u = ciclico
    sp.use_smooth = True
    o = bpy.data.objects.new(nome, cu)
    bpy.context.collection.objects.link(o)
    cu.materials.append(m)
    return o


def rebites(sup, uvs, r, m, off=0.0):
    for u, v in uvs:
        p = sup.mundo(u, v, off)
        n = (sup.m.to_3x3() @ sup.normal(u, v)).normalized()
        esfera("rebite", p, (r, r, r * 0.6), m, seg=10, aneis=6, eixo=n, mundo=True)


# ------------------------------------------------------------------ primitivas (no quadro atual)
def _bm_obj(nome, bm, m, suave=True, local=None, mundo=False):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    if not mundo:
        me.transform(M() @ (local or Matrix.Identity(4)))
    elif local is not None:
        me.transform(local)
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    for p in me.polygons:
        p.use_smooth = suave
    return _vincular(o, m)


def esfera(nome, pos, raios, m, seg=20, aneis=12, rot=(0, 0, 0), eixo=None, mundo=False):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=aneis, radius=1.0)
    if eixo is not None:
        q = Vector((0, 0, 1)).rotation_difference(Vector(eixo)).to_matrix().to_4x4()
        L = Matrix.Translation(Vector(pos)) @ q @ Matrix.Diagonal((*raios, 1))
    else:
        L = trs(pos, rot) @ Matrix.Diagonal((*raios, 1))
    return _bm_obj(nome, bm, m, True, L, mundo)


def cilindro(nome, pos, r1, alt, m, r2=None, lados=24, rot=(0, 0, 0), bevel=0.0, tampa=True, suave=True):
    """cilindro/cone centrado em pos, eixo Z local antes de girar"""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=tampa, cap_tris=False, segments=lados, radius1=r1,
                          radius2=r1 if r2 is None else r2, depth=alt)
    o = _bm_obj(nome, bm, m, suave, trs(pos, rot))
    if bevel:
        _mods(o, bevel=bevel)
        o.modifiers[-1].limit_method = "ANGLE"
    if suave:
        _auto_suave(o)
    return o


def _auto_suave(o, ang=40):
    # bordas vivas ficam marcadas (sombreamento suave só nas curvas)
    try:
        o.data.set_sharp_from_angle(angle=math.radians(ang))
    except Exception:
        pass


def caixa(nome, pos, tam, m, bevel=0.004, rot=(0, 0, 0), seg=2):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * tam[0], v.co.y * tam[1], v.co.z * tam[2]))
    o = _bm_obj(nome, bm, m, True, trs(pos, rot))
    if bevel:
        b = o.modifiers.new("chanfro", "BEVEL")
        b.width = bevel
        b.segments = seg
        b.limit_method = "NONE"
        b.harden_normals = False
    _auto_suave(o, 50)
    return o


def toro(nome, pos, R, r, m, rot=(0, 0, 0), seg=32, seg2=8, esc=(1, 1, 1)):
    vs, fs = [], []
    for i in range(seg):
        a = i / seg * math.tau
        for j in range(seg2):
            b = j / seg2 * math.tau
            vs.append(Vector(((R + r * math.cos(b)) * math.cos(a) * esc[0], (R + r * math.cos(b)) * math.sin(a) * esc[1],
                              r * math.sin(b) * esc[2])))
    for i in range(seg):
        for j in range(seg2):
            a = i * seg2 + j
            b = ((i + 1) % seg) * seg2 + j
            c = ((i + 1) % seg) * seg2 + (j + 1) % seg2
            d = i * seg2 + (j + 1) % seg2
            fs.append((a, b, c, d))
    L = M() @ trs(pos, rot)
    return _novo(nome, [L @ v for v in vs], fs, m)


def loft(nome, aneis, m, n=24, tampa=(True, True), subdiv=0, perfil=None, ciclo=True):
    """sólido por anéis: aneis = [(z, rx, ry, cx, cy), ...]; perfil(a) -> fator do raio no ângulo a"""
    def f(u, v):
        k = v * (len(aneis) - 1)
        j = min(int(k), len(aneis) - 2)
        t = k - j
        A, B = aneis[j], aneis[j + 1]
        z, rx, ry, cx, cy = ((list(A) + [0, 0])[i] * (1 - t) + (list(B) + [0, 0])[i] * t for i in range(5))
        a = u * math.tau
        s = perfil(a) if perfil else 1.0
        return (cx + math.cos(a) * rx * s, cy + math.sin(a) * ry * s, z)
    s = Sup(f, ciclo_u=True, fora=None)
    nv = (len(aneis) - 1)
    return s.malha(nome, n, nv, m, subdiv=subdiv, tampa=tampa), s


def tubo(nome, pontos, m, n=14, pontas=(True, True), achatar=1.0, subdiv=0):
    """tubo liso por um caminho (pontos locais): [((x, y, z), raio), ...]"""
    P = [M() @ Vector(p) for p, _ in pontos]
    R = [r for _, r in pontos]
    tans = [(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized() for i in range(len(P))]
    ref = Vector((0, 0, 1)) if abs(tans[0].z) < 0.9 else Vector((0, 1, 0))
    an = []
    u = None
    for p, r, t in zip(P, R, tans):
        rr = u if u is not None else ref
        uu = rr - t * rr.dot(t)
        if uu.length < 1e-5:
            uu = Vector((1, 0, 0)) - t * t.x
        uu.normalize()
        u = uu
        an.append((p, r, uu, t.cross(uu), t))
    lista = []
    if pontas[0]:
        p, r, uu, vv, t = an[0]
        for k in (3, 2, 1):
            a = k / 4 * math.pi / 2
            lista.append((p - t * math.sin(a) * r, r * math.cos(a), uu, vv))
    lista += [(p, r, uu, vv) for p, r, uu, vv, _ in an]
    if pontas[1]:
        p, r, uu, vv, t = an[-1]
        for k in (1, 2, 3):
            a = k / 4 * math.pi / 2
            lista.append((p + t * math.sin(a) * r, r * math.cos(a), uu, vv))
    vs, fs = [], []
    for c, r, uu, vv in lista:
        for i in range(n):
            a = i / n * math.tau
            vs.append(c + uu * math.cos(a) * r + vv * math.sin(a) * r * achatar)
    k = len(lista)
    for j in range(k - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            fs.append((a, b, b + n, a + n))
    for idx in (0, k - 1):
        c = sum(vs[idx * n:(idx + 1) * n], Vector()) / n
        vs.append(c)
        ci = len(vs) - 1
        for i in range(n):
            fs.append((ci, idx * n + i, idx * n + (i + 1) % n))
    o = _novo(nome, vs, fs, m)
    return _mods(o, subdiv=subdiv)


def secoes(nome, caminho, m, n=20, subdiv=1, tampa=(True, True), forma=None):
    """sólido ao longo de um caminho com seção elíptica variável (bichos, lâminas):
    caminho = [((x, y, z), larg, alt, (cx, cz)?), ...]; a largura é medida no eixo 'lado' (perpendicular
    ao caminho e ao Z do mundo) e a altura no eixo 'cima'. forma(a, i) -> fator de raio."""
    P = [Vector(c[0]) for c in caminho]
    vs, fs = [], []
    for i, c in enumerate(caminho):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        lado = t.cross(Vector((0, 0, 1)))
        if lado.length < 1e-4:
            lado = Vector((1, 0, 0))
        lado.normalize()
        cima = lado.cross(t).normalized()
        w, h = c[1], c[2]
        off = c[3] if len(c) > 3 else (0, 0)
        for k in range(n):
            a = k / n * math.tau
            s = forma(a, i) if forma else 1.0
            p = P[i] + lado * (math.cos(a) * w * s + off[0]) + cima * (math.sin(a) * h * s + off[1])
            vs.append(M() @ p)
    k = len(caminho)
    for j in range(k - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            fs.append((a, b, b + n, a + n))
    for idx, fz in ((0, tampa[0]), (k - 1, tampa[1])):
        if fz:
            c = sum(vs[idx * n:(idx + 1) * n], Vector()) / n
            vs.append(c)
            ci = len(vs) - 1
            for i in range(n):
                fs.append((ci, idx * n + i, idx * n + (i + 1) % n))
    o = _novo(nome, vs, fs, m)
    return _mods(o, subdiv=subdiv)


def chapa(nome, contorno, esp, m, bevel=0.0, eixo_y=True):
    """placa chata a partir de um contorno 2D [(x, z)] no plano XZ (espessura em Y), no quadro atual"""
    n = len(contorno)
    vs = [Vector((x, -esp / 2, z)) for x, z in contorno] + [Vector((x, esp / 2, z)) for x, z in contorno]
    fs = [tuple(range(n))[::-1], tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        fs.append((i, j, j + n, i + n))
    o = _novo(nome, [M() @ v for v in vs], fs, m, suave=False)
    if bevel:
        _mods(o, bevel=bevel)
    return o


# ------------------------------------------------------------------ cena: luz, céu, câmera, render
def _luz(nome, tipo, pos, alvo, energia, cor, tam=2.0):
    d = bpy.data.lights.new(nome, tipo)
    d.energy = energia
    d.color = cor
    if tipo == "AREA":
        d.size = tam
    o = bpy.data.objects.new(nome, d)
    bpy.context.collection.objects.link(o)
    o.location = pos
    o.rotation_euler = (Vector(alvo) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    return o


def ceu(forca=1.0):
    """céu em degradê (reflexo dos metais): chão marrom escuro, horizonte dourado, alto azul-claro"""
    cena = bpy.context.scene
    w = bpy.data.worlds.new("ceu")
    cena.world = w
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes["Background"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    rp = nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(tc.outputs["Generated"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["Z"], rp.inputs["Fac"])
    # Generated no mundo vai de -1 a 1 em Z? usamos a direção normalizada: Z em [-1, 1] -> fac clamp
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = -1.0
    mr.inputs["From Max"].default_value = 1.0
    nt.links.new(sep.outputs["Z"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], rp.inputs["Fac"])
    els = rp.color_ramp.elements
    els[0].position = 0.0
    els[0].color = (0.10, 0.08, 0.065, 1)
    els[1].position = 1.0
    els[1].color = (0.35, 0.5, 0.75, 1)
    e = els.new(0.47)
    e.color = (0.25, 0.18, 0.12, 1)
    e = els.new(0.52)
    e.color = (1.0, 0.72, 0.42, 1)
    e = els.new(0.62)
    e.color = (0.75, 0.72, 0.68, 1)
    nt.links.new(rp.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = forca


def estudio(res_x, res_y, amostras, escala_luz=1.0, alvo=(0, 0, 1.0)):
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = amostras
    cena.cycles.use_denoising = True
    try:
        cena.cycles.denoiser = "OPENIMAGEDENOISE"
    except Exception:
        pass
    cena.cycles.max_bounces = 6
    cena.cycles.glossy_bounces = 3
    cena.cycles.transparent_max_bounces = 4
    cena.render.resolution_x, cena.render.resolution_y = res_x, res_y
    cena.render.resolution_percentage = 100
    cena.render.film_transparent = True
    cena.render.threads_mode = "AUTO"
    cena.view_settings.view_transform = "AgX"
    try:
        cena.view_settings.look = "AgX - Punchy"
    except Exception:
        try:
            cena.view_settings.look = "Punchy"
        except Exception:
            pass
    ceu(0.9)
    a = Vector(alvo)
    k = escala_luz
    # chave quente (frente-esquerda, alta), preenchimento frio fraco, dois contraluzes (contorno)
    _luz("chave", "AREA", a + Vector((1.2, -4.2, 3.4)) * k, a, 950 * k * k, (1.0, 0.82, 0.6), 2.5 * k)
    _luz("preench", "AREA", a + Vector((-3.4, -3.0, 0.8)) * k, a, 260 * k * k, (0.7, 0.8, 1.0), 3.0 * k)
    _luz("contra_frio", "AREA", a + Vector((3.2, 3.0, 2.2)) * k, a, 750 * k * k, (0.65, 0.8, 1.0), 1.6 * k)
    _luz("contra_quente", "AREA", a + Vector((-3.4, 2.6, 2.6)) * k, a, 650 * k * k, (1.0, 0.78, 0.45), 1.6 * k)
    _luz("topo", "AREA", a + Vector((0.0, -0.5, 4.0)) * k, a, 250 * k * k, (1.0, 0.95, 0.85), 3.0 * k)


def camera_orto(alvo, escala, yaw=0.0, pitch=6.0, dist=20.0, desloc=(0.0, 0.0)):
    """câmera ortográfica olhando o alvo; desloc = (dx, dy) em metros no plano da imagem"""
    cena = bpy.context.scene
    a, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(a) * math.cos(p), -math.cos(a) * math.cos(p), math.sin(p)))
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = escala
    cd.clip_start = 0.1
    cd.clip_end = 100
    cam = bpy.data.objects.new("cam", cd)
    bpy.context.collection.objects.link(cam)
    q = (-d).to_track_quat("-Z", "Y")
    direita = q @ Vector((1, 0, 0))
    cima = q @ Vector((0, 1, 0))
    centro = Vector(alvo) - direita * desloc[0] - cima * desloc[1]
    cam.location = centro + d * dist
    cam.rotation_euler = q.to_euler()
    cena.camera = cam
    return cam


def render(arq):
    cena = bpy.context.scene
    cena.render.filepath = arq
    cena.render.image_settings.file_format = "PNG"
    cena.render.image_settings.color_mode = "RGBA"
    bpy.ops.render.render(write_still=True)
    return arq


def render_mascara(arq, eh_armadura):
    """segunda passada com a mesma câmera: armadura branca, o resto recorta (holdout)"""
    cena = bpy.context.scene
    branco = bpy.data.materials.new("_mask_branco")
    branco.use_nodes = True
    nt = branco.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.0
    em.inputs["Color"].default_value = (1, 1, 1, 1)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(em.outputs[0], out.inputs["Surface"])
    corte = bpy.data.materials.new("_mask_corte")
    corte.use_nodes = True
    nt = corte.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    ho = nt.nodes.new("ShaderNodeHoldout")
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(ho.outputs[0], out.inputs["Surface"])
    guard = {}
    for o in cena.objects:
        if o.type not in ("MESH", "CURVE"):
            continue
        mats = o.data.materials
        guard[o.name] = [mm for mm in mats]
        for i, mm in enumerate(mats):
            mats[i] = branco if (mm is not None and eh_armadura(mm.name)) else corte
    am, den, vt, lk = cena.cycles.samples, cena.cycles.use_denoising, cena.view_settings.view_transform, cena.view_settings.look
    cena.cycles.samples = 12
    cena.cycles.use_denoising = False
    cena.view_settings.view_transform = "Standard"
    cena.view_settings.look = "None"
    render(arq)
    cena.cycles.samples, cena.cycles.use_denoising = am, den
    cena.view_settings.view_transform = vt
    try:
        cena.view_settings.look = lk
    except Exception:
        pass
    for o in cena.objects:
        if o.name in guard:
            for i, mm in enumerate(guard[o.name]):
                o.data.materials[i] = mm
    # vira branco puro com o alfa da passada
    from PIL import Image
    im = Image.open(arq).convert("RGBA")
    a = im.getchannel("A")
    br = Image.new("RGBA", im.size, (255, 255, 255, 0))
    br.putalpha(a)
    br.save(arq)
    return arq


def contorno(arq, cor=(28, 18, 12), raio=2, forca=0.85):
    """contorno escuro e macio em volta da silhueta (lê melhor sobre fundo claro)"""
    from PIL import Image, ImageFilter
    im = Image.open(arq).convert("RGBA")
    a = im.getchannel("A")
    borda = a.filter(ImageFilter.MaxFilter(raio * 2 + 1)).filter(ImageFilter.GaussianBlur(raio * 0.5))
    borda = borda.point(lambda x: int(x * forca))
    fundo = Image.new("RGBA", im.size, cor + (0,))
    fundo.putalpha(borda)
    fundo.alpha_composite(im)
    fundo.save(arq)


def reduzir(arq, tam):
    from PIL import Image
    im = Image.open(arq).convert("RGBA")
    if im.size != tuple(tam):
        im = im.resize(tuple(tam), Image.LANCZOS)
    im.save(arq)


def args():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    return a


def enquadrar(cam, ocupa=0.8):
    """ajusta a câmera ortográfica para o conjunto de peças ocupar `ocupa` da imagem (centrado)"""
    dg = bpy.context.evaluated_depsgraph_get()
    inv = cam.matrix_world.inverted()
    xs, ys = [], []
    for o in bpy.context.scene.objects:
        if o.type not in ("MESH", "CURVE") or o.hide_render:
            continue
        oe = o.evaluated_get(dg)
        me = oe.to_mesh()
        mw = oe.matrix_world
        for v in me.vertices:
            p = inv @ (mw @ v.co)
            xs.append(p.x)
            ys.append(p.y)
        oe.to_mesh_clear()
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    w, h = max(xs) - min(xs), max(ys) - min(ys)
    cena = bpy.context.scene
    asp = cena.render.resolution_x / cena.render.resolution_y
    cam.data.ortho_scale = max(w / min(1, asp) if asp < 1 else w, h * asp if asp > 1 else h) / ocupa
    R = cam.matrix_world.to_3x3()
    cam.location = cam.location + R @ Vector((cx, cy, 0))
    return w, h


def nitidez(arq, raio=1.2, pct=60):
    from PIL import Image, ImageFilter
    im = Image.open(arq).convert("RGBA")
    a = im.getchannel("A")
    rgb = im.convert("RGB").filter(ImageFilter.UnsharpMask(radius=raio, percent=pct, threshold=2))
    rgb.putalpha(a)
    rgb.save(arq)


def caixa_cena():
    """caixa (min, max) de tudo que renderiza, com modificadores aplicados"""
    dg = bpy.context.evaluated_depsgraph_get()
    lo = Vector((1e9, 1e9, 1e9))
    hi = -lo
    for o in bpy.context.scene.objects:
        if o.type not in ("MESH", "CURVE") or o.hide_render:
            continue
        oe = o.evaluated_get(dg)
        me = oe.to_mesh()
        for v in me.vertices:
            p = oe.matrix_world @ v.co
            lo = Vector(map(min, lo, p))
            hi = Vector(map(max, hi, p))
        oe.to_mesh_clear()
    return lo, hi


def encaixar(arq, tam, ocupa=0.86, base=None):
    """recorta pelo alfa e centraliza a figura numa tela tam×tam ocupando `ocupa` do lado maior
    (base: se dado, a figura fica apoiada nessa fração da altura em vez de centrada)"""
    from PIL import Image
    im = Image.open(arq).convert("RGBA")
    bb = im.getchannel("A").point(lambda a: 255 if a > 6 else 0).getbbox()
    if not bb:
        return
    fig = im.crop(bb)
    k = ocupa * tam / max(fig.width, fig.height)
    fig = fig.resize((max(1, round(fig.width * k)), max(1, round(fig.height * k))), Image.LANCZOS)
    tela = Image.new("RGBA", (tam, tam), (0, 0, 0, 0))
    x = (tam - fig.width) // 2
    y = (tam - fig.height) // 2 if base is None else int(tam * base) - fig.height
    tela.alpha_composite(fig, (x, y))
    tela.save(arq)
