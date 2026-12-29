"""Joins the frames of fire.py in one sheet that loops, 8 x 8, one grey channel of heat (square root, to keep the dim edges).
Usage: blender --background --factory-startup --python art/props/fire_sheet.py -- <folder with raw_*.png> <sheet.png> [columns first count blend step]
"""
import os
import sys
import bpy
import numpy as np

args = sys.argv[sys.argv.index("--") + 1:]
folder, target = os.path.abspath(args[0]), os.path.abspath(args[1])
columns, first, count, blend, step = [int(v) for v in args[2:7]] if len(args) > 2 else (8, 50, 64, 16, 1)


def read(frame):
    image = bpy.data.images.load(os.path.join(folder, "raw_%03d.png" % frame))
    image.colorspace_settings.name = "Non-Color"
    w, h = image.size
    grid = np.empty(w * h * 4, dtype=np.float32)
    image.pixels.foreach_get(grid)
    bpy.data.images.remove(image)
    heat = grid.reshape(h, w, 4)[..., 0]
    # takes the grain of the render away
    for axis in (0, 1):
        heat = sum(k * np.roll(heat, i, axis) for i, k in zip(range(-2, 3), (0.08, 0.24, 0.36, 0.24, 0.08)))
    return heat


frames = [read(first + i * step) for i in range(count + blend)]
print("HEAT max %.3f mean %.4f" % (max(f.max() for f in frames), np.mean([f.mean() for f in frames])))
# the last frames melt into the ones before the first, so that the loop has no jump
for i in range(blend):
    k = (i + 1) / (blend + 1)
    frames[i] = frames[count + i] * (1 - k) + frames[i] * k
frames = frames[:count]
top = np.percentile(np.stack(frames), 99.8)
h, w = frames[0].shape
rows = -(-count // columns)
sheet = np.zeros((rows * h, columns * w), dtype=np.float32)
fade_x = np.clip(np.minimum(np.arange(w), np.arange(w)[::-1]) / 14.0, 0, 1)
fade_y = np.clip(np.arange(h)[::-1] / 40.0, 0, 1)
for i, f in enumerate(frames):
    row, column = rows - 1 - i // columns, i % columns
    sheet[row * h:(row + 1) * h, column * w:(column + 1) * w] = np.sqrt(np.clip(f / top, 0, 1)) * fade_x[None] * fade_y[:, None]
out = bpy.data.images.new("sheet", columns * w, rows * h, alpha=False)
out.colorspace_settings.name = "Non-Color"
rgba = np.ones((rows * h, columns * w, 4), dtype=np.float32)
rgba[..., :3] = sheet[..., None]
out.pixels.foreach_set(rgba.ravel())
out.filepath_raw, out.file_format = target, "PNG"
out.save()
print("SHEET", out.size[:], "top", top)
