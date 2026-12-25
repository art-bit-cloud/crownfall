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
    "plate": (0.035, 0.04, 0.06), "plate_mid": (0.085, 0.095, 0.13), "edge": (0.42, 0.40, 0.40),
    "bronze": (0.38, 0.24, 0.10), "mail": (0.02, 0.02, 0.028), "cape": (0.13, 0.008, 0.022),
    "cape_edge": (0.05, 0.004, 0.01), "leather": (0.07, 0.035, 0.02), "void": (0.004, 0.004, 0.006),
    "bone": (0.46, 0.42, 0.33), "bone_dark": (0.22, 0.19, 0.14), "rag": (0.035, 0.04, 0.045),
    "rust": (0.17, 0.09, 0.055), "sack": (0.13, 0.085, 0.045), "gold": (1.0, 0.62, 0.10),
    "stone": (0.14, 0.145, 0.165), "stone_dark": (0.07, 0.072, 0.085), "iron": (0.05, 0.05, 0.06),
    "gem": (0.10, 0.65, 0.60), "life": (0.15, 0.85, 0.30), "eye_glow": (0.45, 0.95, 1.0),
    "glow": (0.85, 0.9, 1.0), "flame": (0.25, 0.55, 1.0),
}
METAL = {"plate", "plate_mid", "edge", "bronze", "gold", "rust", "iron"}
# "glow" is repainted by the game with the color of the item's rarity.
GLOW = {"life", "eye_glow", "glow", "flame"}


FINISHED = set()


def reset():
    FINISHED.clear()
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
    node.inputs["Roughness"].default_value = 0.38 if name in METAL else 0.85
    node.inputs["Metallic"].default_value = 0.55 if name in METAL else 0.0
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
    """Joins every loose part. Finished meshes are the ones already renamed."""
    parts = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.name not in FINISHED]
    FINISHED.add(name)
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
    ("root", None, (0, 0, 0)), ("hips", "root", (0, 0, 0.96)), ("spine", "hips", (0, 0, 1.08)),
    ("head", "spine", (0, 0, 1.54)),
    ("arm_r", "spine", (0.25, 0, 1.44)), ("fore_r", "arm_r", (0.29, 0, 1.15)), ("hand_r", "fore_r", (0.31, 0.02, 0.87)),
    ("arm_l", "spine", (-0.25, 0, 1.44)), ("fore_l", "arm_l", (-0.29, 0, 1.15)), ("hand_l", "fore_l", (-0.31, 0.02, 0.87)),
    ("leg_r", "hips", (0.12, 0, 0.94)), ("shin_r", "leg_r", (0.13, 0, 0.50)),
    ("leg_l", "hips", (-0.12, 0, 0.94)), ("shin_l", "leg_l", (-0.13, 0, 0.50)),
    ("cape", "spine", (0, -0.17, 1.46)), ("cape_low", "cape", (0, -0.24, 0.92)),
]
# Hanging cape, used by every clip that does not say otherwise.
REST = {"cape": (-5, 0, 0), "cape_low": (-4, 0, 0)}


def rig(*meshes):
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
    current = {b[0]: (*REST.get(b[0], (0, 0, 0)), 0, 0, 0) for b in BONES}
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

def spike(at, to, r, color, bone, sides=5):
    """Cone from a base point to its tip."""
    a, b = Vector(at), Vector(to)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=r, radius2=0.0, depth=(b - a).length)
    turn = Vector((0, 0, 1)).rotation_difference(b - a).to_matrix().to_4x4()
    bm.transform(Matrix.Translation((a + b) / 2) @ turn)
    return finish(bm, "spike", color, bone, 0.0)


def horn(points, radii, color, bone, sides=6, flat=1.0):
    """Curved tapered tube through the points; the last one is the tip."""
    bm = bmesh.new()
    pts = [Vector(p) for p in points]
    rings = []
    for i, p in enumerate(pts[:-1]):
        ahead = (pts[i + 1] - (pts[i - 1] if i else p)).normalized()
        turn = Vector((0, 0, 1)).rotation_difference(ahead).to_matrix()
        rings.append([bm.verts.new(p + turn @ Vector((math.cos(t) * radii[i], math.sin(t) * radii[i] * flat, 0)))
                      for t in (2 * math.pi * k / sides for k in range(sides))])
    tip = bm.verts.new(pts[-1])
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    for k in range(sides):
        bm.faces.new((rings[-1][k], rings[-1][(k + 1) % sides], tip))
    bm.faces.new(rings[0])
    return finish(bm, "horn", color, bone, 0.0)


def shell(at, size, color, bone, rot=(0, 0, 0), cut=-0.1, rim=None):
    """Upper part of a ball: shoulder plates and helmets. rim adds a bright border."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=7, radius=0.5)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, cut), plane_no=(0, 0, 1), clear_inner=True)
    border = [e for e in bm.edges if e.is_boundary]
    bmesh.ops.holes_fill(bm, edges=border)
    scale = Matrix.Diagonal((*size, 1.0))
    bm.transform(place(at, rot) @ scale)
    finish(bm, "shell", color, bone, 0.0)
    if rim:
        r = math.sqrt(0.25 - cut * cut)
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=10, radius1=r * 1.07, radius2=r * 1.05, depth=0.10)
        bm.transform(place(at, rot) @ scale @ Matrix.Translation((0, 0, cut)))
        finish(bm, "rim", rim, bone, 0.0)


def cape_mesh():
    """Two bones: the lower half swings more. Torn hem."""
    bm = bmesh.new()
    cols, rows = 8, 6
    grid = []
    for j in range(rows + 1):
        t = j / rows
        line = []
        for i in range(cols + 1):
            u = i / cols * 2 - 1
            half = 0.24 + 0.20 * t
            z = 1.47 - 1.16 * t
            if j == rows:
                z += 0.13 if i % 2 else -0.05
            y = -0.17 - 0.12 * t - 0.05 * (1 - u * u) + 0.022 * math.cos(i * math.pi) * t
            line.append(bm.verts.new((u * half, y, z)))
        grid.append(line)
    for j in range(rows):
        for i in range(cols):
            bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
    solid = bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.018)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    mesh = bpy.data.meshes.new("cape")
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(material("cape"))
    obj = bpy.data.objects.new("cape", mesh)
    bpy.context.collection.objects.link(obj)
    upper, lower = obj.vertex_groups.new(name="cape"), obj.vertex_groups.new(name="cape_low")
    for v in mesh.vertices:
        w = min(max((1.05 - v.co.z) / 0.3, 0.0), 1.0)
        upper.add([v.index], 1.0 - w, "REPLACE")
        lower.add([v.index], w, "REPLACE")


def hero_base():
    for s, side in ((1, "r"), (-1, "l")):
        leg, shin, arm, fore, hand = (n + "_" + side for n in ("leg", "shin", "arm", "fore", "hand"))
        # leg: mail under plates, pointed boots
        cyl((0.125 * s, 0, 0.73), 0.085, 0.115, 0.44, "mail", leg, sides=8)
        box((0.135 * s, 0.075, 0.76), (0.15, 0.07, 0.30), "plate", leg, rot=(4, 0, 0), bevel=0.025, top=1.15)
        cyl((0.13 * s, 0, 0.29), 0.065, 0.092, 0.42, "plate", shin, sides=8, bevel=0.008)
        box((0.13 * s, 0.075, 0.31), (0.055, 0.06, 0.38), "plate_mid", shin, bevel=0.018, top=1.4)
        ball((0.13 * s, 0.045, 0.51), (0.17, 0.17, 0.15), "plate_mid", shin, detail=1)
        spike((0.13 * s, 0.10, 0.50), (0.135 * s, 0.17, 0.68), 0.04, "edge", shin, 4)
        cyl((0.13 * s, 0, 0.49 - 0.40), 0.085, 0.07, 0.05, "edge", shin, sides=8)
        box((0.13 * s, 0.04, 0.045), (0.12, 0.26, 0.09), "plate", shin, bevel=0.03, top=0.8)
        spike((0.13 * s, 0.14, 0.045), (0.13 * s, 0.30, 0.03), 0.055, "edge", shin, 4)
        # hip plate
        box((0.20 * s, 0.0, 0.88), (0.06, 0.23, 0.25), "plate", "hips", rot=(0, -14 * s, 0), bevel=0.025, top=0.85)
        box((0.232 * s, 0.0, 0.775), (0.05, 0.20, 0.035), "edge", "hips", rot=(0, -14 * s, 0), bevel=0.01)
        # arm
        cyl((0.27 * s, 0, 1.30), 0.06, 0.075, 0.30, "mail", arm, sides=8)
        ball((0.29 * s, -0.01, 1.15), (0.15, 0.15, 0.14), "plate_mid", fore, detail=1)
        spike((0.31 * s, -0.05, 1.15), (0.36 * s, -0.17, 1.20), 0.04, "edge", fore, 4)
        cyl((0.30 * s, 0.01, 1.02), 0.058, 0.09, 0.25, "plate", fore, sides=8, bevel=0.008)
        cyl((0.30 * s, 0.01, 1.135), 0.097, 0.097, 0.025, "edge", fore, sides=8)
        box((0.365 * s, 0.01, 1.03), (0.025, 0.035, 0.18), "glow", fore, rot=(0, 8 * s, 0), bevel=0.0)
        box((0.31 * s, 0.02, 0.865), (0.095, 0.115, 0.12), "plate_mid", hand, bevel=0.03)
        # shoulder: two layers
        shell((0.30 * s, 0, 1.45), (0.30, 0.33, 0.30), "plate", arm, rot=(0, 22 * s, 0), cut=-0.02, rim="edge")
        shell((0.27 * s, 0, 1.51), (0.23, 0.27, 0.22), "plate_mid", arm, rot=(0, 18 * s, 0), cut=0.0, rim="edge")
        spike((0.38 * s, 0, 1.53), (0.50 * s, -0.03, 1.74), 0.05, "edge", arm, 5)
        # chest wings and seams of light
        box((0.095 * s, 0.13, 1.37), (0.19, 0.08, 0.17), "plate", "spine", rot=(8, 0, -14 * s), bevel=0.035)
        box((0.085 * s, 0.158, 1.255), (0.16, 0.05, 0.028), "edge", "spine", rot=(0, -24 * s, -12 * s), bevel=0.008)
        box((0.115 * s, 0.178, 1.385), (0.13, 0.014, 0.018), "glow", "spine", rot=(0, 28 * s, -14 * s), bevel=0.0)
    # trunk
    box((0, 0, 0.965), (0.31, 0.22, 0.13), "mail", "hips", bevel=0.03)
    box((0, 0, 1.045), (0.335, 0.245, 0.06), "bronze", "hips", bevel=0.015)
    box((0, 0.13, 1.045), (0.10, 0.04, 0.10), "edge", "hips", rot=(0, 45, 0), bevel=0.012)
    cyl((0, 0, 1.15), 0.145, 0.165, 0.18, "mail", "spine", sides=9)
    for z in (1.11, 1.17, 1.23):
        box((0, 0.125, z), (0.20, 0.06, 0.045), "plate_mid", "spine", bevel=0.012)
    box((0, 0, 1.36), (0.39, 0.25, 0.27), "plate", "spine", bevel=0.06, top=1.12)
    ball((0, 0.185, 1.33), (0.085, 0.05, 0.11), "glow", "spine", detail=1)
    box((0, 0.17, 1.33), (0.115, 0.04, 0.115), "bronze", "spine", rot=(0, 45, 0), bevel=0.01)
    # front cloth with an emblem
    box((0, 0.135, 0.77), (0.165, 0.022, 0.50), "cape", "hips", rot=(3, 0, 0), bevel=0.0, top=1.1)
    spike((0, 0.125, 0.53), (0, 0.12, 0.40), 0.10, "cape", "hips", 4)
    for s in (1, -1):
        box((0.088 * s, 0.14, 0.77), (0.018, 0.028, 0.50), "bronze", "hips", rot=(3, 1 * s, 0), bevel=0.0)
        box((0.022 * s, 0.152, 0.79), (0.014, 0.012, 0.17), "bronze", "hips", rot=(3, 14 * s, 0), bevel=0.0)
    # gorget, helmet with a dark slit
    cyl((0, 0, 1.525), 0.15, 0.115, 0.10, "plate_mid", "spine", sides=9, bevel=0.01)
    ball((0, 0.0, 1.665), (0.235, 0.27, 0.29), "void", "head", detail=2)
    shell((0, -0.005, 1.68), (0.27, 0.31, 0.33), "plate", "head", rot=(-8, 0, 0), cut=0.05, rim="edge")
    box((0, -0.075, 1.63), (0.235, 0.15, 0.20), "plate", "head", bevel=0.05)
    for s in (1, -1):
        box((0.072 * s, 0.085, 1.60), (0.10, 0.13, 0.14), "plate_mid", "head", rot=(0, 0, -26 * s), bevel=0.02, top=1.05)
        box((0.045 * s, 0.137, 1.668), (0.055, 0.02, 0.018), "glow", "head", rot=(0, -14 * s, -16 * s), bevel=0.0)
        horn([(0.10 * s, 0.03, 1.755), (0.175 * s, 0.02, 1.80), (0.21 * s, 0.0, 1.89), (0.195 * s, -0.02, 1.98)], [0.036, 0.032, 0.022], "edge", "head")
    spike((0, 0.10, 1.63), (0, 0.185, 1.55), 0.045, "edge", "head", 4)
    horn([(0, 0.13, 1.77), (0, 0.03, 1.86), (0, -0.11, 1.86), (0, -0.21, 1.80)], [0.02, 0.035, 0.025], "bronze", "head", 4)
    cape_mesh()
    box((0, -0.15, 1.475), (0.44, 0.07, 0.06), "bronze", "spine", bevel=0.02)


def hero_rare():
    """Heavier shoulders and cuffs."""
    for s, side in ((1, "r"), (-1, "l")):
        arm, fore = "arm_" + side, "fore_" + side
        shell((0.335 * s, 0, 1.44), (0.39, 0.41, 0.36), "plate", arm, rot=(0, 26 * s, 0), cut=0.02, rim="edge")
        for y, lean in ((0.11, 0.05), (-0.12, -0.08)):
            spike((0.40 * s, y, 1.53), (0.55 * s, y + lean, 1.71), 0.045, "edge", arm, 5)
        box((0.455 * s, 0, 1.45), (0.02, 0.22, 0.028), "glow", arm, rot=(0, 26 * s, 0), bevel=0.0)
        horn([(0.36 * s, -0.01, 1.10), (0.43 * s, -0.03, 1.17), (0.46 * s, -0.06, 1.30)], [0.045, 0.034], "bronze", fore, 5, 0.6)


def hero_epic():
    """Tall horns and blades on the shoulders."""
    for s, side in ((1, "r"), (-1, "l")):
        arm, shin = "arm_" + side, "shin_" + side
        horn([(0.11 * s, 0.0, 1.76), (0.24 * s, -0.02, 1.80), (0.33 * s, -0.03, 1.93), (0.32 * s, -0.02, 2.09), (0.24 * s, 0.03, 2.22)],
             [0.052, 0.047, 0.036, 0.022], "bronze", "head", 6)
        for y, z, out in ((0.0, 2.02, 0.56), (-0.13, 1.90, 0.62), (0.13, 1.88, 0.60)):
            horn([(0.36 * s, y, 1.54), (0.47 * s, y, 1.66), (out * s, y * 1.3, z)], [0.06, 0.045], "plate_mid", arm, 4, 0.45)
            horn([(0.375 * s, y, 1.56), (0.475 * s, y, 1.67), (out * s * 1.02, y * 1.3, z + 0.03)], [0.03, 0.02], "glow", arm, 4, 0.9)
        horn([(0.17 * s, 0.0, 0.52), (0.24 * s, -0.03, 0.62), (0.25 * s, -0.08, 0.77)], [0.045, 0.034], "edge", shin, 5, 0.6)


def hero_legendary():
    """Blades of light on the back."""
    for s in (1, -1):
        for reach, top, low in ((0.62, 2.20, 1.62), (0.80, 1.86, 1.50), (0.74, 1.46, 1.36)):
            path = [(0.10 * s, -0.20, 1.40), (reach * 0.55 * s, -0.32, (low + top) / 2 - 0.05), (reach * s, -0.36, top)]
            horn(path, [0.05, 0.075], "plate", "spine", 4, 0.3)
            horn([(x, y - 0.012, z + 0.03) for x, y, z in path], [0.03, 0.055], "glow", "spine", 4, 0.3)
    for i in range(5):
        a = math.radians(-60 + 30 * i)
        x, y = math.sin(a) * 0.14, math.cos(a) * 0.14
        spike((x, y, 1.77), (x * 1.35, y * 1.3, 1.90 + (0.07 if i == 2 else 0)), 0.026, "gold", "head", 4)


def hero():
    reset()
    parts = []
    for name, build in (("Base", hero_base), ("Rare", hero_rare), ("Epic", hero_epic), ("Legendary", hero_legendary)):
        build()
        parts.append(join(name))
    arm = rig(*parts)

    guard = {"arm_r": (28, 14, 0), "fore_r": (52, 0, 0), "hand_r": (-10, 0, 0), "arm_l": (8, -12, 0), "fore_l": (35, 0, 0)}
    legs = {"leg_r": (-14, 0, 0), "shin_r": (-10, 0, 0), "leg_l": (16, 0, 0), "shin_l": (-14, 0, 0)}
    clip(arm, "idle", {
        0: {**guard, "spine": (0, 0, 0), "head": (0, 0, 0)},
        45: {"spine": (-3, 0, 0, 0, 0, -0.012), "head": (3, 0, 0), "arm_r": (25, 16, 0), "arm_l": (5, -14, 0)},
        90: {**guard, "spine": (0, 0, 0), "head": (0, 0, 0)}})
    clip(arm, "run", walk_cycle(30, 48, 14, 0.05, 45, {"arm_r": (-14, 24, 0), "fore_r": (50, 0, 0), "hand_r": (-30, 0, 0), "cape": (-42, 0, 0), "cape_low": (-14, 0, 0)}))
    # right to left
    clip(arm, "attack_1", {
        0: {**guard},
        5: {"spine": (0, 0, -42), "hips": (0, 0, -14), "head": (0, 0, 34), "arm_r": (78, 0, -62), "fore_r": (20, 0, 0), "hand_r": (-70, 0, 0), **legs},
        8: {"spine": (-6, 0, -20), "arm_r": (84, 0, -40), "fore_r": (5, 0, 0)},
        11: {"cape": (-26, 0, -18), "cape_low": (-20, 0, -10), "spine": (-10, 0, 46), "hips": (0, 0, 14), "head": (0, 0, -34), "arm_r": (84, 0, 52), "fore_r": (8, 0, 0), "arm_l": (-35, -25, 0)},
        16: {"spine": (-8, 0, 54), "arm_r": (74, 0, 66), "fore_r": (25, 0, 0)},
        25: {**guard, **REST, "spine": (0, 0, 0), "hips": (0, 0, 0), "head": (0, 0, 0), "leg_r": (0, 0, 0), "shin_r": (0, 0, 0), "leg_l": (0, 0, 0), "shin_l": (0, 0, 0)}})
    # left to right
    clip(arm, "attack_2", {
        0: {"spine": (-6, 0, 40), "head": (0, 0, -30), "arm_r": (74, 0, 62), "fore_r": (35, 0, 0), "hand_r": (-60, 0, 0), "arm_l": (-20, -20, 0), "leg_r": (16, 0, 0), "shin_r": (-14, 0, 0), "leg_l": (-14, 0, 0)},
        7: {"spine": (-6, 0, 50), "arm_r": (80, 0, 70), "fore_r": (30, 0, 0), "hand_r": (-70, 0, 0)},
        11: {"cape": (-26, 0, 18), "cape_low": (-20, 0, 10), "spine": (-10, 0, -44), "hips": (0, 0, -14), "head": (0, 0, 34), "arm_r": (84, 0, -58), "fore_r": (4, 0, 0), "arm_l": (30, -35, 0)},
        16: {"spine": (-6, 0, -52), "arm_r": (74, 0, -72)},
        25: {**guard, **REST, "spine": (0, 0, 0), "hips": (0, 0, 0), "head": (0, 0, 0), "leg_r": (0, 0, 0), "shin_r": (0, 0, 0), "leg_l": (0, 0, 0), "shin_l": (0, 0, 0)}})
    # big wind-up, wide finish
    clip(arm, "attack_3", {
        0: {"spine": (0, 0, -30), "arm_r": (80, 0, -60), "hand_r": (-60, 0, 0), "fore_r": (20, 0, 0)},
        9: {"root": (0, 0, 0, 0, 0, 0.12), "spine": (12, 0, -66), "hips": (0, 0, -24), "head": (0, 0, 60), "arm_r": (112, 0, -62), "fore_r": (25, 0, 0), "hand_r": (-55, 0, 0), "arm_l": (70, -10, -30), "leg_r": (-26, 0, 0), "shin_r": (-30, 0, 0), "leg_l": (30, 0, 0), "shin_l": (-34, 0, 0)},
        12: {"root": (0, 0, 0, 0, 0, 0.05), "spine": (-6, 0, -30), "arm_r": (90, 0, -50), "hand_r": (-75, 0, 0), "fore_r": (4, 0, 0)},
        16: {"cape": (-45, 0, -20), "cape_low": (-30, 0, -10), "root": (0, 0, 0, 0, 0, -0.06), "spine": (-22, 0, 62), "hips": (0, 0, 26), "head": (10, 0, -50), "arm_r": (78, 0, 66), "arm_l": (-50, -30, 0), "leg_r": (30, 0, 0), "shin_r": (-34, 0, 0), "leg_l": (-26, 0, 0), "shin_l": (-20, 0, 0)},
        24: {"spine": (-18, 0, 70), "arm_r": (66, 0, 76)},
        36: {**guard, **REST, "root": (0, 0, 0), "spine": (0, 0, 0), "hips": (0, 0, 0), "head": (0, 0, 0), "leg_r": (0, 0, 0), "shin_r": (0, 0, 0), "leg_l": (0, 0, 0), "shin_l": (0, 0, 0)}})
    keys = {
        0: {**guard},
        6: {"spine": (-8, 0, -30), "arm_r": (80, 0, -70), "fore_r": (0, 0, 0), "hand_r": (-80, 0, 0), "arm_l": (80, 0, 70), "fore_l": (0, 0, 0), "leg_r": (-20, 0, 0), "shin_r": (-30, 0, 0), "leg_l": (20, 0, 0), "shin_l": (-30, 0, 0)},
        18: {"spine": (-8, 0, 20), "cape": (-60, 0, 0), "cape_low": (-20, 0, 0)},
        26: {**guard, **REST, "spine": (0, 0, 0), "leg_r": (0, 0, 0), "shin_r": (0, 0, 0), "leg_l": (0, 0, 0), "shin_l": (0, 0, 0)}}
    turning(keys, 5, 19, 720)
    keys[0]["root"] = (0, 0, 0)
    keys[26]["root"] = (0, 0, 720)
    clip(arm, "spin", keys)
    # forward roll around the body's middle
    keys = {}
    tuck = {"spine": (-40, 0, 0), "head": (-30, 0, 0), "leg_r": (95, 0, 0), "leg_l": (95, 0, 0), "shin_r": (-110, 0, 0), "shin_l": (-110, 0, 0), "arm_r": (60, 0, 0), "arm_l": (60, 0, 0), "fore_l": (80, 0, 0), "fore_r": (60, 0, 0)}
    for i in range(7):
        a = math.radians(-60 * i)
        c = 0.85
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
        leg, shin, arm, fore, hand = (n + "_" + side for n in ("leg", "shin", "arm", "fore", "hand"))
        cyl((0.12 * s, 0, 0.73), 0.036, 0.045, 0.42, "bone", leg, sides=6)
        ball((0.13 * s, 0.01, 0.51), (0.11, 0.12, 0.11), "bone", shin, detail=1)
        cyl((0.13 * s, 0, 0.29), 0.04, 0.036, 0.40, "bone", shin, sides=6)
        cyl((0.13 * s, 0, 0.20), 0.055, 0.065, 0.22, "rust", shin, sides=7)
        box((0.13 * s, 0.05, 0.035), (0.10, 0.25, 0.07), "bone_dark", shin, bevel=0.02)
        ball((0.25 * s, 0, 1.44), (0.13, 0.13, 0.13), "bone", arm, detail=1)
        cyl((0.27 * s, 0, 1.30), 0.033, 0.038, 0.28, "bone", arm, sides=6)
        ball((0.29 * s, 0, 1.15), (0.085, 0.085, 0.085), "bone", fore, detail=1)
        cyl((0.30 * s, 0.01, 1.02), 0.033, 0.035, 0.24, "bone", fore, sides=6)
        box((0.31 * s, 0.02, 0.865), (0.10, 0.11, 0.12), "bone_dark", hand, bevel=0.03)
        for y in (-0.03, 0.03):
            spike((0.31 * s, 0.06 + y, 0.84), (0.31 * s, 0.10 + y, 0.74), 0.018, "bone", hand, 4)
    # one rusty shoulder plate
    shell((0.29, 0, 1.45), (0.30, 0.31, 0.27), "rust", "arm_r", rot=(0, 22, 0), cut=0.0, rim="iron")
    spike((0.37, 0, 1.52), (0.47, 0, 1.68), 0.04, "iron", "arm_r", 5)
    # pelvis, torn rags, spine and ribs
    box((0, 0, 0.97), (0.27, 0.17, 0.11), "bone", "hips", bevel=0.03)
    box((0, 0, 1.03), (0.30, 0.20, 0.05), "leather", "hips", bevel=0.012)
    for x, h in ((-0.09, 0.34), (0.0, 0.46), (0.09, 0.30)):
        box((x, 0.09, 1.0 - h / 2), (0.085, 0.02, h), "rag", "hips", rot=(4, 0, 0), bevel=0.0, top=1.3)
        box((x, -0.09, 1.0 - h / 2), (0.085, 0.02, h * 1.1), "rag", "hips", rot=(-4, 0, 0), bevel=0.0, top=1.3)
    cyl((0, -0.03, 1.25), 0.04, 0.04, 0.46, "bone_dark", "spine", sides=6)
    for i, width in enumerate((0.27, 0.33, 0.37, 0.36)):
        box((0, 0.0, 1.19 + i * 0.075), (width, 0.21, 0.04), "bone", "spine", rot=(-8, 0, 0), bevel=0.016)
    box((0, 0.105, 1.31), (0.05, 0.03, 0.26), "bone_dark", "spine", bevel=0.012)
    ball((0, 0.0, 1.30), (0.17, 0.12, 0.20), "eye_glow", "spine", detail=1)
    # stolen loot on the back
    ball((-0.04, -0.21, 1.27), (0.31, 0.26, 0.36), "sack", "spine", detail=2)
    cyl((-0.02, -0.18, 1.46), 0.05, 0.08, 0.08, "sack", "spine", rot=(-12, 0, 0), sides=7)
    for at in ((-0.05, -0.19, 1.50), (0.01, -0.17, 1.50), (-0.02, -0.22, 1.49)):
        cyl(at, 0.036, 0.036, 0.018, "gold", "spine", rot=(30, 25, 0), sides=8)
    # skull in a dark hood
    ball((0, 0.02, 1.68), (0.235, 0.27, 0.25), "bone", "head", detail=2)
    box((0, 0.085, 1.565), (0.14, 0.14, 0.07), "bone", "head", bevel=0.02)
    for x in (-0.045, -0.015, 0.015, 0.045):
        box((x, 0.155, 1.59), (0.02, 0.012, 0.035), "bone_dark", "head", bevel=0.0)
    for s in (1, -1):
        ball((0.05 * s, 0.128, 1.675), (0.075, 0.055, 0.07), "void", "head", detail=1)
        ball((0.05 * s, 0.150, 1.675), (0.038, 0.025, 0.034), "eye_glow", "head", detail=1)
        box((0.055 * s, 0.140, 1.722), (0.09, 0.04, 0.022), "bone", "head", rot=(0, -16 * s, 0), bevel=0.006)
    shell((0, -0.025, 1.70), (0.31, 0.33, 0.32), "rag", "head", rot=(-24, 0, 0), cut=0.02)
    box((0, -0.10, 1.60), (0.25, 0.13, 0.24), "rag", "head", bevel=0.05)
    spike((0, -0.12, 1.76), (0, -0.33, 1.70), 0.10, "rag", "head", 6)
    # chipped cleaver
    cyl((0.31, 0.05, 0.865), 0.02, 0.02, 0.24, "leather", "hand_r", rot=(-90, 0, 0), sides=6)
    box((0.31, 0.17, 0.865), (0.03, 0.04, 0.17), "iron", "hand_r", bevel=0.008)
    flat_blade([(0.19, -0.03), (0.19, 0.045), (0.50, 0.065), (0.58, 0.03), (0.66, 0.075), (0.84, 0.05), (0.90, -0.03), (0.50, -0.045)],
               0.022, "rust", "hand_r", (0.31, 0.0, 0.865))
    flat_blade([(0.22, -0.048), (0.50, -0.064), (0.92, -0.042), (0.90, -0.02), (0.50, -0.035), (0.22, -0.02)],
               0.012, "edge", "hand_r", (0.31, 0.0, 0.865))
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


# --- items: grip at the origin, blade toward +Y, edge up (Z) ----------------

def flat_blade(outline, thickness, color, bone=None, at=(0, 0, 0)):
    """Extrudes an outline of (y, z) points. The spine is thicker than the border."""
    bm = bmesh.new()
    cy = sum(p[0] for p in outline) / len(outline)
    cz = sum(p[1] for p in outline) / len(outline)
    right = [bm.verts.new((0.004, y, z)) for y, z in outline]
    left = [bm.verts.new((-0.004, y, z)) for y, z in outline]
    face_r = bm.faces.new(right)
    face_l = bm.faces.new(list(reversed(left)))
    n = len(outline)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((right[j], right[i], left[i], left[j]))
    for face, side in ((face_r, 1), (face_l, -1)):
        inner = bmesh.ops.inset_individual(bm, faces=[face], thickness=0.012, use_even_offset=True)
        for v in face.verts:
            v.co.x = side * thickness / 2
    bm.transform(Matrix.Translation(Vector(at)))
    return finish(bm, "blade", color, bone, 0.0)


def grow(outline, amount):
    cz = sum(p[1] for p in outline) / len(outline)
    y0, y1 = min(p[0] for p in outline), max(p[0] for p in outline)
    return [(y + amount * 2.2 * (y - y0) / (y1 - y0), z + (amount if z > cz else -amount)) for y, z in outline]


def sword(name, outline, guard, metal="plate_mid", trim="edge", wings=0.0):
    reset()
    flat_blade(outline, 0.045, metal)
    flat_blade(grow(outline, 0.022), 0.014, "glow")
    cyl((0, 0, 0), 0.022, 0.022, 0.26, "leather", rot=(90, 0, 0), sides=7)
    ball((0, -0.15, 0), (0.06, 0.07, 0.06), "glow", detail=1)
    cyl((0, -0.13, 0), 0.036, 0.028, 0.03, trim, rot=(90, 0, 0), sides=7)
    box((0, 0.14, 0), (0.055, 0.06, 0.10), trim, bevel=0.015)
    for s in (1, -1):
        horn([(0, 0.14, 0.03 * s), (0, 0.13, guard * 0.6 * s), (0, 0.20 + wings, guard * s)], [0.03, 0.024], trim, None, 5)
        if wings:
            horn([(0, 0.18, 0.03 * s), (0, 0.24, guard * 0.7 * s), (0, 0.42, guard * 0.85 * s)], [0.022, 0.018], "glow", None, 4)
    ball((0.025, 0.14, 0), (0.03, 0.05, 0.05), "glow", detail=1)
    ball((-0.025, 0.14, 0), (0.03, 0.05, 0.05), "glow", detail=1)
    join(name)
    export(name)


def armor():
    reset()
    box((0, 0, 0), (0.36, 0.22, 0.34), "plate", bevel=0.06, top=1.18)
    for s in (1, -1):
        shell((0.24 * s, 0, 0.13), (0.24, 0.28, 0.24), "plate_mid", None, rot=(0, 24 * s, 0), cut=0.0, rim="edge")
        spike((0.30 * s, 0, 0.21), (0.42 * s, 0, 0.38), 0.045, "edge", None)
        box((0.09 * s, 0.125, 0.07), (0.14, 0.02, 0.022), "glow", rot=(0, 28 * s, 0), bevel=0.0)
    ball((0, 0.125, 0.0), (0.09, 0.06, 0.12), "glow", detail=1)
    box((0, 0, -0.17), (0.34, 0.23, 0.06), "bronze", bevel=0.015)
    join("armor")
    export("armor")


def amulet():
    reset()
    bpy.ops.mesh.primitive_torus_add(major_radius=0.17, minor_radius=0.014, major_segments=16, minor_segments=5, location=(0, 0, 0.14), rotation=(math.radians(90), 0, 0))
    bpy.context.object.data.materials.append(material("bronze"))
    box((0, 0, -0.10), (0.17, 0.05, 0.17), "plate_mid", rot=(0, 45, 0), bevel=0.015)
    ball((0, 0, -0.10), (0.13, 0.10, 0.17), "glow", detail=1)
    for x, z in ((0.16, -0.10), (-0.16, -0.10), (0, -0.29)):
        spike((x * 0.5, 0, -0.10 + (z + 0.10) * 0.5), (x * 1.15, 0, -0.10 + (z + 0.10) * 1.1), 0.035, "edge", None, 4)
    join("amulet")
    export("amulet")


def small_things():
    reset()
    cyl((0, 0, 0), 0.13, 0.13, 0.04, "gold", rot=(90, 0, 0), sides=12, bevel=0.01)
    box((0, 0, 0), (0.06, 0.055, 0.06), "bronze", rot=(0, 45, 0), bevel=0.0)
    join("coin")
    export("coin")
    reset()
    ball((0, 0, 0), (0.26, 0.26, 0.26), "life", detail=2)
    join("orb")
    export("orb")


# --- arena ------------------------------------------------------------------

def scenery():
    reset()
    box((0, 0, 0.15), (1.6, 1.6, 0.30), "stone_dark", bevel=0.06)
    box((0, 0, 0.38), (1.36, 1.36, 0.18), "stone", bevel=0.05)
    cyl((0, 0, 1.35), 0.52, 0.47, 1.8, "stone", sides=8, bevel=0.02)
    for z in (0.75, 1.95):
        cyl((0, 0, z), 0.58, 0.58, 0.12, "stone_dark", sides=8, bevel=0.03)
    box((0, 0, 2.36), (1.25, 1.25, 0.24), "stone_dark", bevel=0.06, top=1.15)
    for x in (-0.55, 0.55):
        for y in (-0.55, 0.55):
            spike((x, y, 2.44), (x * 1.15, y * 1.15, 2.95), 0.13, "stone_dark", None, 4)
    join("pillar")
    export("pillar")
    reset()
    # 3.4 m of wall: base, blocks, buttress and iron teeth
    box((0, 0, 0.18), (3.4, 1.0, 0.36), "stone_dark", bevel=0.04)
    for row in range(3):
        for col in range(3):
            shift = 0.28 if row % 2 else -0.28
            box((-1.1 + col * 1.1 + shift * 0.4, 0, 0.66 + row * 0.6), (1.06, 0.78, 0.56), "stone", bevel=0.045)
    box((0, 0, 2.28), (3.4, 0.95, 0.18), "stone_dark", bevel=0.03)
    box((1.7, 0, 1.35), (0.5, 1.15, 2.7), "stone_dark", bevel=0.06, top=0.8)
    for x in (-1.2, -0.6, 0.0, 0.6, 1.2):
        spike((x, 0, 2.35), (x, 0, 2.95), 0.07, "iron", None, 4)
    join("wall")
    export("wall")
    reset()
    cyl((0, 0, 0.08), 0.32, 0.26, 0.16, "iron", sides=8, bevel=0.02)
    cyl((0, 0, 0.60), 0.07, 0.07, 1.0, "iron", sides=6)
    cyl((0, 0, 1.15), 0.14, 0.34, 0.26, "iron", sides=8, bevel=0.02)
    for i in range(4):
        a = math.radians(45 + 90 * i)
        horn([(math.cos(a) * 0.30, math.sin(a) * 0.30, 1.24), (math.cos(a) * 0.42, math.sin(a) * 0.42, 1.36), (math.cos(a) * 0.36, math.sin(a) * 0.36, 1.58)], [0.04, 0.03], "iron", None, 5)
    for x, y, h, r in ((0, 0, 0.62, 0.17), (0.12, 0.05, 0.40, 0.10), (-0.10, 0.08, 0.44, 0.10), (-0.02, -0.13, 0.36, 0.09)):
        spike((x, y, 1.22), (x * 0.5, y * 0.5, 1.22 + h), r, "flame", None, 6)
    join("brazier")
    export("brazier")


hero()
skeleton()
sword("sword_balanced", [(0.16, -0.05), (0.16, 0.05), (0.34, 0.075), (0.42, 0.05), (0.95, 0.055), (1.18, 0.0), (0.95, -0.055), (0.42, -0.05), (0.34, -0.075)], 0.20)
sword("sword_light", [(0.16, -0.03), (0.16, 0.035), (0.60, 0.035), (0.95, 0.075), (1.16, 0.15), (0.98, 0.02), (0.60, -0.025)], 0.13)
sword("sword_broad", [(0.16, -0.07), (0.16, 0.08), (0.36, 0.15), (0.44, 0.11), (0.74, 0.14), (0.82, 0.19), (0.98, 0.15), (1.32, 0.02), (1.0, -0.11), (0.44, -0.09), (0.36, -0.13)], 0.22)
sword("sword_legendary", [(0.16, -0.06), (0.16, 0.06), (0.38, 0.13), (0.46, 0.07), (0.70, 0.085), (0.78, 0.14), (0.88, 0.08), (1.34, 0.0), (0.88, -0.08), (0.78, -0.14), (0.70, -0.085), (0.46, -0.07), (0.38, -0.13)], 0.30, "plate", "gold", 0.08)
armor()
amulet()
small_things()
scenery()
print("MODELS DONE")
