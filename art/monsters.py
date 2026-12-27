"""The enemies of Crownfall that came as finished bodies: Devorador, Guardião da Ruína and Capataz das Correntes.
They keep the pose in which they were made. The weights come from the heat of the bones, so skirts and jaws have bones of their own,
and the clips come from motion.py, where the feet are decided first.
Joints and distances were read with every body at 2 m, right side; SIZE turns them into the size in the game."""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

import motion

STILL = (0, 0, 0)


class Beast(motion.Mover):
    """A Mover whose skirt follows the legs. chains: {name: angle around the body, 0 in front, 90 on the right}."""
    chains = {}
    size = 1.0
    # the cloth is open in front: a leg that goes high comes out between the two sides instead of lifting them
    split = False

    def dress(self, local, world, hips):
        def pitch(way):
            way = hips.transposed() @ way
            return math.degrees(math.atan2(way.y, -way.z))
        down = Vector((0, 0, -1))
        # straight to the ground, and each limb less the angle it has at rest
        hang = max(-50.0, min(50.0, pitch(down)))
        limb = lambda name: pitch(world[name] @ down)
        thigh = {s: limb("leg_" + s) for s in "rl"}
        shin = {s: limb("shin_" + s) for s in "rl"}
        for name, degrees in self.chains.items():
            front, side = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
            share = {"r": min(1.0, max(0.0, 0.9 + 1.6 * side)), "l": min(1.0, max(0.0, 0.9 - 1.6 * side))}
            if front > 0.3:
                push = max(max(0.0, thigh[s]) * share[s] for s in "rl")
                upper = max(hang * 0.7, push * 0.95)
                lower = (hang - upper) * 0.55
            elif front < -0.3:
                push = min(min(0.0, thigh[s] * 0.9, (thigh[s] + shin[s]) * 0.45) * share[s] for s in "rl")
                upper = min(hang * 0.7, push)
                lower = min(0.0, min(shin[s] * share[s] for s in "rl") - upper) * 0.45
            else:
                s = "r" if side > 0 else "l"
                upper = thigh[s] * 0.6 + hang * 0.3
                lower = (hang - upper) * 0.4
            aside = 0.0
            if self.split and front > -0.4 and abs(side) > 0.2:
                s = "r" if side > 0 else "l"
                free = motion.ease(24.0, 56.0, thigh[s] - max(hang, 0.0) if thigh[s] > 0 else 0.0)
                aside = (-46.0 if s == "r" else 46.0) * free * (1.0 if front > 0.3 else 0.6)
                upper += (min(upper, hang + 26.0) - upper) * free
                lower += (-8.0 - lower) * free
            local[name + "_0"] = motion.rot(max(-75.0, min(95.0, upper)), aside)
            local[name + "_1"] = motion.rot(max(-60.0, min(60.0, lower)))
        return super().dress(local, world, hips)


def heat(ob, bones, apart=()):
    """Weights from the heat that each bone sends through the body. bones: {name: (head, tail)}."""
    # the heat needs a closed skin and does not work on small distances
    clean = bmesh.new()
    clean.from_mesh(ob.data)
    bmesh.ops.remove_doubles(clean, verts=clean.verts, dist=0.0004)
    clean.to_mesh(ob.data)
    clean.free()
    big = 10.0
    ob.data.transform(Matrix.Scale(big, 4))
    data = bpy.data.armatures.new("Heat")
    arm = bpy.data.objects.new("Heat", data)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (head, tail) in bones.items():
        bone = data.edit_bones.new(name)
        bone.head, bone.tail = head * big, tail * big
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    ob.parent = None
    ob.modifiers.clear()
    bpy.data.objects.remove(arm)
    ob.data.transform(Matrix.Scale(1 / big, 4))
    count = len(ob.data.vertices)
    names = [g.name for g in ob.vertex_groups]
    w = np.zeros((count, len(names)))
    for v in ob.data.vertices:
        for g in v.groups:
            w[v.index, g.group] = g.weight
    p = np.empty(count * 3)
    ob.data.vertices.foreach_get("co", p)
    p = p.reshape(-1, 3)
    # cloth that hangs beside the hand does not go with it. apart: (below this height, closer to the middle than this)
    cloth = np.zeros(count, bool)
    for low, near in apart:
        side = (p[:, 2] < low) & (abs(p[:, 0]) < near)
        cloth |= side
        for i, name in enumerate(names):
            if name.startswith(("arm", "fore", "hand")):
                w[side, i] = 0
    # a limb never pulls the other side
    for i, name in enumerate(names):
        if name[-2:] in ("_r", "_l"):
            away = p[:, 0] * (1 if name.endswith("r") else -1)
            w[:, i] *= np.clip(away / 0.05 + 0.5, 0, 1)
    lost = w.sum(1) < 0.05
    if lost.any():
        ends = [(np.array(bones[n][0]), np.array(bones[n][1])) for n in names]
        for i in np.nonzero(lost)[0]:
            far = []
            for a, b in ends:
                t = np.clip((p[i] - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
                far.append(np.linalg.norm(p[i] - a - t * (b - a)))
            w[i] = 0
            w[i, int(np.argmin(far))] = 1
    # four bones at most, as the game does
    keep = np.sort(w, axis=1)[:, -4][:, None]
    w = np.where(w >= keep, w, 0)
    w /= w.sum(1, keepdims=True)
    # and the skin that joined the two would stretch like gum
    arms = w[:, [name.startswith(("arm", "fore", "hand")) for name in names]].sum(1) > 0.4
    cut = bmesh.new()
    cut.from_mesh(ob.data)
    bridges = [f for f in cut.faces if any(cloth[v.index] for v in f.verts) and any(arms[v.index] for v in f.verts)]
    bmesh.ops.delete(cut, geom=bridges, context="FACES_ONLY")
    cut.to_mesh(ob.data)
    cut.free()
    print("INFO bridges: %d faces" % len(bridges))
    ob.vertex_groups.clear()
    for i, name in enumerate(names):
        group = ob.vertex_groups.new(name=name)
        for v in np.nonzero(w[:, i] > 0.01)[0]:
            group.add([int(v)], float(w[v, i]), "REPLACE")
    print("INFO heat: %d of %d without heat" % (int(lost.sum()), count))


def eyes(kit, ob, box, keep, strength):
    """The paint of the eyes becomes light. box: limits of (side, y, z). keep: function of the colors that says which paint is eye."""
    tree = ob.material_slots[0].material.node_tree
    source = next(n for n in tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name)
    p = kit["read"](source.image)
    size = p.shape[0]
    mask = np.zeros((size, size), bool)
    uv = ob.data.uv_layers.active.data
    for face in ob.data.polygons:
        c = face.center
        if all(a <= v <= b for v, (a, b) in zip((abs(c.x), c.y, c.z), box)):
            at = np.array([uv[i].uv for i in face.loop_indices]) * size
            (u0, v0), (u1, v1) = np.floor(at.min(0)).astype(int), np.ceil(at.max(0)).astype(int)
            mask[max(v0, 0):v1 + 1, max(u0, 0):u1 + 1] = True
    mask &= keep(p[:, :, 0], p[:, :, 1], p[:, :, 2])
    light = np.zeros_like(p)
    light[:, :, 3] = 1
    light[mask, :3] = p[mask, :3] / np.maximum(p[mask, :3].max(1, keepdims=True), 0.01)
    image = bpy.data.images.new(ob.name + "_emission", size, size)
    image.pixels.foreach_set(light.astype(np.float32).ravel())
    image.pack()
    node = tree.nodes.new("ShaderNodeTexImage")
    node.image = image
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    tree.links.new(node.outputs["Color"], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = strength
    print("INFO eyes: %d pixels" % int(mask.sum()))


# height in the game, faces, light, how far the body goes ahead so that the feet are under the origin, joints, extra bones and skirt.
# skirt: (angles, top z, middle z, low z, half width and y in front and behind at the top, the same at the bottom)
BODIES = {
    "devourer": {
        "height": 2.05, "faces": 15000, "bright": 1.15, "ahead": 0.16, "sole": (-0.11, 0.24),
        "joints": {"shoulder": (0.36, -0.10, 1.60), "elbow": (0.46, -0.13, 1.22), "wrist": (0.49, 0.00, 0.90), "hand": (0.48, 0.05, 0.78), "tip": (0.42, 0.08, 0.55),
                   "hips": (0, -0.30, 1.12), "spine": (0, -0.28, 1.26), "head": (0, 0.06, 1.70), "crown": (0, 0.42, 1.84),
                   "hip": (0.17, -0.28, 1.02), "knee": (0.20, -0.18, 0.62), "ankle": (0.24, -0.25, 0.18), "toe": (0.26, 0.06, 0.05)},
        "extra": {"jaw": ("head", (0, 0.12, 1.62), (0, 0.46, 1.58))},
        "skirt": ((0, 180), 1.08, 0.78, 0.44, (0.06, -0.10, -0.45), (0.05, -0.12, -0.46)),
    },
    "guardian": {
        "height": 2.65, "faces": 34000, "bright": 1.35, "ahead": 0.0, "sole": (-0.08, 0.20),
        "joints": {"shoulder": (0.33, 0.0, 1.57), "elbow": (0.43, 0.0, 1.27), "wrist": (0.50, 0.08, 1.02), "hand": (0.49, 0.12, 0.91), "tip": (0.46, 0.14, 0.80),
                   "hips": (0, 0.0, 1.12), "spine": (0, 0.0, 1.24), "head": (0, 0.08, 1.64), "crown": (0, 0.14, 1.92),
                   "hip": (0.17, 0.02, 1.00), "knee": (0.27, 0.08, 0.65), "ankle": (0.29, 0.0, 0.20), "toe": (0.31, 0.22, 0.05)},
        "extra": {},
        "skirt": ((0, 50, 90, 130, 180, 230, 270, 310), 1.10, 0.82, 0.50, (0.24, 0.17, -0.18), (0.36, 0.21, -0.25)),
        "eyes": (((0.0, 0.10), (0.05, 0.3), (1.74, 1.86)), lambda r, g, b: (r > 0.25) & (r > 1.9 * np.maximum(g, b)), 4.0),
    },
    "chainer": {
        "height": 2.85, "faces": 38000, "bright": 1.35, "ahead": 0.0, "sole": (-0.10, 0.20),
        "joints": {"shoulder": (0.29, -0.07, 1.58), "elbow": (0.40, -0.09, 1.24), "wrist": (0.46, 0.0, 0.97), "hand": (0.46, 0.04, 0.88), "tip": (0.43, 0.05, 0.78),
                   "hips": (0, 0.0, 1.10), "spine": (0, -0.02, 1.24), "head": (0, -0.02, 1.66), "crown": (0, 0.04, 1.96),
                   "hip": (0.14, 0.0, 1.00), "knee": (0.21, 0.05, 0.58), "ankle": (0.27, -0.02, 0.17), "toe": (0.32, 0.20, 0.04)},
        "extra": {},
        "skirt": ((0, 45, 90, 135, 180, 225, 270, 315), 1.08, 0.72, 0.14, (0.21, 0.20, -0.16), (0.40, 0.22, -0.26)),
        "apart": ((0.96, 0.345), (0.80, 0.40)),
        "eyes": (((0.0, 0.10), (0.05, 0.3), (1.72, 1.90)), lambda r, g, b: (b > 0.22) & (b > 1.35 * r), 5.0),
    },
}


def build(mm, name):
    """Loads the body, gives it bones and returns (mover, rig). mm: make_models, which has the common tools."""
    data = BODIES[name]
    k = data["height"] / 2.0
    mm.reset()
    kit = mm.forge()
    body = kit["load"](name + "_v1", 180, data["height"], data["faces"], 2048, data["bright"])
    body.name = body.data.name = name.capitalize()
    ahead = Vector((0, data["ahead"], 0))
    body.data.transform(Matrix.Translation(ahead * k))
    j = {key: (Vector(at) + ahead) * k for key, at in data["joints"].items()}
    if "eyes" in data:
        box, keep, strength = data["eyes"]
        eyes(kit, body, [(a * k, b * k) for a, b in box], keep, strength)
    bones = {"hips": (j["hips"], j["spine"]), "spine": (j["spine"], j["head"]), "head": (j["head"], j["crown"])}
    joints = {"hips": j["hips"], "spine": j["spine"], "head": j["head"]}
    for s, sign in (("r", 1), ("l", -1)):
        m = {key: Vector((v.x * sign, v.y, v.z)) for key, v in j.items()}
        for bone, start, end in (("arm", "shoulder", "elbow"), ("fore", "elbow", "wrist"), ("hand", "wrist", "tip"), ("leg", "hip", "knee"), ("shin", "knee", "ankle"), ("foot", "ankle", "toe")):
            bones[bone + "_" + s] = (m[start], m[end])
            joints[bone + "_" + s] = m[start]
    extra = []
    for bone, (parent, head, tail) in data["extra"].items():
        head, tail = [(Vector(v) + ahead) * k for v in (head, tail)]
        bones[bone] = (head, tail)
        extra.append((bone, parent, head))
    chains, chain_bones = skirt(data["skirt"], ahead, k)
    bones.update(chain_bones[0])
    extra += chain_bones[1]
    heat(body, bones, [(z * k, x * k) for z, x in data.get("apart", ())])
    arm = mm.rig(body, joints=joints, cape={}, extra=extra)
    motion.HEEL, motion.BALL = data["sole"][0] * k, data["sole"][1] * k
    mover = Beast(arm)
    mover.chains, mover.size = chains, k
    return mover, arm


def skirt(shape, ahead, k):
    """The bones of the cloth around the hips: ({chain: angle}, ({bone: (head, tail)}, extra bones for rig()))."""
    angles, top, middle, low, wide, wide_low = shape
    chains, bones, extra = {}, {}, []
    for i, degrees in enumerate(angles):
        a = math.radians(degrees)

        def at(ring, z):
            half, front, back = ring
            y = (front + back) / 2 + (front - back) / 2 * math.cos(a)
            return (Vector((half * math.sin(a), y, z)) + ahead) * k
        share = (top - middle) / (top - low)
        start, end = at(wide, top), at(wide_low, low)
        knee = start.lerp(end, share)
        knee.z = middle * k
        chain = "skirt%d" % i
        chains[chain] = degrees
        bones[chain + "_0"], bones[chain + "_1"] = (start, knee), (knee, end)
        extra += [(chain + "_0", "hips", start), (chain + "_1", chain + "_0", knee)]
    return chains, (bones, extra)


def act(mover, name, keys, feet, **more):
    """motion.act with the distances of a body of 2 m."""
    k = mover.size
    keys = {f: {b: tuple(c * k for c in v) if b == "base" else v for b, v in key.items()} for f, key in keys.items()}
    feet = {s: [(f, x * k, y * k, turn, pitch, out, up * k, *(h * k for h in high)) for f, x, y, turn, pitch, out, up, *high in track] for s, track in feet.items()}
    motion.act(mover, name, keys, feet, **more)


def stand(mover, name, frames, breaths, stance, arms, breath, hang):
    k = mover.size
    hips, sway, trunk, look, feet = stance
    feet = {s: (x * k, y * k, turn, out) for s, (x, y, turn, out) in feet.items()}
    motion.stand(mover, name, frames, breaths, (tuple(v * k for v in hips), tuple(v * k for v in sway), trunk, look, feet), arms, breath, hang)


def travel(mover, frames, speed, plan, arms, name="walk", left_lands=0.38):
    k = mover.size
    meters = ("reach", "width", "swing_out", "shift", "surge", "sink", "bob")
    plan = {key: v * k if key in meters else [(t, h * k) for t, h in v] if key == "lift" else v for key, v in plan.items()}
    motion.travel(mover, name, frames, speed, plan, arms, left_lands)


def hold(stance, arms, breath, hang):
    """The first pose of the idle, for the actions that start and end there."""
    return motion.first(stance, arms, breath, hang)


def spots(stance):
    """The feet of the stance as act() wants them, without the frame: (x, y, turn, pitch, knee out)."""
    return [(x, y, turn, 0, out) for x, y, turn, out in (stance[4]["r"], stance[4]["l"])]


wave = motion.wave


def devourer(mm):
    """Runs hunched with long arms, claws with one hand after the other and leaps to bite."""
    mover, arm = build(mm, "devourer")
    stance = ((0.0, 0.02, 0.055), (0.022, 0.012), (-4, 0, 6, -8, 0, 2), (4, 0, 0, 16), {"r": (0.27, -0.02, -4, 8), "l": (-0.27, -0.17, 8, 12)})
    arms = {"arm_r": (8, -8, 6), "fore_r": (24, 0, 0), "hand_r": (6, 0, 0), "arm_l": (16, 10, -6), "fore_l": (30, 0, 0), "hand_l": (6, 0, 0), "jaw": (8, 0, 0)}
    stand(mover, "idle", 150, 2, stance, arms, 3.2, 0.3)
    rest = hold(stance, arms, 3.2, 0.3)

    def swing(t):
        found = {"jaw": (7 + 5 * wave(t, 0.1, 2), 0, 0)}
        for side, out in (("r", 1), ("l", -1)):
            now, late = -out * wave(t, 0.02), -out * wave(t, 0.10)
            found.update({"arm_" + side: (22 + 34 * now, -12 * out, 10 * out), "fore_" + side: (34 + 18 * late, 0, 0), "hand_" + side: (8 + 14 * -out * wave(t, 0.18), 0, 0)})
        return found
    travel(mover, 36, 4.4, {
        "ground": 0.40, "reach": 0.44, "width": 0.20, "toes": 0, "knee_out": 10, "swing_out": 0.03,
        "roll": [(0, 12), (0.2, 0), (0.5, 0), (0.75, -14), (1, -40)], "lift": [(0, 0), (0.32, 0.24), (0.64, 0.14), (1, 0)], "ankle": [(0.25, -66), (0.60, -14), (0.88, 14)],
        "lead": 0.0, "low": 0.12, "shift": 0.035, "surge": 0.02, "sink": 0.12, "bob": 0.045, "tuck": 2.5, "drop": 6, "turn": 12, "twist": 18, "lean": -14, "chin": 10, "nod": 4}, swing)
    r, l = spots(stance)
    act(mover, "claw", {
        0: rest,
        14: {"base": (0.03, -0.10, 0.12), "hips": (2, 0, -20), "spine": (12, 0, -34), "head": (-4, 0, 46), "jaw": (16, 0, 0), "arm_r": (96, 24, -44), "fore_r": (74, 0, 0), "hand_r": (-24, 0, 0), "arm_l": (52, 10, 10), "fore_l": (40, 0, 0)},
        27: {"base": (0.03, -0.12, 0.13), "hips": (3, 0, -24), "spine": (15, 0, -40), "head": (-6, 0, 54), "jaw": (20, 0, 0), "arm_r": (108, 26, -52), "fore_r": (80, 0, 0), "hand_r": (-28, 0, 0)},
        33: {"base": (0.0, 0.10, 0.15), "hips": (-8, 0, 22), "spine": (-22, 0, 34), "head": (12, 0, -42), "jaw": (-6, 0, 0), "arm_r": (74, 0, 46), "fore_r": (14, 0, 0), "hand_r": (34, 0, 0), "arm_l": (-26, 26, 0), "fore_l": (50, 0, 0)},
        44: {"base": (0.0, 0.10, 0.15), "hips": (-8, 0, 24), "spine": (-24, 0, 44), "head": (14, 0, -50), "jaw": (6, 0, 0), "arm_r": (50, 0, 62), "fore_r": (34, 0, 0), "hand_r": (26, 0, 0)},
        70: rest}, {
        "r": [(0, *r, 0), (27, *r, 0), (33, 0.26, 0.30, -4, 0, 8, 0.08), (50, 0.26, 0.30, -4, 0, 8, 0), (66, *r, 0.05)],
        "l": [(0, *l, 0), (3, *l, 0), (13, -0.28, -0.28, 14, 0, 14, 0.05), (28, -0.28, -0.28, 14, 0, 14, 0), (34, -0.28, -0.28, 14, -26, 12, 0), (50, -0.28, -0.28, 14, -20, 12, 0), (62, *l, 0.04)]})
    # the game moves the body between the crouch and the bite
    act(mover, "bite", {
        0: rest,
        16: {"base": (0.0, -0.10, 0.27), "hips": (-14, 0, 0), "spine": (-14, 0, 0), "head": (24, 0, 0), "jaw": (4, 0, 0), "arm_r": (-26, -18, 0), "fore_r": (50, 0, 0), "arm_l": (-26, 18, 0), "fore_l": (50, 0, 0)},
        20: {"base": (0.0, -0.08, 0.28), "hips": (-16, 0, 0), "spine": (-14, 0, 0), "head": (26, 0, 0), "jaw": (8, 0, 0), "arm_r": (-32, -20, 0), "fore_r": (54, 0, 0), "arm_l": (-32, 20, 0), "fore_l": (54, 0, 0)},
        30: {"base": (0.0, 0.10, -0.42), "hips": (-20, 0, 0), "spine": (16, 0, 0), "head": (26, 0, 0), "jaw": (-24, 0, 0), "arm_r": (112, 26, 0), "fore_r": (50, 0, 0), "hand_r": (-20, 0, 0), "arm_l": (112, -26, 0), "fore_l": (50, 0, 0), "hand_l": (-20, 0, 0)},
        41: {"base": (0.0, 0.12, 0.26), "hips": (-26, 0, 0), "spine": (-22, 0, 0), "head": (4, 0, 0), "jaw": (26, 0, 0), "arm_r": (62, 6, 14), "fore_r": (14, 0, 0), "hand_r": (20, 0, 0), "arm_l": (62, -6, -14), "fore_l": (14, 0, 0), "hand_l": (20, 0, 0)},
        52: {"base": (0.0, 0.10, 0.25), "hips": (-24, 0, 0), "spine": (-22, 0, 12), "head": (6, 0, 20), "jaw": (26, 0, 0)},
        60: {"base": (0.0, 0.08, 0.22), "hips": (-20, 0, 0), "spine": (-20, 0, -10), "head": (6, 0, -18), "jaw": (18, 0, 0), "arm_r": (40, 0, 10), "fore_r": (24, 0, 0), "arm_l": (40, 0, -10), "fore_l": (24, 0, 0)},
        88: rest}, {
        "r": [(0, *r, 0), (20, *r, 0), (30, 0.24, -0.24, 0, -50, 12, 0.36), (40, 0.29, 0.10, -6, 0, 16, 0.06), (66, 0.29, 0.10, -6, 0, 16, 0), (82, *r, 0.05)],
        "l": [(0, *l, 0), (20, *l, 0), (30, -0.24, -0.34, 0, -56, 12, 0.36), (40, -0.29, 0.02, 6, 0, 16, 0.06), (70, -0.29, 0.02, 6, 0, 16, 0), (86, *l, 0.05)]}, weight=0.5)
    act(mover, "hurt", {
        0: rest,
        3: {"base": (0.0, -0.12, 0.08), "hips": (10, 0, -10), "spine": (24, 6, -22), "head": (26, 0, 18), "jaw": (-14, 0, 0), "arm_r": (56, 34, 0), "fore_r": (24, 0, 0), "arm_l": (62, -34, 0), "fore_l": (30, 0, 0)},
        9: {"base": (0.0, -0.10, 0.14), "hips": (4, 0, -6), "spine": (6, 4, -10), "head": (4, 0, 8), "jaw": (4, 0, 0), "arm_r": (24, 10, 0), "fore_r": (40, 0, 0), "arm_l": (30, -10, 0), "fore_l": (44, 0, 0)},
        20: rest}, {
        "r": [(0, *r, 0), (20, *r, 0)], "l": [(0, *l, 0), (1, *l, 0), (7, -0.28, -0.36, 14, 0, 14, 0.05), (11, -0.28, -0.36, 14, 0, 14, 0), (20, *l, 0.03)]}, weight=0.5)
    act(mover, "death", {
        0: {**rest, "spine": (26, 0, 10), "head": (24, 0, -14), "jaw": (-16, 0, 0)},
        10: {"base": (0.0, -0.06, 0.05), "hips": (20, 0, 0), "spine": (26, 0, 0), "head": (30, 0, 14), "jaw": (-20, 0, 0), "arm_r": (120, 44, 0), "fore_r": (24, 0, 0), "arm_l": (112, -44, 0), "fore_l": (30, 0, 0)},
        20: {"base": (0.0, -0.20, 0.45), "hips": (52, 0, 0), "spine": (12, 0, 0), "head": (-10, 0, 20), "jaw": (-14, 0, 0), "arm_r": (110, 54, 0), "fore_r": (30, 0, 0), "arm_l": (96, -54, 0), "fore_l": (24, 0, 0)},
        30: {"base": (0.0, -0.32, 0.90), "hips": (92, 0, 4), "spine": (30, 0, 0), "head": (4, 0, 30), "jaw": (-10, 0, 0), "arm_r": (40, 84, 0), "fore_r": (10, 0, 0), "arm_l": (20, -80, 0), "fore_l": (34, 0, 0)}}, {
        "r": [(0, *r, 0), (14, 0.30, 0.30, -10, 20, 14, 0.16), (30, 0.30, 0.52, -14, 46, 20, 0.02)],
        "l": [(0, *l, 0), (18, -0.28, 0.20, 10, 14, 14, 0.12), (30, -0.32, 0.34, 16, 30, 24, 0.02)]})
    return arm


def guardian(mm):
    """All weight: a slow walk, a backhand, both fists on the ground and a run with the horns ahead."""
    mover, arm = build(mm, "guardian")
    stance = ((0.0, 0.0, 0.040), (0.014, 0.008), (-2, 0, 8, -5, 0, 2), (5, 0, -4, 8), {"r": (0.30, 0.08, -4, 8), "l": (-0.30, -0.10, 14, 12)})
    arms = {"arm_r": (6, -9, 4), "fore_r": (30, 0, 0), "hand_r": (4, 0, 0), "arm_l": (10, 9, -4), "fore_l": (34, 0, 0), "hand_l": (4, 0, 0)}
    stand(mover, "idle", 200, 2, stance, arms, 2.0, 0.4)
    rest = hold(stance, arms, 2.0, 0.4)

    def swing(t):
        found = {}
        for side, out in (("r", 1), ("l", -1)):
            now, late = -out * wave(t, 0.03), -out * wave(t, 0.11)
            found.update({"arm_" + side: (6 + 17 * now, -12 * out, 7 * out), "fore_" + side: (32 + 9 * late, 0, 0), "hand_" + side: (4, 0, 0)})
        return found
    travel(mover, 46, 2.4, {
        "ground": 0.58, "reach": 0.37, "width": 0.24, "toes": 0, "knee_out": 10, "swing_out": 0.03,
        "roll": [(0, 16), (0.18, 0), (0.6, 0), (0.82, -10), (1, -30)], "lift": [(0, 0), (0.32, 0.11), (0.64, 0.08), (1, 0)], "ankle": [(0.24, -36), (0.60, 2), (0.85, 16)],
        "lead": 0.02, "low": 0.07, "shift": 0.040, "surge": 0.012, "sink": 0.055, "bob": 0.026, "tuck": 1.0, "drop": 4.5, "turn": 8, "twist": 11, "lean": -7, "chin": 6, "nod": 2.2, "hang": 0.3}, swing)
    r, l = spots(stance)
    act(mover, "backhand", {
        0: rest,
        18: {"base": (-0.03, -0.05, 0.08), "hips": (0, 0, 20), "spine": (0, 0, 44), "head": (0, 0, -52), "arm_r": (78, 0, 78), "fore_r": (72, 0, 0), "hand_r": (0, 0, 0), "arm_l": (-18, 16, 0), "fore_l": (50, 0, 0)},
        35: {"base": (-0.04, -0.06, 0.09), "hips": (0, 0, 24), "spine": (2, 0, 52), "head": (0, 0, -60), "arm_r": (82, 0, 86), "fore_r": (80, 0, 0)},
        42: {"base": (0.04, 0.10, 0.11), "hips": (-5, 0, -22), "spine": (-12, -4, -30), "head": (8, 0, 40), "arm_r": (84, 6, -46), "fore_r": (8, 0, 0), "hand_r": (-14, 0, 0), "arm_l": (30, 24, 0), "fore_l": (44, 0, 0)},
        54: {"base": (0.04, 0.10, 0.11), "hips": (-5, 0, -24), "spine": (-12, -4, -44), "head": (8, 0, 52), "arm_r": (70, 10, -64), "fore_r": (22, 0, 0)},
        90: rest}, {
        "r": [(0, *r, 0), (35, *r, 0), (42, 0.32, 0.36, -10, 0, 8, 0.10), (62, 0.32, 0.36, -10, 0, 8, 0), (82, *r, 0.05)],
        "l": [(0, *l, 0), (36, *l, 0), (44, -0.30, -0.10, 14, -20, 12, 0), (62, -0.30, -0.10, 14, -14, 12, 0), (76, *l, 0)]})
    wide_r, wide_l = (0.34, 0.12, -8, 0, 14), (-0.34, 0.06, 10, 0, 14)
    act(mover, "slam", {
        0: rest,
        24: {"base": (0.0, -0.05, 0.05), "hips": (5, 0, 0), "spine": (17, 0, 0), "head": (2, 0, 0), "arm_r": (138, 14, -16), "fore_r": (40, 0, 0), "hand_r": (0, 0, 0), "arm_l": (138, -14, 16), "fore_l": (40, 0, 0), "hand_l": (0, 0, 0)},
        46: {"base": (0.0, -0.07, 0.03), "hips": (7, 0, 0), "spine": (22, 0, 0), "head": (0, 0, 0), "arm_r": (154, 14, -16), "fore_r": (46, 0, 0), "arm_l": (154, -14, 16), "fore_l": (46, 0, 0)},
        53: {"base": (0.0, 0.06, 0.38), "hips": (-26, 0, 0), "spine": (-46, 0, 0), "head": (44, 0, 0), "arm_r": (66, 0, 12), "fore_r": (8, 0, 0), "arm_l": (66, 0, -12), "fore_l": (8, 0, 0)},
        76: {"base": (0.0, 0.05, 0.37), "hips": (-25, 0, 0), "spine": (-43, 0, 0), "head": (36, 0, 0), "arm_r": (62, 0, 12), "fore_r": (12, 0, 0), "arm_l": (62, 0, -12), "fore_l": (12, 0, 0)},
        94: {"base": (0.0, 0.03, 0.16), "hips": (-10, 0, 0), "spine": (-20, 0, 0), "head": (16, 0, 0), "arm_r": (24, -6, 6), "fore_r": (34, 0, 0), "arm_l": (24, 6, -6), "fore_l": (34, 0, 0)},
        118: rest}, {
        "r": [(0, *r, 0), (6, *r, 0), (20, *wide_r, 0.05), (96, *wide_r, 0), (112, *r, 0.03)],
        "l": [(0, *l, 0), (14, *l, 0), (28, *wide_l, 0.05), (88, *wide_l, 0), (104, *l, 0.03)]})
    # paws the ground, then three long steps with the head down while the game moves the body
    low = {"hips": (-16, 0, 0), "spine": (-32, 0, 0), "head": (10, 0, 0), "arm_r": (-24, -26, 0), "fore_r": (64, 0, 0), "arm_l": (-24, 26, 0), "fore_l": (64, 0, 0)}

    def steps(x, out, first):
        """One foot in the run: on the ground it goes back, in the air it comes ahead."""
        track, at = [], first
        while at < 80:
            track += [(at, x, 0.42, 0, 4, out, 0.22), (at + 8, x, -0.46, 0, -44, out, 0)]
            at += 16
        return track
    act(mover, "charge", {
        0: rest,
        22: {"base": (0.0, -0.14, 0.14), **low, "head": (26, 0, 0)},
        52: {"base": (0.0, -0.20, 0.18), **low, "spine": (-36, 0, 0), "head": (20, 0, 0)},
        58: {"base": (0.0, 0.08, 0.13), **low, "spine": (-40, 0, 8), "head": (2, 0, 0)},
        66: {"base": (0.0, 0.08, 0.11), **low, "spine": (-40, 0, -8), "head": (2, 0, 0)},
        74: {"base": (0.0, 0.08, 0.13), **low, "spine": (-40, 0, 8), "head": (2, 0, 0)},
        82: {"base": (0.0, 0.02, 0.14), "hips": (-2, 0, 0), "spine": (6, 0, 0), "head": (22, 0, 0), "arm_r": (44, 24, 0), "fore_r": (40, 0, 0), "arm_l": (44, -24, 0), "fore_l": (40, 0, 0)},
        96: {"base": (0.0, 0.0, 0.10), "hips": (-6, 0, 0), "spine": (-18, 0, 0), "head": (6, 0, 0), "arm_r": (14, -8, 0), "fore_r": (30, 0, 0), "arm_l": (14, 8, 0), "fore_l": (30, 0, 0)},
        132: rest}, {
        "r": [(0, *r, 0), (8, *r, 0), (16, 0.30, 0.16, -4, -8, 8, 0.10), (24, 0.30, -0.20, -4, -20, 8, 0), (32, 0.30, 0.16, -4, -8, 8, 0.10), (40, 0.30, -0.20, -4, -20, 8, 0), (52, 0.30, -0.20, -4, -30, 8, 0),
              *steps(0.22, 6, 58)[:4], (84, 0.32, 0.34, -6, 6, 10, 0.12), (100, 0.32, 0.34, -6, 0, 10, 0), (122, *r, 0.05)],
        "l": [(0, *l, 0), (52, *l, 0), (57, -0.22, -0.46, 0, -44, 6, 0), *steps(-0.22, 6, 66)[:2], (80, -0.32, 0.10, 8, 0, 12, 0.12), (108, -0.32, 0.10, 8, 0, 12, 0), (130, *l, 0.05)]}, weight=0.6)
    act(mover, "hurt", {
        0: rest,
        4: {"base": (0.0, -0.08, 0.07), "hips": (6, 0, -8), "spine": (14, 4, -16), "head": (18, 0, 12), "arm_r": (30, 20, 0), "fore_r": (40, 0, 0), "arm_l": (34, -20, 0), "fore_l": (44, 0, 0)},
        10: {"base": (0.0, -0.07, 0.10), "hips": (0, 0, -4), "spine": (-4, 0, -8), "head": (0, 0, 6), "arm_r": (18, 4, 0), "arm_l": (22, -4, 0)},
        20: rest}, {
        "r": [(0, *r, 0), (20, *r, 0)], "l": [(0, *l, 0), (1, *l, 0), (8, -0.30, -0.28, 16, 0, 14, 0.04), (12, -0.30, -0.28, 16, 0, 14, 0), (20, *l, 0.03)]}, weight=0.5)
    fall(mover, rest, r, l)
    return arm


def fall(mover, rest, r, l):
    """The heavy ones lose the legs, kneel and fall ahead. The game leaves the body there and then sinks it."""
    act(mover, "death", {
        0: rest,
        8: {"base": (0.0, -0.08, 0.08), "hips": (8, 0, -6), "spine": (18, 6, -18), "head": (22, 0, 14), "arm_r": (36, 28, 0), "fore_r": (34, 0, 0), "arm_l": (52, -28, 0), "fore_l": (40, 0, 0)},
        20: {"base": (0.03, -0.04, 0.24), "hips": (-6, 0, 4), "spine": (-22, 0, 6), "head": (-14, 0, -4), "arm_r": (30, 0, 0), "fore_r": (36, 0, 0), "arm_l": (48, 0, -20), "fore_l": (80, 0, 0)},
        36: {"base": (0.0, 0.0, 0.50), "hips": (2, 0, 0), "spine": (-14, 0, 0), "head": (-24, 0, 0), "arm_r": (8, -8, 0), "fore_r": (16, 0, 0), "arm_l": (8, 8, 0), "fore_l": (16, 0, 0)},
        46: {"base": (0.0, 0.03, 0.51), "hips": (-8, 2, 0), "spine": (-20, 2, 0), "head": (-26, 0, 0), "arm_r": (14, -8, 0), "arm_l": (14, 8, 0)},
        60: {"base": (0.02, 0.52, 0.72), "hips": (-62, 4, -4), "spine": (-14, 4, 0), "head": (8, 0, 0), "arm_r": (92, -10, 0), "fore_r": (30, 0, 0), "arm_l": (74, 20, 0), "fore_l": (50, 0, 0)},
        68: {"base": (0.02, 0.66, 0.88), "hips": (-84, 0, -5), "spine": (2, 2, 2), "head": (12, 0, 20), "arm_r": (120, -24, 0), "fore_r": (30, 0, 0), "arm_l": (104, 34, 0), "fore_l": (50, 0, 0)},
        74: {"base": (0.02, 0.67, 0.86), "hips": (-82, 0, -5), "spine": (5, 2, 2), "head": (16, 0, 24)},
        84: {"base": (0.02, 0.68, 0.875), "hips": (-84, 0, -5), "spine": (2, 2, 2), "head": (10, 0, 26), "arm_r": (122, -24, 0), "fore_r": (28, 0, 0), "arm_l": (106, 34, 0), "fore_l": (48, 0, 0)}}, {
        "r": [(0, *r, 0), (20, *r, 0), (36, 0.28, -0.36, -6, -70, 8, 0.03), (48, 0.28, -0.36, -6, -76, 8, 0), (68, 0.28, -0.44, -10, -100, 6, 0)],
        "l": [(0, *l, 0), (6, *l, 0), (14, -0.30, -0.26, 14, 0, 12, 0.03), (22, -0.30, -0.26, 14, -10, 12, 0), (37, -0.28, -0.38, 10, -72, 8, 0.02), (48, -0.28, -0.38, 10, -76, 8, 0), (68, -0.28, -0.46, 14, -100, 8, 0)]}, weight=0.6)


def chainer(mm):
    """Fights with the chain: a wide lash, a throw that pulls the hero and, when hurt, a whirl. The chain itself is drawn by the game."""
    mover, arm = build(mm, "chainer")
    stance = ((0.0, 0.0, 0.035), (0.016, 0.008), (-1, 0, 10, -4, 0, 4), (3, 0, -8, 10), {"r": (0.28, 0.06, -4, 8), "l": (-0.28, -0.12, 14, 12)})
    arms = {"arm_r": (4, -7, 4), "fore_r": (24, 0, 0), "hand_r": (0, 0, 0), "arm_l": (12, 8, -4), "fore_l": (36, 0, 0), "hand_l": (0, 0, 0)}
    stand(mover, "idle", 200, 2, stance, arms, 2.2, 0.4)
    rest = hold(stance, arms, 2.2, 0.4)

    def swing(t):
        found = {}
        for side, out in (("r", 1), ("l", -1)):
            now, late = -out * wave(t, 0.03), -out * wave(t, 0.11)
            found.update({"arm_" + side: (4 + 15 * now, -10 * out, 6 * out), "fore_" + side: (26 + 8 * late, 0, 0), "hand_" + side: (2, 0, 0)})
        return found
    travel(mover, 48, 2.3, {
        "ground": 0.60, "reach": 0.36, "width": 0.20, "toes": 0, "knee_out": 8, "swing_out": 0.02,
        "roll": [(0, 16), (0.18, 0), (0.6, 0), (0.82, -10), (1, -30)], "lift": [(0, 0), (0.32, 0.08), (0.64, 0.06), (1, 0)], "ankle": [(0.24, -34), (0.60, 2), (0.85, 16)],
        "lead": 0.02, "low": 0.07, "shift": 0.034, "surge": 0.012, "sink": 0.045, "bob": 0.022, "tuck": 0.8, "drop": 4, "turn": 8, "twist": 10, "lean": -5, "chin": 4, "nod": 1.8, "hang": 0.4}, swing)
    r, l = spots(stance)
    ahead = (0.30, 0.34, -8, 0, 8)
    act(mover, "lash", {
        0: rest,
        20: {"base": (0.03, -0.06, 0.07), "hips": (0, 0, -20), "spine": (6, 0, -38), "head": (0, 0, 50), "arm_r": (88, 22, -64), "fore_r": (54, 0, 0), "hand_r": (-10, 0, 0), "arm_l": (46, 6, 14), "fore_l": (40, 0, 0)},
        41: {"base": (0.04, -0.08, 0.08), "hips": (0, 0, -24), "spine": (8, 0, -46), "head": (0, 0, 58), "arm_r": (96, 24, -74), "fore_r": (62, 0, 0), "hand_r": (-14, 0, 0)},
        48: {"base": (0.0, 0.10, 0.11), "hips": (-5, 0, 20), "spine": (-16, 4, 30), "head": (10, 0, -38), "arm_r": (82, 0, 42), "fore_r": (6, 0, 0), "hand_r": (0, 0, 0), "arm_l": (-30, 28, 0), "fore_l": (40, 0, 0)},
        60: {"base": (0.0, 0.10, 0.11), "hips": (-5, 0, 24), "spine": (-16, 4, 46), "head": (10, 0, -54), "arm_r": (68, 0, 70), "fore_r": (26, 0, 0)},
        104: rest}, {
        "r": [(0, *r, 0), (40, *r, 0), (48, *ahead, 0.09), (72, *ahead, 0), (94, *r, 0.05)],
        "l": [(0, *l, 0), (40, *l, 0), (50, -0.28, -0.12, 14, -20, 12, 0), (72, -0.28, -0.12, 14, -12, 12, 0), (88, *l, 0)]})
    act(mover, "hook", {
        0: rest,
        24: {"base": (0.0, -0.10, 0.08), "hips": (2, 0, -16), "spine": (12, 0, -28), "head": (-4, 0, 40), "arm_r": (132, 20, -26), "fore_r": (76, 0, 0), "hand_r": (-10, 0, 0), "arm_l": (84, -4, 6), "fore_l": (8, 0, 0)},
        47: {"base": (0.0, -0.13, 0.09), "hips": (3, 0, -20), "spine": (16, 0, -34), "head": (-6, 0, 48), "arm_r": (146, 22, -30), "fore_r": (84, 0, 0), "arm_l": (88, -4, 8), "fore_l": (6, 0, 0)},
        54: {"base": (0.0, 0.12, 0.13), "hips": (-8, 0, 16), "spine": (-22, 0, 22), "head": (14, 0, -30), "arm_r": (90, 0, 8), "fore_r": (2, 0, 0), "hand_r": (0, 0, 0), "arm_l": (-20, 24, 0), "fore_l": (50, 0, 0)},
        62: {"base": (0.0, 0.12, 0.13), "hips": (-8, 0, 16), "spine": (-20, 0, 24), "head": (14, 0, -32), "arm_r": (88, 0, 8), "fore_r": (4, 0, 0)},
        74: {"base": (0.0, -0.12, 0.16), "hips": (4, 0, -14), "spine": (14, 0, -30), "head": (2, 0, 38), "arm_r": (26, -8, -10), "fore_r": (92, 0, 0), "arm_l": (52, 0, 4), "fore_l": (60, 0, 0)},
        88: {"base": (0.0, -0.08, 0.10), "hips": (2, 0, -10), "spine": (8, 0, -20), "head": (2, 0, 26), "arm_r": (18, -8, -6), "fore_r": (76, 0, 0), "arm_l": (36, 4, 0), "fore_l": (50, 0, 0)},
        116: rest}, {
        "r": [(0, *r, 0), (46, *r, 0), (54, *ahead, 0.08), (66, *ahead, 0), (76, 0.29, 0.20, -8, 0, 8, 0.02), (90, 0.29, 0.20, -8, 0, 8, 0), (108, *r, 0.04)],
        "l": [(0, *l, 0), (8, *l, 0), (22, -0.30, -0.26, 18, 0, 14, 0.05), (90, -0.30, -0.26, 18, 0, 14, 0), (110, *l, 0.05)]})
    act(mover, "whirl", {
        0: rest,
        30: {"base": (0.0, -0.02, 0.12), "hips": (0, 0, -14), "spine": (0, 0, -34), "head": (4, 0, 44), "arm_r": (84, 12, -70), "fore_r": (40, 0, 0), "arm_l": (70, 0, 44), "fore_l": (50, 0, 0)},
        57: {"base": (0.0, -0.02, 0.14), "hips": (0, 0, -16), "spine": (0, 0, -40), "head": (4, 0, 50), "arm_r": (88, 14, -78), "fore_r": (46, 0, 0), "arm_l": (74, 0, 50), "fore_l": (54, 0, 0)},
        62: {"base": (-0.03, 0.0, 0.10), "hips": (-3, -4, 4), "spine": (-8, -6, 4), "head": (6, 4, 10), "arm_r": (88, 0, -56), "fore_r": (4, 0, 0), "arm_l": (84, 0, 56), "fore_l": (6, 0, 0)},
        80: {"base": (-0.03, 0.0, 0.09), "hips": (-3, -4, 4), "spine": (-8, -6, 8), "head": (6, 4, 6), "arm_r": (90, 0, -54), "fore_r": (4, 0, 0), "arm_l": (86, 0, 58), "fore_l": (6, 0, 0)},
        92: {"base": (0.0, 0.02, 0.20), "hips": (-8, 0, 10), "spine": (-26, 0, 20), "head": (12, 0, -22), "arm_r": (50, 0, 20), "fore_r": (30, 0, 0), "arm_l": (20, 14, 0), "fore_l": (40, 0, 0)},
        116: {"base": (0.0, 0.02, 0.18), "hips": (-8, 0, 6), "spine": (-24, 0, 10), "head": (6, 0, -10), "arm_r": (28, -4, 6), "fore_r": (34, 0, 0), "arm_l": (22, 8, 0), "fore_l": (40, 0, 0)},
        150: rest}, {
        "l": [(0, *l, 0), (57, *l, 0), (63, -0.08, -0.04, 6, -16, 8, 0.02), (80, -0.08, -0.04, 6, -16, 8, 0), (88, -0.30, -0.18, 14, 0, 12, 0.04), (130, -0.30, -0.18, 14, 0, 12, 0), (146, *l, 0.04)],
        "r": [(0, *r, 0), (56, *r, 0), (62, 0.30, -0.22, -10, -30, 12, 0.10), (80, 0.30, -0.22, -10, -30, 12, 0), (88, 0.30, 0.20, -6, 0, 12, 0.08), (124, 0.30, 0.20, -6, 0, 12, 0), (140, *r, 0.04)]},
        turn=[(0, 0), (30, -24), (57, -34), (62, 120), (70, 500), (80, 960), (88, 1068), (93, 1084), (100, 1080), (150, 1080)], weight=0.6)
    act(mover, "hurt", {
        0: rest,
        4: {"base": (0.0, -0.08, 0.07), "hips": (6, 0, -8), "spine": (14, 4, -16), "head": (18, 0, 12), "arm_r": (30, 20, 0), "fore_r": (40, 0, 0), "arm_l": (34, -20, 0), "fore_l": (44, 0, 0)},
        20: rest}, {
        "r": [(0, *r, 0), (20, *r, 0)], "l": [(0, *l, 0), (1, *l, 0), (8, -0.28, -0.28, 16, 0, 14, 0.04), (12, -0.28, -0.28, 16, 0, 14, 0), (20, *l, 0.03)]}, weight=0.5)
    fall(mover, rest, r, l)
    return arm


ALL = {"devourer": devourer, "guardian": guardian, "chainer": chainer}
