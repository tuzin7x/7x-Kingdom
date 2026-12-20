# 7x Kingdom — arte 2D de comandantes novos, pelo mesmo caminho dos outros (sem refazer a arte toda):
#   1. ../blender/modelos.py   → estatueta heroi_<id>.fbx (+ .cores.json) a partir do "look" de Data.luau
#   2. ../blender/cartas/render.py → foto de estúdio de corpo inteiro e, com --busto, da cintura para cima
#   3. montar.py (tira_sombra, recorta, realce, grava) → tools/arte/png/heroi_<id>.png (256, corpo inteiro)
#                                                       e tools/blender/retratos/png/<id>.png (256, busto)
#   4. --folha: folha de contato com os novos ao lado de comandantes já prontos, para conferir o estilo
# Uso:  python comandantes.py <id> [<id> ...] [--tmp pasta] [--folha arquivo.png] [--comparar id,id,...]
#   (precisa do módulo bpy; sem --tmp usa ../blender/saida e ../blender/cartas/fotos, como o montar.py)
# Depois: python3 web/build.py (copia para arte/) e, para o Roblox, enviar_modelos.py --arte e --retratos.
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from montar import RETRATOS, SAIDA, grava, realce, recorta, tira_sombra  # noqa: E402

BL = os.path.join(AQUI, "..", "blender")


def _opcao(args, nome, padrao=None):
    if nome in args:
        i = args.index(nome)
        v = args[i + 1]
        del args[i:i + 2]
        return v
    return padrao


def gerar(ids, tmp):
    py = sys.executable
    modelos = os.path.join(tmp, "saida") if tmp else os.path.join(BL, "saida")
    fotos = os.path.join(tmp, "fotos") if tmp else os.path.join(BL, "cartas", "fotos")
    os.makedirs(modelos, exist_ok=True)
    os.makedirs(fotos, exist_ok=True)
    nomes = ["heroi_" + i for i in ids]
    subprocess.run([py, os.path.join(BL, "modelos.py"), modelos] + nomes, check=True, cwd=BL)
    subprocess.run([py, os.path.join(BL, "cartas", "render.py"), modelos, fotos] + nomes, check=True)
    subprocess.run([py, os.path.join(BL, "cartas", "render.py"), modelos, fotos, "--busto"] + nomes, check=True)
    os.makedirs(RETRATOS, exist_ok=True)
    for i in ids:
        corpo = tira_sombra(Image.open(os.path.join(fotos, "heroi_" + i + ".png")).convert("RGBA"))
        grava(realce(recorta(corpo, 0.03)), os.path.join(SAIDA, "heroi_" + i + ".png"), 256)
        busto = tira_sombra(Image.open(os.path.join(fotos, "heroi_" + i + "_busto.png")).convert("RGBA"))
        grava(realce(busto), os.path.join(RETRATOS, i + ".png"), 256)
        print("ok", i)


def folha(novos, antigos, arq):
    """duas fileiras: em cima os novos, embaixo os de comparação (busto no medalhão e corpo inteiro)"""
    w, h = 230, 430
    cols = max(len(novos), len(antigos))
    img = Image.new("RGB", (cols * w + 20, 2 * h + 70), "#1b1f29")
    d = ImageDraw.Draw(img)
    fonte = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    ft, fn = ImageFont.truetype(fonte, 26), ImageFont.truetype(fonte, 16)
    d.text((20, 18), "Comandantes novos (em cima) x já prontos (embaixo)", fill="#ffd77a", font=ft)
    for linha, lista in enumerate((novos, antigos)):
        for k, i in enumerate(lista):
            x, y = 10 + k * w, 60 + linha * h
            d.rounded_rectangle((x + 4, y + 4, x + w - 4, y + h - 6), 12, fill="#2a3346",
                                outline="#f0a92e" if linha == 0 else "#6b7a90", width=3)
            ret = os.path.join(RETRATOS, i + ".png")
            if os.path.exists(ret):
                r = Image.open(ret).convert("RGBA").resize((160, 160), Image.LANCZOS)
                cx, cy = x + w // 2, y + 96
                d.ellipse((cx - 84, cy - 84, cx + 84, cy + 84), fill="#3d5a80", outline="#e8bd4a", width=4)
                img.paste(r, (cx - 80, cy - 80), r)
            corpo = os.path.join(SAIDA, "heroi_" + i + ".png")
            if os.path.exists(corpo):
                c = Image.open(corpo).convert("RGBA").resize((200, 200), Image.LANCZOS)
                img.paste(c, (x + (w - 200) // 2, y + 190), c)
            tw = d.textlength(i, font=fn)
            d.text((x + (w - tw) / 2, y + h - 34), i, fill="#ffffff", font=fn)
    img.save(arq)
    print("folha:", arq)


def main():
    args = sys.argv[1:]
    tmp = _opcao(args, "--tmp")
    arq = _opcao(args, "--folha")
    comparar = _opcao(args, "--comparar", "zhukov,patton,foch,montgomery").split(",")
    so_folha = "--so-folha" in args
    ids = [a for a in args if not a.startswith("--")]
    if ids and not so_folha:
        gerar(ids, tmp)
    if arq:
        folha(ids, comparar, arq)


if __name__ == "__main__":
    main()
