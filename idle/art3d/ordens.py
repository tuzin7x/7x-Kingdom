# Ícones 3D das Ordens (habilidades) no estilo das fotos do 7x: luz quente, traço escuro, fundo transparente.
# Uso: python3 idle/art3d/ordens.py pasta_saida
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'roblox', 'tools', 'blender'))
from base import caixa, cilindro, esfera, limpar, mat  # noqa: E402


def granada():
    v = mat('verde', '#4f6a34', 0.5)
    o = mat('ouro', '#c9a24a', 0.35, 0.7)
    e = esfera('g', (0, 0, 1.2), 1.0, v, seg=20, aneis=14)
    e.scale = (0.9, 0.9, 1.15)
    for k in range(4):
        z = 0.6 + k * 0.42
        rr = 0.9 * math.sqrt(max(0.05, 1 - ((z - 1.2) / 1.15) ** 2)) + 0.03
        cilindro('gom', (0, 0, z), rr, 0.07, mat('sulco', '#3a4a26', 0.6), lados=20)
    cilindro('t', (0, 0, 2.45), 0.32, 0.4, o, lados=14)
    caixa('al', (0.45, -0.1, 2.0), (0.22, 0.25, 1.2), o, bevel=0.05, rot=(0, -0.25, 0))
    a = cilindro('an', (-0.55, 0, 2.55), 0.28, 0.06, o, lados=16, rot=(math.pi / 2, 0, 0))


def kit():
    b = mat('branco', '#f2efe8', 0.5)
    r = mat('verm', '#d23a3a', 0.45)
    caixa('k', (0, 0, 0.9), (2.4, 1.3, 1.6), b, bevel=0.15)
    caixa('al', (0, 0, 1.95), (1.0, 0.3, 0.3), mat('alça', '#5a4a3a', 0.6), bevel=0.08)
    caixa('c1', (0, -0.66, 0.9), (0.38, 0.05, 1.1), r, bevel=0.02)
    caixa('c2', (0, -0.68, 0.9), (1.1, 0.04, 0.38), r, bevel=0.0)


def rajada():
    lat = mat('latao', '#d8a83a', 0.3, 0.8)
    cob = mat('cobre', '#b8693a', 0.35, 0.7)
    for i, x in enumerate((-0.9, 0, 0.9)):
        cilindro('cs', (x, 0, 0.8), 0.32, 1.6, lat, lados=16)
        cilindro('pj', (x, 0, 1.95), 0.3, 0.7, cob, lados=16, raio2=0.08)


def avancar():
    m = mat('mastro', '#7a5232', 0.7)
    cilindro('m', (-0.9, 0, 1.6), 0.09, 3.2, m, lados=10)
    esfera('p', (-0.9, 0, 3.25), 0.16, mat('ouro', '#e0b84a', 0.3, 0.7), seg=12, aneis=8)
    pano = mat('pano', '#d23a3a', 0.7)
    caixa('b', (0.05, 0, 2.55), (1.9, 0.1, 1.25), pano, bevel=0.04, rot=(0, 0, -0.18))
    caixa('es', (0.05, -0.2, 2.55), (0.5, 0.05, 0.5), mat('estrela', '#ffe070', 0.4), bevel=0.04, rot=(0, math.pi / 4, -0.18))


def trincheira():
    s = mat('saco', '#cdb88a', 0.85)
    for lv in range(3):
        n = 3 - lv
        for k in range(n):
            x = (k - (n - 1) / 2) * 1.0
            caixa('sa', (x, 0, 0.3 + lv * 0.52), (0.95, 0.9, 0.5), s, bevel=0.18)
    caixa('ca', (0, -0.1, 2.0), (0.9, 0.9, 0.12), mat('capacete', '#4f6a34', 0.6), bevel=0.05)
    esfera('cap', (0, -0.1, 2.0), 0.5, mat('capacete', '#4f6a34', 0.6), seg=14, aneis=8, meia=True)


def aviao():
    c = mat('fusel', '#6a7a54', 0.55)
    w = mat('asa', '#7d8d62', 0.55)
    f = cilindro('fu', (0, 0, 1.4), 0.38, 3.2, c, lados=14, rot=(0, math.pi / 2, 0), raio2=0.22)
    caixa('as', (0.2, 0, 1.45), (0.9, 3.6, 0.12), w, bevel=0.05)
    caixa('ca', (-1.35, 0, 1.6), (0.5, 1.3, 0.08), w, bevel=0.03)
    caixa('lm', (-1.4, 0, 1.95), (0.45, 0.08, 0.7), w, bevel=0.03)
    cilindro('he', (1.7, 0, 1.4), 0.12, 0.2, mat('ferro', '#3a3a40', 0.4, 0.6), lados=10, rot=(0, math.pi / 2, 0))
    caixa('hl', (1.8, 0, 1.4), (0.05, 1.3, 0.14), mat('ferro', '#3a3a40', 0.4, 0.6), bevel=0.02)
    esfera('cb', (0.5, 0, 1.75), 0.3, mat('vidro', '#9ad0ff', 0.1), seg=12, aneis=8)


ICONES = {'spin': rajada, 'acorn': granada, 'heal': kit, 'fury': avancar, 'shell': trincheira, 'stars': aviao}


def foto(arq):
    cena = bpy.context.scene
    cena.render.engine = 'CYCLES'
    cena.cycles.device = 'CPU'
    cena.cycles.samples = 24
    cena.cycles.use_denoising = True
    cena.render.resolution_x = cena.render.resolution_y = 256
    cena.render.film_transparent = True
    cena.view_settings.view_transform = 'Standard'
    cena.view_settings.exposure = 0.2
    mundo = bpy.data.worlds.new('e')
    cena.world = mundo
    mundo.use_nodes = True
    mundo.node_tree.nodes['Background'].inputs['Color'].default_value = (0.8, 0.82, 0.95, 1)
    mundo.node_tree.nodes['Background'].inputs['Strength'].default_value = 0.6
    for nome, pos, en, cor in (('k', (-4, -5, 6), 900, (1, 0.92, 0.8)), ('r', (5, 3, 4), 500, (0.7, 0.8, 1))):
        d = bpy.data.lights.new(nome, 'AREA')
        d.energy, d.color, d.size = en, cor, 4
        o = bpy.data.objects.new(nome, d)
        o.location = pos
        o.rotation_euler = (Vector((0, 0, 1.2)) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
        cena.collection.objects.link(o)
    cena.render.use_freestyle = True
    cena.render.line_thickness_mode = 'ABSOLUTE'
    cena.render.line_thickness = 2.0
    vl = cena.view_layers[0]
    ls = vl.freestyle_settings.linesets[0] if vl.freestyle_settings.linesets else vl.freestyle_settings.linesets.new('c')
    ls.select_silhouette, ls.select_border, ls.select_crease = True, True, False
    if ls.linestyle is None:
        ls.linestyle = bpy.data.linestyles.new('t')
    ls.linestyle.color = (0.08, 0.05, 0.03)
    ls.linestyle.thickness = 2.0
    malhas = [o for o in cena.objects if o.type == 'MESH']
    pts = [o.matrix_world @ Vector(c) for o in malhas for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    centro = (lo + hi) / 2
    cam_d = bpy.data.cameras.new('cam')
    cam_d.type = 'ORTHO'
    cam_d.ortho_scale = (hi - lo).length * 0.92
    cam = bpy.data.objects.new('cam', cam_d)
    cena.collection.objects.link(cam)
    cena.camera = cam
    dirc = Vector(VISTA.get(nome_atual[0], (0.6, -1.0, 0.55))).normalized()
    cam.location = centro + dirc * 30
    cam.rotation_euler = (centro - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cena.render.filepath = arq
    bpy.ops.render.render(write_still=True)


VISTA = {'stars': (0.5, -0.8, 1.1)}
nome_atual = ['']
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
for k, fn in ICONES.items():
    limpar()
    nome_atual[0] = k
    fn()
    foto(os.path.join(out, f'skill_{k}.png'))
    print('ok', k)
