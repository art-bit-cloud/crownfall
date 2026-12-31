"""Dragão das Cinzas: two legs, and the wings in place of the arms. The body came from Tripo; the skeleton and the clips are ours.

blender -b --factory-startup --python art/dragon.py -- [sheet]

The flight, the landing and the blows are written here as poses in time, because no library has a dragon that flies.
The body came standing, with the chest up and the tail to one side: FOUND says where its joints are, and LAID to where each part looks
in our pose of rest. repose() bends the skin from one to the other, so the clips do not know about it. "sheet" also draws the poses in build/dragon.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import generated_model as generated  # noqa: E402
from animals import OUT, bend, skin, turn_to, write  # noqa: E402

FPS = 30
FACES = 32000
V = Vector
TALL = 4.33
WING = 1.45
FINGER_COUNT = 5
LEG_BONES = ["hind_up", "hind_low", "hind_shank", "hind_foot"]
# Joints in the body as it came, in metres: looks to +Y, its right at +X, feet on the ground.
FOUND = {
    "spine": [("hips", (0, .5, 1.55)), ("spine", (0, .78, 1.85)), ("chest", (0, .98, 2.2)), ("neck", (0, 1.08, 2.7)), ("neck2", (0, 1.0, 3.15)), ("neck3", (0, 1.07, 3.55)), ("head", (0, 1.4, 3.86)), ("tip", (0, 2.08, 3.78))],
    "jaw": [(0, 1.5, 3.72), (0, 1.92, 3.5)],
    "tail": [(0, .45, 1.5), (0, -.2, 1.47), (-.13, -.75, 1.42), (-.62, -1.35, 1.28), (-1.45, -1.78, 1.15), (-2.7, -2.1, 1.08)],
    "leg": [(.33, .72, 1.66), (.36, .88, 1.1), (.31, .46, .56), (.34, .68, .14), (.42, 1.02, .04)],
    "wing": [(.42, .95, 2.65), (1.05, .66, 2.8), (1.62, .6, 3.62)],
    "fingers": [[(2.0, .8, 3.83), (2.5, 1.05, 3.7)], [(2.1, .56, 3.63), (2.7, .62, 3.25)], [(2.2, .42, 3.12), (2.68, .42, 2.5)], [(2.0, .34, 2.82), (2.12, .35, 1.65)], [(1.57, .33, 2.6), (1.38, .4, 1.55)]],
}
# To where each part looks in our pose of rest: degrees over the horizon for the spine and the tail, over the plane of the wing for the wing.
LAID = {"hips": 14, "spine": 12, "chest": 15, "neck": 34, "neck2": 50, "neck3": 38, "head": -8, "tail": [-4, -8, -10, -7, -3],
        "wing_up": -8, "wing_low": 38, "fingers": [14, -4, -36, -64, -92]}
# Where the wing is when it closes, in degrees over its plane.
SHUT = {"wing_up": -78, "wing_low": 84, "fingers": [-80, -83, -86, -89, -92]}
# The mouth came open.
BITE = 20


def slope(degrees):
    a = math.radians(degrees)
    return V((0, math.cos(a), math.sin(a)))


def frame(along, over):
    along = V(along).normalized()
    over = (V(over) - along * V(over).dot(along)).normalized()
    return Matrix((along, over, along.cross(over))).transposed()


def lay():
    """For each bone of the center and of the right side: where it starts in the body, where it starts in our pose, its turn and its size."""
    places, f = {}, FOUND

    def put(name, head, tail, up, own, size=1.0):
        head, tail = V(head), V(tail)
        if up:
            a, b, r, k = places[up][:4]
            at = b + r @ (head - a) * k
        else:
            at = V((0, -.4, head.z))
        places[name] = (head, at, own, size, at + own @ (tail - head) * size)
    line = f["spine"]
    for i in range(len(line) - 1):
        name, head = line[i]
        way = V(line[i + 1][1]) - V(head)
        put(name, head, line[i + 1][1], line[i - 1][0] if i else None, frame(slope(LAID[name]), (1, 0, 0)) @ frame(way, (1, 0, 0)).transposed())
    put("jaw", f["jaw"][0], f["jaw"][1], "head", turn(BITE, "X") @ places["head"][2])
    for i in range(5):
        way = V(f["tail"][i + 1]) - V(f["tail"][i])
        goal = slope(LAID["tail"][i])
        put("tail_%d" % i, f["tail"][i], f["tail"][i + 1], "tail_%d" % (i - 1) if i else "hips", frame((0, -goal.y, goal.z), (0, 0, 1)) @ frame(way, (0, 0, 1)).transposed())
    for i, name in enumerate(LEG_BONES):
        put(name, f["leg"][i], f["leg"][i + 1], LEG_BONES[i - 1] if i else "hips", Matrix.Identity(3))

    def wing(name, head, tail, up, degrees, face):
        a = math.radians(degrees)
        put(name, head, tail, up, frame((math.cos(a), math.sin(a), 0), (0, 0, -1)) @ frame(V(tail) - V(head), face).transposed(), WING)
    # the side that looked ahead is the one below when it flies
    wing("wing_up", f["wing"][0], f["wing"][1], "chest", LAID["wing_up"], (.35, 1, -.1))
    wing("wing_low", f["wing"][1], f["wing"][2], "wing_up", LAID["wing_low"], (.1, 1, 0))
    for i, (middle, end) in enumerate(f["fingers"]):
        wing("finger_%d" % i, f["wing"][2], middle, "wing_low", LAID["fingers"][i], (-.1, 1, 0))
        wing("point_%d" % i, middle, end, "finger_%d" % i, LAID["fingers"][i], (-.1, 1, 0))
    # the feet on the ground
    low = places["hind_up"][1].z - places["hind_up"][0].z
    return {name: (a, b - V((0, 0, low)), r, k, c - V((0, 0, low))) for name, (a, b, r, k, c) in places.items()}


# Turn of each part when the wing closes.
CLOSED = {"wing_up": SHUT["wing_up"] - LAID["wing_up"]}
CLOSED["wing_low"] = SHUT["wing_low"] - LAID["wing_low"] - CLOSED["wing_up"]
for _i in range(FINGER_COUNT):
    CLOSED["finger_%d" % _i] = SHUT["fingers"][_i] - LAID["fingers"][_i] - CLOSED["wing_up"] - CLOSED["wing_low"]

REST = dict(z=0, y=0, pitch=0, roll=0, neck=0, neckyaw=0, head=0, jaw=0, tail=0, tailyaw=0, wave=0, up=6, fold=1, flex=0, sweep=0, tuck=0, footl=0, footr=0, liftl=0, liftr=0)


def turn(degrees, axis):
    return Matrix.Rotation(math.radians(degrees), 3, axis)


def flip(p):
    return V((-p[0], p[1], p[2]))


def bones(laid, came=False):
    """name, head, tail, parent. came: where they are in the body as it came."""
    found = [("root", V(), V((0, .3, 0)), None)]

    def add(name, own, up, put=V):
        head, at, turned, size, end = laid[own]
        found.append((name, put(head), put(head + turned.transposed() @ (end - at) / size), up) if came else (name, put(at), put(end), up))
    chain_ = [name for name, _ in FOUND["spine"][:-1]]
    for i, name in enumerate(chain_):
        add(name, name, chain_[i - 1] if i else "root")
    add("jaw", "jaw", "head")
    for i in range(5):
        add("tail_%d" % i, "tail_%d" % i, "tail_%d" % (i - 1) if i else "hips")
    for side, put in (("r", V), ("l", flip)):
        for i, name in enumerate(LEG_BONES):
            add(name + "_" + side, name, LEG_BONES[i - 1] + "_" + side if i else "hips", put)
        add("wing_up_" + side, "wing_up", "chest", put)
        add("wing_low_" + side, "wing_low", "wing_up_" + side, put)
        for i in range(FINGER_COUNT):
            add("finger_%d_%s" % (i, side), "finger_%d" % i, "wing_low_" + side, put)
            add("point_%d_%s" % (i, side), "point_%d" % i, "finger_%d_%s" % (i, side), put)
    return found


def build_rig(found):
    data = bpy.data.armatures.new("Rig")
    rig = bpy.data.objects.new("Rig", data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, head, tail, parent in found:
        b = data.edit_bones.new(name)
        b.head, b.tail = head, tail
        b.parent = data.edit_bones[parent] if parent else None
        b.use_deform = parent is not None
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


# ---- the body

def soft(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def where_is(body, chosen, size):
    """The part of the paint that covers these corners of the body."""
    mask = np.zeros((size, size), np.float32)
    uv = body.data.uv_layers.active.data
    body.data.calc_loop_triangles()
    for tri in body.data.loop_triangles:
        if not all(chosen[v] for v in tri.vertices):
            continue
        a, b, c = (np.array(uv[i].uv) * size for i in tri.loops)
        low = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1, 0)
        high = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 2, size)
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-9 or (high <= low).any():
            continue
        x, y = np.meshgrid(np.arange(low[0], high[0]) + .5, np.arange(low[1], high[1]) + .5)
        s = ((x - a[0]) * (c[1] - a[1]) - (y - a[1]) * (c[0] - a[0])) / area
        t = ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])) / area
        spare = .06
        mask[low[1]:high[1], low[0]:high[0]][(s > -spare) & (t > -spare) & (s + t < 1 + spare)] = 1
    return mask


def kindle(body, chosen):
    """The cracks of the chest and the eyes shine by themselves. Not the horns (more yellow) nor the skin of the wings (more red)."""
    tree = body.material_slots[0].material.node_tree
    p = generated.read(next(n for n in tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name).image)
    p = (p[::2, ::2] + p[1::2, ::2] + p[::2, 1::2] + p[1::2, 1::2]) / 4
    r, g, b = p[:, :, 0], p[:, :, 1], p[:, :, 2]
    most = np.maximum(r, .01)
    hot = soft(.2, .45, r) * soft(.55, .75, (r - b) / most) * soft(.24, .34, g / most) * (1 - soft(.62, .74, g / most)) * where_is(body, chosen, r.shape[0])
    light = np.stack([r * hot, g * hot * .8, b * hot * .4, np.ones_like(r)], 2)
    image = bpy.data.images.new("Dragon_emission", p.shape[1], p.shape[0])
    image.pixels.foreach_set(light.astype(np.float32).ravel())
    image.pack()
    node = tree.nodes.new("ShaderNodeTexImage")
    node.image = image
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    tree.links.new(node.outputs["Color"], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = 3.0
    print("EMBER %.4f" % float((hot > .3).mean()))


def build_body(laid):
    """The body of Tripo with fewer faces, tied to the bones where it came, and bent to our pose of rest."""
    body = generated.load("ash_dragon_v1", 90, TALL, FACES, 2048, .85, weld=True)
    body.name = body.data.name = "Dragon"
    for image in {n.image for slot in body.material_slots for n in slot.material.node_tree.nodes if n.type == "TEX_IMAGE" and n.image and n.image.name.endswith("rm")}:
        # it came polished as if it was wet
        p = generated.read(image)
        p[:, :, 1] = .4 + .6 * p[:, :, 1]
        p[:, :, 2] *= .3
        image.pixels.foreach_set(p.ravel())
        image.update()
        image.pack()
    body.vertex_groups.new(name="rigid_mark")
    rig = build_rig(bones(laid, True))
    places, weights, names = skin(body, rig)
    column = {n: i for i, n in enumerate(names)}
    # the jaw is what is under the line of the mouth, and the bones do not know it
    head = [column["head"], column["jaw"]]
    both = weights[:, head].sum(1)
    x, y, z = places.T
    lower = soft(1.4, 1.62, y) * (1 - soft(3.62, 3.68, z + .0 * y)) * (np.abs(x) < .3)
    weights[:, column["jaw"]] = both * lower
    weights[:, column["head"]] = both * (1 - lower)
    middle = weights[:, [column[n] for n in ("spine", "chest", "neck", "neck2", "neck3", "head", "jaw")]].sum(1) > .6
    # the skin of the wings touches the flank
    kindle(body, middle & (np.abs(places[:, 0]) < .36))
    bent = np.zeros_like(places)
    for name in names:
        own = name[:-2] if name[-2:] in ("_r", "_l") else name
        a, b, r, k = laid[own][:4]
        side = np.array([-1.0 if name.endswith("_l") else 1.0, 1, 1])
        moved = (places * side - np.array(a)) @ np.array(r).T * k + np.array(b)
        bent += weights[:, [column[name]]] * moved * side
    body.data.vertices.foreach_set("co", bent.ravel())
    if body.data.has_custom_normals:
        body.data.attributes.remove(body.data.attributes["custom_normal"])
    body.data.shade_smooth()
    body.data.update()
    body.vertex_groups.clear()
    for name in names:
        group = body.vertex_groups.new(name=name)
        for v in np.where(weights[:, column[name]] > .002)[0]:
            group.add([int(v)], float(weights[v, column[name]]), "REPLACE")
    body.modifiers.clear()
    body.parent = None
    bpy.data.objects.remove(rig)
    print("BODY low %.2f high %.2f, wide %.2f, long %.2f" % (bent[:, 2].min(), bent[:, 2].max(), np.ptp(bent[:, 0]), np.ptp(bent[:, 1])))
    return body


def tie(body, rig):
    body.parent = rig
    body.modifiers.new("Rig", "ARMATURE").object = rig


def keys(*marks):
    """marks: (second, {what changes}). What is not said again stays as it was."""
    whole, now = [], dict(REST)
    for at, change in marks:
        now = {**now, **change}
        whole.append((at, now))

    def pose(t):
        for (a, p), (b, q) in zip(whole, whole[1:]):
            if t <= b:
                s = min(max((t - a) / (b - a), 0), 1)
                s = s * s * (3 - 2 * s)
                return {k: p[k] + (q[k] - p[k]) * s for k in p}
        return dict(whole[-1][1])
    return pose, whole[-1][0]


def beat(p, strong=1.0, middle=10.0):
    """The wings over one turn of p: down with the skin open, up a little closed, and the points always late."""
    return dict(up=middle + 40 * strong * math.cos(p), fold=.30 * max(0, -math.sin(p)) * strong, flex=17 * strong * math.sin(p), sweep=5 * math.sin(p), z=-.17 * strong * math.cos(p - .3))


AIR = dict(tuck=1, neck=-26, head=14, tail=-4, fold=0, up=8)


def fly(t):
    p = math.tau * t / 1.0
    return {**REST, **AIR, **beat(p), "pitch": 3 * math.sin(p), "neck": -26 - 3 * math.sin(p), "wave": p}


def glide(t):
    p = math.tau * t / 2.0
    return {**REST, **AIR, "up": 9 + 2.5 * math.sin(p), "flex": 6 + 2 * math.sin(p + 1), "z": .04 * math.sin(p), "wave": p}


def swoop(t):
    """Wings half back, the neck stretched and the mouth open: for the pass with the fire."""
    p = math.tau * t / 1.0
    return {**REST, **AIR, "up": 14 + 3 * math.sin(p), "flex": 9, "fold": .12, "sweep": -8, "neck": -46 + 2 * math.sin(p), "head": 8, "jaw": 34 + 2 * math.sin(p * 3), "wave": p}


def hover(t):
    p = math.tau * t / .8
    return {**REST, **AIR, **beat(p, 1.05, 16), "pitch": 34, "neck": -34, "head": -18, "tuck": .45, "tail": -22, "wave": p}


def idle(t):
    p = math.tau * t / 4.0
    return {**REST, "z": -.02 + .025 * math.sin(p), "neck": 2 * math.sin(p - .6), "neckyaw": 7 * math.sin(p), "head": -3 - 2 * math.sin(p), "up": 6 + 1.5 * math.sin(p), "wave": p, "jaw": 3 + 2 * math.sin(p)}


STRIDE = .62


def walk(t):
    p = math.tau * t / 1.2

    def foot(q):
        q = (q / math.tau) % 1
        if q < .6:
            return STRIDE * (.5 - q / .6), 0
        s = (q - .6) / .4
        return STRIDE * (-.5 + s * s * (3 - 2 * s)), .26 * math.sin(math.pi * s)
    (fl, ll), (fr, lr) = foot(p), foot(p + math.pi)
    return {**REST, "footl": fl, "liftl": ll, "footr": fr, "liftr": lr, "z": -.15 + .035 * math.cos(2 * p), "roll": 3 * math.sin(p), "neck": -10 + 2 * math.sin(2 * p), "head": 5, "tailyaw": 5 * math.sin(p), "wave": p, "up": 6}


LYING = dict(z=-1.12, pitch=-3, roll=14, neck=-62, head=34, neckyaw=20, jaw=14, tail=6, tailyaw=16, up=-4, fold=.45, flex=-6, tuck=.55)
TIMED = {
    # second 0.75 is the touch of the feet: after it the weight goes into the legs, and comes back up
    "land": keys((0, dict(AIR, up=30, pitch=20)), (.22, dict(pitch=38, up=-25, tuck=.4, tail=-20, neck=-34)), (.42, dict(up=46, fold=.2)), (.62, dict(up=-16, fold=0, tuck=0, pitch=26)),
                 (.75, dict(z=0, pitch=14)), (.87, dict(z=-.42, pitch=-4, up=14, tail=12, neck=-22, head=8)), (1.14, dict(z=.03, up=38, fold=.5, pitch=1, tail=-3, neck=4, head=0)), (1.5, dict(REST))),
    "takeoff": keys((0, dict(REST)), (.14, dict(z=.05, up=24, fold=.6, neck=6)), (.42, dict(z=-.5, up=56, fold=.05, neck=-24, head=10, pitch=-6, tail=14, y=-.14)), (.5, dict(z=-.52)), (.66, dict(z=.25, y=.1, up=-34, fold=0, flex=16, pitch=26, tuck=.1, tail=-14, neck=-14, head=0)), (.95, dict(up=46, fold=.25, flex=-10, tuck=.7, z=.1)),
                    (1.2, dict(AIR, up=-30, fold=0, flex=14, pitch=12, z=.1)), (1.5, dict(AIR, up=48, flex=0, pitch=0, z=-.17))),
    "attack_bite": keys((0, dict(REST)), (.46, dict(neck=36, head=-30, y=-.34, z=-.12, pitch=5, jaw=6, up=22, fold=.75, tail=10)), (.64, dict(neck=40, y=-.38, jaw=40)), (.77, dict(neck=-52, head=24, y=.42, z=-.16, pitch=-5, jaw=42, tail=-6)), (.85, dict(jaw=0, neck=-60)),
                        (1.05, dict(neck=-54, neckyaw=10)), (1.7, dict(REST))),
    # the wings open and clap ahead: wind
    "attack_gale": keys((0, dict(REST)), (.55, dict(up=62, fold=.05, sweep=-24, pitch=22, z=-.1, neck=8, head=-14, tail=-14, jaw=10)), (.8, dict(up=66, jaw=30)), (.96, dict(up=-32, sweep=34, flex=22, pitch=2, z=-.16, neck=-16, head=0)),
                        (1.2, dict(up=-26, flex=0)), (1.55, dict(up=24, fold=.6, sweep=0, tail=0)), (2.0, dict(REST))),
    # the chest fills, and the fire sweeps the ground from one side to the other
    "attack_breath": keys((0, dict(REST)), (.75, dict(neck=30, head=-34, y=-.2, pitch=9, up=26, fold=.7, jaw=0, neckyaw=-14)), (.95, dict(neck=-22, head=-2, neckyaw=-22, y=.15, pitch=0, jaw=38)),
                          (1.95, dict(neckyaw=22, neck=-26)), (2.15, dict(jaw=6, neckyaw=10)), (2.8, dict(REST))),
    "roar": keys((0, dict(REST)), (.45, dict(neck=-18, z=-.15, up=30, fold=.6)), (.75, dict(neck=28, head=-8, jaw=42, up=44, fold=.12, pitch=8)), (1.6, dict(jaw=40, up=48, neck=24)), (2.2, dict(REST))),
    "hurt": keys((0, dict(REST)), (.12, dict(neck=16, neckyaw=18, z=-.12, jaw=24, up=18, fold=.8)), (.6, dict(REST))),
    "fall": keys((0, dict(AIR, up=40, jaw=30)), (.35, dict(up=64, flex=26, fold=.25, roll=-24, pitch=-20, neck=10, neckyaw=26, tuck=.4)), (.8, dict(up=58, roll=-34, pitch=-26, neckyaw=14))),
    "crash": keys((0, dict(AIR, up=58, fold=.25, flex=26, roll=-34, pitch=-26, z=-.5)), (.14, dict(LYING, z=-1.18, up=20, roll=10)), (.3, dict(LYING, z=-1.02)), (.5, dict(LYING))),
    "down": keys((0, dict(LYING)), (.7, dict(LYING, z=-1.09, neck=-59, up=0)), (1.4, dict(LYING))),
    "rise": keys((0, dict(LYING)), (.5, dict(z=-.7, roll=4, neck=-30, neckyaw=0, head=10, tuck=.1, up=24, fold=.5, tail=0, tailyaw=0)), (1.0, dict(REST, up=22, fold=.8, neck=-8)), (1.3, dict(REST))),
    "death": keys((0, dict(REST)), (.3, dict(neck=34, head=-20, jaw=36, up=40, fold=.3, z=-.1, pitch=8)), (.8, dict(z=-.75, neck=-10, neckyaw=12, pitch=0, roll=6, up=16, fold=.4, tuck=.3)), (1.1, dict(LYING, z=-1.15)), (1.4, dict(LYING, jaw=8))),
}
LOOPS = {"fly": (fly, 1.0), "glide": (glide, 2.0), "swoop": (swoop, 1.0), "hover": (hover, .8), "idle": (idle, 4.0), "walk": (walk, 1.2)}


# How late each part follows the hips, in seconds: the farther from the body, the later.
LATE = {"neck": .03, "head": .05, "tail": .065, "finger": .04, "point": .09}


def solve(late, found, rest):
    """The place and the turn of every bone. late(s): the numbers as they were s seconds ago, for what follows behind."""
    p = late(0)
    places = {name: head for name, head, _, _ in found}
    ends = {name: tail for name, _, tail, _ in found}
    parents = {name: parent for name, _, _, parent in found}
    turns, pose = {}, {}

    def put(name, own, where=None):
        up = parents[name]
        turns[name] = turns[up] @ own if up in turns else own
        at = where if where is not None else pose[up][0] + turns[up] @ (places[name] - places[up])
        pose[name] = (at, turns[name] @ rest[name])

    def wave(i):
        return math.sin(p["wave"] - i * .75)
    put("hips", turn(p["roll"], "Y") @ turn(p["pitch"], "X"), places["hips"] + V((0, p["y"], p["z"])))
    put("spine", turn(p["neck"] * .04, "X"))
    put("chest", turn(p["neck"] * .06, "X"))
    whole = p
    for i, name in enumerate(("neck", "neck2", "neck3")):
        p = late(LATE["neck"] * i)
        put(name, turn(p["neckyaw"] / 3, "Z") @ turn(p["neck"] * .3 - p["pitch"] * .22, "X"))
    p = late(LATE["head"])
    put("head", turn(p["neckyaw"] * .2, "Z") @ turn(p["head"] - p["neck"] * .45 - p["pitch"] * .2, "X"))
    put("jaw", turn(-whole["jaw"], "X"))
    for i in range(5):
        p = late(LATE["tail"] * (i + 1))
        # the tail looks back: a positive turn raises it
        put("tail_%d" % i, turn(p["tailyaw"] * .4 + 3.0 * (i + 1) * .5 * wave(i), "Z") @ turn(-p["tail"] * .3 + p["pitch"] * .12 - 1.6 * wave(i + 2), "X"))
    p = whole
    for side, s in (("r", 1), ("l", -1)):
        f = p["fold"]
        # over +Y a positive turn takes the right wing down
        put("wing_up_" + side, turn(-s * p["up"], "Y") @ turn(s * (CLOSED["wing_up"] * f + p["sweep"]), "Z") @ turn(-14 * f, "X"))
        put("wing_low_" + side, turn(-s * p["flex"] * .45, "Y") @ turn(s * CLOSED["wing_low"] * f, "Z"))
        for i in range(FINGER_COUNT):
            put("finger_%d_%s" % (i, side), turn(-s * late(LATE["finger"])["flex"] * .55, "Y") @ turn(s * CLOSED["finger_%d" % i] * f, "Z"))
            put("point_%d_%s" % (i, side), turn(-s * late(LATE["point"])["flex"] * .8, "Y") @ turn(-s * 10 * f, "Z"))
        # legs: the foot is on the ground, or hangs from the body
        names = [n + "_" + side for n in LEG_BONES]
        points = [places[n] for n in names] + [ends[names[-1]]]
        body = turns["hips"]
        start = pose["hips"][0] + body @ (points[0] - places["hips"])
        tuck = p["tuck"]
        ground = points[3] + V((0, p["foot" + side], p["lift" + side]))
        hung = start + body @ V((s * .06, -1.02, -.42))
        goal = ground.lerp(hung, tuck)
        lean = turn(p["pitch"] * tuck - 62 * tuck - 45 * p["lift" + side], "X")
        shank = lean @ (points[3] - points[2])
        hint = start + body @ (points[1] - points[0]) + V((0, .4, 0))
        middle, hock = bend(start, goal - shank, (points[1] - points[0]).length, (points[2] - points[1]).length, hint)
        goal = hock + shank
        line_ = [start, middle, hock, goal]
        for i in range(3):
            pose[names[i]] = (line_[i].copy(), turn_to(points[i + 1] - points[i], rest[names[i]], line_[i + 1] - line_[i], body))
        pose[names[3]] = (goal.copy(), turn(p["pitch"] * tuck - 75 * tuck - 30 * p["lift" + side], "X") @ rest[names[3]])
    return pose


def draw_sheet(rig, body, clips):
    """Some moments of each clip, to look at."""
    scene = bpy.context.scene
    folder = os.path.join(HERE, "..", "build", "dragon")
    os.makedirs(folder, exist_ok=True)
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.show_cavity = True
    scene.view_settings.exposure = 2.2
    scene.render.resolution_x, scene.render.resolution_y = 420, 300
    eye = bpy.data.objects.new("Eye", bpy.data.cameras.new("Eye"))
    scene.collection.objects.link(eye)
    scene.camera = eye
    eye.data.lens = 32
    eye.location = (8.2, 7.4, 4.4)
    eye.rotation_euler = (V((0, -.3, 1.6)) - eye.location).to_track_quat("-Z", "Y").to_euler()
    bpy.ops.mesh.primitive_plane_add(size=16)
    for clip, (action, frames) in clips.items():
        rig.animation_data.action = action
        if hasattr(rig.animation_data, "action_slot") and action.slots:
            rig.animation_data.action_slot = action.slots[0]
        for k in range(5):
            scene.frame_set(round((frames - 1) * k / 5) if clip in LOOPS else round((frames - 1) * k / 4))
            scene.render.filepath = os.path.join(folder, "%s_%d.png" % (clip, k))
            bpy.ops.render.render(write_still=True)


def make(has_sheet):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    laid = lay()
    body = build_body(laid)
    found = bones(laid)
    rig = build_rig(found)
    tie(body, rig)
    rest = {b.name: b.matrix_local.to_3x3() for b in rig.data.bones}
    clips = {}
    for name, (make_pose, long) in {**LOOPS, **TIMED}.items():
        count = round(long * FPS)
        around = name in LOOPS
        frames = [solve(lambda s: make_pose(k / FPS - s if around else max(k / FPS - s, 0)), found, rest) for k in range(count + 1)]
        clips[name] = (write(rig, name, frames), len(frames))
    print("WALK %.2f m/s" % (STRIDE / (1.2 * .6)))
    rig.animation_data.action = None
    for b in rig.pose.bones:
        b.matrix_basis = Matrix.Identity(4)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "dragon.glb"), export_format="GLB", export_animation_mode="ACTIONS",
                              export_force_sampling=True, export_optimize_animation_size=False, export_yup=True)
    if has_sheet:
        draw_sheet(rig, body, clips)
    print("MADE dragon")


if __name__ == "__main__":
    make("sheet" in sys.argv)
