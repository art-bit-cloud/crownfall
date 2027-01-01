"""The three mantles that every class can wear: from the raw models to assets/gear/mantle_<name>.glb.
The origin is the base of the neck. The sides go with the arms, so the cloth rises with them; CharacterVisual ties it to the skeleton of each class.
Usage: blender -b --factory-startup --python art/mantles.py"""
import math
import os

import bpy
import numpy as np
from mathutils import Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "assets", "gear")
# Width in metres, how much of the height is collar, how far the back is from the neck, and how dark the paint gets: the drawings came washed by their light.
MANTLES = {"winter": (0.92, 0.10, 0.27, 0.80), "crow": (0.92, 0.13, 0.29, 0.95), "royal": (0.90, 0.13, 0.27, 0.55)}
ARM = 0.62


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


for name, (width, collar, behind, light) in MANTLES.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "meshy", "mantle_%s_v1.glb" % name))
    ob = next(o for o in bpy.data.objects if o.type == "MESH")
    ob.data.transform(Matrix.Rotation(math.pi, 4, "Z") @ ob.matrix_world)
    ob.parent, ob.matrix_world = None, Matrix()
    p = np.array([v.co[:] for v in ob.data.vertices])
    p *= width / (p[:, 0].max() - p[:, 0].min())
    top = p[:, 2].max()
    p -= ((p[:, 0].min() + p[:, 0].max()) / 2, p[:, 1].min() + behind, top - collar)
    ob.data.vertices.foreach_set("co", p.ravel())
    ob.data.update()
    print("INFO", name, "faces", len(ob.data.polygons), "low", p.min(0).round(3), "high", p.max(0).round(3))
    rig = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for bone, x in (("spine", 0), ("arm_l", -0.2), ("arm_r", 0.2)):
        made = rig.data.edit_bones.new(bone)
        made.head, made.tail = (x, 0, 0), (x, 0, 0.1)
    bpy.ops.object.mode_set(mode="OBJECT")
    side = ARM * smooth(0.14, 0.40, np.abs(p[:, 0]))
    for bone, share in (("spine", 1 - side), ("arm_l", side * (p[:, 0] < 0)), ("arm_r", side * (p[:, 0] > 0))):
        group = ob.vertex_groups.new(name=bone)
        for i in np.nonzero(share > 0.004)[0]:
            group.add([int(i)], float(share[i]), "REPLACE")
    ob.parent = rig
    ob.modifiers.new("Armature", "ARMATURE").object = rig
    ob.name = ob.data.name = "Mantle"
    material = ob.data.materials[0]
    material.name = "mantle_" + name
    shader = next(n for n in material.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Metallic"].default_value, shader.inputs["Roughness"].default_value = 0.0, 0.9
    material.use_backface_culling = False
    for image in bpy.data.images:
        if image.size[0] > 1024:
            image.scale(1024, 1024)
        tone = np.empty(len(image.pixels), np.float32)
        image.pixels.foreach_get(tone)
        tone = tone.reshape(-1, 4)
        tone[:, :3] *= light
        image.pixels.foreach_set(tone.ravel())
        image.update()
        image.pack()
        image.name = "Color"
    for o in bpy.data.objects:
        o.select_set(o in (ob, rig))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "mantle_%s.glb" % name), export_format="GLB", use_selection=True, export_image_format="AUTO", export_animations=False)
    print("INFO SAVED", name)
