"""Plain stone without joints, that repeats without a seam: pieces of whole stones of the photo grey_stone_path (Poly Haven, CC0) laid
over each other with soft edges. Usage: blender -b --factory-startup --python art/plain_stone.py -- <folder of the photo> <folder of the images>
Writes cut_stone_a.png (color, height) and cut_stone_b.png (normal xy, roughness, occlusion), as the other images of the ground."""
import sys

import bpy
import numpy as np

SOURCE, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
STONES = [(385, 195, 590, 360), (350, 425, 585, 540), (5, 95, 98, 232), (85, 285, 168, 424), (375, 575, 505, 735), (535, 590, 630, 765),
          (242, 620, 326, 750), (790, 115, 945, 222), (585, 155, 712, 245), (695, 605, 790, 755), (445, 805, 595, 925), (40, 505, 150, 635), (640, 835, 735, 935)]
SIDE = 1024
dice = np.random.default_rng(4)


def load(name):
    image = bpy.data.images.load(f"{SOURCE}/grey_stone_path_{name}.jpg")
    image.colorspace_settings.name = "Non-Color"
    w, h = image.size
    data = np.empty(w * h * 4, "f")
    image.pixels.foreach_get(data)
    return data.reshape(h, w, 4)[::-1, :, :3]


def soft(x, r):
    # mean over a square that goes around the borders of its piece by reflection
    p = np.pad(x, ((r, r), (r, r), (0, 0)), "reflect")
    c = np.cumsum(np.cumsum(np.pad(p, ((1, 0), (1, 0), (0, 0))), 0), 1)
    d = 2 * r + 1
    return (c[d:, d:] - c[:-d, d:] - c[d:, :-d] + c[:-d, :-d])[:x.shape[0], :x.shape[1]] / d ** 2


color, normal, arm, height = load("color"), load("normal"), load("arm"), load("height")
every = np.concatenate([color, normal, arm, height[:, :, :1]], 2)
n = every.shape[0]
pieces = []
for x0, y0, x1, y1 in STONES:
    p = every[y0 * n // 1000:y1 * n // 1000, x0 * n // 1000:x1 * n // 1000].astype("f8")
    r = min(p.shape[:2]) // 5
    # keeps the drawing of the stone and drops its large light and dark, so that the pieces meet
    p = p - soft(p, r) * 0.85 - p.mean((0, 1)) * 0.15
    p[:, :, :3] = np.clip(p[:, :, :3], -0.09, 0.12)
    p[:, :, 9] = np.clip(p[:, :, 9], -0.03, 0.03)
    pieces.append(p)
mean = np.concatenate([every[y0 * n // 1000:y1 * n // 1000, x0 * n // 1000:x1 * n // 1000].reshape(-1, 10) for x0, y0, x1, y1 in STONES]).mean(0)
total = np.zeros((SIDE, SIDE, 10))
weight = np.zeros((SIDE, SIDE, 1))
for _ in range(420):
    p = pieces[dice.integers(len(pieces))]
    h, w = p.shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    edge = np.minimum(np.minimum(x + 1, w - x) / (w * 0.5), np.minimum(y + 1, h - y) / (h * 0.5))
    m = np.clip(edge * 2.2, 0, 1) ** 2 * (3 - 2 * np.clip(edge * 2.2, 0, 1))
    m = (m * dice.uniform(0.3, 1.0))[:, :, None] ** 3
    rows, cols = (y + dice.integers(SIDE)) % SIDE, (x + dice.integers(SIDE)) % SIDE
    total[rows, cols] = total[rows, cols] * (1 - m) + p * m
    weight[rows, cols] = np.maximum(weight[rows, cols], m)
done = np.clip(total * 1.15 + mean, 0, 1)
done[:, :, 9] = np.clip(0.5 + total[:, :, 9] * 9, 0, 1)
a = np.concatenate([done[:, :, 0:3], done[:, :, 9:10]], 2)
b = np.stack([np.clip(0.5 + total[:, :, 3] * 1.3, 0, 1), np.clip(0.5 + total[:, :, 4] * 1.3, 0, 1), done[:, :, 7], done[:, :, 6]], 2)
for name, data in (("cut_stone_a", a), ("cut_stone_b", b)):
    image = bpy.data.images.new(name, SIDE, SIDE, alpha=True)
    image.alpha_mode = "CHANNEL_PACKED"
    image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(data[::-1].astype("f").ravel())
    image.filepath_raw = f"{OUT}/{name}.png"
    image.file_format = "PNG"
    image.save()
lin = np.where(a[:, :, :3] <= 0.04045, a[:, :, :3] / 12.92, ((a[:, :, :3] + 0.055) / 1.055) ** 2.4).mean((0, 1))
print("MEAN", [round(float(v), 3) for v in (*lin, a[:, :, 3].mean())])
