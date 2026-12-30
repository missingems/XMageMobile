import math

import bpy
import numpy as np


def rounded_rect(half_w, half_d, radius, corner=14, step=0.4):
    points = []
    hw, hd, r = half_w - radius, half_d - radius, radius
    sides = [((hw, -hd), (hw, hd), 0.0), ((hw, hd), (-hw, hd), 90.0), ((-hw, hd), (-hw, -hd), 180.0), ((-hw, -hd), (hw, -hd), 270.0)]
    for start, end, angle in sides:
        a = math.radians(angle)
        n = (math.cos(a), math.sin(a))
        length = math.dist(start, end)
        count = max(1, int(math.ceil(length / step)))
        for i in range(count):
            t = i / count
            c = (start[0] + (end[0] - start[0]) * t, start[1] + (end[1] - start[1]) * t)
            points.append(((c[0] + n[0] * r, c[1] + n[1] * r), n))
        for i in range(corner):
            b = a + math.radians(90) * i / corner
            m = (math.cos(b), math.sin(b))
            points.append(((end[0] + m[0] * r, end[1] + m[1] * r), m))
    return points


def circle(cx, cy, segments, radius=0.0):
    out = []
    for i in range(segments):
        a = 2 * math.pi * i / segments
        n = (math.cos(a), math.sin(a))
        out.append(((cx + n[0] * radius, cy + n[1] * radius), n))
    return out


def mesh_object(name, verts, faces, atlas, grain, material, smooth_angle=50):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    for layer_name, data in (("atlas", atlas), ("grain", grain)):
        layer = mesh.uv_layers.new(name=layer_name)
        flat = np.array([c for face in data for uv in face for c in uv], np.float32)
        layer.uv.foreach_set("vector", flat)
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.set_sharp_from_angle(angle=math.radians(smooth_angle))
    mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def loft(name, path, profile, material, weight=1.0, closed=True, chunk=2.5, z=0.0, scale=None, smooth_angle=50, reference=None):
    count = len(path)
    verts = []
    for (p, n) in path:
        for offset, height in profile:
            k = scale(n, offset) if scale else offset
            verts.append((p[0] + n[0] * k, p[1] + n[1] * k, height + z))
    across = [0.0]
    for (o0, h0), (o1, h1) in zip(profile, profile[1:]):
        across.append(across[-1] + math.hypot(o1 - o0, h1 - h0))
    ref = max(o for o, _ in profile) * 0.7 if reference is None else reference
    along = [0.0]
    segments = count if closed else count - 1
    for i in range(segments):
        (p0, n0), (p1, n1) = path[i], path[(i + 1) % count]
        along.append(along[-1] + math.dist((p0[0] + n0[0] * ref, p0[1] + n0[1] * ref), (p1[0] + n1[0] * ref, p1[1] + n1[1] * ref)))
    faces, atlas, grain = [], [], []
    width = len(profile)
    island, island_start = 0, 0.0
    for i in range(segments):
        if along[i] - island_start >= chunk:
            island, island_start = island + 1, along[i]
        j1 = (i + 1) % count
        for j in range(width - 1):
            faces.append((i * width + j, i * width + j + 1, j1 * width + j + 1, j1 * width + j))
            corners = [(along[i], across[j]), (along[i], across[j + 1]), (along[i + 1], across[j + 1]), (along[i + 1], across[j])]
            grain.append(corners)
            atlas.append([(island * 50 + (s - island_start) * weight, t * weight) for s, t in corners])
    return mesh_object(name, verts, faces, atlas, grain, material, smooth_angle)


def lathe(name, centre, profile, material, segments=32, weight=1.0, z=0.0, chunk=99.0):
    return loft(name, circle(centre[0], centre[1], segments), [(max(r, 0.0006), h) for r, h in profile], material, weight=weight, z=z, chunk=chunk)


def fan(name, path, material, z=0.0, weight=1.0, size=(1.0, 1.0)):
    verts = [(p[0], p[1], z) for p, _ in path] + [(0.0, 0.0, z)]
    centre = len(path)
    faces, atlas, grain = [], [], []
    for i in range(len(path)):
        face = (i, (i + 1) % len(path), centre)
        faces.append(face)
        atlas.append([(verts[k][0] * weight, verts[k][1] * weight) for k in face])
        grain.append([(verts[k][0] / size[0] + 0.5, verts[k][1] / size[1] + 0.5) for k in face])
    return mesh_object(name, verts, faces, atlas, grain, material)


def star(name, centre, radius, material, points=8, inner=0.4, height=0.05, z=0.0, turn=0.0, weight=1.0):
    ring = []
    for i in range(points * 2):
        a = turn + math.pi / 2 + i * math.pi / points
        r = radius * (1.0 if i % 2 == 0 else inner)
        if points >= 8 and i % 4 == 2:
            r *= 0.68
        ring.append((centre[0] + math.cos(a) * r, centre[1] + math.sin(a) * r, z))
    verts = ring + [(centre[0], centre[1], z + height)]
    faces = [(i, (i + 1) % len(ring), len(ring)) for i in range(len(ring))]
    atlas = [[((verts[k][0] - centre[0]) * weight, (verts[k][1] - centre[1]) * weight) for k in f] for f in faces]
    return mesh_object(name, verts, faces, atlas, atlas, material, smooth_angle=10)


def join(objects, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.data.name = name
    return obj


def pack(objects, margin=0.004, rotate=True):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
        o.data.uv_layers.active = o.data.uv_layers["atlas"]
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.context.scene.tool_settings.use_uv_select_sync = True
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=rotate, scale=True, margin_method="FRACTION", margin=margin, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")


def data(obj, name, pivot=(0, 0, 0)):
    mesh = obj.data
    mesh.calc_loop_triangles()
    world = obj.matrix_world
    rotation = world.to_3x3()
    points = [tuple(world @ v.co) for v in mesh.vertices]
    uv = mesh.uv_layers["atlas"].uv
    normals = mesh.corner_normals
    triangles, out_normals, uvs = [], [], []
    for t in mesh.loop_triangles:
        triangles.append(tuple(t.vertices))
        for loop in t.loops:
            out_normals.append(tuple(rotation @ normals[loop].vector))
            uvs.append(tuple(uv[loop].vector))
    return {"name": name, "pivot": pivot, "points": points, "triangles": triangles, "normals": out_normals, "uvs": uvs}
