# Monstros (olhando para a esquerda, na direção do herói). Comuns em 48x48, Chefes em 64x64.
import math
from pix import Spr, R, eye


class K:
    # desenha com coordenadas na grade de 48 e escala k (Chefes usam k = 64/48)
    def __init__(self, s, k):
        self.s, self.k = s, k

    def blob(self, cx, cy, rx, ry, ramp, **kw):
        k = self.k
        clip = kw.pop('clip', None)
        if clip:
            kw['clip'] = lambda x, y: clip(x / k, y / k)
        self.s.blob(cx * k, cy * k, rx * k, ry * k, ramp, **kw)

    def line(self, x0, y0, x1, y1, c, w=1):
        k = self.k
        self.s.line(x0 * k, y0 * k, x1 * k, y1 * k, c, max(1, round(w * k)))

    def poly(self, pts, ramp, flat=None):
        self.s.poly([(x * self.k, y * self.k) for x, y in pts], ramp, flat)

    def px(self, x, y, c):
        k = self.k
        n = max(1, round(k))
        for dy in range(n):
            for dx in range(n):
                self.s.set(x * k + dx, y * k + dy, c)

    def eye(self, x, y, h=3, big=False, col='#1c1426'):
        k = self.k
        n = max(1, round(k))
        for dy in range(round(h * k)):
            for dx in range(n * (2 if big else 1)):
                self.s.set(x * k + dx, y * k + dy, col)
        self.s.set(x * k, y * k, '#ffffff')
        if k > 1.2:
            self.s.set(x * k + 1, y * k, '#ffffff')

    def brow(self, x, y, d=1):
        # sobrancelha brava
        self.line(x, y, x + 3, y + d, '#1c1426')


def mk(boss):
    s = Spr(64, 64) if boss else Spr(48, 48)
    return s, K(s, 64 / 48 if boss else 1)


def beetle(ramp='teal', horn=True, glow=None, boss=False):
    s, d = mk(boss)
    for i, lx in enumerate((14, 22, 30)):
        d.line(lx, 36, lx - 3, 43, R['black'][1], 1)
        d.line(lx + 2, 36, lx + 4, 43, R['black'][1], 1)
    d.blob(26, 31, 14, 10, ramp)
    d.line(26, 22, 26, 40, R[ramp][0])
    d.blob(22, 26, 4, 2.5, ramp, flat=3)
    if glow:
        for x, y in ((31, 28), (20, 33), (33, 35)):
            d.blob(x, y, 1.8, 1.8, glow, flat=3)
    d.blob(12, 33, 6.5, 5.5, 'black')
    if horn:
        d.poly([(8, 31), (4, 22), (11, 29)], 'black')
    d.eye(9, 31, 2)
    d.eye(13, 31, 2)
    d.brow(8, 29, 1)
    return s


def caterpillar(boss=False):
    s, d = mk(boss)
    for i, (x, y) in enumerate(((38, 37), (31, 36), (24, 35), (17, 34))):
        d.blob(x, y, 6, 6, 'slime')
        d.px(x - 1, y + 5, R['slime'][0])
        d.blob(x + 1, y - 4, 1.5, 1.2, 'yellow', flat=2)
    d.blob(11, 28, 8, 8, 'slime')
    d.line(8, 21, 5, 14, R['black'][1])
    d.line(13, 21, 15, 14, R['black'][1])
    d.blob(5, 14, 1.5, 1.5, 'red', flat=2)
    d.blob(15, 14, 1.5, 1.5, 'red', flat=2)
    d.eye(7, 26, 3, True)
    d.eye(12, 26, 3, True)
    d.blob(10, 32, 2.5, 1.5, 'red', flat=1)
    return s


def frog(ramp='green', spots=None, brave=True, boss=False):
    s, d = mk(boss)
    d.blob(32, 40, 6, 3.5, ramp, bias=-0.2)
    d.blob(25, 32, 15, 11, ramp)
    d.blob(22, 36, 9, 6, 'cream')
    d.blob(15, 21, 5, 5, ramp)
    d.blob(28, 21, 5, 5, ramp)
    d.blob(15, 21, 3, 3, 'white', flat=3)
    d.blob(28, 21, 3, 3, 'white', flat=3)
    d.blob(14, 21.5, 1.5, 2, 'black', flat=0)
    d.blob(27, 21.5, 1.5, 2, 'black', flat=0)
    if spots:
        for x, y in ((33, 27), (36, 32), (29, 26)):
            d.blob(x, y, 1.7, 1.7, spots, flat=2)
    if brave:
        d.line(11, 16, 17, 18, '#1c1426')
        d.line(24, 18, 30, 16, '#1c1426')
    d.line(11, 31, 24, 32, R[ramp][0])
    d.blob(14, 42, 4.5, 2.5, ramp, bias=-0.2)
    return s


def bird(ramp='black', beak='gold', boss=False, crest=None, flame=False, sleepy=False, bag=False):
    s, d = mk(boss)
    d.poly([(34, 30), (45, 27), (44, 36)], ramp)  # cauda
    d.line(22, 39, 21, 44, R['gold'][1], 1)
    d.line(28, 39, 28, 44, R['gold'][1], 1)
    d.blob(26, 31, 12, 10, ramp)
    d.blob(22, 33, 7, 6, ramp, bias=0.35)
    d.blob(18, 19, 9, 8, ramp)
    d.poly([(10, 18), (4, 21), (10, 23)], beak)
    if crest:
        for i in range(4):
            d.blob(19 + i * 1.5, 10 - i * 1.2, 2, 2.2, crest)
    if sleepy:
        d.line(12, 18, 15, 18, '#1c1426')
        d.line(18, 18, 21, 18, '#1c1426')
        d.blob(19, 9, 6, 3, 'blue', clip=lambda x, y: y < 11)
        d.blob(26, 7, 1.6, 1.6, 'white', flat=3)
    else:
        d.eye(13, 17, 2, False, '#c0182a' if boss else '#1c1426')
        d.eye(18, 17, 2, False, '#c0182a' if boss else '#1c1426')
        d.brow(11, 15, 1)
        d.brow(17, 16, -1)
    d.blob(30, 30, 7, 5, ramp, bias=-0.3)  # asa
    d.line(25, 33, 36, 31, R[ramp][0])
    if flame:
        for i in range(5):
            d.blob(36 + i, 28 - i * 1.5, 2, 2, 'lava')
    if bag:
        d.blob(38, 38, 5, 5, 'brown')
        d.px(36, 34, R['gold'][3])
        d.px(39, 33, R['gold'][2])
        d.px(37, 33, R['gold'][3])
    return s


def squirrel(boss=False):
    s, d = mk(boss)
    d.blob(36, 24, 8, 13, 'orange')
    d.blob(38, 16, 6, 6, 'orange')
    d.blob(24, 34, 10, 9, 'orange')
    d.blob(22, 36, 6, 5, 'cream')
    d.blob(18, 22, 8, 7.5, 'orange')
    d.blob(14, 13, 2.5, 3, 'orange')
    d.blob(22, 13, 2.5, 3, 'orange')
    d.line(10, 20, 26, 20, R['black'][0], 2)  # máscara de bandido
    d.px(13, 20, '#ffffff')
    d.px(19, 20, '#ffffff')
    d.px(14, 26, R['black'][0])
    d.blob(18, 43, 3, 2, 'orange', bias=-0.2)
    d.blob(26, 43, 3, 2, 'orange', bias=-0.2)
    d.blob(12, 33, 3.5, 3.5, 'brown')  # bolota roubada
    d.blob(12, 30, 3.5, 1.5, 'wood', flat=1)
    return s


def spider(boss=False):
    s, d = mk(boss)
    for i in range(4):
        y = 28 + i * 3
        d.line(18, y, 10 - i * 2, y - 5 + i, R['black'][2], 1)
        d.line(10 - i * 2, y - 5 + i, 6 - i * 2, y + 10, R['black'][1], 1)
        d.line(30, y, 38 + i * 2, y - 6 + i, R['black'][2], 1)
        d.line(38 + i * 2, y - 6 + i, 42 + i * 2, y + 10, R['black'][1], 1)
    d.blob(30, 27, 11, 10, 'violet')
    d.blob(31, 25, 3, 4, 'red', flat=2)
    d.blob(17, 31, 7, 6, 'violet')
    for x, y in ((13, 29), (17, 28), (15, 32), (19, 31)):
        d.px(x, y, '#ff5a5a')
    d.line(30, 17, 30, 8, '#eeeeee')
    return s


def badger(boss=False):
    s, d = mk(boss)
    d.blob(28, 33, 14, 10, 'grey')
    d.blob(14, 26, 10, 8, 'white')
    d.line(4, 25, 22, 22, R['black'][0], 2)
    d.line(4, 28, 22, 30, R['black'][0], 2)
    d.blob(17, 18, 3, 2.5, 'grey')
    d.blob(5, 27, 2, 2, 'black', flat=0)
    d.eye(10, 24, 2)
    d.px(9, 22, '#eeeeee')
    d.line(7, 22, 12, 22, '#eeeeee')  # sobrancelha branca de ancião
    d.blob(18, 42, 3.5, 2, 'black')
    d.blob(34, 42, 3.5, 2, 'black')
    d.line(6, 32, 5, 44, R['wood'][1], 2)  # bengala
    d.line(5, 32, 9, 31, R['wood'][2], 2)
    return s


def snail(boss=False):
    s, d = mk(boss)
    d.blob(22, 40, 17, 4, 'teal')
    d.blob(8, 32, 4, 8, 'teal')
    d.line(6, 24, 4, 17, R['teal'][1])
    d.line(10, 24, 12, 17, R['teal'][1])
    d.eye(3, 16, 2)
    d.eye(11, 16, 2)
    d.blob(26, 27, 12, 12, 'metal')
    d.blob(26, 27, 7, 7, 'grey')
    d.blob(26, 27, 3, 3, 'metal')
    for a in range(0, 360, 45):
        d.px(26 + math.cos(math.radians(a)) * 10, 27 + math.sin(math.radians(a)) * 10, R['metal'][0])
    return s


def dragonfly(boss=False):
    s, d = mk(boss)
    wing = [R['white'][2], R['crystal'][3]]
    for (x0, y0, x1, y1) in ((24, 22, 10, 10), (26, 22, 40, 10), (24, 24, 8, 18), (26, 24, 42, 18)):
        d.line(x0, y0, x1, y1, wing[0], 3)
        d.line(x0, y0 - 1, x1, y1 - 1, wing[1], 1)
    for i in range(6):
        d.blob(28 + i * 2.5, 26 + i * 1.5, 2.2, 2.2, 'teal')
    d.blob(22, 24, 4, 4, 'teal')
    d.blob(16, 24, 4.5, 4.5, 'teal')
    d.blob(14, 23, 2, 2.5, 'red', flat=2)
    d.blob(18, 22, 1.5, 2, 'red', flat=2)
    for x, y in ((8, 30), (12, 36), (5, 22)):
        d.px(x, y, R['yellow'][3])
        d.px(x + 1, y, R['yellow'][2])
    return s


def gator(boss=True):
    s, d = mk(boss)
    d.poly([(36, 36), (47, 30), (46, 40)], 'green')
    d.blob(28, 35, 14, 8, 'green')
    d.blob(26, 38, 9, 4, 'cream')
    d.blob(14, 30, 10, 6, 'green')
    d.blob(5, 33, 8, 3, 'green')
    for x in range(1, 12, 2):
        d.px(x, 35, '#ffffff')
    d.blob(12, 27, 3, 3, 'green')
    d.eye(11, 26, 2, False, '#c0182a')
    d.line(13, 25, 13, 29, R['gold'][2])  # monóculo
    d.line(13, 29, 15, 32, R['gold'][1])
    d.blob(18, 24, 6, 1.4, 'black')  # cartola
    d.blob(18, 20, 4, 4.5, 'black', clip=lambda x, y: y < 24)
    d.line(14, 22, 22, 22, R['red'][2])
    for x in range(20, 40, 4):
        d.px(x, 27, R['green'][0])
    d.blob(18, 43, 3, 2, 'green', bias=-0.2)
    d.blob(34, 43, 3, 2, 'green', bias=-0.2)
    return s


def bat(boss=False):
    s, d = mk(boss)
    for side in (-1, 1):
        cx = 24 + side * 12
        d.poly([(24, 22), (24 + side * 22, 14), (24 + side * 19, 22), (24 + side * 16, 20), (24 + side * 13, 27), (24, 28)], 'violet')
        d.line(24, 22, 24 + side * 22, 14, R['violet'][0])
    d.blob(24, 25, 7, 7, 'purple')
    d.poly([(18, 20), (19, 12), (22, 19)], 'purple')
    d.poly([(26, 19), (29, 12), (30, 20)], 'purple')
    d.eye(20, 23, 2, False, '#ffde3a')
    d.eye(26, 23, 2, False, '#ffde3a')
    d.px(22, 28, '#ffffff')
    d.px(26, 28, '#ffffff')
    return s


def mole(boss=False, crown=False):
    s, d = mk(boss)
    d.blob(26, 32, 14, 12, 'black', bias=0.25)
    d.blob(14, 30, 7, 6, 'black', bias=0.25)
    d.blob(7, 31, 3.5, 3, 'pink')
    d.px(10, 27, '#1c1426')
    d.px(10, 26, '#1c1426')
    d.line(4, 34, 1, 35, '#eeeeee')
    d.line(4, 36, 1, 38, '#eeeeee')
    d.blob(13, 40, 5, 3, 'pink')  # garras
    d.blob(30, 43, 5, 2, 'pink', bias=-0.2)
    if crown:
        d.poly([(18, 21), (20, 11), (24, 17), (27, 9), (30, 17), (34, 11), (36, 21)], 'gold')
        d.blob(27, 17, 1.6, 1.6, 'red', flat=2)
        d.blob(21, 18, 1.2, 1.2, 'crystal', flat=2)
        d.blob(33, 18, 1.2, 1.2, 'crystal', flat=2)
    else:
        d.blob(24, 21, 10, 6, 'yellow', clip=lambda x, y: y < 22)
        d.line(14, 22, 34, 22, R['yellow'][0], 1)
        d.blob(17, 18, 2.4, 2.4, 'white', flat=3)
        d.line(14, 22, 6, 25, R['yellow'][3])
    return s


def golem(boss=False):
    s, d = mk(boss)
    d.blob(14, 40, 5, 4, 'stone')
    d.blob(32, 40, 5, 4, 'stone')
    d.blob(23, 28, 13, 11, 'stone')
    d.blob(9, 29, 4.5, 6, 'stone')
    d.blob(37, 29, 4.5, 6, 'stone')
    d.poly([(20, 17), (24, 8), (28, 17)], 'crystal')
    d.poly([(30, 19), (35, 12), (34, 21)], 'crystal')
    d.eye(17, 26, 2, False, '#4ae0ff')
    d.eye(24, 26, 2, False, '#4ae0ff')
    d.line(18, 33, 27, 33, R['stone'][0])
    return s


def salamander(boss=False):
    s, d = mk(boss)
    d.line(30, 34, 46, 28, R['lava'][1], 4)
    d.line(31, 34, 46, 28, R['lava'][2], 1)
    d.blob(24, 34, 11, 6, 'orange')
    d.blob(11, 30, 7, 6, 'orange')
    d.eye(8, 27, 2, True)
    d.eye(13, 27, 2, True)
    d.line(5, 33, 12, 34, R['orange'][0])
    for x in range(18, 34, 4):
        d.blob(x, 28, 1.6, 2.5, 'lava', flat=3)
    d.blob(16, 40, 3, 2, 'orange', bias=-0.2)
    d.blob(30, 40, 3, 2, 'orange', bias=-0.2)
    return s


def dragon(boss=True):
    s, d = mk(boss)
    d.poly([(28, 22), (46, 4), (44, 16), (47, 18), (38, 28)], 'ash')
    d.line(28, 22, 46, 4, R['ash'][0])
    d.poly([(34, 36), (47, 40), (47, 44), (36, 41)], 'ash')
    d.blob(28, 33, 13, 10, 'ash')
    d.blob(24, 36, 8, 6, 'lava')
    for y in range(31, 42, 3):
        d.line(18, y, 30, y, R['lava'][1])
    d.blob(12, 22, 8, 7, 'ash')
    d.blob(5, 25, 5, 3.5, 'ash')
    d.poly([(11, 15), (8, 6), (15, 14)], 'stone')
    d.poly([(17, 16), (19, 7), (20, 17)], 'stone')
    d.eye(9, 20, 2, False, '#ff7a1a')
    d.eye(14, 20, 2, False, '#ff7a1a')
    d.brow(7, 18, 1)
    d.px(2, 24, R['lava'][3])
    for i in range(3):
        d.blob(1 - i * 0.5, 28 + i * 1.5, 1.5, 1.2, 'lava', flat=3)
    d.blob(20, 43, 4, 2.2, 'ash', bias=-0.2)
    d.blob(34, 43, 4, 2.2, 'ash', bias=-0.2)
    return s


# na mesma ordem de Data.REGIONS: 3 monstros e o Chefe por região
MOBS = [
    [lambda: beetle('teal'), caterpillar, lambda: frog('green', brave=True), lambda: bird('black', boss=True, bag=True)],
    [squirrel, spider, lambda: bird('brown', 'orange', sleepy=True), lambda: badger(boss=True)],
    [lambda: frog('blue', spots='yellow'), dragonfly, snail, lambda: gator(boss=True)],
    [bat, mole, golem, lambda: mole(boss=True, crown=True)],
    [salamander, lambda: beetle('lava', horn=False, glow='yellow'), lambda: bird('orange', 'yellow', crest='lava', flame=True), lambda: dragon(boss=True)],
]


def make(r, i):
    s = MOBS[r][i]()
    s.outline()
    return s
