"""Vharog, Senhor do Pântano: the bones, the weights and the paint of his two bodies and the two weapons.
The files of the package (art/vharog/src) stand 1 m high, without bones. Every joint below was read there, right side,
x to his right, y ahead, z up, and SIZE turns it into the size in the game."""
import math
import os

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "src")
UP = Vector((0, 0, 1))


def smooth(a, b, v):
    t = np.clip((np.asarray(v, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


NOBLE = {
    "file": "nobre", "size": 2.80,
    "joints": {
        "hips": (0, .02, .56), "spine": (0, .02, .63), "chest": (0, .025, .72), "neck": (0, .022, .868), "head": (0, .032, .912), "jaw": (0, .045, .922),
        "throat": (0, .062, .895), "belly": (0, .06, .66),
        "clav": (.03, .02, .825), "arm": (.098, .02, .805), "fore": (.143, .018, .635), "hand": (.187, .036, .540), "grip": (.172, .040, .466),
        "f1a": (.194, .058, .480), "f1b": (.197, .060, .447), "f2a": (.196, .038, .482), "f2b": (.197, .035, .450), "f3a": (.194, .021, .482), "f3b": (.191, .012, .455),
        "f0a": (.176, .046, .502), "f0b": (.163, .055, .478),
        "leg": (.045, .030, .545), "shin": (.055, .045, .385), "foot": (.080, .004, .085), "toe": (.090, .070, .020)},
    "tips": {"f1": (.176, .046, .398), "f2": (.176, .023, .398), "f3": (.174, .002, .422), "f0": (.150, .062, .458)},
    # columns of the cloak around the body (0 ahead, 90 on his right) and its rows
    "cloth": {"angles": (90, 135, 180, 225, 270), "middle": .03, "rows": (.76, .58, .40, .22, .05), "wide": ((.115, .05), (.125, .06), (.14, .085), (.155, .115), (.16, .14))},
    "tabard": (.075, (.55, .35, .15)),
}
KING = {
    "file": "rei", "size": 3.30,
    "joints": {
        "hips": (0, -.01, .40), "spine": (0, -.01, .47), "chest": (0, -.02, .60), "neck": (0, -.02, .715), "head": (0, .01, .765), "jaw": (0, .025, .790),
        "throat": (0, .085, .745), "belly": (0, .05, .51),
        "clav": (.07, -.02, .70), "arm": (.200, -.010, .680), "fore": (.262, .012, .545), "hand": (.267, .075, .455), "grip": (.240, .118, .385),
        "f1a": (.262, .135, .398), "f1b": (.243, .152, .365), "f2a": (.277, .118, .396), "f2b": (.275, .125, .355), "f3a": (.284, .092, .392), "f3b": (.282, .085, .350),
        "f0a": (.243, .115, .450), "f0b": (.217, .138, .425),
        "leg": (.100, .030, .400), "shin": (.165, .100, .285), "foot": (.185, -.020, .085), "toe": (.200, .100, .022)},
    "tips": {"f1": (.219, .165, .322), "f2": (.250, .130, .305), "f3": (.265, .070, .318), "f0": (.198, .155, .402)},
    "cloth": {"angles": (104, 142, 180, 218, 256), "middle": .03, "rows": (.70, .50, .30, .07), "wide": ((.24, .19), (.27, .195), (.275, .20), (.285, .20))},
    "tabard": (.135, (.39, .25, .07)),
    # the line between the lips, from his right to his left
    "mouth": ((-.096, .800), (-.064, .807), (-.046, .8114), (-.018, .8136), (0, .8114), (.018, .812), (.043, .809), (.068, .8014), (.092, .8010)),
}


def load(name, turn=True):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, name + ".glb"))
    new = [o for o in bpy.data.objects if o not in before]
    ob = next(o for o in new if o.type == "MESH")
    world = ob.matrix_world.copy()
    ob.parent = None
    ob.matrix_world = Matrix.Identity(4)
    ob.data.transform((Matrix.Rotation(math.pi, 4, "Z") if turn else Matrix.Identity(4)) @ world)
    for o in new:
        if o != ob:
            bpy.data.objects.remove(o)
    if ob.data.has_custom_normals:
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    weld(ob, 1e-5)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def weld(ob, dist):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=dist)
    bm.to_mesh(ob.data)
    bm.free()


def points(ob):
    p = np.empty(len(ob.data.vertices) * 3)
    ob.data.vertices.foreach_get("co", p)
    return p.reshape(-1, 3)


def edges(ob):
    e = np.empty(len(ob.data.edges) * 2, int)
    ob.data.edges.foreach_get("vertices", e)
    return e.reshape(-1, 2)


def islands(e, count, keep):
    """The number of the connected part of each point, looking only at the points of keep. -1 outside."""
    label = np.where(keep, np.arange(count), -1)
    e = e[keep[e].all(1)]
    while True:
        low = np.minimum(label[e[:, 0]], label[e[:, 1]])
        new = label.copy()
        np.minimum.at(new, e[:, 0], low)
        np.minimum.at(new, e[:, 1], low)
        new = np.where(new >= 0, new[new], -1)
        if (new == label).all():
            return label
        label = new


def group_at(label, p, box, least=0):
    """All the points of the parts that live inside a box (x0, x1, y0, y1, z0, z1). least: they reach at least this far to a side."""
    found = np.zeros(len(p), bool)
    for part in np.unique(label[label >= 0]):
        mine = label == part
        q = p[mine]
        lo, hi = q.min(0), q.max(0)
        if all(box[2 * i] <= lo[i] and hi[i] <= box[2 * i + 1] for i in range(3)) and max(-lo[0], hi[0]) >= least:
            found |= mine
    return found


def along(p, a, b):
    """Share of the way from a to b and distance from the line."""
    a, b = np.array(a), np.array(b)
    t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
    return t, np.linalg.norm(p - a - t[:, None] * (b - a), axis=1)


def chain(p, joints, widths):
    """Weights along a limb: each joint is a plane between its two bones, with a soft passage."""
    joints = [np.array(j) for j in joints]
    past = [np.ones(len(p))]
    for i in range(1, len(joints) - 1):
        way = (joints[i] - joints[i - 1]) / np.linalg.norm(joints[i] - joints[i - 1]) + (joints[i + 1] - joints[i]) / np.linalg.norm(joints[i + 1] - joints[i])
        way /= np.linalg.norm(way)
        past.append(smooth(-widths[i - 1], widths[i - 1], (p - joints[i]) @ way) * past[-1])
    past.append(np.zeros(len(p)))
    return [past[i] - past[i + 1] for i in range(len(joints) - 1)]


class Weights:
    def __init__(self, count):
        self.w = {}
        self.count = count

    def add(self, bone, values, where=slice(None)):
        self.w.setdefault(bone, np.zeros(self.count))[where] += values

    def set(self, where, parts):
        """These points belong only to these bones. parts: {bone: weights of the points}"""
        for bone in self.w:
            self.w[bone][where] = 0
        for bone, values in parts.items():
            self.add(bone, values, where)


def fingers(q, data, sign):
    """Weights of a hand: the nearest finger, then how far along it."""
    j = data["joints"]
    m = lambda v: np.array(v) * (sign, 1, 1)
    out = {}
    far = np.full(len(q), 9.0)
    best = np.zeros(len(q), int)
    for f in range(4):
        a, b, c = m(j["f%da" % f]), m(j["f%db" % f]), m(data["tips"]["f%d" % f])
        d = np.minimum(along(q, a, b)[1], along(q, b, c)[1])
        best = np.where(d < far, f, best)
        far = np.minimum(far, d)
    return best


def clothed(p, data):
    """Weights of the points of the cloak: {bone: values}."""
    c = data["cloth"]
    angles, rows = c["angles"], c["rows"]
    turn = np.degrees(np.arctan2(p[:, 0], p[:, 1] - c["middle"])) % 360
    turn = np.where(turn < 20, angles[-1], np.clip(turn, angles[0], angles[-1]))
    out = {}
    row = [np.ones(len(p))]
    for z in rows[1:-1]:
        row.append(smooth(z + .035, z - .035, p[:, 2]) if False else 1 - smooth(z - .035, z + .035, p[:, 2]))
    row.append(np.zeros(len(p)))
    for i, a in enumerate(angles):
        left = angles[i - 1] if i else a - 1
        right = angles[i + 1] if i + 1 < len(angles) else a + 1
        share = np.where(turn <= a, np.clip((turn - left) / (a - left), 0, 1), np.clip((right - turn) / (right - a), 0, 1))
        for k in range(len(rows) - 1):
            out["cloak%d_%d" % (i, k)] = share * (row[k] - row[k + 1])
    return out


def cloth_joints(data):
    c = data["cloth"]
    out = {}
    for i, a in enumerate(c["angles"]):
        a = math.radians(a)
        out[i] = [Vector((x * math.sin(a), c["middle"] + y * math.cos(a) if math.cos(a) < 0 else c["middle"], z)) for (x, y), z in zip(c["wide"], c["rows"])]
    return out


def relax(w, e, count, rounds, hold):
    """Softens the weights along the skin. hold: points that keep theirs."""
    names = list(w)
    m = np.stack([w[n] for n in names], 1)
    m /= np.maximum(m.sum(1, keepdims=True), 1e-9)
    degree = np.bincount(e.ravel(), minlength=count).astype(float)[:, None]
    for _ in range(rounds):
        s = np.zeros_like(m)
        np.add.at(s, e[:, 0], m[e[:, 1]])
        np.add.at(s, e[:, 1], m[e[:, 0]])
        new = np.where(degree > 0, .5 * m + .5 * s / np.maximum(degree, 1), m)
        m = np.where(hold[:, None], m, new)
    keep = np.sort(m, axis=1)[:, -4][:, None]
    m = np.where((m >= keep) & (m > .01), m, 0)
    m /= m.sum(1, keepdims=True)
    return names, m


def limbs(p, e, data, W, arm_cut, leg_cut, leg_box, arm_radius, leg_radius, hand_z):
    """Arms and legs of both bodies. Returns the masks (arm, leg)."""
    j = data["joints"]
    count = len(p)
    arms, legs = np.zeros(count, bool), np.zeros(count, bool)
    low_arm = islands(e, count, p[:, 2] < arm_cut)
    low_leg = islands(e, count, p[:, 2] < leg_cut)
    for s, sign in (("r", 1), ("l", -1)):
        m = lambda name: tuple(np.array(j[name]) * (sign, 1, 1))
        x0, x1, y0, y1, z0, z1 = leg_box["arm"]
        box = (x0, x1, y0, y1, z0, z1) if sign > 0 else (-x1, -x0, y0, y1, z0, z1)
        below = group_at(low_arm, p, box, leg_box["reach"])
        _, far = along(p, m("arm"), m("fore"))
        above = (p[:, 2] >= arm_cut - .01) & (far < arm_radius) & (p[:, 0] * sign > leg_box["armpit"]) & ~leg_box["not_arm"](p)
        arm = below | above
        arms |= arm
        q = p[arm]
        up, fore, hand = chain(q, [m("arm"), m("fore"), m("hand"), m("grip")], [.028, .016])
        W.set(arm, {"arm_" + s: up, "fore_" + s: fore, "hand_" + s: hand})
        # the fingers
        best = fingers(q, data, sign)
        index = np.nonzero(arm)[0]
        for f in range(4):
            a, b, c = np.array(m("f%da" % f)), np.array(m("f%db" % f)), np.array(data["tips"]["f%d" % f]) * (sign, 1, 1)
            way = (b - a) / np.linalg.norm(b - a)
            wide = hand_z * (.5 if f else .8)
            begins = smooth(-wide, wide, (q - a) @ way) * (best == f)
            if f:
                begins *= (q[:, 2] < j["f%da" % f][2] + hand_z)
            bends = smooth(-wide, wide, (q - b) @ ((c - b) / np.linalg.norm(c - b)))
            for name in ("arm_", "fore_", "hand_"):
                W.w[name + s][index] *= 1 - begins
            W.add("f%da_%s" % (f, s), begins * (1 - bends), index)
            W.add("f%db_%s" % (f, s), begins * bends, index)
        x0, x1, y0, y1, z0, z1 = leg_box["leg"]
        box = (x0, x1, y0, y1, z0, z1) if sign > 0 else (-x1, -x0, y0, y1, z0, z1)
        leg = group_at(low_leg, p, box)
        _, far = along(p, m("leg"), m("shin"))
        leg |= (p[:, 2] >= leg_cut - .01) & (p[:, 2] < j["leg"][2]) & (far < leg_radius) & (p[:, 0] * sign > .004)
        # the points of the fingers hang at the height of the knees
        leg &= ~arms
        legs |= leg
        q = p[leg]
        thigh, shin, foot, toe = chain(q, [m("leg"), m("shin"), m("foot"), m("toe"), tuple(np.array(m("toe")) + (0, .1, 0))], [.03, .022, .018])
        high = smooth(leg_cut, j["leg"][2] + .01, q[:, 2]) * .85
        W.set(leg, {"leg_" + s: thigh * (1 - high), "hips": thigh * high, "shin_" + s: shin, "foot_" + s: foot, "toe_" + s: toe})
    return arms, legs


def trunk(p, data, W, neck_from=None):
    j = data["joints"]
    z = p[:, 2]
    a = smooth(j["spine"][2] - .03, j["spine"][2] + .03, z)
    b = smooth(j["chest"][2] - .04, j["chest"][2] + .04, z)
    W.set(slice(None), {"hips": 1 - a, "spine": a - np.minimum(a, b), "chest": np.minimum(a, b)})


def noble_weights(ob):
    data = NOBLE
    j = data["joints"]
    p, e = points(ob), edges(ob)
    count = len(p)
    x, y, z = p.T
    W = Weights(count)
    trunk(p, data, W)
    # the head comes out of the collar
    top = islands(e, count, z > .885)
    head = group_at(top, p, (-.09, .09, -.2, .2, .87, 1.01))
    inside = np.hypot(x / .036, (y - .046) / .034) < 1.0
    head &= (z > .945) | inside | (y > .066)
    neck = (z > .845) & (np.hypot(x / .032, (y - .046) / .030) < 1.0) & ~head
    up = smooth(.895, .925, z[head])
    W.set(head, {"head": up, "neck": 1 - up})
    up = smooth(.845, .87, z[neck])
    W.set(neck, {"neck": up, "chest": 1 - up})
    chin = head & (y > .075) & (z < .934) & (z > .905)
    W.set(chin, {"jaw": smooth(.075, .095, y[chin]), "head": 1 - smooth(.075, .095, y[chin])})
    bag = np.exp(-(((x) / .022) ** 2 + ((y - .078) / .02) ** 2 + ((z - .888) / .016) ** 2)) * .8
    bag[(z > .912) | (y < .05)] = 0
    for name in W.w:
        W.w[name] *= 1 - bag
    W.add("throat", bag)
    # the plates of the shoulders go up half of what the arm does
    for s, sign in (("r", 1), ("l", -1)):
        near = smooth(.045, .085, x * sign) * smooth(.735, .775, z) * (z < .875)
        plate = near * smooth(.075, .125, x * sign)
        for name in W.w:
            W.w[name] *= 1 - near
        W.add("clav_" + s, near - plate * .6)
        W.add("arm_" + s, plate * .6)
    # cloak
    back = (z < .775) & (z >= .45) & (y < -.008)
    low = islands(e, count, z < .46)
    cloth = group_at(low, p, (-.22, .22, -.2, .06, .0, .47)) | back
    arms, legs = limbs(p, e, data, W, .64, .46, {"arm": (.10, .23, -.02, .08, .38, .65), "armpit": .078, "reach": .15, "not_arm": lambda p: (p[:, 1] < -.012) & (p[:, 2] < .75), "leg": (.012, .19, -.04, .15, -.01, .47)}, .034, .034, .012)
    small = group_at(low, p, (-.12, .12, .055, .10, .40, .47)) & (abs(x) > .02)
    tab = group_at(low, p, (-.035, .035, .05, .095, .10, .47)) | ((abs(x) < .018) & (y > .066) & (z < .54) & (z > .45))
    cloth &= ~(arms | legs | tab | small)
    parts = clothed(p[cloth], data)
    pin = smooth(.70, .775, z[cloth])
    W.set(cloth, {**{b: v * (1 - pin) for b, v in parts.items()}, "chest": pin})
    down = 1 - smooth(.31, .39, z[tab])
    pin = smooth(.50, .55, z[tab])
    W.set(tab, {"tab_0": (1 - down) * (1 - pin), "tab_1": down, "hips": pin})
    # the plates of the belt that lie over the thighs
    plates = (z > .42) & (z < .56) & ~(arms | legs | tab | cloth)
    for s, sign in (("r", 1), ("l", -1)):
        mine = plates & (x * sign > 0) & (y > -.005)
        share = (1 - smooth(.45, .545, z[mine])) * smooth(0, .03, x[mine] * sign) * .75
        W.set(mine, {"leg_" + s: share, "hips": 1 - share})
    return p, e, W, arms, legs, cloth, tab, head & (z > .94)


def king_weights(ob):
    data = KING
    j = data["joints"]
    p, e = points(ob), edges(ob)
    count = len(p)
    x, y, z = p.T
    W = Weights(count)
    trunk(p, data, W)
    # belly: the round front, not the belt
    round_ = np.exp(-((x / .13) ** 2 + ((z - .525) / .085) ** 2) ** 1.4) * smooth(.03, .11, y) * (z > .435) * .85
    for name in W.w:
        W.w[name] *= 1 - round_
    W.add("belly", round_)
    # mantle over the shoulders
    for s, sign in (("r", 1), ("l", -1)):
        near = smooth(.10, .19, x * sign) * smooth(.585, .65, z) * (z < .84)
        plate = near * smooth(.155, .235, x * sign) * (1 - smooth(.70, .79, z) * .5)
        for name in W.w:
            W.w[name] *= 1 - near
        W.add("clav_" + s, near - plate * .75)
        W.add("arm_" + s, plate * .75)
    # the head has no neck: a dome over the mantle, ahead
    dome = np.hypot(x / .150, (y - .02) / .150)
    front = smooth(.045, .085, y)
    up = np.maximum(smooth(.775, .835, z) * (1 - smooth(.92, 1.12, dome)), front * smooth(.655, .69, z) * (abs(x) < .105) * (1 - smooth(.085, .105, abs(x)) * (z < .76)))
    up[z > .86] = 1
    for name in W.w:
        W.w[name] *= 1 - up
    W.add("head", up)
    line = np.interp(x, *np.array(data["mouth"]).T)
    under = (z < line) & (y > .03) & (z > .64)
    jaw = up * under * smooth(.03, .075, y) * (1 - smooth(.098, .128, abs(x)))
    W.w["head"] -= np.minimum(jaw, W.w["head"])
    W.add("jaw", jaw)
    bag = np.clip(1.25 * np.exp(-(((x) / .062) ** 2 + ((z - .735) / .042) ** 2) ** 1.5), 0, .95) * smooth(.085, .115, y) * (z < line - .012) * (z > .665)
    for name in W.w:
        W.w[name] *= 1 - bag
    W.add("throat", bag)
    # cape
    curve = -.165 + (x / .28) ** 2 * .12
    room = np.interp(z, [.34, .42, .55], [.004, .012, .035])
    back = (z >= .39) & (z < .66) & ((y < curve + room) | ((abs(x) > .215) & (y < -.022) & (z < .575)))
    low = islands(e, count, z < .40)
    cloth = group_at(low, p, (-.33, .33, -.22, .0, .03, .41)) & ~group_at(islands(e, count, z < .37), p, (-.17, .17, -.15, -.05, .24, .38)) | back
    arms, legs = limbs(p, e, data, W, .50, .33, {"arm": (.17, .35, -.01, .21, .28, .51), "armpit": .185, "reach": .25, "not_arm": lambda p: (p[:, 1] < -.045) & (p[:, 2] < .60), "leg": (.02, .34, -.1, .24, -.01, .34)}, .078, .078, .020)
    tab = (y > .118) & (abs(x) < .10) & (z < .385) & ~legs
    cloth &= ~(arms | legs | tab)
    parts = clothed(p[cloth], data)
    pin = smooth(.56, .66, z[cloth])
    W.set(cloth, {**{b: v * (1 - pin) for b, v in parts.items()}, "chest": pin})
    # the rag behind the belt lies under the cape: it begins on the hips and ends with the cape, or it would come out through it
    rag = (z < .64) & (y < -.05) & (abs(x) < .25) & ~(arms | legs | tab | cloth)
    parts = clothed(p[rag], data)
    near = np.maximum(1 - smooth(.05, .085, -y[rag]), 0) * smooth(.33, .42, z[rag])
    top = smooth(.56, .66, z[rag])
    parts = {b: v * (1 - top) for b, v in parts.items()}
    parts["chest"] = top
    pin = near
    old = {b: W.w[b][rag].copy() for b in W.w}
    W.set(rag, {**{b: v * (1 - pin) for b, v in parts.items()}, **{b: v * pin + (parts[b] * (1 - pin) if b in parts else 0) for b, v in old.items() if len(v) and v.max() > 0 and not b.startswith("cloak")}})
    down = 1 - smooth(.21, .29, z[tab])
    pin = smooth(.33, .385, z[tab])
    W.set(tab, {"tab_0": (1 - down) * (1 - pin), "tab_1": down, "hips": pin})
    crown = z > .895
    W.set(crown, {"head": np.ones(int(crown.sum()))})
    return p, e, W, arms, legs, cloth, tab, crown


def cut_mouth(ob, data):
    """Opens the painted line between the lips. Returns the two sides of the cut as lists of points (upper, lower), from his left to his right."""
    line = np.array(data["mouth"])
    f = lambda v: v.z - float(np.interp(v.x, line[:, 0], line[:, 1]))
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    layer = bm.verts.layers.int.new("lip")
    ends = line[0, 0], line[-1, 0]
    near = lambda v: ends[0] - .004 < v.co.x < ends[1] + .004 and v.co.y > .07 and abs(f(v.co)) < .03 and v.normal.y > .1
    faces = [q for q in bm.faces if all(near(v) for v in q.verts)]
    cuts = set()
    for q in list({edge for q in faces for edge in q.edges}):
        a, b = q.verts
        fa, fb = f(a.co), f(b.co)
        if abs(fa) < 4e-4:
            a.co.z -= fa
            cuts.add(a)
        elif abs(fb) < 4e-4:
            b.co.z -= fb
            cuts.add(b)
        elif fa * fb < 0:
            new = bmesh.utils.edge_split(q, a, fa / (fa - fb))[1]
            cuts.add(new)
    for q in [q for q in bm.faces if sum(v in cuts for v in q.verts) >= 2]:
        mine = [v for v in q.verts if v in cuts]
        if len(mine) == 2 and not any(set(edge.verts) == set(mine) for edge in q.edges):
            bmesh.utils.face_split(q, mine[0], mine[1])
    bmesh.ops.triangulate(bm, faces=[q for q in bm.faces if len(q.verts) > 3])
    seam = [edge for edge in bm.edges if all(v in cuts for v in edge.verts) and abs(f((edge.verts[0].co + edge.verts[1].co) / 2)) < 1e-3]
    bmesh.ops.split_edges(bm, edges=seam)
    bm.normal_update()
    upper, lower = {}, {}
    for v in bm.verts:
        if v.is_boundary and abs(f(v.co)) < 1e-3 and v.co.y > .07 and ends[0] - .01 < v.co.x < ends[1] + .01:
            side = np.mean([f(o.co) for edge in v.link_edges for o in [edge.other_vert(v)]])
            (upper if side > 0 else lower)[tuple(round(c, 5) for c in v.co)] = v
    print("INFO mouth: %d edges cut, %d over and %d under" % (len(seam), len(upper), len(lower)))
    for v in upper.values():
        v[layer] = 1
    for v in lower.values():
        v[layer] = -1
    bm.to_mesh(ob.data)
    bm.free()
    return sorted(upper), sorted(lower)


def throat_inside(rim, size):
    """The dark bag behind the lips. rim: the line of the upper lip. Closed it is folded inside of the head."""
    xs = np.linspace(rim[0][0], rim[-1][0], 17)
    r = np.array(rim)
    rows = []
    # (how deep, how high, share of the jaw)
    for deep, high, jaw in ((-.004, .004, 0), (.035, .016, 0), (.075, .012, .2), (.090, -.004, .55), (.070, -.018, .85), (.035, -.018, 1), (-.004, -.006, 1)):
        row = []
        for x in xs:
            y, z = np.interp(x, r[:, 0], r[:, 1]), np.interp(x, r[:, 0], r[:, 2])
            side = 1 - (abs(x) / abs(xs[0])) ** 2 * .75
            row.append((x * (1 - .25 * max(deep, 0) / .09), y - deep * side - .002, z + high * side))
        rows.append((row, jaw))
    verts = [Vector(v) * size for row, _ in rows for v in row]
    faces = [(i * 17 + k, i * 17 + k + 1, (i + 1) * 17 + k + 1, (i + 1) * 17 + k) for i in range(len(rows) - 1) for k in range(16)]
    me = bpy.data.meshes.new("Mouth")
    me.from_pydata(verts, [], faces)
    ob = bpy.data.objects.new("Mouth", me)
    bpy.context.collection.objects.link(ob)
    for q in me.polygons:
        q.use_smooth = True
    paint = bpy.data.materials.new("mouth")
    paint.diffuse_color = (.12, .03, .03, 1)
    paint.use_nodes = True
    shader = next(n for n in paint.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = (.055, .012, .014, 1)
    shader.inputs["Roughness"].default_value = .35
    me.materials.append(paint)
    head, jaw = ob.vertex_groups.new(name="head"), ob.vertex_groups.new(name="jaw")
    for i, (_, share) in enumerate(rows):
        for k in range(17):
            head.add([i * 17 + k], 1 - share, "REPLACE")
            jaw.add([i * 17 + k], share, "REPLACE")
    return ob


def shed(ob, arm):
    """Takes away the few threads that would stretch from a raised arm to the body."""
    from mathutils import Euler
    rest = points(ob)
    count = len(rest)
    names = [g.name for g in ob.vertex_groups]
    at = {b.name: np.array(b.head_local) for b in arm.data.bones}
    lost = set()
    f = np.array([q.vertices[:] for q in ob.data.polygons])
    for pitch, side in ((150, 0), (0, 80), (70, -25), (70, 40), (-50, 0)):
        turned = {}
        for bone in arm.data.bones:
            up = turned.get(bone.parent.name, (np.eye(3), np.zeros(3))) if bone.parent else (np.eye(3), np.zeros(3))
            r = np.eye(3)
            if bone.name in ("arm_r", "arm_l"):
                r = np.array(Euler((math.radians(pitch), math.radians(side if bone.name == "arm_l" else -side), 0)).to_matrix())
            m = up[0] @ r
            turned[bone.name] = (m, up[0] @ at[bone.name] + up[1] - m @ at[bone.name])
        now = np.zeros((count, 3))
        for v in ob.data.vertices:
            for g in v.groups:
                m, t = turned[names[g.group]]
                now[v.index] += g.weight * (m @ rest[v.index] + t)
        for i in range(3):
            a, b = f[:, i], f[:, (i + 1) % 3]
            was, is_ = np.linalg.norm(rest[a] - rest[b], axis=1), np.linalg.norm(now[a] - now[b], axis=1)
            lost |= set(np.nonzero((is_ > .16) & (is_ > 3.2 * was))[0])
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in lost], context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
    print("INFO threads: %d faces" % len(lost))


def weapon(name):
    """The lance or the mace: lying ahead (y), with the fist at the origin. Returns the object."""
    file, size, grip = {"lance": ("lanca_leve", 3.15, 1.25), "mace": ("maca", 2.45, .80)}[name]
    ob = load(file, False)
    ob.name = ob.data.name = name.capitalize()
    if name == "mace":
        thin = ob.modifiers.new("Thin", "DECIMATE")
        thin.ratio = .30
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier=thin.name)
    p = points(ob)
    # the line in the middle of the handle, where nothing hangs
    middle = []
    for z in np.arange(.10, .34, .02) if name == "mace" else np.arange(.15, .70, .05):
        ring = p[abs(p[:, 2] - z) < .012]
        middle.append((*((ring.min(0) + ring.max(0)) / 2)[:2], z))
    middle = np.array(middle)
    ax, ay = np.polyfit(middle[:, 2], middle[:, 0], 1), np.polyfit(middle[:, 2], middle[:, 1], 1)
    way = Vector((ax[0], ay[0], 1)).normalized()
    foot = Vector((ax[1], ay[1], 0))
    turn = way.rotation_difference(Vector((0, 1, 0))).to_matrix().to_4x4()
    ob.data.transform(Matrix.Translation((0, -grip, 0)) @ Matrix.Scale(size, 4) @ turn @ Matrix.Translation(-foot))
    q = points(ob)
    print("INFO %s: from %.2f to %.2f m along the handle, %d faces" % (name, q[:, 1].min(), q[:, 1].max(), len(ob.data.polygons)))
    return ob


def picture(ob, words):
    for n in ob.data.materials[0].node_tree.nodes:
        if n.type == "TEX_IMAGE" and (n.image.colorspace_settings.name == "sRGB") == (words == "color"):
            return n.image


def mask(ob, name, rules, size=1024):
    """Red: eyes. Green: the bag of the throat and what drips. A picture of its own, so that the light of each one can be alone.
    rules: [(channel, function of the centers of the faces, function of the colors)]"""
    image = picture(ob, "color")
    side = image.size[0]
    raw = np.empty(side * side * 4, np.float32)
    image.pixels.foreach_get(raw)
    raw = raw.reshape(side, side, 4)
    out = np.zeros((side, side, 4), np.float32)
    out[:, :, 3] = 1
    uv = np.empty(len(ob.data.loops) * 2)
    ob.data.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    centers = np.array([q.center[:] for q in ob.data.polygons])
    loops = [list(q.loop_indices) for q in ob.data.polygons]
    for channel, place, keep in rules:
        area = np.zeros((side, side), bool)
        for i in np.nonzero(place(centers.T))[0]:
            at = uv[loops[i]] * side
            (u0, v0), (u1, v1) = np.floor(at.min(0)).astype(int) - 1, np.ceil(at.max(0)).astype(int) + 1
            if u1 - u0 < 200 and v1 - v0 < 200:
                # only the pixels of the triangle
                gx, gy = np.meshgrid(np.arange(max(u0, 0), min(u1, side)), np.arange(max(v0, 0), min(v1, side)))
                a, b, c = at[:3]
                d = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
                if abs(d) < 1e-6:
                    continue
                s = ((gx + .5 - a[0]) * (c[1] - a[1]) - (gy + .5 - a[1]) * (c[0] - a[0])) / d
                t = ((b[0] - a[0]) * (gy + .5 - a[1]) - (b[1] - a[1]) * (gx + .5 - a[0])) / d
                area[gy, gx] |= (s > -.12) & (t > -.12) & (s + t < 1.12)
        value = np.clip(keep(raw[:, :, 0], raw[:, :, 1], raw[:, :, 2]), 0, 1) * area
        for _ in range(2):
            value = (value + np.roll(value, 1, 0) + np.roll(value, -1, 0) + np.roll(value, 1, 1) + np.roll(value, -1, 1)) / 5
        out[:, :, channel] = np.maximum(out[:, :, channel], value)
        print("INFO mask %s %d: %d pixels" % (name, channel, int((value > .3).sum())))
    half = side // size
    out = out.reshape(size, half, size, half, 4).mean((1, 3))
    made = bpy.data.images.new(name, size, size)
    made.pixels.foreach_set(out.astype(np.float32).ravel())
    return made


def skeleton(data):
    """[(bone, parent, place)] in the size of the game. All bones look up, so one matrix turns the axes of the model into theirs."""
    j, k = data["joints"], data["size"]
    v = lambda at, sign=1: Vector((at[0] * sign, at[1], at[2])) * k
    out = [("root", None, Vector()), ("hips", "root", v(j["hips"])), ("spine", "hips", v(j["spine"])), ("chest", "spine", v(j["chest"])), ("neck", "chest", v(j["neck"])),
           ("head", "neck", v(j["head"])), ("jaw", "head", v(j["jaw"])), ("throat", "jaw", v(j["throat"])), ("belly", "spine", v(j["belly"]))]
    for s, sign in (("r", 1), ("l", -1)):
        for bone, parent in (("clav", "chest"), ("arm", "clav"), ("fore", "arm"), ("hand", "fore"), ("grip", "hand")):
            out.append((bone + "_" + s, parent if parent == "chest" else parent + "_" + s, v(j[bone], sign)))
        if s == "r":
            # the weapon slides inside of the fist
            out.append(("prop", "grip_r", v(j["grip"])))
        for f in range(4):
            out.append(("f%da_%s" % (f, s), "hand_" + s, v(j["f%da" % f], sign)))
            out.append(("f%db_%s" % (f, s), "f%da_%s" % (f, s), v(j["f%db" % f], sign)))
        for bone, parent in (("leg", "hips"), ("shin", "leg"), ("foot", "shin"), ("toe", "foot")):
            out.append((bone + "_" + s, parent if parent == "hips" else parent + "_" + s, v(j[bone], sign)))
    for i, column in cloth_joints(data).items():
        for r, at in enumerate(column[:-1]):
            out.append(("cloak%d_%d" % (i, r), "cloak%d_%d" % (i, r - 1) if r else "chest", at * k))
    y, rows = data["tabard"]
    out += [("tab_0", "hips", Vector((0, y, rows[0])) * k), ("tab_1", "tab_0", Vector((0, y, rows[1])) * k)]
    return out


def rig(data):
    made = bpy.data.armatures.new("Rig")
    arm = bpy.data.objects.new("Rig", made)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for name, parent, at in skeleton(data):
        bone = made.edit_bones.new(name)
        bone.head, bone.tail = at, at + UP * .1
        if parent:
            bone.parent = made.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for bone in arm.pose.bones:
        bone.rotation_mode = "QUATERNION"
    return arm


def build(name):
    """(rig, body) of "noble" or "king", with the weights and the mask of the lights saved beside the model."""
    data = {"noble": NOBLE, "king": KING}[name]
    ob = load(data["file"])
    ob.name = ob.data.name = name.capitalize()
    lips = cut_mouth(ob, data) if "mouth" in data else None
    p, e, W, arms, legs, cloth, tab, hold = (noble_weights if name == "noble" else king_weights)(ob)
    # the skin that joins an arm to the cloth would stretch like gum
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.verts.ensure_lookup_table()
    other = cloth | tab
    apart = [q for q in bm.faces if any(other[v.index] for v in q.verts) and any(arms[v.index] or (legs[v.index] and p[v.index, 2] < data["joints"]["leg"][2] - .06) for v in q.verts)]
    high = .60 if name == "king" else .765
    apart += [q for q in bm.faces if any(arms[v.index] for v in q.verts) and any(not arms[v.index] and p[v.index, 2] < high for v in q.verts)]
    apart = list(set(apart))
    bmesh.ops.delete(bm, geom=apart, context="FACES_ONLY")
    bm.to_mesh(ob.data)
    bm.free()
    e = edges(ob)
    # the edges between the two stay out of the softening too
    side = arms.astype(int) + 2 * other.astype(int)
    e = e[(side[e[:, 0]] == side[e[:, 1]]) | ~((side[e] > 0).all(1))]
    print("INFO %s: %d faces between limbs and cloth taken away; arms %d legs %d cloth %d tabard %d of %d" % (name, len(apart), arms.sum(), legs.sum(), cloth.sum(), tab.sum(), len(p)))
    names, m = relax(W.w, e, len(p), 5 if name == "noble" else 9, hold)
    if lips:
        lip = np.array([d.value for d in ob.data.attributes["lip"].data])
        for value, bone in ((1, "head"), (-1, "jaw")):
            line = np.array(lips[0] if value > 0 else lips[1])
            at = np.nonzero(lip == value)[0]
            # in the corners both sides are the same point
            share = 1 - smooth(.080, .094, abs(p[at, 0])) if value < 0 else np.ones(len(at))
            m[at] = 0
            m[at, names.index("jaw")] = share if value < 0 else 0
            m[at, names.index("head")] = 1 - m[at, names.index("jaw")]
    lights = [(0, lambda c: (abs(c[0]) > .008) & (abs(c[0]) < .045) & (c[1] > .06) & (abs(c[2] - .958) < .014), lambda r, g, b: (r > .42) * (g > .28) * (b < .42 * r) * 1.0)] if name == "noble" else [
        (0, lambda c: (abs(c[0]) > .034) & (abs(c[0]) < .066) & (c[1] > .07) & (abs(c[2] - .851) < .013), lambda r, g, b: (g > .33) * (b < .55 * g) * (g > .85 * r) * 1.0),
        (1, lambda c: (abs(c[0]) < .088) & (c[1] > .06) & (c[2] > .655) & (c[2] < .802), lambda r, g, b: np.clip((g - np.maximum(b * 1.25, r * .92)) * 5, 0, 1) * (g > .16))]
    light = mask(ob, name + "_lights", lights)
    for i, bone in enumerate(names):
        group = ob.vertex_groups.new(name=bone)
        for v in np.nonzero(m[:, i] > .005)[0]:
            group.add([int(v)], float(m[v, i]), "REPLACE")
    ob.data.transform(Matrix.Scale(data["size"], 4))
    if "lip" in ob.data.attributes:
        ob.data.attributes.remove(ob.data.attributes["lip"])
    ob.data.update()
    arm = rig(data)
    parts = [ob]
    if lips:
        parts.append(throat_inside(lips[0], data["size"]))
    for part in parts:
        part.parent = arm
        part.modifiers.new("Rig", "ARMATURE").object = arm
    shed(ob, arm)
    return arm, parts, light
