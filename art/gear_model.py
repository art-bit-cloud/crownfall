"""Swords, and the armor and amulet seen on the ground. Grip at the origin, blade toward +Y, edges along Z."""


def outline(points):
    """Straight segments between (y, z) points, so barbs stay sharp."""
    ys, zs = [q[0] for q in points], [q[1] for q in points]
    return lambda y: float(np.interp(y, ys, zs))


def blade(p, up, down, thick, border=0.16, vein=0.07, core="plate", count=90):
    """Diamond section in strips: steel edge, vein of light, dark core with a ridge."""
    high, low = outline(up), outline(down)
    y0, y1 = up[0][0], up[-1][0]
    ys = sorted(set([lerp(y0, y1, i / count) for i in range(count + 1)] + [q[0] for q in up] + [q[0] for q in down if y0 <= q[0] <= y1]))
    strips = [(0.0, 0.0), (border, 0.50), (border + 0.012, 0.36), (border + vein, 0.36), (border + vein + 0.012, 0.66), (0.44, 0.82), (0.5, 1.0)]
    strips = strips + [(1 - x, h) for x, h in reversed(strips[:-1])]
    mats = ["steel", "glow", "glow", "glow", core, core]
    mats = mats + mats[::-1]
    for side in (1, -1):
        for k, mat in enumerate(mats):
            verts, uvs, faces, shade = [], [], [], []
            for y in ys:
                top, bottom = high(y), low(y)
                taper = min(1.0, (top - bottom) / 0.07)
                for x, h in (strips[k], strips[k + 1]):
                    z = lerp(bottom, top, x)
                    verts.append(Vector((side * thick * h * taper, y, z)))
                    uvs.append((y, z))
                    shade.append(1.35 if x in (0.0, 1.0) else 1.0)
            for i in range(len(ys) - 1):
                q = (2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1)
                faces.append(q if side > 0 else q[::-1])
            p.add(verts, faces, uvs, mat, "hand_r", shade)


def flat_line(p, points, radius, mat, x, thick=0.6):
    """The same curve on both faces of the blade."""
    for side in (1, -1):
        p.horn([(side * x, y, z) for y, z in points], radius, mat, "hand_r", 6, thick, (1, 0, 0), 0, 24)


def hilt(p, guard, trim="gold", reach=0.06, long=0.15):
    p.tube([(0, y, 0) for y in np.linspace(-long + 0.02, 0.12, 34)], [0.020, 0.0225, 0.0195, 0.0225, 0.020], "leather", "hand_r", 14, 0.85, (1, 0, 0), 12)
    for y in (-long + 0.03, 0.112):
        p.tube([(0, y - 0.008, 0), (0, y, 0), (0, y + 0.008, 0)], [0.026, 0.031, 0.026], trim, "hand_r", 14)
    # pommel: a stone held by claws
    p.horn([(0, -long + 0.02, 0), (0, -long - 0.012, 0), (0, -long - 0.045, 0)], [0.020, 0.026, 0.001], "glow", "hand_r", 8)
    for k in range(4):
        a = math.tau * k / 4 + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        p.horn([(c * 0.020, -long + 0.030, s * 0.020), (c * 0.036, -long, s * 0.036), (c * 0.018, -long - 0.038, s * 0.018)], [0.010, 0.009, 0.001], trim, "hand_r", 6)
    # guard: layered claws around a stone
    p.horn([(0, 0.110, 0), (0, 0.150, 0), (0, 0.205, 0)], [0.036, 0.050, 0.030], "plate", "hand_r", 14, 0.62, (1, 0, 0))
    for s in (1, -1):
        p.horn([(0, 0.140, 0.020 * s), (0, 0.120, guard * 0.45 * s), (0, 0.140, guard * 0.85 * s), (0, 0.140 + reach + 0.06, guard * 1.05 * s)], [0.028, 0.026, 0.018, 0.001], trim, "hand_r", 10, 0.7, (1, 0, 0), 0)
        p.horn([(0, 0.170, 0.020 * s), (0, 0.185, guard * 0.45 * s), (0, 0.225 + reach, guard * 0.70 * s)], [0.022, 0.018, 0.001], "steel", "hand_r", 8, 0.6, (1, 0, 0))
        p.horn([(0, 0.125, guard * 0.40 * s), (0, 0.080, guard * 0.62 * s), (0, 0.030, guard * 0.66 * s)], [0.016, 0.013, 0.001], "steel", "hand_r", 8, 0.6, (1, 0, 0))
        p.gem((0.030 * s, 0.155, 0), (s, 0, 0), (0.021, 0.021), "glow", "hand_r", trim)


def make_sword_balanced():
    p = Part("sword_balanced")
    up = [(0.17, 0.040), (0.24, 0.052), (0.31, 0.082), (0.345, 0.050), (0.55, 0.046), (0.90, 0.054), (1.04, 0.050), (1.24, 0.0)]
    blade(p, up, [(y, -z) for y, z in up], 0.015)
    for s in (1, -1):
        flat_line(p, [(0.21, 0.0), (0.27, 0.024 * s), (0.34, 0.020 * s), (0.44, 0.0)], [0.004, 0.0045, 0.001], "gold", 0.0145)
    hilt(p, 0.155)
    return p


def make_sword_light():
    p = Part("sword_light")
    up = [(0.17, 0.030), (0.40, 0.030), (0.60, 0.040), (0.80, 0.066), (0.86, 0.100), (0.90, 0.084), (1.02, 0.122), (1.20, 0.215)]
    down = [(0.17, -0.028), (0.30, -0.032), (0.34, -0.055), (0.38, -0.030), (0.60, -0.026), (0.80, -0.004), (1.00, 0.062), (1.20, 0.213)]
    blade(p, up, down, 0.012, 0.17, 0.08)
    flat_line(p, [(0.22, 0.0), (0.34, 0.008), (0.50, 0.004), (0.66, 0.016)], [0.004, 0.0045, 0.001], "gold", 0.0115)
    hilt(p, 0.110, "gold", 0.03)
    return p


def make_sword_broad():
    p = Part("sword_broad")
    up = [(0.17, 0.060), (0.28, 0.085), (0.36, 0.150), (0.395, 0.098), (0.60, 0.092), (0.70, 0.112), (0.79, 0.178), (0.83, 0.120), (1.02, 0.128), (1.12, 0.122), (1.38, 0.010)]
    down = [(0.17, -0.055), (0.26, -0.075), (0.32, -0.125), (0.36, -0.082), (0.62, -0.078), (0.70, -0.120), (0.74, -0.082), (1.05, -0.080), (1.38, 0.008)]
    blade(p, up, down, 0.021, 0.13, 0.06)
    for s in (1, -1):
        flat_line(p, [(0.20, 0.0), (0.30, 0.045 * s), (0.42, 0.042 * s), (0.52, 0.016 * s), (0.62, 0.0)], [0.006, 0.0065, 0.001], "gold", 0.018)
        flat_line(p, [(0.62, 0.0), (0.72, 0.038 * s), (0.86, 0.030 * s), (1.00, 0.004 * s)], [0.001, 0.006, 0.001], "gold", 0.018)
    flat_line(p, [(0.34, 0.0), (0.60, 0.002), (0.90, 0.008)], [0.001, 0.0075, 0.001], "glow", 0.021)
    hilt(p, 0.190, "gold", 0.05)
    return p


def make_sword_legendary():
    p = Part("sword_legendary")
    up = [(0.17, 0.050), (0.30, 0.072), (0.40, 0.140), (0.43, 0.078), (0.58, 0.066), (0.68, 0.092), (0.77, 0.158), (0.80, 0.090), (0.94, 0.078), (1.02, 0.110), (1.05, 0.074), (1.42, 0.0)]
    blade(p, up, [(y, -z) for y, z in up], 0.020, 0.13, 0.10)
    for s in (1, -1):
        flat_line(p, [(0.22, 0.0), (0.32, 0.040 * s), (0.44, 0.030 * s), (0.54, 0.0)], [0.006, 0.0065, 0.001], "gold", 0.018)
        flat_line(p, [(0.58, 0.0), (0.70, 0.034 * s), (0.82, 0.022 * s), (0.96, 0.0)], [0.001, 0.006, 0.001], "gold", 0.018)
        p.horn([(0, 0.20, 0.030 * s), (0, 0.27, 0.130 * s), (0, 0.38, 0.205 * s), (0, 0.55, 0.200 * s)], [0.020, 0.022, 0.016, 0.001], "plate", "hand_r", 8, 0.4, (1, 0, 0))
        p.horn([(0, 0.22, 0.050 * s), (0, 0.285, 0.128 * s), (0, 0.38, 0.182 * s), (0, 0.53, 0.185 * s)], [0.006, 0.010, 0.008, 0.001], "glow", "hand_r", 6, 1.0)
    flat_line(p, [(0.30, 0.0), (0.60, 0.0), (1.10, 0.0)], [0.001, 0.0085, 0.001], "glow", 0.0205)
    hilt(p, 0.240, "gold", 0.08, 0.17)
    return p


def make_armor():
    """The breastplate and the shoulders of the hero."""
    p = Part("armor")
    cuirass(p)
    shoulders(p)
    p.move((0, 0, -1.40), 0.85)
    return p


def make_amulet():
    p = Part("amulet")
    loop = [(math.sin(a) * 0.15, 0, 0.15 + math.cos(a) * 0.17) for a in np.linspace(0, math.tau, 60)]
    p.tube(loop, [0.007, 0.007], "gold", "spine", 8, 1.0, (0, 1, 0), 30)
    for s in (1, -1):
        p.gem((0, 0.012 * s, -0.10), (0, s, 0), (0.052, 0.070), "glow", "spine")
    p.horn([(0, 0, 0.01), (0, 0, -0.10), (0, 0, -0.21)], [0.030, 0.075, 0.030], "plate", "spine", 12, 0.18, (0, 1, 0))

    def side():
        p.horn([(0.03, 0, 0.0), (0.095, 0, -0.03), (0.135, 0, -0.11), (0.120, 0, -0.20)], [0.016, 0.020, 0.014, 0.001], "gold", "spine", 8, 0.6, (0, 1, 0))
        p.horn([(0.02, 0, -0.17), (0.065, 0, -0.21), (0.065, 0, -0.29)], [0.014, 0.014, 0.001], "steel", "spine", 8, 0.6, (0, 1, 0))
        p.horn([(0.05, 0, 0.0), (0.105, 0, 0.035), (0.130, 0, 0.100)], [0.012, 0.011, 0.001], "steel", "spine", 8, 0.6, (0, 1, 0))
    p.both(side)
    p.horn([(0, 0, -0.17), (0, 0, -0.25), (0, 0, -0.36)], [0.020, 0.022, 0.001], "gold", "spine", 8, 0.6, (0, 1, 0))
    return p
