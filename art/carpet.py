"""The old carpet of the square: woven wine, a band of old gold on each side and the broken crown, repeated far apart.
blender -b --factory-startup --python art/carpet.py
One picture is 3 m wide by 4.5 m long and repeats along the carpet. _a: color, with the gold in the alpha. _b: slope, roughness, height.
Dirt, wear, holes and burns are not here: they come from the place, in scenes/areas/shaders/carpet.gdshader."""
import os
import bpy
import numpy as np

W, H = 2048, 3072
WIDE, LONG = 3.0, 4.5
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "textures", "map")
rng = np.random.default_rng(12)
x = (np.arange(W) + 0.5) / W * WIDE - WIDE / 2
y = (np.arange(H) + 0.5) / H * LONG
X, Y = np.meshgrid(x, y)


def inside(points, px, py):
    """Even-odd rule."""
    hit = np.zeros(px.shape, bool)
    for i, (ax, ay) in enumerate(points):
        bx, by = points[i - 1]
        if ay == by:
            continue
        hit ^= ((ay > py) != (by > py)) & (px < (bx - ax) * (py - ay) / (by - ay) + ax)
    return hit


def soft(m, n=1):
    m = m.astype(np.float32)
    for _ in range(n):
        m = (m + np.roll(m, 1, 0) + np.roll(m, -1, 0) + np.roll(m, 1, 1) + np.roll(m, -1, 1)) / 5
    return m


# The crown, in metres around its middle, in two pieces: the crack goes down between them.
LEFT = [(-.40, -.20), (-.02, -.20), (.03, -.13), (-.03, -.06), (.02, .02), (-.04, .10), (-.08, .04), (-.15, .26), (-.20, .06), (-.27, .03), (-.38, .33), (-.42, .02)]
RIGHT = [(.05, -.20), (.40, -.20), (.42, .02), (.36, .30), (.27, .03), (.20, .06), (.17, .36), (.10, .05), (.09, .01), (.04, -.06), (.10, -.13)]
gold = np.zeros((H, W), bool)
cy = LONG / 2
for part, turn, dx, dy in [(LEFT, .05, -.03, 0.0), (RIGHT, -.17, .06, -.05)]:
    c, s = np.cos(turn), np.sin(turn)
    px, py = (X - dx) * c + (Y - cy - dy) * s, -(X - dx) * s + (Y - cy - dy) * c
    shape = inside(part, px, py)
    band = shape & (np.abs(py + .115) < .012)
    gems = np.zeros_like(shape)
    for g in (-.30, -.17, .20, .32):
        gems |= np.abs(px - g) + np.abs(py + .16) * 1.0 < .022
    core = shape.copy()
    for turn2 in np.linspace(0, 2 * np.pi, 16, endpoint=False):
        core &= np.roll(shape, (round(14 * np.sin(turn2)), round(14 * np.cos(turn2))), (0, 1))
    gold |= (shape & ~core) | (shape & (py < -.06) & ~gems & ~band)
# The band on both sides: two lines and a chain of points between them.
side = WIDE / 2 - np.abs(X)
gold |= (np.abs(side - .135) < .010) | (np.abs(side - .405) < .012) | (np.abs(side - .440) < .004)
step = LONG / 18
k = (Y / step) % 1.0 - .5
u = (side - .27) / .115
diamond = np.abs(k) * 2.1 + np.abs(u)
gold |= (np.abs(diamond - .88) < .085) | (diamond < .30)
k2 = ((Y / step + .5) % 1.0) - .5
gold |= (np.hypot(k2 * step, side - .27) < .020) | (np.abs(np.hypot(k2 * step, np.abs(side - .27) - .075) - .024) < .0065)
# The cloth between, with a shade of leaves of the same color.
damask = np.sin(X * 2 * np.pi / .30) * np.sin(Y * 2 * np.pi / .45) + .5 * np.sin(X * 2 * np.pi / .15 + 1) * np.sin(Y * 2 * np.pi / .225)
damask = np.where(side > .45, 1 / (1 + np.exp(-damask * 14)), .5)

# The threads: 8 pixels each, over and under.
T = 8
i, j = np.meshgrid(np.arange(W) // T, np.arange(H) // T)
fx, fy = ((np.arange(W) % T + .5) / T - .5)[None], ((np.arange(H) % T + .5) / T - .5)[:, None]
over = (i + j) % 2 == 0
round_x, round_y = np.sqrt(np.clip(1 - (2 * fx) ** 2 * .9, 0, 1)), np.sqrt(np.clip(1 - (2 * fy) ** 2 * .9, 0, 1))
height = np.where(over, round_x * (.75 + .25 * round_y), round_y * (.55 + .25 * round_x))
warp, weft = rng.normal(1, .13, W // T), rng.normal(1, .13, H // T)
tone = np.where(over, warp[i], weft[j]) * (1 + rng.normal(0, .07, (H // T, W // T))[j, i])
g = soft(gold, 1)
# Gold thread lies over the cloth.
height = height * .8 + g * .35 + soft(gold, 4) * .15

wine = np.array([.365, .155, .155]) * (1 - .16 * (1 - damask[..., None]))
hem = np.array([.250, .110, .120])
wine = np.where((side < .135)[..., None], hem, wine)
old = np.array([.520, .415, .245])
color = wine * (1 - g[..., None]) + old * g[..., None]
color = np.clip(color * tone[..., None] * (.62 + .42 * height[..., None]), 0, 1)
sx = (np.roll(height, 1, 1) - np.roll(height, -1, 1)) * .9
sy = (np.roll(height, 1, 0) - np.roll(height, -1, 0)) * .9
rough = np.clip(.95 - .20 * g, 0, 1)


def save(name, planes):
    im = bpy.data.images.new(name, W, H, alpha=True)
    im.colorspace_settings.name = "Non-Color"
    im.alpha_mode = "CHANNEL_PACKED"
    im.pixels.foreach_set(np.stack(planes, -1).astype(np.float32).ravel())
    im.file_format = "PNG"
    im.filepath_raw = os.path.join(OUT, name + ".png")
    im.save()


save("carpet_a", [color[..., 0], color[..., 1], color[..., 2], np.clip(g, .004, 1)])
save("carpet_b", [np.clip(sx * .5 + .5, 0, 1), np.clip(sy * .5 + .5, 0, 1), rough, np.clip(height / 1.3, .004, 1)])
