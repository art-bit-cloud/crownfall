"""The twig of leaves of the trees of the open field, and one leaf for the wind, made from the scanned leaves of shrub_02 (Poly Haven, CC0).
Usage: blender -b -P art/sky/leaf_card.py -- <project folder>"""
import math
import random
import sys

import bpy
import numpy as np

ROOT = sys.argv[sys.argv.index("--") + 1]
SIZE = 1024
# tip, base and half of the width of the good leaves, in a picture of 700
LEAVES = [((165, 205), (186, 578), 44), ((395, 222), (398, 595), 32), ((482, 288), (543, 572), 30), ((588, 288), (648, 572), 30)]


def load(path):
    image = bpy.data.images.load(path)
    w, h = image.size
    data = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(data)
    return data.reshape(h, w, 4)[::-1]


def save(data, path):
    h, w, _ = data.shape
    image = bpy.data.images.new("out", w, h, alpha=True)
    image.pixels.foreach_set(data[::-1].astype(np.float32).ravel())
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()


source = load(ROOT + "/assets/models/map/shrub_02_shrub_02_diff_1k.png")[..., :3]


def draw(card, base, angle, length, wide, which, shade):
    (tx, ty), (bx, by), half = LEAVES[which]
    k = source.shape[0] / 700.0
    tip_at, base_at = np.array([tx, ty]) * k, np.array([bx, by]) * k
    along = tip_at - base_at
    side = np.array([-along[1], along[0]]) / np.linalg.norm(along)
    way = np.array([math.sin(angle), -math.cos(angle)])
    across = np.array([-way[1], way[0]])
    middle = np.array(base) + way * length * 0.5
    reach = length * 0.75
    x0, x1 = max(int(middle[0] - reach), 0), min(int(middle[0] + reach), card.shape[1])
    y0, y1 = max(int(middle[1] - reach), 0), min(int(middle[1] + reach), card.shape[0])
    if x1 <= x0 or y1 <= y0:
        return
    ys, xs = np.mgrid[y0:y1, x0:x1]
    dx, dy = xs - base[0], ys - base[1]
    t = (dx * way[0] + dy * way[1]) / length
    v = (dx * across[0] + dy * across[1]) / (length * wide)
    edge = np.sin(np.pi * np.clip(t, 0, 1) ** 0.85) ** 0.75
    inside = np.clip((edge - np.abs(v)) * length * wide, 0, 1) * (t > 0) * (t < 1)
    sx = base_at[0] + along[0] * t + side[0] * v * half * k * 0.86
    sy = base_at[1] + along[1] * t + side[1] * v * half * k * 0.86
    color = source[np.clip(sy, 0, source.shape[0] - 1).astype(int), np.clip(sx, 0, source.shape[1] - 1).astype(int)]
    color = color * shade * (0.86 + 0.14 * np.clip(np.abs(v) * 3, 0, 1))[..., None]
    part = card[y0:y1, x0:x1]
    part[..., :3] = part[..., :3] * (1 - inside[..., None]) + color * inside[..., None]
    part[..., 3] = np.maximum(part[..., 3], inside)


def stem(card, a, b, thick):
    steps = int(np.hypot(b[0] - a[0], b[1] - a[1])) + 1
    for i in range(steps):
        t = i / steps
        x, y, r = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, max(thick * (1 - t * 0.7), 1.5)
        part = card[max(int(y - r), 0):int(y + r), max(int(x - r), 0):int(x + r)]
        part[..., :3] = (0.13, 0.10, 0.06)
        part[..., 3] = 1


random.seed(4)
card = np.zeros((SIZE, SIZE, 4), np.float32)
card[..., :3] = (0.20, 0.25, 0.12)
twigs = [((512, 1015), (505, 330), 9)]
for i in range(13):
    y = 930 - i * 48
    s = -1 if i % 2 else 1
    far = 400 - abs(i - 4) * 24
    twigs.append(((512, y), (512 + s * far, y - far * random.uniform(0.35, 0.75)), 5))
for a, b, thick in twigs:
    stem(card, a, b, thick)
jobs = []
for a, b, thick in twigs:
    long = math.hypot(b[0] - a[0], b[1] - a[1])
    heading = math.atan2(b[0] - a[0], -(b[1] - a[1]))
    for i in range(int(long / 9)):
        t = (i + 1.2) / (long / 9 + 1)
        at = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
        jobs.append((at, heading + (1 if i % 2 else -1) * random.uniform(0.5, 1.25)))
    jobs.append((b, heading))
random.shuffle(jobs)
for i, (at, angle) in enumerate(jobs):
    draw(card, at, angle, random.uniform(72, 108), random.uniform(0.20, 0.27), random.randrange(4), 0.55 + 0.6 * i / len(jobs))
save(card, ROOT + "/assets/map/field/leaf_card.png")
one = np.zeros((256, 256, 4), np.float32)
one[..., :3] = (0.35, 0.30, 0.10)
draw(one, (128, 250), 0.0, 244, 0.24, 0, 1.0)
save(one, ROOT + "/assets/map/field/leaf_one.png")
print("LEAVES", len(jobs), card[..., 3].mean())
