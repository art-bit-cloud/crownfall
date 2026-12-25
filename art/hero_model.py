"""The hero: a black plate knight with raised gold trims, veins of light, horns and a torn cape.
Original design. Four meshes: Base, and what Rare, Epic and Legendary armor add to it."""
import math
import random

V_ = Vector


def point(depth, sharp=1.0, base=1.0):
    """Lower border that ends in a point at the middle."""
    return lambda u: base + depth * (1 - abs(u)) ** sharp


def ridge(height, width=0.35):
    return lambda u, v: height * max(0.0, 1 - abs(u) / width) ** 1.3


def body(p):
    """Mail suit under the plates."""
    def trunk(q):
        w = smooth(1.02, 1.14, q[2])
        return {"hips": 1 - w, "spine": w}
    p.loft([(0, 0, 0.86, 0.12, 0.10), (0, 0, 0.94, 0.165, 0.125), (0, 0, 1.04, 0.145, 0.11), (0, 0, 1.14, 0.140, 0.105),
            (0, 0, 1.26, 0.175, 0.125), (0, 0, 1.38, 0.205, 0.13), (0, -0.01, 1.48, 0.15, 0.10), (0, -0.01, 1.54, 0.068, 0.07), (0, 0, 1.62, 0.062, 0.066)],
           "mail", trunk, 28, 2.3)

    def side():
        def arm(q):
            w = smooth(1.10, 1.20, q[2])
            return {"arm_r": w, "fore_r": 1 - w}

        def leg(q):
            w = smooth(0.45, 0.56, q[2])
            return {"leg_r": w, "shin_r": 1 - w}
        p.loft([(0.225, 0, 1.47, 0.07, 0.075), (0.265, 0, 1.40, 0.078, 0.08), (0.275, 0, 1.28, 0.062, 0.066), (0.288, 0, 1.15, 0.050, 0.054),
                (0.297, 0.01, 1.06, 0.054, 0.056), (0.308, 0.02, 0.90, 0.036, 0.042)], "mail", arm, 16)
        p.loft([(0.105, 0, 0.95, 0.10, 0.115), (0.118, 0, 0.80, 0.098, 0.105), (0.125, 0, 0.62, 0.076, 0.082), (0.13, 0, 0.50, 0.062, 0.068),
                (0.13, -0.012, 0.36, 0.064, 0.072), (0.13, -0.005, 0.10, 0.042, 0.05)], "mail", leg, 18)
    p.both(side)


def cuirass(p):
    def chest_relief(u, v):
        return 0.012 * math.exp(-((abs(u) - 0.42) / 0.30) ** 2 - ((v - 0.40) / 0.28) ** 2) + 0.020 * max(0.0, 1 - abs(u) / 0.10) ** 1.2
    chest = around((0, 0.005, 1.505), (0, 0.0, 1.20), [(0, 0.175), (0.25, 0.224), (0.5, 0.226), (0.8, 0.192), (1.0, 0.170), (1.3, 0.150)],
                   98, ell=(1.08, 0.76), top=lambda u: 0.16 * (1 - abs(u)) ** 1.5 - 0.02, bottom=point(0.22, 1.2, 0.92), push=chest_relief)
    p.plate(chest, "plate", "spine", 40, 22, r=0.0065)
    back = around((0, 0.0, 1.515), (0, 0.0, 1.18), [(0, 0.17), (0.3, 0.220), (0.6, 0.200), (1.0, 0.164)], 88, 180, (1.06, 0.76), push=ridge(0.022, 0.16))
    p.plate(back, "plate", "spine", 28, 14, r=0.006)

    def side():
        # two sharp plates over the breastplate, the lower one under the upper
        for i, (turn, half, high, low, lift) in enumerate(((45, 40, 0.48, 0.80, 0.012), (47, 41, 0.10, 0.52, 0.024))):
            wing = around((0, 0.005, 1.505), (0, 0.0, 1.20), [(0, 0.175 + lift), (0.25, 0.224 + lift), (0.5, 0.226 + lift), (0.8, 0.192 + lift), (1.0, 0.170 + lift)],
                          half, turn, (1.08, 0.76),
                          top=lambda u, high=high: high + 0.10 * (1 - u) * 0.5 - 0.06 * smooth(0.3, 1.0, u),
                          bottom=lambda u, low=low: low + 0.16 * smooth(0.1, -1.0, u) - 0.10 * smooth(0.0, 1.0, u) + 0.07 * max(0, 1 - abs(u - 0.15) / 0.30),
                          push=lambda u, v: 0.012 * max(0.0, 1 - abs(v - 0.62 + 0.22 * u) / 0.42))
            p.plate(wing, "plate", "spine", 26, 12, 0.010, "gold", 0.0062)
            if i:
                p.line(wing, [(-0.86, 0.60), (-0.45, 0.40), (0.05, 0.32), (0.55, 0.30), (0.90, 0.42)], [0.006, 0.0055, 0.001], "glow", "spine", 0.002)
                p.line(wing, [(-0.82, 0.82), (-0.40, 0.66), (0.08, 0.60), (0.40, 0.70), (0.32, 0.86), (0.16, 0.82)], [0.0055, 0.0055, 0.0045, 0.001], "gold", "spine")
                p.line(wing, [(-0.70, 0.28), (-0.30, 0.16), (0.20, 0.14)], [0.001, 0.005, 0.001], "gold", "spine")
            else:
                p.line(wing, [(-0.75, 0.86), (-0.20, 0.70), (0.45, 0.64)], [0.0055, 0.005, 0.001], "glow", "spine", 0.002)
        # collar bone blade pointing to the shoulder
        p.horn([(0.040, 0.166, 1.440), (0.095, 0.172, 1.478), (0.160, 0.135, 1.505), (0.205, 0.085, 1.555)], [0.012, 0.018, 0.013, 0.001], "steel", "spine", 8, 0.45, (0, 1, 0))
        # claws that hold the gem
        for z0, z1, reach in ((1.440, 1.415, 0.060), (1.385, 1.330, 0.050)):
            p.horn([(0.014, 0.198, z0), (reach, 0.212, (z0 + z1) / 2), (0.022, 0.226, z1)], [0.009, 0.012, 0.001], "gold", "spine", 8)
    p.both(side)
    for s in (1, -1):
        p.line(back, [(0.10 * s, 0.15), (0.35 * s, 0.25), (0.62 * s, 0.55), (0.50 * s, 0.85)], [0.007, 0.006, 0.002], "gold", "spine")
        p.line(chest, [(0.05 * s, 0.88), (0.16 * s, 0.80), (0.30 * s, 0.90)], [0.0045, 0.004, 0.001], "glow", "spine", 0.002)
    at, n = chest.at(0, 0.40, 0.010)
    p.gem(at, n, (0.026, 0.040), "glow", "spine")
    # belly: overlapping lames
    for i in range(4):
        z = 1.225 - i * 0.052
        lame = around((0, 0.0, z), (0, 0.0, z - 0.075), [(0, 0.150 - i * 0.002), (0.7, 0.158 - i * 0.001), (1.0, 0.168)], 84, ell=(1.05, 0.83),
                      bottom=point(0.35, 1.0, 0.85), push=ridge(0.012, 0.14))
        p.plate(lame, "plate", "spine" if i < 2 else "hips", 24, 5, r=0.0042, sides=(0, 1, 1, 1))
    # collar: two flared layers open at the front
    for k, (r0, r1, h, half) in enumerate(((0.135, 0.205, 0.150, 118), (0.112, 0.150, 0.165, 132))):
        collar = around((0, -0.015, 1.475), (0, -0.040, 1.475 + h), [(0, r0), (0.5, lerp(r0, r1, 0.35)), (1, r1)], half, 180, (1.05, 0.9),
                        bottom=lambda u: 1.0 - 0.45 * abs(u) ** 3 + 0.22 * max(0, 1 - abs(abs(u) - 0.55) / 0.2))
        p.plate(collar, "plate", "spine", 40, 7, r=0.0055, sides=(0, 1, 1, 1))


def belt_and_skirt(p):
    belt = around((0, 0, 1.055), (0, 0, 0.995), [(0, 0.163), (0.5, 0.172), (1, 0.168)], 180, ell=(1.06, 0.86))
    p.plate(belt, "plate", "hips", 48, 4, r=0.006, sides=(1, 1, 0, 0))
    for k in range(-7, 8):
        at, n = belt.at(k / 8 + 0.0625 * (1 if k < 0 else -1), 0.5, 0.004)
        if abs(k) > 1:
            p.gem(at, n, (0.010, 0.010), "gold", "hips", None)
    # buckle: a horned mask around a stone
    at, n = belt.at(0, 0.5, 0.012)
    p.gem(at + V_((0, 0.006, -0.006)), n, (0.020, 0.028), "glow", "hips")

    def side():
        p.horn([(0.018, 0.158, 1.00), (0.055, 0.168, 1.035), (0.085, 0.160, 1.085), (0.080, 0.150, 1.130)], [0.013, 0.012, 0.008, 0.001], "gold", "hips", 8)
        p.horn([(0.012, 0.160, 1.00), (0.045, 0.172, 0.985), (0.070, 0.165, 0.945), (0.050, 0.165, 0.895)], [0.012, 0.012, 0.008, 0.001], "steel", "hips", 8)
        # hip plates in three steps, each ending in a point
        for i in range(3):
            z = 1.015 - i * 0.085
            out = 0.018 * i
            plate = around((0.055 + out, 0, z), (0.085 + out * 1.6, 0, z - 0.16), [(0, 0.125), (0.5, 0.140), (1.0, 0.158), (1.4, 0.17)], 62 - i * 4, 82, (1.0, 1.12),
                           bottom=point(0.42, 1.1, 0.80), push=ridge(0.014, 0.18))
            p.plate(plate, "plate", "hips", 20, 9, r=0.0055, sides=(0, 1, 1, 1))
            if i == 2:
                p.line(plate, [(0, 0.45), (0.28, 0.62), (0.22, 0.86), (0, 1.0)], [0.005, 0.0045, 0.001], "glow", "hips", 0.002)
                p.line(plate, [(0, 0.45), (-0.28, 0.62), (-0.22, 0.86), (0, 1.0)], [0.005, 0.0045, 0.001], "glow", "hips", 0.002)
        # front plates over the thigh
        for i in range(2):
            z = 1.005 - i * 0.075
            plate = around((0.035, 0.0, z), (0.075, 0.015, z - 0.15), [(0, 0.150), (1.0, 0.172), (1.4, 0.18)], 27, 33, (1.0, 1.0),
                           bottom=point(0.45, 1.0, 0.78), push=ridge(0.012, 0.25))
            p.plate(plate, "plate", "hips", 14, 8, r=0.005, sides=(0, 1, 1, 1))
    p.both(side)

    # cloth between the legs, front and back
    for face, bone in ((1, "hips"), (-1, "hips")):
        def cloth(u, v, face=face):
            w = lerp(0.075, 0.115, v)
            return (u * w, face * (0.150 + 0.030 * v + 0.010 * math.cos(u * 5.5) * v), 1.00 - 0.60 * v)
        tab = Surface(cloth, bottom=lambda u: 0.86 + 0.16 * (1 - abs(u)), out=(0, 0, 0.7))
        p.plate(tab, "cape", bone, 16, 20, 0.006, "gold", 0.006, (0, 1, 1, 1), 0.0)
        for s in (1, -1):
            p.line(tab, [(0.05 * s, 0.30), (0.42 * s, 0.38), (0.55 * s, 0.50), (0.22 * s, 0.60), (0.0, 0.74)], [0.005, 0.0055, 0.003], "gold", bone)
            p.line(tab, [(0.0, 0.42), (0.26 * s, 0.50), (0.0, 0.60)], [0.004, 0.004, 0.004], "gold", bone)
            p.line(tab, [(0.60 * s, 0.32), (0.30 * s, 0.22), (0.0, 0.12)], [0.001, 0.005, 0.005], "gold", bone)
        tip, _ = tab.at(0, 0.99, 0.004)
        p.horn([tip + V_((0, 0, 0.055)), tip, tip - V_((0, 0, 0.075))], [0.004, 0.022, 0.001], "gold", bone, 8, 0.4, (0, 1, 0))


def legs(p):
    def side():
        thigh = around((0.115, 0.0, 0.88), (0.127, 0.006, 0.575), [(0, 0.122), (0.4, 0.118), (0.8, 0.098), (1.0, 0.100)], 105, 12, (0.97, 1.0),
                       bottom=point(0.06, 1.0, 0.96), push=ridge(0.016, 0.14))
        p.plate(thigh, "plate", "leg_r", 26, 14, r=0.005)
        p.line(thigh, [(0.10, 0.92), (0.34, 0.74), (0.26, 0.50), (0.44, 0.30)], [0.005, 0.005, 0.001], "gold", "leg_r")
        p.line(thigh, [(-0.10, 0.92), (-0.34, 0.74), (-0.26, 0.50), (-0.44, 0.30)], [0.005, 0.005, 0.001], "gold", "leg_r")
        p.line(thigh, [(0.0, 0.94), (0.0, 0.70), (0.0, 0.45)], [0.005, 0.0045, 0.001], "glow", "leg_r", 0.002)
        # knee: three layers and a blade
        for i, (z0, z1, r) in enumerate(((0.600, 0.480, 0.092), (0.530, 0.400, 0.096))):
            cop = around((0.13, 0.004, z0), (0.13, 0.006, z1), [(0, r * 0.82), (0.5, r * 1.10), (1, r * 0.92)], 88 - 14 * i, 0, (1.0, 1.05),
                         top=lambda u: 0.25 * abs(u), bottom=point(0.30, 1.0, 0.78), push=ridge(0.022, 0.30))
            p.plate(cop, "plate", "shin_r", 22, 9, r=0.005)
        p.horn([(0.13, 0.108, 0.50), (0.132, 0.150, 0.565), (0.136, 0.158, 0.655), (0.138, 0.132, 0.735)], [0.026, 0.024, 0.014, 0.001], "gold", "shin_r", 8, 0.45, (1, 0, 0), 5)
        p.horn([(0.20, 0.0, 0.515), (0.245, -0.012, 0.545), (0.270, -0.040, 0.610), (0.262, -0.075, 0.675)], [0.022, 0.020, 0.012, 0.001], "steel", "shin_r", 8, 0.5, (0, 1, 0))
        greave = around((0.13, 0.0, 0.455), (0.13, 0.0, 0.105), [(0, 0.080), (0.25, 0.088), (0.7, 0.066), (1.0, 0.076), (1.2, 0.09)], 178, 0, (1.0, 1.08),
                        top=lambda u: 0.16 * abs(u) ** 0.8, push=ridge(0.020, 0.10))
        p.plate(greave, "plate", "shin_r", 34, 16, r=0.0055, sides=(1, 1, 0, 0))
        for s in (1, -1):
            p.line(greave, [(0.03 * s, 0.20), (0.17 * s, 0.26), (0.24 * s, 0.44), (0.10 * s, 0.62), (0.14 * s, 0.84)], [0.0055, 0.005, 0.001], "gold", "shin_r")
            p.line(greave, [(0.42 * s, 0.24), (0.34 * s, 0.46), (0.40 * s, 0.72)], [0.001, 0.005, 0.001], "glow", "shin_r", 0.002)
        # foot: overlapping lames ending in a claw
        for i in range(5):
            y = 0.005 + i * 0.040
            h = 0.105 - i * 0.012
            lame = Surface(lambda u, v, y=y, h=h, i=i: (0.13 + math.sin(math.radians(u * 92)) * (0.056 - 0.002 * i),
                                                       y + v * 0.066 + 0.016 * (1 - abs(u)), 0.012 + math.cos(math.radians(u * 92)) * (h - 0.016 * v)),
                           out=(0.13, y, 0.0), push=ridge(0.008, 0.2))
            p.plate(lame, "plate", "foot_r", 16, 3, 0.006, "steel" if i % 2 else "gold", 0.0038, (0, 1, 0, 0))
        p.horn([(0.13, 0.17, 0.040), (0.13, 0.235, 0.040), (0.13, 0.285, 0.028), (0.13, 0.330, 0.040)], [0.050, 0.040, 0.020, 0.001], "steel", "foot_r", 10, 0.65, (0, 0, 1))
        p.loft([(0.13, -0.025, 0.115, 0.050, 0.055), (0.13, -0.030, 0.06, 0.052, 0.062), (0.13, -0.028, 0.0, 0.052, 0.066)], "plate", "foot_r", 16)
        p.loft([(0.13, 0.08, 0.030, 0.052, 0.13), (0.13, 0.08, 0.0, 0.054, 0.135)], "steel", "foot_r", 20)
        p.horn([(0.13, -0.075, 0.075), (0.13, -0.120, 0.10), (0.13, -0.150, 0.165)], [0.020, 0.014, 0.001], "gold", "foot_r", 8, 0.5, (1, 0, 0))
    p.both(side)


def arms(p):
    def side():
        for i in range(2):
            z = 1.335 - i * 0.075
            lame = around((0.272 + 0.008 * i, 0, z), (0.284 + 0.008 * i, 0, z - 0.10), [(0, 0.082), (1, 0.090)], 120, 90, (1, 1.04), bottom=point(0.25, 1.0, 0.85))
            p.plate(lame, "plate", "arm_r", 20, 5, r=0.0042, sides=(0, 1, 1, 1))
        elbow = around((0.285, -0.004, 1.215), (0.298, -0.004, 1.085), [(0, 0.062), (0.5, 0.084), (1, 0.066)], 110, 130, (1, 1.05),
                       top=lambda u: 0.2 * abs(u), bottom=point(0.12, 1, 0.88), push=ridge(0.016, 0.25))
        p.plate(elbow, "plate", "fore_r", 20, 8, r=0.0048)
        p.horn([(0.345, -0.055, 1.15), (0.385, -0.095, 1.165), (0.410, -0.135, 1.205), (0.405, -0.165, 1.265)], [0.024, 0.020, 0.012, 0.001], "gold", "fore_r", 8, 0.55, (0.6, 0.6, 0), 5)
        cuff = around((0.297, 0.008, 1.125), (0.309, 0.02, 0.905), [(0, 0.100), (0.18, 0.082), (0.6, 0.064), (1.0, 0.056)], 180, 90, (1, 1.05),
                      top=lambda u: -0.16 * max(0, 1 - abs(u) / 0.45), push=ridge(0.014, 0.10))
        p.plate(cuff, "plate", "fore_r", 32, 12, r=0.0055, sides=(1, 1, 0, 0))
        for s in (1, -1):
            p.line(cuff, [(0.02 * s, 0.10), (0.20 * s, 0.22), (0.22 * s, 0.46), (0.06 * s, 0.62), (0.12 * s, 0.86)], [0.005, 0.005, 0.001], "gold", "fore_r")
        p.line(cuff, [(0.0, 0.10), (0.0, 0.50), (0.0, 0.92)], [0.001, 0.0065, 0.001], "glow", "fore_r", 0.003)
        # fins on the outside of the forearm
        for i, (z, out, up) in enumerate(((1.085, 0.105, 0.115), (1.02, 0.090, 0.090), (0.96, 0.070, 0.070))):
            p.horn([(0.355 - i * 0.004, 0.005, z), (0.355 + out * 0.55, -0.012, z + up * 0.30), (0.355 + out * 0.85, -0.035, z + up * 1.1)], [0.022, 0.016, 0.001], "steel", "fore_r", 8, 0.35, (0, 1, 0))
        # fist around the grip, which runs along Y
        back = around((0.305, 0.015, 0.925), (0.318, 0.015, 0.835), [(0, 0.050), (0.5, 0.056), (1, 0.050)], 75, 90, (1, 1.15), bottom=point(0.2, 1, 0.9), push=ridge(0.008, 0.3))
        p.plate(back, "plate", "hand_r", 14, 6, 0.008, "gold", 0.004)
        p.loft([(0.312, 0.018, 0.925, 0.032, 0.046), (0.322, 0.018, 0.88, 0.030, 0.050), (0.330, 0.018, 0.845, 0.022, 0.046)], "mail", "hand_r", 14)
        for k in range(4):
            y = -0.026 + k * 0.0285
            for a0, a1, r in ((5, -75, 0.0155), (-65, -140, 0.0145), (-130, -215, 0.013)):
                arc = [(0.310 + math.cos(math.radians(lerp(a0, a1, t / 5))) * 0.038, y, 0.868 + math.sin(math.radians(lerp(a0, a1, t / 5))) * 0.040) for t in range(6)]
                p.tube(arc, [r * 0.9, r, r * 0.86], "plate" if a0 != -65 else "steel", "hand_r", 8)
        p.horn([(0.300, 0.062, 0.905), (0.275, 0.072, 0.895), (0.262, 0.066, 0.862), (0.272, 0.052, 0.838)], [0.016, 0.0165, 0.014, 0.008], "plate", "hand_r", 8)
        for k in range(4):
            p.horn([(0.352, -0.026 + k * 0.0285, 0.862), (0.372, -0.026 + k * 0.0285, 0.866), (0.386, -0.026 + k * 0.0285, 0.880)], [0.0095, 0.007, 0.0005], "gold", "hand_r", 6)
    p.both(side)


def shoulders(p):
    def side():
        # lames under the main plate
        for i in range(3):
            size = (0.206 - 0.012 * i, 0.198 - 0.012 * i, 0.175)
            lame = dome((0.245 + 0.006 * i, -0.004, 1.435 - 0.050 * i), size, 66, (42, 100), bottom=point(0.16, 1.0, 0.92), push=ridge(0.012, 0.2))
            p.plate(lame, "plate", "arm_r", 24, 8, r=0.0050, sides=(0, 1, 1, 1))
        main = dome((0.232, -0.004, 1.448), (0.222, 0.212, 0.180), 76, (-46, 76), top=lambda u: 0.10 * abs(u), bottom=point(0.20, 1.1, 0.90),
                    push=lambda u, v: 0.020 * max(0, 1 - abs(u) / 0.16) ** 1.2 + 0.012 * math.exp(-((v - 0.62) / 0.10) ** 2))
        p.plate(main, "plate", "arm_r", 34, 20, 0.012, "gold", 0.0075)
        for s in (1, -1):
            p.line(main, [(0.10 * s, 0.98), (0.30 * s, 0.80), (0.58 * s, 0.70), (0.72 * s, 0.48), (0.55 * s, 0.32), (0.38 * s, 0.42), (0.46 * s, 0.53)], [0.0065, 0.006, 0.0045, 0.0015], "gold", "arm_r")
            p.line(main, [(0.12 * s, 0.70), (0.26 * s, 0.52), (0.24 * s, 0.30), (0.40 * s, 0.14)], [0.0065, 0.006, 0.001], "glow", "arm_r", 0.002)
        at, n = main.at(0, 0.74, 0.006)
        p.gem(at, n, (0.020, 0.028), "glow", "arm_r")
        # curved claws rising from the shoulder
        p.horn([(0.310, 0.0, 1.595), (0.400, -0.008, 1.665), (0.452, -0.018, 1.785), (0.430, -0.022, 1.930)], [0.042, 0.038, 0.024, 0.001], "gold", "arm_r", 10, 0.7, (0, 1, 0), 7, 34)
        for y in (0.085, -0.095):
            p.horn([(0.345, y, 1.560), (0.425, y * 1.2, 1.605), (0.475, y * 1.35, 1.690), (0.470, y * 1.4, 1.790)], [0.030, 0.027, 0.016, 0.001], "steel", "arm_r", 8, 0.55, (0, 1, 0))
    p.both(side)


def helmet(p):
    head = "head"
    p.loft([(0, 0.0, 1.53, 0.058, 0.066), (0, 0.004, 1.60, 0.080, 0.096), (0, 0, 1.70, 0.090, 0.112), (0, 0, 1.80, 0.060, 0.075), (0, 0, 1.83, 0.02, 0.02)], "void", head, 20)
    shape = [(0.0, 0.020), (0.10, 0.066), (0.28, 0.103), (0.50, 0.118), (0.75, 0.114), (1.0, 0.104), (1.3, 0.112)]
    top, low = (0, -0.006, 1.872), (0, -0.006, 1.545)
    skull = around(top, low, shape, 112, 180, (0.95, 1.16), bottom=lambda u: 1.12 - 0.16 * abs(u) ** 2, push=ridge(0.012, 0.10))
    p.plate(skull, "plate", head, 32, 20, 0.008, "gold", 0.0048, (0, 1, 1, 1))
    # brow: comes down to the nose in a point and leaves a slit under it
    brow = around(top, low, [(k, r + 0.006) for k, r in shape], 78, 0, (0.95, 1.16), bottom=lambda u: 0.545 + 0.20 * max(0, 1 - abs(u) / 0.30) ** 1.3 - 0.075 * smooth(0.45, 1.0, abs(u)),
                  push=lambda u, v: 0.020 * max(0, 1 - abs(u) / 0.12) ** 1.2 + 0.016 * math.exp(-((v - 0.50) / 0.055) ** 2))
    p.plate(brow, "plate", head, 40, 20, 0.010, "gold", 0.0062, (0, 1, 1, 1))
    # face: two cheek blades meeting in a keel
    mask = around((0, -0.006, 1.700), (0, 0.004, 1.500), [(0, 0.112), (0.4, 0.112), (0.8, 0.094), (1.1, 0.078)], 76, 0, (0.95, 1.18),
                  top=lambda u: 0.36 - 0.28 * smooth(0.12, 0.95, abs(u)), bottom=lambda u: 1.12 - 0.42 * abs(u) ** 1.2, push=ridge(0.036, 0.42))
    p.plate(mask, "plate", head, 36, 14, 0.009, "steel", 0.0045)

    def side():
        for i in range(3):
            p.line(mask, [(0.10, 0.36 + i * 0.17), (0.24, 0.42 + i * 0.16), (0.36, 0.40 + i * 0.14)], [0.001, 0.0042, 0.001], "void", head, 0.0015)
        p.line(mask, [(0.50, 0.95), (0.62, 0.60), (0.80, 0.30), (0.96, 0.12)], [0.001, 0.005, 0.005, 0.001], "gold", head)
        p.line(brow, [(0.10, 0.90), (0.30, 0.74), (0.55, 0.74), (0.80, 0.86)], [0.0045, 0.005, 0.0015], "gold", head)
        p.line(brow, [(0.12, 0.62), (0.34, 0.46), (0.62, 0.52)], [0.005, 0.005, 0.001], "glow", head, 0.002)
        # eyes: slanted blades of light in the slit
        p.horn([(0.014, 0.117, 1.655), (0.040, 0.114, 1.664), (0.074, 0.088, 1.682)], [0.003, 0.0085, 0.001], "glow", head, 8, 0.6, (0, 1, 0))
        # ear blades
        p.horn([(0.108, -0.004, 1.665), (0.140, -0.030, 1.700), (0.160, -0.075, 1.765), (0.150, -0.125, 1.835)], [0.026, 0.028, 0.017, 0.001], "steel", head, 8, 0.32, (1, 0.3, 0))
        p.horn([(0.095, 0.030, 1.765), (0.150, 0.030, 1.795), (0.196, 0.018, 1.865), (0.190, 0.004, 1.955), (0.150, 0.0, 2.030)], [0.027, 0.027, 0.021, 0.012, 0.001], "gold", head, 12, 1.0, None, 11, 48)
        p.horn([(0.080, 0.075, 1.560), (0.098, 0.082, 1.535), (0.098, 0.092, 1.490)], [0.012, 0.012, 0.001], "gold", head, 8, 0.6, (1, 0, 0))
    p.both(side)
    # crest
    p.horn([(0, 0.142, 1.745), (0, 0.110, 1.850), (0, 0.020, 1.935), (0, -0.090, 1.945), (0, -0.185, 1.900)], [0.008, 0.028, 0.036, 0.026, 0.001], "steel", head, 8, 0.22, (1, 0, 0))
    p.horn([(0, 0.148, 1.755), (0, 0.120, 1.868), (0, 0.030, 1.968), (0, -0.090, 1.978), (0, -0.205, 1.920)], [0.003, 0.009, 0.010, 0.008, 0.001], "gold", head, 8, 0.8)


CAPE_COLUMNS, CAPE_ROWS = 5, 7


def cape_half(v):
    return 0.205 + 0.30 * max(v, 0.0) ** 0.9


def cape_bones():
    """{name: place} of the grid of bones that the game moves as cloth."""
    places = {}
    for c in range(CAPE_COLUMNS):
        for r in range(CAPE_ROWS):
            u, v = c / (CAPE_COLUMNS - 1) * 2 - 1, r / (CAPE_ROWS - 1)
            places["cape_%d_%d" % (c, r)] = V_((u * cape_half(v), -0.155 - 0.17 * v - 0.055 * (1 - u * u), 1.500 - 1.32 * v))
    return places


def cape_weight(q):
    v = min(max((1.500 - q[2]) / 1.32, 0.0), 1.0)
    u = min(max(q[0] / cape_half(v), -1.0), 1.0)
    column = (u + 1) / 2 * (CAPE_COLUMNS - 1)
    row = min(max(v * (CAPE_ROWS - 1) - 0.5, 0.0), CAPE_ROWS - 2.001)
    out = {}
    for c, a in ((int(column), 1 - column % 1), (int(column) + 1, column % 1)):
        for r, b in ((int(row), 1 - row % 1), (int(row) + 1, row % 1)):
            if a * b > 0.001:
                out["cape_%d_%d" % (c, min(r, CAPE_ROWS - 2))] = out.get("cape_%d_%d" % (c, min(r, CAPE_ROWS - 2)), 0) + a * b
    return out


def cape(p):
    rng = random.Random(8)
    tears = [rng.uniform(-0.09, 0.05) for _ in range(40)]

    def hem(u):
        x = (u + 1) / 2 * 14
        i, t = int(x), x - int(x)
        return 0.93 + 0.085 * abs(2 * t - 1) + tears[i] * (1 if i % 2 else 0.4) * (1 - abs(2 * t - 1))

    def f(u, v):
        # only the lower part is torn, so the folds and the emblem stay straight
        v = v + (hem(min(max(u, -1.0), 1.0)) - 1.0) * smooth(0.62, 1.0, v)
        half = cape_half(v)
        calm = 0.25 + 0.75 * smooth(0.45, 0.75, abs(u)) if v < 0.75 else lerp(0.25 + 0.75 * smooth(0.45, 0.75, abs(u)), 1.0, (v - 0.75) / 0.25)
        fold = (0.030 * math.sin(u * 13.0 + 0.6) * (0.15 + v) + 0.012 * math.sin(u * 27 + 1.5) * v) * calm
        return (u * half, -0.155 - 0.17 * v - 0.055 * (1 - u * u) + fold, 1.500 - 1.32 * v + 0.06 * abs(u) * v)

    weight = cape_weight
    sheet = Surface(f, out=(0, 0, 0.9))
    p.plate(sheet, "cape", weight, 112, 30, 0.006, "gold", 0.005, (0, 0, 1, 1), 0.0)
    # emblem on the back: a horned blade
    for s in (1, -1):
        p.line(sheet, [(0.0, 0.18), (0.16 * s, 0.30), (0.34 * s, 0.27), (0.46 * s, 0.17)], [0.010, 0.012, 0.009, 0.001], "gold", weight, 0.002)
        p.line(sheet, [(0.46 * s, 0.30), (0.36 * s, 0.44), (0.12 * s, 0.50), (0.0, 0.64)], [0.001, 0.012, 0.010, 0.004], "gold", weight, 0.002)
        p.line(sheet, [(0.0, 0.36), (0.11 * s, 0.42), (0.0, 0.50)], [0.007, 0.007, 0.007], "gold", weight, 0.002)
        p.line(sheet, [(0.30 * s, 0.52), (0.20 * s, 0.64), (0.0, 0.80)], [0.001, 0.010, 0.002], "gold", weight, 0.002)
        p.gem(V_((0.165 * s, -0.150, 1.515)), (0.3 * s, -1, 0.3), (0.024, 0.024), "gold", "spine", "steel")
    p.tube([(x, -0.170 - 0.050 * (1 - (x / 0.2) ** 2), 1.500) for x in np.linspace(-0.20, 0.20, 20)], 0.013, "gold", "spine", 8)


def make_base():
    p = Part("Base")
    for step in (body, cuirass, belt_and_skirt, legs, arms, shoulders, helmet, cape):
        step(p)
    return p


def make_rare():
    """A second, wider shoulder with a row of claws, and bigger cuffs."""
    p = Part("Rare")

    def side():
        wing = dome((0.258, -0.004, 1.470), (0.255, 0.245, 0.200), 72, (8, 88), top=lambda u: 0.16 * abs(u), bottom=lambda u: 0.90 + 0.26 * (1 - abs(u)) + 0.10 * max(0, 1 - abs(abs(u) - 0.62) / 0.16),
                    push=ridge(0.022, 0.16))
        p.plate(wing, "plate", "arm_r", 40, 14, 0.012, "gold", 0.008)
        for s in (1, -1):
            p.line(wing, [(0.08 * s, 0.95), (0.30 * s, 0.70), (0.62 * s, 0.78), (0.82 * s, 0.50)], [0.007, 0.0065, 0.001], "gold", "arm_r")
            p.line(wing, [(0.10 * s, 0.62), (0.34 * s, 0.42), (0.66 * s, 0.44)], [0.0075, 0.007, 0.001], "glow", "arm_r", 0.002)
        for y, z, k in ((0.0, 1.520, 1.0), (0.105, 1.500, 0.85), (-0.110, 1.500, 0.85)):
            p.horn([(0.480, y, z), (0.550, y * 1.15, z + 0.035 * k), (0.605, y * 1.3, z + 0.125 * k), (0.610, y * 1.35, z + 0.245 * k)], [0.028 * k, 0.026 * k, 0.015 * k, 0.001], "steel", "arm_r", 8, 0.55, (0, 1, 0))
        p.horn([(0.365, -0.004, 1.095), (0.425, -0.020, 1.130), (0.470, -0.050, 1.215), (0.462, -0.085, 1.320)], [0.030, 0.027, 0.017, 0.001], "gold", "fore_r", 8, 0.45, (0, 1, 0), 6)
    p.both(side)
    return p


def make_epic():
    """Tall horns, black blades with edges of light on the shoulders and knees."""
    p = Part("Epic")

    def blade(points, radii, bone, face):
        p.horn(points, radii, "plate", bone, 8, 0.30, face, 0, 30)
        edge = [V_(q) + V_((0.012, 0, 0.018)) for q in points]
        p.horn(edge, [r * 0.42 for r in radii], "glow", bone, 6, 0.5, face, 0, 30)

    def side():
        p.horn([(0.085, 0.000, 1.800), (0.190, -0.015, 1.815), (0.300, -0.030, 1.905), (0.345, -0.030, 2.060), (0.300, 0.000, 2.215), (0.215, 0.035, 2.310)],
               [0.040, 0.042, 0.036, 0.027, 0.015, 0.001], "gold", "head", 14, 1.0, None, 17, 80)
        for y, tip in ((0.0, (0.600, -0.02, 2.080)), (-0.115, (0.665, -0.200, 1.930)), (0.110, (0.640, 0.180, 1.900))):
            blade([(0.330, y, 1.555), (0.455, y * 1.2, 1.625), (0.560, y * 1.4, 1.745), tip], [0.050, 0.056, 0.040, 0.001], "arm_r", (0, 1, 0))
        blade([(0.195, 0.0, 0.500), (0.265, -0.025, 0.565), (0.300, -0.060, 0.690), (0.275, -0.100, 0.830)], [0.030, 0.034, 0.022, 0.001], "shin_r", (0, 1, 0))
    p.both(side)
    return p


def make_legendary():
    """Six blades of light behind the back and a crown."""
    p = Part("Legendary")

    def side():
        for reach, bend, high in ((0.62, 1.78, 2.42), (0.86, 1.62, 2.02), (0.84, 1.42, 1.56)):
            path = [(0.07, -0.215, 1.41), (reach * 0.42, -0.330, lerp(1.41, bend, 0.75)), (reach * 0.80, -0.385, bend + (high - bend) * 0.35), (reach, -0.350, high)]
            p.horn(path, [0.030, 0.062, 0.056, 0.001], "plate", "spine", 8, 0.22, (0, 1, 0), 0, 34)
            p.horn([V_(q) + V_((-0.006, 0.0, 0.052 * k)) for q, k in zip(path, (0.6, 1, 0.9, 0))], [0.010, 0.017, 0.015, 0.001], "glow", "spine", 6, 0.6, (0, 1, 0), 0, 34)
            p.horn([V_(q) + V_((0, 0.012, 0)) for q in path], [0.004, 0.009, 0.007, 0.001], "gold", "spine", 6, 0.8, (0, 1, 0), 0, 34)
    p.both(side)
    for i in range(-3, 4):
        a = math.radians(i * 27)
        x, y = math.sin(a) * 0.112, math.cos(a) * 0.136 - 0.006
        h = 0.135 - 0.022 * abs(i)
        p.horn([(x, y, 1.750), (x * 1.18, y * 1.15, 1.790 + h * 0.3), (x * 1.22, y * 1.12, 1.790 + h)], [0.013, 0.014, 0.001], "gold", "head", 8, 0.5, (x, y, 0))
    return p
