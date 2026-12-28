"""How Vharog moves. A pose says where the feet, the fists and the weight are; arms and legs are solved from there, so a sole on the
ground stays there. The cloak, the belly and the bag of the throat answer by themselves, later than the body.
Metres and degrees, in the space of the body: x to his right, y ahead, z up. One frame is one tick of the game (1/60 s)."""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import motion
from motion import curve, ease, rot

I3 = Matrix.Identity(3)
Y = Vector((0, 1, 0))
SIDES = (("r", 1), ("l", -1))


class Body(motion.Mover):
    def __init__(self, arm, data, plain):
        super().__init__(arm)
        self.k = data["size"]
        self.heavy = data["file"] == "rei"
        # what a pose has when it does not say
        self.plain = plain
        self.clips = {}
        motion.HEEL = {False: -.10, True: -.20}[self.heavy]
        motion.BALL = (self.at["toe_r"] - self.at["foot_r"]).y
        self.columns = {}
        for name in self.at:
            if name.startswith("cloak") or name.startswith("tab"):
                chain, row = name.rsplit("_", 1)
                self.columns.setdefault(chain, []).append(name)
        rows, tab = data["cloth"]["rows"], data["tabard"][1]
        self.ends = {c: Vector((self.at[n[-1]].x * 1.03, self.at[n[-1]].y * 1.03, (rows if c != "tab" else tab)[-1] * self.k)) for c, n in self.columns.items()}

    # --- one pose -------------------------------------------------------------

    def solve(self, s):
        """s: the pose. Returns {bone: turn in the world}, {bone: place}."""
        at = self.at
        world, place = {"root": I3}, {"root": Vector()}
        base = at["hips"] + Vector(s["base"])
        world["hips"], place["hips"] = rot(*s["hips"]), base

        def child(name, turn):
            up = self.parent[name]
            world[name] = world[up] @ turn
            place[name] = place[up] + world[up] @ (at[name] - at[up])
        child("spine", rot(*s["spine"]))
        child("chest", rot(*s["chest"]))
        child("belly", I3)
        child("neck", rot(*s["neck"]))
        child("head", rot(*s["head"]))
        child("jaw", rot(-s["jaw"][0]))
        child("throat", I3)
        self.lean = {}
        for side, sign in SIDES:
            x, y, lift, yaw, pitch, out, toe = s["foot_" + side]
            yaw_in = yaw * 1.0
            ankle, foot = self.sole(x * sign, y, pitch, yaw_in * sign, lift)
            # a leg that does not reach lifts the heel before it lets the foot slide
            hip = base + world["hips"] @ (at["leg_" + side] - at["hips"])
            whole = ((at["shin_" + side] - at["leg_" + side]).length + (at["foot_" + side] - at["shin_" + side]).length) * motion.STRETCH
            if (ankle - hip).length > whole and pitch <= 0:
                low, high = pitch, pitch - 62
                for _ in range(14):
                    middle = (low + high) / 2
                    a, f = self.sole(x * sign, y, middle, yaw_in * sign, lift)
                    if (a - hip).length > whole:
                        low = middle
                    else:
                        high = middle
                ankle, foot = self.sole(x * sign, y, high, yaw_in * sign, lift)
                pitch = high
            thigh, shin = "leg_" + side, "shin_" + side
            world[thigh], world[shin] = self.leg(side, world["hips"], base, ankle, out)
            place[thigh] = hip
            place[shin] = hip + world[thigh] @ (at[shin] - at[thigh])
            place["foot_" + side] = place[shin] + world[shin] @ (at["foot_" + side] - at[shin])
            world["foot_" + side] = foot
            # the toes stay on the ground while the heel goes up
            world["toe_" + side] = foot @ rot(max(0.0, -pitch) * max(0.0, 1 - lift / .12) + toe)
            place["toe_" + side] = place["foot_" + side] + foot @ (at["toe_" + side] - at["foot_" + side])
        blade = rot(0, 0, s["haft"][0]) @ rot(s["haft"][1]) @ rot(0, s["haft"][2])
        fist = Vector(s["fist"])
        free = rot(0, 0, s["palm"][0]) @ rot(s["palm"][1]) @ rot(0, s["palm"][2])
        share = min(max(s["lh"][0], 0.0), 1.0)
        on_haft = fist + blade @ Vector((0, s["grab"][0], 0))
        # the left fist closes on the handle from its own side
        left_blade = blade @ rot(0, s["grab"][1])
        spots = {"r": (fist, blade), "l": (Vector(s["hand"]).lerp(on_haft, share), free.to_quaternion().slerp(left_blade.to_quaternion(), share).to_matrix())}
        local = {}
        for side, sign in SIDES:
            goal, way = spots[side]
            clav = "clav_" + side
            rest = place["chest"] + world["chest"] @ (at["arm_" + side] - at["chest"])
            toward = world["chest"].transposed() @ (goal - rest)
            reach = .9 * self.k / 2.8
            up = min(max(toward.z / reach + .25, -.2), 1.0) * 24
            ahead = min(max(toward.y / reach - .1, -.4), 1.0) * 16
            child(clav, rot(0, -up * sign, ahead * sign))
            keep = at["spine"]
            at["spine"] = at[clav]
            pole = Vector(s["pole_" + side])
            pole.x *= sign
            before, self.far = self.far, 0.0
            local.update(self.hold(side, world[clav], place[clav], goal, way, pole, s["bend"][0]))
            at["spine"] = keep
            if self.far > .16:
                self.who += side
            self.far = max(self.far, before)
            for part in ("arm_", "fore_", "hand_", "grip_"):
                child(part + side, local[part + side])
            curl = s["curl_" + side][0]
            for f in range(4):
                a, b = (62, 78) if f else (-22, -10)
                if self.heavy:
                    a, b = (50, 66) if f else (-14, -8)
                child("f%da_%s" % (f, side), rot(0, a * curl * sign))
                child("f%db_%s" % (f, side), rot(0, b * curl * sign))
        child("prop", I3)
        place["prop"] = place["prop"] + world["grip_r"] @ Vector((0, s["slide"][0], 0))
        if s["loose"][0] > 0:
            way = (rot(0, 0, s["prop_way"][0]) @ rot(s["prop_way"][1]) @ rot(0, s["prop_way"][2])).to_quaternion()
            place["prop"] = place["prop"].lerp(Vector(s["prop_at"]), min(s["loose"][0], 1))
            world["prop"] = world["prop"].to_quaternion().slerp(way, min(s["loose"][0], 1)).to_matrix()
        return world, place

    # --- cloth ----------------------------------------------------------------

    def cloth(self, poses, loop, wind):
        """Hangs the cloak on the solved poses. Adds the turns of its bones to each one."""
        names = [c for c in self.columns]
        rows = {c: self.columns[c] for c in names}
        rest = {c: [self.at[b] for b in rows[c]] + [self.ends[c]] for c in names}
        root = {c: self.parent[rows[c][0]] for c in names}
        k = self.k / 2.8
        fat = 1.35 if self.heavy else 1.0
        limbs = [("leg_r", "shin_r", .115 * k * fat), ("leg_l", "shin_l", .115 * k * fat), ("shin_r", "foot_r", .10 * k * fat), ("shin_l", "foot_l", .10 * k * fat)]
        # the seat pushes the cloak too, as far as it already is at rest
        seat = self.at["hips"] - Vector((0, 0, .06 * self.k))
        fit = {c: [min((v - seat).length, (.20 if self.heavy else .12) * self.k) * .97 for v in rest[c]] for c in names}
        sideways = [(names[i], names[i + 1]) for i in range(len(names) - 1) if names[i][:5] == names[i + 1][:5] == "cloak"]
        now = {}
        run = list(range(len(poses)))
        order = (run[:-1] * 3 + run) if loop else [0] * 70 + run
        begin = len(order) - len(poses)
        steps = 3
        h = 1 / 60 / steps
        old = {}
        for tick, frame in enumerate(order):
            world, place = poses[frame]
            for c in names:
                up = world[root[c]]
                hang = place[root[c]] + up @ (rest[c][0] - self.at[root[c]])
                # the way it would hang if it were stiff: it turns with the body but does not lean with it all the way
                face = Quaternion((0, 0, 1), math.atan2(-up[0][1], up[1][1])).to_matrix()
                stiff = [hang]
                for i in range(1, len(rest[c])):
                    stiff.append(stiff[-1] + face @ (rest[c][i] - rest[c][i - 1]))
                if c not in now:
                    now[c], old[c] = [v.copy() for v in stiff], [v.copy() for v in stiff]
                now[c][0] = hang
                now[c].append(None)
                now[c][-1] = stiff
            for _ in range(steps):
                for c in names:
                    q, stiff = now[c][:-1], now[c][-1]
                    for i in range(1, len(q)):
                        speed = (q[i] - old[c][i]) / h
                        speed += (Vector((0, -wind[1], 0)) + Vector((-wind[0], 0, 0)) - speed) * (1.6 * h)
                        speed *= 1 - 2.2 * h
                        old[c][i] = q[i].copy()
                        q[i] = q[i] + speed * h + Vector((0, 0, -9.0)) * h * h + (stiff[i] - q[i]) * ((26 if self.heavy else 34) * h * h * 9)
                    now[c][:-1] = q
                for _ in range(4):
                    for c in names:
                        q = now[c]
                        for i in range(1, len(rest[c])):
                            length = (rest[c][i] - rest[c][i - 1]).length
                            way = q[i] - q[i - 1]
                            q[i] = q[i - 1] + way * (length / max(way.length, 1e-6))
                    for a, b in sideways:
                        for i in range(1, len(rest[a])):
                            wide = (rest[a][i] - rest[b][i]).length
                            way = now[b][i] - now[a][i]
                            far = max(way.length, 1e-6)
                            want = min(max(far, wide * .72), wide * 1.22)
                            move = way * ((want - far) / far * .5)
                            now[a][i] = now[a][i] - move
                            now[b][i] = now[b][i] + move
                    for c in names:
                        q = now[c]
                        behind = c != "tab"
                        for i in range(1, len(rest[c])):
                            for a, b, wide in limbs:
                                p0, p1 = place[a], place[b]
                                for share in (1.0, .5):
                                    point = q[i].lerp(q[i - 1], 1 - share)
                                    t = min(max((point - p0).dot(p1 - p0) / (p1 - p0).length_squared, 0), 1)
                                    out = point - p0.lerp(p1, t)
                                    if out.length < wide:
                                        push = out.normalized() if out.length > 1e-4 else Vector((0, -1 if behind else 1, 0))
                                        # cloth leaves by its own side of the leg
                                        push.y = -abs(push.y) - .3 if behind else abs(push.y) + .3
                                        move = push.normalized() * (wide - out.length) * share
                                        q[i] = q[i] + move
                                        # a leg lifts the cloth, it does not throw it
                                        old[c][i] = old[c][i] + move * .9
                            if behind:
                                out = q[i] - (place["hips"] + world["hips"] @ (seat - self.at["hips"]))
                                if out.length < fit[c][i]:
                                    move = out.normalized() * (fit[c][i] - out.length)
                                    move.y = -abs(move.y)
                                    q[i] = q[i] + move
                                    old[c][i] = old[c][i] + move * .9
                            if behind and world["hips"][2][2] > .6 and rest[c][-1].y < -.08 * self.k:
                                # and it stays behind him when he squats
                                most = place["hips"].y - .06 * self.k
                                if q[i].y > most:
                                    old[c][i].y += (most - q[i].y) * .9
                                    q[i].y = most
                            if q[i].z < .03:
                                q[i].z = .03
                            # it never folds over itself nor stands up
                            hang = q[-1][i] - q[-1][i - 1]
                            way = q[i] - q[i - 1]
                            for base, most in ([(hang, 1.45 if behind else .75)] + ([(q[i - 1] - q[i - 2], .95)] if i > 1 else [])):
                                angle = base.angle(way, 0)
                                if angle > most:
                                    way = base.rotation_difference(way).slerp(Quaternion(), 1 - most / angle) @ base.normalized() * way.length
                                    q[i] = q[i - 1] + way
            for c in names:
                now[c].pop()
            if tick >= begin:
                for c in names:
                    up = world[root[c]]
                    face = Quaternion((0, 0, 1), math.atan2(-up[0][1], up[1][1]))
                    for i, bone in enumerate(rows[c]):
                        was = face @ (rest[c][i + 1] - rest[c][i])
                        world[bone] = (was.rotation_difference(now[c][i + 1] - now[c][i]) @ face).to_matrix()

    # --- a clip ---------------------------------------------------------------

    def make(self, name, frames, pose, loop=False, wind=(0, 0), speed=0.0, events=None):
        """pose: function of the frame that gives a dictionary. wind: speed of the body to its right and ahead, for the cloth."""
        self.short, self.far = [], 0.0
        solved, specs, away = [], [], []
        count = frames + 1
        for frame in range(count):
            s = {**self.plain, **pose(frame % frames if loop else frame)}
            s = {key: tuple(value) if isinstance(value, (tuple, list, Vector)) else (value,) for key, value in s.items()}
            specs.append(s)
            was, self.far = self.far, 0.0
            self.who = ""
            solved.append(self.solve(s))
            if self.far > .16:
                away.append((frame, round(self.far, 2), self.who))
            self.far = max(was, self.far)
        if away:
            print("INFO   away", name, away[::4])
        self.cloth(solved, loop, wind)
        if loop:
            # the cloth closes the circle
            for i in range(12):
                share = (i + 1) / 13
                world = solved[count - 13 + i][0]
                for chain in self.columns.values():
                    for bone in chain:
                        world[bone] = world[bone].to_quaternion().slerp(solved[0][0][bone].to_quaternion(), ease(0, 1, share)).to_matrix()
            solved[-1] = solved[0]
        belly = self.wobble(solved, loop)
        action = bpy.data.actions.new(name)
        action.use_fake_user = True
        self.arm.animation_data_create()
        self.arm.animation_data.action = action
        last = {}
        for frame in range(count):
            world, place = solved[frame]
            for bone in self.arm.pose.bones:
                rest = bone.bone.matrix_local.to_3x3()
                up = self.parent[bone.name]
                turn = world[up].transposed() @ world[bone.name] if up else world[bone.name]
                quat = (rest.inverted() @ turn @ rest).to_quaternion()
                if bone.name in last and last[bone.name].dot(quat) < 0:
                    quat.negate()
                last[bone.name] = quat
                bone.rotation_quaternion = quat
                move = Vector()
                if bone.name == "hips":
                    move = place["hips"] - self.at["hips"]
                elif bone.name == "prop":
                    move = world["grip_r"].transposed() @ (place["prop"] - place["grip_r"])
                elif bone.name == "belly":
                    move = belly[frame]
                bone.location = rest.inverted() @ move
                bone.keyframe_insert("rotation_quaternion", frame=frame)
                if bone.name in ("hips", "prop", "belly"):
                    bone.keyframe_insert("location", frame=frame)
                if bone.name == "throat":
                    fill = specs[frame]["throat"][0]
                    big = Vector((1 + fill * (.30 if self.heavy else .14), 1 + fill * (.62 if self.heavy else .30), 1 + fill * (.42 if self.heavy else .20)))
                    bone.scale = (big.x, big.z, big.y)
                    bone.keyframe_insert("scale", frame=frame)
        if self.arm.animation_data.action_slot is None and action.slots:
            self.arm.animation_data.action_slot = action.slots[0]
        self.clips[name] = self.report(name, frames, specs, solved, loop, speed, events or {})
        return action

    def wobble(self, solved, loop):
        """The belly comes 3 or 4 frames after the pelvis."""
        out = []
        if not self.heavy:
            return [Vector()] * len(solved)
        spot = [place["belly"].copy() for _, place in solved]
        at, speed = spot[0].copy(), Vector()
        order = (list(range(len(solved) - 1)) * 3 + list(range(len(solved)))) if loop else [0] * 30 + list(range(len(solved)))
        for tick, i in enumerate(order):
            for _ in range(4):
                speed += ((spot[i] - at) * 420 - speed * 17) / 240
                at += speed / 240
            if tick >= len(order) - len(solved):
                off = solved[i][0]["spine"].transposed() @ (at - spot[i])
                off = Vector((min(max(off.x, -.05), .05), min(max(off.y, -.05), .05), min(max(off.z, -.075), .075)))
                out.append(off)
        return out

    def report(self, name, frames, specs, solved, loop, speed, events):
        """What the game needs to know: when each sole is on the ground and when it lands."""
        down = {}
        steps = []
        for side, _ in SIDES:
            on = [s["foot_" + side][2] < .006 for s in specs]
            down[side] = on
            for i in range(1, len(on)):
                if on[i] and not on[i - 1]:
                    steps.append([i, side])
        ranges = {}
        for side, on in down.items():
            found, begin = [], None
            for i, value in enumerate(on + [False]):
                if value and begin is None:
                    begin = i
                elif not value and begin is not None:
                    found.append([begin, i - 1])
                    begin = None
            ranges[side] = found
        two = []
        for i, s in enumerate(specs):
            if s["lh"][0] > .95:
                if two and two[-1][1] == i - 1:
                    two[-1][1] = i
                else:
                    two.append([i, i])
        slide = 0.0
        for side, _ in SIDES:
            for a, b in ranges[side]:
                track = [solved[i][1]["toe_" + side] for i in range(a, b + 1)]
                if loop and speed:
                    way = Vector((self.way[0], self.way[1], 0)) * speed / 60
                    track = [p + way * i for i, p in enumerate(track)]
                    if max((p - track[0]).to_2d().length for p in track) > .03:
                        print("INFO   slide", name, side, a, b, [round((p - track[0]).y, 3) for p in track][::3])
                    slide = max(slide, max((p - track[0]).to_2d().length for p in track))
                elif name.startswith(("idle", "guard")):
                    slide = max(slide, max((p - track[0]).to_2d().length for p in track))
        print("INFO %-10s %3d frames, leg short %2d (%.3f), hand away %.3f, slide %.3f, steps %s" % (name, frames, len(self.short), max(self.short, default=0), self.far, slide, steps))
        return {"ticks": frames, "loop": loop, "speed": speed, "steps": sorted(steps), "down_r": ranges["r"], "down_l": ranges["l"], "two": two, **events}

    way = (0, 1)


def keyed(keys):
    """keys: {frame: {channel: values}}. Each channel goes softly through the frames that speak of it."""
    channels = {}
    for frame in sorted(keys):
        for channel, value in keys[frame].items():
            value = value if isinstance(value, (tuple, list)) else (value,)
            channels.setdefault(channel, []).append((frame, value))

    def pose(frame):
        return {channel: tuple(curve([(f, v[i]) for f, v in track], frame) for i in range(len(track[0][1]))) for channel, track in channels.items()}
    return pose


def track(*steps):
    """The way of a foot: (frame, x, y, yaw, pitch, knee out, how high it went to get there). Between two places it flies in an arc.
    Returns a function of the frame."""
    def at(frame):
        if frame <= steps[0][0]:
            s = steps[0]
            return (s[1], s[2], 0.0, s[3], s[4], s[5], 0.0)
        for a, b in zip(steps, steps[1:]):
            if frame <= b[0]:
                t = (frame - a[0]) / (b[0] - a[0])
                e = t * t * (3 - 2 * t)
                mix = lambda i: a[i] + (b[i] - a[i]) * e
                high = b[6]
                lift = high * math.sin(math.pi * min(max(t, 0), 1)) if high > 0 else 0.0
                # an eighth number says that the sole is in the air in that moment
                lift += (a[7] if len(a) > 7 else 0) * (1 - e) + (b[7] if len(b) > 7 else 0) * e
                pitch = mix(4) - (24 * math.sin(math.pi * min(t * 1.8, 1)) if high > 0 else 0)
                return (mix(1), mix(2), lift, mix(3), pitch, mix(5), 0.0)
        s = steps[-1]
        return (s[1], s[2], 0.0, s[3], s[4], s[5], 0.0)
    return at


def act(body, name, frames, keys, right, left, flight=None, **more):
    """A clip that happens once. right, left: the arguments of track()."""
    pose, r, l = keyed(keys), track(*right), track(*left)

    def fly(foot, f, late):
        # both soles in the air: how high, and how much the toes hang
        high = curve(flight, f - late) if flight else 0
        return (*foot[:2], foot[2] + high, foot[3], foot[4] - min(high * 60, 38) * (1 if high > .02 else 0), *foot[5:]) if high > .004 else foot
    return body.make(name, frames, lambda f: {**pose(f), "foot_r": fly(r(f), f, 0), "foot_l": fly(l(f), f, 0)}, **more)


def stride(t, share, reach, lift, land, push, peak=.42):
    """One foot along the way it goes, from its landing: (place along the way, lift, pitch)."""
    if t < share:
        s = t / share
        return reach * (1 - 2 * s), 0.0, land * (1 - ease(0, .20, s)) + push * ease(.62, 1, s)
    s = (t - share) / (1 - share)
    # leaves with the speed of the ground and arrives with it, so the sole does not scrape
    v = -2 * reach * (1 - share) / share
    a, b = -reach, reach
    along = (2 * s**3 - 3 * s**2 + 1) * a + (s**3 - 2 * s**2 + s) * v + (-2 * s**3 + 3 * s**2) * b + (s**3 - s**2) * v
    high = lift * math.sin(math.pi * s ** (math.log(.5) / math.log(peak))) ** 1.15
    pitch = push * (1 - ease(0, .45, s)) + land * ease(.6, 1, s)
    return along, high, pitch
