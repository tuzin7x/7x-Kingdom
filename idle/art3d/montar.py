# Monta a arte do 7x Kingdom: Linha de Frente a partir das fotos 3D do 7x Kingdom
# (roblox/tools/arte/png) e dos renders deste jogo (idle/art3d/png: cenários e Ordens).
#   comandantes virados para a direita, tropas rivais tingidas de vermelho, veículos, ícones e cenários.
# Uso: python3 idle/art3d/montar.py pasta_saida
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

aqui = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(aqui, '..', '..', 'roblox', 'tools', 'arte', 'png')
R3D = os.path.join(aqui, 'png')
sys.path.insert(0, os.path.join(aqui, '..', 'src'))

COMANDANTES = ['pershing', 'haig', 'montgomery', 'konev', 'joffre', 'brusilov', 'bradley', 'mascarenhas', 'patton',
               'degaulle', 'foch', 'rokossovsky', 'slim', 'zhukov', 'eisenhower', 'roosevelt', 'ataturk', 'macarthur',
               'giap', 'ridgway', 'marshall', 'stalin', 'churchill', 'kennedy', 'khrushchev', 'lawrence', 'chuikov',
               'nimitz', 'leclerc', 'mannerheim']
# tropas rivais por região (1..3) e chefe (4)
INIMIGOS = {
    1: ['carta_inf1', 'carta_art1', 'carta_tnk1', 'veiculo_markv'],
    2: ['carta_inf2', 'carta_art2', 'carta_tnk1', 'carta_art3'],
    3: ['carta_inf2', 'carta_art2', 'carta_tnk2', 'veiculo_m48'],
    4: ['carta_inf3', 'carta_art3', 'carta_tnk2', 'mapa_boss'],
    5: ['carta_inf3', 'carta_art3', 'carta_tnk3', 'mapa_ai'],
}
TROPA = {'novice': 'carta_inf1', 'warrior': 'carta_inf2', 'archer': 'carta_art2', 'mage': 'carta_tnk2'}
VEICULOS = {'ladybug': 'veiculo_willys', 'bee': 'veiculo_markv', 'hedgehog': 'veiculo_t34', 'bunny': 'veiculo_m48',
            'fox': 'veiculo_t34_ouro', 'dragon': 'veiculo_m48_ouro'}
MASMORRAS = {'boss_convoy': 'mapa_mon_convoy', 'boss_militia': 'mapa_mon_militia', 'boss_bunker': 'mapa_mon_bunker'}
SLOTS = {'weapon': 'weapon', 'helm': 'head', 'armor': 'body', 'gloves': 'offhand', 'boots': 'feet',
         'neck': 'accessory', 'ring': 'accessory2', 'belt': 'accessory3'}
ICONES = {'gold': 'icone_gold', 'gem': 'icone_gems', 'seed': 'icone_token', 'xp': 'icone_xp', 'power': 'icone_shield',
          'speed': 'icone_speed'}
# menu de ícones (dock) e molduras da interface
DOCK = {'hero': 'arsenal_slot_head', 'train': 'predio_barracks', 'powers': 'predio_command', 'chest': 'icone_bau',
        'info': 'mapa_fort', 'missions': 'ui_carta', 'auto': 'icone_speed'}
UI = ['ui_painel', 'ui_fita', 'ui_casa', 'ui_casa_dourada', 'ui_casa_roxa', 'ui_carta', 'ui_botao_azul', 'ui_botao_cinza',
      'ui_botao_marrom', 'ui_botao_ouro', 'ui_botao_verde', 'ui_botao_vermelho']
RARIDADE = ['#8f949c', '#4fb84f', '#3f8ee8', '#a552e8', '#f09a2a', '#f0444f']


def abre(nome, pasta=SRC):
    return Image.open(os.path.join(pasta, nome + '.png')).convert('RGBA')


def apara(im, margem=2):
    b = im.getbbox()
    if not b:
        return im
    l, t, r, bt = b
    return im.crop((max(0, l - margem), max(0, t - margem), min(im.width, r + margem), min(im.height, bt + margem)))


def cabe(im, lado):
    """Reduz para caber num quadrado de lado px (sem aumentar)."""
    k = min(1.0, lado / max(im.size))
    if k < 1:
        im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    return im


def espelha(im):
    return im.transpose(Image.FLIP_LEFT_RIGHT)


def vermelho(im, limiar=38):
    """Tinge uniformes e blindagem de vermelho (rivais). Pele, metal e sombras ficam."""
    a = np.asarray(im).astype(np.float32) / 255
    rgb, al = a[..., :3], a[..., 3:]
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = mx - mn
    s = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.zeros_like(mx)
    m = d > 1e-6
    hr = np.where(mx == r, ((g - b) / np.maximum(d, 1e-6)) % 6, 0)
    hg = np.where(mx == g, (b - r) / np.maximum(d, 1e-6) + 2, 0)
    hb = np.where(mx == b, (r - g) / np.maximum(d, 1e-6) + 4, 0)
    h = np.where(mx == r, hr, np.where(mx == g, hg, hb)) * 60
    h = np.where(m, h, 0)
    alvo = (h > limiar) & (h < 250) & (s > 0.12)
    h2 = np.where(alvo, 356.0, h)
    s2 = np.where(alvo, np.minimum(0.85, s * 1.25 + 0.15), s)
    v = mx
    c = v * s2
    hh = (h2 / 60) % 6
    x = c * (1 - np.abs(hh % 2 - 1))
    z = np.zeros_like(c)
    sel = [(hh < 1), (hh < 2), (hh < 3), (hh < 4), (hh < 5), (hh >= 5)]
    cand = [np.stack(t, -1) for t in ((c, x, z), (x, c, z), (z, c, x), (z, x, c), (x, z, c), (c, z, x))]
    out = np.zeros_like(rgb)
    feito = np.zeros(mx.shape, bool)
    for sl, cd in zip(sel, cand):
        k = sl & ~feito
        out[k] = cd[k]
        feito |= k
    out = out + (v - c)[..., None]
    out = np.where(alvo[..., None], out, rgb)
    return Image.fromarray((np.concatenate([out, al], -1) * 255).clip(0, 255).astype(np.uint8), 'RGBA')


def ladrilho(fg, cor, lado=96):
    """Ícone de item: fundo arredondado da cor da raridade + a foto do encaixe."""
    t = Image.new('RGBA', (lado, lado), (0, 0, 0, 0))
    d = ImageDraw.Draw(t)
    c = tuple(int(cor[i:i + 2], 16) for i in (1, 3, 5))
    escuro = tuple(int(v * 0.45) for v in c)
    d.rounded_rectangle((1, 1, lado - 2, lado - 2), 16, fill=escuro + (255,), outline=(20, 14, 10, 255), width=3)
    for i in range(lado // 2):
        k = i / (lado / 2)
        col = tuple(int(e + (v - e) * (1 - k) * 0.9) for e, v in zip(escuro, c))
        d.ellipse((lado / 2 - i, lado * 0.42 - i * 0.8, lado / 2 + i, lado * 0.42 + i * 0.8), outline=col + (255,))
    mask = Image.new('L', (lado, lado), 0)
    ImageDraw.Draw(mask).rounded_rectangle((4, 4, lado - 5, lado - 5), 13, fill=255)
    base = Image.new('RGBA', (lado, lado), (0, 0, 0, 0))
    base.paste(t, (0, 0), mask)
    d = ImageDraw.Draw(base)
    d.rounded_rectangle((1, 1, lado - 2, lado - 2), 16, outline=(20, 14, 10, 255), width=3)
    d.rounded_rectangle((4, 4, lado - 5, lado - 5), 13, outline=c + (255,), width=2)
    f = cabe(apara(fg), int(lado * 0.8))
    base.alpha_composite(f, ((lado - f.width) // 2, (lado - f.height) // 2 + 2))
    return base


def brilho(im, cor=(255, 220, 120)):
    """Versão com aura (Caixa aberta)."""
    pad = 24
    big = Image.new('RGBA', (im.width + pad * 2, im.height + pad * 2), (0, 0, 0, 0))
    a = im.split()[3].point(lambda v: 255 if v > 20 else 0)
    glow = Image.new('RGBA', big.size, cor + (0,))
    m = Image.new('L', big.size, 0)
    m.paste(a, (pad, pad))
    m = m.filter(ImageFilter.GaussianBlur(10))
    glow.putalpha(m)
    big.alpha_composite(glow)
    big.alpha_composite(im, (pad, pad))
    return big


def tapa_buracos(im):
    """Tapa buracos pretos que o render às vezes deixa no chão (cor média do chão em volta)."""
    a = np.asarray(im).copy()
    m = (a[..., :3].max(-1) < 30) & (a[..., 3] > 200)
    if not m.any():
        return im
    ys, xs = np.nonzero(m)
    y0, y1, x0, x1 = max(0, ys.min() - 6), ys.max() + 7, max(0, xs.min() - 6), xs.max() + 7
    caixa = a[y0:y1, x0:x1]
    em_volta = caixa[~m[y0:y1, x0:x1] & (caixa[..., 3] > 200)]
    cor = np.median(em_volta[:, :3], 0).astype(np.uint8) if len(em_volta) else np.array([90, 140, 60], np.uint8)
    escuro = (cor.astype(int) * 0.82).astype(np.uint8)
    a[m, :3] = escuro
    return Image.fromarray(a, 'RGBA')


def salva(im, out, nome, cores=None):
    p = os.path.join(out, nome + '.png')
    if cores:
        im = im.quantize(cores, method=Image.FASTOCTREE, dither=Image.NONE).convert('RGBA')
    im.save(p, optimize=True)


def main(out):
    os.makedirs(out, exist_ok=True)
    n = 0
    for c in COMANDANTES:
        im = apara(espelha(abre('heroi_' + c)))
        salva(cabe(im, 220), out, 'cmdr_' + c)
        n += 1
    for k, f in TROPA.items():
        salva(cabe(apara(espelha(abre(f))), 200), out, 'unit_' + k)
        n += 1
    for r, fs in INIMIGOS.items():
        for i, f in enumerate(fs):
            im = apara(abre(f))
            lim = 15 if 'markv' in f else 38
            im = vermelho(im, lim)
            salva(cabe(im, 260 if i == 3 else 200), out, f'mob_{r}_{i + 1}')
            n += 1
    for k, f in VEICULOS.items():
        salva(cabe(apara(espelha(abre(f))), 160), out, 'pet_' + k)
        n += 1
    for k, f in MASMORRAS.items():
        salva(cabe(apara(vermelho(abre(f))), 200), out, k)
        n += 1
    for k, f in ICONES.items():
        salva(cabe(apara(abre(f)), 64), out, 'icon_' + k)
        n += 1
    bau = cabe(apara(abre('icone_bau')), 120)
    for lv in (1, 4, 8):
        im = bau
        if lv >= 4:
            im = im.copy()
            # Caixas melhores ganham faixa dourada mais forte
            arr = np.asarray(im).astype(np.float32)
            arr[..., :3] *= (1.05 if lv == 4 else 1.12)
            im = Image.fromarray(arr.clip(0, 255).astype(np.uint8), 'RGBA')
        salva(im, out, f'chest_{lv}')
        salva(brilho(im), out, f'chest_{lv}_open')
        n += 2
    for s, f in SLOTS.items():
        fg = abre('arsenal_slot_' + f)
        for r, cor in enumerate(RARIDADE, 1):
            salva(ladrilho(fg, cor), out, f'icon_{s}_{r}')
            n += 1
    for k, f in DOCK.items():
        salva(cabe(apara(abre(f)), 96), out, 'dock_' + k)
        n += 1
    for f in UI:
        abre(f).save(os.path.join(out, f + '.png'), optimize=True)
        n += 1
    for f in sorted(os.listdir(R3D)):
        if f.startswith('skill_'):
            salva(cabe(apara(abre(f[:-4], R3D)), 128), out, f[:-4])
            n += 1
        elif f.startswith('bg_'):
            im = tapa_buracos(abre(f[:-4], R3D))
            im = im.resize((im.width * 2 // 3, im.height * 2 // 3), Image.LANCZOS)
            salva(im, out, f[:-4], cores=255)
            n += 1
    print('arte 7x:', n, 'imagens')


if __name__ == '__main__':
    main(sys.argv[1])
