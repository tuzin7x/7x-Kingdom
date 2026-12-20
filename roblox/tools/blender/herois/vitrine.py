# 7x Kingdom — "vitrine" de um comandante: renderiza a estatueta de frente, na altura do peito, com luz de estúdio
# (luz principal quente, contraluz e céu), como a tela de um comandante nos jogos do gênero. Serve para conferir o
# visual antes de enviar os modelos ao Roblox.
# Uso:  python herois/vitrine.py <pasta> <id> [<id> ...]   (grava vitrine_<id>.png para cada um)
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

from base import limpar, mat  # noqa: E402
from _boneco import Boneco  # noqa: E402
from _dados import herois  # noqa: E402
from _heroico import heroico  # noqa: E402


def main():
    pasta, ids = sys.argv[1], sys.argv[2:]
    por_id = {h["id"]: h for h in herois()}
    for hid in ids:
        um(por_id[hid], os.path.join(pasta, "vitrine_" + hid + ".png"))


def um(h, saida):
    limpar()
    ids = [h["id"]]
    passo = 4.6
    b = Boneco(h)
    b.montar()
    heroico((mat("capa", "#8e1d24", 0.55), b.m_ouro) if h["rarity"] >= 2 and not b.terno and not b.arabe else None)
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = 64
    cena.cycles.use_denoising = True
    cena.render.resolution_x = 700 + 520 * (len(ids) - 1)
    cena.render.resolution_y = 900
    cena.view_settings.view_transform = "AgX"
    cena.view_settings.look = "AgX - Punchy"
    mundo = bpy.data.worlds.new("ceu")
    cena.world = mundo
    mundo.use_nodes = True
    nt = mundo.node_tree
    bg = nt.nodes["Background"]
    grad = nt.nodes.new("ShaderNodeTexGradient")
    coord = nt.nodes.new("ShaderNodeTexCoord")
    mapn = nt.nodes.new("ShaderNodeMapping")
    mapn.inputs["Rotation"].default_value = (0, math.radians(-90), 0)
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (0.95, 0.78, 0.55, 1)
    ramp.color_ramp.elements[1].color = (0.25, 0.5, 0.95, 1)
    nt.links.new(coord.outputs["Generated"], mapn.inputs["Vector"])
    nt.links.new(mapn.outputs["Vector"], grad.inputs["Vector"])
    nt.links.new(grad.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 0.9
    # chão de pedra clara
    bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, 0))
    bpy.context.object.data.materials.append(mat("_chao", "#d9cdb8", 0.8))
    # luzes: principal quente, contraluz azulada e preenchimento
    for rot, energia, cor in (((50, 0, -35), 4.5, (1.0, 0.93, 0.82)), ((60, 0, 160), 3.0, (0.75, 0.85, 1.0))):
        bpy.ops.object.light_add(type="SUN", rotation=tuple(math.radians(a) for a in rot))
        lz = bpy.context.object.data
        lz.energy, lz.color, lz.angle = energia, cor, math.radians(6)
    bpy.ops.object.light_add(type="AREA", location=(0, -9, 5))
    a = bpy.context.object
    a.data.energy, a.data.size = 600, 8
    a.rotation_euler = (Vector((0, 0, 3.5)) - a.location).to_track_quat("-Z", "Y").to_euler()
    # câmera na altura do peito, levemente de baixo (herói imponente)
    largura = passo * (len(ids) - 1)
    bpy.ops.object.camera_add(location=(largura * 0.05 + 2.0, -11.0 - largura * 1.05, 4.3))
    cam = bpy.context.object
    alvo = Vector((0, 0, 3.7))
    cam.rotation_euler = (alvo - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 45
    cena.camera = cam
    cena.render.filepath = saida
    bpy.ops.render.render(write_still=True)
    print("ok", saida)


if __name__ == "__main__":
    main()
else:
    MODELOS = {}
