"""What the wolves eat: our own stag, fallen, with the flank open and the ribs bare. No credits: everything comes from what is already here.

blender -b --factory-startup --python art/animals.py -- stag     (writes build/stag.blend, if it is not there)
blender -b --factory-startup --python art/carcass.py [-- preview.png]

The place in the middle of the body becomes the origin: spine along Y with the head at +Y, back at -X, belly and legs at +X.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "models", "carcass.glb")
TEXTURE = 1024
# In the space of the fallen body, before it goes to the origin.
MIDDLE = Vector((-.68, -.06, 0))
# Middle, size and depth: the flank, and a bite on the haunch for who eats from behind.
WOUNDS = [((-.60, -.03, .47), (.31, .37, .27), 1.0), ((-.69, -.66, .44), (.16, .17, .22), .45)]
# The head turns to the side of the legs, so that the antlers leave the back free for the wolves.
TURNS = {"neck": -20, "neck2": -20, "head": -25}
AXIS = (-.70, .26)
DEEP = .15
RIBS = 11
rnd = np.random.default_rng(5)


def waves(p, scale, seed):
    """A smooth noise from -1 to 1 made of a few waves."""
    r = np.random.default_rng(seed)
    total = np.zeros(len(p))
    for i in range(7):
        way = r.normal(size=3)
        total += np.sin(p @ (way / np.linalg.norm(way)) * scale * (1 + i * .45) + r.uniform(0, 6.28)) / (1 + i * .35)
    return total / 3.2


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def opened(p):
    """1 in the middle of the wound, 0 at its edge, less than 0 outside. The edge is torn."""
    return each_wound(p).max(0)


def each_wound(p):
    return np.array([1 - np.linalg.norm((p - np.array(c)) / np.array(s), axis=1) for c, s, _ in WOUNDS]) + waves(p, 26, 3) * .10


def picture(name, pixels):
    image = bpy.data.images.new(name, pixels.shape[1], pixels.shape[0])
    whole = np.ones(pixels.shape[:2] + (4,), np.float32)
    whole[..., :3] = np.clip(pixels, 0, 1)
    image.pixels.foreach_set(whole.ravel())
    image.pack()
    return image


def material(name, color, normal=None, rough=.8):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    nodes, links = made.node_tree.nodes, made.node_tree.links
    shader = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Roughness"].default_value = rough
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = color
    links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    if normal:
        relief, turn = nodes.new("ShaderNodeTexImage"), nodes.new("ShaderNodeNormalMap")
        relief.image = normal
        normal.colorspace_settings.name = "Non-Color"
        links.new(relief.outputs["Color"], turn.inputs["Color"])
        links.new(turn.outputs["Normal"], shader.inputs["Normal"])
    return made


def fallen():
    bpy.ops.wm.open_mainfile(filepath=os.path.join(HERE, "..", "build", "stag.blend"))
    scene, rig, body = bpy.context.scene, bpy.data.objects["Rig"], bpy.data.objects["Body"]
    action = next(a for a in bpy.data.actions if a.name.startswith("death"))
    rig.animation_data_create()
    rig.animation_data.action = action
    if action.slots:
        rig.animation_data.action_slot = action.slots[0]
    scene.frame_set(int(action.frame_range[1]))
    bpy.context.view_layer.update()
    rig.animation_data_clear()
    for name, turn in TURNS.items():
        bone = rig.pose.bones[name]
        at = bone.head.copy()
        bone.matrix = Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Translation(-at) @ bone.matrix
        bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(body.evaluated_get(graph), preserve_all_data_layers=True, depsgraph=graph)
    # The normals that came with the model do not know the wound.
    for old in [a.name for a in mesh.attributes if a.name == "custom_normal"]:
        mesh.attributes.remove(mesh.attributes[old])
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    images = {k: next(n.image for m in body.data.materials for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and k in n.image.name) for k in ("basecolor", "normal")}
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    hide = bpy.data.objects.new("Hide", mesh)
    scene.collection.objects.link(hide)
    return hide, images


def flesh():
    """Left half: meat in strands. Right half: bone, redder to the bottom."""
    n = 512
    y, x = np.mgrid[0:n, 0:n] / n
    p = np.stack([x.ravel() * 9, y.ravel() * 1.6, np.zeros(n * n)], 1)
    strands = (waves(p, 9, 21) * .6 + waves(p, 23, 22) * .4).reshape(n, n)
    blots = waves(np.stack([x.ravel(), y.ravel(), np.zeros(n * n)], 1), 17, 23).reshape(n, n)
    meat = np.array([.20, .030, .024]) + strands[..., None] * np.array([.085, .018, .014])
    meat = meat * (1 + blots[..., None] * .35)
    fat = smooth(.62, .95, strands * .7 + blots * .6)[..., None]
    meat = meat * (1 - fat * .55) + np.array([.46, .30, .20]) * fat * .55
    bone = np.array([.47, .38, .26]) * (1 + strands[..., None] * .22 + blots[..., None] * .12)
    red = np.clip(smooth(.70, .05, y + blots * .15) + smooth(.80, 1.0, y + blots * .1) * .6 + .12, 0, 1)[..., None] * .8
    bone = bone * (1 - red) + np.array([.24, .05, .035]) * red
    return picture("carcass_flesh", np.where(x[..., None] < .5, meat * .72, bone * .88))


def stain(image, mesh, share):
    """Dries blood on the hide around the wound: darkens the texels of the faces that are near it."""
    image.scale(TEXTURE, TEXTURE)
    pixels = np.empty(TEXTURE * TEXTURE * 4, np.float32)
    image.pixels.foreach_get(pixels)
    pixels = pixels.reshape(TEXTURE, TEXTURE, 4)[..., :3].copy()
    uv = np.array([d.uv for d in mesh.uv_layers.active.data])
    red = np.zeros((TEXTURE, TEXTURE), np.float32)
    grid = [(i / 14, j / 14) for i in range(15) for j in range(15 - i)]
    for face in mesh.polygons:
        near = share[list(face.vertices)]
        if near.max() <= 0 or len(near) != 3:
            continue
        a, b, c = uv[list(face.loop_indices)]
        for i, j in grid:
            q = a + (b - a) * i + (c - a) * j
            u, v = int(q[0] * TEXTURE) % TEXTURE, int(q[1] * TEXTURE) % TEXTURE
            red[v, u] = max(red[v, u], near[0] * (1 - i - j) + near[1] * i + near[2] * j)
    red = red[..., None]
    return picture("carcass_hide", pixels * (1 - red * .85) + np.array([.10, .016, .012]) * red * .85)


def refine(mesh, times=2):
    """More faces where the wound comes."""
    import bmesh
    work = bmesh.new()
    work.from_mesh(mesh)
    for _ in range(times):
        near = opened(np.array([v.co for v in work.verts])) > -.10
        work.verts.index_update()
        edges = [e for e in work.edges if near[e.verts[0].index] and near[e.verts[1].index] and e.calc_length() > .012]
        bmesh.ops.subdivide_edges(work, edges=edges, cuts=1, use_grid_fill=True)
        bmesh.ops.triangulate(work, faces=[f for f in work.faces if len(f.verts) > 3])
    work.to_mesh(mesh)
    work.free()


def open_flank(hide):
    """Pushes the skin of the wound in, so that there is no hole to see through, and leaves a torn lip."""
    mesh = hide.data
    p = np.array([v.co for v in mesh.vertices])
    normal = np.array([v.normal for v in mesh.vertices])
    inside = opened(p)
    depth = np.array([w[2] for w in WOUNDS])[each_wound(p).argmax(0)]
    push = smooth(-.01, .17, inside) * depth * (DEEP + waves(p, 30, 7) * .016 + waves(p * np.array([1, .35, 1]), 95, 8) * .006)
    lip = np.exp(-((inside + .05) / .05) ** 2) * .014
    moved = p + normal * (lip - push)[:, None]
    # Never through the floor side of the body.
    moved[:, 2] = np.where(push > .01, np.maximum(moved[:, 2], .12), moved[:, 2])
    # The bottom of the wound follows no fold of the old skin.
    soft = push > .02
    pairs = np.array([e.vertices[:] for e in mesh.edges])
    for _ in range(10):
        total, count = np.zeros_like(moved), np.zeros(len(moved))
        for a, b in ((0, 1), (1, 0)):
            np.add.at(total, pairs[:, a], moved[pairs[:, b]])
            np.add.at(count, pairs[:, a], 1)
        moved[soft] = moved[soft] * .5 + (total[soft] / count[soft][:, None]) * .5
    moved += (normal * (waves(p * np.array([1, .3, 1]), 110, 9) * .005 * smooth(.02, .10, push))[:, None])
    for v, q in zip(mesh.vertices, moved):
        v.co = q
    return inside


def rib(points, thick):
    """A flat tapered tube through the points."""
    verts, faces, uvs, n = [], [], [], 7
    for i, q in enumerate(points):
        ahead = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        out = (q - Vector((AXIS[0], q.y, AXIS[1]))).normalized()
        side = ahead.cross(out).normalized()
        out = side.cross(ahead)
        share = i / (len(points) - 1)
        wide = thick * (1.15 - .45 * share) * (.55 if i == len(points) - 1 else 1)
        for k in range(n):
            t = math.tau * k / n
            verts.append(q + side * math.cos(t) * wide * 1.35 + out * math.sin(t) * wide * .75)
            uvs.append((.55 + .4 * k / n, .04 + .9 * share))
    for i in range(len(points) - 1):
        for k in range(n):
            a, b = i * n + k, i * n + (k + 1) % n
            faces.append((a, b, b + n, a + n))
    last = (len(points) - 1) * n
    faces.append(tuple(last + k for k in range(n)))
    return verts, faces, uvs


def cage(tree):
    """Ribs that follow the old skin from inside, some of them broken."""
    verts, faces, uvs = [], [], []
    for r in range(RIBS):
        y = -.30 + .56 * r / (RIBS - 1)
        ends = math.radians(rnd.uniform(70, 92) if r in (2, 6, 7) else rnd.uniform(18, 34))
        points, reach = [], []
        for k in range(15):
            turn = math.radians(158) + (ends - math.radians(158)) * k / 14
            way = Vector((math.cos(turn), 0, math.sin(turn)))
            lean = y - .09 * k / 14
            hit, _, _, _ = tree.ray_cast(Vector((AXIS[0], lean, AXIS[1])) + way * 1.0, -way)
            far = (hit - Vector((AXIS[0], lean, AXIS[1]))).length if hit else .2
            points.append((Vector((AXIS[0], lean, AXIS[1])), way))
            reach.append(far)
        # An even curve, whatever the skin does.
        even = np.polyval(np.polyfit(range(15), reach, 3), range(15))
        points = [start + way * (far - .026) for (start, way), far in zip(points, even)]
        v, f, u = rib(points, .0092 + .0016 * math.sin(math.pi * r / (RIBS - 1)))
        faces += [tuple(i + len(verts) for i in one) for one in f]
        verts += v
        uvs += u
    mesh = bpy.data.meshes.new("Ribs")
    mesh.from_pydata(verts, [], faces)
    layer = mesh.uv_layers.new(name="UVMap")
    for loop in mesh.loops:
        layer.data[loop.index].uv = uvs[loop.vertex_index]
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    ribs = bpy.data.objects.new("Ribs", mesh)
    bpy.context.scene.collection.objects.link(ribs)
    return ribs


def make():
    hide, images = fallen()
    mesh = hide.data
    refine(mesh)
    tree = BVHTree.FromPolygons([v.co for v in mesh.vertices], [tuple(f.vertices) for f in mesh.polygons])
    inside = open_flank(hide)
    p = np.array([v.co for v in mesh.vertices])
    blood = smooth(-.42, -.02, inside + waves(p, 34, 11) * .13)
    skin = material("Hide", stain(images["basecolor"], mesh, blood), images["normal"], .85)
    images["normal"].scale(TEXTURE, TEXTURE)
    raw = material("Flesh", flesh(), rough=.62)
    mesh.materials.clear()
    mesh.materials.append(skin)
    mesh.materials.append(raw)
    uv = mesh.uv_layers.active.data
    for face in mesh.polygons:
        if inside[list(face.vertices)].mean() > .035:
            face.material_index = 1
            for loop, v in zip(face.loop_indices, face.vertices):
                uv[loop].uv = (.02 + .46 * ((p[v][1] + .5) % 1.0), (p[v][0] * 1.1 + p[v][2] * 1.1) % 1.0 * .98)
    ribs = cage(tree)
    ribs.data.materials.append(raw)
    # Fewer faces: it lies in the grass.
    less = hide.modifiers.new("Less", "DECIMATE")
    calm = hide.vertex_groups.new(name="Calm")
    for i, share in enumerate(1 - smooth(-.12, -.04, inside) * .97):
        calm.add([i], float(share), "REPLACE")
    less.vertex_group = "Calm"
    less.ratio = .55
    bpy.context.view_layer.objects.active = hide
    hide.select_set(True)
    bpy.ops.object.modifier_apply(modifier=less.name)
    ribs.select_set(True)
    bpy.ops.object.join()
    whole = bpy.context.view_layer.objects.active
    whole.name = "Carcass"
    for v in whole.data.vertices:
        v.co -= MIDDLE
        # Nothing of the antlers goes far under the ground.
        v.co.z = max(v.co.z, -.10)
    print("CARCASS faces", len(whole.data.polygons), "size", [round(d, 2) for d in whole.dimensions])
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animations=False, export_image_format="JPEG", export_yup=True, use_selection=True)


def preview(path):
    scene = bpy.context.scene
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy, sun.rotation_euler = 3.5, (.7, .35, .4)
    eye = bpy.data.objects.new("Eye", bpy.data.cameras.new("Eye"))
    scene.collection.objects.link(sun)
    scene.collection.objects.link(eye)
    scene.camera = eye
    scene.world = bpy.data.worlds.new("Sky")
    scene.world.use_nodes = True
    scene.render.resolution_x, scene.render.resolution_y = 960, 640
    scene.render.image_settings.file_format = "PNG"
    for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = engine
            break
        except TypeError:
            pass
    for i, at in enumerate([(2.0, -.5, 1.5), (.3, .1, 2.6)]):
        eye.location = at
        eye.rotation_euler = (Vector((0.05, 0, .2)) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = path.replace(".png", "_%d.png" % i)
        bpy.ops.render.render(write_still=True)


make()
if "--" in sys.argv:
    preview(os.path.abspath(sys.argv[sys.argv.index("--") + 1]))
