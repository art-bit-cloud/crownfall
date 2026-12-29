"""The sky of the open field, from the panorama that the owner sent (art/sky/source/field_sky.png).
It is 1774 px around, so the clouds would be soft on the screen: it is enlarged, and the edges of the clouds get small shapes
that the picture does not have. The two sides are joined and only the part above the horizon is kept.
Usage: blender -b -P art/sky/field_sky.py"""
import os
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
WIDE = 8192
HORIZON = 0.585  # share of the picture above the flat colour
rng = np.random.default_rng(7)


def noise(h, w, slope, low):
    """Clouds of any size, that repeat at the sides."""
    fy = np.fft.fftfreq(h)[:, None] * h
    fx = np.fft.rfftfreq(w)[None, :] * w
    f = np.sqrt(fy * fy * (w / h) ** 2 + fx * fx)
    power = np.where(f < low, 0.0, 1.0 / np.maximum(f, 1.0) ** slope)
    wave = np.fft.irfft2(power * np.exp(2j * np.pi * rng.random(f.shape)), s=(h, w))
    return (wave / wave.std()).astype(np.float32)


def cubic(t):
    t2, t3 = t * t, t * t * t
    return (-0.5 * t3 + t2 - 0.5 * t, 1.5 * t3 - 2.5 * t2 + 1, -1.5 * t3 + 2 * t2 + 0.5 * t, 0.5 * t3 - 0.5 * t2)


def sample(img, y, x):
    h, w = img.shape[:2]
    y0, x0 = np.floor(y).astype(np.int32), np.floor(x).astype(np.int32)
    wy, wx = cubic(y - y0), cubic(x - x0)
    out = np.zeros(y.shape + (3,), np.float32)
    for j in range(4):
        row = np.clip(y0 + j - 1, 0, h - 1)
        for i in range(4):
            out += img[row, (x0 + i - 1) % w] * (wy[j] * wx[i])[..., None]
    return out


pic = bpy.data.images.load(os.path.join(HERE, "source", "field_sky.png"))
pic.colorspace_settings.name = "Non-Color"
w, h = pic.size
src = np.array(pic.pixels[:], np.float32).reshape(h, w, -1)[::-1, :, :3]
print("SEAM", float(np.abs(src[: int(h * HORIZON), 0] - src[: int(h * HORIZON), -1]).mean()), "NEXT", float(np.abs(src[:, 100] - src[:, 101]).mean()))
# the sides: what is left of the step is spread over a band
band = 90
step = src[:, 0] - src[:, -1]
step = np.stack([np.convolve(np.pad(step[:, c], 6, mode="edge"), np.ones(13) / 13, "valid") for c in range(3)], 1)
for i in range(band):
    share = 0.5 * (1 - i / band) ** 2
    src[:, i] -= step * share
    src[:, -1 - i] += step * share

big_h = int(WIDE * h / w * HORIZON)
scale = w / WIDE
yy, xx = np.meshgrid(np.arange(big_h, dtype=np.float32), np.arange(WIDE, dtype=np.float32), indexing="ij")
soft = sample(src, yy * scale, xx * scale)
light = soft.mean(2)
cloud = np.clip(1.0 - (soft.max(2) - soft.min(2)) / np.maximum(soft.max(2), 0.01) * 1.55, 0, 1)
warp = 1.15
n1, n2, n3 = noise(big_h, WIDE, 1.75, 90), noise(big_h, WIDE, 1.75, 90), noise(big_h, WIDE, 1.55, 160)
rich = sample(src, yy * scale + n1 * warp, xx * scale + n2 * warp)
gy, gx = np.gradient(light)
edge = np.clip(np.sqrt(gx * gx + gy * gy) * 45, 0, 1)
rich *= (1.0 + n3 * (0.008 + 0.028 * edge) * cloud)[..., None]


def blur(a, r):
    for axis in (0, 1):
        p = np.concatenate([np.take(a, range(-r, 0), axis), a, np.take(a, range(0, r), axis)], axis) if axis else np.pad(a, ((r, r), (0, 0), (0, 0)), mode="edge")
        c = np.cumsum(np.insert(p, 0, 0, axis).astype(np.float64), axis)
        n = a.shape[axis]
        a = ((np.take(c, range(2 * r + 1, 2 * r + 1 + n), axis) - np.take(c, range(0, n), axis)) / (2 * r + 1)).astype(np.float32)
    return a


rich = np.clip(rich + (rich - blur(rich, 4)) * 0.55, 0, 1)
out = bpy.data.images.new("field_sky", WIDE, big_h, alpha=False)
out.colorspace_settings.name = "Non-Color"
px = np.ones((big_h, WIDE, 4), np.float32)
px[..., :3] = rich[::-1]
out.pixels.foreach_set(px.ravel())
out.file_format = "PNG"
out.filepath_raw = os.path.join(HERE, "..", "..", "assets", "map", "field", "field_sky.png")
out.save()
print("DONE", big_h)
