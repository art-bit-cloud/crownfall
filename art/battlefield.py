"""Pieces of the field where the hero wakes: the furnace and the anvil of Dornak, the crows, the cloth of the banners and the dead.
Usage: blender -b --factory-startup --python art/battlefield.py
Writes assets/models/map/field.glb. The materials are only names: tools/build_battlefield.gd puts the real ones."""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import limbs
from limbs import turn

MODELS = os.path.join(os.path.dirname(HERE), "assets", "models")
V = Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
made = []


def material(name):
    return bpy.data.materials.get(name) or bpy.data.materials.new(name)


def keep(name, bm, looks, smooth=40):
    mesh = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(ob)
    mesh.materials.clear()
    mesh.materials.append(material(looks))
    if smooth:
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
        mesh.set_sharp_from_angle(angle=math.radians(smooth))
    made.append(ob)
    return ob


def box_uv(bm, size=1.0):
    layer = bm.loops.layers.uv.verify()
    for face in bm.faces:
        n = face.normal
        axis = max(range(3), key=lambda i: abs(n[i]))
        for loop in face.loops:
            p = loop.vert.co
            loop[layer].uv = ((p.y, p.z), (p.x, p.z), (p.x, p.y))[axis]
            loop[layer].uv *= size


def bring(path, keep_objects=False):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


# --- furnace: the oven of the old forge, without the stall around it ----------
new = bring(os.path.join(MODELS, "map", "lobby_forge.glb"))
forge = next(o for o in new if o.type == "MESH")
bm = bmesh.new()
bm.from_mesh(forge.data)
layer = bm.verts.layers.int.new("own")
weld = {}
for v in bm.verts:
    weld.setdefault(tuple(round(c, 4) for c in v.co), []).append(v)
seen, drop = set(), []
for start in bm.verts:
    if start in seen:
        continue
    stack, group = [start], []
    seen.add(start)
    while stack:
        a = stack.pop()
        group.append(a)
        for b in [e.other_vert(a) for e in a.link_edges] + weld[tuple(round(c, 4) for c in a.co)]:
            if b not in seen:
                seen.add(b)
                stack.append(b)
    middle = sum((v.co for v in group), V()) / len(group)
    if middle.y < -0.42 or middle.x > 1.5 or middle.x < -1.35:
        drop += group
bmesh.ops.delete(bm, geom=drop, context="VERTS")
bm.verts.layers.int.remove(bm.verts.layers.int["own"])
for v in bm.verts:
    v.co -= V((0.09, 0.75, 0.0))
keep("Furnace", bm, "forge", 0)
for o in new:
    bpy.data.objects.remove(o)


# --- anvil: the body is cut from sections along its height, the horn from sections along its length ---
def loft(bm, rings, close=True):
    rows = [[bm.verts.new(p) for p in ring] for ring in rings]
    for a, b in zip(rows, rows[1:]):
        for i in range(len(a)):
            j = (i + 1) % len(a)
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if close:
        bm.faces.new(rows[0][::-1])
        bm.faces.new(rows[-1])
    return rows


def rect(x0, x1, w, z):
    return [V((x0, -w, z)), V((x1, -w, z)), V((x1, w, z)), V((x0, w, z))]


bm = bmesh.new()
loft(bm, [rect(-0.27, 0.27, 0.17, 0.0), rect(-0.27, 0.27, 0.17, 0.06), rect(-0.17, 0.17, 0.105, 0.12), rect(-0.15, 0.15, 0.09, 0.19),
          rect(-0.24, 0.20, 0.10, 0.26), rect(-0.40, 0.24, 0.115, 0.30), rect(-0.40, 0.24, 0.115, 0.42)])
horn = []
for i in range(9):
    s = i / 8
    r = 0.105 * (1 - s) ** 0.7 + 0.012
    horn.append([V((0.23 + 0.42 * s, math.cos(a) * r, 0.36 + 0.03 * s + math.sin(a) * min(r * 0.62, 0.058))) for a in [math.tau * k / 14 for k in range(14)]])
loft(bm, horn)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
edges = [e for e in bm.edges if e.is_manifold and e.calc_face_angle(0) > 0.6 and len(e.link_faces[0].verts) == 4]
bmesh.ops.bevel(bm, geom=edges, offset=0.008, segments=2, affect="EDGES", profile=0.6)
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if e.calc_length() > 0.05], cuts=3, use_grid_fill=True)
bm.normal_update()
for v in bm.verts:
    flat = v.co.z > 0.41
    v.co += v.normal * (noise.noise(v.co * 14) * 0.004 + noise.noise(v.co * 5) * 0.004) * (0.25 if flat else 1.0)
box_uv(bm, 1.6)
keep("Anvil", bm, "iron_worn")

# --- the trunk under it, with its iron band ---
random.seed(4)
bm = bmesh.new()
sides = 40
rough = [1 + 0.05 * math.sin(k * 0.9) + random.uniform(-0.018, 0.018) for k in range(sides)]
loft(bm, [[V((math.cos(math.tau * k / sides), math.sin(math.tau * k / sides), 0)) * (r * rough[k]) + V((0, 0, z)) for k in range(sides)]
          for z, r in ((-0.15, 0.47), (0.0, 0.44), (0.05, 0.41), (0.25, 0.385), (0.50, 0.385), (0.515, 0.372), (0.52, 0.30))])
box_uv(bm, 1.2)
keep("Stump", bm, "wood", 50)
bm = bmesh.new()
for z in (0.12, 0.40):
    rows = [[V((math.cos(math.tau * k / sides), math.sin(math.tau * k / sides), 0)) * (r * rough[k]) + V((0, 0, h)) for k in range(sides)]
            for r, h in ((0.40, z), (0.417, z + 0.004), (0.417, z + 0.052), (0.40, z + 0.056))]
    loft(bm, rows, False)
box_uv(bm, 1.6)
keep("Bands", bm, "iron_worn", 50)


# --- tongs: the origin is where the fist closes, the jaws are ahead (+Y) ---
def rod(bm, points, wide, tall):
    rings = []
    for i, p in enumerate(points):
        way = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        side = way.cross(V((0, 0, 1))).normalized()
        up = side.cross(way)
        rings.append([p + side * math.cos(a) * wide + up * math.sin(a) * tall for a in [math.tau * (k + 0.5) / 6 for k in range(6)]])
    loft(bm, rings)


bm = bmesh.new()
for s in (-1, 1):
    rod(bm, [V((x * s, y, 0.007 * s)) for x, y in ((0.020, -0.22), (0.021, -0.08), (0.020, 0.10), (0.016, 0.24), (0.004, 0.33), (-0.024, 0.38), (-0.030, 0.42), (-0.016, 0.455), (-0.012, 0.50))], 0.0085, 0.0085)
rod(bm, [V((0, 0.332, z)) for z in (-0.02,)] + [V((0.0001, 0.332, 0.02))], 0.016, 0.016)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
box_uv(bm, 3)
keep("Tongs", bm, "iron_worn", 50)

# --- the piece that is forged: a blade that is only beginning ---
bm = bmesh.new()
loft(bm, [[V((x * w, y, z * t)) for x, z in ((-1, 0), (-0.8, 1), (0.8, 1), (1, 0), (0.8, -1), (-0.8, -1))] for y, w, t in
          ((-0.17, 0.016, 0.011), (-0.05, 0.022, 0.014), (0.05, 0.034, 0.013), (0.16, 0.036, 0.011), (0.25, 0.022, 0.008), (0.285, 0.004, 0.003))])
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
box_uv(bm, 3)
keep("Billet", bm, "hot", 30)


# --- crow, in parts that turn at their joints: it looks to -Y, that is ahead in Godot +Z ---
def body_of_rings(name, rings, looks="feather", squash=None, origin=V()):
    bm = bmesh.new()
    loft(bm, [[c - origin + V((math.cos(a) * w, 0, 0)) + up * (math.sin(a) * h) for a in [math.tau * k / 14 for k in range(14)]] for c, w, h, up in rings])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    box_uv(bm, 6)
    return keep(name, bm, looks, 60)


up = V((0, 0.35, 0.94))
body_of_rings("CrowBody", [(V((0, y, z)), w, h, up) for y, z, w, h in ((-0.105, 0.245, 0.018, 0.020), (-0.095, 0.225, 0.036, 0.040), (-0.055, 0.190, 0.052, 0.058), (0.0, 0.155, 0.056, 0.060),
              (0.06, 0.125, 0.046, 0.046), (0.11, 0.105, 0.032, 0.026), (0.15, 0.092, 0.034, 0.012), (0.23, 0.070, 0.042, 0.006), (0.275, 0.058, 0.036, 0.003))])
joint = V((0, -0.095, 0.235))
head = body_of_rings("CrowHead", [(V((0, y, z)), w, h, V((0, 0.1, 1))) for y, z, w, h in ((-0.070, 0.232, 0.026, 0.030), (-0.095, 0.262, 0.033, 0.034), (-0.125, 0.285, 0.033, 0.033), (-0.155, 0.286, 0.022, 0.023),
              (-0.168, 0.282, 0.011, 0.015), (-0.20, 0.276, 0.008, 0.011), (-0.228, 0.264, 0.002, 0.004))], origin=joint)
bm = bmesh.new()
for s in (-1, 1):
    rod(bm, [V((0.026 * s, 0.010, 0.115)), V((0.027 * s, 0.022, 0.060)), V((0.027 * s, 0.006, 0.004))], 0.0045, 0.0045)
    for x, y in ((0.0, -0.045), (0.022, -0.036), (-0.020, -0.036), (0.0, 0.030)):
        rod(bm, [V((0.027 * s, 0.006, 0.006)), V((0.027 * s + x, 0.006 + y, 0.004))], 0.0035, 0.0035)
box_uv(bm, 3)
keep("CrowLegs", bm, "beak", 60)


def wing(name, spots, thick):
    """A sheet with a little body: (lead, back) for each section along the wing."""
    bm = bmesh.new()
    rings = []
    for lead, back in spots:
        half = (lead + back) / 2 + V((0, 0, thick))
        rings.append([lead, half, back, (lead + back) / 2 - V((0, 0, thick * 0.4))])
    loft(bm, rings)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    box_uv(bm, 6)
    keep(name, bm, "feather", 60)


# folded on the side, and open: the joint is the shoulder
bm = bmesh.new()
for s in (-1, 1):
    loft(bm, [[V((s * x, y, z + h)), V((s * (x + 0.014), y, z)), V((s * x, y, z - h)), V((s * (x - 0.012), y, z))] for x, y, z, h in
              ((0.030, -0.085, 0.215, 0.012), (0.046, -0.05, 0.190, 0.040), (0.050, 0.02, 0.150, 0.046), (0.040, 0.10, 0.115, 0.032), (0.024, 0.18, 0.088, 0.014), (0.012, 0.24, 0.070, 0.003))])
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
box_uv(bm, 6)
keep("CrowFold", bm, "feather", 60)
wing("CrowWing", [(V((x, a, 0.012 * math.sin(x * 7))), V((x, b, 0.0))) for x, a, b in
                  ((0.0, -0.045, 0.085), (0.08, -0.070, 0.105), (0.17, -0.085, 0.100), (0.22, -0.075, 0.125), (0.24, -0.070, 0.085), (0.29, -0.050, 0.135), (0.31, -0.045, 0.090), (0.36, -0.010, 0.140), (0.375, 0.005, 0.095), (0.42, 0.050, 0.125), (0.44, 0.080, 0.110))], 0.010)

# --- the cloth of a banner: hangs from its upper edge, the shader tears it ---
bm = bmesh.new()
grid = [[bm.verts.new((0.62 * (i / 12 * 2 - 1), 0, -2.9 * j / 30)) for i in range(13)] for j in range(31)]
layer = bm.loops.layers.uv.new()
for j in range(30):
    for i in range(12):
        face = bm.faces.new((grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]))
        for loop, (a, b) in zip(face.loops, ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j))):
            loop[layer].uv = (a / 12, 1 - b / 30)
keep("Cloth", bm, "cloth", 0)
scenery = list(made)

# --- the dead: a set of armor on our bones, posed once and made light ---------
DEAD = {
    # on the back, one arm over the head
    "back": dict(set="set_steel_male", hips=(V((0, 0, -0.85)), turn(88, 0, 6)), spine=turn(-4, 0, 8), head=turn(-6, 0, 34),
                 hands=dict(r=(V((0.62, -0.78, 0.08)), turn(80, 60, 0), V((0.4, 0.2, 1)), 0.4), l=(V((-0.50, 0.10, 0.10)), turn(95, -40, 0), V((-1, 0, 0.6)), 0.4)),
                 feet=dict(r=(V((0.30, 0.80, 0.10)), turn(70, 0, -40), V((0.6, 0, 1)), 0), l=(V((-0.16, 0.62, 0.12)), turn(40, 0, 20), V((-0.4, 0.2, 1)), 0))),
    # on the face, reaching for something
    "face": dict(set="set_steel_male", hips=(V((0, 0, -0.86)), turn(-87, 0, -8)), spine=turn(4, 0, -10), head=turn(16, 0, 40),
                 hands=dict(r=(V((0.34, 1.02, 0.07)), turn(-100, 0, -10), V((1, 0, 0.3)), 0.3), l=(V((-0.62, 0.30, 0.08)), turn(-95, 0, 60), V((-1, 0.2, 0.3)), 0.3)),
                 feet=dict(r=(V((0.22, -0.94, 0.12)), turn(-120, 0, -20), V((0.2, 0, -1)), 0), l=(V((-0.38, -0.72, 0.12)), turn(-120, 0, 30), V((-0.7, 0, -1)), 0))),
    # on his knees, held up by his own sword
    "kneel": dict(set="set_steel_male", hips=(V((0, -0.10, -0.47)), turn(-14, 0, 0)), spine=turn(-34, 0, 4), head=turn(-42, 0, 10),
                  hands=dict(r=(V((0.05, 0.50, 0.92)), turn(70, 0, 30), V((1, 0, -0.5)), 0.4), l=(V((-0.05, 0.50, 0.80)), turn(70, 0, -30), V((-1, 0, -0.5)), 0.4)),
                  feet=dict(r=(V((0.17, 0.30, 0.13)), turn(0, 0, 0), V((0.2, 1, 0.3)), 0), l=(V((-0.16, -0.52, 0.14)), turn(-80, 0, 0), V((-0.1, 1, -0.4)), 0))),
    # seated against something, with the head on the chest
    "sit": dict(set="set_steel_male", hips=(V((0, 0, -0.88)), turn(24, 0, 0)), spine=turn(-10, 6, 0), head=turn(-46, 10, 14),
                hands=dict(r=(V((0.42, 0.16, 0.12)), turn(40, 50, 0), V((1, -0.6, 0.3)), 0.4), l=(V((-0.30, 0.34, 0.20)), turn(60, -30, 30), V((-1, -0.4, 0.4)), 0.4)),
                feet=dict(r=(V((0.24, 0.82, 0.11)), turn(56, 0, -22), V((0.4, 0, 1)), 0), l=(V((-0.24, 0.50, 0.13)), turn(6, 0, 14), V((-0.3, 0.3, 1)), 0))),
}


def settle(points, sink):
    """Down to the ground, by its lowest part."""
    low = sorted(p.z for p in points)[len(points) // 300]
    return V((0, 0, -low - sink))


for title, data in DEAD.items():
    new = bring(os.path.join(MODELS, data["set"] + ".glb"))
    arm = next(o for o in new if o.type == "ARMATURE")
    skins = [o for o in new if o.type == "MESH" and any(m.type == "ARMATURE" for m in o.modifiers)]
    body = limbs.Body(arm, (0, 1, 0))
    pose = body.pose(data["hips"][0], data["hips"][1], data["spine"], data["head"], data["hands"], data["feet"])
    body.write(pose)
    if body.strain:
        print("DEAD", title, "out of reach", body.strain)
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    whole = bmesh.new()
    for skin in skins:
        shape = skin.evaluated_get(graph).to_mesh()
        shape.transform(skin.matrix_world)
        whole.from_mesh(shape)
    offset = settle([v.co for v in whole.verts], 0.03)
    bmesh.ops.translate(whole, verts=whole.verts, vec=offset)
    for face in whole.faces:
        face.material_index = 0
    ob = keep("Dead_" + title, whole, data["set"], 0)
    ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
    small = ob.modifiers.new("small", "DECIMATE")
    small.ratio = 0.17
    print("DEAD", title, "moved", tuple(round(v, 2) for v in offset))
    for o in new:
        bpy.data.objects.remove(o)

# loose pieces: a chest and a helm that somebody left
new = bring(os.path.join(MODELS, "set_steel_male.glb"))
for piece in ("Chest", "Helm"):
    skin = next(o for o in new if o.name.split(".")[0] == piece)
    bm = bmesh.new()
    bm.from_mesh(skin.data)
    middle = sum((v.co for v in bm.verts), V()) / len(bm.verts)
    bmesh.ops.translate(bm, verts=bm.verts, vec=-middle)
    ob = keep("Loose_" + piece, bm, "set_steel_male", 0)
    ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
    ob.modifiers.new("small", "DECIMATE").ratio = 0.4
for o in new:
    bpy.data.objects.remove(o)

# the swords of the game, light enough to stand here by the dozen; the gem that tells the rarity stays out
for title in ("balanced", "broad", "light"):
    new = bring(os.path.join(MODELS, "sword_%s.glb" % title))
    blade = max((o for o in new if o.type == "MESH"), key=lambda o: len(o.data.vertices))
    bm = bmesh.new()
    bm.from_mesh(blade.data)
    gem = [f for f in bm.faces if blade.data.materials[f.material_index].name.startswith("glow")]
    bmesh.ops.delete(bm, geom=gem, context="FACES")
    for face in bm.faces:
        face.material_index = 0
    ob = keep("Sword_" + title, bm, "sword_" + title, 0)
    ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
    ob.modifiers.new("small", "DECIMATE").ratio = 0.2
    for o in new:
        bpy.data.objects.remove(o)

bpy.ops.object.select_all(action="DESELECT")
for ob in made:
    ob.select_set(True)
out = os.path.join(MODELS, "map", "field.glb")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_yup=True, export_apply=True, export_animations=False, export_skins=False, export_tangents=False)
for ob in made:
    print("PIECE", ob.name, len(ob.data.vertices), tuple(round(v, 2) for v in ob.dimensions))
print("FIELD", os.path.getsize(out))
