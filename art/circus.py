"""Canvas pieces of the circus kingdom: blender -b --factory-startup --python art/circus.py [-- photo.png]
Metres. Blender +Y is the way in (Godot -Z). On canvas, UV.x counts stripes, UV.y is metres, COLOR.r is shade and COLOR.g is stripe width / 4."""
import bpy, math, os, random, sys
from mathutils import Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "models", "circus")
os.makedirs(OUT, exist_ok=True)
V = Vector


def wob(x, y=0.0, z=0.0, s=1.0):
    return noise.noise(V((x * s, y * s, z * s)))


class Model:
    def __init__(self, name):
        self.name, self.parts = name, {}

    def part(self, mat):
        return self.parts.setdefault(mat, dict(v=[], f=[], uv=[], c=[]))

    def grid(self, mat, nu, nv, point, uv, shade=None, wide=None, wrap=False):
        """point(s, t) and uv(s, t) with s, t from 0 to 1."""
        p = self.part(mat); base = len(p["v"])
        for j in range(nv + 1):
            for i in range(nu + 1):
                s, t = i / nu, j / nv
                p["v"].append(V(point(0.0 if wrap and i == nu else s, t))); p["uv"].append(uv(s, t))
                p["c"].append((shade(s, t) if shade else 1.0, wide(s, t) / 4 if wide else 0.35, 0.0, 1.0))
        for j in range(nv):
            for i in range(nu):
                a = base + j * (nu + 1) + i
                p["f"].append((a, a + 1, a + nu + 2, a + nu + 1))

    def tube(self, mat, points, r, sides=8, r2=None, cap=True):
        points = [V(q) for q in points]; p = self.part(mat); base = len(p["v"]); n = len(points); gone = 0.0
        side = None
        for k, q in enumerate(points):
            d = (points[min(k + 1, n - 1)] - points[max(k - 1, 0)]).normalized()
            if side is None:
                side = d.orthogonal().normalized()
            side = (side - d * side.dot(d)).normalized(); up = d.cross(side)
            if k: gone += (q - points[k - 1]).length
            rr = r + ((r2 if r2 is not None else r) - r) * k / max(n - 1, 1)
            for i in range(sides + 1):
                a = math.tau * i / sides
                p["v"].append(q + (side * math.cos(a) + up * math.sin(a)) * rr); p["uv"].append((i / sides, gone)); p["c"].append((1, .35, 0, 1))
        for k in range(n - 1):
            for i in range(sides):
                a = base + k * (sides + 1) + i
                p["f"].append((a, a + 1, a + sides + 2, a + sides + 1))
        if cap:
            for k in (0, n - 1):
                row = [base + k * (sides + 1) + i for i in range(sides)]
                p["f"].append(tuple(reversed(row)) if k == 0 else tuple(row))

    def box(self, mat, c, size, turn=0.0):
        c = V(c); p = self.part(mat); x, y, z = (s / 2 for s in size)
        for n_, u, w, hn, hu, hw in ((V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1)), x, y, z), (V((0, 1, 0)), V((-1, 0, 0)), V((0, 0, 1)), y, x, z), (V((0, 0, 1)), V((1, 0, 0)), V((0, 1, 0)), z, x, y)):
            for sg in (1, -1):
                b = len(p["v"])
                for a, e in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    q = n_ * sg * hn + u * a * sg * hu + w * e * hw
                    q = V((q.x * math.cos(turn) - q.y * math.sin(turn), q.x * math.sin(turn) + q.y * math.cos(turn), q.z))
                    p["v"].append(c + q); p["uv"].append((a * hu, e * hw)); p["c"].append((1, .35, 0, 1))
                p["f"].append((b, b + 1, b + 2, b + 3))

    def hang(self, mat, a, b, sag, r=0.05, n=14, sides=6):
        a, b = V(a), V(b)
        pts = [a.lerp(b, i / n) + V((0, 0, -4 * sag * (i / n) * (1 - i / n))) for i in range(n + 1)]
        self.tube(mat, pts, r, sides); return pts

    def build(self, move=None):
        objs = []
        for mat, p in self.parts.items():
            me = bpy.data.meshes.new(self.name + "_" + mat)
            me.from_pydata([move(v) if move else v for v in p["v"]], [], p["f"]); me.update()
            uv = me.uv_layers.new(name="UV"); col = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
            for l in me.loops:
                uv.data[l.index].uv = p["uv"][l.vertex_index]; col.data[l.index].color = p["c"][l.vertex_index]
            sharp = mat in ("wood_box", "crate")
            me.polygons.foreach_set("use_smooth", [not sharp] * len(me.polygons))
            me.materials.append(material(mat))
            o = bpy.data.objects.new(me.name, me); bpy.context.scene.collection.objects.link(o); objs.append(o)
        return objs


COLORS = dict(canvas=(.5, .1, .1), canvas_eyes=(.5, .1, .1), rope=(.35, .27, .17), wood=(.16, .11, .08), iron=(.05, .05, .06), glow=(1, .6, .2), gold=(.7, .45, .12), dark=(.02, .025, .04), flag=(.4, .05, .06), wood_box=(.2, .14, .1))


def material(name):
    m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name); m.use_nodes = True; m.use_backface_culling = False
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value = (*COLORS[name], 1); b.inputs["Roughness"].default_value = .8
    if name == "glow":
        b.inputs["Emission Color"].default_value = (1, .55, .2, 1); b.inputs["Emission Strength"].default_value = 6
    return m


# --- shapes ------------------------------------------------------------------------------------------------

def skirt(m, at, high, foot, stripes, seed, top=.18, power=1.7, lobes=9, deep=.13, lean=(0, 0), hem=.35, nu=144, nv=30):
    """A pole wrapped in canvas that opens towards the ground."""
    x0, y0 = at
    def r(a, t):
        fold = math.sin(a * lobes + seed + 1.3 * math.sin(a * 2 + seed)) * .6 + math.sin(a * lobes * 2.3 + seed * 2) * .25
        return (top + (foot - top) * t ** power) * (1 + deep * fold * min(1, .25 + t))
    def point(s, t):
        a = s * math.tau; q = r(a, t)
        z = high * (1 - t) + (hem * max(0, wob(math.cos(a) * 3 + seed, math.sin(a) * 3)) if t == 1 else 0)
        return (x0 + math.cos(a) * q + lean[0] * (1 - t), y0 + math.sin(a) * q + lean[1] * (1 - t), z)
    m.grid("canvas", nu, nv, point, lambda s, t: (s * stripes, t * high), lambda s, t: (1 - .35 * t ** 3) * max(.4, min(1, .80 + .30 * math.sin(s * math.tau * lobes + seed + 1.3 * math.sin(s * math.tau * 2 + seed)))), lambda s, t: max(.12, math.tau * r(s * math.tau, t) / stripes), True)


def folds(x, seed):
    """Heavy cloth: wide sharp-backed folds with small ones between them."""
    k = x * 1.9 + seed + .9 * math.sin(x * .53 + seed)
    return (1 - abs(math.sin(k * .5))) ** 1.5 * .55 + math.sin(x * 4.6 + seed) * .06 - .2


def hollow(f): return max(.42, min(1, .62 + f * 1.15))


def wall(m, a, b, za, zb, sag, seed, wide=1.55, start=0.0, nv=16, belly=.35):
    """Canvas hung between two pole tops, down to a torn hem."""
    a, b = V((*a, 0)), V((*b, 0)); L = (b - a).length; d = (b - a) / L; out = V((d.y, -d.x, 0)); n = max(10, int(L * 5))
    def top(s): return za + (zb - za) * s - 4 * sag * s * (1 - s)
    def point(s, t):
        x = s * L; hi = top(s); low = .25 * max(0, wob(x * 1.1, seed)) + .1 * (int(x * 1.7) % 2)
        near = min(s, 1 - s) * L
        pleat = folds(x, seed)
        pull = math.exp(-near * .8) * math.sin(math.atan2((1 - t) * hi + .5, near + .4) * 13) * .12
        off = belly * math.sin(math.pi * min(1, t * 1.05)) * (.5 + .5 * math.sin(math.pi * s)) + (pleat * (.25 + t) + pull) * (1 if t > 0 else 0)
        q = a + d * x + out * off
        return (q.x, q.y, hi + (low - hi) * t)
    m.grid("canvas", n, nv, point, lambda s, t: (start + s * round(L / wide), t * top(s)), lambda s, t: hollow(folds(s * L, seed)) * (1 - .4 * t ** 3), lambda s, t: L / round(L / wide))


def stake(m, at, lean=(0, 0), h=.9):
    x, y = at
    m.tube("wood", [(x, y, -.3), (x + lean[0], y + lean[1], h)], .10, 7, .085)
    m.tube("rope", [(x + lean[0] * .7 + math.cos(a) * .12, y + lean[1] * .7 + math.sin(a) * .12, h * .68 + a * .012) for a in [i * .7 for i in range(28)]], .025, 5)


def lantern(m, at, s=1.0):
    x, y, z = at
    m.tube("iron", [(x, y, z), (x, y, z - .16 * s)], .012 * s, 5)
    m.tube("iron", [(x, y, z - .14 * s), (x, y, z - .26 * s)], .03 * s, 6, .17 * s)
    m.tube("glow", [(x, y, z - .28 * s), (x, y, z - .62 * s)], .115 * s, 6, .10 * s)
    m.tube("iron", [(x, y, z - .62 * s), (x, y, z - .70 * s)], .15 * s, 6)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        m.tube("iron", [(x + math.cos(a) * .145 * s, y + math.sin(a) * .145 * s, z - .25 * s), (x + math.cos(a) * .13 * s, y + math.sin(a) * .13 * s, z - .66 * s)], .012 * s, 4)


def flag(m, at, seed, L=1.5):
    x, y, z = at
    m.grid("flag", 12, 4, lambda s, t: (x + s * L, y + math.sin(s * 7 + seed) * .14 * s, z - t * .7 * (1 - s * .75) - s * .28 + .06 * math.sin(s * 9 + t * 2)), lambda s, t: (s, t))


def crown(m, at, r, lean=(0, 0)):
    c = V(at); axis = V((lean[0], lean[1], 1)).normalized(); side = axis.orthogonal().normalized(); up = axis.cross(side); n = 96
    def ring(a, h, rr):
        dent = 1 - .16 * math.exp(-((a - 1.2) / .35) ** 2) - .10 * math.exp(-((a - 4.4) / .3) ** 2)
        return c + (side * math.cos(a) + up * math.sin(a)) * rr * dent + axis * h
    def tip(a):
        k = (a / math.tau * 8) % 1; return .55 + .75 * (1 - abs(k * 2 - 1)) ** 1.15
    for inner in (0, 1):
        m.grid("gold", n, 6, lambda s, t: ring(s * math.tau, r * t * tip(s * math.tau), r * (1 + .16 * t) * (.94 if inner else 1)), lambda s, t: (s * 8, t), None, None, True)
    for h in (.04, .30):
        m.tube("gold", [ring(math.tau * i / 48, r * h, r * 1.03) for i in range(49)], r * .055, 7, cap=False)
    for i in range(8):
        a = math.tau * (i + .5) / 8; q = ring(a, r * 1.34, r * 1.17)
        m.tube("gold", [q + axis * r * d for d in (-.09, -.06, 0, .06, .09)], 0, 8) if False else ball(m, "gold", q, r * .085)


def ball(m, mat, c, r):
    m.grid(mat, 10, 6, lambda s, t: (c[0] + r * math.sin(t * math.pi) * math.cos(s * math.tau), c[1] + r * math.sin(t * math.pi) * math.sin(s * math.tau), c[2] - r * math.cos(t * math.pi)), lambda s, t: (s, t), None, None, True)


# --- the gate: a face of canvas, whose smile is the way in ---------------------------------------------------

POLE, TOP = 10.4, 18.4


def gate():
    m = Model("gate")
    def lip(x): return 8.3 + 2.7 * (abs(x) / 9.4) ** 2.2
    def brow(x):
        k = abs(x) / POLE; return TOP - .6 - 2.1 * (1 - k * k) + .25 * math.sin(x * .55 + .8)
    def face(s, t):
        x = -9.9 + 19.8 * s; hi, lo = brow(x), lip(x)
        lo += .10 * wob(x * 2.3, 4.0) - (.22 * max(0, wob(x * 1.3, 9.0)))
        hung = min(abs(x - h) for h in (-9.9, -4.3, 1.0, 5.6, 9.9))
        pleat = folds(x, 1.7) * .62
        pull = math.exp(-hung * 1.1) * .22 * (1 - t) - .30 * math.exp(-((t - .97) / .08) ** 2) * .4
        y = -.55 * math.sin(math.pi * t) - pleat * (.2 + t) + pull
        return (x, y, hi + (lo - hi) * t)
    m.grid("canvas_eyes", 200, 56, face, lambda s, t: (19.8 * s / 1.65, t * 8), lambda s, t: (.35 + .65 * hollow(folds(-9.9 + 19.8 * s, 1.7))) * (1 - .55 * max(0, t - .86) / .14), lambda s, t: 1.65)
    # the lining: a second skin behind, dark, that makes the lip thick and the eyes deep
    m.grid("dark", 80, 6, lambda s, t: (-9.7 + 19.4 * s, 1.7 - 1.3 * max(0, t - .7) / .3, brow(-9.7 + 19.4 * s) - .15 + (lip(-9.7 + 19.4 * s) + .12 - brow(-9.7 + 19.4 * s)) * t), lambda s, t: (s, t))
    # what is seen from inside: the same stripes, behind the lining
    m.grid("canvas", 120, 12, lambda s, t: (-9.75 + 19.5 * s, 1.85 - 1.3 * max(0, t - .7) / .3 + folds(-9.75 + 19.5 * s, 4.0) * .5 * (1 - t), brow(-9.75 + 19.5 * s) - .1 + (lip(-9.75 + 19.5 * s) + .06 - brow(-9.75 + 19.5 * s)) * t), lambda s, t: (19.5 * s / 1.65 + 40, t * 8), lambda s, t: hollow(-folds(-9.75 + 19.5 * s, 4.0)), lambda s, t: 1.65)
    m.hang("rope", (-POLE, 0, TOP - .4), (POLE, 0, TOP - .4), 2.0, .075, 40, 7)
    # two cheeks: poles wrapped in canvas, held back like curtains
    for sx in (-1, 1):
        skirt(m, (sx * POLE, .3), TOP, 4.2, 12, 2.0 + sx, .30, 1.6, 9, .20, (0, 0), .5, 200, 36)
        skirt(m, (sx * (POLE - .5), .8), 11.6, 3.8, 10, 5.0 + sx, .55, 1.25, 7, .2, (sx * .5, -.5), .8, 150, 24)
        m.tube("wood", [(sx * POLE, .3, 9), (sx * POLE + .1, .3, TOP + 1.7)], .19, 9, .13)
        for k in range(3):
            m.tube("rope", [(sx * POLE + math.cos(a) * .33, .3 + math.sin(a) * .33, TOP - .2 + k * .11 + a * .012) for a in [i * .45 for i in range(15)]], .055, 6)
        # the belt that ties the curtain
        belt = [(sx * (POLE - .1) + math.cos(a) * 1.45, .3 + math.sin(a) * 1.45, 10.2 + .12 * math.sin(a * 3)) for a in [math.tau * i / 32 for i in range(33)]]
        m.tube("rope", belt, .085, 7, cap=False)
        # the lacing of the mouth, half undone
        for i, (x, z, sag) in enumerate(((3.0, 7.4, 1.2), (4.6, 5.6, 1.5), (6.2, 8.8, .6))):
            a = (sx * x, -.35, lip(x) + .28); b = (sx * (7.6 + .5 * i), -.9, z - (.6 if sx > 0 else 0))
            m.hang("rope", a, b, sag, .07, 18, 7)
            m.tube("iron", [(a[0] + .15 * math.cos(q), a[1] - .05, a[2] + .15 * math.sin(q)) for q in [math.tau * j / 12 for j in range(13)]], .04, 6, cap=False)
            if i < 2:
                m.tube("rope", [(a[0], a[1], a[2]), (a[0] + .1, a[1] - .05, a[2] - .7), (a[0] - .04, a[1], a[2] - 1.5 - i * .4)], .065, 6)
        # guys
        for x, y, h in ((5.2, -8.6, TOP - .6), (1.0, -9.6, TOP - 5), (9.5, -7.0, TOP - 1)):
            q = (sx * (POLE + x - 1), y); m.hang("rope", (sx * POLE, .1, h), (*q, .6), .5, .05, 16, 6); stake(m, q, (sx * .12, -.22))
    # walls that go on to both sides
    for sx in (-1, 1):
        spots = [(sx * POLE, .6, TOP - 1.2), (sx * 19.5, 1.6, 14.6), (sx * 28.5, 4.4, 12.6), (sx * 37.5, 9.0, 10.6), (sx * 46, 15.5, 10.0)]
        for i in range(4):
            a, b = spots[i], spots[i + 1]
            if sx > 0: wall(m, a[:2], b[:2], a[2], b[2], 1.1, 3.1 * i + sx, start=i * 7)
            else: wall(m, b[:2], a[:2], b[2], a[2], 1.1, 3.1 * i + sx, start=i * 7)
            m.hang("rope", a, b, 1.05, .055, 18, 6)
            m.tube("wood", [(b[0], b[1] + .1, -.3), (b[0] + .1 * sx, b[1] + .1, b[2] + 1.3)], .17, 8, .11)
            q = (b[0] + sx * .6, b[1] - 6.0); m.hang("rope", b, (*q, .6), .4, .045, 14, 6); stake(m, q, (0, -.2))
    return m


def side(name, seed):
    """16 m of the wall that closes the circus, along X. Its inside looks at -Y (Godot +Z)."""
    m = Model(name); high = 11.0
    wall(m, (-8, 0), (0, .5), high, high + 1.2, 1.0, seed, start=int(seed * 3)); wall(m, (0, .5), (8, 0), high + 1.2, high, 1.0, seed + 2, start=int(seed * 3) + 5)
    for x, y, h in ((-8, 0, high), (0, .5, high + 1.2)):
        m.tube("wood", [(x, y + .1, -.3), (x + .12, y + .1, h + 1.4)], .17, 8, .11)
        q = (x + .8, y - 5.4); m.hang("rope", (x, y, h), (*q, .6), .4, .045, 12, 6); stake(m, q, (0, -.2))
    m.hang("rope", (-8, 0, high), (0, .5, high + 1.2), .95, .055, 14, 6); m.hang("rope", (0, .5, high + 1.2), (8, 0, high), .95, .055, 14, 6)
    return m


def side_a(): return side("side_a", 1.0)
def side_b(): return side("side_b", 4.0)


def lamp():
    m = Model("lamp"); lantern(m, (0, 0, 0), 1.0); return m


# --- the rest of the town ------------------------------------------------------------------------------------

def tent(name, r, high, eave, stripes, seed, door=.17, lean=(0, 0)):
    m = Model(name); n = stripes * 12
    def out(a): return 1 + .03 * math.cos(a * stripes / 2)
    def roof(s, t):
        a = s * math.tau; k = .04 + .96 * t; q = r * 1.10 * k * out(a)
        z = high - (high - eave) * (1 - (1 - t) ** 1.75) - .10 * r * math.sin(math.pi * t) * abs(math.sin(a * stripes / 4)) * .35
        return (math.cos(a) * q + lean[0] * (1 - t), math.sin(a) * q + lean[1] * (1 - t), z)
    m.grid("canvas", n, 16, roof, lambda s, t: (s * stripes, t * r * 1.5), lambda s, t: 1 - .1 * t, lambda s, t: math.tau * r * max(t, .06) / stripes, True)
    drop = max(.35, r * .16)
    def valance(s, t):
        a = s * math.tau; q = r * 1.115 * out(a); return (math.cos(a) * q, math.sin(a) * q, eave - t * drop * (.45 + .55 * abs(math.sin(a * stripes / 2))))
    m.grid("canvas", n, 3, valance, lambda s, t: (s * stripes, t * drop), None, lambda s, t: math.tau * r / stripes, True)
    # the opening looks at -Y
    a0 = -math.pi / 2 + door * math.pi; span = math.tau - 2 * door * math.pi
    def side(s, t):
        a = a0 + s * span; f = math.sin(a * stripes * 1.5 + seed) * .045 * r ** .5; q = r * (1 + .05 * t) + f * (.3 + t)
        return (math.cos(a) * q, math.sin(a) * q, (eave - .04) * (1 - t) + .18 * max(0, wob(a * 5, seed)) * (t == 1))
    m.grid("canvas", n, 8, side, lambda s, t: (s * span / math.tau * stripes, t * eave), lambda s, t: 1 - .4 * t ** 2, lambda s, t: math.tau * r / stripes)
    m.grid("dark", 24, 2, lambda s, t: (math.cos(a0 + s * span) * r * .93, math.sin(a0 + s * span) * r * .93, eave * (1 - t)), lambda s, t: (s, t))
    top = (lean[0], lean[1], high)
    m.tube("wood", [(lean[0] * .96, lean[1] * .96, high - .3), (lean[0] * 1.08, lean[1] * 1.08, high + r * .22 + .35)], .045 + r * .008, 7)
    return m, top


def stall():
    m, top = tent("stall", 2.3, 5.1, 2.55, 14, 1.0, .24, (.35, .1))
    flag(m, (top[0] + .03, top[1], top[2] + .85), 1.0, 1.1)
    m.box("wood_box", (0, -1.95, .95), (2.7, .55, .09)); m.box("wood_box", (0, -1.85, .47), (2.5, .1, .9))
    for i in range(6):
        a = math.tau * i / 6 + .5; p = (math.cos(a) * 2.5, math.sin(a) * 2.5, 2.5); q = (math.cos(a) * 4.0, math.sin(a) * 4.0)
        m.hang("rope", p, (*q, .3), .1, .025, 6, 5); m.tube("wood", [(*q, -.1), (q[0] * 1.02, q[1] * 1.02, .42)], .05, 6)
    lantern(m, (.9, -2.3, 2.35), .8)
    return m


def bigtop():
    m, top = tent("bigtop", 27.0, 39.0, 9.5, 28, 2.0, .07, (5.5, 0))
    # two lower peaks at the sides
    for x, y, r, h, st, sd in ((-20, -8, 11, 24, 16, 1.4), (21, -7, 12, 21, 16, 3.0)):
        k, t = tent("x", r, h, 8.0, st, sd, .05, (1.2 if x < 0 else 2.2, 0))
        for mat, p in k.parts.items():
            mine = m.part(mat); b = len(mine["v"]); mine["v"] += [v + V((x, y, 0)) for v in p["v"]]; mine["uv"] += p["uv"]; mine["c"] += p["c"]; mine["f"] += [tuple(i + b for i in f) for f in p["f"]]
        flag(m, (x + t[0], y, h + 2.6), sd, 4.5)
    m.tube("wood", [(5.3, 0, 37), (6.0, 0, 42), (7.4, 0, 45.5)], .5, 9, .3)
    crown(m, (6.0, 0, 39.6), 3.5, (.34, -.10))
    for i in range(14):
        a = math.tau * i / 14 + .2; p = (math.cos(a) * 29.5, math.sin(a) * 29.5, 9.3); q = (math.cos(a) * 38, math.sin(a) * 38)
        m.hang("rope", p, (*q, .5), .5, .09, 8, 5); m.tube("wood", [(*q, -.3), (q[0] * 1.01, q[1] * 1.01, 1.3)], .16, 6)
    return m


def arena():
    """The inside of the great tent. The way in is at -Y and the stage at +Y; the middle of the ring is the origin."""
    m = Model("arena"); R, eave, high, st = 29.0, 9.5, 27.0, 44
    def fold(a): return math.sin(a * st * 1.5) * .16 + math.sin(a * 17 + 1) * .12
    m.grid("canvas", st * 12, 10, lambda s, t: (math.cos(s * math.tau) * (R + fold(s * math.tau) * (.3 + t)), math.sin(s * math.tau) * (R + fold(s * math.tau) * (.3 + t)), eave * (1 - t)), lambda s, t: (s * st, t * eave), lambda s, t: (.72 + 1.3 * fold(s * math.tau)) * (1 - .3 * t), lambda s, t: math.tau * R / st, True)
    def roof(s, t):
        a = s * math.tau; k = .05 + .95 * t; q = (R + .4) * k
        return (math.cos(a) * q, math.sin(a) * q, high - (high - eave) * (1 - (1 - t) ** 1.55) - 1.1 * math.sin(math.pi * t) * abs(math.sin(a * st / 8)))
    m.grid("canvas", st * 10, 24, roof, lambda s, t: (s * st, t * 34), lambda s, t: .55 + .45 * abs(math.sin(s * math.tau * st / 8)), lambda s, t: math.tau * R * max(t, .06) / st, True)
    drop = 1.5
    m.grid("canvas", st * 10, 4, lambda s, t: (math.cos(s * math.tau) * (R - .5), math.sin(s * math.tau) * (R - .5), eave + .2 - t * drop * (.35 + .65 * abs(math.sin(s * math.tau * st / 2)))), lambda s, t: (s * st, t * drop), None, lambda s, t: math.tau * R / st, True)
    for i in range(8):
        a = math.tau * (i + .5) / 8
        m.hang("rope", (math.cos(a) * 1.2, math.sin(a) * 1.2, high - 1.5), (math.cos(a) * 28, math.sin(a) * 28, eave), 1.2, .07, 20, 6)
    # the benches: five steps at each side, behind a striped fence
    steps = [(16.8, 0.0)]
    for k in range(5):
        r, h = 16.8 + 2 * k, .9 + .6 * k
        steps += [(r, h), (r + 1.0, h), (r + 1.0, h + .42), (r + 1.5, h + .42), (r + 1.5, h), (r + 2.0, h)]
    long = [0.0]
    for i in range(1, len(steps)): long.append(long[-1] + math.dist(steps[i], steps[i - 1]))
    for a0, a1 in ((math.radians(-73), math.radians(60)), (math.radians(120), math.radians(253))):
        n = 72; last = len(steps) - 1
        def at(s, t): i = round(t * last); a = a0 + (a1 - a0) * s; return (math.cos(a) * steps[i][0], math.sin(a) * steps[i][0], steps[i][1])
        m.grid("wood_box", n, last, at, lambda s, t: ((a1 - a0) * s * 20, long[round(t * last)]))
        m.grid("canvas", n * 3, 3, lambda s, t: (math.cos(a0 + (a1 - a0) * s) * 16.72, math.sin(a0 + (a1 - a0) * s) * 16.72, 1.02 * (1 - t)), lambda s, t: (s * 44, t), lambda s, t: 1 - .4 * t, lambda s, t: .9)
        m.tube("wood", [(math.cos(a0 + (a1 - a0) * i / 60) * 16.74, math.sin(a0 + (a1 - a0) * i / 60) * 16.74, 1.04) for i in range(61)], .06, 6)
        for a in (a0, a1):
            for k in range(5):
                r, h = 16.8 + 2 * k, .9 + .6 * k; c = (math.cos(a) * (r + 1), math.sin(a) * (r + 1), h / 2); m.box("wood_box", c, (2.0, .08, h), a)
    # the curb of the ring, open to the door and to the stage
    for a0, a1 in ((math.radians(-80), math.radians(80)), (math.radians(100), math.radians(260))):
        def curb(s, t): a = a0 + (a1 - a0) * s; b = math.pi * t; q = 13.6 + math.cos(b) * .3; return (math.cos(a) * q, math.sin(a) * q, .06 + math.sin(b) * .42)
        m.grid("canvas", 160, 8, curb, lambda s, t: (s * 40, t * .9), None, lambda s, t: .95)
    # the stage
    m.box("wood_box", (0, 22.0, .55), (15.0, 9.4, 1.1))
    m.grid("canvas", 120, 3, lambda s, t: (-7.5 + 15 * s, 17.24 + .05 * math.sin(s * 90), 1.08 * (1 - t)), lambda s, t: (s * 16, t), None, lambda s, t: .94)
    for i in range(3): m.box("wood_box", (0, 16.95 - .55 * i, .55 - .18 * (i + 1) - .09), (3.6 + .5 * i, .56, 1.1 - .36 * (i + 1) + .18))
    # its curtain, held open over the throne
    def cloth(s, t):
        x = -8.6 + 17.2 * s; open_ = max(0, 1 - abs(x) / 3.4); f = (1 - abs(math.sin(x * 2.4))) ** 1.4 * .5
        return (x, 25.6 - f * (.4 + .6 * t), 11.0 - 9.9 * t * (1 - .55 * open_ ** .6))
    m.grid("flag", 170, 12, cloth, lambda s, t: (s, t))
    m.grid("dark", 2, 2, lambda s, t: (-6 + 12 * s, 26.2, 9 * t), lambda s, t: (s, t))
    m.grid("flag", 120, 5, lambda s, t: (-9 + 18 * s, 24.6 + .2 * math.sin(s * 60), 11.3 - t * (1.0 + 1.5 * abs(math.sin(s * math.pi * 4)))), lambda s, t: (s, t))
    for i in range(4): m.hang("gold", (-9 + 4.5 * i, 24.45, 10.4), (-4.5 + 4.5 * i, 24.45, 10.4), 1.6, .05, 14, 6)
    m.tube("wood", [(-9.4, 24.9, 11.3), (9.4, 24.9, 11.3)], .16, 8)
    for i in range(9):
        x = -6.4 + 1.6 * i; m.tube("iron", [(x, 17.5, 1.1), (x, 17.5, 1.24)], .16, 8, .20); ball(m, "glow", (x, 17.52, 1.33), .11)
    # the flaps of the door
    for sx in (-1, 1):
        m.grid("flag", 40, 8, lambda s, t: (sx * (1.7 + 2.6 * s), -26.6 + .16 * math.sin(s * 22), 5.6 * (1 - t)), lambda s, t: (s, t))
    m.grid("dark", 2, 2, lambda s, t: (-2.6 + 5.2 * s, -27.8, 5.4 * t), lambda s, t: (s, t)); m.grid("flag", 60, 3, lambda s, t: (-4.4 + 8.8 * s, -26.75 + .1 * math.sin(s * 40), 6.4 - t * 1.3), lambda s, t: (s, t))
    return m


def trapeze():
    """It hangs from the origin."""
    m = Model("trapeze")
    for sx in (-1, 1): m.tube("rope", [(sx * .62, 0, 0), (sx * .55, 0, -9.0)], .025, 5)
    m.tube("wood", [(-.85, 0, -9.0), (.85, 0, -9.0)], .05, 8); return m


def post():
    m = Model("post")
    m.tube("wood", [(0, 0, -.3), (.05, 0, 2.4), (-.03, .02, 5.3)], .11, 8, .08)
    m.tube("wood", [(-.05, 0, 4.75), (.95, 0, 4.95)], .05, 7); m.tube("rope", [(math.cos(a) * .13, math.sin(a) * .13, 4.66 + a * .012) for a in [i * .6 for i in range(28)]], .03, 5)
    lantern(m, (.88, 0, 4.9), 1.0)
    return m


def garland():
    """A string of lamps 8 m long, along +X, hung at height 0."""
    m = Model("garland"); pts = m.hang("rope", (0, 0, 0), (8, 0, 0), .9, .022, 24, 5)
    for i in range(2, 23, 3):
        q = pts[i]; m.tube("iron", [q, q - V((0, 0, .09))], .025, 6); ball(m, "glow", q - V((0, 0, .16)), .085)
    return m


def carousel():
    m = Model("carousel"); R = 4.6
    m.tube("wood", [(0, 0, 0), (0, 0, .5)], R, 40)
    m.tube("canvas", [(0, 0, .02), (0, 0, .46)], R * 1.012, 40, cap=False)
    m.tube("wood", [(0, 0, .4), (0, 0, 5.4)], .55, 14, .45)
    st = 20; n = st * 8
    m.grid("canvas", n, 10, lambda s, t: (math.cos(s * math.tau) * R * 1.08 * max(t, .03), math.sin(s * math.tau) * R * 1.08 * max(t, .03), 6.7 - 1.9 * (1 - (1 - t) ** 1.6)), lambda s, t: (s * st, t * 5), None, lambda s, t: math.tau * R * max(t, .06) / st, True)
    m.grid("canvas", n, 3, lambda s, t: (math.cos(s * math.tau) * R * 1.09, math.sin(s * math.tau) * R * 1.09, 4.85 - t * .75 * (.5 + .5 * abs(math.sin(s * math.pi * st)))), lambda s, t: (s * st, t), None, lambda s, t: math.tau * R / st, True)
    for i in range(10):
        a = math.tau * i / 10
        if i in (3, 7): continue
        m.tube("iron", [(math.cos(a) * 3.5, math.sin(a) * 3.5, .45), (math.cos(a) * 3.5, math.sin(a) * 3.5, 5.3)], .045, 7)
    m.tube("wood", [(0, 0, 6.5), (0, 0, 7.6)], .09, 7)
    return m


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(3); made = {}
    for f in (gate, side_a, side_b, lamp, stall, bigtop, post, garland, carousel, arena, trapeze):
        objs = f().build(); made[f.__name__] = objs
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs: o.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f.__name__ + ".glb"), use_selection=True, export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_tangents=False, export_image_format="NONE")
        print("MADE", f.__name__, sum(len(p.vertices) - 2 for o in objs for p in o.data.polygons), "triangles")
    if "--" in sys.argv:
        # a quick look: stripes by UV, a camera at the eyes of the game
        for name in ("canvas", "canvas_eyes"):
            nt = material(name).node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            u = nt.nodes.new("ShaderNodeUVMap"); x = nt.nodes.new("ShaderNodeSeparateXYZ"); w = nt.nodes.new("ShaderNodeMath"); w.operation = "PINGPONG"; w.inputs[1].default_value = 1; g = nt.nodes.new("ShaderNodeMath"); g.operation = "MODULO"; g.inputs[1].default_value = 2
            h = nt.nodes.new("ShaderNodeMath"); h.operation = "GREATER_THAN"; h.inputs[1].default_value = 1; mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"
            nt.links.new(u.outputs[0], x.inputs[0]); nt.links.new(x.outputs[0], g.inputs[0]); nt.links.new(g.outputs[0], h.inputs[0]); nt.links.new(h.outputs[0], mx.inputs[0])
            mx.inputs[6].default_value = (.32, .05, .06, 1); mx.inputs[7].default_value = (.62, .52, .36, 1); nt.links.new(mx.outputs[2], b.inputs["Base Color"])
        for o in made["bigtop"]: o.location = (14, 105, 0)
        for o in made["stall"]: o.location = (-9, 24, 0)
        for o in made["post"]: o.location = (-5, 28, 0)
        for o in made["garland"]: o.location = (-5, 28, 4.8)
        for o in made["carousel"]: o.location = (1, 52, 0); o.rotation_euler = (.12, -.2, 0)
        s = bpy.context.scene; bpy.ops.mesh.primitive_plane_add(size=500)
        cam = bpy.data.cameras.new("c"); cam.lens_unit = "FOV"; cam.angle = math.radians(74); co = bpy.data.objects.new("c", cam); s.collection.objects.link(co); co.location = (0, -21, 4.0); co.rotation_euler = (math.radians(97), 0, 0); s.camera = co
        l = bpy.data.lights.new("s", "SUN"); l.energy = 3; o = bpy.data.objects.new("s", l); s.collection.objects.link(o); o.rotation_euler = (.8, .3, -.5)
        w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (.35, .42, .55, 1); bg.inputs[1].default_value = .7
        for e in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
            try: s.render.engine = e; break
            except TypeError: pass
        s.render.resolution_x, s.render.resolution_y = 1344, 756; s.render.filepath = os.path.abspath(sys.argv[sys.argv.index("--") + 1]); bpy.ops.render.render(write_still=True)
