import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np

import common
import flat
import materials
import studio


def box(x, y, z, w, d, h, material, turn=0.0, lean=0.0, bevel=0.06):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z + h / 2))
    obj = bpy.context.object
    obj.scale = (w, d, h)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler = (0, lean, turn)
    modifier = obj.modifiers.new("bevel", "BEVEL")
    modifier.width, modifier.segments = bevel, 2
    obj.data.materials.append(material)
    return obj


def turned(x, y, z, profile, material):
    obj = flat.disc(x * flat.UNIT, y * flat.UNIT, [(r * flat.UNIT, h * flat.UNIT) for r, h in profile], material, segments=32, z=z * flat.UNIT)
    return obj


def main():
    scene = studio.init()
    scene.render.film_transparent = False
    rng = np.random.default_rng(5)
    world = bpy.data.worlds.new("night")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (*common.linear("#101C26"), 1)

    shelf = materials.wood("shelf", tint=(0.8, 0.75, 0.75), wear=0)
    wall = materials.plain("wall", "#1B3440", rough=0.9, emission="#1C4450", strength=0.32)
    brass = materials.metal("brass")
    books = [materials.plain(f"book{i}", c, rough=0.6) for i, c in enumerate(("#7A2E2A", "#2E5C57", "#8A6A34", "#3D3660", "#31493A", "#6B4226", "#B9A074"))]
    glass = [materials.plain(f"jar{i}", c, rough=0.08, coat=1.0, emission=c, strength=s) for i, (c, s) in enumerate((("#2F8F86", 0.35), ("#8A4FB0", 0.25), ("#C9862F", 0.5), ("#3C78B8", 0.25)))]
    flame = materials.plain("flame", "#FFB45E", emission="#FFA23C", strength=38)
    fairy = materials.plain("fairy", "#FFD89A", emission="#FFC46A", strength=26)
    moon = materials.plain("moon", "#9CC8FF", emission="#8FBFFF", strength=1.7)

    box(0, 2.6, -6, 40, 0.5, 16, wall)
    box(9.6, 2.3, 0.6, 3.6, 0.2, 5.0, moon, bevel=0.3)
    for k in (-0.6, 0.6):
        box(9.6 + k, 2.1, 0.6, 0.14, 0.15, 5.0, shelf)
    box(9.6, 2.1, 3.0, 3.8, 0.15, 0.14, shelf)
    for level in (-2.7, -0.2, 2.3):
        box(0, 1.5, level, 34, 2.0, 0.22, shelf)
        x = -15.0
        while x < 15.0:
            base = level + 0.22
            kind = rng.integers(0, 6)
            if 7.6 < x < 11.6 and level > -1:
                x += 0.6
                continue
            if kind in (0, 1):
                for _ in range(int(rng.integers(3, 8))):
                    w, h = rng.uniform(0.18, 0.34), rng.uniform(1.0, 1.75)
                    box(x, 1.5, base, w, 1.0, h, books[rng.integers(0, len(books))], lean=rng.uniform(-0.04, 0.04), bevel=0.04)
                    box(x, 0.99, base + h * 0.74, w * 0.9, 0.03, 0.08, brass, bevel=0.01)
                    x += w + 0.02
                x += 0.35
            elif kind == 2:
                r = rng.uniform(0.3, 0.5)
                turned(x + r, 1.2, base, [(0, r * 2.9), (r * 0.42, r * 2.85), (r * 0.42, r * 2.4), (r * 0.9, r * 2.0), (r, r * 1.0), (r * 0.85, 0.05), (0, 0)], glass[rng.integers(0, 4)])
                turned(x + r, 1.2, base + r * 2.85, [(0, 0.2), (r * 0.45, 0.18), (r * 0.48, 0.0)], brass)
                x += r * 2 + 0.4
            elif kind == 3:
                turned(x + 0.45, 0.9, base, [(0, 0.16), (0.3, 0.12), (0.45, 0.0)], brass)
                turned(x + 0.45, 0.9, base + 0.12, [(0, 0.62), (0.13, 0.6), (0.15, 0.0)], materials.plain("tallow", "#E8D8B0", rough=0.5))
                turned(x + 0.45, 0.9, base + 0.76, [(0, 0.34), (0.07, 0.2), (0.11, 0.09), (0.06, 0.0)], flame)
                studio.lamp((1.0, 0.56, 0.2), 55, (x + 0.45, 0.4, base + 1.0), 0.2)
                x += 1.5
            elif kind == 4:
                turned(x + 0.7, 1.4, base, [(0, 0.3), (0.55, 0.26), (0.6, 0.0)], shelf)
                for tilt in (0.0, 1.2, 2.3):
                    bpy.ops.mesh.primitive_torus_add(major_radius=0.62, minor_radius=0.045, location=(x + 0.7, 1.4, base + 0.95), rotation=(tilt, tilt * 0.6, 0))
                    bpy.context.object.data.materials.append(brass)
                bpy.ops.mesh.primitive_uv_sphere_add(radius=0.2, location=(x + 0.7, 1.4, base + 0.95))
                bpy.context.object.data.materials.append(glass[2])
                x += 1.9
            else:
                y = base
                for _ in range(int(rng.integers(2, 4))):
                    w, h = rng.uniform(1.0, 1.6), rng.uniform(0.2, 0.32)
                    box(x + 0.8, 1.4, y, w, 1.1, h, books[rng.integers(0, len(books))], turn=rng.uniform(-0.2, 0.2))
                    y += h
                x += 2.0
    for i in range(90):
        x = rng.uniform(-15, 15)
        z = 4.3 + 0.45 * math.cos(x * 0.9) + rng.uniform(-0.12, 0.12)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.045, location=(x, rng.uniform(-0.6, 1.0), z))
        bpy.context.object.data.materials.append(fairy)
    for x, z in ((-7.5, 1.9), (6.2, -0.7), (-2.0, -3.1), (13.0, 2.0)):
        turned(x, 0.2, z, [(0, 0.34), (0.18, 0.28), (0.24, 0.0), (0.18, -0.06)], flame)
        turned(x, 0.2, z + 0.3, [(0, 0.34), (0.3, 0.16), (0.42, 0.0)], brass)
        studio.lamp((1.0, 0.62, 0.26), 130, (x, -0.2, z), 0.3)

    studio.sun((0.45, 0.62, 1.0), 0.5, -20, 35, angle=30)
    studio.lamp((1.0, 0.68, 0.4), 500, (-8, -5, 3), 4.0, (-3, 1.5, 0))
    studio.lamp((0.3, 0.55, 0.8), 250, (6, -6, 4), 4.0, (3, 1.5, 0))

    width, height = common.MANIFEST["backdrop"]
    camera = studio.camera(0, 40, 17.0, (0.0, 0.0, 0.6), (width, height))
    camera.data.sensor_fit = "HORIZONTAL"
    camera.data.angle = math.radians(56)
    camera.data.dof.use_dof = True
    camera.data.dof.focus_distance = 8.5
    camera.data.dof.aperture_fstop = 0.10
    path = studio.render("backdrop", 128)
    png = common.work("tmp", "backdrop_final.png")
    studio.post("over", path, png, "none", 0.9)
    import subprocess
    subprocess.run(["sips", "-s", "format", "heic", "-s", "formatOptions", "82", png, "--out", common.out("backdrop.heic")], check=True, stdout=subprocess.DEVNULL)


main()
