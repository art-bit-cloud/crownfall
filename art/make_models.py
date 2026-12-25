"""Builds every model of the game and exports it to assets/models.
Usage: blender --background --factory-startup --python art/make_models.py
Characters face +Y in Blender, which becomes -Z in Godot. Clips run at 60 FPS, so 1 frame = 1 tick.
"""
import math
import os
import bpy
import bmesh
from mathutils import Euler, Matrix, Vector

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models")
os.makedirs(OUT, exist_ok=True)

PALETTE = {
    "coat": (0.05, 0.24, 0.45), "coat_dark": (0.03, 0.13, 0.27), "skin": (0.85, 0.52, 0.34),
    "hair": (0.20, 0.09, 0.04), "gold": (1.0, 0.62, 0.10), "leather": (0.26, 0.12, 0.05),
    "cloth": (0.80, 0.74, 0.60), "boot": (0.07, 0.05, 0.05), "eye": (0.01, 0.01, 0.015),
    "bone": (0.80, 0.74, 0.57), "bone_dark": (0.52, 0.45, 0.32), "scarf": (0.12, 0.26, 0.15),
    "sack": (0.36, 0.25, 0.13), "wood": (0.30, 0.16, 0.07), "steel": (0.62, 0.70, 0.78),
    "steel_dark": (0.22, 0.27, 0.33), "gem": (0.10, 0.65, 0.60), "life": (0.15, 0.85, 0.30),
    "eye_glow": (0.45, 0.95, 1.0),
}
METAL = {"gold", "steel", "steel_dark"}
GLOW = {"life", "eye_glow"}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 60


def material(name):
    found = bpy.data.materials.get(name)
    if found:
        return found
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    node = mat.node_tree.nodes["Principled BSDF"]
    node.inputs["Base Color"].default_value = (*PALETTE[name], 1.0)
    node.inputs["Roughness"].default_value = 0.4 if name in METAL else 0.85
    node.inputs["Metallic"].default_value = 0.35 if name in METAL else 0.0
    if name in GLOW:
        node.inputs["Emission Color"].default_value = (*PALETTE[name], 1.0)
        node.inputs["Emission Strength"].default_value = 1.5
    return mat


def finish(bm, name, color, bone, bevel):
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect="EDGES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(material(color))
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if bone:
        group = obj.vertex_groups.new(name=bone)
        group.add(range(len(mesh.vertices)), 1.0, "REPLACE")
    return obj


def place(at, rot):
    return Matrix.Translation(Vector(at)) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()


def box(at, size, color, bone=None, rot=(0, 0, 0), bevel=0.02, top=1.0):
    """top narrows (or widens) the upper face."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        grow = top if v.co.z > 0 else 1.0
        v.co = Vector((v.co.x * size[0] * grow, v.co.y * size[1] * grow, v.co.z * size[2]))
    bm.transform(place(at, rot))
    return finish(bm, "box", color, bone, bevel)


def cyl(at, r1, r2, h, color, bone=None, rot=(0, 0, 0), sides=10, bevel=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=r1, radius2=r2, depth=h)
    bm.transform(place(at, rot))
    return finish(bm, "cyl", color, bone, bevel)


def ball(at, size, color, bone=None, rot=(0, 0, 0), detail=2):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=0.5)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    bm.transform(place(at, rot))
    return finish(bm, "ball", color, bone, 0.0)


def join(name):
    parts = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    parts[0].name = name
    return parts[0]


def export(name, animated=False):
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_yup=True,
        export_animations=animated, export_animation_mode="ACTIONS", export_force_sampling=True,
        export_optimize_animation_size=True, export_skins=animated)


# --- skeleton and clips -----------------------------------------------------

# Every bone points up with the same roll, so one matrix converts model axes to bone axes.
BONES = [
    ("root", None, (0, 0, 0)), ("hips", "root", (0, 0, 0.55)), ("spine", "hips", (0, 0, 0.68)),
    ("head", "spine", (0, 0, 1.12)),
    ("arm_r", "spine", (0.30, 0, 1.04)), ("fore_r", "arm_r", (0.33, 0, 0.82)), ("hand_r", "fore_r", (0.34, 0.02, 0.60)),
    ("arm_l", "spine", (-0.30, 0, 1.04)), ("fore_l", "arm_l", (-0.33, 0, 0.82)), ("hand_l", "fore_l", (-0.34, 0.02, 0.60)),
    ("leg_r", "hips", (0.14, 0, 0.55)), ("shin_r", "leg_r", (0.14, 0, 0.30)),
    ("leg_l", "hips", (-0.14, 0, 0.55)), ("shin_l", "leg_l", (-0.14, 0, 0.30)),
]


def rig(mesh):
    data = bpy.data.armatures.new("Rig")
    arm = bpy.data.objects.new("Rig", data)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for name, parent, head in BONES:
        bone = data.edit_bones.new(name)
        bone.head = head
        bone.tail = Vector(head) + Vector((0, 0, 0.12))
        bone.roll = 0.0
        if parent:
            bone.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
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
    current = {b[0]: (0, 0, 0, 0, 0, 0) for b in BONES}
    last = {}
    for frame in sorted(keys):
        for bone, value in keys[frame].items():
            current[bone] = tuple(value) + (0,) * (6 - len(value))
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


# --- characters -------------------------------------------------------------

def hero():
    reset()
    # legs and boots
    for s, side in ((1, "r"), (-1, "l")):
        box((0.14 * s, 0, 0.43), (0.19, 0.21, 0.28), "leather", "leg_" + side)
        box((0.14 * s, 0, 0.20), (0.18, 0.20, 0.24), "boot", "shin_" + side)
        box((0.14 * s, 0.05, 0.06), (0.20, 0.32, 0.12), "boot", "shin_" + side, bevel=0.03)
        cyl((0.14 * s, 0, 0.30), 0.13, 0.14, 0.05, "coat_dark", "shin_" + side, sides=8)
        # arms: puffy sleeve, cuff, glove
        ball((0.31 * s, 0, 1.02), (0.25, 0.27, 0.25), "coat", "arm_" + side)
        cyl((0.32 * s, 0, 0.92), 0.085, 0.10, 0.22, "coat", "arm_" + side, sides=8)
        cyl((0.335 * s, 0.01, 0.74), 0.105, 0.085, 0.18, "coat", "fore_" + side, sides=8)
        cyl((0.335 * s, 0.01, 0.665), 0.12, 0.12, 0.04, "gold", "fore_" + side, sides=8)
        box((0.34 * s, 0.02, 0.59), (0.13, 0.14, 0.13), "leather", "hand_" + side, bevel=0.03)
    # coat
    box((0, 0, 0.60), (0.46, 0.33, 0.20), "coat_dark", "hips", bevel=0.04)
    box((0, 0, 0.88), (0.48, 0.34, 0.44), "coat", "spine", bevel=0.06, top=1.08)
    box((0, 0.168, 0.90), (0.15, 0.03, 0.40), "cloth", "spine", bevel=0.01)
    for z in (0.80, 0.91, 1.02):
        ball((0.105, 0.185, z), (0.045, 0.03, 0.045), "gold", "spine", detail=1)
        ball((-0.105, 0.185, z), (0.045, 0.03, 0.045), "gold", "spine", detail=1)
    box((0, 0, 0.685), (0.51, 0.37, 0.07), "leather", "hips", bevel=0.015)
    box((0, 0.19, 0.685), (0.11, 0.03, 0.09), "gold", "hips", bevel=0.01)
    # coat tails and collector's bag
    box((0.11, -0.16, 0.45), (0.20, 0.05, 0.32), "coat", "hips", rot=(-10, 0, 0))
    box((-0.11, -0.16, 0.45), (0.20, 0.05, 0.32), "coat", "hips", rot=(-10, 0, 0))
    box((0.02, 0.0, 0.89), (0.07, 0.39, 0.62), "leather", "spine", rot=(0, 38, 0), bevel=0.01)
    box((-0.28, -0.04, 0.58), (0.13, 0.27, 0.23), "sack", "hips", bevel=0.03)
    box((-0.35, -0.04, 0.61), (0.03, 0.10, 0.08), "gold", "hips", bevel=0.01)
    # scarf and head
    cyl((0, 0, 1.13), 0.19, 0.16, 0.10, "cloth", "spine", sides=10)
    ball((0, 0.01, 1.36), (0.50, 0.47, 0.47), "skin", "head", detail=2)
    ball((0, -0.05, 1.37), (0.53, 0.43, 0.47), "hair", "head", detail=2)
    for s in (1, -1):
        ball((0.095 * s, 0.232, 1.37), (0.065, 0.04, 0.10), "eye", "head", detail=1)
        box((0.075 * s, 0.245, 1.275), (0.15, 0.05, 0.05), "hair", "head", rot=(0, 16 * s, 0), bevel=0.015)
        box((0.10 * s, 0.232, 1.445), (0.11, 0.04, 0.03), "hair", "head", rot=(0, -10 * s, 0), bevel=0.008)
    ball((0, 0.26, 1.325), (0.09, 0.09, 0.08), "skin", "head", detail=1)
    # wide hat with a feather: reads well from above
    cyl((0, 0, 1.50), 0.43, 0.41, 0.045, "coat_dark", "head", rot=(4, 0, 0), sides=14)
    cyl((0, -0.01, 1.62), 0.265, 0.21, 0.24, "coat", "head", rot=(4, 0, 0), sides=12, bevel=0.02)
    cyl((0, 0, 1.545), 0.275, 0.268, 0.06, "gold", "head", rot=(4, 0, 0), sides=12)
    box((-0.27, -0.06, 1.68), (0.035, 0.12, 0.34), "cloth", "head", rot=(28, -18, 0), bevel=0.012, top=0.5)
    arm = rig(join("Hero"))

    guard = {"arm_r": (28, 14, 0), "fore_r": (52, 0, 0), "hand_r": (-10, 0, 0), "arm_l": (8, -12, 0), "fore_l": (35, 0, 0)}
    legs = {"leg_r": (-14, 0, 0), "shin_r": (-10, 0, 0), "leg_l": (16, 0, 0), "shin_l": (-14, 0, 0)}
    clip(arm, "idle", {
        0: {**guard, "spine": (0, 0, 0), "head": (0, 0, 0)},
        45: {"spine": (-3, 0, 0, 0, 0, -0.012), "head": (3, 0, 0), "arm_r": (25, 16, 0), "arm_l": (5, -14, 0)},
        90: {**guard, "spine": (0, 0, 0), "head": (0, 0, 0)}})
    clip(arm, "run", walk_cycle(30, 48, 14, 0.05, 45, {"arm_r": (-10, 22, 0), "fore_r": (60, 0, 0), "hand_r": (-25, 0, 0)}))
    # right to left
    clip(arm, "attack_1", {
        0: {**guard},
        5: {"spine": (0, 0, -42), "hips": (0, 0, -14), "head": (0, 0, 34), "arm_r": (78, 0, -62), "fore_r": (20, 0, 0), "hand_r": (-70, 0, 0), **legs},
        8: {"spine": (-6, 0, -20), "arm_r": (84, 0, -40), "fore_r": (5, 0, 0)},
        11: {"spine": (-10, 0, 46), "hips": (0, 0, 14), "head": (0, 0, -34), "arm_r": (84, 0, 52), "fore_r": (8, 0, 0), "arm_l": (-35, -25, 0)},
        16: {"spine": (-8, 0, 54), "arm_r": (74, 0, 66), "fore_r": (25, 0, 0)},
        25: {**guard, "spine": (0, 0, 0), "hips": (0, 0, 0), "head": (0, 0, 0), "leg_r": (0, 0, 0), "shin_r": (0, 0, 0), "leg_l": (0, 0, 0), "shin_l": (0, 0, 0)}})
    # left to right
    clip(arm, "attack_2", {
        0: {"spine": (-6, 0, 40), "head": (0, 0, -30), "arm_r": (74, 0, 62), "fore_r": (35, 0, 0), "hand_r": (-60, 0, 0), "arm_l": (-20, -20, 0), "leg_r": (16, 0, 0), "shin_r": (-14, 0, 0), "leg_l": (-14, 0, 0)},
        7: {"spine": (-6, 0, 50), "arm_r": (80, 0, 70), "fore_r": (30, 0, 0), "hand_r": (-70, 0, 0)},
        11: {"spine": (-10, 0, -44), "hips": (0, 0, -14), "head": (0, 0, 34), "arm_r": (84, 0, -58), "fore_r": (4, 0, 0), "arm_l": (30, -35, 0)},
        16: {"spine": (-6, 0, -52), "arm_r": (74, 0, -72)},
        25: {**guard, "spine": (0, 0, 0), "hips": (0, 0, 0), "head": (0, 0, 0), "leg_r": (0, 0, 0), "shin_r": (0, 0, 0), "leg_l": (0, 0, 0), "shin_l": (0, 0, 0)}})
    # big wind-up, wide finish
    clip(arm, "attack_3", {
        0: {"spine": (0, 0, -30), "arm_r": (80, 0, -60), "hand_r": (-60, 0, 0), "fore_r": (20, 0, 0)},
        9: {"root": (0, 0, 0, 0, 0, 0.12), "spine": (12, 0, -66), "hips": (0, 0, -24), "head": (0, 0, 60), "arm_r": (112, 0, -62), "fore_r": (25, 0, 0), "hand_r": (-55, 0, 0), "arm_l": (70, -10, -30), "leg_r": (-26, 0, 0), "shin_r": (-30, 0, 0), "leg_l": (30, 0, 0), "shin_l": (-34, 0, 0)},
        12: {"root": (0, 0, 0, 0, 0, 0.05), "spine": (-6, 0, -30), "arm_r": (90, 0, -50), "hand_r": (-75, 0, 0), "fore_r": (4, 0, 0)},
        16: {"root": (0, 0, 0, 0, 0, -0.06), "spine": (-22, 0, 62), "hips": (0, 0, 26), "head": (10, 0, -50), "arm_r": (78, 0, 66), "arm_l": (-50, -30, 0), "leg_r": (30, 0, 0), "shin_r": (-34, 0, 0), "leg_l": (-26, 0, 0), "shin_l": (-20, 0, 0)},
        24: {"spine": (-18, 0, 70), "arm_r": (66, 0, 76)},
        36: {**guard, "root": (0, 0, 0), "spine": (0, 0, 0), "hips": (0, 0, 0), "head": (0, 0, 0), "leg_r": (0, 0, 0), "shin_r": (0, 0, 0), "leg_l": (0, 0, 0), "shin_l": (0, 0, 0)}})
    keys = {
        0: {**guard},
        6: {"spine": (-8, 0, -30), "arm_r": (80, 0, -70), "fore_r": (0, 0, 0), "hand_r": (-80, 0, 0), "arm_l": (80, 0, 70), "fore_l": (0, 0, 0), "leg_r": (-20, 0, 0), "shin_r": (-30, 0, 0), "leg_l": (20, 0, 0), "shin_l": (-30, 0, 0)},
        18: {"spine": (-8, 0, 20)},
        26: {**guard, "spine": (0, 0, 0), "leg_r": (0, 0, 0), "shin_r": (0, 0, 0), "leg_l": (0, 0, 0), "shin_l": (0, 0, 0)}}
    turning(keys, 5, 19, 720)
    keys[0]["root"] = (0, 0, 0)
    keys[26]["root"] = (0, 0, 720)
    clip(arm, "spin", keys)
    # forward roll around the body's middle
    keys = {}
    tuck = {"spine": (-40, 0, 0), "head": (-30, 0, 0), "leg_r": (95, 0, 0), "leg_l": (95, 0, 0), "shin_r": (-110, 0, 0), "shin_l": (-110, 0, 0), "arm_r": (60, 0, 0), "arm_l": (60, 0, 0), "fore_l": (80, 0, 0), "fore_r": (60, 0, 0)}
    for i in range(7):
        a = math.radians(-60 * i)
        c = 0.62
        # keeps the center of the body on its path while the root turns
        y, z = c * math.sin(a), c - c * math.cos(a)
        keys[round(1 + 14 * i / 6)] = {"root": (-60 * i, 0, 0, 0, y, z - (0.12 if 0 < i < 6 else 0)), **(tuck if 0 < i < 6 else {})}
    keys[0] = {**guard, "root": (0, 0, 0)}
    keys[15].update({**{b: (0, 0, 0) for b in tuck}, **guard, "leg_r": (20, 0, 0), "shin_r": (-30, 0, 0)})
    keys[18] = {"leg_r": (0, 0, 0), "shin_r": (0, 0, 0), "root": (-360, 0, 0)}
    clip(arm, "dodge", keys)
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


def skeleton():
    reset()
    for s, side in ((1, "r"), (-1, "l")):
        cyl((0.13 * s, 0, 0.42), 0.045, 0.055, 0.26, "bone", "leg_" + side, sides=7)
        ball((0.13 * s, 0.01, 0.30), (0.12, 0.12, 0.11), "bone", "shin_" + side, detail=1)
        cyl((0.13 * s, 0, 0.17), 0.05, 0.04, 0.24, "bone", "shin_" + side, sides=7)
        box((0.13 * s, 0.06, 0.04), (0.15, 0.27, 0.08), "bone_dark", "shin_" + side, bevel=0.025)
        ball((0.27 * s, 0, 1.03), (0.16, 0.16, 0.16), "bone", "arm_" + side, detail=1)
        cyl((0.30 * s, 0, 0.92), 0.04, 0.045, 0.22, "bone", "arm_" + side, sides=7)
        ball((0.33 * s, 0, 0.82), (0.10, 0.10, 0.10), "bone", "fore_" + side, detail=1)
        cyl((0.335 * s, 0.01, 0.72), 0.04, 0.04, 0.18, "bone", "fore_" + side, sides=7)
        box((0.34 * s, 0.02, 0.59), (0.13, 0.13, 0.13), "bone_dark", "hand_" + side, bevel=0.03)
    # pelvis with a rag, spine and ribs
    box((0, 0, 0.57), (0.32, 0.19, 0.11), "bone", "hips", bevel=0.03)
    box((0, 0.10, 0.46), (0.22, 0.035, 0.26), "scarf", "hips", bevel=0.01, top=1.15)
    box((0, -0.10, 0.46), (0.22, 0.035, 0.26), "scarf", "hips", bevel=0.01, top=1.15)
    cyl((0, -0.02, 0.84), 0.05, 0.05, 0.48, "bone_dark", "spine", sides=7)
    for i, width in enumerate((0.36, 0.43, 0.46)):
        box((0, 0.01, 0.78 + i * 0.105), (width, 0.27, 0.06), "bone", "spine", bevel=0.022)
    box((0, 0.145, 0.89), (0.07, 0.04, 0.30), "bone", "spine", bevel=0.015)
    # sack with stolen gold on the back
    ball((0.03, -0.27, 0.88), (0.42, 0.36, 0.46), "sack", "spine", detail=2)
    cyl((0.06, -0.24, 1.13), 0.07, 0.11, 0.10, "sack", "spine", rot=(-12, 0, 0), sides=8)
    for at in ((0.02, -0.25, 1.19), (0.10, -0.22, 1.18), (0.06, -0.30, 1.17)):
        cyl(at, 0.05, 0.05, 0.025, "gold", "spine", rot=(30, 25, 0), sides=8)
    # skull, jaw and bandana
    ball((0, 0, 1.40), (0.52, 0.52, 0.46), "bone", "head", detail=2)
    box((0, 0.10, 1.20), (0.27, 0.25, 0.10), "bone", "head", bevel=0.03)
    for x in (-0.08, -0.027, 0.027, 0.08):
        box((x, 0.228, 1.235), (0.038, 0.02, 0.05), "cloth", "head", bevel=0.005)
    for s in (1, -1):
        ball((0.105 * s, 0.215, 1.385), (0.15, 0.09, 0.15), "eye", "head", detail=1)
        ball((0.105 * s, 0.262, 1.385), (0.05, 0.03, 0.05), "eye_glow", "head", detail=1)
    box((0, 0.262, 1.30), (0.045, 0.02, 0.05), "eye", "head", bevel=0.005)
    ball((0, -0.015, 1.47), (0.56, 0.55, 0.38), "scarf", "head", detail=2)
    ball((0.05, -0.29, 1.42), (0.11, 0.11, 0.11), "scarf", "head", detail=1)
    box((0.10, -0.35, 1.33), (0.07, 0.03, 0.20), "scarf", "head", rot=(-25, -20, 0), bevel=0.01)
    box((0.00, -0.35, 1.32), (0.07, 0.03, 0.20), "scarf", "head", rot=(-25, 15, 0), bevel=0.01)
    # wooden club
    cyl((0.34, 0.30, 0.59), 0.035, 0.05, 0.72, "wood", "hand_r", rot=(-90, 0, 0), sides=7)
    cyl((0.34, 0.60, 0.59), 0.075, 0.095, 0.30, "wood", "hand_r", rot=(-90, 0, 0), sides=7, bevel=0.015)
    cyl((0.34, 0.60, 0.59), 0.098, 0.098, 0.05, "steel_dark", "hand_r", rot=(-90, 0, 0), sides=7)
    arm = rig(join("Skeleton"))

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


# --- items: grip at the origin, blade toward +Y -----------------------------

def blade(length, width, color, thickness=0.035):
    bm = bmesh.new()
    w, t = width / 2, thickness / 2
    y0, y1, y2 = 0.13, length * 0.82, length
    ring = lambda y, k: [bm.verts.new((x * k, y, z * k)) for x, z in ((-w, 0), (0, t), (w, 0), (0, -t))]
    a, b = ring(y0, 1.0), ring(y1, 0.92)
    tip = bm.verts.new((0, y2, 0))
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((a[i], a[j], b[j], b[i]))
        bm.faces.new((b[i], b[j], tip))
    bm.faces.new(a)
    finish(bm, "blade", color, None, 0.0)


def sword(name, length, width, steel, guard_color, guard_width, gem=None):
    reset()
    blade(length, width, steel, 0.05)
    cyl((0, 0, 0), 0.028, 0.028, 0.22, "leather", rot=(90, 0, 0), sides=8)
    box((0, 0.125, 0), (guard_width, 0.05, 0.07), guard_color, bevel=0.015)
    ball((0, -0.13, 0), (0.08, 0.08, 0.08), gem or guard_color, detail=1)
    if gem:
        ball((0, 0.13, 0.035), (0.08, 0.08, 0.05), gem, detail=1)
    join(name)
    export(name)


def armor():
    reset()
    box((0, 0, 0), (0.36, 0.22, 0.36), "steel", bevel=0.05, top=1.15)
    for s in (1, -1):
        ball((0.23 * s, 0, 0.15), (0.20, 0.24, 0.17), "steel_dark", detail=1)
    box((0, 0.125, 0.02), (0.05, 0.03, 0.30), "gold", bevel=0.01)
    box((0, 0, -0.17), (0.38, 0.24, 0.06), "leather", bevel=0.015)
    join("armor")
    export("armor")


def amulet():
    reset()
    bpy.ops.mesh.primitive_torus_add(major_radius=0.17, minor_radius=0.018, major_segments=14, minor_segments=5, location=(0, 0, 0.12), rotation=(math.radians(90), 0, 0))
    bpy.context.object.data.materials.append(material("gold"))
    cyl((0, 0, -0.10), 0.11, 0.11, 0.05, "gold", rot=(90, 0, 0), sides=8, bevel=0.01)
    ball((0, 0, -0.10), (0.13, 0.11, 0.13), "gem", detail=1)
    join("amulet")
    export("amulet")


def small_things():
    reset()
    cyl((0, 0, 0), 0.13, 0.13, 0.04, "gold", rot=(90, 0, 0), sides=12, bevel=0.01)
    box((0, 0, 0), (0.05, 0.06, 0.12), "leather", bevel=0.0)
    join("coin")
    export("coin")
    reset()
    ball((0, 0, 0), (0.26, 0.26, 0.26), "life", detail=2)
    join("orb")
    export("orb")


hero()
skeleton()
sword("sword_balanced", 1.05, 0.13, "steel", "gold", 0.30)
sword("sword_light", 1.0, 0.075, "steel", "steel_dark", 0.20)
sword("sword_broad", 1.25, 0.24, "steel", "steel_dark", 0.38)
sword("sword_legendary", 1.2, 0.17, "gold", "steel", 0.40, "gem")
armor()
amulet()
small_things()
print("MODELS DONE")
