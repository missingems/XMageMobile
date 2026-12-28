import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
import noise


def c(h):
    return common.rgb(h)


def save(array, name):
    data = (np.clip(array, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(data).save(common.work("tex", name + ".png"))


def walnut(name="walnut", w=2048, h=512, seed=3, dark="#22120A", mid="#4E2F1B", light="#7C5030"):
    warp = noise.fbm(h, w, 5, 3, seed, 5)
    slow = noise.fbm(h, w, 3, 2, seed + 9, 4)
    v = np.linspace(0, 1, h, endpoint=False, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
    rings = (v * 5 + warp * 2.0 + slow * 1.4) % 1.0
    line = noise.smooth(0.0, 0.55, rings) * (1 - noise.smooth(0.82, 1.0, rings))
    figure = noise.fbm(h, w, 4, 24, seed + 20, 4)
    fibre = noise.fbm(h, w, 40, 260, seed + 30, 3)
    tone = np.clip(line * 0.34 + (figure - 0.5) * 0.8 + (fibre - 0.5) * 0.55 + 0.33, 0, 1)
    colour = noise.ramp(tone, [(0, c(dark)), (0.45, c(mid)), (0.85, c(light)), (1.0, c("#94663C"))])
    pores = noise.smooth(0.70, 0.82, noise.value(h, w, 260, 420, seed + 40))
    colour *= (1 - 0.35 * pores)[..., None]
    height = 0.5 + (fibre - 0.5) * 0.5 - pores * 0.4 + (line - 0.5) * 0.12
    save(colour, name)
    save(np.repeat(height[..., None], 3, 2), name + "_height")


class Inlay:
    def __init__(self, w, h, width, depth, ss=2):
        self.w, self.h, self.width, self.depth, self.ss = w, h, width, depth, ss
        self.scale = w * ss / width
        self.image = Image.new("L", (w * ss, h * ss), 0)
        self.d = ImageDraw.Draw(self.image)

    def p(self, x, y):
        return ((x + self.width / 2) * self.scale, (self.depth / 2 - y) * self.scale)

    def line(self, points, width, value=255):
        self.d.line([self.p(*q) for q in points], fill=value, width=max(1, int(width * self.scale)), joint="curve")

    def ring(self, cx, cy, r, width, value=255, start=0.0, end=360.0):
        steps = max(24, int(abs(end - start) * 2))
        a = np.radians(np.linspace(start, end, steps + 1))
        self.line(list(zip(cx + np.cos(a) * r, cy + np.sin(a) * r)), width, value)

    def disc(self, cx, cy, r, value=255):
        x, y = self.p(cx, cy)
        k = r * self.scale
        self.d.ellipse([x - k, y - k, x + k, y + k], fill=value)

    def poly(self, points, value=255):
        self.d.polygon([self.p(*q) for q in points], fill=value)

    def star(self, cx, cy, r, points=4, inner=0.28, turn=0.0, value=255):
        out = []
        for i in range(points * 2):
            a = np.pi / 2 + turn + i * np.pi / points
            k = r if i % 2 == 0 else r * inner
            out.append((cx + np.cos(a) * k, cy + np.sin(a) * k))
        self.poly(out, value)

    def done(self):
        return np.asarray(self.image.resize((self.w, self.h), Image.LANCZOS), np.float32) / 255


RUNES = {"w": "#D9C58C", "u": "#3E7FB0", "b": "#6C5580", "r": "#B4452E", "g": "#4F8148"}


def glyph(ink, key, x, y, r):
    def at(points):
        return [(x + a * r, y + b * r) for a, b in points]

    if key == "w":
        ink.disc(x, y, r * 0.42)
        for k in range(8):
            a = np.pi / 4 * k
            left, right = a - 0.2, a + 0.2
            ink.poly(at([(np.cos(left) * 0.55, np.sin(left) * 0.55), (np.cos(a), np.sin(a)), (np.cos(right) * 0.55, np.sin(right) * 0.55)]))
    elif key == "u":
        t = np.linspace(0, 2 * np.pi, 80)
        ink.poly(at([(0.62 * np.sin(q) * np.sin(q / 2) ** 1.6, -0.1 + 0.95 * np.cos(q)) for q in t]))
    elif key == "b":
        ink.disc(x, y, r * 0.88)
        ink.disc(x + r * 0.42, y + r * 0.2, r * 0.74, 0)
    elif key == "r":
        ink.poly(at([(0, -0.95), (0.5, -0.72), (0.68, -0.25), (0.5, 0.2), (0.38, -0.02), (0.28, 0.45), (-0.05, 1.0), (-0.08, 0.5), (-0.38, 0.18), (-0.44, 0.36), (-0.68, -0.2), (-0.5, -0.72)]))
    else:
        t = np.linspace(0, np.pi, 30)
        side = [(0.6 * np.sin(q) ** 1.1, 0.95 * np.cos(q)) for q in t]
        ink.poly(at(side + [(-a, b) for a, b in reversed(side)]))
        ink.line(at([(0, 0.75), (0, -1.1)]), r * 0.1, 0)
        for h in (0.25, -0.15, -0.5):
            ink.line(at([(0, h - 0.2), (0.34, h + 0.1)]), r * 0.07, 0)
            ink.line(at([(0, h - 0.2), (-0.34, h + 0.1)]), r * 0.07, 0)


def carving(width, depth, w, h):
    lines = Inlay(w, h, width, depth)
    runes = {key: Inlay(w, h, width, depth) for key in RUNES}
    cx, cy, radius = 0.0, 0.45, 2.28
    seats = [(cx + np.cos(np.pi / 2 - k * 2 * np.pi / 5) * radius, cy + np.sin(np.pi / 2 - k * 2 * np.pi / 5) * radius) for k in range(5)]
    for r, t in ((radius + 0.2, 0.022), (radius - 0.2, 0.022), (radius - 0.27, 0.008), (radius + 0.27, 0.008)):
        lines.ring(cx, cy, r, t, 210)
    for k in range(5):
        lines.line([seats[k], seats[(k + 2) % 5]], 0.012, 120)
    for k in range(100):
        a = np.radians(k * 3.6)
        lines.line([(cx + np.cos(a) * (radius - 0.1), cy + np.sin(a) * (radius - 0.1)), (cx + np.cos(a + 0.035) * (radius + 0.1), cy + np.sin(a + 0.035) * (radius + 0.1))], 0.010, 130)
    for (x, y), key in zip(seats, RUNES):
        lines.disc(x, y, 0.44, 0)
        lines.ring(x, y, 0.42, 0.03, 235)
        lines.ring(x, y, 0.35, 0.008, 170)
        glyph(runes[key], key, x, y, 0.25)
    hx, hy = width / 2, depth / 2
    for inset, t, value in ((0.16, 0.026, 230), (0.225, 0.008, 160)):
        x, y = hx - inset, hy - inset
        cut = 0.34
        for sx in (-1, 1):
            lines.line([(sx * x, -y + cut), (sx * x, y - cut)], t, value)
            lines.line([(-x + cut, sx * y), (x - cut, sx * y)], t, value)
            for sy in (-1, 1):
                lines.line([(sx * x, sy * (y - cut)), (sx * (x - cut * 0.42), sy * (y - cut)), (sx * (x - cut), sy * (y - cut * 0.42)), (sx * (x - cut), sy * y)], t, value)
    for sx in (-1, 1):
        for sy in (-1, 1):
            lines.star(sx * (hx - 0.25), sy * (hy - 0.25), 0.12, 4, 0.3, value=235)
    return lines.done(), {key: ink.done() for key, ink in runes.items()}


def wood_panel():
    planks = Image.open(common.work("tex", "planks.png")).resize((1536, 1056), Image.LANCZOS)
    planks.point(lambda v: int(v * 0.8)).save(common.out("wood.jpg"), quality=82)


def table_surface(width=9.6, depth=6.6):
    w, h = 3072, int(3072 * depth / width)
    boards = 7
    colour = np.zeros((h, w, 3), np.float32)
    height = np.zeros((h, w), np.float32)
    rng = np.random.default_rng(7)
    edges = np.linspace(0, h, boards + 1).astype(int)
    for k in range(boards):
        top, bottom = edges[k], edges[k + 1]
        rows = bottom - top
        warp = noise.fbm(rows, w, 6, 2, 60 + k, 5)
        slow = noise.fbm(rows, w, 2, 1, 80 + k, 3)
        v = np.linspace(0, 1, rows, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
        rings = (v * 3.2 + warp * 1.7 + slow * 1.5 + rng.random()) % 1.0
        line = noise.smooth(0.0, 0.6, rings) * (1 - noise.smooth(0.84, 1.0, rings))
        fibre = noise.fbm(rows, w, 30, 70, 100 + k, 3)
        streak = noise.fbm(rows, w, 7, 26, 120 + k, 4)
        tone = np.clip(line * 0.3 + (streak - 0.5) * 0.6 + (fibre - 0.5) * 0.4 + 0.36 + rng.uniform(-0.06, 0.06), 0, 1)
        colour[top:bottom] = noise.ramp(tone, [(0, c("#1A110C")), (0.4, c("#35241A")), (0.75, c("#523A29")), (1.0, c("#6E523A"))])
        height[top:bottom] = 0.5 + (fibre - 0.5) * 0.35 + (line - 0.5) * 0.1
    seam = np.zeros((h, w), np.float32)
    for y in edges[1:-1]:
        seam[max(0, y - 3):y + 3] = 1
    seam = np.asarray(Image.fromarray((seam * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.2)), np.float32) / 255
    colour = noise.mix(colour, c("#0B0604"), np.clip(seam * 1.2, 0, 0.9))
    height -= seam * 0.5

    scratch = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(scratch)
    for _ in range(260):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        a = rng.normal(0.1, 0.7)
        length = rng.uniform(12, 170)
        d.line([(x, y), (x + np.cos(a) * length, y + np.sin(a) * length)], fill=int(rng.uniform(40, 150)), width=1)
    scratches = np.asarray(scratch, np.float32) / 255
    colour = noise.mix(colour, c("#8D6A47"), scratches * 0.25)
    height -= scratches * 0.08

    xs = np.linspace(-width / 2, width / 2, w, dtype=np.float32)
    ys = np.linspace(depth / 2, -depth / 2, h, dtype=np.float32)
    gx, gy = np.meshgrid(xs, ys)
    edge = np.minimum(width / 2 - np.abs(gx), depth / 2 - np.abs(gy))
    grime = (1 - noise.smooth(0.0, 0.7, edge)) * (0.5 + noise.fbm(h, w, 30, 22, 34, 4) * 0.7)
    colour = noise.mix(colour, c("#0E0806"), np.clip(grime * 0.6, 0, 1))

    save(colour, "planks")
    mask, runes = carving(width, depth, w, h)
    every = np.maximum(mask, np.max(np.stack(list(runes.values())), 0))
    groove = np.asarray(Image.fromarray((every > 0.04).astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(4.0)), np.float32) / 255
    wear = noise.fbm(h, w, 36, 26, 35, 5)
    present = mask * (1 - 0.6 * noise.smooth(0.58, 0.74, wear))
    colour = noise.mix(colour, c("#0C0604"), np.clip(groove - every, 0, 1) * 0.75)
    bronze = noise.ramp(noise.fbm(h, w, 50, 36, 36, 4), [(0.3, c("#5E4526")), (0.55, c("#8E6C3E")), (0.75, c("#B0905C"))])
    colour = colour + (bronze - colour) * (present * 0.85)[..., None]
    for key, ink in runes.items():
        colour = noise.mix(colour, c(RUNES[key]), ink * (0.75 - 0.35 * noise.smooth(0.55, 0.72, wear)))
    height += present * 0.03 - np.clip(groove - every, 0, 1) * 0.4
    metal = np.clip(present, 0, 1) * 0.6
    rough = 0.55 + (noise.fbm(h, w, 14, 10, 37, 4) - 0.5) * 0.3 - present * 0.15
    save(colour, "surface")
    save(np.repeat(metal[..., None], 3, 2), "surface_metal")
    save(np.repeat(rough[..., None], 3, 2), "surface_rough")
    save(np.repeat(np.clip(height, 0, 1)[..., None], 3, 2), "surface_height")


if __name__ == "__main__":
    for name in sys.argv[1:] or ["walnut", "table_surface", "wood_panel"]:
        globals()[name]()
