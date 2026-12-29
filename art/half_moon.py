"""Meia-Lua: the curved blade that the Ninja throws. blender -b --factory-startup --python art/half_moon.py"""
import math
import os

import bmesh
import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RADIUS, OPEN, STEPS = 0.52, 118.0, 36


def material(name, color, metal, rough):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    shader = next(n for n in made.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = rough
    return made


bpy.ops.wm.read_factory_settings(use_empty=True)
me = bmesh.new()
rings = []
for i in range(STEPS + 1):
    share = i / STEPS * 2 - 1
    a = math.radians(share * OPEN)
    way = Vector((math.sin(a), math.cos(a), 0))
    # the crescent is widest in the middle, where the hand holds it, and both ends are points
    wide = 0.105 * (1 - abs(share) ** 2.2) + 0.004
    grip = abs(share) < 0.16
    # a small notch before the grip, and teeth on the back near the ends
    if 0.16 <= abs(share) < 0.24:
        wide *= 0.72
    back = 0.028 if i % 6 == 3 and 0.35 < abs(share) < 0.85 else 0.0
    thick = 0.020 if grip else 0.013 * (1 - abs(share) ** 3) + 0.002
    inner, spine, edge = RADIUS - wide * 0.55 - back, RADIUS - wide * 0.05, RADIUS + wide * 0.65
    if grip:
        edge = RADIUS + wide * 0.28
    rings.append((grip, [me.verts.new(p) for p in (way * inner, way * spine + Vector((0, 0, thick)), way * edge, way * spine - Vector((0, 0, thick)))]))
for (a_grip, a), (b_grip, b) in zip(rings, rings[1:]):
    for k in range(4):
        face = me.faces.new((a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]))
        face.material_index = 1 if a_grip and b_grip else (2 if k in (1, 2) else 0)
me.faces.new(rings[0][1])
me.faces.new(rings[-1][1][::-1])
for v in me.verts:
    v.co -= Vector((0, RADIUS * 0.45, 0))
bmesh.ops.recalc_face_normals(me, faces=me.faces)
mesh = bpy.data.meshes.new("HalfMoon")
me.to_mesh(mesh)
for made in (material("Dark", (0.035, 0.03, 0.035), 0.85, 0.42), material("Wrap", (0.30, 0.01, 0.02), 0.0, 0.8), material("Edge", (0.62, 0.60, 0.62), 1.0, 0.22)):
    mesh.materials.append(made)
ob = bpy.data.objects.new("HalfMoon", mesh)
bpy.context.scene.collection.objects.link(ob)
bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "assets", "gear", "half_moon.glb"), export_format="GLB")
print("INFO half moon: %d faces" % len(mesh.polygons))
