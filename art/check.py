import os
import re
import subprocess
import sys
import zipfile

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common

M = common.MANIFEST
problems = []


def need(condition, message):
    if not condition:
        problems.append(message)


def numbers(text):
    return [float(v) for v in re.findall(r"-?\d+(?:\.\d+)?(?:e-?\d+)?", text)]


def usd(name):
    path = common.out(name)
    if not os.path.exists(path):
        problems.append("missing " + name)
        return None
    text = subprocess.run(["/usr/bin/usdcat", path], capture_output=True, text=True, check=True).stdout
    need('upAxis = "Y"' in text, name + " not Y-up")
    need("metersPerUnit = 1\n" in text, name + " metersPerUnit")
    need(any(i.endswith((".jpg", ".heic")) for i in zipfile.ZipFile(path).namelist()), name + " has no texture")
    offsets = [tuple(numbers(m)) for m in re.findall(r"double3 xformOp:translate = \(([^)]*)\)", text)]
    boxes = []
    for offset, points in zip(offsets, re.findall(r"point3f\[\] points = \[(.*?)\]\n", text)):
        values = numbers(points)
        for axis in range(3):
            column = [v + offset[axis] for v in values[axis::3]]
            boxes.append((axis, min(column), max(column)))
    bounds = [(min(b[1] for b in boxes if b[0] == a), max(b[2] for b in boxes if b[0] == a)) for a in range(3)]
    triangles = sum(len(numbers(m)) for m in re.findall(r"faceVertexCounts = \[(.*?)\]", text))
    parts = re.findall(r'def Xform "(\w+)"', text)[1:]
    print(f"{name:22} tris={triangles:6} x={bounds[0][0]:+.2f}..{bounds[0][1]:+.2f} y={bounds[1][0]:+.3f}..{bounds[1][1]:+.3f} z={bounds[2][0]:+.2f}..{bounds[2][1]:+.2f} kB={os.path.getsize(path) // 1024}")
    return bounds, triangles, parts


def image(name, size, window=None, alpha=True):
    path = common.out(name)
    if not os.path.exists(path):
        problems.append("missing " + name)
        return
    if name.endswith(".heic"):
        info = subprocess.run(["sips", "-g", "pixelWidth", "-g", "pixelHeight", path], capture_output=True, text=True).stdout
        need([int(v) for v in re.findall(r"pixel\w+: (\d+)", info)] == list(size), name + " size")
        return
    picture = Image.open(path)
    need(list(picture.size) == list(size), f"{name} size {picture.size} != {size}")
    if alpha:
        need(picture.mode == "RGBA", name + " has no alpha")
        if picture.mode != "RGBA":
            return
        a = picture.getchannel("A")
        need(a.getpixel((0, 0)) < 8, name + " corner not transparent")
    if window:
        need(a.crop(window).getextrema()[1] == 0, name + " window not transparent")


result = usd(M["table"]["file"])
if result:
    bounds, triangles, _ = result
    need(triangles <= M["table"]["maxTriangles"], "table too many triangles")
    need(bounds[0][1] >= M["table"]["surface"][0] / 2 - 0.01, "table narrow")
for theme in M["mats"]["themes"]:
    result = usd(f"mat-{theme}.usdz")
    if result:
        bounds = result[0]
        need(abs(bounds[0][1] - 3.2) < 0.03 and abs(bounds[2][1] - 1.3) < 0.03, f"mat-{theme} footprint {bounds}")
for toy, spec in M["toys"].items():
    result = usd(f"toy-{toy}.usdz")
    if result:
        bounds, _, parts = result
        need(abs(bounds[1][0]) < 0.02, f"toy-{toy} foot not at origin {bounds[1]}")
        need(all(p in parts for p in spec["parts"]), f"toy-{toy} parts {parts}")

w, h = M["frames"]["size"]
i = M["frames"]["inset"] + 30
for name in M["frames"]["names"]:
    image(f"frame-{name}.png", (w, h), window=(i, i, w - i, h - i))
w, h = M["coins"]["size"]
r = int(M["coins"]["windowRadius"] * 0.68)
for name in M["coins"]["names"]:
    image(f"coin-{name}.png", (w, h), window=(w // 2 - r, h // 2 - r, w // 2 + r, h // 2 + r))
for name, size in M["badges"].items():
    image(f"badge-{name}.png", size)
for name, size in M["ui"].items():
    image(name + ".png", size, window=(100, 100, 188, 188) if name == "ui-medallion" else None)
image("backdrop.heic", M["backdrop"])
image("environment.heic", M["environment"])

total = sum(os.path.getsize(os.path.join(common.OUT, f)) for f in os.listdir(common.OUT) if not f.startswith(("sfx-", "amb-")))
print(f"art total {total / 1e6:.1f} MB")
need(total < 45e6, "folder too big")
for p in problems:
    print("PROBLEM", p)
sys.exit(1 if problems else 0)
