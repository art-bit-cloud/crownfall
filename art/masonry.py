"""Real masonry for the smithy: every stone is a block of its own, with worn edges, chips and a joint with depth.
Usage: blender -b --factory-startup --python art/masonry.py [-- look out.png]
Writes assets/models/map/masonry.glb. The front of each block shows one whole stone of the photo grey_stone_path (Poly Haven, CC0),
at nearly its real size, so the drawing never contradicts the shape. Color: r = tone of the block, g = soot, b = mortar."""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "assets", "models", "map", "masonry.glb")
V = Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
# One whole stone each: x0, y0, x1, y1 in thousandths of the photo, from its top.
STONES = [(375, 190, 600, 370), (345, 420, 590, 545), (2, 90, 100, 235), (80, 280, 172, 428), (217, 320, 325, 450), (370, 570, 510, 740),
          (530, 585, 635, 735), (238, 615, 330, 755), (785, 110, 950, 225), (578, 150, 720, 250), (170, 160, 320, 255), (690, 600, 795, 760),
          (440, 800, 600, 930), (215, 795, 385, 870), (235, 905, 430, 975), (800, 735, 895, 860), (70, 840, 180, 960), (25, 680, 195, 780),
          (35, 500, 155, 640), (195, 495, 325, 556), (765, 280, 885, 385), (820, 585, 960, 680), (285, 25, 385, 150),
          (145, 5, 255, 110), (760, 870, 825, 998), (645, 830, 740, 940), (640, 445, 735, 565)]
# Meters that the whole photo covers.
PHOTO = 2.3
JOINT = 0.014
STEP = 0.060


class Work:
    def __init__(self, name, seed):
        self.name, self.dice = name, random.Random(seed)
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.color = self.bm.loops.layers.float_color.new("Color")
        self.soot = lambda p: 0.0
        self.bend = lambda p: p
        self.step = STEP

    def patch(self, w, h):
        """A stone of the photo for a face of w by h meters: origin and the two ways of the image."""
        best = None
        for stone in self.dice.sample(STONES, 9):
            sw, sh = (stone[2] - stone[0]) / 1000 * PHOTO, (stone[3] - stone[1]) / 1000 * PHOTO
            for turned in (False, True):
                a, b = (sh, sw) if turned else (sw, sh)
                size = min(1.0, a / w, b / h)
                if best is None or size > best[0] + 0.02:
                    best = (size, stone, turned, a, b)
        size, stone, turned, a, b = best
        k = size / PHOTO
        spare = ((a / PHOTO - w * k) * self.dice.random(), (b / PHOTO - h * k) * self.dice.random())
        flip = self.dice.random() < 0.5
        x0, y0 = stone[0] / 1000, 1 - stone[3] / 1000

        def at(s, t):
            s = (w - s if flip else s) * k + spare[0]
            t = t * k + spare[1]
            return (x0 + (t if turned else s), y0 + (s if turned else t))
        return at

    def block(self, corners, worn=0.022, chips=3, tone=None, step=None, joint=JOINT, rough=1.0):
        """corners: 8 points, x then y then z; the block fills them less the joint."""
        step = step or self.step
        c = [V(p) for p in corners]
        w = ((c[1] - c[0]).length + (c[5] - c[4]).length) / 2
        d = ((c[2] - c[0]).length + (c[3] - c[1]).length) / 2
        h = ((c[4] - c[0]).length + (c[5] - c[1]).length) / 2
        size = V((w, d, h))
        n = [max(3, min(16, round(s / step))) for s in size]
        half = size / 2 - V((joint, joint, joint)) / 2
        where = V([self.dice.uniform(-50, 50) for _ in range(3)])
        cuts = []
        for _ in range(chips):
            # a flat break over a corner or over an edge
            side = V([self.dice.choice((-1, 1)) for _ in range(3)])
            way = V([side[i] * self.dice.uniform(0.35, 1.0) for i in range(3)])
            if self.dice.random() < 0.6:
                way[self.dice.randrange(3)] *= 0.12
            way.normalize()
            top = sum(abs(way[i]) * half[i] for i in range(3))
            deep = self.dice.uniform(0.014, 0.050) if self.dice.random() < 0.86 else self.dice.uniform(0.06, 0.15)
            cuts.append((way, top - min(deep, min(half) * 0.8)))
        lean = Matrix.Rotation(self.dice.gauss(0, 0.012), 3, "Y") @ Matrix.Rotation(self.dice.gauss(0, 0.014), 3, "Z")
        out = V((0, self.dice.gauss(0, 0.010), 0))
        tone = self.dice.uniform(0.25, 1.0) if tone is None else tone
        found = {}

        def vertex(i, j, k):
            if (i, j, k) in found:
                return found[i, j, k]
            q = V([(2 * v / m - 1) for v, m in zip((i, j, k), n)])
            p = V([q[a] * half[a] for a in range(3)])
            # round the edges, more in some places than in others
            r = worn * (0.55 + 0.9 * abs(noise.noise(p * 5.0 + where)))
            core = V([max(-half[a] + r, min(half[a] - r, p[a])) for a in range(3)])
            away = p - core
            if away.length > 1e-6:
                p = core + away.normalized() * min(away.length, r)
            for way, far in cuts:
                over = p.dot(way) - far
                if over > 0:
                    p -= way * over * 0.92
            # the hand of the mason: broad planes, then grain
            big = noise.noise(p * 3.2 + where) * 0.016 + noise.noise(p * 9.0 + where) * 0.007
            cell = noise.cell(p * 7.0 + where) * 0.0035
            p *= 1.0
            normal = V([(abs(q[a]) ** 8) * (1 if q[a] > 0 else -1) for a in range(3)])
            if normal.length > 1e-6:
                p += normal.normalized() * (big + cell - 0.006) * rough
            p = lean @ p + out
            s, t, u = [(p[a] + size[a] / 2) / size[a] for a in range(3)]
            low = (c[0] * (1 - s) + c[1] * s) * (1 - t) + (c[2] * (1 - s) + c[3] * s) * t
            high = (c[4] * (1 - s) + c[5] * s) * (1 - t) + (c[6] * (1 - s) + c[7] * s) * t
            found[i, j, k] = self.bm.verts.new(self.bend(low * (1 - u) + high * u))
            return found[i, j, k]

        for axis in range(3):
            a, b = [(1, 2), (0, 2), (0, 1)][axis]
            for end in (0, n[axis]):
                at = self.patch(size[a], size[b])
                for i in range(n[a]):
                    for j in range(n[b]):
                        spots = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                        if (end == 0) != (axis == 1):
                            spots.reverse()
                        verts = []
                        for s, t in spots:
                            place = [0, 0, 0]
                            place[axis], place[a], place[b] = end, s, t
                            verts.append(vertex(*place))
                        face = self.bm.faces.new(verts)
                        for loop, (s, t) in zip(face.loops, spots):
                            loop[self.uv].uv = at(s / n[a] * size[a], t / n[b] * size[b])
                            loop[self.color] = (tone, self.soot(loop.vert.co), 0.0, 1.0)

    def box(self, x0, x1, y0, y1, z0, z1, **more):
        self.block([(x, y, z) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)], **more)

    def fill(self, x0, x1, y0, y1, z0, z1):
        """The mortar and rubble inside, a little behind the stones."""
        made = bmesh.ops.create_cube(self.bm, size=1.0, matrix=Matrix.Translation(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)) @ Matrix.Diagonal((x1 - x0, y1 - y0, z1 - z0, 1)))
        for v in made["verts"]:
            v.co = self.bend(v.co)
        for face in {f for v in made["verts"] for f in v.link_faces}:
            axis = max(range(3), key=lambda i: abs(face.normal[i]))
            for loop in face.loops:
                p = loop.vert.co
                loop[self.uv].uv = V(((p.y, p.z), (p.x, p.z), (p.x, p.y))[axis]) / PHOTO * 1.7
                loop[self.color] = (0.2, self.soot(p), 1.0, 1.0)

    def split(self, a, b, about, least=0.20):
        """Joints between a and b, about so far from each other."""
        marks, at = [a], a
        while b - at > about * 1.55:
            at += self.dice.uniform(0.62, 1.38) * about
            marks.append(at)
        if len(marks) > 1 and b - marks[-1] < least:
            marks.pop()
        return marks + [b]

    def keep(self):
        self.bm.normal_update()
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        mesh.color_attributes.active_color = mesh.color_attributes["Color"]
        mesh.color_attributes.render_color_index = 0
        ob = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(ob)
        mesh.materials.append(bpy.data.materials.get("masonry") or bpy.data.materials.new("masonry"))
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
        mesh.set_sharp_from_angle(angle=math.radians(38))
        print("MADE", self.name, len(mesh.polygons) * 2)
        return ob


def sway(seed, lean=0.0, much=1.0):
    """Courses that sank and leaned with the years."""
    where = V((seed * 3.1, seed * 7.7, 0))

    def bend(p):
        q = V((p.x * 0.55, 0, p.z * 0.35)) + where
        up = max(0.0, min(1.0, p.z * 0.8))
        return p + V((0.05 * noise.noise(q), 0.10 * noise.noise(q + V((9, 0, 0))) + lean * p.z * 0.1, 0.085 * noise.noise(q + V((0, 0, 21))))) * up * much
    return bend


def heap(w, middle, wide, count, sizes=(0.10, 0.36), high=0.22):
    """Stones that fell, small ones between large ones, half in the mud."""
    for i in range(count):
        s = w.dice.uniform(*sizes) if i % 3 else w.dice.uniform(sizes[1] * 0.8, sizes[1] * 1.25)
        x, y = w.dice.gauss(0, wide[0]), w.dice.gauss(0, wide[1])
        near = math.exp(-(x / wide[0]) ** 2 * 0.6 - (y / wide[1]) ** 2 * 0.6)
        at = V((middle[0] + x, middle[1] + y, s * 0.18 + high * near * w.dice.random()))
        size = V((s * w.dice.uniform(0.9, 1.5), s * w.dice.uniform(0.7, 1.0), s * w.dice.uniform(0.5, 0.85)))
        spin = Matrix.Rotation(w.dice.uniform(0, 6.3), 3, "Z") @ Matrix.Rotation(w.dice.gauss(0, 0.35), 3, "X") @ Matrix.Rotation(w.dice.gauss(0, 0.35), 3, "Y")
        w.block([at + spin @ V((x * size.x, y * size.y, z * size.z)) for z in (-0.5, 0.5) for y in (-0.5, 0.5) for x in (-0.5, 0.5)], chips=7, worn=min(0.03, s * 0.12), joint=0.0,
                step=max(0.05, s * 0.16))


def wall(name, seed, long, tops, deep=0.62, hole=None, lean=0.0, gone=0.05, step=STEP, fallen=26, about=(0.44, 0.60)):
    """tops: what is left of its height at even steps along it. hole: x0, x1, z0, z1 of a window."""
    w = Work(name, seed)
    w.step = step

    def top(x):
        s = max(0.0, min(0.9999, x / long + 0.5)) * (len(tops) - 1)
        return tops[int(s)] * (1 - s % 1) + tops[int(s) + 1] * (s % 1)
    z = -0.25
    flat = w.bend
    while z < max(tops):
        tall = w.dice.choice((0.17, 0.21, 0.26, 0.31, 0.36, 0.43)) * (1.12 if z < 0.4 else 1.0)
        inside = hole and z + tall * 0.5 > hole[2] and z + tall * 0.5 < hole[3]
        parts = [(-long / 2, hole[0]), (hole[1], long / 2)] if inside else [(-long / 2, long / 2)]
        for start, end in parts:
            w.bend = sway(seed, lean)
            marks = w.split(start, end, w.dice.uniform(*about))
            for a, b in zip(marks, marks[1:]):
                if z + tall * 0.6 > top((a + b) / 2):
                    continue
                last = b == marks[-1] or a == marks[0]
                edge = z + tall * 1.6 > top((a + b) / 2) or last
                lost = not edge and w.dice.random() < gone
                through = w.dice.random() < 0.25 or edge
                loose = w.dice.uniform(-0.04, 0.04) if edge else w.dice.gauss(0, 0.012)
                for side, (y0, y1) in enumerate([(-deep / 2, deep / 2)] if through else [(-deep / 2, -0.02), (0.02, deep / 2)]):
                    if lost and not through and side == seed % 2:
                        continue
                    w.box(a, b, y0 + loose, y1 + loose, z, z + tall, chips=6 if edge else w.dice.choice((2, 3, 5, 7)), worn=0.036 if edge else w.dice.uniform(0.018, 0.034))
                if not edge:
                    w.fill(a - 0.01, b + 0.01, -deep / 2 + (0.24 if lost else 0.055), deep / 2 - (0.24 if lost else 0.055), z - 0.02, z + tall + 0.01)
        z += tall
    w.bend = flat
    for side in (-1, 1):
        heap(w, (w.dice.uniform(-long * 0.25, long * 0.25), side * (deep / 2 + 0.22)), (long * 0.26, 0.22), fallen)
    return w.keep()


def pier(name, seed, half, high, step=STEP):
    """A square pillar that lost its vault."""
    w = Work(name, seed)
    w.step = step
    w.bend = sway(seed, w.dice.uniform(-0.3, 0.3))
    z = -0.25
    while z < high:
        foot = z < 0.35
        x = half + (0.14 if foot else 0.0) + (0.10 if high - 0.55 < z < high - 0.25 and high > 2.5 else 0.0)
        tall = w.dice.uniform(0.20, 0.36)
        last = z + tall * 1.5 > high
        if w.dice.random() < 0.5:
            cuts = [(-x, 0.02 * w.dice.gauss(0, 4), -x, x), (None, x, -x, x)]
            middle = cuts[0][1]
            cells = [(-x, middle, -x, x), (middle, x, -x, x)]
        else:
            middle = 0.02 * w.dice.gauss(0, 4)
            cells = [(-x, x, -x, middle), (-x, x, middle, x)]
        for i, (a, b, c, d) in enumerate(cells):
            if last and i:
                continue
            w.box(a, b, c, d, z, z + tall, chips=10 if last else w.dice.choice((5, 7, 9)), worn=0.05)
        if not last:
            w.fill(-x + 0.08, x - 0.08, -x + 0.08, x - 0.08, z - 0.03, z + tall)
        z += tall
    w.bend = lambda p: p
    heap(w, (0, 0), (half + 0.35, half + 0.35), 22)
    return w.keep()


def gate(name, seed):
    """A pointed arch that still stands between two pieces of its wall."""
    w = Work(name, seed)
    w.step = 0.075
    w.bend = sway(seed, 0.25, 0.8)
    h, spring, ring, wide, deep = 1.15, 2.35, 0.40, 2.45, 0.85
    tops = [3.1, 4.4, 5.5, 5.9, 5.2, 5.6, 4.9, 3.6, 1.9]

    def top(x):
        s = max(0.0, min(0.9999, x / (2 * wide) + 0.5)) * (len(tops) - 1)
        return tops[int(s)] * (1 - s % 1) + tops[int(s) + 1] * (s % 1)

    def inner(z):
        if z <= spring:
            return h
        far = (2 * h + ring) ** 2 - (z - spring) ** 2
        return max(0.0, -h + math.sqrt(far)) if far > 0 else 0.0
    z = -0.25
    while z < max(tops):
        tall = w.dice.uniform(0.24, 0.42)
        if z < spring < z + tall:
            tall = spring - z
        for s in (-1, 1):
            a, b = inner(z + 0.001), inner(z + tall)
            if z >= spring - 0.01 and a < 0.05 and s > 0:
                a = b = 0.0
            cuts = w.split(0.0, wide - max(a, b), 0.55)
            for p, q in zip(cuts, cuts[1:]):
                lo, hi = [a + (wide - a) * v / cuts[-1] for v in (p, q)], [b + (wide - b) * v / cuts[-1] for v in (p, q)]
                middle = s * (lo[0] + lo[1]) / 2
                if z + tall * 0.6 > top(middle):
                    continue
                edge = z + tall * 1.7 > top(middle)
                pts = [(s * x, y, u) for row, u in ((lo, z), (hi, z + tall)) for y in (-deep / 2, deep / 2) for x in (row if s > 0 else row[::-1])]
                w.block(pts, chips=7 if edge else w.dice.choice((2, 4, 6)), worn=0.035)
                x0, x1 = max(lo[0], hi[0]) - 0.03, min(lo[1], hi[1]) + 0.03
                if not edge and x1 - x0 > 0.1:
                    w.fill(*sorted((s * x0, s * min(x1, wide - 0.1))), -deep / 2 + 0.07, deep / 2 - 0.07, z - 0.04, z + tall + 0.03)
        z += tall
    # the ring, two arcs that meet in a point
    count = 7
    for s in (-1, 1):
        for i in range(count):
            a, b = [math.radians(60) * v / count for v in (i, i + 1)]
            pts = [(s * (-h + math.cos(t) * far), y, spring + math.sin(t) * far) for far in (2 * h - 0.02, 2 * h + ring) for y in (-deep / 2 - 0.06, deep / 2 + 0.06) for t in ((a, b) if s < 0 else (b, a))]
            w.block(pts, chips=4, worn=0.03)
    w.bend = lambda p: p
    for s in (-1, 1):
        heap(w, (s * 2.1, 0.3), (0.7, 0.8), 34, (0.12, 0.45), 0.4)
    return w.keep()


def furnace():
    """An open forge: a hearth at the height of the hip under an arch of cut stones, and a hood that goes up into a broken chimney."""
    w = Work("Oven", 11)
    side, front, back, bed, spring, radius, ring = 1.20, -0.95, 0.85, 0.80, 1.34, 0.62, 0.33

    def soot(p):
        inside = 1.0 if p.y > front - 0.02 and abs(p.x) < radius + 0.05 and bed - 0.02 < p.z < spring + radius + 0.07 else 0.0
        over = max(0.0, 1 - abs(p.x) / 1.05) ** 0.6 * max(0.0, 1 - abs(p.z - 2.35) / 1.15) ** 0.7 * (1.0 if p.y < front + 0.12 else 0.0)
        return min(1.0, inside * 0.95 + over * (1.0 + 0.6 * noise.noise(p * 2.2)))
    w.soot = soot
    w.bend = sway(5, 0.12, 0.7)
    # the base, wider than what it carries
    for z0, z1, more in ((-0.15, 0.26, 0.09), (0.26, 0.55, 0.0), (0.55, bed, 0.05)):
        x = side + more
        marks = w.split(-x, x, 0.62)
        for a, b in zip(marks, marks[1:]):
            w.box(a, b, front - more, front + 0.42, z0, z1, chips=w.dice.choice((3, 5, 7)), worn=0.032)
        for s in (-1, 1):
            deep = w.split(front + 0.42, back, 0.62)
            for a, b in zip(deep, deep[1:]):
                w.box(*sorted((s * x, s * (x - 0.45))), a, b, z0, z1)
        w.fill(-x + 0.06, x - 0.06, front - more + 0.06, back - 0.04, z0 - 0.01, z1 - 0.03)
    # the two sides of the mouth
    z = bed
    top = spring + radius + ring
    for tall in (0.27, 0.27, 0.32, 0.30, top - spring - 0.62):
        z1 = z + tall
        for s in (-1, 1):
            def edge(h):
                up = max(0.0, h - spring)
                if up <= 0:
                    return radius
                return math.sqrt(max(0.0, (radius + ring) ** 2 - up ** 2)) if up < radius + ring else 0.0
            a, b = edge(z + 0.001), edge(z1)
            if z >= spring - 0.01:
                a = max(a, 0.05)
            deep = w.split(front, back, 0.60)
            for i, (y0, y1) in enumerate(zip(deep, deep[1:])):
                inner = (a, b) if i == 0 and z >= spring - 0.01 else ((radius, radius) if z < spring - 0.01 else (radius + 0.02, radius + 0.02))
                cuts = [0.0, 1.0] if side - max(inner) < 0.62 else [0.0, w.dice.uniform(0.4, 0.6), 1.0]
                for p, q in zip(cuts, cuts[1:]):
                    lo = [inner[0] + (side - inner[0]) * v for v in (p, q)]
                    hi = [inner[1] + (side - inner[1]) * v for v in (p, q)]
                    xs = [(lo, z), (hi, z1)]
                    pts = [(s * x, y, h) for row, h in xs for y in (y0, y1) for x in (row if s > 0 else row[::-1])]
                    w.block(pts, chips=2)
            w.fill(*sorted((s * (radius + 0.05 if z < spring - 0.01 else radius + ring + 0.03), s * (side - 0.06))), front + 0.06, back - 0.05, z - 0.02, z1 + 0.01)
        z = z1
    # the arch, one row to the front and one behind it
    count = 9
    for y0, y1 in ((front - 0.05, front + 0.40), (front + 0.40, front + 0.95), (front + 0.95, back - 0.3)):
        for i in range(count):
            a, b = [math.pi - math.pi * v / count for v in (i, i + 1)]
            far = radius + ring + (0.07 if i == count // 2 and y0 < front else 0.0)
            pts = [(math.cos(t) * r, y, spring + math.sin(t) * r) for r in (radius, far) for y in (y0, y1) for t in (a, b)]
            w.block(pts, chips=2, worn=0.018, tone=w.dice.uniform(0.55, 1.0))
    # mortar behind the ring, so that no light goes through a joint
    for i in range(count * 2):
        a, b = [math.pi - math.pi * v / (count * 2) for v in (i, i + 1)]
        w.block([(math.cos(t) * r, y, spring + math.sin(t) * r) for r in (radius + 0.055, radius + ring + 0.12) for y in (front + 0.05, back - 0.05) for t in (a, b)], chips=0, worn=0.001, joint=-0.004, rough=0.0, tone=0.2, step=0.5)
    # the wall behind the fire
    z = bed
    for tall in (0.28, 0.31, 0.27, 0.34):
        marks = w.split(-radius - 0.1, radius + 0.1, 0.42)
        for a, b in zip(marks, marks[1:]):
            w.box(a, b, back - 0.36, back, z, z + tall)
        z += tall
    w.fill(-radius - 0.1, radius + 0.1, back - 0.30, back - 0.04, bed, z)
    # the lip and the hood
    z = top

    def rows(x, y0, y1, z, tall, thick=0.36, gone=lambda x, y: False):
        turn = w.dice.random() < 0.5
        inset = 0.0 if turn else thick
        marks = w.split(-x + inset, x - inset, 0.52)
        ends = [(y0, y0 + thick), (y1 - thick, y1)]
        for a, b in zip(marks, marks[1:]):
            for p, q in ends:
                if not gone((a + b) / 2, p):
                    w.box(a, b, p, q, z, z + tall, chips=w.dice.choice((1, 2, 3)))
        inset = thick if turn else 0.0
        marks = w.split(y0 + inset, y1 - inset, 0.52)
        for a, b in zip(marks, marks[1:]):
            for s in (-1, 1):
                if not gone(s * x, (a + b) / 2):
                    w.box(*sorted((s * x, s * (x - thick))), a, b, z, z + tall, chips=w.dice.choice((1, 2, 3)))
        w.fill(-x + 0.06, x - 0.06, y0 + 0.06, y1 - 0.06, z - 0.02, z + tall * 0.9)
    rows(side, front, back, z, 0.26)
    rows(side + 0.09, front - 0.10, back + 0.05, z + 0.26, 0.15)
    z += 0.41
    x, y0, y1 = side - 0.08, front + 0.06, back - 0.02
    for tall in (0.27, 0.25, 0.27, 0.24, 0.26, 0.28):
        rows(x, y0, y1, z, tall)
        z += tall
        # a hood that closes fast, and then the flue goes up straight
        shrink = 1.0 if z < 3.6 else 0.12
        x -= 0.21 * shrink
        y0 += 0.24 * shrink
        y1 -= 0.03 * shrink
    rows(x, y0, y1, z, 0.24, gone=lambda a, b: a > 0.1)
    rows(x - 0.06, y0 + 0.05, y1, z + 0.24, 0.27, gone=lambda a, b: a > -0.35)
    w.bend = lambda p: p
    for s in (-1, 1):
        heap(w, (s * 1.45, -0.55), (0.28, 0.55), 20)
    # iron bar on the lip of the bed is a piece of the field; here only the coals
    w.keep()
    coal = Work("Coals", 5)
    for _ in range(150):
        r = 0.55 * math.sqrt(coal.dice.random())
        t = coal.dice.uniform(0, math.tau)
        size = coal.dice.uniform(0.045, 0.115)
        at = V((math.cos(t) * r, -0.28 + math.sin(t) * r * 0.95, bed + 0.19 * (1 - (r / 0.6) ** 2) + size * 0.2))
        spin = Matrix.Rotation(coal.dice.uniform(0, 6.3), 3, V([coal.dice.gauss(0, 1) for _ in range(3)]).normalized())
        coal.block([at + spin @ V((x * size, y * size * 0.8, z * size * 0.7)) for z in (-0.5, 0.5) for y in (-0.5, 0.5) for x in (-0.5, 0.5)], chips=3, worn=0.012, joint=0.0, rough=0.4, step=0.04, tone=coal.dice.random())
    ob = coal.keep()
    ob.data.materials[0] = bpy.data.materials.new("coals")


wall("MasonryA", 3, 4.3, [1.3, 2.2, 2.75, 2.45, 2.75, 2.1, 2.6], lean=0.3)
wall("MasonryB", 8, 4.3, [2.7, 2.3, 2.6, 1.7, 1.5, 0.8, 0.4], lean=-0.3)
wall("Keep", 12, 6.4, [2.0, 3.6, 5.6, 6.3, 5.4, 5.9, 4.1, 2.4, 1.2], deep=0.9, hole=(-0.75, 0.65, 1.9, 3.7), lean=0.2, step=0.085, fallen=44, about=(0.55, 0.80))
pier("PierA", 21, 0.52, 3.5)
pier("PierB", 22, 0.52, 1.7)
gate("Gate", 31)
pile = Work("Heap", 41)
heap(pile, (0, 0), (0.85, 0.6), 60, (0.10, 0.48), 0.45)
pile.keep()
for number in range(4):
    # small stones for the ground, many of each
    small = Work("Pebble%d" % number, 60 + number)
    size = V((1.0, small.dice.uniform(0.6, 0.9), small.dice.uniform(0.45, 0.7)))
    small.block([(x * size.x * small.dice.uniform(0.45, 1.1), y * size.y * small.dice.uniform(0.45, 1.1), z * size.z * small.dice.uniform(0.5, 1.1)) for z in (-0.5, 0.5) for y in (-0.5, 0.5) for x in (-0.5, 0.5)], chips=14, worn=0.20, joint=0.0, step=0.15)
    small.keep()
furnace()
os.makedirs(os.path.dirname(OUT), exist_ok=True)
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if args and args[0] == "look":
    P = "A:/Jogos/rpg-acao/art/polyhaven/textures/grey_stone_path_"
    mat = bpy.data.materials["masonry"]
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    main = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    color = nodes.new("ShaderNodeTexImage")
    color.image = bpy.data.images.load(P + "color.jpg")
    links.new(color.outputs[0], main.inputs["Base Color"])
    main.inputs["Roughness"].default_value = 0.85
    names = {"MasonryA": (-3.0, 1.2), "Oven": (0, 0), "Coals": (0, 0), "MasonryB": (3.6, 1.2), "Keep": (9, 6), "Gate": (-8, 6), "PierA": (-6.6, 1), "PierB": (7.5, 0), "Heap": (4, -4)}
    for ob in bpy.data.objects:
        ob.location = (*names.get(ob.name, (0, 50)), 0)
    sc = bpy.context.scene
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    cam.location = (-1.0, -14.0, 2.4)
    cam.rotation_euler = (V((0.2, 0, 2.3)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 28
    sc.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 5
    sun.rotation_euler = (0.9, 0.2, -0.8)
    sc.collection.objects.link(sun)
    sc.world = bpy.data.worlds.new("w")
    sc.world.color = (0.25, 0.27, 0.32)
    sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE_NEXT"
    sc.render.resolution_x, sc.render.resolution_y = 1600, 1000
    sc.render.filepath = args[1]
    bpy.ops.render.render(write_still=True)
else:
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_apply=True, export_tangents=True, export_vertex_color="ACTIVE")
