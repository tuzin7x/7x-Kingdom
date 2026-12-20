# 7x Kingdom — formas lisas para os comandantes (estatuetas estilizadas): sólidos por anéis (loft),
# tubos por um caminho (braços, pernas, cordões), calotas (cabelo, capacete) e elipsoides.
# Tudo com sombreamento suave; convenções de base.py (Z para cima, frente em -Y, 1 unidade = 1 stud).
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

from base import aplicar


def _objeto(nome, vs, fs, m, suave=True, subdiv=0):
    me = bpy.data.meshes.new(nome)
    me.from_pydata([tuple(v) for v in vs], [], fs)
    me.validate()
    me.update()
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.data.materials.append(m)
    # normais para fora
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    if subdiv:
        md = o.modifiers.new("liso", "SUBSURF")
        md.levels = subdiv
        md.render_levels = subdiv
    for p in me.polygons:
        p.use_smooth = suave
    return o


def anel_pontos(c, rx, ry, n, rot=0.0, onda=0.0, ondas=0):
    pts = []
    for i in range(n):
        a = i / n * math.tau + rot
        k = 1 + (onda * math.sin(a * ondas) if ondas else 0)
        pts.append(Vector((c[0] + math.cos(a) * rx * k, c[1] + math.sin(a) * ry * k, c[2])))
    return pts


def loft(nome, aneis, m, n=24, tampa=(True, True), subdiv=0, onda=0.0, ondas=0):
    """Sólido de anéis horizontais: aneis = [(z, rx, ry, cx, cy), ...] de baixo para cima.
    tampa: fecha embaixo/em cima com um leque (ponto central)."""
    vs, fs = [], []
    for z, rx, ry, *c in aneis:
        cx, cy = (c + [0, 0])[:2]
        vs += anel_pontos((cx, cy, z), rx, ry, n, onda=onda, ondas=ondas)
    k = len(aneis)
    for j in range(k - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            fs.append((a, b, b + n, a + n))
    if tampa[0]:
        z, rx, ry, *c = aneis[0]
        cx, cy = (c + [0, 0])[:2]
        vs.append(Vector((cx, cy, z)))
        ci = len(vs) - 1
        for i in range(n):
            fs.append((ci, (i + 1) % n, i))
    if tampa[1]:
        z, rx, ry, *c = aneis[-1]
        cx, cy = (c + [0, 0])[:2]
        vs.append(Vector((cx, cy, z)))
        ci = len(vs) - 1
        base = (k - 1) * n
        for i in range(n):
            fs.append((ci, base + i, base + (i + 1) % n))
    return _objeto(nome, vs, fs, m, True, subdiv)


def _quadro(t, ref):
    t = t.normalized()
    u = ref - t * ref.dot(t)
    if u.length < 1e-4:
        u = Vector((1, 0, 0)) - t * t.x
    u.normalize()
    return u, t.cross(u)


def tubo(nome, pontos, m, n=14, pontas=(True, True), achatar=1.0):
    """Tubo liso por um caminho: pontos = [((x, y, z), raio), ...]. Pontas arredondadas (meia esfera).
    achatar < 1 deixa a seção oval (mais fina na direção do segundo eixo)."""
    P = [Vector(p) for p, _ in pontos]
    R = [r for _, r in pontos]
    tans = []
    for i in range(len(P)):
        a = P[max(i - 1, 0)]
        b = P[min(i + 1, len(P) - 1)]
        tans.append((b - a).normalized())
    # referência fixa para os anéis não torcerem
    ref = Vector((0, 0, 1)) if abs(tans[0].z) < 0.9 else Vector((0, 1, 0))
    aneis = []  # (centro, raio, u, v)
    u_prev = None
    for i, (p, r, t) in enumerate(zip(P, R, tans)):
        u, v = _quadro(t, u_prev if u_prev is not None else ref)
        u_prev = u
        aneis.append((p, r, u, v, t))
    # meias esferas nas pontas
    def calota(idx, sentido):
        p, r, u, v, t = aneis[idx]
        out = []
        for k in (1, 2, 3):
            ang = k / 4 * math.pi / 2
            out.append((p + t * sentido * math.sin(ang) * r, r * math.cos(ang), u, v, t))
        return out
    lista = []
    if pontas[0]:
        lista += list(reversed(calota(0, -1)))
    lista += aneis
    if pontas[1]:
        lista += calota(len(aneis) - 1, 1)
    vs, fs = [], []
    for c, r, u, v, _ in lista:
        for i in range(n):
            a = i / n * math.tau
            vs.append(c + u * math.cos(a) * r + v * math.sin(a) * r * achatar)
    k = len(lista)
    for j in range(k - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            fs.append((a, b, b + n, a + n))
    # tampas (pontas fechadas)
    for idx, inv in ((0, True), (k - 1, False)):
        c = lista[idx][0]
        if pontas[0 if idx == 0 else 1]:
            t = lista[idx][4]
            c = c + t * (-1 if idx == 0 else 1) * lista[idx][1] * 0.3
        vs.append(c)
        ci = len(vs) - 1
        base = idx * n
        for i in range(n):
            f = (ci, base + i, base + (i + 1) % n)
            fs.append(tuple(reversed(f)) if inv else f)
    return _objeto(nome, vs, fs, m, True)


def elipsoide(nome, pos, raios, m, seg=20, aneis=12, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=aneis, radius=1, location=(0, 0, 0))
    o = bpy.context.object
    o.name = nome
    me = o.data
    R = Matrix.Rotation(rot[0], 4, "X") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[2], 4, "Z")
    R = Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")
    for v in me.vertices:
        p = Vector((v.co.x * raios[0], v.co.y * raios[1], v.co.z * raios[2]))
        v.co = (R @ p) + Vector(pos)
    aplicar(o, m, 0)
    for p in me.polygons:
        p.use_smooth = True
    return o


def calota(nome, pos, raios, m, planos, seg=24, aneis=16, rot=(0, 0, 0)):
    """Elipsoide recortado: apaga os vértices do lado negativo de cada plano (normal, d) — em coordenadas
    locais da esfera unitária antes de escalar. Ex.: [((0,0,1), 0.1)] guarda só o que tem z > 0.1."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=aneis, radius=1, location=(0, 0, 0))
    o = bpy.context.object
    o.name = nome
    bm = bmesh.new()
    bm.from_mesh(o.data)
    fora = []
    for v in bm.verts:
        for nrm, d in planos:
            if v.co.dot(Vector(nrm)) < d:
                fora.append(v)
                break
    bmesh.ops.delete(bm, geom=fora, context="VERTS")
    # dá espessura (casca) para não ver o avesso
    bm.to_mesh(o.data)
    bm.free()
    R = Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")
    for v in o.data.vertices:
        p = Vector((v.co.x * raios[0], v.co.y * raios[1], v.co.z * raios[2]))
        v.co = (R @ p) + Vector(pos)
    aplicar(o, m, 0)
    sol = o.modifiers.new("casca", "SOLIDIFY")
    sol.thickness = 0.04
    sol.offset = -1
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def caixa_lisa(nome, pos, tam, m, bevel=0.05, rot=(0, 0, 0), seg=2):
    """Caixa com cantos bem arredondados (chanfro de vários segmentos) e sombreamento suave."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos, rotation=rot)
    o = bpy.context.object
    o.name = nome
    o.scale = tam
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(m)
    md = o.modifiers.new("chanfro", "BEVEL")
    md.width = bevel
    md.segments = seg
    md.limit_method = "NONE"
    md.harden_normals = False
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def disco(nome, pos, raio, alt, m, lados=20, rot=(0, 0, 0), bevel=0.02, raio2=None):
    if raio2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=lados, radius=raio, depth=alt, location=pos, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=lados, radius1=raio, radius2=raio2, depth=alt, location=pos, rotation=rot)
    o = bpy.context.object
    o.name = nome
    o.data.materials.append(m)
    if bevel > 0:
        md = o.modifiers.new("chanfro", "BEVEL")
        md.width = bevel
        md.segments = 2
        md.limit_method = "ANGLE"
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def anel(nome, pos, raio, grossura, m, rot=(0, 0, 0), seg=28, seg2=8, escala=(1, 1, 1)):
    bpy.ops.mesh.primitive_torus_add(major_segments=seg, minor_segments=seg2, major_radius=raio,
                                     minor_radius=grossura, location=(0, 0, 0))
    o = bpy.context.object
    o.name = nome
    R = Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")
    for v in o.data.vertices:
        p = Vector((v.co.x * escala[0], v.co.y * escala[1], v.co.z * escala[2]))
        v.co = (R @ p) + Vector(pos)
    o.data.materials.append(m)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def estrela(nome, pos, raio, esp, m, pontas=5, rot=(math.pi / 2, 0, 0), dentro=0.45):
    """Estrela chata (medalha), de frente para -Y por padrão."""
    vs = []
    for i in range(pontas * 2):
        a = i / (pontas * 2) * math.tau + math.pi / 2
        r = raio if i % 2 == 0 else raio * dentro
        vs.append((math.cos(a) * r, math.sin(a) * r, 0))
    n = len(vs)
    vs = [(x, y, -esp / 2) for x, y, _ in vs] + [(x, y, esp / 2) for x, y, _ in vs] + [(0, 0, -esp / 2), (0, 0, esp)]
    fs = []
    for i in range(n):
        j = (i + 1) % n
        fs.append((i, j, j + n, i + n))
        fs.append((2 * n, j, i))
        fs.append((2 * n + 1, i + n, j + n))
    o = _objeto(nome, vs, fs, m, False)
    R = Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")
    for v in o.data.vertices:
        v.co = (R @ v.co) + Vector(pos)
    return o
