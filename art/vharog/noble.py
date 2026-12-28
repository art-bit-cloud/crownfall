"""The clips of the noble: thin, upright, everything he does is announced by the point of the lance."""
import math

from motion import curve, ease, wave
from moves import act, keyed, stride, track

PLAIN = {
    "base": (0, 0, 0), "hips": (0, 0, 0), "spine": (0, 0, 0), "chest": (0, 0, 0), "neck": (0, 0, 0), "head": (0, 0, 0), "jaw": 0, "throat": 0,
    "fist": (.5, .2, 1.6), "haft": (0, 88, 0), "slide": 0, "grab": (.75, 0), "lh": 0, "hand": (-.47, .12, 1.32), "palm": (0, -6, 0),
    "pole_r": (.7, -.8, -.3), "pole_l": (.55, -.8, -.4), "bend": 62, "curl_r": 1, "curl_l": .28, "loose": 0, "prop_at": (0, 0, 0), "prop_way": (0, 0, 0),
    "foot_r": (.19, -.14, 0, -14, 0, 10, 0), "foot_l": (.19, .12, 0, 4, 0, 6, 0)}
# standing with the lance beside him, and on guard with the point on the chest of whoever is there
CALM = {"base": (.035, -.045, -.035), "hips": (0, -1.5, -5), "spine": (1.5, 1, 1), "chest": (2.5, .5, -1), "neck": (0, 0, 2), "head": (4, 0, 3),
        "fist": (.50, .20, 1.60), "haft": (0, 88, 0), "slide": -.33, "lh": 0, "hand": (-.47, .13, 1.33), "palm": (6, -6, 0), "curl_l": .28,
        "pole_r": (.8, -.7, -.2), "pole_l": (.6, -.8, -.4)}
CALM_FEET = {"r": (.19, -.14, -14, 0, 10), "l": (.19, .12, 4, 0, 6)}
GUARD = {"base": (.02, -.04, -.115), "hips": (-2, 0, -17), "spine": (-3, 0, -5), "chest": (-4, 0, -10), "neck": (2, 0, 12), "head": (3, 0, 17),
         "fist": (.33, -.10, 1.44), "haft": (5, -4, 0), "slide": .30, "grab": (.62, 0), "lh": 1, "hand": (-.30, .45, 1.40), "palm": (0, 0, 0), "curl_l": 1,
         "pole_r": (.8, -.55, -.35), "pole_l": (.75, -.1, -.8)}
GUARD_FEET = {"r": (.21, -.32, -34, 0, 14), "l": (.14, .34, 2, 0, 6)}


def plus(pose, **more):
    """A pose with some channels moved."""
    out = dict(pose)
    for key, value in more.items():
        if key.startswith("d_"):
            key = key[2:]
            was = out[key] if isinstance(out[key], tuple) else (out[key],)
            value = value if isinstance(value, tuple) else (value,)
            out[key] = tuple(a + b for a, b in zip(was, value))
        else:
            out[key] = value
    return out


def at(frame, place, high=0.0, pitch=None):
    x, y, yaw, p, out = place
    return (frame, x, y, yaw, p if pitch is None else pitch, out, high)


def planted(feet):
    return {"foot_" + s: (feet[s][0], feet[s][1], 0, feet[s][2], feet[s][3], feet[s][4], 0) for s in "rl"}


def idle(body):
    def pose(f):
        t = f / 240
        air = curve([(0, 0), (.40, 1), (.52, .94), (.90, 0), (1, 0)], t)
        late = curve([(0, .02), (.05, 0), (.47, 1), (.60, .92), (.96, .02), (1, .02)], t)
        slow = wave(t, .30)
        bag = max(math.exp(-((f - 100) / 7) ** 2), .8 * math.exp(-((f - 122) / 7) ** 2)) + .12 * air
        return {**CALM, **planted(CALM_FEET),
                "base": (.035 + .007 * slow, -.045, -.035 + .007 * air), "hips": (0, -1.5 + .5 * slow, -5), "spine": (1.5 + .9 * air, 1 - .4 * slow, 1), "chest": (2.5 + 2.0 * late, .5, -1),
                "neck": (-.8 * late, 0, 2), "head": (4 - .6 * late, 0, 3 + 2.2 * curve([(0, 0), (.25, 1), (.55, 1), (.78, -.6), (1, 0)], t)), "throat": bag,
                "fist": (.50 + .005 * slow, .20 + .004 * late, 1.60 + .008 * late), "haft": (.8 * slow, 88 - .5 * late, 0), "hand": (-.47 - .006 * late, .13 + .010 * slow, 1.33 + .010 * late),
                "palm": (6, -6 + 2 * late, 0), "curl_l": .28 + .05 * slow}
    body.make("idle", 240, pose, loop=True)


def guard(body):
    def pose(f):
        t = f / 120
        a, b = wave(t, .2), wave(t, .32)
        return {**GUARD, **planted(GUARD_FEET), "base": (.02 + .008 * wave(t, .1), -.04, -.115 + .010 * a), "spine": (-3 + .5 * a, 0, -5), "chest": (-4 + 1.2 * b, 0, -10),
                "head": (3 - .6 * b, 0, 17), "fist": (.33, -.10 + .004 * a, 1.44 + .011 * b), "haft": (5 + .25 * a, -4 + .4 * wave(t, .45), 0), "throat": .10 + .10 * a}
    body.make("guard", 120, pose, loop=True)


def gait(body, name, ticks, speed, way, share, plan, stance=GUARD, feet=GUARD_FEET, first="l"):
    """Loop of steps. way: (right, ahead). The foot `first` lands at 0 and the other half a loop later."""
    length = speed * ticks / 60
    reach = length * share / 2
    body.way = way

    def pose(f):
        t = f / ticks
        found = {}
        for s, sign in (("r", 1), ("l", -1)):
            late = 0 if s == first else .5
            x, y, yaw, _, out = feet[s]
            land, push = plan["land"], plan["push"]
            along, high, pitch = stride((t - late) % 1, share, reach, plan["lift"], land, push)
            found["foot_" + s] = ((x if "wide" not in plan else plan["wide"]) + way[0] * along * sign, plan["middle"][s] + way[1] * along, high, yaw * plan.get("yaw", 1), pitch, out, 0)
        # over the foot that stands: + is his right
        on = 1 if first == "r" else -1
        side = on * wave(t, share / 2)
        down = wave(t, plan.get("sink_at", .10), 2)
        turn = on * wave(t, 0.0)
        s = stance
        base = (s["base"][0] + plan["sway"] * side, s["base"][1] + plan.get("ahead", 0), s["base"][2] - plan["low"] - plan["bob"] * down)
        out = {**s, **found, "base": base,
               "hips": (s["hips"][0] + plan.get("lean", 0) * .4, s["hips"][1] + plan["drop"] * side, s["hips"][2] * plan.get("face", 1) - plan["twist"] * turn),
               "spine": (s["spine"][0] + plan.get("lean", 0) * .6, s["spine"][1] - plan["drop"] * .7 * side, s["spine"][2] * plan.get("face", 1) + plan["twist"] * .9 * turn),
               "chest": (s["chest"][0] + .6 * down, s["chest"][1], s["chest"][2] * plan.get("face", 1) + plan["twist"] * .6 * wave(t, .04) * on),
               "head": (s["head"][0] - plan.get("lean", 0) * .8, 0, s["head"][2] * plan.get("face", 1)), "neck": (s["neck"][0], 0, s["neck"][2] * plan.get("face", 1)),
               "throat": .12 + .06 * down}
        x, y, z = s["fist"]
        out["fist"] = (x + plan["sway"] * .5 * side + plan.get("fist", (0, 0, 0))[0], y + plan.get("ahead", 0) + plan.get("fist", (0, 0, 0))[1], z - plan["low"] * .6 - plan["bob"] * .45 * wave(t, plan.get("sink_at", .10) + .06, 2) + plan.get("fist", (0, 0, 0))[2])
        out["haft"] = (s["haft"][0] + .4 * side, s["haft"][1] + .35 * down + plan.get("point", 0), s["haft"][2])
        return out
    body.make(name, ticks, pose, loop=True, wind=(way[0] * speed, way[1] * speed), speed=speed)
    body.way = (0, 1)


def turn(body, name, side, stance, feet, ticks, sizes):
    """90 degrees with two supports. side: 1 to his left. The game turns the body with the same curve (TURN in the report), so a sole that
    stands goes the other way here."""
    first, second = ("l", "r") if side > 0 else ("r", "l")
    begin, end = 3, ticks - 3
    angle = lambda f: 90 * ease(begin, end, f)
    lifts = {first: (sizes["leaves"][0] * ticks, sizes["lands"][0] * ticks), second: (sizes["leaves"][1] * ticks, sizes["lands"][1] * ticks)}

    def foot(s, f):
        x, y, yaw, pitch, out = feet[s]
        sign = 1 if s == "r" else -1
        leaves, lands = lifts[s]

        def still(frame, since):
            """Where the sole is seen by the body, when it stands since a moment."""
            a = math.radians(-(angle(frame) - since) * side)
            px, py = x * sign, y
            return (px * math.cos(a) - py * math.sin(a)) * sign, px * math.sin(a) + py * math.cos(a), yaw - (angle(frame) - since) * side * sign
        if f <= leaves:
            return (*still(f, 0)[:2], 0, still(f, 0)[2], 0, out, 0)
        if f >= lands:
            # it lands already turned to where the body will end
            a = still(f, 90)
            return (*a[:2], 0, a[2], 0, out, 0)
        a, b = still(leaves, 0), still(lands, 90)
        t = (f - leaves) / (lands - leaves)
        e = t * t * (3 - 2 * t)
        return (a[0] + (b[0] - a[0]) * e, a[1] + (b[1] - a[1]) * e, sizes["lift"] * math.sin(math.pi * t), a[2] + (b[2] - a[2]) * e, -14 * math.sin(math.pi * min(1, t * 1.6)), out, 0)

    def pose(f):
        t = f / ticks
        ahead = math.sin(math.pi * ease(0, .55, t)) if t < .55 else 0
        lead = curve([(0, 0), (.22, 1), (.6, .5), (1, 0)], t)
        after = curve([(0, 0), (.3, -1), (.62, .25), (.85, .1), (1, 0)], t)
        shift = curve([(0, 0), (lifts[first][0] / ticks, 1), ((lifts[first][1] + lifts[second][0]) / 2 / ticks, 0), ((lifts[second][0] + lifts[second][1]) / 2 / ticks, -1), (1, 0)], t)
        s = stance
        on = side
        return {**s, "foot_r": foot("r", f), "foot_l": foot("l", f),
                "base": (s["base"][0] + sizes["shift"] * shift * on, s["base"][1], s["base"][2] - sizes["sink"] * math.sin(math.pi * t)),
                "hips": (s["hips"][0], s["hips"][1] + 2 * shift * on, s["hips"][2] + sizes["hips"] * after * on), "chest": (s["chest"][0], s["chest"][1], s["chest"][2] + sizes["chest"] * lead * on),
                "neck": (s["neck"][0], 0, s["neck"][2] + sizes["head"] * .4 * lead * on), "head": (s["head"][0], 0, s["head"][2] + sizes["head"] * .6 * lead * on),
                "haft": (s["haft"][0] + sizes["weapon"] * after * on, s["haft"][1], s["haft"][2]),
                "fist": (s["fist"][0], s["fist"][1], s["fist"][2])}
    body.make(name, ticks, pose, events={"turn": [begin, end]})


def clips(body):
    idle(body)
    guard(body)
    middle = {"r": -.10, "l": .12}
    gait(body, "walk", 60, 1.8, (0, 1), .56, {"middle": middle, "lift": .10, "land": 14, "push": -30, "sway": .030, "low": .030, "bob": .014, "drop": 2.5, "twist": 5, "lean": -2.5, "face": .8, "yaw": .5, "wide": .13})
    gait(body, "back", 60, 1.4, (0, -1), .58, {"middle": middle, "lift": .08, "land": -16, "push": -4, "sway": .030, "low": .025, "bob": .012, "drop": 2.0, "twist": 3, "lean": 1.5, "face": .9, "yaw": .6, "wide": .15}, first="r")
    for name, x, first in (("right", 1, "r"), ("left", -1, "l")):
        gait(body, name, 42, 1.25, (x, 0), .54, {"middle": {"r": -.20, "l": .20}, "lift": .07, "land": -3, "push": -8, "sway": .015, "low": .045, "bob": .010, "drop": 1.5, "twist": 1.5, "yaw": .7, "wide": .34, "sink_at": .12}, first=first)
    gait(body, "run", 42, 3.4, (0, 1), .40, {"middle": {"r": -.06, "l": .04}, "lift": .24, "land": 10, "push": -44, "sway": .018, "low": .070, "bob": .030, "drop": 4, "twist": 9, "lean": -13, "face": .55, "yaw": .3, "wide": .11, "ahead": .06,
                                              "fist": (.02, .02, -.04), "point": -2})
    sizes = {"leaves": (.10, .52), "lands": (.48, .92), "lift": .09, "shift": .035, "sink": .02, "hips": 8, "chest": 10, "head": 20, "weapon": 4}
    turn(body, "turn_l", 1, GUARD, GUARD_FEET, 28, sizes)
    turn(body, "turn_r", -1, GUARD, GUARD_FEET, 28, sizes)

    r, l, cr, cl = GUARD_FEET["r"], GUARD_FEET["l"], CALM_FEET["r"], CALM_FEET["l"]
    act(body, "notice", 36, {
        0: CALM,
        # the eyes and the head go first
        8: {"neck": (0, 0, 6), "head": (1, 0, 9), "chest": (3, .5, -1), "spine": (1.5, 1, 1), "hips": (0, -1.5, -5), "base": (.05, -.05, -.045), "jaw": 0},
        16: {"lh": 0, "hand": (-.36, .46, 1.40), "palm": (-10, 10, 0), "curl_l": .15, "fist": (.50, .16, 1.60), "haft": (0, 74, 0), "slide": -.20},
        23: {"lh": .85, "curl_l": .6, "fist": (.42, .02, 1.52), "haft": (4, 28, 0), "slide": .12, "base": (.03, -.05, -.10), "chest": (-1, 0, -10)},
        30: {**plus(GUARD, d_haft=(0, -2.5, 0), d_base=(0, 0, -.012))}, 36: GUARD},
        [at(0, cr), at(20, cr), at(31, r, .05)], [at(0, cl), at(5, cl), at(17, l, .07)])

    # --- thrust: 32 + 6 + 30 ---
    act(body, "thrust", 68, {
        0: GUARD,
        15: {**plus(GUARD, base=(.05, -.17, -.20), hips=(-1, 1, -26), spine=(1, 0, -9), chest=(1, 0, -16), neck=(2, 0, 18), head=(2, 0, 25)), "fist": (.36, -.52, 1.52), "haft": (6, -4, 0), "slide": .52, "grab": (.92, 0)},
        27: {"base": (.055, -.20, -.22), "hips": (-1, 1, -28), "spine": (2, 0, -10), "chest": (2, 0, -18), "neck": (2, 0, 19), "head": (2, 0, 27), "fist": (.35, -.57, 1.51), "haft": (6, -4, 0), "slide": .60, "grab": (.95, 0), "lh": 1, "curl_l": 1, "hand": (-.36, .55, 1.44), "palm": (0, 0, 0)},
        33: {"base": (-.02, .34, -.29), "hips": (-7, 0, 16), "spine": (-7, 0, 10), "chest": (-6, 0, 16), "neck": (4, 0, -14), "head": (8, 0, -20), "fist": (.16, 1.14, 1.50), "haft": (4, -5, 0), "slide": .60, "grab": (.42, 0), "lh": 0, "hand": (-.52, -.10, 1.42), "palm": (30, -30, 0), "curl_l": .15},
        38: {"base": (-.02, .37, -.30), "hips": (-7, 0, 18), "spine": (-8, 0, 11), "chest": (-6, 0, 17), "fist": (.15, 1.18, 1.49), "haft": (4, -5, 0), "lh": 0, "hand": (-.56, -.20, 1.38), "palm": (35, -34, 0), "curl_l": .1, "head": (8, 0, -22)},
        # the point comes back before the foot
        50: {"base": (.0, .20, -.23), "hips": (-3, 0, -4), "spine": (-4, 0, -2), "chest": (-3, 0, -4), "neck": (3, 0, 4), "head": (4, 0, 4), "fist": (.32, .10, 1.47), "haft": (5, -7, 0), "slide": .45, "grab": (.62, 0), "lh": .25, "hand": (-.42, .46, 1.38), "palm": (0, -5, 0), "curl_l": .3},
        58: {"lh": 1, "curl_l": 1},
        68: GUARD},
        [at(0, r), at(26, r), (33, .20, -.34, -40, -26, 12, 0), (44, .20, -.34, -40, -20, 12, 0), at(56, r, 0)],
        [at(0, l), at(17, l), (31, .10, .86, 0, 0, 4, .13), (47, .10, .86, 0, 0, 4, 0), at(63, l, .06)], events={"contact": 33})

    # --- lunge: 53 + 16 + 46, 5 m that the game moves ---
    act(body, "lunge", 115, {
        0: GUARD,
        20: {"base": (.05, -.16, -.27), "hips": (-8, 0, -26), "spine": (-9, 0, -6), "chest": (-6, 0, -12), "neck": (6, 0, 14), "head": (14, 0, 26), "fist": (.38, -.36, 1.20), "haft": (6, -9, 0), "slide": .50, "grab": (.80, 0)},
        44: {"base": (.06, -.24, -.40), "hips": (-14, 0, -30), "spine": (-12, 0, -8), "chest": (-8, 0, -14), "neck": (10, 0, 16), "head": (20, 0, 30), "fist": (.38, -.52, 1.06), "haft": (6, -5, 0), "slide": .55, "grab": (.86, 0), "throat": .2},
        50: {"base": (.05, -.20, -.41), "fist": (.38, -.53, 1.05), "haft": (6, -4, 0), "hips": (-14, 0, -29)},
        55: {"base": (0, .14, -.24), "hips": (-20, 0, -4), "spine": (-14, 0, 2), "chest": (-9, 0, 4), "neck": (12, 0, 0), "head": (24, 0, -2), "fist": (.28, .40, 1.28), "haft": (5, -2, 0), "slide": .60, "grab": (.62, 0)},
        68: {"base": (0, .20, -.26), "hips": (-19, 0, 2), "spine": (-13, 0, 4), "fist": (.26, .52, 1.27), "haft": (5, -2, 0), "slide": .60, "grab": (.42, 0), "head": (23, 0, -6)},
        78: {"base": (.02, -.12, -.42), "hips": (4, 0, -10), "spine": (-4, 0, -4), "chest": (-6, 0, -8), "neck": (4, 0, 8), "head": (6, 0, 12), "fist": (.34, .06, 1.16), "haft": (10, 4, 0), "slide": .48, "grab": (.48, 0)},
        90: {"base": (.02, -.06, -.34), "hips": (0, 0, -14), "spine": (-7, 0, -5), "chest": (-7, 0, -10), "fist": (.35, -.04, 1.20), "haft": (6, -8, 0), "slide": .38, "grab": (.52, 0), "neck": (4, 0, 10), "head": (6, 0, 15)},
        115: GUARD},
        [at(0, r), at(7, r), (19, .24, -.62, -36, 0, 22, .06), (50, .24, -.62, -36, -10, 24, 0), (54, .20, -.70, -20, -40, 10, .02, .05), (69, .12, .10, -6, -10, 6, .16, .05), (76, .20, -.42, -30, 0, 16, .10), at(104, (.20, -.42, -30, 0, 16)), at(113, r, .04)],
        [at(0, l), at(51, l), (57, .12, .72, 0, 6, 4, .14, .06), (66, .12, .78, 0, 10, 4, .06, .05), (71, .13, .62, 0, 8, 6, .05), (78, .14, .46, 2, 0, 8, 0), at(94, (.14, .46, 2, 0, 8)), at(103, l, .04)], events={"contact": 54, "air": [52, 72]})

    # --- parry: 25 + 10 + 42 ---
    act(body, "parry", 77, {
        0: GUARD,
        12: {"base": (.02, -.10, -.20), "hips": (-1, 0, -10), "spine": (-1, 0, -2), "chest": (0, 0, -4), "neck": (2, 0, 6), "head": (4, 0, 9), "fist": (.52, .22, 1.52), "haft": (42, 10, 0), "slide": .10, "grab": (.80, 0)},
        22: {"base": (.0, -.06, -.17), "hips": (0, 0, -4), "spine": (2, 0, 0), "chest": (3, 0, 0), "neck": (0, 0, 2), "head": (0, 0, 2), "fist": (.52, .52, 1.80), "haft": (84, 9, 0), "slide": .0, "grab": (.98, 0), "pole_r": (.9, -.4, -.5), "pole_l": (.9, -.3, -.5)},
        27: {"base": (.0, -.03, -.19), "fist": (.52, .58, 1.82), "haft": (88, 8, 0), "spine": (1, 0, 0)},
        36: {"base": (.0, -.03, -.19), "fist": (.52, .57, 1.81), "haft": (88, 8, 0), "slide": .0, "grab": (.98, 0), "spine": (1, 0, 0), "chest": (3, 0, 0)},
        # nothing came: the lance is heavy, and the flank stays open
        48: {"base": (.05, -.02, -.24), "hips": (-4, 3, -6), "spine": (-9, 3, -4), "chest": (-8, 2, -4), "neck": (4, 0, 4), "head": (6, 0, 8), "fist": (.52, .26, 1.30), "haft": (46, -12, 0), "slide": .12, "grab": (.62, 0)},
        60: {"base": (.05, -.03, -.21), "hips": (-3, 2, -12), "spine": (-7, 2, -5), "chest": (-7, 1, -8), "fist": (.42, .02, 1.32), "haft": (20, -10, 0), "slide": .24, "grab": (.55, 0), "neck": (3, 0, 9), "head": (5, 0, 14)},
        77: GUARD},
        [at(0, r), at(10, r), (20, .26, -.24, -26, 0, 14, .05), (56, .26, -.24, -26, 0, 14, 0), at(68, r, .04)],
        [at(0, l), at(4, l), (15, .20, .26, 4, 0, 10, .05), (62, .20, .26, 4, 0, 10, 0), at(73, l, .04)], events={"contact": 26})
    # the answer with the end of the handle: a warning of 18, a blow of 4
    act(body, "riposte", 50, {
        0: {**GUARD, "base": (.0, -.03, -.19), "hips": (0, 0, -4), "spine": (1, 0, 0), "chest": (3, 0, 0), "neck": (0, 0, 2), "head": (0, 0, 2), "fist": (.52, .57, 1.81), "haft": (88, 8, 0), "slide": .0, "grab": (.98, 0), "pole_r": (.9, -.4, -.5), "pole_l": (.9, -.3, -.5)},
        13: {"base": (.06, -.14, -.24), "hips": (-2, 0, -30), "spine": (0, 0, -12), "chest": (2, 0, -20), "neck": (2, 0, 24), "head": (3, 0, 34), "fist": (.62, -.16, 1.52), "haft": (128, 12, 0), "slide": -.15, "grab": (.80, 0)},
        17: {"base": (.06, -.15, -.25), "fist": (.62, -.20, 1.51), "haft": (130, 12, 0), "hips": (-2, 0, -31)},
        20: {"base": (-.03, .16, -.25), "hips": (-6, 0, 24), "spine": (-6, 0, 14), "chest": (-4, 0, 20), "neck": (3, 0, -20), "head": (6, 0, -30), "fist": (.14, .74, 1.46), "haft": (196, 8, 0), "slide": -.35, "grab": (.55, 0)},
        25: {"base": (-.03, .18, -.26), "fist": (.10, .76, 1.45), "haft": (202, 8, 0), "hips": (-6, 0, 27), "chest": (-4, 0, 22), "slide": -.35},
        38: {"base": (.0, .04, -.18), "hips": (-3, 0, -4), "spine": (-4, 0, 0), "chest": (-3, 0, -2), "neck": (3, 0, 4), "head": (4, 0, 6), "fist": (.36, .22, 1.46), "haft": (95, 6, 0), "slide": -.10, "grab": (.70, 0)},
        50: GUARD},
        [(0, .26, -.24, -26, 0, 14, 0), (14, .26, -.24, -26, 0, 14, 0), (20, .26, -.24, -26, -24, 14, 0), (30, .26, -.24, -26, -10, 14, 0), at(46, r, .04)],
        [(0, .20, .26, 4, 0, 10, 0), (12, .20, .26, 4, 0, 10, 0), (19, .16, .56, 0, 0, 6, .06), (32, .16, .56, 0, 0, 6, 0), at(43, l, .04)], events={"contact": 19})

    # --- toxic seed: 44 + 1 + 37 ---
    act(body, "seed", 82, {
        0: GUARD,
        15: {"base": (.05, -.10, -.32), "hips": (-8, 2, -26), "spine": (-10, 2, -10), "chest": (-8, 0, -14), "neck": (8, 0, 18), "head": (12, 0, 28), "fist": (.48, -.12, 1.02), "haft": (-34, -26, 0), "slide": .30, "lh": 0, "hand": (-.54, .34, 1.36), "palm": (15, -10, 0), "curl_l": .1},
        22: {"base": (.05, -.06, -.36), "hips": (-9, 2, -26), "spine": (-13, 2, -10), "chest": (-9, 0, -15), "fist": (.50, -.06, .98), "haft": (-38, -27, 0), "slide": .30, "head": (16, 0, 30)},
        # the point scrapes the ground across
        36: {"base": (.0, .02, -.36), "hips": (-9, 0, -4), "spine": (-13, 0, 0), "chest": (-9, 0, 0), "neck": (8, 0, 2), "head": (14, 0, 4), "fist": (.40, .16, .98), "haft": (2, -27.5, 0), "slide": .30, "lh": 0, "hand": (-.62, .18, 1.28), "palm": (30, -20, 0)},
        45: {"base": (-.01, .10, -.20), "hips": (0, -1, 12), "spine": (2, 0, 6), "chest": (4, 0, 10), "neck": (0, 0, -8), "head": (2, 0, -14), "fist": (.32, .40, 1.50), "haft": (10, 24, 0), "slide": .34, "hand": (-.58, -.12, 1.44), "palm": (40, -30, 0)},
        54: {"base": (-.01, .11, -.17), "hips": (1, -1, 15), "chest": (5, 0, 13), "fist": (.32, .40, 1.62), "haft": (16, 40, 0), "lh": 0, "head": (2, 0, -17), "spine": (3, 0, 7)},
        66: {"base": (.01, .02, -.16), "hips": (-2, 0, -6), "spine": (-3, 0, -1), "chest": (-2, 0, -3), "fist": (.34, .06, 1.46), "haft": (8, 6, 0), "slide": .32, "lh": .7, "hand": (-.38, .42, 1.42), "palm": (0, 0, 0), "curl_l": .6, "neck": (2, 0, 6), "head": (3, 0, 9)},
        82: GUARD},
        [at(0, r), at(38, r), (46, .21, -.32, -38, -18, 14, 0), (56, .21, -.32, -38, -14, 14, 0), at(66, r)],
        [at(0, l), at(5, l), (17, .20, .44, 4, 0, 14, .06), (60, .20, .44, 4, 0, 14, 0), at(73, l, .04)], events={"contact": 45, "scrape": [20, 36]})

    # --- blows taken ---
    act(body, "hurt", 20, {
        0: GUARD, 5: plus(GUARD, d_base=(.03, -.10, -.03), d_spine=(7, 3, -4), d_chest=(8, 4, -6), d_head=(-7, 0, 6), d_fist=(.02, -.10, .02), d_haft=(3, 9, 0)),
        11: plus(GUARD, d_base=(.02, -.07, -.03), d_chest=(1, 1, -1)), 20: GUARD},
        [at(0, r), at(20, r)], [at(0, l), at(20, l)])
    act(body, "broken", 96, {
        0: GUARD,
        10: {"base": (.05, -.16, -.20), "hips": (6, 3, -20), "spine": (10, 3, -6), "chest": (9, 3, -10), "neck": (-4, 0, 8), "head": (-8, 0, 10), "fist": (.52, .10, 1.55), "haft": (-10, 38, 0), "slide": -.05, "lh": 0, "hand": (-.52, .42, 1.50), "palm": (-20, 0, 0), "curl_l": .1},
        # leans on the lance
        26: {"base": (.10, -.02, -.44), "hips": (-12, 4, -10), "spine": (-14, 3, 0), "chest": (-14, 2, 4), "neck": (-6, 0, 0), "head": (-10, 0, 0), "fist": (.44, .42, 1.48), "haft": (150, 84, 0), "slide": -.20, "lh": 0, "hand": (-.34, .30, 1.02), "palm": (-30, -20, 0), "curl_l": .4},
        44: {"base": (.11, -.01, -.47), "hips": (-13, 4, -10), "spine": (-16, 3, 0), "chest": (-16, 2, 4), "fist": (.44, .42, 1.45), "haft": (150, 84, 0), "slide": -.19},
        62: {"base": (.10, -.01, -.44), "spine": (-14, 3, 0), "chest": (-13, 2, 4), "neck": (-4, 0, 2), "head": (-6, 0, 4), "fist": (.44, .42, 1.48), "haft": (150, 85, 0), "slide": -.20, "lh": 0, "hand": (-.34, .30, 1.06)},
        80: {"base": (.05, -.04, -.18), "hips": (-3, 1, -14), "spine": (-4, 0, -3), "chest": (-5, 0, -6), "neck": (2, 0, 9), "head": (2, 0, 13), "fist": (.42, .12, 1.52), "haft": (20, 40, 0), "slide": .05, "lh": .6, "curl_l": .7},
        96: {**GUARD}},
        [at(0, r), at(5, r), (17, .24, -.46, -30, 0, 20, .05), (70, .24, -.46, -30, 0, 20, 0), at(84, r, .05)], [at(0, l), at(18, l), at(80, l), at(96, l)])

    # --- the change: the lance goes into the mud, the palm to the clasp, and the body gives in ---
    act(body, "burst", 93, {
        0: GUARD,
        12: {"base": (.02, -.06, -.06), "hips": (2, 0, -10), "spine": (3, 0, -3), "chest": (4, 0, -5), "neck": (0, 0, 6), "head": (0, 0, 9), "fist": (.52, .34, 1.98), "haft": (160, 82, 0), "slide": -.36, "lh": 0, "hand": (-.30, .52, 1.62), "palm": (-60, 20, 0), "curl_l": .2, "pole_l": (.9, -.1, -.5)},
        20: {"base": (.03, .0, -.17), "hips": (-6, 0, -6), "spine": (-7, 0, -2), "chest": (-6, 0, -2), "neck": (4, 0, 3), "head": (6, 0, 5), "fist": (.50, .40, 1.52), "haft": (160, 84, 0), "slide": -.42},
        33: {"base": (.03, -.01, -.16), "hips": (-4, 0, -5), "spine": (-5, 0, -2), "chest": (-5, 0, 0), "neck": (0, 0, 2), "head": (-6, 0, 2), "hand": (-.03, .43, 1.98), "palm": (-88, 26, 0), "curl_l": .08, "lh": 0, "fist": (.50, .40, 1.53), "haft": (160, 84, 0)},
        52: {"base": (.03, .02, -.42), "hips": (-12, 0, -4), "spine": (-12, 2, 2), "chest": (-12, 2, 4), "neck": (-4, 0, 0), "head": (-10, 3, 0), "hand": (-.05, .55, 1.62), "palm": (-88, 20, 0), "curl_l": .5, "pole_l": (1, .1, -.2), "pole_r": (1, -.2, .1), "fist": (.52, .42, 1.44), "slide": -.40, "throat": .4},
        62: {"base": (.02, .04, -.52), "hips": (-14, 0, -4), "spine": (-15, -2, 0), "chest": (-15, -2, 0), "neck": (-6, 0, 0), "head": (-14, -4, 0), "hand": (-.06, .60, 1.48), "throat": .7, "jaw": 4},
        # the chest opens
        76: {"base": (.0, .02, -.40), "hips": (2, 0, -2), "spine": (12, 0, 0), "chest": (16, 0, 0), "neck": (8, 0, 0), "head": (16, 0, 0), "hand": (-.42, .42, 1.80), "palm": (-40, 30, 0), "curl_l": 0, "throat": 1.2, "jaw": 10, "fist": (.54, .40, 1.50)},
        93: {"base": (.0, .02, -.44), "spine": (14, 0, 0), "chest": (19, 0, 0), "head": (20, 0, 0), "hand": (-.52, .36, 1.86), "throat": 1.4, "jaw": 12, "fist": (.54, .40, 1.48)}},
        [at(0, r), at(6, r), (18, .24, -.24, -20, 0, 26, .06), at(93, (.24, -.24, -20, 0, 30))], [at(0, l), at(20, l), at(93, l)], events={"contact": 20, "flash": 75})
    # only if a single blow takes all that is left before the change
    act(body, "fall", 100, {
        0: GUARD,
        12: {"base": (.04, -.18, -.18), "hips": (8, 3, -16), "spine": (12, 2, -4), "chest": (12, 2, -8), "neck": (-4, 0, 6), "head": (-10, 0, 6), "fist": (.50, .16, 1.52), "haft": (-20, 40, 0), "lh": 0, "hand": (-.50, .36, 1.46), "curl_l": .1},
        34: {"base": (.03, -.02, -.86), "hips": (-8, 2, -10), "spine": (-8, 2, 0), "chest": (-8, 0, 0), "neck": (-6, 0, 0), "head": (-14, 0, 0), "fist": (.44, .40, 1.10), "haft": (150, 80, 0), "slide": -.05, "hand": (-.42, .36, .90)},
        50: {"base": (.02, .06, -.90), "hips": (-20, 0, -4), "spine": (-14, 0, 0), "chest": (-14, 0, 0), "fist": (.46, .56, .92), "haft": (150, 74, 0), "hand": (-.36, .62, .60), "loose": 0, "curl_r": 1},
        58: {"loose": 1, "curl_r": .2, "prop_at": (.62, .80, .80), "prop_way": (100, 60, 0)},
        72: {"base": (.0, .30, -1.32), "hips": (-74, 0, 4), "spine": (-6, 0, 0), "chest": (-4, 0, 0), "neck": (6, 0, 6), "head": (10, 0, 14), "fist": (.52, 1.12, .20), "haft": (20, 0, 0), "hand": (-.44, 1.14, .16), "palm": (-60, 0, 0), "prop_at": (.95, .75, .06), "prop_way": (60, 0, 0)},
        80: {"base": (.0, .31, -1.35), "hips": (-79, 0, 5), "chest": (-3, 0, 0), "fist": (.52, 1.14, .13), "hand": (-.44, 1.16, .12), "prop_at": (.98, .76, .06), "prop_way": (57, 0, 0)},
        100: {"base": (.0, .31, -1.35), "hips": (-79, 0, 5), "prop_at": (.98, .76, .06), "prop_way": (57, 0, 0), "loose": 1}},
        [at(0, r), at(8, r), (30, .22, -.72, -10, -62, 18, .04), (54, .22, -.72, -10, -62, 18, 0), (72, .20, -.98, -6, -72, 8, .02), at(100, (.20, -.98, -6, -72, 8))],
        [at(0, l), at(14, l), (36, .20, -.56, 0, -60, 16, .06), (54, .20, -.56, 0, -60, 16, 0), (72, .22, -.94, 0, -72, 8, .02), at(100, (.22, -.94, 0, -72, 8))], events={"contact": 72})
