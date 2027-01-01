"""The steel body of the Lutador without the pelt of the bear, for when another mantle takes its place. Under the pelt the model has nothing,
so the clean side of the armor is turned to the other one, and the back is drawn to the middle where the pelt crossed it.
Usage: blender -b --factory-startup --python art/fighter_bare.py -- [picture.png]     Result: art/skins/fighter_v2_bare.glb, without clips and
with only the names of the images. Then: node art/class_pieces.js fighter_v2_bare"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# How far the pelt goes over the clean side of the back, by height.
EDGE = ((0.76, 0.0), (0.83, 0.10), (1.00, 0.125), (1.55, 0.125), (1.66, 0.09), (1.76, 0.0))
SIDE = 0.33


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "fighter_v2.glb"))
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
rig.animation_data_clear()
for action in list(bpy.data.actions):
    bpy.data.actions.remove(action)
for bone in rig.pose.bones:
    bone.matrix_basis = Matrix()
body = next(o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith("Body"))
hands = next(o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith("Hands"))
for ob in list(bpy.data.objects):
    if ob not in (rig, body, hands):
        bpy.data.objects.remove(ob, do_unlink=True)
bpy.context.view_layer.update()
skirts = sorted(b.name for b in rig.data.bones if b.name.startswith("skirt"))
at = {b.name: (rig.matrix_world @ b.matrix_local).translation.copy() for b in rig.data.bones}


def twin(name):
    """The same bone of the other side."""
    if name[-2:] in ("_l", "_r"):
        return name[:-1] + ("r" if name[-1] == "l" else "l")
    if name.startswith("skirt"):
        here = at[name].copy()
        here.x *= -1
        same = [n for n in skirts if n.split("_")[-1] == name.split("_")[-1]]
        return min(same, key=lambda n: (at[n] - here).length)
    return name


print("INFO twins", {n: twin(n) for n in skirts})
world = body.matrix_world.copy()
me = bmesh.new()
me.from_mesh(body.data)
me.transform(world)
heights, edges = zip(*EDGE)
edge = lambda v: float(np.interp(v.co.z, heights, edges)) if v.co.y < 0.02 else 0.0
# The steel of the clean side, from the edge of the pelt on, comes to the middle.
bmesh.ops.delete(me, geom=[f for f in me.faces if all(v.co.x < edge(v) for v in f.verts)], context="FACES")
bmesh.ops.delete(me, geom=[v for v in me.verts if not v.link_faces], context="VERTS")
for v in me.verts:
    near = edge(v)
    if near > 0 and v.co.x < SIDE:
        v.co.x = SIDE * (v.co.x - near) / (SIDE - near)
bmesh.ops.bisect_plane(me, geom=me.verts[:] + me.edges[:] + me.faces[:], plane_co=(0, 0, 0), plane_no=(1, 0, 0), clear_inner=True, dist=1e-5)
half = body.data.copy()
me.to_mesh(half)
for v in me.verts:
    v.co.x *= -1
bmesh.ops.reverse_faces(me, faces=me.faces[:])
other = body.data.copy()
me.to_mesh(other)
me.free()
parts = []
for data in (half, other):
    ob = bpy.data.objects.new("half", data)
    bpy.context.scene.collection.objects.link(ob)
    for group in body.vertex_groups:
        ob.vertex_groups.new(name=twin(group.name) if data is other else group.name)
    parts.append(ob)
bpy.ops.object.select_all(action="DESELECT")
for ob in parts:
    ob.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.object.join()
bare = parts[0]
name = body.name
bpy.data.objects.remove(body, do_unlink=True)
bare.data.transform(world.inverted())
bare.parent, bare.matrix_world = rig, world
bare.name = bare.data.name = "Body"
seam = bmesh.new()
seam.from_mesh(bare.data)
bmesh.ops.remove_doubles(seam, verts=[v for v in seam.verts if abs((world @ v.co).x) < 0.004], dist=0.006)
seam.to_mesh(bare.data)
seam.free()
bare.modifiers.new("Armature", "ARMATURE").object = rig
print("INFO faces", len(bare.data.polygons))
PICTURE = "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1
for ob in bpy.data.objects:
    ob.select_set(True)
if not PICTURE:
    for image in bpy.data.images:
        image.scale(4, 4)
        image.pack()
if not PICTURE:
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "art", "skins", "fighter_v2_bare.glb"), export_format="GLB", use_selection=True, export_image_format="AUTO", export_animations=False)

if PICTURE:
    scene = bpy.context.scene
    for column, turn in enumerate((180, 0, 90, 270)):
        for ob in (bare, hands):
            shot = bpy.data.objects.new("shot", ob.data)
            shot.matrix_world = Matrix.Translation((column * 1.3, 0, 0)) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ ob.matrix_world
            scene.collection.objects.link(shot)
    bare.hide_render = hands.hide_render = True
    camera = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    camera.data.type, camera.data.ortho_scale = "ORTHO", 5.2
    camera.location, camera.rotation_euler = (1.95, -20, 1.0), (math.pi / 2, 0, 0)
    scene.collection.objects.link(camera)
    scene.camera = camera
    for spin, power in (((55, 0, -35), 4.5), ((60, 0, 50), 2.5)):
        sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
        sun.data.energy, sun.rotation_euler = power, [math.radians(v) for v in spin]
        scene.collection.objects.link(sun)
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    sky = next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND")
    sky.inputs[0].default_value = (0.4, 0.42, 0.44, 1)
    scene.render.resolution_x, scene.render.resolution_y = 1500, 620
    scene.view_settings.view_transform = "Standard"
    scene.render.filepath = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
    bpy.ops.render.render(write_still=True)
