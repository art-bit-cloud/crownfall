"""Mirror duelist: tells cloth, ruff, mirror and armour apart and rewrites metal and roughness, which Tripo returned blotchy.
Usage: blender --background --factory-startup --python art/bosses/duelist_surface.py -- out.glb
"""
import os
import sys
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "..", "tripo", "mirror_duelist_v1.glb"))
o = next(o for o in bpy.data.objects if o.type == "MESH")
me = o.data
mat = me.materials[0]
tree = mat.node_tree
image = {n.image.name.split("_")[0]: n.image for n in tree.nodes if n.type == "TEX_IMAGE" and n.image}


def pixels(i):
    w, h = i.size
    a = np.empty(w * h * 4, np.float32)
    i.pixels.foreach_get(a)
    return a.reshape(h, w, 4)


color = pixels(image["Color"])[..., :3].copy()
size = color.shape[0]
nv = len(me.vertices)
co = np.empty(nv * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
R = np.array(o.matrix_world.to_3x3()); co = co @ R.T + np.array(o.matrix_world.translation)
# front is +X: side is y, height is z
z = co[:, 2] - (co[:, 2].min() + co[:, 2].max()) / 2
side = co[:, 1] - np.median(co[(z > 0.1) & (z < 0.2), 1]); front = co[:, 0]
print("front range", front.min(), front.max(), "z", z.min(), z.max())
nl = len(me.loops)
uv = np.empty(nl * 2, np.float32); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
lv = np.empty(nl, np.int32); me.loops.foreach_get("vertex_index", lv)
px = np.clip((uv * size).astype(int), 0, size - 1)
lc = color[px[:, 1], px[:, 0]]
vc = np.zeros((nv, 3)); np.add.at(vc, lv, lc); vc /= np.maximum(np.bincount(lv, minlength=nv), 1)[:, None]
# vertices split at the seams are one point again, so that smoothing crosses them
_, weld = np.unique(np.round(co * 20000).astype(np.int64), axis=0, return_inverse=True)
weld = weld.ravel(); nw = weld.max() + 1
ed = np.empty(len(me.edges) * 2, np.int32); me.edges.foreach_get("vertices", ed); ed = weld[ed.reshape(-1, 2)]
ed = ed[ed[:, 0] != ed[:, 1]]
deg = np.bincount(ed.ravel(), minlength=nw) + 1.0


def smooth(v, times):
    a = np.bincount(weld, v, nw) / np.bincount(weld, minlength=nw)
    for _ in range(times):
        a = (a + np.bincount(ed[:, 0], a[ed[:, 1]], nw) + np.bincount(ed[:, 1], a[ed[:, 0]], nw)) / deg
    return a[weld]


lum = vc.mean(1); warm = vc[:, 0] - vc[:, 2]
step = lambda v, a, b: np.clip((v - a) / (b - a), 0, 1)
cloth = ((warm < 0.02) & (lum < 0.36) & (z < 0.09)).astype(float)
# the embroidery says nothing: the cloth around it decides
say = np.where((warm > 0.13) & (z < 0.05), 0.02, 1.0)
cloth = step(smooth(cloth * say, 40) / np.maximum(smooth(say, 40), 1e-4), 0.42, 0.54)
# below the hip plates only the legs are metal
leg_front = np.median(front[(z < -0.15) & (z > -0.3) & (np.abs(side) < 0.05) & (cloth < 0.2)])
print('leg front', leg_front)
cloth = np.where((z < -0.1) & ((np.abs(side) > 0.058) | (front < leg_front - 0.075)), 1.0, cloth)
ruff = ((warm > 0.13) & (lum > 0.45) & (z > 0.275) & (z < 0.375)).astype(float)
ruff = step(smooth(ruff, 25), 0.45, 0.6)
centre = np.median(front[(z > 0.1) & (z < 0.2)])
mirror = ((z > 0.27) & (ruff < 0.5)) | ((z > 0.055) & (z < 0.29) & (np.abs(side) < 0.075))
mirror = smooth(mirror.astype(float), 4) * (1 - cloth)
face = smooth(((z > 0.29) & (z < 0.42) & (np.abs(side) < 0.036) & (front > np.quantile(front[(z > .3) & (z < .41) & (np.abs(side) < .036)], .55)) & (lum > .45) & (warm < 0.09)).astype(float), 3)

paint = me.color_attributes.new("part", "FLOAT_COLOR", "POINT")
mirror = np.where(face > 0.3, 1.0, mirror * 0.8)
data = np.stack([cloth, ruff, mirror, np.ones(nv)], 1).astype(np.float32)
paint.data.foreach_set("color", data.ravel())
bake = bpy.data.images.new("bake", 2048, 2048, float_buffer=True); bake.colorspace_settings.name = "Non-Color"
out = next(n for n in tree.nodes if n.type == "OUTPUT_MATERIAL")
was = out.inputs[0].links[0].from_socket
at = tree.nodes.new("ShaderNodeVertexColor"); at.layer_name = "part"
em = tree.nodes.new("ShaderNodeEmission"); tree.links.new(at.outputs[0], em.inputs[0]); tree.links.new(em.outputs[0], out.inputs[0])
target = tree.nodes.new("ShaderNodeTexImage"); target.image = bake; tree.nodes.active = target
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 1
bpy.context.view_layer.objects.active = o; o.select_set(True)
bpy.ops.object.bake(type="EMIT", margin=8)
part = pixels(bake)[..., :3].repeat(2, 0).repeat(2, 1)
tree.links.new(was, out.inputs[0])
for n in (at, em, target):
    tree.nodes.remove(n)
cl, rf, mi = (np.clip(part[..., k:k + 1], 0, 1) for k in range(3))
c = color; l = c.mean(-1, keepdims=True); w = (c[..., :1] - c[..., 2:3])
only = np.clip((mi - 0.82) / 0.12, 0, 1)
mi = np.clip(mi / 0.8, 0, 1)
gold = np.clip((w - 0.13 - 0.05 * mi) / 0.08, 0, 1) * (1 - rf) * (1 - only)
c = c * (1 - only) + np.maximum(l, 0.62) * np.array([0.98, 1.0, 1.04]) * only
steel = np.clip(l + (c - l) * 0.45, 0, 1)
steel = np.clip((steel - 0.08) * 1.3, 0.02, 1)
glass = np.clip(l + (c - l) * 0.5 + np.array([-0.02, 0.0, 0.035]), 0, 1); glass = np.clip((glass - 0.15) * 1.6, 0.05, 0.95)
metalc = steel * (1 - mi) + glass * mi
goldc = np.clip(c * np.array([1.0, 0.86, 0.62]), 0, 1)
hard = metalc * (1 - gold) + goldc * gold
newc = hard * (1 - cl) * (1 - rf) + c * np.clip(cl + rf, 0, 1)
newc = newc * (1 - gold * cl) + goldc * gold * cl
metal = (0.82 + 0.18 * only) * (1 - cl) * (1 - rf) + cl * gold * 0.8
wear = np.clip((0.5 - l) * 0.35, -0.05, 0.12)
rough = (0.36 + wear) * (1 - mi) + (0.17 + wear * 0.6 * (1 - only) - 0.11 * only) * mi
rough = rough * (1 - gold) + 0.32 * gold
rough = rough * (1 - cl) * (1 - rf) + 0.86 * np.clip(cl + rf, 0, 1)
rough = rough * (1 - gold * cl) + 0.42 * gold * cl
orm = pixels(image["ORM"]).copy(); orm[..., 1:2] = rough; orm[..., 2:3] = metal
full = pixels(image["Color"]).copy(); full[..., :3] = newc
bump = pixels(image["NormalGL"]).copy(); bump[..., :3] = bump[..., :3] * (1 - only) + np.array([0.5, 0.5, 1.0]) * only
for k, a in (("Color", full), ("ORM", orm), ("NormalGL", bump)):
    image[k].pixels.foreach_set(np.clip(a, 0, 1).astype(np.float32).ravel()); image[k].update(); image[k].pack()
me.color_attributes.remove(me.color_attributes["part"])
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB")
