"""Wax bishop: Tripo returned one matte surface; here wax shines, gold thread is metal and cloth stays matte.
Usage: blender --background --factory-startup --python art/bosses/bishop_surface.py -- out.glb
"""
import os
import sys
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "..", "tripo", "wax_bishop_v1.glb"))
o = next(o for o in bpy.data.objects if o.type == "MESH")
tree = o.data.materials[0].node_tree
image = {n.image.name.split("_")[0]: n.image for n in tree.nodes if n.type == "TEX_IMAGE" and n.image}


def pixels(i):
    w, h = i.size
    a = np.empty(w * h * 4, np.float32)
    i.pixels.foreach_get(a)
    return a.reshape(h, w, 4)


# height of each texel: the candles are as yellow as the gold thread, but only they are up there
out = next(n for n in tree.nodes if n.type == "OUTPUT_MATERIAL"); was = out.inputs[0].links[0].from_socket
geo = tree.nodes.new("ShaderNodeNewGeometry"); em = tree.nodes.new("ShaderNodeEmission")
tree.links.new(geo.outputs["Position"], em.inputs[0]); tree.links.new(em.outputs[0], out.inputs[0])
bake = bpy.data.images.new("bake", 2048, 2048, float_buffer=True); bake.colorspace_settings.name = "Non-Color"
target = tree.nodes.new("ShaderNodeTexImage"); target.image = bake; tree.nodes.active = target
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 1
bpy.context.view_layer.objects.active = o; o.select_set(True)
bpy.ops.object.bake(type="EMIT", margin=8)
z = pixels(bake)[..., 2:3].repeat(2, 0).repeat(2, 1)
zs = [v[2] for v in o.bound_box]; z = z - (min(zs) + max(zs)) / 2 - o.matrix_world.translation.z
tree.links.new(was, out.inputs[0])
for n in (geo, em, target):
    tree.nodes.remove(n)

full = pixels(image["Color"]).copy(); orm = pixels(image["ORM"]).copy()
c = full[..., :3]; r, g, b = c[..., :1], c[..., 1:2], c[..., 2:3]
step = lambda v, lo, hi: np.clip((v - lo) / (hi - lo), 0, 1)
cloth = step((r - g) - 0.45 * r, -0.05, 0.05)
gold = step((g - b) / np.maximum(r, 0.05), 0.24, 0.34) * (1 - cloth) * (1 - step(z, 0.20, 0.24))
skin = step((r - g) / np.maximum(r, 0.05), 0.20, 0.28) * (1 - gold) * (1 - cloth)
wax = (1 - cloth) * (1 - gold) * (1 - skin)
light = c.mean(-1, keepdims=True)
orm[..., 1:2] = cloth * 0.88 + gold * (0.36 + 0.2 * (0.6 - light)) + skin * 0.55 + wax * (0.34 + 0.35 * step(0.55 - light, 0, 0.35))
orm[..., 2:3] = gold * 0.85
waxc = np.clip(c * np.array([1.06, 1.05, 1.04]), 0, 1); goldc = np.clip(c * np.array([1.18, 1.0, 0.72]), 0, 1); clothc = c * np.array([0.78, 0.62, 0.68])
full[..., :3] = cloth * clothc + gold * goldc + skin * c + wax * waxc
for k, a in (("Color", full), ("ORM", orm)):
    image[k].pixels.foreach_set(np.clip(a, 0, 1).astype(np.float32).ravel()); image[k].update(); image[k].pack()
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format="GLB")
