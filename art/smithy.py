"""The forge of the smith of the Captive Sky: a stone hearth with iron fangs and the two horns of its owner, one of them broken; its bellows, trough, rack and anvil.
Usage: blender -b --factory-startup --python art/smithy.py [-- look <picture.png>]
Writes assets/props/smithy.glb: Smithy (front to -Y, middle of the base at the origin) and Anvil (its face at 0.62 m). The materials are only names: the game
gives them its own stone and iron (scenes/areas/lobby_folk.gd). Colors: stone and plain, the tone; iron as in captive_iron.gdshader (tone, gold, sign, 1 = iron, 0 = bone)."""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector as V

HERE = os.path.dirname(os.path.abspath(__file__))
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
bpy.ops.wm.read_factory_settings(use_empty=True)
chance = random.Random(7)
SHOWN = {"stone": (0.30, 0.29, 0.33), "iron": (0.12, 0.11, 0.12), "wood": (0.16, 0.08, 0.04), "hide": (0.10, 0.045, 0.03), "coal": (1.0, 0.25, 0.03), "water": (0.02, 0.03, 0.06)}


def spin(x=0.0, y=0.0, z=0.0):
    return Matrix.Rotation(math.radians(z), 4, "Z") @ Matrix.Rotation(math.radians(y), 4, "Y") @ Matrix.Rotation(math.radians(x), 4, "X")


class Thing:
    def __init__(self, name):
        self.name, self.whole = name, bmesh.new()
        self.paint = self.whole.verts.layers.float_color.new("Color")
        self.sheets = []

    def _take(self, bm, sheet, colour, smooth=False):
        layer = bm.verts.layers.float_color.new("Color")
        for v in bm.verts:
            v[layer] = colour(v.co) if callable(colour) else colour
        if sheet not in self.sheets:
            self.sheets.append(sheet)
        for f in bm.faces:
            f.material_index, f.smooth = self.sheets.index(sheet), smooth
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        mesh = bpy.data.meshes.new("piece")
        bm.to_mesh(mesh)
        bm.free()
        self.whole.from_mesh(mesh)
        bpy.data.meshes.remove(mesh)

    def block(self, form, size, sheet="stone", colour=None, worn=0.03, rough=0.0):
        """A block with worn edges. rough: how far each corner may be from its place."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co = V([c * s + chance.uniform(-rough, rough) for c, s in zip(v.co, size)])
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(worn, min(size) * 0.3), segments=1, affect="EDGES")
        bmesh.ops.transform(bm, matrix=form, verts=bm.verts)
        if colour is None:
            tone = chance.uniform(0.72, 1.12)
            colour = (tone, tone, tone, 1)
        self._take(bm, sheet, colour)

    def tube(self, points, widths, sheet="iron", colour=(0.8, 0, 0, 1), sides=10, flat=1.0, smooth=True):
        bm = bmesh.new()
        rings, side = [], None
        for i, p in enumerate(points):
            way = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
            if side is None:
                side = way.cross(V((0, 0, 1)) if abs(way.z) < 0.9 else V((1, 0, 0))).normalized()
            side = (side - way * side.dot(way)).normalized()
            up = way.cross(side)
            rings.append([bm.verts.new(p + side * math.cos(math.tau * k / sides) * widths[i] + up * math.sin(math.tau * k / sides) * widths[i] * flat) for k in range(sides)])
        for a, b in zip(rings, rings[1:]):
            for k in range(sides):
                bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])
        self._take(bm, sheet, colour, smooth)

    def lump(self, at, size, sheet, colour):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
        for v in bm.verts:
            v.co = V([c * s * chance.uniform(0.75, 1.15) for c, s in zip(v.co, size)]) + at
        self._take(bm, sheet, colour)

    def done(self):
        mesh = bpy.data.meshes.new(self.name)
        for sheet in self.sheets:
            made = bpy.data.materials.get(sheet)
            if made is None:
                made = bpy.data.materials.new(sheet)
                made.use_nodes = True
                node = next(n for n in made.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
                node.inputs["Base Color"].default_value = (*SHOWN[sheet], 1)
                node.inputs["Roughness"].default_value = 0.8
                if sheet == "coal":
                    node.inputs["Emission Color"].default_value = (*SHOWN[sheet], 1)
                    node.inputs["Emission Strength"].default_value = 4.0
            mesh.materials.append(made)
        self.whole.to_mesh(mesh)
        mesh.color_attributes.active_color = mesh.color_attributes["Color"]
        mesh.color_attributes.render_color_index = 0
        made = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(made)
        return made


IRON, GOLD, SIGN = (0.8, 0, 0, 1), (1.0, 1.0, 0, 1), (1.0, 0, 1.0, 1)


def bone(tone=0.95):
    return (tone, 0, 0, 0)


def courses(thing, wide, deep, low, high, at=V((0, 0, 0)), hole=None, lean=0.0, rows=None, turned=0.0):
    """A hollow wall of rough blocks on four sides. hole: (half width, bottom, top) left open in the front. lean: how much narrower the top is."""
    rows = rows or max(1, round((high - low) / 0.30))
    tall = (high - low) / rows
    for row in range(rows):
        z = low + tall * (row + 0.5)
        share = 1.0 - lean * (row + 0.5) / rows
        w, d = wide * share, deep * share
        for side, (long, off, angle) in enumerate(((w, d / 2, 0), (d, w / 2, 90), (w, d / 2, 180), (d, w / 2, 270))):
            x = -long / 2 - (0.10 if row % 2 else 0.0)
            while x < long / 2 - 0.05:
                much = min(chance.uniform(0.30, 0.58), long / 2 - x)
                if long / 2 - x - much < 0.16:
                    much = long / 2 - x
                middle = x + much / 2
                x += much
                if side == 0 and hole and hole[1] < z < hole[2] and abs(middle) - much / 2 < hole[0]:
                    left = abs(middle) + much / 2 - hole[0]
                    if left < 0.12:
                        continue
                    middle = math.copysign(hole[0] + left / 2, middle)
                    much = left
                form = Matrix.Translation(at) @ spin(z=angle + turned) @ Matrix.Translation((middle, -off + 0.13 + chance.uniform(-0.035, 0.035), z)) @ spin(chance.uniform(-1.5, 1.5), chance.uniform(-1.5, 1.5), chance.uniform(-3, 3))
                thing.block(form, (much - 0.015, 0.30, tall - 0.012), rough=0.014)


def smithy():
    s = Thing("Smithy")
    # the hearth, the wide shoulders and the chimney, which leans a little
    s.block(Matrix.Translation((0, 0.05, 0.06)), (3.0, 1.75, 0.16), worn=0.05, rough=0.03)
    courses(s, 2.6, 1.5, 0.12, 2.16, V((0, 0.10, 0)), (0.68, 0.70, 1.75))
    dark = (0.16, 0.14, 0.15, 1)
    s.block(Matrix.Translation((0, 0.08, 0.40)), (2.2, 1.2, 0.62), colour=dark)
    s.block(Matrix.Translation((0, 0.50, 1.4)), (2.2, 0.20, 1.5), colour=dark)
    for x in (-0.98, 0.98):
        s.block(Matrix.Translation((x, 0.1, 1.4)), (0.55, 1.1, 1.5), colour=dark)
    s.block(Matrix.Translation((0, 0.1, 2.10)), (2.2, 1.1, 0.14), colour=dark)
    x = -1.50
    while x < 1.45:
        much = min(chance.uniform(0.36, 0.60), 1.50 - x)
        s.block(Matrix.Translation((x + much / 2, 0.08, 2.23)) @ spin(z=chance.uniform(-1, 1)), (much - 0.012, 1.74, 0.17), worn=0.04, rough=0.016)
        x += much
    courses(s, 2.10, 1.25, 2.31, 3.15, V((0, 0.16, 0)), lean=0.48)
    courses(s, 1.02, 0.80, 3.12, 4.35, V((0.02, 0.20, 0)), lean=0.12)
    for k in range(4):
        a = 90 * k
        s.block(Matrix.Translation((0.02, 0.20, 4.42)) @ spin(z=a) @ Matrix.Translation((0, -0.40 if k % 2 == 0 else -0.52, 0)), (1.16 if k % 2 == 0 else 0.86, 0.26, 0.18), rough=0.02)
    # the arch of the mouth, with an iron gum and its fangs
    for i in range(11):
        a = math.pi * i / 10
        at = V((math.cos(a) * 0.80, -0.72, 1.20 + math.sin(a) * 0.70))
        s.block(Matrix.Translation(at) @ spin(y=90 - math.degrees(a)), (0.25, 0.34, 0.30), rough=0.012, colour=None)
    for side in (-1, 1):
        for z in (0.78, 1.02):
            s.block(Matrix.Translation((side * 0.80, -0.72, z)), (0.30, 0.34, 0.225), rough=0.012)
    rim = [V((math.cos(math.pi * i / 18) * 0.655, -0.87, 1.20 + math.sin(math.pi * i / 18) * 0.555)) for i in range(19)]
    rim = [V((0.655, -0.87, 0.66))] + rim + [V((-0.655, -0.87, 0.66))]
    s.tube(rim, [0.05] * len(rim), colour=IRON, sides=8, smooth=False)
    for i in range(1, 8):
        a = math.pi * i / 8
        root = V((math.cos(a) * 0.65, -0.87, 1.20 + math.sin(a) * 0.55))
        long = (0.40 if i in (2, 6) else 0.25 if i % 2 else 0.20)
        s.tube([root + V((0, 0, 0.02)), root + V((0, -0.05, -long * 0.45)), root + V((0, -0.015, -long))], [0.062, 0.042, 0.004], colour=(0.95, 0.12, 0, 1), sides=7)
    s.block(Matrix.Translation((0, -0.80, 0.665)), (1.56, 0.42, 0.10), "iron", IRON, 0.02)
    for x in (-0.46, -0.24, 0.24, 0.46):
        s.tube([V((x, -0.92, 0.69)), V((x, -0.97, 0.80)), V((x * 0.98, -0.95, 0.92 if abs(x) > 0.3 else 0.85))], [0.05, 0.034, 0.004], colour=(0.95, 0.12, 0, 1), sides=7)
    # brows over the mouth and two signs that look from under them, as the eyes of the smith
    for side in (-1, 1):
        s.block(Matrix.Translation((side * 0.55, -0.82, 2.08)) @ spin(y=side * -17), (0.56, 0.20, 0.10), "iron", IRON, 0.025)
        s.block(Matrix.Translation((side * 0.53, -0.735, 1.985)) @ spin(y=side * -17), (0.24, 0.07, 0.05), "coal", (1, 1, 1, 1), 0.015)
    # the crown split in two, on the hood
    for side in (-1, 1):
        base = Matrix.Translation((side * 0.17, -0.60, 2.56)) @ spin(x=-22, y=side * 7)
        s.block(base, (0.29, 0.07, 0.10), "iron", GOLD, 0.012)
        for k, high in ((-1, 0.17), (0, 0.24), (1, 0.17)):
            foot, tip = base @ V((k * 0.105, 0, 0.03)), base @ V((k * 0.12, 0, high))
            s.tube([foot, tip], [0.045, 0.006], colour=GOLD, sides=6, smooth=False)
    # horns of bone: the right one of the smith is broken, and bound with iron
    for side in (-1, 1):
        root = V((side * 1.02, -0.10, 2.40))
        way = [V((0, 0, 0)), V((0.42, -0.10, 0.08)), V((0.84, -0.22, 0.20)), V((1.18, -0.32, 0.46)), V((1.30, -0.36, 0.84)), V((1.18, -0.36, 1.20)), V((0.98, -0.32, 1.46))]
        wide = [0.25, 0.225, 0.195, 0.160, 0.120, 0.070, 0.010]
        if side < 0:
            way, wide = way[:5], [0.25, 0.225, 0.195, 0.165, 0.150]
        points, widths = [], []
        for i in range(len(way) - 1):
            for k in range(5):
                t = k / 5
                a, b, c, d = way[max(i - 1, 0)], way[i], way[i + 1], way[min(i + 2, len(way) - 1)]
                p = 0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
                points.append(root + V((p.x * side, p.y, p.z)))
                widths.append((wide[i] + (wide[i + 1] - wide[i]) * t) * (1.0 if k % 2 else 0.955))
        points.append(root + V((way[-1].x * side, way[-1].y, way[-1].z)))
        widths.append(wide[-1])
        s.tube(points, widths, colour=lambda p: bone(0.80 + 0.35 * min(max((p.z - 2.3) / 1.5, 0), 1)), sides=14)
        s.block(Matrix.Translation(root + V((side * 0.20, -0.03, 0.03))) @ spin(y=side * 14), (0.14, 0.62, 0.62), "iron", IRON, 0.06)
        if side < 0:
            for k in range(7):
                a = math.tau * k / 7
                foot = points[-1] + V((math.cos(a) * 0.085, math.sin(a) * 0.085, -0.05))
                s.tube([foot, foot + V((math.cos(a) * 0.02, math.sin(a) * 0.02, chance.uniform(0.10, 0.28)))], [0.062, 0.006], colour=bone(0.7), sides=5, smooth=False)
            for i in (11, 15):
                s.tube([points[i] - (points[i + 1] - points[i]) * 0.5, points[i + 1]], [widths[i] + 0.022, widths[i + 1] + 0.022], colour=IRON, sides=16, smooth=False)
            for k in (-1, 1):
                s.tube([points[10] + V((0, k * 0.19, 0)), points[16] + V((0, k * 0.17, 0))], [0.022, 0.022], colour=IRON, sides=6)
    # the bed of coals
    for _i in range(70):
        at = V((chance.uniform(-0.62, 0.62), chance.uniform(-0.62, 0.42), 0.74 + chance.uniform(0.0, 0.10)))
        lit = chance.random() < 0.62
        size = chance.uniform(0.05, 0.10)
        s.lump(at, (size, size, size * 0.8), "coal" if lit else "stone", (1, 1, 1, 1) if lit else (0.12, 0.11, 0.11, 1))
    # bellows at the left of the smith who looks at the fire: two boards, the folds and the nose of iron
    pivot, open_by = V((1.72, -0.05, 0.86)), 26
    for turned in (-open_by / 2, open_by / 2):
        form = Matrix.Translation(pivot) @ spin(y=-turned)
        s.block(form @ Matrix.Translation((0.46, 0, 0)), (0.86, 0.66, 0.05), "wood", (1, 1, 1, 1), 0.015)
        for x in (0.20, 0.70):
            s.block(form @ Matrix.Translation((x, 0, math.copysign(0.034, turned))), (0.055, 0.70, 0.03), "iron", IRON, 0.008)
    for k in range(7):
        a = -open_by / 2 + open_by * (k + 0.5) / 7
        s.block(Matrix.Translation(pivot) @ spin(y=-a) @ Matrix.Translation((0.44 - (0.02 if k % 2 else 0), 0, 0)), (0.82 - (0.05 if k % 2 else 0), 0.62 - (0.07 if k % 2 else 0), 0.052), "hide", (1, 1, 1, 1), 0.02)
    s.tube([pivot + V((0.06, 0, 0)), pivot + V((-0.16, 0, 0)), pivot + V((-0.55, 0, -0.02))], [0.10, 0.065, 0.045], colour=IRON)
    s.tube([pivot + V((0.80, 0, 0.22)), pivot + V((1.02, -0.02, 0.32)), pivot + V((1.12, -0.02, 0.30))], [0.030, 0.026, 0.032], "wood", (1, 1, 1, 1), 8)
    for x in (0.10, 0.72):
        for y in (-0.24, 0.24):
            s.block(Matrix.Translation(pivot + V((x, y, -0.86 + (0.86 - (0.10 if x < 0.5 else 0.21)) / 2))), (0.085, 0.085, 0.86 - (0.10 if x < 0.5 else 0.21)), "wood", (0.8, 0.8, 0.8, 1), 0.015)
    # the trough of stone, with water
    at = V((-1.88, -0.38, 0))
    for size, off in (((0.95, 0.12, 0.52), (0, -0.25, 0.26)), ((0.95, 0.12, 0.52), (0, 0.25, 0.26)), ((0.12, 0.42, 0.52), (-0.42, 0, 0.26)), ((0.12, 0.42, 0.52), (0.42, 0, 0.26)), ((0.8, 0.4, 0.12), (0, 0, 0.06))):
        s.block(Matrix.Translation(at + V(off)), size, rough=0.012, colour=(0.85, 0.85, 0.88, 1))
    s.block(Matrix.Translation(at + V((0, 0, 0.40))), (0.76, 0.42, 0.02), "water", (1, 1, 1, 1), 0.002)
    for x in (-0.28, 0.28):
        s.block(Matrix.Translation(at + V((x, 0, 0.25))), (0.05, 0.65, 0.50), "iron", IRON, 0.01)
    s.tube([at + V((0.12, 0.10, 0.30)), at + V((0.24, -0.06, 0.74)), at + V((0.27, -0.10, 0.86))], [0.016, 0.018, 0.012], colour=IRON, sides=6)
    # the rack on the wall, with what he works with
    bar = 1.72
    for x in (-2.32, -1.42):
        s.tube([V((x, 0.42, 0.0)), V((x, 0.42, bar + 0.10))], [0.045, 0.036], "wood", (0.9, 0.9, 0.9, 1), 7, smooth=False)
    s.tube([V((-2.45, 0.38, bar)), V((-1.32, 0.38, bar))], [0.026, 0.026], colour=IRON, sides=8)
    for x, kind in ((-2.18, "tongs"), (-1.98, "hammer"), (-1.76, "blade"), (-1.56, "tongs")):
        top = V((x, 0.32, bar - 0.02))
        s.tube([top + V((0, 0.06, 0.04)), top + V((0, 0, 0.0))], [0.010, 0.010], colour=IRON, sides=5)
        if kind == "tongs":
            for k in (-1, 1):
                s.tube([top + V((k * 0.045, 0, -0.62)), top + V((k * 0.018, 0, -0.18)), top + V((-k * 0.032, 0, -0.09)), top + V((-k * 0.010, 0, 0.0))], [0.011, 0.013, 0.014, 0.010], colour=IRON, sides=6)
        elif kind == "hammer":
            s.tube([top + V((0, 0, 0.02)), top + V((0, 0, -0.52))], [0.018, 0.022], "wood", (1, 1, 1, 1), 7)
            s.block(Matrix.Translation(top + V((0, 0, -0.03))), (0.21, 0.085, 0.085), "iron", IRON, 0.015)
        else:
            # a sword that is not finished yet
            s.block(Matrix.Translation(top + V((0, 0, -0.56))), (0.075, 0.018, 0.86), "iron", (1.25, 0, 0, 1), 0.008)
            s.tube([top + V((0, 0, -0.14)), top + V((0, 0, 0.02))], [0.016, 0.013], colour=IRON, sides=6)
    return s.done()


def anvil():
    s = Thing("Anvil")
    face = 0.62
    # the stump, with two bands
    ring = [V((0, 0, z)) for z in (0.0, 0.05, 0.20, 0.30)]
    s.tube(ring, [0.27, 0.245, 0.225, 0.23], "wood", (0.9, 0.9, 0.9, 1), 14, smooth=False)
    for z in (0.08, 0.235):
        s.tube([V((0, 0, z - 0.022)), V((0, 0, z + 0.022))], [0.252 if z < 0.1 else 0.243] * 2, colour=IRON, sides=14, smooth=False)
    s.block(Matrix.Translation((0, 0, 0.335)), (0.36, 0.23, 0.075), "iron", IRON, 0.02)
    s.block(Matrix.Translation((0, 0, 0.42)), (0.20, 0.125, 0.12), "iron", IRON, 0.03)
    s.block(Matrix.Translation((0.03, 0, 0.545)), (0.46, 0.165, 0.15), "iron", (1.15, 0, 0, 1), 0.014)
    s.tube([V((-0.17, 0, 0.555)), V((-0.27, 0, 0.565)), V((-0.38, 0, 0.590)), V((-0.47, 0, 0.612))], [0.078, 0.064, 0.036, 0.006], colour=(1.05, 0, 0, 1), sides=12, flat=0.85)
    for side in (-1, 1):
        s.block(Matrix.Translation((0.03, side * 0.084, 0.545)), (0.10, 0.012, 0.06), "iron", GOLD, 0.004)
    print("FACE", face)
    return s.done()


both = [smithy(), anvil()]
for ob in both:
    print(ob.name, "faces", sum(len(p.vertices) - 2 for p in ob.data.polygons), [m.name for m in ob.data.materials], "box", [tuple(round(c, 2) for c in ob.bound_box[i]) for i in (0, 6)])
if ARGS:
    scene = bpy.context.scene
    both[1].location = (0.2, -2.2, 0)
    air = bpy.data.worlds.new("Air")
    scene.world = air
    air.use_nodes = True
    next(n for n in air.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (0.35, 0.35, 0.42, 1)
    for m in bpy.data.materials:
        # the colors of the vertices, only to judge the picture
        node = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        if m.name in ("stone", "iron"):
            own = m.node_tree.nodes.new("ShaderNodeVertexColor")
            own.layer_name = "Color"
            if m.name == "stone":
                mix = m.node_tree.nodes.new("ShaderNodeMix")
                mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
                mix.inputs[0].default_value = 1
                mix.inputs[6].default_value = (*SHOWN["stone"], 1)
                m.node_tree.links.new(own.outputs[0], mix.inputs[7])
                m.node_tree.links.new(mix.outputs[2], node.inputs["Base Color"])
            else:
                mix = m.node_tree.nodes.new("ShaderNodeMix")
                mix.data_type = "RGBA"
                mix.inputs[6].default_value, mix.inputs[7].default_value = (0.55, 0.47, 0.36, 1), (0.12, 0.11, 0.12, 1)
                m.node_tree.links.new(own.outputs[1], mix.inputs[0])
                m.node_tree.links.new(mix.outputs[2], node.inputs["Base Color"])
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 3
    sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
    scene.collection.objects.link(sun)
    eye = bpy.data.objects.new("Eye", bpy.data.cameras.new("Eye"))
    scene.collection.objects.link(eye)
    scene.camera = eye
    try:
        scene.render.engine = "BLENDER_EEVEE"
    except TypeError:
        scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = 1100, 900
    for i, at in enumerate((V((-1.2, -8.2, 2.2)), V((5.5, -6.5, 3.0)))):
        eye.location = at
        eye.rotation_euler = (V((0, -0.3, 2.0)) - at).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = ARGS[1].replace(".png", "_%d.png" % i)
        bpy.ops.render.render(write_still=True)
else:
    OUT = os.path.join(os.path.dirname(HERE), "assets", "props", "smithy.glb")
    bpy.ops.export_scene.gltf(filepath=OUT, export_yup=True, export_animations=False, export_vertex_color="ACTIVE")
    print("SMITHY_DONE", os.path.getsize(OUT))
