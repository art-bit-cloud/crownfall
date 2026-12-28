"""Poses given by where the hands and the feet are, for the bodies with our bones. The joints of the arms and of the legs are solved, so a
hand that holds something and a foot that stands on the ground stay there by construction.
Everything is in the space of the model in Blender (z up). The way the body looks is `ahead`: +Y for the heroes, -Y for Dornak.
A turn is always from the standing body to the pose, so identity is the hand, the foot or the head as they were modelled."""
import math

import bpy
from mathutils import Euler, Matrix, Quaternion, Vector


def turn(x=0.0, y=0.0, z=0.0):
    """Degrees around the axes of the model."""
    return Euler([math.radians(a) for a in (x, y, z)]).to_quaternion()


def frame(way, side):
    """Three axes: along the bone, the hinge, and the third one."""
    way = way.normalized()
    side = (side - way * side.dot(way)).normalized()
    return Matrix((way, side, way.cross(side))).transposed()


class Curve:
    """A smooth line through the keys, that never goes past them: (time, value) with vectors, turns or numbers."""
    def __init__(self, keys):
        self.kind = type(keys[0][1])
        self.times, self.points = [], []
        for time, value in keys:
            point = [value] if isinstance(value, (int, float)) else list(value)
            if self.kind is Quaternion and self.points and sum(a * b for a, b in zip(point, self.points[-1])) < 0:
                point = [-a for a in point]
            self.times.append(time)
            self.points.append(point)

    def at(self, t):
        times, points = self.times, self.points
        if t <= times[0] or len(times) == 1:
            out = points[0]
        elif t >= times[-1]:
            out = points[-1]
        else:
            i = next(k for k in range(len(times) - 1) if t <= times[k + 1])
            d = times[i + 1] - times[i]
            s = (t - times[i]) / d
            out = [(2 * s**3 - 3 * s**2 + 1) * a + (s**3 - 2 * s**2 + s) * d * self._slope(i, k) + (3 * s**2 - 2 * s**3) * b + (s**3 - s**2) * d * self._slope(i + 1, k)
                   for k, (a, b) in enumerate(zip(points[i], points[i + 1]))]
        if self.kind is Quaternion:
            return Quaternion(out).normalized()
        return Vector(out) if self.kind is Vector else out[0]

    def _slope(self, j, k):
        if j == 0 or j == len(self.times) - 1:
            return 0.0
        a, b, c = (self.points[j + n][k] for n in (-1, 0, 1))
        before, after = (b - a) / (self.times[j] - self.times[j - 1]), (c - b) / (self.times[j + 1] - self.times[j])
        return 0.0 if before * after <= 0 else 2 * before * after / (before + after)


class Body:
    def __init__(self, arm, ahead):
        self.arm = arm
        self.ahead = Vector(ahead)
        self.rest = {b.name: b.matrix_local.copy() for b in arm.data.bones}
        self.at = {b.name: b.head_local.copy() for b in arm.data.bones}
        self.parent = {b.name: b.parent.name if b.parent else None for b in arm.data.bones}
        self.order = [b.name for b in arm.data.bones]
        self.strain = []

    def limb(self, made, names, goal, bend, stretch=0.997):
        """Two bones from the joint of the first to the goal. bend: to where the elbow or the knee points."""
        first, second, end = names
        root = made[self.parent[first]] @ self.at[first]
        one, two = (self.at[second] - self.at[first]).length, (self.at[end] - self.at[second]).length
        way = goal - root
        far = way.length
        if far > (one + two) * stretch:
            self.strain.append((end, round(far - (one + two) * stretch, 4)))
            far = (one + two) * stretch
            goal = root + way.normalized() * far
        far = max(far, abs(one - two) * 1.02)
        way.normalize()
        out = (bend - way * bend.dot(way)).normalized()
        along = (one * one - two * two + far * far) / (2 * far)
        joint = root + way * along + out * math.sqrt(max(one * one - along * along, 0.0))
        return root, joint, goal, way.cross(out)

    def pose(self, hips, hips_turn, spine, head, hands, feet, extra=None):
        """hips: how far from the standing place. spine, head: turns inside of their parent. hands, feet: side -> (place of the joint,
        turn, to where the elbow or the knee points, share of the twist that the forearm takes)."""
        self.strain = []
        extra = extra or {}
        made = {}
        for name in self.order:
            parent = self.parent[name]
            base = made[parent] if parent else Matrix.Identity(4)
            if name in made:
                continue
            at = self.at[name]
            local = Matrix.Identity(4)
            if name == "hips":
                local = Matrix.Translation(at + hips) @ hips_turn.to_matrix().to_4x4() @ Matrix.Translation(-at)
            elif name in ("spine", "head"):
                local = Matrix.Translation(at) @ (spine if name == "spine" else head).to_matrix().to_4x4() @ Matrix.Translation(-at)
            elif name in extra:
                value = extra[name]
                if isinstance(value, Matrix):
                    made[name] = value
                    continue
                local = Matrix.Translation(at) @ value.to_matrix().to_4x4() @ Matrix.Translation(-at)
            elif name[:4] in ("arm_", "leg_"):
                side = name[-1]
                chain = (name, ("fore_" if name[0] == "a" else "shin_") + side, ("hand_" if name[0] == "a" else "foot_") + side)
                goal, facing, bend, share = (hands if name[0] == "a" else feet)[side]
                root, joint, end, hinge = self.limb(made, chain, goal, bend)
                # at rest the elbow points back and the knee ahead
                out = -self.ahead if name[0] == "a" else self.ahead
                rest_way = [self.at[chain[1]] - self.at[chain[0]], self.at[chain[2]] - self.at[chain[1]]]
                for bone, place, way, old in ((chain[0], root, joint - root, rest_way[0]), (chain[1], joint, end - joint, rest_way[1])):
                    spin = frame(way, hinge) @ frame(old, old.cross(out)).transposed()
                    if bone == chain[1] and share:
                        # the forearm goes part of the way to the turn of the hand
                        rest_turn = (spin.transposed() @ facing.to_matrix()).to_quaternion()
                        axis = old.normalized()
                        angle = 2 * math.atan2(Vector((rest_turn.x, rest_turn.y, rest_turn.z)).dot(axis), rest_turn.w)
                        angle = (angle + math.pi) % math.tau - math.pi
                        spin = spin @ Matrix.Rotation(angle * share, 3, axis)
                    made[bone] = Matrix.Translation(place) @ spin.to_4x4() @ Matrix.Translation(-self.at[bone])
                made[chain[2]] = Matrix.Translation(end) @ facing.to_matrix().to_4x4() @ Matrix.Translation(-self.at[chain[2]])
                continue
            made[name] = base @ local
        return made

    def write(self, made, at_frame=None, places=("hips",)):
        """Puts the pose in the bones, with keys when a frame is given."""
        for name in self.order:
            parent = self.parent[name]
            here = made[name] @ self.rest[name]
            above = made[parent] @ self.rest[parent] if parent else Matrix.Identity(4)
            still = (self.rest[parent].inverted() if parent else Matrix.Identity(4)) @ self.rest[name]
            basis = still.inverted() @ above.inverted() @ here
            bone = self.arm.pose.bones[name]
            bone.rotation_mode = "QUATERNION"
            quat = basis.to_quaternion()
            if at_frame is not None and bone.rotation_quaternion.dot(quat) < 0:
                quat.negate()
            bone.rotation_quaternion = quat
            bone.location = basis.translation if name in places else (0, 0, 0)
            if at_frame is not None:
                bone.keyframe_insert("rotation_quaternion", frame=at_frame)
                if name in places:
                    bone.keyframe_insert("location", frame=at_frame)


def new_action(arm, name):
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = action
    for bone in arm.pose.bones:
        bone.rotation_mode = "QUATERNION"
        bone.rotation_quaternion = (1, 0, 0, 0)
    return action
