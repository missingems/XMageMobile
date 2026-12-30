import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
import noise


def direction(azimuth, elevation):
    return np.array([np.cos(elevation) * np.cos(azimuth), np.cos(elevation) * np.sin(azimuth), np.sin(elevation)], np.float32)


def radiance(d, mottle):
    z = d[..., 2:3]
    lin = lambda h: np.array(common.linear(h), np.float32)
    wall = lin("#1E3440") * 1.3
    floor = lin("#2A170C")
    ceiling = lin("#101820")
    colour = floor + (wall - floor) * noise.smooth(-0.35, 0.1, z)
    colour = colour + (ceiling - colour) * noise.smooth(0.25, 0.9, z)
    colour = colour * (0.55 + mottle[..., None] * 0.9)
    lamps = [
        (158, 38, 16, "#FFB45E", 14.0), (128, 16, 5, "#FF9A3C", 9.0), (62, 14, 4, "#FFC274", 7.0),
        (104, 8, 3, "#FF8A34", 5.0), (-150, 30, 9, "#FFCB8A", 3.0), (12, 34, 17, "#7FB6FF", 4.2),
        (-30, 18, 8, "#5C8FE0", 1.8), (-90, 72, 24, "#FFE2B8", 1.6), (75, 62, 14, "#FFD9A0", 2.4),
    ]
    for az, el, size, tint, power in lamps:
        dot = np.clip((d * direction(np.radians(az), np.radians(el))).sum(-1), -1, 1)
        angle = np.degrees(np.arccos(dot))
        core = np.exp(-((angle / size) ** 4))
        halo = np.exp(-((angle / (size * 2.8)) ** 2)) * 0.07
        colour = colour + lin(tint) * ((core + halo) * power)[..., None]
    return colour.astype(np.float32)


def panorama(w, h, centre_azimuth):
    u = (np.arange(w, dtype=np.float32) + 0.5) / w
    v = (np.arange(h, dtype=np.float32) + 0.5) / h
    azimuth = centre_azimuth - (u - 0.5) * 2 * np.pi
    elevation = (0.5 - v) * np.pi
    az, el = np.meshgrid(azimuth, elevation)
    d = np.stack([np.cos(el) * np.cos(az), np.cos(el) * np.sin(az), np.sin(el)], -1)
    return radiance(d, noise.fbm(h, w, 14, 7, 71, 5))


if __name__ == "__main__":
    import tone
    from PIL import Image

    np.save(common.work("env_world.npy"), panorama(1024, 512, 0.0))
    visible = tone.tonemap(panorama(*common.MANIFEST["environment"], np.pi / 2), 1.0)
    png = common.work("tmp", "environment.png")
    Image.fromarray((visible * 255 + 0.5).astype(np.uint8)).save(png)
    subprocess.run(["sips", "-s", "format", "heic", "-s", "formatOptions", "80", png, "--out", common.out("environment.heic")], check=True, stdout=subprocess.DEVNULL)
