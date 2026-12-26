"""Decides where every piece of the kingdom stands. Writes art/map/out/pieces.json, read by tools/build_map.gd.
Models look to +Z of Godot with yaw 0. Usage: blender --background --factory-startup --python art/map/place.py"""
import json
import math
import os
import random
import sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ground as g

OUT = os.path.join(HERE, "out")
# models made for the arena look the other way
TURNED = {"statue", "wall", "brazier", "castle"}
pieces, solids, lights, grass = [], [], [], []
rng = random.Random(2026)


def many(function, points):
    x, z = np.array([p[0] for p in points], np.float64), np.array([p[1] for p in points], np.float64)
    return function(x, z)


def high(x, z):
    return float(g.height(np.array([x], np.float64), np.array([z], np.float64))[0])


def edge(x, z):
    return g.border(g.zones(x, z), g.WILD + g.BUILT)


def built(x, z):
    shapes = g.zones(x, z)
    return np.minimum.reduce([shapes[n][0] for n in g.BUILT + ("bridge",)])


def put(name, x, z, yaw=0.0, scale=1.0, y=None, tilt=(0.0, 0.0), part="", sink=0.0):
    """yaw in degrees."""
    if y is None:
        y = high(x, z)
    pieces.append([name, part, round(x, 3), round(y - sink, 3), round(z, 3), round((yaw + (180 if name in TURNED else 0)) % 360, 1),
                   round(scale, 3), round(tilt[0], 1), round(tilt[1], 1)])


def solid(x, z, w, d, yaw=0.0, y=0.0, tall=4.0, camera=False):
    solids.append([round(x, 3), round(y, 3), round(z, 3), round(w, 3), round(tall, 3), round(d, 3), round(yaw, 1), int(camera)])


def light(x, y, z, reach=8.0, power=2.2, fire=0):
    """fire: 0 only light, 1 flame of a torch, 2 bonfire."""
    lights.append([round(x, 2), round(y, 2), round(z, 2), reach, power, fire])


def scatter(count, low, high_, gap, seed, area=(-78, -92, 78, 62), taken=None):
    """Random points whose distance to the walkable border is inside a range, never closer than the gap."""
    r = np.random.default_rng(seed)
    x, z = r.uniform(area[0], area[2], count), r.uniform(area[1], area[3], count)
    d = edge(x, z)
    good = (d > low) & (d < high_) & (g.chasm(x, z) > 1.5)
    result = list(taken or [])
    start = len(result)
    cells = {}
    for p in result:
        cells.setdefault((int(p[0] // gap), int(p[1] // gap)), []).append(p)
    for px, pz in zip(x[good], z[good]):
        cell = (int(px // gap), int(pz // gap))
        if any((q[0] - px) ** 2 + (q[1] - pz) ** 2 < gap * gap for i in (-1, 0, 1) for j in (-1, 0, 1) for q in cells.get((cell[0] + i, cell[1] + j), [])):
            continue
        cells.setdefault(cell, []).append((px, pz))
        result.append((float(px), float(pz)))
    return result[start:]


def inward(points):
    """Yaw that looks at the walkable side."""
    e = 0.8
    x, z = np.array([p[0] for p in points]), np.array([p[1] for p in points])
    dx, dz = edge(x + e, z) - edge(x - e, z), edge(x, z + e) - edge(x, z - e)
    return np.degrees(np.arctan2(-dx, -dz))


def wild_edges():
    # cliffs first, then rocks, then trees around them
    cliffs = scatter(60000, 3.4, 5.5, 8.5, 1)
    far = many(built, cliffs)
    faces = inward(cliffs)
    used = []
    for k, (x, z) in enumerate(cliffs):
        if far[k] < 5 or rng.random() < 0.25:
            continue
        name, scale, sink = rng.choice([("namaqualand_cliff_01", 0.9, 1.0), ("namaqualand_cliff_01", 0.75, 0.6), ("rock_face_01", 1.25, 0.5), ("rock_face_02", 1.8, 0.5)])
        put(name, x, z, faces[k] + rng.uniform(-15, 15), scale * rng.uniform(0.9, 1.15), sink=sink + 1.2)
        used.append((x, z))
    rocks = scatter(90000, 0.1, 2.6, 1.7, 2)
    far = many(built, rocks)
    for k, (x, z) in enumerate(rocks):
        if far[k] < 1.4 or rng.random() < 0.30:
            continue
        big = rng.random() < 0.5
        scale = rng.uniform(0.6, 1.25) if big else rng.uniform(0.5, 1.3)
        put("rock_moss_set_01" if big else "rock_moss_set_02", x, z, rng.uniform(0, 360), scale, part=rng.choice("abcdef" if big else "abcdefg"),
            tilt=(rng.uniform(-12, 12), rng.uniform(-12, 12)), sink=0.28 * scale)
    # forest: thick by the wild places, thinner by the ruins and by the cemetery
    trees = scatter(60000, 2.2, 13.0, 2.7, 3) + scatter(60000, 13.0, 44.0, 4.6, 4)
    far, wood = many(built, trees), many(lambda x, z: np.minimum(g.zones(x, z)["forest"][0], g.zones(x, z)["trail"][0]), trees)
    grave = many(lambda x, z: g.zones(x, z)["cemetery"][0], trees)
    for k, (x, z) in enumerate(trees):
        if far[k] < 5.5 or (-76 < x < -26 and -62 < z < -22):
            continue
        dead = 0.22 if wood[k] < 14 else 0.4
        if grave[k] < 12:
            dead = 0.85
        if rng.random() < dead:
            if rng.random() < 0.5:
                put("dead_tree", x, z, rng.uniform(0, 360), rng.uniform(0.8, 1.2), part=rng.choice("abcd"), sink=0.15)
        else:
            put("conifer", x, z, rng.uniform(0, 360), rng.uniform(0.75, 1.3), part=rng.choice("aabcc"), tilt=(rng.uniform(-3, 3), rng.uniform(-3, 3)), sink=0.1)
    # low plants
    for name, letters, count, low, top, gap, size, seed in (("fern_02", "abcd", 30000, -2.2, 6.0, 1.5, (0.9, 1.9), 5), ("shrub_02", "abcd", 16000, 0.4, 8.0, 2.8, (0.7, 1.3), 6),
                                                           ("dry_branches_medium_01", "abc", 12000, -2.5, 6.0, 3.2, (0.9, 1.6), 7)):
        points = scatter(count, low, top, gap, seed)
        far, road = many(built, points), many(g.path, points)
        for k, (x, z) in enumerate(points):
            if far[k] < 1.0 or road[k] > 0.05 or rng.random() < 0.35:
                continue
            put(name, x, z, rng.uniform(0, 360), rng.uniform(*size), part=rng.choice(letters), sink=0.03)
    for name, count, low, top, gap, size, seed in (("dead_tree_trunk_02", 5000, 0.6, 5.0, 12.0, (0.9, 1.4), 8), ("tree_stump_01", 5000, 0.4, 6.0, 9.0, (0.8, 1.3), 9),
                                                  ("tree_stump_02", 5000, 0.4, 6.0, 9.0, (0.8, 1.3), 10), ("dead_tree_trunk", 5000, -0.2, 4.0, 9.0, (0.9, 1.4), 11)):
        points = scatter(count, low, top, gap, seed)
        far = many(built, points)
        for k, (x, z) in enumerate(points):
            if far[k] > 3.0:
                put(name, x, z, rng.uniform(0, 360), rng.uniform(*size), sink=0.08)


def meadow():
    """Points of the grass: x, y, z, yaw, scale, kind."""
    r = np.random.default_rng(77)
    n = 420000
    x, z = r.uniform(-60, 76, n), r.uniform(-76, 60, n)
    d = edge(x, z)
    clumps = g.fbm(x / 3.6, z / 3.6, 111, 3) + 0.55 * g.fbm(x / 1.1, z / 1.1, 115, 2)
    chance = g.smooth(-0.15, 0.55, clumps + 0.35 * g.smooth(-4.0, 0.5, d)) * g.smooth(14, 5, d) * g.smooth(0.3, 2.0, built(x, z)) * g.smooth(0.5, 0.0, g.path(x, z) * 1.6)
    chance = chance * g.smooth(1.0, 3.0, g.chasm(x, z)) * g.smooth(3.0, 5.5, np.hypot(x, z)) * 0.42
    keep = r.random(n) < chance
    x, z = x[keep], z[keep]
    y = g.height(x, z)
    kind = np.where(d[keep] > 0.3, 2, np.where(r.random(len(x)) < 0.5, 0, 1))
    data = np.stack([x, y, z, r.uniform(0, math.tau, len(x)), r.uniform(0.75, 1.45, len(x)), kind], 1).astype("<f4")
    data.tofile(os.path.join(OUT, "grass.f32"))
    print("GRASS", len(x))


def ruin_line(a, b, y, scale=1.0, whole=0.55, seed=1, banners=True, gap=0.0):
    """Row of broken arches and walls from a to b. The inner side is on the left of the way."""
    r = random.Random(seed)
    length = math.dist(a, b)
    way = ((b[0] - a[0]) / length, (b[1] - a[1]) / length)
    side = (way[1], -way[0])
    yaw = math.degrees(math.atan2(side[0], side[1]))
    count = max(1, round(length / (6.3 * scale)))
    step = length / count
    for k in range(count):
        t = (k + 0.5) * step
        x, z = a[0] + way[0] * t, a[1] + way[1] * t
        if r.random() < whole:
            size = step / 6.3
            put("arch", x, z, yaw + (180 if r.random() < 0.5 else 0), size, y)
            tall = 6.0 * size
        else:
            size = step / 4.15
            put("wall", x, z, yaw, size, y - 0.05)
            tall = 3.0 * size
            if banners and r.random() < 0.7:
                for s in (-0.30, 0.30):
                    put("banner", x + way[0] * step * s + side[0] * 0.62 * size, z + way[1] * step * s + side[1] * 0.62 * size, yaw, 0.95, y + min(tall, 5.4) * 0.90)
        solid(x, z, step, 1.6, yaw, y, tall, True)


def torch(x, z, y, reach=9.0, power=2.4, scale=1.0, blocks=True):
    put("brazier", x, z, rng.uniform(0, 360), scale, y)
    light(x, y + 1.7 * scale, z, reach, power, 1)
    if blocks:
        solid(x, z, 1.0, 1.0, 45, y)


def lantern(x, z, yaw):
    """A dead branch in the ground with a lantern hanging."""
    y = high(x, z)
    put("wooden_lantern_01", x, z, yaw, 1.5, y + 0.0)
    light(x, y + 0.55, z, 5.5, 1.5, 0)


def trail():
    for x, z in ((3.6, 34.5), (-5.2, 27.5), (2.0, 20.0), (-3.9, 14.0)):
        lantern(x, z, rng.uniform(0, 360))
    put("dead_tree", -6.2, 21.5, 40, 1.15, part="c", sink=0.2)
    put("dead_tree", 7.4, 29.0, 200, 1.0, part="a", sink=0.2)
    put("statue", 5.4, 14.6, -70, 1.0, sink=0.15, tilt=(0, 7))
    put("statue", -6.2, 13.6, 75, 1.0, sink=0.1, tilt=(4, 0))
    put("rusted_spade_01", -3.4, 38.6, 20, 1.1, y=high(-3.4, 38.6) + 0.02, tilt=(12, 0))
    put("graves", -4.4, 39.2, 65, 0.8, part="chained", tilt=(-6, 5), sink=0.08)
    put("kite_shield", -3.9, 38.4, 60, 0.9, tilt=(-28, 0))


def camp():
    put("stone_fire_pit", 0, 0, 0, 1.35, 0.0)
    light(0, 1.1, 0, 13.0, 3.4, 2)
    solid(0, 0, 1.6, 1.6, 45)
    for x, z, yaw in ((-7.2, 6.6, 135), (7.6, 7.0, -130), (8.2, -7.2, -50)):
        put("tent", x, z, yaw, 1.05, 0.0)
        solid(x, z, 3.4, 4.0, yaw)
    for x, z in ((-2.3, 1.6), (2.4, 1.3), (0.9, 2.7)):
        put("wooden_stool_01", x, z, rng.uniform(0, 360), 1.1, 0.0)
    put("dead_tree_trunk_02", -1.2, -3.3, 8, 0.8, 0.0)
    solid(-1.2, -3.3, 3.2, 0.8, 8)
    for x, z, name, yaw, s in ((-9.0, 3.2, "wine_barrel_01", 0, 1.05), (-9.7, 2.4, "wine_barrel_01", 70, 1.05), (-8.6, 2.2, "wooden_crate_02", 20, 1.2), (5.4, 8.8, "wooden_crate_01", -20, 1.3),
                               (5.6, 9.6, "wooden_crate_02", 80, 1.2), (9.6, 4.6, "wine_barrel_01", 30, 1.05), (9.9, -4.2, "wooden_crate_02", 10, 1.3), (9.6, -5.1, "wine_barrel_01", 10, 1.0),
                               (3.3, 2.5, "wooden_bucket_01", 0, 1.1), (6.2, -9.2, "wooden_crate_01", 40, 1.3)):
        put(name, x, z, yaw, s, 0.0)
        if name != "wooden_bucket_01":
            solid(x, z, 0.9, 0.9, yaw)
    put("wooden_lantern_01", 5.4, 8.8, 0, 1.2, 0.46)
    light(5.4, 1.0, 8.8, 5.0, 1.3, 0)
    put("wooden_lantern_01", -9.0, 3.2, 40, 1.2, 0.93)
    light(-9.0, 1.4, 3.2, 5.0, 1.3, 0)
    put("kite_shield", -8.0, 2.0, 30, 0.95, 0.02, tilt=(-20, 0))
    # an old saint watches over the fire
    put("gothic_statue", -9.4, -8.6, 45, 2.0, 0.0)
    solid(-9.4, -8.6, 2.4, 2.4, 45)
    put("candles", -8.0, -7.6, 45, 1.6, 0.0)
    light(-8.0, 0.8, -7.6, 4.5, 1.4, 0)
    put("dead_tree", 10.6, 9.8, 0, 1.0, part="d", sink=0.1)
    put("dead_tree", -10.8, 9.6, 120, 1.05, part="b", sink=0.1)
    # gate of the king to the west, gate of the stairs to the north
    for x, z, yaw, name in ((-12.6, 0, 90, "boss"), (0, -12.2, 180, "stairs")):
        yaw = 90 if name == "boss" else 0
        put("gate", x, z, yaw, 1.32, 0.0, part="frame")
        turn = math.radians(yaw)
        across, front = (math.cos(turn), -math.sin(turn)), (math.sin(turn), math.cos(turn))
        for s in (-1, 1):
            solid(x + across[0] * s * 3.65, z + across[1] * s * 3.65, 4.4, 3.6, yaw, 0.0, 8.0, True)
        for s in (-1, 1):
            torch(x + across[0] * s * 3.3 + front[0] * 3.3, z + across[1] * s * 3.3 + front[1] * 3.3, 0.0, 9.0, 2.4)


def forest():
    # few things in the middle; the great dead tree is the landmark
    put("dead_tree", 47.0, -7.5, 30, 1.75, part="c", sink=0.4)
    solid(47.0, -7.5, 1.9, 1.9, 0, 0.0, 4.0, True)
    for x, z, name, part, yaw, s, w, d in ((29.6, 8.2, "dead_tree_trunk_02", "", 35, 1.25, 4.6, 1.1), (45.6, 8.0, "rock_moss_set_01", "d", 80, 1.3, 2.2, 2.0),
                                           (29.4, -7.8, "rock_moss_set_01", "a", 10, 1.1, 2.0, 3.0), (36.6, 9.6, "tree_stump_01", "", 0, 1.5, 1.7, 1.7)):
        put(name, x, z, yaw, s, part=part, sink=0.15)
        solid(x, z, w, d, yaw)
    for x, z in ((27.0, 4.2), (33.0, -4.8), (42.4, 5.8), (42.0, -10.5)):
        lantern(x, z, rng.uniform(0, 360))
    for x, z, p, yaw in ((31.2, 10.4, "slab", 160), (33.0, 11.0, "round", 185), (49.8, -3.4, "chained", -80)):
        put("graves", x, z, yaw, 0.95, part=p, sink=0.1, tilt=(rng.uniform(-7, 7), rng.uniform(-7, 7)))
    # secret cave
    put("treasure_chest", 57.4, 8.7, -68, 1.35, part="", y=0.0)
    solid(57.4, 8.7, 0.9, 1.4, -68)
    put("namaqualand_cliff_01", 61.5, 9.5, -75, 1.0, sink=1.0)
    put("namaqualand_cliff_01", 56.0, 14.3, 190, 0.9, sink=0.9)
    put("namaqualand_cliff_01", 58.0, 3.2, 5, 0.9, sink=0.9)
    put("candles", 56.2, 6.9, -60, 1.3, y=0.0)
    light(56.4, 0.9, 7.6, 7.0, 2.0, 0)


def climb():
    for x, z, y in ((34.4, -15.0, 0), (41.7, -21.5, 1.4), (34.3, -28.0, 2.6)):
        lantern(x, z, 0)
    put("statue", 33.2, -30.6, 30, 1.05, sink=0.1)
    put("statue", 42.9, -30.6, -30, 1.05, sink=0.1)


def cemetery():
    y = 3.0
    put("mausoleum", 38, -55.4, 0, 1.0, y - 0.04)
    solid(38, -55.6, 4.9, 4.9, 0, y, 6.0, True)
    for s in (-1, 1):
        torch(38 + s * 3.9, -52.0, y, 9.0, 2.2)
    names = ["cross", "skull", "slab", "obelisk", "round", "chained", "skull", "round", "slab"]
    k = 0
    for cx in (-1, 1):
        for z in (-55.2, -51.6, -37.6, -34.2):
            for column in range(3):
                x = 38 + cx * (8.4 + column * 2.6) + rng.uniform(-0.25, 0.25)
                pz = z + rng.uniform(-0.3, 0.3)
                k += 1
                if (cx < 0 and column == 2 and z == -51.6) or rng.random() < 0.10:
                    continue
                name = names[(k * 5 + column) % len(names)]
                put("graves", x, pz, rng.uniform(-9, 9), rng.uniform(0.85, 1.02), part=name, sink=0.05, tilt=(rng.uniform(-7, 7), rng.uniform(-5, 5)))
                solid(x, pz, 0.95, 0.7, 0, y)
                if rng.random() < 0.28:
                    put("candles", x + 0.3, pz + 0.75, rng.uniform(0, 360), 1.1, y)
                    light(x + 0.3, y + 0.6, pz + 0.75, 4.0, 1.1, 0)
    # iron fence around it, open to the climb and to the bridge
    def row(a, b, yaw):
        n = round(math.dist(a, b) / 2.5)
        for i in range(n):
            t = (i + 0.5) / n
            x, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            if rng.random() < 0.08:
                continue
            put("fence", x, z, yaw, 1.0, part="b" if rng.random() < 0.3 else "a", tilt=(rng.uniform(-3, 3), 0), sink=0.05)
    row((22.6, -57.6), (53.4, -57.6), 0)
    row((43.6, -30.7), (53.4, -30.7), 180)
    row((22.6, -30.7), (32.4, -30.7), 180)
    row((53.9, -57.4), (53.9, -30.9), -90)
    row((22.2, -57.4), (22.2, -49.6), 90)
    row((22.2, -38.4), (22.2, -30.9), 90)
    put("arch", 27.2, -31.4, 180, 0.75, y)
    put("dead_tree", 50.8, -33.4, 60, 1.35, part="a", sink=0.2)
    put("dead_tree", 24.6, -56.0, 10, 1.2, part="d", sink=0.2)
    for x, z in ((23.4, -38.8), (23.4, -49.2)):
        torch(x, z, y, 9.0, 2.2)


def crossing():
    put("bridge", 15, -44, 0, 1.0, 3.0)
    for x, z in ((12.3, -48.0), (17.9, -40.0), (17.9, -48.0), (12.3, -40.0)):
        light(x, 5.1, z, 6.5, 1.6, 1)
        put("wooden_lantern_01", x, z, 0, 1.4, 4.58)


def court():
    y = 3.0
    ruin_line((8, -58), (-20, -58), y, 1.08, 0.6, 3)
    ruin_line((-20, -58), (-20, -30), y, 1.08, 0.5, 5)
    ruin_line((-20, -30), (-4.7, -30), y, 1.1, 0.5, 7)
    ruin_line((8, -30.2), (8, -39.2), y, 1.0, 1.0, 8)
    ruin_line((8, -48.8), (8, -58), y, 1.0, 0.0, 9)
    ruin_line((4.7, -30), (8, -30), y, 0.6, 0.0, 9, False)
    for x in (-15.6, 3.8):
        for z in (-53.8, -47.8, -40.4, -34.4):
            put("pillar", x, z, 0, 1.55, y - 0.05)
            solid(x, z, 1.7, 1.7, 0, y, 5.0, True)
    # what is left of the statue of the king
    put("colossus", -6, -55.0, 0, 1.45, y - 0.05, part="boots")
    solid(-6, -55.0, 2.7, 2.4, 0, y, 6.0, True)
    put("colossus", -11.0, -53.2, 28, 1.05, y - 0.7, part="head", tilt=(-14, 24))
    solid(-11.0, -53.2, 2.9, 3.0, 28, y)
    put("colossus", -1.2, -53.4, -25, 1.0, y - 0.25, part="hand", tilt=(-6, -10))
    solid(-1.2, -53.4, 2.0, 1.7, -25, y)
    for x, z, s, yaw in ((-3.4, -51.8, 1.0, 10), (-9.0, -50.6, 0.9, 130), (6.4, -32.2, 1.2, 40), (-18.2, -31.8, 1.3, 200)):
        put("rubble", x, z, yaw, s, y)
        solid(x, z, 1.5 * s, 1.7 * s, yaw, y)
    for x, z in ((-15.6, -44.1), (3.6, -51.0), (-8.0, -32.2), (-18.0, -56.0)):
        torch(x, z, y, 10.0, 2.6)
    for z in (-39.0, -49.0):
        torch(6.4, z, y, 9.0, 2.2)


def stairway():
    put("stairs", 0, -12.4, 0, 1.0, 0.0)
    for s in (-1, 1):
        torch(s * 4.4, -21.4, 1.5 + 1.75, 9.0, 2.0, 0.6, False)
        torch(s * 4.4, -30.4, 3.0 + 1.75, 9.0, 2.0, 0.6, False)


def hall():
    # corridor
    # the walls enter the towers of the gate: before, they stopped 1 m short and the forest showed
    ruin_line((-13.2, 4.6), (-22.3, 4.6), 0, 1.1, 0.0, 21)
    ruin_line((-22.3, -4.6), (-13.2, -4.6), 0, 1.1, 0.0, 22)
    corners = [(-22, -4.6), (-22, -13.5), (-26.5, -18), (-53.5, -18), (-58, -13.5), (-58, 13.5), (-53.5, 18), (-26.5, 18), (-22, 13.5), (-22, 4.6)]
    for k, (a, b) in enumerate(zip(corners, corners[1:])):
        ruin_line(a, b, 0.0, 1.35, 0.5 if k not in (4,) else 0.0, 40 + k)
    put("throne", -53.2, 0, 90, 1.12, 0.02)
    solid(-53.6, 0, 6.6, 6.6, 0, 0.0, 4.0, True)
    for x, z in ((-44, -13.4), (-35.5, -13.4), (-52, -9.5), (-28, -9.0), (-52, 9.5), (-28, 9.0), (-44, 13.4), (-35.5, 13.4)):
        put("pillar", x, z, 0, 2.0, -0.05)
        solid(x, z, 2.1, 2.1, 0, 0.0, 6.4, True)
    for x, z in ((-49.0, -5.6), (-49.0, 5.6), (-39.7, -14.8), (-39.7, 14.8), (-25.6, -5.6), (-25.6, 5.6), (-55.4, -13.0), (-55.4, 13.0)):
        torch(x, z, 0.0, 11.0, 2.8, 1.15)
    for x, z, yaw in ((-31.0, -15.6, 20), (-48.6, 15.6, 200), (-25.4, 13.4, 90)):
        put("rubble", x, z, yaw, 1.2, 0.0)
        solid(x, z, 1.8, 2.0, yaw)
    # the king keeps what he took
    put("treasure_chest", -55.4, -5.6, 65, 1.3, 0.0)
    put("treasure_chest", -55.6, 5.2, 115, 1.3, 0.0)


def castle():
    put("castle", -50, -41, 14, 0.80, -3.0)


for step in (wild_edges, trail, camp, forest, climb, cemetery, crossing, court, stairway, hall, castle):
    step()
meadow()
json.dump({"pieces": pieces, "solids": solids, "lights": lights}, open(os.path.join(OUT, "pieces.json"), "w"))
count = {}
for p in pieces:
    count[p[0]] = count.get(p[0], 0) + 1
print("PIECES", len(pieces), "solids", len(solids), "lights", len(lights), count)
