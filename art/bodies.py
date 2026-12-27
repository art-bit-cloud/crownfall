"""The man and the woman under the armour, and the sets fitted to each of them. Everything stands on the skeleton of the hero.
Usage: blender --background --factory-startup --python art/bodies.py -- [body_male body_female set_steel_female set_lava_female]"""
import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generated_model as gm
import make_models as mm
from generated_model import smooth

# joints read from each generated body, right side, in metres. "arm": how far from the middle the shoulder of this body stays;
# the bone of the hero is wider than a bare shoulder, and the hand has to reach the same place.
BODIES = {
    "body_male": {
        "source": ("base_male_v1", 90, 1.88, 10 ** 7, 2048, 1.0), "arm": 0.198, "elbow": 0.266, "skin": True, "throat": -0.035,
        "joints": {"shoulder": (0.192, -0.035, 1.52), "elbow": (0.495, -0.035, 1.51), "wrist": (0.705, 0.045, 1.518), "hand": (0.79, 0.075, 1.505),
                   "neck": (0.14, 0.005, 1.60), "spine": (0, 0.0, 1.15), "hip": (0.13, -0.01, 1.00), "knee": (0.165, -0.02, 0.55), "ankle": (0.232, -0.08, 0.135),
                   "reach": (0, 0, 0.8), "gap": ((1.36, 0.27, 0.02), (1.42, 0.24, 0.035), (1.47, 0.20, 0.045), (1.54, 0.185, 0.055), (1.62, 0.18, 0.06))},
        "knuckle": 0.815, "fingers": (45, 45, 25),
    },
    "body_female": {
        "source": ("base_female_v1", 90, 1.88, 10 ** 7, 2048, 1.0), "arm": 0.172, "elbow": 0.252, "skin": True, "throat": -0.07,
        "joints": {"shoulder": (0.174, -0.04, 1.52), "elbow": (0.50, -0.052, 1.51), "wrist": (0.73, -0.042, 1.518), "hand": (0.82, -0.03, 1.515),
                   "neck": (0.14, 0.03, 1.60), "spine": (0, 0.02, 1.15), "hip": (0.125, -0.015, 1.00), "knee": (0.16, -0.035, 0.55), "ankle": (0.215, -0.085, 0.135),
                   "reach": (0, 0, 0.8), "gap": ((1.38, 0.25, 0.02), (1.44, 0.215, 0.035), (1.48, 0.178, 0.04), (1.54, 0.165, 0.05), (1.62, 0.16, 0.05))},
        "knuckle": 0.835, "fingers": (70, 80, 45),
    },
    "set_steel_female": {
        "source": ("armor_steel_gold_female_v1", 90, 1.93, 70000, 2048, 1.35), "arm": 0.195, "elbow": 0.268,
        "joints": {"shoulder": (0.205, -0.02, 1.53), "elbow": (0.475, 0.005, 1.478), "wrist": (0.715, 0.045, 1.465), "hand": (0.80, 0.055, 1.455),
                   "neck": (0.13, 0.005, 1.645), "spine": (0, 0.02, 1.17), "hip": (0.13, 0.0, 1.00), "knee": (0.245, 0.01, 0.55), "ankle": (0.335, -0.06, 0.15),
                   "reach": (0, 0, 0.8), "gap": ((1.36, 0.27, 0.02), (1.42, 0.235, 0.03), (1.48, 0.20, 0.04), (1.56, 0.19, 0.05), (1.70, 0.19, 0.05))},
        "tabard": {"half": 0.095, "front": 0.105, "back": -0.10, "top": 1.06, "low": 0.60},
        "pad": lambda x, y, z: mm.ramp(1.50, 1.545, z) * mm.ramp(0.100, 0.130, x) * (1 - mm.ramp(0.35, 0.40, x)),
        "pad_turn": 20, "knuckle": 0.815, "fingers": (65, 75, 40),
    },
}


def turned(points, axis, angles):
    """Every point around its own angle (radians), all on one axis through the origin."""
    axis = np.array(axis)
    c, s = np.cos(angles)[:, None], np.sin(angles)[:, None]
    return points * c + np.cross(axis, points) * s + np.outer(points @ axis, axis) * (1 - c)


def grip(p, data):
    """Closes the hands while the arms still point to the sides and the palms look down. Each finger bends at its three joints."""
    p = p.copy()
    x = np.abs(p[:, 0])
    sign = np.where(p[:, 0] > 0, 1.0, -1.0)
    starts = [data["knuckle"], data["knuckle"] + 0.042, data["knuckle"] + 0.068]
    source = np.stack([x, p[:, 1], p[:, 2]], 1)
    q = source.copy()
    # from the tip to the knuckle, so that every joint takes the ones after it along
    for start, degrees in reversed(list(zip(starts, data["fingers"]))):
        near = (abs(x - start) < 0.012) & (p[:, 2] > 1.2)
        ys = source[near, 1]
        # the height of each finger at the joint, by its place across the hand
        order = np.linspace(ys.min(), ys.max(), 9)
        heights = [np.median(source[near, 2][abs(ys - y) < 0.012]) if (abs(ys - y) < 0.012).any() else np.median(source[near, 2]) for y in order]
        z = np.interp(source[:, 1], order, heights)
        share = smooth(start - 0.007, start + 0.007, x) * (p[:, 2] > 1.2)
        angle = np.radians(degrees) * share
        dx, dz = q[:, 0] - start, q[:, 2] - z
        q[:, 0] = np.where(share > 0, start + dx * np.cos(angle) + dz * np.sin(angle), q[:, 0])
        q[:, 2] = np.where(share > 0, z - dx * np.sin(angle) + dz * np.cos(angle), q[:, 2])
    q[:, 0] *= sign
    return q


def jaw(p):
    """The height of the edge of the jaw in the generated pose: low at the chin, high at the ears."""
    return np.interp(p[:, 1], (0.045, 0.085), (1.655, 1.612))


def stiff_head(p, w):
    """From the jaw up everything follows the head alone, or the chin would stay behind. The neck bends below it."""
    head = smooth(jaw(p) - 0.055, jaw(p) - 0.003, p[:, 2]) * (1 - smooth(0.11, 0.14, abs(p[:, 0])) * (p[:, 2] < 1.66))
    others = sum(w[name] for name in w if name != "head")
    for name in w:
        if name != "head":
            w[name] = w[name] * (1 - head) / np.maximum(others, 1e-6)
    w["head"] = 1 - sum(w[name] for name in w if name != "head")


def fit(ob, data, onto):
    """Like generated_model.fit_set, but a joint bends by a share of the angle and not by mixing two places, so a bare shoulder keeps its volume."""
    p = grip(gm.coords(ob), data)
    w = {k: np.asarray(v, float) * np.ones(len(p)) for k, v in gm.weigh(p, data["joints"], data.get("tabard")).items()}
    j = {k: np.array(v, float) for k, v in data["joints"].items() if k != "gap"}
    # the arms point to the sides, so nothing this low is an arm: the corners of a wide skirt belong to the hips
    low = p[:, 2] < 1.28
    for name in w:
        if name[:-2] in ("arm", "fore", "hand"):
            w["hips"] = w["hips"] + w[name] * low
            w[name] = w[name] * ~low
    o = {k: np.array(v, float) for k, v in onto.items()}
    if data.get("skin"):
        stiff_head(p, w)
    pad = data["pad"](np.abs(p[:, 0]), p[:, 1], p[:, 2]) if "pad" in data else np.zeros(len(p))
    out = p.copy()

    def bend(points, share, pivot, target, old, new, stretch=True):
        """Turns old into new around the pivot and takes the pivot to the target."""
        q = Vector(old).rotation_difference(Vector(new))
        axis, angle = q.to_axis_angle()
        local = points - pivot
        if stretch:
            way = np.array(old) / np.linalg.norm(old)
            local = local + np.outer((local @ way) * share, way) * (np.linalg.norm(new) / np.linalg.norm(old) - 1)
        return turned(local, axis, angle * share) + pivot + np.outer(share, target - pivot), np.array(q.to_matrix())

    # the trunk goes first, in three heights, and only slides
    zero = np.array((0, 1, 1))
    trunk = sum(np.outer(w[b], (o[b] - j[k]) * zero) for b, k in (("spine", "spine"), ("head", "neck")))
    trunk = trunk + np.outer(w["hips"] + w.get("tabard", 0), (o["hips"] - j["hip"]) * zero)
    limbs = np.zeros(len(p))
    moved = np.zeros_like(p)
    for s, sign in (("r", 1.0), ("l", -1.0)):
        m = {k: v * (sign, 1, 1) for k, v in j.items()}
        for chain, names in ((("arm_", "fore_", "hand_"), ("shoulder", "elbow", "wrist", "hand")), (("leg_", "shin_", "foot_"), ("hip", "knee", "ankle"))):
            a, b, c = (w[n + s] for n in chain)
            total = a + b + c
            arm = chain[0] == "arm_"
            start = o[chain[0] + s].copy()
            if arm:
                start[0] = sign * data["arm"]
                mine = pad * (p[:, 0] * sign > 0)
            else:
                mine = np.zeros(len(p))
            old = [m[names[1]] - m[names[0]], m[names[2]] - m[names[1]]]
            middle = o[chain[1] + s].copy()
            if arm and "elbow" in data:
                middle[0] = sign * data["elbow"]
            new = [middle - start, o[("wrist_" if arm else "foot_") + s] - middle]
            # from the end of the limb to its start, each one in the space of the one before
            first = Vector(old[0]).rotation_difference(Vector(new[0]))
            local_low = np.array(first.inverted() @ Vector(new[1]))
            q = p
            if arm:
                low = Vector(old[1]).rotation_difference(Vector(local_low))
                tip = np.array((low.inverted() @ (first.inverted() @ Vector(o["hand_" + s] - o["wrist_" + s]))))
                q, _ = bend(q, c / np.maximum(total, 1e-6), m["wrist"], m["wrist"], m["hand"] - m["wrist"], tip, False)
            share = (b + c) / np.maximum(total, 1e-6)
            grow = np.linalg.norm(new[0]) / np.linalg.norm(old[0])
            q, _ = bend(q, share, m[names[1]], m[names[1]], old[1], local_low * 1.0, True)
            # a stiff plate turns less than the arm
            full = np.where(total > 1e-6, 1.0, 0.0)
            q0 = q - m[names[0]]
            way = old[0] / np.linalg.norm(old[0])
            along = np.clip(q0 @ way, None, np.linalg.norm(old[0]))
            q0 = q0 + np.outer(along * (grow - 1) * (1 - mine), way)
            axis, angle = first.to_axis_angle()
            angles = angle * np.clip(total, 0, 1) * (1 - mine) + math.radians(data.get("pad_turn", 0)) * mine
            here = np.clip(np.maximum(total, mine), 0, 1)
            put = turned(q0, axis, angles) + m[names[0]] + np.outer(here, start - m[names[0]])
            inside = here > 1e-4
            # what the trunk keeps of a point slides with the trunk
            rest = trunk * (1 - here)[:, None] / np.maximum(1 - total, 1e-6)[:, None] * np.clip(1 - total, 0, 1)[:, None]
            moved[inside] = (put + rest)[inside]
            limbs = np.maximum(limbs, inside * 1.0)
            if not arm:
                # the sole stays on the ground, turned out a little like the one of the hero
                f = c > 0.9
                w["low_" + s] = np.array([moved[f, 2].min()])
    out = np.where((limbs > 0)[:, None], moved, p + trunk)
    for s, sign in (("r", 1.0), ("l", -1.0)):
        out[:, 2] -= w.pop("low_" + s)[0] * w["foot_" + s]
    # the plate hangs mostly from the trunk
    for s, sign in (("r", 1.0), ("l", -1.0)):
        mine = pad * (p[:, 0] * sign > 0)
        for name in list(w):
            w[name] = w[name] * (1 - mine)
        w["arm_" + s] = w["arm_" + s] + mine * 0.35
        w["spine"] = w["spine"] + mine * 0.65
    write(ob, out, w)


def write(ob, points, weights):
    ob.data.vertices.foreach_set("co", points.ravel())
    ob.data.update()
    for name, weight in weights.items():
        group = ob.vertex_groups.new(name=name)
        for i in np.nonzero(weight > 0.01)[0]:
            group.add([int(i)], float(weight[i]), "REPLACE")


def dry(ob):
    """The generated skin shines like wet plastic: less gloss, and no metal in it."""
    image = next(n.image for n in ob.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and "ORM" in n.image.name)
    paint = gm.read(image)
    paint[:, :, 1] = np.clip(0.58 + 0.42 * paint[:, :, 1], 0, 1)
    paint[:, :, 2] = 0
    image.pixels.foreach_set(paint.astype(np.float32).ravel())
    image.update()
    image.pack()


def joints_of_hero():
    with open(mm.HERO_BONES, encoding="utf8") as file:
        return {bone: Vector(at) for bone, at in json.load(file).items()}


def made(name):
    """The body on the joints of the hero, still in one mesh."""
    data = BODIES[name]
    ob = gm.load(*data["source"])
    fit(ob, data, joints_of_hero())
    if data.get("skin"):
        dry(ob)
    ob.name = ob.data.name = name
    return ob


# --- a set made for the man, reshaped for the woman ---

LIMBS = {"arm": ("arm_", "fore_"), "fore": ("fore_", "wrist_"), "leg": ("leg_", "shin_"), "shin": ("shin_", "foot_")}


def weights_of(ob):
    names = {g.index: g.name for g in ob.vertex_groups}
    w = {name: np.zeros(len(ob.data.vertices)) for name in names.values()}
    for v in ob.data.vertices:
        for g in v.groups:
            w[names[g.group]][v.index] = g.weight
    return w


def profile(ob, onto):
    """How thick the body is: half width, front and back of the trunk by height, and the radius along each limb."""
    p, w = gm.coords(ob), weights_of(ob)
    result = {}
    # the legs close the trunk below, so the skirt of a set also finds a measure there
    trunk = w["spine"] + w["hips"] + w["leg_r"] + w["leg_l"] > 0.85
    rows = []
    for z in np.arange(0.86, 1.56, 0.035):
        q = p[trunk & (abs(p[:, 2] - z) < 0.025)]
        middle = onto["hips"].y
        rows.append((z, np.percentile(abs(q[:, 0]), 98), np.percentile(q[:, 1], 98) - middle, middle - np.percentile(q[:, 1], 2)))
    result["trunk"] = np.array(rows)
    for limb, (a, b) in LIMBS.items():
        start, end = np.array(onto[a + "r"]), np.array(onto[b + "r"])
        way = (end - start) / np.linalg.norm(end - start)
        q = p[w[limb + "_r"] > 0.7] - start
        t = q @ way / np.linalg.norm(end - start)
        far = np.linalg.norm(q - np.outer(q @ way, way), axis=1)
        result[limb] = np.array([(c, np.median(far[abs(t - c) < 0.09])) for c in np.linspace(0.15, 0.9, 6)])
    return result


def bell(x, middle, width):
    return np.exp(-((x - middle) / width) ** 2)


# how much narrower the woman is by height, a little more than the bare bodies say, so that it is still seen under the plates
WAIST = np.array([(0.80, 1.00), (1.00, 0.97), (1.08, 0.92), (1.22, 0.74), (1.32, 0.80), (1.42, 0.84), (1.60, 0.84)])


# heavy sets that still look like a man after that: how much thinner the limbs, the shoulder plates and the waist get on top of it
SLIMMER = {"set_lava_female": {"limb": 0.86, "pad": 0.84, "waist": 0.88}}


def reshape(ob, p0, pad, man, woman, onto, back=False, slimmer={}):
    """Every part of the set changes as much as the body below it does. pad: share of the stiff shoulder plate, which changes only its size.
    back: from the woman to the man."""
    p, w = gm.coords(ob), weights_of(ob)
    way = -1.0 if back else 1.0
    z, middle = p[:, 2], onto["hips"].y
    out, done = np.zeros_like(p), np.zeros(len(p))
    q = p.copy()
    q[:, 0] *= np.interp(z, WAIST[:, 0], WAIST[:, 1]) ** way
    waist = 1 - (1 - slimmer.get("waist", 1.0)) * bell(z, 1.22, 0.13)
    q[:, 0] *= waist
    y = q[:, 1] - middle
    deep = [np.interp(z, man["trunk"][:, 0], np.clip(woman["trunk"][:, i] / man["trunk"][:, i], 0.80, 1.05)) ** way for i in (2, 3)]
    blend = smooth(-0.05, 0.05, y)
    q[:, 1] = middle + y * (deep[0] * blend + deep[1] * (1 - blend))
    # chest of the woman: the plate comes forward over both sides, with the middle a little behind
    chest = 0.040 * (bell(p[:, 0], 0.078, 0.062) + bell(p[:, 0], -0.078, 0.062)) * bell(z, 1.385, 0.075) * smooth(0.0, 0.06, y)
    q[:, 1] += way * chest
    free = 1 - pad
    for name in w:
        limb = name[:-2]
        if limb in LIMBS or limb == "hand":
            continue
        if name == "head":
            neck = np.array(onto["head"])
            m = neck + (p - neck) * (0.93 ** way)
        else:
            m = p if limb == "foot" else q
        out += m * (w[name] * free)[:, None]
        done += w[name] * free
    inward = (BODIES["body_female"]["arm"] - 0.24) * 0.8 * way
    for s, sign in (("r", 1.0), ("l", -1.0)):
        shoulder = np.array(onto["arm_" + s])
        for limb, (a, b) in LIMBS.items():
            start, end = np.array(onto[a + s]), np.array(onto[b + s])
            size = np.linalg.norm(end - start)
            along = (end - start) / size
            local = p - start
            t = local @ along / size
            k = np.interp(t, man[limb][:, 0], np.clip(woman[limb][:, 1] / man[limb][:, 1], 0.80, 0.97)) ** way
            k = k * (1 - (1 - slimmer.get("limb", 1.0)) * (1 - smooth(0.75, 1.0, t) * (limb in ("fore", "shin"))) * (1 - smooth(0.25, 0.0, t) * (limb == "leg")))
            center = start + np.outer(local @ along, along)
            m = center + (p - center) * k[:, None]
            if limb == "arm":
                m[:, 0] += sign * inward * (1 - 0.6 * np.clip(t, 0, 1))
            elif limb == "fore":
                m[:, 0] += sign * inward * 0.4 * (1 - np.clip(t, 0, 1))
            share = w[limb + "_" + s] * free
            out += m * share[:, None]
            done += share
        out += p * (w["hand_" + s] * free)[:, None]
        done += w["hand_" + s] * free
        mine = pad * (p0[:, 0] * sign > 0)
        out += (shoulder + (p - shoulder) * 0.78 ** way * slimmer.get("pad", 1.0) + np.array((sign * inward, 0, -0.01 * way))) * mine[:, None]
        done += mine
    out /= np.maximum(done, 1e-6)[:, None]
    ob.data.vertices.foreach_set("co", out.ravel())
    ob.data.update()


# sets of the other body, worn after the change
RESHAPED = {"set_lava_female": "lava", "set_eagle_female": "eagle", "set_steel_male": "set_steel_female"}


# the sets of the man as they are, cut so that the helm can come off
SAME = {"set_lava_male": "lava", "set_eagle_male": "eagle"}


def reshaped(name):
    onto = joints_of_hero()
    shapes = {}
    for body in ("body_male", "body_female"):
        ob = made(body)
        shapes[body] = profile(ob, onto)
        bpy.data.objects.remove(ob)
    source, kept = RESHAPED[name], {}
    data = mm.SETS.get(source) or BODIES[source]
    plate, hold = data["pad"], data.get("fit")
    if name == "set_lava_female":
        # the claws close more than the ones of the man
        data["fit"] = {**(hold or {}), "fingers": (88, 82)}

    def pad(x, y, z):
        kept["share"] = np.clip(plate(x, y, z), 0, 1)
        kept["side"] = x
        return kept["share"]
    data["pad"] = pad
    ob = mm.suited(mm.forge(), source, onto) if source in mm.SETS else made(source)
    data["pad"] = plate
    if hold is not None:
        data["fit"] = hold
    reshape(ob, gm.coords(ob), kept["share"], shapes["body_male"], shapes["body_female"], onto, back=name.endswith("_male"), slimmer=SLIMMER.get(name, {}))
    ob.name = ob.data.name = name
    return ob


def bare_head(pieces, throat):
    """The head without a helm comes with a neck of its own, which gets thinner on its way into the collar of any set."""
    helm = next(o for o in pieces if o.name == "Helm")
    p = gm.coords(helm)
    head = weights_of(helm)["head"]
    middle = np.array((0, throat, 0))
    off = (p - middle) * (1, 1, 0)
    far = np.linalg.norm(off, axis=1)
    most = np.interp(p[:, 2], (1.50, 1.57, 1.625), (0.045, 0.056, 0.085))
    p = middle * (1, 1, 0) + off * (1 - (1 - head) * (1 - np.minimum(1, most / np.maximum(far, 1e-6))))[:, None] + p * (0, 0, 1)
    # the shoulders of the neck slope down under the collar
    wide = np.abs(p[:, 0])
    slope = np.maximum(np.minimum(1, (1 - head) * 3), smooth(1.68, 1.655, p[:, 2])) * np.maximum(wide - 0.066, 0)
    p[:, 2] -= slope * 1.6
    p[:, 0] -= np.sign(p[:, 0]) * slope * 0.75
    helm.data.vertices.foreach_set("co", p.ravel())
    helm.data.update()


def clean_collar(pieces, open_neck=True, strip=False):
    """The rags of the helm that the chest keeps at the cut would stay under the chin of the bare head. The helm has the same faces."""
    chest = next(o for o in pieces if o.name == "Chest")
    head = chest.vertex_groups["head"].index
    mesh = bmesh.new()
    mesh.from_mesh(chest.data)
    layer = mesh.verts.layers.deform.active
    inner = [f for f in mesh.faces if open_neck and all(v.co.z > 1.56 and math.hypot(v.co.x, v.co.y + 0.055) < 0.10 for v in f.verts)]
    bmesh.ops.delete(mesh, geom=inner, context="FACES")
    if strip:
        # the strap of the helm that stands in front of the throat
        rag = [f for f in mesh.faces if f.calc_center_median().z > 1.585 and all(abs(v.co.x) < 0.055 and v.co.y > -0.055 for v in f.verts)]
        bmesh.ops.delete(mesh, geom=rag, context="FACES")
    away = [f for f in mesh.faces if max(v[layer].get(head, 0) for v in f.verts) > 0.30 and max(abs(v.co.x) for v in f.verts) < 0.16]
    bmesh.ops.delete(mesh, geom=away, context="FACES")
    # what is left without a neighbour floats
    seen, loose = set(), []
    for face in mesh.faces:
        if face in seen:
            continue
        island, todo = [], [face]
        seen.add(face)
        while todo:
            f = todo.pop()
            island.append(f)
            for v in f.verts:
                for g in v.link_faces:
                    if g not in seen:
                        seen.add(g)
                        todo.append(g)
        if len(island) < 600 and min(v.co.z for f in island for v in f.verts) > 1.52 and max(abs(v.co.x) for f in island for v in f.verts) < 0.16:
            loose += island
    bmesh.ops.delete(mesh, geom=loose, context="FACES")
    mesh.to_mesh(chest.data)
    mesh.free()


def build(name):
    mm.reset()
    if name in SAME:
        ob = mm.suited(mm.forge(), SAME[name], joints_of_hero())
    else:
        ob = reshaped(name) if name in RESHAPED else made(name)
    p = gm.coords(ob)
    if "lava" in name:
        # the points of the horns are part of the helm, and stay in the air without it
        own = [int(i) for i in np.nonzero((p[:, 2] > 1.88) & (abs(p[:, 0]) < 0.30))[0]]
        for group in ob.vertex_groups:
            group.remove(own)
        ob.vertex_groups["head"].add(own, 1.0, "REPLACE")
    skin = BODIES.get(name, {}).get("skin")
    pieces = gm.cut_pieces(ob, more={"Helm": ((p[:, 2] > 1.50) & (abs(p[:, 0]) < 0.085)) * 1.0} if skin else {})
    if skin:
        bare_head(pieces, BODIES[name]["throat"])
        # the rest of the body is always under an armour
        for piece in [o for o in pieces if o.name != "Helm"]:
            pieces.remove(piece)
            bpy.data.objects.remove(piece)
    else:
        clean_collar(pieces, "eagle" in name, name in ("set_steel_male", "set_lava_male"))
    mm.rig(*pieces, joints=joints_of_hero(), cape={}, extra=mm.hero_skirt()[1])
    mm.export(name, True)


if __name__ == "__main__":
    for item in sys.argv[sys.argv.index("--") + 1:]:
        build(item)
    print("BODIES DONE")
