"""Trees, grass, bridge, stairs, fence, banner and tent made for the kingdom, in assets/models/map.
The material names (bark, needles, grass, stone, iron, cloth, canvas, wood) are replaced by the ones of the game in tools/build_map.gd.
Usage: blender --background --factory-startup --python art/map/nature.py"""
import math
import os
import random
import sys
import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "assets", "models", "map")


class Shape:
    def __init__(self, name):
        self.name, self.verts, self.faces, self.uvs, self.mats, self.names, self.smooth = name, [], [], [], [], [], []

    def add(self, verts, faces, uvs, mat, smooth=True):
        """uvs: one for each vertex."""
        if mat not in self.names:
            self.names.append(mat)
        start = len(self.verts)
        self.verts += [tuple(v) for v in verts]
        for f in faces:
            self.faces.append([start + i for i in f])
            self.uvs += [uvs[i] for i in f]
            self.mats.append(self.names.index(mat))
            self.smooth.append(smooth)

    def tube(self, points, radii, mat, sides=8, tile=0.9, lumps=0.0, rng=None):
        """Tube along a line. The texture runs along it."""
        points = [Vector(p) for p in points]
        verts, uvs, faces = [], [], []
        side = None
        run = 0.0
        turns = max(1, round(math.tau * radii[0] / tile))
        for k, (p, r) in enumerate(zip(points, radii)):
            along = (points[min(k + 1, len(points) - 1)] - points[max(k - 1, 0)]).normalized()
            if side is None:
                side = along.orthogonal().normalized()
            side = (side - along * side.dot(along)).normalized()
            other = along.cross(side)
            run += (p - points[k - 1]).length if k else 0.0
            for i in range(sides + 1):
                a = math.tau * (i % sides) / sides
                q = r * (1 + (lumps * math.sin(a * 3 + k * 0.9) if lumps else 0))
                verts.append(p + (side * math.cos(a) + other * math.sin(a)) * q)
                uvs.append((turns * i / sides, run / tile))
        row = sides + 1
        for k in range(len(points) - 1):
            for i in range(sides):
                faces.append((k * row + i, k * row + i + 1, (k + 1) * row + i + 1, (k + 1) * row + i))
        self.add(verts, faces, uvs, mat)

    def block(self, center, size, mat="stone", rng=random, sag=0.02, bevel=0.035, turn=0.0):
        """Stone with worn edges, slightly crooked."""
        c = Vector(center)
        h = [s / 2 for s in size]
        b = min(bevel, min(h) * 0.45)
        rot = Matrix.Rotation(turn + rng.uniform(-sag, sag) * 0.5, 3, "Z") @ Matrix.Rotation(rng.uniform(-sag, sag) * 0.4, 3, "X")
        verts = []
        for z, inset in ((-h[2], b), (-h[2] + b, 0), (h[2] - b, 0), (h[2], b)):
            for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                for cx, cy in (((1, 0), (0, 1)) if x * y > 0 else ((0, 1), (1, 0))):
                    p = Vector((x * (h[0] - inset - b * cx), y * (h[1] - inset - b * cy), z))
                    p += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1) if abs(z) < h[2] else 0)) * sag * 0.5
                    verts.append(c + rot @ p)
        faces = [tuple(reversed(range(8))), tuple(range(24, 32))]
        for k in range(3):
            for i in range(8):
                faces.append((k * 8 + i, k * 8 + (i + 1) % 8, k * 8 + 8 + (i + 1) % 8, k * 8 + 8 + i))
        self.add(verts, faces, [(0, 0)] * len(verts), mat, False)

    def build(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.verts, [], self.faces)
        layer = mesh.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv", np.array(self.uvs, np.float32).reshape(-1))
        for n in self.names:
            mesh.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
        mesh.polygons.foreach_set("material_index", self.mats)
        mesh.polygons.foreach_set("use_smooth", self.smooth)
        mesh.update()
        o = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(o)
        return o


def save(name, shapes):
    objects = [s.build() for s in shapes]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
        print("PIECE %s/%s %d tri %.1f x %.1f x %.1f" % (name, o.name, sum(len(p.vertices) - 2 for p in o.data.polygons), *o.dimensions))
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), use_selection=True, export_yup=True, export_animations=False)
    for o in objects:
        bpy.data.objects.remove(o)


def wander(rng, start, way, length, steps, bend, lift):
    points, p, d = [Vector(start)], Vector(start), Vector(way).normalized()
    for _ in range(steps):
        d = (d + Vector((rng.gauss(0, bend), rng.gauss(0, bend), rng.gauss(0, bend) + lift))).normalized()
        p = p + d * length / steps
        points.append(p.copy())
    return points


def dead_tree(name, seed, height, width, lean, split):
    """Bare, twisted, with roots that hold the ground."""
    rng = random.Random(seed)
    s = Shape(name)
    trunk = wander(rng, (0, 0, -0.3), (lean, rng.uniform(-0.15, 0.15), 1), height * 0.62, 9, 0.16, 0.12)
    n = len(trunk)
    radii = [width * (1.0 - 0.55 * k / (n - 1)) * (1.45 if k == 0 else 1.0) for k in range(n)]
    s.tube(trunk, radii, "bark", 12, 1.3, 0.10)
    for k in range(6):
        a = math.tau * k / 6 + rng.uniform(-0.3, 0.3)
        out = Vector((math.cos(a), math.sin(a), 0))
        far = rng.uniform(1.5, 2.6) * width / 0.35
        s.tube([out * width * 0.3 + Vector((0, 0, 0.75)), out * width * 1.1 + Vector((0, 0, 0.30)), out * far * 0.55 + Vector((0, 0, 0.08)), out.lerp(Vector((-out.y, out.x, 0)), 0.3) * far + Vector((0, 0, -0.18))],
               [width * 0.42, width * 0.36, width * 0.22, width * 0.06], "bark", 7, 0.8)

    def branch(start, way, length, radius, level):
        steps = (7, 5, 4, 3)[level]
        line = wander(rng, start, way, length, steps, (0.24, 0.30, 0.34, 0.3)[level], (0.05, 0.06, 0.02, 0.0)[level])
        s.tube(line, [radius * (1 - 0.88 * k / steps) for k in range(steps + 1)], "bark", (8, 6, 4, 3)[level], 0.8)
        if level == 3:
            return
        for _ in range((5, 4, 3)[level]):
            k = rng.randint(max(1, steps // 3), steps)
            along = (line[k] - line[k - 1]).normalized()
            side = along.orthogonal()
            side.rotate(Matrix.Rotation(rng.uniform(0, math.tau), 3, along))
            branch(line[k], along * 0.75 + side.normalized() * rng.uniform(0.6, 1.0), length * rng.uniform(0.42, 0.62),
                   radius * (1 - 0.88 * k / steps) * 0.72 + 0.006, level + 1)

    for i in range(split):
        a = math.tau * i / split + rng.uniform(-0.5, 0.5)
        k = n - 1 - (i % 3)
        branch(trunk[k], (math.cos(a) * 0.9, math.sin(a) * 0.9, rng.uniform(0.35, 0.9)), height * rng.uniform(0.36, 0.52), radii[k] * 0.72, 0)
    return s


def conifer(name, seed, height, rows, dry):
    """Dark fir with drooping branches made of cards."""
    rng = random.Random(seed)
    s = Shape(name)
    lean = Vector((rng.uniform(-0.04, 0.04), rng.uniform(-0.04, 0.04), 1))
    axis = lambda t: lean * height * t
    s.tube([axis(t) - Vector((0, 0, 0.3 if t == 0 else 0)) for t in (0, 0.05, 0.3, 0.6, 0.85, 1.0)], [height * r for r in (0.026, 0.019, 0.015, 0.010, 0.005, 0.001)], "bark", 8, 1.0, 0.05)
    for r in range(rows):
        t = 0.16 + 0.82 * (r / (rows - 1)) ** 0.92
        reach = height * 0.30 * (1 - t) ** 0.8 * rng.uniform(0.85, 1.1) + 0.25
        count = max(4, round(8 * (1 - t) + 3.5))
        for i in range(count):
            if rng.random() < dry * (1.4 - t):
                continue
            a = math.tau * (i + rng.uniform(-0.3, 0.3)) / count + r * 1.1
            out, side = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
            length, w = reach * rng.uniform(0.75, 1.15), reach * rng.uniform(0.30, 0.38) + 0.10
            base = axis(t)
            drop = rng.uniform(0.28, 0.50)
            verts, uvs = [], []
            for k in range(4):
                u = k / 3
                mid = base + out * length * u + Vector((0, 0, (0.10 * u - drop * u * u) * length))
                fold = Vector((0, 0, -w * 0.38))
                verts += [mid - side * w + fold, mid, mid + side * w + fold]
                uvs += [(0, u), (0.5, u), (1, u)]
            faces = []
            for k in range(3):
                for c in range(2):
                    faces.append((k * 3 + c, k * 3 + c + 1, k * 3 + c + 4, k * 3 + c + 3))
            s.add(verts, faces, uvs, "needles")
    return s


def grass(name, seed, blades, height, spread):
    rng = random.Random(seed)
    s = Shape(name)
    for _ in range(blades):
        a, r = rng.uniform(0, math.tau), spread * math.sqrt(rng.random())
        root = Vector((math.cos(a) * r, math.sin(a) * r, -0.02))
        lean = Vector((math.cos(a), math.sin(a), 0)) * rng.uniform(0.15, 0.75)
        turn = rng.uniform(0, math.pi)
        side = Vector((math.cos(turn), math.sin(turn), 0)) * rng.uniform(0.010, 0.018)
        h = height * rng.uniform(0.55, 1.0)
        verts, uvs = [], []
        for u, w in ((0, 1.0), (0.5, 0.8)):
            p = root + Vector((0, 0, h * u)) + lean * h * u * u
            verts += [p - side * w, p + side * w]
            uvs += [(0, u), (1, u)]
        verts.append(root + Vector((0, 0, h * 0.92)) + lean * h)
        uvs.append((0.5, 1))
        s.add(verts, [(0, 1, 3, 2), (2, 3, 4)], uvs, "grass")
    return s


def bridge():
    """Along X, 17 m, deck on top at 0. Two piers go down into the chasm."""
    rng = random.Random(4)
    s = Shape("bridge")
    x = -8.5
    while x < 8.5:
        w = min(rng.uniform(0.85, 1.35), 8.5 - x)
        y = -3.6
        while y < 3.6:
            d = min(rng.uniform(0.9, 1.7), 3.6 - y)
            s.block((x + w / 2, y + d / 2, -0.19 + rng.uniform(-0.012, 0.006)), (w - 0.006, d - 0.006, 0.38), "stone", rng, 0.006, 0.022)
            y += d
        x += w
    s.block((0, 0, -0.46), (17.2, 7.2, 0.86), "stone", rng, 0.0)
    for side in (-1, 1):
        x = -8.5
        while x < 8.5:
            w = min(rng.uniform(0.9, 1.5), 8.5 - x)
            s.block((x + w / 2, side * 3.95, -0.10), (w - 0.02, 0.75, 0.62), "stone", rng, 0.02, 0.05)
            hole = abs(x + w / 2 - (1.8 if side > 0 else -3.0)) < 1.3
            if not hole:
                s.block((x + w / 2, side * 3.98, 0.52), (w - 0.03, 0.42, 0.66), "stone", rng, 0.03, 0.05)
                s.block((x + w / 2, side * 3.98, 0.93), (w - 0.01, 0.56, 0.18), "stone", rng, 0.03, 0.04)
            x += w
        for px in (-8.2, -2.7, 2.9, 8.2):
            s.block((px, side * 4.0, 0.62), (0.85, 0.85, 1.55), "stone", rng, 0.02, 0.07)
            s.block((px, side * 4.0, 1.47), (1.05, 1.05, 0.22), "stone", rng, 0.02, 0.05)
    # three pointed arches
    for cx in (-5.6, 0.0, 5.6):
        for y in np.linspace(-3.2, 3.2, 5):
            for half in (1, -1):
                for k in range(6):
                    a = math.radians(4 + 60 * (k + 0.5) / 6)
                    p = (cx + half * (-1.0 + math.cos(a) * 3.35), y, -3.95 + math.sin(a) * 3.35)
                    s.block(p, (0.62, 1.58, 0.62), "stone", rng, 0.03, 0.05)
        for y in (-3.45, 3.45):
            for k in range(7):
                q = cx - 2.7 + k * 0.9
                top = 0.55 + 2.4 * (abs(q - cx) / 2.7) ** 2
                s.block((q, y, -0.85 - top / 2), (0.89, 0.7, top), "stone", rng, 0.02, 0.04)
    for px in (-8.4, -2.8, 2.8, 8.4):
        z = -3.6
        while z > -18:
            s.block((px, 0, z - 0.45), (1.5 + 0.03 * -z, 7.2, 0.88), "stone", rng, 0.03, 0.08)
            z -= 0.9
    return s


def stairs():
    """From (0, 0, 0) up to 3 m, 18 steps to the back (+Y)."""
    rng = random.Random(8)
    s = Shape("stairs")
    for k in range(18):
        x = -4.0
        top = 3.0 * (k + 0.5) / 18
        # closes the joints from below, so that they are lines and not holes
        s.block((0, k + 0.5, top - 0.29), (8.0, 1.0, 0.52), "stone", rng, 0.0, 0.0)
        while x < 4.0:
            w = min(rng.uniform(0.9, 1.7), 4.0 - x)
            if 4.0 - x - w < 0.4:
                w = 4.0 - x
            s.block((x + w / 2, k + 0.5, top - 0.25 + rng.uniform(-0.01, 0.01)), (w - 0.006, 1.06, 0.5), "stone", rng, 0.006, 0.03)
            x += w
    for side in (-1, 1):
        for k in range(12):
            s.block((side * 4.35, k * 1.5 + 0.75, 3.0 * (k + 0.5) / 12 + 0.18), (0.7, 1.48, 1.3), "stone", rng, 0.03, 0.06)
        for k in (0, 6, 12):
            z = 3.0 * k / 12
            s.block((side * 4.4, k * 1.5, z + 0.5), (1.1, 1.1, 2.0), "stone", rng, 0.02, 0.07)
            s.block((side * 4.4, k * 1.5, z + 1.6), (1.35, 1.35, 0.24), "stone", rng, 0.02, 0.05)
    return s


def fence(broken):
    rng = random.Random(3 + broken)
    s = Shape("b" if broken else "a")
    s.block((0, 0, 0.12), (2.5, 0.42, 0.34), "stone", rng, 0.02, 0.05)
    s.block((-1.25, 0, 0.75), (0.42, 0.42, 1.7), "stone", rng, 0.02, 0.05)
    s.block((-1.25, 0, 1.68), (0.56, 0.56, 0.16), "stone", rng, 0.02, 0.04)
    for z in (0.45, 1.42):
        s.tube([(-1.05, 0, z), (0, 0, z - 0.03 * broken), (1.1, 0, z)], [0.022] * 3, "iron", 5)
    for k in range(11):
        x = -0.92 + k * 0.19
        if broken and k in (4, 5, 8):
            continue
        bend = rng.uniform(-0.16, 0.16) if broken else rng.uniform(-0.012, 0.012)
        s.tube([(x, 0, 0.25), (x + bend * 0.4, bend, 1.45), (x + bend * 0.5, bend * 1.2, 1.58), (x + bend * 0.55, bend * 1.25, 1.64), (x + bend * 0.6, bend * 1.3, 1.86)], [0.014, 0.014, 0.012, 0.036, 0.001], "iron", 5)
    return s


def banner():
    """Hangs from the origin, 1.3 x 3.4 m, facing -Y."""
    s = Shape("banner")
    s.tube([(-0.85, 0, 0), (0.85, 0, 0)], [0.03, 0.03], "iron", 8)
    for x in (-0.85, 0.85):
        s.tube([(x, 0, 0), (x * 1.06, 0, 0), (x * 1.12, 0, 0), (x * 1.22, 0, 0)], [0.03, 0.065, 0.05, 0.002], "iron", 8)
    verts, uvs, faces = [], [], []
    for j in range(15):
        for i in range(9):
            u, v = i / 8, j / 14
            verts.append(((u - 0.5) * 1.3 * (1 - 0.06 * math.sin(v * 3)), -0.05 - 0.07 * math.sin(u * 9.0 + 0.5) * v, -3.4 * v))
            uvs.append((u, 1 - v))
    for j in range(14):
        for i in range(8):
            faces.append((j * 9 + i, (j + 1) * 9 + i, (j + 1) * 9 + i + 1, j * 9 + i + 1))
    s.add(verts, faces, uvs, "cloth")
    return s


def tent():
    """Open to -Y, 3.4 m wide, 4 m deep."""
    rng = random.Random(5)
    s = Shape("tent")
    for y in (-2.0, 2.0):
        for side in (-1, 1):
            s.tube([(side * 1.75, y, -0.1), (side * 0.05, y, 2.35), (-side * 0.22, y, 2.78)], [0.05, 0.045, 0.035], "wood", 6)
    s.tube([(0, -2.3, 2.42), (0, 0, 2.36), (0, 2.3, 2.43)], [0.045] * 3, "wood", 6)
    for side in (-1, 1):
        verts, uvs, faces = [], [], []
        for j in range(11):
            for i in range(13):
                u, v = i / 12, j / 10
                sag = 0.16 * math.sin(v * math.pi) * (0.6 + 0.4 * math.sin(u * math.pi)) + 0.03 * math.sin(u * 21 + v * 3)
                verts.append((side * (0.02 + 1.95 * v - sag * 0.7), -2.15 + 4.3 * u, 2.47 - 2.42 * v - sag * 0.6))
                uvs.append((u * 2, v))
        for j in range(10):
            for i in range(12):
                f = (j * 13 + i, j * 13 + i + 1, (j + 1) * 13 + i + 1, (j + 1) * 13 + i)
                faces.append(f if side > 0 else tuple(reversed(f)))
        s.add(verts, faces, uvs, "canvas")
    verts = [(-1.8, 2.05, 0.02), (1.8, 2.05, 0.02), (0, 2.05, 2.4)]
    s.add(verts, [(0, 1, 2)], [(0, 0), (1, 0), (0.5, 1)], "canvas", False)
    return s


def cards():
    """Textures drawn here: a fir branch and the banner of the king."""
    from make_ground import TEXTURES, write_png
    rng = random.Random(12)
    n = 512
    color, alpha = np.zeros((n, n, 3), np.float32), np.zeros((n, n), np.float32)
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float32)

    def stroke(a, b, width, tone):
        x0, x1 = int(max(min(a[0], b[0]) - 4, 0)), int(min(max(a[0], b[0]) + 5, n))
        y0, y1 = int(max(min(a[1], b[1]) - 4, 0)), int(min(max(a[1], b[1]) + 5, n))
        if x1 <= x0 or y1 <= y0:
            return
        px, py = xs[y0:y1, x0:x1], ys[y0:y1, x0:x1]
        dx, dy = b[0] - a[0], b[1] - a[1]
        t = np.clip(((px - a[0]) * dx + (py - a[1]) * dy) / (dx * dx + dy * dy + 1e-6), 0, 1)
        cover = np.clip(width * (1 - 0.6 * t) + 0.5 - np.hypot(px - a[0] - dx * t, py - a[1] - dy * t), 0, 1)
        color[y0:y1, x0:x1] = color[y0:y1, x0:x1] * (1 - cover[..., None]) + np.array(tone, np.float32) * cover[..., None]
        alpha[y0:y1, x0:x1] = np.maximum(alpha[y0:y1, x0:x1], cover)

    def needles(a, b, size):
        length = math.hypot(b[0] - a[0], b[1] - a[1])
        way = math.atan2(b[1] - a[1], b[0] - a[0])
        for k in range(int(length / 2.6)):
            t = k / (length / 2.6)
            p = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
            for side in (-1, 1):
                q = way + side * rng.uniform(0.5, 1.0)
                r = size * rng.uniform(0.6, 1.0) * (1 - 0.45 * t)
                g = rng.uniform(0.55, 1.15)
                stroke(p, (p[0] + math.cos(q) * r, p[1] + math.sin(q) * r), 1.7, (0.135 * g, 0.185 * g, 0.135 * g))
        stroke(a, b, 2.2, (0.16, 0.12, 0.09))

    # the root of the branch is at the bottom of the image (v = 0)
    for k in range(17):
        t = k / 17
        y = n - 8 - t * (n - 60)
        reach = (n * 0.47) * (1 - t) ** 0.65 * (0.55 + 0.45 * min(t * 5, 1))
        for side in (-1, 1):
            a = rng.uniform(0.45, 0.7)
            r = reach * rng.uniform(0.8, 1.0)
            needles((n / 2, y), (n / 2 + side * math.cos(a) * r, y - math.sin(a) * r), 25)
    needles((n / 2, n - 4), (n / 2, 14), 24)
    fill = np.array([0.10, 0.135, 0.10], np.float32)
    color = np.where(alpha[..., None] > 0.02, color, fill)
    write_png(os.path.join(TEXTURES, "needles.png"), np.dstack([color, alpha]))

    w, h = 512, 1024
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = x / w * 2 - 1, y / h
    from ground import fbm
    weave = 0.86 + 0.14 * np.sin(x * 1.5) * np.sin(y * 1.5)
    dirt = np.clip(0.75 + 0.45 * fbm(u * 3, v * 7, 3, 4) - 0.45 * v ** 3, 0.2, 1.2)
    cloth = np.array([0.205, 0.022, 0.045], np.float32) * (weave * dirt)[..., None]
    gold = np.zeros((h, w), np.float32)
    edge = np.abs(np.abs(u) - 0.90)
    gold = np.maximum(gold, np.clip((0.022 - edge) * 90, 0, 1))
    gold = np.maximum(gold, np.clip((0.010 - np.abs(np.abs(u) - 0.82)) * 90, 0, 1))
    # emblem: a broken coin under a crown
    cx, cy = u, (v - 0.44) * 2 * h / w
    r = np.hypot(cx, cy)
    for ring, thick in ((0.46, 0.030), (0.37, 0.012)):
        gold = np.maximum(gold, np.clip((thick - np.abs(r - ring)) * 80, 0, 1))
    crown = np.maximum(np.abs(cx) - 0.24, np.abs(cy - 0.10) - 0.10)
    peaks = np.abs(((cx + 0.24) / 0.16) % 1 - 0.5) * 2
    spikes = np.maximum(np.abs(cx) - 0.24, np.maximum(cy - 0.02, -(cy + 0.20) + (1 - peaks) * 0.0 + peaks * 0.20))
    gold = np.maximum(gold, np.clip(-np.minimum(crown, spikes) * 80, 0, 1))
    crack = np.abs(cx - 0.10 + 0.10 * np.sin(cy * 9) - cy * 0.35)
    gold = gold * np.clip((crack - 0.012) * 80, 0, 1)
    worn = np.clip(0.75 + 0.9 * fbm(u * 6, v * 12, 7, 3), 0, 1)
    result = cloth * (1 - (gold * worn)[..., None]) + np.array([0.42, 0.29, 0.10], np.float32) * (gold * worn * weave * dirt)[..., None]
    torn = 0.80 + 0.13 * (1 - np.abs(u)) + 0.055 * fbm(u * 5, u * 0 + 3.0, 9, 4) + 0.02 * np.sin(u * 40)
    alpha = np.clip((torn - v) * 60, 0, 1)
    holes = fbm(u * 3.2, v * 6.5, 21, 4) - 0.40 - 0.7 * np.clip(0.55 - v, 0, 1)
    alpha = alpha * np.clip(-holes * 40, 0, 1)
    write_png(os.path.join(TEXTURES, "banner.png"), np.dstack([result ** (1 / 2.2), alpha]))


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(OUT, exist_ok=True)
    cards()
    save("dead_tree", [dead_tree("a", 11, 9.5, 0.40, 0.10, 4), dead_tree("b", 23, 8.0, 0.34, -0.25, 4), dead_tree("c", 37, 11.5, 0.50, 0.05, 5), dead_tree("d", 58, 6.5, 0.26, 0.30, 3)])
    save("conifer", [conifer("a", 5, 12.0, 22, 0.12), conifer("b", 6, 9.0, 18, 0.30), conifer("c", 7, 15.0, 26, 0.18)])
    save("grass", [grass("a", 1, 22, 0.42, 0.20), grass("b", 2, 16, 0.26, 0.17), grass("c", 3, 26, 0.60, 0.24)])
    save("bridge", [bridge()])
    save("stairs", [stairs()])
    save("fence", [fence(0), fence(1)])
    save("banner", [banner()])
    save("tent", [tent()])
