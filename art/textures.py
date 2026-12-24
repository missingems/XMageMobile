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


def astrolabe(width, depth, w, h):
    inlay = Inlay(w, h, width, depth)
    faint, soft, full = 105, 155, 235
    for r, t, value in ((2.86, 0.045, full), (2.62, 0.016, soft), (2.02, 0.012, faint), (1.94, 0.028, soft), (0.98, 0.014, faint), (0.34, 0.03, soft)):
        inlay.ring(0, 0, r, t, value)
    for i in range(144):
        a = np.radians(i * 2.5)
        long = i % 6 == 0
        r0, r1 = (2.64, 2.84) if long else (2.74, 2.84)
        inlay.line([(np.cos(a) * r0, np.sin(a) * r0), (np.cos(a) * r1, np.sin(a) * r1)], 0.024 if long else 0.010, soft if long else faint)
    for i in range(12):
        a = np.radians(i * 30 + 15)
        inlay.star(np.cos(a) * 2.32, np.sin(a) * 2.32, 0.11 if i % 2 else 0.075, turn=a, value=soft)
        b = np.radians(i * 30)
        inlay.disc(np.cos(b) * 2.32, np.sin(b) * 2.32, 0.022, faint)
    for i in range(8):
        a = np.radians(i * 45)
        reach = 1.82 if i % 2 == 0 else 1.25
        tip = (np.cos(a) * reach, np.sin(a) * reach)
        for side in (-1, 1):
            b = a + side * np.radians(22.5)
            root = (np.cos(b) * 0.36, np.sin(b) * 0.36)
            inlay.line([root, tip], 0.012, soft)
        inlay.poly([(0, 0), (np.cos(a + 0.39) * 0.36, np.sin(a + 0.39) * 0.36), tip], 80)
    inlay.star(0, 0, 0.27, 8, 0.45, value=soft)
    inlay.ring(0.0, 0.62, 1.55, 0.02, faint)
    inlay.ring(0.0, 0.62, 1.47, 0.008, faint)
    for i in range(36):
        a = np.radians(i * 10)
        inlay.line([(np.cos(a) * 1.47, 0.62 + np.sin(a) * 1.47), (np.cos(a) * 1.55, 0.62 + np.sin(a) * 1.55)], 0.008, faint)
    for side in (-1, 1):
        inlay.ring(side * 2.2, -1.5, 2.45, 0.010, 90, 40 if side > 0 else 68, 112 if side > 0 else 140)
        cx = side * 3.75
        inlay.ring(cx, 0, 0.62, 0.022, soft)
        inlay.ring(cx, 0, 0.50, 0.008, faint)
        inlay.star(cx, 0, 0.44, 4, 0.16, value=faint)
        inlay.star(cx, 0, 0.30, 4, 0.2, turn=np.pi / 4, value=faint)
        inlay.line([(side * 2.95, 0), (cx - side * 0.66, 0)], 0.012, faint)
    rng = np.random.default_rng(11)
    for _ in range(70):
        x, y = rng.uniform(-4.3, 4.3), rng.uniform(-2.85, 2.85)
        if np.hypot(x, y) < 3.05 or np.hypot(abs(x) - 3.75, y) < 0.8:
            continue
        if rng.random() < 0.35:
            inlay.star(x, y, rng.uniform(0.04, 0.09), value=soft)
        else:
            inlay.disc(x, y, rng.uniform(0.008, 0.018), soft)
    hx, hy = width / 2, depth / 2
    for inset, t, value in ((0.17, 0.05, full), (0.28, 0.014, soft)):
        x, y, r = hx - inset, hy - inset, 0.42
        inlay.line([(-x + r, y), (x - r, y)], t, value)
        inlay.line([(-x + r, -y), (x - r, -y)], t, value)
        inlay.line([(-x, -y + r), (-x, y - r)], t, value)
        inlay.line([(x, -y + r), (x, y - r)], t, value)
        for sx in (-1, 1):
            for sy in (-1, 1):
                start = {(1, 1): 180, (-1, 1): 270, (-1, -1): 0, (1, -1): 90}[(sx, sy)]
                inlay.ring(sx * x, sy * y, r, t, value, start, start + 90)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = sx * (hx - 0.44), sy * (hy - 0.44)
            inlay.star(cx - sx * 0.14, cy - sy * 0.14, 0.2, 4, 0.22, value=full)
            inlay.disc(cx - sx * 0.14, cy - sy * 0.14, 0.04, 150)
    for sy in (-1, 1):
        y = sy * (hy - 0.225)
        for k in (-1, 0, 1):
            inlay.star(k * 0.36, y, 0.11 if k == 0 else 0.06, value=full)
    return inlay.done()


def table_surface(width=9.6, depth=6.6):
    w, h = 3072, int(3072 * depth / width)
    mottle = noise.fbm(h, w, 7, 5, 21, 6, 0.6)
    cloud = noise.fbm(h, w, 3, 2, 22, 4)
    grit = noise.fbm(h, w, 420, 290, 23, 2)
    colour = noise.ramp(mottle * 0.7 + cloud * 0.3, [(0.25, c("#1F3A46")), (0.5, c("#31525C")), (0.78, c("#406570"))])
    colour = noise.mix(colour, c("#3C5A52"), noise.smooth(0.55, 0.8, noise.fbm(h, w, 6, 4, 24, 4)) * 0.45)
    colour *= (1 + (grit - 0.5) * 0.22)[..., None]
    first, second, cell = noise.worley(h, w, 13, 9, 25)
    vein = (1 - noise.smooth(0.0, 0.035, second - first)) * noise.smooth(0.55, 0.75, noise.fbm(h, w, 5, 4, 26, 4))
    colour = noise.mix(colour, c("#4E7074"), vein * 0.22)
    height = 0.5 + (mottle - 0.5) * 0.5 + (grit - 0.5) * 0.08

    scratch = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(scratch)
    rng = np.random.default_rng(31)
    for _ in range(420):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        a = rng.normal(0.35, 0.8)
        length = rng.uniform(12, 150)
        d.line([(x, y), (x + np.cos(a) * length, y + np.sin(a) * length)], fill=int(rng.uniform(40, 170)), width=1 if rng.random() < 0.85 else 2)
    scratches = np.asarray(scratch, np.float32) / 255

    xs = np.linspace(-width / 2, width / 2, w, dtype=np.float32)
    ys = np.linspace(depth / 2, -depth / 2, h, dtype=np.float32)
    gx, gy = np.meshgrid(xs, ys)
    edge = np.minimum(width / 2 - np.abs(gx), depth / 2 - np.abs(gy))
    centre = noise.smooth(0.4, 3.0, np.hypot(gx / 1.45, gy))
    colour = noise.mix(colour, c("#8AA6A2"), scratches * (0.16 + 0.22 * (1 - noise.smooth(0.2, 1.2, edge))))
    chips = noise.smooth(0.62, 0.70, noise.fbm(h, w, 90, 64, 33, 3)) * (1 - noise.smooth(0.02, 0.22, edge))
    colour = noise.mix(colour, c("#64807F"), chips * 0.6)
    height -= chips * 0.4 + scratches * 0.08
    grime = (1 - noise.smooth(0.0, 0.55, edge)) * (0.5 + noise.fbm(h, w, 30, 22, 34, 4) * 0.7)
    colour = noise.mix(colour, c("#16202A"), np.clip(grime * 0.55, 0, 1))

    mask = astrolabe(width, depth, w, h)
    groove = np.asarray(Image.fromarray((mask > 0.04).astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(3.0)), np.float32) / 255
    wear = noise.fbm(h, w, 36, 26, 35, 5)
    present = mask * (1 - 0.7 * noise.smooth(0.60, 0.74, wear)) * (0.5 + 0.5 * np.maximum(centre, noise.smooth(0.0, 0.4, 0.5 - edge)))
    brass = noise.ramp(noise.fbm(h, w, 50, 36, 36, 4), [(0.3, c("#8A6428")), (0.55, c("#C99A45")), (0.75, c("#E8C473"))])
    colour = noise.mix(colour, c("#1B2C33"), np.clip(groove - mask, 0, 1) * 0.55)
    colour = colour + (brass - colour) * present[..., None]
    height += present * 0.05 - np.clip(groove - mask, 0, 1) * 0.35
    metal = np.clip(present, 0, 1) * 0.85
    rough = 0.62 + (noise.fbm(h, w, 14, 10, 37, 4) - 0.5) * 0.3 - present * 0.28 - scratches * 0.15
    save(colour, "surface")
    save(np.repeat(metal[..., None], 3, 2), "surface_metal")
    save(np.repeat(rough[..., None], 3, 2), "surface_rough")
    save(np.repeat(np.clip(height, 0, 1)[..., None], 3, 2), "surface_height")


if __name__ == "__main__":
    for name in sys.argv[1:] or ["walnut", "table_surface"]:
        globals()[name]()
