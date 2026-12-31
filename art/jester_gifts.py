"""What the king of the circus leaves to the hero: his mask, to wear, and his two daggers, for the Ninja.
Usage: blender -b --factory-startup --python art/jester_gifts.py -- [picture]     Result: assets/gear/jester_mask.glb and jester_daggers.glb"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "assets", "gear")
PIC = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1 else ""
# the middle of the mask in the model of the king, and how much smaller than there a hero wears it
MIDDLE, FACE = Vector((0.0, -0.125, 0.63)), 0.88
LONG, GRIP = 0.84, 0.27


def fetch(*path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "meshy", *path))
    ob = next(o for o in bpy.data.objects if o.type == "MESH")
    ob.data.transform(ob.matrix_world)
    ob.parent = None
    ob.matrix_world = Matrix()
    for other in list(bpy.data.objects):
        if other is not ob:
            bpy.data.objects.remove(other)
    return ob


def pictures(ob, name, size):
    tree = ob.data.materials[0].node_tree
    ob.data.materials[0].name = name
    for node in tree.nodes:
        if node.type == "TEX_IMAGE" and node.image:
            to = [l for l in tree.links if l.from_node == node]
            kind = "Color" if any(l.to_socket.name == "Base Color" for l in to) else "Normal" if any(l.to_node.type == "NORMAL_MAP" for l in to) else "ORM"
            node.image.name = f"{name}_{kind}"
            node.image.scale(size, size)
            node.image.pack()


def look(name):
    if not PIC:
        return
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"; sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x = sc.render.resolution_y = 480
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = "ORTHO"; cam.data.ortho_scale = 0.32 if name == "mask" else 0.95
    for i, az in enumerate((90, 40, -90)):
        d = Vector((math.cos(math.radians(az)), math.sin(math.radians(az)), 0.0))
        cam.location = d * 3; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = f"{PIC}_{name}_{i}.png"; bpy.ops.render.render(write_still=True)


def save(name, *obs):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in obs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name), export_format="GLB", use_selection=True, export_animations=False, export_tangents=True)


# --- the mask: what is pale on his face, and what is inside of its edge
king = fetch("circus_king_v1.glb")
shader = next(n for n in king.data.materials[0].node_tree.nodes if n.type == "BSDF_PRINCIPLED")
image = shader.inputs["Base Color"].links[0].from_node.image
W, H = image.size
pixels = np.empty(W * H * 4, np.float32); image.pixels.foreach_get(pixels); pixels = pixels.reshape(H, W, 4)
bm = bmesh.new(); bm.from_mesh(king.data)
uv = bm.loops.layers.uv.active


def is_pale(face):
    spots = [l[uv].uv for l in face.loops]
    spots.append(sum(spots, Vector((0, 0))) / 3)
    seen = [pixels[int(s.y * H) % H, int(s.x * W) % W, :3] for s in spots]
    return sum(c.min() > 0.36 and c.max() - c.min() < 0.26 for c in seen) >= 3


front = [f for f in bm.faces if (c := f.calc_center_median()).z > 0.47 and c.z < 0.79 and abs(c.x) < 0.13 and c.y < -0.085]
pale = {f for f in front if is_pale(f)}
# its edge, at each height: the outermost pale faces
rows = {}
for f in pale:
    c = f.calc_center_median()
    rows.setdefault(round(c.z / 0.012), []).append(c.x)
edge = {r: (min(x), max(x)) for r, x in rows.items() if len(x) > 3}
keep = set(pale)
for f in front:
    c = f.calc_center_median()
    r = round(c.z / 0.012)
    if r in edge and edge[r][0] + 0.012 < c.x < edge[r][1] - 0.012 and c.y < -0.105:
        keep.add(f)
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f not in keep], context="FACES")
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00002)
# crumbs away
left, parts = set(bm.faces), []
while left:
    todo, part = [left.pop()], []
    while todo:
        f = todo.pop(); part.append(f)
        for v in f.verts:
            for g in v.link_faces:
                if g in left:
                    left.discard(g); todo.append(g)
    parts.append(part)
parts.sort(key=len)
print("MASK parts", [len(p) for p in parts][-8:])
bmesh.ops.delete(bm, geom=[f for p in parts[:-1] if len(p) < 40 for f in p], context="FACES")
# only what is seen from the front, also through the eyes and the mouth: the shell behind them goes away
bm.normal_update()
tree = BVHTree.FromBMesh(bm)
ways = [Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) for a in np.radians((-14, 0, 14)) for e in np.radians((-8, 8))]
hidden = [f for f in bm.faces if not any(f.normal.dot(w) > 0.05 and tree.ray_cast(f.calc_center_median() + f.normal * 0.0008, w)[0] is None for w in ways)]
bmesh.ops.delete(bm, geom=hidden, context="FACES")
# a clean rim: cut by a convex outline seen from the front (x, z from the middle, in the size that he wears), and flat behind
rim = [((x - 350) * 0.000457, (350 - y) * 0.000457) for x, y in ((215, 122), (485, 122), (505, 165), (536, 215), (543, 300), (528, 385), (488, 460), (430, 530), (385, 580), (350, 606),
                                                                    (312, 590), (260, 530), (207, 450), (167, 370), (150, 290), (154, 215), (177, 160))]
rim = [Vector((x / FACE, 0.0, z / FACE)) + MIDDLE for x, z in rim]
for a, b in zip(rim, rim[1:] + rim[:1]):
    way = b - a
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=a, plane_no=Vector((-way.z, 0.0, way.x)), clear_outer=True)
bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=MIDDLE + Vector((0, 0.022, 0)), plane_no=Vector((0, 1, 0)), clear_outer=True)
bmesh.ops.triangulate(bm, faces=bm.faces[:])
bm.normal_update()
# the inside: the same shape a little behind, dark
back = bmesh.ops.duplicate(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:])["geom"]
ways = {v: v.normal.copy() for v in back if isinstance(v, bmesh.types.BMVert)}
for v, n in ways.items():
    v.co -= n * 0.004
inner = [f for f in back if isinstance(f, bmesh.types.BMFace)]
bmesh.ops.reverse_faces(bm, faces=inner)
for f in inner:
    f.material_index = 1
mesh = bpy.data.meshes.new("Mask"); bm.to_mesh(mesh)
# a hero looks to the other side of the king of the picture
mesh.transform(Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Scale(FACE, 4) @ Matrix.Translation(-MIDDLE))
mesh.materials.append(king.data.materials[0])
shade = bpy.data.materials.new("MaskLining"); shade.use_nodes = True
node = next(n for n in shade.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); node.inputs["Base Color"].default_value = (0.030, 0.026, 0.022, 1); node.inputs["Roughness"].default_value = 0.95
mesh.materials.append(shade)
mask = bpy.data.objects.new("Mask", mesh); bpy.context.collection.objects.link(mask)
pictures(king, "jester_mask", 1024)
bpy.data.objects.remove(king)
co = np.array([v.co for v in mesh.vertices]); print("MASK", len(mesh.polygons), co.min(0), co.max(0))
look("mask")
save("jester_mask.glb", mask)

# --- the daggers: the point to -Z of the game and the hand at the origin
right = fetch("circus", "dagger_v1.glb")
right.name = right.data.name = "Right"
right.data.transform(Matrix.Rotation(math.radians(90), 4, "Y") @ Matrix.Rotation(math.radians(-90), 4, "X") @ Matrix.Scale(LONG, 4) @ Matrix.Translation((0, 0, GRIP)))
pictures(right, "jester_dagger", 512)
left = right.copy(); left.name = "Left"; bpy.context.collection.objects.link(left)
co = np.array([v.co for v in right.data.vertices]); print("DAGGER", co.min(0), co.max(0))
look("dagger")
save("jester_daggers.glb", right, left)
