"""Standing, walking and running of the hero, built from where the body weight is.
The feet are the first thing decided and the legs are solved from them, so a foot on the ground never slides:
standing it stays in place, walking and running it goes back at exactly the speed of the clip.
Model axes: x+ right, y+ forward, z+ up. Angles in degrees: limbs swing forward and the trunk leans back with a positive x,
the right side goes down with a positive y and the body turns to its left with a positive z."""
import math

import bpy
from mathutils import Euler, Matrix, Vector

TAU = math.tau
IDENTITY = Matrix.Identity(3)
# the sole, from the ankle: where the heel and the point of the boot touch. The plates do not bend, so the foot tips over its point
HEEL, BALL = -0.09, 0.225
# a leg is never fully straight, or the knee snaps
STRETCH = 0.993


def rot(x=0.0, y=0.0, z=0.0):
    return Euler((math.radians(x), math.radians(y), math.radians(z))).to_matrix()


def wave(t, late=0.0, turns=1):
    """1 at the time `late`, -1 half a turn after."""
    return math.cos(TAU * (t * turns - late))


def ease(a, b, t):
    t = min(max((t - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def curve(points, t):
    """Smooth curve through (time, value), flat at the peaks."""
    if t <= points[0][0]:
        return points[0][1]
    for i in range(len(points) - 1):
        (t0, a), (t1, b) = points[i], points[i + 1]
        if t <= t1:
            def slope(k):
                if k == 0 or k == len(points) - 1:
                    return 0.0
                (p, u), (_, v), (n, w) = points[k - 1], points[k], points[k + 1]
                return 0.0 if (v - u) * (w - v) <= 0 else (w - u) / (n - p)
            s, d = (t - t0) / (t1 - t0), t1 - t0
            return (2 * s**3 - 3 * s**2 + 1) * a + (s**3 - 2 * s**2 + s) * d * slope(i) + (3 * s**2 - 2 * s**3) * b + (s**3 - s**2) * d * slope(i + 1)
    return points[-1][1]


class Mover:
    def __init__(self, arm):
        self.arm = arm
        self.at = {b.name: b.head_local.copy() for b in arm.data.bones}
        self.parent = {b.name: b.parent.name if b.parent else None for b in arm.data.bones}
        self.high = self.at["foot_r"].z
        self.short = []

    def sole(self, x, y, pitch=0.0, turn=0.0, lift=0.0):
        """Ankle and rotation of a foot that would stand with the ankle over (x, y). It tips over the heel or over the point."""
        yaw = rot(0, 0, turn)
        edge = Vector((0, HEEL if pitch > 0 else BALL, -self.high))
        foot = yaw @ rot(pitch)
        return Vector((x, y, self.high + lift)) + yaw @ edge - foot @ edge, foot

    def leg(self, side, hips, base, ankle, knee_out):
        """Two bones from the hip to the ankle. The knee bends forward, turned out by some degrees."""
        thigh, shin, foot = "leg_" + side, "shin_" + side, "foot_" + side
        hip = base + hips @ (self.at[thigh] - self.at["hips"])
        a, b = (self.at[shin] - self.at[thigh]).length, (self.at[foot] - self.at[shin]).length
        way = ankle - hip
        far = way.length
        if far > (a + b) * STRETCH:
            self.short.append(far - (a + b) * STRETCH)
            far = (a + b) * STRETCH
        way.normalize()
        front = rot(0, 0, -knee_out if side == "r" else knee_out) @ Vector((0, 1, 0))
        front = (front - way * front.dot(way)).normalized()
        along = (a * a - b * b + far * far) / (2 * far)
        knee = hip + way * along + front * math.sqrt(max(a * a - along * along, 0.0))
        hinge = way.cross(front).normalized()

        def turned(name, end, now):
            rest = (self.at[end] - self.at[name]).normalized()
            side_rest = rest.cross(Vector((0, 1, 0))).normalized()
            frame = lambda down, across: Matrix((across, down, across.cross(down))).transposed()
            return frame(now.normalized(), hinge) @ frame(rest, side_rest).transposed()
        return turned(thigh, shin, knee - hip), turned(shin, foot, hip + way * far - knee)

    def pose(self, hips, base, spine, head, feet, arms, hang=0.0):
        """hips, spine and head: rotations in the world. feet: {side: (ankle, rotation, knee out)}. arms: {bone: degrees from its parent}.
        hang: how much the arms ignore the trunk and hang straight down."""
        world = {"root": IDENTITY, "hips": hips, "spine": spine, "head": head}
        for side, (ankle, foot, out) in feet.items():
            world["leg_" + side], world["shin_" + side] = self.leg(side, hips, base, ankle, out)
            world["foot_" + side] = foot
        local = {name: world[self.parent[name]].transposed() @ turn if self.parent[name] else turn for name, turn in world.items()}
        for name, angles in arms.items():
            local[name] = rot(*angles)
        if hang:
            free = spine.to_quaternion().inverted().slerp(IDENTITY.to_quaternion(), 1 - hang).to_matrix()
            for name in ("arm_r", "arm_l"):
                local[name] = free @ local[name]
        if "tabard" in self.at:
            ahead = max(math.degrees(math.atan2(-(hips.transposed() @ world["leg_" + s])[1][2], (hips.transposed() @ world["leg_" + s])[2][2])) for s in "rl")
            local["tabard"] = rot(max(0.0, ahead) * 0.8 + 3)
        return local, base - self.at["hips"]

    def bake(self, name, frames, poses, loop=True):
        """poses: function of the share of the clip in a loop, of the frame in the others."""
        arm = self.arm
        action = bpy.data.actions.new(name)
        action.use_fake_user = True
        arm.animation_data.action = action
        last = {}
        self.short = []
        for frame in range(frames + 1):
            local, shift = poses(frame / frames % 1.0 if loop else frame)
            for bone in arm.pose.bones:
                rest = bone.bone.matrix_local.to_3x3()
                quat = (rest.inverted() @ local.get(bone.name, IDENTITY) @ rest).to_quaternion()
                if bone.name in last and last[bone.name].dot(quat) < 0:
                    quat.negate()
                last[bone.name] = quat
                bone.rotation_quaternion = quat
                bone.location = rest.inverted() @ shift if bone.name == "hips" else (0, 0, 0)
                bone.keyframe_insert("rotation_quaternion", frame=frame)
                bone.keyframe_insert("location", frame=frame)
        if arm.animation_data.action_slot is None and action.slots:
            arm.animation_data.action_slot = action.slots[0]
        for bone in arm.pose.bones:
            bone.rotation_quaternion = (1, 0, 0, 0)
            bone.location = (0, 0, 0)
        print("INFO %s: leg too short in %d frames, worst %.3f m" % (name, len(self.short), max(self.short, default=0.0)))
        return action


def stand(mover, name, frames, breaths, stance, arms, breath, hang):
    """Idle. hips: (x, y, height lost), sway: metres (side, front) of the weight, trunk and look: degrees,
    feet: {side: (x, y, turn, knee out)}, breath: degrees of the chest."""
    hips, sway, trunk, look, feet = stance

    def poses(t):
        air = wave(t, 0.25, breaths)
        slow = wave(t, 0.10)
        late = wave(t, 0.33, breaths)
        base = Vector((hips[0] + sway[0] * slow, mover.at["hips"].y + hips[1] + sway[1] * wave(t, 0.3), mover.at["hips"].z - hips[2] + 0.004 * air))
        pelvis = rot(trunk[0] * 0.2, trunk[1] + 40 * sway[0] * slow, trunk[2] + 1.2 * slow)
        chest = rot(trunk[3] + breath * air, trunk[4] - 30 * sway[0] * slow, trunk[5] - 1.5 * wave(t, 0.2))
        head = rot(look[0] + 1.5 * wave(t, 0.45, breaths), look[1], look[2] + look[3] * curve([(0, 0), (0.18, 0), (0.32, 1), (0.52, 1), (0.68, -0.45), (0.86, -0.35), (1, 0)], t))
        body = {}
        for bone, value in arms.items():
            x, y, z = value
            if bone.startswith("arm"):
                out = -1 if bone.endswith("r") else 1
                body[bone] = (x + 0.8 * slow, y + out * 1.4 * late, z)
            elif bone.startswith("fore"):
                body[bone] = (x + 1.6 * late, y, z)
            elif bone == "grip_r":
                body[bone] = (x + 2.0 * wave(t, 0.42, breaths), y, z + 1.0 * slow)
            else:
                body[bone] = value
        grounded = {}
        for side, (x, y, turn, out) in feet.items():
            grounded[side] = (*mover.sole(x, y, 0.0, turn), out)
        return mover.pose(pelvis, base, chest, head, grounded, body, hang)
    mover.bake(name, frames, poses)


def change(mover, name, frames, before, after, keys, steps):
    """From one stance to the other: each foot leaves the ground in its turn while the hands follow the keys.
    before and after: what stand() receives. keys: {frame: {bone: degrees from its parent}}, steps: {side: (first, last frame in the air)}."""
    def at(stance):
        hips, sway, trunk, look, feet = stance
        return (Vector((hips[0] + sway[0] * 0.8, mover.at["hips"].y + hips[1], mover.at["hips"].z - hips[2])),
                rot(trunk[0] * 0.2, trunk[1], trunk[2]).to_quaternion(), rot(*trunk[3:]).to_quaternion(), rot(*look[:3]).to_quaternion(), feet)
    a, b = at(before), at(after)
    names = {bone for key in keys.values() for bone in key}
    tracks = {bone: [[(frame, key[bone][i]) for frame, key in sorted(keys.items()) if bone in key] for i in range(3)] for bone in names}

    def poses(frame):
        share = ease(0, frames, frame)
        base = a[0].lerp(b[0], share)
        base.z -= 0.018 * math.sin(math.pi * share)
        turned = lambda i: a[i].slerp(b[i], share).to_matrix()
        now = {bone: tuple(curve(track, frame) for track in parts) for bone, parts in tracks.items()}
        chest = turned(2) @ rot(*now.pop("spine"))
        head = turned(3) @ rot(*now.pop("head"))
        feet = {}
        for side, (first, last) in steps.items():
            s = ease(first, last, frame)
            x, y, turn, out = [p + (q - p) * s for p, q in zip(a[4][side], b[4][side])]
            up = math.sin(math.pi * s)
            feet[side] = (*mover.sole(x, y, -16 * up, turn, 0.045 * up), out)
        return mover.pose(turned(1), base, chest, head, feet, now)
    mover.bake(name, frames, poses, False)


def travel(mover, name, frames, speed, plan, arms, left_lands):
    """Walk or run in place. speed: meters per second at 60 frames per second.
    left_lands: share of the clip where the left foot touches the ground."""
    period = frames / 60.0
    ground = plan["ground"]
    length = speed * period * ground
    reach = plan["reach"]
    hips_y = mover.at["hips"].y

    def on_ground(s, sign):
        """s: 0 at the contact, 1 when the toes leave."""
        return mover.sole(sign * plan["width"], hips_y + reach - length * s, curve(plan["roll"], s), -sign * plan["toes"])

    def foot(phase, sign):
        phase %= 1.0
        if phase < ground:
            return on_ground(phase / ground, sign)
        s = (phase - ground) / (1 - ground)
        step = 0.002
        (off, _), (off_before, _) = on_ground(1.0, sign), on_ground(1.0 - step, sign)
        (land, _), (land_after, _) = on_ground(0.0, sign), on_ground(step, sign)
        k = (1 - ground) / (step * ground)
        v0, v1 = (off - off_before) * k, (land_after - land) * k
        at = (2 * s**3 - 3 * s**2 + 1) * off + (s**3 - 2 * s**2 + s) * v0 + (3 * s**2 - 2 * s**3) * land + (s**3 - s**2) * v1
        at.z = off.z * (1 - ease(0, 1, s)) + land.z * ease(0, 1, s) + curve(plan["lift"], s)
        at.x += sign * plan["swing_out"] * math.sin(math.pi * s)
        pitch = curve([(0, plan["roll"][-1][1]), *plan["ankle"], (1, plan["roll"][0][1])], s)
        return at, rot(0, 0, -sign * plan["toes"]) @ rot(pitch)

    def poses(share):
        t = (share - left_lands + 0.5) % 1.0
        # t = 0: the right foot touches the ground ahead
        lead = wave(t, plan["lead"])
        over = wave(t, ground / 2)
        bounce = -wave(t, plan["low"], 2)
        base = Vector((plan["shift"] * over, hips_y + plan["surge"] * wave(t, plan["low"] + 0.25, 2), mover.at["hips"].z - plan["sink"] + plan["bob"] * bounce))
        hips = rot(plan["lean"] * 0.35 + plan["tuck"] * bounce, -plan["drop"] * over, plan["turn"] * lead)
        late = wave(t, plan["lead"] + 0.04)
        chest = rot(plan["lean"] - plan["nod"] * wave(t, plan["low"] + 0.08, 2), plan["drop"] * 0.5 * over, -plan["twist"] * late)
        head = rot(plan["chin"] + plan["lean"] * 0.25 + plan["nod"] * 0.4 * bounce, 0, -plan["twist"] * 0.12 * late)
        right, left = foot(t, 1), foot(t + 0.5, -1)
        feet = {"r": (*right, plan["knee_out"]), "l": (*left, plan["knee_out"])}
        return mover.pose(hips, base, chest, head, feet, arms(t), plan.get("hang", 0.0))
    mover.bake(name, frames, poses)


WALK = {
    "ground": 0.60, "reach": 0.40, "width": 0.135, "toes": 7, "knee_out": 6, "swing_out": 0.015,
    "roll": [(0, 20), (0.16, 0), (0.55, 0), (0.80, -12), (1, -36)],
    "lift": [(0, 0), (0.30, 0.055), (0.62, 0.030), (1, 0)], "ankle": [(0.22, -40), (0.60, 4), (0.85, 20)],
    "lead": 0.02, "low": 0.06, "shift": 0.026, "surge": 0.010, "sink": 0.036, "bob": 0.022, "tuck": 0.8, "drop": 3.5, "turn": 7, "twist": 8, "lean": -4, "chin": 5, "nod": 1.2, "hang": 0.5}
RUN = {
    "ground": 0.27, "reach": 0.335, "width": 0.085, "toes": 4, "knee_out": 5, "swing_out": 0.02,
    "roll": [(0, 9), (0.22, 0), (0.45, 0), (0.70, -16), (1, -44)],
    "lift": [(0, 0), (0.32, 0.40), (0.62, 0.24), (1, 0)], "ankle": [(0.25, -92), (0.60, -34), (0.88, 14)],
    "lead": 0.0, "low": 0.15, "shift": 0.022, "surge": 0.015, "sink": 0.098, "bob": 0.034, "tuck": 2.0, "drop": 4.5, "turn": 11, "twist": 17, "lean": -26, "chin": 15, "nod": 2.5}
WALK_SPEED, WALK_FRAMES = 1.6, 54
RUN_SPEED, RUN_FRAMES = 6.0, 34


def walk_arms(t, side, amount=1.0):
    """The arm goes with the opposite leg; the forearm and the hand arrive later."""
    out = 1 if side == "r" else -1
    swing = -out * wave(t, 0.03) * amount
    late = -out * wave(t, 0.10) * amount
    return {"arm_" + side: (1 + 17 * swing, -11 * out, 8 * out), "fore_" + side: (19 + 9 * late, 0, 0), "hand_" + side: (3 + 5 * -out * wave(t, 0.16) * amount, 0, 0)}


def run_arms(t, side):
    out = 1 if side == "r" else -1
    swing = -out * wave(t, 0.98)
    late = -out * wave(t, 0.05)
    # behind, the elbow opens out; ahead, the hand crosses to the middle
    return {"arm_" + side: (-14 + 46 * swing, (-15 + 5 * swing) * out, (16 + 8 * swing) * out), "fore_" + side: (84 + 14 * late, 0, 0), "hand_" + side: (4 * late, 0, 0)}


def blade_arm(t, running):
    """The sword is heavy: the arm swings little and the point follows later, low at the side."""
    swing, late = -wave(t, 0.02), -wave(t, 0.12)
    if running:
        return {"arm_r": (-8 + 17 * swing, -17 + 2 * late, 10), "fore_r": (32 + 9 * late, 0, 0), "hand_r": (-14 - 4 * late, 0, -8), "grip_r": (-20 - 6 * late, 0, -12)}
    return {"arm_r": (-2 + 7 * swing, -12, 8), "fore_r": (20 + 4 * late, 0, 0), "hand_r": (-14 - 3 * late, 0, -8), "grip_r": (-36 - 4 * late, 0, -12)}


# the weight on the right leg, the left knee loose and that foot ahead and turned out
RELAXED = ((0.045, -0.005, 0.036), (0.010, 0.004), (0, 3.5, 6, -1, -2.0, -3), (4, 0, 4, 15), {"r": (0.150, -0.10, -20, 14), "l": (-0.165, 0.055, 9, 12)})
# knees bent over the feet, the weight between them, ready to leave in any direction
READY = ((0.0, 0.010, 0.062), (0.016, 0.010), (-4, 0, 14, -7, 0, 6), (3, 0, -2, 4), {"r": (0.175, 0.125, -8, 10), "l": (-0.185, -0.205, 34, 24)})


def hero(arm, guard, loose, draw, sheathe):
    """guard and loose: the arms of the two stances approved by the owner of the game. draw and sheathe: the hands between them."""
    mover = Mover(arm)
    stand(mover, "relax", 360, 2, RELAXED, loose, 1.3, 0.8)
    stand(mover, "idle", 200, 2, READY, guard, 1.8, 0.45)
    change(mover, "draw", 22, RELAXED, READY, draw, {"r": (1, 11), "l": (9, 20)})
    change(mover, "sheathe", 26, READY, RELAXED, sheathe, {"l": (2, 13), "r": (12, 24)})
    empty = lambda t: {**walk_arms(t, "r"), **walk_arms(t, "l")}
    armed = lambda t: {**blade_arm(t, False), **walk_arms(t, "l", 0.8)}
    travel(mover, "walk", WALK_FRAMES, WALK_SPEED, WALK, armed, 0.38)
    travel(mover, "walk_relax", WALK_FRAMES, WALK_SPEED, WALK, empty, 0.38)
    travel(mover, "run", RUN_FRAMES, RUN_SPEED, RUN, lambda t: {**blade_arm(t, True), **run_arms(t, "l")}, 0.6)
    travel(mover, "run_relax", RUN_FRAMES, RUN_SPEED, RUN, lambda t: {**run_arms(t, "r"), **run_arms(t, "l")}, 0.6)
