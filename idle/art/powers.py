# Ícones das Habilidades (24x24) e os Mascotes (32x32, olhando para a direita).
import math
from pix import Spr, R, eye


def skill_icon(kind):
    s = Spr(24, 24)
    if kind == 'spin':
        for i in range(28):
            a = i * 0.45
            r = 2 + i * 0.32
            s.set(12 + math.cos(a) * r, 12 + math.sin(a) * r, R['white'][3] if i % 3 else R['metal'][2])
            s.set(12 + math.cos(a) * r + 1, 12 + math.sin(a) * r, R['metal'][1])
        s.line(14, 10, 20, 4, R['metal'][3], 2)
    elif kind == 'acorn':
        s.blob(12, 14, 7, 7.5, 'brown')
        s.blob(12, 9, 8, 4, 'wood', clip=lambda x, y: y < 11)
        s.line(12, 3, 13, 6, R['wood'][0], 2)
        for a in range(0, 360, 60):
            s.set(12 + math.cos(math.radians(a)) * 11, 14 + math.sin(math.radians(a)) * 10, R['orange'][3])
    elif kind == 'heal':
        s.blob(12, 13, 7, 9, 'green')
        s.line(12, 5, 12, 21, R['green'][0])
        s.rect(15, 3, 21, 5, R['pink'][3])
        s.rect(17, 1, 19, 7, R['pink'][3])
    elif kind == 'fury':
        s.poly([(12, 2), (19, 12), (17, 21), (7, 21), (5, 12), (9, 9), (10, 14)], 'red')
        s.poly([(12, 9), (16, 15), (15, 20), (9, 20), (8, 15)], 'orange')
        s.poly([(12, 14), (14, 18), (10, 18)], 'yellow')
    elif kind == 'shell':
        s.poly([(4, 4), (20, 4), (20, 12), (12, 21), (4, 12)], 'teal')
        s.poly([(8, 7), (16, 7), (16, 12), (12, 16), (8, 12)], 'crystal')
        s.set(9, 8, '#ffffff')
    elif kind == 'stars':
        for (cx, cy, k) in ((8, 8, 1.0), (17, 12, 0.8), (10, 18, 0.7)):
            pts = []
            for i in range(10):
                a = -math.pi / 2 + i * math.pi / 5
                rr = (6 if i % 2 == 0 else 2.6) * k
                pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
            s.poly(pts, 'yellow')
    s.outline()
    return s


def pet(kind):
    s = Spr(32, 32)
    if kind == 'ladybug':
        s.blob(17, 20, 9, 7, 'red')
        s.line(17, 13, 17, 27, R['black'][0])
        for x, y in ((13, 18), (21, 18), (14, 23), (20, 23)):
            s.blob(x, y, 1.5, 1.5, 'black', flat=0)
        s.blob(25, 20, 4, 4, 'black')
        eye(s, 26, 19, 2)
        s.line(26, 16, 28, 12, R['black'][1])
    elif kind == 'bee':
        s.blob(12, 12, 5, 4, 'white', flat=3)
        s.blob(18, 11, 5, 4, 'white', flat=2)
        s.blob(15, 20, 8, 6.5, 'yellow')
        for x in (12, 16):
            s.line(x, 14, x, 26, R['black'][1], 2)
        s.blob(24, 18, 4.5, 4.5, 'yellow')
        eye(s, 25, 17, 2)
        s.line(7, 20, 4, 21, R['black'][1])
    elif kind == 'hedgehog':
        for i in range(7):
            a = math.radians(150 + i * 25)
            s.poly([(15 + math.cos(a) * 6, 20 + math.sin(a) * 5), (15 + math.cos(a) * 12, 20 + math.sin(a) * 11), (15 + math.cos(a + 0.3) * 6, 20 + math.sin(a + 0.3) * 5)], 'brown')
        s.blob(16, 21, 9, 6.5, 'brown')
        s.blob(23, 22, 5, 4.5, 'cream')
        s.set(28, 22, '#1c1426')
        eye(s, 24, 20, 2)
        s.blob(14, 28, 2, 1.5, 'cream')
        s.blob(21, 28, 2, 1.5, 'cream')
    elif kind == 'bunny':
        s.blob(18, 8, 2.5, 7, 'white')
        s.blob(22, 9, 2.5, 6.5, 'white')
        s.blob(18, 8, 1, 5, 'pink', flat=2)
        s.blob(14, 22, 8, 7, 'white')
        s.blob(21, 18, 6, 5.5, 'white')
        eye(s, 22, 17, 2)
        s.set(26, 19, R['pink'][1])
        s.blob(7, 21, 2.5, 2.5, 'white', flat=3)
    elif kind == 'fox':
        s.poly([(3, 18), (9, 14), (12, 22), (5, 26)], 'orange')
        s.set(3, 18, R['white'][3])
        s.blob(15, 21, 8, 6, 'orange')
        s.blob(16, 23, 4, 3, 'cream')
        s.blob(22, 16, 6, 5.5, 'orange')
        s.poly([(18, 12), (19, 6), (22, 11)], 'orange')
        s.poly([(23, 11), (26, 6), (26, 12)], 'orange')
        s.blob(26, 18, 3, 2.5, 'cream')
        s.set(29, 18, '#1c1426')
        eye(s, 23, 15, 2)
    elif kind == 'dragon':
        s.poly([(10, 14), (4, 4), (14, 10)], 'violet')
        s.poly([(14, 13), (12, 3), (19, 11)], 'violet')
        s.poly([(5, 24), (1, 28), (8, 26)], 'teal')
        s.blob(14, 21, 8, 6.5, 'teal')
        s.blob(15, 23, 4.5, 3.5, 'yellow')
        s.blob(22, 15, 6, 5.5, 'teal')
        s.poly([(20, 10), (21, 5), (23, 10)], 'yellow')
        eye(s, 23, 14, 2)
        s.set(27, 17, '#1c1426')
    s.outline()
    return s


SKILL_ICONS = ['spin', 'acorn', 'heal', 'fury', 'shell', 'stars']
PETS = ['ladybug', 'bee', 'hedgehog', 'bunny', 'fox', 'dragon']
