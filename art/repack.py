import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pxr import Usd, UsdGeom

import common
import usdz


def zup(v):
    return (float(v[0]), float(-v[2]), float(v[1]))


def main(name):
    stage = Usd.Stage.Open(common.out(name + ".usdz"))
    parts = []
    for child in stage.GetDefaultPrim().GetChildren():
        if child.GetTypeName() != "Xform":
            continue
        pivot = UsdGeom.Xformable(child).GetOrderedXformOps()[0].Get()
        mesh = UsdGeom.Mesh(child.GetChildren()[0])
        indices = mesh.GetFaceVertexIndicesAttr().Get()
        parts.append({
            "name": child.GetName(), "pivot": zup(pivot),
            "points": [zup([p[i] + pivot[i] for i in range(3)]) for p in mesh.GetPointsAttr().Get()],
            "triangles": [tuple(indices[i:i + 3]) for i in range(0, len(indices), 3)],
            "normals": [zup(n) for n in mesh.GetNormalsAttr().Get()],
            "uvs": [tuple(u) for u in UsdGeom.PrimvarsAPI(mesh).GetPrimvar("st").Get()],
        })
    usdz.write(common.out(name + ".usdz"), name, parts, common.work("bake", name + ".jpg"))


main(sys.argv[sys.argv.index("--") + 1])
