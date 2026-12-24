import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common

M = common.MANIFEST

THEME = {"dawn": "#D9CBA6", "tide": "#2C7A80", "gloom": "#352A45", "ember": "#4A2A24",
         "grove": "#3F5E35", "prism": "#6A5A86", "slate": "#59646B"}
FRAME = {"w": "#E9DEC0", "u": "#2F7FC1", "b": "#3A3244", "r": "#C4472F", "g": "#4E8A45",
         "gold": "#D6AA4A", "artifact": "#8C98A0", "land": "#8A735C", "c": "#9AA0A4"}
BUTTON = {"primary": "#FF7A2F", "secondary": "#3E6D77", "danger": "#FF4D5E"}


def images():
    from PIL import Image, ImageDraw
    brass, dark = "#C99A45", "#7A5320"

    def canvas(size):
        return Image.new("RGBA", (size[0] * 2, size[1] * 2), (0, 0, 0, 0))

    def save(image, name):
        image.resize((image.width // 2, image.height // 2), Image.LANCZOS).save(common.out(name + ".png"))

    def plate(d, box, radius, fill, edge=brass, width=14):
        d.rounded_rectangle(box, radius, fill=edge, outline=dark, width=4)
        d.rounded_rectangle([box[0] + width, box[1] + width, box[2] - width, box[3] - width], max(2, radius - width), fill=fill)

    for name in M["frames"]["names"]:
        w, h = M["frames"]["size"]
        image = canvas((w, h))
        d = ImageDraw.Draw(image)
        plate(d, [4, 4, w * 2 - 5, h * 2 - 5], 80, FRAME[name], width=28)
        i = M["frames"]["inset"] * 2
        d.rounded_rectangle([i, i, w * 2 - i, h * 2 - i], 40, fill=(0, 0, 0, 0), outline=dark, width=6)
        save(image, "frame-" + name)
    for name in M["coins"]["names"]:
        w, h = M["coins"]["size"]
        image = canvas((w, h))
        d = ImageDraw.Draw(image)
        d.ellipse([4, 4, w * 2 - 5, h * 2 - 5], fill=FRAME[name], outline=dark, width=12)
        r = M["coins"]["windowRadius"] * 2
        hole = Image.new("L", image.size, 0)
        ImageDraw.Draw(hole).ellipse([w - r, h - r, w + r, h + r], fill=255)
        image.paste((0, 0, 0, 0), (0, 0), hole)
        d.ellipse([w - r - 14, h - r - 14, w + r + 14, h + r + 14], outline=brass, width=14)
        save(image, "coin-" + name)
    fills = {"pt": "#2A3540", "pt-hurt": "#B8323F", "pt-boost": "#1F8A6B", "loyalty": "#3A3050", "counter": "#35525A", "count": "#1E3440"}
    for name, (w, h) in M["badges"].items():
        image = canvas((w, h))
        plate(ImageDraw.Draw(image), [6, 6, w * 2 - 7, h * 2 - 7], min(w, h) - 8, fills[name])
        save(image, "badge-" + name)
    for name, (w, h) in M["ui"].items():
        image = canvas((w, h))
        d = ImageDraw.Draw(image)
        box = [6, 6, w * 2 - 7, h * 2 - 7]
        if name.startswith("ui-button"):
            drop = 16 if name.endswith("pressed") else 0
            plate(d, [6, 6 + drop, w * 2 - 7, h * 2 - 7], 70, BUTTON[name.split("-")[2]], width=22)
        elif name == "ui-panel-wood":
            plate(d, box, 70, "#6B4226", width=40)
        elif name == "ui-panel-parchment":
            plate(d, box, 50, "#F4E6C6", edge="#D9C295", width=20)
        elif name == "ui-ribbon":
            d.polygon([(10, 60), (w * 2 - 10, 60), (w * 2 - 90, h), (w * 2 - 10, h * 2 - 60), (10, h * 2 - 60), (90, h)], fill="#A8323C", outline=brass, width=10)
        elif name == "ui-medallion":
            d.ellipse(box, fill=brass, outline=dark, width=6)
            hole = Image.new("L", image.size, 0)
            ImageDraw.Draw(hole).ellipse([56, 56, w * 2 - 56, h * 2 - 56], fill=255)
            image.paste((0, 0, 0, 0), (0, 0), hole)
        else:
            d.ellipse(box, fill=brass, outline=dark, width=6)
            d.ellipse([36, 36, w * 2 - 36, h * 2 - 36], fill="#E0B660")
        save(image, name)
    for name, size in (("backdrop", M["backdrop"]), ("environment", M["environment"])):
        w, h = size
        ramp = Image.linear_gradient("L").resize((w, h))
        image = Image.composite(Image.new("RGB", (w, h), "#16202A"), Image.new("RGB", (w, h), "#2A4452"), ramp)
        png = common.work("placeholder", name + ".png")
        image.save(png)
        subprocess.run(["sips", "-s", "format", "heic", png, "--out", common.out(name + ".heic")], check=True, stdout=subprocess.DEVNULL)
    for name, colour in [("table", "#35525A")] + [("mat-" + t, c) for t, c in THEME.items()] + [("toy-" + t, "#C99A45") for t in M["toys"]]:
        Image.new("RGB", (16, 16), colour).save(common.work("placeholder", name + ".jpg"))


def box(name, x0, x1, y0, y1, z0, z1, pivot=(0, 0, 0)):
    p = [(x, y, z) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)]
    faces = [((0, 2, 3, 1), (0, 0, -1)), ((4, 5, 7, 6), (0, 0, 1)), ((0, 1, 5, 4), (0, -1, 0)),
             ((2, 6, 7, 3), (0, 1, 0)), ((0, 4, 6, 2), (-1, 0, 0)), ((1, 3, 7, 5), (1, 0, 0))]
    tris, normals, uvs = [], [], []
    for (a, b, c, d), n in faces:
        tris += [(a, b, c), (a, c, d)]
        normals += [n] * 6
        uvs += [(0, 0), (1, 0), (1, 1), (0, 0), (1, 1), (0, 1)]
    return {"name": name, "pivot": pivot, "points": p, "triangles": tris, "normals": normals, "uvs": uvs}


def models():
    import usdz
    w, d = M["table"]["surface"]
    usdz.write(common.out("table.usdz"), "table", [box("Body", -w / 2, w / 2, -d / 2, d / 2, -0.4, 0)], common.work("placeholder", "table.jpg"))
    mw, md = M["mats"]["size"]
    for t in M["mats"]["themes"]:
        usdz.write(common.out(f"mat-{t}.usdz"), "mat-" + t, [box("Body", -mw / 2, mw / 2, -md / 2, md / 2, 0, M["mats"]["top"])], common.work("placeholder", f"mat-{t}.jpg"))
    for t, spec in M["toys"].items():
        parts = [box("Body", -0.25, 0.25, -0.25, 0.25, 0, 0.3)]
        for i, part in enumerate(spec["parts"]):
            z = 0.3 + i * 0.12
            parts.append(box(part, -0.1, 0.1, -0.1, 0.1, z, z + 0.1, pivot=(0, 0, z)))
        usdz.write(common.out(f"toy-{t}.usdz"), "toy-" + t, parts, common.work("placeholder", f"toy-{t}.jpg"))


if __name__ == "__main__":
    if "bpy" in sys.modules or any("Blender" in a for a in sys.argv[:1]):
        models()
    else:
        images()
        subprocess.run([common.BLENDER, "-b", "--factory-startup", "-P", os.path.abspath(__file__)], check=True)
