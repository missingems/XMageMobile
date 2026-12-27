import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector

import common
import geo
import glaze
import materials
import studio
import usdz


def turned(profile, material, at=(0, 0, 0), segments=28, weight=1.0):
    obj = geo.lathe("turned", (0, 0), profile, material, segments=segments, weight=weight)
    obj.data.transform(Matrix.Translation(at))
    return obj


def ball(at, radius, material, scale=(1, 1, 1), rotate=(0, 0, 0), segments=20):
    n = max(6, segments // 2)
    profile = [(radius * math.sin(math.pi * i / n), radius * math.cos(math.pi * i / n)) for i in range(n + 1)]
    obj = geo.lathe("ball", (0, 0), profile, material, segments=segments)
    m = Matrix.Translation(at) @ (Matrix.Rotation(rotate[2], 4, "Z") @ Matrix.Rotation(rotate[1], 4, "Y") @ Matrix.Rotation(rotate[0], 4, "X")) @ Matrix.Diagonal((*scale, 1))
    obj.data.transform(m)
    return obj


def tube(points, radius, material, segments=10, taper=0.0):
    points = [Vector(p) for p in points]
    verts, faces, atlas = [], [], []
    length = 0.0
    lengths = [0.0]
    for a, b in zip(points, points[1:]):
        length += (b - a).length
        lengths.append(length)
    for i, p in enumerate(points):
        t = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        side = t.orthogonal().normalized() if i == 0 else (previous - t * previous.dot(t)).normalized()
        previous = side
        other = t.cross(side)
        r = radius * (1 - taper * lengths[i] / length)
        for k in range(segments):
            a = 2 * math.pi * k / segments
            verts.append(tuple(p + (side * math.cos(a) + other * math.sin(a)) * r))
    around = 2 * math.pi * radius
    for i in range(len(points) - 1):
        for k in range(segments):
            j = (k + 1) % segments
            faces.append((i * segments + k, i * segments + j, (i + 1) * segments + j, (i + 1) * segments + k))
            u0, u1 = k / segments * around, (k + 1) / segments * around
            atlas.append([(u0, lengths[i]), (u1, lengths[i]), (u1, lengths[i + 1]), (u0, lengths[i + 1])])
    for end, ring in ((0, range(segments)), (len(points) - 1, range(segments))):
        face = [end * segments + k for k in ring]
        if end == 0:
            face.reverse()
        faces.append(tuple(face))
        atlas.append([(math.cos(2 * math.pi * k / segments) * radius + 9 + end, math.sin(2 * math.pi * k / segments) * radius) for k in range(segments)])
    return geo.mesh_object("tube", verts, faces, atlas, atlas, material)


def brass():
    return materials.metal("brass", rough=0.26, hammer=0.06, patina=0.75)


def walnut():
    return materials.wood("walnut", along=0.4, across=1.2, wear=0.7)


def bell():
    b, w = brass(), walnut()
    bronze = materials.metal("bellbronze", base="#D09A45", bright="#FFE9B0", dark="#4A2C10", rough=0.18, hammer=0.0, patina=0.55)
    body = [turned([(0, 0.11), (0.27, 0.11), (0.31, 0.09), (0.33, 0.04), (0.32, 0.0)], w)]
    for x in (-0.25, 0.25):
        body.append(tube([(x, 0, 0.09), (x, 0, 0.45), (x * 0.96, 0, 0.58), (x * 0.74, 0, 0.66), (x * 0.3, 0, 0.71), (0, 0, 0.72)], 0.03, b))
        body.append(turned([(0, 0.05), (0.05, 0.04), (0.06, 0.0)], b, (x, 0, 0.1)))
    body.append(ball((0, 0, 0.755), 0.042, b))
    swing = [turned([(0, 0.66), (0.06, 0.65), (0.11, 0.61), (0.135, 0.52), (0.145, 0.40), (0.17, 0.33), (0.215, 0.285), (0.22, 0.26), (0.195, 0.255), (0.17, 0.27), (0.0, 0.27)], bronze, segments=32),
             turned([(0.14, 0.428), (0.154, 0.44), (0.148, 0.465), (0.136, 0.465)], b, segments=32),
             tube([(0, 0, 0.65), (0, 0, 0.71)], 0.022, b),
             ball((0, 0, 0.235), 0.048, b)]
    return {"Body": (body, (0, 0, 0)), "Swing": (swing, (0, 0, 0.71))}


def candle():
    b = brass()
    wax = materials.Graph("wax")
    wax.set("Base Color", wax.mix(common.linear("#F1E2BC"), common.linear("#D9BF8A"), wax.range(wax.noise(7, 5), 0.35, 0.7)))
    wax.set("Roughness", 0.4)
    wax.set("Coat Weight", 0.3)
    wax.set("Emission Color", (*common.linear("#FF9A3C"), 1))
    height = wax.node("ShaderNodeSeparateXYZ")
    wax.link(wax.position(), height.inputs[0])
    wax.set("Emission Strength", wax.range(height.outputs["Z"], 0.2, 0.5, 0.02, 0.45))
    body = [turned([(0, 0.05), (0.22, 0.05), (0.27, 0.065), (0.31, 0.105), (0.335, 0.11), (0.345, 0.085), (0.31, 0.04), (0.2, 0.0)], b, segments=36)]
    body.append(tube([(0.3, -0.02, 0.07), (0.4, -0.02, 0.09), (0.45, -0.02, 0.16), (0.42, -0.02, 0.23), (0.34, -0.02, 0.22), (0.31, -0.02, 0.15), (0.32, -0.02, 0.1)], 0.026, b))
    body.append(turned([(0, 0.44), (0.07, 0.425), (0.12, 0.445), (0.145, 0.465), (0.158, 0.44), (0.15, 0.3), (0.148, 0.09), (0.19, 0.055), (0.2, 0.045)], wax.material))
    for a, drop, r in ((0.3, 0.16, 0.034), (1.9, 0.09, 0.028), (3.5, 0.24, 0.032), (4.5, 0.12, 0.03), (5.6, 0.19, 0.026)):
        x, y = math.cos(a) * 0.148, math.sin(a) * 0.148
        body.append(tube([(x * 0.97, y * 0.97, 0.455), (x * 1.04, y * 1.04, 0.45 - drop * 0.5), (x * 1.03, y * 1.03, 0.45 - drop)], r * 0.8, wax.material, 8))
        body.append(ball((x * 1.04, y * 1.04, 0.45 - drop), r, wax.material, (1, 1, 1.25), segments=12))
    body.append(tube([(0, 0, 0.43), (0.005, 0, 0.485), (0.018, 0, 0.505)], 0.012, materials.plain("wick", "#23140C", rough=0.8), 8))
    flame = materials.Graph("flame")
    z = flame.node("ShaderNodeSeparateXYZ")
    flame.link(flame.position(), z.inputs[0])
    hue = flame.mix(common.linear("#FFF3B0"), common.linear("#FF6A1A"), flame.range(z.outputs["Z"], 0.53, 0.7))
    hue = flame.mix(common.linear("#4A7BFF"), hue, flame.range(z.outputs["Z"], 0.495, 0.53))
    flame.set("Base Color", (0, 0, 0, 1))
    flame.set("Specular IOR Level", 0.0)
    flame.set("Emission Color", hue)
    flame.set("Emission Strength", 1.4)
    fire = [turned([(0, 0.72), (0.018, 0.68), (0.045, 0.62), (0.062, 0.565), (0.056, 0.525), (0.032, 0.498), (0, 0.492)], flame.material, segments=20, weight=1.5)]
    return {"Body": (body, (0, 0, 0)), "Flame": (fire, (0, 0, 0.495))}


def leaf(base, direction, length, width, lift, material, rib):
    n = 12
    verts, faces, atlas = [], [], []
    d = Vector((math.cos(direction), math.sin(direction), 0))
    side = Vector((-d.y, d.x, 0))
    spine = []
    for i in range(n + 1):
        t = i / n
        centre = Vector(base) + d * (length * t) + Vector((0, 0, lift * math.sin(t * math.pi * 0.7)))
        spine.append(tuple(centre + Vector((0, 0, 0.008))))
        w = width * math.sin(math.pi * min(0.98, t * 0.92 + 0.04)) ** 0.8 * (1 - t * 0.25)
        for k, fold in ((-1, 0.35), (-0.5, 0.1), (0, -0.06), (0.5, 0.1), (1, 0.35)):
            verts.append(tuple(centre + side * (k * w) + Vector((0, 0, fold * w * 0.8))))
    for i in range(n):
        for k in range(4):
            a = i * 5 + k
            faces.append((a, a + 5, a + 6, a + 1))
            atlas.append([(i / n * length, k * width / 2), ((i + 1) / n * length, k * width / 2), ((i + 1) / n * length, (k + 1) * width / 2), (i / n * length, (k + 1) * width / 2)])
    return [geo.mesh_object("leaf", verts, faces, atlas, atlas, material), tube(spine[:-1], 0.011, rib, 6, taper=0.8)]


def sprout():
    b = brass()
    clay = glaze.stone("terracotta", "#B7603A", "#843A22", "#D98E62", rough=0.65, pits=0.25, scale=1.4)
    band = glaze.enamel("band", "#2C7A80", "#123F47", rough=0.15, mottle=8, amount=0.8)
    soil = glaze.stone("soil", "#3A2415", "#1A0E07", "#6B4A2C", rough=0.95, pits=1.0, scale=3)
    green = glaze.enamel("leaf", "#6DB53C", "#2F6A1E", rough=0.32, mottle=5, amount=0.75)
    young = glaze.enamel("young", "#A8D84C", "#5C9A26", rough=0.3, mottle=7, amount=0.6)
    stem = materials.plain("stem", "#5C8A2C", rough=0.45)
    body = [turned([(0.19, 0.315), (0.225, 0.33), (0.265, 0.33), (0.28, 0.305), (0.275, 0.25), (0.245, 0.235), (0.215, 0.07), (0.19, 0.04), (0.15, 0.03), (0.0, 0.0)], clay, segments=32),
            turned([(0.239, 0.19), (0.246, 0.18), (0.235, 0.115), (0.226, 0.105)], band, segments=32),
            turned([(0, 0.325), (0.1, 0.315), (0.2, 0.29), (0.215, 0.27)], soil),
            turned([(0, 0.0), (0.25, 0.0)], clay)]
    body[-1].data.transform(Matrix.Translation((0, 0, 0.001)))
    for i in range(10):
        a = i * 2 * math.pi / 10
        body.append(ball((math.cos(a) * 0.238, math.sin(a) * 0.238, 0.148), 0.017, b, segments=8))
    top = (0.02, 0.0, 0.56)
    leaves = [tube([(0, 0, 0.29), (-0.02, 0, 0.38), (0.0, 0.0, 0.47), top], 0.028, stem, taper=0.4)]
    leaves += leaf((0.0, 0.0, 0.50), math.radians(196), 0.33, 0.13, 0.09, green, stem)
    leaves += leaf((0.01, 0.0, 0.53), math.radians(-12), 0.36, 0.14, 0.12, green, stem)
    leaves += leaf((0.0, 0.0, 0.43), math.radians(78), 0.22, 0.085, 0.1, young, stem)
    leaves.append(ball((0.022, 0, 0.6), 0.052, young, (1, 1, 1.35)))
    leaves.append(ball((0.022, 0, 0.665), 0.02, glaze.enamel("bud", "#FF7A8A", "#C9304A", amount=0.5), segments=12))
    return {"Body": (body, (0, 0, 0)), "Leaves": (leaves, (0, 0, 0.31))}


def hourglass():
    b, w = brass(), walnut()
    glass = materials.Graph("glass")
    z = glass.node("ShaderNodeSeparateXYZ")
    glass.link(glass.position(), z.inputs[0])
    height = z.outputs["Z"]
    lower = glass.math("MULTIPLY", glass.range(height, 0.265, 0.25), 1.0)
    upper = glass.math("MULTIPLY", glass.range(height, 0.43, 0.445), glass.range(height, 0.55, 0.535))
    sand = glass.math("MINIMUM", glass.math("ADD", lower, upper), 1.0)
    grain = glass.mix(common.linear("#E8A83E"), common.linear("#FFD576"), glass.range(glass.noise(40, 2), 0.35, 0.65))
    hue = glass.mix(common.linear("#8FC4CE"), grain, sand)
    glass.set("Base Color", hue)
    glass.set("Roughness", 0.04)
    glass.set("Coat Weight", 1.0)
    glass.set("Emission Color", hue)
    glass.set("Emission Strength", 0.16)
    body = [turned([(0, 0.045), (0.24, 0.045), (0.27, 0.03), (0.28, 0.0)], b, segments=32)]
    frame = []
    for z0, z1 in ((0.05, 0.125), (0.645, 0.72)):
        frame.append(turned([(0, z1), (0.22, z1), (0.25, z1 - 0.012), (0.255, z0 + 0.012), (0.23, z0), (0, z0)], w, segments=32))
    frame.append(turned([(0.2, 0.721), (0.215, 0.738), (0.235, 0.721)], b, segments=32))
    frame.append(turned([(0, 0.75), (0.05, 0.738), (0.065, 0.72)], b))
    for i in range(3):
        a = math.radians(90 + i * 120)
        x, y = math.cos(a) * 0.205, math.sin(a) * 0.205
        frame.append(tube([(x, y, 0.12), (x, y, 0.65)], 0.02, b))
        for zz in (0.2, 0.385, 0.57):
            frame.append(ball((x, y, zz), 0.033, b, (1, 1, 0.75), segments=10))
    bulb = [(0, 0.645), (0.09, 0.64), (0.148, 0.6), (0.16, 0.54), (0.138, 0.475), (0.08, 0.425), (0.03, 0.4), (0.024, 0.385), (0.03, 0.37), (0.08, 0.345), (0.138, 0.295), (0.16, 0.23), (0.148, 0.17), (0.09, 0.13), (0, 0.125)]
    frame.append(turned(bulb, glass.material, segments=28))
    frame.append(turned([(0.026, 0.403), (0.042, 0.385), (0.026, 0.367)], b))
    return {"Body": (body, (0, 0, 0)), "Glass": (frame, (0, 0, 0.385))}


def coins():
    gold = materials.metal("gold", base="#E4B24A", bright="#FFF2BC", dark="#6A430F", rough=0.24, hammer=0.08, patina=0.65)
    silver = materials.metal("silver", base="#B8BEC6", bright="#FFFFFF", dark="#3A3A48", rough=0.28, hammer=0.1)

    def coin(x, y, z, material, r=0.165, tilt=(0.0, 0.0), turn=0.0):
        h = 0.048
        parts = [turned([(0, h * 0.66), (r * 0.2, h * 0.9), (r * 0.3, h * 0.68), (r * 0.66, h * 0.68), (r * 0.7, h * 0.88), (r * 0.76, h * 0.7), (r * 0.84, h * 0.68), (r * 0.88, h), (r * 0.98, h * 0.94), (r, h * 0.7), (r, h * 0.12), (r * 0.94, 0.0), (0, 0.0)], material, segments=28)]
        for i in range(4):
            a = turn + i * math.pi / 2
            parts.append(ball((math.cos(a) * r * 0.48, math.sin(a) * r * 0.48, h * 0.68), r * 0.09, material, (1, 1, 0.5), segments=8))
        m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(tilt[1], 4, "Y") @ Matrix.Rotation(tilt[0], 4, "X")
        for p in parts:
            p.data.transform(m)
        return parts

    body = []
    step = 0.05
    for i in range(5):
        body += coin(-0.08 + math.sin(i * 2.3) * 0.014, 0.05 + math.cos(i * 1.7) * 0.012, i * step, gold if i != 2 else silver, turn=i * 0.4)
    for i in range(2):
        body += coin(0.19 + i * 0.008, -0.11, i * step, gold if i else silver, 0.14, turn=i)
    body += coin(-0.22, -0.2, 0.0, gold, 0.12, turn=0.7)
    body += coin(0.27, 0.12, 0.07, gold, 0.13, tilt=(0.0, -0.6))
    out = {"Body": (body, (0, 0, 0))}
    z = 5 * step
    for i, (dx, dy) in enumerate(((0.012, -0.006), (-0.008, 0.012), (0.016, 0.004))):
        out[f"Coin{i + 1}"] = (coin(-0.08 + dx, 0.05 + dy, z + i * step, gold, turn=0.3 + i), (-0.08 + dx, 0.05 + dy, z + i * step + step / 2))
    return out


def beetle():
    b = brass()
    shell = glaze.enamel("shell", "#1F9C98", "#0C3F56", rough=0.1, mottle=4, amount=0.9)
    dark = materials.metal("gunmetal", base="#6E5A44", bright="#D9C096", dark="#17110C", rough=0.36, hammer=0.1)
    cheek = glaze.enamel("cheek", "#FF7A6A", "#D9463C", amount=0.4)
    lid = materials.plain("lash", "#1A0F08", rough=0.4)
    body = [ball((0, 0.03, 0.17), 0.22, b, (0.95, 1.18, 0.58), segments=28), ball((0, -0.245, 0.185), 0.125, dark, (1.15, 0.95, 0.9), segments=24)]
    for x in (-0.062, 0.062):
        body.append(ball((x, -0.332, 0.222), 0.05, b, (1, 0.75, 1), segments=16))
        body.append(tube([(x - 0.036, -0.37, 0.228), (x - 0.018, -0.376, 0.214), (x, -0.378, 0.21), (x + 0.018, -0.376, 0.214), (x + 0.036, -0.37, 0.228)], 0.008, lid, 6))
        body.append(ball((x * 1.7, -0.342, 0.17), 0.021, cheek, (1, 0.5, 0.75), segments=10))
        s = 1 if x > 0 else -1
        body.append(tube([(s * 0.05, -0.3, 0.27), (s * 0.085, -0.35, 0.36), (s * 0.15, -0.37, 0.39), (s * 0.19, -0.35, 0.37)], 0.012, dark, 8))
        body.append(ball((s * 0.19, -0.35, 0.37), 0.028, b, segments=12))
        for k, (y, reach, forward) in enumerate(((-0.11, 0.33, -0.09), (0.06, 0.36, 0.01), (0.21, 0.33, 0.1))):
            body.append(tube([(s * 0.16, y, 0.14), (s * 0.27, y + forward * 0.4, 0.17), (s * reach, y + forward, 0.022)], 0.028, dark, 8, taper=0.3))
            body.append(ball((s * reach, y + forward, 0.024), 0.033, b, (1.2, 1.2, 0.7), segments=12))
    out = {"Body": (body, (0, 0, 0))}
    for side, name in ((-1, "WingL"), (1, "WingR")):
        wing = []
        verts, faces, atlas = [], [], []
        nu, nv = 14, 10
        for i in range(nu + 1):
            t = i / nu
            y = -0.14 + t * 0.44
            half = 0.235 * math.sin(math.pi * (0.24 + t * 0.72)) ** 0.75
            for k in range(nv + 1):
                a = math.radians(90 * k / nv)
                x = side * (0.006 + half * math.sin(a))
                z = 0.19 + (0.15 * math.cos(a) ** 0.8 if k < nv else 0.0) * (0.45 + 0.55 * math.sin(math.pi * (0.16 + t * 0.78)))
                verts.append((x, y, z))
        for i in range(nu):
            for k in range(nv):
                p = i * (nv + 1) + k
                f = (p, p + nv + 1, p + nv + 2, p + 1)
                faces.append(f if side < 0 else f[::-1])
                uv = [(i * 0.03, k * 0.03), ((i + 1) * 0.03, k * 0.03), ((i + 1) * 0.03, (k + 1) * 0.03), (i * 0.03, (k + 1) * 0.03)]
                atlas.append(uv if side < 0 else uv[::-1])
        wing.append(geo.mesh_object(name, verts, faces, atlas, atlas, shell))
        for k, radius in ((0, 0.012), (nv, 0.015)):
            wing.append(tube([verts[i * (nv + 1) + k] for i in range(nu + 1)], radius, b, 8))
        for i, k, r in ((4, 5, 0.026), (8, 3, 0.02), (10, 7, 0.023)):
            wing.append(ball(verts[i * (nv + 1) + k], r, b, (1, 1, 0.6), segments=12))
        out[name] = (wing, (side * 0.04, -0.14, 0.31))
    key = [tube([(0, 0.12, 0.3), (0, 0.13, 0.46)], 0.022, b, 10), turned([(0, 0.035), (0.04, 0.02), (0.045, 0.0)], b, (0, 0.13, 0.45))]
    for s in (-1, 1):
        ring = [(s * (0.062 + math.cos(a) * 0.052), 0.13, 0.51 + math.sin(a) * 0.052) for a in (i * math.pi / 8 for i in range(17))]
        key.append(tube(ring, 0.018, b, 8))
    out["Key"] = (key, (0, 0.12, 0.33))
    return out


TOYS = {"bell": bell, "candle": candle, "sprout": sprout, "hourglass": hourglass, "coins": coins, "beetle": beetle}


def stage():
    studio.world(0.75)
    studio.sun((1.0, 0.77, 0.53), 2.3, 150, 42, angle=14)
    studio.sun((0.42, 0.63, 1.0), 1.0, 5, 30, angle=30)
    studio.lamp((1.0, 0.84, 0.66), 14, (-0.8, -1.4, 1.6), 1.2, (0, 0, 0.3))
    bpy.ops.mesh.primitive_plane_add(size=8, location=(0, 0, -0.002))
    floor = bpy.context.object
    floor.data.materials.append(materials.wood("table", tint=(0.8, 0.75, 0.75), along=0.2, across=0.6, wear=0))
    floor.visible_camera = False


def build(name, mode):
    studio.init()
    groups = TOYS[name]()
    objects = {}
    for part, (items, pivot) in groups.items():
        objects[part] = (geo.join(items, part) if len(items) > 1 else items[0], pivot)
    stage()
    geo.pack([o for o, _ in objects.values()], margin=0.012)
    studio.camera(48, 30, 2.7, (0, 0, 0.3), (640, 640))
    print("TRIANGLES", name, sum(len(o.data.loop_triangles) or len(o.data.polygons) for o, _ in objects.values()))
    path = studio.render("toy_" + name, 48 if mode == "look" else 160)
    studio.post("over", path, common.work("shots", f"toy_{name}.png"), "none")
    if mode == "look":
        return
    baked = studio.bake([o for o, _ in objects.values()], "toy_" + name, 1024, 1024, 384, margin=8)
    texture = common.work("bake", f"toy_{name}.jpg")
    studio.post("solid", baked, texture, 1.0, 92)
    usdz.write(common.out(f"toy-{name}.usdz"), "toy-" + name, [geo.data(o, part, pivot) for part, (o, pivot) in objects.items()], texture)


def main(argv):
    mode = argv[0] if argv else "look"
    for name in argv[1:] or list(TOYS):
        build(name, mode)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
