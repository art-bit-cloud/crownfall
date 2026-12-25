"""Pillar, wall and brazier of the arena, plus coin and life orb."""


def block(p, center, size, mat="stone", seed=0, sag=0.012):
    """Worn stone block: rounded corners and slightly crooked faces."""
    rng = random.Random(seed)
    x, y, z = center
    w, d, h = (s / 2 for s in size)
    rings = []
    for k, t in enumerate((-1.0, -0.90, 0.0, 0.90, 1.0)):
        k = 0.94 if abs(t) == 1.0 else 1.0
        rings.append((x + rng.uniform(-sag, sag), y + rng.uniform(-sag, sag), z + t * h, w * k, d * k))
    start = len(p.colors)
    p.loft(rings, mat, "root", 36, 14.0, 2)
    tone = rng.uniform(0.72, 1.12)
    p.colors[start:] = [tuple(c * tone for c in q) for q in p.colors[start:]]


def spire(p, at, height, r, mat="iron"):
    x, y, z = at
    p.horn([(x, y, z), (x, y, z + height * 0.22), (x, y, z + height * 0.30), (x, y, z + height)], [r * 0.6, r * 0.7, r * 1.25, r * 0.7, 0.001], mat, "root", 8, 1.0, None, 0, 20)


def flame(p, at, height, r, seed):
    rng = random.Random(seed)
    x, y, z = at
    a = rng.uniform(0, math.tau)
    dx, dy = math.cos(a) * r * 0.7, math.sin(a) * r * 0.7
    p.horn([(x, y, z), (x + dx, y + dy, z + height * 0.35), (x - dx * 0.6, y - dy * 0.6, z + height * 0.7), (x + dx * 0.4, y + dy * 0.4, z + height)], [r * 0.5, r, r * 0.55, 0.001], "flame", "root", 10, 0.7, None, 0, 22)


def make_pillar():
    p = Part("pillar")
    block(p, (0, 0, 0.14), (1.60, 1.60, 0.28), "stone_dark", 1)
    block(p, (0, 0, 0.36), (1.36, 1.36, 0.18), "stone", 2)
    # a core with four round shafts, tied by iron rings
    for i in range(4):
        block(p, (0, 0, 0.67 + i * 0.44), (0.78, 0.78, 0.43), "stone", 10 + i, 0.008)
    for sx in (1, -1):
        for sy in (1, -1):
            c = (0.36 * sx, 0.36 * sy)
            p.loft([(*c, 0.44, 0.23, 0.23), (*c, 0.52, 0.21, 0.21), (*c, 0.58, 0.165, 0.165), (*c, 1.35, 0.150, 0.150), (*c, 2.10, 0.160, 0.160), (*c, 2.18, 0.21, 0.21), (*c, 2.26, 0.24, 0.24)], "stone", "root", 16, 2.0, 3)
            p.horn([(0.62 * sx, 0.62 * sy, 2.42), (0.74 * sx, 0.74 * sy, 2.58), (0.76 * sx, 0.76 * sy, 2.80), (0.66 * sx, 0.66 * sy, 3.02)], [0.11, 0.095, 0.055, 0.001], "stone_dark", "root", 10, 1.0, None, 5, 24)
    for z in (0.86, 1.86):
        band = [(math.copysign(abs(math.cos(a)) ** 0.45, math.cos(a)) * 0.53, math.copysign(abs(math.sin(a)) ** 0.45, math.sin(a)) * 0.53, z) for a in np.linspace(0, math.tau, 49)]
        p.tube(band, 0.035, "iron", "root", 8)
        for k in range(8):
            a = math.tau * k / 8
            x, y = (math.copysign(abs(f(a)) ** 0.45, f(a)) * 0.53 if abs(f(a)) > 1e-6 else 0.0 for f in (math.cos, math.sin))
            p.horn([(x, y, z), (x * 1.12, y * 1.12, z), (x * 1.28, y * 1.28, z + 0.05)], [0.045, 0.034, 0.001], "iron", "root", 6)
    block(p, (0, 0, 2.32), (1.22, 1.22, 0.16), "stone", 21)
    block(p, (0, 0, 2.46), (1.44, 1.44, 0.16), "stone_dark", 22)
    spire(p, (0, 0, 2.52), 0.62, 0.10)
    return p


def make_wall():
    p = Part("wall")
    block(p, (0, 0, 0.17), (3.44, 1.04, 0.34), "stone_dark", 3)
    seed = 30
    for row in range(5):
        x = -1.70
        rng = random.Random(100 + row)
        while x < 1.66:
            w = min(rng.uniform(0.50, 0.86), 1.70 - x)
            if 1.70 - (x + w) < 0.30:
                w = 1.70 - x
            seed += 1
            block(p, (x + w / 2, rng.uniform(-0.02, 0.02), 0.52 + row * 0.37), (w - 0.022, 0.78, 0.352), "stone", seed, 0.010)
            x += w
    block(p, (0, 0, 1.24), (3.36, 0.70, 1.86), "void", 4, 0.0)
    block(p, (0, 0, 2.27), (3.44, 0.98, 0.15), "stone_dark", 5)
    # buttress
    block(p, (1.70, 0, 0.62), (0.56, 1.26, 1.24), "stone_dark", 6)
    block(p, (1.70, 0, 1.80), (0.48, 1.10, 1.14), "stone", 7)
    block(p, (1.70, 0, 2.45), (0.62, 1.24, 0.18), "stone_dark", 8)
    spire(p, (1.70, 0, 2.52), 0.72, 0.11)
    for i in range(7):
        spire(p, (-1.38 + i * 0.44, 0, 2.33), 0.46, 0.045)
    p.tube([(x, 0, 2.46) for x in np.linspace(-1.70, 1.50, 12)], 0.018, "iron", "root", 6)
    # torn banner with the emblem, on both faces
    for face in (1, -1):
        def cloth(u, v, face=face):
            return (-0.10 + u * 0.36, face * (0.455 + 0.022 * math.sin(u * 9) * v + 0.02 * v), 2.12 - 1.45 * v)
        sheet = Surface(cloth, bottom=lambda u: 0.86 + 0.14 * (1 - abs(u)) + 0.05 * math.sin(u * 19), out=(0, 0, 1.4))
        p.plate(sheet, "cape", "root", 40, 20, 0.008, "gold", 0.010, (1, 0, 1, 1), 0.0)
        for s in (1, -1):
            p.line(sheet, [(0.0, 0.16), (0.30 * s, 0.24), (0.52 * s, 0.20), (0.66 * s, 0.12)], [0.013, 0.016, 0.010, 0.001], "gold", "root", 0.004)
            p.line(sheet, [(0.62 * s, 0.28), (0.46 * s, 0.42), (0.16 * s, 0.50), (0.0, 0.66)], [0.001, 0.016, 0.013, 0.004], "gold", "root", 0.004)
            p.line(sheet, [(0.0, 0.32), (0.17 * s, 0.39), (0.0, 0.47)], [0.009, 0.009, 0.009], "gold", "root", 0.004)
        p.tube([(-0.54, face * 0.455, 2.13), (0.34, face * 0.455, 2.13)], 0.022, "iron", "root", 8)
        for x in (-0.54, 0.34):
            p.horn([(x, face * 0.455, 2.06), (x, face * 0.455, 2.13), (x, face * 0.455, 2.24)], [0.012, 0.034, 0.001], "gold", "root", 8)
    return p


def make_brazier():
    p = Part("brazier")
    p.loft([(0, 0, 0.0, 0.30, 0.30), (0, 0, 0.05, 0.29, 0.29), (0, 0, 0.12, 0.12, 0.12), (0, 0, 0.30, 0.055, 0.055), (0, 0, 0.62, 0.075, 0.075), (0, 0, 0.90, 0.055, 0.055), (0, 0, 1.03, 0.10, 0.10)], "iron", "root", 16, 2.0, 5)
    bowl = around((0, 0, 1.02), (0, 0, 1.30), [(0, 0.09), (0.3, 0.24), (0.7, 0.33), (1.0, 0.36)], 180, push=lambda u, v: 0.010 * math.cos(u * math.pi * 12))
    p.plate(bowl, "iron", "root", 60, 10, 0.014, "gold", 0.013, (0, 1, 0, 0))
    for k in range(4):
        a = math.tau * k / 4 + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        p.horn([(c * 0.05, s * 0.05, 0.42), (c * 0.22, s * 0.22, 0.30), (c * 0.33, s * 0.33, 0.12), (c * 0.44, s * 0.44, 0.02)], [0.030, 0.034, 0.026, 0.006], "iron", "root", 8, 0.7)
        p.horn([(c * 0.32, s * 0.32, 1.16), (c * 0.47, s * 0.47, 1.24), (c * 0.52, s * 0.52, 1.42), (c * 0.43, s * 0.43, 1.62)], [0.035, 0.034, 0.022, 0.001], "iron", "root", 8, 0.7)
    p.loft([(0, 0, 1.18, 0.29, 0.29), (0, 0, 1.24, 0.30, 0.30), (0, 0, 1.27, 0.20, 0.20)], "void", "root", 16)
    for k in range(9):
        a = math.tau * k / 9
        r = 0.0 if k == 0 else 0.17
        flame(p, (math.cos(a) * r, math.sin(a) * r, 1.22), 0.72 if k == 0 else 0.30 + 0.05 * (k * 5 % 4), 0.12 if k == 0 else 0.065, k)
    return p


def make_coin():
    p = Part("coin")
    p.tube([(0, -0.016, 0), (0, 0.016, 0)], 0.115, "gold", "root", 40)
    for y in (-0.016, 0.016):
        for r, w in ((0.118, 0.010), (0.088, 0.004)):
            p.tube([(math.cos(a) * r, y, math.sin(a) * r) for a in np.linspace(0, math.tau, 41)], w, "gold", "root", 8)
        for s in (1, -1):
            p.horn([(0.0, y, -0.055), (0.040 * s, y, 0.0), (0.058 * s, y, 0.055)], [0.008, 0.010, 0.001], "gold", "root", 6)
        p.gem((0, y, 0.012), (0, math.copysign(1, y), 0), (0.018, 0.026), "gold", "root", None)
    return p


def make_orb():
    p = Part("orb")
    p.loft([(0, 0, -0.085, 0.004, 0.004), (0, 0, -0.06, 0.060, 0.060), (0, 0, 0, 0.085, 0.085), (0, 0, 0.06, 0.060, 0.060), (0, 0, 0.085, 0.004, 0.004)], "life", "root", 24)
    for k in range(3):
        turn = Matrix.Rotation(math.tau * k / 3, 3, "Z") @ Matrix.Rotation(1.0, 3, "X")
        p.tube([tuple(turn @ Vector((math.cos(a) * 0.125, math.sin(a) * 0.125, 0))) for a in np.linspace(0, math.tau * 0.8, 40)], [0.001, 0.007, 0.001], "gold", "root", 6)
    return p


def make_gate():
    """Main gate of the north wall: two towers, a pointed arch and a portcullis."""
    p = Part("gate")
    seed = 300

    def side():
        nonlocal seed
        block(p, (2.55, 0, 0.35), (2.10, 2.40, 0.70), "stone_dark", 201)
        for row in range(9):
            for col in range(2):
                seed += 1
                block(p, (2.55 + (col - 0.5) * 0.86 + (0.10 if row % 2 else -0.10), 0, 0.95 + row * 0.52), (0.84, 1.80, 0.50), "stone", seed, 0.014)
        block(p, (2.55, 0, 3.0), (1.70, 1.60, 4.6), "void", 7, 0.0)
        block(p, (2.55, 0, 5.52), (2.20, 2.20, 0.26), "stone_dark", 202)
        for x in (1.75, 2.55, 3.35):
            for y in (-0.85, 0.85):
                block(p, (x, y, 5.95), (0.46, 0.42, 0.62), "stone_dark", int(x * 100 + y * 10), 0.012)
        spire(p, (2.55, 0, 5.6), 2.3, 0.26)
        # claws of stone hugging the towers
        for y in (0.95, -0.95):
            p.horn([(3.35, y, 3.2), (3.75, y * 1.1, 3.7), (3.85, y * 1.15, 4.6), (3.55, y * 1.15, 5.6), (3.30, y * 1.1, 6.6)], [0.26, 0.24, 0.20, 0.12, 0.001], "stone_dark", "root", 10, 0.7, None, 7, 34)
        # arch
        steps = 7
        for i in range(steps):
            a0, a1 = math.radians(i / steps * 62), math.radians((i + 1) / steps * 62)
            am = (a0 + a1) / 2
            cx, r = -1.60, 3.18
            p.horn([(cx + math.cos(a0) * r, 0, 2.55 + math.sin(a0) * r), (cx + math.cos(am) * r, 0, 2.55 + math.sin(am) * r), (cx + math.cos(a1) * r, 0, 2.55 + math.sin(a1) * r)],
                   [0.27, 0.30, 0.27], "stone_dark", "root", 12, 1.9, (0, 1, 0), 0, 6)
        # red cloth beside the gate
        cloth = Surface(lambda u, v: (2.55 + u * 0.52, 0.965 + 0.04 * math.sin(u * 9) * v, 4.75 - 3.1 * v), bottom=lambda u: 0.84 + 0.16 * (1 - abs(u)) + 0.03 * math.sin(u * 23), out=(2.55, -1, 3))
        p.plate(cloth, "cape", "root", 44, 30, 0.012, "gold", 0.016, (1, 0, 1, 1), 0.0)
        for s in (1, -1):
            p.line(cloth, [(0.0, 0.20), (0.26 * s, 0.27), (0.50 * s, 0.24), (0.66 * s, 0.16)], [0.020, 0.026, 0.016, 0.001], "gold", "root", 0.006)
            p.line(cloth, [(0.62 * s, 0.32), (0.46 * s, 0.44), (0.16 * s, 0.50), (0.0, 0.66)], [0.001, 0.026, 0.020, 0.006], "gold", "root", 0.006)
            p.line(cloth, [(0.0, 0.34), (0.17 * s, 0.40), (0.0, 0.47)], [0.014, 0.014, 0.014], "gold", "root", 0.006)
    p.both(side)
    block(p, (0, -0.55, 2.7), (3.3, 0.10, 5.4), "void", 9, 0.0)
    for i in range(-4, 5):
        x = i * 0.35
        top = 2.55 + math.sqrt(max(3.0 ** 2 - (abs(x) + 1.60) ** 2, 0.1))
        p.tube([(x, -0.1, 0.12), (x, -0.1, top)], 0.045, "iron", "root", 8)
        p.horn([(x, -0.1, 0.40), (x, -0.1, 0.22), (x, -0.1, 0.0)], [0.045, 0.075, 0.001], "iron", "root", 8)
    for k in range(9):
        p.tube([(-1.55, -0.06, 0.60 + k * 0.45), (1.55, -0.06, 0.60 + k * 0.45)], 0.035, "iron", "root", 6)
    # horned mask over the arch
    p.gem((0, 0.32, 5.42), (0, 1, 0), (0.20, 0.30), "flame", "root", "gold")
    for s in (1, -1):
        p.horn([(0.16 * s, 0.25, 5.45), (0.75 * s, 0.25, 5.55), (1.15 * s, 0.22, 6.15), (0.95 * s, 0.2, 7.0)], [0.17, 0.19, 0.13, 0.001], "stone_dark", "root", 12, 1.0, None, 9, 40)
        p.horn([(0.10 * s, 0.28, 5.20), (0.34 * s, 0.34, 4.95), (0.18 * s, 0.34, 4.55)], [0.10, 0.09, 0.001], "gold", "root", 8)
    return p


def make_statue():
    """A stone knight on a pedestal, sword down."""
    p = Part("statue")
    for step in (body, cuirass, belt_and_skirt, legs, arms, shoulders, helmet, cape):
        step(p)
    blade_part = make_sword_balanced()
    start = len(p.verts)
    p.verts += [(0.31 + x, 0.10 + z * 0.9, 0.87 - y * 0.68) for x, y, z in blade_part.verts]
    p.colors += blade_part.colors
    p.weights += blade_part.weights
    p.faces += [[start + i for i in f] for f in blade_part.faces]
    p.uvs += blade_part.uvs
    p.mats += blade_part.mats
    p.mats = ["stone"] * len(p.mats)
    p.colors = [tuple(c * 0.95 for c in MATERIALS["stone"][0])] * len(p.verts)
    p.move((0, 0, 0.42), 1.55)
    block(p, (0, 0, 0.12), (1.60, 1.60, 0.24), "stone_dark", 71)
    block(p, (0, 0, 0.42), (1.30, 1.30, 0.40), "stone", 72)
    block(p, (0, 0, 0.62), (1.42, 1.42, 0.10), "stone_dark", 73)
    return p


def make_rubble():
    """Broken blocks, a skull and bones."""
    p = Part("rubble")
    rng = random.Random(12)
    skull(p)
    p.mats = ["void" if m == "soul" else m for m in p.mats]
    turn = Matrix.Rotation(-0.5, 3, "X") @ Matrix.Rotation(0.6, 3, "Z")
    p.verts = [tuple(turn @ (Vector(v) - Vector((0, 0, 1.64))) * 1.2 + Vector((0.46, 0.50, 0.14))) for v in p.verts]
    for i in range(13):
        d = rng.uniform(0.0, 0.85)
        a = rng.uniform(0, math.tau)
        s = rng.uniform(0.18, 0.55) * (1.15 - d * 0.6)
        start = len(p.verts)
        block(p, (0, 0, 0), (s * rng.uniform(0.8, 1.6), s, s * rng.uniform(0.6, 1.0)), rng.choice(("stone", "stone_dark")), 400 + i, 0.03)
        turn = Matrix.Rotation(rng.uniform(-0.6, 0.6), 3, "X") @ Matrix.Rotation(rng.uniform(0, 3), 3, "Z")
        at = Vector((math.cos(a) * d, math.sin(a) * d * 0.7 - 0.15, s * 0.28 + (0.30 if d < 0.35 else 0)))
        p.verts[start:] = [tuple(turn @ Vector(v) + at) for v in p.verts[start:]]
    for i in range(5):
        a = rng.uniform(0, 3)
        x, y = rng.uniform(-0.8, 0.9), rng.uniform(0.35, 0.8)
        long_bone(p, (x, y, 0.03), (x + math.cos(a) * 0.38, y + math.sin(a) * 0.20, 0.04), 0.020, "root")
    return p


def make_candles():
    p = Part("candles")
    rng = random.Random(4)
    for i in range(9):
        a, d = rng.uniform(0, math.tau), rng.uniform(0.05, 0.38)
        x, y, h, r = math.cos(a) * d, math.sin(a) * d, rng.uniform(0.10, 0.42), rng.uniform(0.030, 0.050)
        p.loft([(x, y, 0, r * 1.7, r * 1.7), (x, y, 0.02, r * 1.3, r * 1.3), (x, y, 0.05, r, r), (x, y, h, r * 0.94, r * 0.94), (x, y, h + 0.008, r * 0.7, r * 0.7)], "bone", "root", 14, 2.0, 3)
        for k in range(3):
            b = rng.uniform(0, math.tau)
            p.horn([(x + math.cos(b) * r * 0.9, y + math.sin(b) * r * 0.9, h), (x + math.cos(b) * r, y + math.sin(b) * r, h * 0.7), (x + math.cos(b) * r, y + math.sin(b) * r, h * rng.uniform(0.2, 0.6))], [0.008, 0.007, 0.010], "bone", "root", 6)
        flame(p, (x, y, h + 0.005), 0.10, 0.017, i)
    return p


def make_tree():
    """Dead tree with crooked branches."""
    p = Part("tree")
    rng = random.Random(21)

    def branch(at, direction, length, r, depth):
        pts, d, q = [tuple(at)], Vector(direction).normalized(), Vector(at)
        for _ in range(4):
            d = (d + Vector((rng.uniform(-0.45, 0.45), rng.uniform(-0.45, 0.45), rng.uniform(-0.15, 0.30)))).normalized()
            q = q + d * length / 4
            pts.append(tuple(q))
        end = r * 0.45 if depth else 0.004
        p.horn(pts, [r, r * 0.85, lerp(r, end, 0.6), end], "bark", "root", 10 if depth > 1 else 6, 1.0, None, 0, 14)
        if depth:
            for k in range(3):
                spot = Vector(pts[4 if k == 0 else rng.choice((2, 3))])
                turn = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(0.1, 0.8)))
                branch(spot, d * 0.5 + turn, length * rng.uniform(0.55, 0.75), end if k == 0 else r * 0.40, depth - 1)
    branch((0, 0, -0.1), (0.1, 0, 1), 3.0, 0.26, 4)
    for k in range(6):
        a = math.tau * k / 6
        c, s = math.cos(a), math.sin(a)
        p.horn([(c * 0.10, s * 0.10, 0.45), (c * 0.30, s * 0.30, 0.12), (c * 0.75, s * 0.75, -0.02)], [0.14, 0.11, 0.02], "bark", "root", 8)
    return p


def make_castle():
    """Far silhouette: towers with a few lit windows."""
    p = Part("castle")
    rng = random.Random(6)
    for x, y, h, r in ((0, 0, 34, 4.2), (-9, 3, 24, 3.4), (9, 2, 27, 3.2), (-17, 5, 17, 3.8), (18, 5, 19, 3.6), (-4.5, -2, 19, 2.4), (5, -2, 16, 2.6), (26, 8, 12, 3.4), (-26, 8, 13, 3.6)):
        p.loft([(x, y, -4, r * 1.25, r * 1.25), (x, y, h * 0.15, r, r), (x, y, h * 0.75, r * 0.86, r * 0.86), (x, y, h * 0.78, r * 1.18, r * 1.18), (x, y, h * 0.84, r * 1.18, r * 1.18)], "stone_dark", "root", 10, 2.0, 2)
        p.horn([(x, y, h * 0.84), (x, y, h), (x, y, h * 1.35)], [r * 1.05, r * 0.45, 0.02], "stone_dark", "root", 10, 1.0, None, 0, 6)
        for k in range(5):
            a = rng.uniform(-2.6, -0.5)
            z = rng.uniform(0.25, 0.72) * h
            q = Vector((x + math.cos(a) * r * 0.98, y + math.sin(a) * r * 0.98, z))
            p.gem(q, (math.cos(a), math.sin(a), 0), (0.22, 0.55), "flame", "root", None)
    block(p, (0, 4, 4), (62, 3, 14), "stone_dark", 9, 0.0)
    return p
