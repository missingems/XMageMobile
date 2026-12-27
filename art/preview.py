import os
import sys
import zipfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy

import common
import studio


def load(name, offset=(0, 0, 0)):
    before = set(bpy.context.scene.objects)
    bpy.ops.wm.usd_import(filepath=common.out(name + ".usdz"))
    with zipfile.ZipFile(common.out(name + ".usdz")) as archive:
        entry = next(n for n in archive.namelist() if n.endswith(".jpg"))
        path = common.work("tmp", name + "_preview.jpg")
        with open(path, "wb") as f:
            f.write(archive.read(entry))
    added = [o for o in bpy.context.scene.objects if o not in before]
    for obj in added:
        if obj.parent is None:
            obj.location.x += offset[0]
            obj.location.y += offset[1]
            obj.location.z += offset[2]
        if obj.type == "MESH":
            studio.emissive(obj, path)
            sample = next(n for n in obj.data.materials[0].node_tree.nodes if n.type == "UVMAP")
            sample.uv_map = obj.data.uv_layers[0].name
    return added


def main(output, near, far, toys):
    studio.init()
    load("table")
    load("mat-" + near, (0, -1.55, 0.0))
    load("mat-" + far, (0, 1.55, 0.0))
    if toys:
        for name, at in zip(common.MANIFEST["toys"], common.MANIFEST["table"]["camera"] and common.MANIFEST["table"]["toyAnchors"].values()):
            load("toy-" + name, (at[0], -at[2], at[1]))
    studio.camera(58, 40, 13.1, (0.0, -0.12, 0.0), (2034, 1398))
    path = studio.render("preview_" + output, 24, denoise=False)
    studio.post("flat", path, common.work("shots", output + ".png"), common.out("backdrop.heic"))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    main(args[0], args[1], args[2], len(args) > 3)
