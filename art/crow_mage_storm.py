"""The second body of the Mago dos Corvos: the armor of the storm over the skeleton, the cloth and the clips that he already has.
The model came in the pose and with the measures of the first one, so each point takes the weights of the nearest skin of it.
Run it again after crow_mage.glb changes: the clips are the ones of that file.
Usage: blender -b --factory-startup --python art/crow_mage_storm.py -- [picture.png]     Result: assets/models/crow_mage_v2.glb"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
FACES, FPS = 60000, 60
TINY = 0.004
# The bends of the fingers, from the tips to the knuckles: (part of the hand, degrees). The thumb: above this along the staff, and this near.
CURL, THUMB = ((0.83, 35), (0.68, 45), (0.52, 40)), (0.035, 0.80)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS
bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "crow_mage.glb"))
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
old = next(o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith("Body"))
for ob in list(bpy.data.objects):
    if ob not in (rig, old):
        bpy.data.objects.remove(ob, do_unlink=True)
clips = {t.name: t.strips[0].action for t in rig.animation_data.nla_tracks}
rig.animation_data.action = None
for bone in rig.pose.bones:
    bone.matrix_basis = Matrix()
bpy.context.view_layer.update()
heads = {b.name: (rig.matrix_world @ b.matrix_local).translation.copy() for b in rig.data.bones}
before = old.matrix_world @ old.data.vertices[0].co
skin = np.array([(old.matrix_world @ v.co)[:] for v in old.data.vertices])

was = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "meshy", "crow_mage_storm_v1.glb"))
body = next(o for o in set(bpy.data.objects) - was if o.type == "MESH")
bpy.context.view_layer.objects.active = body
thin = body.modifiers.new("thin", "DECIMATE")
thin.ratio = FACES / len(body.data.polygons)
bpy.ops.object.modifier_apply(modifier=thin.name)
body.data.transform(Matrix.Rotation(math.pi, 4, "Z") @ body.matrix_world)
body.parent, body.matrix_world = None, Matrix()
p = np.array([v.co[:] for v in body.data.vertices])
grow = (skin[:, 2].max() - skin[:, 2].min()) / (p[:, 2].max() - p[:, 2].min())
# Both came with the middle at the origin, and the arms lie on each other.
p *= grow
p[:, 2] += skin[:, 2].min() - p[:, 2].min()
print("INFO grow", round(grow, 3), "old", skin.min(0).round(3), skin.max(0).round(3), "new", p.min(0).round(3), p.max(0).round(3))

# Weights: where the nearest skin of the first body looks to the same side, the ones of that spot.
table = [b.name for b in rig.data.bones]
names = [g.name for g in old.vertex_groups]
w_old = np.zeros((len(skin), len(table)))
for v in old.data.vertices:
    for g in v.groups:
        w_old[v.index, table.index(names[g.group])] = g.weight
old.data.calc_loop_triangles()
tris = [tuple(t.vertices) for t in old.data.loop_triangles]
tree = BVHTree.FromPolygons([Vector(v) for v in skin], tris)
body.data.vertices.foreach_set("co", p.ravel())
body.data.update()
normals = np.array([v.normal[:] for v in body.data.vertices])
w = np.zeros((len(p), len(table)))
corner = [Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))]
for i, at in enumerate(p):
    best, found = 9.0, None
    near = tree.find_nearest_range(Vector(at), 0.05)
    near = near or [tree.find_nearest(Vector(at))]
    for spot, normal, face, far in near:
        cost = far + 0.05 * (1 - normal.dot(Vector(normals[i])))
        if cost < best:
            best, found = cost, (spot, face)
    spot, face = found
    a, b, c = (Vector(skin[v]) for v in tris[face])
    share = np.clip(np.array(barycentric_transform(spot, a, b, c, *corner)), 0, 1)
    w[i] = (w_old[list(tris[face])] * share[:, None]).sum(0) / max(share.sum(), 1e-6)
at = {name: i for i, name in enumerate(table)}
strips = [i for name, i in at.items() if name.startswith("cloth")]
x, y, z = p.T


def give(share, **bones):
    one = np.zeros(len(table))
    for bone, value in bones.items():
        one[at[bone]] = value
    w[:] = w * (1 - share[:, None]) + one * share[:, None]


# The same weight runs along the skin: what jumps from a point to the next would tear.
e = np.empty(len(body.data.edges) * 2, int)
body.data.edges.foreach_get("vertices", e)
a, b = e.reshape(-1, 2).T
for turn in range(14):
    total, times = w.copy(), np.ones(len(p))
    np.add.at(total, a, w[b])
    np.add.at(total, b, w[a])
    np.add.at(times, a, 1)
    np.add.at(times, b, 1)
    w = total / times[:, None]
# The arm and the cape hang side by side: near the bones of the arm nothing is cloth, and away from them nothing is arm.
arms, cloths = [i for name, i in at.items() if name.startswith(("arm", "fore", "hand", "grip"))], strips


def far_from(one, other):
    start, line = np.array(heads[one]), np.array(heads[other]) - np.array(heads[one])
    t = np.clip((p - start) @ line / (line @ line), 0, 1.0 if other.startswith("fore") else 1.9)
    return np.linalg.norm(p - start - t[:, None] * line, axis=1)


reach = np.min([far_from(one + s, other + s) for s in ("_l", "_r") for one, other in (("arm", "fore"), ("fore", "hand"))], axis=0)
# the hand is wider than the arm
wide = np.where(np.abs(x) > 0.50, 0.17, 0.125)
# the cape is the sheet behind this line, where the arm never comes
is_cape = (y < np.where(np.abs(x) > 0.38, -0.075, -0.088)) & (z < 1.50)
is_arm = (reach < wide) & (np.abs(x) > 0.20) & ~is_cape
w[np.ix_(is_arm, cloths)] = 0
loose = ~is_arm & ((z < 1.34) | is_cape)
w[np.ix_(loose, arms)] = 0
lost = w.sum(1) < 0.05
w[lost] = 0
w[lost, np.where((y[lost] < 0) & (z[lost] < 1.15), at["cloth0_0"], at["spine"])] = 1
w /= w.sum(1, keepdims=True)
# Plates are stiff: the helm with the head, the breast with the trunk, the shoulders between the trunk and the arm.
give(smooth(1.60, 1.66, z) * (np.abs(x) < 0.2), head=1.0)
for side, s in ((1, "r"), (-1, "l")):
    sign = np.sign(heads["hand_" + s].x)
    give(smooth(0.19, 0.24, x * sign) * smooth(1.33, 1.38, z) * ~is_cape, **{"arm_" + s: 0.45, "spine": 0.55})
least = np.sort(w, axis=1)[:, -4][:, None]
w = np.where((w >= least) & (w > TINY), w, 0)
w /= w.sum(1, keepdims=True)

# Where the model joined the arm to the cape, the skin between them goes away.
of_arm, of_cloth = w[:, arms].sum(1), w[:, cloths + [at["hips"]]].sum(1)
cut = bmesh.new()
cut.from_mesh(body.data)
torn = [f for f in cut.faces if max(of_arm[v.index] for v in f.verts) > 0.5 and max(of_cloth[v.index] for v in f.verts) > 0.5]
print("INFO faces between the arm and the cape", len(torn))
bmesh.ops.delete(cut, geom=torn, context="FACES_ONLY")
cut.to_mesh(body.data)
cut.free()

# The right hand closes around the staff, as the one of the first body: three bends, one at each joint of the fingers.
p = np.array([v.co[:] for v in body.data.vertices])
wrist, grip = np.array(heads["hand_r"]), np.array(heads["grip_r"])
staff = -np.array((rig.matrix_world @ rig.data.bones["grip_r"].matrix_local).to_3x3().col[2])
hand = w[:, at["hand_r"]] > 0.5
q = p[hand]
tip = q[np.argsort(np.linalg.norm(q - wrist, axis=1))[-80:]].mean(0)
way = (tip - wrist) / np.linalg.norm(tip - wrist)
staff = staff - way * (staff @ way)
staff /= np.linalg.norm(staff)
# to the side of the palm, where the staff is
palm = np.cross(staff, way)
sense = np.sign((grip - wrist) @ palm)
long = np.linalg.norm(tip - wrist)
print("INFO hand", hand.sum(), "long", round(long, 3), "staff", staff.round(2), "palm", (palm * sense).round(2), "along the staff", ((q - wrist) @ staff).min().round(3), ((q - wrist) @ staff).max().round(3))
up = (p - wrist) @ staff
thumb = (up > THUMB[0]) & ((p - wrist) @ way < long * THUMB[1])
for share, degrees in CURL:
    hinge = wrist + way * long * share
    bend = smooth(-0.008, 0.012, (p - hinge) @ way) * (hand & ~thumb)
    turn = np.array(Matrix.Rotation(math.radians(degrees * sense), 3, Vector(np.cross(way, palm))))
    p = p * (1 - bend[:, None]) + ((p - hinge) @ turn.T + hinge) * bend[:, None]
body.data.vertices.foreach_set("co", p.ravel())
body.data.update()

body.name = body.data.name = "Body"
body.parent = rig
bpy.data.objects.remove(old, do_unlink=True)
body.name = body.data.name = "Body"
for i, name in enumerate(table):
    group = body.vertex_groups.new(name=name)
    for v in np.nonzero(w[:, i])[0]:
        group.add([int(v)], float(w[v, i]), "REPLACE")
body.modifiers.new("Armature", "ARMATURE").object = rig
# What still stretches like a thread when the arms rise goes away too.
e = np.empty(len(body.data.edges) * 2, int)
body.data.edges.foreach_get("vertices", e)
a, b = e.reshape(-1, 2).T
length = lambda q: np.linalg.norm(q[a] - q[b], axis=1)
calm, bad = length(p), np.zeros(len(a), bool)
for name, shares in (("skill_2", (0.4, 0.8)), ("skill_4", (0.2, 0.8)), ("attack_1", (0.2, 0.6)), ("run", (0.3, 0.8))):
    rig.animation_data.action = clips[name]
    if clips[name].slots:
        rig.animation_data.action_slot = clips[name].slots[0]
    for share in shares:
        scene.frame_set(int(clips[name].frame_range[1] * share))
        shown = body.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
        now = np.empty(len(shown.vertices) * 3, np.float32)
        shown.vertices.foreach_get("co", now)
        now = length(now.reshape(-1, 3))
        bad |= (now > calm * 4) & (now > 0.05) & (np.maximum(w[a][:, arms].sum(1), w[b][:, arms].sum(1)) > 0.05)
rig.animation_data.action = None
for bone in rig.pose.bones:
    bone.matrix_basis = Matrix()
scene.frame_set(0)
cut = bmesh.new()
cut.from_mesh(body.data)
cut.edges.ensure_lookup_table()
threads = {face for i in np.nonzero(bad)[0] for face in cut.edges[int(i)].link_faces}
print("INFO threads", len(threads))
bmesh.ops.delete(cut, geom=list(threads), context="FACES_ONLY")
cut.to_mesh(body.data)
cut.free()
body.data.materials[0].name = "crow_mage_v2"
for image in list(bpy.data.images):
    print("INFO image", image.name, tuple(image.size), image.users)
    image.name = "v2_" + image.name.split(".")[0]


def export(path):
    for ob in bpy.data.objects:
        ob.select_set(ob in (rig, body))
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_image_format="AUTO", export_animation_mode="NLA_TRACKS",
                              export_force_sampling=True, export_optimize_animation_size=False)
    print("INFO SAVED", path, round(os.path.getsize(path) / 1e6, 1), "MB")


if "DRY" not in os.environ:
    export(os.path.join(ROOT, "assets", "models", "crow_mage_v2.glb"))

if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
    rows = ["idle", "run", "attack_1", "skill_2", "skill_4", "dodge"]
    for row, name in enumerate(rows):
        rig.animation_data.action = clips[name]
        if clips[name].slots:
            rig.animation_data.action_slot = clips[name].slots[0]
        for column in range(6):
            scene.frame_set(int(clips[name].frame_range[1] * column / 5.999))
            graph = bpy.context.evaluated_depsgraph_get()
            shot = bpy.data.objects.new("shot", bpy.data.meshes.new_from_object(body.evaluated_get(graph), depsgraph=graph))
            shot.matrix_world = Matrix.Translation((column * 2.2, 0, -row * 2.3)) @ Matrix.Rotation(math.pi + (0.5 if column % 2 else -2.4), 4, "Z")
            scene.collection.objects.link(shot)
    was = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "gear", "crow_staff.glb"))
    staff = next(o for o in set(bpy.data.objects) - was if o.type == "MESH")
    staff.hide_render = True
    rig.animation_data.action = clips["idle"]
    scene.frame_set(0)
    held = rig.matrix_world @ rig.pose.bones["grip_r"].matrix @ Matrix.Rotation(-math.pi / 2, 4, "X")
    shape = bpy.data.meshes.new_from_object(body.evaluated_get(bpy.context.evaluated_depsgraph_get()), depsgraph=bpy.context.evaluated_depsgraph_get())
    for column in range(4):
        move = Matrix.Translation((column * 2.2 * 1.45 + 0.5, 0, 3.0)) @ Matrix.Scale(5, 4) @ Matrix.Rotation(math.pi / 2 * column, 4, "Z") @ Matrix.Translation(-held.translation)
        for data, base in ((shape, Matrix()), (staff.data, held)):
            shot = bpy.data.objects.new("shot", data)
            shot.matrix_world = move @ base
            if os.environ.get("HAND"):
                scene.collection.objects.link(shot)
    body.hide_render = True
    camera = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    camera.data.type, camera.data.ortho_scale = "ORTHO", 14.0
    camera.location, camera.rotation_euler = (5.5, -40, -4.8), (math.pi / 2, 0, 0)
    scene.collection.objects.link(camera)
    scene.camera = camera
    for spin, power in (((55, 0, -35), 4.5), ((60, 0, 50), 2.5)):
        sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
        sun.data.energy, sun.rotation_euler = power, [math.radians(v) for v in spin]
        scene.collection.objects.link(sun)
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    sky = next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND")
    sky.inputs[0].default_value, sky.inputs[1].default_value = (0.4, 0.42, 0.44, 1), 1.2
    scene.render.resolution_x, scene.render.resolution_y = 1500, 1500
    scene.view_settings.view_transform = "Standard"
    scene.render.filepath = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
    if os.environ.get("HAND"):
        # four sides of the hand with the staff
        camera.data.ortho_scale, camera.location = 16.0, (5.3, -40, 3.0)
        camera.data.clip_start = 36.0
        scene.render.resolution_y = 500
    bpy.ops.render.render(write_still=True)
