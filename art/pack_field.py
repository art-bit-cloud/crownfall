"""Packs the scans of art/fetch_field.py for the shaders of the opening: a = color and height, b = normal (xy), roughness, occlusion.
Usage: blender -b --factory-startup --python art/pack_field.py"""
import os

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "assets", "textures", "field")
# side of the image, mean of the color (linear), how much of its own color cast stays, how much light and dark differ
PLAN = {
    "rocks_ground_02": (4096, 0.058, 0.55, 0.80), "brown_mud_02": (4096, 0.042, 0.8, 1.0), "monastery_stone_floor": (2048, 0.110, 0.35, 0.95),
    "stone_pathway_02": (2048, 0.075, 0.30, 0.95), "rock_face_03": (2048, 0.105, 0.25, 1.0), "rock_08": (2048, 0.105, 0.5, 1.0),
}
CAST = np.array([1.05, 1.0, 0.90], "f4")


def load(name, short, side, color=False):
    image = bpy.data.images.load(os.path.join(HERE, "polyhaven", name, "%s_%s_4k.jpg" % (name, short)))
    image.colorspace_settings.name = "Non-Color"
    if image.size[0] != side:
        image.scale(side, side)
    data = np.empty(side * side * 4, "f4")
    image.pixels.foreach_get(data)
    bpy.data.images.remove(image)
    return data.reshape(side, side, 4)[..., :3]


def save(path, rgb, last, lossless):
    side = rgb.shape[0]
    image = bpy.data.images.new("out", side, side, alpha=True)
    image.colorspace_settings.name = "Non-Color"
    image.alpha_mode = "CHANNEL_PACKED"
    image.pixels.foreach_set(np.concatenate([rgb, last[..., None]], 2).astype("f4").ravel())
    image.filepath_raw = path
    image.file_format = "WEBP"
    image.save(quality=100 if lossless else 93)
    bpy.data.images.remove(image)


os.makedirs(OUT, exist_ok=True)
for name, (side, mean, keep, contrast) in PLAN.items():
    color = np.power(load(name, "diff", side), 2.2)
    grey = color @ np.array([0.30, 0.59, 0.11], "f4")
    middle = color.reshape(-1, 3).mean(0)
    # the color of the whole goes to that of the field, the differences inside the photo stay
    color = color / middle * (middle / middle.mean() * keep + CAST * (1 - keep))
    light = np.maximum(grey / grey.mean(), 1e-4)
    color *= (np.power(light, contrast) / light)[..., None]
    # pale stones of the photo would read as snow under the moon
    light = np.maximum(color @ np.array([0.30, 0.59, 0.11], "f4") / color.mean(), 1e-4)
    color *= (np.where(light > 1.1, 1.1 + 0.30 * (1 - np.exp(-(light - 1.1) / 0.8)), light) / light)[..., None]
    pale = np.clip((light - 0.95) / 0.45, 0, 1)[..., None] * 0.75
    color = color * (1 - pale) + color.mean(2, keepdims=True) * CAST * pale
    color *= mean / color.mean()
    high = load(name, "disp", side)[..., 0]
    low, top = np.percentile(high, (1, 99))
    high = np.clip((high - low) / (top - low), 0, 1)
    high = np.power(high, np.log(0.55) / np.log(np.median(high)))  # the middle of every image at the same height: the water of the shader counts on it
    normal, arm, side = load(name, "nor_gl", 2048), load(name, "arm", 2048), 2048
    save(os.path.join(OUT, name + "_a.webp"), np.power(np.clip(color, 0, 1), 1 / 2.2), high, False)
    save(os.path.join(OUT, name + "_b.webp"), np.stack([normal[..., 0], normal[..., 1], arm[..., 1]], 2), arm[..., 0], True)
    print("PACKED", name, "height", high.mean(), "rough", arm[..., 1].mean())
