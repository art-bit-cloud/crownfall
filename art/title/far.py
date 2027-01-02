"""The kingdom seen from the title: pictures in layers, with transparent edges, made of the models of the game. No credits.

Blender looks along +Y from the same place and with the same lens as the camera of scenes/title/title_scene.gd.
Usage: blender -b --factory-startup --python art/title/far.py -- <folder> <layer ...> [small]
Layers: range, fort_0, fort_1, fort_2, bridge, near.   Then: python art/title/haze.py <folder>
"""
import bpy, math, os, random, sys
import numpy as np
from mathutils import Matrix, Vector, noise

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
MAP = os.path.join(ROOT, 'assets', 'models', 'map')
ARGS = sys.argv[sys.argv.index('--') + 1:]
FOLDER, LAYERS = ARGS[0], [a for a in ARGS[1:] if a != 'small']
SMALL = 'small' in ARGS
# the lens: 40 degrees of height, the horizon at 45 % of the picture. A layer is larger than the picture on all sides.
HALF = math.tan(math.radians(20.0))
EYE = 3.2
TALL, WIDE = 1.10, 2.62
SIZE = (4608, round(4608 * TALL / WIDE))


def at(x, y, far):
    """The place that is seen at x, y of a 16:9 picture (0 to 1, from above), this far away."""
    return Vector(((x - 0.5) * 2 * HALF * 16 / 9 * far, far, EYE + (0.45 - y) * 2 * HALF * far))


def fbm(x, y, octaves=6, ridged=False, seed=0.0):
    total, size, high = 0.0, 1.0, 1.0
    for _ in range(octaves):
        n = noise.noise(Vector((x * size + seed, y * size - seed, seed * 1.7)))
        total += (1.0 - abs(n) * 2.0 if ridged else n) * high
        size *= 2.03
        high *= 0.5
    return total


# ---------------------------------------------------------------- materials
def nodes_of(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    return m, m.node_tree, next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')


def image(tree, file, scale, color=True):
    """An image of the game laid from three sides."""
    place = tree.nodes.new('ShaderNodeTexCoord')
    size = tree.nodes.new('ShaderNodeMapping')
    size.inputs['Scale'].default_value = (scale,) * 3
    tex = tree.nodes.new('ShaderNodeTexImage')
    tex.image = bpy.data.images.load(os.path.join(MAP, file), check_existing=True)
    if not color:
        tex.image.colorspace_settings.name = 'Non-Color'
    tex.projection, tex.projection_blend = 'BOX', 0.4
    tree.links.new(place.outputs['Object'], size.inputs[0])
    tree.links.new(size.outputs[0], tex.inputs[0])
    return tex.outputs[0]


def graded(tree, color, tint, sat=0.35, value=1.0):
    hue = tree.nodes.new('ShaderNodeHueSaturation')
    hue.inputs['Saturation'].default_value, hue.inputs['Value'].default_value = sat, value
    mul = tree.nodes.new('ShaderNodeMix')
    mul.data_type, mul.blend_type = 'RGBA', 'MULTIPLY'
    mul.inputs[0].default_value = 1.0
    sockets = [s for s in mul.inputs if s.type == 'RGBA']
    tree.links.new(color, hue.inputs['Color'])
    tree.links.new(hue.outputs[0], sockets[0])
    sockets[1].default_value = (*tint, 1)
    return next(s for s in mul.outputs if s.type == 'RGBA')


def land_material(scale, snow=None, forest=(0.020, 0.030, 0.024)):
    m, tree, skin = nodes_of('land')
    new, link = tree.nodes.new, tree.links.new
    rock = graded(tree, image(tree, 'rock_face_01_rock_face_01_diff_1k.jpg', scale), (0.55, 0.60, 0.68), 0.2, 1.0)
    large = graded(tree, image(tree, 'rock_face_02_rock_face_02_diff_1k.jpg', scale * 0.17), (1.5, 1.5, 1.5), 0.0, 1.3)
    both = new('ShaderNodeMix'); both.data_type, both.blend_type = 'RGBA', 'MULTIPLY'; both.inputs[0].default_value = 0.8
    inn = [s for s in both.inputs if s.type == 'RGBA']
    link(rock, inn[0]); link(large, inn[1])
    stone = next(s for s in both.outputs if s.type == 'RGBA')
    form = new('ShaderNodeNewGeometry'); split = new('ShaderNodeSeparateXYZ'); link(form.outputs['Normal'], split.inputs[0])
    spot = new('ShaderNodeTexNoise'); spot.inputs['Scale'].default_value = 0.05; spot.inputs['Detail'].default_value = 8
    link(form.outputs['Position'], spot.inputs['Vector'])
    flat = new('ShaderNodeMath'); flat.operation = 'MULTIPLY_ADD'; flat.inputs[1].default_value = 0.55
    link(spot.outputs[0], flat.inputs[0]); link(split.outputs[2], flat.inputs[2])
    cover = new('ShaderNodeMapRange'); cover.inputs[1].default_value, cover.inputs[2].default_value = 0.92, 1.12
    link(flat.outputs[0], cover.inputs[0])
    mix = new('ShaderNodeMix'); mix.data_type = 'RGBA'
    inn = [s for s in mix.inputs if s.type == 'RGBA']
    link(cover.outputs[0], mix.inputs[0]); link(stone, inn[0])
    inn[1].default_value = (*((0.60, 0.68, 0.80) if snow else forest), 1)
    last = next(s for s in mix.outputs if s.type == 'RGBA')
    if snow:
        # snow only above, broken by the slopes
        place = new('ShaderNodeSeparateXYZ'); link(form.outputs['Position'], place.inputs[0])
        high = new('ShaderNodeMapRange'); high.inputs[1].default_value, high.inputs[2].default_value = snow
        link(place.outputs[2], high.inputs[0])
        both = new('ShaderNodeMath'); both.operation = 'MULTIPLY'
        cover.inputs[1].default_value, cover.inputs[2].default_value = 0.80, 1.0
        link(cover.outputs[0], both.inputs[0]); link(high.outputs[0], both.inputs[1]); link(both.outputs[0], mix.inputs[0])
    link(last, skin.inputs['Base Color'])
    bump = new('ShaderNodeBump'); bump.inputs['Distance'].default_value = 0.9 / scale * 0.05; bump.inputs['Strength'].default_value = 0.8
    link(stone, bump.inputs['Height']); link(bump.outputs[0], skin.inputs['Normal'])
    skin.inputs['Roughness'].default_value = 0.9
    return m


def wall_material():
    m, tree, skin = nodes_of('masonry')
    file = next(f for f in os.listdir(MAP) if f.startswith('court_wall_Color') and f.endswith('.jpg'))
    tree.links.new(graded(tree, image(tree, 'rock_face_02_rock_face_02_diff_1k.jpg', 0.09), (0.74, 0.78, 0.86), 0.12, 1.3), skin.inputs['Base Color'])
    skin.inputs['Roughness'].default_value = 0.85
    return m


def plain(name, color, glow=0.0):
    m, tree, skin = nodes_of(name)
    skin.inputs['Base Color'].default_value = (*color, 1)
    skin.inputs['Roughness'].default_value = 0.9
    if glow:
        skin.inputs['Emission Color'].default_value = (*color, 1)
        skin.inputs['Emission Strength'].default_value = glow
    return m


# ---------------------------------------------------------------- pieces
def mesh_of(name, verts, faces, materials, which=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    for m in materials:
        me.materials.append(m)
    if which:
        me.polygons.foreach_set('material_index', which)
    me.update()
    return me


def put(me, matrix=Matrix()):
    o = bpy.data.objects.new(me.name, me)
    o.matrix_world = matrix
    bpy.context.scene.collection.objects.link(o)
    return o


def land(name, x0, x1, y0, y1, step, height, material):
    nx, ny = int((x1 - x0) / step) + 1, int((y1 - y0) / step) + 1
    verts = [(x0 + i * step, y0 + j * step, height(x0 + i * step, y0 + j * step)) for j in range(ny) for i in range(nx)]
    faces = [(j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i) for j in range(ny - 1) for i in range(nx - 1)]
    me = mesh_of(name, verts, faces, [material])
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    return put(me)


def pine_mesh(seed, material):
    """Branches in rings that hang down, each one a few blades."""
    pick = random.Random(seed)
    verts, faces = [], []

    def blade(a, b, wide):
        side = (b - a).cross(Vector((0, 0, 1))).normalized() * wide
        n = len(verts)
        mid = a.lerp(b, 0.45)
        verts.extend([a, mid + side, b, mid - side])
        faces.append((n, n + 1, n + 2, n + 3))
    for k in range(3):
        a = k * math.tau / 3
        n = len(verts)
        verts.extend([Vector((math.cos(a) * .018, math.sin(a) * .018, 0)), Vector((math.cos(a + 2.1) * .018, math.sin(a + 2.1) * .018, 0)), Vector((0, 0, 1))])
        faces.append((n, n + 1, n + 2))
    z = 0.10
    while z < 0.985:
        reach = 0.19 * (1 - z) ** 0.85 * pick.uniform(0.75, 1.15) + 0.008
        for _ in range(9 if z < 0.8 else 6):
            if pick.random() < 0.12:
                continue
            a = pick.uniform(0, math.tau)
            r = reach * pick.uniform(0.65, 1.15)
            root = Vector((0, 0, z + pick.uniform(-.01, .01)))
            tip = Vector((math.cos(a) * r, math.sin(a) * r, root.z - r * pick.uniform(0.25, 0.6)))
            blade(root, tip, r * 0.16)
            for side in (-1, 1):
                for part in (0.45, 0.7):
                    start = root.lerp(tip, part)
                    b = a + side * 0.75
                    blade(start, start + Vector((math.cos(b), math.sin(b), -0.45)) * r * 0.42, r * 0.07)
        z += 0.026 + 0.02 * (1 - z)
    return mesh_of('pine%d' % seed, verts, faces, [material])


def forest(pines, height, x0, x1, y0, y1, count, tall, seed, where=None):
    pick = random.Random(seed)
    for _ in range(count):
        x, y = pick.uniform(x0, x1), pick.uniform(y0, y1)
        z = height(x, y)
        e = 2.0
        slope = math.hypot(height(x + e, y) - z, height(x, y + e) - z) / e
        if slope > 1.7 or fbm(x / 60, y / 60, 3, seed=seed) < -0.16 or (where and not where(x, y, z)):
            continue
        s = tall * pick.uniform(0.55, 1.15)
        put(pick.choice(pines), Matrix.Translation((x, y, z - s * 0.04)) @ Matrix.Rotation(pick.uniform(0, math.tau), 4, 'Z') @ Matrix.Rotation(pick.uniform(-.05, .05), 4, 'X') @ Matrix.Diagonal((s * pick.uniform(.85, 1.1), s, s, 1)))


def tower_mesh(name, wide, tall, sides, spire, stone, roof, light, pick, broken=0.0):
    """A gothic tower: body with ledges, battlements, lit slits, and a spire with four small ones. broken: the share that fell."""
    verts, faces, which = [], [], []

    def ring(r, z, turn=0.0, cx=0.0, cy=0.0, n=sides, rough=0.0):
        start = len(verts)
        for k in range(n):
            a = turn + math.tau * (k + 0.5) / n
            verts.append((cx + math.cos(a) * r, cy + math.sin(a) * r, z + (pick.uniform(-rough, rough) if rough else 0)))
        return start

    def skin(a, b, n=sides, kind=0):
        for k in range(n):
            faces.append((a + k, a + (k + 1) % n, b + (k + 1) % n, b + k))
            which.append(kind)

    def cap(a, n=sides, kind=0):
        faces.append(tuple(a + k for k in range(n)))
        which.append(kind)

    def box(c, half, kind=0):
        n = len(verts)
        for z in (-1, 1):
            for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                verts.append((c[0] + x * half[0], c[1] + y * half[1], c[2] + z * half[2]))
        for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
            faces.append(tuple(n + i for i in f)); which.append(kind)
    top = tall * (1.0 - broken)
    last = ring(wide * 0.62, -tall * 0.25)
    for z, r in ((0.0, .58), (.06, .55), (.061, .5), (.42, .48), (.421, .53), (.45, .53), (.451, .47), (.80, .45), (.801, .52), (.84, .56), (.90, .56)):
        if z * tall > top:
            break
        new = ring(r * wide, z * tall)
        skin(last, new)
        last = new
    if broken:
        new = ring(wide * 0.45, top, rough=wide * 0.35)
        skin(last, new)
        inner = ring(wide * 0.30, top - wide * 0.5)
        skin(new, inner); cap(inner)
    else:
        cap(last)
        for k in range(sides * 2):
            a = math.tau * k / (sides * 2)
            box((math.cos(a) * wide * .50, math.sin(a) * wide * .50, tall * .925), (wide * .06, wide * .06, tall * .03))
        base = ring(wide * 0.42, tall * 0.90)
        mid = ring(wide * 0.20, tall * 0.90 + spire * 0.45)
        tip = ring(wide * 0.012, tall * 0.90 + spire)
        skin(base, mid, kind=1); skin(mid, tip, kind=1)
        for k in range(4):
            a = math.tau * (k + 0.5) / 4
            cx, cy = math.cos(a) * wide * .48, math.sin(a) * wide * .48
            low = ring(wide * .09, tall * .84, 0, cx, cy, 5); high = ring(wide * .09, tall * .98, 0, cx, cy, 5); end = ring(.01, tall * .98 + spire * .30, 0, cx, cy, 5)
            skin(low, high, 5); skin(high, end, 5, 1)
    # slits on the side of the camera
    for z in np.arange(0.14, 0.78, 0.13):
        if z * tall > top - wide * 0.4:
            continue
        for off in (-.16, .16) if wide > 14 else (0.0,):
            lit = pick.random() < (0.34 if not broken else 0.10)
            box((off * wide, -wide * 0.47, z * tall), (wide * .030, wide * .06, tall * .020), 2 if lit else 3)
    return mesh_of(name, verts, faces, [stone, roof, light, DARK], which)


def model(file):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MAP, file))
    bpy.context.view_layer.update()
    made = []
    for o in [o for o in bpy.data.objects if o not in before]:
        if o.type == 'MESH':
            o.data.transform(o.matrix_world)
            made.append(o.data)
        bpy.data.objects.remove(o)
    return made


def grey_castle(meshes, light):
    """Its own image is blue and dark: here it is the stone of the towers, and its windows burn."""
    for me in meshes:
        for m in me.materials:
            tree = m.node_tree
            skin = next(n for n in tree.nodes if n.type == 'BSDF_PRINCIPLED')
            link = skin.inputs['Base Color'].links
            if not link:
                continue
            source = link[0].from_socket
            tree.links.new(graded(tree, source, (0.80, 0.80, 0.84), 0.16, 1.05), skin.inputs['Base Color'])
            # what is warm in the image is a window
            part = tree.nodes.new('ShaderNodeSeparateColor')
            tree.links.new(source, part.inputs[0])
            warm = tree.nodes.new('ShaderNodeMath'); warm.operation = 'SUBTRACT'
            tree.links.new(part.outputs[0], warm.inputs[0]); tree.links.new(part.outputs[2], warm.inputs[1])
            glow = tree.nodes.new('ShaderNodeMapRange')
            glow.inputs[1].default_value, glow.inputs[2].default_value, glow.inputs[4].default_value = 0.03, 0.12, light
            tree.links.new(warm.outputs[0], glow.inputs[0])
            skin.inputs['Emission Color'].default_value = (1.0, 0.50, 0.16, 1)
            tree.links.new(glow.outputs[0], skin.inputs['Emission Strength'])
            skin.inputs['Metallic'].default_value = 0.0


def ruined(meshes, cut, rough, seed):
    """Everything over cut(x) falls, along a broken line."""
    import bmesh
    made = []
    for me in meshes:
        me = me.copy()
        bm = bmesh.new(); bm.from_mesh(me)
        gone = [v for v in bm.verts if v.co.z > cut(v.co.x) + fbm(v.co.x / 5, v.co.y / 5, 4, seed=seed) * rough]
        bmesh.ops.delete(bm, geom=gone, context='VERTS')
        bm.to_mesh(me); bm.free()
        made.append(me)
    return made


# ---------------------------------------------------------------- layers
def crag(x, y, size, seed=0.0):
    """Sharp edges with gullies between them, from 0 to about 1: each finer step is stronger where the last one was high."""
    bx, by = fbm(x / size * .6, y / size * .6, 3, seed=seed + 9) * .55, fbm(x / size * .6, y / size * .6, 3, seed=seed + 31) * .55
    px, py, total, high, left = x / size + bx, y / size + by, 0.0, 0.55, 1.0
    for _ in range(7):
        n = 1.0 - abs(noise.noise(Vector((px + seed, py - seed, seed * 1.3)))) * 2.0
        n = max(n, 0.0) ** 2 * left
        total += n * high
        left = min(1.0, n * 1.8)
        px, py, high = px * 2.07, py * 2.07, high * 0.52
    # the sharpest tops are worn down
    return total - 0.55 * max(0.0, total - 0.62)


def bell(x, y, cx, cy, rx, ry, turn=0.0):
    dx, dy = x - cx, y - cy
    dx, dy = dx * math.cos(turn) + dy * math.sin(turn), -dx * math.sin(turn) + dy * math.cos(turn)
    return math.exp(-((dx / rx) ** 2 + (dy / ry) ** 2))


def far_range():
    peaks = [(at(0.485, 0.300, 3200), 620, 1.0), (at(0.57, 0.345, 3600), 520, 1.0), (at(0.645, 0.350, 3400), 500, 1.0), (at(0.935, 0.215, 3100), 560, 1.05),
             (at(1.03, 0.27, 3400), 600, 1.0), (at(0.86, 0.33, 3700), 520, 1.0), (at(0.30, 0.29, 3500), 700, 1.0), (at(0.12, 0.26, 3300), 650, 1.0), (at(1.22, 0.25, 3400), 700, 1.0), (at(0.40, 0.36, 3000), 420, 1.0), (at(0.74, 0.34, 3800), 600, 1.0)]
    low = -260.0

    def height(x, y):
        bend = fbm(x / 500, y / 500, 3, seed=3) * 130
        total = 0.0
        for p, r, k in peaks:
            d = math.hypot(x + bend - p.x, y - p.y) / r
            if d < 1.6:
                total = max(total, (p.z - low) * max(0.0, 1 - d * 0.80) ** 1.1)
        rough = crag(x, y, 560, 23)
        return low + total * (0.74 + 0.36 * rough) + rough * 60 - 30
    land('range', -3700, 4100, 2300, 4300, 11 if not SMALL else 26, height, land_material(0.012, (40, 190)))


def fort_height(x, y):
    top = at(0.79, 0.385, 900)
    h = -230.0
    h += 262 * bell(x, y, top.x + 6, 930, 120, 150) ** 0.72
    h += 190 * bell(x, y, top.x + 170, 960, 140, 130, 0.2)
    h += 158 * bell(x, y, top.x - 170, 920, 130, 110, 0.25)
    h += 130 * bell(x, y, top.x - 370, 880, 180, 90, 0.18)
    h += 200 * bell(x, y, top.x + 430, 1000, 240, 180)
    share = max(0.0, min(1.0, (h + 230) / 230))
    h += (crag(x, y, 150, 11) - 0.42) * (30 + 62 * share) + (crag(x, y, 36, 4) - 0.4) * 13 + fbm(x / 9, y / 9, 3) * 1.6
    # the castle stands on the top: nothing around it is higher, and under it the rock is cut
    d = math.hypot((x - top.x) / 1.5, (y - 905) / 1.1) / 62
    k = max(0.0, min(1.0, 1.75 - d))
    k = k * k * (3 - 2 * k)
    h = h + (top.z - 4 - h) * k
    return min(h, top.z - 6 + max(0.0, d - 1.0) * 16 if d < 4 else h)


def fort(state):
    pick = random.Random(21)
    top = at(0.79, 0.385, 900)
    ground = land('hill', top.x - 760, top.x + 900, 640, 1180, 3.2 if not SMALL else 8, fort_height, land_material(0.030))
    pines = [pine_mesh(s, PINE) for s in range(5)]
    forest(pines, fort_height, top.x - 720, top.x + 860, 650, 960, 16000, 14, 7, lambda x, y, z: z < top.z - 44)
    castle = model('court_castle.glb')
    grey_castle(castle, [5.0, 3.5, 1.5][state])
    turn = Matrix.Rotation(0.32, 4, 'Z')
    places = [(Vector((top.x, 905, top.z - 7)), 2.75, turn, 0), (Vector((top.x + 96, 925, top.z - 26)), 1.35, Matrix.Rotation(-0.35, 4, 'Z'), 1), (Vector((top.x - 104, 900, top.z - 40)), 1.3, Matrix.Rotation(0.75, 4, 'Z'), 2)]
    for where, size, spin, k in places:
        parts = castle
        if state == 1 and k != 1:
            parts = ruined(castle, (lambda x: 47 + x * 0.55) if k == 0 else (lambda x: 30 - x * 0.5), 6, k + 2)
        if state == 2:
            parts = ruined(castle, [(lambda x: 30 + x * 0.55), (lambda x: 24 + x * 0.7), (lambda x: 20 - x * 0.45)][k], 11, k + 5)
        for me in parts:
            put(me, Matrix.Translation(where) @ spin @ Matrix.Scale(size, 4))
    # towers down the ridges, joined by walls with small lights
    spots = []
    for x, tall, wide, y in [(-.050, 50, 15, 850), (.062, 54, 15, 858), (.018, 34, 13, 822), (-.058, 56, 15, 866), (-.085, 78, 17, 860), (-.102, 44, 13, 852), (-.128, 36, 12, 846), (.084, 66, 16, 905), (.100, 82, 18, 900), (.118, 46, 14, 880),
                             (.145, 60, 15, 905), (.170, 42, 13, 890), (.205, 52, 15, 915), (.235, 38, 12, 905), (-.155, 30, 11, 838), (-.045, 36, 12, 815), (.052, 34, 12, 820), (.012, 30, 11, 800), (.090, 30, 11, 828), (.27, 44, 14, 920), (.31, 34, 12, 930)]:
        px = top.x + x * 2 * HALF * 16 / 9 * 900
        spots.append((px, y, tall, wide))
    for i, (x, y, tall, wide) in enumerate(spots):
        lost = 0.0
        if state >= 1 and i in (2, 5, 9, 13):
            lost = pick.uniform(0.35, 0.55)
        if state == 2 and i not in (4, 8, 12):
            lost = pick.uniform(0.25, 0.7)
        me = tower_mesh('tower', wide, tall, 8 if i % 3 else 6, tall * 0.62, STONE, ROOF, LIGHT, random.Random(i), lost)
        put(me, Matrix.Translation((x, y, fort_height(x, y) + 2)) @ Matrix.Rotation(pick.uniform(-.3, .3), 4, 'Z'))
    line = sorted(s for s in spots)
    for a, b in zip(line, line[1:]):
        if state == 2 and pick.random() < 0.45 or b[0] - a[0] > 75:
            continue
        wall(a, b, pick, 0.30 if state < 2 else 0.05)
    # houses on the slopes
    for _ in range(330):
        x, y = top.x + pick.gauss(35, 120), pick.uniform(790, 900)
        z = fort_height(x, y)
        if z < top.z - 95 or z > top.z - 6:
            continue
        if state and pick.random() < state * 0.25:
            continue
        house(x, y, z, pick, 0.55 if state < 2 else 0.15)


def wall(a, b, pick, lit):
    """From one tower to the next, following the ground."""
    verts, faces, which = [], [], []
    n = max(2, int((b[0] - a[0]) / 3.0))
    for k in range(n + 1):
        x, y = a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n
        z = fort_height(x, y)
        high = z + 15 + (1.8 if k % 2 else 0)
        verts += [(x, y - 2, z - 14), (x, y - 2, high), (x, y + 2, high), (x, y + 2, z - 14)]
        if k:
            i = len(verts) - 8
            for q in range(3):
                faces.append((i + q, i + 4 + q, i + 5 + q, i + 1 + q)); which.append(0)
            if pick.random() < lit:
                m = len(verts)
                verts += [(x - .7, y - 2.3, z + 7), (x + .1, y - 2.3, z + 7), (x + .1, y - 2.3, z + 9), (x - .7, y - 2.3, z + 9)]
                faces.append((m, m + 1, m + 2, m + 3)); which.append(1)
                # the next piece starts again from the wall
                verts += verts[m - 4:m]
    put(mesh_of('wall', verts, faces, [STONE, LIGHT], which))


def house(x, y, z, pick, lit):
    w, d, h = pick.uniform(3, 6), pick.uniform(3, 6), pick.uniform(4, 10)
    r = pick.uniform(3, 7)
    v = [(-w, -d, -6), (w, -d, -6), (w, d, -6), (-w, d, -6), (-w, -d, h), (w, -d, h), (w, d, h), (-w, d, h), (0, -d, h + r), (0, d, h + r)]
    f = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 8), (6, 7, 9), (5, 6, 9, 8), (7, 4, 8, 9)]
    which = [0, 0, 0, 0, 0, 0, 1, 1]
    if pick.random() < lit:
        for _ in range(pick.randint(1, 2)):
            n = len(v)
            cx, cz = pick.uniform(-w * .6, w * .6), pick.uniform(1, h - 1)
            v += [(cx - .55, -d - .2, cz - .8), (cx + .55, -d - .2, cz - .8), (cx + .55, -d - .2, cz + .8), (cx - .55, -d - .2, cz + .8)]
            f.append((n, n + 1, n + 2, n + 3)); which.append(2)
    put(mesh_of('house', v, f, [STONE, ROOF, LIGHT], which), Matrix.Translation((x, y, z)) @ Matrix.Rotation(pick.uniform(-.6, .6), 4, 'Z'))


def bridge_height(x, y):
    h = -75.0
    a, b, c = at(0.40, 0.495, 430), at(0.74, 0.50, 470), at(0.92, 0.49, 520)
    h += (a.z + 75) * bell(x, y, a.x - 20, 440, 62, 70) ** 0.8
    h += (b.z + 75) * bell(x, y, b.x + 20, 485, 60, 80) ** 0.8
    h += (c.z + 78) * bell(x, y, c.x + 40, 560, 130, 110) ** 0.8
    h += 50 * bell(x, y, -260, 470, 170, 90)
    share = max(0.0, min(1.0, (h + 75) / 70))
    return h + (crag(x, y, 62, 2) - 0.42) * (10 + 16 * share) + (crag(x, y, 17, 7) - .4) * 5 + fbm(x / 4, y / 4, 3) * .7


def viaduct(a, b, tall, arch, fallen, seed, thick=7.0):
    """Arches from a to b. fallen: shares of the way where it is broken, as (from, to)."""
    import bmesh
    way = (b - a); long = way.length; n = max(1, round(long / arch)); step = long / n
    bm = bmesh.new()

    def prism(points):
        front = [bm.verts.new((p[0], -thick / 2, p[1])) for p in points]
        back = [bm.verts.new((p[0], thick / 2, p[1])) for p in points]
        bm.faces.new(front); bm.faces.new(back[::-1])
        m = len(points)
        for i in range(m):
            bm.faces.new((front[i], back[i], back[(i + 1) % m], front[(i + 1) % m]))
    pier = step * 0.15
    for i in range(n):
        x0, x1 = i * step, (i + 1) * step
        mid, r = (x0 + x1) / 2, step / 2 - pier
        # many thin slices between the curve of the arch and the road
        cuts = 22
        for k in range(cuts):
            p, q = x0 + pier + 2 * r * k / cuts, x0 + pier + 2 * r * (k + 1) / cuts
            zp, zq = (-4.5 - r * 1.15 + 1.15 * math.sqrt(max(0, r * r - (v - mid) ** 2)) for v in (p, q))
            prism([(p, zp), (q, zq), (q, 0), (p, 0)])
        for s, e in ((x0, x0 + pier), (x1 - pier, x1)):
            for z in np.arange(0, tall, 4.0):
                wide = z / tall * 0.5
                prism([(s - wide, -z - 4.0), (e + wide, -z - 4.0), (e + wide, -z), (s - wide, -z)])
        for k in range(8):
            p = x0 + step * k / 8
            prism([(p, 0), (p + step / 8, 0), (p + step / 8, 1.6 + (1.0 if k % 2 else 0)), (p, 1.6 + (1.0 if k % 2 else 0))])
        prism([(x0, -1.6), (x1, -1.6), (x1, -0.9), (x0, -0.9)])
    gone = []
    for face in bm.faces:
        c = face.calc_center_median()
        bend = fbm(c.x / 5, c.z / 5, 4, seed=seed) * 4.5
        for s, e in fallen:
            if s * long < c.x + bend < e * long and not (c.z < -tall * 0.45 + bend * 4 and (c.x % step < pier or c.x % step > step - pier)):
                gone.append(face); break
    bmesh.ops.delete(bm, geom=gone, context='FACES')
    me = bpy.data.meshes.new('viaduct'); bm.to_mesh(me); bm.free(); me.materials.append(STONE)
    put(me, Matrix.Translation(a) @ Matrix.Rotation(math.atan2(way.y, way.x), 4, 'Z'))


def bridges():
    land('hills', -560, 620, 330, 700, 2.0 if not SMALL else 5, bridge_height, land_material(0.05))
    viaduct(at(0.385, 0.487, 440), at(0.665, 0.487, 470), 62, 21, [(0.60, 0.83)], 4)
    viaduct(at(0.66, 0.462, 490), at(0.80, 0.445, 560), 60, 21, [], 6)
    viaduct(at(0.10, 0.50, 430), at(0.34, 0.49, 440), 55, 21, [(0.3, 0.5)], 9)
    pick = random.Random(5)
    for x, y, far, tall, wide, lost in [(.432, .505, 436, 24, 8, .0), (.455, .50, 441, 18, 7, .4), (.552, .475, 452, 26, 8, 0), (.735, .47, 505, 26, 8, 0), (.765, .46, 530, 34, 9, .3), (.70, .47, 500, 18, 7, .5), (.90, .46, 540, 40, 10, 0), (.93, .47, 545, 28, 9, .4)]:
        p = at(x, y, far)
        put(tower_mesh('tower', wide, tall, 6, tall * .6, STONE, ROOF, LIGHT, random.Random(int(x * 1000)), lost), Matrix.Translation((p.x, far - 2, max(bridge_height(p.x, far), p.z - 8))))
    for arch in model('arch.glb'):
        for x, y, far, s in [(.442, .50, 430, 2.4), (.60, .485, 440, 0)]:
            if s:
                p = at(x, y, far)
                put(arch, Matrix.Translation(p) @ Matrix.Rotation(.3, 4, 'Z') @ Matrix.Scale(s, 4))
    pines = [pine_mesh(s, PINE) for s in range(5)]
    forest(pines, bridge_height, -540, 600, 340, 640, 17000, 11, 3, lambda x, y, z: z > -66)


def near_height(x, y):
    a, b, c = at(0.43, 0.60, 170), at(1.03, 0.60, 230), at(0.80, 0.66, 260)
    h = -95.0
    h += (a.z + 92) * bell(x, y, a.x - 38, 175, 46, 60) ** 0.8
    h += (b.z + 92) * bell(x, y, b.x + 30, 235, 70, 60) ** 0.7
    h += (c.z + 92) * bell(x, y, c.x + 18, 275, 46, 40, 0.3) ** 0.8
    h += 76 * bell(x, y, at(1.02, .8, 130).x + 12, 130, 42, 46) ** 0.8
    share = max(0.0, min(1.0, (h + 95) / 80))
    return h + (crag(x, y, 46, 8) - 0.42) * (9 + 9 * share) + (crag(x, y, 13, 6) - .4) * 4 + fbm(x / 2.5, y / 2.5, 3) * .5


def near_hills():
    land('hills', -330, 400, 70, 380, 1.2 if not SMALL else 3, near_height, land_material(0.10))
    pines = [pine_mesh(s, PINE) for s in range(6)]
    forest(pines, near_height, -320, 390, 80, 350, 13000, 10, 9, lambda x, y, z: z > -84)
    for arch in model('arch.glb'):
        for x, far, s in [(.735, 268, 1.7), (.758, 274, 1.9)]:
            p = at(x, .6, far)
            put(arch, Matrix.Translation((p.x, far, near_height(p.x, far) - 1)) @ Matrix.Rotation(.5 if s > 1.8 else -.2, 4, 'Z') @ Matrix.Scale(s, 4))
    put(tower_mesh('tower', 6, 17, 6, 9, STONE, ROOF, LIGHT, random.Random(3), .35), Matrix.Translation((at(.69, .6, 262).x, 262, near_height(at(.69, .6, 262).x, 262))))


def stage():
    global STONE, ROOF, LIGHT, DARK, PINE
    bpy.ops.wm.read_factory_settings(use_empty=True)
    STONE, ROOF = wall_material(), plain('roof', (0.035, 0.045, 0.062))
    LIGHT, DARK, PINE = plain('light', (1.0, 0.47, 0.14), 7.0), plain('dark', (0.006, 0.007, 0.010)), plain('pine', (0.016, 0.026, 0.021))
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    prefs = bpy.context.preferences.addons['cycles'].preferences
    for kind in ('OPTIX', 'CUDA'):
        try:
            prefs.compute_device_type = kind
            prefs.get_devices()
            for d in prefs.devices:
                d.use = d.type == kind
            sc.cycles.device = 'GPU'
            break
        except TypeError:
            continue
    sc.cycles.samples = 24 if SMALL else 160
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 4
    sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y = SIZE
    sc.render.resolution_percentage = 33 if SMALL else 100
    sc.view_settings.view_transform = 'Raw'
    cam = bpy.data.objects.new('eye', bpy.data.cameras.new('eye'))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.sensor_fit = 'HORIZONTAL'
    cam.data.angle_x = 2 * math.atan(HALF * WIDE)
    cam.data.clip_end = 9000
    # level, so that the layer stands upright: the horizon of the game is moved by the shift
    cam.data.shift_y = -0.05 * 1.0 / WIDE
    cam.location, cam.rotation_euler = (0, 0, EYE), (math.pi / 2, 0, 0)
    world = bpy.data.worlds.new('sky'); sc.world = world; world.use_nodes = True
    tree = world.node_tree
    back = next(n for n in tree.nodes if n.type == 'BACKGROUND')
    way, ramp = tree.nodes.new('ShaderNodeTexCoord'), tree.nodes.new('ShaderNodeValToRGB')
    part = tree.nodes.new('ShaderNodeSeparateXYZ')
    tree.links.new(way.outputs['Generated'], part.inputs[0]); tree.links.new(part.outputs[2], ramp.inputs[0]); tree.links.new(ramp.outputs[0], back.inputs[0])
    ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = (0.20, 0.29, 0.42, 1), (0.10, 0.15, 0.23, 1)
    back.inputs[1].default_value = 1.0
    # the light comes through the clouds, behind the castle and to the left
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN'))
    sun.data.energy, sun.data.color, sun.data.angle = 2.6, (1.0, 0.86, 0.68), math.radians(6)
    sun.rotation_euler = Vector((-0.50, 0.42, 0.62)).to_track_quat('Z', 'Y').to_euler()
    sc.collection.objects.link(sun)
    side = bpy.data.objects.new('side', bpy.data.lights.new('side', 'SUN'))
    side.data.energy, side.data.color, side.data.angle = 0.9, (0.62, 0.78, 1.0), math.radians(25)
    side.rotation_euler = Vector((-0.85, -0.30, 0.55)).to_track_quat('Z', 'Y').to_euler()
    sc.collection.objects.link(side)
    sc.view_layers[0].use_pass_position = True
    sc.render.image_settings.media_type = 'MULTI_LAYER_IMAGE'
    sc.render.image_settings.file_format = 'OPEN_EXR_MULTILAYER'
    sc.render.image_settings.color_depth = '16'


if __name__ == '__main__':
    os.makedirs(FOLDER, exist_ok=True)
    for layer in LAYERS:
        stage()
        if layer == 'range': far_range()
        elif layer.startswith('fort'): fort(int(layer[-1]))
        elif layer == 'bridge': bridges()
        elif layer == 'near': near_hills()
        bpy.context.scene.render.filepath = os.path.join(os.path.abspath(FOLDER), layer + '.exr')
        bpy.ops.render.render(write_still=True)
        print('LAYER', layer, bpy.context.scene.cycles.device)
