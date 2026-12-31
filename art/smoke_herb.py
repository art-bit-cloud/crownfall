"""The herb of the mages of the smoke: a bundle of leaves with a cord, standing on the ground.
Usage: blender -b --factory-startup --python art/smoke_herb.py -- assets/gear/smoke_herb.glb"""
import bpy, math, sys, random
from mathutils import Vector, Matrix
OUT = sys.argv[sys.argv.index("--") + 1]
random.seed(11)
bpy.ops.wm.read_factory_settings(use_empty=True)
verts, faces, mats, cols = [], [], [], []
def paint(name, color, rough, both=False):
    m = bpy.data.materials.new(name); m.use_nodes = True; m.use_backface_culling = not both
    n = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED"); n.inputs["Base Color"].default_value = (*color, 1); n.inputs["Roughness"].default_value = rough
    return m
def finger(base, way, up, long, wide):
    """One part of the leaf, with teeth on the edge."""
    side = way.cross(up).normalized(); steps = 7
    rows = []
    for i in range(steps + 1):
        t = i / steps
        w = wide * math.sin(math.pi * min(t * 0.9 + 0.08, 1.0)) ** 0.8 * (1.0 if i % 2 else 0.72)
        at = base + way * long * t - up * long * 0.28 * t * t
        n = len(verts); verts.extend([at - side * w, at - up * w * 0.35, at + side * w]); rows.append(n)
    for a, b in zip(rows, rows[1:]):
        faces.append((a, a + 1, b + 1, b)); faces.append((a + 1, a + 2, b + 2, b + 1)); mats.extend([shade, shade])
def leaf(base, way, size):
    up = Vector((0, 0, 1)); side = way.cross(up).normalized(); top = side.cross(way).normalized()
    for k, long in ((-3, .42), (-2, .68), (-1, .9), (0, 1), (1, .9), (2, .68), (3, .42)):
        turn = Matrix.Rotation(math.radians(27 * k), 3, top)
        finger(base, turn @ way, top, size * long, size * 0.085)
def tube(points, radii, sides, mat):
    start = len(verts)
    for p, r in zip(points, radii):
        for j in range(sides):
            a = 2 * math.pi * j / sides; verts.append(p + Vector((math.cos(a) * r, math.sin(a) * r, 0)))
    for i in range(len(points) - 1):
        for j in range(sides):
            faces.append((start + i * sides + j, start + i * sides + (j + 1) % sides, start + (i + 1) * sides + (j + 1) % sides, start + (i + 1) * sides + j)); mats.append(mat)
shade = 0
for s in range(9):
    a = s * 2.4; lean = 0.05 + 0.24 * (s / 9)
    way = Vector((math.cos(a) * lean, math.sin(a) * lean, 1)).normalized()
    foot = Vector((math.cos(a) * 0.07, math.sin(a) * 0.07, 0)); tall = random.uniform(0.72, 1.0)
    pts = [foot * (1 - 0.6 * math.exp(-((t - .3) / .15) ** 2)) + way * tall * t for t in [i / 6 for i in range(7)]]
    tube(pts, [0.014 * (1 - 0.6 * i / 6) for i in range(7)], 5, 2)
    for k in range(5):
        shade = random.choice((0, 0, 1)); b = a + k * 2.5; h = 0.42 + 0.58 * k / 4
        leaf(foot + way * tall * h, Vector((math.cos(b), math.sin(b), random.uniform(0.15, 0.7))).normalized(), random.uniform(0.17, 0.26))
for r in range(3):
    tube([Vector((0, 0, .27 + r * .022)), Vector((0, 0, .28 + r * .022)), Vector((0, 0, .29 + r * .022))], [0.07, 0.078, 0.07], 12, 3)
mesh = bpy.data.meshes.new("SmokeHerb"); mesh.from_pydata([v[:] for v in verts], [], faces)
for m in (paint("HerbLeaf", (0.055, 0.16, 0.035), .75, True), paint("HerbPale", (0.12, 0.24, 0.06), .75, True), paint("HerbStem", (0.13, 0.17, 0.05), .8), paint("HerbCord", (0.30, 0.20, 0.10), .95)): mesh.materials.append(m)
for p, m in zip(mesh.polygons, mats): p.material_index = m; p.use_smooth = m > 1
o = bpy.data.objects.new("SmokeHerb", mesh); bpy.context.collection.objects.link(o)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animations=False)
print("HERB", len(mesh.polygons))
