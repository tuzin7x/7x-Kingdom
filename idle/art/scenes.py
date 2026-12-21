# Cenários das 5 regiões (camadas para rolar em paralaxe) e ícones de itens, moedas e Baú.
import math, random
from PIL import Image
from pix import Spr, R, hexc

BW, BH = 256, 144  # cada camada repete na horizontal


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(4))


def sky(top, bot, h=BH):
    im = Image.new('RGBA', (BW, h))
    a, b = hexc(top), hexc(bot)
    bands = 8
    for y in range(h):
        t = y / (h - 1)
        # degradê em faixas com pontilhado entre elas (cara de pixel art)
        f = t * bands
        i = int(f)
        frac = f - i
        for x in range(BW):
            k = i + (1 if ((x + y) % 2 == 0 and frac > 0.5) else 0)
            im.putpixel((x, y), lerp(a, b, min(1, k / bands)))
    return im


def ridge(seed, base, amp, freq, col, h=BH, top_col=None, jag=False):
    # silhueta de morros/árvores que se repete sem emenda
    rnd = random.Random(seed)
    ph = [rnd.random() * 6.28 for _ in range(3)]
    im = Image.new('RGBA', (BW, h), (0, 0, 0, 0))
    c, tc = hexc(col), hexc(top_col) if top_col else None
    for x in range(BW):
        u = x / BW * 6.2832
        y = base - amp * (0.6 * math.sin(u * freq + ph[0]) + 0.3 * math.sin(u * freq * 2 + ph[1]) + 0.15 * math.sin(u * freq * 5 + ph[2]))
        if jag:
            y -= (x * 7 % 11) / 11 * amp * 0.35
        y = int(y)
        for yy in range(max(0, y), h):
            im.putpixel((x, yy), tc if (tc and yy - y < 2) else c)
    return im


def trees(seed, base, col, dark, h=BH, n=7, size=14, kind='round'):
    rnd = random.Random(seed)
    s = Spr(BW, h)
    for i in range(n):
        x = (i + rnd.random() * 0.6) * BW / n
        sz = size * (0.7 + rnd.random() * 0.5)
        for ox in (0, -BW, BW):
            cx = x + ox
            s.rect(cx - 1, base - sz * 0.6, cx + 1, base + 4, dark)
            if kind == 'round':
                s.blob(cx, base - sz, sz * 0.75, sz * 0.8, col)
            elif kind == 'pine':
                for k in range(3):
                    w = sz * (0.8 - k * 0.22)
                    s.poly([(cx - w, base - sz * 0.5 - k * sz * 0.45), (cx + w, base - sz * 0.5 - k * sz * 0.45), (cx, base - sz * 1.1 - k * sz * 0.45)], col)
            elif kind == 'crystal':
                s.poly([(cx - sz * 0.3, base + 2), (cx + sz * 0.3, base + 2), (cx + sz * 0.15, base - sz), (cx - sz * 0.05, base - sz * 1.3)], col)
            elif kind == 'reed':
                for k in range(3):
                    s.line(cx + k * 3, base + 4, cx + k * 3 + 1, base - sz * (0.6 + k * 0.2), R['leaf'][2])
                    s.blob(cx + k * 3 + 1, base - sz * (0.6 + k * 0.2), 1.2, 3, 'brown')
            elif kind == 'flower':
                s.line(cx, base + 4, cx, base - sz * 0.8, R['leaf'][2])
                s.line(cx + 1, base + 4, cx + 1, base - sz * 0.8, R['leaf'][1])
                for a in range(0, 360, 40):
                    s.blob(cx + math.cos(math.radians(a)) * sz * 0.35, base - sz * 0.8 + math.sin(math.radians(a)) * sz * 0.35, sz * 0.2, sz * 0.2, 'yellow')
                s.blob(cx, base - sz * 0.8, sz * 0.22, sz * 0.22, 'brown')
            elif kind == 'rock':
                s.blob(cx, base, sz * 0.8, sz * 0.5, col)
    return s.image()


def ground(top, mid, dark, deco, seed, h=BH, y0=112):
    rnd = random.Random(seed)
    im = Image.new('RGBA', (BW, h), (0, 0, 0, 0))
    t, m, d = hexc(top), hexc(mid), hexc(dark)
    for x in range(BW):
        edge = y0 + (1 if (x // 6) % 3 == 0 else 0)
        for y in range(edge, h):
            c = t if y - edge < 3 else (m if y - edge < 14 else d)
            if y - edge >= 3 and (x * 13 + y * 7) % 23 == 0:
                c = d if c == m else m
            im.putpixel((x, y), c)
    for _ in range(22):
        x, y = rnd.randrange(BW), y0 + rnd.randrange(5, h - y0 - 2)
        im.putpixel((x, y), hexc(deco))
        im.putpixel(((x + 1) % BW, y), hexc(deco))
    return im


REGIONS = [
    dict(sky=('#7ec8f0', '#fff0c8'), far=('#9ad0a8', None), mid=('#6ab060', '#8ad070'), tk='flower', tc='yellow', td='#3e8a3e', g=('#8ad050', '#5aa03a', '#3e7a2e', '#f0e070')),
    dict(sky=('#5a9ad0', '#c8e8d0'), far=('#4a8a7a', None), mid=('#2e6a4a', '#3e8a5a'), tk='pine', tc='leaf', td='#3a2418', g=('#5ab048', '#3e8a3a', '#2a5a2a', '#c8a070')),
    dict(sky=('#5a7a8a', '#c0d8a8'), far=('#5a7a5a', None), mid=('#3e5a3e', '#4e7a4a'), tk='reed', tc='leaf', td='#3a2418', g=('#6a8a3a', '#4a6a3a', '#2e4a3a', '#7ad0c0')),
    dict(sky=('#1a1430', '#3a2e5a'), far=('#2e2848', None), mid=('#3e3458', '#4e4470'), tk='crystal', tc='crystal', td='#2a2a5a', g=('#6a6080', '#4a4260', '#2e2a40', '#7ab0ff')),
    dict(sky=('#3a1418', '#d0603a'), far=('#4a2428', None), mid=('#2e1e22', '#5a2a24'), tk='rock', tc='ash', td='#241e2a', g=('#5e4a4a', '#3e3034', '#241e22', '#ff7a1a')),
]


def region_layers(i):
    r = REGIONS[i]
    return {
        'sky': sky(*r['sky']),
        'far': ridge(i * 10 + 1, 78, 18, 2, r['far'][0], jag=(i == 4)),
        'mid': ridge(i * 10 + 2, 98, 12, 3, r['mid'][0], top_col=r['mid'][1], jag=(i == 3)),
        'deco': trees(i * 10 + 3, 112, r['tc'], r['td'], kind=r['tk'], size=16 if r['tk'] != 'flower' else 12, n=6),
        'ground': ground(*r['g'], seed=i * 10 + 4),
    }


# ---------- ícones (24x24) ----------
def icon(kind, ramp='metal'):
    s = Spr(24, 24)
    if kind == 'weapon':
        s.line(5, 19, 17, 7, R[ramp][3], 2)
        s.line(6, 19, 18, 7, R[ramp][1], 1)
        s.line(4, 15, 9, 20, R['gold'][2], 2)
        s.line(3, 21, 5, 19, R['wood'][1], 2)
        s.set(18, 5, R[ramp][3])
    elif kind == 'helm':
        s.blob(12, 13, 8, 7, ramp, clip=lambda x, y: y < 15)
        s.rect(4, 14, 20, 16, R[ramp][1])
        s.rect(11, 9, 12, 16, R[ramp][0])
        s.blob(12, 5, 2, 2.5, 'red')
    elif kind == 'armor':
        s.poly([(5, 5), (9, 4), (12, 7), (15, 4), (19, 5), (20, 12), (17, 13), (17, 20), (7, 20), (7, 13), (4, 12)], ramp)
        s.line(12, 8, 12, 19, R[ramp][1])
    elif kind == 'gloves':
        s.blob(11, 13, 6, 6, ramp)
        s.blob(17, 12, 2.5, 3, ramp)
        s.rect(7, 18, 15, 21, R[ramp][1])
    elif kind == 'boots':
        s.rect(7, 4, 13, 16, R[ramp][2])
        s.rect(7, 4, 8, 16, R[ramp][1])
        s.blob(13, 18, 7, 3.5, ramp)
        s.rect(6, 20, 20, 21, R[ramp][0])
    elif kind == 'neck':
        for a in range(200, 341, 10):
            s.set(12 + math.cos(math.radians(a)) * 8, 10 + math.sin(math.radians(a)) * -7 + 0, R['gold'][2])
        for a in range(0, 181, 12):
            s.set(12 + math.cos(math.radians(a)) * 8, 6 + math.sin(math.radians(a)) * 8, R['gold'][2])
        s.blob(12, 17, 4, 4.5, ramp)
        s.set(11, 15, '#ffffff')
    elif kind == 'ring':
        for a in range(0, 360, 8):
            s.set(12 + math.cos(math.radians(a)) * 7, 14 + math.sin(math.radians(a)) * 6, R['gold'][2 if a < 180 else 1])
            s.set(12 + math.cos(math.radians(a)) * 6, 14 + math.sin(math.radians(a)) * 5, R['gold'][1])
        s.blob(12, 7, 3.5, 3.5, ramp)
        s.set(11, 6, '#ffffff')
    elif kind == 'belt':
        s.rect(2, 10, 21, 15, R['brown'][2])
        s.rect(2, 10, 21, 10, R['brown'][3])
        s.rect(9, 8, 15, 17, R[ramp][2])
        s.rect(11, 10, 13, 15, R['brown'][1])
    elif kind == 'gold':
        s.blob(12, 12, 8, 8, 'gold')
        s.blob(12, 12, 5, 5, 'gold', flat=1)
        s.rect(11, 9, 12, 15, R['gold'][3])
    elif kind == 'seed':
        s.blob(12, 13, 6, 8.5, 'yellow')
        s.line(12, 6, 12, 20, R['yellow'][0])
        s.blob(10, 9, 1.5, 3, 'white', flat=3)
    elif kind == 'gem':
        s.poly([(5, 9), (9, 4), (15, 4), (19, 9), (12, 20)], 'crystal')
        s.line(5, 9, 19, 9, R['crystal'][3])
        s.line(9, 4, 12, 20, R['crystal'][1])
    elif kind == 'xp':
        s.poly([(12, 2), (15, 9), (22, 10), (17, 15), (18, 22), (12, 18), (6, 22), (7, 15), (2, 10), (9, 9)], 'yellow')
    elif kind == 'power':
        s.poly([(13, 2), (5, 14), (11, 14), (9, 22), (19, 9), (13, 9)], 'orange')
    elif kind == 'arrow':
        s.line(2, 12, 18, 12, R['wood'][3])
        s.poly([(17, 9), (22, 12), (17, 15)], 'metal')
        s.line(2, 10, 5, 12, R['red'][2])
        s.line(2, 14, 5, 12, R['red'][2])
    elif kind == 'orb':
        s.blob(12, 12, 6, 6, 'violet')
        s.blob(11, 11, 3, 3, 'pink', flat=3)
    s.outline()
    return s


def chest(lvl=1, open_=False):
    s = Spr(48, 40)
    wood = 'wood' if lvl < 4 else ('red' if lvl < 8 else 'purple')
    trim = 'metal' if lvl < 4 else 'gold'
    s.rect(6, 18, 41, 36, R[wood][2])
    s.rect(6, 31, 41, 36, R[wood][1])
    for x in (6, 23, 24, 41):
        s.rect(x, 18, x, 36, R[trim][1])
    s.rect(6, 18, 41, 19, R[trim][2])
    s.rect(6, 35, 41, 36, R[trim][1])
    if open_:
        s.poly([(6, 18), (9, 4), (44, 4), (41, 18)], wood)
        s.rect(7, 16, 40, 18, '#1c1426')
        for i in range(9):
            a = math.radians(200 + i * 18)
            s.line(24, 14, 24 + math.cos(a) * 22, 14 + math.sin(a) * 14, R['yellow'][3])
    else:
        s.blob(24, 18, 18, 11, wood, clip=lambda x, y: y < 18)
        s.rect(6, 15, 41, 17, R[trim][2])
        s.line(23, 7, 23, 17, R[trim][2])
        s.line(24, 7, 24, 17, R[trim][3])
    s.rect(21, 18, 26, 24, R['gold'][2])
    s.rect(23, 20, 24, 22, '#1c1426')
    s.outline()
    return s
