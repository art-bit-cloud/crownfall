"""Prepares the night panorama: takes the moon out of it, so that the game draws it apart, sharp and with its own size.
Usage: blender --background --factory-startup --python art/sky.py"""
import os
import sys
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "map"))
from make_ground import TEXTURES, write_png

CX, CY, R = 1202.0, 260.0, 73.0

image = bpy.data.images.load(os.path.join(HERE, "sky", "night_v1.png"))
image.colorspace_settings.name = "Non-Color"
w, h = image.size
data = np.empty(w * h * 4, np.float32)
image.pixels.foreach_get(data)
data = data.reshape(h, w, 4)[::-1, :, :3].copy()

# exact place of the moon: the bright disc
y, x = np.mgrid[0:h, 0:w].astype(np.float32)
near = np.hypot(x - CX, y - CY) < 95
bright = near & (data.mean(-1) > 0.45)
CX, CY = float(x[bright].mean()), float(y[bright].mean())
width, tall = x[bright].max() - x[bright].min(), y[bright].max() - y[bright].min()
print("MOON", CX, CY, width, tall)

n = 256
v, u = np.mgrid[0:n, 0:n].astype(np.float32)
u, v = (u + 0.5) / n * 2 - 1, (v + 0.5) / n * 2 - 1
px, py = CX + u * width / 2 * 1.02, CY + v * tall / 2 * 1.02
ix, iy = np.floor(px).astype(int), np.floor(py).astype(int)
fx, fy = (px - ix)[..., None], (py - iy)[..., None]
moon = (data[iy, ix] * (1 - fx) + data[iy, ix + 1] * fx) * (1 - fy) + (data[iy + 1, ix] * (1 - fx) + data[iy + 1, ix + 1] * fx) * fy
write_png(os.path.join(TEXTURES, "moon.png"), np.dstack([moon, np.clip((0.985 - np.hypot(u, v)) * 60, 0, 1)]))

# fills the hole from its rim, softly
box = 130
x0, y0 = int(CX) - box, int(CY) - box
patch = data[y0:y0 + 2 * box, x0:x0 + 2 * box].copy()
py, px = np.mgrid[0:2 * box, 0:2 * box].astype(np.float32)
hole = np.hypot((px + x0 - CX) / (width / 2), (py + y0 - CY) / (tall / 2)) < 1.28
patch[hole] = patch[~hole & (np.hypot(px - box, py - box) < box * 0.9)].mean(0)
for _ in range(4000):
    blur = (np.roll(patch, 1, 0) + np.roll(patch, -1, 0) + np.roll(patch, 1, 1) + np.roll(patch, -1, 1)) / 4
    patch[hole] = blur[hole]
# the glow left around it would look like a stain
glow = np.clip(1.75 - np.hypot((px + x0 - CX) / (width / 2), (py + y0 - CY) / (tall / 2)), 0, 1)
patch *= (1 - 0.62 * glow * glow * (3 - 2 * glow))[..., None]
rng = np.random.default_rng(1)
patch[hole] += rng.normal(0, 0.004, (int(hole.sum()), 1))
data[y0:y0 + 2 * box, x0:x0 + 2 * box] = patch

big = bpy.data.images.new("big", w, h, float_buffer=True)
big.colorspace_settings.name = "Non-Color"
big.pixels.foreach_set(np.dstack([data, np.ones((h, w), np.float32)])[::-1].astype(np.float32).reshape(-1))
big.scale(4096, 2048)
out = np.empty(4096 * 2048 * 4, np.float32)
big.pixels.foreach_get(out)
write_png(os.path.join(TEXTURES, "sky.png"), out.reshape(2048, 4096, 4)[::-1, :, :3])
