"""Prepares the effect pictures of art/vfx for the game: white with the brightness as alpha.
The sword trail is also unrolled into a strip, so that it follows any arc.
Usage: blender --background --factory-startup --python art/vfx.py
"""
import os
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "textures", "vfx")
NAMES = {"02_Impacto": "star", "03_Faiscas": "sparks", "04_Labareda": "flame", "05_Fumaca": "smoke",
         "06_Onda_Choque": "ring", "07_Rachadura": "crack", "08_Circulo_Magico": "circle"}


def load(name):
    image = bpy.data.images.load(os.path.join(HERE, "vfx", name + ".png"))
    image.colorspace_settings.name = "Non-Color"
    wide, high = image.size
    pixels = np.empty(wide * high * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    return pixels.reshape(high, wide, 4)[:, :, :3].max(axis=2)


def save(name, alpha):
    high, wide = alpha.shape
    image = bpy.data.images.new(name, wide, high, alpha=True)
    image.colorspace_settings.name = "Non-Color"
    image.alpha_mode = "STRAIGHT"
    pixels = np.ones((high, wide, 4), dtype=np.float32)
    # The black of these pictures is not always zero: without this the square shows.
    pixels[:, :, 3] = np.clip((alpha - 0.02) / 0.98, 0.0, 1.0)
    image.pixels.foreach_set(pixels.ravel())
    image.filepath_raw = os.path.join(OUT, name + ".png")
    image.file_format = "PNG"
    image.save()


def wider(picture, steps):
    for _ in range(steps):
        picture = np.max([picture] + [np.roll(picture, move, axis) * 0.97 for move in (1, -1) for axis in (0, 1)], axis=0)
    return picture


def half(picture):
    return (picture[::2, ::2] + picture[1::2, ::2] + picture[::2, 1::2] + picture[1::2, 1::2]) * 0.25


def sample(picture, x, y):
    high, wide = picture.shape
    x, y = np.clip(x, 0, wide - 1.001), np.clip(y, 0, high - 1.001)
    left, low = x.astype(int), y.astype(int)
    dx, dy = x - left, y - low
    return (picture[low, left] * (1 - dx) + picture[low, left + 1] * dx) * (1 - dy) \
        + (picture[low + 1, left] * (1 - dx) + picture[low + 1, left + 1] * dx) * dy


def unroll(picture, wide=1024, high=256):
    """Finds the outer edge of the crescent from a center below it and pulls it straight."""
    size = picture.shape[0]
    y, x = np.nonzero(picture > 0.75)
    fit = np.linalg.lstsq(np.stack([x, y, np.ones_like(x)], 1).astype(float), (x.astype(float) ** 2 + y.astype(float) ** 2), rcond=None)[0]
    cx, cy = fit[0] / 2, fit[1] / 2
    y, x = np.nonzero(picture > 0.12)
    angles = np.sort(np.arctan2(y - cy, x - cx))
    gaps = np.diff(np.concatenate([angles, [angles[0] + 2 * np.pi]]))
    cut = int(np.argmax(gaps))
    first = angles[(cut + 1) % len(angles)]
    last = angles[cut] + (2 * np.pi if angles[cut] < first else 0.0)
    around = np.linspace(first, last, wide)
    radii = np.arange(20, size, 1.0)
    rays = sample(picture, cx + np.cos(around)[:, None] * radii, cy + np.sin(around)[:, None] * radii)
    strong = rays > np.maximum(0.45 * rays.max(axis=1, keepdims=True), 0.08)
    edge = np.array([radii[np.nonzero(row)[0][-1]] if row.any() else np.nan for row in strong])
    ok = ~np.isnan(edge)
    line = np.polyval(np.polyfit(np.arange(wide)[ok], edge[ok], 6), np.arange(wide))
    across = np.linspace(0.0, 1.0, high)
    print("CENTER", cx, cy, "ANGLES", np.degrees(first), np.degrees(last), "EDGE", line.min(), line.max())
    # From 45% inside the edge to 8% outside it.
    reach = line[:, None] * (0.55 + 0.53 * across[None, :])
    strip = sample(picture, cx + np.cos(around)[:, None] * reach, cy + np.sin(around)[:, None] * reach).T
    # The sharp tip is the head: it goes to the right end.
    return strip[:, ::-1] if strip[:, :wide // 6].mean() > strip[:, -wide // 6:].mean() else strip


os.makedirs(OUT, exist_ok=True)
for source, target in NAMES.items():
    picture = load(source)
    if target == "crack":
        picture = wider(picture, 7)
    save(target, half(picture))
save("slash", unroll(load("01_Rastro_Espada")))
