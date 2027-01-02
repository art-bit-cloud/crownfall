"""Movements of the library of Tripo on the skeleton of the game.
The model goes to Tripo, gets a skeleton there (tripo_rig_model), takes the presets (tripo_retarget_model) and comes back with all of them in
one file (tripo_export_model with animations): art/tripo/<name>_moves.glb. Only the turns and the places are read from it: the skin,
the weights and the bones of the game stay the ones of art/heroes.py.
The feet are the first thing decided, as in motion.py: on the ground they go back exactly at the speed of the clip."""
import math
import os

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

import motion

SOURCES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tripo")
# our bone: the one there that shows how it turns
SAME = {"hips": "Pelvis", "spine": "Spine02", "head": "Head", "arm_r": "R_Upperarm", "fore_r": "R_Forearm", "hand_r": "R_Hand", "foot_r": "R_Foot",
        "arm_l": "L_Upperarm", "fore_l": "L_Forearm", "hand_l": "L_Hand", "foot_l": "L_Foot"}
PLACES = {"hips": "Pelvis", "foot_r": "R_Foot", "foot_l": "L_Foot", "toe_r": "R_ToeBase", "toe_l": "L_ToeBase", "knee_r": "R_Calf", "knee_l": "L_Calf", "hip_r": "R_Thigh", "hip_l": "L_Thigh",
          "elbow_r": "R_Forearm", "elbow_l": "L_Forearm", "hand_r": "R_Hand", "hand_l": "L_Hand", "shoulder_r": "R_Upperarm", "shoulder_l": "L_Upperarm"}


class Take:
    """One movement: how each bone turned from the rest pose and where the joints are, facing +Y, in metres of our body, 60 times in a second."""

    def __init__(self, frames, turns, places, rest):
        self.frames, self.turns, self.places, self.rest = frames, turns, places, rest

    def turn(self, name, at):
        a, b, s = self._around(at)
        return self.turns[name][a].slerp(self.turns[name][b], s)

    def place(self, name, at):
        a, b, s = self._around(at)
        return self.places[name][a].lerp(self.places[name][b], s)

    def _around(self, at):
        at = min(max(at, 0.0), self.frames)
        a = int(math.floor(at))
        return a, min(a + 1, self.frames), at - a


def read(name, height):
    """{movement: Take}. The scene stays as it was."""
    scene = bpy.context.scene
    before, known = set(bpy.data.objects), set(bpy.data.actions)
    active = bpy.context.view_layer.objects.active
    bpy.ops.import_scene.gltf(filepath=os.path.join(SOURCES, name + "_moves.glb"))
    fresh = [o for o in bpy.data.objects if o not in before]
    arm = next(o for o in fresh if o.type == "ARMATURE")
    skin = [np.array([o.matrix_world @ v.co for v in o.data.vertices]) for o in fresh if o.type == "MESH" and not o.name.startswith("Ico")]
    low, high = min(p[:, 2].min() for p in skin), max(p[:, 2].max() for p in skin)
    middle = (min(p[:, 0].min() for p in skin) + max(p[:, 0].max() for p in skin)) / 2
    k = height / (high - low)
    # there he looks at -Y
    back = Matrix.Rotation(math.pi, 3, "Z")
    world = arm.matrix_world

    def point(v):
        v = world @ v
        return back @ (Vector((v.x - middle, v.y, v.z - low)) * k)
    spin = back @ world.to_3x3().normalized()
    rest = {ours: point(arm.data.bones[theirs].head_local) for ours, theirs in PLACES.items()}
    still = {ours: (spin @ arm.data.bones[theirs].matrix_local.to_3x3()).normalized() for ours, theirs in SAME.items()}
    takes = {}
    for action in [a for a in bpy.data.actions if a not in known]:
        arm.animation_data.action = action
        arm.animation_data.action_slot = action.slots[0]
        frames = round(action.frame_range[1])
        turns, places = {n: [] for n in SAME}, {n: [] for n in PLACES}
        for frame in range(frames + 1):
            scene.frame_set(frame)
            for ours, theirs in SAME.items():
                q = ((spin @ arm.pose.bones[theirs].matrix.to_3x3()).normalized() @ still[ours].transposed()).to_quaternion()
                if turns[ours] and turns[ours][-1].dot(q) < 0:
                    q.negate()
                turns[ours].append(q)
            for ours, theirs in PLACES.items():
                places[ours].append(point(arm.pose.bones[theirs].head))
        takes[action.name] = Take(frames, turns, places, rest)
    for o in fresh:
        bpy.data.objects.remove(o)
    for action in [a for a in bpy.data.actions if a not in known]:
        bpy.data.actions.remove(action)
    bpy.context.view_layer.objects.active = active
    scene.frame_set(0)
    return takes


def fit(take, mover, room=0.0):
    """The same movement for another body. The turns count from a rest pose, so the arms, that each body has open in its own way, first go to
    where they were there. The places grow with the legs, and the feet keep the width that they had there.
    room: degrees that the arms leave the body, for what hangs at the hips."""
    at, rest = mover.at, take.rest
    k = ((at["leg_r"] - at["shin_r"]).length + (at["shin_r"] - at["foot_r"]).length) / ((rest["hip_r"] - rest["knee_r"]).length + (rest["knee_r"] - rest["foot_r"]).length)
    turns = {n: take.turns[n] for n in ("hips", "spine", "head", "foot_r", "foot_l")}
    for s in "rl":
        for bone, end, a, b in (("arm_", "fore_", "shoulder_", "elbow_"), ("fore_", "hand_", "elbow_", "hand_")):
            opened = (at[end + s] - at[bone + s]).rotation_difference(rest[b + s] - rest[a + s])
            aside = motion.rot(0, room if s == "l" else -room, 0).to_quaternion()
            turns[bone + s] = [chest @ aside @ chest.inverted() @ q @ opened for q, chest in zip(take.turns[bone + s], take.turns["spine"])]
            for before, after in zip(turns[bone + s], turns[bone + s][1:]):
                if before.dot(after) < 0:
                    after.negate()
    centre = at["hips"].y - rest["hips"].y * k
    places, still = {}, {}
    for n, track in take.places.items():
        high = at[n].z - rest[n].z * k if n in at else 0.0
        places[n] = [Vector((p.x * k, p.y * k + centre, p.z * k + high)) for p in track]
        still[n] = at[n].copy() if n in ("hips", "foot_r", "foot_l") else rest[n] * k
    return Take(take.frames, turns, places, still)


class Stance:
    """One moment, in the terms of Mover.pose(). Feet: {side: (ankle, turn)}."""

    def __init__(self, hips, chest, head, limbs, base, feet):
        self.hips, self.chest, self.head, self.limbs, self.base, self.feet = hips, chest, head, limbs, base, feet

    def to(self, other, s):
        return Stance(self.hips.slerp(other.hips, s), self.chest.slerp(other.chest, s), self.head.slerp(other.head, s),
                      {n: q.slerp(other.limbs[n], s) for n, q in self.limbs.items()}, self.base.lerp(other.base, s),
                      {side: (at.lerp(other.feet[side][0], s), turn.slerp(other.feet[side][1], s)) for side, (at, turn) in self.feet.items()})


def wrist(fore, hand, way, most=22.0):
    """The hand follows the forearm: only the part that bends the wrist stays, and little of it. The skeleton there may read a closed fist
    turned around, and the turn would wring the skin of the wrist."""
    local = fore.inverted() @ hand
    if local.w < 0:
        local.negate()
    along = Vector((local.x, local.y, local.z)).dot(way)
    twist = Quaternion((local.w, *(way * along)))
    bend = local if twist.magnitude < 1e-4 else local @ twist.normalized().inverted()
    if bend.w < 0:
        bend.negate()
    return fore @ Quaternion().slerp(bend, min(1.0, math.radians(most) / max(bend.angle, 1e-4)))


def mirrored(take):
    """The same movement to the other side."""
    other = lambda n: n[:-1] + {"r": "l", "l": "r"}[n[-1]] if n.endswith(("_r", "_l")) else n
    across = lambda v: Vector((-v.x, v.y, v.z))
    return Take(take.frames, {other(n): [Quaternion((q.w, q.x, -q.y, -q.z)) for q in all_of] for n, all_of in take.turns.items()},
                {other(n): [across(v) for v in all_of] for n, all_of in take.places.items()}, {other(n): across(v) for n, v in take.rest.items()})


def moment(take, at, speed=0.0, middle=0.0):
    """speed: metres in a frame that the body travels there, which here stay out."""
    here = Vector((middle, speed * at, 0))
    # a leg of our skeleton begins a little higher: what counts is how far the ankle went from where it rests
    limbs = {n: take.turn(n, at) for n in take.turns if n.startswith(("arm", "fore"))}
    for s in "rl" if "hand_r" in take.turns else "":
        limbs["hand_" + s] = wrist(limbs["fore_" + s], take.turn("hand_" + s, at), (take.rest["hand_" + s] - take.rest["elbow_" + s]).normalized())
    return Stance(take.turn("hips", at), take.turn("spine", at), take.turn("head", at), limbs,
                  take.place("hips", at) - take.rest["hips"] - here,
                  {s: (take.place("foot_" + s, at) - take.rest["foot_" + s] - here, take.turn("foot_" + s, at)) for s in "rl"})


def apply(mover, stance, feet, knees, led=None):
    """The local turns of every bone. feet: {side: (ankle in the model, turn)}. led: arms that do not follow the movement, as Mover.pose() takes
    them, because they hold a weapon."""
    hips, chest, head = stance.hips.to_matrix(), stance.chest.to_matrix(), stance.head.to_matrix()
    degrees = lambda m: tuple(math.degrees(a) for a in m.to_euler())
    straight = lambda n: motion.STRAIGHT.get(n, motion.IDENTITY)
    arms = {}
    for s in "rl":
        arm, fore = (stance.limbs[part + s].to_matrix() for part in ("arm_", "fore_"))
        arms["arm_" + s] = degrees(chest.transposed() @ arm @ straight("arm_" + s).transposed())
        arms["fore_" + s] = degrees(straight("arm_" + s) @ arm.transposed() @ fore @ straight("fore_" + s).transposed())
        if "hand_" + s in stance.limbs:
            hand = stance.limbs["hand_" + s].to_matrix()
            arms["hand_" + s] = degrees(straight("fore_" + s) @ fore.transposed() @ hand @ straight("hand_" + s).transposed())
    arms.update(led or {})
    base = mover.at["hips"] + stance.base
    if arms.get("shaft", (0.0,))[0] > 0.99:
        at, blade = placed(mover, base, arms["blade_r"])
        arms["blade_r"] = held(mover, base, within(mover, base, stance, at, blade), blade)
    return mover.pose(hips, base, chest, head, {s: (at, turn, knees[s]) for s, (at, turn) in feet.items()}, arms)


def arms_of(stance):
    """The arms of a moment in degrees from the chest, as motion.stand() and the led arms take them."""
    chest = stance.chest.to_matrix()
    straight = lambda n: motion.STRAIGHT.get(n, motion.IDENTITY)
    degrees = lambda m: tuple(math.degrees(a) for a in m.to_euler())
    arms = {}
    for s in "rl":
        arm, fore = (stance.limbs[part + s].to_matrix() for part in ("arm_", "fore_"))
        arms["arm_" + s] = degrees(chest.transposed() @ arm @ straight("arm_" + s).transposed())
        arms["fore_" + s] = degrees(straight("arm_" + s) @ arm.transposed() @ fore @ straight("fore_" + s).transposed())
        arms["hand_" + s] = (0.0, 0.0, 0.0)
    return arms


def with_arms(stance, arms):
    """The same moment with these arms: the way back of arms_of()."""
    straight = lambda n: motion.STRAIGHT.get(n, motion.IDENTITY)
    chest, limbs = stance.chest.to_matrix(), {}
    for s in "rl":
        arm = chest @ motion.rot(*arms["arm_" + s]) @ straight("arm_" + s)
        limbs["arm_" + s] = arm.to_quaternion()
        limbs["fore_" + s] = (arm @ straight("arm_" + s).transposed() @ motion.rot(*arms["fore_" + s]) @ straight("fore_" + s)).to_quaternion()
    return Stance(stance.hips, stance.chest, stance.head, limbs, stance.base, stance.feet)


def in_place(take, first, last):
    """The same take with the hips always over the same spot between two frames: for a dash, that the code of the game carries."""
    from copy import copy
    found = copy(take)
    start = take.places["hips"][first]
    gone = [take.places["hips"][min(max(f, first), last)] - start for f in range(len(take.places["hips"]))]
    found.places = {n: [p - Vector((g.x, g.y, 0)) for p, g in zip(row, gone)] for n, row in take.places.items()}
    return found


def join(first, until, second, start, over=12):
    """Goes on from a frame of one take into a frame of another, over the same spot, and melts them for some frames.
    A frame f of the second one is then until + f - start."""
    shift = first.places["hips"][until] - second.places["hips"][start]
    shift = Vector((shift.x, shift.y, 0))
    length = until + second.frames - start
    turns, places = {}, {}
    share = lambda f: motion.ease(0.0, 1.0, min((f - until) / over, 1.0))
    for n in first.turns:
        turns[n] = [first.turns[n][f] if f <= until else first.turns[n][min(f, first.frames)].slerp(second.turns[n][start + f - until], share(f)) for f in range(length + 1)]
    for n in first.places:
        places[n] = [first.places[n][f] if f <= until else first.places[n][min(f, first.frames)].lerp(second.places[n][start + f - until] + shift, share(f)) for f in range(length + 1)]
    return Take(length, turns, places, first.rest)


def knees_of(take, first, last):
    """How far the knees look to the outside, measured where they are bent."""
    found = {}
    for s, out in (("r", 1), ("l", -1)):
        total, weight = 0.0, 0.0
        for f in range(int(first), int(last) + 1):
            hip, knee, ankle = (take.places[n + s][f] for n in ("hip_", "knee_", "foot_"))
            way = (ankle - hip).normalized()
            bend = knee - hip - way * (knee - hip).dot(way)
            bend = take.turns["hips"][f].to_matrix().transposed() @ bend
            if bend.length > 0.04:
                total += math.degrees(math.atan2(bend.x * out, max(bend.y, 0.01))) * bend.length
                weight += bend.length
        found[s] = min(max(total / weight if weight else 5.0, -4.0), 16.0)
    return found


def period_of(take, low, high, start):
    """The length of one stride: where the pose comes back."""
    speed = take.places["hips"][-1].y / take.frames
    best = None
    for p in range(low, high + 1):
        cost = 0.0
        for f in range(start, min(take.frames - p, start + p) + 1):
            for n in ("foot_r", "foot_l"):
                a, b = take.places[n][f] - take.places["hips"][f], take.places[n][f + p] - take.places["hips"][f + p]
                cost += (a - b).length
        cost /= min(take.frames - p, start + p) - start + 1
        if best is None or cost < best[0]:
            best = (cost, p)
    return best[1]


def edges(ankle, turn, high):
    """The heel and the point of the boot."""
    return [ankle + turn @ Vector((0, y, -high)) for y in (motion.HEEL, motion.BALL)]


def stride(mover, names, take, start, cycle, frames, speed, lands, wide=0.0, sink=0.0, led=None, steady=0.0, lowers=False):
    """Walk or run in place, at `speed` metres in a second in `frames`. lands: share of the clip where the left foot touches the ground.
    led: function of the share of the stride, 0 when the right foot touches the ground, to the arms that hold a weapon.
    steady: how much of the turning of the trunk goes away.
    lowers: the soles go down to the floor first, for longer legs than the ones of the movement."""
    period = period_of(take, *cycle, start)
    travel = (take.places["hips"][start + period] - take.places["hips"][start]).y / period
    middle = sum(take.places["hips"][f].x for f in range(start, start + period)) / period
    longer = speed * frames / 60.0 / (travel * period)
    knees = knees_of(take, start, start + period)
    window = 0.22
    raw = []
    for i in range(frames):
        u = i / frames
        now = moment(take, start + u * period, travel, middle)
        if u > 1 - window:
            now = now.to(moment(take, start + (u - 1) * period, travel, middle), motion.ease(1 - window, 1, u))
        raw.append(now)
    if steady:
        usual = {n: mean([getattr(p, n) for p in raw]) for n in ("chest", "head")}
        for p in raw:
            for n, middle_turn in usual.items():
                setattr(p, n, getattr(p, n).slerp(middle_turn, steady * (1.0 if n == "chest" else 0.5)))
    centre = sum(p.base.y for p in raw) / frames
    for p in raw:
        p.base = p.base - Vector((0, centre, sink))
    pace = speed / 60.0
    feet = {}
    for s, out in (("r", 1), ("l", -1)):
        rest = mover.at["foot_" + s]
        track = []
        for p in raw:
            at, turn = p.feet[s]
            track.append((Vector((rest.x + at.x + wide * out, rest.y + (at.y - centre) * longer, rest.z + at.z)), turn.to_matrix()))
        if lowers:
            floor = min(e.z for at, turn in track for e in edges(at, turn, mover.high))
            track = [(at - Vector((0, 0, floor)), turn) for at, turn in track]
        # on the ground: the lowest edge is near it and goes back about as fast as the floor
        down, slip = [], []
        for i in range(frames):
            now, after = edges(*track[i], mover.high), edges(*track[(i + 1) % frames], mover.high)
            k = min((0, 1), key=lambda e: now[e].z + after[e].z)
            move = after[k] - now[k]
            down.append(now[k].z < 0.045 and abs(move.y + pace) < pace * 0.55)
            slip.append(Vector((move.x, move.y + pace, 0)))
        first = next(i for i in range(frames) if down[i] and not any(down[(i - j) % frames] for j in range(1, 5)))
        order = [(first + j) % frames for j in range(frames)]
        length = max(j for j, i in enumerate(order) if down[i]) + 1
        off, lost = [Vector()] * frames, Vector()
        for j in range(length):
            off[order[j]] = lost
            lost = lost - slip[order[j]]
        last = off[order[length - 1]]
        for j in range(length, frames):
            off[order[j]] = last * (1 - motion.ease(length - 1, frames, j))
        # half of the correction before and half after, so that the foot stays under the body
        half = last / 2
        fixed = []
        for j in range(frames):
            i = order[j]
            at, turn = track[i]
            at = at + off[i] - half
            low = min(e.z for e in edges(at, turn, mover.high))
            grip = 1.0 if j < length else max(1 - (j - length + 1) / 2.0, 1 - (frames - j) / 2.0, 0.0)
            fixed.append((at - Vector((0, 0, low if low < 0 else low * grip)), turn))
        feet[s] = [fixed[(i - first) % frames] for i in range(frames)]
        print("INFO %s %s: on the ground %d of %d frames, corrected %.3f m, lands at %.2f" % (names[0], s, length, frames, last.length, first / frames))
        if s == "l":
            touch = first / frames
    print("INFO %s: %.2f m/s there, stride of %d frames, %.2f times longer" % (names[0], travel * 60, period, longer))

    def poses(share):
        i = round((share - lands + touch) % 1.0 * frames) % frames
        return apply(mover, raw[i], {s: feet[s][i] for s in "rl"}, knees, led((share - lands + 0.5) % 1.0) if led else None)
    for name in names:
        mover.bake(name, frames, poses)


def still(mover, name, take, first, last, feet, window=40, base=(0, 0, 0), around=None, led=None, sunk=None):
    """Standing on feet that do not leave their place. feet: {side: (x, y, turn, knee out)}. Returns the first pose.
    around: the Stance that takes the place of the middle pose, so that only the life of the movement comes. led: function of the share to arms.
    sunk: function of the share to the metres that the hips go down."""
    frames = last - first
    middle = sum((take.places["foot_r"][f] + take.places["foot_l"][f]).x for f in range(first, last)) / 2 / frames
    ours = (feet["r"][0] + feet["l"][0]) / 2
    ground = {s: mover.sole(x, y, 0.0, turn) for s, (x, y, turn, out) in feet.items()}
    knees = {s: value[3] for s, value in feet.items()}

    def at(i):
        now = moment(take, first + i)
        if i > frames - window:
            now = now.to(moment(take, first + i - frames), motion.ease(frames - window, frames, i))
        now.base = now.base + Vector((ours - middle, 0, -sunk(i / frames) if sunk else 0)) + Vector(base)
        return now
    if around:
        poses = [at(i) for i in range(frames)]
        usual = {n: mean([getattr(p, n) for p in poses]).inverted() for n in ("hips", "chest", "head")}
        centre = sum((p.base for p in poses), Vector()) / frames
        plain = at

        def at(i):
            now = plain(i)
            for n, back in usual.items():
                setattr(now, n, getattr(now, n) @ back @ getattr(around, n))
            now.base = now.base - centre + around.base
            return now
    arms = led or (lambda share: None)
    mover.bake(name, frames, lambda share: apply(mover, at(round(share * frames)), ground, knees, arms(share)))
    return at(0), ground, knees, arms(0.0)


def aim(points, across):
    """The turn of a weapon that points to `points`, with the edge ahead when it falls around `across`, the axis to the right."""
    points = points.normalized()
    across = (across - points * across.dot(points)).normalized()
    return Matrix((across, points, across.cross(points))).transposed()


def held(mover, base, at, blade):
    """The place and the turn of a weapon in the world, told as the "blade_r" of Mover.armed()."""
    points = blade @ Vector((0, 1, 0))
    yaw, pitch = math.atan2(-points.x, points.y), math.asin(min(max(points.z, -1.0), 1.0))
    left = (motion.rot(0, 0, math.degrees(yaw)) @ motion.rot(math.degrees(pitch))).transposed() @ blade
    side, front = at.x - base.x, at.y - base.y
    return (math.degrees(math.atan2(-side, front)), math.hypot(side, front), at.z + mover.at["hips"].z - base.z,
            math.degrees(yaw), math.degrees(pitch), math.degrees(math.atan2(left[0][2], left[0][0])))


def placed(mover, base, blade_r):
    """The opposite of held()."""
    around, far, high, yaw, pitch, roll = blade_r
    at = Vector((base.x - math.sin(math.radians(around)) * far, base.y + math.cos(math.radians(around)) * far, high - mover.at["hips"].z + base.z))
    return at, motion.rot(0, 0, yaw) @ motion.rot(pitch) @ motion.rot(0, roll)


# the shaft stays this far from the middle of the trunk, in front of it
CLEAR = 0.20


def within(mover, base, chest, at, blade, sides="rl"):
    """The nearest place for the weapon where the arms get to the shaft."""
    spine = base + chest.hips @ (mover.at["spine"] - mover.at["hips"])
    neck = spine + chest.chest @ (mover.at["head"] - mover.at["spine"])
    ahead = chest.chest @ Vector((0, 1, 0))
    for _ in range(40):
        if sides == "rl":
            # the end of the shaft passes in front of the trunk
            for along in (0.0, mover.handle / 2, mover.handle + 0.08):
                point = at - blade @ Vector((0, along, 0))
                share = min(max((point - spine).dot(neck - spine) / (neck - spine).length_squared, 0.0), 1.0)
                off = point - spine.lerp(neck, share)
                front, side = off.dot(ahead), off.dot(chest.chest @ Vector((1, 0, 0)))
                need = CLEAR * math.sqrt(max(1 - (side / (CLEAR * 1.5)) ** 2, 0.0))
                if front < need:
                    at = at + ahead * (need - front) * 0.6
        for s in sides:
            along = mover.handle if s == "l" and "r" in sides else 0.0
            arm, fore, hand = (mover.at[part + s] for part in ("arm_", "fore_", "hand_"))
            shoulder = spine + chest.chest @ (arm - mover.at["spine"])
            way = at - blade @ Vector((0, along, 0)) - shoulder
            most = (fore - arm).length + (hand - fore).length + 0.03
            if way.length > most:
                at = at - way * (1 - most / way.length)
    return at


def strike(mover, name, take, beats, shaft, stood, spot, turn=0.0, advance=(0.4, 18), enter=5, leave=30, gaze=0.4, step=("l", "r"), wide=0, alone=False, begin=None, steps=None, until=28, weight=None, drop=0.0, pair=None, rise=None, tuck=(0.0, 0.0), around=None, coil=None, settled=1.0, bare=False):
    """A blow with the whole movement of the library: hips, trunk, steps and the way of the two hands. Ours is only the weapon between the hands.
    beats: [(frame of ours, frame there)]. shaft: [(frame, pitch up, yaw to the left, lean of the plane of the cut, metres that the arms stretch ahead)], past 90 it is behind the head.
    stood: (Stance, feet, knees, arms) where it begins and ends. spot: (frame there, side, front): where the hips are then.
    turn: degrees that the whole movement turns to face the enemy. gaze: how much the head rises to look ahead. step: the feet that go back, in order.
    wide: a cut that goes around instead of falling, 1 to the right and -1 to the left. alone: the weapon goes at the end of the right arm, on the
    line of the two open arms, and the left hand follows its own movement: then shaft tells degrees added to that line.
    begin: what another strike returned, where this one starts. steps: {side: (first, last frame in the air)}, for a movement that stays in its
    place there while the code of the game carries the hero here. Returns the pose of the frame `until`.
    weight: [(frame, metres that the hips go down, degrees that the trunk leans ahead)], added to the movement.
    drop: metres that the hands go lower than there.
    pair: one blade in each hand, each one in the line of its own arm, with the edge to where it goes: shaft is then
    [(frame, degrees that the points rise, metres that the arms stretch more, degrees that the points open)], and pair the length of the blades.
    rise: height of a jump at a frame, and tuck: metres that the left and the right foot fold more in the middle of it.
    around: (metres ahead of the chest, metres under the neck): the two hands stay there and the weapon turns with the body, for a whole turn.
    coil: [(frame, degrees that the hips turn more to the left, and the chest)], when the body has to pull more than there; the arms go with the chest.
    bare: nothing in the hands. The arms are the ones of the library, turned with the chest when there is coil or weight.
    settled: how much of the way back to `stood` is done at the end. The game does the rest without hurry."""
    kept = {}
    length = beats[-1][0]
    spin = motion.rot(0, 0, turn)
    whole = spin.to_quaternion()
    there, side, front = spot
    centre = take.place("hips", there)
    centre = Vector((centre.x, centre.y, 0))
    knees = knees_of(take, min(b[1] for b in beats), max(b[1] for b in beats))

    def world(point, moved):
        return spin @ (point - centre) + Vector((side, front - moved, 0))

    def armed(frame, s):
        """Where the hand is there and where its blade points."""
        at = motion.through(beats, min(max(frame, 0), length))
        hand, elbow, shoulder = (world(take.place(n + s, at), 0.0) for n in ("hand_", "elbow_", "shoulder_"))
        rise, more, out = (motion.through([(key[0], (*key, 0)[i]) for key in shaft], min(max(frame, 0), length)) for i in (1, 2, 3))
        points = motion.rot(0, 0, out if s == "l" else -out) @ (hand - elbow).normalized()
        points = (points + Vector((0, 0, math.sin(math.radians(rise))))).normalized()
        return hand + (hand - shoulder).normalized() * more, points

    def edge(frame, s):
        total = Vector((0, 0, -0.0005))
        for f in range(frame - 3, frame + 7):
            (a, p), (b, q) = armed(f - 0.5, s), armed(f + 0.5, s)
            go = b + q * pair - a - p * pair
            total += go * go.length_squared / (1 + 0.12 * abs(f - frame))
        return total

    def poses(frame):
        at = motion.through(beats, frame)
        carried = advance[0] * min(frame / advance[1], 1.0)
        moved = 0.0 if steps else carried - advance[0]
        now = moment(take, at)
        now.hips, now.chest, now.head = (whole @ q for q in (now.hips, now.chest, now.head))
        down, bow = (motion.through([(key[0], key[i]) for key in weight], frame) for i in (1, 2)) if weight else (0.0, 0.0)
        now.hips, now.chest = motion.rot(-bow * 0.4).to_quaternion() @ now.hips, motion.rot(-bow).to_quaternion() @ now.chest
        if coil:
            pull, wring = (motion.through([(key[0], key[i]) for key in coil], frame) for i in (1, 2))
            now.hips, now.chest = motion.rot(0, 0, pull).to_quaternion() @ now.hips, motion.rot(0, 0, wring).to_quaternion() @ now.chest
        now.head = now.head.slerp(whole.slerp(Quaternion(), 0.5), gaze)
        now.limbs = {n: whole @ q for n, q in now.limbs.items()}
        if bare:
            carry = now.chest @ (whole @ moment(take, at).chest).inverted()
            now.limbs = {n: carry @ q for n, q in now.limbs.items()}
        up_there = rise(frame) if rise else 0.0
        now.base = world(take.place("hips", at), moved) - mover.at["hips"] - Vector((0, 0, down - up_there))
        entered = motion.ease(0, enter, frame)
        share = min(entered, 1 - motion.ease(leave, length, frame) * settled)
        stand, stand_feet, stand_knees, stand_arms = begin if begin and entered < 1 else stood
        feet = {}
        for i, s in enumerate(step):
            ankle, foot = world(take.place("foot_" + s, at), moved), (whole @ take.turn("foot_" + s, at)).to_matrix()
            low = min(e.z for e in edges(ankle, foot, mover.high))
            ankle.z -= min(low, 0.0)
            if up_there:
                fold = tuck[0 if s == "l" else 1] * min(up_there * 2.5, 1.0)
                ankle.z += up_there + fold
                ankle.y -= fold * 0.7
                foot = motion.rot(-110 * fold) @ foot
            rest, flat = stand_feet[s]
            half = (length - leave) * 0.55
            back = motion.ease(leave + i * (length - leave - half), leave + i * (length - leave - half) + half, frame)
            mine = min(entered, 1 - back)
            up = 0.05 * math.sin(math.pi * back)
            # what is on the ground stays behind while the code of the game carries him
            gone = back
            if steps:
                gone = motion.ease(*steps[s], frame)
                up += 0.09 * math.sin(math.pi * gone)
                ankle = ankle + Vector((0, advance[0] * gone - carried, 0))
            rest = rest + Vector((0, advance[0] * gone - carried, 0))
            feet[s] = (rest.lerp(ankle, mine) + Vector((0, 0, up)), flat.to_quaternion().slerp(foot.to_quaternion(), mine).to_matrix() @ motion.rot(-120 * up))
        mixed = stand.to(Stance(now.hips, now.chest, now.head, {n: now.limbs[n] for n in stand.limbs}, now.base, {s: now.feet[s] for s in stand.feet}), share)
        base = mover.at["hips"] + mixed.base
        bent = {s: stand_knees[s] + (knees[s] - stand_knees[s]) * share for s in "rl"}
        if bare:
            arms = {}
        elif pair:
            arms = {}
            for s in "rl":
                hold, points = armed(frame, s)
                hold = hold - Vector((0, moved, down + drop))
                blade = aim(points, edge(frame, s).cross(points))
                first, still_blade = placed(mover, mover.at["hips"] + stand.base, stand_arms["blade_" + s])
                blade = still_blade.to_quaternion().slerp(blade.to_quaternion(), share).to_matrix()
                arms["blade_" + s] = held(mover, base, within(mover, base, mixed, first.lerp(hold, share), blade, s), blade)
        else:
            hands = world((take.place("hand_r", at) + take.place("hand_l", at)) / 2, moved)
            if coil:
                pole = world(take.place("hips", at), moved)
                hands = pole + motion.rot(0, 0, wring) @ (hands - pole)
            pitch, yaw, lean, push = (motion.through([(key[0], key[i]) for key in shaft], frame) for i in (1, 2, 3, 4))
            if alone:
                line = spin @ (take.place("hand_r", at) - take.place("hand_l", at))
                yaw += math.degrees(math.atan2(-line.x, line.y))
            if around:
                ahead = now.chest @ Vector((0, 1, 0))
                yaw += math.degrees(math.atan2(-ahead.x, ahead.y))
            heading = motion.rot(0, 0, yaw)
            # the edge looks to where the weapon goes
            across = Vector((math.sin(math.radians(lean)), 0, wide * math.cos(math.radians(lean)))) if wide else motion.rot(0, lean) @ Vector((1, 0, 0))
            blade = aim(heading @ motion.rot(pitch) @ Vector((0, 1, 0)), heading @ across)
            hold = world(take.place("hand_r", at), moved) if alone else hands + blade @ Vector((0, mover.handle / 2, 0))
            if around:
                neck = mover.at["hips"] + now.base + now.hips @ (mover.at["spine"] - mover.at["hips"]) + now.chest @ (mover.at["head"] - mover.at["spine"])
                flat = Vector((ahead.x, ahead.y, 0)).normalized()
                hold = neck + flat * around[0] - Vector((0, 0, around[1])) + blade @ Vector((0, mover.handle / 2, 0)) + Vector((0, 0, down + drop - up_there))
            hold = hold - Vector((0, 0, down + drop - up_there)) + (heading if wide else motion.IDENTITY) @ Vector((0, push, 0))
            first, still_blade = placed(mover, mover.at["hips"] + stand.base, stand_arms["blade_r"])
            hold = first.lerp(hold, share)
            blade = still_blade.to_quaternion().slerp(blade.to_quaternion(), share).to_matrix()
            if alone:
                hold = within(mover, base, mixed, hold, blade, "r")
            arms = {"blade_r": held(mover, base, hold, blade), "shaft": (1.0 - share if alone else 1.0, 0, 0)}
        if frame == until:
            kept["pose"] = mixed, dict(feet), bent, dict(arms)
        return apply(mover, mixed, feet, bent, arms)
    mover.bake(name, length, poses, False)
    return kept["pose"]


def mean(turns):
    total = Quaternion((0, 0, 0, 0))
    for q in turns:
        total = total + (q if q.dot(turns[0]) >= 0 else -q)
    return total.normalized()


def between(mover, name, frames, before, after, steps):
    """From one way of standing to the other. steps: {side: (first, last frame in the air)}."""
    (a, ground_a, knees_a), (b, ground_b, knees_b) = before[:3], after[:3]

    def poses(frame):
        s = motion.ease(0, frames, frame)
        now = a.to(b, s)
        now.base = now.base - Vector((0, 0, 0.018 * math.sin(math.pi * s)))
        feet, knees = {}, {}
        for side, (first, last) in steps.items():
            t = motion.ease(first, last, frame)
            up = math.sin(math.pi * t)
            (p, m), (q, n) = ground_a[side], ground_b[side]
            feet[side] = (p.lerp(q, t) + Vector((0, 0, 0.045 * up)), m.to_quaternion().slerp(n.to_quaternion(), t).to_matrix() @ motion.rot(-10 * up))
            knees[side] = knees_a[side] + (knees_b[side] - knees_a[side]) * t
        return apply(mover, now, feet, knees)
    mover.bake(name, frames, poses, False)


def settle(mover, name, stood, since, until=None):
    """The end of a clip made by hand goes to the first pose of a movement of the library, from the frame `since` on.
    With `until`, it is the beginning that comes from there, up to that frame."""
    arm = mover.arm
    action = bpy.data.actions[name]
    arm.animation_data.action = action
    arm.animation_data.action_slot = action.slots[0]
    last = round(action.frame_range[1])
    local, shift = apply(mover, *stood)
    for frame in range(since, last + 1) if until is None else range(until):
        bpy.context.scene.frame_set(frame)
        s = motion.ease(since, last, frame) if until is None else 1 - motion.ease(0, until, frame)
        for bone in arm.pose.bones:
            rest = bone.bone.matrix_local.to_3x3()
            goal = (rest.inverted() @ motion.straighten(bone.name, mover.parent[bone.name], local.get(bone.name, motion.IDENTITY)) @ rest).to_quaternion()
            now = bone.rotation_quaternion.copy()
            if now.dot(goal) < 0:
                goal.negate()
            bone.rotation_quaternion = now.slerp(goal, s)
            if bone.name == "hips":
                bone.location = bone.location.lerp(rest.inverted() @ shift, s)
                bone.keyframe_insert("location", frame=frame)
            bone.keyframe_insert("rotation_quaternion", frame=frame)
    for bone in arm.pose.bones:
        bone.rotation_quaternion = (1, 0, 0, 0)
        bone.location = (0, 0, 0)
