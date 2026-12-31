"""Dragão das Cinzas: two legs, and the wings in place of the arms. Skeleton, clips and a provisional body, all ours.

blender -b --factory-startup --python art/dragon.py -- [sheet]

The flight, the landing and the blows are written here as poses in time, because no library has a dragon that flies. The body is a stand-in:
when there is a better one, only build_body changes, and the joints below go to where they are in it. "sheet" also draws the poses in build/dragon.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from animals import OUT, bend, turn_to, write  # noqa: E402

FPS = 30
V = Vector
# Joints in metres: looks to +Y, its right at +X, feet on the ground, wings open.
SPINE = [("hips", (0, -.5, 1.78)), ("spine", (0, .1, 1.88)), ("chest", (0, .75, 1.98)), ("neck", (0, 1.35, 2.12)), ("neck2", (0, 1.9, 2.5)),
         ("neck3", (0, 2.28, 3.0)), ("head", (0, 2.6, 3.4)), ("tip", (0, 3.5, 3.2))]
JAW = ((0, 2.68, 3.3), (0, 3.38, 3.05))
TAIL = [(0, -.5, 1.78), (0, -1.3, 1.72), (0, -2.1, 1.55), (0, -2.9, 1.34), (0, -3.7, 1.18), (0, -4.6, 1.1)]
LEG = [(.42, -.4, 1.68), (.6, .16, 1.12), (.56, -.42, .52), (.56, -.2, .1), (.56, .32, .02)]
LEG_BONES = ["hind_up", "hind_low", "hind_shank", "hind_foot"]
SHOULDER, ELBOW, WRIST = (.4, .85, 2.2), (1.5, .45, 2.3), (2.6, 1.15, 2.34)
FINGERS = [[(3.9, 1.1, 2.34), (5.0, .75, 2.3)], [(3.6, .3, 2.34), (4.5, -.6, 2.3)], [(3.1, -.1, 2.34), (3.5, -1.4, 2.3)], [(2.5, -.2, 2.34), (2.3, -1.7, 2.3)]]
# Turn of each part when the wing closes, in degrees over the plane of the wing.
CLOSED = {"wing_up": -58, "wing_low": 110, "finger_0": -132, "finger_1": -99, "finger_2": -72, "finger_3": -46}

REST = dict(z=0, y=0, pitch=0, roll=0, neck=0, neckyaw=0, head=0, jaw=0, tail=0, tailyaw=0, wave=0, up=6, fold=1, flex=0, sweep=0, tuck=0, footl=0, footr=0, liftl=0, liftr=0)


def turn(degrees, axis):
    return Matrix.Rotation(math.radians(degrees), 3, axis)


def flip(p):
    return V((-p[0], p[1], p[2]))


def bones():
    """name, head, tail, parent."""
    found = [("root", V(), V((0, .3, 0)), None)]
    for i in range(len(SPINE) - 1):
        found.append((SPINE[i][0], V(SPINE[i][1]), V(SPINE[i + 1][1]), SPINE[i - 1][0] if i else "root"))
    found.append(("jaw", V(JAW[0]), V(JAW[1]), "head"))
    for i in range(5):
        found.append(("tail_%d" % i, V(TAIL[i]), V(TAIL[i + 1]), "tail_%d" % (i - 1) if i else "hips"))
    for side, put in (("r", V), ("l", flip)):
        for i, name in enumerate(LEG_BONES):
            found.append((name + "_" + side, put(LEG[i]), put(LEG[i + 1]), LEG_BONES[i - 1] + "_" + side if i else "hips"))
        found.append(("wing_up_" + side, put(SHOULDER), put(ELBOW), "chest"))
        found.append(("wing_low_" + side, put(ELBOW), put(WRIST), "wing_up_" + side))
        for i, (middle, end) in enumerate(FINGERS):
            found.append(("finger_%d_%s" % (i, side), put(WRIST), put(middle), "wing_low_" + side))
            found.append(("point_%d_%s" % (i, side), put(middle), put(end), "finger_%d_%s" % (i, side)))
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


# ---- the stand-in body

class Clay:
    """Gathers corners, faces and the weights of each corner."""
    def __init__(self):
        self.points, self.faces, self.paints, self.weights = [], [], [], []

    def point(self, p, weights):
        self.points.append(V(p))
        self.weights.append(weights)
        return len(self.points) - 1

    def face(self, corners, paint):
        self.faces.append(corners)
        self.paints.append(paint)

    def tube(self, rings, paint, sides=14, up=(0, 0, 1), belly=None):
        """rings: middle, width, height, weights. belly: another paint for the lower part."""
        rows = []
        for i, (middle, wide, high, weights) in enumerate(rings):
            along = (V(rings[min(i + 1, len(rings) - 1)][0]) - V(rings[max(i - 1, 0)][0])).normalized()
            aside = along.cross(V(up)).normalized()
            over = aside.cross(along)
            rows.append([self.point(V(middle) + aside * math.cos(math.tau * k / sides) * wide + over * math.sin(math.tau * k / sides) * high, weights) for k in range(sides)])
        for a, b in zip(rows, rows[1:]):
            for k in range(sides):
                low = belly is not None and math.sin(math.tau * (k + .5) / sides) < -.55
                self.face([a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]], belly if low else paint)
        self.face(rows[0][::-1], paint)
        self.face(rows[-1], paint)

    def horn(self, base, end, thick, bone, paint, bow=(0, 0, 0)):
        rings = []
        for i in range(6):
            t = i / 5
            rings.append((V(base).lerp(V(end), t) + V(bow) * 4 * t * (1 - t), thick * (1 - t) + .004, thick * (1 - t) + .004, {bone: 1}))
        self.tube(rings, paint, 7, (1, 0, 0) if abs((V(end) - V(base)).normalized().x) < .8 else (0, 0, 1))


def chain(joints, names, steps, sizes):
    """Rings along joints. Each one belongs to its bone, and to the neighbour near the joint."""
    rings = []
    last = len(names)
    for i in range(last):
        for k in range(steps + (i == last - 1)):
            t = k / steps
            weights = {names[i]: 1.0}
            if t < .5 and i:
                weights = {names[i]: .5 + t, names[i - 1]: .5 - t}
            elif t > .5 and i < last - 1:
                weights = {names[i]: 1.5 - t, names[i + 1]: t - .5}
            before, a, b, after = (V(joints[max(min(i + d, last), 0)]) for d in (-1, 0, 1, 2))
            p = .5 * ((2 * a) + (b - before) * t + (2 * before - 5 * a + 4 * b - after) * t * t + (3 * a - before - 3 * b + after) * t ** 3)
            at = (i + t) / last * (len(sizes) - 1)
            low = min(int(at), len(sizes) - 2)
            wide, high = (sizes[low][n] + (sizes[low + 1][n] - sizes[low][n]) * (at - low) for n in (0, 1))
            rings.append((p, wide, high, weights))
    return rings


def mix(a, b, t):
    found = {}
    for weights, share in ((a, 1 - t), (b, t)):
        for name, w in weights.items():
            found[name] = found.get(name, 0) + w * share
    return found


def sail(clay, first, second, paint, hollow, across=6):
    """Skin between two lines of the wing. hollow: how much its free edge goes in."""
    rows = []
    for i, ((p, wp), (q, wq)) in enumerate(zip(first, second)):
        share = i / (len(first) - 1)
        row = []
        for k in range(across + 1):
            t = k / across
            bay = 4 * t * (1 - t)
            back = V(first[0][0]).lerp(V(second[0][0]), t)
            place = V(p).lerp(V(q), t)
            place = place.lerp(back, hollow * bay * share) - V((0, 0, .1 * bay * share))
            row.append(clay.point(place, mix(wp, wq, t)))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for k in range(across):
            clay.face([a[k], a[k + 1], b[k + 1], b[k]], paint)


def line(points, names, count=9):
    """count places along points, with the weights of the bones between them."""
    rings = chain(points, names, 4, [(0, 0), (0, 0)])
    found = []
    for i in range(count):
        at = i / (count - 1) * (len(rings) - 1)
        low = min(int(at), len(rings) - 2)
        found.append((rings[low][0].lerp(rings[low + 1][0], at - low), mix(rings[low][3], rings[low + 1][3], at - low)))
    return found


SCALE, BELLY, SKIN, HORN, EMBER = range(5)


def build_body(rig):
    clay = Clay()
    trunk = [p for p in reversed(TAIL[1:])] + [p for _, p in SPINE[:-1]]
    names = ["tail_%d" % i for i in reversed(range(5))] + [n for n, _ in SPINE[:-2]]
    sizes = [(.03, .03), (.08, .08), (.13, .14), (.19, .21), (.28, .31), (.44, .46), (.50, .54), (.55, .62), (.38, .44), (.24, .28), (.19, .22), (.17, .19)]
    clay.tube(chain(trunk, names, 5, sizes), SCALE, 18, belly=BELLY)
    # skull and jaw
    H = {"head": 1}
    clay.tube([((0, 2.42, 3.32), .12, .13, {"head": .5, "neck3": .5}), ((0, 2.6, 3.43), .22, .19, H), ((0, 2.82, 3.46), .24, .19, H), ((0, 3.02, 3.4), .17, .13, H),
               ((0, 3.25, 3.32), .13, .10, H), ((0, 3.45, 3.26), .11, .09, H), ((0, 3.54, 3.22), .05, .05, H)], SCALE, 14)
    J = {"jaw": 1}
    clay.tube([((0, 2.62, 3.25), .15, .07, J), ((0, 2.85, 3.2), .17, .07, J), ((0, 3.15, 3.13), .11, .05, J), ((0, 3.42, 3.1), .08, .04, J), ((0, 3.49, 3.1), .03, .02, J)], SCALE, 12)
    clay.tube([((0, 2.62, 3.31), .10, .03, H), ((0, 2.95, 3.27), .10, .03, H), ((0, 3.1, 3.25), .05, .02, H)], EMBER, 8)
    for s in (1, -1):
        clay.tube([((s * .19, 2.86, 3.52), .035, .03, H), ((s * .205, 2.92, 3.51), .04, .035, H), ((s * .185, 2.98, 3.49), .02, .02, H)], EMBER, 8)
        clay.horn((s * .13, 2.62, 3.56), (s * .42, 1.95, 3.95), .075, "head", HORN, (s * .06, 0, -.1))
        clay.horn((s * .19, 2.6, 3.42), (s * .42, 2.15, 3.42), .05, "head", HORN, (0, 0, -.05))
        clay.horn((s * .14, 2.64, 3.24), (s * .26, 2.36, 3.02), .04, "jaw", HORN)
        for i, y in enumerate((3.42, 3.3, 3.18, 3.06)):
            clay.horn((s * (.075 + i * .012), y, 3.24 + i * .02), (s * (.085 + i * .012), y - .01, 3.10 + i * .025), .017, "head", HORN)
            clay.horn((s * (.055 + i * .014), y - .05, 3.13 + i * .015), (s * (.06 + i * .014), y - .05, 3.23 + i * .015), .014, "jaw", HORN)
    # spikes from the neck to the tail
    ridge = chain(trunk, names, 5, sizes)
    for i in range(4, len(ridge) - 1, 2):
        middle, _, high, weights = ridge[i]
        along = (ridge[min(i + 1, len(ridge) - 1)][0] - ridge[i - 1][0]).normalized()
        over = V((1, 0, 0)).cross(along).normalized()
        size = .10 + high * .42
        bone = max(weights, key=weights.get)
        clay.horn(middle + over * high * .86, middle + over * (high + size) - along * size * .9, .035 + high * .07, bone, HORN)
    for side, put in (("r", V), ("l", flip)):
        leg = [put(p) for p in LEG]
        clay.tube(chain(leg, [n + "_" + side for n in LEG_BONES], 5, [(.26, .30), (.24, .27), (.17, .18), (.11, .12), (.09, .09), (.08, .08), (.09, .08), (.12, .07), (.05, .03)]), SCALE, 12, (1, 0, 0))
        foot = {"hind_foot_" + side: 1}
        for x, y in ((-.16, .52), (0, .62), (.16, .52), (.02, -.5)):
            from_, to = put((.56 + x * .3, -.05 if y > 0 else -.2, .09)), put((.56 + x, y, .05))
            clay.tube([(from_, .06, .05, foot), (from_.lerp(to, .5) + V((0, 0, .03)), .05, .05, foot), (to, .035, .035, foot)], SCALE, 8)
            clay.horn(to, to + (to - from_).normalized() * .16 - V((0, 0, .05)), .035, "hind_foot_" + side, HORN)
        arm = [put(SHOULDER), put(ELBOW), put(WRIST)]
        arm_names = ["wing_up_" + side, "wing_low_" + side]
        clay.tube([(put((.12, .8, 2.15)), .2, .2, {"chest": 1})] + chain(arm, arm_names, 5, [(.17, .19), (.11, .12), (.09, .09), (.07, .07), (.075, .075)]), SCALE, 12)
        clay.horn(arm[2], arm[2] + V((0, .42, .06)), .05, arm_names[1], HORN, (0, 0, .05))
        lines = []
        for i, (middle, end) in enumerate(FINGERS):
            pair = ["finger_%d_%s" % (i, side), "point_%d_%s" % (i, side)]
            clay.tube(chain([put(WRIST), put(middle), put(end)], pair, 5, [(.055, .055), (.035, .035), (.012, .012)]), SCALE, 7)
            lines.append(line([put(WRIST), put(middle), put(end)], pair))
        for a, b in zip(lines, lines[1:]):
            sail(clay, a, b, SKIN, .30)
        # from the last finger to the flank
        flank = [({"chest": 1}, (.42, .5, 2.1)), ({"spine": 1}, (.47, 0, 1.98)), ({"hips": 1}, (.42, -.75, 1.82))]
        inner = []
        for i in range(9):
            at = i / 8
            root = put(ELBOW)
            end = put(flank[2][1])
            inner.append((root.lerp(end, at), mix({arm_names[0]: .5, arm_names[1]: .5}, flank[2][0], at)))
        sail(clay, lines[3], inner, SKIN, .22)
        low = []
        for i in range(9):
            at = i / 8 * 2
            k = min(int(at), 1)
            low.append((put(flank[k][1]).lerp(put(flank[k + 1][1]), at - k), mix(flank[k][0], flank[k + 1][0], at - k)))
        sail(clay, inner, low, SKIN, 0)
        # the small one ahead of the arm
        front = line([put(SHOULDER), put(WRIST)], [arm_names[0]])
        front = [(p + V((0, .1, 0)), mix({arm_names[0]: 1}, {arm_names[1]: 1}, i / 8)) for i, (p, _) in enumerate(front)]
        sail(clay, line(arm, arm_names), front, SKIN, 0, 3)
    mesh = bpy.data.meshes.new("Body")
    mesh.from_pydata(clay.points, [], clay.faces)
    looks = [("scale", (.028, .026, .028), .58, 0), ("belly", (.10, .055, .035), .7, 0), ("wing_skin", (.075, .022, .018), .75, 0), ("horn", (.30, .20, .085), .42, .35), ("glow", (1, .28, .04), 1, 0)]
    for name, color, rough, metal in looks:
        paint = bpy.data.materials.new(name)
        paint.use_nodes = True
        shade = next(n for n in paint.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        shade.inputs["Base Color"].default_value = (*color, 1)
        shade.inputs["Roughness"].default_value = rough
        shade.inputs["Metallic"].default_value = metal
        paint.diffuse_color = (*color, 1)
        if name == "glow":
            shade.inputs["Emission Color"].default_value = (*color, 1)
            shade.inputs["Emission Strength"].default_value = 3
        paint.use_backface_culling = name != "wing_skin"
        mesh.materials.append(paint)
    mesh.polygons.foreach_set("material_index", clay.paints)
    mesh.polygons.foreach_set("use_smooth", [True] * len(clay.paints))
    body = bpy.data.objects.new("Body", mesh)
    bpy.context.scene.collection.objects.link(body)
    groups = {b.name: body.vertex_groups.new(name=b.name) for b in rig.data.bones if b.use_deform}
    for i, weights in enumerate(clay.weights):
        most = sorted(weights.items(), key=lambda w: -w[1])[:4]
        whole = sum(w for _, w in most)
        for name, w in most:
            groups[name].add([i], w / whole, "REPLACE")
    body.parent = rig
    body.modifiers.new("Rig", "ARMATURE").object = rig
    print("BODY triangles", sum(len(f) - 2 for f in clay.faces))
    return body


# ---- the clips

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
    return {**REST, "footl": fl, "liftl": ll, "footr": fr, "liftr": lr, "z": -.06 + .03 * math.cos(2 * p), "roll": 3 * math.sin(p), "neck": -10 + 2 * math.sin(2 * p), "head": 5, "tailyaw": 5 * math.sin(p), "wave": p, "up": 6}


LYING = dict(z=-1.12, pitch=-3, roll=14, neck=-62, head=34, neckyaw=20, jaw=14, tail=6, tailyaw=16, up=-4, fold=.45, flex=-6, tuck=.55)
TIMED = {
    # second 0.75 is the touch of the feet
    "land": keys((0, dict(AIR, up=30, pitch=20)), (.22, dict(pitch=38, up=-25, tuck=.4, tail=-20, neck=-34)), (.42, dict(up=46, fold=.2)), (.62, dict(up=-16, fold=0, tuck=0, pitch=26)),
                 (.8, dict(z=-.34, pitch=4, up=20, tail=0, neck=-10, head=0)), (1.1, dict(z=0, up=38, fold=.5, pitch=0, neck=0)), (1.5, dict(REST))),
    "takeoff": keys((0, dict(REST)), (.38, dict(z=-.42, up=52, fold=.1, neck=-20, pitch=8)), (.62, dict(z=.25, up=-34, fold=0, flex=16, pitch=26, tuck=.1, tail=-14)), (.95, dict(up=46, fold=.25, flex=-10, tuck=.7, z=.1)),
                    (1.2, dict(AIR, up=-30, fold=0, flex=14, pitch=12, z=.1)), (1.5, dict(AIR, up=48, flex=0, pitch=0, z=-.17))),
    "attack_bite": keys((0, dict(REST)), (.5, dict(neck=34, head=-30, y=-.25, jaw=6, up=16, fold=.85)), (.62, dict(neck=36, jaw=40)), (.78, dict(neck=-58, head=26, y=.35, z=-.2, jaw=42)), (.86, dict(jaw=0, neck=-62)),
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


def solve(p, found, rest):
    """The place and the turn of every bone for one set of numbers."""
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
    for i, name in enumerate(("neck", "neck2", "neck3")):
        put(name, turn(p["neckyaw"] / 3, "Z") @ turn(p["neck"] * .3 - p["pitch"] * .22, "X"))
    put("head", turn(p["neckyaw"] * .2, "Z") @ turn(p["head"] - p["neck"] * .45 - p["pitch"] * .2, "X"))
    put("jaw", turn(-p["jaw"], "X"))
    for i in range(5):
        # the tail looks back: a positive turn raises it
        put("tail_%d" % i, turn(p["tailyaw"] * .4 + 3.0 * (i + 1) * .5 * wave(i), "Z") @ turn(-p["tail"] * .3 + p["pitch"] * .12 - 1.6 * wave(i + 2), "X"))
    for side, s in (("r", 1), ("l", -1)):
        f = p["fold"]
        # over +Y a positive turn takes the right wing down
        put("wing_up_" + side, turn(-s * p["up"], "Y") @ turn(s * (CLOSED["wing_up"] * f + p["sweep"]), "Z") @ turn(-14 * f, "X"))
        put("wing_low_" + side, turn(-s * p["flex"] * .45, "Y") @ turn(s * CLOSED["wing_low"] * f, "Z"))
        for i in range(4):
            put("finger_%d_%s" % (i, side), turn(-s * p["flex"] * .55, "Y") @ turn(s * CLOSED["finger_%d" % i] * f, "Z"))
            put("point_%d_%s" % (i, side), turn(-s * p["flex"] * .8, "Y") @ turn(-s * 10 * f, "Z"))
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
    scene.display.shading.color_type = "MATERIAL"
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
    found = bones()
    rig = build_rig(found)
    body = build_body(rig)
    rest = {b.name: b.matrix_local.to_3x3() for b in rig.data.bones}
    clips = {}
    for name, (make_pose, long) in {**LOOPS, **TIMED}.items():
        count = round(long * FPS)
        frames = [solve(make_pose(k / FPS), found, rest) for k in range(count + 1)]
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
