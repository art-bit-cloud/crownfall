"""Images and doors of the castle of the open field, from the free (CC0) Poly Haven files that art/fetch_polyhaven.js brings.
Usage: blender -b --factory-startup -P art/castle/pack.py -- <polyhaven folder> <assets/map/field folder>"""
import os
import sys

import bpy
import numpy as np

source, out = sys.argv[sys.argv.index("--") + 1:][:2]


def picture(path, size=1024):
    image = bpy.data.images.load(path)
    image.colorspace_settings.name = "Non-Color"
    image.scale(size, size)
    data = np.empty(size * size * 4, np.float32)
    image.pixels.foreach_get(data)
    return data.reshape(size, size, 4)


def write(name, data):
    high, wide = data.shape[:2]
    image = bpy.data.images.new(name, wide, high, alpha=True)
    image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(np.clip(data, 0, 1).astype(np.float32).ravel())
    image.filepath_raw = os.path.join(out, name + ".png")
    image.file_format = "PNG"
    image.save()


walls = source + "/textures/rock_wall_08_"
fort = source + "/models/modular_fort_01/textures/modular_fort_01_"
for name, color, normal, arm, height in [
        ("castle_wall", walls + "color.jpg", walls + "normal.jpg", walls + "arm.jpg", walls + "height.jpg"),
        ("castle_cut", fort + "trim_diff_1k.jpg", fort + "trim_nor_gl_1k.jpg", fort + "trim_arm_1k.jpg", None)]:
    a, n, r = picture(color), picture(normal), picture(arm)
    a[..., 3] = picture(height)[..., 0] if height else 1.0
    # normal in two channels, then roughness and shade
    write(name + "_a", a)
    write(name + "_b", np.dstack([n[..., 0], n[..., 1], r[..., 1], r[..., 0]]))
# only what the rain left on the wall: broad light and dark, without the stones
rain = picture(fort + "wall_diff_1k.jpg", 512)[..., :3].mean(-1)
broad = rain.copy()
for step in range(1, 5):
    broad += np.roll(rain, step, 0) + np.roll(rain, -step, 0) + 0.5 * (np.roll(rain, step, 1) + np.roll(rain, -step, 1)) * (step < 3)
broad = broad / broad.mean() * 0.5
write("castle_rain", np.dstack([broad, broad, broad, np.ones_like(broad)]))
door = source + "/models/large_castle_door/textures/large_castle_door_"
for part in ("diff", "nor_gl", "arm"):
    write("castle_door_" + part, picture(door + part + "_1k.jpg"))
print("CASTLE_PACKED")
