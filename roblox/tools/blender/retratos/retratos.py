# 7x Kingdom — retratos dos comandantes renderizados no Blender (busto, fundo transparente, PNG 256×256)
# e prévias das estatuetas inteiras para a folha de contato.
# Uso (dentro de tools/blender/retratos):
#   python retratos.py <pasta_saida> [id ...] [--estatuas] [--folha arquivo.png]
#     - grava <pasta_saida>/<id>.png (retrato 256×256, luz de estúdio quente e contorno suave)
#     - --estatuas: grava também <pasta_saida>/estatua_<id>.png (corpo inteiro, 3/4 de frente)
#     - --folha: monta uma folha de contato com estátuas e retratos (ex.: ../../../docs/comandantes_novos.png)
#   Os retratos prontos ficam em retratos/png (refaça com: python retratos.py png).
#   Envie ao Roblox:  python3 tools/enviar_modelos.py --usuario SEU_ID --retratos tools/blender/retratos/png
#   (grava retrato_<id> em src/shared/ImageIds.luau; o jogo passa a usar a imagem no lugar do desenho por código)
import math
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, ".."))
sys.path.insert(0, os.path.join(AQUI, "..", "herois"))

import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

from base import limpar  # noqa: E402
from _boneco import ZC, Boneco  # noqa: E402
from _dados import era_cores, herois, raridade_cores  # noqa: E402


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


def _estudio(res_x, res_y, amostras):
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = amostras
    cena.cycles.use_denoising = True
    cena.render.resolution_x, cena.render.resolution_y = res_x, res_y
    cena.render.film_transparent = True
    cena.view_settings.view_transform = "Standard"
    cena.view_settings.look = "None"
    mundo = bpy.data.worlds.new("estudio")
    cena.world = mundo
    mundo.use_nodes = True
    bg = mundo.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.55, 0.5, 0.45, 1)
    bg.inputs["Strength"].default_value = 0.55
    # luz principal quente, preenchimento frio e contraluz para destacar o contorno
    _luz("principal", "AREA", (-4.5, -6.5, 8.5), (0, 0, 4.6), 1500, (1.0, 0.86, 0.68), 4.0)
    _luz("preench", "AREA", (6.0, -5.0, 5.0), (0, 0, 4.4), 520, (0.75, 0.85, 1.0), 5.0)
    _luz("contra", "AREA", (2.5, 6.0, 8.0), (0, 0, 5.0), 1300, (1.0, 0.92, 0.78), 3.0)


def _camera(alvo, dist, yaw, pitch, escala):
    cena = bpy.context.scene
    a, p = math.radians(yaw), math.radians(pitch)
    pos = Vector(alvo) + Vector((math.sin(a) * math.cos(p), -math.cos(a) * math.cos(p), math.sin(p))) * dist
    cam_d = bpy.data.cameras.new("cam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = escala
    cam = bpy.data.objects.new("cam", cam_d)
    bpy.context.collection.objects.link(cam)
    cam.location = pos
    cam.rotation_euler = (Vector(alvo) - pos).to_track_quat("-Z", "Y").to_euler()
    cena.camera = cam


def _contorno(arq, final, cor=(38, 24, 14), raio=3):
    """Contorno suave (escuro e desfocado) em volta da silhueta, e reduz para o tamanho final."""
    from PIL import Image, ImageFilter
    im = Image.open(arq).convert("RGBA")
    a = im.getchannel("A")
    borda = a.filter(ImageFilter.MaxFilter(raio * 2 + 1)).filter(ImageFilter.GaussianBlur(raio * 0.6))
    fundo = Image.new("RGBA", im.size, cor + (0,))
    fundo.putalpha(borda)
    fundo.alpha_composite(im)
    if final:
        fundo = fundo.resize((final, final), Image.LANCZOS)
    fundo.save(arq)


def retrato(h, saida, tam=256):
    limpar()
    Boneco(h).montar(pedestal=False)
    _estudio(tam * 2, tam * 2, 48)
    _camera((0, 0, ZC + 0.42), 20, 18, 8, 2.75)
    arq = os.path.join(saida, h["id"] + ".png")
    bpy.context.scene.render.filepath = arq
    bpy.ops.render.render(write_still=True)
    _contorno(arq, tam, raio=5)
    return arq


def estatua(h, saida):
    limpar()
    Boneco(h).montar()
    _estudio(440, 620, 40)
    _camera((0, 0, 3.35), 30, 24, 10, 7.6)
    arq = os.path.join(saida, "estatua_" + h["id"] + ".png")
    bpy.context.scene.render.filepath = arq
    bpy.ops.render.render(write_still=True)
    _contorno(arq, None, raio=3)
    return arq


def folha(saida, lista, arq):
    """Folha de contato: estátua em cima, retrato no medalhão embaixo, nome e moldura na cor da raridade."""
    from PIL import Image, ImageDraw, ImageFont
    eras, rars = era_cores(), raridade_cores()
    cols = 7
    w, hh = 260, 540
    linhas = (len(lista) + cols - 1) // cols
    img = Image.new("RGB", (cols * w + 20, linhas * hh + 90), "#1b1f29")
    d = ImageDraw.Draw(img)
    fonte = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    ft = ImageFont.truetype(fonte, 34)
    fn = ImageFont.truetype(fonte, 17)
    d.text((24, 22), "Comandantes — estatuetas e retratos (Blender)", fill="#ffd77a", font=ft)

    def hexrgb(c):
        return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))
    for i, h in enumerate(lista):
        x, y = 10 + (i % cols) * w, 80 + (i // cols) * hh
        era = hexrgb(eras.get(h["era"], "#56603e"))
        rar = hexrgb(rars.get(h["rarity"], "#9aa7b0"))
        # fundo em degradê da cor da era
        for k in range(hh - 12):
            f = k / (hh - 12)
            c = tuple(int(era[j] * (1.15 - f * 0.75)) for j in range(3))
            d.line((x + 6, y + 6 + k, x + w - 6, y + 6 + k), fill=tuple(min(255, v) for v in c))
        d.rounded_rectangle((x + 4, y + 4, x + w - 4, y + hh - 6), 14, outline=rar, width=4)
        est = os.path.join(saida, "estatua_" + h["id"] + ".png")
        if os.path.exists(est):
            im = Image.open(est).convert("RGBA")
            k = 360 / im.height
            im = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS)
            img.paste(im, (x + (w - im.width) // 2, y + 8), im)
        ret = os.path.join(saida, h["id"] + ".png")
        if os.path.exists(ret):
            r = Image.open(ret).convert("RGBA").resize((118, 118), Image.LANCZOS)
            cx, cy = x + w // 2, y + 432
            d.ellipse((cx - 64, cy - 64, cx + 64, cy + 64), fill=tuple(int(v * 0.6) for v in era), outline="#e8bd4a", width=4)
            img.paste(r, (cx - 59, cy - 62), r)
        nome = h["name"] if len(h["name"]) <= 22 else h["name"].split(" ")[-1]
        tw = d.textlength(nome, font=fn)
        d.text((x + (w - tw) / 2, y + hh - 38), nome, fill="#ffffff", font=fn)
    img.save(arq)
    print("folha:", arq)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    fazer_est = "--estatuas" in args
    arq_folha = None
    if "--folha" in args:
        i = args.index("--folha")
        arq_folha = args[i + 1]
        del args[i:i + 2]
    args = [a for a in args if not a.startswith("--")]
    saida = os.path.abspath(args[0] if args else "saida")
    os.makedirs(saida, exist_ok=True)
    todos = herois()
    ids = args[1:]
    lista = [h for h in todos if not ids or h["id"] in ids]
    for h in lista:
        print("retrato", retrato(h, saida))
        if fazer_est:
            print("estatua", estatua(h, saida))
    if arq_folha:
        folha(saida, lista, arq_folha)


if __name__ == "__main__":
    main()
