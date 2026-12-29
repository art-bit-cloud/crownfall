"""Wax bishop: one skin, its bones and weights. He stands SIZE metres high up to the tallest candle. The legs are only bones, under the robe."""
import json
import math
import os
import bpy
import numpy as np
from mathutils import Matrix
import mesh
from duelist import limb, past
from mesh import smooth
from rig import Rig, turn

HERE = os.path.dirname(os.path.abspath(__file__))
TRIPO = os.path.join(HERE, "..", "tripo")
SIZE = 3.4
MID = {"hips": (.0, .010, .500), "spine": (.0, .015, .565), "spine2": (.0, .015, .630), "chest": (.005, .010, .700), "neck": (.055, -.055, .785), "head": (.090, -.112, .790), "top": (.120, -.150, 1.0)}
SIDE = {
    "r": {"clav": (-.03, .0, .735), "arm": (-.100, -.002, .715), "fore": (-.172, -.035, .585), "hand": (-.249, -.104, .485), "fa": (-.268, -.121, .418), "fb": (-.269, -.120, .383), "tip": (-.247, -.112, .344),
          "ta": (-.239, -.128, .457), "tb": (-.231, -.134, .425), "tt": (-.227, -.132, .394), "grip": (-.249, -.118, .405)},
    "l": {"clav": (.04, .005, .735), "arm": (.100, .015, .715), "fore": (.168, .000, .588), "hand": (.222, -.050, .490), "fa": (.251, -.064, .420), "fb": (.253, -.064, .384), "tip": (.238, -.062, .344),
          "ta": (.2185, -.078, .455), "tb": (.212, -.084, .425), "tt": (.2085, -.082, .394), "grip": (.233, -.064, .405)}}
LEG = {"leg": (.060, .010, .470), "shin": (.062, -.020, .260), "foot": (.064, .010, .050), "toe": (.064, -.050, .010), "toe_end": (.064, -.080, .008)}
SLEEVE = {"r": ((-.190, -.010, .560), (-.192, -.005, .455), (-.190, .000, .350)), "l": ((.185, .025, .560), (.190, .035, .455), (.188, .040, .350))}
ANGLES = (15, 45, 75, 105, 135, 165)
ROWS = (.50, .385, .26, .13, .012)


def bones(rows):
    m = MID
    out = {"hips": (None, m["hips"], m["spine"]), "spine": ("hips", m["spine"], m["spine2"]), "spine2": ("spine", m["spine2"], m["chest"]),
           "chest": ("spine2", m["chest"], m["neck"]), "neck": ("chest", m["neck"], m["head"]), "head": ("neck", m["head"], m["top"])}
    for t, w in (("r", -1), ("l", 1)):
        s = SIDE[t]; g = {k: (w * v[0], v[1], v[2]) for k, v in LEG.items()}
        for n, p, a, b in (("clav", "chest", "clav", "arm"), ("arm", "clav_" + t, "arm", "fore"), ("fore", "arm_" + t, "fore", "hand"), ("hand", "fore_" + t, "hand", "fa"),
                           ("fa", "hand_" + t, "fa", "fb"), ("fb", "fa_" + t, "fb", "tip"), ("ta", "hand_" + t, "ta", "tb"), ("tb", "ta_" + t, "tb", "tt")):
            out["%s_%s" % (n, t)] = (p, s[a], s[b])
        for n, p, a, b in (("leg", "hips", "leg", "shin"), ("shin", "leg_" + t, "shin", "foot"), ("foot", "shin_" + t, "foot", "toe"), ("toe", "foot_" + t, "toe", "toe_end")):
            out["%s_%s" % (n, t)] = (p, g[a], g[b])
        for n, k in (("dripa_", .15), ("dripb_", .95)):
            d = np.array(s["fore"]) * (1 - k) + np.array(s["hand"]) * k
            out[n + t] = ("fore_" + t, d, d - [0, 0, .10])
        a, b, c = SLEEVE[t]
        out["sleeve%s_0" % t] = ("arm_" + t, a, b); out["sleeve%s_1" % t] = ("sleeve%s_0" % t, b, c)
        h = s["grip"]
        out["prop_" + t] = ("hand_" + t, h, (h[0], h[1], h[2] + .03))
    chains = {}
    for c, (angle, line) in rows.items():
        names = ["%s_%d" % (c, i) for i in range(len(line) - 1)]
        for i, b in enumerate(names):
            out[b] = (names[i - 1] if i else "hips", line[i], line[i + 1])
        chains[c] = (names, angle)
    return {b: (p, np.array(a) * SIZE, np.array(z) * SIZE) for b, (p, a, z) in out.items()}, chains


def hem(p):
    out = {}
    ang = np.degrees(np.arctan2(p[:, 0], -p[:, 1])); far = np.hypot(p[:, 0], p[:, 1])
    for w, t in ((-1, "r"), (1, "l")):
        for a in ANGLES:
            line = []
            for z in ROWS:
                near = (np.abs((ang - w * a + 180) % 360 - 180) < 14) & (np.abs(p[:, 2] - z) < .015) & (far < (.2 if z > .3 else .4))
                line.append(np.median(far[near]))
            r = math.radians(w * a)
            out["robe%s%d" % (t, a)] = (w * a, [(math.sin(r) * f, -math.cos(r) * f, z) for f, z in zip(line, ROWS)])
    return out


def body_weights(p, e, reach, rows):
    x, y, z = p.T
    n = len(p); W = {}

    def put(where, parts):
        for b in W:
            W[b][where] = 0
        for b, v in parts.items():
            W.setdefault(b, np.zeros(n))[where] += v
    up = [np.ones(n)] + [smooth(z, c - .035, c + .035) for c in (.565, .630, .700)] + [np.zeros(n)]
    put(slice(None), {b: up[i] - up[i + 1] for i, b in enumerate(("hips", "spine", "spine2", "chest"))})
    # head with mitre, candles and beard of wax: hard. The neck is what is left between it and the hump
    t = (x - .055) * .51 - (y + .055) * .86
    round_ = np.hypot(x - .118, y + .150)
    head = (z > .58) & (round_ < .105) & (t > .042)
    lab = mesh.islands(e, n, (z > .60) & (t > .034) & (round_ < .125))
    for k in np.unique(lab[lab >= 0]):
        me = lab == k
        if (me & head).sum() > .6 * me.sum():
            head |= me
    put(head, {"head": np.ones(head.sum())})
    mid = ~head & (z > .70) & (z < .83) & (t > .004) & (round_ < .13)
    k = smooth(t, .004, .03); q = smooth(t, .03, .046)
    put(mid, {"chest": (1 - k)[mid], "neck": (k * (1 - q))[mid], "head": (k * q)[mid]})
    hard = head.copy()
    for s, w in (("r", -1), ("l", 1)):
        j = {a: np.array(b) for a, b in SIDE[s].items()}
        side = x * w
        line = np.minimum(mesh_along(p, j["fore"], j["hand"]), mesh_along(p, j["hand"], j["fa"]))
        # the hand is loose from the robe; the wax of the forearm is told by its colour
        arm = np.zeros(n, bool)
        lab = mesh.islands(e, n, (z < .478) & (z > .30) & (side > .185))
        for k in np.unique(lab[lab >= 0]):
            me = lab == k
            if side[me].max() > .235 and line[me].min() < .02 and me.sum() > 200:
                arm |= me
        arm |= reach[s]
        arm = arm & (z < .60)
        # the sleeve and the mantle over the arm
        over = ~arm & ~head & (z > .53) & (z < .80)
        share = smooth(side, .085, .165) * smooth(z, .53, .57) * (1 - smooth(z, .74, .80))
        low = (1 - smooth(z, .56, .63)) * smooth(side, .13, .19) * .45  # around the elbow half of the sleeve goes with the forearm
        i = np.nonzero(over & (share > 0))[0]
        for b in list(W):
            W[b][i] *= 1 - share[i]
        clav = smooth(z[i], .66, .74) * .6
        W.setdefault("arm_" + s, np.zeros(n))[i] += share[i] * (1 - low[i]) * (1 - clav)
        W.setdefault("clav_" + s, np.zeros(n))[i] += share[i] * (1 - low[i]) * clav
        W.setdefault("fore_" + s, np.zeros(n))[i] += share[i] * low[i]
        q = p[arm]
        a, f, h = limb(q, [j["arm"], j["fore"], j["hand"], j["fa"]], [.022, .012])
        bone = np.min([mesh_along(q, j[k], j[l]) for k, l in (("fore", "hand"), ("hand", "fa"), ("fa", "fb"), ("fb", "tip"), ("ta", "tb"), ("tb", "tt"), ("hand", "ta"))], 0)
        flat = np.array((1, .4, 1))  # the four fingers are spread ahead and back around one line
        bone = np.minimum(bone, np.min([mesh_along(q * flat, j[k] * flat, j[l] * flat) for k, l in (("hand", "fa"), ("fa", "fb"), ("fb", "tip"))], 0) + .004)
        hang = (bone > .030) & (q[:, 2] < .56)
        drop = smooth(bone, .030, .050) * hang
        way = j["hand"] - j["fore"]; at = np.clip((q - j["fore"]) @ way / (way @ way), 0, 1)
        put(arm, {"arm_" + s: a * (1 - drop), "fore_" + s: f * (1 - drop), "hand_" + s: h * (1 - drop), "dripa_" + s: drop * (1 - at), "dripb_" + s: drop * at})
        index = np.nonzero(arm)[0][(drop < .5) & (q[:, 2] < .475)]; g = p[index]
        d1 = np.minimum(mesh_along(g, j["fa"], j["fb"]), mesh_along(g, j["fb"], j["tip"])); d2 = np.minimum(mesh_along(g, j["ta"], j["tb"]), mesh_along(g, j["tb"], j["tt"]))
        thumb = (d2 < d1 * .62) & (g[:, 2] < .462)
        for mine, names, js in ((~thumb, ("fa", "fb"), ("hand", "fa", "fb", "tip")), (thumb, ("ta", "tb"), ("hand", "ta", "tb", "tt"))):
            i = index[mine]; r = p[i]
            keep, one, two = limb(r, [j[k] for k in js], [.008, .006])
            hand = 1 - W["fore_" + s][i] - W["arm_" + s][i] - W["dripa_" + s][i] - W["dripb_" + s][i]
            W["hand_" + s][i] = hand * keep
            for b, v in zip(names, (one, two)):
                W.setdefault(b + "_" + s, np.zeros(n))[i] = hand * v
        hard |= arm & (z < .50)
    # robe
    arms = sum(W[b + s] for s in "rl" for b in ("arm_", "fore_", "hand_", "dripa_", "dripb_", "fa_", "fb_", "ta_", "tb_"))
    i = np.nonzero((z < .545) & ~head & ~hard)[0]; q = p[i]
    ang = np.degrees(np.arctan2(q[:, 0], -q[:, 1])) % 360
    down = [1 - smooth(q[:, 2], .425, .545)] + [1 - smooth(q[:, 2], r - .035, r + .035) for r in ROWS[1:-1]] + [np.zeros(len(q))]
    down = [np.minimum(down[0], d) for d in down]
    keep = 1 - down[0]; a0 = np.clip(arms[i], 0, 1)
    free = 1 - a0
    for b in list(W):
        if b in ("hips", "spine", "spine2", "chest"):
            W[b][i] *= keep
    # what hangs under each sleeve hangs from the elbow
    under = {}
    for s, w in (("r", -1), ("l", 1)):
        c = np.array(SLEEVE[s][0])
        under[s] = smooth(q[:, 0] * w, .135, .175) * (1 - smooth(np.abs(q[:, 1] - c[1]), .05, .11)) * smooth(q[:, 2], .32, .46) * free
        k = smooth(q[:, 2], .43, .48)
        W.setdefault("sleeve%s_0" % s, np.zeros(n))[i] += under[s] * k
        W.setdefault("sleeve%s_1" % s, np.zeros(n))[i] += under[s] * (1 - k)
    left = free * (1 - under["r"]) * (1 - under["l"])
    for b in ("hips", "spine", "spine2", "chest"):
        W[b][i] *= (1 - under["r"]) * (1 - under["l"])
    for c, (a, _) in rows.items():
        near = np.clip(1 - np.abs((ang - a % 360 + 180) % 360 - 180) / 30, 0, 1)
        for r in range(4):
            W.setdefault("%s_%d" % (c, r), np.zeros(n))[i] += near * (down[r] - down[r + 1]) * left
    names = list(W); m = np.maximum(np.stack([W[b] for b in names], 1), 0); m /= np.maximum(m.sum(1, keepdims=True), 1e-9)
    s = mesh.soften(m, e, 5)
    m = np.where(hard[:, None], m, s)
    return {b: m[:, k] for k, b in enumerate(names)}


def mesh_along(p, a, b):
    a, b = np.asarray(a, float), np.asarray(b, float)
    t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
    return np.linalg.norm(p - a - t[:, None] * (b - a), axis=1)


def forearms(o):
    """The points of each forearm, hand and of the wax that drips from them; where that wax touched the robe the two are cut apart."""
    import bmesh
    me = o.data; p = mesh.points(me); e = mesh.edges(me); n = len(p); x, y, z = p.T
    c = mesh.colors(me)
    pale = mesh.soften(((c.mean(1) > .36) & (c[:, 0] - c[:, 1:].mean(1) < .24)).astype(float), e, 1)
    out = {}
    for s, w in (("r", -1), ("l", 1)):
        j = {a: np.array(b) for a, b in SIDE[s].items()}; side = x * w
        line = np.minimum(mesh_along(p, j["fore"], j["hand"]), mesh_along(p, j["hand"], j["fa"]))
        far = np.hypot(x - np.interp(-z, (-j["fore"][2], -j["hand"][2]), (j["fore"][0], j["hand"][0])), y - np.interp(-z, (-j["fore"][2], -j["hand"][2]), (j["fore"][1], j["hand"][1])))
        room = (z < .585) & (z > .30) & (side > .115) & (y < j["fore"][1] + .02) & (line < .17)
        loose = room & ((pale > .5) | ((z < .478) & (side > .185) & (line < .10) & (np.hypot(x - j["fa"][0], y - j["fa"][1]) < .055)))
        lab = mesh.islands(e, n, loose); got = np.zeros(n, bool)
        for k in np.unique(lab[loose & (line < .024)]):
            got |= lab == k
        out[s] = got
    both = out["r"] | out["l"]
    bm = bmesh.new(); bm.from_mesh(me)
    cut = [f for f in bm.faces if max(v.co.z for v in f.verts) < .548 and 0 < sum(both[v.index] for v in f.verts) < len(f.verts)]
    print("CUT", len(cut), "ARMS", out["r"].sum(), out["l"].sum())
    bmesh.ops.delete(bm, geom=cut, context="FACES_ONLY"); bm.to_mesh(me); bm.free()
    # crumbs that the cut left in the air
    e = mesh.edges(me); f = np.array([list(t.vertices) for t in me.polygons]); used = np.zeros(n, bool); used[f.ravel()] = True
    lab = mesh.islands(e, n, used); size = np.bincount(lab[used], minlength=n)
    crumb = used & (np.where(lab >= 0, size[np.maximum(lab, 0)], 0) < 200)
    bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
    gone = crumb | ~used
    bmesh.ops.delete(bm, geom=[bm.verts[int(i)] for i in np.nonzero(gone)[0]], context="VERTS"); bm.to_mesh(me); bm.free()
    out = {k: v[~gone] for k, v in out.items()}
    # each side of the cut gets a lid with the paint of its own border
    bm = bmesh.new(); bm.from_mesh(me); uv = bm.loops.layers.uv.active; old = set(bm.faces)
    open_ = [x for x in bm.edges if x.is_boundary and x.verts[0].co.z < .62 and x.verts[0].co.z > .30]
    made = bmesh.ops.holes_fill(bm, edges=open_, sides=80)["faces"]
    made = bmesh.ops.triangulate(bm, faces=made)["faces"]
    for f in made:
        f.smooth = True
        mean = None
        for l in f.loops:
            near = [k for k in l.vert.link_loops if k.face in old]
            if near:
                l[uv].uv = near[0][uv].uv
                mean = near[0][uv].uv.copy() if mean is None else mean
        # borders painted in different places of the sheet would smear the whole sheet
        if mean is not None and max((l[uv].uv - mean).length for l in f.loops) > .03:
            for l in f.loops:
                l[uv].uv = mean
    print("LIDS", len(made)); bm.to_mesh(me); bm.free()
    return out


def straighten(o):
    """The candle that Tripo laid on its side stands up like the others."""
    p = mesh.points(o.data)
    base = np.array((.168, -.150, .908))
    near = (p[:, 0] > .160) & (p[:, 2] > .895) & (np.linalg.norm(p - (.180, -.150, .922), axis=1) < .034)
    print("CANDLE", near.sum(), p[near].min(0).round(3), p[near].max(0).round(3))
    w = smooth(p[:, 0], .164, .176) * near
    r = turn((0, 1, 0), -62 * w)
    q = base + np.einsum("nij,nj->ni", r, p - base)
    o.data.vertices.foreach_set("co", q.ravel()); o.data.update()


def wicks(p):
    """The top of each candle, in the model 1 m high: (place, on the head?)."""
    out = []
    for i in np.argsort(-p[:, 2]):
        if p[i, 2] < .84:
            break
        near = np.hypot(*(p[:, :2] - p[i, :2]).T) < .016
        if p[near, 2].max() > p[i, 2] + 1e-6 or any(np.hypot(*(np.array(q[:2]) - p[i, :2])) < .017 for q in out):
            continue
        # a candle falls on every side
        ring = near & (np.hypot(*(p[:, :2] - p[i, :2]).T) > .011)
        if ring.sum() > 4 and np.median(p[ring, 2]) < p[i, 2] - .012:
            out.append(tuple(float(v) for v in p[i]))
    return out


def build(faces=66000):
    o = mesh.load(os.path.join(TRIPO, "wax_bishop_v1_surfaced.glb")); o.name = "body"
    straighten(o)
    me = o.data
    tops = wicks(mesh.points(me))
    mesh.thin(o, faces)
    reach = forearms(o); p = mesh.points(me)
    rows = hem(p); B, chains = bones(rows)
    W = body_weights(p, mesh.edges(me), reach, rows)
    me.transform(Matrix.Scale(SIZE, 4))
    r = Rig("bishop", B); r.dress(o, W)
    o.data.materials[0].use_backface_culling = False
    r.chains = chains; r.parts = [o]; r.wicks = [np.array(t) * SIZE for t in tops]
    return r


def weapon(length=3.25):
    """Staff with its foot at -Y and the crook at +Y... the hand holds it at the origin; the bell is a piece of its own."""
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
    p = mesh.points(me); staff = mesh.split(o, p[:, 0] < .02, "staff"); bpy.data.objects.remove(o)
    p = mesh.points(staff.data)
    # the bell hangs under the end of the crook
    bell = (p[:, 0] < -.150) & (p[:, 2] < .915) & (p[:, 2] > .78)
    print("BELL", bell.sum(), p[bell].min(0).round(3), p[bell].max(0).round(3))
    shaft = p[(p[:, 2] > .5) & (p[:, 2] < .6)].mean(0)
    top = np.array((p[bell, 0].mean(), p[bell, 1].mean(), .905))
    ding = mesh.split(staff, bell, "bell")
    s = length
    move = Matrix.Rotation(math.pi / 2, 4, "X") @ Matrix.Scale(s, 4)  # Z of the model becomes -Y: the crook ahead of the thumb
    staff.data.transform(move @ Matrix.Translation((-shaft[0], -shaft[1], -GRIP / s)))
    ding.data.transform(Matrix.Scale(s, 4) @ Matrix.Translation((-top[0], -top[1], -top[2])))
    staff["bell"] = [float(v) for v in (move.to_3x3() @ __import__("mathutils").Vector((top[0] - shaft[0], top[1] - shaft[1], top[2] - GRIP / s)))]
    mesh.thin(staff, 11000); mesh.thin(ding, 5000)
    for x in (staff, ding):
        for f in x.data.polygons:
            f.use_smooth = True
    ding.parent = staff; ding.location = staff["bell"]; ding.rotation_euler = (math.pi / 2, 0, 0)
    return staff


GRIP = 1.75  # metres from the foot of the staff to the hand
