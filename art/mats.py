import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
import bpy
import numpy as np

import common
import geo
import glaze
import materials
import studio
import usdz

W, D, TOP = common.MANIFEST["mats"]["size"][0] / 2, common.MANIFEST["mats"]["size"][1] / 2, common.MANIFEST["mats"]["top"]
RNG = np.random.default_rng(4)
STRIP = 0.27


def jitter(obj, amount, seed):
    rng = np.random.default_rng(seed)
    for v in obj.data.vertices:
        v.co.x += rng.uniform(-amount, amount)
        v.co.y += rng.uniform(-amount, amount)
        v.co.z += rng.uniform(-amount, amount) * 0.5


def layout(parts):
    top = [o for o in parts if o.name.startswith(("face", "patch"))]
    rest = [o for o in parts if o not in top]
    for obj in top:
        mesh = obj.data
        layer = mesh.uv_layers["atlas"].uv
        for loop in mesh.loops:
            v = mesh.vertices[loop.vertex_index].co
            layer[loop.index].vector = (v.x / (2 * W) + 0.5, STRIP + 0.005 + (v.y / (2 * D) + 0.5) * (0.99 - STRIP))
    squeeze = STRIP * common.MANIFEST["mats"]["texture"][1] / common.MANIFEST["mats"]["texture"][0]
    for obj in rest:
        for loop in obj.data.uv_layers["atlas"].uv:
            loop.vector = (loop.vector.x * squeeze, loop.vector.y)
    geo.pack(rest, margin=0.003, rotate=False)
    for obj in rest:
        for loop in obj.data.uv_layers["atlas"].uv:
            loop.vector = (loop.vector.x, loop.vector.y * STRIP)


def place(name, profile, material, x, y, segments=16, sx=1.0, sy=1.0, turn=0.0, z=0.0):
    obj = geo.lathe(name, (0, 0), profile, material, segments=segments)
    for loop in obj.data.uv_layers["atlas"].uv:
        loop.vector = loop.vector * ((sx + sy) / 2)
    c, s = math.cos(turn), math.sin(turn)
    for v in obj.data.vertices:
        u, w = v.co.x * sx, v.co.y * sy
        v.co.x, v.co.y = x + u * c - w * s, y + u * s + w * c
        v.co.z += z
    return obj


def bead(x, y, r, material, segments=12, z=TOP, squash=0.7):
    profile = [(0.0, r * squash), (r * 0.6, r * squash * 0.82), (r * 0.92, r * squash * 0.4), (r, 0.0), (r * 1.05, -0.004)]
    return place("bead", profile, material, x, y, segments, z=z)


def matte(material, rough=0.72, specular=0.2):
    shader = material.node_tree.nodes["Principled BSDF"]
    for name, value in (("Roughness", rough), ("Coat Weight", 0.0), ("Specular IOR Level", specular)):
        socket = shader.inputs[name]
        for link in list(socket.links):
            material.node_tree.links.remove(link)
        socket.default_value = value
    return material


def slab(face, lip, side):
    path = geo.rounded_rect(W - 0.13, D - 0.13, 0.12, corner=8, step=0.6)
    parts = [geo.fan("face", path, face, z=TOP, size=(2 * W, 2 * D))]
    parts.append(geo.loft("lip", path, [(0.0, TOP), (0.012, TOP + 0.024), (0.035, TOP + 0.034), (0.065, TOP + 0.03), (0.082, TOP + 0.012), (0.09, TOP + 0.008)], lip, chunk=2.2))
    parts.append(geo.loft("edge", path, [(0.09, TOP + 0.008), (0.115, TOP + 0.01), (0.128, TOP - 0.004), (0.13, 0.0)], side, chunk=2.2))
    return parts


def line(points, width, material, height=0.016):
    path = []
    for i, p in enumerate(points):
        a, b = points[max(0, i - 1)], points[min(len(points) - 1, i + 1)]
        t = np.array(b) - np.array(a)
        t = t / max(1e-6, np.linalg.norm(t))
        path.append(((p[0], p[1]), (float(t[1]), float(-t[0]))))
    profile = [(-width, -0.004), (-width * 0.55, height * 0.8), (0, height), (width * 0.55, height * 0.8), (width, -0.004)]
    return geo.loft("line", path, profile, material, closed=False, chunk=99, z=TOP, reference=0.0)


def tapered(points, width, material, height=0.018):
    obj = line(points, width, material, height)
    across = 5
    count = len(obj.data.vertices) // across
    for i in range(count):
        k = 1.0 - (i / max(1, count - 1)) * 0.85
        centre = obj.data.vertices[i * across + 2].co.copy()
        for j in range(across):
            v = obj.data.vertices[i * across + j].co
            v.x, v.y = centre.x + (v.x - centre.x) * k, centre.y + (v.y - centre.y) * k
    return obj


BRAID = {"dawn": ("#C69C4A", "#E6D3A6"), "tide": ("#A9C2C4", "#2C8C8C"), "gloom": ("#77738A", "#4A3566"), "ember": ("#7A4030", "#3A2622"),
         "grove": ("#8C6A38", "#5E7030"), "prism": ("#B89450", "#5B3E8C"), "slate": ("#8A969E", "#5A4030")}


def braid(theme):
    path = geo.rounded_rect(W - 0.158, D - 0.158, 0.1, corner=12, step=0.02)
    points = [p for p, _ in path]
    points.append(points[0])
    lengths = [0.0]
    for a, b in zip(points, points[1:]):
        lengths.append(lengths[-1] + math.dist(a, b))
    total = lengths[-1]
    count = int(total / 0.052)
    cords = [materials.metal("cord0", base=BRAID[theme][0], bright="#F4EAD0", dark="#20170E", rough=0.45, hammer=0.0, patina=0.6),
             materials.plain("cord1", BRAID[theme][1], rough=0.6)]
    template = [(0.0, 0.016), (0.75, 0.011), (1.0, -0.004)]
    parts, k = [], 0
    for i in range(count):
        s = total * i / count
        while lengths[k + 1] < s:
            k += 1
        a, b = points[k], points[k + 1]
        t = (s - lengths[k]) / max(1e-6, lengths[k + 1] - lengths[k])
        angle = math.atan2(b[1] - a[1], b[0] - a[0])
        parts.append(place("strand", template, cords[i % 2], a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 6, sx=0.042, sy=0.02, turn=angle + 0.75, z=TOP))
    return parts


def corners():
    return ((1, 1), (-1, 1), (-1, -1), (1, -1))


def dawn():
    g = glaze.stone("dawnstone", "#6E5F47", "#584A35", "#7E7056", rough=0.7, pits=0.14, scale=0.8)
    gold = materials.metal("leaf", base="#D9AD52", bright="#FFF0B4", dark="#80591C", rough=0.28, hammer=0.3, scale=30, patina=0.6)
    stone = glaze.stone("edge", "#C4B28C", "#86734F", "#E2D4B0", rough=0.55, pits=0.3)
    parts = slab(g, gold, stone)
    for sx, sy in corners():
        cx, cy = sx * (W - 0.17), sy * (D - 0.17)
        base = math.atan2(-sy, -sx)
        angles = np.linspace(0.04, math.pi / 2 - 0.04, 7)
        for i, a in enumerate(angles):
            length = 0.62 if i % 2 == 0 else 0.4
            d = (-sx * math.cos(a), -sy * math.sin(a))
            parts.append(tapered([(cx + d[0] * r, cy + d[1] * r) for r in np.linspace(0.16, 0.16 + length, 5)], 0.032, gold, 0.014))
        arc = [(cx - sx * math.cos(a) * 0.14, cy - sy * math.sin(a) * 0.14) for a in np.linspace(0, math.pi / 2, 10)]
        parts.append(line(arc, 0.028, gold, 0.022))
        parts.append(bead(cx, cy, 0.075, gold, 16))
    for sy in (-1, 1):
        for k in range(-4, 5):
            parts.append(place("diamond", [(0.0, 0.016), (0.5, 0.008), (1.0, -0.004)], gold, k * 0.14, sy * (D - 0.2), 4, sx=0.05 - abs(k) * 0.006, sy=0.032 - abs(k) * 0.004, z=TOP))
    return parts


def tide():
    face = glaze.enamel("teal", "#1B5660", "#123F49", rough=0.34, mottle=1.3, amount=0.8)
    matte(face)
    tile = glaze.enamel("tile", "#2C9C9A", "#0F4F61", rough=0.1, mottle=5.0, amount=0.95)
    pearl = glaze.veined("pearl", "#E7E2D6", "#A9C4C6", rough=0.14, scale=2.4, width=0.05)
    shell = glaze.veined("shell", "#E9B8A0", "#A8685A", rough=0.25, scale=3.0, width=0.04)
    silver = materials.metal("silver", base="#AEBEC2", bright="#F2FFFF", dark="#2A4448", rough=0.28, hammer=0.1)
    parts = slab(face, silver, tile)
    for sy in (-1, 1):
        count = 40
        for i in range(count):
            x = -W + 0.34 + (2 * W - 0.68) * i / (count - 1)
            parts.append(place("wave", [(0.0, 0.022), (0.55, 0.018), (0.9, 0.008), (1.0, -0.004)], tile, x, sy * (D - 0.19), 12, sx=0.07, sy=0.05, z=TOP))
            if i < count - 1:
                parts.append(bead(x + (W - 0.34) / (count - 1), sy * (D - 0.135), 0.016, pearl, 8))
    for sx, sy in corners():
        cx, cy = sx * (W - 0.3), sy * (D - 0.3)
        towards = math.atan2(-sy, -sx)
        hinge = (cx + sx * 0.12, cy + sy * 0.12)
        for i in range(7):
            a = towards + (i - 3) * 0.27
            length = 0.34 - abs(i - 3) * 0.018
            parts.append(tapered([(hinge[0] + math.cos(a) * r, hinge[1] + math.sin(a) * r) for r in np.linspace(length, 0.02, 6)], 0.047, shell, 0.04))
            parts.append(bead(hinge[0] + math.cos(a) * length, hinge[1] + math.sin(a) * length, 0.038, shell, 10, squash=0.6))
        parts.append(bead(hinge[0], hinge[1], 0.07, pearl, 16, squash=1.0))
        for dx, dy, r in ((-0.46, 0.02, 0.05), (-0.6, 0.0, 0.033), (0.02, -0.46, 0.045)):
            parts.append(bead(cx + sx * dx, cy + sy * dy, r, pearl, 12, squash=1.0))
    return parts


def gloom():
    velvet = materials.Graph("velvet")
    tone = velvet.range(velvet.noise(1.4, 7, roughness=0.6), 0.3, 0.7)
    velvet.set("Base Color", velvet.mix(common.linear("#2A1E3A"), common.linear("#150F22"), tone))
    velvet.set("Roughness", 0.95)
    velvet.set("Sheen Weight", 0.6)
    velvet.set("Sheen Tint", (0.35, 0.22, 0.55, 1))
    velvet.set("Specular IOR Level", 0.15)
    velvet.set("Normal", velvet.bump(velvet.noise(90, 3), 0.25, 0.01))
    silver = materials.metal("tarnish", base="#8D8C9C", bright="#E6E4F4", dark="#1C1826", rough=0.34, hammer=0.2, scale=18)
    bramble = materials.metal("bramble", base="#57506A", bright="#B9B0D6", dark="#141020", rough=0.4, hammer=0.0)
    amethyst = materials.plain("amethyst", "#5A2A88", rough=0.06, coat=1.0)
    parts = slab(velvet.material, silver, bramble)
    for sx, sy in corners():
        for along_x in (True, False):
            span = 1.7 if along_x else 0.95
            points = []
            for t in np.linspace(0, 1, 26):
                wobble = math.sin(t * math.pi * (4.2 if along_x else 2.6)) * 0.055 * (1 - t * 0.5)
                if along_x:
                    points.append((sx * (W - 0.2 - t * span), sy * (D - 0.21 + wobble)))
                else:
                    points.append((sx * (W - 0.21 + wobble), sy * (D - 0.2 - t * span)))
            parts.append(tapered(points, 0.036, bramble, 0.036))
            for i in range(2, 24, 3):
                p, q = np.array(points[i]), np.array(points[i + 1])
                t = (q - p) / np.linalg.norm(q - p)
                side = 1 if (i // 3) % 2 else -1
                n = np.array((-t[1], t[0])) * side
                tip = p + n * 0.11 + t * 0.07
                parts.append(tapered([tuple(p), tuple(p + n * 0.065 + t * 0.022), tuple(tip)], 0.022, silver, 0.024))
        cx, cy = sx * (W - 0.21), sy * (D - 0.21)
        for i in range(5):
            a = i * 2 * math.pi / 5 + 0.3
            parts.append(place("petal", [(0.0, 0.04), (0.6, 0.032), (1.0, -0.004)], silver, cx + math.cos(a) * 0.085, cy + math.sin(a) * 0.085, 12, sx=0.085, sy=0.052, turn=a, z=TOP))
        parts.append(bead(cx, cy, 0.062, amethyst, 16, z=TOP + 0.02, squash=1.0))
    return parts


def ember():
    basalt = materials.Graph("basalt")
    vector = basalt.position()
    cracks = basalt.voronoi(1.7, "DISTANCE_TO_EDGE", vector)
    warp = basalt.node("ShaderNodeVectorMath", operation="ADD")
    noisy = basalt.node("ShaderNodeTexNoise")
    noisy.inputs["Scale"].default_value = 4.5
    noisy.inputs["Detail"].default_value = 6
    basalt.link(vector, noisy.inputs["Vector"])
    scaled = basalt.node("ShaderNodeVectorMath", operation="SCALE")
    basalt.link(noisy.outputs["Color"], scaled.inputs[0])
    scaled.inputs["Scale"].default_value = 0.28
    basalt.link(vector, warp.inputs[0])
    basalt.link(scaled.outputs[0], warp.inputs[1])
    cracks = basalt.voronoi(1.6, "DISTANCE_TO_EDGE", warp.outputs[0])
    position = basalt.node("ShaderNodeSeparateXYZ")
    basalt.link(vector, position.inputs[0])
    edge_x = basalt.range(basalt.math("ABSOLUTE", position.outputs["X"]), W - 0.8, W - 0.15)
    edge_y = basalt.range(basalt.math("ABSOLUTE", position.outputs["Y"]), D - 0.42, D - 0.1)
    heat = basalt.math("MINIMUM", basalt.math("ADD", edge_x, edge_y), 1.0)
    glow = basalt.math("MULTIPLY", basalt.range(cracks, 0.04, 0.0), heat)
    halo = basalt.math("MULTIPLY", basalt.range(cracks, 0.14, 0.0), heat)
    rock = basalt.mix(common.linear("#2C211F"), common.linear("#4A3630"), basalt.range(basalt.noise(3.0, 8), 0.3, 0.7))
    near = basalt.math("MINIMUM", basalt.math("ADD", heat, 0.14), 1.0)
    rock = basalt.mix(rock, common.linear("#120C0B"), basalt.math("MULTIPLY", basalt.range(cracks, 0.06, 0.0), near))
    rock = basalt.mix(rock, common.linear("#7A2A12"), basalt.math("MULTIPLY", halo, 0.6))
    basalt.set("Base Color", rock)
    basalt.set("Roughness", 0.85)
    basalt.set("Specular IOR Level", 0.2)
    basalt.set("Emission Color", basalt.mix(common.linear("#C9330B"), common.linear("#FFB23E"), basalt.range(glow, 0.5, 1.0)))
    basalt.set("Emission Strength", basalt.math("MULTIPLY", glow, 1.8))
    basalt.set("Normal", basalt.bump(basalt.math("SUBTRACT", 1.0, basalt.math("MULTIPLY", basalt.range(cracks, 0.1, 0.0), near)), 0.7, 0.05, basalt.bump(basalt.noise(12, 8), 0.5, 0.04)))
    iron = materials.metal("iron", base="#6B504A", bright="#FFB58A", dark="#1A1010", rough=0.4, hammer=0.55, scale=12)
    rock2 = glaze.stone("shard", "#3A2B28", "#171010", "#7A4A38", rough=0.6, pits=0.6, scale=2)
    coal = materials.plain("coal", "#FF7A2F", emission="#FF6A1C", strength=2.4)
    parts = slab(basalt.material, iron, rock2)
    for sx, sy in corners():
        cx, cy = sx * (W - 0.22), sy * (D - 0.22)
        for k, (dx, dy, r, h) in enumerate(((0, 0, 0.14, 0.2), (-0.19, 0.03, 0.085, 0.12), (0.02, -0.2, 0.075, 0.1), (-0.33, -0.02, 0.05, 0.06), (-0.14, -0.13, 0.045, 0.05))):
            shard = place("shard", [(0.0, h), (r * 0.45, h * 0.72), (r, h * 0.22), (r * 1.12, -0.004)], rock2, cx + sx * dx, cy + sy * dy, 6, z=TOP, turn=k)
            jitter(shard, r * 0.16, 40 + k + sx + sy * 3)
            parts.append(shard)
        for dx, dy, r in ((-0.11, -0.04, 0.032), (-0.26, -0.09, 0.022), (-0.05, -0.12, 0.024)):
            parts.append(bead(cx + sx * dx, cy + sy * dy, r, coal, 8))
    for sy in (-1, 1):
        for k in range(-6, 7):
            if k:
                parts.append(bead(k * 0.36, sy * (D - 0.17), 0.026, iron, 10))
    return parts


def grove():
    moss = materials.Graph("moss")
    clump = moss.range(moss.noise(2.2, 8, roughness=0.65), 0.32, 0.68)
    base = moss.mix(common.linear("#1E3519"), common.linear("#365026"), clump)
    base = moss.mix(base, common.linear("#5E7030"), moss.math("MULTIPLY", moss.range(moss.noise(16, 4), 0.58, 0.75), 0.55))
    base = moss.mix(base, common.linear("#17260F"), moss.range(moss.voronoi(14), 0.25, 0.75, 0.0, 0.5))
    moss.set("Base Color", base)
    moss.set("Roughness", 0.95)
    moss.set("Specular IOR Level", 0.12)
    moss.set("Normal", moss.bump(moss.voronoi(16), 0.6, 0.04, moss.bump(moss.noise(45, 3), 0.6, 0.02)))
    bark = materials.wood("bark", tint=(0.75, 0.7, 0.55), along=0.5, across=1.6, rough=0.6, wear=0.4)
    twig = materials.wood("twig", tint=(1.3, 1.1, 0.8), along=0.8, across=1.4, rough=0.5, wear=0.6)
    cap = glaze.enamel("cap", "#C8552F", "#7E2414", rough=0.3, mottle=9, amount=0.8)
    cream = materials.plain("stem", "#E8DCBB", rough=0.6)
    leaf = glaze.enamel("leaf", "#6F9A3A", "#34561E", rough=0.4, mottle=6, amount=0.8)
    lump = glaze.enamel("lump", "#557532", "#22381A", rough=0.8, mottle=12, amount=0.9, hammer=0.8)
    parts = slab(moss.material, twig, bark)
    rng = np.random.default_rng(8)
    for sx, sy in corners():
        for along_x in (True, False):
            points = []
            for t in np.linspace(0, 1, 20):
                wobble = math.sin(t * 9 + sx + sy) * 0.035
                if along_x:
                    points.append((sx * (W - 0.16 - t * 1.6), sy * (D - 0.18 + wobble - t * 0.02)))
                else:
                    points.append((sx * (W - 0.18 + wobble), sy * (D - 0.16 - t * 1.0)))
            parts.append(tapered(points, 0.052, bark, 0.06))
            for i in (3, 7, 11, 16):
                p = points[i]
                a = math.atan2(-sy, -sx) + rng.uniform(-0.9, 0.9)
                parts.append(place("leaf", [(0.0, 0.026), (0.6, 0.02), (1.0, -0.004)], leaf, p[0] + math.cos(a) * 0.09, p[1] + math.sin(a) * 0.09, 10, sx=0.095, sy=0.048, turn=a, z=TOP + 0.012))
        cx, cy = sx * (W - 0.24), sy * (D - 0.24)
        for i in range(7):
            r = rng.uniform(0.04, 0.085)
            parts.append(bead(cx + sx * rng.uniform(-0.32, 0.1), cy + sy * rng.uniform(-0.2, 0.1), r, lump, 10, squash=0.55))
        for dx, dy, r, h in ((0.02, 0.0, 0.115, 0.14), (-0.17, 0.03, 0.072, 0.1), (-0.05, -0.15, 0.052, 0.07)):
            x, y = cx + sx * dx, cy + sy * dy
            parts.append(place("stem", [(0.0, h), (r * 0.34, h), (r * 0.42, 0.0)], cream, x, y, 10, z=TOP))
            parts.append(place("cap", [(0.0, r * 0.82), (r * 0.6, r * 0.66), (r * 0.95, r * 0.3), (r, 0.02), (r * 0.8, -0.006), (r * 0.3, 0.0)], cap, x, y, 18, z=TOP + h))
            for a in (0.4, 2.3, 4.1):
                parts.append(bead(x + math.cos(a) * r * 0.55, y + math.sin(a) * r * 0.55, r * 0.14, cream, 8, z=TOP + h + r * 0.62))
    return parts


def prism():
    hues = ["#5B3E8C", "#1F7C86", "#A33E5C", "#C07A2C", "#3D7A45", "#2C569B"]
    enamels = [glaze.enamel(f"enamel{i}", c, "#201830", rough=0.14, mottle=2.0, amount=0.45) for i, c in enumerate(hues)]
    deep = [matte(glaze.enamel(f"deep{i}", c, "#141024", rough=0.3, mottle=2.0, amount=0.5)) for i, c in enumerate(("#2F2A4E", "#27354F", "#382A46"))]
    gold = materials.metal("gilt", base="#C9A255", bright="#FFEDB8", dark="#4C3612", rough=0.3, hammer=0.1)
    wire = materials.metal("wire", base="#5E4A2C", bright="#8A7040", dark="#241A0E", rough=0.6, hammer=0.0)
    parts = slab(deep[0], gold, gold)
    nx, ny = 7, 3
    xs, ys = np.linspace(-W + 0.125, W - 0.125, nx + 1), np.linspace(-D + 0.125, D - 0.125, ny + 1)
    grid = [[(x + (RNG.uniform(-0.2, 0.2) if 0 < i < nx else 0), y + (RNG.uniform(-0.13, 0.13) if 0 < j < ny else 0)) for j, y in enumerate(ys)] for i, x in enumerate(xs)]
    for i in range(nx):
        for j in range(ny):
            quad = [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
            verts = [(x, y, TOP + 0.001) for x, y in quad]
            uvs = [[(x, y) for x, y in quad]]
            parts.append(geo.mesh_object("patch", verts, [(0, 1, 2, 3)], uvs, uvs, deep[(i * 2 + j) % 3]))
    for i in range(nx + 1):
        if 0 < i < nx:
            parts.append(line(grid[i], 0.009, wire, 0.006))
    for j in range(1, ny):
        parts.append(line([grid[i][j] for i in range(nx + 1)], 0.009, wire, 0.006))
    for i in range(1, nx):
        for j in range(1, ny):
            parts.append(bead(*grid[i][j], 0.022, wire, 10))
    k = 0
    for sy in (-1, 1):
        count = 26
        for i in range(count):
            x = -W + 0.56 + (2 * W - 1.12) * i / (count - 1)
            parts.append(place("gem", [(0.0, 0.03), (0.55, 0.027), (1.0, -0.002), (1.22, -0.004)], enamels[k % 6], x, sy * (D - 0.19), 4, sx=0.092, sy=0.058, z=TOP + 0.004))
            k += 1
    for sx, sy in corners():
        cx, cy = sx * (W - 0.26), sy * (D - 0.26)
        for i in range(6):
            a = i * math.pi / 3
            parts.append(place("petal", [(0.0, 0.045), (0.7, 0.035), (1.0, 0.008), (1.15, -0.004)], enamels[i], cx + math.cos(a) * 0.12, cy + math.sin(a) * 0.12, 14, sx=0.105, sy=0.06, turn=a, z=TOP + 0.004))
        parts.append(bead(cx, cy, 0.07, gold, 16, z=TOP + 0.02, squash=1.0))
    return parts


def slate():
    steel = materials.metal("steel", base="#77838C", bright="#DCE7EE", dark="#222A31", rough=0.4, hammer=0.1, scale=24)
    bolt = materials.metal("bolt", base="#A9B3BC", bright="#F2F8FF", dark="#2A3138", rough=0.26, hammer=0.0)
    hide = materials.Graph("leather")
    tone = hide.range(hide.noise(1.6, 7), 0.3, 0.7)
    hide.set("Base Color", hide.mix(common.linear("#2F414E"), common.linear("#1D2A34"), tone))
    hide.set("Roughness", hide.range(hide.noise(3, 4), 0.3, 0.7, 0.45, 0.62))
    hide.set("Normal", hide.bump(hide.voronoi(24, "SMOOTH_F1"), 0.45, 0.025))
    strap = materials.plain("strap", "#4A3426", rough=0.5)
    thread = materials.plain("thread", "#C9BEA2", rough=0.7)
    parts = slab(hide.material, steel, steel)
    for sx, sy in corners():
        cx, cy = sx * (W - 0.14), sy * (D - 0.14)
        shape = [(0, 0), (0.62, 0), (0.62, 0.11), (0.24, 0.2), (0.14, 0.52), (0, 0.52)]
        verts = [(cx - sx * x, cy - sy * y, TOP + 0.024) for x, y in shape]
        verts += [(x, y, TOP - 0.002) for x, y, _ in verts]
        n = len(shape)
        faces = [tuple(range(n))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
        uvs = [[(verts[i][0], verts[i][1]) for i in f] for f in faces]
        plate = geo.mesh_object("gusset", verts, faces, uvs, uvs, steel, smooth_angle=20)
        shape_mesh = bmesh.new()
        shape_mesh.from_mesh(plate.data)
        bmesh.ops.recalc_face_normals(shape_mesh, faces=shape_mesh.faces)
        shape_mesh.to_mesh(plate.data)
        shape_mesh.free()
        modifier = plate.modifiers.new("bevel", "BEVEL")
        modifier.width, modifier.segments = 0.012, 2
        bpy.context.view_layer.objects.active = plate
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        parts.append(plate)
        for x, y in ((0.09, 0.075), (0.5, 0.06), (0.07, 0.42)):
            parts.append(bead(cx - sx * x, cy - sy * y, 0.04, bolt, 12, z=TOP + 0.022))
    for sy in (-1, 1):
        y = sy * (D - 0.19)
        parts.append(line([(x, y) for x in np.linspace(-W + 0.9, W - 0.9, 8)], 0.055, strap, 0.012))
        for x in np.arange(-W + 0.95, W - 0.9, 0.12):
            for dy in (-0.036, 0.036):
                parts.append(line([(x, y + dy), (x + 0.065, y + dy)], 0.008, thread, 0.018))
        for x in (-1.2, 0.0, 1.2):
            parts.append(bead(x, y, 0.05, bolt, 12))
    return parts


THEMES = {"dawn": dawn, "tide": tide, "gloom": gloom, "ember": ember, "grove": grove, "prism": prism, "slate": slate}


def stage():
    studio.world(0.55)
    studio.sun((1.0, 0.78, 0.55), 2.0, 140, 36, angle=14)
    studio.sun((0.42, 0.63, 1.0), 0.8, 8, 28, angle=30)
    studio.lamp((1.0, 0.82, 0.62), 60, (-1.5, 0.8, 3.5), 2.5, (-0.3, 0, 0))
    studio.lamp((0.4, 0.64, 1.0), 40, (4.5, -0.5, 1.8), 2.0, (2.0, 0, 0))


def build(theme, mode):
    studio.init()
    parts = THEMES[theme]() + braid(theme)
    if theme == "prism":
        bpy.data.objects.remove(parts.pop(0))
    layout(parts)
    mat = geo.join(parts, "Body")
    mat.data.uv_layers.active = mat.data.uv_layers["atlas"]
    stage()
    studio.camera(58, 40, 9.2, (0, 0, 0), (1500, 760))
    mat.data.calc_loop_triangles()
    print("TRIANGLES", theme, len(mat.data.loop_triangles))
    path = studio.render("mat_" + theme, 32 if mode == "look" else 64)
    studio.post("over", path, common.work("shots", f"mat_{theme}.png"), "none")
    if mode == "look":
        return
    size = common.MANIFEST["mats"]["texture"]
    baked = studio.bake(mat, "mat_" + theme, size[0], size[1], 160, margin=6)
    texture = common.work("bake", f"mat_{theme}.jpg")
    studio.post("solid", baked, texture, 1.0, 85)
    usdz.write(common.out(f"mat-{theme}.usdz"), "mat-" + theme, [geo.data(mat, "Body")], texture)


def main(argv):
    mode = argv[0] if argv else "look"
    for theme in argv[1:] or list(THEMES):
        build(theme, mode)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
