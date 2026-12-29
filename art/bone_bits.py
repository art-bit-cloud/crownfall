"""Broken pieces of bone, a few centimeters each, for the awakening of the necromancer. Usage: blender -b --factory-startup --python art/bone_bits.py
Writes assets/models/map/bone_bits.glb. Color: r = broken end (rough and dark inside)."""
import math
import os
import random

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models", "map", "bone_bits.glb")
V = Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
material = bpy.data.materials.new("bone")


def tube(name, line, seed, broken=(True, True), sides=12, marrow=0.5):
    """line: (place, radius x, radius y) along the bone. A broken end is a crown of splinters with a hole; a whole one is closed round."""
    dice = random.Random(seed)
    bm = bmesh.new()
    paint = bm.loops.layers.float_color.new("Color")
    where = V((seed * 7.3, 0, 0))
    rings = []
    steps = 5
    path = []
    for a, b in zip(line, line[1:]):
        for i in range(steps):
            s = i / steps
            e = s * s * (3 - 2 * s)
            path.append((a[0].lerp(b[0], s), a[1] + (b[1] - a[1]) * e, a[2] + (b[2] - a[2]) * e))
    path.append(line[-1])
    marks = {}
    jag = [[dice.uniform(-0.012, 0.016) for _ in range(sides)] for _ in range(2)]
    for n, (at, rx, ry) in enumerate(path):
        way = (path[min(n + 1, len(path) - 1)][0] - path[max(n - 1, 0)][0]).normalized()
        side = way.cross(V((0, 1, 0.01))).normalized()
        up = side.cross(way)
        ring = []
        for k in range(sides):
            angle = math.tau * k / sides
            out = side * math.cos(angle) * rx + up * math.sin(angle) * ry
            p = at + out
            p += out.normalized() * (noise.noise(p * 38 + where) * 0.0022 + noise.noise(p * 110 + where) * 0.0008)
            if n == 0 and broken[0]:
                p -= way * jag[0][k]
            if n == len(path) - 1 and broken[1]:
                p += way * jag[1][k]
            vert = bm.verts.new(p)
            ring.append(vert)
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    for end, ring, inward in ((0, rings[0], 1), (1, rings[-1], -1)):
        middle = sum((v.co for v in ring), V()) / sides
        way = (path[1][0] - path[0][0] if end == 0 else path[-1][0] - path[-2][0]).normalized() * inward
        if end == 1:
            way = -(path[-1][0] - path[-2][0]).normalized()
        if broken[end]:
            inner = [bm.verts.new(middle + (v.co - middle) * 0.62 + way * 0.002) for v in ring]
            deep = [bm.verts.new(middle + (v.co - middle) * 0.45 + way * 0.016) for v in ring]
            for v in inner + deep:
                marks[v] = 1.0
            loops = [(ring, inner), (inner, deep)]
            last = deep
        else:
            cap = [bm.verts.new(middle + (v.co - middle) * 0.6 - way * max(path[0 if end == 0 else -1][1:]) * 0.45) for v in ring]
            loops, last = [(ring, cap)], cap
        for a, b in loops:
            for k in range(sides):
                face = (a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k])
                bm.faces.new(face if end == 1 else face[::-1])
        bm.faces.new(last if end == 1 else last[::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for face in bm.faces:
        face.smooth = True
        for loop in face.loops:
            loop[paint] = (marks.get(loop.vert, 0.0), 0, 0, 1)
    centre = sum((v.co for v in bm.verts), V()) / len(bm.verts)
    bmesh.ops.translate(bm, vec=-centre, verts=bm.verts)
    keep(name, bm)


def keep(name, bm):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    mesh.color_attributes.active_color = mesh.color_attributes["Color"]
    mesh.materials.append(material)
    mesh.set_sharp_from_angle(angle=math.radians(50))
    bpy.context.collection.objects.link(bpy.data.objects.new(name, mesh))
    print("MADE", name, [round(v, 3) for v in bpy.data.objects[name].dimensions])


def shard(name, seed, size):
    """A splinter of a thick wall of bone: a piece of a tube, sharp at its ends."""
    dice = random.Random(seed)
    bm = bmesh.new()
    paint = bm.loops.layers.float_color.new("Color")
    points = []
    for i in range(9):
        s = i / 8
        wide = size[1] * (math.sin(math.pi * min(max(s * 0.92 + 0.04, 0), 1)) ** 0.7) * dice.uniform(0.7, 1.15)
        for k in (-1, -0.4, 0.4, 1):
            bow = 0.35 * size[1] * k * k
            x = (s - 0.5) * size[0] + dice.uniform(-0.05, 0.05) * size[0] * abs(k)
            points.append((V((x, k * wide, -bow)), V((x * 0.96, k * wide * 0.8, -bow - size[2]))))
    top = [bm.verts.new(a) for a, b in points]
    low = [bm.verts.new(b) for a, b in points]
    for i in range(8):
        for k in range(3):
            q = [i * 4 + k, i * 4 + k + 1, i * 4 + k + 5, i * 4 + k + 4]
            bm.faces.new([top[j] for j in q])
            bm.faces.new([low[j] for j in reversed(q)])
        for k in (0, 3):
            bm.faces.new((top[i * 4 + k], top[i * 4 + k + 4], low[i * 4 + k + 4], low[i * 4 + k]))
    for i in (0, 8):
        for k in range(3):
            bm.faces.new((top[i * 4 + k], top[i * 4 + k + 1], low[i * 4 + k + 1], low[i * 4 + k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    under = set(low)
    for face in bm.faces:
        for loop in face.loops:
            loop[paint] = (0.8 if loop.vert in under else 0.0, 0, 0, 1)
    keep(name, bm)


# the end of an arm bone with its two knuckles, a bone of the hand, a rib, two splinters
tube("Bit0", [(V((0, 0, 0)), 0.0115, 0.0105), (V((0.075, 0.002, 0)), 0.0110, 0.0100), (V((0.120, 0.004, 0)), 0.0190, 0.0140), (V((0.142, 0.004, 0)), 0.0240, 0.0165)], 3, (True, False))
tube("Bit1", [(V((0, 0, 0)), 0.0100, 0.0085), (V((0.012, 0, 0)), 0.0088, 0.0076), (V((0.040, 0.002, 0)), 0.0056, 0.0052), (V((0.066, 0, 0)), 0.0078, 0.0066), (V((0.076, 0, 0)), 0.0086, 0.0072)], 5, (False, False), 10)
tube("Bit2", [(V((0.085 * math.cos(a) - 0.085, 0.085 * math.sin(a) * 1.25, 0.012 * a)), 0.0042, 0.0078 - 0.0012 * i) for i, a in enumerate((0.0, 0.5, 1.0, 1.5))], 8, (True, True), 10)
shard("Bit3", 11, (0.095, 0.0115, 0.0045))
shard("Bit4", 14, (0.058, 0.0135, 0.0050))
tube("Bit5", [(V((0, 0, 0)), 0.0125, 0.0115), (V((0.050, 0.001, 0)), 0.0105, 0.0100), (V((0.095, 0.003, 0)), 0.0110, 0.0102)], 19, (True, True))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_apply=True, export_vertex_color="ACTIVE", export_materials="PLACEHOLDER")
print("BITS_DONE")
