"""The weapon looks that the mages of the smoke give: one huge hand rolled smoke for each way of fighting.
Paper with a seam that goes around, a filter of rolled card where the hand is, a band of old gold, and an ember at the point.
Usage: blender -b --factory-startup --python art/joint.py -- <folder of the .glb>
The scenes point to -Z with the grip at the origin, like the other weapons (Godot space here, turned at the end)."""
import bpy, math, sys, os
import numpy as np
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1]
W, H = 512, 1024
SIDES = 28
# part of the picture for each region, from the filter to the ember
REGIONS = {"filter": (0.0, 0.17), "band": (0.17, 0.21), "paper": (0.21, 0.86), "ash": (0.86, 0.94), "ember": (0.94, 1.0)}
rng = np.random.default_rng(7)


def noise(across, along, seed):
    """Soft noise that closes around the roll."""
    r = np.random.default_rng(seed)
    grid = r.random((along + 1, across))
    v = np.linspace(0, along, H, endpoint=False)
    u = np.linspace(0, across, W, endpoint=False)
    vi, ui = v.astype(int), u.astype(int)
    fv, fu = v - vi, u - ui
    fv, fu = (fv * fv * (3 - 2 * fv))[:, None], (fu * fu * (3 - 2 * fu))[None]
    a = grid[vi][:, ui]; b = grid[vi][:, (ui + 1) % across]
    c = grid[vi + 1][:, ui]; d = grid[vi + 1][:, (ui + 1) % across]
    return (a * (1 - fu) + b * fu) * (1 - fv) + (c * (1 - fu) + d * fu) * fv


def smooth(low, high, x):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def paint():
    v = (np.arange(H) / H)[:, None] * np.ones((1, W))
    u = (np.arange(W) / W)[None] * np.ones((H, 1))
    crumple = noise(18, 14, 1) * 0.5 + noise(44, 40, 2) * 0.3 + noise(120, 160, 3) * 0.2
    folds = np.abs(noise(14, 30, 4) - 0.5) * 2
    fibre = noise(200, 60, 5)
    leaves = smooth(0.60, 0.80, noise(26, 46, 6) * 0.6 + noise(70, 110, 7) * 0.4)
    color = np.zeros((H, W, 3)); height = np.zeros((H, W)); rough = np.full((H, W), 0.85); metal = np.zeros((H, W)); glow = np.zeros((H, W, 3))

    paper = np.array([0.80, 0.73, 0.59]) * (0.80 + 0.30 * crumple[..., None])
    paper = paper * (1 - 0.42 * leaves[..., None]) + np.array([0.25, 0.30, 0.12]) * 0.42 * leaves[..., None]
    paper *= 0.94 + 0.10 * fibre[..., None]
    # the free edge of the paper goes around twice
    at = (u + (v - 0.21) * 3.0) % 1.0
    seam = np.exp(-((at - 0.5) / 0.012) ** 2)
    step = smooth(0.40, 0.5, at) * (at < 0.5)
    paper *= (1 - 0.45 * seam)[..., None]
    color[:] = paper
    height[:] = crumple * 0.55 - (1 - smooth(0.0, 0.16, folds)) * 0.35 + step * 0.5

    card = v < REGIONS["filter"][1]
    lines = 0.5 + 0.5 * np.sin((v * 150 + u) * 2 * math.pi)
    kraft = np.array([0.42, 0.29, 0.17]) * (0.75 + 0.25 * lines[..., None]) * (0.85 + 0.3 * crumple[..., None])
    color[card] = kraft[card]; height[card] = (lines * 0.5 + crumple * 0.3)[card]; rough[card] = 0.9

    low, high = REGIONS["band"]
    band = (v >= low) & (v < high)
    t = (v - low) / (high - low)
    marks = smooth(0.45, 0.5, np.abs(((u * 12) % 1) - 0.5) + np.abs(t - 0.5) * 0.7)
    gold = np.array([0.72, 0.50, 0.20]) * (0.45 + 0.55 * marks[..., None]) * (0.8 + 0.3 * noise(60, 200, 8)[..., None])
    color[band] = gold[band]; height[band] = (marks * 0.8)[band]; metal[band] = 1.0; rough[band] = 0.38

    # what burns goes up the paper with an uneven edge
    edge = 0.845 + 0.028 * noise(9, 6, 9) + 0.012 * noise(40, 20, 10)
    toast = smooth(edge - 0.06, edge, v)[..., None]
    color = color * (1 - toast) + color * np.array([0.42, 0.24, 0.12]) * toast
    burnt = smooth(edge, edge + 0.012, v)[..., None]
    grain = noise(60, 160, 11) * 0.6 + noise(150, 400, 12) * 0.4
    ash = (0.05 + 0.34 * smooth(0.45, 0.75, grain))[..., None] * np.array([1.0, 0.97, 0.93])
    color = color * (1 - burnt) + ash * burnt
    height = height * (1 - burnt[..., 0]) + grain * 1.6 * burnt[..., 0]
    line = np.exp(-((v - edge - 0.004) / 0.004) ** 2)
    veins = 1 - smooth(0.0, 0.13, np.abs(noise(30, 90, 13) - 0.5))
    hot = smooth(REGIONS["ash"][0] + 0.03, REGIONS["ember"][0] + 0.01, v)
    fire = np.clip(line * 0.9 + veins * burnt[..., 0] * (0.25 + 0.75 * hot) + hot * (0.35 + 0.65 * smooth(0.3, 0.7, grain)), 0, 1)
    glow = np.stack([fire, fire ** 2.2 * 0.42, fire ** 4 * 0.10], -1)
    color = color * (1 - 0.6 * fire[..., None])
    metal *= 1 - burnt[..., 0]

    dy, dx = np.gradient(height)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / 2
    n = np.stack([-dx * 9, -dy * 9, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return {"color": np.clip(color, 0, 1), "normal": n * 0.5 + 0.5, "orm": np.stack([np.ones_like(rough), rough, metal], -1), "glow": glow}


def picture(name, data, is_color):
    image = bpy.data.images.new("joint_" + name, W, H, alpha=False)
    image.colorspace_settings.name = "sRGB" if is_color else "Non-Color"
    image.pixels.foreach_set(np.dstack([data, np.ones((H, W))]).astype(np.float32).ravel())
    image.update()
    image.file_format = "PNG"
    image.filepath_raw = os.path.join(OUT, "joint_%s.png" % name)
    image.save()
    return image


def material():
    made = {name: picture(name, data, name in ("color", "glow")) for name, data in paint().items()}
    mat = bpy.data.materials.new("JointPaper")
    mat.use_nodes = True
    tree = mat.node_tree
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")

    def tex(name):
        node = tree.nodes.new("ShaderNodeTexImage"); node.image = made[name]
        return node.outputs["Color"]
    tree.links.new(tex("color"), shader.inputs["Base Color"])
    split = tree.nodes.new("ShaderNodeSeparateColor")
    tree.links.new(tex("orm"), split.inputs[0])
    tree.links.new(split.outputs[1], shader.inputs["Roughness"])
    tree.links.new(split.outputs[2], shader.inputs["Metallic"])
    bump = tree.nodes.new("ShaderNodeNormalMap")
    tree.links.new(tex("normal"), bump.inputs["Color"])
    tree.links.new(bump.outputs[0], shader.inputs["Normal"])
    tree.links.new(tex("glow"), shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = 1.0
    return mat


def along(points, count):
    """The way through the points, soft, in even steps."""
    if len(points) == 2:
        fine = [Vector(points[0]).lerp(Vector(points[1]), i / 400) for i in range(401)]
    else:
        fine = []
        p = [Vector(x) for x in points]
        p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
        for i in range(1, len(p) - 2):
            for j in range(80):
                t = j / 80
                fine.append(0.5 * ((2 * p[i]) + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
        fine.append(p[-2])
    far = [0.0]
    for a, b in zip(fine, fine[1:]):
        far.append(far[-1] + (b - a).length)
    out, k = [], 0
    for i in range(count + 1):
        want = far[-1] * i / count
        while k < len(far) - 2 and far[k + 1] < want:
            k += 1
        out.append(fine[k].lerp(fine[k + 1], (want - far[k]) / max(far[k + 1] - far[k], 1e-9)))
    return out, far[-1]


def roll(name, points, thin, thick, filter_part, mat, seed, count=110):
    """thin at the filter, thick near the ember. filter_part: share of the length that is the filter."""
    r = np.random.default_rng(seed)
    way, length = along(points, count)
    ends = {"filter": (0, filter_part), "band": (filter_part, filter_part + 0.035), "paper": (filter_part + 0.035, 0.87), "ash": (0.87, 0.95), "ember": (0.95, 1.0)}
    waves = [(r.integers(1, 4), r.uniform(3, 11), r.uniform(0, 6.28), r.uniform(0.010, 0.030)) for _ in range(9)]
    verts, uvs, faces = [], [], []
    side = Vector((1, 0, 0))
    for i, at in enumerate(way):
        t = i / count
        ahead = (way[min(i + 1, count)] - way[max(i - 1, 0)]).normalized()
        side = (side - ahead * side.dot(ahead)).normalized()
        up = ahead.cross(side)
        region = next(k for k, (a, b) in ends.items() if t <= b + 1e-9)
        a, b = ends[region]; low, high = REGIONS[region]
        v = low + (high - low) * (t - a) / (b - a)
        body = min(max((t - filter_part) / (0.88 - filter_part), 0), 1)
        size = thin + (thick - thin) * body ** 0.85
        if region == "band":
            size = thin * 1.22
        if region == "ash":
            size = thick * (0.97 - 0.10 * (t - a) / (b - a))
        if region == "ember":
            size = thick * 0.87 * math.sqrt(max(1 - ((t - a) / (b - a)) ** 2.4, 0.0009))
        for j in range(SIDES + 1):
            angle = 2 * math.pi * j / SIDES
            lump = sum(s * math.sin(k * angle + f * t * 6.28 + p) for k, f, p, s in waves) if region in ("paper", "ash", "ember") else 0.0
            if region in ("ash", "ember"):
                lump += 0.10 * math.sin(5 * angle + 40 * t) * math.sin(3 * angle - 55 * t)
            verts.append(at + (side * math.cos(angle) + up * math.sin(angle)) * size * (1 + lump))
            uvs.append((j / SIDES, min(max(v, 0.012), 0.99)))
    row = SIDES + 1
    for i in range(count):
        for j in range(SIDES):
            faces.append((i * row + j, i * row + j + 1, (i + 1) * row + j + 1, (i + 1) * row + j))
    # the end of the filter: a snail of card
    middle = len(verts)
    verts.append(way[0]); uvs.append((0.5, 0.012))
    for j in range(SIDES):
        faces.append((middle, j + 1, j))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(p.x, -p.z, p.y) for p in verts], [], faces)
    layer = mesh.uv_layers.new()
    for loop in mesh.loops:
        layer.data[loop.index].uv = uvs[loop.vertex_index]
    mesh.materials.append(mat)
    for poly in mesh.polygons:
        poly.use_smooth = True
    mesh.update()
    one = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(one)
    bpy.context.view_layer.objects.active = one
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
    print("JOINT", name, "length %.2f" % length, len(mesh.polygons), "faces, end", tuple(round(x, 2) for x in way[-1]))
    return one


KINDS = {
    "sword": lambda m: [roll("Right", [(0, 0, 0.34), (0, 0, -1.62)], 0.030, 0.112, 0.27, m, 1)],
    "twins": lambda m: [roll("Right", [(0, 0, 0.17), (0, 0, -0.92)], 0.020, 0.052, 0.27, m, 2), roll("Left", [(0, 0, 0.17), (0, 0, -0.92)], 0.020, 0.052, 0.27, m, 3)],
    "scythe": lambda m: [roll("Right", [(0, 0, 0.78), (0, 0, 0.0), (0, 0, -0.85), (0, 0.02, -1.30), (0, -0.10, -1.60), (0, -0.45, -1.80), (0, -0.95, -1.82)], 0.022, 0.098, 0.30, m, 4, 150)],
    "staff": lambda m: [roll("Right", [(0, 0, 0.86), (0, 0, -1.02)], 0.022, 0.082, 0.26, m, 5)],
    "bellstaff": lambda m: [roll("Right", [(0, 0, 1.10), (0, 0, -0.62)], 0.022, 0.080, 0.26, m, 6)],
    "fists": lambda m: [roll("Right", [(0.0, 0.03, 0), (0.0, -0.46, 0)], 0.021, 0.050, 0.26, m, 7, 70), roll("Left", [(0.0, 0.03, 0), (0.0, -0.46, 0)], 0.021, 0.050, 0.26, m, 8, 70)],
}
os.makedirs(OUT, exist_ok=True)
for kind, build in KINDS.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build(material() if kind == "sword" else bpy.data.materials.new("JointPaper"))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "joint_%s.glb" % kind), export_format="GLB", export_yup=True, export_tangents=True, export_animations=False, export_materials="PLACEHOLDER")
print("JOINTS DONE")
