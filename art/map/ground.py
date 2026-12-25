"""Shapes of the kingdom: where one can walk, how high the ground is and what it is made of.
Godot axes: x east, z south, y up, 1 unit = 1 m. Every function takes arrays, so the mesh, the paint and the props share it."""
import numpy as np

LOW_X, LOW_Z, SPAN = -80.0, -94.0, 160.0
FAR = 200.0
RAMP = 3.0


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def _hash(i, j, seed):
    n = (i.astype(np.int64) * 374761393 + j.astype(np.int64) * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF).astype(np.float32) / 65535.0


def noise(x, z, seed=0):
    """Value noise from -1 to 1."""
    i, j = np.floor(x), np.floor(z)
    u, v = x - i, z - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    a, b = lerp(_hash(i, j, seed), _hash(i + 1, j, seed), u), lerp(_hash(i, j + 1, seed), _hash(i + 1, j + 1, seed), u)
    return lerp(a, b, v) * 2 - 1


def fbm(x, z, seed=0, octaves=4):
    total, size, sum_ = 0.0, 1.0, 0.0
    for k in range(octaves):
        total = total + noise(x * 2 ** k + 17.3 * k, z * 2 ** k - 9.1 * k, seed + k) * size
        sum_ += size
        size *= 0.5
    return total / sum_


def box(x, z, cx, cz, hx, hz, r=0.0):
    qx, qz = np.abs(x - cx) - hx + r, np.abs(z - cz) - hz + r
    return np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0) - r


def line(x, z, points):
    """Distance to a chain of points (x, z, half width), already without the width."""
    best = np.full(np.shape(x), 1e9, np.float32)
    for (ax, az, ar), (bx, bz, br) in zip(points, points[1:]):
        dx, dz = bx - ax, bz - az
        t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
        best = np.minimum(best, np.hypot(x - ax - dx * t, z - az - dz * t) - lerp(ar, br, t))
    return best


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return lerp(b, a, h) - k * h * (1 - h)


TRAIL = [(0, 40, 6.2), (1.5, 33, 5.2), (-2.5, 26, 5.2), (-1.5, 18, 5.0), (0, 9, 5.0)]
CHASM = [(21, -12, 4.0), (20, -20, 8.5), (17.5, -30, 7.5), (15, -44, 5.6), (14, -58, 7.0), (11, -74, 10.0), (8, -100, 16.0)]
PATH = [
    [(0, 46, 1.9), (0.8, 38, 1.9), (2, 33, 1.7), (-2.2, 26, 1.7), (-1.5, 19, 1.8), (0, 12, 1.9), (0.6, 6.5, 1.8)],
    [(3.6, 4.2, 1.5), (7.5, 1.6, 1.7), (13, 0.2, 1.8), (19, 0.8, 1.7), (25, -0.4, 1.8), (31, 1.2, 1.9), (36, 0.2, 2.2), (38.6, -5, 1.9), (38, -12, 1.8), (37.6, -20, 1.8), (38.2, -28, 1.8), (38, -36, 1.8), (35, -42, 2.0), (29, -44.2, 1.9), (21, -44, 1.9)],
    [(-3.8, 2.2, 1.4), (-8, 0.4, 1.7), (-12, 0, 2.0)],
    [(1.2, -4.6, 1.4), (0.4, -9, 1.7), (0, -13, 1.9)],
    [(38, -36, 1.5), (38, -48, 1.8), (38, -54, 1.8)],
    [(42, 1, 1.2), (48, 4, 1.2), (54, 7.5, 1.3)],
]


def zones(x, z):
    """{name: (distance to the border, height of the floor)}. Negative inside."""
    zero = np.zeros(np.shape(x), np.float32)
    top = zero + RAMP
    large, small = fbm(x / 9.0, z / 9.0, 5, 3), fbm(x / 2.6, z / 2.6, 9, 2)
    wild = large * 1.5 + small * 0.6
    tame = large * 0.7 + small * 0.4
    return {
        "trail": (line(x, z, TRAIL) + tame, zero),
        "camp": (box(x, z, 0, 0, 12.4, 12.4, 6.0) + tame * 0.6, zero),
        "pass": (line(x, z, [(9, 0, 4.4), (27, 0, 4.6)]) + tame * 0.6, zero),
        "forest": (box(x, z, 38, 0, 14.6, 14.6, 9.0) + wild, zero),
        "climb": (line(x, z, [(38, -11, 4.6), (38, -32, 4.4)]) + tame * 0.4, np.clip((-14 - z) / 16.0, 0, 1) * RAMP),
        "cemetery": (box(x, z, 38, -44, 16.3, 14.2, 5.0) + tame * 0.6, top),
        "bridge": (box(x, z, 15, -44, 8.5, 4.0), top),
        "court": (box(x, z, -6, -44, 14, 14, 0.4), top),
        "stairs": (box(x, z, 0, -21, 4.0, 10.5), np.clip((-12 - z) / 18.0, 0, 1) * RAMP),
        "hall": (box(x, z, -17, 0, 6.5, 4.0), zero),
        "throne": (box(x, z, -40, 0, 18, 18, 5.0), zero),
        "cave": (line(x, z, [(49, 4.5, 3.0), (57, 8.5, 2.6)]) + tame * 0.4, zero),
    }


WILD = ("trail", "camp", "pass", "forest", "climb", "cemetery", "cave")
BUILT = ("court", "stairs", "hall", "throne")


def border(shapes, names=None):
    """Distance to the border of the whole walkable area."""
    result = None
    for name in names or shapes:
        d = shapes[name][0]
        result = d if result is None else (smin(result, d, 2.2) if name in WILD else np.minimum(result, d))
    return result


def floor(shapes):
    """Height of the nearest floor, blended between neighbours."""
    total, weight = 0.0, 0.0
    for name, (d, h) in shapes.items():
        if name == "bridge":
            continue
        w = 1.0 / np.maximum(d, 0.06) ** 4
        total, weight = total + w * h, weight + w
    return total / weight


def chasm(x, z):
    return line(x, z, CHASM) + fbm(x / 6.0, z / 6.0, 21, 3) * 1.6 + fbm(x / 1.7, z / 1.7, 25, 2) * 0.35


def path(x, z):
    """1 in the middle of a path, 0 out of it."""
    d = np.min([line(x, z, p) for p in PATH], axis=0)
    d = d + fbm(x / 2.2, z / 2.2, 31, 3) * 0.75 + fbm(x / 0.6, z / 0.6, 35, 2) * 0.2
    return smooth(0.35, -0.55, d)


def height(x, z):
    """Height of the ground. Flat where one walks, banks all around, a chasm in the middle."""
    shapes = zones(x, z)
    d = border(shapes, WILD + BUILT)
    base = floor(shapes)
    built = np.minimum.reduce([shapes[name][0] for name in BUILT])
    wild = np.minimum.reduce([shapes[name][0] for name in WILD])
    hills = fbm(x / 13.0, z / 13.0, 41, 4)
    lumps = fbm(x / 2.4, z / 2.4, 45, 3)
    # banks beside the wild places; the ruins stand on their own ground, a little lower
    rise = lerp(3.0 + 2.2 * hills, -0.5, smooth(1.5, -1.5, built - wild))
    out = smooth(0.2, 7.0, d)
    h = base + rise * out + hills * 1.7 * smooth(5, 16, d) + lumps * 0.42 * smooth(0.6, 3.0, d)
    # far from everything the land becomes hills
    h = h + smooth(16, 60, d) * (8.0 + 10.0 * fbm(x / 30.0, z / 30.0, 51, 3))
    c = chasm(x, z)
    deep = -17.0 + 2.2 * fbm(x / 5.0, z / 5.0, 61, 3)
    ledge = fbm(x / 3.0, z / 3.0, 65, 3) * 1.8
    h = lerp(h, deep, smooth(1.6, -2.8, c) * smooth(0.15, 1.2, d)) + ledge * smooth(2.5, 0.0, np.abs(c)) * smooth(0.8, 2.5, d)
    # a little life underfoot, small enough for the feet
    inside = smooth(0.3, -0.6, d) * smooth(-0.4, 0.6, built)
    h = h + (lumps * 0.028 + fbm(x / 0.9, z / 0.9, 71, 2) * 0.012) * inside * (1 - 0.6 * path(x, z))
    # the steps of the stairs are blocks of their own
    return h - 0.35 * smooth(0.0, -0.5, box(x, z, 0, -21, 4.0, 9.6))


def walk(x, z):
    """Distance to the invisible wall that keeps everybody on the map. Negative inside."""
    shapes = zones(x, z)
    wild = border(shapes, WILD) + 0.45
    # without this the border of the corridor and the one of the throne room would meet and close the way
    joint = box(x, z, -23, 0, 3.0, 3.5)
    return np.minimum.reduce([wild, joint] + [shapes[name][0] + side for name, side in
                                       (("court", 0.9), ("stairs", 0.45), ("hall", 0.5), ("throne", 1.0), ("bridge", 0.5))])


def paint(x, z):
    """Four masks: stones of the path, slabs, water and mud, dead leaves."""
    shapes = zones(x, z)
    d = border(shapes, WILD + BUILT)
    built = np.minimum.reduce([shapes[name][0] for name in BUILT])
    broken = fbm(x / 3.4, z / 3.4, 81, 4)
    chips = fbm(x / 0.8, z / 0.8, 85, 3)
    slab = smooth(0.5, -0.1, built + broken * 1.1 + chips * 0.4)
    # the court lost part of its floor; the throne room is whole
    lost = smooth(0.18, 0.34, broken + 0.25 * chips) * smooth(1.0, -1.0, shapes["court"][0])
    lost = np.maximum(lost, smooth(0.30, 0.45, broken + 0.25 * chips) * smooth(1.0, -1.0, shapes["stairs"][0]))
    slab = slab * (1 - lost)
    for cx, cz, hx, hz in [(38, -52.5, 4.6, 3.4), (0, -10.6, 3.4, 2.2), (-10.6, 0, 2.2, 3.4), (22.6, -44, 2.4, 3.8)]:
        slab = np.maximum(slab, smooth(0.5, -0.3, box(x, z, cx, cz, hx, hz) + broken * 1.4 + chips * 0.5))
    stones = path(x, z) * (1 - slab)
    pools = fbm(x / 3.3, z / 3.3, 91, 4)
    water = smooth(0.16, 0.42, pools) * smooth(1.2, -0.5, d)
    fire = np.hypot(x, z + 0.0)
    water = water * smooth(2.5, 4.5, fire) * lerp(1.0, 0.55, slab)
    leaves = smooth(-0.35, 0.45, fbm(x / 4.5, z / 4.5, 95, 4) + smooth(-5, 1.5, d) * 0.55) * (1 - stones * 0.75)
    leaves = leaves * lerp(1.0, 0.25, smooth(9.0, 5.0, fire))
    return stones, slab, water, leaves
