"""An open gauntlet with fingers that move. The hands of the armors were made closed; this one takes the place of the left one while the lens
is near it (Opening). Made hanging, fingers to -Z, palm to +X, thumb to +Y, with the wrist at the origin. Its leather goes into the cuff of the armor, that stays."""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

V = Vector
# finger -> (place of the knuckle, lengths of the three parts, radius at the base, spread in degrees)
FINGERS = {
    "index": (V((0.004, 0.0360, -0.060)), (0.046, 0.030, 0.026), 0.0118, 5.0),
    "middle": (V((0.001, 0.0125, -0.064)), (0.050, 0.033, 0.027), 0.0121, 1.0),
    "ring": (V((0.002, -0.0110, -0.061)), (0.047, 0.031, 0.026), 0.0116, -3.0),
    "little": (V((0.006, -0.0335, -0.053)), (0.037, 0.024, 0.023), 0.0104, -8.0),
}
THUMB = (V((0.012, 0.030, -0.008)), (0.043, 0.036, 0.029), 0.0135)
THUMB_WAY = V((0.42, 0.56, -0.71)).normalized()
MARK_HALF = 0.036


def joints():
    """name -> (parent, head, tail). Three for each finger."""
    out = {}
    for name, (at, parts, _r, spread) in list(FINGERS.items()) + [("thumb", THUMB + (0.0,))]:
        way = THUMB_WAY if name == "thumb" else V((0, math.sin(math.radians(spread)), -math.cos(math.radians(spread))))
        here, parent = at, "hand_l"
        for i, long in enumerate(parts):
            out["%s_%d" % (name, i)] = (parent, here.copy(), here + way * long)
            parent, here = "%s_%d" % (name, i), here + way * long
    return out


def hinge(name):
    """Around it a positive angle closes the finger."""
    if name == "thumb":
        return THUMB_WAY.cross(V((0.55, -0.80, -0.25))).normalized()
    return V((0, -1, 0))


def build():
    bm = bmesh.new()
    deform = bm.verts.layers.deform.verify()
    uv = bm.loops.layers.uv.verify()
    names = ["hand_l", "fore_l"] + list(joints())
    LEATHER, IRON, GOLD, PALM = range(4)

    def ring(center, side, up, wide, tall, count=20, start=0.0, end=math.tau, power=2.4, closed=True):
        out = []
        for i in range(count):
            a = start + (end - start) * i / (count if closed else count - 1)
            c, s = math.cos(a), math.sin(a)
            r = (abs(c) ** power + abs(s) ** power) ** (-1 / power)
            out.append(center + side * (c * r * wide) + up * (s * r * tall))
        return out

    def skin(rings, weights, material, closed=True, cap=(False, False)):
        made = []
        for points, share in zip(rings, weights):
            line = []
            for p in points:
                v = bm.verts.new(p)
                for bone, value in share.items():
                    if value > 0.001:
                        v[deform][names.index(bone)] = value
                line.append(v)
            made.append(line)
        n = len(made[0])
        for a, b in zip(made, made[1:]):
            for i in range(n if closed else n - 1):
                j = (i + 1) % n
                f = bm.faces.new((a[i], a[j], b[j], b[i]))
                f.material_index = material
                f.smooth = True
        for want, line in zip(cap, (made[0], made[-1])):
            if want:
                f = bm.faces.new(line)
                f.material_index = material
                f.smooth = True
        return made

    def plate(points_in, share, material, thick, out_of):
        """A bent sheet with a body: the inner rows and the same ones pushed out, closed around the rim."""
        outer = []
        for row in points_in:
            outer.append([p + (p - out_of(p)).normalized() * thick for p in row])
        loops = []
        n = len(points_in[0])
        for row_in, row_out in zip(points_in, outer):
            loops.append(row_out + row_in[::-1])
        shares = [share] * len(loops) if isinstance(share, dict) else share
        skin(loops, shares, material, True, (True, True))
        return n

    # palm of leather: rings from the cuff to the knuckles; at the thumb side there is the mound
    rows = []
    for z, wide, thick, x, y in ((0.085, 0.034, 0.030, 0, 0), (0.050, 0.034, 0.028, 0, 0), (0.026, 0.035, 0.025, 0, 0.001), (0.006, 0.040, 0.020, 0.001, 0.002), (-0.016, 0.045, 0.0185, 0.001, 0.002), (-0.038, 0.047, 0.0165, 0.001, 0.001), (-0.058, 0.047, 0.0140, 0.001, 0.001), (-0.068, 0.043, 0.0110, 0.001, 0.001)):
        rows.append(ring(V((x, y, z)), V((0, 1, 0)), V((1, 0, 0)), wide, thick, 28, power=2.8))
    for i, row in enumerate(rows):
        for p in row:
            # the hollow of the hand, and the two mounds
            if p.x > 0:
                p.x -= 0.0050 * math.exp(-((p.y - 0.002) / 0.018) ** 2 - ((p.z + 0.030) / 0.020) ** 2)
                p.x += 0.0065 * math.exp(-((p.y - 0.027) / 0.014) ** 2 - ((p.z + 0.004) / 0.022) ** 2)
                p.x += 0.0045 * math.exp(-((p.y + 0.028) / 0.014) ** 2 - ((p.z + 0.012) / 0.026) ** 2)
    made = skin(rows, [{"hand_l": 1 - k, "fore_l": k} for k in (1.0, 0.75, 0.35, 0.08, 0, 0, 0, 0)], LEATHER, True, (False, True))
    # finer where the mark is seen: the inside of the palm gets its own material and image
    inside = [f for f in bm.faces if f.calc_center_median().x > 0.004 and -0.066 < f.calc_center_median().z < 0.012 and abs(f.normal.x if f.normal.length else 1) >= 0]
    for f in inside:
        f.material_index = PALM

    def finger(name, at, parts, r, spread):
        way = THUMB_WAY if name == "thumb" else V((0, math.sin(math.radians(spread)), -math.cos(math.radians(spread))))
        side = hinge(name)
        side = (side - way * side.dot(way)).normalized()
        back = side.cross(way).normalized()
        if name != "thumb" and back.x > 0 or name == "thumb" and back.dot(V((-1, 0.3, 0))) < 0:
            back = -back
        bones = ["%s_%d" % (name, i) for i in range(3)]
        rings, shares = [], []
        here = at - way * 0.014
        rings.append(ring(here, side, back, r * 1.02, r * 0.98, 14, power=2.2))
        shares.append({"hand_l": 1.0})
        here = at.copy()
        for i, long in enumerate(parts):
            size = r * (1 - 0.10 * i)
            before = bones[i - 1] if i else "hand_l"
            for part, share, puff in ((0.0, 0.5, 0.98), (0.16, 0.92, 1.0), (0.5, 1.0, 0.97), (0.84, 1.0, 0.95)):
                c = here + way * long * part
                rings.append(ring(c, side, back, size * puff, size * puff * 0.94, 14, power=2.2))
                shares.append({bones[i]: share, before: 1 - share})
            here = here + way * long
        for part, small in ((-0.10, 0.80), (0.0, 0.52), (0.035, 0.18)):
            rings.append(ring(here + way * parts[2] * part, side, back, r * 0.8 * small, r * 0.76 * small, 14, power=2.0))
            shares.append({bones[2]: 1.0})
        skin(rings, shares, LEATHER, True, (True, True))
        # one plate for each part, over the back; each covers the start of the next one
        here = at.copy()
        for i, long in enumerate(parts):
            size = r * (1 - 0.10 * i)
            grid = []
            last = i == 2
            for part, puff, lift in ((-0.13, 1.20, 0.0016), (0.02, 1.27, 0.0030), (0.12, 1.16, 0.0010), (0.5, 1.10, 0.0004), (0.80, 1.09, 0.0004), (0.93 if not last else 1.02, 1.15 if not last else 0.80, 0.0012 if not last else -0.002)):
                c = here + way * long * part + back * lift
                row = ring(c, side, back, size * puff, size * puff * 1.02, 9, math.radians(4), math.radians(176), 2.2, False)
                # a ridge along the middle
                row[4] += back * 0.0014
                grid.append(row)
            axis_from, axis = here.copy(), way
            plate(grid, {bones[i]: 1.0}, IRON, 0.0016, lambda p, a=axis_from, w=axis, b=back: a + w * (p - a).dot(w) - b * 0.004)
            here = here + way * long

    for name, (at, parts, r, spread) in FINGERS.items():
        finger(name, at, parts, r, spread)
    finger("thumb", THUMB[0], THUMB[1], THUMB[2], 0.0)

    # the back of the hand: four sheets, each one over the next, as in the other hand
    share = {"hand_l": 1.0}
    for i, (top, low, wide, thick) in enumerate(((-0.036, -0.068, 0.0500, 0.0180), (-0.014, -0.044, 0.0495, 0.0215), (0.008, -0.021, 0.0465, 0.0240), (0.034, 0.001, 0.0415, 0.0265))):
        grid = []
        for k in range(5):
            f = k / 4
            z = top + (low - top) * f
            swell = 0.0014 * math.sin(math.pi * f) + (0.0012 if k == 4 else 0)
            row = ring(V((0.002, 0.001, z)), V((0, 1, 0)), V((-1, 0, 0)), wide + swell, thick + swell, 17, math.radians(-6), math.radians(186), 2.7, False)
            for n, p in enumerate(row):
                # the lower rim comes to a point in the middle, as in the other hand
                p.z -= 0.009 * (1 - abs(n - 8) / 8) ** 1.2 * f
                p.x -= 0.0022 * (1 - abs(n - 8) / 8) ** 3
            grid.append(row)
        plate(grid, share, IRON, 0.0018, lambda p: V((0.004, 0, p.z)))
        rim = [[p + V((-0.0022, 0, 0.0016 * s)) for p in grid[4]] for s in (1.4, -0.6)]
        plate(rim, share, GOLD, 0.0014, lambda p: V((0.004, 0, p.z)))
    for name, (at, _parts, r, _s) in FINGERS.items():
        # a boss over each knuckle
        c = at + V((-r * 0.95, 0, 0.004))
        rings = [ring(c + V((-0.0065 * math.sin(a), 0, 0)), V((0, 1, 0)), V((0, 0, 1)), 0.0098 * math.cos(a), 0.0115 * math.cos(a), 12, power=2.0) for a in (0.0, 0.45, 0.9, 1.3)]
        skin(rings, [share] * 4, IRON, True, (True, True))
    bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces])

    for f in bm.faces:
        n = f.normal
        axis = max(range(3), key=lambda i: abs(n[i]))
        for loop in f.loops:
            p = loop.vert.co
            if f.material_index == PALM:
                # the whole image is the square around the mark, that lies in the hollow; up is to the fingers
                loop[uv].uv = (0.5 - (p.y - 0.002) / (2 * MARK_HALF), 0.5 + (p.z + 0.028) / (2 * MARK_HALF))
            else:
                loop[uv].uv = V(((p.y, p.z), (p.x, p.z), (p.x, p.y))[axis]) * 7.0
    mesh = bpy.data.meshes.new("Gauntlet")
    bm.to_mesh(mesh)
    bm.free()
    mesh.set_sharp_from_angle(angle=math.radians(42))
    for title in ("glove", "plate", "trim", "palm"):
        mesh.materials.append(bpy.data.materials.new(title))
    ob = bpy.data.objects.new("Gauntlet", mesh)
    bpy.context.collection.objects.link(ob)
    for name in names:
        ob.vertex_groups.new(name=name)
    return ob
