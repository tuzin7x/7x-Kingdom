# 7x Kingdom — monta a arte final da interface em tools/arte/png (o que vai para o Roblox com
# tools/enviar_modelos.py --arte):
#   - pele da interface (pele.py): ui_botao_*, ui_painel, ui_carta, ui_casa*, ui_fita
#   - ícones 3D (../blender/icones/icones.py): icone_*
#   - fotos de estúdio dos modelos (../blender/cartas/render.py → cartas/fotos): carta_<tipo><nível> (tropas),
#     heroi_<id> (corpo inteiro), predio_<tipo> (nível 5), mapa_*, veiculo_*
#   - bustos dos comandantes → ../blender/retratos/png/<id>.png (enviados com --retratos, viram retrato_<id>)
# Cada foto é recortada no conteúdo, ganha um pouco de cor e contraste e é reduzida (PNG de 8 bits com
# transparência, para o repositório e o envio ficarem leves).
# Uso:  python montar.py [--sem-render]
#   sem --sem-render, roda antes os renders do Blender que faltam (precisa do módulo bpy)
import glob
import os
import subprocess
import sys

from PIL import Image, ImageChops, ImageEnhance, ImageFilter

AQUI = os.path.dirname(os.path.abspath(__file__))
BL = os.path.join(AQUI, "..", "blender")
SAIDA = os.path.join(AQUI, "png")
FOTOS = os.path.join(BL, "cartas", "fotos")
ICONES = os.path.join(BL, "icones", "png")
RETRATOS = os.path.join(BL, "retratos", "png")


def realce(im, cor=1.15, contraste=1.06):
    rgb, a = im.convert("RGB"), im.getchannel("A")
    rgb = ImageEnhance.Contrast(ImageEnhance.Color(rgb).enhance(cor)).enhance(contraste)
    out = rgb.convert("RGBA")
    out.putalpha(a)
    return out


def tira_sombra(im):
    """some com a sombra do chão (só serve no render): fica o que é objeto (alfa alto) e a borda suave dele"""
    a = im.getchannel("A")
    corpo = a.point(lambda v: 255 if v > 200 else 0).filter(ImageFilter.MaxFilter(5))
    im = im.copy()
    im.putalpha(ImageChops.darker(a, corpo))
    return im


def recorta(im, margem=0.04, quadrado=True):
    caixa = im.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    if not caixa:
        return im
    x0, y0, x1, y1 = caixa
    w, h = x1 - x0, y1 - y0
    lado = max(w, h) if quadrado else None
    m = int(max(w, h) * margem)
    if quadrado:
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        meio = lado / 2 + m
        x0, x1, y0, y1 = int(cx - meio), int(cx + meio), int(cy - meio), int(cy + meio)
    else:
        x0, y0, x1, y1 = x0 - m, y0 - m, x1 + m, y1 + m
    tela = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
    tela.paste(im, (-x0, -y0))
    return tela


def grava(im, arq, lado):
    im = im.copy()
    im.thumbnail((lado, lado), Image.LANCZOS)
    # 8 bits com alfa: bem menor e sem diferença visível nessas imagens
    q = im.quantize(colors=255, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    q.save(arq, optimize=True)


def renders():
    py = sys.executable
    if not glob.glob(os.path.join(ICONES, "*.png")):
        subprocess.run([py, os.path.join(BL, "icones", "icones.py"), ICONES], check=True)
    saida = os.path.join(BL, "saida")
    nomes = sorted(os.path.splitext(os.path.basename(f))[0] for f in glob.glob(os.path.join(saida, "*.fbx")))
    faltam = [n for n in nomes if n.startswith(("tropa_", "heroi_", "mapa_", "veiculo_")) or (n.startswith("predio_") and n[-2:] in ("_1", "_2", "_3", "_4", "_5"))]
    faltam = [n for n in faltam if not os.path.exists(os.path.join(FOTOS, n + ".png"))]
    if faltam:
        subprocess.run([py, os.path.join(BL, "cartas", "render.py"), saida, FOTOS] + faltam, check=True)
    bustos = [n for n in nomes if n.startswith("heroi_") and not os.path.exists(os.path.join(FOTOS, n + "_busto.png"))]
    if bustos:
        subprocess.run([py, os.path.join(BL, "cartas", "render.py"), saida, FOTOS, "--busto"] + bustos, check=True)


def main():
    if "--sem-render" not in sys.argv:
        renders()
    os.makedirs(SAIDA, exist_ok=True)
    subprocess.run([sys.executable, os.path.join(AQUI, "pele.py"), SAIDA], check=True)
    n = 0
    for f in sorted(glob.glob(os.path.join(ICONES, "*.png"))):
        grava(realce(recorta(tira_sombra(Image.open(f).convert("RGBA")), 0.03), 1.12), os.path.join(SAIDA, os.path.basename(f)), 192)
        n += 1
    for f in sorted(glob.glob(os.path.join(FOTOS, "*.png"))):
        nome = os.path.splitext(os.path.basename(f))[0]
        im = tira_sombra(Image.open(f).convert("RGBA"))
        if nome.endswith("_busto"):
            hid = nome[len("heroi_"):-len("_busto")]
            os.makedirs(RETRATOS, exist_ok=True)
            grava(realce(im), os.path.join(RETRATOS, hid + ".png"), 256)
            n += 1
            continue
        if nome.startswith("tropa_"):  # tropa_inf_1 → carta_inf1
            _, ty, t = nome.split("_")
            dest, lado = "carta_" + ty + t, 320
        elif nome.startswith("predio_"):  # predio_hq_3 (faixa de nível); o _5 também vale como predio_hq
            dest, lado = nome, 320
            if nome.endswith("_5"):
                grava(realce(recorta(im, 0.03)), os.path.join(SAIDA, nome.rsplit("_", 1)[0] + ".png"), lado)
        else:
            dest, lado = nome, 256
        grava(realce(recorta(im, 0.03)), os.path.join(SAIDA, dest + ".png"), lado)
        n += 1
    tot = sum(os.path.getsize(f) for f in glob.glob(os.path.join(SAIDA, "*.png")))
    print("ok: %d imagens montadas · tools/arte/png = %.1f MB" % (n, tot / 1e6))


if __name__ == "__main__":
    main()
