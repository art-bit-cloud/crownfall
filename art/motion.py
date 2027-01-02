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


# Bodies made with the arms open: {bone: turn that brings it to the hanging arms that the angles of the clips expect}
STRAIGHT = {}


def straighten(name, parent, turn):
    if name not in STRAIGHT:
        return turn
    return STRAIGHT.get(parent, IDENTITY).transposed() @ turn @ STRAIGHT[name]


class Mover:
    def __init__(self, arm):
        self.arm = arm
        self.at = {b.name: b.head_local.copy() for b in arm.data.bones}
        self.parent = {b.name: b.parent.name if b.parent else None for b in arm.data.bones}
        self.high = self.at["foot_r"].z
        self.short = []
        # how far a hand was from its place, and between the two hands on a long handle
        self.far = 0.0
        self.handle = 0.22
        # looks for the elbow that a person could hold, instead of always the same side
        self.natural = False

    def comfort(self, side, spine, shoulder, way, far, a, b, wanted, points):
        """The place of the elbow around the line from the shoulder to the wrist. The upper arm rolls some 70 degrees to the middle and
        30 to the outside, and the forearm some 80 to each side: past that the elbow looks broken."""
        out = 1 if side == "r" else -1
        inverse = spine.transposed()
        along = (a * a - b * b + far * far) / (2 * far)
        high = math.sqrt(max(a * a - along * along, 0.0))
        best = None
        for step in range(-60, 61):
            pole = Matrix.Rotation(math.radians(step * 3), 3, way) @ wanted
            first = way * along + pole * high
            second = (way * far - first).normalized()
            first.normalize()
            up, low = inverse @ first, inverse @ second
            fold = low - up * low.dot(up)
            bend = fold.length
            swing = Vector((0, 0, -1)).rotation_difference(up)
            roll = math.degrees(math.atan2(fold.dot(swing @ Vector((-out, 0, 0))), fold.dot(swing @ Vector((0, 1, 0)))))
            # the turn of the fist against the hinge of the elbow, with the thumb ahead in the middle
            hinge = first.cross(second).normalized()
            thumb = points - second * points.dot(second)
            twist = math.degrees(math.atan2(thumb.dot(hinge), thumb.dot(second.cross(hinge) * -1))) * out if thumb.length > 0.2 else 0.0
            past = max(0.0, roll - 60.0, -25.0 - roll) * min(1.0, bend / 0.5)
            wrung = max(0.0, abs(twist) - 75.0)
            cost = 1.0 - math.cos(math.radians(step * 3)) + (past / 28.0) ** 2 + 0.5 * (wrung / 40.0) ** 2
            if best is None or cost < best[0]:
                best = (cost, pole)
        return best[1]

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
        # lying down, the front of the knee looks at the ground
        tilt = math.asin(min(max((hips @ Vector((0, 1, 0))).z, -1.0), 1.0))
        if isinstance(knee_out, Vector):
            front = knee_out
        else:
            front = rot(math.degrees(tilt), 0, -knee_out if side == "r" else knee_out) @ Vector((0, 1, 0))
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

    def grip(self, side):
        """From the wrist to the middle of the closed fist."""
        name = "grip_" + side
        if name in self.at:
            return self.at[name] - self.at["hand_" + side]
        other = self.at["grip_r"] - self.at["hand_r"]
        return Vector((-other.x, other.y, other.z))

    def hold(self, side, spine, chest, at, blade, elbow, bend=48.0):
        """The arm that takes the fist to a place in the world. blade: rotation of the weapon, that points ahead in the rest.
        elbow: where it opens to. The wrist turns up to some degrees and the rest is the weapon turning inside the fist."""
        out = 1 if side == "r" else -1
        arm, fore, hand = ("%s_%s" % (part, side) for part in ("arm", "fore", "hand"))
        frame = lambda down, across: Matrix((across, down, across.cross(down))).transposed()
        square = lambda v, to: (v - to * v.dot(to)).normalized()
        up = STRAIGHT.get(arm, IDENTITY) @ (self.at[fore] - self.at[arm])
        down = STRAIGHT.get(fore, IDENTITY) @ (self.at[hand] - self.at[fore])
        palm = STRAIGHT.get(hand, IDENTITY) @ self.grip(side)
        a, b = up.length, down.length
        shoulder = chest + spine @ (self.at[arm] - self.at["spine"])
        across = Vector((1, 0, 0))
        points = blade @ Vector((0, 1, 0))
        wrist = at.copy()
        for _ in range(6):
            way = wrist - shoulder
            far = min(max(way.length, abs(a - b) + 0.03), (a + b) * STRETCH)
            if way.length > (a + b) * STRETCH:
                self.far = max(self.far, way.length - (a + b) * STRETCH)
            way.normalize()
            pole = square(elbow, way)
            if self.natural:
                pole = self.comfort(side, spine, shoulder, way, far, a, b, pole, points)
            along = (a * a - b * b + far * far) / (2 * far)
            joint = shoulder + way * along + pole * math.sqrt(max(a * a - along * along, 0.0))
            first, second = (joint - shoulder).normalized(), (shoulder + way * far - joint).normalized()
            hinge = first.cross(second).normalized()
            over = frame(first, hinge) @ frame(up.normalized(), square(across, up.normalized())).transposed()
            under = frame(second, hinge) @ frame(down.normalized(), square(across, down.normalized())).transposed()
            # the fist around the handle, with the knuckles as near as possible to the way of the forearm
            ahead = square(second, points)
            fist = Matrix((points.cross(-ahead), points, -ahead)).transposed()
            # the forearm rolls most of the way and the wrist does the rest
            local = (under.transposed() @ fist).to_quaternion()
            axis = down.normalized()
            twist = 2 * math.atan2(Vector((local.x, local.y, local.z)).dot(axis), local.w)
            twist = (twist + math.pi) % TAU - math.pi
            under = under @ Matrix.Rotation(twist * 0.75, 3, axis)
            local = (under.transposed() @ fist).to_quaternion()
            if local.w < 0:
                local.negate()
            share = min(1.0, math.radians(bend) / max(local.angle, 1e-4))
            fist = under @ IDENTITY.to_quaternion().slerp(local, share).to_matrix()
            wrist = at - fist @ palm
        return {arm: spine.transposed() @ over, fore: over.transposed() @ under, hand: under.transposed() @ fist, "grip_" + side: fist.transposed() @ blade}

    def armed(self, hips, base, spine, arms):
        """Arms led by the weapons. arms may have "blade_r" and "blade_l", or "blade" for both hands on one handle:
        (around the body to the left, meters from its axis, height, yaw to the left, pitch up, roll that takes the edge to the left)."""
        found = {}
        chest = base + hips @ (self.at["spine"] - self.at["hips"])
        lost = self.at["hips"].z - base.z
        for name, sides in (("blade", "rl"), ("blade_r", "r"), ("blade_l", "l")):
            if name not in arms:
                continue
            around, far, high, yaw, pitch, roll = arms[name]
            turn = math.radians(around)
            at = Vector((base.x - math.sin(turn) * far, base.y + math.cos(turn) * far, high - lost))
            blade = rot(0, 0, yaw) @ rot(pitch) @ rot(0, roll)
            for side in sides:
                out = 1 if side == "r" else -1
                place = at - blade @ Vector((0, self.handle, 0)) if name == "blade" and side == "l" else at
                elbow = rot(0, 0, math.degrees(math.atan2(-spine[0][1], spine[1][1]))) @ Vector((0.75 * out, -0.45, -0.6))
                found.update(self.hold(side, spine, chest, place, blade, elbow))
        if "shaft" in arms and arms["shaft"][0] > 0.001:
            # the free hand goes to the shaft of the weapon of the right one
            around, far, high, yaw, pitch, roll = arms["blade_r"]
            turn = math.radians(around)
            blade = rot(0, 0, yaw) @ rot(pitch) @ rot(0, roll)
            at = Vector((base.x - math.sin(turn) * far, base.y + math.cos(turn) * far, high - lost)) - blade @ Vector((0, self.handle, 0))
            elbow = rot(0, 0, math.degrees(math.atan2(-spine[0][1], spine[1][1]))) @ Vector((-0.75, -0.45, -0.6))
            share = min(arms["shaft"][0], 1.0)
            for name, held in self.hold("l", spine, chest, at, blade, elbow).items():
                free = rot(*arms.get(name, (0, 0, 0))).to_quaternion()
                found[name] = free.slerp(held.to_quaternion(), share).to_matrix()
        if "carry" in arms:
            at, blade = self.carried(spine, chest, arms["carry"])
            found.update(self.hold("r", spine, chest, at, blade, spine @ Vector((0.62, 0.10, -0.78)), 62.0))
            if "both" in arms:
                # the other hand hangs from the end of the handle too
                share = min(max(arms["both"][0], 0.0), 1.0)
                for name, held in self.hold("l", spine, chest, at - blade @ Vector((0, self.handle, 0)), blade, spine @ Vector((-0.55, 0.10, -0.83)), 62.0).items():
                    found[name] = rot(*arms.get(name, (0, 0, 0))).to_quaternion().slerp(held.to_quaternion(), share).to_matrix()
        return found

    def carried(self, spine, chest, carry):
        """A long blade lying on the right shoulder: it goes where the trunk goes. Returns the fist and the turn of the weapon.
        carry: (point of the shoulder under the blade: x, y, z of the standing body, meters from there to the fist,
        yaw to the left, pitch up, roll), seen by the chest."""
        x, y, z, far, yaw, pitch, roll = carry
        blade = rot(0, 0, yaw) @ rot(pitch) @ rot(0, roll)
        at = Vector((x, y, z)) - blade @ Vector((0, far, 0)) - self.at["spine"]
        return chest + spine @ at, spine @ blade

    def lifted(self, pose):
        """The carry of a pose of act() told as a "blade_r" that points ahead over the head, so that it can fall to the front."""
        hips = rot(*pose["hips"])
        spine = hips @ rot(*pose["spine"])
        side, front, lost = pose["base"]
        base = self.at["hips"] + Vector((side, front, -lost))
        at, blade = self.carried(spine, base + hips @ (self.at["spine"] - self.at["hips"]), pose["carry"])
        way = blade @ Vector((0, 1, 0))
        # pitch above 90: the blade passed over the head
        yaw = math.atan2(way.x, -way.y)
        pitch = math.pi - math.asin(min(max(way.z, -1.0), 1.0))
        rest = (rot(0, 0, math.degrees(yaw)) @ rot(math.degrees(pitch))).transposed() @ blade
        roll = math.atan2(rest[0][2], rest[0][0])
        out = {bone: value for bone, value in pose.items() if bone != "carry"}
        return {**out, "blade_r": (math.degrees(math.atan2(-(at.x - base.x), at.y - base.y)), math.hypot(at.x - base.x, at.y - base.y), at.z + lost,
                                   math.degrees(yaw), math.degrees(pitch), math.degrees(roll))}

    def settled(self, rest):
        """A pose of act() with the weapons turned into angles of the arms, for the actions that move the arms by themselves."""
        hips = rot(*rest["hips"])
        spine = hips @ rot(*rest["spine"])
        side, front, lost = rest["base"]
        found = self.armed(hips, self.at["hips"] + Vector((side, front, -lost)), spine, rest)
        plain = {bone: value for bone, value in rest.items() if not bone.startswith(("blade", "shaft"))}
        return {**plain, **{bone: tuple(math.degrees(a) for a in turn.to_euler()) for bone, turn in found.items()}}

    def pose(self, hips, base, spine, head, feet, arms, hang=0.0):
        """hips, spine and head: rotations in the world. feet: {side: (ankle, rotation, knee out)}. arms: {bone: degrees from its parent}.
        hang: how much the arms ignore the trunk and hang straight down."""
        world = {"root": IDENTITY, "hips": hips, "spine": spine, "head": head}
        for side, (ankle, foot, out) in feet.items():
            world["leg_" + side], world["shin_" + side] = self.leg(side, hips, base, ankle, out)
            world["foot_" + side] = foot
        local = {name: world[self.parent[name]].transposed() @ turn if self.parent[name] else turn for name, turn in world.items()}
        for name, angles in arms.items():
            if not name.startswith(("blade", "carry", "shaft", "both")):
                local[name] = rot(*angles)
        led = self.armed(hips, base, spine, arms)
        if hang:
            free = spine.to_quaternion().inverted().slerp(IDENTITY.to_quaternion(), 1 - hang).to_matrix()
            for name in ("arm_r", "arm_l"):
                if name in local:
                    local[name] = free @ local[name]
        local.update(led)
        return self.dress(local, world, hips), base - self.at["hips"]

    def dress(self, local, world, hips):
        """The cloth in front rests on the leg that is ahead."""
        if "tabard" in self.at:
            ahead = max(math.degrees(math.atan2(-(hips.transposed() @ world["leg_" + s])[1][2], (hips.transposed() @ world["leg_" + s])[2][2])) for s in "rl")
            local["tabard"] = rot(min(max(0.0, ahead), 100.0) * 0.8 + 3)
        return local

    def bake(self, name, frames, poses, loop=True):
        """poses: function of the share of the clip in a loop, of the frame in the others."""
        arm = self.arm
        action = bpy.data.actions.new(name)
        action.use_fake_user = True
        arm.animation_data.action = action
        last = {}
        self.short = []
        self.far = 0.0
        for frame in range(frames + 1):
            local, shift = poses(frame / frames % 1.0 if loop else frame)
            for bone in arm.pose.bones:
                rest = bone.bone.matrix_local.to_3x3()
                quat = (rest.inverted() @ straighten(bone.name, self.parent[bone.name], local.get(bone.name, IDENTITY)) @ rest).to_quaternion()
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
        print("INFO %s: leg too short in %d frames, worst %.3f m" % (name, len(self.short), max(self.short, default=0.0)) + (", hand %.3f m away" % self.far if self.far > 0.004 else ""))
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
            x, y, z = value[:3]
            if bone.startswith("arm"):
                out = -1 if bone.endswith("r") else 1
                body[bone] = (x + 0.8 * slow, y + out * 1.4 * late, z)
            elif bone.startswith("fore"):
                body[bone] = (x + 1.6 * late, y, z)
            elif bone.startswith("blade"):
                around, far, high, yaw, pitch, roll = value
                body[bone] = (around, far, high + 0.007 * late, yaw + 0.8 * slow, pitch + 1.2 * wave(t, 0.42, breaths), roll)
            elif bone == "shaft":
                body[bone] = value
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
    tracks = {bone: [[(frame, key[bone][i]) for frame, key in sorted(keys.items()) if bone in key] for i in range(len(next(k[bone] for k in keys.values() if bone in k)))] for bone in names}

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


# parts far from the ground arrive later: the hips pull the trunk, the trunk pulls the arm, the arm pulls the blade
LAG = {"base": 0.0, "hips": 0.0, "spine": 0.6, "head": 0.4, "arm_r": 1.0, "fore_r": 1.5, "hand_r": 2.0, "grip_r": 2.0, "arm_l": 1.6, "fore_l": 2.2, "blade": 0.8, "blade_r": 0.8, "blade_l": 0.8, "shaft": 0.8, "carry": 0.0}


def through(points, t):
    """Curve through (time, value) that keeps its speed at the keys, for blows."""
    if t <= points[0][0]:
        return points[0][1]
    if t >= points[-1][0]:
        return points[-1][1]
    i = next(k for k in range(len(points) - 1) if t <= points[k + 1][0])
    (t0, a), (t1, b) = points[i], points[i + 1]
    s, d = (t - t0) / (t1 - t0), t1 - t0
    m0 = (b - points[i - 1][1]) / (t1 - points[i - 1][0]) * d if i > 0 else 0.0
    m1 = (points[i + 2][1] - a) / (points[i + 2][0] - t0) * d if i + 2 < len(points) else 0.0
    return (2 * s**3 - 3 * s**2 + 1) * a + (s**3 - 2 * s**2 + s) * m0 + (3 * s**2 - 2 * s**3) * b + (s**3 - s**2) * m1


def act(mover, name, keys, feet, advance=None, weight=1.0, turn=None):
    """One action. keys: {frame: {bone: degrees from its parent, "base": (side, front, height lost) of the hips}}.
    feet: {side: [(frame, x, y, turn, pitch, knee out, height of the way there, height of the foot at that frame or nothing)]}, measured from where the action starts.
    advance: (metres, frames) that the code of the game moves the hero, so that a foot on the ground stays behind.
    turn: [(frame, degrees)] of the whole body."""
    length = max(keys)
    tracks = {}
    for bone in {b for key in keys.values() for b in key}:
        points = [(frame, key[bone]) for frame, key in sorted(keys.items()) if bone in key]
        tracks[bone] = [[(frame, value[i]) for frame, value in points] for i in range(len(points[0][1]))]

    def foot(track, frame, moved):
        i = next((k for k in range(len(track) - 1) if frame <= track[k + 1][0]), None)
        if i is None:
            x, y, yaw, pitch, out = track[-1][1:6]
            up = track[-1][7] if len(track[-1]) > 7 else 0.0
        else:
            a, b = track[i], track[i + 1]
            s = ease(a[0], b[0], frame)
            x, y, yaw, pitch, out = [p + (q - p) * s for p, q in zip(a[1:6], b[1:6])]
            up = b[6] * math.sin(math.pi * s)
            pitch -= 160 * up * (1 - s)
            high = [key[7] if len(key) > 7 else 0.0 for key in (a, b)]
            up += high[0] + (high[1] - high[0]) * s
        return (*mover.sole(x, y - moved, pitch, yaw, up), out)

    def poses(frame):
        fade = min(1.0, frame / 4.0, (length - frame) / 4.0) * weight
        now = {bone: tuple(through(track, frame - LAG.get(bone, 0.0) * fade) for track in parts) for bone, parts in tracks.items()}
        side, front, lost = now.pop("base")
        base = mover.at["hips"] + Vector((side, front, -lost))
        hips = rot(*now.pop("hips"))
        chest = hips @ rot(*now.pop("spine"))
        head = chest @ rot(*now.pop("head"))
        moved = advance[0] * min(frame / advance[1], 1.0) if advance else 0.0
        local, shift = mover.pose(hips, base, chest, head, {side: foot(track, frame, moved) for side, track in feet.items()}, now)
        if turn:
            local["root"] = rot(0, 0, through(turn, frame))
        return local, shift
    mover.bake(name, length, poses, False)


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


def paced(t, swing, bend, wide, grip):
    """Running with a weapon in each hand: the arms go with the legs, the elbows behind the body, and the blades low, ahead and open."""
    found = {}
    for side, out in (("r", 1), ("l", -1)):
        s, late = -out * wave(t, 0.98), -out * wave(t, 0.07)
        found.update({"arm_" + side: (-18 + swing * s, (-wide + 4 * s) * out, (10 + 6 * s) * out), "fore_" + side: (bend + 11 * late, 0, 0),
                      "hand_" + side: (-8 + 4 * late, 0, -6 * out), "grip_" + side: (grip - 7 * late, 0, -20 * out)})
    return found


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


def first(stance, arms, breaths, hang):
    """The first pose of a stance made by stand(), in the form that act() uses."""
    hips, sway, trunk, look, feet = stance
    slow = wave(0, 0.10)
    pelvis = rot(trunk[0] * 0.2, trunk[1] + 40 * sway[0] * slow, trunk[2] + 1.2 * slow)
    chest, head = rot(trunk[3] + breaths * wave(0, 0.25, 2), *trunk[4:]), rot(*look[:3])
    degrees = lambda m: tuple(math.degrees(a) for a in m.to_euler())
    free = chest.to_quaternion().inverted().slerp(IDENTITY.to_quaternion(), 1 - hang).to_matrix()
    arms = {bone: degrees(free @ rot(*value)) if bone.startswith("arm") else value for bone, value in arms.items()}
    return {**arms, "base": (hips[0] + sway[0] * slow, hips[1], hips[2]), "hips": degrees(pelvis),
            "spine": degrees(pelvis.transposed() @ chest), "head": degrees(chest.transposed() @ head)}


def ready(guard):
    return first(READY, guard, 1.8, 0.45)


def brake(mover, name, stance, rest, sword):
    """The end of a run: the right heel holds the ground, the trunk goes on and comes back."""
    r, l = stance[4]["r"], stance[4]["l"]
    hold = {"arm_r": (2, -20, 8), "fore_r": (30, 0, 0), "hand_r": (-14, 0, -8), "grip_r": (-24, 0, -10)} if sword else {"arm_r": (-26, -22, 8), "fore_r": (62, 0, 0), "hand_r": (0, 0, 0)}
    act(mover, name, {
        0: {**rest, "base": (0.0, 0.0, 0.115), "hips": (-7, 0, 8), "spine": (-14, 0, -12), "head": (14, 0, 4), "arm_l": (12, 22, -14), "fore_l": (70, 0, 0), **hold},
        4: {"base": (0.01, -0.10, 0.125), "hips": (5, 0, 12), "spine": (-8, 0, -14), "head": (4, 0, 2), "arm_l": (26, 26, -10), "fore_l": (54, 0, 0)},
        9: {"base": (0.01, -0.01, 0.135), "hips": (-5, 0, 10), "spine": (-15, 0, -8), "head": (10, 0, -2), "arm_l": (14, 20, -8), "fore_l": (36, 0, 0)},
        22: rest}, {
        "r": [(0, 0.120, 0.430, -4, 16, 6, 0), (4, 0.120, 0.500, -4, 0, 6, 0), (11, 0.120, 0.500, -6, 0, 8, 0), (21, r[0], r[1] + 0.22, r[2], 0, r[3], 0.03)],
        "l": [(0, -0.110, -0.330, 6, -34, 6, 0), (3, -0.110, -0.200, 8, -34, 8, 0), (12, l[0], l[1] + 0.22, l[2], 0, l[3], 0.06), (22, l[0], l[1] + 0.22, l[2], 0, l[3], 0)]}, (0.22, 4), 0.6)


def blows(arm, guard, loose):
    """The three blows, the spin, the hit taken and the fall. The frames are the ticks of the rules: the blade crosses the front
    from frame 8 to 11 (12 to 16 in the third blow) and the next blow may begin at 19 (30)."""
    mover = Mover(arm)
    rest = ready(guard)
    still = (0, 0, 0)
    brake(mover, "stop", READY, rest, True)
    brake(mover, "stop_relax", RELAXED, first(RELAXED, loose, 1.3, 0.8), False)
    right, left = (0.175, 0.125, -8, 0, 10), (-0.185, -0.205, 34, 0, 24)

    # Right to left: the right foot goes ahead with the blade.
    load_left = {"base": (0.02, 0.05, 0.085), "hips": (-2, 0, 16), "spine": (-12, 0, 42), "head": (6, 0, -46), "arm_r": (66, 0, 74), "fore_r": (48, 0, 0), "hand_r": (-62, 0, 20), "grip_r": still,
                 "arm_l": (-24, 26, 0), "fore_l": (48, 0, 0)}
    act(mover, "attack_1", {
        0: rest,
        4: {"base": (-0.03, -0.045, 0.095), "hips": (2, 0, -22), "spine": (2, -6, -48), "head": (0, 0, 58), "arm_r": (74, 10, -72), "fore_r": (58, 0, 0), "hand_r": (-34, 0, -30), "grip_r": still, "arm_l": (58, 8, 26), "fore_l": (50, 0, 0)},
        7: {"base": (0.0, 0.03, 0.085), "hips": (-3, 0, 2), "spine": (-8, 0, -22), "head": (2, 0, 24), "arm_r": (84, 0, -48), "fore_r": (22, 0, 0), "hand_r": (-80, 0, -22), "grip_r": still, "arm_l": (18, 26, 0)},
        10: {"base": (0.03, 0.10, 0.115), "hips": (-6, 0, 28), "spine": (-18, 6, 38), "head": (10, 0, -46), "arm_r": (86, 0, 46), "fore_r": (4, 0, 0), "hand_r": (-84, 0, 8), "grip_r": still, "arm_l": (-44, 38, 0), "fore_l": (28, 0, 0)},
        13: {"base": (0.03, 0.09, 0.12), "hips": (-5, 0, 27), "spine": (-17, 4, 54), "head": (10, 0, -60), "arm_r": (78, 0, 82), "fore_r": (26, 0, 0), "hand_r": (-70, 0, 40), "grip_r": still},
        19: load_left,
        25: rest}, {
        "r": [(0, *right, 0), (1, *right, 0), (8, 0.150, 0.640, -4, 0, 6, 0.10), (18, 0.150, 0.640, -4, 0, 6, 0), (25, 0.175, 0.525, -8, 0, 10, 0.03)],
        "l": [(0, *left, 0), (5, *left, 0), (12, -0.175, 0.080, 30, -24, 14, 0.02), (19, -0.175, 0.080, 34, -8, 18, 0), (25, -0.185, 0.195, 34, 0, 24, 0.02)]}, (0.4, 8))
    # Left to right with the back of the hand: the left foot passes.
    load_right = {"base": (-0.02, 0.04, 0.085), "hips": (-2, 0, -18), "spine": (-6, 0, -44), "head": (4, 0, 48), "arm_r": (84, 6, -66), "fore_r": (46, 0, 0), "hand_r": (-52, 0, -16), "grip_r": still,
                  "arm_l": (44, 14, 10), "fore_l": (58, 0, 0)}
    act(mover, "attack_2", {
        0: load_left,
        4: {"base": (0.04, -0.01, 0.095), "hips": (0, 0, 26), "spine": (-4, 6, 60), "head": (0, 0, -66), "arm_r": (82, 0, 88), "fore_r": (72, 0, 0), "hand_r": (-58, 0, 34), "grip_r": still, "arm_l": (-14, 20, 0), "fore_l": (66, 0, 0)},
        7: {"base": (0.02, 0.04, 0.085), "hips": (-3, 0, -4), "spine": (-10, 0, 26), "head": (4, 0, -24), "arm_r": (88, 0, 50), "fore_r": (30, 0, 0), "hand_r": (-86, 0, 24), "grip_r": still},
        10: {"base": (-0.03, 0.10, 0.115), "hips": (-6, 0, -27), "spine": (-16, -6, -34), "head": (10, 0, 44), "arm_r": (88, 0, -52), "fore_r": (2, 0, 0), "hand_r": (-88, 0, -10), "grip_r": still, "arm_l": (54, 30, 0), "fore_l": (28, 0, 0)},
        13: {"base": (-0.03, 0.09, 0.12), "hips": (-5, 0, -27), "spine": (-13, -4, -55), "head": (8, 0, 60), "arm_r": (90, 8, -86), "fore_r": (16, 0, 0), "hand_r": (-76, 0, -42), "grip_r": still},
        19: load_right,
        25: rest}, {
        "l": [(0, -0.175, -0.320, 34, -8, 18, 0), (1, -0.175, -0.320, 34, -14, 18, 0), (8, -0.150, 0.640, 6, 0, 6, 0.10), (18, -0.150, 0.640, 10, 0, 8, 0), (25, -0.185, 0.195, 34, 0, 24, 0.07)],
        "r": [(0, 0.150, 0.240, -4, 0, 6, 0), (6, 0.155, 0.240, -14, -10, 8, 0), (11, 0.165, 0.240, -30, -26, 12, 0), (18, 0.165, 0.240, -30, -12, 14, 0), (25, 0.175, 0.525, -8, 0, 10, 0.06)]}, (0.4, 8))
    # Both hands high, the right knee rises, and the whole body falls with the blade when that foot stamps the ground.
    act(mover, "attack_3", {
        0: load_right,
        6: {"base": (-0.05, 0.02, 0.05), "hips": (6, 0, -30), "spine": (16, -8, -50), "head": (-8, 0, 66), "arm_r": (148, 12, -34), "fore_r": (64, 0, 0), "hand_r": (-4, 0, -14), "grip_r": still, "arm_l": (138, 4, -28), "fore_l": (62, 0, 0)},
        10: {"base": (-0.04, 0.06, 0.035), "hips": (8, 0, -18), "spine": (18, -4, -34), "head": (-8, 0, 42), "arm_r": (158, 6, -26), "fore_r": (52, 0, 0), "hand_r": (0, 0, -8), "grip_r": still, "arm_l": (146, 0, -20)},
        13: {"base": (0.01, 0.15, 0.12), "hips": (-8, 0, 12), "spine": (-22, 0, 14), "head": (16, 0, -14), "arm_r": (86, 0, 14), "fore_r": (6, 0, 0), "hand_r": (-62, 0, 0), "grip_r": still, "arm_l": (60, 20, 0), "fore_l": (30, 0, 0)},
        16: {"base": (0.03, 0.17, 0.215), "hips": (-14, 0, 26), "spine": (-36, 4, 40), "head": (34, 0, -44), "arm_r": (62, 0, 58), "fore_r": (6, 0, 0), "hand_r": (-34, 0, 24), "grip_r": still, "arm_l": (-40, 40, 0), "fore_l": (24, 0, 0)},
        21: {"base": (0.03, 0.155, 0.205), "hips": (-12, 0, 26), "spine": (-33, 4, 47), "head": (32, 0, -52), "arm_r": (52, 0, 70), "fore_r": (18, 0, 0), "hand_r": (-26, 0, 34), "grip_r": still, "arm_l": (-46, 42, 0)},
        29: {"base": (0.02, 0.06, 0.10), "hips": (-4, 0, 16), "spine": (-14, 0, 16), "head": (8, 0, -22), "arm_r": (38, 6, 24), "fore_r": (42, 0, 0), "hand_r": (-28, 0, 10), "grip_r": (-8, 0, -2), "arm_l": (-6, 20, -4), "fore_l": (34, 0, 0)},
        36: rest}, {
        "r": [(0, 0.165, -0.160, -30, -12, 14, 0), (2, 0.165, -0.160, -26, -26, 12, 0), (13, 0.150, 0.800, -4, 0, 6, 0.26), (27, 0.150, 0.800, -4, 0, 6, 0), (36, 0.175, 0.525, -8, 0, 10, 0.05)],
        "l": [(0, -0.150, 0.240, 10, 0, 8, 0), (10, -0.150, 0.240, 20, -12, 10, 0), (16, -0.165, 0.240, 32, -36, 14, 0), (24, -0.165, 0.240, 34, -24, 18, 0), (34, -0.185, 0.195, 34, 0, 24, 0.02)]}, (0.4, 12))
    # Coil, two whole turns over the left foot with the blade far from the body, brake on the right foot.
    act(mover, "spin", {
        0: rest,
        4: {"base": (0.03, -0.03, 0.13), "hips": (-3, 0, -12), "spine": (-8, 0, -40), "head": (4, 0, 50), "arm_r": (74, 0, -74), "fore_r": (40, 0, 0), "hand_r": (-52, 0, -30), "grip_r": still, "arm_l": (70, 0, 50), "fore_l": (40, 0, 0)},
        8: {"base": (-0.05, 0.0, 0.08), "hips": (-4, -4, 6), "spine": (-12, -8, 8), "head": (8, 6, 14), "arm_r": (84, 0, -58), "fore_r": (2, 0, 0), "hand_r": (-84, 0, -20), "grip_r": still, "arm_l": (80, 54, 0), "fore_l": (10, 0, 0)},
        14: {"base": (-0.05, 0.0, 0.07), "hips": (-4, -5, 6), "spine": (-12, -9, 14), "head": (8, 6, 4), "arm_r": (86, 0, -54), "fore_r": (2, 0, 0), "hand_r": (-84, 0, -14), "grip_r": still, "arm_l": (80, 60, 0), "fore_l": (10, 0, 0)},
        19: {"base": (0.03, 0.03, 0.15), "hips": (-6, 0, 14), "spine": (-20, 0, 36), "head": (14, 0, -40), "arm_r": (70, 0, 40), "fore_r": (14, 0, 0), "hand_r": (-60, 0, 20), "grip_r": still, "arm_l": (-20, 40, 0), "fore_l": (30, 0, 0)},
        26: rest}, {
        "l": [(0, *left, 0), (3, *left, 0), (8, -0.060, -0.080, 10, -14, 10, 0.02), (15, -0.060, -0.080, 10, -14, 10, 0), (20, -0.170, -0.240, 30, 0, 20, 0.01), (26, *left, 0)],
        "r": [(0, *right, 0), (4, *right, 0), (9, 0.270, -0.200, -16, -34, 14, 0.05), (14, 0.270, -0.200, -16, -34, 14, 0), (19, 0.200, 0.200, -8, 0, 12, 0.05), (26, *right, 0)]},
        turn=[(0, 0), (4, -30), (9, 170), (14, 540), (19, 708), (22, 722), (26, 720)])
    struck(mover, rest, right, left)


def struck(mover, rest, right, left, act=act):
    """The hit taken and the fall, the same for every hero. right and left: the feet of the stance."""
    # A heavy hit: the chest folds around it, two steps back, a knee and the free hand on the ground, and up again.
    act(mover, "hurt", {
        0: rest,
        3: {"base": (0.0, -0.10, 0.10), "hips": (10, 0, -8), "spine": (16, 6, -26), "head": (26, 0, 20), "arm_r": (34, -26, 0), "fore_r": (34, 0, 0), "hand_r": (-10, 0, 0), "grip_r": (-78, 0, 0), "arm_l": (62, 34, 0), "fore_l": (40, 0, 0)},
        8: {"base": (0.02, -0.12, 0.17), "hips": (-6, 0, -4), "spine": (-26, 4, -10), "head": (-8, 0, 10), "arm_r": (20, -30, 0), "fore_r": (40, 0, 0), "hand_r": (-14, 0, 0), "grip_r": (-40, 0, 0), "arm_l": (52, 18, -6), "fore_l": (66, 0, 0)},
        15: {"base": (0.02, -0.06, 0.46), "hips": (-14, 0, 6), "spine": (-34, 0, 8), "head": (6, 0, -6), "arm_r": (36, -22, 6), "fore_r": (24, 0, 0), "hand_r": (-10, 0, 0), "grip_r": (-14, 0, -8), "arm_l": (62, 10, -10), "fore_l": (30, 0, 0)},
        21: {"base": (0.02, -0.05, 0.45), "hips": (-12, 0, 6), "spine": (-28, 0, 6), "head": (18, 0, -6), "arm_r": (34, -20, 6), "fore_r": (26, 0, 0), "arm_l": (56, 10, -8), "fore_l": (36, 0, 0)},
        29: {"base": (0.0, 0.03, 0.17), "hips": (-10, 0, 10), "spine": (-18, 0, 0), "head": (12, 0, -4), "arm_r": (10, -18, 8), "fore_r": (24, 0, 0), "arm_l": (16, 16, -8), "fore_l": (30, 0, 0)},
        36: rest}, {
        "l": [(0, *left, 0), (1, *left, 0), (7, -0.200, -0.380, 24, -10, 16, 0.05), (10, -0.200, -0.380, 24, 0, 16, 0), (16, -0.190, 0.260, 10, 0, 10, 0.06), (25, -0.190, 0.260, 14, 0, 12, 0), (35, *left, 0.05)],
        "r": [(0, *right, 0), (4, *right, 0), (12, 0.170, -0.420, -8, -40, 8, 0.05), (16, 0.170, -0.420, -6, -72, 6, 0), (23, 0.170, -0.420, -6, -72, 6, 0), (31, *right, 0.05), (36, *right, 0)]}, weight=0.5)
    # The strength goes away from the legs, both knees hit the ground, and then the body falls forward over the sword arm.
    act(mover, "death", {
        0: rest,
        5: {"base": (0.0, -0.06, 0.10), "hips": (8, 0, -4), "spine": (14, 4, -14), "head": (20, 0, 10), "arm_r": (24, -26, 0), "fore_r": (30, 0, 0), "hand_r": (-6, 0, 0), "grip_r": (-76, 0, 0), "arm_l": (40, 26, 0), "fore_l": (44, 0, 0)},
        17: {"base": (0.0, -0.05, 0.475), "hips": (4, 0, 0), "spine": (-8, 0, 0), "head": (-22, 0, 0), "arm_r": (4, -16, 0), "fore_r": (22, 0, 0), "hand_r": (0, 0, 0), "grip_r": (-46, 0, 0), "arm_l": (4, 14, 0), "fore_l": (24, 0, 0)},
        22: {"base": (0.0, -0.02, 0.485), "hips": (-4, 2, 0), "spine": (-18, 4, 4), "head": (-26, 0, 0), "arm_r": (12, -14, 0), "fore_r": (18, 0, 0), "arm_l": (10, 12, 0), "fore_l": (20, 0, 0)},
        31: {"base": (0.02, 0.50, 0.60), "hips": (-60, 6, -4), "spine": (-16, 6, 4), "head": (10, 0, 0), "arm_r": (110, -20, 0), "fore_r": (30, 0, 0), "arm_l": (84, 24, 0), "fore_l": (60, 0, 0)},
        37: {"base": (0.02, 0.70, 0.815), "hips": (-88, 0, -6), "spine": (0, 4, 4), "head": (4, 0, 30), "arm_r": (160, -26, 0), "fore_r": (16, 0, 0), "hand_r": (0, 0, 0), "grip_r": (-70, 0, 0), "arm_l": (140, 60, 0), "fore_l": (40, 0, 0)},
        40: {"base": (0.02, 0.715, 0.795), "hips": (-86, 0, -6), "spine": (3, 4, 4), "head": (8, 0, 34)},
        45: {"base": (0.02, 0.74, 0.795), "hips": (-88, 0, -6), "spine": (0, 4, 4), "head": (2, 0, 38), "arm_r": (162, -26, 0), "fore_r": (14, 0, 0), "hand_r": (0, 0, 0), "grip_r": (-72, 0, 0), "arm_l": (142, 62, 0), "fore_l": (38, 0, 0)}}, {
        "r": [(0, *right, 0), (5, *right, 0), (17, 0.160, -0.420, -6, -72, 6, 0.04), (24, 0.160, -0.420, -6, -76, 6, 0), (38, 0.190, -0.610, -10, -104, 4, 0)],
        "l": [(0, *left, 0), (6, *left, 0), (16, -0.170, -0.400, 8, -72, 8, 0.03), (24, -0.170, -0.400, 8, -76, 8, 0), (38, -0.200, -0.590, 14, -104, 8, 0)]}, weight=0.6)
