"""The two shapeshifters of the lobby: bones, weights and clips for the still models that came from Tripo (smith_v1.glb, trader_v1.glb).
Usage: blender -b --factory-startup --python art/folk.py -- <smith|trader> [look <folder> <clip:second,...> [front|side|back|three|hand_r|hand_l]]
Writes assets/models/<name>.glb. They look to -Y in Blender (to +Z in Godot); the right hand is at -X."""
import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector as V

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ARGS = sys.argv[sys.argv.index("--") + 1:]
WHO = ARGS[0]
FPS = 30

# Joints as measured in the model before it is centred. Name: (parent, head). A chain ends where ENDS says.
SMITH = {
    "height": 1.75, "faces": 70000, "shift": V((0.0, 0.20, 0.0)),
    "joints": {
        "hips": (None, (0, -0.13, 0.78)), "spine": ("hips", (0, -0.12, 0.95)), "chest": ("spine", (0, -0.12, 1.14)), "head": ("chest", (0, -0.28, 1.40)),
        "arm_r": ("chest", (-0.37, -0.10, 1.23)), "fore_r": ("arm_r", (-0.585, -0.15, 0.98)), "hand_r": ("fore_r", (-0.73, -0.32, 0.79)),
        "curl_r": ("hand_r", (-0.765, -0.38, 0.665)), "tip_r": ("curl_r", (-0.765, -0.40, 0.585)), "thumb_r": ("hand_r", (-0.66, -0.36, 0.70)),
        "arm_l": ("chest", (0.37, -0.10, 1.23)), "fore_l": ("arm_l", (0.60, -0.15, 0.98)), "hand_l": ("fore_l", (0.73, -0.32, 0.79)),
        "curl_l": ("hand_l", (0.775, -0.38, 0.665)), "tip_l": ("curl_l", (0.775, -0.40, 0.585)), "thumb_l": ("hand_l", (0.65, -0.36, 0.70)),
        "leg_r": ("hips", (-0.30, -0.20, 0.72)), "shin_r": ("leg_r", (-0.40, -0.36, 0.47)), "foot_r": ("shin_r", (-0.405, -0.375, 0.06)),
        "leg_l": ("hips", (0.30, -0.12, 0.72)), "shin_l": ("leg_l", (0.37, -0.19, 0.47)), "foot_l": ("shin_l", (0.32, -0.13, 0.16)),
        "tail_1": ("hips", (0.02, 0.15, 0.72)), "tail_2": ("tail_1", (0.18, 0.37, 0.60)), "tail_3": ("tail_2", (0.45, 0.55, 0.42)), "tail_4": ("tail_3", (0.74, 0.62, 0.32)), "tail_5": ("tail_4", (0.87, 0.50, 0.20)),
    },
    "ends": {"head": (0, -0.45, 1.62), "tip_r": (-0.765, -0.40, 0.50), "tip_l": (0.775, -0.40, 0.50), "thumb_r": (-0.63, -0.38, 0.58), "thumb_l": (0.62, -0.38, 0.58),
             "foot_r": (-0.405, -0.38, 0.0), "foot_l": (0.33, -0.45, 0.04), "tail_5": (0.82, 0.36, 0.07)},
}
TRADER = {
    "height": 1.60, "faces": 60000, "shift": V((-0.118, 0.17, 0.0)),
    "joints": {
        "hips": (None, (0.118, -0.19, 0.68)), "spine": ("hips", (0.118, -0.19, 0.84)), "chest": ("spine", (0.118, -0.18, 0.97)), "neck": ("chest", (0.118, -0.15, 1.12)), "head": ("neck", (0.118, -0.21, 1.32)),
        "arm_r": ("chest", (-0.037, -0.14, 1.02)), "fore_r": ("arm_r", (-0.213, -0.17, 0.82)), "hand_r": ("fore_r", (-0.337, -0.27, 0.69)),
        "curl_r": ("hand_r", (-0.385, -0.31, 0.595)), "tip_r": ("curl_r", (-0.38, -0.325, 0.545)), "thumb_r": ("hand_r", (-0.305, -0.30, 0.63)),
        "arm_l": ("chest", (0.285, -0.14, 1.02)), "fore_l": ("arm_l", (0.45, -0.17, 0.85)), "hand_l": ("fore_l", (0.557, -0.27, 0.71)),
        "curl_l": ("hand_l", (0.62, -0.31, 0.605)), "tip_l": ("curl_l", (0.622, -0.325, 0.555)), "thumb_l": ("hand_l", (0.53, -0.30, 0.65)),
        "leg_r": ("hips", (-0.027, -0.20, 0.56)), "shin_r": ("leg_r", (-0.05, -0.25, 0.40)), "foot_r": ("shin_r", (-0.06, -0.075, 0.253)),
        "leg_l": ("hips", (0.263, -0.20, 0.56)), "shin_l": ("leg_l", (0.284, -0.25, 0.40)), "foot_l": ("shin_l", (0.273, -0.075, 0.253)),
        "tail_1": ("hips", (0.10, -0.02, 0.56)), "tail_2": ("tail_1", (-0.11, 0.16, 0.36)), "tail_3": ("tail_2", (-0.31, 0.28, 0.24)), "tail_4": ("tail_3", (-0.50, 0.31, 0.22)), "tail_5": ("tail_4", (-0.63, 0.40, 0.37)),
        "cape": ("chest", (0.118, -0.03, 0.92)),
    },
    "ends": {"head": (0.118, -0.42, 1.36), "tip_r": (-0.375, -0.33, 0.49), "tip_l": (0.625, -0.33, 0.50), "thumb_r": (-0.29, -0.32, 0.55), "thumb_l": (0.515, -0.32, 0.57),
             "foot_r": (-0.12, -0.25, 0.06), "foot_l": (0.346, -0.25, 0.06), "tail_5": (-0.46, 0.49, 0.47), "cape": (0.118, 0.02, 0.50)},
}
DATA = {"smith": SMITH, "trader": TRADER}[WHO]


def turn(x=0.0, y=0.0, z=0.0):
    """Degrees around the axes of the model."""
    return (Matrix.Rotation(math.radians(z), 3, "Z") @ Matrix.Rotation(math.radians(y), 3, "Y") @ Matrix.Rotation(math.radians(x), 3, "X")).to_quaternion()


def step(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


# --- the still body, on the ground and with the feet at the middle -------------------------------------------------------------------------
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = FPS
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "tripo", WHO + "_v1.glb"))
body = next(o for o in bpy.data.objects if o.type == "MESH")
world = body.matrix_world.copy()
body.parent = None
body.data.transform(world)
body.matrix_world = Matrix.Identity(4)
for ob in list(bpy.data.objects):
    if ob != body:
        bpy.data.objects.remove(ob)
body.name = WHO.capitalize()
body.data.name = body.name
body.data.transform(Matrix.Rotation(math.radians(-90), 4, "Z"))
heights = [v.co.z for v in body.data.vertices]
body.data.transform(Matrix.Translation(DATA["shift"]) @ Matrix.Scale(DATA["height"] / (max(heights) - min(heights)), 4) @ Matrix.Translation((0, 0, -min(heights))))
bpy.context.view_layer.objects.active = body
body.select_set(True)
thin = body.modifiers.new("Thin", "DECIMATE")
thin.ratio = DATA["faces"] / len(body.data.polygons)
bpy.ops.object.modifier_apply(modifier="Thin")
for image in list(bpy.data.images):
    image.name = "%s_%s" % (WHO, image.name.split("_")[0])
for sheet in body.data.materials:
    sheet.name = body.name

# --- bones --------------------------------------------------------------------------------------------------------------------------------
AT = {name: V(head) + DATA["shift"] for name, (_parent, head) in DATA["joints"].items()}
PARENT = {name: parent for name, (parent, _head) in DATA["joints"].items()}
NEXT = {"hips": "spine", "spine": "chest", "chest": "neck" if "neck" in AT else "head", "neck": "head"}
for s in "rl":
    NEXT.update({"arm_" + s: "fore_" + s, "fore_" + s: "hand_" + s, "hand_" + s: "curl_" + s, "curl_" + s: "tip_" + s, "leg_" + s: "shin_" + s, "shin_" + s: "foot_" + s})
for i in range(1, 5):
    NEXT["tail_%d" % i] = "tail_%d" % (i + 1)
arm = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for name in AT:
    bone = arm.data.edit_bones.new(name)
    bone.head = AT[name]
    bone.tail = AT[NEXT[name]] if name in NEXT else V(DATA["ends"][name]) + DATA["shift"]
    bone.parent = arm.data.edit_bones[PARENT[name]] if PARENT[name] else None
bpy.ops.object.mode_set(mode="OBJECT")
REST = {b.name: b.matrix_local.copy() for b in arm.data.bones}

# --- weights: solved on a closed copy, which the thin faces of the model would not allow, and brought back ---------------------------------
proxy = body.copy()
proxy.data = body.data.copy()
bpy.context.collection.objects.link(proxy)
bpy.ops.object.select_all(action="DESELECT")
proxy.select_set(True)
bpy.context.view_layer.objects.active = proxy
whole = proxy.modifiers.new("Whole", "REMESH")
whole.mode = "VOXEL"
whole.voxel_size = 0.011
bpy.ops.object.modifier_apply(modifier="Whole")
thin = proxy.modifiers.new("Thin", "DECIMATE")
thin.ratio = min(1.0, 40000 / len(proxy.data.polygons))
bpy.ops.object.modifier_apply(modifier="Thin")
# only the outer skin, without the closed pockets inside, and ten times larger: the solver gives up on small bodies
import bmesh
bm = bmesh.new()
bm.from_mesh(proxy.data)
left, shells = set(bm.verts), []
while left:
    shell, edge = set(), [left.pop()]
    while edge:
        v = edge.pop()
        shell.add(v)
        for e in v.link_edges:
            w = e.other_vert(v)
            if w in left:
                left.discard(w)
                edge.append(w)
    shells.append(shell)
shells.sort(key=len, reverse=True)
print("SHELLS", [len(s) for s in shells[:8]])
bmesh.ops.delete(bm, geom=[v for s in shells[1:] for v in s], context="VERTS")
bm.to_mesh(proxy.data)
bm.free()
BIG = 10.0
proxy.data.transform(Matrix.Scale(BIG, 4))
arm.data.transform(Matrix.Scale(BIG, 4))
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
proxy.data.transform(Matrix.Scale(1 / BIG, 4))
arm.data.transform(Matrix.Scale(1 / BIG, 4))
print("PROXY", len(proxy.data.vertices), "without bone:", sum(1 for v in proxy.data.vertices if not v.groups))
groups = {name: body.vertex_groups.new(name=name) for name in AT}
from mathutils.kdtree import KDTree
near = KDTree(len(proxy.data.vertices))
for v in proxy.data.vertices:
    near.insert(v.co, v.index)
near.balance()
of_proxy = {g.index: g.name for g in proxy.vertex_groups}
solved = [{of_proxy[g.group]: g.weight for g in v.groups} for v in proxy.data.vertices]
sheet_of = []
for v in body.data.vertices:
    share = {}
    for _at, index, far in near.find_n(v.co, 4):
        for name, value in solved[index].items():
            share[name] = share.get(name, 0.0) + value / (far + 0.002)
    total = sum(share.values()) or 1.0
    sheet_of.append({k: w / total for k, w in share.items()})
bpy.data.objects.remove(proxy)


def colours():
    """The color of the model at each vertex."""
    import numpy as np
    image = next(i for i in bpy.data.images if "Color" in i.name)
    wide, high = image.size
    pixels = np.empty(wide * high * 4, "f")
    image.pixels.foreach_get(pixels)
    pixels = pixels.reshape(high, wide, 4)
    out = {}
    uv = body.data.uv_layers.active.data
    for loop in body.data.loops:
        u, v = uv[loop.index].uv
        out.setdefault(loop.vertex_index, pixels[min(int((v % 1) * high), high - 1), min(int((u % 1) * wide), wide - 1), :3])
    return out


def correct(index, p, share, colour):
    """What the solver cannot know: the horns and the beard are of the head, the apron hangs from the belt, the cape from the shoulders."""
    if WHO == "smith":
        q = p - DATA["shift"]
        beard = max(step(-0.47, -0.51, q.y) * step(1.20, 1.24, q.z), step(0.27, 0.33, abs(q.x)) * step(1.42, 1.47, q.z))
        share = {k: w * (1 - beard) for k, w in share.items()}
        share["head"] = share.get("head", 0.0) + beard
        # the tongs and the apron do not bend with the thighs
        front = step(-0.33, -0.40, q.y) * step(0.36, 0.30, abs(q.x)) * step(0.25, 0.30, q.z) * step(1.0, 0.9, q.z)
        legs = sum(w for k, w in share.items() if k[:4] in ("leg_", "shin", "foot"))
        if legs * front > 0:
            share = {k: w * (1 - front) if k[:4] in ("leg_", "shin", "foot") else w for k, w in share.items()}
            share["hips"] = share.get("hips", 0.0) + legs * front
    else:
        purple = colour
        q = p - DATA["shift"]
        hang = purple * step(0.98, 0.70, q.z) * step(0.95, 0.90, q.z) if q.z < 0.95 and q.z > 0.38 else 0.0
        if hang > 0:
            share = {k: w * (1 - hang) for k, w in share.items()}
            share["cape"] = share.get("cape", 0.0) + hang
        elif share.get("cape", 0.0) > 0 and purple < 0.5:
            moved = share.pop("cape")
            share["chest"] = share.get("chest", 0.0) + moved
    return share


colour_at = {}
if WHO == "trader":
    # how much of cloth there is around each point, so that no thread of the cape is left behind
    paint = {i: step(0.02, 0.05, c[2] - c[1]) * step(0.03, 0.08, c[0] - c[1]) for i, c in colours().items()}
    cloth = KDTree(len(paint))
    for i, much in paint.items():
        cloth.insert(body.data.vertices[i].co, i)
    cloth.balance()
    for v in body.data.vertices:
        around = [paint[i] for _at, i, _far in cloth.find_n(v.co, 24)]
        colour_at[v.index] = step(0.25, 0.55, sum(around) / len(around))
for v in body.data.vertices:
    share = correct(v.index, v.co, sheet_of[v.index], colour_at.get(v.index, 0.0))
    best = sorted(((k, w) for k, w in share.items() if w > 0.01), key=lambda kv: -kv[1])[:4] or [("hips", 1.0)]
    total = sum(w for _k, w in best)
    for name, value in best:
        groups[name].add([v.index], value / total, "REPLACE")
body.parent = arm
body.modifiers.new("Rig", "ARMATURE").object = arm


# --- poses --------------------------------------------------------------------------------------------------------------------------------
class Line:
    """A smooth line through the keys that never goes past them. Loops when the last key repeats the first."""
    def __init__(self, *keys):
        self.keys = keys

    def at(self, t):
        keys = self.keys
        if t <= keys[0][0] or len(keys) == 1:
            return keys[0][1]
        for (a, one, *_), (b, two, *how) in zip(keys, keys[1:]):
            if t <= b:
                s = (t - a) / (b - a)
                # "hit": it arrives at full speed, as a blow does
                s = s ** 2.2 if how else s * s * (3 - 2 * s)
                if isinstance(one, Quaternion):
                    return one.slerp(two, s)
                return one.lerp(two, s) if isinstance(one, V) else one + (two - one) * s
        return keys[-1][1]


def about(point, q):
    return Matrix.Translation(point) @ q.to_matrix().to_4x4() @ Matrix.Translation(-point)


def limb(made, chain, goal, bend, facing, twist=0.0):
    """Two bones from the joint of the first to the goal; the last one turns as asked. At rest it gives back the rest."""
    one, two, end = chain
    root = made[PARENT[one]] @ AT[one]
    a, b = (AT[two] - AT[one]).length, (AT[end] - AT[two]).length
    way = goal - root
    far = min(max(way.length, abs(a - b) * 1.02), (a + b) * 0.998)
    short = way.length - far
    way.normalize()
    goal = root + way * far
    out = (bend - way * bend.dot(way)).normalized()
    along = (a * a - b * b + far * far) / (2 * far)
    joint = root + way * along + out * math.sqrt(max(a * a - along * along, 0.0))

    def axes(line, side):
        line = line.normalized()
        side = (side - line * side.dot(line)).normalized()
        return Matrix((line, side, line.cross(side))).transposed()
    rest_side = (AT[two] - AT[one]).cross(AT[end] - AT[two])
    side = (joint - root).cross(goal - joint)
    first = axes(joint - root, side) @ axes(AT[two] - AT[one], rest_side).transposed()
    second = axes(goal - joint, side) @ axes(AT[end] - AT[two], rest_side).transposed()
    if twist:
        left = (second.transposed() @ facing.to_matrix()).to_quaternion()
        line = (AT[end] - AT[two]).normalized()
        angle = 2 * math.atan2(V((left.x, left.y, left.z)).dot(line), left.w)
        angle = (angle + math.pi) % math.tau - math.pi
        second = second @ Matrix.Rotation(angle * twist, 3, line)
    made[one] = Matrix.Translation(root) @ first.to_4x4() @ Matrix.Translation(-AT[one])
    made[two] = Matrix.Translation(joint) @ second.to_4x4() @ Matrix.Translation(-AT[two])
    made[end] = Matrix.Translation(goal) @ facing.to_matrix().to_4x4() @ Matrix.Translation(-AT[end])
    return max(short, 0.0)


STRAIN = {}


def build(hips_at, turns, hands, knees=None):
    """turns: name -> turn inside of the parent. hands: side -> (place of the wrist, turn of the hand, to where the elbow points)."""
    made = {}
    for name in AT:
        if name in made:
            continue
        if name[:4] in ("arm_", "leg_"):
            s = name[-1]
            if name[0] == "a":
                goal, facing, bend = hands[s]
                much = limb(made, (name, "fore_" + s, "hand_" + s), goal, bend, facing, 0.5)
            else:
                rest_way = (AT["foot_" + s] - AT[name]).normalized()
                off = AT["shin_" + s] - AT[name]
                much = limb(made, (name, "shin_" + s, "foot_" + s), AT["foot_" + s], off - rest_way * off.dot(rest_way), Quaternion())
            STRAIN[name] = max(STRAIN.get(name, 0.0), much)
            continue
        if name == "hips":
            made[name] = Matrix.Translation(hips_at) @ about(AT[name], turns.get(name, Quaternion()))
        else:
            made[name] = made[PARENT[name]] @ about(AT[name], turns.get(name, Quaternion()))
    return made


def write(made, frame=None):
    for name in AT:
        parent = PARENT[name]
        above = made[parent] @ REST[parent] if parent else Matrix.Identity(4)
        still = (REST[parent].inverted() if parent else Matrix.Identity(4)) @ REST[name]
        basis = still.inverted() @ above.inverted() @ made[name] @ REST[name]
        bone = arm.pose.bones[name]
        bone.rotation_mode = "QUATERNION"
        quat = basis.to_quaternion()
        if frame is not None and bone.rotation_quaternion.dot(quat) < 0:
            quat.negate()
        bone.rotation_quaternion = quat
        bone.location = basis.translation if name == "hips" else (0, 0, 0)
        if frame is not None:
            bone.keyframe_insert("rotation_quaternion", frame=frame)
            if name == "hips":
                bone.keyframe_insert("location", frame=frame)


def wave(t, seconds, times=1, late=0.0):
    return math.sin(math.tau * (t / seconds * times - late))


def tail(t, seconds, much, times=1):
    return {"tail_%d" % i: turn(z=much * (0.5 + 0.25 * i) * wave(t, seconds, times, 0.09 * i), x=much * 0.25 * wave(t, seconds, times * 2, 0.07 * i)) for i in range(1, 6)}


import folk_moves
CLIPS, PROPS = folk_moves.make(WHO, globals())

if "look" in ARGS:
    at = ARGS.index("look")
    folk_moves.look(globals(), CLIPS, PROPS, ARGS[at + 1], ARGS[at + 2], ARGS[at + 3] if len(ARGS) > at + 3 else "front")
    sys.exit()

arm.animation_data_create()
for clip, (seconds, pose_at) in CLIPS.items():
    action = bpy.data.actions.new(clip)
    action.use_fake_user = True
    arm.animation_data.action = action
    STRAIN.clear()
    for f in range(round(seconds * FPS) + 1):
        write(pose_at(f / FPS), f)
    print("CLIP", clip, seconds, "out of reach:", {k: round(w, 3) for k, w in STRAIN.items() if w > 0.002})
arm.animation_data.action = None
for bone in arm.pose.bones:
    bone.matrix_basis = Matrix.Identity(4)
for name, thing in PROPS.items():
    # what the hands hold is still and follows its bone
    for group in AT:
        if group == thing["bone"]:
            thing.vertex_groups.new(name=group).add(range(len(thing.data.vertices)), 1.0, "REPLACE")
    thing.parent = arm
    thing.modifiers.new("Rig", "ARMATURE").object = arm
bpy.ops.object.select_all(action="DESELECT")
for ob in [arm, body, *PROPS.values()]:
    ob.select_set(True)
OUT = os.path.join(os.path.dirname(HERE), "assets", "models", WHO + ".glb")
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=False,
                          export_optimize_animation_size=False, export_image_format="AUTO", export_yup=True, export_def_bones=False)
print("FOLK_DONE", OUT, os.path.getsize(OUT))
