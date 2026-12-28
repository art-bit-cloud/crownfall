"""The scythe of the Ceifador, from the file of Tripo to the size of the game: art/tripo/greatscythe_v1.glb to assets/gear/scythe.glb.
The blade opens away from the shaft around the neck, the cracks get their own light and the grip of the right hand goes to the origin,
with the shaft ahead (-Z in the game) and the beak down.
blender -b --factory-startup --python art/greatscythe.py"""
import math
import os

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
LENGTH = 2.20
# all in the file of Tripo, that is one metre high
# near the end of the shaft: what is left behind the hands would go through the body when the arms stretch
GRIP = -0.31
NECK = 0.415
OPENS = 26.0
FACES = 14000

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "tripo", "greatscythe_v1.glb"))
ob = next(o for o in bpy.data.objects if o.type == "MESH")
ob.data.transform(ob.matrix_world)
ob.parent = None
ob.matrix_world.identity()
for other in [o for o in bpy.data.objects if o != ob]:
    bpy.data.objects.remove(other)
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
ob.modifiers.new("less", "DECIMATE").ratio = FACES / len(ob.data.polygons)
bpy.ops.object.modifier_apply(modifier="less")

p = np.empty(len(ob.data.vertices) * 3)
ob.data.vertices.foreach_get("co", p)
p = p.reshape(-1, 3)
p[:, :2] -= np.median(p[p[:, 2] < -0.25], axis=0)[:2]
s = np.clip((p[:, 1] - 0.020) / 0.045, 0, 1)
turn = np.radians(OPENS) * s * s * (3 - 2 * s)
y, z = p[:, 1].copy(), p[:, 2] - NECK
p[:, 1] = y * np.cos(turn) - z * np.sin(turn)
p[:, 2] = y * np.sin(turn) + z * np.cos(turn) + NECK
# shaft ahead, beak down
out = np.stack([p[:, 0], p[:, 2] - GRIP, -p[:, 1]], 1) * LENGTH
ob.data.vertices.foreach_set("co", out.ravel())
ob.data.update()
ob.name = ob.data.name = "Right"

material = ob.data.materials[0]
tree = material.node_tree
shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
for image in list(bpy.data.images):
    if image.size[0] > 1024:
        image.scale(1024, 1024)
colour = shader.inputs["Base Color"].links[0].from_node
while colour.type != "TEX_IMAGE":
    colour = next(i for i in colour.inputs if i.links).links[0].from_node
c = np.empty(1024 * 1024 * 4, np.float32)
colour.image.pixels.foreach_get(c)
c = c.reshape(-1, 4)
hot = np.clip((c[:, 0] - c[:, 2] - 0.10) / 0.16, 0, 1) * np.clip((c[:, 0] - 0.20) / 0.2, 0, 1)
light = np.ones_like(c)
light[:, 0], light[:, 1], light[:, 2] = hot, hot * 0.20, hot * 0.04
glow = bpy.data.images.new("scythe_glow", 1024, 1024)
glow.pixels.foreach_set(light.ravel())
glow.pack()
# the metal is darker than the dark of the cloth
c[:, :3] *= 1.35
colour.image.pixels.foreach_set(np.clip(c, 0, 1).ravel())
for image in bpy.data.images:
    image.pack()
node = tree.nodes.new("ShaderNodeTexImage")
node.image = glow
tree.links.new(node.outputs["Color"], shader.inputs["Emission Color"])
shader.inputs["Emission Strength"].default_value = 6.0
print("INFO lit %.3f, faces %d, box %s %s, tip %s" % (hot.mean(), len(ob.data.polygons), out.min(0).round(2), out.max(0).round(2), out[out[:, 2].argmin()].round(2)))
bpy.ops.export_scene.gltf(filepath=os.path.join(os.path.dirname(HERE), "assets", "gear", "scythe.glb"), export_format="GLB", export_yup=True, export_animations=False, export_image_format="AUTO")
