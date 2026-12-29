"""Mirror duelist: skin in two pieces (body with skirt, legs), bones and weights. She stands SIZE metres high with the fan."""
import math
import os
import bmesh
import bpy
import numpy as np
from mathutils import Matrix
import mesh
from mesh import smooth
from rig import Rig

HERE = os.path.dirname(os.path.abspath(__file__))
TRIPO = os.path.join(HERE, "..", "tripo")
SIZE = 2.6
CX = .0365  # her middle, in the model 1 m high
# side bones: distance to the middle, y, z. The left one has +
SIDE = {"clav": (.018, -.036, .755), "arm": (.0715, -.033, .742), "fore": (.100, -.028, .628), "hand": (.1545, -.028, .505),
        "fa": (.172, -.027, .470), "fb": (.1735, -.027, .449), "tip": (.162, -.027, .424), "ta": (.151, -.038, .4887), "tb": (.149, -.040, .465), "tt": (.148, -.040, .445),
        "grip": (.1595, -.028, .4600),
        "leg": (.031, -.052, .535), "shin": (.0255, -.100, .325), "foot": (.0135, -.124, .098), "toe": (.0125, -.168, .022), "toe_end": (.012, -.204, .004)}
MID = {"hips": (-.042, .555), "spine": (-.045, .610), "spine2": (-.048, .655), "chest": (-.045, .700), "neck": (-.042, .772), "head": (-.045, .802), "top": (-.045, .90)}
ANGLES = (15, 45, 75, 105, 135, 165)
ROWS = (.45, .335, .22, .11, .012)


def bones(rows):
    m = lambda k: (CX, *MID[k])
    s = lambda k, w: (CX + w * SIDE[k][0], *SIDE[k][1:])
    out = {"hips": (None, m("hips"), m("spine")), "spine": ("hips", m("spine"), m("spine2")), "spine2": ("spine", m("spine2"), m("chest")),
           "chest": ("spine2", m("chest"), m("neck")), "neck": ("chest", m("neck"), m("head")), "head": ("neck", m("head"), m("top"))}
    for t, w in (("r", -1), ("l", 1)):
        chain = lambda *k: [("%s_%s" % (a, t), b and "%s_%s" % (b, t), s(a, w), s(c, w)) for a, b, c in k]
        for n, p, a, b in chain(("clav", None, "arm"), ("arm", "clav", "fore"), ("fore", "arm", "hand"), ("hand", "fore", "fa"), ("fa", "hand", "fb"), ("fb", "fa", "tip"),
                                ("ta", "hand", "tb"), ("tb", "ta", "tt"), ("leg", None, "shin"), ("shin", "leg", "foot"), ("foot", "shin", "toe"), ("toe", "foot", "toe_end")):
            out[n] = (p or ("chest" if n[0] == "c" else "hips"), a, b)
        g = s("grip", w)
        out["prop_" + t] = ("hand_" + t, g, (g[0], g[1], g[2] + .03))
    chains = {}
    for c, (angle, line) in rows.items():
        names = ["%s_%d" % (c, i) for i in range(len(line) - 1)]
        for i, b in enumerate(names):
            out[b] = (names[i - 1] if i else "hips", line[i], line[i + 1])
        chains[c] = (names, angle)
    return {b: (p, np.array(a) * SIZE, np.array(z) * SIZE) for b, (p, a, z) in out.items()}, chains


def hem(p):
    """Where each column of the skirt passes, read in the skin itself."""
    out = {}
    ang = np.degrees(np.arctan2(p[:, 0] - CX, -(p[:, 1] + .045)))
    far = np.hypot(p[:, 0] - CX, p[:, 1] + .045)
    for w, t in ((-1, "r"), (1, "l")):
        for a in ANGLES:
            line = []
            for z in ROWS:
                near = (np.abs((ang - w * a + 180) % 360 - 180) < 14) & (np.abs(p[:, 2] - z) < .02) & (np.abs(p[:, 0] - CX) < (.12 if z > .4 else .3))
                line.append(np.median(far[near]) if near.sum() > 20 else np.nan)
            line = np.array(line); ok = ~np.isnan(line)
            line = np.interp(np.arange(len(line)), np.nonzero(ok)[0], line[ok])
            r = math.radians(w * a)
            out["skirt%s%d" % (t, a)] = (w * a, [(CX + math.sin(r) * f, -.045 - math.cos(r) * f, z) for f, z in zip(line, ROWS)])
    return out


def past(q, joint, way, wide):
    way = np.asarray(way, float) / np.linalg.norm(way)
    return smooth((q - np.asarray(joint)) @ way, -wide, wide)


def limb(q, joints, wides):
    """Weights along a limb, a plane in the middle of each bend."""
    j = [np.array(a) for a in joints]
    u = [(b - a) / np.linalg.norm(b - a) for a, b in zip(j, j[1:])]
    go = [np.ones(len(q))]
    for i, w in enumerate(wides):
        go.append(past(q, j[i + 1], u[i] + u[i + 1], w) * go[-1])
    go.append(np.zeros(len(q)))
    return [a - b for a, b in zip(go, go[1:])]


def body_weights(p, e, rows):
    x, y, z = p.T
    n = len(p); W = {}
    d = np.abs(x - CX)

    def put(where, parts):
        for b in W:
            W[b][where] = 0
        for b, v in parts.items():
            W.setdefault(b, np.zeros(n))[where] += v
    # trunk
    cut = [("hips", None, 0), ("spine", .610, .028), ("spine2", .655, .028), ("chest", .700, .028)]
    up = [np.ones(n)] + [smooth(z, c - w, c + w) for _, c, w in cut[1:]] + [np.zeros(n)]
    put(slice(None), {cut[i][0]: up[i] - up[i + 1] for i in range(4)})
    # the head with the fan and the ruff is one hard piece; the neck is between
    lab = mesh.islands(e, n, z > .7785)
    top = np.zeros(n, bool); top[lab >= 0] = lab[lab >= 0] == np.bincount(lab[lab >= 0]).argmax()
    # low tips of the fan and of the ruff
    low = mesh.islands(e, n, (z > .755) & ((y > -.012) | (y < -.066)) & (d < .10))
    for k in np.unique(low[low >= 0]):
        me = low == k
        if (top & me).any() and z[me].mean() > .79:
            top |= me
    core = np.hypot(x - CX, y + .042) < .03
    h = np.where(core & (y > -.075), smooth(z, .788, .815), 1.0)
    put(top, {"head": h[top], "neck": 1 - h[top]})
    col = ~top & (z > .752) & (d < .034)
    k = smooth(z, .755, .775)
    put(col, {"neck": k[col], "chest": 1 - k[col]})
    # arms
    hard = top.copy()
    for t, w in (("r", -1), ("l", 1)):
        s = {a: np.array((CX + w * b[0], b[1], b[2])) for a, b in SIDE.items()}
        side = (x - CX) * w
        lowarm = mesh.islands(e, n, (z < .694) & (z > .40) & (side > .045))
        arm = np.zeros(n, bool)
        for k in np.unique(lowarm[lowarm >= 0]):
            me = lowarm == k
            if z[me].max() > .66 and side[me].max() > .12:
                arm |= me
        high = (z >= .69) & (side > .040) & ~top & (z < .81)
        root = smooth(side, .046, .064)
        full = arm | high
        root = np.where(arm, 1.0, root)
        q = p[full]
        a, f, h = limb(q, [s["arm"], s["fore"], s["hand"], s["fa"]], [.013, .008])
        r = root[full]
        plate = smooth(z[full], .695, .740) * .5
        old = {b: W[b][full].copy() for b in ("spine2", "chest")}
        parts = {"chest": old["chest"] * (1 - r), "spine2": old["spine2"] * (1 - r), "arm_" + t: a * r * (1 - plate), "clav_" + t: a * r * plate, "fore_" + t: f * r, "hand_" + t: h * r}
        put(full, parts)
        # fingers: four together, thumb alone
        index = np.nonzero(arm & (z < .50))[0]; q = p[index]; off = (q[:, 0] - CX) * w
        thumb = (off < .1555) & (q[:, 2] < .4885) & (q[:, 2] > .4425) & ((off < .1515) | (q[:, 2] < .468))
        for mine, names, js in ((~thumb, ("fa", "fb"), ("hand", "fa", "fb", "tip")), (thumb, ("ta", "tb"), ("hand", "ta", "tb", "tt"))):
            i = index[mine]; g = p[i]
            keep, one, two = limb(g, [s[k] for k in js], [.005, .004])
            for b in ("fore_", "hand_"):
                W[b + t][i] *= keep if b == "hand_" else 1
            hand = 1 - W["fore_" + t][i]
            W["hand_" + t][i] = hand * keep
            for b, v in zip(names, (one, two)):
                W.setdefault(b + "_" + t, np.zeros(n))[i] = hand * v
        hard |= arm & (z < .60)
    # skirt
    rest = z < .47
    for t in "rl":
        for b in ("arm_", "fore_", "hand_", "fa_", "fb_", "ta_", "tb_"):
            rest &= W[b + t] < .01
    i = np.nonzero(rest)[0]; q = p[i]
    ang = np.degrees(np.arctan2(q[:, 0] - CX, -(q[:, 1] + .045))) % 360
    cols = sorted((a % 360, c) for c, (a, _) in rows.items())
    down = [smooth(-q[:, 2], -.465, -.395)] + [smooth(-q[:, 2], -r - .03, -r + .03) for r in ROWS[1:-1]] + [np.zeros(len(q))]
    put(i, {"hips": 1 - down[0]})
    for k, (a, c) in enumerate(cols):
        near = np.clip(1 - np.abs((ang - a + 180) % 360 - 180) / 30, 0, 1)
        for r in range(4):
            W.setdefault("%s_%d" % (c, r), np.zeros(n))[i] += near * (np.minimum(down[r], 1) - down[r + 1]) if r else near * (down[0] - down[1])
    # soft along the skin, except where metal is one piece
    names = list(W); m = np.stack([W[b] for b in names], 1); m = np.maximum(m, 0); m /= np.maximum(m.sum(1, keepdims=True), 1e-9)
    s = mesh.soften(m, e, 3)
    m = np.where(hard[:, None], m, s)
    return {b: m[:, k] for k, b in enumerate(names)}


def make_leg(leg):
    """The left leg as Tripo made it, closed and longer at the top, and its mirror for the right side."""
    me = leg.data
    bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, .402), plane_no=(0, 0, 1), clear_outer=True)
    # loose splinters of the cut are not leg
    seen, best = set(), []
    for v in bm.verts:
        if v in seen:
            continue
        part, todo = [], [v]; seen.add(v)
        while todo:
            a = todo.pop(); part.append(a)
            for x in a.link_edges:
                b = x.other_vert(a)
                if b not in seen:
                    seen.add(b); todo.append(b)
        best = max(best, part, key=len)
    best = set(best)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v not in best], context="VERTS")
    # three plates over the thigh, one above the other: the last piece of the leg that Tripo made, repeated
    band = [f for f in bm.faces if all(v.co.z > .348 for v in f.verts)]
    rim = [x for x in bm.edges if x.is_boundary and all(v.co.z > .40 for v in x.verts)]
    ring = [v.co for x in rim for v in x.verts]; heart = sum(ring, ring[0] * 0) / len(ring)
    for k in (1, 2, 3):
        got = bmesh.ops.duplicate(bm, geom=band + list({x for f in band for x in f.edges}) + list({v for f in band for v in f.verts}))["geom"]
        t = k * .043 / (.535 - heart.z)
        go = (t * (CX + SIDE["leg"][0] - heart.x), t * (SIDE["leg"][1] - heart.y))
        for v in got:
            if isinstance(v, bmesh.types.BMVert):
                v.co = (heart.x + (v.co.x - heart.x) * (1.05 - .02 * k) + go[0], heart.y + (v.co.y - heart.y) * (1.05 - .03 * k) + go[1], v.co.z + k * .043)
    for z, slim in ((.45, .97), (.50, .86), (.535, .6)):
        got = bmesh.ops.extrude_edge_only(bm, edges=rim)["geom"]
        vs = [g for g in got if isinstance(g, bmesh.types.BMVert)]
        rim = [g for g in got if isinstance(g, bmesh.types.BMEdge)]
        mid = sum((v.co for v in vs), vs[0].co * 0) / len(vs)
        go = np.interp(z, (.402, .535), (mid.x, CX + SIDE["leg"][0])), np.interp(z, (.402, .535), (mid.y, SIDE["leg"][1]))
        for v in vs:
            v.co = (go[0] + (v.co.x - mid.x) * slim, go[1] + (v.co.y - mid.y) * slim, z)
    bmesh.ops.holes_fill(bm, edges=rim, sides=0)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    two = bm.copy()
    for v in two.verts:
        v.co.x = 2 * CX - v.co.x
    bmesh.ops.reverse_faces(two, faces=two.faces)
    bm.to_mesh(me); bm.free()
    other = leg.copy(); other.data = me.copy(); other.name = "leg_r"; bpy.context.scene.collection.objects.link(other)
    two.to_mesh(other.data); two.free()
    leg.name = "leg_l"
    for o in (leg, other):
        for f in o.data.polygons:
            f.use_smooth = True
    return leg, other


def build(faces=46000, leg_faces=7000):
    o = mesh.load(os.path.join(TRIPO, "mirror_duelist_v1_surfaced.glb")); o.name = "body"
    me = o.data; p = mesh.points(me); e = mesh.edges(me); x, y, z = p.T
    metal = mesh.soften(mesh.colors(me, "ORM")[:, 2], e, 3)
    left = (z < .47) & (x > .031) & (x < .1065) & (y < -.02) & (metal > .45)
    lab = mesh.islands(e, len(p), left); u, c = np.unique(lab[lab >= 0], return_counts=True)
    left = np.isin(lab, u[c > 150])
    # the right leg goes away: a tube along what the slices of the model show
    zs = (0, .03, .06, .1, .15, .2, .25, .3, .35, .4, .44)
    ax = np.interp(z, zs, (.026, .026, .026, .027, .020, .014, .008, .005, .006, .005, .003))
    ay = np.interp(z, zs, (-.02, -.02, -.008, .005, .008, .009, .008, -.014, -.022, -.032, -.038))
    rx = np.interp(z, zs, (.03, .03, .024, .026, .022, .026, .031, .031, .030, .031, .032)); ry = np.interp(z, zs, (.065, .065, .055, .034, .026, .027, .030, .031, .030, .030, .030))
    right = (z < .44) & (((x - ax) / rx) ** 2 + ((y - ay) / ry) ** 2 < 1)
    right |= (z < .47) & (x < .031) & (y < -.02) & (metal > .45) & (x > -.03)
    both = mesh.split(o, left | right, "legs")
    q = mesh.points(both.data); keep = q[:, 0] > .031
    lab = mesh.islands(mesh.edges(both.data), len(q), np.ones(len(q), bool))
    big = lab == np.bincount(lab[keep & (q[:, 1] < -.05)]).argmax()
    leg = mesh.split(both, big, "leg"); bpy.data.objects.remove(both)
    mesh.thin(o, faces); mesh.thin(leg, leg_faces)
    legs = make_leg(leg)
    p = mesh.points(o.data); rows = hem(p[p[:, 2] < .47])
    B, chains = bones(rows)
    W = body_weights(p, mesh.edges(o.data), rows)
    WL = []
    for l, t, w in zip(legs, "lr", (1, -1)):
        s = [np.array((CX + w * SIDE[a][0], *SIDE[a][1:])) for a in ("leg", "shin", "foot", "toe", "toe_end")]
        q = mesh.points(l.data)
        v = limb(q, s, [.018, .010, .008])
        heel = (q[:, 2] < .075) & (q[:, 1] > -.135)  # the high heel belongs to the foot, not to the toes
        v[2] = np.where(heel, 1, v[2]); v[3] = np.where(heel, 0, v[3]); v[1] = np.where(heel, 0, v[1])
        WL.append({b + "_" + t: k for b, k in zip(("leg", "shin", "foot", "toe"), v)})
    for ob in (o, *legs):
        ob.data.transform(Matrix.Scale(SIZE, 4))
    r = Rig("duelist", B)
    r.dress(o, W)
    for l, w in zip(legs, WL):
        r.dress(l, w)
    o.data.materials[0].use_backface_culling = False
    r.chains = chains
    r.parts = [o, *legs]
    return r


def rapier(length=1.42):
    """Handle at the origin, blade along -Y, the bow of the guard towards -X (over the fingers of the right hand)."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(TRIPO, "boss_weapons_v1.glb"))
    new = [a for a in bpy.data.objects if a not in before]; o = next(a for a in new if a.type == "MESH")
    me = o.data; me.transform(Matrix.Rotation(-math.pi / 2, 4, "Z") @ o.matrix_world); o.parent = None; o.matrix_world = Matrix()
    for a in new:
        if a != o:
            bpy.data.objects.remove(a)
    p = mesh.points(me); k = 1 / (p[:, 2].max() - p[:, 2].min()); me.transform(Matrix.Scale(k, 4) @ Matrix.Translation((0, 0, -p[:, 2].min())))
    if me.has_custom_normals:
        bpy.context.view_layer.objects.active = o; bpy.ops.mesh.customdata_custom_splitnormals_clear()
    p = mesh.points(me)
    sword = mesh.split(o, p[:, 0] > .02, "rapier"); bpy.data.objects.remove(o)
    p = mesh.points(sword.data); g = p[(p[:, 2] > .87) & (p[:, 2] < .92) & (p[:, 0] > .155)]
    mid = (g.max(0) + g.min(0)) / 2; mid[2] = .885
    print("HANDLE", mid, g.max(0) - g.min(0))
    s = length / (p[:, 2].max() - p[:, 2].min())
    # -Z of the model becomes -Y
    sword.data.transform(Matrix.Rotation(-math.pi / 2, 4, "X") @ Matrix.Scale(s, 4) @ Matrix.Translation(-Matrix.Translation(mid).translation))
    p = mesh.points(sword.data); print("RAPIER", p.min(0), p.max(0))
    mesh.thin(sword, 9000)
    for f in sword.data.polygons:
        f.use_smooth = True
    return sword
