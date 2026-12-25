"""Turns the raw pieces (Poly Haven, Tripo) into light game models in assets/models/map.
Each file keeps its variations as separate objects, so that they share one set of textures.
Origin at the middle of the base, +Y of Blender (north, -Z in Godot) is the back and the front looks to -Y (+Z in Godot).
Usage: blender --background --factory-startup --python art/map/pieces.py [-- name ...]
"""
import math
import os
import sys
import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "assets", "models", "map")
HAVEN = os.path.join(ROOT, "art", "polyhaven", "models")
TRIPO = os.path.join(ROOT, "art", "tripo")

# source: (triangles of each object, {object name part: new name} or None for all, join everything)
PIECES = {
    "rock_moss_set_01": (2600, None, False), "rock_moss_set_02": (1500, None, False),
    "namaqualand_cliff_01": (7000, None, True), 
    "rock_face_01": (6000, None, True), "rock_face_02": (5000, None, True),
    "dead_tree_trunk_02": (4000, None, True), "dead_tree_trunk": (2500, None, True),
    "tree_stump_01": (2500, None, True), "tree_stump_02": (2500, None, True),
    "dry_branches_medium_01": (900, None, False), "fern_02": (0, None, False),
    "shrub_02": (4000, None, False), "stone_fire_pit": (0, None, True), "wine_barrel_01": (3000, None, True),
    "wooden_crate_01": (2500, None, True), "wooden_crate_02": (2500, None, True), "treasure_chest": (7000, None, True),
    "wooden_lantern_01": (3000, None, True), "rusted_spade_01": (1500, None, True), "wooden_bucket_01": (1500, None, True),
    "kite_shield": (2500, None, True), "gothic_statue": (8000, None, True), "wooden_stool_01": (1500, None, True),
}


def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def meshes():
    return [o for o in bpy.data.objects if o.type == "MESH"]


def pick(objects):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]


def join(objects):
    pick(objects)
    if len(objects) > 1:
        bpy.ops.object.join()
    return bpy.context.view_layer.objects.active


def apply(o):
    o.data = o.data.copy()
    o.data.transform(o.matrix_world)
    o.parent = None
    o.matrix_world = Matrix.Identity(4)


def count(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def lighten(o, target):
    if target and count(o) > target:
        m = o.modifiers.new("d", "DECIMATE")
        m.ratio = target / count(o)
        pick([o])
        bpy.ops.object.modifier_apply(modifier=m.name)


def ground(o, turn=0.0, size=None, axis=2, sink=0.0):
    """Turns, scales to a size on one axis and puts the middle of the base on the origin."""
    o.data.transform(Matrix.Rotation(turn, 4, "Z"))
    points = np.empty(len(o.data.vertices) * 3, np.float32)
    o.data.vertices.foreach_get("co", points)
    points = points.reshape(-1, 3)
    low, high = points.min(0), points.max(0)
    if size:
        o.data.transform(Matrix.Scale(size / (high - low)[axis], 4))
        k = size / (high - low)[axis]
        low, high = low * k, high * k
    o.data.transform(Matrix.Translation((-(low[0] + high[0]) / 2, -(low[1] + high[1]) / 2, -low[2] - sink)))


def shrink_textures(size):
    for image in bpy.data.images:
        if image.size[0] > size:
            image.scale(size, size)


def export(name, objects, texture=1024):
    shrink_textures(texture)
    for o in list(bpy.data.objects):
        if o not in objects:
            bpy.data.objects.remove(o)
    pick(objects)
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), use_selection=True, export_yup=True,
                              export_animations=False, export_image_format="JPEG", export_jpeg_quality=88, export_tangents=False)
    for o in objects:
        d = o.dimensions
        print("PIECE %s/%s %d tri  %.2f x %.2f x %.2f" % (name, o.name, count(o), d.x, d.y, d.z))


def haven(name):
    target, keep, together = PIECES[name]
    clean()
    bpy.ops.import_scene.gltf(filepath=os.path.join(HAVEN, name, name + ".gltf"))
    objects = meshes()
    for o in objects:
        apply(o)
    if together:
        o = join(objects)
        o.name = name
        objects = [o]
    letters = "abcdefghijkl"
    if name == "grass_medium_02":
        objects = objects[2:5]
    for i, o in enumerate(sorted(objects, key=lambda q: q.name)):
        if not together:
            o.name = letters[i]
        lighten(o, target)
        ground(o)
    export(name, objects, 1024)


def tripo(name, build):
    clean()
    bpy.ops.import_scene.gltf(filepath=os.path.join(TRIPO, name + "_v1.glb"))
    o = join(meshes())
    apply(o)
    # they look to +X: the front goes to -Y
    o.data.transform(Matrix.Rotation(-math.pi / 2, 4, "Z"))
    export(name, build(o), 2048)


def split(o, cuts):
    """Loose parts sorted by their middle on X, in groups divided by the cuts."""
    pick([o])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.00001)
    for cut in cuts:
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.bisect(plane_co=(cut, 0, 0), plane_no=(1, 0, 0))
    bpy.ops.object.mode_set(mode="OBJECT")
    edges = [-1e9] + list(cuts) + [1e9]
    result = []
    for i in range(len(edges) - 1):
        part = o.copy()
        part.data = o.data.copy()
        bpy.context.collection.objects.link(part)
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(part.data)
        out = [f for f in bm.faces if not edges[i] <= f.calc_center_median().x < edges[i + 1]]
        bmesh.ops.delete(bm, geom=out, context="FACES")
        bm.to_mesh(part.data)
        bm.free()
        result.append(part)
    bpy.data.objects.remove(o)
    return result


def valleys(o, parts):
    """The thinnest places along X: where one thing ends and the next begins."""
    points = np.empty(len(o.data.vertices) * 3, np.float32)
    o.data.vertices.foreach_get("co", points)
    points = points.reshape(-1, 3)
    low, high = points[:, 0].min(), points[:, 0].max()
    bins = np.linspace(low, high, 160)
    where = np.digitize(points[:, 0], bins)
    tall = np.array([points[where == k, 2].max() - points[:, 2].min() if (where == k).any() else 0.0 for k in range(1, 160)])
    print("PROFILE", " ".join("%d" % round(t * 100) for t in tall[::2]))
    print("RANGE", low, high)
    return bins, tall


def whole(target, axis, size, sink=0.0):
    def build(o):
        lighten(o, target)
        ground(o, 0.0, size, axis, sink)
        o.name = "a"
        return [o]
    return build


def graves(o):
    names = ["cross", "skull", "slab", "obelisk", "round", "chained"]
    valleys(o, 6)
    return parts(o, GRAVE_CUTS, names, [3.0, 1.75, 1.35, 3.6, 1.65, 2.2], 3500)


def colossus(o):
    valleys(o, 3)
    return parts(o, COLOSSUS_CUTS, ["head", "hand", "boots"], [4.6, 3.4, 4.4], 14000)


def parts(o, cuts, names, sizes, target):
    result = split(o, cuts)
    for part, name, size in zip(result, names, sizes):
        part.name = name
        lighten(part, target)
        ground(part, 0.0, size, 2)
    return result


def gate():
    """The gate of the arena with its door apart, so that it can open. The front turns to -Y."""
    import bmesh
    clean()
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "gate.glb"))
    frame = join(meshes())
    apply(frame)

    def is_door(c):
        half = 1.03 if c.z < 3.1 else 1.03 - (c.z - 3.1) * 0.62
        return -1.14 < c.y < -0.89 and abs(c.x) < half and c.z < 4.45

    door = frame.copy()
    door.data = frame.data.copy()
    bpy.context.collection.objects.link(door)
    for o, keep in ((frame, False), (door, True)):
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.delete(bm, geom=[q for q in bm.faces if is_door(q.calc_center_median()) != keep], context="FACES")
        bm.to_mesh(o.data)
        bm.free()
        o.data.transform(Matrix.Rotation(math.pi, 4, "Z"))
    frame.name, door.name = "frame", "door"
    export("gate", [frame, door], 2048)


GRAVE_CUTS = [-0.25, -0.108, -0.04, 0.128, 0.298]
COLOSSUS_CUTS = [-0.13, 0.215]
TRIPO_PIECES = {
    "arch": whole(16000, 2, 6.4, 0.1), "mausoleum": whole(20000, 2, 9.0, 0.05), "throne": whole(24000, 0, 7.6, 0.02),
    "graves": graves, "colossus": colossus,
}

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(PIECES) + list(TRIPO_PIECES) + ["gate"]
    for name in wanted:
        if name == "gate":
            gate()
        elif name in PIECES:
            haven(name)
        else:
            tripo(name, TRIPO_PIECES[name])
