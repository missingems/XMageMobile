import os
import shutil

from pxr import Gf, Sdf, Usd, UsdGeom, UsdShade, UsdUtils, Vt

import common


def yup(v):
    return (float(v[0]), float(v[2]), float(-v[1]))


def weld(part):
    index, points, normals, uvs, corners = {}, [], [], [], []
    flat = [i for t in part["triangles"] for i in t]
    for vertex, normal, uv in zip(flat, part["normals"], part["uvs"]):
        key = (int(vertex), tuple(round(float(v), 2) for v in normal), (round(float(uv[0]) * 8192), round(float(uv[1]) * 8192)))
        if key not in index:
            index[key] = len(points)
            points.append(tuple(round(float(v) * 4096) / 4096 for v in part["points"][int(vertex)]))
            normals.append(key[1])
            uvs.append((key[2][0] / 8192, key[2][1] / 8192))
        corners.append(index[key])
    triangles = [tuple(corners[i:i + 3]) for i in range(0, len(corners), 3)]
    return dict(part, points=points, normals=normals, uvs=uvs, triangles=triangles)


def write(path, root_name, parts, texture):
    stage_dir = common.work("usd", root_name, "x")[:-2]
    shutil.rmtree(stage_dir, ignore_errors=True)
    os.makedirs(os.path.join(stage_dir, "textures"))
    tex_name = root_name + os.path.splitext(texture)[1]
    shutil.copy(texture, os.path.join(stage_dir, "textures", tex_name))

    layer = os.path.join(stage_dir, root_name + ".usdc")
    stage = Usd.Stage.CreateNew(layer)
    UsdGeom.SetStageUpAxis(stage, UsdGeom.Tokens.y)
    UsdGeom.SetStageMetersPerUnit(stage, 1.0)
    prim_name = "".join(c if c.isalnum() else "_" for c in root_name)
    root = UsdGeom.Xform.Define(stage, "/" + prim_name)
    stage.SetDefaultPrim(root.GetPrim())

    material = UsdShade.Material.Define(stage, f"/{prim_name}/Baked")
    surface = UsdShade.Shader.Define(stage, f"/{prim_name}/Baked/Surface")
    surface.CreateIdAttr("UsdPreviewSurface")
    surface.CreateInput("roughness", Sdf.ValueTypeNames.Float).Set(1.0)
    surface.CreateInput("metallic", Sdf.ValueTypeNames.Float).Set(0.0)
    reader = UsdShade.Shader.Define(stage, f"/{prim_name}/Baked/UV")
    reader.CreateIdAttr("UsdPrimvarReader_float2")
    reader.CreateInput("varname", Sdf.ValueTypeNames.Token).Set("st")
    reader.CreateOutput("result", Sdf.ValueTypeNames.Float2)
    sampler = UsdShade.Shader.Define(stage, f"/{prim_name}/Baked/Color")
    sampler.CreateIdAttr("UsdUVTexture")
    sampler.CreateInput("file", Sdf.ValueTypeNames.Asset).Set(Sdf.AssetPath("textures/" + tex_name))
    sampler.CreateInput("sourceColorSpace", Sdf.ValueTypeNames.Token).Set("sRGB")
    sampler.CreateInput("wrapS", Sdf.ValueTypeNames.Token).Set("clamp")
    sampler.CreateInput("wrapT", Sdf.ValueTypeNames.Token).Set("clamp")
    sampler.CreateInput("st", Sdf.ValueTypeNames.Float2).ConnectToSource(reader.ConnectableAPI(), "result")
    sampler.CreateOutput("rgb", Sdf.ValueTypeNames.Float3)
    surface.CreateInput("diffuseColor", Sdf.ValueTypeNames.Color3f).ConnectToSource(sampler.ConnectableAPI(), "rgb")
    material.CreateSurfaceOutput().ConnectToSource(surface.ConnectableAPI(), "surface")

    parts = [weld(part) for part in parts]
    for part in parts:
        pivot = yup(part.get("pivot", (0, 0, 0)))
        xform = UsdGeom.Xform.Define(stage, f"/{prim_name}/{part['name']}")
        xform.AddTranslateOp().Set(Gf.Vec3d(*pivot))
        mesh = UsdGeom.Mesh.Define(stage, f"/{prim_name}/{part['name']}/{part['name']}Mesh")
        points = [Gf.Vec3f(*[a - b for a, b in zip(yup(v), pivot)]) for v in part["points"]]
        mesh.CreatePointsAttr(points)
        tris = part["triangles"]
        mesh.CreateFaceVertexCountsAttr([3] * len(tris))
        mesh.CreateFaceVertexIndicesAttr([int(i) for t in tris for i in t])
        mesh.CreateSubdivisionSchemeAttr(UsdGeom.Tokens.none)
        mesh.CreateExtentAttr(UsdGeom.PointBased.ComputeExtent(Vt.Vec3fArray(points)))
        mesh.CreateNormalsAttr([Gf.Vec3f(*yup(n)) for n in part["normals"]])
        mesh.SetNormalsInterpolation(UsdGeom.Tokens.vertex)
        st = UsdGeom.PrimvarsAPI(mesh).CreatePrimvar("st", Sdf.ValueTypeNames.TexCoord2fArray, UsdGeom.Tokens.vertex)
        st.Set([Gf.Vec2f(float(u), float(v)) for u, v in part["uvs"]])
        UsdShade.MaterialBindingAPI.Apply(mesh.GetPrim()).Bind(material)

    stage.GetRootLayer().Save()
    if os.path.exists(path):
        os.remove(path)
    if not UsdUtils.CreateNewUsdzPackage(Sdf.AssetPath(layer), path):
        raise RuntimeError("usdz failed: " + path)
    triangles = sum(len(p["triangles"]) for p in parts)
    print(f"USDZ {os.path.basename(path)} triangles={triangles} bytes={os.path.getsize(path)}")
