# The box with the spring in three parts, so that it opens in the fight: crate, lid (its origin is the hinge) and puppet.
# Usage: blender -b --factory-startup --python art/circus_box.py     The colours stay in box.glb: the game gives them to the parts.
import bpy, bmesh, os
from mathutils import Matrix, Vector
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models", "circus")
AT = {"Crate": Vector((0, 0, 0)), "Lid": Vector((0, .13, -.04)), "Puppet": Vector((-.08, -.18, -.14))}
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "box.glb"))
box = next(o for o in bpy.context.scene.objects if o.type == 'MESH'); bpy.context.view_layer.objects.active = box; box.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# loose pieces, whatever the seams of the colours cut
at = {}; group = list(range(len(box.data.vertices)))
def root(i):
    while group[i] != i: group[i] = group[group[i]]; i = group[i]
    return i
for v in box.data.vertices:
    k = tuple(round(c, 5) for c in v.co); at.setdefault(k, v.index); group[root(v.index)] = root(at[k])
for e in box.data.edges: group[root(e.vertices[0])] = root(e.vertices[1])
span = {}
for v in box.data.vertices:
    lo, hi = span.setdefault(root(v.index), ([9] * 3, [-9] * 3))
    for a in range(3): lo[a] = min(lo[a], v.co[a]); hi[a] = max(hi[a], v.co[a])
def part(i):
    lo, hi = span[root(i)]; y, z = (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2
    return "Crate" if z < -.02 and hi[2] < .05 else "Lid" if y > .1 else "Puppet"
kinds = [part(p.vertices[0]) for p in box.data.polygons]
out = []
for name, pivot in AT.items():
    mesh = box.data.copy(); o = bpy.data.objects.new(name, mesh); bpy.context.collection.objects.link(o)
    normals = [Vector(n.vector) for n in mesh.corner_normals]; keep = [k == name for k in kinds]
    kept = [normals[l] for p in mesh.polygons if keep[p.index] for l in p.loop_indices]
    bm = bmesh.new(); bm.from_mesh(mesh); bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not keep[f.index]], context='FACES'); bm.to_mesh(mesh); bm.free()
    mesh.normals_split_custom_set(kept)
    mesh.transform(Matrix.Translation(-pivot)); o.location = pivot; out.append(o); print("PART", name, len(mesh.polygons), [round(c, 2) for c in o.dimensions])
bpy.ops.object.select_all(action='DESELECT')
for o in out: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "box_parts.glb"), use_selection=True, export_materials='NONE', export_tangents=True)
