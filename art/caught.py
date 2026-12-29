"""Clips of who is held from behind by a zombie, for every class (they share the bones, as in get_up.py): "caught", that loops, and "caught_bite".
The struggle comes from the library of Tripo (art/tripo/caught_moves.glb). Writes assets/models/caught.glb.
Usage: blender -b --factory-startup --python art/caught.py"""
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import library
import motion
import whole

BONES = [("root", None, (0, 0, 0)), ("hips", "root", (0, -0.05, 0.94)), ("spine", "hips", (0, -0.09, 1.18)), ("head", "spine", (0, -0.06, 1.57))]
GRIP = [("grip_r", "hand_r", (0.28, -0.02, 0.88))]
for side, s in (("r", 1), ("l", -1)):
    BONES += [("arm_" + side, "spine", (0.24 * s, -0.08, 1.47)), ("fore_" + side, "arm_" + side, (0.28 * s, -0.08, 1.23)), ("hand_" + side, "fore_" + side, (0.28 * s, -0.06, 0.96)),
              ("leg_" + side, "hips", (0.15 * s, -0.05, 0.94)), ("shin_" + side, "leg_" + side, (0.16 * s, -0.05, 0.58)), ("foot_" + side, "shin_" + side, (0.16 * s, -0.07, 0.14))]
BONES += GRIP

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
mesh = bpy.data.meshes.new("Tie")
mesh.from_pydata([(0, 0, 0), (0.001, 0, 0), (0, 0.001, 0)], [], [(0, 1, 2)])
tie = bpy.data.objects.new("Tie", mesh)
bpy.context.collection.objects.link(tie)
for name, _, _ in BONES:
    tie.vertex_groups.new(name=name).add([0, 1, 2], 1.0 if name == "root" else 0.0, "REPLACE")
tie.parent = arm
tie.modifiers.new("Armature", "ARMATURE").object = arm
mover = motion.Mover(arm)
take = library.fit(next(iter(library.read("caught", 1.98).values())), mover)
one = library.moment(take, 200)
feet = {s: mover.sole(0.17 * x, 0.02 * x, 0.0, -8 * x) for s, x in (("r", 1), ("l", -1))}
rest, _ = whole.at_rest(mover, (one, feet, {"r": 8, "l": 8}))
still = lambda f: 0.0
# the weapon hangs open to the right, away from who bites in front and from who holds behind
HANGS = (0.75, 0.12, -0.62)
whole.move(mover, "caught", take, [(0, 120), (55, 210), (110, 300), (165, 210), (220, 120)], rest, enter=0, grip=None, travel=still, points=HANGS)
whole.move(mover, "caught_bite", take, [(0, 120), (5, 96), (12, 84), (24, 100), (40, 140), (90, 200)], rest, enter=0, grip=None, travel=still, points=HANGS)
bpy.context.scene.frame_end = 220
arm.animation_data.action = None
bpy.ops.export_scene.gltf(filepath=os.path.join(os.path.dirname(HERE), "assets", "models", "caught.glb"), export_format="GLB", export_yup=True, export_animations=True,
                          export_animation_mode="ACTIONS", export_force_sampling=True, export_optimize_animation_size=True, export_skins=True)
