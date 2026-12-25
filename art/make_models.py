"""Builds every model of the game and exports it to assets/models.
Usage: blender --background --factory-startup --python art/make_models.py [-- hero sword_light ...]
Characters face +Y in Blender, which becomes -Z in Godot. Clips run at 60 FPS, so 1 frame = 1 tick.
"""
import math
import os
import sys
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models")
os.makedirs(OUT, exist_ok=True)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 60


def export(name, animated=False):
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_yup=True,
        export_animations=animated, export_animation_mode="ACTIONS", export_force_sampling=True,
        export_optimize_animation_size=True, export_skins=animated,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False)


# --- skeleton and clips -----------------------------------------------------

# Every bone points up with the same roll, so one matrix converts model axes to bone axes.
BONES = [
    ("root", None, (0, 0, 0)), ("hips", "root", (0, 0, 0.96)), ("spine", "hips", (0, 0, 1.08)),
    ("head", "spine", (0, 0, 1.54)),
    ("arm_r", "spine", (0.25, 0, 1.44)), ("fore_r", "arm_r", (0.29, 0, 1.15)), ("hand_r", "fore_r", (0.31, 0.02, 0.87)),
    ("arm_l", "spine", (-0.25, 0, 1.44)), ("fore_l", "arm_l", (-0.29, 0, 1.15)), ("hand_l", "fore_l", (-0.31, 0.02, 0.87)),
    ("leg_r", "hips", (0.12, 0, 0.94)), ("shin_r", "leg_r", (0.13, 0, 0.50)), ("foot_r", "shin_r", (0.13, 0, 0.09)),
    ("leg_l", "hips", (-0.12, 0, 0.94)), ("shin_l", "leg_l", (-0.13, 0, 0.50)), ("foot_l", "shin_l", (-0.13, 0, 0.09)),
    ("cape", "spine", (0, -0.17, 1.46)), ("cape_low", "cape", (0, -0.24, 0.92)),
]
# Hanging cape, used by every clip that does not say otherwise.
REST = {"cape": (-5, 0, 0), "cape_low": (-4, 0, 0)}


def rig(*meshes, joints=None, cape=None):
    data = bpy.data.armatures.new("Rig")
    arm = bpy.data.objects.new("Rig", data)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    joints = joints or {}
    extra = [("tabard", "hips", None)] if "tabard" in joints else []
    # the weapon turns inside the fist, so that the wrist stays straight
    extra += [("grip_r", "hand_r", None)] if "grip_r" in joints else []
    bones = [b for b in BONES if not (cape and b[0].startswith("cape"))] + extra + [(name, "spine", at) for name, at in (cape or {}).items()]
    for name, parent, head in bones:
        head = joints.get(name, head)
        bone = data.edit_bones.new(name)
        bone.head = head
        bone.tail = Vector(head) + Vector((0, 0, 0.12))
        bone.roll = 0.0
        if parent:
            bone.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for mesh in meshes:
        mesh.parent = arm
        mesh.modifiers.new("Armature", "ARMATURE").object = arm
    for bone in arm.pose.bones:
        bone.rotation_mode = "QUATERNION"
    arm.animation_data_create()
    return arm


def clip(arm, name, keys):
    """keys: {frame: {bone: (rx, ry, rz) or (rx, ry, rz, x, y, z)}} in degrees and model axes.
    x+ right, y+ forward, z+ up. A bone missing in a key keeps its previous value."""
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    arm.animation_data.action = action
    current = {b.name: (*REST.get(b.name, (0, 0, 0)), 0, 0, 0) for b in arm.data.bones}
    last = {}
    for frame in sorted(keys):
        for bone, value in keys[frame].items():
            if bone not in current:
                continue
            current[bone] = tuple(value) + (0,) * (6 - len(value))
        if "tabard" in current:
            # the cloth in front rests on the leg that is ahead
            current["tabard"] = (max(0, current["leg_r"][0], current["leg_l"][0]) * 0.8 + 3, 0, 0, 0, 0, 0)
        for bone, value in current.items():
            pose = arm.pose.bones[bone]
            rest = arm.data.bones[bone].matrix_local.to_3x3()
            turn = Euler([math.radians(a) for a in value[:3]]).to_matrix()
            quat = (rest.inverted() @ turn @ rest).to_quaternion()
            if bone in last and last[bone].dot(quat) < 0:
                quat.negate()
            last[bone] = quat
            pose.rotation_quaternion = quat
            pose.location = rest.inverted() @ Vector(value[3:])
            pose.keyframe_insert("rotation_quaternion", frame=frame)
            pose.keyframe_insert("location", frame=frame)
    if arm.animation_data.action_slot is None and action.slots:
        arm.animation_data.action_slot = action.slots[0]
    for bone in arm.pose.bones:
        bone.rotation_quaternion = (1, 0, 0, 0)
        bone.location = (0, 0, 0)


# parts far from the ground arrive later: the hips pull the trunk, the trunk pulls the arm, the arm pulls the blade
LAG = {"hips": 0.0, "root": 0.0, "spine": 0.6, "head": 0.4, "arm_r": 1.0, "fore_r": 1.5, "hand_r": 2.0, "arm_l": 1.6, "fore_l": 2.2}


def flow(arm, name, keys, planted=True, weight=1.0):
    """Like clip, but one smooth curve crosses all the keys, each part has its own delay and the feet stay on the ground."""
    frames = sorted(keys)
    length = frames[-1]
    names = {b for k in keys.values() for b in k}
    tracks = {}
    for bone in names:
        points = [(f, tuple(keys[f][bone]) + (0,) * (6 - len(keys[f][bone]))) for f in frames if bone in keys[f]]
        if points[0][0] > 0:
            points.insert(0, (0, points[0][1]))
        if points[-1][0] < length:
            points.append((length, points[-1][1]))
        tracks[bone] = points

    def at(points, t):
        t = min(max(t, 0.0), length)
        i = next((k for k in range(len(points) - 1) if t <= points[k + 1][0]), len(points) - 2)
        (t0, a), (t1, b) = points[i], points[i + 1]
        before, after = points[max(i - 1, 0)], points[min(i + 2, len(points) - 1)]
        s = (t - t0) / max(t1 - t0, 1e-6)
        out = []
        for k in range(6):
            m0 = (b[k] - before[1][k]) / max(t1 - before[0], 1e-6) * (t1 - t0) if i > 0 else 0.0
            m1 = (after[1][k] - a[k]) / max(after[0] - t0, 1e-6) * (t1 - t0) if i + 2 < len(points) else 0.0
            out.append((2 * s**3 - 3 * s**2 + 1) * a[k] + (s**3 - 2 * s**2 + s) * m0 + (3 * s**2 - 2 * s**3) * b[k] + (s**3 - s**2) * m1)
        return tuple(out)
    dense = {}
    for frame in range(length + 1):
        # the delay fades at both ends, so that the clips still meet
        fade = min(1.0, frame / 4.0, (length - frame) / 4.0) * weight
        pose = {bone: at(points, frame - LAG.get(bone, 0.0) * fade) for bone, points in tracks.items()}
        if planted:
            zero = (0,) * 6
            angles = [[pose.get(part + side, zero)[0] for part in ("leg_", "shin_", "foot_")] for side in ("r", "l")]
            hips = list(pose.get("hips", zero))
            hips[5] -= min(lowest(a) for a in angles)
            pose["hips"] = tuple(hips)
        dense[frame] = pose
    clip(arm, name, dense)


def turning(keys, start, end, degrees, base=None):
    """Whole turns need a key every 60 degrees, or the shortest path wins."""
    steps = max(int(abs(degrees) / 60), 1)
    for i in range(steps + 1):
        frame = round(start + (end - start) * i / steps)
        keys.setdefault(frame, {})["root"] = (0, 0, degrees * i / steps, *(base or (0, 0, 0)))


def walk_cycle(length, swing, lean, bob, arms, carry=None):
    keys = {}
    for i, side in enumerate((1, 0, -1, 0, 1)):
        up = bob if side == 0 else 0
        lift_r = -55 if i == 3 else -12
        lift_l = -55 if i == 1 else -12
        pose = {
            "hips": (0, 0, 7 * side, 0, 0, up), "spine": (-lean, 0, -12 * side), "head": (lean * 0.7, 0, 5 * side),
            "leg_r": (swing * side, 0, 0), "leg_l": (-swing * side, 0, 0), "shin_r": (lift_r, 0, 0), "shin_l": (lift_l, 0, 0),
            "arm_l": (arms * side, -10, 0), "fore_l": (45, 0, 0), "arm_r": (-arms * side, 10, 0), "fore_r": (45, 0, 0),
        }
        pose.update(carry or {})
        keys[round(length * i / 4)] = pose
    return keys


# hip height, thigh, shin and ankle height of the character being built
LEG = [0.94, 0.44, 0.41, 0.09]


def legs_of(joints):
    LEG[:] = [joints["leg_r"].z, (joints["leg_r"] - joints["shin_r"]).length, (joints["shin_r"] - joints["foot_r"]).length, joints["foot_r"].z]


def lowest(leg):
    """Height of the lowest point of a foot, from the angles of thigh, shin and foot."""
    thigh, shin, foot = leg
    a, b, c = math.radians(thigh), math.radians(thigh + shin), math.radians(thigh + shin + foot)
    ankle = LEG[0] - LEG[1] * math.cos(a) - LEG[2] * math.cos(b)
    return min(ankle + y * math.sin(c) - LEG[3] * math.cos(c) for y in (-0.09, 0.14, 0.24))


def gait(length, steps, lean, twist, cape, armed=True, open_arm=-12):
    """Walk or run from the poses of one step; the other step is the mirror image.
    steps: (time 0-1, front leg, other leg, arm on the front leg's side, other arm, height above the ground).
    The hips go up and down so that the foot on the ground stays on the ground."""
    keys = {}
    for half in (0, 1):
        front, other = ("r", "l") if half == 0 else ("l", "r")
        side = 1 if half == 0 else -1
        for time, leg_a, leg_b, arm_a, arm_b, air in steps:
            turn = side * math.cos(math.pi * time)
            pose = {"hips": (0, 0, twist * 0.4 * turn, 0, 0, air - min(lowest(leg_a), lowest(leg_b))),
                    "spine": (-lean, 0, -twist * turn), "head": (lean * 0.75, 0, twist * 0.6 * turn),
                    "cape": (cape - 4 * math.cos(math.tau * time), 0, 4 * turn), "cape_low": (cape * 0.35 + 5 * math.sin(math.tau * time), 0, 0)}
            for name, leg in ((front, leg_a), (other, leg_b)):
                pose["leg_" + name], pose["shin_" + name], pose["foot_" + name] = [(a, 0, 0) for a in leg]
            for name, (arm, fore) in ((front, arm_a), (other, arm_b)):
                if name == "l" or not armed:
                    pose.update({"arm_" + name: (arm, open_arm if name == "l" else -open_arm, 0 if open_arm < 0 else (-16 if name == "l" else 16)), "fore_" + name: (fore, 0, 0)})
                elif open_arm > 0:
                    # the sword hangs at the side with the point low and ahead, clear of the legs
                    swing = (arm + 14) * 0.35
                    pose.update({"arm_r": (swing - 2, -9, 8), "fore_r": (20 + abs(swing) * 0.5, 0, 0), "hand_r": (-16 - swing * 0.4, 0, -8), "grip_r": (-26 - swing * 0.6, 0, -14)})
                else:
                    # the sword arm swings less and the hand keeps the blade forward
                    arm, fore = -14 + (arm + 14) * 0.5, 25 + fore * 0.4
                    pose.update({"arm_r": (arm, 22, 0), "fore_r": (fore, 0, 0), "hand_r": (max(-70, 4 - arm - fore), 0, 0)})
            keys[round(length * (half + time) / 2)] = pose
    keys[length] = keys[0]
    return keys


# Poses read frame by frame from the two reference videos of the game's owner.
WALK = [
    (0.00, (25, -4, 14), (-20, -14, 9), (-20, 12), (26, 28), 0.0),
    (0.25, (16, -14, -2), (-14, -46, -5), (-17, 12), (22, 26), 0.0),
    (0.50, (-2, -4, 6), (14, -58, 5), (-4, 15), (8, 20), 0.0),
    (0.75, (-13, -4, 10), (30, -36, 8), (10, 20), (-8, 15), 0.0),
]
RUN = [
    (0.0, (52, -38, 12), (-40, -67, -30), (-72, 92), (32, 92), 0.07),
    (0.2, (30, -8, 8), (-7, -115, -35), (-78, 98), (48, 105), 0.0),
    (0.4, (14, -42, 28), (12, -118, -30), (-66, 100), (44, 106), 0.0),
    (0.6, (-36, -10, 14), (50, -112, -10), (-35, 85), (15, 82), 0.0),
    (0.8, (-52, -14, -14), (66, -92, 0), (4, 80), (-32, 80), 0.05),
]


# share of the triangles kept: the budget is 500 thousand on screen
FEWER = {"hero": 0.40, "skeleton": 0.22, "armor": 0.25, "gate": 0.35, "wall": 0.22, "pillar": 0.5, "statue": 0.12, "rubble": 0.3,
         "candles": 0.3, "tree": 0.35, "brazier": 0.5}


# --- characters -------------------------------------------------------------

def forge():
    """The armor kit and the hero, loaded as one namespace."""
    here = os.path.dirname(os.path.abspath(__file__))
    kit = {"__file__": os.path.join(here, "forge.py"), "__name__": "forge"}
    for name in ("forge.py", "hero_model.py", "gear_model.py", "skeleton_model.py", "scenery_model.py", "generated_model.py"):
        with open(os.path.join(here, name), encoding="utf8") as source:
            exec(compile(source.read(), name, "exec"), kit)
    kit["make_textures"]()
    return kit


# read from the generated model, right side, in meters
HERO_JOINTS = {"shoulder": (0.24, -0.08, 1.50), "elbow": (0.47, -0.025, 1.355), "wrist": (0.655, 0.115, 1.288), "hand": (0.715, 0.145, 1.25),
               "neck": (0.135, -0.03, 1.59), "spine": (0, -0.04, 1.14), "hip": (0.13, -0.06, 1.00), "knee": (0.20, -0.04, 0.54), "ankle": (0.27, -0.11, 0.13)}


def rolled(bend, roll):
    """Bends forward and rolls around the length of the forearm, as when the palm turns down. Degrees for clip()."""
    axis = Vector((0.14, 0.05, -1)).normalized()
    turn = Matrix.Rotation(math.radians(bend), 3, "X") @ Matrix.Rotation(-math.radians(roll), 3, axis)
    return tuple(math.degrees(a) for a in turn.to_euler())


def roll(arm, body, guard):
    """Dodge: dive with the hands ahead, go over the right shoulder, come up on the left knee and leave running."""
    bent = {"spine": (-46, 0, 0), "head": (-38, 0, 0), "leg_r": (104, 0, 0), "leg_l": (92, 0, 0), "shin_r": (-122, 0, 0), "shin_l": (-128, 0, 0), "foot_r": (-18, 0, 0), "foot_l": (-22, 0, 0),
            "arm_r": (52, -14, 20), "fore_r": (62, 0, 0), "hand_r": (-30, 0, 0), "grip_r": (0, 0, 0), "arm_l": (62, 10, -26), "fore_l": (84, 0, 0)}
    keys = {
        0: {**guard, "root": (0, 0, 0), "spine": (-10, 0, 0), "head": (0, 0, 0), "leg_r": (20, 0, 0), "shin_r": (-34, 0, 0), "foot_r": (4, 0, 0), "leg_l": (-10, 0, 0), "shin_l": (-22, 0, 0), "foot_l": (10, 0, 0)},
        3: {"root": (-34, 0, 0), "spine": (-34, 0, -10), "head": (12, 0, 6), "arm_r": (78, -10, 16), "fore_r": (26, 0, 0), "hand_r": (-40, 0, 0), "arm_l": (104, 6, -14), "fore_l": (22, 0, 0),
            "leg_r": (62, 0, 0), "shin_r": (-84, 0, 0), "foot_r": (10, 0, 0), "leg_l": (-6, 0, 0), "shin_l": (-34, 0, 0), "foot_l": (-20, 0, 0)},
        7: {"root": (-98, 10, -6), "spine": (-44, 0, -12), "head": (-40, 0, 8), "arm_r": (84, -16, 26), "fore_r": (54, 0, 0), "arm_l": (96, 8, -26), "fore_l": (64, 0, 0),
            "leg_r": (74, 0, 0), "shin_r": (-88, 0, 0), "leg_l": (34, 0, 0), "shin_l": (-52, 0, 0), "foot_l": (-26, 0, 0), "foot_r": (-18, 0, 0)},
        12: {**bent, "root": (-196, 14, -8)},
        17: {**bent, "root": (-286, 6, -4), "head": (-20, 0, 0), "leg_r": (98, 0, 0), "shin_r": (-104, 0, 0)},
        21: {"root": (-338, 0, 0), "spine": (-34, 0, 10), "head": (14, 0, -6), "arm_r": (30, -16, 10), "fore_r": (40, 0, 0), "hand_r": (-20, 0, 0), "arm_l": (24, 18, -8), "fore_l": (50, 0, 0),
             "leg_r": (84, 0, 0), "shin_r": (-92, 0, 0), "foot_r": (4, 0, 0), "leg_l": (22, 0, 0), "shin_l": (-104, 0, 0), "foot_l": (-10, 0, 0)},
        25: {"root": (-356, 0, 0), "spine": (-24, 0, 6), "head": (12, 0, -4), "arm_r": (6, -15, 8), "fore_r": (26, 0, 0), "arm_l": (10, 14, -8), "fore_l": (34, 0, 0),
             "leg_r": (46, 0, 0), "shin_r": (-54, 0, 0), "foot_r": (4, 0, 0), "leg_l": (-16, 0, 0), "shin_l": (-46, 0, 0), "foot_l": (-6, 0, 0)},
        28: {**guard, "root": (-360, 0, 0), "spine": (-14, 0, 0), "head": (6, 0, 0), "leg_r": (22, 0, 0), "shin_r": (-30, 0, 0), "foot_r": (4, 0, 0), "leg_l": (-22, 0, 0), "shin_l": (-24, 0, 0), "foot_l": (2, 0, 0)}}
    flow(arm, "dodge", keys, planted=False, weight=0.5)
    # the lowest point of the body touches the ground in every frame and the middle of the body stays on the path of the code
    scene, bone = bpy.context.scene, arm.pose.bones["root"]
    turn = arm.data.bones["root"].matrix_local.to_3x3()
    moves = []
    for frame in range(29):
        scene.frame_set(frame)
        found = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
        mesh = found.to_mesh()
        at = np.empty(len(mesh.vertices) * 3, np.float32)
        mesh.vertices.foreach_get("co", at)
        found.to_mesh_clear()
        at = at.reshape(-1, 3)
        ease = min(1.0, frame / 5.0, (28 - frame) / 5.0)
        moves.append(Vector((0, -float((np.quantile(at[:, 1], 0.02) + np.quantile(at[:, 1], 0.98)) / 2) * ease, -float(np.quantile(at[:, 2], 0.0005)))))
    print("INFO roll moves", [tuple(round(v, 2) for v in m) for m in moves])
    for frame, move in enumerate(moves):
        scene.frame_set(frame)
        bone.location = bone.location + turn.inverted() @ move
        bone.keyframe_insert("location", frame=frame)
    for pose in arm.pose.bones:
        pose.rotation_quaternion = (1, 0, 0, 0)
        pose.location = (0, 0, 0)


def hero():
    reset()
    kit = forge()
    body = kit["load"]("hero_v1", 90, 2.02, 70000, 2048, 1.35)
    body.name = body.data.name = "Base"
    kit["close_elbows"](body, HERO_JOINTS)
    joints = kit["stand"](body, HERO_JOINTS, {"half": 0.108, "front": 0.062, "back": -0.165, "top": 1.02, "low": 0.33}, arm_down=(0.14, 0.0, -1), fore_down=(0.14, 0.05, -1), hinge=True, fingers=(88, 84), thumb=(35, 65))
    joints["grip_r"] = joints["hand_r"] + Vector((-0.030, 0, -0.044))
    kit["light"](body, [((0, 0.10), (0.05, 0.3), (1.68, 1.82)), ((0, 0.06), (0.05, 0.3), (1.36, 1.48))])
    cloth = kit["Part"]("Cape")
    kit["cape"](cloth)
    sheet = cloth.build(keep=0.5)
    move = Vector((0, -0.075, 0.06))
    sheet.data.transform(Matrix.Translation(move))
    LEG[:] = [joints["leg_r"].z, (joints["leg_r"] - joints["shin_r"]).length, (joints["shin_r"] - joints["foot_r"]).length, joints["foot_r"].z]
    arm = rig(body, sheet, joints=joints, cape={name: at + move for name, at in kit["cape_bones"]().items()})

    # from the photo of the owner of the game: the arms fall with their weight, the elbows point back and a little out, the fists
    # beside the thighs, the blade low across the legs and the right foot in front
    left_arm = {"arm_l": (-5, 12, -8), "fore_l": (18, 0, 0)}
    guard = {"arm_r": (0, -15, 8), "fore_r": rolled(18, 28), "hand_r": rolled(-14, 40), "grip_r": (-20, 0, -6), **left_arm}
    legs = {"leg_r": (14, -10, -10), "shin_r": (-8, 0, 0), "foot_r": (-6, 10, 0), "leg_l": (-6, 10, 10), "shin_l": (-7, 0, 0), "foot_l": (13, -10, 0)}
    # the sword on the back and both arms down
    loose = {"arm_r": (-5, -12, 8), "fore_r": (18, 0, 0), "hand_r": (0, 0, 0), "grip_r": (0, 0, 0), **left_arm}
    flow(arm, "idle", {
        0: {**guard, **legs, "spine": (0, 0, 4), "head": (0, 0, -10)},
        45: {"spine": (-2, 0, 4, 0, 0, -0.008), "head": (2, 0, -10), "arm_r": (-1, -17, 8), "arm_l": (-6, 14, -8)},
        90: {**guard, **legs, "spine": (0, 0, 4), "head": (0, 0, -10)}})
    clip(arm, "relax", {
        0: {**loose, "spine": (0, 0, 0), "head": (0, 0, 0)},
        60: {"spine": (-2, 0, 0, 0, 0, -0.010), "head": (4, 0, 6), "arm_r": (-6, -14, 8), "arm_l": (-6, 14, -8)},
        120: {**loose, "spine": (0, 0, 0), "head": (0, 0, 0)}})
    clip(arm, "run", gait(30, RUN, 24, 24, -20, open_arm=10))
    clip(arm, "walk", gait(48, WALK, 3, 9, -9, open_arm=9))
    clip(arm, "run_relax", gait(30, RUN, 24, 24, -20, False, 10))
    clip(arm, "walk_relax", gait(48, WALK, 3, 9, -9, False, 9))
    # the right hand goes over the left shoulder, where the grip is
    reach = {"spine": (2, 0, 18), "head": (8, 0, 22), "arm_r": (110, 0, 88), "fore_r": (28, 0, 0), "hand_r": (0, 0, 0), "grip_r": (0, 0, 0), "arm_l": (-10, -16, 0), "fore_l": (24, 0, 0)}
    raised = {"spine": (2, 0, 6), "head": (2, 0, 4), "arm_r": (140, 6, 24), "fore_r": (40, 0, 0), "hand_r": (0, 0, 0), "grip_r": (0, 0, 0)}
    flat = {"spine": (0, 0, 0), "head": (0, 0, 0)}
    clip(arm, "draw", {0: {**loose, **flat}, 8: reach, 13: raised, 22: {**guard, **flat}})
    clip(arm, "sheathe", {0: {**guard, **flat}, 9: raised, 15: reach, 26: {**loose, **flat}})
    # Each blow: load on the back leg, the hips open first, the blade comes last, then the weight falls on the front leg.
    # The end of the chain window (tick 19 or 30) is the first pose of the next blow.
    left_side = {"hips": (0, 0, 14), "spine": (-12, 0, 44), "head": (6, 0, -46), "arm_r": (66, 0, 74), "fore_r": (48, 0, 0), "hand_r": (-62, 0, 20), "grip_r": (0, 0, 0), "arm_l": (-28, 30, 0), "fore_l": (55, 0, 0),
                 "leg_r": (-22, 0, 0), "shin_r": (-26, 0, 0), "foot_r": (14, 0, 0), "leg_l": (30, 0, 0), "shin_l": (-34, 0, 0), "foot_l": (4, 0, 0)}
    right_side = {"hips": (0, 0, -16), "spine": (-6, 0, -46), "head": (4, 0, 48), "arm_r": (84, 6, -66), "fore_r": (46, 0, 0), "hand_r": (-52, 0, -16), "grip_r": (0, 0, 0), "arm_l": (48, 14, 10), "fore_l": (62, 0, 0),
                  "leg_r": (28, 0, 0), "shin_r": (-32, 0, 0), "foot_r": (4, 0, 0), "leg_l": (-24, 0, 0), "shin_l": (-24, 0, 0), "foot_l": (14, 0, 0)}
    rest = {**guard, "root": (0, 0, 0), "spine": (0, 0, 0), "hips": (0, 0, 0), "head": (0, 0, 0), **legs}
    # right to left
    flow(arm, "attack_1", {
        0: {**guard, "spine": (-2, 0, -10), "hips": (0, 0, -4), "head": (0, 0, 8), "leg_r": (-8, 0, 0), "shin_r": (-12, 0, 0), "foot_r": (6, 0, 0), "leg_l": (12, 0, 0), "shin_l": (-14, 0, 0), "foot_l": (2, 0, 0)},
        4: {"root": (0, 0, 0, 0, -0.05, 0), "hips": (0, 0, -24), "spine": (4, -6, -50), "head": (0, 0, 60), "arm_r": (74, 10, -72), "fore_r": (58, 0, 0), "hand_r": (-34, 0, -30), "grip_r": (0, 0, 0), "arm_l": (62, 8, 26), "fore_l": (50, 0, 0),
            "leg_r": (-14, 0, 0), "shin_r": (-44, 0, 0), "foot_r": (22, 0, 0), "leg_l": (30, 0, 0), "shin_l": (-30, 0, 0), "foot_l": (6, 0, 0)},
        7: {"hips": (0, 0, 2), "spine": (-8, 0, -22), "head": (2, 0, 24), "arm_r": (84, 0, -48), "fore_r": (22, 0, 0), "hand_r": (-80, 0, -22), "grip_r": (0, 0, 0), "arm_l": (20, 26, 0)},
        10: {"root": (0, 0, 0, 0, 0.07, 0), "hips": (0, 0, 24), "spine": (-20, 6, 40), "head": (10, 0, -44), "arm_r": (86, 0, 46), "fore_r": (4, 0, 0), "hand_r": (-84, 0, 8), "grip_r": (0, 0, 0), "arm_l": (-46, 38, 0), "fore_l": (30, 0, 0),
             "leg_r": (-38, 0, 0), "shin_r": (-18, 0, 0), "foot_r": (-10, 0, 0), "leg_l": (44, 0, 0), "shin_l": (-46, 0, 0), "foot_l": (4, 0, 0)},
        13: {"hips": (0, 0, 22), "spine": (-19, 4, 58), "head": (10, 0, -58), "arm_r": (78, 0, 82), "fore_r": (26, 0, 0), "hand_r": (-70, 0, 40), "grip_r": (0, 0, 0)},
        19: {**left_side, "root": (0, 0, 0, 0, 0.03, 0)},
        25: rest})
    # left to right, with the back of the hand
    flow(arm, "attack_2", {
        0: {**left_side, "root": (0, 0, 0, 0, 0.03, 0)},
        4: {"root": (0, 0, 0, 0, -0.03, 0), "hips": (0, 0, 28), "spine": (-4, 6, 62), "head": (0, 0, -66), "arm_r": (82, 0, 88), "fore_r": (72, 0, 0), "hand_r": (-58, 0, 34), "grip_r": (0, 0, 0), "arm_l": (-14, 20, 0), "fore_l": (70, 0, 0),
            "leg_l": (-4, 0, 0), "shin_l": (-50, 0, 0), "foot_l": (18, 0, 0), "leg_r": (22, 0, 0), "shin_r": (-34, 0, 0), "foot_r": (8, 0, 0)},
        7: {"hips": (0, 0, -4), "spine": (-10, 0, 26), "head": (4, 0, -26), "arm_r": (88, 0, 50), "fore_r": (30, 0, 0), "hand_r": (-86, 0, 24), "grip_r": (0, 0, 0)},
        10: {"root": (0, 0, 0, 0, 0.07, 0), "hips": (0, 0, -24), "spine": (-18, -6, -36), "head": (10, 0, 42), "arm_r": (88, 0, -52), "fore_r": (2, 0, 0), "hand_r": (-88, 0, -10), "grip_r": (0, 0, 0), "arm_l": (58, 30, 0), "fore_l": (30, 0, 0),
             "leg_l": (-38, 0, 0), "shin_l": (-18, 0, 0), "foot_l": (-10, 0, 0), "leg_r": (44, 0, 0), "shin_r": (-46, 0, 0), "foot_r": (4, 0, 0)},
        13: {"hips": (0, 0, -24), "spine": (-14, -4, -58), "head": (8, 0, 60), "arm_r": (90, 8, -86), "fore_r": (16, 0, 0), "hand_r": (-76, 0, -42), "grip_r": (0, 0, 0)},
        19: right_side,
        25: rest})
    # both hands high, a step forward and the whole body falls with the blade
    flow(arm, "attack_3", {
        0: right_side,
        6: {"root": (0, 0, 0, 0, -0.08, 0), "hips": (0, 0, -34), "spine": (20, -8, -52), "head": (-8, 0, 66), "arm_r": (148, 12, -34), "fore_r": (64, 0, 0), "hand_r": (-4, 0, -14), "grip_r": (0, 0, 0), "arm_l": (138, 4, -28), "fore_l": (62, 0, 0),
            "leg_r": (-10, 0, 0), "shin_r": (-46, 0, 0), "foot_r": (22, 0, 0), "leg_l": (34, 0, 0), "shin_l": (-44, 0, 0), "foot_l": (6, 0, 0)},
        10: {"root": (0, 0, 0, 0, 0.02, 0), "hips": (0, 0, -22), "spine": (22, -4, -36), "head": (-8, 0, 44), "arm_r": (158, 6, -26), "fore_r": (52, 0, 0), "hand_r": (0, 0, -8), "grip_r": (0, 0, 0), "arm_l": (146, 0, -20),
             "leg_r": (-22, 0, 0), "shin_r": (-10, 0, 0), "foot_r": (-26, 0, 0), "leg_l": (66, 0, 0), "shin_l": (-78, 0, 0), "foot_l": (10, 0, 0)},
        13: {"root": (0, 0, 0, 0, 0.14, 0), "hips": (0, 0, 14), "spine": (-26, 0, 14), "head": (16, 0, -16), "arm_r": (86, 0, 14), "fore_r": (6, 0, 0), "hand_r": (-62, 0, 0), "grip_r": (0, 0, 0), "arm_l": (60, 20, 0), "fore_l": (30, 0, 0),
             "leg_r": (-48, 0, 0), "shin_r": (-16, 0, 0), "foot_r": (-16, 0, 0), "leg_l": (58, 0, 0), "shin_l": (-60, 0, 0), "foot_l": (4, 0, 0)},
        16: {"root": (0, 0, 0, 0, 0.18, 0), "hips": (0, 0, 28), "spine": (-44, 4, 44), "head": (32, 0, -46), "arm_r": (62, 0, 58), "fore_r": (6, 0, 0), "hand_r": (-34, 0, 24), "grip_r": (0, 0, 0), "arm_l": (-40, 40, 0), "fore_l": (24, 0, 0),
             "leg_r": (-54, 0, 0), "shin_r": (-20, 0, 0), "foot_r": (-18, 0, 0), "leg_l": (68, 0, 0), "shin_l": (-74, 0, 0), "foot_l": (8, 0, 0)},
        21: {"spine": (-40, 4, 52), "head": (30, 0, -54), "arm_r": (52, 0, 70), "fore_r": (18, 0, 0), "hand_r": (-26, 0, 34), "grip_r": (0, 0, 0), "arm_l": (-48, 44, 0), "leg_l": (64, 0, 0), "shin_l": (-70, 0, 0)},
        29: {"root": (0, 0, 0, 0, 0.08, 0), "hips": (0, 0, 8), "spine": (-14, 0, 18), "head": (8, 0, -20), "arm_r": (40, 8, 22), "fore_r": (44, 0, 0), "hand_r": (-30, 0, 8), "grip_r": (0, 0, 0), "arm_l": (0, 18, 0), "fore_l": (40, 0, 0),
             "leg_r": (-26, 0, 0), "shin_r": (-24, 0, 0), "foot_r": (10, 0, 0), "leg_l": (30, 0, 0), "shin_l": (-32, 0, 0), "foot_l": (2, 0, 0)},
        36: rest})
    # coil, two whole turns with the blade far from the body, brake
    crouch = {"leg_r": (-24, 0, 0), "shin_r": (-34, 0, 0), "foot_r": (14, 0, 0), "leg_l": (34, 0, 0), "shin_l": (-48, 0, 0), "foot_l": (10, 0, 0)}
    flow(arm, "spin", {
        0: {**guard, "root": (0, 0, 0)},
        5: {"root": (0, 0, -34), "hips": (0, 0, -10), "spine": (-8, 0, -40), "head": (4, 0, 50), "arm_r": (74, 0, -74), "fore_r": (40, 0, 0), "hand_r": (-52, 0, -30), "grip_r": (0, 0, 0), "arm_l": (70, 0, 50), "fore_l": (40, 0, 0), **crouch},
        9: {"root": (0, 0, 150), "hips": (0, 0, 4), "spine": (-16, 8, 6), "head": (8, 0, 10), "arm_r": (84, 0, -58), "fore_r": (2, 0, 0), "hand_r": (-84, 0, -20), "grip_r": (0, 0, 0), "arm_l": (84, 50, 0), "fore_l": (10, 0, 0)},
        15: {"root": (0, 0, 560), "spine": (-16, 8, 14), "head": (8, 0, 0), "arm_r": (86, 0, -54), "fore_r": (2, 0, 0), "hand_r": (-84, 0, -14), "grip_r": (0, 0, 0), "arm_l": (84, 56, 0), "fore_l": (10, 0, 0), **crouch},
        20: {"root": (0, 0, 712), "hips": (0, 0, 10), "spine": (-24, 0, 40), "head": (14, 0, -40), "arm_r": (70, 0, 40), "fore_r": (14, 0, 0), "hand_r": (-60, 0, 20), "grip_r": (0, 0, 0), "arm_l": (-20, 40, 0), "fore_l": (30, 0, 0)},
        26: {**rest, "root": (0, 0, 720)}})
    roll(arm, body, guard)
    clip(arm, "hurt", {
        0: {**guard},
        6: {"root": (35, 0, 0, 0, -0.1, 0.1), "spine": (25, 0, 10), "head": (20, 0, 0), "arm_r": (70, 30, 0), "arm_l": (70, -30, 0), "leg_r": (40, 0, 0), "leg_l": (30, 0, 0)},
        20: {"root": (55, 0, 0, 0, -0.2, 0.02), "leg_r": (60, 0, 0), "shin_r": (-60, 0, 0)},
        36: {**guard, "root": (0, 0, 0), "spine": (0, 0, 0), "head": (0, 0, 0), "leg_r": (0, 0, 0), "shin_r": (0, 0, 0), "leg_l": (0, 0, 0)}})
    clip(arm, "death", {
        0: {**guard},
        10: {"root": (18, 0, 0, 0, 0, 0.05), "spine": (18, 0, 0), "head": (22, 0, 0), "arm_r": (100, 40, 0), "arm_l": (100, -40, 0)},
        30: {"root": (88, 0, 0, 0, -0.1, 0.18), "spine": (4, 0, 0), "head": (6, 0, 0), "arm_r": (150, 40, 0), "arm_l": (150, -40, 0), "leg_r": (20, 0, 0), "shin_r": (-30, 0, 0)},
        45: {"root": (90, 0, 0, 0, -0.1, 0.16), "leg_r": (4, 0, 0), "shin_r": (-6, 0, 0)}})
    arm.animation_data.action = None
    export("hero", True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "hero.blend"))


THIEF_JOINTS = {"shoulder": (0.24, -0.08, 1.39), "elbow": (0.445, -0.05, 1.275), "wrist": (0.69, 0.06, 1.205), "hand": (0.76, 0.11, 1.165),
                "neck": (0.14, -0.06, 1.49), "spine": (0, -0.09, 1.10), "hip": (0.15, -0.05, 0.86), "knee": (0.30, 0.03, 0.55), "ankle": (0.385, -0.11, 0.14)}


def skeleton():
    reset()
    kit = forge()
    body = kit["load"]("skeleton_v1", 90, 1.85, 17000, 1024, 1.7)
    body.name = body.data.name = "Skeleton"
    joints = kit["stand"](body, THIEF_JOINTS, {"half": 0.12, "front": 0.045, "back": -0.12, "top": 0.93, "low": 0.40}, fingers=(45, 35), toes=24)
    gear = kit["Part"]("Gear")
    kit["cleaver"](gear)
    gear.verts = [tuple(Vector(v) + joints["hand_r"] - Vector((0.310, 0.0, 0.868))) for v in gear.verts]
    up = joints["head"].z - THIEF_JOINTS["neck"][2]
    for s in (1, -1):
        gear.loft([(0.043 * s, 0.093, 1.672 + up, 0.002, 0.002), (0.043 * s, 0.095, 1.660 + up, 0.013, 0.010), (0.043 * s, 0.093, 1.648 + up, 0.002, 0.002)], "soul", "head", 8)
    arm = rig(body, gear.build(keep=0.5), joints=joints)

    guard = {"arm_r": (25, 18, 0), "fore_r": (60, 0, 0), "arm_l": (45, -14, 0), "fore_l": (55, 0, 0), "spine": (-14, 0, 0), "head": (10, 0, 0)}
    clip(arm, "idle", {
        0: {**guard},
        30: {"spine": (-18, 0, 4, 0, 0, -0.015), "head": (12, 6, -6), "arm_l": (52, -16, 0)},
        60: {**guard}})
    clip(arm, "walk", walk_cycle(36, 36, 16, 0.045, 30, {"arm_r": (38, 24, 0), "fore_r": (70, 0, 0), "arm_l": (62, -18, 0), "fore_l": (45, 0, 0)}))
    # 36 ticks of warning: the club goes up and waits, then falls in 7
    clip(arm, "attack", {
        0: {**guard},
        16: {"root": (0, 0, 0, 0, -0.05, 0), "spine": (22, 0, -24), "hips": (0, 0, -8), "head": (-12, 0, 20), "arm_r": (175, 14, 0), "fore_r": (35, 0, 0), "hand_r": (10, 0, 0), "arm_l": (75, -20, 0), "leg_r": (-20, 0, 0), "shin_r": (-10, 0, 0), "leg_l": (22, 0, 0), "shin_l": (-26, 0, 0)},
        34: {"root": (0, 0, 0, 0, -0.08, 0.02), "spine": (28, 0, -30), "arm_r": (190, 14, 0), "fore_r": (45, 0, 0)},
        40: {"root": (0, 0, 0, 0, 0.12, -0.05), "spine": (-42, 0, 16), "hips": (0, 0, 10), "head": (20, 0, -10), "arm_r": (55, 0, 12), "fore_r": (8, 0, 0), "hand_r": (-40, 0, 0), "arm_l": (-30, -25, 0), "leg_r": (34, 0, 0), "shin_r": (-34, 0, 0), "leg_l": (-24, 0, 0)},
        62: {"spine": (-46, 0, 16), "arm_r": (45, 0, 12)},
        91: {**guard, "root": (0, 0, 0), "hips": (0, 0, 0), "hand_r": (0, 0, 0), "leg_r": (0, 0, 0), "shin_r": (0, 0, 0), "leg_l": (0, 0, 0), "shin_l": (0, 0, 0)}})
    clip(arm, "hurt", {
        0: {"root": (10, 0, 0), "spine": (34, 0, 14), "head": (30, 0, -20), "arm_r": (60, 45, 0), "arm_l": (60, -45, 0), "fore_r": (20, 0, 0), "fore_l": (20, 0, 0), "leg_r": (24, 0, 0), "shin_r": (-30, 0, 0)},
        6: {"root": (14, 0, 0), "spine": (38, 0, 18), "head": (36, 0, -24)},
        20: {**guard, "root": (0, 0, 0), "leg_r": (0, 0, 0), "shin_r": (0, 0, 0)}})
    clip(arm, "death", {
        0: {"spine": (34, 0, 14), "head": (30, 0, -20), "arm_r": (80, 50, 0), "arm_l": (80, -50, 0)},
        12: {"spine": (48, 0, 0), "head": (50, 0, 30), "arm_r": (150, 60, 0), "arm_l": (140, -60, 0), "leg_r": (50, 0, 0), "leg_l": (-30, 0, 0), "shin_r": (-60, 0, 0), "shin_l": (-60, 0, 0)},
        30: {"spine": (20, 0, 0), "head": (10, 0, 60), "arm_r": (110, 70, 0), "arm_l": (110, -70, 0), "leg_r": (20, 0, 0), "leg_l": (10, 0, 0)}})
    arm.animation_data.action = None
    export("skeleton", True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "skeleton.blend"))


# measured on the generated models at 1.95 m
EMBER_JOINTS = {"shoulder": (0.23, -0.09, 1.34), "elbow": (0.45, -0.04, 1.29), "wrist": (0.67, 0.05, 1.19), "hand": (0.75, 0.13, 1.14),
                "neck": (0.13, -0.05, 1.50), "spine": (0, -0.06, 1.07), "hip": (0.13, -0.03, 0.85), "knee": (0.28, 0.04, 0.55), "ankle": (0.39, -0.07, 0.12)}
OVERSEER_JOINTS = {"shoulder": (0.38, -0.09, 1.40), "elbow": (0.53, -0.09, 1.24), "wrist": (0.75, 0.01, 0.95), "hand": (0.80, 0.07, 0.80),
                   "neck": (0.13, 0.0, 1.50), "horns": (0, 0, 1.71), "reach": (0, 0, 0.40), "spine": (0, -0.05, 1.08), "hip": (0.20, -0.03, 0.85), "knee": (0.30, 0.08, 0.50), "ankle": (0.36, -0.05, 0.13)}


def eyes(gear, places, up, size):
    for x, y, z in places:
        for s in (1, -1):
            gear.loft([(x * s, y, z + up + size, 0.002, 0.002), (x * s, y + 0.002, z + up, size, size * 0.8), (x * s, y, z + up - size, 0.002, 0.002)], "soul", "head", 8)


def falls(arm, guard):
    """The clips that every undead shares."""
    clip(arm, "hurt", {
        0: {"root": (10, 0, 0), "spine": (34, 0, 14), "head": (30, 0, -20), "arm_r": (60, 45, 0), "arm_l": (60, -45, 0), "fore_r": (20, 0, 0), "fore_l": (20, 0, 0), "leg_r": (24, 0, 0), "shin_r": (-30, 0, 0)},
        6: {"root": (14, 0, 0), "spine": (38, 0, 18), "head": (36, 0, -24)},
        20: {**guard, "root": (0, 0, 0), "leg_r": (0, 0, 0), "shin_r": (0, 0, 0)}})
    clip(arm, "death", {
        0: {"spine": (34, 0, 14), "head": (30, 0, -20), "arm_r": (80, 50, 0), "arm_l": (80, -50, 0)},
        12: {"spine": (48, 0, 0), "head": (50, 0, 30), "arm_r": (150, 60, 0), "arm_l": (140, -60, 0), "leg_r": (50, 0, 0), "leg_l": (-30, 0, 0), "shin_r": (-60, 0, 0), "shin_l": (-60, 0, 0)},
        30: {"spine": (20, 0, 0), "head": (10, 0, 60), "arm_r": (110, 70, 0), "arm_l": (110, -70, 0), "leg_r": (20, 0, 0), "leg_l": (10, 0, 0)}})


def finish(arm, name):
    arm.animation_data.action = None
    export(name, True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), name + ".blend"))


def ember():
    """Lança-Brasa: throws a burning coal."""
    reset()
    kit = forge()
    k = 2.05 / 1.95
    body = kit["load"]("ember_v1", 90, 2.05, 17000, 1024, 2.0)
    body.name = body.data.name = "Ember"
    measured = kit["scaled"](EMBER_JOINTS, k)
    joints = kit["stand"](body, measured, {"half": 0.18, "front": 0.045, "back": -0.13, "top": 1.03, "low": 0.14}, fingers=(20, 15), arm_down=(0.24, 0.0, -1), fore_down=(0.14, 0.06, -1), toes=10)
    gear = kit["Part"]("Gear")
    eyes(gear, [(0.037 * k, 0.082 * k, 1.664 * k)], joints["head"].z - measured["neck"][2], 0.014)
    legs_of(joints)
    arm = rig(body, gear.build(), joints=joints)
    guard = {"arm_r": (38, 24, 0), "fore_r": (85, 0, 0), "hand_r": (20, 0, 0), "arm_l": (30, -20, 0), "fore_l": (70, 0, 0), "spine": (-10, 0, 0), "head": (6, 0, 0)}
    clip(arm, "idle", {
        0: {**guard},
        35: {"spine": (-14, 0, 5, 0, 0, -0.012), "head": (10, 5, -8), "arm_r": (46, 28, 0), "arm_l": (36, -24, 0)},
        70: {**guard}})
    clip(arm, "walk", walk_cycle(42, 28, 12, 0.03, 18, {"arm_r": (46, 24, 0), "fore_r": (88, 0, 0), "arm_l": (40, -22, 0), "fore_l": (70, 0, 0)}))
    # lifts the coal behind the head, holds it as the warning, throws it over the shoulder
    legs = {"leg_r": (-22, 0, 0), "shin_r": (-26, 0, 0), "foot_r": (12, 0, 0), "leg_l": (26, 0, 0), "shin_l": (-22, 0, 0), "foot_l": (0, 0, 0)}
    flat = {p + s: (0, 0, 0) for p in ("leg_", "shin_", "foot_") for s in "rl"}
    flow(arm, "attack", {
        0: {**guard, **flat, "root": (0, 0, 0), "hips": (0, 0, 0)},
        18: {"root": (0, 0, 0, 0, -0.06, 0), "hips": (0, 0, -22), "spine": (14, -6, -34), "head": (-4, 0, 48), "arm_r": (150, 34, -20), "fore_r": (80, 0, 0), "hand_r": (-20, 0, 0), "arm_l": (92, -10, 10), "fore_l": (18, 0, 0), **legs},
        32: {"root": (0, 0, 0, 0, -0.08, 0), "hips": (0, 0, -26), "spine": (20, -8, -40), "head": (-6, 0, 58), "arm_r": (162, 36, -24), "fore_r": (92, 0, 0), "hand_r": (-26, 0, 0), "arm_l": (98, -8, 14), "fore_l": (12, 0, 0), **legs},
        38: {"root": (0, 0, 0, 0, 0.10, 0), "hips": (0, 0, 20), "spine": (-26, 4, 26), "head": (14, 0, -30), "arm_r": (100, 6, 14), "fore_r": (6, 0, 0), "hand_r": (30, 0, 0), "arm_l": (-24, -34, 0), "fore_l": (40, 0, 0),
             "leg_r": (-34, 0, 0), "shin_r": (-16, 0, 0), "foot_r": (-10, 0, 0), "leg_l": (38, 0, 0), "shin_l": (-42, 0, 0), "foot_l": (4, 0, 0)},
        46: {"spine": (-34, 4, 38), "arm_r": (44, 0, 34), "fore_r": (18, 0, 0)},
        80: {**guard, **flat, "root": (0, 0, 0), "hips": (0, 0, 0)}})
    falls(arm, guard)
    finish(arm, "ember")


def overseer():
    """Capataz: the big one, with a slow blow and a jump."""
    reset()
    kit = forge()
    k = 2.45 / 1.95
    body = kit["load"]("overseer_v1", 90, 2.45, 34000, 2048, 1.6)
    body.name = body.data.name = "Overseer"
    measured = kit["scaled"](OVERSEER_JOINTS, k)
    joints = kit["stand"](body, measured, {"half": 0.16, "front": 0.13, "back": -9.0, "top": 1.13, "low": 0.28}, fingers=(40, 35), arm_down=(0.42, 0.0, -1), fore_down=(0.22, 0.12, -1), toes=6)
    gear = kit["Part"]("Gear")
    kit["cleaver"](gear)
    gear.verts = [tuple((Vector(v) - Vector((0.310, 0.0, 0.868))) * 1.75 + joints["hand_r"]) for v in gear.verts]
    eyes(gear, [(0.058 * k, 0.225 * k, 1.664 * k)], joints["head"].z - measured["neck"][2], 0.016)
    legs_of(joints)
    arm = rig(body, gear.build(keep=0.6), joints=joints)
    guard = {"arm_r": (18, 6, 0), "fore_r": (52, 0, 0), "arm_l": (22, -6, 0), "fore_l": (48, 0, 0), "spine": (-12, 0, 0), "head": (8, 0, 0)}
    flat = {p + s: (0, 0, 0) for p in ("leg_", "shin_", "foot_") for s in "rl"}
    rest = {**guard, **flat, "root": (0, 0, 0), "hips": (0, 0, 0), "hand_r": (0, 0, 0)}
    clip(arm, "idle", {
        0: {**guard},
        40: {"spine": (-17, 0, 3, 0, 0, -0.02), "head": (13, 3, -4), "arm_r": (22, 10, 0), "arm_l": (27, -10, 0)},
        80: {**guard}})
    clip(arm, "walk", walk_cycle(48, 28, 12, 0.05, 16, {"arm_r": (20, 8, 0), "fore_r": (55, 0, 0), "arm_l": (24, -8, 0), "fore_l": (45, 0, 0)}))
    low = {"leg_r": (30, 0, 0), "shin_r": (-62, 0, 0), "foot_r": (30, 0, 0), "leg_l": (42, 0, 0), "shin_l": (-70, 0, 0), "foot_l": (26, 0, 0)}
    flow(arm, "attack", {
        0: rest,
        18: {"root": (0, 0, 0, 0, -0.08, 0), "hips": (0, 0, -20), "spine": (14, 0, -36), "head": (-4, 0, 44), "arm_r": (120, 24, -30), "fore_r": (60, 0, 0), "hand_r": (0, 0, 0), "arm_l": (60, -10, 10),
             "leg_r": (-18, 0, 0), "shin_r": (-30, 0, 0), "foot_r": (14, 0, 0), "leg_l": (28, 0, 0), "shin_l": (-28, 0, 0), "foot_l": (2, 0, 0)},
        36: {"hips": (0, 0, -24), "spine": (18, 0, -42), "head": (-6, 0, 52), "arm_r": (134, 26, -34), "fore_r": (66, 0, 0)},
        42: {"root": (0, 0, 0, 0, 0.14, 0), "hips": (0, 0, 24), "spine": (-34, 0, 34), "head": (22, 0, -40), "arm_r": (62, 0, 34), "fore_r": (6, 0, 0), "hand_r": (-46, 0, 12), "arm_l": (-24, -20, 0),
             "leg_r": (-36, 0, 0), "shin_r": (-18, 0, 0), "foot_r": (-10, 0, 0), "leg_l": (46, 0, 0), "shin_l": (-50, 0, 0), "foot_l": (4, 0, 0)},
        58: {"spine": (-36, 0, 42), "head": (24, 0, -46), "arm_r": (50, 0, 44)},
        92: rest})
    # crouches, leaps and lands with the cleaver; the game moves the body forward
    clip(arm, "jump", {
        0: rest,
        24: {"root": (0, 0, 0, 0, -0.05, -0.30), "spine": (-34, 0, 0), "head": (26, 0, 0), "arm_r": (-30, 14, 0), "fore_r": (40, 0, 0), "arm_l": (-34, -14, 0), **low},
        32: {"root": (0, 0, 0, 0, 0, 0.55), "spine": (16, 0, 0), "head": (-4, 0, 0), "arm_r": (150, 10, -16), "fore_r": (50, 0, 0), "arm_l": (130, -10, 16), "leg_r": (-10, 0, 0), "shin_r": (-40, 0, 0), "foot_r": (-30, 0, 0), "leg_l": (30, 0, 0), "shin_l": (-60, 0, 0), "foot_l": (-20, 0, 0)},
        44: {"root": (0, 0, 0, 0, 0, 1.05), "spine": (22, 0, 0), "arm_r": (170, 10, -16), "fore_r": (62, 0, 0), "arm_l": (150, -10, 16), "leg_r": (44, 0, 0), "shin_r": (-80, 0, 0), "leg_l": (56, 0, 0), "shin_l": (-90, 0, 0)},
        56: {"root": (0, 0, 0, 0, 0.06, -0.30), "spine": (-48, 0, 0), "head": (36, 0, 0), "arm_r": (52, 0, -8), "fore_r": (6, 0, 0), "hand_r": (-30, 0, 0), "arm_l": (50, 0, 8), "fore_l": (10, 0, 0), **low},
        74: {"root": (0, 0, 0, 0, 0.06, -0.26), "spine": (-44, 0, 0)},
        100: rest})
    falls(arm, guard)
    finish(arm, "overseer")


KING_JOINTS = {"shoulder": (0.39, -0.06, 1.42), "elbow": (0.56, -0.04, 1.27), "wrist": (0.78, 0.08, 1.03), "hand": (0.85, 0.14, 0.92), "reach": (0, 0, 0.50),
               "neck": (0.15, 0.02, 1.50), "horns": (0, 0, 9), "nape": (0, -0.07, 0), "spine": (0, 0, 1.08), "hip": (0.22, 0.0, 0.82), "knee": (0.34, 0.10, 0.49), "ankle": (0.38, -0.08, 0.13)}


def king():
    """Rei Migalha, the boss. The three attacks follow the times of the GDD."""
    reset()
    kit = forge()
    k = 3.2 / 1.95
    body = kit["load"]("king_v1", 90, 3.2, 70000, 2048, 1.4)
    body.name = body.data.name = "King"
    measured = kit["scaled"](KING_JOINTS, k)
    joints = kit["stand"](body, measured, {"half": 0.135 * k, "front": 0.13 * k, "back": -0.14 * k, "back_half": 0.3 * k, "top": 0.93 * k, "low": 0.14 * k},
                          fingers=(35, 30), arm_down=(0.42, 0.0, -1), fore_down=(0.24, 0.12, -1), toes=6)
    gear = kit["make_sword_legendary"]()
    gear.verts = [tuple(Vector(v) * 2.3 + joints["hand_r"]) for v in gear.verts]
    gear.mats = ["soul" if m == "glow" else m for m in gear.mats]
    eyes(gear, [(0.047 * k, 0.215 * k, 1.688 * k)], joints["head"].z - measured["neck"][2], 0.022)
    legs_of(joints)
    arm = rig(body, gear.build(), joints=joints)
    guard = {"arm_r": (16, 6, 0), "fore_r": (44, 0, 0), "arm_l": (18, -6, 0), "fore_l": (40, 0, 0), "spine": (-8, 0, 0), "head": (4, 0, 0)}
    flat = {p + s: (0, 0, 0) for p in ("leg_", "shin_", "foot_") for s in "rl"}
    rest = {**guard, **flat, "root": (0, 0, 0), "hips": (0, 0, 0), "hand_r": (0, 0, 0)}
    stance = {"leg_r": (-20, 0, 0), "shin_r": (-28, 0, 0), "foot_r": (14, 0, 0), "leg_l": (30, 0, 0), "shin_l": (-32, 0, 0), "foot_l": (2, 0, 0)}
    lunge = {"leg_r": (-38, 0, 0), "shin_r": (-18, 0, 0), "foot_r": (-10, 0, 0), "leg_l": (48, 0, 0), "shin_l": (-52, 0, 0), "foot_l": (4, 0, 0)}
    clip(arm, "idle", {
        0: {**guard},
        45: {"spine": (-12, 0, 3, 0, 0, -0.03), "head": (9, 4, -6), "arm_r": (20, 10, 0), "arm_l": (24, -10, 0)},
        90: {**guard}})
    clip(arm, "walk", walk_cycle(60, 24, 10, 0.06, 14, {"arm_r": (18, 8, 0), "fore_r": (50, 0, 0), "arm_l": (20, -8, 0), "fore_l": (40, 0, 0)}))
    flow(arm, "roar", {
        0: rest,
        22: {"root": (0, 0, 0, 0, -0.08, 0), "spine": (-34, 0, 0), "head": (26, 0, 0), "arm_r": (50, -4, 10), "fore_r": (84, 0, 0), "arm_l": (50, 4, -10), "fore_l": (84, 0, 0), **stance},
        36: {"spine": (26, 0, 0), "head": (24, 0, 0), "arm_r": (26, 62, 0), "fore_r": (34, 0, 0), "hand_r": (10, 0, 0), "arm_l": (26, -62, 0), "fore_l": (34, 0, 0), **stance},
        66: {"spine": (30, 0, 4), "head": (28, 0, -6), "arm_r": (30, 68, 0), "arm_l": (30, -68, 0)},
        90: rest})
    # Varredura 48 / 9 / 72: the blade waits far to the right, then crosses the whole front
    flow(arm, "sweep", {
        0: rest,
        28: {"root": (0, 0, 0, 0, -0.10, 0), "hips": (0, 0, -24), "spine": (2, 0, -44), "head": (0, 0, 54), "arm_r": (82, 10, -72), "fore_r": (40, 0, 0), "hand_r": (-50, 0, -24), "arm_l": (56, -8, 20), **stance},
        47: {"hips": (0, 0, -30), "spine": (4, 0, -52), "head": (0, 0, 64), "arm_r": (84, 12, -80), "fore_r": (44, 0, 0), "hand_r": (-48, 0, -30)},
        57: {"root": (0, 0, 0, 0, 0.20, 0), "hips": (0, 0, 28), "spine": (-24, 0, 52), "head": (14, 0, -58), "arm_r": (80, 0, 66), "fore_r": (6, 0, 0), "hand_r": (-80, 0, 20), "arm_l": (-34, -30, 0), **lunge},
        78: {"hips": (0, 0, 28), "spine": (-26, 0, 60), "head": (16, 0, -62), "arm_r": (70, 0, 78), "fore_r": (16, 0, 0)},
        129: rest})
    # Investida 60 / 30 / 96: crouches behind the blade, runs with the point ahead; the game moves the body
    run = lambda s: {"leg_r": (46 * s, 0, 0), "shin_r": (-30 - 26 * s, 0, 0), "foot_r": (0, 0, 0), "leg_l": (-46 * s, 0, 0), "shin_l": (-30 + 26 * s, 0, 0), "foot_l": (0, 0, 0)}
    point = {"spine": (-46, 0, -14), "head": (38, 0, 14), "arm_r": (104, 0, 4), "fore_r": (22, 0, 0), "hand_r": (-76, 0, 0), "arm_l": (-46, -24, 0), "fore_l": (40, 0, 0), "hips": (0, 0, -10)}
    flow(arm, "charge", {
        0: rest,
        34: {"root": (0, 0, 0, 0, -0.25, 0), "hips": (0, 0, -26), "spine": (-22, 0, -34), "head": (20, 0, 52), "arm_r": (30, 14, -30), "fore_r": (104, 0, 0), "hand_r": (-60, 0, 0), "arm_l": (84, -6, 0), "fore_l": (20, 0, 0),
             "leg_r": (-14, 0, 0), "shin_r": (-54, 0, 0), "foot_r": (28, 0, 0), "leg_l": (46, 0, 0), "shin_l": (-66, 0, 0), "foot_l": (16, 0, 0)},
        58: {"root": (0, 0, 0, 0, -0.32, 0), "spine": (-28, 0, -40), "head": (24, 0, 60), "arm_r": (24, 14, -36), "fore_r": (112, 0, 0)},
        66: {"root": (0, 0, 0), **point, **run(-1)},
        74: {**point, **run(1)},
        82: {**point, **run(-1)},
        90: {**point, **run(1)},
        112: {"root": (0, 0, 0, 0, 0.10, 0), "spine": (-40, 0, 6), "head": (30, 0, -6), "arm_r": (56, 0, 10), "fore_r": (20, 0, 0), "hand_r": (-50, 0, 0), "arm_l": (20, -10, 0), **lunge},
        186: rest})
    # Pancada 78 / 12 / 120: both hands over the crown, then the whole weight on the floor
    kneel = {"leg_r": (4, 0, 0), "shin_r": (-84, 0, 0), "foot_r": (40, 0, 0), "leg_l": (70, 0, 0), "shin_l": (-84, 0, 0), "foot_l": (14, 0, 0)}
    flow(arm, "slam", {
        0: rest,
        44: {"root": (0, 0, 0, 0, -0.12, 0), "spine": (20, 0, -8), "head": (-10, 0, 8), "arm_r": (158, 6, -18), "fore_r": (44, 0, 0), "hand_r": (10, 0, 0), "arm_l": (150, -6, 18), "fore_l": (46, 0, 0), **stance},
        77: {"root": (0, 0, 0, 0, -0.18, 0), "spine": (27, 0, -8), "head": (-14, 0, 8), "arm_r": (170, 6, -18), "fore_r": (54, 0, 0), "hand_r": (16, 0, 0), "arm_l": (162, -6, 18), "fore_l": (56, 0, 0)},
        87: {"root": (0, 0, 0, 0, 0.24, 0), "spine": (-54, 0, 0), "head": (42, 0, 0), "arm_r": (62, 0, -10), "fore_r": (8, 0, 0), "hand_r": (-22, 0, 0), "arm_l": (58, 0, 10), "fore_l": (14, 0, 0), **kneel},
        130: {"root": (0, 0, 0, 0, 0.24, 0), "spine": (-50, 0, 0), "head": (36, 0, 0), "arm_r": (58, 0, -10), "arm_l": (52, 0, 10), **kneel},
        210: rest})
    falls(arm, guard)
    finish(arm, "king")


# --- items: grip at the origin, blade toward +Y, edge up (Z) ----------------

def gear(name):
    reset()
    forge()["make_" + name]().build(keep=FEWER.get(name, 1.0))
    export(name)


# Pieces of the map made from a generated body. The front of every source looks to +X.
# name: (turn, (width, depth, height), faces, texture, light, color left in the paint). A depth of None keeps the proportion of the source.
CARVED = {
    "wall": (-90, (4.3, None, 3.1), 14000, 1024, 0.75, 0.3),
    "gate": (90, (8.6, None, 7.9), 40000, 2048, 1.1, 0.85),
    "castle": (90, (58, None, 52), 60000, 2048, 0.5, 0.15),
    "pillar": (0, (1.75, 1.75, 3.2), 16000, 1024, 1.6, 0.9),
    "statue": (90, (None, None, 4.6), 24000, 1024, 1.4, 0.6),
    "brazier": (0, (None, None, 1.35), 12000, 1024, 1.5, 0.9),
}


def mute(tools, ob, color):
    """Takes color out of the paint. 1 keeps it, 0 leaves grey."""
    for node in ob.active_material.node_tree.nodes:
        if node.type == "TEX_IMAGE" and node.image and "olor" in node.image.name:
            p = tools["read"](node.image)
            grey = p[:, :, :3].mean(2, keepdims=True)
            p[:, :, :3] = grey + (p[:, :, :3] - grey) * color
            node.image.pixels.foreach_set(p.ravel())
            node.image.update()
            node.image.pack()


def carved(name):
    turn, size, faces, texture, bright, color = CARVED[name]
    reset()
    tools = forge()
    ob = tools["load"](name + "_v1", turn, size[2], faces, texture, bright)
    points = tools["coords"](ob)
    low, high = points.min(0), points.max(0)
    fit = [wanted / (high[i] - low[i]) if wanted else 1.0 for i, wanted in enumerate(size)]
    if size[1] is None:
        fit[1] = fit[0]
    ob.data.transform(Matrix.Diagonal((*fit, 1)) @ Matrix.Translation((0, -(low[1] + high[1]) / 2, 0)))
    ob.name = name
    mute(tools, ob, color)
    if name == "brazier":
        fire = tools["Part"]("fire")
        for k in range(9):
            a, r = math.tau * k / 9, 0.0 if k == 0 else 0.26
            tools["flame"](fire, (math.cos(a) * r, math.sin(a) * r, 1.18), 0.80 if k == 0 else 0.34 + 0.05 * (k * 5 % 4), 0.16 if k == 0 else 0.09, k)
        fire.build()
    export(name)


# Items made from a generated body. The gem takes the color of the rarity, so its material is called "glow".
# Swords: (length, where the pommel starts, blade up in the source, gem along the sword, gem size, light, color left in the paint)
BLADES = {
    "sword_balanced": (1.43, -0.19, True, 0.238, (0.080, 0.024, 0.020), 1.7, 0.75),
    "sword_light": (1.39, -0.19, True, 0.244, (0.062, 0.022, 0.022), 1.7, 0.35),
    "sword_broad": (1.57, -0.23, True, 0.306, (0.088, 0.026, 0.026), 1.7, 0.7),
    "sword_legendary": (1.63, -0.21, False, 0.055, (0.060, 0.026, 0.026), 1.6, 0.9),
}
# Others: (height, gem height from 0 to 1, gem size, light)
WORN = {"armor": (0.74, 0.667, (0.042, 0.020, 0.042), 2.0), "amulet": (0.69, 0.324, (0.042, 0.024, 0.064), 1.5)}


def jewel(at, size):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1, location=at)
    gem = bpy.context.object
    gem.scale = size
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    gem.data.materials.append(bpy.data.materials.new("glow"))


def blade(name):
    length, start, is_up, gem, size, bright, color = BLADES[name]
    reset()
    tools = forge()
    ob = tools["load"](name + "_v1", 0, length, 14000, 1024, bright)
    mute(tools, ob, color)
    points = tools["coords"](ob)
    middle = (points[:, 0].min() + points[:, 0].max()) / 2
    # the blade goes from +Z to +Y, which the hand holds
    if is_up:
        ob.data.transform(Matrix.Translation((0, start, 0)) @ Matrix.Rotation(-math.pi / 2, 4, "X") @ Matrix.Translation((-middle, 0, 0)))
    else:
        ob.data.transform(Matrix.Translation((0, start + length, 0)) @ Matrix.Rotation(math.pi / 2, 4, "X") @ Matrix.Translation((-middle, 0, 0)))
    points = tools["coords"](ob)
    near = abs(points[:, 1] - (start + gem * length)) < 0.02
    jewel((0, start + gem * length, (points[near, 2].min() + points[near, 2].max()) / 2), size)
    ob.name = name
    export(name)


def worn(name):
    height, gem, size, bright = WORN[name]
    reset()
    tools = forge()
    ob = tools["load"](name + "_v1", 90, height, 16000, 1024, bright)
    points = tools["coords"](ob)
    ob.data.transform(Matrix.Translation((0, -(points[:, 1].min() + points[:, 1].max()) / 2, -height / 2)))
    points = tools["coords"](ob)
    up = (gem - 0.5) * height
    near = (abs(points[:, 0]) < size[0]) & (abs(points[:, 2] - up) < size[2])
    jewel((0, points[near, 1].max() - size[1] * 0.3, up), size)
    ob.name = name
    export(name)


BUILDS = {"hero": hero, "skeleton": skeleton, "ember": ember, "overseer": overseer, "king": king}
for item in ("sword_balanced", "sword_light", "sword_broad", "sword_legendary", "armor", "amulet", "coin", "orb", "pillar", "wall", "brazier",
             "gate", "statue", "rubble", "candles", "tree", "castle"):
    BUILDS[item] = lambda item=item: gear(item)
for item in BLADES:
    BUILDS[item] = lambda item=item: blade(item)
for item in WORN:
    BUILDS[item] = lambda item=item: worn(item)
for item in CARVED:
    BUILDS[item] = lambda item=item: carved(item)

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(BUILDS)
    for build in wanted:
        BUILDS[build]()
    print("MODELS DONE")
