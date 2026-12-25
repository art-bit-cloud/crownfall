"""Writes what Godot needs to build the ground of the kingdom: heights, collision and the paint masks.
Usage: blender --background --factory-startup --python art/map/make_ground.py"""
import json
import os
import struct
import sys
import zlib
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ground as g

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(HERE, "out")
TEXTURES = os.path.join(ROOT, "assets", "textures", "map")
HAVEN = os.path.join(ROOT, "art", "polyhaven", "textures")
MASK = 2048
SIZE = 1024
LAYERS = ["forest_leaves_03", "mud_forest", "brown_mud_02", "grey_stone_path", "cobblestone_floor_07", "rock_wall_08", "bark_willow_02", "medieval_wood"]


def write_png(path, pixels):
    """pixels: height x width x 3 or 4, from 0 to 1, first row on top."""
    data = np.clip(pixels * 255 + 0.5, 0, 255).astype(np.uint8)
    h, w, n = data.shape
    raw = np.concatenate([np.zeros((h, 1), np.uint8), data.reshape(h, w * n)], 1).tobytes()
    chunk = lambda kind, body: struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6 if n == 4 else 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def grid(low_x, low_z, step, count):
    return np.meshgrid(low_x + np.arange(count) * step, low_z + np.arange(count) * step)


def heights():
    x, z = grid(g.LOW_X, g.LOW_Z, 0.5, 321)
    g.height(x, z).astype("<f4").tofile(os.path.join(OUT, "near.f32"))
    # around it, a coarse ring of hills that closes the horizon
    x, z = grid(-g.FAR, -g.FAR - 14.0, 4.0, 101)
    h = g.height(x, z)
    edge = np.maximum(np.abs(x) - 80, np.abs(z + 14) - 80)
    h = h + g.smooth(10, 90, edge) * (10 + 16 * np.abs(g.fbm(x / 45.0, z / 45.0, 55, 3))) - 1.2 * g.smooth(6, 0, edge)
    h.astype("<f4").tofile(os.path.join(OUT, "far.f32"))


def contour(d, x, z):
    """Marching squares: segments of the line d = 0."""
    result = []
    rows, cols = d.shape
    inside = d < 0
    mixed = inside[:-1, :-1].astype(int) + inside[1:, :-1] + inside[:-1, 1:] + inside[1:, 1:]
    for j, i in zip(*np.nonzero((mixed > 0) & (mixed < 4))):
        corners = [(j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)]
        cuts = []
        for a, b in zip(corners, corners[1:] + corners[:1]):
            if inside[a] != inside[b]:
                t = d[a] / (d[a] - d[b])
                cuts.append((x[a] + (x[b] - x[a]) * t, z[a] + (z[b] - z[a]) * t))
        for k in range(0, len(cuts) - 1, 2):
            result.append(cuts[k] + cuts[k + 1])
    return result


def outward(s):
    """The same segment, turned so that the outside is on its left, seen from above."""
    x0, z0, x1, z1 = s
    size = np.hypot(x1 - x0, z1 - z0)
    if size < 0.02:
        return None
    nx, nz = (z1 - z0) / size, -(x1 - x0) / size
    mx, mz = np.array([(x0 + x1) / 2]), np.array([(z0 + z1) / 2])
    ahead, behind = g.walk(mx + nx * 0.15, mz + nz * 0.15)[0], g.walk(mx - nx * 0.15, mz - nz * 0.15)[0]
    return s if ahead > behind else (x1, z1, x0, z0)


def collision():
    x, z = grid(g.LOW_X, g.LOW_Z, 0.5, 321)
    walls = [[round(float(v), 3) for v in s] for s in map(outward, contour(g.walk(x, z), x, z)) if s is not None]
    x, z = grid(g.LOW_X, g.LOW_Z, 1.0, 161)
    d, base = g.walk(x, z), g.floor(g.zones(x, z))
    faces = []
    for j in range(160):
        for i in range(160):
            if d[j:j + 2, i:i + 2].min() < 0.3:
                p = [(round(float(x[a, b]), 3), round(float(base[a, b]), 3), round(float(z[a, b]), 3)) for a, b in ((j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i))]
                faces.append(p[0] + p[1] + p[2])
                faces.append(p[0] + p[2] + p[3])
    json.dump({"walls": walls, "floor": faces}, open(os.path.join(OUT, "collision.json"), "w"))
    print("COLLISION walls", len(walls), "floor", len(faces))


def masks():
    x, z = grid(g.LOW_X + g.SPAN / MASK / 2, g.LOW_Z + g.SPAN / MASK / 2, g.SPAN / MASK, MASK)
    stones, slab, water, leaves = (np.zeros((MASK, MASK), np.float32) for _ in range(4))
    for k in range(0, MASK, 256):
        stones[k:k + 256], slab[k:k + 256], water[k:k + 256], leaves[k:k + 256] = g.paint(x[k:k + 256], z[k:k + 256])
    write_png(os.path.join(TEXTURES, "ground_masks.png"), np.stack([stones, slab, water, leaves], -1))


def load(name):
    image = bpy.data.images.load(os.path.join(HAVEN, name + ".jpg"))
    image.colorspace_settings.name = "Non-Color"
    if image.size[0] != SIZE:
        image.scale(SIZE, SIZE)
    data = np.empty(SIZE * SIZE * 4, np.float32)
    image.pixels.foreach_get(data)
    return data.reshape(SIZE, SIZE, 4)[::-1]


def layers():
    """Two images for each material: color with height, and normal, roughness and occlusion together."""
    for name in LAYERS:
        color, normal, arm, height = (load(name + "_" + k) for k in ("color", "normal", "arm", "height"))
        h = height[..., 0]
        low, high = np.percentile(h, [1, 99])
        write_png(os.path.join(TEXTURES, name + "_a.png"), np.dstack([color[..., :3], np.clip((h - low) / (high - low), 0, 1)]))
        write_png(os.path.join(TEXTURES, name + "_b.png"), np.dstack([normal[..., :2], arm[..., 1], arm[..., 0]]))


if __name__ == "__main__":
  os.makedirs(OUT, exist_ok=True)
  os.makedirs(TEXTURES, exist_ok=True)
  heights()
  collision()
  masks()
  if "--fast" not in sys.argv:
      layers()
  print("GROUND done")
