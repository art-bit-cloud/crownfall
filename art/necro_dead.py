"""What the abilities of the Necromante call from the ground: the buried king (a skeleton of the packs without its blade, with a crown and
the movement of the two hands) and the bones of the great spine.
blender -b --factory-startup --python art/necro_dead.py"""
import math
import os
import random

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector, noise

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODELS = os.path.join(ROOT, "assets", "models")
TICKS = 60


def export(name, **more):
    bpy.ops.export_scene.gltf(filepath=os.path.join(MODELS, name), export_format="GLB", export_yup=True, export_apply=False, **more)


# (tick, bones). Degrees over the axes of the model: x bends ahead (+) or back (-), y tilts, z turns.
# arms: the way of the upper arm and of the forearm in the model, for the right side; the left is its mirror.
KEYS = [
    (0, {"spine": 46, "head": 24, "arm": (0.55, 0.35, -0.75), "fore": (0.10, 0.75, -0.65)}),
    (16, {"spine": 34, "head": 6, "arm": (0.75, 0.45, -0.45), "fore": (0.05, 0.75, -0.66)}),
    (34, {"spine": 2, "head": -14, "arm": (0.92, 0.15, 0.10), "fore": (0.35, 0.25, 0.90)}),
    (50, {"spine": -20, "head": -4, "arm": (0.62, -0.10, 0.78), "fore": (-0.18, -0.30, 0.94)}),
    (58, {"spine": -26, "head": 4, "arm": (0.52, -0.25, 0.82), "fore": (-0.30, -0.50, 0.82)}),
    (65, {"spine": 22, "head": 0, "arm": (0.42, 0.85, 0.30), "fore": (-0.22, 0.90, 0.15)}),
    (70, {"spine": 58, "head": -26, "arm": (0.36, 0.84, -0.42), "fore": (-0.14, 0.66, -0.74)}),
    (74, {"spine": 63, "head": -30, "arm": (0.38, 0.82, -0.46), "fore": (-0.12, 0.62, -0.78)}),
    (92, {"spine": 60, "head": -26, "arm": (0.40, 0.80, -0.46), "fore": (-0.10, 0.62, -0.78)}),
    (130, {"spine": 48, "head": 20, "arm": (0.55, 0.50, -0.66), "fore": (0.00, 0.70, -0.70)}),
]


def ease(a, b, t):
    s = min(max((t - a) / (b - a), 0.0), 1.0)
    return s * s * (3 - 2 * s)


def king():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = TICKS
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, "skeleton.glb"))
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    arm.animation_data_clear()
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    for ob in list(bpy.data.objects):
        if ob.type == "MESH" and ob.name.startswith("Ico"):
            bpy.data.objects.remove(ob)
    # the blade goes, the eyes stay
    gear = bpy.data.objects["Gear"]
    held = gear.vertex_groups["grip_r"].index
    cut = bmesh.new()
    cut.from_mesh(gear.data)
    deform = cut.verts.layers.deform.verify()
    bmesh.ops.delete(cut, geom=[v for v in cut.verts if v[deform].get(held, 0) > 0.5], context="VERTS")
    cut.to_mesh(gear.data)
    # nobody sees below the belt, that is under the ground
    body = bpy.data.objects["Skeleton"]
    low = {body.vertex_groups[n].index for n in ("shin_l", "shin_r", "foot_l", "foot_r")}
    cut = bmesh.new()
    cut.from_mesh(body.data)
    deform = cut.verts.layers.deform.verify()
    bmesh.ops.delete(cut, geom=[v for v in cut.verts if sum(w for g, w in v[deform].items() if g in low) > 0.5], context="VERTS")
    cut.to_mesh(body.data)
    crown(arm)
    bones = {b.name: b for b in arm.data.bones}
    for bone in arm.pose.bones:
        bone.rotation_mode = "QUATERNION"
    action = bpy.data.actions.new("smite")
    arm.animation_data_create()
    arm.animation_data.action = action

    def at(frame):
        for (t0, a), (t1, b) in zip(KEYS, KEYS[1:]):
            if frame <= t1:
                s = ease(t0, t1, frame) if t1 not in (65, 70) else (frame - t0) / (t1 - t0)
                mix = lambda n: a[n] + (b[n] - a[n]) * s if not isinstance(a[n], tuple) else Vector(a[n]).normalized().slerp(Vector(b[n]).normalized(), s)
                return {n: mix(n) for n in a}
        return KEYS[-1][1]

    for frame in range(0, KEYS[-1][0] + 1):
        now = at(frame)
        sway = 1.5 * math.sin(frame * 0.35) if 34 < frame < 60 else 0.0
        turned = {"root": Matrix.Identity(3), "hips": Euler((math.radians(-now["spine"] * 0.25), 0, 0)).to_matrix()}
        turned["spine"] = Euler((math.radians(-now["spine"]), math.radians(sway), 0)).to_matrix()
        turned["head"] = turned["spine"] @ Euler((math.radians(-now["head"]), 0, 0)).to_matrix()
        for s, out in (("r", 1), ("l", -1)):
            for part, child in (("arm", "fore"), ("fore", "hand")):
                rest = (bones["%s_%s" % (child, s)].head_local - bones["%s_%s" % (part, s)].head_local).normalized()
                way = Vector(now[part]).normalized()
                turned["%s_%s" % (part, s)] = rest.rotation_difference(Vector((way.x * out, way.y, way.z))).to_matrix()
            turned["hand_" + s] = turned["fore_" + s]
        for name, turn in turned.items():
            bone = bones[name]
            above = turned.get(bone.parent.name, Matrix.Identity(3)) if bone.parent else Matrix.Identity(3)
            rest = bone.matrix_local.to_3x3()
            pose = arm.pose.bones[name]
            pose.rotation_quaternion = (rest.inverted() @ above.transposed() @ turn @ rest).to_quaternion()
            pose.keyframe_insert("rotation_quaternion", frame=frame)
    export("buried_king.glb", export_animations=True, export_force_sampling=True, export_animation_mode="ACTIONS")


def crown(arm):
    """Broken points of old iron over the hood."""
    random.seed(4)
    mesh = bpy.data.meshes.new("Crown")
    form = bmesh.new()
    count, radius, middle = 36, 0.155, Vector((0, -0.055, 1.80))
    rows = []
    for i in range(count):
        around = math.tau * i / count
        point = abs(((i % 6) / 3.0) - 1.0)
        tall = 0.055 + 0.17 * point ** 1.6 * (0.55 if i // 6 in (1, 4) else 1.0)
        ring = []
        for deep, high in ((1.0, 0.0), (1.05 + 0.12 * point, tall), (0.96 + 0.12 * point, tall - 0.004), (0.92, 0.0)):
            ring.append(form.verts.new(middle + Vector((math.sin(around) * radius * deep, math.cos(around) * radius * deep * 1.12, high))))
        rows.append(ring)
    for i in range(count):
        a, b = rows[i], rows[(i + 1) % count]
        for k in range(4):
            form.faces.new((a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4]))
    bmesh.ops.recalc_face_normals(form, faces=form.faces)
    form.to_mesh(mesh)
    paint = bpy.data.materials.new("Old iron")
    paint.use_nodes = True
    shader = next(n for n in paint.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = (0.16, 0.13, 0.08, 1)
    shader.inputs["Metallic"].default_value = 0.8
    shader.inputs["Roughness"].default_value = 0.5
    mesh.materials.append(paint)
    ob = bpy.data.objects.new("Crown", mesh)
    bpy.context.scene.collection.objects.link(ob)
    ob.vertex_groups.new(name="head").add(range(len(mesh.vertices)), 1.0, "REPLACE")
    ob.parent = arm
    ob.modifiers.new("Rig", "ARMATURE").object = arm


def tube(form, way, sizes, flat=1.0, sides=9, rough=0.0):
    """A bone along a line. Closed at the two ends."""
    rings, colors = [], []
    before = None
    for i, (at, size) in enumerate(zip(way, sizes)):
        ahead = (way[min(i + 1, len(way) - 1)] - way[max(i - 1, 0)]).normalized()
        across = ahead.cross(Vector((1, 0, 0)) if before is None else before.cross(ahead)).normalized() if before is None else (before - ahead * before.dot(ahead)).normalized()
        before = across
        other = ahead.cross(across)
        ring = []
        for k in range(sides):
            turn = math.tau * k / sides
            off = across * math.cos(turn) * flat + other * math.sin(turn)
            wear = 1.0 + rough * noise.noise(at * 5.0 + off * 1.7)
            ring.append(form.verts.new(at + off * size * wear))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            form.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    form.faces.new(rings[0][::-1])
    form.faces.new(rings[-1])


def finish(name, form, material):
    bmesh.ops.recalc_face_normals(form, faces=form.faces)
    mesh = bpy.data.meshes.new(name)
    layer = form.loops.layers.color.new("Color")
    tops = max(v.co.z for v in form.verts)
    for face in form.faces:
        face.smooth = True
        for loop in face.loops:
            at = loop.vert.co
            dirt = 0.5 + 0.5 * noise.noise(at * 3.1) + 0.22 * noise.noise(at * 13.0)
            pale = min(max(0.52 + 0.62 * dirt * (0.45 + 0.55 * min(max(at.z, 0.0) / max(tops * 0.6, 0.01), 1.0)), 0.08), 1.0)
            loop[layer] = (0.90 * pale, 0.82 * pale, 0.64 * pale, 1)
    form.to_mesh(mesh)
    mesh.materials.append(material)
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def spine():
    """Spike: one vertebra of the great spine, that tears the ground. Rib: one side of the cage, that turns over its foot."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    material = bpy.data.materials.new("Bone")
    material.use_nodes = True
    tree = material.node_tree
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Roughness"].default_value = 0.72
    colors = tree.nodes.new("ShaderNodeVertexColor")
    colors.layer_name = "Color"
    tree.links.new(colors.outputs[0], shader.inputs["Base Color"])
    for kind in range(3):
        random.seed(20 + kind)
        form = bmesh.new()
        # the body of the vertebra, half in the ground, and the long blade of its back, that leans ahead
        tube(form, [Vector((0, y, 0.14 + 0.03 * math.sin(y * 9))) for y in (-0.42, -0.36, -0.2, 0.0, 0.2, 0.36, 0.42)], [0.20, 0.34, 0.27, 0.24, 0.27, 0.34, 0.20], rough=0.35, sides=12)
        tall = 1.75 + 0.35 * random.random()
        lean = 0.55 + 0.25 * random.random()
        way = [Vector((0.05 * math.sin(3 * t + kind), -0.12 + lean * t * t, 0.1 + tall * t)) for t in (i / 9 for i in range(10))]
        tube(form, way, [0.20 * (1 - t) ** 0.7 + 0.012 for t in (i / 9 for i in range(10))], flat=0.55, rough=0.5)
        for out in (-1, 1):
            # the wings of the vertebra
            way = [Vector((out * (0.12 + 0.95 * math.sin(t * 1.35)), 0.05 + 0.40 * t, 0.12 + 1.15 * t ** 1.4 * (0.8 + 0.2 * random.random()))) for t in (i / 8 for i in range(9))]
            tube(form, way, [0.13 * (1 - t) ** 0.8 + 0.010 for t in (i / 8 for i in range(9))], flat=0.6, rough=0.5)
        finish("Spike_%d" % kind, form, material)
    form = bmesh.new()
    # a half arch: its foot is at the origin and the point falls over the middle, at -1.5 m to the side
    way = []
    for i in range(17):
        t = i / 16
        turn = math.radians(-28 + 178 * t)
        way.append(Vector((-1.45 + 1.62 * math.cos(turn), 0.10 * math.sin(t * 3), 0.62 + 1.62 * math.sin(turn) * 1.18)))
    foot = way[0].copy()
    way = [w - foot for w in way]
    tube(form, way, [0.155 * (1 - 0.55 * i / 16) * (1 if i < 14 else (17 - i) / 3.4) + 0.008 for i in range(17)], flat=0.62, rough=0.4, sides=10)
    finish("Rib", form, material)
    export("great_spine.glb", export_animations=False, export_vertex_color="MATERIAL")


king()
spine()
