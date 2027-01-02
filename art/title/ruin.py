"""The ruin where the hero of the title stands: the broken arch, its piers, the floor of slabs and the ivy. Nothing bought, all of it made here.
Seen from (0, 0, 3.2) along +Y, as far.py does. The stone is laid from three sides by scenes/title/title_stone.gdshader, so there is no UV.
Usage: blender -b --factory-startup --python art/title/ruin.py      It writes assets/title/ruin.glb
"""
import bpy, bmesh, math, os, random
from mathutils import Matrix, Vector, noise

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'title', 'ruin.glb'))
HALF = math.tan(math.radians(20.0))


def at(x, y, far):
    return Vector(((x - 0.5) * 2 * HALF * 16 / 9 * far, far, 3.2 + (0.45 - y) * 2 * HALF * far))


def worn(bm, large=0.03, small=0.010, seed=0.0):
    """Old stone: no edge is straight."""
    bm.normal_update()
    for v in bm.verts:
        p = v.co
        push = noise.noise(Vector((p.x * 1.7 + seed, p.y * 1.7, p.z * 1.7))) * large + noise.noise(Vector((p.x * 7, p.y * 7 + seed, p.z * 7))) * small
        chip = max(0.0, noise.noise(Vector((p.x * 3.1, p.y * 3.1 + 7, p.z * 3.1 + seed))) - 0.35) * large * 3
        v.co = p + v.normal * (push - chip)


def finish(bm, name, smooth=40):
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    me.set_sharp_from_angle(angle=math.radians(smooth))
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def sweep(bm, path, profile, across, joint=0.55, end_broken=(False, False)):
    """A profile (along the normal of the curve, across) carried along a path. Every joint of the stones is a groove."""
    length, rings = 0.0, []
    for i, p in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        way = (b - a).normalized()
        out = across.cross(way).normalized()
        if i:
            length += (p - path[i - 1]).length
        groove = 1.0 - 0.035 * (1.0 if (length % joint) < 0.05 else 0.0)
        ring = []
        for u, v in profile:
            q = p + out * u * groove + across * v * groove
            if (i == 0 and end_broken[0]) or (i == len(path) - 1 and end_broken[1]):
                q += way * noise.noise(q * 4.0) * 0.45
            ring.append(bm.verts.new(q))
        rings.append(ring)
    n = len(profile)
    for a, b in zip(rings, rings[1:]):
        for k in range(n):
            bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    for ring, flip in ((rings[0], False), (rings[-1], True)):
        bm.faces.new(ring[::-1] if flip else ring)


def moulding(size, deep):
    """The section of a rib: a round roll in front of two steps."""
    points = []
    for k in range(9):
        a = math.pi * (k / 8.0) + math.pi / 2
        points.append((math.cos(a) * 0.17, math.sin(a) * 0.20))
    points = [(u - 0.30, v) for u, v in points]
    side = [(-0.24, -0.26), (-0.12, -0.27), (-0.10, -0.38), (0.06, -0.40), (0.08, -0.50), (0.42, -0.50)]
    done = [(u, -v) for u, v in side[::-1]] + points + side
    return [(u * size, v * deep) for u, v in done]


def curve(center, radius, a, b, plane_y, steps):
    return [Vector((center[0] + math.cos(a + (b - a) * k / steps) * radius, plane_y, center[1] + math.sin(a + (b - a) * k / steps) * radius)) for k in range(steps + 1)]


def lathe(bm, x, y, rings, sides, lobes=0.0, turn=0.0):
    """A pier turned around: rings of (radius, height). lobes: the thin columns around it."""
    last = None
    for r, z in rings:
        ring = []
        for k in range(sides):
            a = math.tau * k / sides + turn
            q = r * (1.0 + lobes * (abs(math.cos(a * 4)) ** 0.6 - 0.45))
            ring.append(bm.verts.new((x + math.cos(a) * q, y + math.sin(a) * q, z)))
        if last:
            for k in range(sides):
                bm.faces.new((last[k], last[(k + 1) % sides], ring[(k + 1) % sides], ring[k]))
        last = ring
    bm.faces.new(last)


def pier(bm, x, y, foot, top, r, sides=64):
    """Base with two rings, clustered shaft, capital that opens."""
    steps = [(r * 1.75, foot), (r * 1.75, foot + .16), (r * 1.66, foot + .19), (r * 1.50, foot + .21), (r * 1.58, foot + .27), (r * 1.50, foot + .34), (r * 1.22, foot + .38), (r * 1.30, foot + .44), (r * 1.16, foot + .50)]
    lathe(bm, x, y, steps, sides, 0.05)
    shaft = []
    z = foot + .46
    while z < top - .62:
        shaft += [(r, z), (r, z + .46), (r * .965, z + .475), (r * .965, z + .49)]
        z += .505
    shaft.append((r, top - .60))
    lathe(bm, x, y, shaft, sides, 0.26)
    cap = [(r * 1.02, top - .64), (r * 1.16, top - .60), (r * 1.16, top - .54), (r * 1.03, top - .50), (r * 1.10, top - .38), (r * 1.28, top - .24), (r * 1.55, top - .15), (r * 1.60, top - .10), (r * 1.50, top - .07), (r * 1.72, top - .03), (r * 1.72, top + .06)]
    lathe(bm, x, y, cap, sides, 0.10)


def leaves_of_capital(bm, x, y, top, r):
    for k in range(14):
        a = math.tau * k / 14
        way, side = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
        base = Vector((x, y, top - .50)) + way * r * 1.05
        line = [(0.0, 0.0, .05), (.03, .14, .075), (.11, .26, .06), (.19, .30, .03), (.20, .25, .004)]
        old = None
        for out, up, wide in line:
            p = base + way * out + Vector((0, 0, up))
            pair = [bm.verts.new(p - side * wide), bm.verts.new(p + way * .025), bm.verts.new(p + side * wide)]
            if old:
                bm.faces.new((old[0], old[1], pair[1], pair[0])); bm.faces.new((old[1], old[2], pair[2], pair[1]))
            old = pair


def block(bm, center, half, turn=0.0, cuts=3):
    """A worked stone with enough points to be worn."""
    part = bmesh.new()
    bmesh.ops.create_cube(part, size=2.0)
    bmesh.ops.subdivide_edges(part, edges=part.edges, cuts=cuts, use_grid_fill=True)
    spin = Matrix.Translation(center) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Diagonal((*half, 1))
    for v in part.verts:
        # corners come in
        away = sorted(abs(c) for c in v.co)
        if away[1] > 0.95:
            v.co *= 0.955
        v.co = spin @ v.co
    me = bpy.data.meshes.new('t'); part.to_mesh(me); part.free()
    bm.from_mesh(me); bpy.data.meshes.remove(me)


def masonry(bm, x0, x1, y, z0, z1, thick, seed, top=None, hole=None, high=0.42):
    """A wall of courses. top(x): where it is broken. hole(x, z): True where there is no stone."""
    pick = random.Random(seed)
    z, row = z0, 0
    while z < z1:
        h = high * pick.uniform(.8, 1.15)
        x = x0 - pick.uniform(0, .5)
        while x < x1:
            w = pick.uniform(.45, 1.0)
            cx, cz = x + w / 2, z + h / 2
            if not (top and cz > top(cx) + pick.uniform(-.18, .18)) and not (hole and hole(cx, cz)) and cx < x1:
                block(bm, Vector((cx, y + pick.uniform(-.03, .03), cz)), (w / 2 - .012, thick / 2, h / 2 - .012), pick.uniform(-.015, .015), 2)
            x += w
        z += h
        row += 1


def main_arch():
    """The pier at 38 % of the picture and the arch that rises from it, out of the picture."""
    far = 14.5
    foot, top = 1.05, 4.25
    x = at(.385, .5, far).x
    bm = bmesh.new()
    pier(bm, x, far, foot, top, .36)
    pier(bm, x - .62, far + .25, foot, top, .24, 48)
    worn(bm, .022, .007, 2)
    leaves_of_capital(bm, x, far, top, .36)
    finish(bm, 'pier')
    bm = bmesh.new()
    across = Vector((0, 1, 0))
    c, r = 2.95, 2.95 - x + .18
    sweep(bm, curve((c, top), r, math.pi, math.pi * .565, far, 70), moulding(.80, 1.15), across)
    # a second, thinner one behind, and the rib that goes back into the dark
    sweep(bm, curve((c + .1, top), r + .62, math.pi, math.pi * .56, far + .3, 60), moulding(.45, .7), across)
    sweep(bm, curve((x - 2.6, top), 2.35, 0, math.pi * .46, far - .1, 50), moulding(.55, .9), across)
    worn(bm, .030, .010, 5)
    finish(bm, 'arch')
    # the opening over the arch: a ring and its points, two thin lancets
    bm = bmesh.new()
    thin = [(math.cos(math.tau * k / 8) * .065, math.sin(math.tau * k / 8) * .10) for k in range(8)]
    for cx, cz, rr in ((x - .50, 7.25, .50), (x - .62, 6.15, .34), (x + .22, 8.3, .44)):
        sweep(bm, curve((cx, cz), rr, 0, math.tau, far + .1, 40), thin, across, 9)
        for k in range(4):
            a = math.tau * k / 4 + .78
            sweep(bm, curve((cx + math.cos(a) * rr * .52, cz + math.sin(a) * rr * .52), rr * .44, a - 2.0, a + 2.0, far + .1, 16), [(u * .7, v * .8) for u, v in thin], across, 9)
    for dx, z0, z1 in ((-1.08, 4.3, 9.0), (-.62, 4.3, 5.8), (-.28, 4.3, 5.9), (-.02, 6.2, 8.0), (-1.3, 4.3, 9.0)):
        sweep(bm, [Vector((x + dx, far + .1, z0 + (z1 - z0) * k / 12)) for k in range(13)], thin, across, .6)
    worn(bm, .02, .008, 8)
    finish(bm, 'tracery')
    # what it stands on
    bm = bmesh.new()
    masonry(bm, x - 2.9, x + .78, far + .15, -.25, foot, 1.25, 4, lambda q: foot + .02, high=.36)
    block(bm, Vector((x - .25, far, foot - .04)), (.95, .72, .10), 0, 3)
    worn(bm, .035, .012, 3)
    finish(bm, 'plinth', 35)
    return x, far


def dark_side(x, far):
    """The left: the wall behind the words, with blind arches, almost without light."""
    bm = bmesh.new()

    def window(q, z):
        if z > 5.3 and q > x - 1.55:
            return True
        for cx, half, low, high in ((x - 1.02, .17, 2.2, 3.7),):
            d = abs(q - cx)
            if z > low and z < high and d < half or z >= high and math.hypot(d + half, z - high) < half * 2:
                return True
        return False
    masonry(bm, -15, x - .55, far + 1.2, -.2, 10.0, .8, 9, hole=window, high=.5)
    # no light comes through the joints
    for a, b, low, high in ((-15, x - 1.24, -.3, 10.0), (x - 1.24, x - .6, -.3, 2.2), (x - 1.24, x - .6, 4.15, 5.3), (x - .82, x - .6, 2.1, 4.2)):
        block(bm, Vector(((a + b) / 2, far + 1.25, (low + high) / 2)), ((b - a) / 2, .25, (high - low) / 2), 0, 2)
    worn(bm, .05, .012, 4)
    finish(bm, 'wall', 35)
    bm = bmesh.new()
    across = Vector((0, 1, 0))
    for cx, half, low, high in ((x - 1.02, .20, 2.2, 3.7),):
        sweep(bm, [Vector((cx - half, far + .75, low + (high - low) * k / 10)) for k in range(10)] + curve((cx + half, high), half * 2, math.pi, math.pi * 2 / 3, far + .75, 16), moulding(.28, .5), across, 9)
        sweep(bm, [Vector((cx + half, far + .75, low + (high - low) * k / 10)) for k in range(10)] + curve((cx - half, high), half * 2, 0, math.pi / 3, far + .75, 16), moulding(-.28, .5), across, 9)
    for px in (-9.2, -4.35):
        pier(bm, px, far + .5, 0.0, 5.2, .30, 40)
    for a, b in ((-9.2, -4.35), (-4.35, x - .4), (-14, -9.2)):
        half = (b - a) / 2
        sweep(bm, curve((b, 5.2), half * 2, math.pi, math.pi * 2 / 3, far + .45, 30), moulding(.5, .8), across)
        sweep(bm, curve((a, 5.2), half * 2, 0, math.pi / 3, far + .45, 30), moulding(-.5, .8), across)
    worn(bm, .025, .008, 7)
    finish(bm, 'blind')


def left_column():
    """Close to the lens, at the edge of the picture."""
    far = 7.2
    x = at(-.005, .5, far).x
    bm = bmesh.new()
    pier(bm, x, far, 1.55, 9.0, .40)
    worn(bm, .03, .009, 12)
    finish(bm, 'column')
    return x, far


def right_corbel():
    """The other foot of a vault that is gone, over the right corner."""
    far = 9.0
    a = at(.985, .255, far)
    bm = bmesh.new()
    across = Vector((0, 1, 0))
    r = 2.9
    sweep(bm, curve((a.x - r, a.z), r, 0, math.pi * .40, far, 50), moulding(-.52, .85), across, end_broken=(False, True))
    sweep(bm, curve((a.x - r + .1, a.z), r + .55, 0, math.pi * .30, far + .2, 40), moulding(-.40, .7), across, end_broken=(False, True))
    sweep(bm, curve((a.x + 3.0, a.z), 2.9, math.pi, math.pi * .6, far, 40), moulding(.52, .85), across)
    lathe(bm, a.x + .05, far, [(.02, a.z - 1.05), (.10, a.z - .95), (.16, a.z - .80), (.12, a.z - .74), (.20, a.z - .55), (.30, a.z - .30), (.42, a.z - .16), (.44, a.z - .10), (.38, a.z - .07), (.50, a.z - .02), (.50, a.z + .08)], 40, .08)
    masonry(bm, a.x + .15, a.x + 6, far + .5, a.z - .7, 11, .8, 17, hole=lambda q, z: z < a.z + math.sqrt(max(0, 2.9 ** 2 - min(abs(q - a.x - 3.0), 2.9) ** 2)) + .1, high=.45)
    worn(bm, .03, .01, 21)
    finish(bm, 'corbel')


# the edge of the floor, seen from above: everything is inside of it
EDGE = [(-16, 2.0), (1.9, 2.0), (2.3, 6.5), (2.9, 8.4), (3.5, 10.2), (4.45, 12.0), (4.7, 13.0), (3.6, 13.75), (2.2, 13.9), (.6, 14.3), (-.6, 15.0), (-1.6, 17), (-16, 17)]


def inside(x, y):
    hit = False
    for (ax, ay), (bx, by) in zip(EDGE, EDGE[1:] + EDGE[:1]):
        if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
            hit = not hit
    return hit


def floor():
    """Slabs of many shapes: a grid that was pushed about, some joined, each one settled its own way."""
    pick = random.Random(6)
    step = .80
    nx, ny = 27, 14
    x0, y0 = -15.5, 1.5
    spot = {(i, j): Vector((x0 + i * step + pick.uniform(-.27, .27) + (j % 2) * .3, y0 + j * step * 1.38 + pick.uniform(-.24, .24))) for i in range(nx + 1) for j in range(ny + 1)}
    cells, used = [], set()
    for j in range(ny):
        for i in range(nx):
            if (i, j) in used:
                continue
            kind = pick.random()
            if kind < .22 and i + 1 < nx and (i + 1, j) not in used:
                used |= {(i, j), (i + 1, j)}
                cells.append([spot[i, j], spot[i + 1, j], spot[i + 2, j], spot[i + 2, j + 1], spot[i + 1, j + 1], spot[i, j + 1]] if i + 2 <= nx else [])
            elif kind < .42:
                used.add((i, j))
                a, b, c, d = spot[i, j], spot[i + 1, j], spot[i + 1, j + 1], spot[i, j + 1]
                if pick.random() < .5:
                    m, n = a.lerp(b, pick.uniform(.35, .65)), d.lerp(c, pick.uniform(.35, .65))
                    cells += [[a, m, n, d], [m, b, c, n]]
                else:
                    cells += [[a, b, c], [a, c, d]]
            else:
                used.add((i, j))
                cells.append([spot[i, j], spot[i + 1, j], spot[i + 1, j + 1], spot[i, j + 1]])
    whole = bmesh.new()
    for cell in cells:
        if not cell:
            continue
        mid = sum(cell, Vector((0, 0))) / len(cell)
        if not inside(mid.x, mid.y) or pick.random() < .035:
            continue
        # drawn in, for the joint
        ring = [p + (mid - p).normalized() * pick.uniform(.03, .065) for p in cell]
        area = [Vector((p.x, p.y, 0)) for p in ring]
        bm = bmesh.new()
        face = bm.faces.new([bm.verts.new(p) for p in area])
        if face.normal.z < 0 or face.calc_area() == 0:
            face.normal_flip()
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=5, use_grid_fill=True)
        rim = {v for e in bm.edges if e.is_boundary for v in e.verts}
        seed = pick.uniform(0, 90)
        tilt, sink = Vector((pick.gauss(0, .014), pick.gauss(0, .014))), pick.gauss(0, .014)
        for v in bm.verts:
            p = v.co.copy()
            v.co.z = sink + (p.x - mid.x) * tilt.x + (p.y - mid.y) * tilt.y + noise.noise(Vector((p.x * 1.6 + seed, p.y * 1.6, 1))) * .018 + noise.noise(Vector((p.x * 6, p.y * 6 + seed, 1))) * .006
            if v in rim:
                v.co.z -= .022
                v.co.x += noise.noise(Vector((p.x * 5, p.y * 5, seed))) * .05
                v.co.y += noise.noise(Vector((p.x * 5, p.y * 5, seed + 9))) * .05
        out = bmesh.ops.extrude_edge_only(bm, edges=[e for e in bm.edges if e.is_boundary])
        for v in out['geom']:
            if isinstance(v, bmesh.types.BMVert):
                v.co.z -= .30
                v.co.x += (mid.x - v.co.x) * .03
                v.co.y += (mid.y - v.co.y) * .03
        me = bpy.data.meshes.new('t'); bm.to_mesh(me); bm.free()
        whole.from_mesh(me); bpy.data.meshes.remove(me)
    finish(whole, 'slabs', 50)
    # earth between them, a little under
    bm = bmesh.new()
    step, grid = .25, {}
    for i in range(0, 84):
        for j in range(0, 62):
            x, y = -15.8 + i * step, 1.8 + j * step
            if inside(x, y):
                grid[i, j] = bm.verts.new((x, y, -.060 + noise.noise(Vector((x * 1.2, y * 1.2, 4))) * .035))
    for (i, j), v in list(grid.items()):
        if all(k in grid for k in ((i + 1, j), (i + 1, j + 1), (i, j + 1))):
            bm.faces.new((v, grid[i + 1, j], grid[i + 1, j + 1], grid[i, j + 1]))
    out = bmesh.ops.extrude_edge_only(bm, edges=[e for e in bm.edges if e.is_boundary])
    for v in out['geom']:
        if isinstance(v, bmesh.types.BMVert):
            v.co.z -= .9
    finish(bm, 'earth', 80)


def ivy(places):
    """Stems that climb or hang, with leaves as crossed cards. The image is the one of the field."""
    pick = random.Random(31)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new('UV')
    color = bm.loops.layers.color.new('Color')

    def card(p, n, size, tone):
        side = n.cross(Vector((0, 0, 1))).normalized() if abs(n.z) < .95 else Vector((1, 0, 0))
        up = side.cross(n).normalized()
        a = pick.uniform(-.9, .9)
        side, up = side * math.cos(a) + up * math.sin(a), up * math.cos(a) - side * math.sin(a)
        ring = [p - side * size * .5, p + side * size * .5, p + side * size * .5 - up * size, p - side * size * .5 - up * size]
        f = bm.faces.new([bm.verts.new(q) for q in ring])
        for loop, c in zip(f.loops, ((0, 1), (1, 1), (1, 0), (0, 0))):
            loop[uv].uv = c
            loop[color] = (*tone, 1)
    for start, way, long, front, wander, thick in places:
        p, d = start.copy(), way.normalized()
        for _ in range(int(long / .05)):
            d = (d + Vector((pick.gauss(0, wander), pick.gauss(0, wander * .4), pick.gauss(0, wander))) + way.normalized() * .25).normalized()
            p += d * .05
            for _ in range(thick):
                n = (front + Vector((pick.gauss(0, .5), pick.gauss(0, .4), pick.gauss(0, .5)))).normalized()
                red = pick.random() < .45
                tone = (pick.uniform(.26, .42), pick.uniform(.05, .10), pick.uniform(.03, .05)) if red else (pick.uniform(.06, .11), pick.uniform(.085, .13), pick.uniform(.03, .05))
                card(p + front * pick.uniform(0, .07) + Vector((pick.gauss(0, .06), 0, pick.gauss(0, .06))), n, pick.uniform(.07, .15), tone)
    o = finish(bm, 'ivy', 180)
    return o


bpy.ops.wm.read_factory_settings(use_empty=True)
X, FAR = main_arch()
dark_side(X, FAR)
CX, CY = left_column()
right_corbel()
floor()
FRONT = Vector((0, -1, 0))
climb = [(Vector((CX + .44 * math.sin(a), CY - .46 * math.cos(a), z)), Vector((.05 * (-1) ** i, 0, -1)), long, Vector((math.sin(a), -math.cos(a), .1)), .32, 3)
         for i, (a, z, long) in enumerate([(.9, 7.4, 4.5), (.5, 7.0, 3.4), (1.3, 6.6, 4.9), (.1, 7.2, 2.2), (1.0, 4.8, 3.0), (.3, 3.6, 1.8)])]
hang = [(Vector((X - .9 + dx, FAR - .55, z)), Vector((0, 0, -1)), long, FRONT, .22, 2) for dx, z, long in ((.0, 4.3, 1.1), (.35, 4.35, .7), (-.5, 1.1, .9), (.6, 1.1, .8), (1.3, 1.1, .6), (-1.4, 1.1, .9))]
r = at(.985, .255, 9.0)
hang += [(Vector((r.x + dx, 8.55, z)), Vector((0, 0, -1)), long, FRONT, .2, 2) for dx, z, long in ((-.15, 5.6, 1.0), (.25, 6.0, 1.6), (.6, 6.2, 1.9), (1.2, 6.6, 1.4))]
ivy(climb + hang)
for o in bpy.data.objects:
    print('PART', o.name, len(o.data.polygons))
os.makedirs(os.path.dirname(OUT), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_materials='NONE', export_yup=True, export_vertex_color='ACTIVE', export_all_vertex_colors=True)
