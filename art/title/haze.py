"""Puts the air of the valley over the layers of far.py, cuts them to what is there and writes them in assets/title/, with their places in far.json.
Usage: blender -b --factory-startup --python art/title/haze.py -- <folder of the layers> [layer ...]
"""
import json, os, sys
import numpy as np
import OpenImageIO as oiio

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
ARGS = sys.argv[sys.argv.index('--') + 1:]
OUT = os.path.join(ROOT, 'assets', 'title')
# how far the air closes, how high the mist of the valley stands and how thick it is there, and the light of the layer
AIR = {'range': (3800, -40, 160, 1.15), 'fort': (2100, -70, 70, 1.45), 'bridge': (1150, -36, 30, 1.25), 'near': (900, -50, 24, 1.1)}
LOW, HIGH = np.array([0.205, 0.285, 0.390]), np.array([0.165, 0.230, 0.325])


def read(file):
    """The picture and the place of each pixel in the world."""
    spot, found, part = oiio.ImageInput.open(file), {}, 0
    while spot.seek_subimage(part, 0):
        data = spot.read_image(part, 0, 0, spot.spec().nchannels, oiio.FLOAT)
        for i, name in enumerate(spot.spec().channelnames):
            found[(spot.spec().getattribute('name') or '') + '.' + name] = data[..., i]
        part += 1

    def pick(kind, letters):
        return np.stack([next(v for k, v in found.items() if kind in k and k.endswith('.' + c)) for c in letters], -1)
    return pick('Combined', 'RGBA'), pick('Position', 'XYZ')


def soft_noise(u, v, seed):
    pick = np.random.default_rng(seed)
    total, high, size = np.zeros_like(u), 1.0, 1.0
    for _ in range(5):
        grid = pick.random((64, 64))
        x, y = u * size, v * size
        i, j = np.floor(x).astype(int), np.floor(y).astype(int)
        a, b = x - i, y - j
        a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
        g = lambda p, q: grid[q % 64, p % 64]
        total += high * ((g(i, j) * (1 - a) + g(i + 1, j) * a) * (1 - b) + (g(i, j + 1) * (1 - a) + g(i + 1, j + 1) * a) * b)
        high, size = high * 0.5, size * 2.1
    return total / 1.94


def film(x):
    """A soft shoulder, and the colors of a screen."""
    x = np.clip(x, 0, None)
    x = np.where(x < 0.5, x, 0.5 + 0.5 * (1 - np.exp(-(x - 0.5) / 0.5)))
    return np.where(x < 0.0031308, x * 12.92, 1.055 * np.power(np.maximum(x, 1e-8), 1 / 2.4) - 0.055)


os.makedirs(OUT, exist_ok=True)
book = os.path.join(OUT, 'far.json')
places = json.load(open(book)) if os.path.exists(book) else {}
for file in sorted(os.listdir(ARGS[0])):
    layer = file[:-4]
    if not file.endswith('.exr') or (ARGS[1:] and layer not in ARGS[1:]):
        continue
    color, place = read(os.path.join(ARGS[0], file))
    reach, level, thick, power = AIR[layer.split('_')[0]]
    alpha = np.clip(color[..., 3], 0, 1)
    rgb = color[..., :3] / np.maximum(alpha, 1e-4)[..., None]
    # the place of an edge is mixed with nothing: it takes the one of the fullest pixel beside it
    full = alpha.copy()
    for _ in range(4):
        best, where = full.copy(), place.copy()
        for down in (-1, 0, 1):
            for right in (-1, 0, 1):
                other = np.roll(full, (down, right), (0, 1))
                better = (other > best + 0.02) & (alpha < 0.985)
                best = np.where(better, other, best)
                where = np.where(better[..., None], np.roll(place, (down, right), (0, 1)), where)
        full, place = best, where
    x, y, z = place[..., 0], np.maximum(place[..., 1], 1), place[..., 2]
    away = np.sqrt(x * x + y * y)
    air = 1 - np.exp(-away / reach)
    wisps = soft_noise(x / (reach * 0.10) + 9, z / (thick * 0.9) + 5, 3) - 0.5
    mist = 1 / (1 + np.exp((z - level - wisps * thick * 1.5) / (thick * 0.22)))
    shade = np.clip((z - level) / (thick * 4), 0, 1)[..., None]
    sky = LOW * (1 - shade) + HIGH * shade
    # the light behind the castle warms the air around it
    warm = np.exp(-((x / y - 0.25) / 0.30) ** 2 - ((z / y - 0.10) / 0.14) ** 2)[..., None]
    sky = sky + warm * np.array([0.20, 0.165, 0.11]) * (0.9 if layer[0] in 'rf' else 0.25)
    glow = np.clip(rgb - 0.9, 0, 6)
    out = np.minimum(rgb, 0.9) * power
    out = out * (1 - air[..., None]) + sky * air[..., None]
    out = out * (1 - mist[..., None]) + sky * 1.12 * mist[..., None]
    out = out + glow * 0.30 * (1 - air[..., None] * 0.5) * (1 - mist[..., None])
    # the foot of the layer melts into the mist
    alpha = alpha * (1 - np.clip((level - thick * 0.35 - z) / (thick * 0.9), 0, 1))
    # this writer takes colors already multiplied by alpha
    done = np.concatenate([film(out) * alpha[..., None], alpha[..., None]], -1)
    seen = np.argwhere(alpha > 0.004)
    (top, left), (low, right) = seen.min(0), seen.max(0) + 1
    tall, wide = alpha.shape
    places[layer] = [round(float(v), 5) for v in (left / wide, top / tall, right / wide, low / tall)]
    done = done[top:low, left:right]
    buf = oiio.ImageBuf(oiio.ImageSpec(done.shape[1], done.shape[0], 4, oiio.FLOAT))
    buf.set_pixels(oiio.ROI(), done.astype(np.float32).copy())
    buf.set_write_format(oiio.UINT8)
    buf.write(os.path.join(OUT, layer + '.png'))
    print('CUT', layer, done.shape, places[layer])
json.dump(places, open(book, 'w'), indent=1)
