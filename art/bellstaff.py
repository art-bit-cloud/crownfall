"""The staff of the Sineira, from the file of Tripo to the size of the game: art/tripo/bellringer_staff_v1.glb to assets/gear/bellstaff.glb.
It came as one skin. The bell is cut away from its frame and becomes "Bell", a child of "Right" that hangs from its ring and swings around X
(scenes/components/hanging_bell.gd). The hand goes to the origin with the shaft ahead (-Z in the game), the crack looks to the enemy and has light.
blender -b --factory-startup --python art/bellstaff.py"""
import os

import bmesh
import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
LENGTH = 1.95
# from the end of the shaft to the hand: casting.STAFF of heroes.bellringer()
HAND = 1.16
GRIP = HAND / LENGTH - 0.5
# in the file of Tripo, that is one metre high with the shaft on Z and the frame on Y
RING = 0.428
FACES = {"Right": 9000, "Bell": 6000}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "tripo", "bellringer_staff_v1.glb"))
ob = next(o for o in bpy.data.objects if o.type == "MESH")
ob.data.transform(ob.matrix_world)
ob.parent = None
ob.matrix_world.identity()
for other in [o for o in bpy.data.objects if o != ob]:
    bpy.data.objects.remove(other)


def hangs(p):
    """Is this point of the bell, of its crown or of the clapper?"""
    x, y, z = abs(p.x), abs(p.y), p.z
    if not 0.268 < z < 0.447:
        return False
    if z < 0.2945:
        return (x * x + y * y) ** 0.5 < 0.020
    if z < 0.394:
        return not (x < 0.0165 and y > (0.0605 if z < 0.33 else 0.0565))
    # the two loops of the crown; the arch goes through the big one
    return (x > 0.0135 and y < 0.012) or (z < 0.4265 and y < 0.026)


whole = bmesh.new()
whole.from_mesh(ob.data)
bmesh.ops.remove_doubles(whole, verts=whole.verts, dist=1e-5)
# clean edges where the two were one: the rim against the posts, and the loops against the arch
for spot, way, near in (((0, 0.0605, 0), (0, 1, 0), lambda c: 0.285 < c.z < 0.33 and abs(c.x) < 0.024 and abs(c.y) > 0.045), ((0.0165, 0, 0), (1, 0, 0), lambda c: 0.285 < c.z < 0.33 and abs(c.y) > 0.050),
                        ((0.0135, 0, 0), (1, 0, 0), lambda c: 0.390 < c.z < 0.450 and abs(c.y) < 0.020), ((0, 0, 0.4265), (0, 0, 1), lambda c: abs(c.x) < 0.022 and abs(c.y) < 0.034),
                        ((0, 0, 0.2945), (0, 0, 1), lambda c: 0.045 < abs(c.y) < 0.075 and abs(c.x) < 0.03)):
    for sign in (1, -1):
        spot_, way_ = Vector(spot) * sign if spot[2] == 0 else Vector(spot), Vector(way)
        faces = [f for f in whole.faces if near(f.calc_center_median())]
        parts = {e for f in faces for e in f.edges} | {v for f in faces for v in f.verts}
        bmesh.ops.bisect_plane(whole, geom=faces + list(parts), plane_co=spot_, plane_no=way_, dist=1e-6)
bmesh.ops.triangulate(whole, faces=[f for f in whole.faces if len(f.verts) > 3])
whole.faces.index_update()
mine = {f: hangs(f.calc_center_median()) for f in whole.faces}
# only the biggest piece is the bell: crumbs stay in the frame
left, best = {f for f, own in mine.items() if own}, set()
while left:
    stack = [left.pop()]
    part = set(stack)
    while stack:
        for near in (n for e in stack.pop().edges for n in e.link_faces if n in left):
            left.discard(near)
            part.add(near)
            stack.append(near)
    print("INFO part of the bell: %d faces" % len(part))
    if len(part) > 400:
        best |= part
index = {f.index for f in best}
whole.to_mesh(ob.data)
whole.free()


def piece(name, keep):
    data = ob.data.copy()
    made = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(made)
    me = bmesh.new()
    me.from_mesh(data)
    me.faces.ensure_lookup_table()
    bmesh.ops.delete(me, geom=[f for f in me.faces if (f.index in index) != keep], context="FACES")
    uv = me.loops.layers.uv.active
    ends = [e for e in me.edges if e.is_boundary]
    paint = {v: next(l[uv].uv.copy() for l in v.link_loops) for e in ends for v in e.verts}
    closed = bmesh.ops.holes_fill(me, edges=ends, sides=0)["faces"]
    rest = [e for e in me.edges if e.is_boundary]
    if rest:
        closed += [g for g in bmesh.ops.triangle_fill(me, edges=rest, use_beauty=True)["geom"] if isinstance(g, bmesh.types.BMFace)]
    for f in closed:
        spot = paint.get(f.verts[0], next(iter(paint.values())))
        for l in f.loops:
            l[uv].uv = spot
    bmesh.ops.triangulate(me, faces=[f for f in closed if len(f.verts) > 3])
    print("INFO %s: %d faces, %d holes closed, %d edges open" % (name, len(me.faces), len(closed), sum(e.is_boundary for e in me.edges)))
    me.to_mesh(data)
    me.free()
    if data.has_custom_normals:
        data.attributes.remove(data.attributes["custom_normal"])
    data.shade_smooth()
    bpy.context.view_layer.objects.active = made
    made.modifiers.new("less", "DECIMATE").ratio = FACES[name] / len(data.polygons)
    bpy.ops.object.modifier_apply(modifier="less")
    p = np.empty(len(made.data.vertices) * 3)
    made.data.vertices.foreach_get("co", p)
    p = p.reshape(-1, 3)
    out = np.stack([-p[:, 1], p[:, 2] - (RING if keep else GRIP), -p[:, 0]], 1) * LENGTH
    made.data.vertices.foreach_set("co", out.ravel())
    made.data.update()
    return made


staff, bell = piece("Right", False), piece("Bell", True)
bell.parent = staff
bell.location = Vector((0, (RING - GRIP) * LENGTH, 0))
material = ob.data.materials[0]
bpy.data.objects.remove(ob)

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
hot = np.clip((c[:, 0] - c[:, 2] - 0.30) / 0.2, 0, 1) * np.clip((c[:, 0] - 0.55) / 0.2, 0, 1)
light = np.ones_like(c)
light[:, 0], light[:, 1], light[:, 2] = hot, hot * 0.58, hot * 0.16
glow = bpy.data.images.new("bellstaff_glow", 1024, 1024)
glow.pixels.foreach_set(light.ravel())
glow.pack()
# old bronze: warmer and lighter than it came, or it is black in the night of the game
c[:, :3] = np.clip(c[:, :3] * np.array((1.65, 1.45, 1.10)), 0, 1)
colour.image.pixels.foreach_set(c.ravel())
for image in bpy.data.images:
    image.pack()
node = tree.nodes.new("ShaderNodeTexImage")
node.image = glow
tree.links.new(node.outputs["Color"], shader.inputs["Emission Color"])
shader.inputs["Emission Strength"].default_value = 5.0
print("INFO lit %.4f, ring %.3f m over the hand" % (hot.mean(), (RING - GRIP) * LENGTH))
bpy.ops.export_scene.gltf(filepath=os.path.join(os.path.dirname(HERE), "assets", "gear", "bellstaff.glb"), export_format="GLB", export_yup=True, export_animations=False, export_image_format="AUTO")
