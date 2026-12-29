"""Bones, weights, cloth and clips shared by the two bosses. Everything in metres, Z up, the boss looks at -Y."""
import math
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mesh import smooth

UP = np.array([0, 0, 1.0])


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def between(a, b):
    """The shortest turn from a to b (one or many)."""
    a, b = np.broadcast_arrays(unit(a), unit(b))
    v = np.cross(a, b); c = (a * b).sum(-1)[..., None, None]
    z = np.zeros(v.shape[:-1])
    k = np.stack([np.stack([z, -v[..., 2], v[..., 1]], -1), np.stack([v[..., 2], z, -v[..., 0]], -1), np.stack([-v[..., 1], v[..., 0], z], -1)], -2)
    return np.eye(3) + k + k @ k / np.maximum(1 + c, 1e-6)


def turn(axis, degrees):
    """Turn around an axis; many degrees give many turns."""
    x, y, z = unit(axis)
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    a = np.radians(np.asarray(degrees, float))[..., None, None]
    return np.eye(3) + np.sin(a) * k + (1 - np.cos(a)) * (k @ k)


def quats(m):
    """Matrices to quaternions w x y z, without jumps of sign."""
    m = np.asarray(m, float).reshape(-1, 3, 3)
    q = np.array([Matrix(x).to_quaternion()[:] for x in m])
    for i in range(1, len(q)):
        if q[i] @ q[i - 1] < 0:
            q[i] = -q[i]
    return q


def mats(q):
    w, x, y, z = np.moveaxis(unit(q), -1, 0)
    return np.stack([np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], -1),
                     np.stack([2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], -1),
                     np.stack([2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], -1)], -2)


def mix(a, b, t):
    """Between two rows of turns. t: one number or one for each frame."""
    a, b = np.broadcast_arrays(a, b)
    p, q = quats(a), quats(b)
    q = np.where((p * q).sum(1, keepdims=True) < 0, -q, q)
    t = np.broadcast_to(np.asarray(t, float), (len(p),))[:, None]
    ang = np.arccos(np.clip((p * q).sum(1, keepdims=True), -1, 1)); s = np.sin(ang)
    k0 = np.where(s > 1e-4, np.sin((1 - t) * ang) / np.maximum(s, 1e-9), 1 - t); k1 = np.where(s > 1e-4, np.sin(t * ang) / np.maximum(s, 1e-9), t)
    return mats(p * k0 + q * k1)


class Rig:
    """bones: {name: (parent, head, tail)}, parents first."""

    def __init__(self, name, bones):
        self.names = list(bones)
        self.parent = {b: v[0] for b, v in bones.items()}
        self.head = {b: np.array(v[1], float) for b, v in bones.items()}
        self.tail = {b: np.array(v[2], float) for b, v in bones.items()}
        data = bpy.data.armatures.new(name)
        self.arm = bpy.data.objects.new(name, data)
        bpy.context.scene.collection.objects.link(self.arm)
        bpy.context.view_layer.objects.active = self.arm
        bpy.ops.object.mode_set(mode="EDIT")
        for b in self.names:
            e = data.edit_bones.new(b)
            e.head, e.tail = self.head[b], self.tail[b]
            if self.parent[b]:
                e.parent = data.edit_bones[self.parent[b]]
        bpy.ops.object.mode_set(mode="OBJECT")
        self.rest = {b: np.array(data.bones[b].matrix_local.to_3x3()) for b in self.names}
        for p in self.arm.pose.bones:
            p.rotation_mode = "QUATERNION"
        self.arm.animation_data_create()
        self.clips = {}

    def dress(self, ob, weights):
        """weights: {bone: values of the points}. At most four bones on a point."""
        names = list(weights)
        m = np.stack([np.asarray(weights[n], float) for n in names], 1)
        if m.shape[1] > 4:
            keep = np.sort(m, axis=1)[:, -4][:, None]
            m = np.where(m >= keep, m, 0)
        m[m < .01] = 0
        assert (m.sum(1) > 0).all(), "points without bone: %d" % (m.sum(1) <= 0).sum()
        m /= m.sum(1, keepdims=True)
        for k, n in enumerate(names):
            if n not in self.head or not m[:, k].any():
                assert n in self.head or not m[:, k].any(), n
                continue
            g = ob.vertex_groups.new(name=n)
            for i in np.nonzero(m[:, k])[0]:
                g.add([int(i)], float(m[i, k]), "REPLACE")
        ob.parent = self.arm
        a = ob.modifiers.new("bones", "ARMATURE"); a.object = self.arm

    def solve(self, G, hips):
        """G: {bone: turns away from the rest, in the world}; bones that are missing follow the parent. Gives the place of each joint."""
        n = len(hips); P = {}
        for b in self.names:
            q = self.parent[b]
            if b not in G:
                G[b] = G[q] if q else np.tile(np.eye(3), (n, 1, 1))
            if not q:
                P[b] = np.asarray(hips, float)
            else:
                P[b] = P[q] + G[q] @ (self.head[b] - self.head[q])
        return P

    def end(self, G, P, b):
        return P[b] + G[b] @ (self.tail[b] - self.head[b])

    def bake(self, name, G, P, loop=False, places=()):
        """Writes a clip, a key on every frame. places: bones that also move away from the parent."""
        action = bpy.data.actions.new(name); action.use_fake_user = True
        self.arm.animation_data.action = action
        slot = action.slots.new("OBJECT", self.arm.name); self.arm.animation_data.action_slot = slot
        bag = action.layers.new("a").strips.new(type="KEYFRAME").channelbag(slot, ensure=True)
        n = len(P[self.names[0]]); at = np.arange(n, dtype=np.float32)

        def write(path, group, rows):
            for k in range(rows.shape[1]):
                c = bag.fcurves.new(path, index=k)
                c.keyframe_points.add(n)
                c.keyframe_points.foreach_set("co", np.stack([at, rows[:, k].astype(np.float32)], 1).ravel())
                c.keyframe_points.foreach_set("interpolation", np.ones(n, np.int32))
                c.update()
        for b in self.names:
            q = self.parent[b]; B = self.rest[b]
            local = (np.swapaxes(G[q], 1, 2) @ G[b]) if q else G[b]
            path = 'pose.bones["%s"].' % b
            write(path + "rotation_quaternion", b, quats(B.T @ local @ B))
            if not q or b in places:
                still = P[q] + G[q] @ (self.head[b] - self.head[q]) if q else self.head[b]
                d = P[b] - still
                if q:
                    d = np.einsum("nji,nj->ni", G[q], d)
                write(path + "location", b, d @ B)
        self.clips[name] = {"ticks": n - 1, "loop": loop}
        return action


def cloth(rig, chains, G, P, base, legs, loop=False, pull=.10, drag=.86, floor=0.0, gap=.10):
    """Skirt or robe: chains = {name of the chain: ([bones], angle in degrees, 0 ahead, 90 to his left)}.
    base: the bone it hangs from. legs: [(joint, joint, radius, radius)] that push it out from the inside.
    Each joint looks for its place in the still shape, late and hanging, and the legs and the floor push it."""
    n = len(P[base]); runs = 3 if loop else 1; names = list(chains)
    rest = np.array([[rig.head[b] for b in chains[c][0]] + [rig.tail[chains[c][0][-1]]] for c in names]) - rig.head[base]
    length = np.linalg.norm(np.diff(rest, axis=1), axis=2)
    rows = rest.shape[1]
    ang = np.radians([chains[c][1] for c in names])
    # how much each row hangs instead of turning together with the hips
    hang = np.linspace(.25, .9, rows)
    look = G[base][:, :, 1] * [1, 1, 0]; yaw = np.zeros((n, 3, 3))
    look = unit(look); yaw[:, :, 1] = look; yaw[:, :, 2] = UP; yaw[:, :, 0] = np.cross(look, UP)
    aim = np.stack([mix(G[base], yaw, h) for h in hang], 1)  # frame, row
    goal = P[base][:, None, None] + np.einsum("frij,crj->fcri", aim, rest)
    first = P[base][:, None] + np.einsum("fij,cj->fci", G[base], rest[:, 0])
    x = goal[0].copy(); v = np.zeros_like(x); out = np.zeros((n,) + x.shape)
    sub = 4
    # share of the way to the goal in each step: the hem is the latest
    k = np.linspace(pull * 2.2, pull * .55, rows)[None, :, None] / sub
    keep = drag ** (1 / sub)
    for f in range(-20, n * runs):
        now = 0 if f < 0 else f % n
        before = 0 if f <= 0 else (f - 1) % n
        jump = loop and f > 0 and now == 0
        for s in range(sub):
            t = (s + 1) / sub
            if jump:
                g, r, yw, c0 = goal[0], first[0], yaw[0], P[base][0]
            else:
                g = goal[before] * (1 - t) + goal[now] * t; r = first[before] * (1 - t) + first[now] * t; yw = yaw[now]; c0 = P[base][before] * (1 - t) + P[base][now] * t
            v = v * keep + (g - x) * k * .35
            x = x + v + (g - x) * k * .5
            for again in range(3):
                x[:, 0] = r
                for c in legs:
                    a = P[c[0]][before] * (1 - t) + P[c[0]][now] * t if not jump else P[c[0]][0]
                    b = (P[c[1]][before] * (1 - t) + P[c[1]][now] * t if not jump else P[c[1]][0])
                    d = b - a
                    w = np.clip(((x - a) @ d) / (d @ d), 0, 1)[..., None]
                    near = a + d * w; ray = (c[2] + (c[3] - c[2]) * w)
                    # outwards, seen from the middle of the skirt at that height
                    side = yw @ np.stack([np.sin(ang), -np.cos(ang), np.zeros(len(ang))])
                    side = side.T[:, None]
                    away = x - near; flat = away - side * (away * side).sum(-1, keepdims=True)
                    miss = np.linalg.norm(flat, axis=-1, keepdims=True)
                    # a leg between two columns lifts both of them, and more the further it is from the middle
                    arm = near - c0; arm[..., 2] = 0; reach = np.linalg.norm(arm, axis=-1, keepdims=True)
                    ahead = (arm @ -yw[:, 1])[..., None] / np.maximum(reach, 1e-6)
                    behind = np.clip((.82 - ahead) / .3, 0, 1) * np.clip((reach - .08) / .1, 0, 1)
                    room = gap + behind * .27 * reach
                    fall = np.clip((miss - ray * .5 - room * .55) / (ray * .5 + room * .6), 0, 1)
                    need = (ray + .02 + behind * .07 * reach) * np.sqrt(1 - fall ** 2)
                    high = (away * side).sum(-1, keepdims=True)
                    push = np.where((fall < 1) & (high < need) & (high > -.6), need - high, 0)
                    push[:, 0] = 0; push[np.abs(ang) < .3] = 0  # the strip in the slit lets the legs through
                    x = x + side * push * .9; v = v + side * push * .06
                low = floor - x[..., 2]
                x[..., 2] = np.where(low > 0, floor, x[..., 2])
                for j in range(1, rows):
                    e = x[:, j] - x[:, j - 1]
                    x[:, j] = x[:, j - 1] + unit(e) * length[:, j - 1:j]
        if f >= 0:
            out[now] = x
    for i, c in enumerate(names):
        for j, b in enumerate(chains[c][0]):
            old = aim[:, j] @ (rest[i, j + 1] - rest[i, j])
            G[b] = between(old, out[:, i, j + 1] - out[:, i, j]) @ aim[:, j]
            P[b] = out[:, i, j]
    return out
