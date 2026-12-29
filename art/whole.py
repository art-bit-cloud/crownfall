"""Whole movements of the library of Tripo for the common enemies: hips, trunk, legs and the two arms come from there, bone by bone.
By hand only: the weapon in the fist, the clock (which frame there is on screen at each tick) and the way back to the own stance.
What the body travels leaves the clip and goes to the game, tick by tick (AttackData.path), so that a foot on the ground stays there."""
import json
import math
import os

from mathutils import Matrix, Quaternion, Vector

import library
import motion

PATHS = {}
WRIST = math.radians(48.0)


def stood(mover, pose, stance):
    """The first pose of a clip made by hand, as the movements of the library tell it: (Stance, feet, knees, arms by hand)."""
    hips = motion.rot(*pose["hips"])
    chest = hips @ motion.rot(*pose["spine"])
    head = chest @ motion.rot(*pose["head"])
    side, front, lost = pose["base"]
    feet = {s: mover.sole(x, y, 0.0, turn) for s, (x, y, turn, out) in stance[4].items()}
    arms = {bone: value for bone, value in mover.settled(pose).items() if bone.startswith(("arm", "fore", "hand", "grip"))}
    return library.Stance(hips.to_quaternion(), chest.to_quaternion(), head.to_quaternion(), {}, Vector((side, front, -lost)), {}), feet, {s: v[3] for s, v in stance[4].items()}, arms


def at_rest(mover, still):
    """What library.still() returned, for move() and for the clips made by hand: (stood, pose of motion.act)."""
    stance, ground, knees = still[:3]
    chest, head, hips = (getattr(stance, n).to_matrix() for n in ("chest", "head", "hips"))
    degrees = lambda m: tuple(math.degrees(a) for a in m.to_euler())
    arms = {}
    for s in "rl":
        straight = [motion.STRAIGHT.get(part + s, motion.IDENTITY) for part in ("arm_", "fore_", "hand_")]
        over, under, fist = (stance.limbs.get(part + s, stance.limbs["fore_" + s]).to_matrix() @ turn.transposed() for part, turn in zip(("arm_", "fore_", "hand_"), straight))
        arms.update({"arm_" + s: degrees(chest.transposed() @ over), "fore_" + s: degrees(over.transposed() @ under), "hand_" + s: degrees(under.transposed() @ fist)})
    pose = {**arms, "base": (stance.base.x, stance.base.y, -stance.base.z), "hips": degrees(hips), "spine": degrees(hips.transposed() @ chest), "head": degrees(chest.transposed() @ head)}
    plain = library.Stance(stance.hips, stance.chest, stance.head, {}, stance.base, {})
    return (plain, ground, knees, arms), pose


def smooth(track, wide):
    """Weighted mean of the neighbours."""
    out = []
    for i in range(len(track)):
        total, weight = track[0] * 0.0, 0.0
        for j in range(-wide, wide + 1):
            w = 1 + math.cos(math.pi * j / (wide + 1))
            total = total + track[min(max(i + j, 0), len(track) - 1)] * w
            weight += w
        out.append(total / weight)
    return out


def move(mover, name, take, beats, rest, turn=0.0, enter=6, leave=None, grip=((0, 40),), travel=None, share_of=1.0, low=None, back=0.0, arms=None, open_by=0.0, twin=None, clasp=None, gaze=0.0, nod=None, points=None, flat_feet=False):
    """beats: [(tick here, frame there)]. rest: stood(), where it begins and ends. turn: degrees that make it face the enemy.
    leave: the tick in which it starts to go back to the stance. grip: [(tick, degrees between the blade and the forearm)], or nothing without a weapon.
    travel: function of the tick to the metres that the game carries the body. Without it the movement decides, and PATHS keeps it.
    share_of: how much of the way there is done here. low: least height of the hips, for who rolls. back: metres that the body stays behind.
    arms: (take, beats) of another movement that moves the arms, seen from the chest. open_by: degrees that the arms open more to the sides.
    twin: "l" or "r", the arm that the other one copies in the mirror.
    clasp: (place of the right wrist, [(tick, share)]): the two hands close on somebody. gaze: how much of the head looks straight ahead.
    nod: [(tick, degrees)] that the trunk bends more, ahead when negative; the head bends with it.
    points: where the weapon of the right hand points in the world, for who does not strike with it.
    flat_feet: the soles stay on the floor as in the stance, for a movement that came with the feet turned."""
    length = beats[-1][0]
    leave = length if leave is None else leave
    spin = motion.rot(0, 0, turn)
    whole = spin.to_quaternion()
    stance, still_feet, still_knees, still_arms = rest
    there = [motion.through(beats, min(max(f, 0), length)) for f in range(length + 1)]
    place = lambda n, f: spin @ take.place(n, there[min(max(f, 0), length)])
    hips = [place("hips", f) for f in range(length + 1)]
    # the two feet of the first frame go to the middle of the two of the stance
    middle = (place("foot_r", 0) + place("foot_l", 0)) / 2
    goal = (still_feet["r"][0] + still_feet["l"][0]) / 2
    shift = Vector((goal.x - middle.x, goal.y - middle.y - back, 0))
    if travel:
        path = [travel(f) for f in range(length + 1)]
    else:
        raw = [(p.y - hips[0].y) * share_of for p in hips]
        path = [0.0]
        for f, y in enumerate(smooth(raw, 5)[1:], 1):
            path.append(max(path[-1], y) if f <= leave else path[-1])
        PATHS[name.rsplit("_", 1)[0]] = [round(y, 3) for y in path]
    ahead_there = [(p.y - hips[0].y) for p in hips]
    drift = [path[f] - ahead_there[f] if share_of != 1.0 and not travel else 0.0 for f in range(length + 1)]
    aside = [hips[f].x + shift.x for f in range(length + 1)]
    fists = [place("hand_r", f) for f in range(length + 1)]
    leans = []
    for f in range(length + 1):
        speed = (fists[min(f + 2, length)] - fists[max(f - 2, 0)]) * 15
        leans.append(-speed + Vector((0, 0, 0.7)))
    leans = smooth(leans, 4)

    def local_point(n, f):
        return place(n, f) + shift + Vector((0, drift[f] - path[f], 0))

    def weapon(f, fore):
        """The blade in the fist: opened from the forearm, against the way of the hand."""
        second = (fore @ (motion.STRAIGHT.get("fore_r", motion.IDENTITY) @ (mover.at["hand_r"] - mover.at["fore_r"]))).normalized()
        lean = leans[f]
        lean = lean - second * lean.dot(second)
        lean.normalize()
        opened = math.radians(motion.through(list(grip), f))
        points = second * math.cos(opened) + lean * math.sin(opened)
        blade = library.aim(points, (-lean).cross(points))
        points = blade @ Vector((0, 1, 0))
        ahead = second * math.sin(opened) - lean * math.cos(opened)
        fist = Matrix((points.cross(-ahead), points, -ahead)).transposed()
        local = (fore.transposed() @ fist).to_quaternion()
        axis = (motion.STRAIGHT.get("fore_r", motion.IDENTITY) @ (mover.at["hand_r"] - mover.at["fore_r"])).normalized()
        twist = 2 * math.atan2(Vector((local.x, local.y, local.z)).dot(axis), local.w)
        twist = (twist + math.pi) % math.tau - math.pi
        fore = fore @ Matrix.Rotation(twist * 0.6, 3, axis)
        local = (fore.transposed() @ fist).to_quaternion()
        if local.w < 0:
            local.negate()
        fist = fore @ Quaternion().slerp(local, min(1.0, WRIST / max(local.angle, 1e-4))).to_matrix()
        return fore, fist, blade

    def poses(f):
        at = there[f]
        now = library.moment(take, at)
        turns = {n: whole @ q for n, q in (("hips", now.hips), ("chest", now.chest), ("head", now.head.slerp(Quaternion(), gaze)))}
        if nod:
            bent = motion.rot(motion.through(nod, f)).to_quaternion()
            turns["chest"], turns["head"] = bent @ turns["chest"], bent @ turns["head"]
        base = local_point("hips", f) - mover.at["hips"]
        entered, gone = motion.ease(0, enter, f) if enter else 1.0, motion.ease(leave, length, f) if leave < length else 0.0
        share = min(entered, 1 - gone)
        body = stance.to(library.Stance(turns["hips"], turns["chest"], turns["head"], {}, base, {}), share)
        base = mover.at["hips"] + body.base
        if low is not None:
            # who goes over the head: nothing of the trunk under the floor
            hip, chest_at, head_at = body.hips.to_matrix(), body.chest.to_matrix(), body.head.to_matrix()
            spine = base + hip @ (mover.at["spine"] - mover.at["hips"])
            neck = spine + chest_at @ (mover.at["head"] - mover.at["spine"])
            under_all = min([neck.z - low * 0.8, (neck + head_at @ Vector((0, 0.03, 0.28))).z - low * 0.35, base.z - low] +
                            [(spine + chest_at @ (mover.at["arm_" + s] - mover.at["spine"])).z - low * 0.8 for s in "rl"])
            base.z += max(-under_all, 0.0)
        feet = {}
        half = (length - leave) * 0.55
        for i, s in enumerate("lr"):
            ankle, foot = local_point("foot_" + s, f), (whole @ take.turn("foot_" + s, at)).to_matrix()
            if flat_feet:
                foot = still_feet[s][1]
                ankle.z += still_feet[s][0].z - min(place("foot_" + n, g).z for n in "rl" for g in range(0, length + 1, 4))
            ankle.z -= min(min(e.z for e in library.edges(ankle, foot, mover.high)), 0.0)
            home, flat = still_feet[s]
            begin = leave + i * (length - leave - half)
            done = motion.ease(begin, begin + half, f) if leave < length else 0.0
            mine = min(entered, 1 - done)
            far = min((ankle - home).length * 0.25, 0.07)
            up = far * math.sin(math.pi * (done if done > 0 else entered))
            foot = flat.to_quaternion().slerp(foot.to_quaternion(), mine).to_matrix() @ motion.rot(-120 * up)
            # the knee looks to where it looks there
            hip, knee, down = (local_point(n + s, f) for n in ("hip_", "knee_", "foot_"))
            way = (down - hip).normalized()
            bend = knee - hip
            bend = bend - way * bend.dot(way)
            out = -still_knees[s] if s == "r" else still_knees[s]
            usual = body.hips.to_matrix() @ motion.rot(0, 0, out) @ Vector((0, 1, 0))
            front = usual.normalized().lerp(bend.normalized(), mine * min(bend.length / 0.08, 1.0)) if bend.length > 1e-3 else usual
            feet[s] = (home.lerp(ankle, mine) + Vector((0, 0, up)), foot, front)
        local, shifted = mover.pose(body.hips.to_matrix(), base, body.chest.to_matrix(), body.head.to_matrix(), feet, still_arms)
        chest = turns["chest"].to_matrix()
        limbs = now.limbs
        if arms:
            other = library.moment(arms[0], motion.through(arms[1], f))
            carry = now.chest @ other.chest.inverted()
            limbs = {n: carry @ q for n, q in other.limbs.items()}
        if twin:
            flip = lambda q: Quaternion((q.w, q.x, -q.y, -q.z))
            other = "r" if twin == "l" else "l"
            limbs = dict(limbs)
            for part in ("arm_", "fore_", "hand_"):
                if part + twin in limbs:
                    limbs[part + other] = now.chest @ flip(now.chest.inverted() @ limbs[part + twin])
        if open_by:
            limbs = {n: now.chest @ motion.rot(0, open_by * (-1 if n.endswith("r") else 1), 0).to_quaternion() @ now.chest.inverted() @ q for n, q in limbs.items()}
        if clasp:
            closed = min(max(motion.through(clasp[1], f), 0.0), 1.0)
            spine = base + body.hips.to_matrix() @ (mover.at["spine"] - mover.at["hips"])
            limbs = {n: whole @ q for n, q in limbs.items()}
            for s, side in (("r", 1), ("l", -1)):
                shoulder = spine + body.chest.to_matrix() @ (mover.at["arm_" + s] - mover.at["spine"])
                rest_over, rest_under = mover.at["fore_" + s] - mover.at["arm_" + s], mover.at["hand_" + s] - mover.at["fore_" + s]
                a, b = rest_over.length, rest_under.length
                to = Vector((clasp[0][0] * side, *clasp[0][1:])) - shoulder
                far = min(to.length, (a + b) * 0.985)
                to.normalize()
                pole = Vector((0.75 * side, -0.1, -0.6))
                pole = (pole - to * pole.dot(to)).normalized()
                along = (a * a + far * far - b * b) / (2 * far)
                elbow = to * along + pole * math.sqrt(max(a * a - along * along, 0.0))
                for part, rest_way, goes in (("arm_", rest_over, elbow), ("fore_", rest_under, to * far - elbow)):
                    old = limbs[part + s]
                    new = (old @ rest_way).rotation_difference(goes) @ old
                    if part == "fore_" and "hand_" + s in limbs:
                        limbs["hand_" + s] = limbs["hand_" + s].slerp(new, closed)
                    limbs[part + s] = old.slerp(new, closed)
            limbs = {n: whole.inverted() @ q for n, q in limbs.items()}
        for s in "rl":
            straight = [motion.STRAIGHT.get(part + s, motion.IDENTITY) for part in ("arm_", "fore_", "hand_")]
            over, under = ((whole @ limbs[part + s]).to_matrix() for part in ("arm_", "fore_"))
            fist = (whole @ limbs["hand_" + s]).to_matrix() if "hand_" + s in limbs else under
            over, under, fist = over @ straight[0].transposed(), under @ straight[1].transposed(), fist @ straight[2].transposed()
            goal = {}
            if s == "r" and grip:
                under, fist, blade = weapon(f, under)
                goal["grip_r"] = fist.transposed() @ blade
            if s == "r" and points:
                goal["grip_r"] = fist.transposed() @ library.aim(Vector(points), Vector((1, 0, 0)))
            goal.update({"arm_" + s: chest.transposed() @ over, "fore_" + s: over.transposed() @ under, "hand_" + s: under.transposed() @ fist})
            for bone, value in goal.items():
                own = local.get(bone, motion.IDENTITY).to_quaternion()
                value = value.to_quaternion()
                if own.dot(value) < 0:
                    value.negate()
                local[bone] = own.slerp(value, share).to_matrix()
        return local, shifted
    mover.bake(name, length, poses, False)


def keep(name):
    """What the bodies travel, for art/paths.py."""
    with open(os.path.join(library.SOURCES, name + "_paths.json"), "w") as f:
        json.dump(PATHS, f)
