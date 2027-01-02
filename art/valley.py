"""The enemies of the valley that came from Meshy with our own skeleton: Inquisidor, Penitente, Cepo and Besteira (docs/INIMIGOS.md).
Joints were read with every body at 2 m, right side; SIZE turns them into the size in the game. The clips come from the library, as the ones
of the Zumbi. blender -b --factory-startup --python art/make_models.py -- inquisitor penitent stump crossbow"""
import bpy
import numpy as np
from mathutils import Matrix, Vector

import library
import motion
import pack
import whole

SIZE = {"inquisitor": 2.60, "penitent": 1.9, "stump": 2.30, "crossbow": 1.92}
# who is not in the middle of his own box: metres to the right and ahead, at 2 m
MOVED = {"stump": (0.11, 0.0), "penitent": (0.0, 0.10)}
BRIGHT = {"inquisitor": 1.5, "penitent": 1.1, "stump": 1.7, "crossbow": 2.0}
FACES = {"inquisitor": 30000, "penitent": 20000, "stump": 22000, "crossbow": 20000}

JOINTS = {
    "inquisitor": {
        "shoulder": (0.20, -0.01, 1.42), "elbow": (0.306, -0.02, 1.20), "wrist": (0.425, 0.07, 1.01), "hand": (0.455, 0.09, 0.93), "reach": (0, 0, 0.82),
        "neck": (0.11, 0.02, 1.60), "horns": (0, 0, 9), "nape": (0, -0.06, 0), "spine": (0, 0, 1.17), "hip": (0.09, 0.0, 1.02), "knee": (0.14, 0.0, 0.56), "ankle": (0.20, 0.0, 0.11),
        "skirt": (0.085, 0.22, 0.02),
        "gap": ((0.80, 0.30, 0.03), (0.90, 0.30, 0.03), (1.0, 0.28, 0.04), (1.1, 0.245, 0.04), (1.2, 0.19, 0.035), (1.3, 0.167, 0.03), (1.4, 0.15, 0.03), (1.5, 0.16, 0.05), (1.9, 0.20, 0.05)),
        "stiff": (-0.30, 0.30, -9, -0.085, 1.10, 2.2)},
    "penitent": {
        "shoulder": (0.22, 0.20, 1.49), "elbow": (0.355, -0.03, 1.215), "wrist": (0.42, 0.02, 0.95), "hand": (0.425, 0.035, 0.82), "reach": (0, 0, 0.56),
        "neck": (0.14, 0.28, 1.52), "horns": (0, 0, 9), "nape": (0, 0.285, 0), "beard": (0.14, 0.29, 1.18), "spine": (0, -0.14, 1.14), "hip": (0.11, -0.13, 1.03),
        "knee": (0.22, -0.105, 0.57), "ankle": (0.24, -0.39, 0.13), "skirt": (0.095, 0.16, 0.04),
        "left": {"knee": (0.14, 0.06, 0.61), "ankle": (0.22, -0.10, 0.13)},
        "arm_back": ((0.5, -0.12), (1.2, -0.11), (1.35, -0.05), (1.5, 0.05), (1.8, 0.05)),
        "gap": ((0.6, 0.30, 0.02), (0.8, 0.30, 0.03), (1.0, 0.29, 0.04), (1.1, 0.27, 0.04), (1.2, 0.24, 0.04), (1.3, 0.235, 0.04), (1.4, 0.20, 0.04), (1.5, 0.17, 0.05), (1.8, 0.17, 0.05)),
        "stiff": ((-0.40, 0.40, -9, -0.34, 1.02, 2.2), (-0.40, 0.40, -9, -0.10, 1.16, 2.2), (-0.37, -0.235, -9, -0.12, 1.05, 1.5))},
    "stump": {
        "shoulder": (0.34, -0.045, 1.55), "elbow": (0.42, -0.03, 1.22), "wrist": (0.47, 0.05, 0.98), "hand": (0.47, 0.09, 0.75), "reach": (0, 0, 0.28),
        "neck": (0.15, 0.08, 1.68), "nape": (0, 0.0, 0), "beard": (0.09, 0.17, 1.58), "spine": (0, -0.04, 1.22), "hip": (0.12, -0.05, 1.0), "knee": (0.17, -0.03, 0.58), "ankle": (0.235, -0.075, 0.14),
        "skirt": (0.115, 0.12, 0.58),
        "gap": ((0.3, 0.30, 0.02), (0.5, 0.31, 0.02), (0.7, 0.265, 0.02), (0.8, 0.265, 0.02), (0.9, 0.29, 0.025), (1.0, 0.305, 0.03), (1.1, 0.28, 0.025), (1.2, 0.28, 0.03), (1.3, 0.27, 0.035), (1.4, 0.237, 0.03), (1.5, 0.21, 0.05), (1.9, 0.21, 0.05)),
        "left": {"shoulder": (0.23, -0.09, 1.53), "elbow": (0.28, -0.06, 1.26), "wrist": (0.34, 0.03, 0.94), "hand": (0.34, 0.04, 0.85), "reach": (0, 0, 0.74),
                 "gap": ((0.7, 0.27, 0.02), (0.9, 0.265, 0.02), (1.0, 0.26, 0.025), (1.1, 0.235, 0.02), (1.2, 0.20, 0.025), (1.3, 0.18, 0.03), (1.4, 0.17, 0.03), (1.5, 0.165, 0.05), (1.9, 0.165, 0.05))}},
    "crossbow": {
        "shoulder": (0.20, -0.01, 1.58), "elbow": (0.31, -0.03, 1.32), "wrist": (0.475, 0.06, 1.06), "hand": (0.52, 0.085, 0.98), "reach": (0, 0, 0.86),
        "neck": (0.145, 0.02, 1.71), "beard": (0.05, 0.14, 1.57), "spine": (0, 0, 1.22), "hip": (0.10, -0.01, 1.02), "knee": (0.165, -0.02, 0.58), "ankle": (0.215, -0.05, 0.12),
        "skirt": (0.105, 0.12, 0.60),
        "gap": ((0.88, 0.38, 0.03), (1.0, 0.36, 0.04), (1.1, 0.32, 0.05), (1.2, 0.285, 0.04), (1.3, 0.20, 0.025), (1.4, 0.18, 0.025), (1.5, 0.165, 0.04), (1.9, 0.165, 0.05))},
}
STANDS = {
    "inquisitor": {"fingers": (10, 8), "arm_down": (0.24, 0.0, -1), "fore_down": (0.14, 0.12, -1), "toes": 6},
    "penitent": {"fingers": (12, 10), "arm_down": (0.24, 0.0, -1), "fore_down": (0.14, 0.10, -1), "toes": 10, "lift": 26.0, "parted": 1.28 * 0.95},
    "stump": {"fingers": (4, 3), "arm_down": (0.24, 0.0, -1), "fore_down": (0.10, 0.10, -1), "toes": 8, "parted": 1.30 * 1.15},
    "crossbow": {"fingers": (34, 30), "arm_down": (0.24, 0.0, -1), "fore_down": (0.14, 0.06, -1), "toes": 8},
}

# (hips, trunk: hips 3 and chest 3, look, feet: x, y, turn, knee out), three ways of standing for each one
WAYS = {
    "inquisitor": [
        ((0.0, 0.0, 0.02), (0, 0, -6, 1, 0, -4), (2, 0, 6), {"r": (0.19, -0.06, -12, 6), "l": (-0.19, 0.08, 10, 6)}),
        ((0.01, 0.0, 0.02), (0, -1, 6, -2, -2, 8), (4, -6, -4), {"r": (0.19, 0.08, -10, 6), "l": (-0.19, -0.06, 14, 6)}),
        ((0.0, 0.0, 0.03), (-1, 0, 0, 2, 0, 2), (-2, 4, 0), {"r": (0.20, 0.0, -14, 8), "l": (-0.20, 0.02, 14, 8)})],
    "penitent": [
        ((0.0, 0.0, 0.07), (-5, 3, -8, -26, 4, -10), (-4, 10, 8), {"r": (0.20, -0.10, -14, 8), "l": (-0.19, 0.12, 10, 8)}),
        ((0.02, 0.0, 0.06), (-4, -4, 8, -22, -7, 10), (-2, -14, -6), {"r": (0.20, 0.10, -10, 8), "l": (-0.20, -0.10, 16, 8)}),
        ((-0.01, 0.0, 0.10), (-7, 0, 0, -32, 0, 2), (-8, 4, 0), {"r": (0.21, -0.02, -16, 10), "l": (-0.21, 0.0, 18, 10)})],
    "stump": [
        ((0.03, 0.0, 0.04), (-3, 4, 6, -8, 8, 8), (4, -8, -8), {"r": (0.24, -0.04, -14, 8), "l": (-0.22, 0.12, 10, 8)}),
        ((0.03, 0.0, 0.05), (-4, 5, -4, -12, 10, -4), (8, -12, 4), {"r": (0.24, 0.10, -10, 8), "l": (-0.23, -0.08, 16, 8)}),
        ((0.02, 0.0, 0.06), (-4, 3, 0, -14, 6, 2), (10, -6, 0), {"r": (0.25, 0.0, -16, 10), "l": (-0.24, 0.02, 18, 10)})],
}


def crossbow(gear, at):
    """Heavy crossbow of dark wood and iron, pointing ahead, with the right fist (at) behind the trigger. All of it turns with grip_r."""
    x, y, z = at
    up = z + 0.035
    bone = "grip_r"
    gear.tube([(x, y - 0.27, up - 0.035), (x, y - 0.16, up - 0.015), (x, y - 0.02, up), (x, y + 0.20, up + 0.005), (x, y + 0.46, up + 0.005)], [0.030, 0.026, 0.020, 0.025, 0.021], "sack", bone, 10)
    # the rail, the nut with its plate and the long trigger under the stock
    gear.tube([(x, y + 0.04, up + 0.028), (x, y + 0.47, up + 0.030)], [0.008, 0.008], "iron", bone, 6)
    gear.loft([(x, y + 0.02, up + 0.005, 0.030, 0.045), (x, y + 0.02, up + 0.045, 0.026, 0.036)], "iron", bone, 10)
    gear.tube([(x, y + 0.05, up - 0.015), (x, y - 0.03, up - 0.055), (x, y - 0.13, up - 0.060)], [0.006, 0.006, 0.005], "iron", bone, 6)
    # the bow, thick in the middle, with the ends pulled back by the string
    half = [(0.0, 0.440), (0.10, 0.435), (0.21, 0.395), (0.30, 0.325), (0.34, 0.275)]
    for side in (1, -1):
        gear.tube([(x + side * a, y + b, up + 0.012) for a, b in half], [0.021, 0.019, 0.015, 0.011, 0.008], "iron", bone, 8)
        gear.tube([(x + side * 0.335, y + 0.282, up + 0.020), (x + side * 0.17, y + 0.155, up + 0.028), (x, y + 0.030, up + 0.040)], [0.0035, 0.0035, 0.0035], "bone", bone, 5)
    gear.loft([(x, y + 0.440, up - 0.030, 0.032, 0.026), (x, y + 0.440, up + 0.040, 0.030, 0.024)], "leather", bone, 10)
    # the stirrup where the foot goes to draw it
    gear.tube([(x - 0.03, y + 0.46, up), (x - 0.045, y + 0.54, up), (x, y + 0.575, up), (x + 0.045, y + 0.54, up), (x + 0.03, y + 0.46, up)], [0.006] * 5, "iron", bone, 6)
    # the bolt that waits on the rail
    gear.tube([(x, y + 0.045, up + 0.044), (x, y + 0.53, up + 0.044)], [0.006, 0.006], "sack", bone, 6)
    gear.tube([(x, y + 0.52, up + 0.044), (x, y + 0.54, up + 0.044), (x, y + 0.60, up + 0.044)], [0.008, 0.014, 0.001], "steel", bone, 6)


def build(mm, name):
    mm.reset()
    kit = mm.forge()
    k = SIZE[name] / 2
    body = kit["load"]("../meshy/%s_v1" % name, 180, SIZE[name], FACES[name], 2048, BRIGHT[name])
    aside, ahead = MOVED.get(name, (0.0, 0.0))
    measured = kit["scaled"](JOINTS[name], k)
    body.data.transform(Matrix.Translation((aside * k, 0, 0)))
    body.name = body.data.name = name.capitalize()
    tips = flames(body, kit, k) if name == "penitent" else []
    for n, i in enumerate(tips):
        # the cutting of stand() changes the numbers of the points
        body.vertex_groups.new(name="wick_%d" % n).add([i], 1.0, "REPLACE")
    joints = kit["stand"](body, measured, **STANDS[name])
    joints.pop("tabard")
    if ahead:
        body.data.transform(Matrix.Translation((0, ahead * k, 0)))
        joints = {n: v + Vector((0, ahead * k, 0)) for n, v in joints.items()}
    mm.legs_of(joints)
    parts = [body]
    if name == "crossbow":
        joints["grip_r"] = joints["hand_r"].copy()
        gear = kit["Part"]("Gear")
        crossbow(gear, joints["hand_r"])
        parts.append(gear.build())
    if tips:
        points = np.array([v.co for v in body.data.vertices])
        tips = [next(v.index for v in body.data.vertices if any(g.group == body.vertex_groups["wick_%d" % n].index for g in v.groups)) for n in range(len(tips))]
        for n in range(len(tips)):
            body.vertex_groups.remove(body.vertex_groups["wick_%d" % n])
        print("FLAMES from spine", [tuple(round(float(c), 3) for c in points[i] - np.array(joints["spine"])) for i in tips])
    print("JOINTS", {n: tuple(round(c, 3) for c in v) for n, v in joints.items() if n in ("spine", "head", "hand_r", "foot_r")})
    arm = mm.rig(*parts, joints=joints)
    MOVES[name](arm)
    mm.finish(arm, name)


def flames(body, kit, k):
    """Takes away the little flames of stone that float over the candles, and returns a point of the wax right under each one: the game lights its own there."""
    import bmesh
    mesh = bmesh.new()
    mesh.from_mesh(body.data)
    mesh.verts.ensure_lookup_table()
    seen, small, big = set(), [], []
    for start in mesh.verts:
        if start in seen:
            continue
        island, queue = [start], [start]
        seen.add(start)
        while queue:
            for edge in queue.pop().link_edges:
                for v in edge.verts:
                    if v not in seen:
                        seen.add(v)
                        island.append(v)
                        queue.append(v)
        (small if len(island) < 60 else big).append(island)
    wax = [v for island in big for v in island]
    found, gone = [], []
    for island in small:
        low = min(island, key=lambda v: v.co.z).co
        if low.z < 1.1 * k or len(island) < 5:
            continue
        under = [v for v in wax if (v.co.xy - low.xy).length < 0.05 * k and -0.12 * k < v.co.z - low.z < 0.06 * k]
        if under:
            top = max(under, key=lambda v: v.co.z).co.copy()
            if all((top - o).length > 0.04 * k for o in found):
                found.append(top)
        gone += island
    bmesh.ops.delete(mesh, geom=gone, context="VERTS")
    mesh.to_mesh(body.data)
    mesh.free()
    points = np.array([v.co for v in body.data.vertices])
    return [int(np.argmin(np.linalg.norm(points - np.array(at), axis=1))) for at in found]


def begin(arm, heel=-0.08, ball=0.20):
    motion.STRAIGHT.clear()
    motion.HEEL, motion.BALL = heel, ball
    return motion.Mover(arm)


def calm_of(mover):
    return library.fit(library.read("algoz", 1.98)["standing_relax"], mover, 6.0)


def goes(mover, style, rest):
    return lambda name, take, beats, leave, **more: whole.move(mover, "%s_%d" % (name, style), take, beats, rest, leave=leave, grip=None, **more)


def inquisitor(arm):
    """Straight and slow to turn, with the arms low: the robe hides the steps. The ticks are the ones of data/attacks/inquisitor_*.tres."""
    mover = begin(arm, -0.12, 0.24)
    takes = pack.takes_of(mover, "gore", "cuts")
    gore, cuts = (takes[n][0] for n in ("gore", "cuts"))
    calm = calm_of(mover)

    def swing(t):
        found = {}
        for side, out in (("r", 1), ("l", -1)):
            now, late = -out * motion.wave(t, 0.03), -out * motion.wave(t, 0.14)
            found.update({"arm_" + side: (2 + 11 * now, -9 * out, 0), "fore_" + side: (20 + 8 * late, 0, 0), "hand_" + side: (4, 0, 0)})
        return found
    for style in range(pack.STYLES):
        rest, pose, table = pack.lives(mover, style, WAYS["inquisitor"][style], calm, 40 + 60 * style, 300 + 60 * style)
        pack.stride(mover, "walk_%d" % style, 46, (0.0, 2.6), {**pack.STEP, "lean": -5, "chin": 2, "twist": 7, "turn": 6, "bob": 0.018, "sink": 0.06}, swing)
        pack.sideways(mover, style, pose, table, 40, 1.8, {"lean": -4, "chin": 2, "sink": 0.06, "width": 0.20})
        go = goes(mover, style, rest)
        go("attack_hand", gore, [(0, 228), (22, 246), (31, 258), (39, 284), (47, 300), (91, 345)], 58, enter=10, share_of=1.2)
        go("attack_rake", cuts, [(0, 30), (18, 41), (29, 47), (38, 63), (45, 74), (58, 86), (91, 104)], 58, enter=10, share_of=1.4)
        go("attack_fall", gore, [(0, 356), (30, 380), (46, 400), (54, 420), (61, 438), (78, 446), (135, 460)], 84, enter=12, travel=lambda f: 0.0)
        pack.shaken(mover, style, pose, table, False)
    whole.keep("inquisitor")
    pack.limp(mover)


def penitent(arm):
    """Bent under his candles, with the long hands ahead. The ticks are the ones of data/attacks/penitent_*.tres."""
    mover = begin(arm)
    takes = pack.takes_of(mover, "zombie", "cuts", "lunge")
    shamble, cuts, lunge = takes["zombie"][1], takes["cuts"][0], takes["lunge"][0]
    calm = calm_of(mover)
    for style in range(pack.STYLES):
        rest, pose, table = pack.lives(mover, style, WAYS["penitent"][style], calm, 40 + 60 * style, 300 + 60 * style)
        library.stride(mover, ["walk_%d" % style], shamble, (200, 90, 270)[style], (34, 48), 46, 1.7, 0.38, wide=0.02, sink=0.06, lowers=True)
        pack.sideways(mover, style, pose, table, 36, 1.4, {"lean": -24, "chin": 2, "sink": 0.10})
        go = goes(mover, style, rest)
        bow = [(0, 0), (20, -12), (76, -12), (96, 0)]
        go("attack_claw", cuts, [(0, 30), (22, 41), (36, 47), (45, 63), (52, 74), (64, 86), (96, 104)], 62, enter=10, share_of=1.4, nod=bow)
        go("attack_slam", shamble, [(0, 500), (30, 540), (43, 550), (51, 566), (59, 578), (78, 600), (112, 612)], 78, enter=12)
        go("attack_spit", lunge, pack.VOMIT, 104, enter=12)
        pack.shaken(mover, style, pose, table, False)
    whole.keep("penitent")
    pack.limp(mover)


def stump(arm):
    """The right arm is a trunk and weighs: everything leans to it. The ticks are the ones of data/attacks/stump_*.tres."""
    mover = begin(arm, -0.10, 0.22)
    takes = pack.takes_of(mover, "zombie", "cuts", "thrust", "minotaur")
    shamble, cuts, thrust, brute = takes["zombie"][1], takes["cuts"][0], takes["thrust"][0], takes["minotaur"][1]
    calm = calm_of(mover)

    def swing(t):
        # the trunk hangs and comes late, the arm of flesh pulls the body
        now, late = motion.wave(t, 0.05), motion.wave(t, 0.18)
        return {"arm_r": (-4 - 9 * now, -12, 0), "fore_r": (16 - 9 * late, 0, 0), "hand_r": (4 - 6 * late, 0, 0),
                "arm_l": (4 + 22 * now, 12, 0), "fore_l": (30 + 12 * late, 0, 0), "hand_l": (6, 0, 0)}
    for style in range(pack.STYLES):
        rest, pose, table = pack.lives(mover, style, WAYS["stump"][style], calm, 40 + 60 * style, 300 + 60 * style)
        pack.stride(mover, "walk_%d" % style, 54, (0.0, 2.0), {**pack.STEP, "lean": -13, "chin": 8, "width": 0.20, "twist": 13, "turn": 11, "shift": 0.06, "drop": 9, "bob": 0.035}, swing)
        pack.sideways(mover, style, pose, table, 40, 1.4, {"lean": -12, "chin": 6, "sink": 0.09, "width": 0.27})
        go = goes(mover, style, rest)
        go("attack_root", thrust, [(0, 216), (38, 243), (50, 251), (59, 260), (65, 264), (82, 270), (130, 296)], 92, enter=14, share_of=0.8, nod=[(0, 0), (40, 6), (62, -14), (84, -14), (130, 0)])
        go("attack_sweep", cuts, [(0, 30), (26, 41), (40, 47), (50, 63), (58, 74), (72, 86), (110, 104)], 72, enter=12, share_of=1.4)
        go("attack_stomp", brute, [(0, 365), (26, 392), (40, 404), (47, 426), (58, 434), (100, 460)], 66, enter=10)
        pack.shaken(mover, style, pose, table, False)
    whole.keep("stump")
    pack.limp(mover)


def crossbow_moves(arm):
    """Besteira. The weapon goes low across the hips with the two hands, comes to the face to shoot, and the string is drawn again with a foot
    ahead. 0: crouched. 1: straight. 2: turned aside. The ticks are the ones of data/attacks/crossbow_*.tres."""
    mover = begin(arm, -0.08, 0.20)
    # the left hand holds ahead of the right one, under the rail
    mover.handle = -0.24
    stances = [
        ((0.0, 0.0, 0.08), (0.018, 0.010), (-4, 0, -14, -10, 0, -14), (6, 4, 22, 20), {"r": (0.19, -0.16, -24, 12), "l": (-0.18, 0.10, 4, 10)}),
        ((0.0, 0.0, 0.03), (0.014, 0.008), (0, 0, -10, -1, 0, -12), (2, 0, 18, 26), {"r": (0.18, -0.10, -20, 8), "l": (-0.18, 0.08, 6, 8)}),
        ((0.01, 0.0, 0.05), (0.020, 0.010), (-2, -2, -20, -5, -2, -18), (4, -6, 34, 18), {"r": (0.20, -0.14, -30, 10), "l": (-0.18, 0.12, 2, 10)})]
    low = [(-26, 0.30, 1.02, 40, -24, 0), (-30, 0.29, 1.08, 46, -20, 0), (-24, 0.31, 1.00, 50, -28, 0)]
    breath = [(180, 2, 2.6, 0.3), (210, 2, 2.0, 0.2), (190, 2, 2.6, 0.4)]
    ways = [{"face": -8, "lean": -17, "chin": 9}, {"lean": -6, "chin": 4, "twist": 6, "sink": 0.085}, {"lean": -11, "chin": 6, "face": -12}]
    takes = pack.takes_of(mover, "bones", "gore")

    def held(style, t, much):
        around, far, high, yaw, pitch, turned = low[style]
        now, beat = motion.wave(t, 0.06) * much, motion.wave(t, 0.2, 2) * much
        return {"blade_r": (around + 3 * now, far, high + 0.014 * beat, yaw + 4 * now, pitch + 2 * beat, turned), "shaft": (1.0, 0, 0), "arm_l": (20, 0, 0), "fore_l": (60, 0, 0), "hand_l": (0, 0, 0)}
    for style in range(pack.STYLES):
        frames, breaths, deep, hang = breath[style]
        arms = held(style, 0.0, 0.0)
        motion.stand(mover, "idle_%d" % style, frames, breaths, stances[style], arms, deep, hang)
        rest = motion.first(stances[style], arms, deep, hang)
        pack.stride(mover, "walk_%d" % style, 36, (0.0, 3.2), {**pack.STEP, **ways[style]}, lambda t: held(style, t, 1.0))
        for name, sign in (("right", 1), ("left", -1)):
            plan = {**pack.SIDE, "lean": ways[style]["lean"] * 0.7, "chin": ways[style]["chin"], "bank": 3 * sign}
            pack.stride(mover, "%s_%d" % (name, style), 28, (2.4 * sign, 0.0), plan, lambda t: held(style, t, 0.5))
        r, l = pack.spots(stances[style])
        body = lambda base, hips, spine, head, blade, share=1.0: {"base": base, "hips": hips, "spine": spine, "head": head, "blade_r": blade, "shaft": (share, 0, 0), "arm_l": (24, 6, 0), "fore_l": (64, 0, 0), "hand_l": (0, 0, 0)}
        aim = body((0.0, -0.02, 0.07), (-2, 0, -22), (-6, 3, -18), (4, 8, 36), (-16, 0.27, 1.50, 0, 0, 0))
        kick = body((0.0, -0.06, 0.07), (1, 0, -24), (3, 4, -21), (0, 8, 40), (-20, 0.20, 1.53, -2, 9, 0))
        # the point to the ground, a foot in the stirrup and the back pulls the string
        down = body((0.0, 0.03, 0.17), (-10, 0, -8), (-34, 0, -4), (10, 0, 8), (-10, 0.34, 0.86, 4, -62, 0))
        pull = body((0.0, -0.03, 0.05), (-4, 0, -8), (-12, 0, -6), (6, 0, 10), (-12, 0.30, 0.98, 6, -56, 0), 0.5)
        step = {"r": [(0, *r, 0), (150, *r, 0)], "l": [(0, *l, 0), (8, *l, 0), (24, l[0], l[1] + 0.10, l[2], 0, 8, 0.05), (128, l[0], l[1] + 0.10, l[2], 0, 8, 0), (146, *l, 0.05), (150, *l, 0)]}
        motion.act(mover, "attack_shot_%d" % style, {0: rest, 24: aim, 54: aim, 57: kick, 70: aim, 90: down, 106: pull, 118: pull, 150: rest}, step)
        bash = body((0.0, -0.05, 0.08), (0, 0, -26), (4, 0, -26), (2, 0, 44), (-50, 0.30, 1.28, 60, 12, 0))
        out = body((0.0, 0.12, 0.10), (-6, 0, 16), (-14, 0, 20), (8, 0, -26), (12, 0.46, 1.24, 86, 0, 0))
        feet = {"r": [(0, *r, 0), (16, *r, 0), (28, r[0], r[1] + 0.40, r[2], 0, 10, 0.08), (48, r[0], r[1] + 0.40, r[2], 0, 10, 0), (66, *r, 0.05), (72, *r, 0)], "l": [(0, *l, 0), (72, *l, 0)]}
        motion.act(mover, "attack_bash_%d" % style, {0: rest, 20: bash, 24: bash, 31: out, 42: out, 72: rest}, feet)
        pack.shaken(mover, style, rest, stances[style], False)
        pack.roll(mover, style, takes["bones"][0], whole.stood(mover, rest, stances[style]), 40, None)
    whole.keep("crossbow")
    pack.limp(mover)


def root(mm):
    """What comes out of the ground ahead of the Cepo: a clump of twisted roots, a metre tall, with the thick one leaning ahead."""
    mm.reset()
    kit = mm.forge()
    clump = kit["Part"]("Root")
    for x, y, tall, lean, twist, thick in ((0, 0, 1.05, 0.34, 0.10, 0.10), (-0.17, -0.10, 0.72, 0.16, -0.16, 0.07), (0.18, -0.06, 0.80, 0.20, 0.17, 0.075), (-0.07, 0.17, 0.52, 0.30, -0.10, 0.06), (0.11, 0.20, 0.42, 0.26, 0.14, 0.05)):
        points = [(x - twist * 0.6, y - 0.14, -0.35), (x, y, 0.0), (x + twist * 0.7, y + lean * 0.10, tall * 0.35), (x + twist * 0.2, y + lean * 0.45, tall * 0.68), (x + twist * 0.9, y + lean, tall)]
        clump.horn(points, [thick, thick, thick * 0.8, thick * 0.5, 0.006], "bark", "root", sides=8, rings=6, count=18)
    clump.build()
    mm.export("root_spike")


MOVES = {"inquisitor": inquisitor, "penitent": penitent, "stump": stump, "crossbow": crossbow_moves}
ALL = tuple(MOVES)
