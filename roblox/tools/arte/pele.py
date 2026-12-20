# 7x Kingdom — "pele" da interface: texturas pintadas por script (botões com relevo e brilho, painéis com textura,
# moldura das cartas, casa dos itens e fita do título), no estilo das interfaces dos jogos de estratégia para celular.
# Cada textura é uma imagem "fatiada" (9-slice): os cantos ficam fixos e o miolo estica. A margem de cada uma
# (em pixels da imagem) fica em FATIAS abaixo e em src/client/Art.luau (Art.SLICE) — as duas precisam bater.
# Uso:  python pele.py [pasta_saida]   (padrão: tools/arte/png)
import json
import math
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

AQUI = os.path.dirname(os.path.abspath(__file__))
SS = 4  # supersampling: desenha 4× maior e reduz (bordas lisas)


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mix(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(4))


def mascara(w, h, r, inset=0):
    m = Image.new("L", (w * SS, h * SS), 0)
    ImageDraw.Draw(m).rounded_rectangle((inset * SS, inset * SS, (w - inset) * SS - 1, (h - inset) * SS - 1), r * SS, fill=255)
    return m


def degrade(w, h, pares):
    """degradê vertical por pontos [(t, cor), ...]"""
    im = Image.new("RGBA", (w * SS, h * SS))
    px = []
    H = h * SS
    for y in range(H):
        t = y / max(1, H - 1)
        for i in range(len(pares) - 1):
            t0, c0 = pares[i]
            t1, c1 = pares[i + 1]
            if t0 <= t <= t1:
                px.append(mix(c0, c1, (t - t0) / max(1e-6, t1 - t0)))
                break
        else:
            px.append(pares[-1][1])
    col = Image.new("RGBA", (1, H))
    col.putdata(px)
    return col.resize((w * SS, H))


def ruido(w, h, forca=10, semente=1):
    random.seed(semente)
    im = Image.new("L", (w, h))
    im.putdata([128 + random.randint(-forca, forca) for _ in range(w * h)])
    return im.filter(ImageFilter.GaussianBlur(0.6)).resize((w * SS, h * SS))


def aplica_ruido(im, forca=8, semente=1):
    w, h = im.size[0] // SS, im.size[1] // SS
    n = ruido(w, h, forca, semente)
    r, g, b, a = im.split()
    def soma(c):
        return ImageChops.add(c, n, 1, -128)
    return Image.merge("RGBA", (soma(r), soma(g), soma(b), a))


def camada(base, top, mask):
    out = base.copy()
    out.paste(top, (0, 0), mask)
    return out


def reduz(im, w, h):
    return im.resize((w, h), Image.LANCZOS)


def botao(cor_cima, cor_meio, cor_baixo, borda, w=96, h=64, r=16, brilho=110):
    """botão com contorno escuro, aro claro, corpo em degradê, faixa de vidro em cima e sombra interna embaixo"""
    W, H = w * SS, h * SS
    # contorno escuro e sombra projetada embaixo
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    m_out = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m_out).rounded_rectangle((0, 0, W - 1, H - 3 * SS), r * SS, fill=255)
    m_sh = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m_sh).rounded_rectangle((0, 3 * SS, W - 1, H - 1), r * SS, fill=110)
    im.paste(hexc("#000000"), (0, 0), m_sh)
    im.paste(hexc(borda), (0, 0), m_out)
    # aro claro
    m_aro = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m_aro).rounded_rectangle((2 * SS, 2 * SS, W - 2 * SS - 1, H - 5 * SS), (r - 2) * SS, fill=255)
    aro = degrade(w, h, [(0, mix(hexc(cor_cima), hexc("#ffffff"), 0.6)), (1, hexc(cor_baixo))])
    im.paste(aro, (0, 0), m_aro)
    # corpo
    m_c = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m_c).rounded_rectangle((4 * SS, 4 * SS, W - 4 * SS - 1, H - 7 * SS), (r - 4) * SS, fill=255)
    corpo = degrade(w, h, [(0, hexc(cor_cima)), (0.5, hexc(cor_meio)), (1, hexc(cor_baixo))])
    corpo = aplica_ruido(corpo, 5, 7)
    im.paste(corpo, (0, 0), m_c)
    # sombra interna embaixo
    m_si = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m_si).rounded_rectangle((4 * SS, int(H * 0.62), W - 4 * SS - 1, H - 7 * SS), (r - 4) * SS, fill=70)
    m_si = ImageChops.multiply(m_si, m_c).filter(ImageFilter.GaussianBlur(3 * SS))
    im.paste(hexc("#000000"), (0, 0), m_si)
    # faixa de vidro na metade de cima
    m_v = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m_v).rounded_rectangle((7 * SS, 6 * SS, W - 7 * SS - 1, int(H * 0.46)), (r - 6) * SS, fill=brilho)
    grad = degrade(w, h, [(0, (255, 255, 255, 255)), (0.5, (0, 0, 0, 255)), (1, (0, 0, 0, 255))]).split()[0]
    m_v = ImageChops.multiply(m_v, grad)
    im.paste(hexc("#ffffff"), (0, 0), m_v.filter(ImageFilter.GaussianBlur(1 * SS)))
    # filete de luz no alto
    m_f = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m_f).rounded_rectangle((10 * SS, 5 * SS, W - 10 * SS - 1, 6 * SS), SS, fill=170)
    im.paste(hexc("#ffffff"), (0, 0), m_f.filter(ImageFilter.GaussianBlur(SS)))
    return reduz(im, w, h)


def painel(w=256, h=256, r=18):
    """corpo das janelas: azul-aço com textura de lona, borda dourada dupla e vinheta"""
    W, H = w * SS, h * SS
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    m_out = mascara(w, h, r)
    ouro = degrade(w, h, [(0, hexc("#fff0b0")), (0.3, hexc("#e8b84a")), (0.7, hexc("#b07a1e")), (1, hexc("#6e430c"))])
    im.paste(hexc("#2a1704"), (0, 0), m_out)
    im.paste(ouro, (0, 0), mascara(w, h, r - 2, 2))
    im.paste(hexc("#3d2808"), (0, 0), mascara(w, h, r - 6, 6))
    # o miolo estica no Roblox: só degradês lisos aqui (textura miúda viraria listras)
    corpo = degrade(w, h, [(0, hexc("#3f6f92")), (0.2, hexc("#2e5878")), (1, hexc("#1a3450"))])
    m_in = mascara(w, h, r - 7, 7)
    im.paste(corpo, (0, 0), m_in)
    # vinheta interna (bordas mais escuras)
    vin = Image.new("L", (W, H), 0)
    ImageDraw.Draw(vin).rounded_rectangle((7 * SS, 7 * SS, W - 7 * SS - 1, H - 7 * SS - 1), (r - 7) * SS, outline=150, width=6 * SS)
    vin = ImageChops.multiply(vin.filter(ImageFilter.GaussianBlur(5 * SS)), m_in)
    im.paste(hexc("#05101c"), (0, 0), vin)
    # filete claro no alto da área interna
    hl = Image.new("L", (W, H), 0)
    ImageDraw.Draw(hl).line((14 * SS, 9 * SS, W - 14 * SS, 9 * SS), fill=90, width=SS)
    im.paste(hexc("#bfe3ff"), (0, 0), hl.filter(ImageFilter.GaussianBlur(SS)))
    return reduz(im, w, h)


def carta(w=160, h=200, r=12):
    """moldura das cartas (tropas, comandantes): couro marrom chanfrado com miolo de pergaminho e luz no centro"""
    W, H = w * SS, h * SS
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    im.paste(hexc("#1e1208"), (0, 0), mascara(w, h, r))
    couro = degrade(w, h, [(0, hexc("#8a6a44")), (0.5, hexc("#6b4c2c")), (1, hexc("#4a3219"))])
    couro = aplica_ruido(couro, 12, 5)
    im.paste(couro, (0, 0), mascara(w, h, r - 1, 2))
    # chanfro: luz em cima/esquerda, sombra embaixo/direita
    ch = Image.new("L", (W, H), 0)
    ImageDraw.Draw(ch).rounded_rectangle((3 * SS, 3 * SS, W - 3 * SS - 1, H - 3 * SS - 1), (r - 2) * SS, outline=120, width=SS)
    im.paste(hexc("#e8c690"), (0, 0), ch.filter(ImageFilter.GaussianBlur(SS * 0.6)))
    # miolo de pergaminho com luz radial
    mi = mascara(w, h, max(2, r - 5), 7)
    perg = Image.new("RGBA", (W, H), hexc("#c9a46a"))
    rad = Image.new("L", (W, H), 0)
    ImageDraw.Draw(rad).ellipse((W * 0.05, H * 0.0, W * 0.95, H * 0.85), fill=255)
    rad = rad.filter(ImageFilter.GaussianBlur(22 * SS))
    perg.paste(hexc("#f0d9a6"), (0, 0), rad)
    perg = aplica_ruido(perg, 10, 9)
    im.paste(perg, (0, 0), mi)
    # sombra interna do miolo
    vin = Image.new("L", (W, H), 0)
    ImageDraw.Draw(vin).rounded_rectangle((7 * SS, 7 * SS, W - 7 * SS - 1, H - 7 * SS - 1), max(2, r - 5) * SS, outline=170, width=4 * SS)
    vin = ImageChops.multiply(vin.filter(ImageFilter.GaussianBlur(3 * SS)), mi)
    im.paste(hexc("#3a2410"), (0, 0), vin)
    return reduz(im, w, h)


def casa(w=80, h=80, r=10, cor="#1f3d63", cor2="#0f1f36"):
    """casa de item (inventário, prêmios): aro dourado, fundo azul com luz no centro"""
    W, H = w * SS, h * SS
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    im.paste(hexc("#2a1704"), (0, 0), mascara(w, h, r))
    ouro = degrade(w, h, [(0, hexc("#fff0b0")), (0.35, hexc("#e8b84a")), (0.75, hexc("#a8721a")), (1, hexc("#6e430c"))])
    im.paste(ouro, (0, 0), mascara(w, h, r - 1, 1.5))
    mi = mascara(w, h, max(2, r - 4), 5)
    fundo = degrade(w, h, [(0, hexc(cor)), (1, hexc(cor2))])
    rad = Image.new("L", (W, H), 0)
    ImageDraw.Draw(rad).ellipse((W * 0.12, H * 0.08, W * 0.88, H * 0.8), fill=150)
    fundo.paste(mix(hexc(cor), hexc("#ffffff"), 0.35), (0, 0), rad.filter(ImageFilter.GaussianBlur(10 * SS)))
    im.paste(fundo, (0, 0), mi)
    vin = Image.new("L", (W, H), 0)
    ImageDraw.Draw(vin).rounded_rectangle((5 * SS, 5 * SS, W - 5 * SS - 1, H - 5 * SS - 1), max(2, r - 4) * SS, outline=160, width=3 * SS)
    im.paste(hexc("#000000"), (0, 0), ImageChops.multiply(vin.filter(ImageFilter.GaussianBlur(2 * SS)), mi))
    return reduz(im, w, h)


def fita(w=160, h=48, cor="#c8382e"):
    """fita do título: corpo vermelho centrado na altura (o texto fica no meio dele), pontas cortadas atrás
    (fatia só na horizontal)"""
    W, H = w * SS, h * SS
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    esc = mix(hexc(cor), hexc("#000000"), 0.45)
    # pontas (atrás), um pouco abaixo do corpo, com corte em "V"
    y0, y1 = 13 * SS, H - 1 * SS
    ym = (y0 + y1) // 2
    poly = [(0, y0), (24 * SS, y0), (24 * SS, y1), (0, y1), (9 * SS, ym)]
    ImageDraw.Draw(im).polygon(poly, fill=esc, outline=hexc("#2a0c08"))
    poly = [(W - 24 * SS, y0), (W, y0), (W - 9 * SS, ym), (W, y1), (W - 24 * SS, y1)]
    ImageDraw.Draw(im).polygon(poly, fill=esc, outline=hexc("#2a0c08"))
    # dobra escura entre a ponta e o corpo
    for x in (18 * SS, W - 26 * SS):
        ImageDraw.Draw(im).polygon([(x, y1 - 6 * SS), (x + 8 * SS, y1 - 6 * SS), (x + 8 * SS, y1)], fill=hexc("#2a0c08"))
    # corpo: de 2 a 46 px (centro em 24, o meio da imagem)
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).rounded_rectangle((16 * SS, 1 * SS, W - 16 * SS - 1, H - 3 * SS), 5 * SS, fill=255)
    im.paste(hexc("#2a0c08"), (0, 0), m)
    m1 = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m1).rounded_rectangle((17 * SS, 2 * SS, W - 17 * SS - 1, H - 4 * SS), 4 * SS, fill=255)
    im.paste(hexc("#e0a43a"), (0, 0), m1)
    corpo = degrade(w, h, [(0, mix(hexc(cor), hexc("#ffffff"), 0.35)), (0.45, hexc(cor)), (1, mix(hexc(cor), hexc("#000000"), 0.35))])
    m2 = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m2).rounded_rectangle((19 * SS, 4 * SS, W - 19 * SS - 1, H - 6 * SS), 3 * SS, fill=255)
    im.paste(aplica_ruido(corpo, 6, 11), (0, 0), m2)
    # friso dourado fino em cima e embaixo, por dentro da borda
    d = ImageDraw.Draw(im)
    d.line((23 * SS, 7 * SS, W - 23 * SS, 7 * SS), fill=hexc("#f2c14e"), width=SS)
    d.line((23 * SS, H - 9 * SS, W - 23 * SS, H - 9 * SS), fill=hexc("#9e6a1a"), width=SS)
    return reduz(im, w, h)


# nome → (função, margem da fatia em px: esquerda, cima, direita, baixo)
FATIAS = {
    "ui_botao_ouro": (lambda: botao("#ffe27a", "#f5b731", "#c77a12", "#5a3306"), (18, 18, 18, 22)),
    "ui_botao_azul": (lambda: botao("#7fd0f5", "#2f93c9", "#1a5f8e", "#0b2a44"), (18, 18, 18, 22)),
    "ui_botao_verde": (lambda: botao("#a6ec7a", "#5cb847", "#2f7a22", "#123d0c"), (18, 18, 18, 22)),
    "ui_botao_vermelho": (lambda: botao("#ff9a80", "#e44c3e", "#9e2218", "#3d0b06"), (18, 18, 18, 22)),
    "ui_botao_cinza": (lambda: botao("#a9bcd6", "#5d7aa3", "#34496b", "#121d30"), (18, 18, 18, 22)),
    "ui_botao_marrom": (lambda: botao("#d9a46a", "#a8683a", "#6e3e1c", "#2a1406"), (18, 18, 18, 22)),
    "ui_painel": (painel, (28, 28, 28, 28)),
    "ui_carta": (carta, (16, 16, 16, 16)),
    "ui_casa": (casa, (12, 12, 12, 12)),
    "ui_casa_roxa": (lambda: casa(cor="#5a3a8e", cor2="#241238"), (12, 12, 12, 12)),
    "ui_casa_dourada": (lambda: casa(cor="#b8862a", cor2="#4a2c08"), (12, 12, 12, 12)),
    "ui_fita": (fita, (40, 0, 40, 0)),
}


def main():
    saida = sys.argv[1] if len(sys.argv) > 1 else os.path.join(AQUI, "png")
    os.makedirs(saida, exist_ok=True)
    for nome, (fn, _) in FATIAS.items():
        fn().save(os.path.join(saida, nome + ".png"), optimize=True)
        print("ok", nome)
    with open(os.path.join(AQUI, "fatias.json"), "w", encoding="utf-8") as f:
        json.dump({k: v[1] for k, v in FATIAS.items()}, f, indent=1)


if __name__ == "__main__":
    main()
