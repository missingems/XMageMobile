import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy

import common
import geo
import materials
import studio
import usdz

HALF_W, HALF_D, RADIUS = 4.8, 3.3, 0.42


def widen(n, offset):
    if offset <= 0.12:
        return offset
    far = max(0.0, n[1]) ** 2
    return 0.12 + (offset - 0.12) * (1.08 + 0.34 * far)


def tall(profile, factor=0.8):
    return [(o, h * factor if h > 0.03 else h) for o, h in profile]


def surface_material():
    g = materials.Graph("surface")
    uv = g.uv("grain")
    g.set("Base Color", g.image(common.work("tex", "surface.png"), uv, extension="EXTEND"))
    g.set("Metallic", g.image(common.work("tex", "surface_metal.png"), uv, data=True, extension="EXTEND"))
    g.set("Roughness", g.image(common.work("tex", "surface_rough.png"), uv, data=True, extension="EXTEND"))
    g.set("Specular IOR Level", 0.3)
    g.set("Normal", g.bump(g.image(common.work("tex", "surface_height.png"), uv, data=True, extension="EXTEND"), 0.6, 0.03))
    return g.material


def rivet(parts, at, z, radius, material, weight=2.0):
    profile = [(0.0, radius * 0.75), (radius * 0.6, radius * 0.62), (radius * 0.92, radius * 0.3), (radius, 0.0), (radius * 1.25, -0.02)]
    parts.append(geo.lathe("rivet", at, profile, material, segments=8, z=z, weight=weight))


def along(path, spacing, offset):
    pts = [(p[0] + n[0] * widen(n, offset), p[1] + n[1] * widen(n, offset)) for p, n in path]
    pts.append(pts[0])
    total = sum(math.dist(a, b) for a, b in zip(pts, pts[1:]))
    count = int(total / spacing)
    step, out, travelled, target = total / count, [], 0.0, 0.0
    for a, b in zip(pts, pts[1:]):
        length = math.dist(a, b)
        while length and target <= travelled + length and len(out) < count:
            t = (target - travelled) / length
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, math.atan2(b[1] - a[1], b[0] - a[0])))
            target += step
        travelled += length
    return out


def build():
    walnut = materials.wood("walnut", tint=(0.62, 0.56, 0.54), along=0.2, across=0.85, wear=0.35)
    walnut_dark = materials.wood("walnut_dark", tint=(0.4, 0.36, 0.36), offset=(0.3, 0.37))
    brass = materials.metal("brass", base="#7A5E38", rough=0.42, patina=0.7)
    brass_plate = materials.metal("brass_plate", base="#4A4038", rough=0.5, hammer=0.3, scale=13, patina=0.5)
    bead_brass = materials.metal("bead_brass", base="#8A6C42", rough=0.35, hammer=0.0, patina=0.6)

    path = geo.rounded_rect(HALF_W, HALF_D, RADIUS, corner=16, step=0.45)
    parts = [geo.fan("surface", path, surface_material(), weight=1.25, size=(HALF_W * 2, HALF_D * 2))]

    parts.append(geo.loft("bead", path, [(-0.012, -0.004), (0.0, 0.035), (0.025, 0.07), (0.06, 0.085), (0.095, 0.07), (0.12, 0.035), (0.13, 0.03)], brass, weight=1.3, scale=widen, chunk=3.2))
    rim = [(0.125, 0.03), (0.13, 0.13), (0.16, 0.22), (0.21, 0.28), (0.28, 0.305), (0.345, 0.3), (0.375, 0.255), (0.42, 0.245),
           (0.465, 0.255), (0.495, 0.31), (0.55, 0.35), (0.64, 0.375), (0.73, 0.365), (0.80, 0.325), (0.855, 0.25), (0.875, 0.14), (0.875, 0.02)]
    rim = tall(rim)
    parts.append(geo.loft("rim", path, rim, walnut, weight=1.1, scale=widen, chunk=3.0))
    parts.append(geo.loft("band", path, [(0.87, 0.035), (0.905, 0.02), (0.915, -0.05), (0.905, -0.12), (0.87, -0.135)], brass, weight=0.8, scale=widen, chunk=3.2))
    parts.append(geo.loft("apron", path, [(0.87, -0.13), (0.86, -0.3), (0.9, -0.34), (0.93, -0.42), (0.9, -0.5), (0.82, -0.54), (0.78, -0.75), (0.6, -0.8)], walnut_dark, weight=0.45, scale=widen, chunk=4.0))

    for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
        corner = (sx * (HALF_W - RADIUS), sy * (HALF_D - RADIUS))
        start = {(1, 1): 0, (-1, 1): 90, (-1, -1): 180, (1, -1): 270}[(sx, sy)]
        arm = []
        a0, a1 = math.radians(start), math.radians(start + 90)
        for k in range(5, 0, -1):
            n = (math.cos(a0), math.sin(a0))
            t = (-math.sin(a0), math.cos(a0))
            d = 0.95 * k / 5
            arm.append(((corner[0] + n[0] * RADIUS - t[0] * d, corner[1] + n[1] * RADIUS - t[1] * d), n))
        for i in range(17):
            a = a0 + (a1 - a0) * i / 16
            n = (math.cos(a), math.sin(a))
            arm.append(((corner[0] + n[0] * RADIUS, corner[1] + n[1] * RADIUS), n))
        for k in range(1, 6):
            n = (math.cos(a1), math.sin(a1))
            t = (-math.sin(a1), math.cos(a1))
            d = 0.95 * k / 5
            arm.append(((corner[0] + n[0] * RADIUS + t[0] * d, corner[1] + n[1] * RADIUS + t[1] * d), n))
        cap = [(0.15, 0.235), (0.17, 0.31), (0.23, 0.345), (0.29, 0.325), (0.50, 0.335), (0.56, 0.38), (0.65, 0.405), (0.74, 0.395), (0.82, 0.352), (0.88, 0.27), (0.905, 0.15), (0.93, 0.05), (0.95, -0.14), (0.9, -0.17)]
        cap = tall(cap)
        for offset, height in ((0.265, 0.325), (0.775, 0.378)):
            ridge = [(offset - 0.03, height), (offset - 0.018, height + 0.026), (offset, height + 0.034), (offset + 0.018, height + 0.026), (offset + 0.03, height)]
            parts.append(geo.loft("ridge", arm, tall(ridge), brass, weight=0.9, closed=False, scale=widen, chunk=9))
        parts.append(geo.loft("cap", arm, cap, brass_plate, weight=1.2, closed=False, scale=widen, chunk=9))
        for end in (arm[0], arm[-1]):
            trim = [(end[0], end[1])]
            t = (-end[1][1], end[1][0])
            sign = 1 if end is arm[0] else -1
            short = [((end[0][0] - t[0] * 0.04 * sign, end[0][1] - t[1] * 0.04 * sign), end[1]), ((end[0][0] + t[0] * 0.06 * sign, end[0][1] + t[1] * 0.06 * sign), end[1])]
            if sign < 0:
                short.reverse()
                short = [short[1], short[0]][::-1]
            lip = [(o, h + 0.022) for o, h in cap]
            parts.append(geo.loft("trim", short, lip, brass, weight=1.0, closed=False, scale=widen, chunk=9))
            for o, h in ((0.19, 0.39), (0.66, 0.475)):
                k = widen(end[1], o)
                at = (end[0][0] + end[1][0] * k + t[0] * 0.17 * sign, end[0][1] + end[1][1] * k + t[1] * 0.17 * sign)
                rivet(parts, at, h - 0.004, 0.047, bead_brass)

    return geo.join(parts, "Body")


def stage():
    studio.world(0.55)
    studio.sun((1.0, 0.76, 0.52), 1.9, 143, 38, angle=12)
    studio.sun((0.38, 0.6, 1.0), 0.8, 6, 26, angle=30)
    studio.lamp((1.0, 0.55, 0.22), 170, (-4.6, 2.5, 1.7), 0.25)
    studio.lamp((1.0, 0.8, 0.6), 80, (-1.8, 1.0, 4.5), 3.0, (-0.5, 0, 0))
    studio.lamp((0.36, 0.62, 1.0), 110, (6.6, -0.5, 2.4), 2.5, (3.0, 0, 0))
    bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, -0.82))
    floor = bpy.context.object
    floor.data.materials.append(materials.plain("floor", "#160D08", rough=0.8))
    floor.visible_camera = False


def game_camera(resolution=(2034, 1398)):
    return studio.camera(58, 40, 13.1, (0.0, -0.12, 0.0), resolution)


def main(mode):
    studio.init()
    table = build()
    stage()
    geo.pack([table], margin=0.0022)
    game_camera()
    table.data.calc_loop_triangles()
    print("TRIANGLES", len(table.data.loop_triangles))
    exposure = 1.0
    size = {"look": 0, "draft": 1024, "final": 4096}[mode]
    if mode == "look":
        game_camera((1356, 932))
        path = studio.render("table_look", 64)
        studio.post("over", path, common.work("shots", "table_look.png"), common.out("backdrop.heic"), exposure)
        return
    path = studio.render("table_beauty", 96 if mode == "draft" else 256)
    studio.post("over", path, common.work("shots", "table_beauty.png"), common.out("backdrop.heic"), exposure)
    baked = studio.bake(table, "table", size, size, 96 if mode == "draft" else 160, margin=8)
    texture = common.work("bake", "table.jpg")
    studio.post("solid", baked, texture, exposure, 90)
    usdz.write(common.out("table.usdz"), "table", [geo.data(table, "Body")], texture)
    for obj in list(bpy.context.scene.objects):
        if obj.type == "LIGHT":
            bpy.data.objects.remove(obj)
    studio.emissive(table, texture)
    check = studio.render("table_baked", 32, denoise=False)
    studio.post("flat", check, common.work("shots", "table_baked.png"), common.out("backdrop.heic"))


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "look")
