# Mini motor de pixel art procedural: formas com sombreado de luz, contorno e paletas próprias.
# Tudo é desenhado em baixa resolução (cada pixel conta) e salvo em PNG; o jogo amplia sem suavizar.
import math
from PIL import Image


def hexc(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


# rampas de cor (escuro -> claro). Paleta pensada junta para tudo combinar.
R = {
    'fur': ['#8a4a2a', '#c0703a', '#e39a52', '#f6c27a'],
    'cream': ['#c9a07a', '#e8c9a0', '#fbe6c4', '#fff6e4'],
    'pink': ['#c0586a', '#e8808c', '#f8a8b0', '#ffd0d4'],
    'metal': ['#4a5468', '#7a8aa4', '#b4c4d8', '#eef4fb'],
    'gold': ['#8a5a10', '#c98a1a', '#f0bf3a', '#fff08a'],
    'wood': ['#4a2c1a', '#7a4a2a', '#a8683a', '#c98a54'],
    'red': ['#6a1a24', '#a82a34', '#e04a4a', '#ff8a7a'],
    'green': ['#1e4a2a', '#2e7a3a', '#5cb04a', '#a8e070'],
    'leaf': ['#1a3a2a', '#2a5a34', '#3e8a3e', '#74c05a'],
    'blue': ['#1a2a5a', '#2a4a9a', '#4a7ae0', '#9ac0ff'],
    'purple': ['#2e1a4a', '#5a2a8a', '#8a4ac8', '#c08af0'],
    'black': ['#141020', '#2a2238', '#443a58', '#6a5e80'],
    'white': ['#9aa0b4', '#c8ccdc', '#eceef6', '#ffffff'],
    'yellow': ['#8a6a10', '#c8a020', '#f0d040', '#fff4a0'],
    'orange': ['#7a2a10', '#c0501a', '#f08030', '#ffb870'],
    'brown': ['#3a2418', '#5e3a26', '#8a5a3a', '#b88a5e'],
    'grey': ['#3a3a48', '#5e5e70', '#8a8aa0', '#bcbccc'],
    'stone': ['#3a3448', '#5a5068', '#827890', '#aea4bc'],
    'teal': ['#123a3a', '#1e6a64', '#36a89a', '#7ae0c8'],
    'crystal': ['#2a2a7a', '#4a5ad0', '#7ab0ff', '#d8f4ff'],
    'lava': ['#5a0a0a', '#c02a0a', '#ff7a1a', '#ffe060'],
    'ash': ['#241e2a', '#3e3446', '#5e5466', '#8a8090'],
    'violet': ['#3a1a3a', '#6a2a6a', '#a84aa0', '#e08ad8'],
    'slime': ['#2a5a1a', '#4a9a2a', '#7ad040', '#c8f88a'],
}
OUT = hexc('#1c1426')  # contorno


class Spr:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.p = [[None] * w for _ in range(h)]
        self.light = (-0.55, -0.7, 0.55)

    def set(self, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.p[y][x] = hexc(c) if isinstance(c, str) else c

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.p[y][x]
        return None

    def shade(self, ramp, nx, ny, bias=0.0):
        nz = math.sqrt(max(0.0, 1 - nx * nx - ny * ny))
        lx, ly, lz = self.light
        ln = math.sqrt(lx * lx + ly * ly + lz * lz)
        d = (nx * lx + ny * ly + nz * lz) / ln + bias
        cols = R[ramp] if isinstance(ramp, str) else ramp
        if d > 0.78:
            i = 3
        elif d > 0.35:
            i = 2
        elif d > -0.05:
            i = 1
        else:
            i = 0
        return cols[min(i, len(cols) - 1)]

    # elipse sombreada (bolha). clip(x, y) -> False pula o pixel
    def blob(self, cx, cy, rx, ry, ramp, clip=None, bias=0.0, flat=None):
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                nx = (x + 0.5 - cx) / max(rx, 0.5)
                ny = (y + 0.5 - cy) / max(ry, 0.5)
                if nx * nx + ny * ny <= 1.0:
                    if clip and not clip(x, y):
                        continue
                    c = R[ramp][flat] if flat is not None else self.shade(ramp, nx, ny, bias)
                    self.set(x, y, c)

    def rect(self, x0, y0, x1, y1, c):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                self.set(x, y, c)

    def line(self, x0, y0, x1, y1, c, w=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for i in range(n + 1):
            t = i / n
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            if w == 1:
                self.set(x, y, c)
            else:
                for dy in range(-(w // 2), w - w // 2):
                    for dx in range(-(w // 2), w - w // 2):
                        self.set(x + dx, y + dy, c)

    def poly(self, pts, ramp, flat=None):
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        cx, cy = sum(xs) / len(xs), sum(ys) / len(ys)
        rx = max(1, (max(xs) - min(xs)) / 2)
        ry = max(1, (max(ys) - min(ys)) / 2)
        for y in range(int(min(ys)), int(max(ys)) + 1):
            for x in range(int(min(xs)), int(max(xs)) + 1):
                if inside(pts, x + 0.5, y + 0.5):
                    c = R[ramp][flat] if flat is not None else self.shade(ramp, (x - cx) / rx * 0.8, (y - cy) / ry * 0.8)
                    self.set(x, y, c)

    def outline(self, c=OUT, inner=False):
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.p[y][x] is None:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        if self.get(x + dx, y + dy) is not None and self.get(x + dx, y + dy) != c:
                            add.append((x, y))
                            break
        for x, y in add:
            self.p[y][x] = c

    def flip(self):
        for row in self.p:
            row.reverse()
        return self

    def image(self, scale=1):
        im = Image.new('RGBA', (self.w, self.h), (0, 0, 0, 0))
        for y in range(self.h):
            for x in range(self.w):
                if self.p[y][x] is not None:
                    im.putpixel((x, y), self.p[y][x])
        if scale != 1:
            im = im.resize((self.w * scale, self.h * scale), Image.NEAREST)
        return im

    def paste(self, other, ox, oy):
        for y in range(other.h):
            for x in range(other.w):
                if other.p[y][x] is not None:
                    self.set(x + ox, y + oy, other.p[y][x])


def inside(pts, x, y):
    c = False
    j = len(pts) - 1
    for i in range(len(pts)):
        xi, yi = pts[i]
        xj, yj = pts[j]
        if ((yi > y) != (yj > y)) and (x < (xj - xi) * (y - yi) / (yj - yi + 1e-9) + xi):
            c = not c
        j = i
    return c


def eye(s, x, y, h=3, big=False, col='#1c1426'):
    # olho fofo: pupila escura com brilho
    for dy in range(h):
        s.set(x, y + dy, col)
        if big:
            s.set(x + 1, y + dy, col)
    s.set(x, y, '#ffffff')
    if big:
        s.set(x + 1, y + h - 1, '#5a5a80')
