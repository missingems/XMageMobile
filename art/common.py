import json
import os

ART = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(ART)
OUT = os.path.join(ROOT, "app", "XMageMobile", "Resources", "Table")
WORK = os.environ.get("ART_WORK", os.path.join(ART, "build"))
BLENDER = os.path.expanduser("~/Developer/Tools3D/Blender.app/Contents/MacOS/Blender")
PYTHON = "/usr/bin/python3"

with open(os.path.join(ART, "manifest.json")) as f:
    MANIFEST = json.load(f)

PALETTE = {
    "ink": "#16202A", "night": "#1E3440", "slate": "#35525A",
    "walnut": "#6B4226", "walnut_light": "#94623A",
    "brass": "#C99A45", "brass_light": "#FFE3A1", "brass_dark": "#7A5320",
    "parchment": "#F4E6C6", "ember": "#FF7A2F", "mint": "#5CFFC9",
    "rose": "#FF4D5E", "azure": "#5CB8FF",
}


def rgb(name):
    h = PALETTE.get(name, name).lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def linear(name):
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb(name))


def work(*parts):
    path = os.path.join(WORK, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def out(name):
    os.makedirs(OUT, exist_ok=True)
    return os.path.join(OUT, name)
