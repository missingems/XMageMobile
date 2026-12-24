import math

import bpy

import common


class Graph:
    def __init__(self, name):
        self.material = bpy.data.materials.new(name)
        self.material.use_nodes = True
        self.tree = self.material.node_tree
        self.shader = self.tree.nodes["Principled BSDF"]

    def node(self, kind, **settings):
        n = self.tree.nodes.new(kind)
        for key, value in settings.items():
            setattr(n, key, value)
        return n

    def link(self, out, into):
        self.tree.links.new(out, into)

    def set(self, name, value):
        socket = self.shader.inputs[name]
        if isinstance(value, bpy.types.NodeSocket):
            self.link(value, socket)
        else:
            socket.default_value = value

    def math(self, operation, a, b=None):
        n = self.node("ShaderNodeMath", operation=operation)
        for i, v in enumerate((a, b)):
            if v is None:
                continue
            if isinstance(v, bpy.types.NodeSocket):
                self.link(v, n.inputs[i])
            else:
                n.inputs[i].default_value = v
        return n.outputs[0]

    def mix(self, a, b, factor, blend="MIX"):
        n = self.node("ShaderNodeMix", data_type="RGBA", blend_type=blend)
        for socket, v in ((n.inputs[0], factor), (n.inputs[6], a), (n.inputs[7], b)):
            if isinstance(v, bpy.types.NodeSocket):
                self.link(v, socket)
            elif isinstance(v, (int, float)):
                socket.default_value = v
            else:
                socket.default_value = (*v, 1.0)
        return n.outputs[2]

    def uv(self, layer="grain", scale=(1, 1), offset=(0, 0)):
        u = self.node("ShaderNodeUVMap", uv_map=layer)
        m = self.node("ShaderNodeMapping")
        m.inputs["Scale"].default_value = (scale[0], scale[1], 1)
        m.inputs["Location"].default_value = (offset[0], offset[1], 0)
        self.link(u.outputs["UV"], m.inputs["Vector"])
        return m.outputs["Vector"]

    def position(self):
        return self.node("ShaderNodeNewGeometry").outputs["Position"]

    def image(self, path, vector, data=False, extension="REPEAT"):
        n = self.node("ShaderNodeTexImage", extension=extension, interpolation="Cubic")
        n.image = bpy.data.images.load(path, check_existing=True)
        if data:
            n.image.colorspace_settings.name = "Non-Color"
        self.link(vector, n.inputs["Vector"])
        return n.outputs["Color"]

    def noise(self, scale, detail=4, vector=None, roughness=0.55):
        n = self.node("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = roughness
        self.link(vector or self.position(), n.inputs["Vector"])
        return n.outputs["Fac"]

    def voronoi(self, scale, feature="F1", vector=None):
        n = self.node("ShaderNodeTexVoronoi", feature=feature)
        n.inputs["Scale"].default_value = scale
        self.link(vector or self.position(), n.inputs["Vector"])
        return n.outputs["Distance"]

    def range(self, value, from_min, from_max, to_min=0.0, to_max=1.0):
        n = self.node("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP")
        self.link(value, n.inputs["Value"])
        for name, v in (("From Min", from_min), ("From Max", from_max), ("To Min", to_min), ("To Max", to_max)):
            n.inputs[name].default_value = v
        return n.outputs["Result"]

    def pointiness(self, radius=0.03):
        ao = self.node("ShaderNodeAmbientOcclusion", samples=8)
        ao.inputs["Distance"].default_value = radius
        return ao.outputs["AO"]

    def edges(self, radius=0.025):
        bevel = self.node("ShaderNodeBevel", samples=8)
        bevel.inputs["Radius"].default_value = radius
        geometry = self.node("ShaderNodeNewGeometry")
        dot = self.node("ShaderNodeVectorMath", operation="DOT_PRODUCT")
        self.link(bevel.outputs["Normal"], dot.inputs[0])
        self.link(geometry.outputs["Normal"], dot.inputs[1])
        return self.range(dot.outputs["Value"], 0.985, 0.86)

    def bump(self, height, strength=0.3, distance=0.02, normal=None):
        n = self.node("ShaderNodeBump")
        n.inputs["Strength"].default_value = strength
        n.inputs["Distance"].default_value = distance
        self.link(height, n.inputs["Height"])
        if normal:
            self.link(normal, n.inputs["Normal"])
        return n.outputs["Normal"]


def wood(name="walnut", tint=(1, 1, 1), along=0.28, across=1.1, rough=0.34, wear=0.6, offset=(0, 0)):
    g = Graph(name)
    vector = g.uv("grain", (along, across), offset)
    colour = g.image(common.work("tex", "walnut.png"), vector)
    colour = g.mix(colour, tint, 1.0, "MULTIPLY")
    if wear:
        worn = g.math("MULTIPLY", g.edges(0.04), g.range(g.noise(9, 6), 0.35, 0.7))
        colour = g.mix(colour, common.linear("#C08C55"), g.math("MULTIPLY", worn, wear))
    g.set("Base Color", colour)
    g.set("Roughness", g.range(g.noise(2.5, 5), 0.3, 0.7, rough - 0.08, rough + 0.16))
    g.set("Coat Weight", 0.25)
    g.set("Coat Roughness", 0.18)
    height = g.image(common.work("tex", "walnut_height.png"), vector, data=True)
    g.set("Normal", g.bump(height, 0.35, 0.02))
    return g.material


def metal(name="brass", base="#B98C40", bright="#F6DA9A", dark="#40290F", rough=0.33, hammer=0.12, scale=14.0, patina=1.0):
    g = Graph(name)
    tone = g.noise(3.4, 8, roughness=0.65)
    colour = g.mix(common.linear(base), common.linear(dark), g.math("MULTIPLY", g.range(tone, 0.44, 0.66), 0.75 * patina))
    colour = g.mix(colour, common.linear(bright), g.math("MULTIPLY", g.edges(0.022), 0.8))
    crevice = g.range(g.pointiness(0.07), 0.95, 0.35)
    colour = g.mix(colour, common.linear(dark), g.math("MULTIPLY", crevice, 0.85 * patina))
    g.set("Base Color", colour)
    g.set("Metallic", 1.0)
    g.set("Roughness", g.range(g.noise(5, 6), 0.3, 0.7, rough - 0.1, rough + 0.14))
    dents = g.bump(g.voronoi(scale, "SMOOTH_F1"), hammer, 0.035)
    g.set("Normal", g.bump(g.noise(60, 2), 0.06, 0.01, dents))
    return g.material


def plain(name, colour, rough=0.5, metallic=0.0, coat=0.0, emission=None, strength=1.0):
    g = Graph(name)
    g.set("Base Color", (*common.linear(colour), 1))
    g.set("Roughness", rough)
    g.set("Metallic", metallic)
    g.set("Coat Weight", coat)
    if emission:
        g.set("Emission Color", (*common.linear(emission), 1))
        g.set("Emission Strength", strength)
    return g.material
