import common
import materials


def enamel(name, colour, deep, rough=0.14, mottle=2.5, amount=0.6, hammer=0.0):
    g = materials.Graph(name)
    tone = g.range(g.noise(mottle, 5), 0.35, 0.68)
    g.set("Base Color", g.mix(common.linear(colour), common.linear(deep), g.math("MULTIPLY", tone, amount)))
    g.set("Roughness", g.range(g.noise(4, 4), 0.3, 0.7, rough * 0.7, rough * 1.5))
    g.set("Coat Weight", 0.6)
    g.set("Coat Roughness", 0.08)
    g.set("Specular IOR Level", 0.35)
    if hammer:
        g.set("Normal", g.bump(g.voronoi(9, "SMOOTH_F1"), hammer, 0.04))
    return g.material


def veined(name, colour, vein, rough=0.2, scale=1.4, width=0.03, coat=0.6, edge=None):
    g = materials.Graph(name)
    warp = g.node("ShaderNodeTexNoise")
    warp.inputs["Scale"].default_value = scale * 1.7
    warp.inputs["Detail"].default_value = 6
    warp.inputs["Distortion"].default_value = 1.6
    g.link(g.position(), warp.inputs["Vector"])
    distance = g.math("ABSOLUTE", g.math("SUBTRACT", warp.outputs["Fac"], 0.5))
    line = g.range(distance, width, 0.0)
    base = g.mix(common.linear(colour), common.linear(vein), g.math("MULTIPLY", line, 0.85))
    if edge:
        base = g.mix(base, common.linear(edge), g.math("MULTIPLY", g.edges(0.07), 0.7))
    g.set("Base Color", base)
    g.set("Roughness", g.range(g.noise(6, 4), 0.3, 0.7, rough * 0.7, rough * 1.4))
    g.set("Coat Weight", coat)
    g.set("Coat Roughness", 0.1)
    g.set("Normal", g.bump(g.noise(14, 4), 0.08, 0.02))
    return g.material


def stone(name, colour, dark, speck, rough=0.7, pits=0.5, scale=1.0):
    g = materials.Graph(name)
    tone = g.range(g.noise(1.6 * scale, 8, roughness=0.65), 0.3, 0.7)
    base = g.mix(common.linear(colour), common.linear(dark), tone)
    base = g.mix(base, common.linear(speck), g.math("MULTIPLY", g.range(g.noise(22 * scale, 2), 0.6, 0.72), 0.7))
    base = g.mix(base, common.linear(dark), g.math("MULTIPLY", g.range(g.pointiness(0.08), 0.95, 0.4), 0.7))
    base = g.mix(base, common.linear(speck), g.math("MULTIPLY", g.edges(0.05), g.range(g.noise(12, 5), 0.4, 0.66)))
    g.set("Base Color", base)
    g.set("Roughness", rough)
    holes = g.range(g.voronoi(9 * scale), 0.0, 0.35)
    g.set("Normal", g.bump(g.noise(8 * scale, 9, roughness=0.7), pits, 0.06, g.bump(holes, pits * 0.5, 0.03)))
    return g.material
