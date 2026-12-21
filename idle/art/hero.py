# O herói: um hamster cavaleiro (olhando para a direita). Variantes por classe e quadros de animação.
import math
from pix import Spr, R, eye

W = H = 48


def weapon_sword(s, hx, hy, ang, metal='metal'):
    dx, dy = math.cos(ang), math.sin(ang)
    px, py = -dy, dx
    # cabo
    s.line(hx - dx * 3, hy - dy * 3, hx, hy, R['wood'][1], 2)
    # guarda
    s.line(hx + px * 3, hy + py * 3, hx - px * 3, hy - py * 3, R['gold'][2], 2)
    # lâmina
    for i in range(1, 15):
        x, y = hx + dx * (i + 1), hy + dy * (i + 1)
        s.set(x, y, R[metal][3] if i < 13 else R[metal][2])
        s.set(x + px, y + py, R[metal][2])
        s.set(x - px * 0.9, y - py * 0.9, R[metal][1])


def weapon_bow(s, hx, hy, draw=0):
    # arco vertical na frente do corpo
    for t in range(-9, 10):
        a = t / 9
        x = hx + 4 - 4 * a * a
        s.set(x, hy + t, R['wood'][2] if t < 0 else R['wood'][1])
        s.set(x + 1, hy + t, R['wood'][1])
    s.line(hx - draw, hy, hx + 1, hy - 9, '#eeeeee')
    s.line(hx - draw, hy, hx + 1, hy + 9, '#eeeeee')
    if draw:
        s.line(hx - draw, hy, hx + 9, hy, R['wood'][3])
        s.set(hx + 10, hy, R['metal'][3])
        s.set(hx + 9, hy - 1, R['metal'][2])
        s.set(hx + 9, hy + 1, R['metal'][2])


def weapon_staff(s, hx, hy, glow=False):
    s.line(hx, hy + 10, hx + 3, hy - 12, R['wood'][1], 2)
    s.blob(hx + 3.5, hy - 14, 3.2, 3.2, 'crystal' if not glow else 'yellow')
    s.set(hx + 2, hy - 16, '#ffffff')


def hero(cls='novice', frame='idle0'):
    s = Spr(W, H)
    bob = 1 if frame in ('idle1', 'walk1') else 0
    lean = 2 if frame == 'atk1' else (-1 if frame == 'atk0' else 0)
    ox = lean
    oy = bob
    # pés (andar alterna)
    fa = (frame == 'walk0') - (frame == 'walk1')
    s.blob(18 + ox - fa, 43, 3.5, 2.2, 'fur', bias=-0.2)
    s.blob(28 + ox + fa, 43, 3.5, 2.2, 'fur', bias=-0.2)
    # rabinho e corpo
    s.blob(12 + ox, 36 + oy, 2.5, 2, 'fur')
    s.blob(23 + ox, 34 + oy, 11, 9.5, 'fur')
    s.blob(25 + ox, 36 + oy, 7, 6, 'cream')
    # capa/armadura por classe
    if cls == 'warrior':
        s.blob(23 + ox, 33 + oy, 10.5, 8, 'metal', clip=lambda x, y: y >= 29 + oy and y <= 38 + oy)
        s.rect(15 + ox, 38 + oy, 31 + ox, 38 + oy, R['red'][2])
        s.set(23 + ox, 38 + oy, R['gold'][3])
    elif cls == 'archer':
        s.blob(22 + ox, 33 + oy, 10.5, 8, 'leaf', clip=lambda x, y: y >= 28 + oy and y <= 39 + oy and x < 22 + ox)
        s.line(15 + ox, 28 + oy, 31 + ox, 39 + oy, R['brown'][2], 2)
    elif cls == 'mage':
        s.blob(23 + ox, 35 + oy, 11, 8, 'purple', clip=lambda x, y: y >= 31 + oy)
        s.rect(15 + ox, 32 + oy, 31 + ox, 32 + oy, R['gold'][2])
    else:
        s.rect(14 + ox, 30 + oy, 32 + ox, 31 + oy, R['red'][2])  # lenço
        s.set(13 + ox, 32 + oy, R['red'][1])
        s.set(12 + ox, 33 + oy, R['red'][2])
    # cabeça
    hy = 19 + oy
    s.blob(16 + ox, hy - 9, 3.5, 3.5, 'fur')
    s.blob(31 + ox, hy - 9, 3.5, 3.5, 'fur')
    s.blob(16 + ox, hy - 9, 1.6, 1.6, 'pink', flat=1)
    s.blob(31 + ox, hy - 9, 1.6, 1.6, 'pink', flat=1)
    s.blob(24 + ox, hy, 12.5, 10.5, 'fur')
    s.blob(26 + ox, hy + 4, 8, 5, 'cream')
    # rosto
    eye(s, 21 + ox, hy - 1, 3, big=True)
    eye(s, 29 + ox, hy - 1, 3, big=True)
    if frame == 'hurt':
        for e, d in ((21, 1), (29, -1)):
            s.rect(e - 1 + ox, hy - 2, e + 2 + ox, hy + 2, R['fur'][2])
            s.set(e + ox + (0 if d > 0 else 1), hy - 1, '#1c1426')
            s.set(e + ox + (1 if d > 0 else 0), hy, '#1c1426')
            s.set(e + ox + (0 if d > 0 else 1), hy + 1, '#1c1426')
    s.set(19 + ox, hy + 3, R['pink'][2])
    s.set(18 + ox, hy + 3, R['pink'][2])
    s.set(32 + ox, hy + 3, R['pink'][2])
    s.set(33 + ox, hy + 3, R['pink'][2])
    s.set(25 + ox, hy + 2, R['pink'][0])
    s.set(26 + ox, hy + 2, R['pink'][0])
    s.set(24 + ox, hy + 4, '#6a3a2a')
    s.set(25 + ox, hy + 5, '#6a3a2a')
    s.set(26 + ox, hy + 5, '#6a3a2a')
    s.set(27 + ox, hy + 4, '#6a3a2a')
    # chapéu / elmo
    if cls == 'warrior':
        s.blob(24 + ox, hy - 5, 11.5, 7.5, 'metal', clip=lambda x, y: y <= hy - 4)
        s.rect(13 + ox, hy - 4, 35 + ox, hy - 3, R['metal'][1])
        s.rect(13 + ox, hy - 4, 35 + ox, hy - 4, R['metal'][2])
        for i in range(6):
            s.blob(22 + ox - i * 0.8, hy - 13 - i * 0.6, 2.2, 2, 'red')
    elif cls == 'archer':
        s.blob(24 + ox, hy - 4, 12.5, 8, 'leaf', clip=lambda x, y: y <= hy - 3)
        s.poly([(13 + ox, hy - 4), (9 + ox, hy - 1), (14 + ox, hy - 2)], 'leaf')
        s.line(31 + ox, hy - 10, 36 + ox, hy - 16, R['red'][2])
        s.line(32 + ox, hy - 10, 37 + ox, hy - 15, R['red'][3])
    elif cls == 'mage':
        s.poly([(11 + ox, hy - 4), (37 + ox, hy - 4), (27 + ox, hy - 21), (21 + ox, hy - 15)], 'purple')
        s.rect(11 + ox, hy - 5, 37 + ox, hy - 3, R['purple'][1])
        s.set(26 + ox, hy - 12, R['yellow'][3])
        s.set(22 + ox, hy - 9, R['yellow'][2])
        s.set(30 + ox, hy - 8, R['yellow'][3])
    else:
        s.blob(24 + ox, hy - 5, 10.5, 6, 'brown', clip=lambda x, y: y <= hy - 5)
        s.rect(13 + ox, hy - 5, 34 + ox, hy - 4, R['brown'][1])
    # mão de trás / arma
    hx, hyh = 34 + ox, 32 + oy
    if cls == 'archer':
        draw = 3 if frame == 'atk0' else 0
        weapon_bow(s, hx + 1, hyh - 2, draw)
        s.blob(hx - draw, hyh - 2, 2.2, 2.2, 'fur')
    elif cls == 'mage':
        weapon_staff(s, hx, hyh, glow=frame == 'atk1')
        s.blob(hx + 1, hyh - 1, 2.2, 2.2, 'fur')
    else:
        ang = {'atk0': -1.75, 'atk1': 0.25}.get(frame, -1.05)
        if frame == 'atk0':
            hx, hyh = 35 + ox, 27 + oy
        weapon_sword(s, hx, hyh, ang)
        s.blob(hx, hyh, 2.3, 2.3, 'fur')
        if frame == 'atk1':
            # rastro do golpe
            for t in range(10):
                a = -1.6 + t * 0.18
                s.set(hx + math.cos(a) * 16, hyh + math.sin(a) * 16, '#ffffff' if t > 3 else R['white'][2])
                s.set(hx + math.cos(a) * 15, hyh + math.sin(a) * 15, R['white'][2])
    if cls == 'warrior':
        # escudo
        s.blob(13 + ox, 33 + oy, 5, 6, 'red')
        s.blob(13 + ox, 33 + oy, 2, 2.5, 'gold')
    s.outline()
    return s


CLASSES = ['novice', 'warrior', 'archer', 'mage']
FRAMES = ['idle0', 'idle1', 'walk0', 'walk1', 'atk0', 'atk1', 'hurt']
