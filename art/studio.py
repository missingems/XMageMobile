import math
import os
import subprocess
import sys

import bpy
import numpy as np
from mathutils import Vector

import common


def init():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "METAL"
    prefs.kernel_optimization_level = "OFF"
    prefs.get_devices()
    for device in prefs.devices:
        device.use = device.type == "METAL"
    scene.cycles.device = "GPU"
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.01
    scene.cycles.sample_clamp_indirect = 6.0
    scene.view_settings.view_transform = "Standard"
    scene.render.film_transparent = True
    return scene


def image_from_array(name, array):
    h, w = array.shape[:2]
    image = bpy.data.images.new(name, w, h, alpha=True, float_buffer=True, is_data=False)
    rgba = np.ones((h, w, 4), np.float32)
    rgba[..., :3] = array[::-1, :, :3]
    image.pixels.foreach_set(rgba.ravel())
    image.pack()
    return image


def world(strength=1.0):
    w = bpy.data.worlds.new("room")
    bpy.context.scene.world = w
    w.use_nodes = True
    nodes = w.node_tree.nodes
    env = nodes.new("ShaderNodeTexEnvironment")
    env.image = image_from_array("env", np.load(common.work("env_world.npy")))
    background = nodes["Background"]
    background.inputs["Strength"].default_value = strength
    w.node_tree.links.new(env.outputs["Color"], background.inputs["Color"])


def aim(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()


def sun(colour, strength, azimuth, elevation, angle=8):
    light = bpy.data.lights.new("sun", "SUN")
    light.color, light.energy, light.angle = colour, strength, math.radians(angle)
    obj = bpy.data.objects.new("sun", light)
    bpy.context.collection.objects.link(obj)
    a, e = math.radians(azimuth), math.radians(elevation)
    obj.location = (math.cos(e) * math.cos(a) * 20, math.cos(e) * math.sin(a) * 20, math.sin(e) * 20)
    aim(obj, (0, 0, 0))
    return obj


def lamp(colour, power, location, size=1.0, target=None):
    light = bpy.data.lights.new("lamp", "AREA" if target else "POINT")
    light.color, light.energy = colour, power
    if target:
        light.size = size
    else:
        light.shadow_soft_size = size
    obj = bpy.data.objects.new("lamp", light)
    bpy.context.collection.objects.link(obj)
    obj.location = location
    if target:
        aim(obj, target)
    return obj


def camera(pitch, fov, distance, target, resolution, ortho=None):
    scene = bpy.context.scene
    data = bpy.data.cameras.new("camera")
    obj = bpy.data.objects.new("camera", data)
    bpy.context.collection.objects.link(obj)
    p = math.radians(pitch)
    obj.location = (target[0], target[1] - math.cos(p) * distance, target[2] + math.sin(p) * distance)
    obj.rotation_euler = (math.radians(90 - pitch), 0, 0)
    if ortho:
        data.type, data.ortho_scale = "ORTHO", ortho
    else:
        data.sensor_fit = "VERTICAL"
        data.angle = math.radians(fov)
    scene.camera = obj
    scene.render.resolution_x, scene.render.resolution_y = resolution
    return obj


def read(path):
    image = bpy.data.images.load(path, check_existing=False)
    w, h = image.size
    pixels = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(pixels)
    bpy.data.images.remove(image)
    return pixels.reshape(h, w, 4)[::-1].copy()


def render(name, samples, denoise=True):
    scene = bpy.context.scene
    scene.cycles.samples = samples
    scene.cycles.use_denoising = denoise
    scene.render.image_settings.file_format = "OPEN_EXR"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "32"
    path = common.work("render", name + ".exr")
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    out = common.work("render", name + ".npy")
    np.save(out, read(path))
    return out


def bake(obj, name, width, height, samples, margin=12):
    scene = bpy.context.scene
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.render.bake.view_from = "ACTIVE_CAMERA"
    scene.render.bake.margin = margin
    scene.render.bake.margin_type = "EXTEND"
    target = bpy.data.images.new(name, width, height, alpha=True, float_buffer=True)
    objects = obj if isinstance(obj, list) else [obj]
    for material in {slot.material for o in objects for slot in o.material_slots}:
        tree = material.node_tree
        node = tree.nodes.new("ShaderNodeTexImage")
        node.image = target
        for other in tree.nodes:
            other.select = False
        node.select = True
        tree.nodes.active = node
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
        o.data.uv_layers.active = o.data.uv_layers["atlas"]
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.bake(type="COMBINED", use_clear=True)
    pixels = np.empty(width * height * 4, np.float32)
    target.pixels.foreach_get(pixels)
    out = common.work("bake", name + ".npy")
    np.save(out, pixels.reshape(height, width, 4)[::-1])
    return out


def post(*args):
    subprocess.run([common.PYTHON, os.path.join(common.ART, "post.py"), *[str(a) for a in args]], check=True)


def emissive(obj, texture):
    material = bpy.data.materials.new("preview")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    nodes.clear()
    sample = nodes.new("ShaderNodeTexImage")
    sample.image = bpy.data.images.load(texture, check_existing=False)
    uv = nodes.new("ShaderNodeUVMap")
    uv.uv_map = "atlas"
    emission = nodes.new("ShaderNodeEmission")
    output = nodes.new("ShaderNodeOutputMaterial")
    links.new(uv.outputs["UV"], sample.inputs["Vector"])
    links.new(sample.outputs["Color"], emission.inputs["Color"])
    links.new(emission.outputs["Emission"], output.inputs["Surface"])
    obj.data.materials.clear()
    obj.data.materials.append(material)
    obj.data.polygons.foreach_set("material_index", [0] * len(obj.data.polygons))
