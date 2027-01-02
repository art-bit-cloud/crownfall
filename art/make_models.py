"""Builds every model of the game and exports it to assets/models.
Usage: blender --background --factory-startup --python art/make_models.py [-- hero sword_light ...]
Characters face +Y in Blender, which becomes -Z in Godot. Clips run at 60 FPS, so 1 frame = 1 tick.
"""
import json
import math
import os
import sys
import bpy
import numpy as np
import bmesh
from mathutils import Euler, Matrix, Vector
from mathutils.kdtree import KDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import heroes
import monsters
import valley
import motion
import pack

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


def rig(*meshes, joints=None, cape=None, extra=()):
    data = bpy.data.armatures.new("Rig")
    arm = bpy.data.objects.new("Rig", data)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    joints = joints or {}
    extra = list(extra) + ([("tabard", "hips", None)] if "tabard" in joints else [])
    # the weapon turns inside the fist, so that the wrist stays straight
    extra += [("grip_r", "hand_r", None)] if "grip_r" in joints else []
    bones = [b for b in BONES if not (cape is not None and b[0].startswith("cape"))] + extra + [(name, "spine", at) for name, at in (cape or {}).items()]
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
            turn = motion.straighten(bone, pose.parent.name if pose.parent else None, turn)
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
        17: {**bent, "root": (-286, 6, -4), "head": (-20, 0, 0), "grip_r": (-64, 0, 0), "leg_r": (98, 0, 0), "shin_r": (-104, 0, 0)},
        21: {"root": (-338, 0, 0), "spine": (-34, 0, 10), "head": (14, 0, -6), "arm_r": (30, -16, 10), "fore_r": (40, 0, 0), "hand_r": (-20, 0, 0), "grip_r": (-70, 0, -10), "arm_l": (24, 18, -8), "fore_l": (50, 0, 0),
             "leg_r": (84, 0, 0), "shin_r": (-92, 0, 0), "foot_r": (4, 0, 0), "leg_l": (22, 0, 0), "shin_l": (-104, 0, 0), "foot_l": (-10, 0, 0)},
        25: {"root": (-356, 0, 0), "spine": (-30, 0, 8), "head": (18, 0, -4), "arm_r": (6, -15, 8), "fore_r": (26, 0, 0), "grip_r": (-36, 0, -8), "arm_l": (10, 14, -8), "fore_l": (34, 0, 0),
             "leg_r": (66, 0, 0), "shin_r": (-78, 0, 0), "foot_r": (10, 0, 0), "leg_l": (-6, 0, 0), "shin_l": (-74, 0, 0), "foot_l": (-10, 0, 0)},
        28: {**guard, "root": (-360, 0, 0), "spine": (-24, 0, 4), "head": (14, 0, 0), "leg_r": (46, 0, 0), "shin_r": (-60, 0, 0), "foot_r": (14, 0, 0), "leg_l": (-16, 0, 0), "shin_l": (-50, 0, 0), "foot_l": (-4, 0, 0)}}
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
    with open(HERO_BONES, "w", encoding="utf8") as file:
        json.dump({name: [round(v, 5) for v in at] for name, at in joints.items()}, file, indent=1)
    # the first body only says where the joints are, because all the clips and sets were made on them
    bpy.data.objects.remove(body)
    body = suited(kit, "eagle", joints)
    body.name = body.data.name = "Base"
    LEG[:] = [joints["leg_r"].z, (joints["leg_r"] - joints["shin_r"]).length, (joints["shin_r"] - joints["foot_r"]).length, joints["foot_r"].z]
    arm = rig(body, joints=joints, cape={}, extra=hero_skirt()[1])

    # from the photo of the owner of the game: the arms fall with their weight and the elbows point back and a little out
    left_arm = {"arm_l": (-5, 12, -8), "fore_l": (18, 0, 0)}
    # the sword on the back and both arms down
    loose = {"arm_r": (-5, -12, 8), "fore_r": (18, 0, 0), "hand_r": (0, 0, 0), "grip_r": (0, 0, 0), **left_arm}
    # the right hand goes over the left shoulder, where the grip is
    reach = {"spine": (2, 0, 18), "head": (8, 0, 22), "arm_r": (110, 0, 88), "fore_r": (28, 0, 0), "hand_r": (0, 0, 0), "grip_r": (0, 0, 0), "arm_l": (-10, -16, 0), "fore_l": (24, 0, 0)}
    raised = {"spine": (2, 0, 6), "head": (2, 0, 4), "arm_r": (140, 6, 24), "fore_r": (40, 0, 0), "hand_r": (0, 0, 0), "grip_r": (0, 0, 0)}
    flat = {"spine": (0, 0, 0), "head": (0, 0, 0)}
    heroes.warrior(sys.modules[__name__], arm, body, loose, reach, raised)
    arm.animation_data.action = None
    kit["cut_pieces"](body)
    export("hero", True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "hero.blend"))


# --- sets of armor, worn on the skeleton of the hero ---

HERO_BONES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "hero_bones.json")


def ramp(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# Joints read from each generated body, right side, in meters. "pad": the shoulder plate, which turns in one piece.
SETS = {
    "lava": {
        "source": ("lava_v1", 90, 2.13, 70000, 2048, 1.15),
        "joints": {"shoulder": (0.245, -0.095, 1.50), "elbow": (0.515, -0.05, 1.415), "wrist": (0.76, 0.08, 1.41), "hand": (0.845, 0.155, 1.40),
                   "neck": (0.14, -0.03, 1.60), "spine": (0, -0.01, 1.16), "hip": (0.13, 0.02, 1.00), "knee": (0.19, 0.02, 0.53), "ankle": (0.237, -0.063, 0.137),
                   "cuff": (-0.065, 0.005), "fin": (0.095, 0.115), "knee_band": (0.035, 0.08)},
        "tabard": {"half": 0.115, "back_half": 0.085, "back_free": 0.62, "front": 0.11, "back": -0.10, "top": 1.04, "low": 0.40},
        "pad": lambda x, y, z: np.where(x > 0.47, ramp(1.525, 1.54, z), ramp(1.44, 1.51, z)) * ramp(0.17, 0.23, x) * (1 - ramp(0.64, 0.68, x)),
        "embers": 2.5,
    },
    # From the picture of the owner of the game: eagle on the left shoulder, broken bell and crown, torn skirt.
    "eagle": {
        "source": ("eagle_v1", 90, 2.0, 70000, 2048, 1.55),
        "metal": 0.5,
        "joints": {"shoulder": (0.205, -0.01, 1.565), "elbow": (0.312, 0.0, 1.276), "wrist": (0.358, 0.07, 1.042), "hand": (0.362, 0.088, 0.965), "reach": (0, 0, 0.83),
                   "neck": (0.135, 0.01, 1.69), "spine": (0, -0.01, 1.24), "hip": (0.115, 0.0, 1.06), "knee": (0.16, 0.03, 0.605), "ankle": (0.205, -0.03, 0.17),
                   "gap": ((0.80, 0.325, 0.01), (0.90, 0.300, 0.01), (1.00, 0.275, 0.012), (1.10, 0.275, 0.012), (1.20, 0.225, 0.015), (1.25, 0.212, 0.018), (1.30, 0.190, 0.022), (1.40, 0.172, 0.03), (1.50, 0.165, 0.04), (1.70, 0.17, 0.05))},
        "pad": lambda x, y, z: ramp(1.40, 1.50, z) * ramp(0.165, 0.215, x),
        "fit": {"pad_turn": 5, "cloth": lambda ob, p, w: eagle_cloth(ob, p, w)},
    },
}
# The torn cloth around the hips of the first hero: chains of two bones, on both sides of the opening at the back.
SKIRT = ((48, 90, 128, 158, 202, 232, 270, 312), 1.00, 0.78, 0.55, (0.23, 0.13, -0.17), (0.30, 0.10, -0.21))


def eagle_cloth(ob, p, w):
    """The cloth is found by its red paint. It leaves the legs and hangs from the chains of the skirt, and the scarf stays with the chest."""
    kit = sys.modules["generated_model"] if "generated_model" in sys.modules else __import__("generated_model")
    image = next(n for n in ob.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name).image
    paint = kit.read(image)
    size = paint.shape[0]
    count = len(p)
    uv = np.empty(len(ob.data.loops) * 2, np.float32)
    ob.data.uv_layers.active.data.foreach_get("uv", uv)
    uv = (uv.reshape(-1, 2) * size).astype(int) % size
    of = np.empty(len(ob.data.loops), np.int32)
    ob.data.loops.foreach_get("vertex_index", of)
    c = np.zeros((count, 3))
    c[of] = paint[uv[:, 1], uv[:, 0], :3]
    red = (c[:, 0] > 1.6 * c[:, 1]) & (c[:, 0] > 1.4 * c[:, 2]) & (c[:, 0] > 0.07)
    tree = KDTree(count)
    for i, at in enumerate(p):
        tree.insert(at, i)
    tree.balance()
    near = np.array([[i for _, i, _ in tree.find_n(at, 14)] for at in p])
    share = red[near].mean(1)
    x, y, z = p.T
    front = (np.abs(x) < 0.105) & (y > 0.105) & (z < 1.03) & (z > 0.30)
    # distance from the bones of the leg on that side
    t = np.clip((1.06 - z) / 0.455, 0, 1)
    out, ahead = np.abs(x) - (0.115 + 0.045 * t), y - 0.03 * t
    leg, way = np.hypot(out, ahead), np.degrees(np.arctan2(out, ahead)) % 360
    # the cloth is a shell around the thigh, farther at the back; in front and at the knee only the paint tells it from the plates
    shell = np.where((way > 112) & (way < 225), 0.122, 0.102) + 0.018 * (z < 0.58)
    arms = sum(np.asarray(w[bone + side]) for bone in ("arm_", "fore_", "hand_") for side in "rl")
    free = ~front & (z < 1.0) & (z > 0.46) & (arms < 0.3) & (way < 225)
    # the plate of the knee stands as far from the bone as the cloth does
    low = ((z < 0.60) | ((z < 0.74) & (way < 112))) & (share < 0.25)
    skirt = free & ~low & (((leg > shell) & (way > 30)) | ((leg > 0.08) & (share > 0.35)))
    # no lonely points on either side
    for _ in range(3):
        around = skirt[near].mean(1)
        skirt = free & np.where(skirt, around > 0.3, (around > 0.7) & ~low)
    for name in w:
        w[name] = np.where(skirt | front, 0, np.asarray(w[name]))
    hang = np.clip((1.03 - z) / 0.10, 0, 1)
    w["tabard"] = front * hang
    w["hips"] = w["hips"] + front * (1 - hang)
    angles, top, middle = SKIRT[0], SKIRT[1], SKIRT[2]
    around = np.degrees(np.arctan2(x, y + 0.02)) % 360
    fall, knee = np.clip((top - z) / 0.07, 0, 1), ramp(middle + 0.06, middle - 0.06, z)
    w["hips"] = w["hips"] + skirt * (1 - fall)
    for i, angle in enumerate(angles):
        half = np.zeros(count)
        for other, sign in ((i - 1, -1), (i + 1, 1)):
            mine = (around - angle) * sign >= 0
            closed = 0 <= other < len(angles) and {angle, angles[other]} != {158, 202}
            half = np.where(mine, np.clip(1 - np.abs(around - angle) / abs(angles[other] - angle), 0, 1) if closed else ((around < 180) == (angle < 180)) * 1.0, half)
        w["skirt%d_0" % i] = skirt * half * fall * (1 - knee)
        w["skirt%d_1" % i] = skirt * half * fall * knee
    # the helmet turns as one piece inside the scarf
    trunk = w["head"] + w["spine"]
    helmet = (z > 1.62) & (np.abs(x) < 0.125) & (share < 0.35) & ((z > 1.70) | (y > 0.07))
    w["head"], w["spine"] = np.where(helmet, trunk, 0), np.where(helmet, 0, trunk)
    # the hands hang beside the thighs, and where they touch the skin is one: it is cut there, or the glove stretches when the arm goes up
    fists = arms > 0.5
    below = sum(np.asarray(w[name]) for name in w if name.startswith(("leg_", "hips")))
    touching = (z < 1.15) & (arms > 0.003) & (below > 0.003)
    # the skin between the cloth and the legs would stretch like gum
    loose = skirt | front
    cut = bmesh.new()
    cut.from_mesh(ob.data)
    cut.verts.ensure_lookup_table()
    split = lambda f, kind: 0 < sum(bool(kind[v.index]) for v in f.verts) < len(f.verts)
    gone = [f for f in cut.faces if (min(v.co.z for v in f.verts) < 0.93 and split(f, loose)) or (max(v.co.z for v in f.verts) < 1.15 and split(f, fists)) or any(touching[v.index] for v in f.verts)]
    bmesh.ops.delete(cut, geom=gone, context="FACES_ONLY")
    # crumbs that were left without a neighbour
    seen, crumbs = set(), []
    for start in cut.faces:
        if start in seen:
            continue
        seen.add(start)
        island, line = [start], [start]
        while line:
            for edge in line.pop().edges:
                for face in edge.link_faces:
                    if face not in seen:
                        seen.add(face)
                        island.append(face)
                        line.append(face)
        if len(island) < 40 and max(f.calc_center_median().z for f in island) < 1.05:
            crumbs += island
    bmesh.ops.delete(cut, geom=crumbs, context="FACES_ONLY")
    cut.to_mesh(ob.data)
    cut.free()
    print("INFO cloth: %d points, front %d, helmet %d, bridges %d" % (skirt.sum(), front.sum(), helmet.sum(), len(gone)))
    print("INFO hands cut from the thighs: %d points" % touching.sum())
    # the bell came floating in front of the chest
    p = p.copy()
    bell = (np.abs(x) < 0.065) & (z > 1.40) & (z < 1.56) & (y > 0.160)
    p[bell, 1] -= 0.045
    return p


def hero_skirt():
    """({chain: angle}, extra bones for rig()). Every set has the same bones; the ones without a skirt do not use them."""
    chains, (_, extra) = monsters.skirt(SKIRT, Vector((0, -0.06, 0)), 1.0)
    return chains, extra


def suited(kit, name, joints):
    """A generated body in the pose of the skeleton of the hero."""
    data = SETS[name]
    body = kit["load"](*data["source"])
    kit["fit_set"](body, data["joints"], joints, data.get("tabard"), data.get("pad"), **data.get("fit", {}))
    if "metal" in data:
        # dark steel shows only what it reflects, and at night that is nothing
        image = next(n.image for n in body.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and "ORM" in n.image.name)
        paint = kit["read"](image)
        paint[:, :, 2] *= data["metal"]
        image.pixels.foreach_set(paint.astype(np.float32).ravel())
        image.update()
        image.pack()
    if "embers" in data:
        kit["add_embers"](body, data["embers"])
    return body


def armor_set(name):
    reset()
    kit = forge()
    with open(HERO_BONES, encoding="utf8") as file:
        joints = {bone: Vector(at) for bone, at in json.load(file).items()}
    body = suited(kit, name, joints)
    rig(*kit["cut_pieces"](body), joints=joints, cape={}, extra=hero_skirt()[1])
    export("set_" + name, True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "set_%s.blend" % name))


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
    # the cleaver turns inside the fist
    gear.weights = [{"grip_r": 1.0} if "hand_r" in w else w for w in gear.weights]
    joints["grip_r"] = joints["hand_r"].copy()
    arm = rig(body, gear.build(keep=0.5), joints=joints)
    pack.thief(arm)
    arm.animation_data.action = None
    export("skeleton", True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "skeleton.blend"))


# measured on the generated model at 1.95 m
ZOMBIE_JOINTS = {"shoulder": (0.26, -0.07, 1.56), "elbow": (0.40, -0.04, 1.33), "wrist": (0.555, 0.05, 1.10), "hand": (0.60, 0.10, 1.01),
                 "neck": (0.14, 0.0, 1.67), "spine": (0, -0.02, 1.13), "hip": (0.15, -0.06, 0.90), "knee": (0.25, -0.04, 0.53), "ankle": (0.305, -0.09, 0.13), "reach": (0, 0, 0.83),
                 "gap": ((0.84, 0.46, 0.03), (0.98, 0.41, 0.03), (1.10, 0.42, 0.03), (1.18, 0.38, 0.03), (1.26, 0.34, 0.03), (1.30, 0.32, 0.03), (1.34, 0.29, 0.04), (1.42, 0.26, 0.05), (1.50, 0.23, 0.05), (1.70, 0.23, 0.05))}


def zombie():
    """Morto da vila: bloated, with nothing in the hands."""
    reset()
    kit = forge()
    body = kit["load"]("zombie_v1", 90, 1.95, 17000, 1024, 1.7)
    body.name = body.data.name = "Zombie"
    joints = kit["stand"](body, ZOMBIE_JOINTS, {"half": 0.12, "front": 0.10, "back": -9, "top": 0.93, "low": 0.70}, fingers=(12, 10), arm_down=(0.30, 0.0, -1), fore_down=(0.16, 0.10, -1), toes=10)
    legs_of(joints)
    arm = rig(body, joints=joints)
    pack.zombie(arm)
    finish(arm, "zombie")


# measured on the generated model at 2 m, brought ahead by 0.09
SOLDIER_JOINTS = {"shoulder": (0.215, -0.05, 1.57), "elbow": (0.325, -0.045, 1.25), "wrist": (0.387, 0.04, 1.01), "hand": (0.39, 0.06, 0.93),
                  "neck": (0.16, 0.0, 1.68), "spine": (0, -0.05, 1.17), "hip": (0.125, -0.04, 0.95), "knee": (0.14, -0.05, 0.55), "ankle": (0.178, -0.08, 0.11), "reach": (0, 0, 0.78),
                  "skirt": (0.105, 0.12, 0.45), "stiff": (-0.32, -0.07, 0.105, 0.50, 1.49, 1.74)}
SOLDIER_GAP = ((0.78, 0.29, 0.03), (0.95, 0.29, 0.03), (1.10, 0.255, 0.03), (1.22, 0.205, 0.025), (1.35, 0.205, 0.02), (1.45, 0.195, 0.03), (1.55, 0.19, 0.05), (1.75, 0.19, 0.05))


def zombie_v2():
    """Soldado morto de Midland: the dead of the village in a new body (Meshy), with the same clips."""
    reset()
    kit = forge()
    k = 1.95 / 2
    body = kit["load"]("../meshy/zombie_v2", 180, 1.95, 20000, 2048, 1.6)
    body.data.transform(Matrix.Translation((0, 0.09 * k, 0)))
    body.name = body.data.name = "Zombie"
    measured = {**kit["scaled"](SOLDIER_JOINTS, k), "gap": [[v * k for v in row] for row in SOLDIER_GAP]}
    joints = kit["stand"](body, measured, fingers=(12, 10), arm_down=(0.24, 0.0, -1), fore_down=(0.14, 0.10, -1), toes=8)
    joints.pop("tabard")
    legs_of(joints)
    arm = rig(body, joints=joints)
    pack.zombie(arm)
    finish(arm, "zombie_v2")


# measured on the generated model at 2.25 m
MINOTAUR_JOINTS = {"shoulder": (0.335, -0.09, 1.76), "elbow": (0.475, -0.08, 1.50), "wrist": (0.66, 0.0, 1.22), "hand": (0.68, 0.06, 1.10),
                   "neck": (0.17, 0.0, 1.93), "horns": (0, 0, 2.0), "beard": (0.12, 0.09, 1.78), "spine": (0, -0.04, 1.36), "hip": (0.18, -0.02, 1.10), "knee": (0.275, 0.03, 0.64),
                   "ankle": (0.335, -0.09, 0.14), "reach": (0, 0, 0.88),
                   "gap": ((0.90, 0.46, 0.04), (1.04, 0.44, 0.04), (1.20, 0.41, 0.04), (1.28, 0.38, 0.04), (1.36, 0.33, 0.04), (1.44, 0.30, 0.04), (1.52, 0.275, 0.04), (1.60, 0.275, 0.05), (1.80, 0.30, 0.05))}


def minotaur():
    """Minotauro: horned, fast for its size, with nothing in the hands."""
    reset()
    kit = forge()
    body = kit["load"]("beastman_v1", 90, 2.25, 17000, 1024, 1.6)
    body.name = body.data.name = "Minotaur"
    joints = kit["stand"](body, MINOTAUR_JOINTS, None, fingers=(30, 26), arm_down=(0.34, 0.0, -1), fore_down=(0.18, 0.14, -1), toes=12)
    legs_of(joints)
    arm = rig(body, joints=joints)
    pack.minotaur(arm)
    finish(arm, "minotaur")


# measured on the generated model at 2.2 m, hat and all
MAGE_JOINTS = {"shoulder": (0.215, -0.06, 1.63), "elbow": (0.365, -0.07, 1.40), "wrist": (0.53, 0.0, 1.185), "hand": (0.575, 0.04, 1.09),
               "neck": (0.105, 0.0, 1.765), "horns": (0, 0, 1.80), "beard": (0.055, 0.075, 1.70), "spine": (0, -0.03, 1.20), "hip": (0.115, -0.02, 1.07), "knee": (0.17, -0.05, 0.60), "ankle": (0.245, -0.10, 0.12),
               "reach": (0, 0, 0.90),
               "gap": ((0.90, 0.41, 0.03), (1.09, 0.39, 0.03), (1.185, 0.36, 0.03), (1.30, 0.31, 0.03), (1.40, 0.265, 0.03), (1.50, 0.245, 0.04), (1.62, 0.225, 0.05), (1.80, 0.225, 0.05))}


def pipe(gear, up):
    """The pipe between the lips: a bent stem of dark wood with a ring of old gold, and a bowl with the coal alight."""
    gear.loft([(0.018, 0.098, 1.829 + up, 0.006, 0.004), (0.020, 0.150, 1.822 + up, 0.006, 0.005), (0.024, 0.205, 1.800 + up, 0.008, 0.007), (0.028, 0.250, 1.775 + up, 0.010, 0.010)], "sack", "head", 8)
    gear.loft([(0.023, 0.196, 1.806 + up, 0.010, 0.009), (0.024, 0.208, 1.799 + up, 0.011, 0.010)], "gold", "head", 10)
    gear.loft([(0.029, 0.262, 1.752 + up, 0.004, 0.004), (0.029, 0.264, 1.760 + up, 0.020, 0.020), (0.029, 0.266, 1.785 + up, 0.027, 0.027), (0.029, 0.268, 1.815 + up, 0.025, 0.025), (0.029, 0.269, 1.826 + up, 0.022, 0.022)], "sack", "head", 12)
    gear.loft([(0.029, 0.269, 1.822 + up, 0.026, 0.026), (0.029, 0.269, 1.830 + up, 0.026, 0.026)], "gold", "head", 12)
    gear.loft([(0.029, 0.269, 1.822 + up, 0.018, 0.018), (0.029, 0.269, 1.834 + up, 0.014, 0.014), (0.029, 0.269, 1.838 + up, 0.002, 0.002)], "flame", "head", 10)


def mage():
    """Mago da Fumaça: pale, with a wide hat and a pipe that never goes out."""
    reset()
    kit = forge()
    body = kit["load"]("mage_v1", 90, 2.2, 17000, 1024, 1.12)
    body.name = body.data.name = "Mage"
    joints = kit["stand"](body, MAGE_JOINTS, None, fingers=(16, 14), arm_down=(0.24, 0.0, -1), fore_down=(0.12, 0.10, -1), toes=10)
    gear = kit["Part"]("Gear")
    pipe(gear, joints["head"].z - MAGE_JOINTS["neck"][2])
    legs_of(joints)
    joints["grip_r"] = joints["hand_r"].copy()
    print("MAGE HEAD", joints["head"])
    arm = rig(body, gear.build(), joints=joints)
    pack.mage(arm)
    finish(arm, "mage")


# measured on the generated model at 2.25 m, the size of the Minotauro, whose movements it takes; it grows at the end
CYCLOPS_JOINTS = {"shoulder": (0.34, -0.12, 1.73), "elbow": (0.62, -0.08, 1.53), "wrist": (0.90, 0.02, 1.18), "hand": (0.91, 0.06, 1.02),
                  "neck": (0.14, 0.02, 1.95), "horns": (0, 0, 2.12), "beard": (0.13, 0.16, 1.84), "spine": (0, -0.04, 1.40), "hip": (0.19, 0.0, 1.08), "knee": (0.34, -0.01, 0.68),
                  "ankle": (0.43, -0.10, 0.14), "reach": (0, 0, 0.70),
                  "gap": ((0.70, 0.60, 0.04), (0.98, 0.58, 0.04), (1.17, 0.57, 0.05), (1.30, 0.50, 0.04), (1.42, 0.43, 0.04), (1.51, 0.40, 0.03), (1.59, 0.36, 0.04), (1.73, 0.33, 0.06), (1.95, 0.33, 0.06))}
CYCLOPS_GROWS = 1.45


def enlarge(arm, k):
    """The whole of it bigger: the skin, the bones and what the clips move."""
    for mesh in arm.children:
        mesh.data.transform(Matrix.Scale(k, 4))
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for bone in arm.data.edit_bones:
        bone.head, bone.tail = bone.head * k, bone.head * k + (bone.tail - bone.head)
    bpy.ops.object.mode_set(mode="OBJECT")
    for action in bpy.data.actions:
        for layer in action.layers:
            for strip in layer.strips:
                for bag in strip.channelbags:
                    for curve in bag.fcurves:
                        if curve.data_path.endswith("location"):
                            for key in curve.keyframe_points:
                                key.co.y *= k
                                key.handle_left.y *= k
                                key.handle_right.y *= k


def cyclops():
    """Ciclope: a giant with one eye, that tears stones from the ground."""
    reset()
    kit = forge()
    body = kit["load"]("cyclops_v1", 90, 2.25, 21000, 2048, 1.1)
    # it came polished as if it was wet
    for image in {n.image for slot in body.material_slots for n in slot.material.node_tree.nodes if n.type == "TEX_IMAGE" and n.image and n.image.name.endswith("rm")}:
        p = kit["read"](image)
        p[:, :, 1] = 0.42 + 0.58 * p[:, :, 1]
        image.pixels.foreach_set(p.ravel())
        image.update()
        image.pack()
        print("DRIED", image.name)
    body.name = body.data.name = "Cyclops"
    joints = kit["stand"](body, CYCLOPS_JOINTS, {"half": 0.24, "front": 0.16, "back": -0.20, "top": 1.16, "low": 0.42}, fingers=(24, 20), arm_down=(0.42, 0.0, -1), fore_down=(0.24, 0.16, -1), toes=14)
    legs_of(joints)
    arm = rig(body, joints=joints)
    pack.cyclops(arm)
    enlarge(arm, CYCLOPS_GROWS)
    finish(arm, "cyclops")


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
    """The clips that the big ones share."""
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
    joints["grip_r"] = joints["hand_r"].copy()
    arm = rig(body, gear.build(), joints=joints)
    pack.ember(arm)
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


def monster(name):
    finish(monsters.ALL[name](sys.modules[__name__]), name)


def champion(name):
    finish(heroes.ALL[name](sys.modules[__name__]), name)


BUILDS = {"hero": hero, "skeleton": skeleton, "ember": ember, "zombie": zombie, "zombie_v2": zombie_v2, "minotaur": minotaur, "mage": mage, "cyclops": cyclops, "overseer": overseer, "king": king}
for item in ("sword_balanced", "sword_light", "sword_broad", "sword_legendary", "armor", "amulet", "coin", "orb", "pillar", "wall", "brazier",
             "gate", "statue", "rubble", "candles", "tree", "castle"):
    BUILDS[item] = lambda item=item: gear(item)
BUILDS["fists"] = lambda: heroes.glove(sys.modules[__name__])
BUILDS["gauntlet"] = lambda: heroes.gauntlet(sys.modules[__name__])
for item in heroes.ALL:
    BUILDS[item] = lambda item=item: champion(item)
for item in valley.ALL:
    BUILDS[item] = lambda item=item: valley.build(sys.modules[__name__], item)
BUILDS["root_spike"] = lambda: valley.root(sys.modules[__name__])
for item in monsters.ALL:
    BUILDS[item] = lambda item=item: monster(item)
for item in SETS:
    BUILDS["set_" + item] = lambda item=item: armor_set(item)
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
