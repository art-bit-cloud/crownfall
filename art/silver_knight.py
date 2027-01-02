"""The silver knight: a set of the warrior, over the skeleton and the clips he already has (art/bodies.py makes the other sets).
The body of Meshy came in one skin. Each part is found here by its paint and its place, and what was glued is cut: the coat hangs from the
chains of the skirt, the cloth in front from the tabard, and the plume from a chain of its own (hair_0...), which the game adds to the hero.
Usage: blender -b --factory-startup --python art/silver_knight.py            Result: assets/models/set_silver_male.glb
       ... -- less     only makes the light copy again (art/meshy/silver_knight_low.blend, out of Git), 40 seconds
       ... -- look <folder>     also pictures of the parts, each with its color"""
import heapq
import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import generated_model as gm
import make_models as mm

SOURCE = os.path.join(HERE, "meshy", "silver_knight_v1.glb")
LOW = os.path.join(HERE, "meshy", "silver_knight_low.blend")
NAME = "set_silver_male"
FACES = 70000
HEIGHT = 1.95
# right side, in the body as it came, facing +Y
JOINTS = {"shoulder": (0.205, -0.008, 1.495), "elbow": (0.272, 0.0, 1.235), "wrist": (0.335, 0.062, 1.005), "hand": (0.340, 0.082, 0.925), "reach": (0, 0, 0.78),
          "neck": (0.10, 0.040, 1.59), "spine": (0, 0.03, 1.14), "hip": (0.118, 0.022, 1.02), "knee": (0.143, 0.030, 0.585), "ankle": (0.175, -0.012, 0.155),
          "gap": ((0.78, 0.275, 0.01), (0.90, 0.270, 0.01), (1.00, 0.245, 0.012), (1.10, 0.215, 0.012), (1.20, 0.170, 0.015), (1.30, 0.152, 0.02), (1.40, 0.165, 0.03), (1.50, 0.17, 0.04), (1.70, 0.17, 0.05))}
# the plume as it came, blown to his left. It turns around the top of the helm until it falls behind him,
# a little to his right: the sword rests over the left shoulder
BLOWN = ((0.0, 0.05, 1.845), (-0.02, 0.03, 1.925), (-0.105, -0.01, 1.845), (-0.130, -0.035, 1.70), (-0.185, -0.065, 1.61), (-0.285, -0.075, 1.49))
PLUME_TURN = 86.0
PLUME_ROOT = (0.0, 0.045)
BONES_OF_PLUME = ((1.15, "hair_0"), (2.0, "hair_1"), (3.0, "hair_2"), (4.0, "hair_3"))
PARTS = ["trunk", "helm", "plume", "pad_r", "pad_l", "arm_r", "arm_l", "coat", "tabard"]
COLORS = {"trunk": (.6, .6, .6), "helm": (.2, .8, .9), "plume": (1, 0, 0), "pad_r": (.1, .2, 1), "pad_l": (.1, .7, .2), "arm_r": (1, .5, 0), "arm_l": (.8, 0, .8), "coat": (.45, .25, .05), "tabard": (1, 1, 0)}


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def lighter():
    """Two million triangles become seventy thousand, once."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=SOURCE)
    ob = next(o for o in bpy.data.objects if o.type == "MESH")
    for image, name in (("Image_0", "Color_silver"), ("Image_1", "ORM_silver"), ("Image_2", "NormalGL_silver")):
        bpy.data.images[image].name = name
    mesh = bmesh.new()
    mesh.from_mesh(ob.data)
    bmesh.ops.remove_doubles(mesh, verts=mesh.verts, dist=1e-6)
    mesh.to_mesh(ob.data)
    mesh.free()
    if ob.data.has_custom_normals:
        ob.data.attributes.remove(ob.data.attributes["custom_normal"])
    ob.data.shade_smooth()
    less = ob.modifiers.new("Less", "DECIMATE")
    less.ratio = FACES / len(ob.data.polygons)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier="Less")
    ob.data.transform(Matrix.Rotation(math.pi, 4, "Z") @ ob.matrix_world)
    ob.matrix_world = Matrix()
    p = gm.coords(ob)
    k = HEIGHT / (p[:, 2].max() - p[:, 2].min())
    ob.data.transform(Matrix.Scale(k, 4) @ Matrix.Translation((0, 0, -p[:, 2].min())))
    bpy.ops.wm.save_as_mainfile(filepath=LOW)


def image_of(ob, name):
    return next(n.image for n in ob.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and name in n.image.name)


def write(image, p):
    image.pixels.foreach_set(p.astype(np.float32).ravel())
    image.update()
    image.pack()


def paint_of(ob):
    p = gm.read(image_of(ob, "Color"))
    size = p.shape[0]
    uv, of = np.empty(len(ob.data.loops) * 2, np.float32), np.empty(len(ob.data.loops), np.int32)
    ob.data.uv_layers.active.data.foreach_get("uv", uv)
    ob.data.loops.foreach_get("vertex_index", of)
    uv = (uv.reshape(-1, 2) * size).astype(int) % size
    out = np.zeros((len(ob.data.vertices), 3))
    np.add.at(out, of, p[uv[:, 1], uv[:, 0], :3])
    return out / np.maximum(np.bincount(of, minlength=len(out)), 1)[:, None]


def along(p, line):
    """Distance of each point to the line, and how far along it: 2.5 is the middle of the third stretch."""
    best, at = np.full(len(p), 9.0), np.zeros(len(p))
    for i in range(len(line) - 1):
        a, b = np.array(line[i]), np.array(line[i + 1])
        t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
        far = np.linalg.norm(p - a - t[:, None] * (b - a), axis=1)
        near = far < best
        best[near], at[near] = far[near], (i + t)[near]
    return best, at


def parts_of(ob, p):
    """The part of each point. Every part starts from points that are surely its own and grows over the skin. A crease is hard to cross, and so is
    a change of paint, so they meet there."""
    count = len(p)
    x, y, z = p.T
    side = np.abs(x)
    c = paint_of(ob)
    r, g, b = c.T
    vivid = (c.max(1) - c.min(1)) / np.maximum(c.max(1), 1e-3)
    red = (r > 1.9 * g) & (r > 1.7 * b) & (r > 0.04)
    brown = (r > 1.18 * b) & (r > 1.02 * g) & ~red & (vivid > 0.18)
    cloth = red | brown
    number = {name: i for i, name in enumerate(PARTS)}
    seed = np.full(count, -1)
    line = np.array(JOINTS["shoulder"]), np.array(JOINTS["elbow"]), np.array(JOINTS["wrist"]), np.array(JOINTS["hand"])
    mirrored = np.stack([side, y, z], 1)
    arm_far, arm_at = along(mirrored, line)
    far, at = along(p, BLOWN)
    # the trunk and the legs
    seed[(z < 1.42) & (z > 1.10) & (side < 0.12)] = number["trunk"]
    seed[(z < 1.56) & (z > 1.30) & (side < 0.07)] = number["trunk"]
    seed[(z < 1.655) & (z > 1.56) & (side > 0.068) & (side < 0.10) & (y < 0.11) & ~cloth] = number["trunk"]
    seed[(z < 1.60) & (y < -0.035) & (side < 0.08) & ~cloth] = number["trunk"]
    seed[(z < 0.26) | (~cloth & (z < 0.70) & (side > 0.075) & (side < 0.20))] = number["trunk"]
    seed[~cloth & (z > 0.70) & (z < 1.0) & (side > 0.085) & (side < 0.16)] = number["trunk"]
    seed[~cloth & (z > 1.0) & (z < 1.18) & (side < 0.20)] = number["trunk"]
    for sign, s in ((1, "r"), (-1, "l")):
        here = x * sign > 0
        seed[here & (side > 0.19) & (z > 1.43) & ~red] = number["pad_" + s]
        seed[here & red & (side > 0.10) & (z > 1.45) & (z < 1.63) & (y > -0.02)] = number["pad_" + s]
        seed[here & (arm_far < 0.075) & (z < 1.33) & (arm_at > 0.4) & (side > 0.20)] = number["arm_" + s]
        seed[here & (arm_far < 0.085) & (arm_at > 1.75) & (side > np.interp(z, (0.78, 0.9, 1.0), (0.285, 0.285, 0.27)))] = number["arm_" + s]
    seed[(z > 1.70) & (side < 0.10) & ~red] = number["helm"]
    seed[(z > 1.645) & (side < 0.05)] = number["helm"]
    seed[(z > 1.60) & (side < 0.03) & (y > 0.10)] = number["helm"]
    # the red wings of the helm
    seed[red & (z > 1.66) & (z < 1.84) & (side < 0.095) & (y > 0.042)] = number["helm"]
    seed[red & (z > 1.855)] = number["plume"]
    seed[red & (x < 0) & (z > 1.64) & (y < 0.03) & (far < 0.09)] = number["plume"]
    seed[red & (x < -0.102) & (z > 1.64)] = number["plume"]
    # over the shoulder: the red of the plate is only on its rim
    seed[red & (x < -0.19) & (z > 1.40)] = number["plume"]
    seed[red & (x < 0) & (far < 0.07) & (z > 1.53) & (y < -0.065)] = number["plume"]
    low = cloth & (z < 1.08) & (z > 0.24) & ~((arm_far < 0.075) & (arm_at > 1.2) & (side > 0.285))
    front = (side < 0.072) & (y > 0.145) & (z < 1.10) & (z > 0.50)
    seed[low & ~front] = number["coat"]
    # the silver rim of the red cloth at the sides
    seed[~cloth & (z > 0.71) & (z < 0.97) & (side > np.interp(z, (0.72, 0.97), (0.245, 0.195))) & (side < np.interp(z, (0.72, 0.97), (0.300, 0.232))) & (y < 0.16)] = number["coat"]
    seed[front] = number["tabard"]
    mesh = bmesh.new()
    mesh.from_mesh(ob.data)
    mesh.verts.ensure_lookup_table()
    around = [[] for _ in range(count)]
    for e in mesh.edges:
        i, j = e.verts[0].index, e.verts[1].index
        fold = 0.0
        if len(e.link_faces) == 2:
            fold = max(0.0, -e.calc_face_angle_signed(0.0))
        cost = e.calc_length() * (1 + 14 * fold) + (0.05 if cloth[i] != cloth[j] else 0.0) + (0.02 if red[i] != red[j] else 0.0)
        around[i].append((j, cost))
        around[j].append((i, cost))
    mesh.free()
    part, cost = seed.copy(), np.where(seed >= 0, 0.0, 9e9)
    line = [(0.0, int(i)) for i in np.nonzero(seed >= 0)[0]]
    heapq.heapify(line)
    while line:
        d, i = heapq.heappop(line)
        if d > cost[i]:
            continue
        for j, more in around[i]:
            if d + more < cost[j]:
                cost[j], part[j] = d + more, part[i]
                heapq.heappush(line, (d + more, j))
    near = [[j for j, _ in a] for a in around]
    # no lonely points
    for _ in range(4):
        votes = np.zeros((count, len(PARTS)))
        for i, a in enumerate(near):
            np.add.at(votes[i], part[a], 1)
        best = votes.argmax(1)
        part = np.where((votes.max(1) > 0.6 * votes.sum(1)), best, part)
    part[(part == number["helm"]) & (x < -0.101)] = number["plume"]
    # a spot of the arm in the middle of a shoulder plate is the plate too: it grows over the spot and comes back
    for s in "rl":
        mine = part == number["pad_" + s]
        grown = mine.copy()
        for _ in range(7):
            grown = grown | np.array([any(grown[j] for j in a) for a in near])
        for _ in range(7):
            grown = grown & np.array([all(grown[j] for j in a) for a in near])
        taken = grown & ~mine & ((part == number["arm_" + s]) | (part == number["trunk"]))
        part[taken] = number["pad_" + s]
        print("PLATE", s, int(mine.sum()), "and", int(taken.sum()))
    print("PARTS", {name: int((part == i).sum()) for i, name in enumerate(PARTS)})
    return {name: part == i for i, name in enumerate(PARTS)}, cloth, red


def behind(p, share):
    a = np.radians(PLUME_TURN) * share
    x, y = p[:, 0] - PLUME_ROOT[0], p[:, 1] - PLUME_ROOT[1]
    return np.stack([x * np.cos(a) - y * np.sin(a) + PLUME_ROOT[0], x * np.sin(a) + y * np.cos(a) + PLUME_ROOT[1], p[:, 2]], 1)


def hang(p, mine):
    """Takes the plume out of the wind."""
    _, at = along(p, BLOWN)
    return np.where(mine[:, None], behind(p, smooth(0.0, 0.8, at)), p), at


def coat_weights(w, p, coat, tabard):
    """The coat hangs from the eight chains of the skirt, open in front and split behind."""
    x, y, z = p.T
    angles, top, middle = mm.SKIRT[0], mm.SKIRT[1], mm.SKIRT[2]
    loose = coat | tabard
    for name in w:
        w[name] = np.where(loose, 0.0, w[name])
    way = np.degrees(np.arctan2(x, y - 0.02)) % 360
    fall, knee = np.clip((top + 0.03 - z) / 0.14, 0, 1), smooth(middle + 0.10, middle - 0.10, z)
    w["hips"] = w["hips"] + coat * (1 - fall)
    for i, angle in enumerate(angles):
        half = np.zeros(len(p))
        for other, sign in ((i - 1, -1), (i + 1, 1)):
            mine = (way - angle) * sign >= 0
            closed = 0 <= other < len(angles) and {angle, angles[other]} != {158, 202}
            half = np.where(mine, np.clip(1 - np.abs(way - angle) / abs(angles[other] - angle), 0, 1) if closed else ((way < 180) == (angle < 180)) * 1.0, half)
        w["skirt%d_0" % i] = coat * half * fall * (1 - knee)
        w["skirt%d_1" % i] = coat * half * fall * knee
    drop = np.clip((1.04 - z) / 0.10, 0, 1)
    w["tabard"] = tabard * drop
    w["hips"] = w["hips"] + tabard * (1 - drop)


def settle(w, p, parts):
    """weigh() goes by the height and the distance alone. Here each point gets only bones of its own part."""
    z = p[:, 2]
    limbs = {s: [n + s for n in ("arm_", "fore_", "hand_")] for s in "rl"}
    every = limbs["r"] + limbs["l"]
    # next to the shoulder, under the plate, the arm and the trunk share the skin
    free = smooth(1.40, 1.46, z)
    for s in "rl":
        arm = parts["arm_" + s]
        have = sum(w[n] for n in limbs[s])
        for n in w:
            if n not in limbs[s]:
                w[n] = np.where(arm, w[n] * free * (n == "spine"), w[n])
        rest = np.where(arm, 1 - w["spine"], 1.0)
        for n in limbs[s]:
            w[n] = np.where(arm, np.where(have > 1e-3, w[n] / np.maximum(have, 1e-3), (n == limbs[s][0]) * 1.0) * rest, w[n])
    trunk = parts["trunk"]
    have = sum(w[n] for n in every)
    for n in every:
        w[n] = np.where(trunk, 0, w[n])
    w["spine"] = np.where(trunk & (z > 1.14), w["spine"] + have, w["spine"])
    w["hips"] = np.where(trunk & (z <= 1.14), w["hips"] + have, w["hips"])
    w["spine"] = np.where(trunk, w["spine"] + w["head"], w["spine"])
    w["head"] = np.where(trunk, 0, w["head"])
    for n in w:
        w[n] = np.where(parts["helm"] | parts["plume"], (n == "head") * 1.0, w[n])


def cut_apart(ob, parts, p):
    """What was glued: the hands to the coat, the coat to the legs, the plume to the shoulder."""
    kind = np.zeros(len(p), int)
    for i, name in enumerate(PARTS):
        kind[parts[name]] = i
    names = {name: i for i, name in enumerate(PARTS)}
    apart = {frozenset((names[a], names[b])) for a, b in (
        ("coat", "trunk"), ("coat", "tabard"), ("coat", "arm_r"), ("coat", "arm_l"), ("tabard", "trunk"), ("arm_r", "trunk"), ("arm_l", "trunk"),
        ("plume", "trunk"), ("plume", "pad_l"), ("plume", "pad_r"), ("plume", "arm_l"), ("plume", "helm"))}
    mesh = bmesh.new()
    mesh.from_mesh(ob.data)
    gone = []
    for f in mesh.faces:
        kinds = {int(kind[v.index]) for v in f.verts}
        if len(kinds) < 2:
            continue
        high = max(v.co.z for v in f.verts)
        pairs = [frozenset((a, b)) for a in kinds for b in kinds if a < b]
        for pair in pairs:
            if pair not in apart:
                continue
            arms = bool(pair & {names["arm_r"], names["arm_l"]})
            coat = bool(pair & {names["coat"], names["tabard"]})
            if (arms and high > 1.38) or (coat and not arms and high > 0.985):
                continue
            # the root of the plume stays on the helm
            if pair == frozenset((names["plume"], names["helm"])) and high > 1.80 and all(math.hypot(v.co.x, v.co.y + 0.01) < 0.065 for v in f.verts):
                continue
            gone.append(f)
            break
    print("CUT %d faces" % len(gone))
    bmesh.ops.delete(mesh, geom=gone, context="FACES_ONLY")
    seen, crumbs = set(), []
    for start in mesh.faces:
        if start in seen:
            continue
        seen.add(start)
        island, todo = [], [start]
        while todo:
            f = todo.pop()
            island.append(f)
            for e in f.edges:
                for g in e.link_faces:
                    if g not in seen:
                        seen.add(g)
                        todo.append(g)
        if len(island) < 60:
            crumbs += island
        else:
            q = np.array([v.co[:] for f in island for v in f.verts])
            print("  PIECE %d" % len(island), q.min(0).round(2), q.max(0).round(2))
    print("CRUMBS %d faces" % len(crumbs))
    bmesh.ops.delete(mesh, geom=crumbs, context="FACES_ONLY")
    # one side only is drawn: where the skin was cut, the inside would be seen through
    mesh.to_mesh(ob.data)
    mesh.free()


def open_visor(ob, p):
    """The slit came closed and with the color of the plates. What is behind the two edges becomes dark, and goes back."""
    x, y, z = p.T
    side = np.abs(x)
    high, low = 1.677 + side * 0.44, 1.659 + side * 0.60
    bottom = (side < 0.062) & (z < high + 0.004) & (z > low + 0.0015) & (y > 0.05)
    front = np.interp(side, (0, 0.03, 0.06), (0.172, 0.150, 0.118))
    inside = bottom & (y < front)
    print("VISOR %d points" % inside.sum())
    return inside


def darken(ob, points):
    import class_skins
    for name, tone in (("Color", (0.004, 0.004, 0.005)), ("ORM", (1.0, 0.95, 0.0))):
        image = image_of(ob, name)
        wide, tall = image.size
        mask = class_skins.texels(ob, points, wide, tall)
        p = gm.read(image)
        p[mask, :3] = tone
        write(image, p)


def clean_plume(ob, points):
    """Where it touched the helm it took the color of the steel."""
    import class_skins
    image = image_of(ob, "Color")
    mask = class_skins.texels(ob, points, *image.size)
    p = gm.read(image)
    c = p[:, :, :3]
    red = (c[:, :, 0] > 1.7 * c[:, :, 1]) & (c[:, :, 0] > 0.05)
    tone = c[mask & red].mean(0)
    light = c.mean(2, keepdims=True) / tone.mean()
    grey = mask & ~red
    p[grey, :3] = (tone * np.clip(light, 0.35, 1.0))[grey]
    write(image, p)


def mirror(ob, right, left):
    """The plume was glued to the left shoulder plate and to the wing of the helm, and left its mark there. The right ones, clean, take their place."""
    names = {g.name: g.index for g in ob.vertex_groups}
    swap = {i: names.get(n[:-2] + {"_r": "_l", "_l": "_r"}[n[-2:]], i) if n[-2:] in ("_r", "_l") else i for n, i in names.items()}
    mesh = bmesh.new()
    mesh.from_mesh(ob.data)
    mesh.verts.ensure_lookup_table()
    deform, uv = mesh.verts.layers.deform.active, mesh.loops.layers.uv.active
    good = [f for f in mesh.faces if any(right[v.index] for v in f.verts)]
    bad = [f for f in mesh.faces if any(left[v.index] for v in f.verts)]
    made = {}
    fresh = []
    for f in good:
        for v in f.verts:
            if v not in made:
                twin = mesh.verts.new((-v.co.x, v.co.y, v.co.z))
                for g, weight in v[deform].items():
                    twin[deform][swap[g]] = weight
                made[v] = twin
        fresh.append((f, [(made[l.vert], l[uv].uv.copy()) for l in reversed(f.loops)]))
    for f, corners in fresh:
        face = mesh.faces.new([v for v, _ in corners])
        face.material_index, face.smooth = f.material_index, True
        for l, (_, at) in zip(face.loops, corners):
            l[uv].uv = at
    bmesh.ops.delete(mesh, geom=bad, context="FACES")
    # the rim of the new plate goes over the rim of the hole
    rim = [v for v in made.values() if v.is_boundary]
    others = [v for v in mesh.verts if v.is_boundary and v not in set(made.values())]
    far = []
    for v in rim:
        near = min(others, key=lambda o: (o.co - v.co).length)
        far.append((near.co - v.co).length)
        if far[-1] < 0.014:
            v.co = near.co
    print("MIRRORED: %d points at the rim, gap %.3f in the middle, %.3f at most" % (len(rim), float(np.median(far)), max(far)))
    mesh.to_mesh(ob.data)
    mesh.free()


# How the arm goes in the blows, in degrees around the shoulder: to the side, ahead, across.
REACHES = (((0, 1, 0), 85), ((0, 1, 0), 140), ((1, 0, 0), 90), ((1, 0, 0), 150), ((0, 0, 1), 70))


def free_arms(ob, onto):
    """The model came in one piece, so some faces tie the arm to the trunk and open as a fan when it is raised. They go, and a dark joint shows there."""
    names = {g.index: g.name for g in ob.vertex_groups}
    dark = darkest(ob)
    mesh = bmesh.new()
    mesh.from_mesh(ob.data)
    deform, uv = mesh.verts.layers.deform.active, mesh.loops.layers.uv.active
    gone = set()
    for s, sign in (("r", 1), ("l", -1)):
        joint = Vector(onto["arm_" + s])
        arm = {v: sum(w for g, w in v[deform].items() if names[g] in ("arm_" + s, "fore_" + s, "hand_" + s)) for v in mesh.verts if v.co.x * sign > 0.05 and v.co.z > 1.15}
        pad = {v: sum(w for g, w in v[deform].items() if names[g] == "pad_" + s) for v in arm}
        near = [e for e in mesh.edges if e.verts[0] in arm and e.verts[1] in arm and abs(arm[e.verts[0]] - arm[e.verts[1]]) + abs(pad[e.verts[0]] - pad[e.verts[1]]) > 0.02]
        for axis, turn in REACHES:
            for way in (-1, 1):
                m = Matrix.Rotation(math.radians(turn * way), 3, axis)
                # the plate goes less, as in scenes/components/shoulder_plates.gd
                half = Matrix.Rotation(math.radians(min(turn * 0.45, 48) * way), 3, axis)
                moved = {v: v.co + arm[v] * (m @ (v.co - joint) + joint - v.co) + pad[v] * (half @ (v.co - joint) + joint - v.co) for e in near for v in e.verts}
                # only the ways an arm goes: its hand ends outside or ahead, never in the trunk
                hand = joint + m @ (Vector(onto["hand_" + s]) - joint)
                if hand.x * sign < 0.1 and hand.y > 0:
                    continue
                for e in near:
                    length = (moved[e.verts[0]] - moved[e.verts[1]]).length
                    if length > 0.030 and length > 2.6 * e.calc_length():
                        gone.update(e.link_faces)
    print("FREE ARMS: %d faces" % len(gone))
    bmesh.ops.delete(mesh, geom=list(gone), context="FACES_ONLY")
    # splinters that hang from a cut by one or two faces, and the ones left loose
    for _ in range(4):
        thin = [f for f in mesh.faces if f.calc_center_median().z > 1.3 and 0.05 < abs(f.calc_center_median().x) < 0.34 and sum(e.is_boundary for e in f.edges) >= 2]
        bmesh.ops.delete(mesh, geom=thin, context="FACES_ONLY")
    shells = {s: [v.co.copy() for v in mesh.verts if v.link_faces and sum(w for g, w in v[deform].items() if names[g] == "pad_" + s) > 0.5] for s in "rl"}
    groups = {name: i for i, name in names.items()}
    for s, sign in (("r", 1), ("l", -1)):
        joint = Vector(onto["arm_" + s])
        # in the middle of the dome of the plate, and small enough to stay under it
        dome = [v for v in shells[s] if abs(v.x - joint.x) < 0.06]
        deep = (min(v.y for v in dome) + max(v.y for v in dome)) / 2
        for bone, at, size in (("arm_" + s, Vector((joint.x, deep, joint.z - 0.02)), (0.055, 0.075, 0.075)), ("spine", Vector((joint.x - 0.055 * sign, deep, joint.z - 0.02)), (0.055, 0.085, 0.085))):
            room = min(Vector([(v[i] - at[i]) / size[i] for i in range(3)]).length for v in shells[s])
            size = [k * min(1.0, room * 0.9) for k in size]
            print("JOINT", bone, [round(k, 3) for k in at], [round(k, 3) for k in size])
            made = bmesh.ops.create_uvsphere(mesh, u_segments=14, v_segments=9, radius=1.0)["verts"]
            for v in made:
                v.co = at + Vector([v.co[i] * size[i] for i in range(3)])
                v[deform][groups[bone]] = 1.0
            for face in {f for v in made for f in v.link_faces}:
                face.smooth = True
                for l in face.loops:
                    l[uv].uv = dark
    mesh.to_mesh(ob.data)
    mesh.free()


def darkest(ob):
    """Where the paint is darkest."""
    p = gm.read(image_of(ob, "Color"))
    mesh = bmesh.new()
    mesh.from_mesh(ob.data)
    uv, size = mesh.loops.layers.uv.active, p.shape[0]
    dark, best = None, 9.0
    for f in mesh.faces:
        at = f.loops[0][uv].uv
        tone = float(p[int(at.y * size) % size, int(at.x * size) % size, :3].sum())
        if tone < best and f.calc_center_median().z > 1.0:
            dark, best = at.copy(), tone
    mesh.free()
    return dark


def neck(ob):
    """Between the helm and the collar there was nothing, and the sky was seen through it. A dark neck fills it."""
    names = {g.name: g.index for g in ob.vertex_groups}
    dark = darkest(ob)
    mesh = bmesh.new()
    mesh.from_mesh(ob.data)
    deform, uv = mesh.verts.layers.deform.active, mesh.loops.layers.uv.active
    rings = []
    for z, wide, deep, share in ((1.50, 0.062, 0.066, 0.0), (1.56, 0.058, 0.062, 0.0), (1.62, 0.056, 0.060, 0.6), (1.69, 0.056, 0.060, 1.0)):
        ring = []
        for i in range(16):
            a = math.radians(360 / 16 * i)
            v = mesh.verts.new((wide * math.cos(a), -0.018 + deep * math.sin(a), z))
            if share < 1:
                v[deform][names["spine"]] = 1 - share
            if share > 0:
                v[deform][names["head"]] = share
            ring.append(v)
        rings.append(ring)
    for low, high in zip(rings, rings[1:]):
        for i in range(16):
            f = mesh.faces.new((low[i], low[(i + 1) % 16], high[(i + 1) % 16], high[i]))
            f.smooth = True
            for l in f.loops:
                l[uv].uv = dark
    mesh.to_mesh(ob.data)
    mesh.free()


def stain_map(ob):
    """The paint is cut in hundreds of pieces. The stains of the steel and of the cloth (wear_apart in armour.gdshaderinc) follow the body."""
    first = ob.data.uv_layers.active
    spots = gm.coords(ob)
    of = np.empty(len(ob.data.loops), np.int32)
    ob.data.loops.foreach_get("vertex_index", of)
    flat = np.stack([spots[:, 0] + 0.8 * spots[:, 1], spots[:, 2] + 0.5 * spots[:, 1]], 1) / 2.5 + 1.0
    layer = ob.data.uv_layers.new(name="Stains")
    layer.data.foreach_set("uv", flat[of].astype(np.float32).ravel())
    ob.data.uv_layers.active = first


def look(ob, parts, folder):
    """Pictures with one color by part."""
    import bpy
    color = np.ones((len(ob.data.vertices), 4), np.float32)
    for name, points in parts.items():
        color[points, :3] = COLORS[name]
    ob.data.color_attributes.new("Part", "FLOAT_COLOR", "POINT").data.foreach_set("color", color.ravel())
    plain = bpy.data.materials.new("Part")
    plain.use_nodes = True
    tree = plain.node_tree
    at = tree.nodes.new("ShaderNodeVertexColor")
    at.layer_name = "Part"
    tree.links.new(at.outputs[0], next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    mine = ob.data.materials[0]
    ob.data.materials[0] = plain
    shoot(folder, "parts", 1.0)
    ob.data.materials[0] = mine
    ob.data.color_attributes.remove(ob.data.color_attributes["Part"])


def shoot(folder, name, height, scale=2.0, views=(0, 45, 90, 135, 180, 225, 270, 315)):
    scene = bpy.context.scene
    cam = bpy.data.cameras.new("c")
    cam.type, cam.ortho_scale = "ORTHO", scale
    eye = bpy.data.objects.new("c", cam)
    scene.collection.objects.link(eye)
    scene.camera = eye
    world = bpy.data.worlds.new("w")
    scene.world = world
    world.use_nodes = True
    next(n for n in world.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (.5, .5, .5, 1)
    sun = bpy.data.lights.new("s", "SUN")
    sun.energy = 2.5
    lamp = bpy.data.objects.new("s", sun)
    scene.collection.objects.link(lamp)
    scene.render.engine = "BLENDER_EEVEE"
    scene.view_settings.view_transform = "Standard"
    wide, tall = 500, 800
    scene.render.resolution_x, scene.render.resolution_y = wide, tall
    shots = []
    for turn in views:
        a = math.radians(turn)
        eye.location = (4 * math.sin(a), 4 * math.cos(a), height)
        eye.rotation_euler = (math.pi / 2, 0, math.pi - a)
        lamp.rotation_euler = (0.95, 0, math.pi - a + 0.5)
        scene.render.filepath = os.path.join(folder, "_shot.png")
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(scene.render.filepath)
        shots.append(np.array(image.pixels[:], np.float32).reshape(tall, wide, 4))
        bpy.data.images.remove(image)
    half = (len(shots) + 1) // 2
    rows = [np.concatenate(shots[i:i + half], 1) for i in range(0, len(shots), half)]
    sheet = np.concatenate(rows[::-1], 0)
    out = bpy.data.images.new("sheet", sheet.shape[1], sheet.shape[0])
    out.pixels.foreach_set(sheet.ravel())
    out.filepath_raw, out.file_format = os.path.join(folder, name + ".png"), "PNG"
    out.save()
    for thing in (eye, lamp):
        bpy.data.objects.remove(thing)


def main():
    words = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if "less" in words or not os.path.exists(LOW):
        lighter()
    bpy.ops.wm.open_mainfile(filepath=LOW)
    folder = words[words.index("look") + 1] if "look" in words else ""
    ob = next(o for o in bpy.data.objects if o.type == "MESH")
    p = gm.coords(ob)
    parts, cloth, red = parts_of(ob, p)
    if folder:
        look(ob, parts, folder)
    darken(ob, open_visor(ob, p))
    clean_plume(ob, parts["plume"])
    hung, at = hang(p, parts["plume"])
    with open(os.path.join(HERE, "hero_bones.json"), encoding="utf8") as file:
        onto = {bone: Vector(v) for bone, v in json.load(file).items()}

    def cloth_of(ob, p, w):
        for name in w:
            w[name] = np.asarray(w[name], float) * np.ones(len(p))
        settle(w, p, parts)
        coat_weights(w, p, parts["coat"], parts["tabard"])
        # the shoulders of the hero are wider: the chest opens with them, or the skin next to the plates would stretch
        side, z = np.abs(p[:, 0]), p[:, 2]
        wide = (onto["arm_r"].x - JOINTS["shoulder"][0]) * smooth(0.08, 0.17, side) * smooth(1.15, 1.34, z) * parts["trunk"]
        hung[:, 0] += np.sign(p[:, 0]) * wide
        return hung
    pads = (parts["pad_r"] | parts["pad_l"]) * 1.0
    gm.fit_set(ob, JOINTS, onto, None, lambda x, y, z: pads, pad_turn=0, fingers=(62, 58), cloth=cloth_of)
    # the plume: its bones go where the head took it
    shift = np.array(onto["head"]) - np.array((0, JOINTS["neck"][1], JOINTS["neck"][2]))
    line = behind(np.array(BLOWN), np.array([0] + [1] * (len(BLOWN) - 1))) + shift
    steps = [s for s, _ in BONES_OF_PLUME]
    spots = [line[int(s)] + (line[min(int(s) + 1, len(line) - 1)] - line[int(s)]) * (s % 1) for s in steps]
    mine = parts["plume"]
    head = ob.vertex_groups["head"]
    for i, (s, bone) in enumerate(BONES_OF_PLUME):
        up = smooth(s - 0.25, s + 0.25, at)
        down = smooth(steps[i + 1] - 0.25, steps[i + 1] + 0.25, at) if i + 1 < len(steps) else 0
        share = mine * (up - down)
        group = ob.vertex_groups.new(name=bone)
        for v in np.nonzero(share > 0.01)[0]:
            group.add([int(v)], float(share[v]), "REPLACE")
        if i == 0:
            rest = mine * (1 - up)
            for v in np.nonzero(mine)[0]:
                head.add([int(v)], float(rest[v]), "REPLACE") if rest[v] > 0.01 else head.remove([int(v)])
    # the shoulder plates are stiff, each with a bone of its own
    for s in "rl":
        group = ob.vertex_groups.new(name="pad_" + s)
        mine = [int(v) for v in np.nonzero(parts["pad_" + s])[0]]
        for other in ob.vertex_groups:
            other.remove(mine)
        group.add(mine, 1.0, "REPLACE")
    cut_apart(ob, parts, gm.coords(ob))
    wing = parts["helm"] & red & (np.abs(p[:, 0]) > 0.055) & (p[:, 2] > 1.66)
    # the points are renumbered by the first mirror, so the marks travel with them
    marks = {"wing_r": wing & (p[:, 0] > 0), "wing_l": wing & (p[:, 0] < 0), "plate_r": parts["pad_r"], "plate_l": parts["pad_l"]}
    for name, points in marks.items():
        ob.data.attributes.new(name, "BOOLEAN", "POINT").data.foreach_set("value", points)
    for name in ("plate", "wing"):
        sides = []
        for s in "rl":
            mark = np.zeros(len(ob.data.vertices), bool)
            ob.data.attributes[name + "_" + s].data.foreach_get("value", mark)
            x = gm.coords(ob)[:, 0]
            sides.append(mark & (x > 0 if s == "r" else x < 0))
        mirror(ob, *sides)
    for name in marks:
        ob.data.attributes.remove(ob.data.attributes[name])
    free_arms(ob, onto)
    neck(ob)
    stain_map(ob)
    bpy.ops.object.select_all(action="DESELECT")
    gm.PIECES["Helm"] = ("head", "hair_0", "hair_1", "hair_2", "hair_3")
    gm.PIECES["Chest"] += ("pad_r", "pad_l")
    ob.name = ob.data.name = NAME
    if folder:
        shoot(folder, "fitted", 1.0)
        shoot(folder, "fitted_head", 1.62, 0.9, (0, 45, 90, 180, 225, 300))
    pieces = gm.cut_pieces(ob)
    chain = [(bone, BONES_OF_PLUME[i - 1][1] if i else "head", Vector(spots[i])) for i, (_, bone) in enumerate(BONES_OF_PLUME)]
    chain += [("pad_" + s, "spine", Vector(onto["arm_" + s])) for s in "rl"]
    mm.rig(*pieces, joints=onto, cape={}, extra=mm.hero_skirt()[1] + chain)
    mm.OUT = os.path.join(HERE, "..", "assets", "models")
    mm.export(NAME, True)
    print("TRIS", {o.name: sum(len(f.vertices) - 2 for f in o.data.polygons) for o in pieces})
    print("SILVER DONE")


if __name__ == "__main__":
    main()
