import os
import subprocess
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
import tone


def to_image(array):
    return Image.fromarray((np.clip(array, 0, 1) * 255 + 0.5).astype(np.uint8))


def solid(source, target, exposure=1.0, quality=90):
    rgb = tone.tonemap(np.load(source), float(exposure))
    to_image(rgb).save(target, quality=int(quality), subsampling=0 if int(quality) >= 92 else 2) if target.endswith(".jpg") else to_image(rgb).save(target)


def over(source, target, backdrop, exposure=1.0, rgb=None):
    data = np.load(source)
    alpha = np.clip(data[..., 3:4], 0, 1)
    straight = data[..., :3] / np.maximum(alpha, 1e-4)
    if rgb is None:
        rgb = tone.tonemap(straight, float(exposure))
    h, w = alpha.shape[:2]
    if os.path.exists(backdrop):
        png = common.work("tmp", "backdrop.png")
        subprocess.run(["sips", "-s", "format", "png", backdrop, "--out", png], check=True, stdout=subprocess.DEVNULL)
        bg = Image.open(png).convert("RGB")
        scale = max(w / bg.width, h * 0.62 / bg.height)
        bg = bg.resize((int(bg.width * scale), int(bg.height * scale)))
        canvas = Image.new("RGB", (w, h), (22, 32, 42))
        canvas.paste(bg, ((w - bg.width) // 2, 0))
        back = np.asarray(canvas, np.float32) / 255
        fade = np.clip((np.arange(h) - h * 0.28) / (h * 0.22), 0, 1)[:, None, None]
        back = back * (1 - fade) + np.array(common.rgb("ink"), np.float32) * fade
    else:
        back = np.array(common.rgb("night"), np.float32)
    to_image(rgb * alpha + back * (1 - alpha)).save(target)


def flat(source, target, backdrop):
    data = np.load(source)
    alpha = np.clip(data[..., 3:4], 0, 1)
    straight = data[..., :3] / np.maximum(alpha, 1e-4)
    over(source, target, backdrop, rgb=tone.encode(straight))


def sprite(source, target, exposure=1.0, shrink=2):
    data = np.load(source)
    k = int(shrink)
    h, w = data.shape[0] // k, data.shape[1] // k
    data = data[:h * k, :w * k].reshape(h, k, w, k, 4).mean((1, 3))
    alpha = np.clip(data[..., 3:4], 0, 1)
    straight = data[..., :3] / np.maximum(alpha, 1e-4)
    rgb = tone.tonemap(straight, float(exposure))
    alpha = np.where(alpha < 0.004, 0, alpha)
    rgb = np.where(alpha > 0, rgb, 0)
    to_image(np.concatenate([rgb, alpha], -1)).save(target, optimize=True)


if __name__ == "__main__":
    globals()[sys.argv[1]](*sys.argv[2:])
