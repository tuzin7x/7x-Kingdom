# 7x Idle — folha de contato (só para revisão): heróis + máscaras, ícones dos 6 conjuntos e mascotes.
# Uso: python3 folha.py <pasta_png>   -> grava <pasta_png>/_folha.png
import os
import sys

from PIL import Image, ImageDraw, ImageFont

CLASSES = ["dps", "tank", "gun"]
QUADROS = ["idle", "wind", "strike"]
SETS = ["aco", "aguia", "lobo", "escorpiao", "brasa", "sombra"]
PECAS = ["helm", "chest", "legs", "boots", "acc", "weapon_dps", "weapon_tank", "weapon_gun"]
PETS = ["dog", "falcon", "bear", "horse"]
FONTE = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def _abre(p):
    return Image.open(p).convert("RGBA") if os.path.exists(p) else None


def _fundo(w, h):
    """degradê de campo de batalha claro (testa a leitura da silhueta sobre fundo claro)"""
    im = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(im)
    for y in range(h):
        f = y / h
        d.line((0, y, w, y), fill=(int(196 - 60 * f), int(206 - 50 * f), int(170 - 70 * f), 255))
    return im


def main():
    pasta = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "png"))
    ft = ImageFont.truetype(FONTE, 26)
    fp = ImageFont.truetype(FONTE, 14)
    hw, hh = 205, 256           # quadro do herói reduzido
    W = 40 + 6 * hw + 48 + 40
    secoes = []
    # heróis: 3 linhas (classe) × 3 quadros, com máscara ao lado em miniatura
    her = Image.new("RGBA", (W, 3 * (hh + 30) + 50), (27, 24, 30, 255))
    d = ImageDraw.Draw(her)
    d.text((20, 10), "Herói — idle / wind / strike (+ máscara da armadura)", fill="#ffd77a", font=ft)
    for i, c in enumerate(CLASSES):
        for j, q in enumerate(QUADROS):
            x, y = 20 + j * (2 * hw + 24), 50 + i * (hh + 30)
            bg = _fundo(hw * 2, hh)
            im = _abre(os.path.join(pasta, "hero_%s_%s.png" % (c, q)))
            if im:
                bg.alpha_composite(im.resize((hw, hh), Image.LANCZOS), (0, 0))
            mk = _abre(os.path.join(pasta, "hero_%s_%s_mask.png" % (c, q)))
            if mk:
                prev = Image.new("RGBA", (hw, hh), (50, 50, 60, 255))
                prev.alpha_composite(mk.resize((hw, hh), Image.LANCZOS))
                bg.alpha_composite(prev, (hw, 0))
            her.alpha_composite(bg, (x, y))
            d.text((x + 6, y + hh + 4), "%s %s" % (c, q), fill="#e8e0d0", font=fp)
    secoes.append(her)
    # ícones: 6 linhas (conjunto) × 8 peças
    t = 112
    ic = Image.new("RGBA", (W, len(SETS) * (t + 6) + 60), (27, 24, 30, 255))
    d = ImageDraw.Draw(ic)
    d.text((20, 10), "Ícones dos conjuntos (" + ", ".join(PECAS) + ")", fill="#ffd77a", font=ft)
    for i, s in enumerate(SETS):
        y = 50 + i * (t + 6)
        d.text((20, y + t // 2 - 8), s, fill="#e8e0d0", font=fp)
        for j, p in enumerate(PECAS):
            x = 140 + j * (t + 10)
            d.rounded_rectangle((x, y, x + t, y + t), 10, fill=(52, 44, 40, 255), outline=(150, 120, 60, 255), width=2)
            im = _abre(os.path.join(pasta, "icon_%s_%s.png" % (p, s)))
            if im:
                ic.alpha_composite(im.resize((t, t), Image.LANCZOS), (x, y))
    secoes.append(ic)
    # mascotes
    pt = 300
    pe = Image.new("RGBA", (W, pt + 70), (27, 24, 30, 255))
    d = ImageDraw.Draw(pe)
    d.text((20, 10), "Mascotes", fill="#ffd77a", font=ft)
    for j, n in enumerate(PETS):
        x = 20 + j * (pt + 20)
        bg = _fundo(pt, pt)
        im = _abre(os.path.join(pasta, "pet_%s.png" % n))
        if im:
            bg.alpha_composite(im.resize((pt, pt), Image.LANCZOS))
        pe.alpha_composite(bg, (x, 50))
        d.text((x + 6, 50 + pt + 2), n, fill="#e8e0d0", font=fp)
    secoes.append(pe)
    H = sum(s.height for s in secoes)
    folha = Image.new("RGBA", (W, H), (27, 24, 30, 255))
    y = 0
    for s in secoes:
        folha.alpha_composite(s, (0, y))
        y += s.height
    arq = os.path.join(pasta, "_folha.png")
    folha.convert("RGB").save(arq, optimize=True)
    print("folha:", arq)


if __name__ == "__main__":
    main()
