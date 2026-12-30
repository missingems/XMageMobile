import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
import flat
import glaze
import materials

M = common.MANIFEST


def gold():
    return materials.metal("gold", base="#E0AE45", bright="#FFF0B8", dark="#6E4512", rough=0.24, hammer=0.1, scale=9, patina=0.8)


def silver(name="silver", tarnish=1.0):
    return materials.metal(name, base="#AEB4BC", bright="#F4F7FF", dark="#2C2C38", rough=0.3, hammer=0.15, scale=11, patina=tarnish)


def bronze():
    return materials.metal("bronze", base="#9C6B35", bright="#E8B877", dark="#2F2410", rough=0.34, hammer=0.3, scale=10)


def iron():
    return materials.metal("iron", base="#656B72", bright="#C9D2DA", dark="#1C1F24", rough=0.42, hammer=0.45, scale=8)


def copper():
    return materials.metal("copper", base="#C4713F", bright="#FFC79A", dark="#4A1E10", rough=0.28, hammer=0.55, scale=8)


def skin(key):
    if key == "w":
        return glaze.veined("ivory", "#F1E7CC", "#C9AE76", rough=0.24, scale=0.8, width=0.022, edge="#FFFDF2"), gold(), gold()
    if key == "u":
        return glaze.enamel("azurite", "#2C86C8", "#0E3560", rough=0.12, mottle=1.8, amount=0.85), silver("silver", 0.6), silver("stud", 0.5)
    if key == "b":
        return glaze.veined("obsidian", "#2C2339", "#8C74A8", rough=0.14, scale=1.1, width=0.014, coat=0.8, edge="#6C5A86"), silver("tarnish", 1.0), silver("stud", 0.9)
    if key == "r":
        return glaze.enamel("lacquer", "#C93A26", "#6E120E", rough=0.2, mottle=2.0, amount=0.8, hammer=0.55), copper(), copper()
    if key == "g":
        return materials.wood("mosswood", tint=(0.55, 1.5, 0.55), along=0.22, across=0.9, rough=0.45, wear=0.5), bronze(), bronze()
    if key == "gold":
        return materials.metal("hammered_gold", base="#D9A63C", bright="#FFF2BC", dark="#7A4D14", rough=0.24, hammer=0.75, scale=6, patina=0.8), gold(), glaze.enamel("cabochon", "#FFF1C4", "#E0A83C", rough=0.06)
    if key in ("artifact", "c"):
        return materials.metal("steel", base="#8E9AA4", bright="#E6F0F8", dark="#2D343C", rough=0.36, hammer=0.12, scale=20), iron(), materials.metal("rivet", base="#B9C2CB", rough=0.22, hammer=0.0)
    return glaze.stone("sandstone", "#A88D6C", "#5F4B38", "#D8C3A0"), iron(), iron()


def frame(key):
    w, h = M["frames"]["size"]
    border = M["frames"]["inset"]
    flat.scene(w, h)
    main, lip, stud = skin(key)
    inner_w, inner_h = w - 2 * border, h - 2 * border
    flat.ring(inner_w, inner_h, 26, [(0, 0), (0.5, 12), (3, 17), (7, 19), (11, 17), (13, 11)], lip)
    flat.ring(inner_w, inner_h, 26, [(12, 10), (14, 22), (18, 30), (25, 34), (33, 34), (41, 28), (46, 18), (47, 6)], main)
    flat.ring(inner_w, inner_h, 26, [(46, 8), (47.5, 14), (50, 14), (border - 0.5, 6), (border, -10)], lip)
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (w / 2 - 40), sy * (h / 2 - 40)
            flat.disc(x, y, [(0, 40), (16, 39), (20, 36), (24, 40), (29, 38), (33, 28), (34, 4)], lip, segments=48)
            flat.dome(x, y, 15, stud, z=38)
    for x, y in ((0, h / 2 - 27), (0, -h / 2 + 27), (w / 2 - 27, 0), (-w / 2 + 27, 0)):
        flat.disc(x, y, [(0, 37), (10, 36), (14, 34), (17, 36), (21, 32), (22, 20)], lip, segments=32)
        flat.dome(x, y, 9, stud, z=35)
    flat.finish("frame-" + key, common.out(f"frame-{key}.png"))


def coin(key):
    w, h = M["coins"]["size"]
    window = M["coins"]["windowRadius"]
    flat.scene(w, h)
    main, lip, stud = skin(key)
    flat.disc(0, 0, [(window, -6), (window + 1, 14), (window + 5, 22), (window + 10, 23), (window + 15, 16), (window + 16, 8)], lip)
    flat.disc(0, 0, [(window + 15, 10), (window + 17, 24), (window + 23, 33), (window + 33, 37), (window + 43, 33), (window + 50, 24), (window + 52, 10)], main)
    flat.disc(0, 0, [(window + 51, 12), (window + 54, 18), (window + 58, 17), (window + 61, 8), (window + 62, -16)], lip)
    for i in range(48):
        a = 2 * math.pi * i / 48
        flat.dome(math.cos(a) * (window + 56), math.sin(a) * (window + 56), 6.5, lip, z=13)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        x, y = math.cos(a) * (window + 33), math.sin(a) * (window + 33)
        flat.disc(x, y, [(0, 42), (11, 41), (15, 38), (19, 34), (20, 26)], lip, segments=32)
        flat.dome(x, y, 10, stud, z=40)
    flat.finish("coin-" + key, common.out(f"coin-{key}.png"))


def badge(name):
    w, h = M["badges"][name]
    flat.scene(w, h)
    brass = materials.metal("brass", rough=0.24, hammer=0.0, patina=0.3)
    if name == "pt":
        face = glaze.enamel("face", "#33485A", "#142130", amount=0.18)
    elif name == "pt-hurt":
        face, brass = glaze.enamel("face", "#D5303F", "#6E0C1B", amount=0.18), materials.metal("rosegold", base="#C98A62", bright="#FFD9BE", dark="#5A2416", rough=0.24, hammer=0.0)
    elif name == "pt-boost":
        face, brass = glaze.enamel("face", "#17A876", "#064C38", amount=0.18), gold()
    elif name == "loyalty":
        face, brass = glaze.enamel("face", "#4A3A6A", "#1B1230", amount=0.18), silver("trim", 0.6)
    elif name == "counter":
        face = glaze.enamel("face", "#1F6E96", "#0A2F45", amount=0.18)
    else:
        face = glaze.enamel("face", "#263846", "#10191F", amount=0.18)
    if name == "loyalty":
        outline = [(-90, 92), (90, 92), (90, -26), (0, -98), (-90, -26)]
        polygon(outline, brass, 0, 30, 14)
        polygon([(x * 0.8, y * 0.8 + 2) for x, y in outline], face, 30, 8, 8)
        for x in (-66, 66):
            flat.dome(x, 68, 7, brass, z=36)
    elif name == "counter":
        flat.disc(0, 0, [(0, 40), (40, 37), (56, 31), (58, 24), (60, 34), (66, 41), (73, 36), (77, 22), (78, 0)], brass)
        flat.disc(0, 0, [(0, 44), (30, 41), (48, 34), (57, 25)], face)
    else:
        W, H = w - 8, h - 8
        radius = H / 2 if name == "count" else 46
        flat.slab(W, H, radius, [(0, 22), (8, 34), (15, 34), (20, 26), (23, 0)], brass)
        flat.slab(W - 36, H - 36, max(8, radius - 16), [(0, 44), (12, 41), (18, 32), (19, 22)], face)
        if name != "count":
            for x in (-W / 2 + 11, W / 2 - 11):
                flat.dome(x, 0, 8, brass, z=34)
    flat.finish("badge-" + name, common.out(f"badge-{name}.png"))


def polygon(points, material, z, height, bevel):
    import bpy

    verts = [(x / flat.UNIT, y / flat.UNIT, z / flat.UNIT) for x, y in points]
    count = len(verts)
    verts += [(x, y, v + height / flat.UNIT) for x, y, v in verts]
    faces = [tuple(range(count))[::-1], tuple(range(count, count * 2))]
    faces += [(i, (i + 1) % count, (i + 1) % count + count, i + count) for i in range(count)]
    mesh = bpy.data.meshes.new("polygon")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(material)
    obj = bpy.data.objects.new("polygon", mesh)
    bpy.context.collection.objects.link(obj)
    modifier = obj.modifiers.new("bevel", "BEVEL")
    modifier.width, modifier.segments = bevel / flat.UNIT, 4
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    return obj


def main(wanted):
    jobs = [("frame-" + k, frame, k) for k in M["frames"]["names"]]
    jobs += [("coin-" + k, coin, k) for k in M["coins"]["names"]]
    jobs += [("badge-" + k, badge, k) for k in M["badges"]]
    for name, job, key in jobs:
        if not wanted or any(name.startswith(w) for w in wanted):
            job(key)
            print("DONE", name)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
