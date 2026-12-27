import math

import bpy
import numpy as np

import common
import geo
import materials
import studio

UNIT = 100.0


def studio_env():
    h, w = 256, 512
    u = (np.arange(w) + 0.5) / w
    v = (np.arange(h) + 0.5) / h
    az, el = np.meshgrid(-(u - 0.5) * 2 * np.pi, (0.5 - v) * np.pi)
    d = np.stack([np.cos(el) * np.cos(az), np.cos(el) * np.sin(az), np.sin(el)], -1)

    def box(azimuth, elevation, size, tint, power):
        a, e = math.radians(azimuth), math.radians(elevation)
        ref = np.array([math.cos(e) * math.cos(a), math.cos(e) * math.sin(a), math.sin(e)])
        angle = np.degrees(np.arccos(np.clip(d @ ref, -1, 1)))
        return np.exp(-((angle / size) ** 4))[..., None] * np.array(tint) * power

    colour = np.zeros((h, w, 3)) + np.array([0.16, 0.13, 0.11])
    colour += np.clip(d[..., 2:3], 0, 1) * np.array([0.18, 0.15, 0.12])
    colour += np.clip(d @ np.array([-0.62, 0.62, 0.3]), 0, 1)[..., None] * np.array([0.7, 0.55, 0.38])
    colour += box(135, 52, 26, (1.0, 0.86, 0.66), 3.2) + box(118, 18, 12, (1.0, 0.7, 0.4), 3.0)
    colour += box(-35, 34, 20, (0.45, 0.66, 1.0), 1.3) + box(100, 78, 14, (1.0, 0.95, 0.85), 1.0)
    return colour.astype(np.float32)


def scene(width, height):
    studio.init()
    np.save(common.work("env_world.npy_sprite.npy"), studio_env())
    world = bpy.data.worlds.new("sprite")
    bpy.context.scene.world = world
    world.use_nodes = True
    nodes = world.node_tree.nodes
    env = nodes.new("ShaderNodeTexEnvironment")
    env.image = studio.image_from_array("sprite_env", studio_env())
    world.node_tree.links.new(env.outputs["Color"], nodes["Background"].inputs["Color"])
    studio.sun((1.0, 0.9, 0.76), 2.2, 130, 42, angle=24)
    studio.sun((0.6, 0.75, 1.0), 0.45, -40, 35, angle=40)
    studio.camera(90, 40, 30, (0, 0, 0), (width * 2, height * 2), ortho=max(width, height) / UNIT)


def rect(width, height, radius, corner=20):
    r = min(radius, width / 2, height / 2)
    return geo.rounded_rect(width / 2 / UNIT, height / 2 / UNIT, r / UNIT, corner=corner, step=0.3)


def slab(width, height, radius, profile, material, z=0.0, offset=(0, 0), name="slab"):
    edge = max(o for o, _ in profile)
    inset = max(2.0, min(radius, width / 2 - edge - 1, height / 2 - edge - 1))
    path = rect(width - 2 * edge, height - 2 * edge, max(2.0, inset - edge) if radius > edge + 2 else 2.0)
    local = [(o / UNIT, h / UNIT) for o, h in profile]
    parts = [geo.loft(name, path, local, material, z=z / UNIT, chunk=99, smooth_angle=45)]
    top = local[0]
    if top[0] == 0:
        parts.append(geo.fan(name + "_top", path, material, z=(z / UNIT) + top[1]))
    for part in parts:
        part.location = (offset[0] / UNIT, offset[1] / UNIT, 0)
    return parts


def ring(inner_w, inner_h, inner_radius, profile, material, z=0.0, offset=(0, 0), name="ring"):
    path = rect(inner_w, inner_h, inner_radius)
    part = geo.loft(name, path, [(o / UNIT, h / UNIT) for o, h in profile], material, z=z / UNIT, chunk=99, smooth_angle=45)
    part.location = (offset[0] / UNIT, offset[1] / UNIT, 0)
    return part


def disc(x, y, profile, material, segments=96, name="disc", z=0.0):
    return geo.lathe(name, (x / UNIT, y / UNIT), [(r / UNIT, h / UNIT) for r, h in profile], material, segments=segments, z=z / UNIT)


def dome(x, y, radius, material, z=0.0, name="stud"):
    profile = [(0, radius * 0.8), (radius * 0.55, radius * 0.66), (radius * 0.9, radius * 0.34), (radius, 0), (radius * 1.05, -radius * 0.4)]
    return disc(x, y, profile, material, segments=24, name=name, z=z)


def finish(name, target, samples=96):
    path = studio.render(name, samples)
    studio.post("sprite", path, target, 1.0, 2)
