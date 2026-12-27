import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy

import common
import flat
import glaze
import materials
import tokens

M = common.MANIFEST

INSETS = {
    "ui-button-primary": (80, 80, 80, 80), "ui-button-primary-pressed": (80, 80, 80, 80),
    "ui-button-secondary": (80, 80, 80, 80), "ui-button-secondary-pressed": (80, 80, 80, 80),
    "ui-button-danger": (80, 80, 80, 80), "ui-button-danger-pressed": (80, 80, 80, 80),
    "ui-panel-wood": (156, 156, 156, 156), "ui-panel-parchment": (120, 120, 120, 120),
    "ui-ribbon": (96, 330, 96, 330),
}


def candy(name, top, bottom, half):
    g = materials.Graph(name)
    position = g.node("ShaderNodeSeparateXYZ")
    g.link(g.position(), position.inputs[0])
    t = g.range(position.outputs["Y"], -half / flat.UNIT, half / flat.UNIT)
    colour = g.mix(common.linear(bottom), common.linear(top), t)
    g.set("Base Color", colour)
    g.set("Roughness", 0.32)
    g.set("Coat Weight", 0.5)
    g.set("Coat Roughness", 0.12)
    g.set("Specular IOR Level", 0.25)
    g.set("Emission Color", colour)
    g.set("Emission Strength", 0.04)
    return g.material


def button(name):
    w, h = M["ui"][name]
    kind = name.split("-")[2]
    pressed = name.endswith("pressed")
    flat.scene(w, h)
    brass = materials.metal("brass", rough=0.34, hammer=0.0, patina=0.15)
    well = materials.plain("well", "#1A100A", rough=0.7)
    top, bottom, deep = {
        "primary": ("#F2781C", "#BC3A0A", "#6A1F05"),
        "secondary": ("#3C727C", "#1C3F4A", "#0B2028"),
        "danger": ("#DC2E46", "#90102A", "#500614"),
    }[kind]
    if pressed:
        top, bottom = {"primary": ("#C25310", "#A83A08"), "secondary": ("#244F59", "#1A3B45"), "danger": ("#A81830", "#860E24")}[kind]
    flat.slab(w - 6, h - 6, 66, [(0, 14), (10, 32), (17, 36), (24, 33), (27, 14)], brass)
    flat.slab(w - 56, h - 56, 44, [(0, 15), (2, 15)], well)
    face_w, face_h = w - 64, h - 74
    lift = -4 if pressed else 7
    if not pressed:
        flat.slab(face_w, face_h, 40, [(0, 24), (6, 22), (9, 16)], glaze.enamel("skirt", deep, deep, rough=0.3, amount=0), offset=(0, -7))
    face = candy("face", top, bottom, face_h / 2)
    flat.slab(face_w, face_h, 40, [(0, 40 if not pressed else 24), (8, 39 if not pressed else 23), (15, 34 if not pressed else 20), (19, 24 if not pressed else 16)], face, offset=(0, lift))
    for sx in (-1, 1):
        for sy in (-1, 1):
            flat.dome(sx * (w / 2 - 30), sy * (h / 2 - 26), 8, brass, z=33)
    flat.finish(name, common.out(name + ".png"), 128)


def calm(material, colour, amount):
    tree = material.node_tree
    socket = tree.nodes["Principled BSDF"].inputs["Base Color"]
    mix = tree.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.inputs[0].default_value = amount
    mix.inputs[7].default_value = (*common.linear(colour), 1)
    tree.links.new(socket.links[0].from_socket, mix.inputs[6])
    tree.links.new(mix.outputs[2], socket)


def corner_plate(sx, sy, w, h, arm, thick, material, z):
    ox, oy = sx * (w / 2 - 4), sy * (h / 2 - 4)
    shape = [(34, 0), (arm, 0), (arm + 12, thick * 0.5), (arm, thick), (thick + 22, thick), (thick, thick + 22), (thick, arm), (thick * 0.5, arm + 12), (0, arm), (0, 34), (10, 10)]
    points = [(ox - sx * x, oy - sy * y) for x, y in shape]
    if sx * sy < 0:
        points.reverse()
    tokens.polygon(points, material, z, 12, 6)


def panel_wood():
    w, h = M["ui"]["ui-panel-wood"]
    flat.scene(w, h)
    field = materials.wood("field", tint=(0.55, 0.5, 0.48), along=0.11, across=0.42, rough=0.55, wear=0)
    calm(field, "#3A2214", 0.55)
    moulding = materials.wood("moulding", tint=(1.05, 0.95, 0.88), along=0.13, across=0.8, rough=0.3, wear=0.7, offset=(0.2, 0.1))
    brass = materials.metal("brass", rough=0.3, hammer=0.12, patina=0.7)
    flat.slab(w - 8, h - 8, 58, [(0, 14), (2, 24), (10, 42), (22, 50), (34, 46), (44, 34), (52, 26), (54, 16)], moulding)
    flat.slab(w - 108, h - 108, 28, [(0, 18), (2, 18)], field)
    flat.ring(w - 144, h - 144, 22, [(0, 17), (3, 23), (6, 24), (9, 23), (12, 17)], brass)
    for sx in (-1, 1):
        for sy in (-1, 1):
            corner_plate(sx, sy, w, h, 122, 50, brass, 50)
            for x, y in ((104, 27), (30, 30), (27, 104)):
                flat.dome(sx * (w / 2 - 4 - x), sy * (h / 2 - 4 - y), 11 if x == y else 9, brass, z=62)
    flat.finish("ui-panel-wood", common.out("ui-panel-wood.png"), 128)


def paper(name, w, h):
    g = materials.Graph(name)
    position = g.node("ShaderNodeSeparateXYZ")
    g.link(g.position(), position.inputs[0])
    from_x = g.math("SUBTRACT", (w / 2 - 6) / flat.UNIT, g.math("ABSOLUTE", position.outputs["X"]))
    from_y = g.math("SUBTRACT", (h / 2 - 6) / flat.UNIT, g.math("ABSOLUTE", position.outputs["Y"]))
    edge = g.math("MINIMUM", from_x, from_y)
    colour = g.mix(common.linear("#F6E9C9"), common.linear("#EEDDB4"), g.range(g.noise(0.9, 6, roughness=0.6), 0.35, 0.7))
    colour = g.mix(colour, common.linear("#E4CD9C"), g.math("MULTIPLY", g.range(g.noise(30, 2), 0.55, 0.75), 0.3))
    colour = g.mix(colour, common.linear("#B98B4E"), g.range(edge, 0.72, 0.0, 0.0, 1.0))
    colour = g.mix(colour, common.linear("#7A5328"), g.range(edge, 0.2, 0.0, 0.0, 0.85))
    g.set("Base Color", colour)
    g.set("Roughness", 0.9)
    g.set("Specular IOR Level", 0.1)
    g.set("Normal", g.bump(g.noise(26, 6), 0.12, 0.02))
    g.set("Emission Color", colour)
    g.set("Emission Strength", 0.08)
    return g.material


def panel_parchment():
    w, h = M["ui"]["ui-panel-parchment"]
    flat.scene(w, h)
    material = paper("paper", w, h)
    edge = paper("underside", w, h)
    flat.slab(w - 14, h - 14, 34, [(0, 6), (5, 10), (10, 9)], edge, offset=(0, -4))
    flat.slab(w - 16, h - 16, 32, [(0, 10), (8, 24), (18, 29), (30, 25), (46, 17), (70, 14)], material, offset=(0, 2))
    ink = materials.plain("ink", "#6E4A22", rough=0.6)
    flat.ring(w - 140, h - 140, 18, [(0, 14), (1.5, 18), (4.5, 18), (6, 14)], ink)
    flat.ring(w - 114, h - 114, 26, [(0, 16), (1, 19), (2.2, 16)], ink)
    brass = materials.metal("brass", rough=0.3, hammer=0.1, patina=0.7)
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (w / 2 - 66), sy * (h / 2 - 66)
            points = [(x + math.cos(a) * r, y + math.sin(a) * r) for a, r in ((i * math.pi / 4, 34 if i % 2 == 0 else 11) for i in range(8))]
            tokens.polygon(points, brass, 24, 8, 3)
            flat.dome(x, y, 9, brass, z=32)
    flat.finish("ui-panel-parchment", common.out("ui-panel-parchment.png"), 128)


def cloth(name, colour, sheen=0.4):
    g = materials.Graph(name)
    g.set("Base Color", (*common.linear(colour), 1))
    g.set("Roughness", 0.55)
    g.set("Sheen Weight", sheen)
    g.set("Specular IOR Level", 0.2)
    return g.material


def ribbon():
    w, h = M["ui"]["ui-ribbon"]
    flat.scene(w, h)
    red = cloth("red", "#8E1C2A", 0.25)
    dark = cloth("dark", "#5A0E18", 0.2)
    shade = cloth("shade", "#30040A", 0.1)
    gold = materials.metal("thread", base="#D3A84C", bright="#FFEAB0", dark="#6B4A16", rough=0.34, hammer=0.0, patina=0.4)
    for side in (-1, 1):
        tail = [(side * 330, 70), (side * 532, 62), (side * 464, -26), (side * 532, -116), (side * 330, -108)]
        if side < 0:
            tail.reverse()
        tokens.polygon(tail, dark, 0, 10, 5)
        for inset in (16, -1):
            y0, y1 = (48, 41) if inset > 0 else (-92, -99)
            stripe = [(side * 346, y0 + 6), (side * 500, y0), (side * 494, y1), (side * 346, y1 + 6)]
            if side < 0:
                stripe.reverse()
            tokens.polygon(stripe, gold, 10, 3, 1.2)
        fold = [(side * 330, -70), (side * 410, -68), (side * 330, -108)]
        if side < 0:
            fold.reverse()
        tokens.polygon(fold, shade, 6, 8, 2)
    band_height = 186
    profile = [(-93, 14), (-86, 36), (-70, 46), (-48, 26), (-18, 46), (12, 30), (44, 48), (70, 44), (86, 34), (93, 14)]
    strip(-412, 412, profile, 22, red)
    for y in (-70, 70):
        strip(-412, 412, [(y - 6, 42), (y - 3, 49), (y + 3, 49), (y + 6, 42)], 22, gold)
    for side in (-1, 1):
        for y in (-70, 70, 0):
            flat.dome(side * 388, y, 12 if y else 17, gold, z=42)
    flat.finish("ui-ribbon", common.out("ui-ribbon.png"), 128)


def strip(x0, x1, profile, y_shift, material):
    verts, faces = [], []
    for x in (x0, x1):
        verts += [(x / flat.UNIT, (y + y_shift) / flat.UNIT, z / flat.UNIT) for y, z in profile]
    n = len(profile)
    faces = [(i, n + i, n + i + 1, i + 1)[::-1] for i in range(n - 1)]
    mesh = bpy.data.meshes.new("strip")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(material)
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    obj = bpy.data.objects.new("strip", mesh)
    bpy.context.collection.objects.link(obj)


def medallion():
    w, h = M["ui"]["ui-medallion"]
    flat.scene(w, h)
    brass = materials.metal("brass", rough=0.3, hammer=0.0, patina=0.3)
    light = materials.metal("light", base="#D4AA58", rough=0.24, hammer=0.0, patina=0.5)
    enamel = glaze.enamel("seat", "#263846", "#10191F", amount=0.7)
    flat.disc(0, 4, [(104, 4), (105, 20), (109, 27), (114, 22), (116, 16), (120, 24), (127, 32), (134, 28), (139, 16), (140, 0)], brass, segments=128)
    for i in range(24):
        a = 2 * math.pi * (i + 0.5) / 24
        if math.sin(a) > -0.82:
            flat.dome(math.cos(a) * 127, 4 + math.sin(a) * 127, 5, light, z=30)
    for a in (90,):
        x, y = math.cos(math.radians(a)) * 122, 4 + math.sin(math.radians(a)) * 122
        points = [(x, y + 18), (x + 9, y + 6), (x + 22, y), (x + 9, y - 6), (x, y - 14), (x - 9, y - 6), (x - 22, y), (x - 9, y + 6)]
        tokens.polygon(points[::-1], light, 30, 8, 3)
    cradle = [(-62, -86), (-44, -100), (0, -108), (44, -100), (62, -86), (58, -124), (34, -141), (0, -143), (-34, -141), (-58, -124)]
    tokens.polygon(cradle[::-1], light, 26, 16, 6)
    tokens.polygon([(x * 0.78, -121 + (y + 121) * 0.66) for x, y in cradle][::-1], enamel, 42, 5, 3)
    flat.finish("ui-medallion", common.out("ui-medallion.png"), 128)


def round_button():
    w, h = M["ui"]["ui-round"]
    flat.scene(w, h)
    brass = materials.metal("brass", rough=0.26, hammer=0.0, patina=0.7)
    face = materials.metal("face", base="#D9AF5C", bright="#FFEDB8", dark="#5A3C14", rough=0.36, hammer=0.0, patina=0.45)
    flat.disc(0, 0, [(58, 14), (60, 26), (66, 33), (72, 28), (76, 16), (76.5, 0)], brass)
    flat.disc(0, 0, [(0, 34), (30, 33), (48, 29), (55, 22), (58, 12)], face)
    for i in range(12):
        a = 2 * math.pi * i / 12
        flat.dome(math.cos(a) * 66, math.sin(a) * 66, 3.6, face, z=32)
    flat.finish("ui-round", common.out("ui-round.png"), 128)


def write_insets():
    table = {name: {"top": t, "left": l, "bottom": b, "right": r, "scale": 3} for name, (t, l, b, r) in INSETS.items()}
    with open(os.path.join(common.ART, "ui-insets.json"), "w") as f:
        json.dump(table, f, indent=2)
        f.write("\n")


def main(wanted):
    jobs = {name: (lambda n=name: button(n)) for name in M["ui"] if name.startswith("ui-button")}
    jobs.update({"ui-panel-wood": panel_wood, "ui-panel-parchment": panel_parchment, "ui-ribbon": ribbon, "ui-medallion": medallion, "ui-round": round_button})
    for name, job in jobs.items():
        if not wanted or any(name.startswith(w) for w in wanted):
            job()
            print("DONE", name)
    write_insets()


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
