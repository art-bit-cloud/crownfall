"""Clips of getting up from the floor, on the back and on the front, for every body with our bones.
Authored by hand: keys on the main poses, one smooth curve through them, the lowest part always touches the floor and
the right foot does not slide after it is planted. Writes assets/models/get_up.glb and art/get_up.blend.
Usage: blender --background --factory-startup --python art/get_up.py
Angles as in motion.py: a positive x swings a limb forward and leans the trunk back."""
import math
import os

import bpy
from mathutils import Euler, Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
BONES = [("root", None, (0, 0, 0)), ("hips", "root", (0, -0.05, 0.94)), ("spine", "hips", (0, -0.09, 1.18)), ("head", "spine", (0, -0.06, 1.57))]
for side, s in (("r", 1), ("l", -1)):
    BONES += [("arm_" + side, "spine", (0.24 * s, -0.08, 1.47)), ("fore_" + side, "arm_" + side, (0.28 * s, -0.08, 1.23)), ("hand_" + side, "fore_" + side, (0.28 * s, -0.06, 0.86)),
              ("leg_" + side, "hips", (0.15 * s, -0.05, 0.94)), ("shin_" + side, "leg_" + side, (0.16 * s, -0.05, 0.58)), ("foot_" + side, "shin_" + side, (0.16 * s, -0.07, 0.14))]
AT = {n: Vector(p) for n, _, p in BONES}
PARENT = {n: p for n, p, _ in BONES}
# what touches the floor: bone, place in the standing body, radius
TOUCH = [("hips", (0, -0.17, 0.98), 0.03), ("hips", (0, 0.07, 0.98), 0.03), ("spine", (0, -0.20, 1.42), 0.03), ("spine", (0, 0.05, 1.40), 0.04), ("head", (0, -0.13, 1.72), 0.03), ("head", (0, 0.06, 1.70), 0.03)]
for side, s in (("r", 1), ("l", -1)):
    TOUCH += [("fore_" + side, AT["fore_" + side], 0.05), ("hand_" + side, (0.28 * s, -0.05, 0.78), 0.04), ("shin_" + side, AT["shin_" + side] + Vector((0, 0.02, 0)), 0.06),
              ("foot_" + side, (0.16 * s, -0.16, 0.03), 0.03), ("foot_" + side, (0.16 * s, 0.12, 0.03), 0.03)]
GUARD = {"hips": (0, 0, 0), "spine": (-14, 0, 0), "head": (10, 0, 0), "arm_r": (25, 18, 0), "fore_r": (60, 0, 0), "arm_l": (45, -14, 0), "fore_l": (55, 0, 0),
         "leg_r": (0, 0, 0), "shin_r": (0, 0, 0), "foot_r": (0, 0, 0), "leg_l": (0, 0, 0), "shin_l": (0, 0, 0), "foot_l": (0, 0, 0)}

BACK = {
    0: {"hips": (89, 0, 0), "spine": (-3, 0, 0), "head": (-4, 0, 8), "arm_r": (4, 34, 0), "fore_r": (18, 0, 0), "arm_l": (4, -38, 0), "fore_l": (14, 0, 0), "leg_r": (2, 7, 0), "shin_r": (-6, 0, 0), "foot_r": (-22, 0, 0), "leg_l": (4, -9, 0), "shin_l": (-10, 0, 0), "foot_l": (-22, 0, 0)},
    8: {"hips": (88, 0, 0), "spine": (-14, 0, 0), "head": (-26, 0, 4), "arm_r": (-12, 40, 0), "fore_r": (34, 0, 0), "arm_l": (-14, -42, 0), "fore_l": (30, 0, 0), "leg_r": (22, 7, 0), "shin_r": (-48, 0, 0), "foot_r": (-8, 0, 0)},
    20: {"hips": (56, 0, -8), "spine": (-34, 0, -6), "head": (-22, 0, 4), "arm_r": (30, 26, 0), "fore_r": (50, 0, 0), "arm_l": (-46, -30, 0), "fore_l": (16, 0, 0), "leg_r": (72, 8, 0), "shin_r": (-112, 0, 0), "foot_r": (-10, 0, 0), "leg_l": (50, -14, 0), "shin_l": (-88, 0, 0), "foot_l": (-10, 0, 0)},
    32: {"hips": (10, 0, -10), "spine": (-44, 0, -6), "head": (6, 0, 4), "arm_r": (48, 20, 0), "fore_r": (46, 0, 0), "arm_l": (-28, -26, 0), "fore_l": (20, 0, 0), "leg_r": (92, 8, 0), "shin_r": (-116, 0, 0), "foot_r": (14, 0, 0), "leg_l": (46, -16, 0), "shin_l": (-118, 0, 0), "foot_l": (-6, 0, 0)},
    43: {"hips": (-22, 0, -6), "spine": (-38, 0, -4), "head": (26, 0, 4), "arm_r": (40, 20, 0), "fore_r": (44, 0, 0), "arm_l": (34, -22, 0), "fore_l": (34, 0, 0), "leg_r": (80, 6, 0), "shin_r": (-76, 0, 0), "foot_r": (18, 0, 0), "leg_l": (22, -8, 0), "shin_l": (-62, 0, 0), "foot_l": (10, 0, 0)},
    54: {"hips": (-5, 0, 0), "spine": (-22, 0, 0), "head": (16, 0, 0), "arm_r": (22, 20, 0), "fore_r": (52, 0, 0), "arm_l": (40, -17, 0), "fore_l": (46, 0, 0), "leg_r": (18, 2, 0), "shin_r": (-20, 0, 0), "foot_r": (7, 0, 0), "leg_l": (6, -2, 0), "shin_l": (-14, 0, 0), "foot_l": (8, 0, 0)},
    62: GUARD}
FRONT = {
    0: {"hips": (-89, 0, 0), "spine": (2, 0, 0), "head": (14, 0, 30), "arm_r": (-4, 46, 0), "fore_r": (10, 0, 0), "arm_l": (-6, -50, 0), "fore_l": (12, 0, 0), "leg_r": (0, 6, 0), "shin_r": (-6, 0, 0), "foot_r": (-62, 0, 0), "leg_l": (0, -8, 0), "shin_l": (-8, 0, 0), "foot_l": (-62, 0, 0)},
    10: {"hips": (-86, 0, 0), "spine": (24, 0, 0), "head": (22, 0, 10), "arm_r": (10, 40, 0), "fore_r": (62, 0, 0), "arm_l": (6, -42, 0), "fore_l": (58, 0, 0), "leg_r": (8, 8, 0), "shin_r": (-20, 0, 0), "foot_r": (-40, 0, 0)},
    22: {"hips": (-66, 0, 6), "spine": (4, 0, 4), "head": (30, 0, 0), "arm_r": (76, 16, 0), "fore_r": (16, 0, 0), "arm_l": (76, -18, 0), "fore_l": (14, 0, 0), "leg_r": (102, 10, 0), "shin_r": (-112, 0, 0), "foot_r": (10, 0, 0), "leg_l": (56, -8, 0), "shin_l": (-84, 0, 0), "foot_l": (-34, 0, 0)},
    34: {"hips": (-34, 0, 8), "spine": (-22, 0, 2), "head": (30, 0, 0), "arm_r": (56, 18, 0), "fore_r": (36, 0, 0), "arm_l": (50, -20, 0), "fore_l": (28, 0, 0), "leg_r": (106, 8, 0), "shin_r": (-100, 0, 0), "foot_r": (28, 0, 0), "leg_l": (30, -8, 0), "shin_l": (-88, 0, 0), "foot_l": (-26, 0, 0)},
    46: {"hips": (-12, 0, 4), "spine": (-28, 0, 0), "head": (22, 0, 0), "arm_r": (28, 20, 0), "fore_r": (46, 0, 0), "arm_l": (34, -18, 0), "fore_l": (40, 0, 0), "leg_r": (46, 4, 0), "shin_r": (-46, 0, 0), "foot_r": (12, 0, 0), "leg_l": (2, -4, 0), "shin_l": (-24, 0, 0), "foot_l": (-4, 0, 0)},
    56: GUARD}
# falls for the bodies that do not get physics: the feet hold at first, then everything goes
FALL_BACK = {
    0: GUARD,
    6: {"hips": (8, 0, 0), "spine": (16, 0, 4), "head": (18, 0, 0), "arm_r": (52, 26, 0), "fore_r": (40, 0, 0), "arm_l": (60, -26, 0), "fore_l": (36, 0, 0), "leg_r": (6, 2, 0), "shin_r": (-24, 0, 0), "foot_r": (8, 0, 0), "leg_l": (12, -4, 0), "shin_l": (-30, 0, 0), "foot_l": (8, 0, 0)},
    15: {"hips": (38, 0, 0), "spine": (-6, 0, 4), "head": (-16, 0, 4), "arm_r": (40, 40, 0), "fore_r": (30, 0, 0), "arm_l": (46, -42, 0), "fore_l": (28, 0, 0), "leg_r": (40, 5, 0), "shin_r": (-76, 0, 0), "foot_r": (-2, 0, 0), "leg_l": (48, -8, 0), "shin_l": (-84, 0, 0), "foot_l": (-2, 0, 0)},
    24: {"hips": (80, 0, 0), "spine": (-12, 0, 0), "head": (-22, 0, 6), "arm_r": (16, 42, 0), "fore_r": (26, 0, 0), "arm_l": (18, -46, 0), "fore_l": (22, 0, 0), "leg_r": (34, 7, 0), "shin_r": (-34, 0, 0), "foot_r": (-16, 0, 0), "leg_l": (40, -9, 0), "shin_l": (-46, 0, 0), "foot_l": (-16, 0, 0)},
    33: BACK[0], 38: BACK[0]}
FALL_FRONT = {
    0: GUARD,
    6: {"hips": (-10, 0, 0), "spine": (-34, 0, 4), "head": (14, 0, 0), "arm_r": (40, 22, 0), "fore_r": (50, 0, 0), "arm_l": (46, -22, 0), "fore_l": (46, 0, 0), "leg_r": (22, 2, 0), "shin_r": (-36, 0, 0), "foot_r": (10, 0, 0), "leg_l": (14, -4, 0), "shin_l": (-34, 0, 0), "foot_l": (8, 0, 0)},
    15: {"hips": (-18, 0, 0), "spine": (-26, 0, 4), "head": (18, 0, 8), "arm_r": (48, 28, 0), "fore_r": (44, 0, 0), "arm_l": (52, -30, 0), "fore_l": (40, 0, 0), "leg_r": (30, 5, 0), "shin_r": (-100, 0, 0), "foot_r": (-20, 0, 0), "leg_l": (22, -7, 0), "shin_l": (-94, 0, 0), "foot_l": (-20, 0, 0)},
    25: {"hips": (-66, 0, 0), "spine": (-4, 0, 0), "head": (24, 0, 20), "arm_r": (50, 40, 0), "fore_r": (46, 0, 0), "arm_l": (46, -44, 0), "fore_l": (44, 0, 0), "leg_r": (8, 6, 0), "shin_r": (-58, 0, 0), "foot_r": (-50, 0, 0), "leg_l": (4, -8, 0), "shin_l": (-52, 0, 0), "foot_l": (-50, 0, 0)},
    34: FRONT[0], 40: FRONT[0]}
# parts far from the hips arrive later, in frames
LATE = {"spine": 0.8, "head": 2.0, "arm_r": 1.2, "arm_l": 1.6, "fore_r": 2.2, "fore_l": 2.6}


def curve(points, t):
    t = min(max(t, points[0][0]), points[-1][0])
    i = next((k for k in range(len(points) - 1) if t <= points[k + 1][0]), len(points) - 2)
    (t0, a), (t1, b) = points[i], points[i + 1]
    d, s = t1 - t0, (t - t0) / (t1 - t0)
    out = []
    for k in range(3):
        def slope(j):
            if j == 0 or j == len(points) - 1:
                return 0.0
            (p, u), (_, v), (n, w) = points[j - 1], points[j], points[j + 1]
            return 0.0 if (v[k] - u[k]) * (w[k] - v[k]) <= 0 else (w[k] - u[k]) / (n - p)
        out.append((2 * s**3 - 3 * s**2 + 1) * a[k] + (s**3 - 2 * s**2 + s) * d * slope(i) + (3 * s**2 - 2 * s**3) * b[k] + (s**3 - s**2) * d * slope(i + 1))
    return out


def solve(turns, offset):
    """Matrix of every bone, from the standing body to the pose."""
    made = {}
    for name, parent, at in BONES:
        turn = turns.get(name, Matrix.Identity(3)).to_4x4()
        local = Matrix.Translation(Vector(at)) @ turn @ Matrix.Translation(-Vector(at))
        if name == "hips":
            local = Matrix.Translation(offset) @ local
        made[name] = (made[parent] if parent else Matrix.Identity(4)) @ local
    return made


def build(arm, name, keys, planted, falls=False):
    """planted: from this frame on the right foot stays; in a fall, until this frame."""
    last = max(keys)
    tracks = {b: [(f, keys[f][b]) for f in sorted(keys) if b in keys[f]] for b in GUARD}
    frames = []
    for f in range(last + 1):
        fade = min(1.0, f / 6.0, (last - f) / 6.0)
        turns = {b: Euler([math.radians(a) for a in curve(p, f - (LATE.get(b, 0) * fade if not falls else 0))]).to_matrix() for b, p in tracks.items()}
        made = solve(turns, Vector())
        low = min((made[b] @ Vector(p)).z - r for b, p, r in TOUCH)
        frames.append([turns, Vector((0, 0, -low)), made["foot_r"] @ AT["foot_r"]])
    # the foot stays where it stands in the end; before it is planted the hips do not travel
    goal = AT["foot_r"]
    for f in range(last, -1, -1) if not falls else range(last + 1):
        turns, offset, foot = frames[f]
        if (f <= planted) if falls else (f >= planted):
            offset.x, offset.y = goal.x - foot.x, goal.y - foot.y
        else:
            offset.x, offset.y = frames[planted][1].x, frames[planted][1].y
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    arm.animation_data.action = action
    for f, (turns, offset, _) in enumerate(frames):
        for b in turns:
            pose = arm.pose.bones[b]
            rest = arm.data.bones[b].matrix_local.to_3x3()
            quat = (rest.inverted() @ turns[b] @ rest).to_quaternion()
            if f and pose.rotation_quaternion.dot(quat) < 0:
                quat.negate()
            pose.rotation_quaternion = quat
            pose.keyframe_insert("rotation_quaternion", frame=f)
            if b == "hips":
                pose.location = rest.inverted() @ offset
                pose.keyframe_insert("location", frame=f)
    slide = max((solve(t, o)["foot_r"] @ AT["foot_r"] - goal).to_2d().length for t, o, _ in (frames[:planted + 1] if falls else frames[planted:]))
    print("CLIP", name, last, "start", tuple(round(v, 2) for v in frames[0][1]), "foot slides %.3f" % slide)


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = 60
data = bpy.data.armatures.new("Rig")
arm = bpy.data.objects.new("Rig", data)
bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for name, parent, at in BONES:
    bone = data.edit_bones.new(name)
    bone.head = at
    bone.tail = Vector(at) + Vector((0, 0, 0.12))
    if parent:
        bone.parent = data.edit_bones[parent]
bpy.ops.object.mode_set(mode="OBJECT")
for bone in arm.pose.bones:
    bone.rotation_mode = "QUATERNION"
arm.animation_data_create()
# one triangle, so that the bones are exported as a skeleton
mesh = bpy.data.meshes.new("Tie")
mesh.from_pydata([(0, 0, 0), (0.001, 0, 0), (0, 0.001, 0)], [], [(0, 1, 2)])
tie = bpy.data.objects.new("Tie", mesh)
bpy.context.collection.objects.link(tie)
for name, _, _ in BONES:
    tie.vertex_groups.new(name=name).add([0, 1, 2], 1.0 if name == "root" else 0.0, "REPLACE")
tie.parent = arm
tie.modifiers.new("Armature", "ARMATURE").object = arm
build(arm, "get_up_back", BACK, 20)
build(arm, "get_up_front", FRONT, 22)
build(arm, "fall_back", FALL_BACK, 14, True)
build(arm, "fall_front", FALL_FRONT, 10, True)
bpy.context.scene.frame_end = 62
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "get_up.blend"))
arm.animation_data.action = None
bpy.ops.export_scene.gltf(filepath=os.path.join(os.path.dirname(HERE), "assets", "models", "get_up.glb"), export_format="GLB", export_yup=True, export_animations=True,
                          export_animation_mode="ACTIONS", export_force_sampling=True, export_optimize_animation_size=True, export_skins=True)
