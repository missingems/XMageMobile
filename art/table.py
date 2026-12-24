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


def tall(profile, factor=1.18):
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
    walnut = materials.wood("walnut", tint=(0.95, 0.92, 0.9), along=0.2, across=0.85, wear=0.45)
    walnut_dark = materials.wood("walnut_dark", tint=(0.55, 0.5, 0.5), offset=(0.3, 0.37))
    walnut_light = materials.wood("walnut_light", tint=(1.25, 1.18, 1.1), along=0.3, across=0.8, offset=(0.1, 0.63), wear=0.7)
    brass = materials.metal("brass")
    brass_plate = materials.metal("brass_plate", base="#AC8038", rough=0.36, hammer=0.2, scale=13, patina=0.6)
    bead_brass = materials.metal("bead_brass", base="#C89C4E", rough=0.24, hammer=0.0, patina=0.5)

    path = geo.rounded_rect(HALF_W, HALF_D, RADIUS, corner=16, step=0.45)
    parts = [geo.fan("surface", path, surface_material(), weight=1.25, size=(HALF_W * 2, HALF_D * 2))]

    parts.append(geo.loft("bead", path, [(-0.012, -0.004), (0.0, 0.035), (0.025, 0.07), (0.06, 0.085), (0.095, 0.07), (0.12, 0.035), (0.13, 0.03)], brass, weight=1.3, scale=widen, chunk=3.2))
    rim = [(0.125, 0.03), (0.13, 0.13), (0.16, 0.22), (0.21, 0.28), (0.28, 0.305), (0.345, 0.3), (0.375, 0.255), (0.42, 0.245),
           (0.465, 0.255), (0.495, 0.31), (0.55, 0.35), (0.64, 0.375), (0.73, 0.365), (0.80, 0.325), (0.855, 0.25), (0.875, 0.14), (0.875, 0.02)]
    rim = tall(rim)
    parts.append(geo.loft("rim", path, rim, walnut, weight=1.1, scale=widen, chunk=3.0))
    parts.append(geo.loft("band", path, [(0.87, 0.035), (0.905, 0.02), (0.915, -0.05), (0.905, -0.12), (0.87, -0.135)], brass, weight=0.8, scale=widen, chunk=3.2))
    parts.append(geo.loft("apron", path, [(0.87, -0.13), (0.86, -0.3), (0.9, -0.34), (0.93, -0.42), (0.9, -0.5), (0.82, -0.54), (0.78, -0.75), (0.6, -0.8)], walnut_dark, weight=0.45, scale=widen, chunk=4.0))

    for x, y, angle in along(path, 0.155, 0.42):
        a, b = math.cos(angle), math.sin(angle)
        profile = [(0.0, 0.062), (0.038, 0.05), (0.058, 0.02), (0.06, -0.015)]
        bead = geo.lathe("carve", (0, 0), profile, walnut, segments=8, weight=1.0)
        for v in bead.data.vertices:
            u, w = v.co.x * 1.22, v.co.y * 0.95
            v.co.x, v.co.y = x + u * a - w * b, y + u * b + w * a
            v.co.z += 0.3
        parts.append(bead)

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

        diag = (sx * math.cos(math.radians(45)), sy * math.sin(math.radians(45)))
        reach = RADIUS + widen(diag, 0.55)
        centre = (corner[0] + diag[0] * reach, corner[1] + diag[1] * reach)
        parts.append(geo.lathe("boss_ring", centre, [(0.50, 0.555), (0.515, 0.60), (0.55, 0.625), (0.59, 0.605), (0.61, 0.55), (0.61, 0.43), (0.645, 0.405), (0.65, 0.24), (0.6, 0.15)], brass, segments=40, weight=1.1))
        parts.append(geo.lathe("boss_wood", centre, [(0.0, 0.585), (0.22, 0.585), (0.24, 0.57), (0.27, 0.585), (0.46, 0.58), (0.505, 0.555)], walnut_light, segments=40, weight=1.1))
        for i in range(8):
            a = math.pi / 8 + i * math.pi / 4
            rivet(parts, (centre[0] + math.cos(a) * 0.555, centre[1] + math.sin(a) * 0.555), 0.615, 0.03, bead_brass)
        parts.append(geo.star("boss_star", centre, 0.2, brass, points=4, inner=0.25, height=0.035, z=0.583, turn=math.radians(45), weight=1.2))

    for x, y, _ in along(path, 1.18, 0.71):
        near_corner = abs(x) > HALF_W - 0.95 and abs(y) > HALF_D - 0.95
        near_crest = y > 0 and abs(x) < 1.15
        if not near_corner and not near_crest:
            rivet(parts, (x, y), 0.43, 0.056, bead_brass)

    crest = (0.0, HALF_D + widen((0, 1), 0.55))
    plate = geo.lathe("crest", (0, 0), [(0.0, 0.53), (0.30, 0.53), (0.32, 0.51), (0.35, 0.535), (0.40, 0.56), (0.455, 0.54), (0.48, 0.485), (0.485, 0.34)], brass_plate, segments=40, weight=1.2)
    for v in plate.data.vertices:
        v.co.x, v.co.y = v.co.x * 1.35, v.co.y * 0.9 + crest[1]
    parts.append(plate)
    parts.append(geo.star("crest_star", crest, 0.36, bead_brass, points=8, inner=0.34, height=0.09, z=0.532, weight=1.6))
    parts.append(geo.lathe("crest_gem", crest, [(0.0, 0.66), (0.05, 0.645), (0.075, 0.61), (0.08, 0.575)], materials.plain("garnet", "#7A1A24", rough=0.08, coat=1.0), segments=16, weight=1.5))
    for side in (-1, 1):
        for k, (length, width, at) in enumerate(((0.44, 0.15, 0.92), (0.30, 0.11, 1.34), (0.17, 0.08, 1.63))):
            leaf = geo.lathe("wing", (0, 0), [(0.0, 0.535), (0.3, 0.525), (0.62, 0.50), (0.9, 0.465), (1.0, 0.43)], brass, segments=16, weight=0.5)
            for v in leaf.data.vertices:
                taper = 1.0 - 0.55 * max(0.0, v.co.x * side)
                v.co.x, v.co.y = side * at + v.co.x * length * 0.55, crest[1] + v.co.y * width * taper
            parts.append(leaf)
            rivet(parts, (side * at - side * length * 0.12, crest[1]), 0.53 - k * 0.006, width * 0.3, bead_brass)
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
