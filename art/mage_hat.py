"""The hat of the mage of the smoke as a thing of its own, for the heroes. Usage: blender -b --factory-startup --python art/mage_hat.py -- <mage.glb> <hat.glb> [picture]"""
import bpy, sys, math, bmesh, os
from mathutils import Vector
from mathutils.bvhtree import BVHTree
SRC, OUT = sys.argv[sys.argv.index("--")+1:][:2]
PIC = sys.argv[sys.argv.index("--")+3] if len(sys.argv) > sys.argv.index("--")+3 else ""
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
mage = next(o for o in bpy.data.objects if o.name.startswith("Mage") and o.type == "MESH")
rig = mage.find_armature()
rig.data.pose_position = "REST"
place = mage.matrix_world.copy()
bm = bmesh.new(); bm.from_mesh(mage.data); bm.transform(place)
tree = BVHTree.FromBMesh(bm)
ways = [Vector((0, 0, 1))] + [Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e))) for e in (math.radians(38), math.radians(62)) for a in [k * math.pi / 8 for k in range(16)]]
keep = []
for f in bm.faces:
    c = f.calc_center_median()
    if c.z < 1.74: continue
    # only the cloth that is seen from above, and the whole crown: never the face that is inside
    open_sky = any(f.normal.dot(w) > 0.03 and tree.ray_cast(c + f.normal * 0.003, w)[0] is None for w in ways)
    if open_sky or c.z > 1.95: keep.append(f)
chosen = set(keep)
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f not in chosen], context="FACES")
# crumbs away
seen = {}
def key(v): return tuple(round(x, 4) for x in v.co)
links = {}
for f in bm.faces:
    ks = [key(v) for v in f.verts]
    for k in ks: links.setdefault(k, set()).update(ks)
group = {}
for k in links:
    if k in group: continue
    st = [k]; group[k] = k
    while st:
        a = st.pop()
        for b in links[a]:
            if b not in group: group[b] = k; st.append(b)
size = {}
for k, g in group.items(): size[g] = size.get(g, 0) + 1
big = max(size, key=size.get); print("HAT parts", sorted(size.values())[-6:])
bmesh.ops.delete(bm, geom=[f for f in bm.faces if group[key(f.verts[0])] != big], context="FACES")
# the lining: the same cloth seen from below, a little inside, dark
back = bmesh.ops.duplicate(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:])["geom"]
inner = [f for f in back if isinstance(f, bmesh.types.BMFace)]
bm.normal_update()
ways_in = {v: v.normal.copy() for v in back if isinstance(v, bmesh.types.BMVert)}
for v, n in ways_in.items(): v.co -= n * 0.004
bmesh.ops.reverse_faces(bm, faces=inner)
for f in inner: f.material_index = 1
mesh = bpy.data.meshes.new("MageHat"); bm.to_mesh(mesh)
mesh.materials.append(mage.data.materials[0])
shade = bpy.data.materials.new("HatLining"); shade.use_nodes = True
node = next(n for n in shade.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); node.inputs["Base Color"].default_value = (0.045, 0.041, 0.036, 1); node.inputs["Roughness"].default_value = 0.95
mesh.materials.append(shade)
hat = bpy.data.objects.new("MageHat", mesh); bpy.context.collection.objects.link(hat)
for o in list(bpy.data.objects):
    if o is not hat: bpy.data.objects.remove(o)
zs = [v.co.z for v in mesh.vertices]; print("HAT", len(mesh.vertices), len(mesh.polygons), min(zs), max(zs))
# the opening is the origin, a little above the brow
hat.data.transform(__import__("mathutils").Matrix.Translation((0, 0.02, -1.87)))
bpy.context.view_layer.objects.active = hat; hat.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_animations=False, export_materials="PLACEHOLDER", export_tangents=True)
if PIC:
    sc = bpy.context.scene; sc.render.engine = "BLENDER_WORKBENCH"; sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x = sc.render.resolution_y = 480
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = 1.0
    for i, (az, el) in enumerate([(90, 10), (0, 10), (-90, 25), (90, -35)]):
        a, e = math.radians(az), math.radians(el)
        d = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)))
        cam.location = d * 3 + Vector((0, 0, 0.1)); cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = "%s_%d.png" % (PIC, i); bpy.ops.render.render(write_still=True)
print("HAT DONE")
