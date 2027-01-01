"""The moves of the common skeletons, Ossada Ladra and Lança-Brasa. Each one has three ways of being, so that a pack is not one skeleton
copied: every clip ends in _0, _1 or _2 and the game gives one way to each enemy that is born.
Standing, walking and the throw of the ember are authored by hand (motion.py). The blows, the guard and the rolls come from the library of
Tripo (whole.py). They hit in the tick that the rules say (data/attacks)."""
import math

from mathutils import Vector

import library
import motion
import whole
from motion import curve, ease, rot, wave

STYLES = 3


def stride(mover, name, frames, way, plan, arms, limp=0.0, lands=0.38):
    """Walks in place to any side. way: meters per second to the right and ahead. Like motion.travel, but it can limp on the left leg:
    limp shortens the time on that foot and lets the body fall over it."""
    period = frames / 60.0
    v = Vector((way[0], way[1], 0.0))
    aside = abs(way[0]) > abs(way[1])
    ground = {"r": plan["ground"] + 0.05 * limp, "l": plan["ground"] - 0.05 * limp}
    middle = mover.at["foot_r"].y + plan.get("ahead", 0.0)

    def on_ground(s, side):
        sign = 1 if side == "r" else -1
        at = Vector((sign * plan["width"], middle + sign * plan.get("stagger", 0.0), 0.0)) + v * period * ground[side] * (0.5 - s)
        return mover.sole(at.x, at.y, curve(plan["roll"], s), -sign * plan["toes"])

    def foot(phase, side):
        phase %= 1.0
        sign, g = (1 if side == "r" else -1), ground[side]
        if phase < g:
            return on_ground(phase / g, side)
        s = (phase - g) / (1 - g)
        step = 0.002
        (off, _), (off_before, _) = on_ground(1.0, side), on_ground(1.0 - step, side)
        (land, _), (land_after, _) = on_ground(0.0, side), on_ground(step, side)
        k = (1 - g) / (step * g)
        v0, v1 = (off - off_before) * k, (land_after - land) * k
        at = (2 * s**3 - 3 * s**2 + 1) * off + (s**3 - 2 * s**2 + s) * v0 + (3 * s**2 - 2 * s**3) * land + (s**3 - s**2) * v1
        lame = 1 - 0.45 * limp if side == "l" else 1.0
        at.z = off.z * (1 - ease(0, 1, s)) + land.z * ease(0, 1, s) + curve(plan["lift"], s) * lame
        at.x += sign * plan["swing_out"] * math.sin(math.pi * s)
        pitch = curve([(0, plan["roll"][-1][1]), *plan["ankle"], (1, plan["roll"][0][1])], s)
        return at, rot(0, 0, -sign * plan["toes"]) @ rot(pitch * lame)

    def poses(share):
        t = (share - lands + 0.5) % 1.0
        # t = 0: the right foot touches the ground
        lead, late = wave(t, plan["lead"]), wave(t, plan["lead"] + 0.05)
        over = wave(t, plan["ground"] / 2)
        bounce = -wave(t, plan["low"], 2)
        # over the lame leg the body drops and hurries
        fall = limp * max(0.0, -over) ** 2
        base = Vector((plan["shift"] * over, mover.at["hips"].y + plan["surge"] * wave(t, plan["low"] + 0.25, 2), mover.at["hips"].z - plan["sink"] + plan["bob"] * bounce - 0.035 * fall))
        turn = 0.35 if aside else 1.0
        hips = rot(plan["lean"] * 0.35 + plan["tuck"] * bounce, -plan["drop"] * over + 5 * fall + plan.get("bank", 0.0) * 0.4, plan["turn"] * lead * turn + plan.get("open", 0.0))
        chest = rot(plan["lean"] - plan["nod"] * wave(t, plan["low"] + 0.08, 2) - 7 * fall, plan["drop"] * 0.6 * over + plan.get("bank", 0.0) - 9 * fall, -plan["twist"] * late * turn + plan.get("face", 0.0))
        head = rot(plan["chin"] + plan["lean"] * 0.25 + plan["nod"] * 0.8 * wave(t, plan["low"] + 0.2, 2), plan.get("tilt", 0.0) + 3 * wave(t, 0.2), -plan["twist"] * 0.12 * late)
        feet = {side: (*foot(t + (0.0 if side == "r" else 0.5), side), plan["knee_out"]) for side in "rl"}
        return mover.pose(hips, base, chest, head, feet, arms(t), plan.get("hang", 0.0))
    mover.bake(name, frames, poses)


JOG = {
    "ground": 0.36, "width": 0.13, "toes": 6, "knee_out": 9, "swing_out": 0.03, "ahead": 0.0,
    "roll": [(0, 10), (0.2, 0), (0.5, 0), (0.75, -14), (1, -42)], "lift": [(0, 0), (0.32, 0.24), (0.64, 0.14), (1, 0)], "ankle": [(0.25, -66), (0.60, -14), (0.88, 12)],
    "lead": 0.0, "low": 0.12, "shift": 0.03, "surge": 0.02, "sink": 0.115, "bob": 0.038, "tuck": 2.0, "drop": 5, "turn": 11, "twist": 14, "lean": -16, "chin": 8, "nod": 3.5}
STEP = {
    "ground": 0.46, "width": 0.13, "toes": 8, "knee_out": 8, "swing_out": 0.02,
    "roll": [(0, 14), (0.18, 0), (0.55, 0), (0.8, -12), (1, -36)], "lift": [(0, 0), (0.32, 0.13), (0.64, 0.08), (1, 0)], "ankle": [(0.24, -44), (0.60, -2), (0.85, 16)],
    "lead": 0.02, "low": 0.08, "shift": 0.032, "surge": 0.014, "sink": 0.095, "bob": 0.028, "tuck": 1.2, "drop": 5, "turn": 9, "twist": 11, "lean": -9, "chin": 6, "nod": 2.5}
# low and wide: the feet never cross
SIDE = {
    "ground": 0.44, "width": 0.245, "toes": 14, "knee_out": 16, "swing_out": 0.0, "stagger": 0.05,
    "roll": [(0, -8), (0.25, 0), (0.7, 0), (1, -22)], "lift": [(0, 0), (0.35, 0.085), (0.65, 0.06), (1, 0)], "ankle": [(0.3, -26), (0.7, -10)],
    "lead": 0.1, "low": 0.1, "shift": 0.028, "surge": 0.006, "sink": 0.105, "bob": 0.022, "tuck": 0.8, "drop": 4, "turn": 6, "twist": 7, "lean": -12, "chin": 6, "nod": 2.0}


def merged(*poses):
    out = {}
    for pose in poses:
        out.update(pose)
    return out


def spots(stance):
    return [(x, y, turn, 0, out) for x, y, turn, out in (stance[4]["r"], stance[4]["l"])]


def blows(mover, style, rest, stance, times, flavor, room=1.0, left=None):
    """Four blows with the same clock: chop over the head, cut from the right, back of the blade from the left and cut from below.
    times: (start of the fall, blow counts, end). flavor: (crouch, how wide the trunk turns, tilt of the head). room: for wide hips."""
    fall, hit, end = times
    low, wide, tilt = flavor
    r, l = spots(stance)
    ry, ly = r[1], l[1]
    load, slack = round(fall * 0.55), end - hit
    held, over = hit + 5, hit + 5 + round(slack * 0.26)
    back = hit + round(slack * 0.62)

    def body(base, hips, spine, head, blade, arm_l, fore_l):
        return {"base": (base[0], base[1], base[2] + low), "hips": hips, "spine": (spine[0], spine[1], spine[2] * wide), "head": (head[0], head[1] + tilt, head[2] * wide),
                "blade_r": blade, "arm_l": arm_l, "fore_l": fore_l}

    def step(front, y, other=-0.26):
        """The foot that goes ahead with the blow, and the other one that pushes on its point."""
        a, b = (r, l) if front == "r" else (l, r)
        x = 0.19 if front == "r" else -0.19
        lead = [(0, *a, 0), (fall - 4, *a, 0), (hit + 1, x, y, a[2], 0, 8, 0.07), (over, x, y, a[2], 0, 8, 0), (back + round(slack * 0.2), *a, 0.05)]
        push = [(0, *b, 0), (3, *b, 0), (load, -x * 1.1, other, b[2], 0, 12, 0.04), (fall, -x * 1.1, other, b[2], 0, 12, 0), (hit + 2, -x * 1.1, other, b[2], -26, 12, 0),
                (over, -x * 1.1, other, b[2], -16, 12, 0), (back + round(slack * 0.08), *b, 0.05)]
        return {front: lead, "l" if front == "r" else "r": push}

    chop = {
        0: rest,
        load: body((0.03, -0.07, 0.05), (2, 0, -14), (10, -4, -26), (-2, 0, 36), (-72, 0.27, 1.60, -8, 128, 0), (26, 14, -10), (70, 0, 0)),
        fall: body((0.03, -0.10, 0.045), (4, 0, -18), (18, -6, -34), (-6, 0, 44), (-96, 0.25, 1.70, -12, 158, 0), (34, 16, -12), (80, 0, 0)),
        hit: body((0.0, 0.09, 0.09), (-8, 0, 10), (-20, 2, 10), (14, 0, -14), (-14, 0.55, 1.26, 4, 22, 0), (10, 16, 0), (40, 0, 0)),
        hit + 4: body((0.0, 0.12, 0.125), (-12, 0, 16), (-32, 4, 20), (24, 0, -28), (6, 0.52, 0.84, 12, -34, 0), (-26, 26, 0), (46, 0, 0)),
        hit + 9: body((0.0, 0.115, 0.115), (-11, 0, 16), (-30, 4, 22), (22, 0, -30), (12, 0.49, 0.80, 16, -30, 0), (-30, 26, 0), (54, 0, 0)),
        over: body((0.0, 0.10, 0.11), (-9, 0, 13), (-27, 3, 18), (20, 0, -24), (8, 0.46, 0.80, 14, -33, 0), (-18, 20, 0), (44, 0, 0)),
        end: rest}
    cut = {
        0: rest,
        load: body((0.04, -0.05, 0.07), (0, 0, -20), (-2, -4, -34), (4, 0, 48), (-100, 0.44, 1.12, -96, 14, 40), (18, 12, -8), (68, 0, 0)),
        fall: body((0.05, -0.07, 0.08), (0, 0, -25), (0, -6, -42), (4, 0, 58), (-116, 0.44, 1.16, -128, 20, 70), (26, 14, -8), (78, 0, 0)),
        hit: body((0.0, 0.07, 0.10), (-5, 0, 6), (-14, 2, 6), (10, 0, -10), (-22, 0.55, 1.12, -10, 2, 90), (6, 20, 0), (44, 0, 0)),
        hit + 4: body((-0.03, 0.09, 0.105), (-6, 0, 24), (-16, 4, 30), (12, 0, -44), (38, 0.47, 1.06, 74, -4, 90), (-32, 30, 0), (52, 0, 0)),
        hit + 10: body((-0.03, 0.08, 0.10), (-5, 0, 27), (-14, 4, 42), (10, 0, -56), (56, 0.40, 1.08, 112, 2, 90), (-36, 28, 0), (62, 0, 0)),
        over: body((-0.02, 0.07, 0.10), (-5, 0, 23), (-14, 3, 36), (10, 0, -48), (50, 0.40, 1.04, 100, -6, 80), (-24, 22, 0), (52, 0, 0)),
        end: rest}
    behind = {
        0: rest,
        load: body((-0.03, -0.03, 0.08), (-2, 0, 18), (-8, 4, 32), (6, 0, -44), (44, 0.40, 1.14, 84, 18, -30), (-22, 20, 0), (58, 0, 0)),
        fall: body((-0.04, -0.05, 0.09), (-2, 0, 23), (-8, 6, 42), (6, 0, -56), (58, 0.37, 1.20, 112, 26, -60), (-34, 24, 0), (66, 0, 0)),
        hit: body((0.02, 0.07, 0.09), (-4, 0, 0), (-12, -2, -4), (8, 0, 4), (2, 0.56, 1.16, 14, 6, -90), (20, 18, 0), (30, 0, 0)),
        hit + 4: body((0.04, 0.09, 0.09), (-5, 0, -18), (-10, -5, -28), (8, 0, 40), (-52, 0.49, 1.12, -66, 2, -90), (46, 26, 0), (18, 0, 0)),
        hit + 10: body((0.04, 0.08, 0.085), (-4, 0, -21), (-7, -6, -38), (6, 0, 52), (-74, 0.45, 1.14, -98, 8, -90), (50, 28, 0), (26, 0, 0)),
        over: body((0.03, 0.07, 0.085), (-4, 0, -18), (-8, -5, -31), (6, 0, 44), (-68, 0.45, 1.06, -84, -2, -70), (36, 20, 0), (36, 0, 0)),
        end: rest}
    rise = {
        0: rest,
        load: body((0.05, -0.02, 0.15), (-6, 0, -18), (-20, -6, -28), (16, 4, 40), (-100, 0.38, 0.86, -62, -26, 60), (22, 12, 0), (58, 0, 0)),
        fall: body((0.06, -0.04, 0.18), (-8, 0, -23), (-26, -8, -36), (20, 4, 50), (-114, 0.36, 0.88, -88, -24, 90), (28, 14, 0), (52, 0, 0)),
        hit: body((0.0, 0.08, 0.08), (-4, 0, 4), (-10, 0, 4), (6, 0, -6), (-20, 0.52, 1.04, -8, 14, 130), (0, 22, 0), (40, 0, 0)),
        hit + 4: body((-0.02, 0.08, 0.085), (2, 0, 18), (6, 4, 24), (-4, 0, -34), (24, 0.40, 1.46, 40, 66, 140), (-32, 32, 0), (34, 0, 0)),
        hit + 10: body((-0.02, 0.07, 0.085), (3, 0, 20), (9, 5, 30), (-6, 0, -42), (36, 0.34, 1.52, 58, 92, 140), (-38, 32, 0), (44, 0, 0)),
        over: body((-0.02, 0.06, 0.085), (1, 0, 16), (3, 4, 22), (0, 0, -32), (34, 0.38, 1.46, 50, 74, 110), (-22, 24, 0), (48, 0, 0)),
        end: rest}
    moves = ((chop, step("r", ry + 0.26)), (cut, step("l", ly + 0.34, ry - 0.24)), (behind, step("r", ry + 0.24)), (rise, step("l", ly + 0.32, ry - 0.22)))
    for i, (keys, feet) in enumerate(moves):
        for frame in keys:
            if frame not in (0, end) and room > 1.0:
                blade = keys[frame]["blade_r"]
                # the low windup goes up and away from the coat, and at the left the arm passes ahead of the chest
                keys[frame]["blade_r"] = (blade[0], blade[1] * (room * (1.12 if i == 3 else 1.0) if frame <= fall or (i == 2 and frame > hit) else 1.0), blade[2] + (0.10 if i == 3 and frame <= fall else 0.0), *blade[3:])
        if left:
            left(i, keys, load, fall, hit, over)
        motion.act(mover, "attack_%d_%d" % (i, style), keys, feet)


def takes_of(mover, *names):
    """The movements of the files of the library, on this body, in the order in which they came."""
    return {name: [library.fit(take, mover) for take in library.read(name, 1.98).values()] for name in names}


def roll(mover, style, take, rest, ticks, grip):
    a, b = take.place("hips", 262), take.place("hips", 352)
    turn = math.degrees(math.atan2(b.x - a.x, b.y - a.y))
    whole.move(mover, "roll_%d" % style, take, [(0, 258), (ticks, 356)], rest, turn, 5, ticks - 8, grip, share_of=1.25, low=0.17)


def blade_moves(mover, style, takes, rest):
    """What the thief does with the cleaver. The ticks are the ones of data/attacks/thief_*.tres."""
    cuts, thrust, leap, bones = (takes[name][0] for name in ("cuts", "thrust", "leap", "bones"))
    go = lambda name, take, beats, leave, **more: whole.move(mover, "%s_%d" % (name, style), take, beats, rest, leave=leave, **more)
    go("attack_chop", thrust, [(0, 216), (22, 243), (29, 251), (37, 260), (43, 264), (52, 270), (83, 296)], 54, grip=((0, 60), (28, 75), (37, 30), (50, 40)))
    go("attack_sweep", cuts, [(0, 30), (16, 41), (26, 47), (35, 63), (41, 74), (50, 85), (78, 104)], 50, grip=((0, 60), (24, 70), (35, 28), (50, 35)))
    go("attack_thrust", thrust, [(0, 0), (20, 16), (30, 22), (36, 35), (40, 42), (56, 60), (80, 86)], 54, grip=((0, 60), (10, 88), (28, 80), (37, -6), (56, -4)))
    go("attack_spin", leap, [(0, 16), (24, 32), (38, 41), (62, 104), (76, 121), (102, 134)], 72, grip=((0, 60), (34, 60), (44, 28), (66, 30)))
    go("attack_leap", leap, [(0, 340), (20, 368), (24, 376), (31, 386), (44, 402), (52, 412), (58, 418), (74, 426), (100, 456)], 74, travel=lambda f: 0.0, grip=((0, 60), (44, 75), (53, 30), (74, 40)))
    go("riposte", cuts, [(0, 418), (12, 434), (19, 442), (27, 458), (32, 465), (42, 472), (70, 490)], 42, enter=4, grip=((0, 60), (20, 70), (27, 28), (42, 35)))
    go("guard", bones, [(0, 48), (8, 80), (40, 128), (48, 138)], 38, enter=4, grip=((0, 60), (8, 85)))


def shaken(mover, style, rest, stance, lead):
    """Blows taken on one side and on the other: the chest goes first, then the head and the arms, and a foot catches the weight."""
    r, l = spots(stance)
    arm = [k for k in rest if k.startswith("blade")]
    still = {k: rest[k] for k in arm}

    def hand(pose, change):
        return {k: tuple(a + b for a, b in zip(v, change)) for k, v in still.items()} if arm else pose
    for i, side in enumerate((1, -1)):
        keys = {
            0: rest,
            3: {"base": (0.02 * side, -0.09, 0.07), "hips": (7, 3 * side, 10 * side), "spine": (20, 7 * side, 24 * side), "head": (22, -8 * side, -14 * side),
                "arm_l": (34, 30, 0), "fore_l": (46, 0, 0), **hand({"arm_r": (30, -30, 0), "fore_r": (42, 0, 0)}, (-14, 0.03, 0.10, -16, 16, 0))},
            9: {"base": (0.01 * side, -0.08, 0.11), "hips": (1, 2 * side, 6 * side), "spine": (-6, 4 * side, 11 * side), "head": (-6, 5 * side, -4 * side),
                "arm_l": (8, 18, 0), "fore_l": (58, 0, 0), **hand({"arm_r": (6, -18, 0), "fore_r": (50, 0, 0)}, (-6, 0.02, -0.02, -8, -8, 0))},
            20: rest}
        foot = {"r": [(0, *r, 0), (20, *r, 0)], "l": [(0, *l, 0), (1, *l, 0), (6, l[0] - 0.02, l[1] - 0.16, l[2], 0, 14, 0.05), (11, l[0] - 0.02, l[1] - 0.16, l[2], 0, 14, 0), (20, *l, 0.03)]}
        if side < 0:
            foot = {"l": [(0, *l, 0), (20, *l, 0)], "r": [(0, *r, 0), (1, *r, 0), (6, r[0] + 0.02, r[1] - 0.16, r[2], 0, 14, 0.05), (11, r[0] + 0.02, r[1] - 0.16, r[2], 0, 14, 0), (20, *r, 0.03)]}
        motion.act(mover, "hurt_%d_%d" % (i, style), keys, foot, weight=0.5)


def thief(arm):
    """Ossada Ladra. 0: the thief, crouched with the cleaver low at the hip. 1: the brute, upright with the cleaver on the shoulder.
    2: the broken one, bent to a side, with the cleaver almost on the floor and a lame leg."""
    motion.STRAIGHT.clear()
    motion.HEEL, motion.BALL = -0.10, 0.17
    mover = motion.Mover(arm)
    # hips (side, front, lost), sway, trunk (hips 3, chest 3), look (3 and how far it looks around), feet (x, y, turn, knee out)
    stances = [
        ((0.0, 0.0, 0.085), (0.022, 0.012), (-6, 0, -12, -20, 0, -16), (10, 4, 10, 22), {"r": (0.20, -0.18, -26, 14), "l": (-0.19, 0.07, 4, 10)}),
        ((0.02, 0.0, 0.035), (0.018, 0.006), (0, -2, 10, 3, -3, 12), (4, -4, -6, 14), {"r": (0.20, 0.0, -14, 8), "l": (-0.20, -0.14, 20, 10)}),
        ((0.035, 0.0, 0.065), (0.026, 0.010), (-4, 5, 4, -15, 11, -6), (8, -15, 4, 12), {"r": (0.17, -0.03, -12, 10), "l": (-0.20, -0.02, 28, 6)})]
    arms = [
        {"blade_r": (-74, 0.40, 0.98, 12, -14, 0), "arm_l": (24, 10, -14), "fore_l": (62, 0, 0), "hand_l": (-8, 0, 0)},
        {"blade_r": (-52, 0.34, 1.20, 6, 128, 0), "arm_l": (-6, 16, 0), "fore_l": (20, 0, 0), "hand_l": (0, 0, 0)},
        {"blade_r": (-88, 0.38, 0.80, -16, -38, 0), "arm_l": (4, 5, 0), "fore_l": (10, 0, 0), "hand_l": (4, 0, 0)}]
    breath = [(170, 2, 3.0, 0.3), (210, 2, 2.2, 0.3), (190, 2, 4.0, 0.8)]

    def swing(style, t, much=1.0):
        """The left arm goes with the right leg, the elbow and the hand arrive later; the cleaver answers with its weight."""
        now, late, last = wave(t, 0.02) * much, wave(t, 0.11) * much, wave(t, 0.18) * much
        beat = wave(t, 0.22, 2) * much
        if style == 0:
            return {"blade_r": (-88 - 13 * now, 0.41, 0.93 + 0.025 * beat, 2 - 8 * late, -20 + 7 * late, 0), "arm_l": (6 + 30 * now, 14, -6), "fore_l": (58 + 18 * late, 0, 0), "hand_l": (-6 + 10 * last, 0, 0)}
        if style == 1:
            return {"blade_r": (-52 - 4 * now, 0.34, 1.15 + 0.018 * beat, 6 - 3 * late, 130 + 4 * beat, 0), "arm_l": (-4 + 36 * now, 14, -4), "fore_l": (46 + 20 * late, 0, 0), "hand_l": (8 * last, 0, 0)}
        return {"blade_r": (-86 - 9 * now, 0.33 if much == 1.0 else 0.43, 0.84 + 0.03 * beat, -22 - 9 * late, -30 + 9 * last, 0), "arm_l": (-6 + 24 * late, 7, 0), "fore_l": (14 + 14 * last, 0, 0), "hand_l": (6 + 12 * last, 0, 0)}
    ways = [
        {"lean": -24, "chin": 15, "sink": 0.135, "face": -6},
        {"lean": -9, "chin": 5, "twist": 8, "shift": 0.04, "drop": 6},
        {"lean": -19, "chin": 8, "bank": 9, "tilt": -12, "twist": 17, "sink": 0.125}]
    lame = (0.0, 0.0, 1.0)
    takes = takes_of(mover, "cuts", "thrust", "leap", "bones")
    for style in range(STYLES):
        frames, breaths, deep, hang = breath[style]
        motion.stand(mover, "idle_%d" % style, frames, breaths, stances[style], arms[style], deep, hang)
        rest = motion.first(stances[style], arms[style], deep, hang)
        stride(mover, "walk_%d" % style, (32, 34, 33)[style], (0.0, 4.0), {**JOG, **ways[style]}, lambda t: swing(style, t), lame[style])
        for name, sign in (("right", 1), ("left", -1)):
            plan = {**SIDE, **{k: v for k, v in ways[style].items() if k not in ("sink", "lean", "twist", "face")}, "lean": ways[style]["lean"] * 0.7, "bank": ways[style].get("bank", 0) + 3 * sign}
            stride(mover, "%s_%d" % (name, style), 26, (2.4 * sign, 0.0), plan, lambda t: swing(style, t, 0.4), lame[style] * 0.6)
        standing = whole.stood(mover, rest, stances[style])
        blade_moves(mover, style, takes, standing)
        roll(mover, style, takes["bones"][0], standing, 40, ((0, 60), (20, 40)))
        shaken(mover, style, rest, stances[style], True)
    whole.keep("thief")
    limp(mover)


# the dead of the village: (hips, trunk: hips 3 and chest 3, look), feet (x, y, turn, knee out)
DEAD_WAYS = [
    ((0.0, 0.0, 0.04), (-3, 2, -6, -14, 3, -8), (10, 9, 4), {"r": (0.20, -0.08, -14, 8), "l": (-0.20, 0.10, 10, 8)}),
    ((0.02, 0.0, 0.03), (-2, -3, 8, -9, -5, 10), (4, -14, -6), {"r": (0.21, 0.08, -10, 8), "l": (-0.20, -0.10, 16, 8)}),
    ((-0.01, 0.0, 0.06), (-5, 0, 0, -20, 0, 2), (18, 5, 0), {"r": (0.22, -0.02, -16, 10), "l": (-0.22, 0.0, 18, 10)})]


# (tick, frame of art/tripo/lunge_moves.glb): the head goes back and is thrown ahead; the belly is held and it all comes out
LUNGE = [(0, 30), (30, 66), (40, 84), (48, 104), (54, 112), (70, 124), (100, 144)]
VOMIT = [(0, 170), (34, 214), (54, 246), (66, 280), (94, 340), (140, 380)]
MAUL = [(0, 30), (24, 72), (36, 108), (48, 114), (82, 140)]


def lives(mover, style, way, take, first, last, room=0.0):
    """Standing with the life of a movement of the library around a pose of its own. Returns what whole.at_rest() does, and the table of the feet."""
    hips, trunk, look, feet = way
    turn = lambda *a: rot(*a).to_quaternion()
    pelvis, chest = turn(*trunk[:3]), turn(*trunk[3:])
    around = library.Stance(pelvis, chest, turn(*look), {}, Vector((hips[0], hips[1], -hips[2])), {})
    still = library.still(mover, "idle_%d" % style, take, first, last, feet, 40, around=around)
    return (*whole.at_rest(mover, still), (hips, None, trunk, look, feet))


def sideways(mover, style, pose, table, frames, speed, plan):
    """Steps to the sides, with the arms of the pose."""
    arms = {k: v for k, v in pose.items() if k.startswith(("arm", "fore", "hand"))}

    def swing(t):
        return {k: (v[0] + (7 if k.endswith("r") else -7) * wave(t, 0.08) * (k[0] != "h"), *v[1:]) for k, v in arms.items()}
    for name, sign in (("right", 1), ("left", -1)):
        stride(mover, "%s_%d" % (name, style), frames, (speed * sign, 0.0), {**SIDE, **plan, "bank": 3 * sign}, swing, 0.3)


def zombie(arm):
    """The dead of the village: slow, heavy and with long arms. The ticks are the ones of data/attacks/zombie_*.tres."""
    motion.STRAIGHT.clear()
    motion.HEEL, motion.BALL = -0.08, 0.20
    mover = motion.Mover(arm)
    takes = takes_of(mover, "zombie", "cuts", "lunge")
    calm = library.fit(library.read("algoz", 1.98)["standing_relax"], mover, 6.0) if "standing_relax" in library.read("algoz", 1.98) else None
    hold, shamble = takes["zombie"]
    cuts, lunge = takes["cuts"][0], takes["lunge"][0]
    for style in range(STYLES):
        rest, pose, table = lives(mover, style, DEAD_WAYS[style], calm, 40 + 60 * style, 300 + 60 * style)
        library.stride(mover, ["walk_%d" % style], shamble, (90, 200, 270)[style], (34, 48), 46, 1.7, 0.38, wide=0.02, sink=0.02)
        sideways(mover, style, pose, table, 36, 1.4, {"lean": -14, "chin": 8, "sink": 0.09})
        go = lambda name, take, beats, leave, **more: whole.move(mover, "%s_%d" % (name, style), take, beats, rest, leave=leave, grip=None, **more)
        go("attack_claw", cuts, [(0, 30), (22, 41), (36, 47), (45, 63), (52, 74), (64, 86), (96, 104)], 62, enter=10, share_of=1.4)
        go("attack_slam", shamble, [(0, 500), (30, 540), (43, 550), (51, 566), (59, 578), (78, 600), (112, 612)], 78, enter=12)
        go("attack_bite", lunge, LUNGE, 66, enter=10, share_of=4.0, gaze=0.45)
        go("attack_vomit", lunge, VOMIT, 104, enter=12)
        go("attack_grab", hold, [(0, 60), (28, 90), (46, 122), (60, 140), (72, 150), (104, 170)], 74, enter=20, share_of=2.4, twin="l", clasp=((0.27, 0.40, 1.30), [(0, 0), (34, 0), (50, 1), (66, 1), (84, 0), (104, 0)]), gaze=0.6)
        shaken(mover, style, pose, table, False)
    whole.move(mover, "hold", hold, [(0, 230), (60, 310), (120, 230)], rest, enter=0, grip=None, travel=lambda f: 0.0, twin="l", clasp=((0.27, 0.40, 1.30), [(0, 1), (120, 1)]), gaze=0.6)
    whole.move(mover, "hold_bite", hold, [(0, 230), (74, 316)], rest, enter=0, grip=None, travel=lambda f: 0.0, twin="l", gaze=0.6,
               clasp=((0.27, 0.40, 1.30), [(0, 1), (74, 1)]), nod=[(0, 0), (24, 14), (35, -20), (48, -14), (74, 0)])
    whole.move(mover, "maul", lunge, MAUL, rest, enter=10, leave=62, gaze=0.45, grip=None, travel=lambda f: 0.0)
    whole.keep("zombie")
    limp(mover)


# the horned ones: heavy on the front foot, with the fists ready
HORNED_WAYS = [
    ((0.0, 0.0, 0.07), (-4, 0, 14, -16, 0, 6), (10, 0, -8), {"r": (0.27, -0.16, -22, 12), "l": (-0.25, 0.16, 8, 12)}),
    ((0.0, 0.0, 0.09), (-5, 0, -14, -20, 0, -8), (14, 0, 8), {"r": (0.25, 0.16, -8, 14), "l": (-0.27, -0.16, 22, 14)}),
    ((0.0, 0.0, 0.05), (-3, 2, 4, -12, -2, 2), (6, 4, 0), {"r": (0.30, 0.0, -20, 14), "l": (-0.30, 0.02, 20, 14)})]


def minotaur(arm, name="minotaur", more=None):
    """Minotauro: runs with the horns ahead. The ticks are the ones of data/attacks/minotaur_*.tres."""
    motion.STRAIGHT.clear()
    motion.HEEL, motion.BALL = -0.09, 0.22
    mover = motion.Mover(arm)
    takes = takes_of(mover, "minotaur", "gore", "bones")
    brute = takes["minotaur"][1]
    gore = takes["gore"][0]
    box = library.fit(library.read("classes", 1.98)["box_01"], mover)
    jog = library.fit(library.read("algoz", 1.98)["run"], mover, 8.0)
    a, b = jog.place("hips", 10), jog.place("hips", 70)
    turn = math.degrees(math.atan2(b.x - a.x, b.y - a.y))
    charge = [(0, 1), (40, 7), (48, 13), (82, 66), (94, 74), (128, 77)]
    begin = (rot(0, 0, turn) @ jog.place("hips", 1)).y
    carried = lambda f: (rot(0, 0, turn) @ jog.place("hips", motion.through(charge, f))).y - begin
    for style in range(STYLES):
        rest, pose, table = lives(mover, style, HORNED_WAYS[style], brute, 10 + 20 * style, 160 + 10 * style, 8.0)
        library.stride(mover, ["walk_%d" % style], jog, (12, 20, 28)[style], (34, 42), (34, 36, 33)[style], 4.4, 0.6, wide=0.05, sink=0.05)
        sideways(mover, style, pose, table, 34, 2.4, {"lean": -14, "chin": 10, "sink": 0.12, "width": 0.29})
        go = lambda name, take, beats, leave, **more: whole.move(mover, "%s_%d" % (name, style), take, beats, rest, leave=leave, grip=None, **more)
        go("attack_charge", jog, charge, 88, enter=16, turn=turn, travel=carried, gaze=0.3, nod=[(0, 0), (20, -30), (40, -36), (80, -32), (98, -8), (128, 0)])
        go("attack_gore", gore, [(0, 0), (22, 50), (32, 80), (38, 110), (45, 168), (56, 190), (90, 215)], 58, enter=8, nod=[(0, 0), (30, -16), (37, -10), (45, 14), (58, 10), (90, 0)])
        go("attack_punch", box, [(0, 0), (14, 12), (23, 22), (29, 33), (40, 50), (64, 100)], 42, enter=8, share_of=1.3, flat_feet=True)
        go("attack_backhand", gore, [(0, 228), (24, 246), (34, 258), (41, 284), (49, 300), (84, 345)], 54, enter=10)
        go("attack_stomp", brute, [(0, 365), (24, 392), (36, 404), (42, 426), (52, 434), (92, 460)], 60, enter=10)
        roll(mover, style, takes["bones"][0], rest, 40, None)
        shaken(mover, style, pose, table, False)
        if more:
            more(mover, style, rest)
    whole.keep(name)
    limp(mover)


def limp(mover):
    """Hangs from a blade: the arms and the legs only weigh, and it still kicks a little."""
    def poses(frame):
        t = frame / 90.0
        kick = lambda late: math.sin(frame * 0.33 - late) * (1 - 0.7 * t)
        body = {}
        for side, out in (("r", 1), ("l", -1)):
            body["arm_" + side] = (38 + 9 * kick(out), -16 * out, 0)
            body["fore_" + side] = (26 + 10 * kick(1 + out), 0, 0)
        local, shift = mover.pose(rot(-6), mover.at["hips"].copy(), rot(-26 + 4 * kick(0)), rot(-44 + 8 * kick(1.2), 5, 8), {s: (*mover.sole(mover.at["foot_" + s].x, mover.at["foot_" + s].y), 6) for s in "rl"}, body)
        for side, out in (("r", 1), ("l", -1)):
            local["leg_" + side] = rot(16 + 11 * kick(1.5 * out), -5 * out, 0)
            local["shin_" + side] = rot(-26 - 12 * kick(1.5 * out + 1), 0, 0)
            local["foot_" + side] = rot(-24, 0, 0)
        return local, shift
    mover.bake("held", 90, poses, False)


def ember(arm, kind="ember", more=None):
    """Lança-Brasa. 0: the keeper of the coal, with the right hand open beside the hip. 1: the tired one, bent, with long arms hanging.
    2: the proud one, straight, with the arms open behind."""
    motion.STRAIGHT.clear()
    motion.HEEL, motion.BALL = -0.06, 0.19
    mover = motion.Mover(arm)
    stances = [
        ((0.015, 0.0, 0.05), (0.018, 0.010), (-2, 0, -10, -9, 0, -10), (6, 5, 8, 16), {"r": (0.18, -0.12, -22, 10), "l": (-0.18, 0.06, 6, 8)}),
        ((0.0, 0.0, 0.085), (0.026, 0.012), (-6, 3, 4, -24, 5, 2), (14, -9, 2, 18), {"r": (0.19, 0.0, -12, 12), "l": (-0.19, -0.10, 20, 10)}),
        ((-0.02, 0.0, 0.03), (0.014, 0.006), (2, 2, 12, 5, 0, 10), (6, 0, -8, 24), {"r": (0.18, 0.03, -8, 6), "l": (-0.18, -0.12, 22, 8)})]
    arms = [
        {"arm_r": (-8, -20, 0), "fore_r": (62, 0, 0), "hand_r": (10, 0, 0), "arm_l": (4, 10, 0), "fore_l": (18, 0, 0), "hand_l": (4, 0, 0)},
        {"arm_r": (8, -12, 0), "fore_r": (16, 0, 0), "hand_r": (6, 0, 0), "arm_l": (12, 12, 0), "fore_l": (12, 0, 0), "hand_l": (6, 0, 0)},
        {"arm_r": (-20, -24, 0), "fore_r": (26, 0, 0), "hand_r": (-6, 0, 0), "arm_l": (-20, 24, 0), "fore_l": (30, 0, 0), "hand_l": (-6, 0, 0)}]
    breath = [(200, 2, 2.4, 0.3), (180, 2, 4.0, 0.9), (220, 2, 2.0, 0.2)]

    def swing(style, t, much=1.0):
        found = {}
        for side, out in (("r", 1), ("l", -1)):
            now, late, last = (-out * wave(t, d) * much for d in (0.03, 0.12, 0.19))
            if style == 0 and side == "r":
                found.update({"arm_r": (-10 + 7 * now, -20, 0), "fore_r": (62 + 5 * late, 0, 0), "hand_r": (10 - 4 * last, 0, 0)})
            else:
                wide, much_arm, bend, base = ((12, 20, 24, 0), (15, 25, 16, 4), (22, 14, 30, -16))[style]
                found.update({"arm_" + side: (base + much_arm * now, -wide * out, 0), "fore_" + side: (bend + 11 * late, 0, 0), "hand_" + side: (4 + 9 * last, 0, 0)})
        return found
    ways = [{"face": -8}, {"lean": -21, "chin": 13, "bank": 4, "tilt": -7, "sink": 0.115, "twist": 14}, {"lean": 1, "chin": 4, "twist": 7, "sink": 0.085}]
    lame = (0.0, 0.6, 0.0)
    takes = takes_of(mover, "bones")
    flavor = [(0.02, 1.0, 0), (0.035, 1.0, -6), (0.0, 0.95, 0)]

    def reach(i, keys, load, fall, hit, over):
        """The left hand aims at the target while the coal grows."""
        if i == 0:
            keys[load].update({"arm_l": (50, 8, 6), "fore_l": (44, 0, 0)})
            keys[fall].update({"arm_l": (68, 6, 12), "fore_l": (24, 0, 0)})
        keys[hit]["hand_l"] = (0, 0, 0)
    for style in range(STYLES):
        frames, breaths, deep, hang = breath[style]
        motion.stand(mover, "idle_%d" % style, frames, breaths, stances[style], arms[style], deep, hang)
        rest = motion.first(stances[style], arms[style], deep, hang)
        stride(mover, "walk_%d" % style, (38, 40, 40)[style], (0.0, 3.0), {**STEP, **ways[style]}, lambda t: swing(style, t), lame[style])
        for name, sign in (("right", 1), ("left", -1)):
            plan = {**SIDE, **{k: v for k, v in ways[style].items() if k not in ("sink", "twist", "face")}, "bank": ways[style].get("bank", 0) + 3 * sign}
            stride(mover, "%s_%d" % (name, style), 30, (2.0 * sign, 0.0), plan, lambda t: swing(style, t, 0.45), lame[style] * 0.6)
        # the hand of the rest told as a place, so that the throw leaves from there
        blows(mover, style, handed(mover, rest), stances[style], (41, 48, 141), flavor[style], 1.14, reach)
        shaken(mover, style, rest, stances[style], False)
        roll(mover, style, takes["bones"][0], whole.stood(mover, rest, stances[style]), 40, None)
        if more:
            more(mover, style, rest, stances[style])
    whole.keep(kind)
    limp(mover)


# (tick, frame of art/tripo/lunge_moves.glb): he draws the smoke with the chest open, and it all comes out
BREATH = [(0, 170), (32, 214), (47, 246), (58, 280), (86, 340), (124, 380)]
RING = [(0, 170), (36, 210), (50, 236), (59, 256), (84, 320), (123, 380)]


def mage(arm):
    """Mago da Fumaça: walks and throws like the Lança-Brasa, breathes the smoke out with the whole trunk, and folds over himself to vanish."""
    found = []

    def smoke(mover, style, rest, stance):
        if not found:
            found.append(library.fit(library.read("lunge", 1.98).popitem()[1], mover))
        lunge, standing = found[0], whole.stood(mover, rest, stance)
        whole.move(mover, "attack_puff_%d" % style, lunge, BREATH, standing, leave=92, enter=10, grip=None, share_of=0.6, gaze=0.7, nod=[(0, 0), (34, 4), (58, 34), (86, 30), (124, 0)])
        whole.move(mover, "attack_ring_%d" % style, lunge, RING, standing, leave=80, enter=12, grip=None, share_of=0.3, gaze=0.8, nod=[(0, 0), (36, 6), (59, 16), (84, 26), (123, 0)])
        r, l = spots(stance)
        fold = {"base": (0.0, -0.02, 0.17), "hips": (-8, 0, 0), "spine": (-30, 0, 0), "head": (24, 0, 0), "arm_r": (52, 6, 26), "fore_r": (98, 0, 0), "hand_r": (0, 0, 0), "arm_l": (52, -6, -26), "fore_l": (98, 0, 0), "hand_l": (0, 0, 0)}
        wide = {"base": (0.0, 0.0, 0.03), "hips": (0, 0, 0), "spine": (6, 0, 0), "head": (2, 0, 0), "arm_r": (14, -52, 0), "fore_r": (26, 0, 0), "hand_r": (-14, 0, 0), "arm_l": (14, 52, 0), "fore_l": (26, 0, 0), "hand_l": (-14, 0, 0)}
        motion.act(mover, "vanish_%d" % style, {0: rest, 14: fold, 34: fold, 48: wide, 68: rest}, {"r": [(0, *r, 0), (68, *r, 0)], "l": [(0, *l, 0), (68, *l, 0)]}, weight=0.6)
    ember(arm, "mage", smoke)


# (tick, frame): of gore_moves.glb the two fists, and of the stone of the Lutador the tearing, the lifting and the throw
FISTS = [(0, 356), (20, 380), (34, 400), (40, 420), (46, 438), (58, 446), (96, 460)]
STONE = [(0, 24), (14, 58), (24, 74), (36, 98), (50, 130), (60, 147), (70, 163), (78, 172), (84, 177), (98, 180), (126, 184)]


def cyclops(arm):
    """Ciclope: the weight of the Minotauro without the horns, with the two fists on the ground and the stone over the head."""
    found = {}

    def giant(mover, style, rest):
        if not found:
            found["gore"] = takes_of(mover, "gore")["gore"][0]
            more = {name.split()[1]: library.fit(take, mover) for name, take in library.read("support", 1.98).items()}
            sledge = library.fit(library.read("sledge", 1.98).popitem()[1], mover)
            found["stone"] = library.join(library.join(more["big"], 135, more["person"], 32), 165, sledge, 287, 8)
            fists = found["gore"].places
            print("FISTS", [(f, round(fists["hand_r"][f].z, 2), round(fists["hand_l"][f].z, 2), round(fists["hand_r"][f].y - fists["hips"][f].y, 2)) for f in range(346, 461, 6)])
        go = lambda name, take, beats, leave, **more: whole.move(mover, "%s_%d" % (name, style), take, beats, rest, leave=leave, grip=None, **more)
        go("attack_slam", found["gore"], FISTS, 62, enter=10, share_of=1.2)
        go("attack_rock", found["stone"], STONE, 98, enter=10, share_of=0.5)
    minotaur(arm, "cyclops", giant)


def handed(mover, rest):
    """The pose with the right hand told as "blade_r": place of the fist and way of the thumb."""
    hips = rot(*rest["hips"])
    spine = hips @ rot(*rest["spine"])
    side, front, lost = rest["base"]
    base = mover.at["hips"] + Vector((side, front, -lost))
    turn = spine
    at = base + hips @ (mover.at["spine"] - mover.at["hips"]) + spine @ (mover.at["arm_r"] - mover.at["spine"])
    for bone, end in (("arm_r", "fore_r"), ("fore_r", "hand_r")):
        turn = turn @ rot(*rest[bone])
        at = at + turn @ (mover.at[end] - mover.at[bone])
    way = turn @ rot(*rest["hand_r"]) @ Vector((0, 1, 0))
    out = {k: v for k, v in rest.items() if k not in ("arm_r", "fore_r", "hand_r")}
    around = math.degrees(math.atan2(-(at.x - base.x), at.y - base.y))
    out["blade_r"] = (around, math.hypot(at.x - base.x, at.y - base.y), at.z + lost, math.degrees(math.atan2(-way.x, way.y)), math.degrees(math.asin(max(-1.0, min(1.0, way.z)))), 0.0)
    return out
