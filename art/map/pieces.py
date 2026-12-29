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


def export(name, objects, texture=1024, **more):
    shrink_textures(texture)
    for o in list(bpy.data.objects):
        if o not in objects:
            bpy.data.objects.remove(o)
    pick(objects)
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), use_selection=True, export_yup=True,
                              export_animations=False, export_image_format="JPEG", export_jpeg_quality=88, export_tangents=False, **more)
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


# pieces cut out of the file of another one
SOURCES = {"court_pier": "court_wall", "court_castle": "castle"}


def tripo(name, build):
    clean()
    bpy.ops.import_scene.gltf(filepath=os.path.join(TRIPO, SOURCES.get(name, name) + "_v1.glb"))
    o = join(meshes())
    apply(o)
    # they look to +X: the front goes to -Y
    o.data.transform(Matrix.Rotation(-math.pi / 2, 4, "Z"))
    export(name, build(o), 4096 if name in ("court_crown", "court_wall") else 2048)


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


def opening(grow=0.0, steps=60):
    """Points of the pointed arch of the gate, from the left foot to the right one."""
    half, spring, radius = 1.0 + grow, 2.6, 1.78 + grow
    middle = half - radius
    last = math.acos(-middle / radius)
    right = [(half, 0.0)] + [(middle + math.cos(last * k / steps) * radius, spring + math.sin(last * k / steps) * radius) for k in range(steps + 1)]
    return [(-x, z) for x, z in right[:-1]] + [(0.0, right[-1][1])] + right[:-1][::-1]


def lining():
    """Dressed stones around the opening. They cover the edge left by the cut of the door."""
    import bmesh
    import random
    dice = random.Random(5)
    path = opening()
    run = [0.0]
    for a, b in zip(path, path[1:]):
        run.append(run[-1] + math.dist(a, b))

    def at(s):
        s = min(max(s, 0.0), run[-1])
        k = next(i for i in range(len(run) - 1) if run[i + 1] >= s)
        t = (s - run[k]) / max(run[k + 1] - run[k], 1e-6)
        a, b = path[k], path[k + 1]
        size = math.dist(a, b)
        way = ((b[0] - a[0]) / size, (b[1] - a[1]) / size)
        # out of the opening
        return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t), (-way[1], way[0])

    bm = bmesh.new()

    def stone(first, last, inner, outer, front, back, bevel):
        corners = []
        for s in (first, last):
            (x, z), (ox, oz) = at(s)
            corners += [bm.verts.new((x + ox * r, y, z + oz * r)) for r in (inner, outer) for y in (front, back)]
        a, b, c, d, e, f, g, h = corners
        faces = [bm.faces.new(q) for q in ((a, b, d, c), (e, g, h, f), (a, e, f, b), (c, d, h, g), (a, c, g, e), (b, f, h, d))]
        if bevel:
            edges = list({e for q in faces for e in q.edges})
            bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=2, profile=0.6, affect="EDGES")

    half = run[-1] / 2
    count = 9
    for side in (0, 1):
        for k in range(count):
            a, b = half * k / count, half * (k + 1) / count
            if side:
                a, b = run[-1] - b, run[-1] - a
            stone(a + 0.006, b - 0.006, dice.uniform(-0.012, 0.012), 0.34 + dice.uniform(-0.02, 0.02), 0.10 + dice.uniform(-0.03, 0.0), 1.27 + dice.uniform(0.0, 0.03), 0.025)
    # closes the joints
    for k in range(40):
        stone(run[-1] * k / 40, run[-1] * (k + 1) / 40, 0.02, 0.30, 0.13, 1.24, 0.0)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    data = bpy.data.meshes.new("lining")
    bm.to_mesh(data)
    bm.free()
    data.uv_layers.new(name="UVMap")
    data.materials.append(bpy.data.materials.new("stone"))
    ring = bpy.data.objects.new("lining", data)
    bpy.context.collection.objects.link(ring)
    return ring


def sweep_opening(o):
    """Takes away what the cut of the door left in the way: crumbs and pieces of plank."""
    import bmesh
    path = opening(0.02)
    top = max(z for _, z in path)

    def is_inside(x, z):
        if not 0.05 < z < top:
            return False
        return abs(x) < max((abs(a[0]) + (abs(b[0]) - abs(a[0])) * (z - a[1]) / max(b[1] - a[1], 1e-6) for a, b in zip(path, path[1:]) if a[1] <= z <= b[1]), default=0.0)

    bm = bmesh.new()
    bm.from_mesh(o.data)
    dead = [q for q in bm.faces if any(is_inside(v.co.x, v.co.z) for v in q.verts) and 0.05 < q.calc_center_median().y < 1.4 and q.calc_center_median().z > 0.12]
    print("SWEPT", len(dead))
    bmesh.ops.delete(bm, geom=dead, context="FACES")
    # crumbs, seen through the welded copy
    weld = {}
    for v in bm.verts:
        weld.setdefault(tuple(round(c, 3) for c in v.co), []).append(v)
    twins = {v: g for g in weld.values() for v in g}
    left = set(bm.faces)
    while left:
        group, line = [], [left.pop()]
        while line:
            q = line.pop()
            group.append(q)
            for v in q.verts:
                for w in twins[v]:
                    for other in w.link_faces:
                        if other in left:
                            left.discard(other)
                            line.append(other)
        if len(group) < 60:
            bmesh.ops.delete(bm, geom=group, context="FACES")
    bm.to_mesh(o.data)
    bm.free()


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
    sweep_opening(frame)
    ring = lining()
    frame = join([frame, ring])
    frame.name, door.name = "frame", "door"
    export("gate", [frame, door], 2048)


def crown(o):
    """The fallen crown of the lobby, 10 m wide."""
    lighten(o, 90000)
    ground(o, 0.0, 10.0, 0)
    o.name = "a"
    return [o]


def around(o):
    """Angle (degrees), distance and height of every vertex around the middle of a ring."""
    points = np.empty(len(o.data.vertices) * 3, np.float64)
    o.data.vertices.foreach_get("co", points)
    points = points.reshape(-1, 3)
    points[:, 2] -= points[:, 2].min()
    band = points[(points[:, 2] < 0.25) & (points[:, 2] > 0.02)]
    middle = np.array([np.percentile(band[:, 0], [1, 99]).mean(), np.percentile(band[:, 1], [1, 99]).mean(), 0.0])
    return points - middle


def tear(o, goes, dark, plug=0.0):
    """Takes away the faces chosen by goes(center). plug: how far the torn metal that closes the wound comes out (+Z or -Z)."""
    import bmesh
    from mathutils import noise
    from mathutils.geometry import convex_hull_2d
    bm = bmesh.new()
    bm.from_mesh(o.data)
    before = {e for e in bm.edges if e.is_boundary}
    bmesh.ops.delete(bm, geom=[q for q in bm.faces if goes(q.calc_center_median())], context="FACES")
    wound = [e for e in bm.edges if e.is_boundary and e not in before]
    uv = bm.loops.layers.uv.active
    made = []
    if plug:
        points = list({v for e in wound for v in e.verts})
        points = [v.co.copy() for v in points if math.degrees(math.atan2(v.co.y, v.co.x)) % 360 > 200 and v.co.z > 0.3]
        flat = [(q.x, q.y) for q in points]
        hull = [flat[i] for i in convex_hull_2d(flat)]
        middle = Vector((sum(q[0] for q in hull) / len(hull), sum(q[1] for q in hull) / len(hull)))
        high = sum(q.z for q in points) / len(points)
        # the outline, walked in even steps
        ring = []
        for i in range(len(hull)):
            here, there = Vector(hull[i]), Vector(hull[(i + 1) % len(hull)])
            count = max(1, round((there - here).length / 0.006))
            ring += [here.lerp(there, k / count) for k in range(count)]
        rows = []
        for share in (1.0, 1.0, 0.92, 0.78, 0.6, 0.4, 0.2):
            row = []
            for q in ring:
                at = middle + (q - middle) * share * 0.93
                rough = noise.noise(Vector((at.x, at.y, 1.0)) * 60.0) + 0.5 * noise.noise(Vector((at.x, at.y, 5.0)) * 150.0)
                lift = -0.35 if not rows else 0.2 + 0.7 * (1.0 - share) + 1.7 * rough
                row.append(bm.verts.new((at.x, at.y, high + plug * lift)))
            rows.append(row)
        for low, up in zip(rows, rows[1:]):
            for i in range(len(ring)):
                k = (i + 1) % len(ring)
                made.append(bm.faces.new((low[i], low[k], up[k], up[i])))
        made.append(bm.faces.new(rows[-1]))
        bmesh.ops.recalc_face_normals(bm, faces=made)
        made = bmesh.ops.triangulate(bm, faces=made)["faces"]
    else:
        made = bmesh.ops.triangulate(bm, faces=bmesh.ops.holes_fill(bm, edges=wound, sides=0)["faces"])["faces"]
    for q in made:
        q.smooth = False
        for loop in q.loops:
            loop[uv].uv = (dark[0] + loop.vert.co.x * 0.05, dark[1] + loop.vert.co.y * 0.05)
    bm.to_mesh(o.data)
    bm.free()


def court_crown(o):
    """The great crown of the court. Five spires still stand; one is snapped and lies apart (b), and the ends of the ring opened a little."""
    from mathutils import noise
    pick([o])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.00002)
    bpy.ops.object.mode_set(mode="OBJECT")
    p = around(o)
    o.data.vertices.foreach_set("co", p.ravel())
    o.data.update()
    # the UV of the blackest place among some of the spires, for what is torn
    layer = o.data.uv_layers.active.data
    image = next(i for i in bpy.data.images if i.name.startswith("Color"))
    pixels = np.empty(image.size[0] * image.size[1] * 4, np.float32)
    image.pixels.foreach_get(pixels)
    pixels = pixels.reshape(image.size[1], image.size[0], 4)[:, :, :3].sum(2)

    def light(uv):
        x, y = int(uv[0] * image.size[0]), int(uv[1] * image.size[1])
        return pixels[max(y - 40, 0):y + 40, max(x - 40, 0):x + 40].max()

    places = [tuple(layer[q.loop_start].uv) for q in list(o.data.polygons)[::400] if 0.4 < q.center.z < 0.6]
    dark = min(places, key=light)

    def at(c):
        return math.degrees(math.atan2(c.y, c.x)) % 360, math.hypot(c.x, c.y)

    def rough(c):
        return 0.010 * noise.noise(c * 38.0)

    def snapped(c, spire, high):
        return abs((at(c)[0] - spire + 180) % 360 - 180) < 14 and c.z > high + rough(c) and at(c)[1] > 0.30

    fallen = o.copy()
    fallen.data = o.data.copy()
    bpy.context.collection.objects.link(fallen)
    tear(fallen, lambda c: not snapped(c, 230, 0.40), dark, -0.022)
    # and without the point that grew out of the side of the band
    tear(o, lambda c: at(c)[1] > 0.405 and c.z < 0.27, dark)
    tear(o, lambda c: snapped(c, 230, 0.40), dark, 0.022)
    n = len(o.data.vertices)
    p = np.empty(n * 3, np.float64)
    o.data.vertices.foreach_get("co", p)
    p = p.reshape(-1, 3)
    angle = np.degrees(np.arctan2(p[:, 1], p[:, 0])) % 360

    def bend(spire, foot, top, out, side):
        """Bends a spire at one place, between foot and top: out and side are the degrees of what is over it."""
        near = np.abs((angle - spire + 180) % 360 - 180) < 17
        share = np.clip((p[:, 2] - foot) / (top - foot), 0.0, 1.0) * near
        way = np.array([math.cos(math.radians(spire)), math.sin(math.radians(spire)), 0.0])
        cross = np.array([-way[1], way[0], 0.0])
        high = np.maximum(p[:, 2] - foot, 0.0)
        for direction, degrees in ((way, out), (cross, side)):
            turn = math.radians(degrees) * (share * share * (3.0 - 2.0 * share))
            p[:] += np.outer(high * np.sin(turn), direction) - np.outer(high * (1.0 - np.cos(turn)), (0, 0, 1))

    # The spires came out thin: each one grows around its own line.
    for spire in (49, 88, 131, 180, 230, 341):
        near = np.abs((angle - spire + 180) % 360 - 180) < 15
        near &= (p[:, 2] > 0.28) & (np.hypot(p[:, 0], p[:, 1]) > 0.29)
        body = near & (p[:, 2] > 0.36)
        fit = [np.polyfit(p[body, 2], p[body, k], 1) for k in (0, 1)]
        grow = 1.0 + 0.28 * np.clip((p[near, 2] - 0.28) / 0.14, 0.0, 1.0)
        for k in (0, 1):
            line = np.polyval(fit[k], p[near, 2])
            p[near, k] = line + (p[near, k] - line) * grow

    bend(341, 0.52, 0.62, 13, -9)
    bend(49, 0.56, 0.66, -5, 17)
    bend(88, 0.30, 0.50, 4, -4)
    bend(180, 0.30, 0.45, 6, 3)

    # The fall opened the ring at the front: one end went out and down, the other was pushed in and up.
    away = (angle - 270 + 180) % 360 - 180
    for sign, out, up, reach in ((1.0, 0.075, -0.040, 70.0), (-1.0, -0.035, 0.045, 55.0)):
        share = np.where(away * sign >= 0, np.clip(1.0 - np.abs(away) / reach, 0.0, 1.0), 0.0) ** 1.7
        r = np.hypot(p[:, 0], p[:, 1])
        p[:, 0] += p[:, 0] / r * out * share
        p[:, 1] += p[:, 1] / r * out * share
        p[:, 2] += up * share
    # dents
    r = np.hypot(p[:, 0], p[:, 1])
    for where, high, deep in ((205, 0.14, 0.035), (20, 0.20, 0.04), (110, 0.10, 0.03)):
        push = deep * np.exp(-(((angle - where + 180) % 360 - 180) / 11.0) ** 2 - ((p[:, 2] - high) / 0.11) ** 2)
        p[:, 0] -= p[:, 0] / r * push
        p[:, 1] -= p[:, 1] / r * push
    size = 16.6
    o.data.vertices.foreach_set("co", (p * size).ravel())
    o.data.update()
    # The snapped spire lies along X, on its side.
    q = np.empty(len(fallen.data.vertices) * 3, np.float64)
    fallen.data.vertices.foreach_get("co", q)
    q = q.reshape(-1, 3)
    q -= q.mean(0)
    axes = np.linalg.svd(q[::7], full_matrices=False)[2]
    if np.linalg.det(axes) < 0:
        axes[2] *= -1
    q = q @ axes.T
    fallen.data.vertices.foreach_set("co", (q * size).ravel())
    fallen.data.update()
    ground(fallen)
    lighten(o, 120000)
    lighten(fallen, 16000)
    o.name, fallen.name = "a", "b"
    return [o, fallen]



def weld(o, reach=0.0002):
    pick([o])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=reach)
    bpy.ops.object.mode_set(mode="OBJECT")


def crumble(o, line, stone, cell=(0.62, 0.42), rise=0.36, crumb=1200):
    """Takes down what is over line(x) in metres, stone by stone, and leaves solid broken stones in its place. stone: UV of a piece of plain rock."""
    import bmesh
    from mathutils import noise
    from mathutils.bvhtree import BVHTree

    def height(x, y):
        bend = noise.noise(Vector((x * 1.7, y * 1.7, 2.0))) * 0.16
        i, j = math.floor((x + bend) / cell[0]), math.floor((y + bend) / cell[1])
        fell = noise.cell_vector(Vector((i + 0.5, j + 0.5, 0.5)))
        base = line((i + 0.5) * cell[0]) + 1.5 * noise.noise(Vector((x * 0.4, 3.0, 0.0)))
        return round((base + (fell.x - 0.5) * 0.85) / rise) * rise + 0.12 * noise.noise(Vector((x * 2.3, y * 2.3, 7.0))) + 0.09 * noise.noise(Vector((x * 6.0, y * 6.0, 3.0))) + 0.10 * (fell.y - 0.5) + (x * 0.05 * (fell.z - 0.5))

    bm = bmesh.new()
    bm.from_mesh(o.data)
    tree = BVHTree.FromBMesh(bm)
    uv = bm.loops.layers.uv.active
    bmesh.ops.delete(bm, geom=[q for q in bm.faces if q.calc_center_median().z > height(q.calc_center_median().x, q.calc_center_median().y)], context="FACES")
    # The broken faces: the part of the cut that is inside the stone.
    step = 0.07
    box = [v.co for v in o.data.vertices]
    low = [min(c[i] for c in box) - 0.1 for i in range(2)]
    count = [int((max(c[i] for c in box) + 0.1 - low[i]) / step) for i in range(2)]
    grid = {}
    inside = {}
    for j in range(count[1] + 1):
        for i in range(count[0] + 1):
            at = Vector((low[0] + i * step, low[1] + j * step, 0.0))
            at.z = height(at.x, at.y)
            grid[i, j] = at
            # stone on both sides of it (the model is hollow, so that its own normals say little)
            inside[i, j] = all(tree.ray_cast(at, way)[0] is not None for way in (Vector((0, 1, 0)), Vector((0, -1, 0))))
    made = {}
    for j in range(count[1]):
        for i in range(count[0]):
            corners = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            if sum(inside[k] for k in corners) < 2:
                continue
            for k in corners:
                if k not in made:
                    made[k] = bm.verts.new(grid[k])
            q = bm.faces.new([made[k] for k in corners])
            q.smooth = False
            for loop in q.loops:
                c = loop.vert.co
                loop[uv].uv = (stone[0] + abs((c.x + c.z * 0.6) * 0.016 % 0.05 - 0.025), stone[1] + abs((c.y + c.z * 0.4) * 0.016 % 0.05 - 0.025))
    # crumbs that hang in the air
    left = set(bm.faces)
    while left:
        seed = left.pop()
        group, line_up = [seed], [seed]
        while line_up:
            for e in line_up.pop().edges:
                for other in e.link_faces:
                    if other in left:
                        left.discard(other)
                        group.append(other)
                        line_up.append(other)
        if len(group) < crumb:
            bmesh.ops.delete(bm, geom=group, context="FACES")
    bm.to_mesh(o.data)
    bm.free()


def copies(o, names):
    result = {}
    for name in names:
        part = o.copy()
        part.data = o.data.copy()
        bpy.context.collection.objects.link(part)
        part.name = name
        result[name] = part
    return result


def rock_of(o):
    """Middle of a patch of the image with plain grey rock, for the broken faces."""
    layer = o.data.uv_layers.active.data
    image = next(i for i in bpy.data.images if i.name.startswith("Color"))
    size = image.size[0]
    pixels = np.empty(size * size * 4, np.float32)
    image.pixels.foreach_get(pixels)
    pixels = pixels.reshape(size, size, 4)[::4, ::4, :3]
    size //= 4
    best, found = 1e9, (0.5, 0.5)
    for q in list(o.data.polygons)[::max(1, len(o.data.polygons) // 1500)]:
        u, v = layer[q.loop_start].uv
        x, y, r = int(u * size), int(v * size), int(0.028 * size)
        if min(x, y) < r or max(x, y) > size - r:
            continue
        patch = pixels[y - r:y + r, x - r:x + r]
        mean = patch.mean((0, 1))
        # grey, neither black nor white, and with no empty places of the image
        worth = abs(mean[1] - mean[2]) * 6.0 + abs(mean.mean() - 0.22) * 3.0 + (patch.sum(2) < 0.05).mean() * 8.0
        if worth < best:
            best, found = worth, (u, v)
    return found


def court_wall(o):
    """A bay of the walls of the court, 10 m high. a: as it came. b: the top went down on one side. c: only the foot and one side stand. d: a low stump."""
    weld(o)
    lighten(o, 160000)
    ground(o, 0.0, 10.0, 2)
    stone = rock_of(o)
    parts = copies(o, "bcd")
    crumble(parts["b"], lambda x: 9.4 - 4.6 * max(0.0, min(1.0, (x + 0.5) / 4.6)), stone)
    crumble(parts["c"], lambda x: 7.6 if x < -2.6 else 7.6 - 5.2 * min(1.0, (x + 2.6) / 1.6), stone)
    crumble(parts["d"], lambda x: 1.7, stone)
    o.name = "a"
    for part, target in ((o, 34000), (parts["b"], 30000), (parts["c"], 22000), (parts["d"], 14000)):
        lighten(part, target)
    return [o] + list(parts.values())



def keep_only(o, wanted, largest=True):
    """Leaves the faces chosen by wanted(center), and of them only the largest piece."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[q for q in bm.faces if not wanted(q.calc_center_median())], context="FACES")
    left, groups = set(bm.faces), []
    while left:
        seed = left.pop()
        group, line_up = [seed], [seed]
        while line_up:
            for e in line_up.pop().edges:
                for other in e.link_faces:
                    if other in left:
                        left.discard(other)
                        group.append(other)
                        line_up.append(other)
        groups.append(group)
    groups.sort(key=len, reverse=True)
    if largest:
        for group in groups[1:]:
            if len(group) < len(groups[0]) * 0.05:
                bmesh.ops.delete(bm, geom=group, context="FACES")
    bm.to_mesh(o.data)
    bm.free()


def court_pier(o):
    """The pier of the wall standing free: its outer half and the mirror of it. a: whole, 6 m to the top of the head. b: snapped."""
    import bmesh
    weld(o)
    ground(o, 0.0, 10.0, 2)
    stone = rock_of(o)
    middle = -3.66
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), plane_co=(middle, 0, 0), plane_no=(1, 0, 0), clear_outer=True)
    bm.to_mesh(o.data)
    bm.free()
    keep_only(o, lambda c: True)
    m = o.modifiers.new("m", "MIRROR")
    hub = bpy.data.objects.new("hub", None)
    hub.location = (middle, 0, 0)
    bpy.context.collection.objects.link(hub)
    m.mirror_object, m.merge_threshold = hub, 0.01
    pick([o])
    bpy.ops.object.modifier_apply(modifier=m.name)
    ground(o, 0.0, 6.0, 2)
    # deeper than wide as a wall pier; here it is seen from every side
    o.data.transform(Matrix.Diagonal((1.25, 0.95, 1.0, 1.0)))
    part = copies(o, "b")["b"]
    crumble(part, lambda x: 3.3, stone, (0.34, 0.34), 0.24, 120)
    o.name = "a"
    lighten(o, 16000)
    lighten(part, 11000)
    return [o, part]


def court_castle(o):
    """The castle over the court, 64 m high. a: all of it. b and c: the heads of two of its towers, 14 m high, for towers of their own."""
    weld(o, 0.00001)
    ground(o, 0.0, 1.0, 2)
    parts = copies(o, "bc")
    keep_only(parts["b"], lambda c: 0.24 < c.x < 0.40 and c.z > 0.50)
    keep_only(parts["c"], lambda c: -0.26 < c.x < -0.095 and c.z > 0.545)
    ground(o, 0.0, 64.0, 2)
    for part in parts.values():
        ground(part, 0.0, 14.0, 2)
    o.name = "a"
    return [o] + list(parts.values())


GRAVE_CUTS = [-0.25, -0.108, -0.04, 0.128, 0.298]
COLOSSUS_CUTS = [-0.13, 0.215]
TRIPO_PIECES = {
    "arch": whole(16000, 2, 6.4, 0.1), "mausoleum": whole(20000, 2, 9.0, 0.05), "throne": whole(24000, 0, 7.6, 0.02),
    "graves": graves, "colossus": colossus, "lobby_crown": crown, "court_crown": court_crown, "court_wall": court_wall, "court_pier": court_pier, "court_castle": court_castle,
    "lobby_merchant": whole(45000, 0, 5.0), "lobby_forge": whole(45000, 0, 6.0), "lobby_board": whole(30000, 0, 4.0), "lobby_portal": whole(50000, 0, 9.0),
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
