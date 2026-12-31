"""New looks for the classes, over the skeleton and the clips that each class already has. The bodies are the ones the owner approved in docs/ESBOCOS.md.
Nothing of the game changes: the result goes to art/skins/<name>.glb, and whoever puts it in the game copies it from there.
Usage: blender -b --factory-startup --python art/class_skins.py -- ninja"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import generated_model
import heroes
import make_models
import monsters

smooth = heroes.motion_smooth
# Joints read with the body at 2 m and its middle at x = 0, right side. "middle": where the body came, because the hair and the scarf to one side
# push it away from the center. "ropes": what came blown by the wind, and how it hangs now: (line it came with, line it gets, color, thickness).
LOOKS = {
    "ninja": {
        "source": "ninja_v2", "turn": 90, "middle": 0.063, "height": 1.88, "faces": 52000, "bright": 1.2, "sole": (-0.07, 0.19),
        "joints": {"shoulder": (0.175, 0.0, 1.525), "elbow": (0.275, 0.0, 1.265), "wrist": (0.390, 0.045, 1.040), "knuckle": (0.418, 0.065, 0.945), "tip": (0.418, 0.065, 0.862),
                   "hips": (0, 0.045, 1.10), "spine": (0, 0.05, 1.22), "head": (0, 0.05, 1.67), "crown": (0, 0.05, 1.90),
                   "hip": (0.10, 0.035, 1.03), "knee": (0.163, 0.03, 0.57), "ankle": (0.200, 0.0, 0.14), "toe": (0.225, 0.17, 0.04)},
        "skirt": ((25, 60, 95, 130, 160, 200, 230, 265, 300, 335), 1.10, 0.90, 0.66, (0.17, 0.17, -0.08), (0.27, 0.16, -0.14)),
        "hair": ((0, -0.105, 1.86), (0, -0.150, 1.70), (0, -0.165, 1.54), (0, -0.170, 1.38)),
        "ropes": {
            "hair": (((-0.03, -0.05, 1.955), (-0.11, -0.10, 1.86), (-0.17, -0.115, 1.73), (-0.26, -0.12, 1.65), (-0.35, -0.12, 1.56)),
                     ((-0.02, -0.05, 1.955), (0, -0.115, 1.86), (0, -0.150, 1.70), (0, -0.165, 1.54), (0, -0.170, 1.38)), "pale", 0.13),
            "scarf": (((-0.12, -0.10, 1.55), (-0.27, -0.13, 1.39), (-0.42, -0.16, 1.27), (-0.51, -0.17, 1.21), (-0.57, -0.18, 1.11)),
                      ((-0.10, -0.115, 1.55), (-0.115, -0.150, 1.35), (-0.115, -0.165, 1.16), (-0.12, -0.175, 1.05), (-0.12, -0.185, 0.94)), "loose", 0.075),
            "tail": (((-0.105, -0.10, 1.53), (-0.15, -0.13, 1.34), (-0.22, -0.16, 1.18), (-0.30, -0.18, 1.08), (-0.31, -0.19, 0.97)),
                     ((-0.05, -0.115, 1.53), (-0.035, -0.150, 1.34), (-0.03, -0.170, 1.17), (-0.03, -0.180, 1.04), (-0.03, -0.190, 0.93)), "loose", 0.075)},
        # what stays with the head, though it has the color of the tail of hair: (middle, half sizes)
        "cloth": (0.42, 0.135, 0.16), "woven": (), "skull": ((0, 0.05, 1.785), (0.125, 0.128, 0.130)),
    },
    # "back": how far ahead of the feet the body came. The names after "hair" say what is done to the weights: see rule().
    "fighter": {
        "source": "fighter_v2", "turn": 90, "height": 1.96, "faces": 52000, "bright": 1.15, "sole": (-0.14, 0.21), "fists": False, "curl": (34, 40, 28),
        "joints": {"shoulder": (0.300, -0.02, 1.56), "elbow": (0.435, -0.02, 1.27), "wrist": (0.535, 0.095, 1.03), "knuckle": (0.560, 0.155, 0.915), "tip": (0.515, 0.17, 0.79),
                   "hips": (0, 0.02, 1.05), "spine": (0, 0.02, 1.18), "head": (0, 0.03, 1.69), "crown": (0, 0.08, 1.98),
                   "hip": (0.14, 0.0, 0.98), "knee": (0.22, 0.03, 0.50), "ankle": (0.25, -0.04, 0.13), "toe": (0.275, 0.17, 0.04)},
        "skirt": ((0, 45, 90, 135, 180, 225, 270, 315), 1.05, 0.84, 0.62, (0.25, 0.22, -0.17), (0.33, 0.26, -0.19)), "apart": ((1.02, 0.36),),
        "plates": ((1, 0.17, 1.47, 0.45),), "pelt": True,
    },
    "reaper": {
        "source": "reaper_v3", "turn": 90, "back": 0.08, "height": 2.04, "faces": 58000, "bright": 1.5, "sole": (-0.12, 0.20), "fists": False, "curl": (26, 34, 26),
        "joints": {"shoulder": (0.205, 0.10, 1.50), "elbow": (0.335, 0.08, 1.25), "wrist": (0.455, 0.145, 1.06), "knuckle": (0.500, 0.17, 0.965), "tip": (0.480, 0.17, 0.83),
                   "hips": (0, 0.11, 1.08), "spine": (0, 0.11, 1.20), "head": (0, 0.12, 1.62), "crown": (0, 0.15, 1.90),
                   "hip": (0.10, 0.10, 1.00), "knee": (0.150, 0.09, 0.55), "ankle": (0.175, 0.03, 0.14), "toe": (0.220, 0.22, 0.04)},
        "skirt": ((30, 62, 95, 130, 160, 200, 230, 265, 298, 330), 1.10, 0.72, 0.26, (0.20, 0.24, -0.03), (0.40, 0.22, -0.26)), "apart": ((1.06, 0.33), (0.80, 1.0)),
        "hair": ((0, 0.005, 1.72), (0, -0.045, 1.60), (0, -0.055, 1.48), (0, -0.050, 1.36)),
        "plates": ((1, 0.14, 1.47, 0.45), (-1, 0.14, 1.47, 0.45)), "mane": ((1.345, 0.012), (1.40, 0.050), (1.47, 0.085), (1.56, 0.100), (1.66, 0.100), (1.78, 0.098)),
        "light": ("violet", 3.0), "woven": (((0.0, 0.17), (-0.40, -0.07), (0.9, 1.36)),),
    },
    "necromancer": {
        "source": "necromancer_v2", "turn": 90, "height": 2.00, "faces": 54000, "bright": 1.25, "sole": (-0.11, 0.20), "fists": False, "curl": (30, 36, 26),
        "joints": {"shoulder": (0.225, 0.0, 1.55), "elbow": (0.335, 0.0, 1.27), "wrist": (0.425, 0.07, 1.03), "knuckle": (0.450, 0.10, 0.925), "tip": (0.425, 0.11, 0.81),
                   "hips": (0, 0.03, 1.05), "spine": (0, 0.02, 1.20), "head": (0, 0.02, 1.66), "crown": (0, 0.04, 1.94),
                   "hip": (0.11, 0.0, 1.00), "knee": (0.145, 0.0, 0.55), "ankle": (0.185, -0.04, 0.14), "toe": (0.215, 0.13, 0.04)},
        "skirt": ((0, 35, 70, 110, 145, 180, 215, 250, 290, 325), 1.05, 0.66, 0.22, (0.25, 0.19, -0.15), (0.38, 0.20, -0.21)), "apart": ((1.08, 0.31), (0.80, 1.0)),
        "plates": ((1, 0.17, 1.485, 0.45), (-1, 0.17, 1.485, 0.45)), "light": ("green", 2.2),
    },
    "algoz": {
        "source": "algoz_v3", "turn": 90, "height": 1.99, "faces": 52000, "bright": 1.2, "sole": (-0.14, 0.20), "fists": False, "curl": (28, 34, 26),
        "joints": {"shoulder": (0.245, -0.02, 1.56), "elbow": (0.370, -0.02, 1.28), "wrist": (0.455, 0.08, 1.03), "knuckle": (0.475, 0.13, 0.925), "tip": (0.435, 0.14, 0.805),
                   "hips": (0, 0.02, 1.06), "spine": (0, 0.02, 1.18), "head": (0, 0.03, 1.69), "crown": (0, 0.05, 2.0),
                   "hip": (0.12, 0.0, 1.00), "knee": (0.155, 0.02, 0.58), "ankle": (0.225, -0.05, 0.14), "toe": (0.255, 0.13, 0.04)},
        "skirt": ((28, 62, 95, 130, 160, 200, 230, 265, 298, 332), 1.08, 0.74, 0.35, (0.25, 0.20, -0.17), (0.37, 0.22, -0.24)), "apart": ((1.08, 0.32), (0.79, 1.0)),
        "plates": ((1, 0.15, 1.53, 0.40), (-1, 0.15, 1.53, 0.40)), "helm": 1.70, "woven": (((0.0, 0.19), (-0.40, -0.10), (1.0, 1.56)),),
    },
    "bellringer": {
        "source": "bellringer_v2", "turn": 90, "height": 1.93, "faces": 54000, "bright": 0.9, "sole": (-0.10, 0.14), "fists": False, "curl": (34, 40, 30),
        "joints": {"shoulder": (0.185, 0.02, 1.46), "elbow": (0.265, 0.02, 1.22), "wrist": (0.320, 0.09, 0.985), "knuckle": (0.345, 0.12, 0.905), "tip": (0.325, 0.12, 0.80),
                   "hips": (0, 0.06, 1.04), "spine": (0, 0.06, 1.15), "head": (0, 0.06, 1.58), "crown": (0, 0.05, 1.86),
                   "hip": (0.10, 0.04, 0.98), "knee": (0.120, 0.0, 0.52), "ankle": (0.155, -0.04, 0.13), "toe": (0.170, 0.10, 0.04)},
        "skirt": ((0, 28, 62, 95, 130, 160, 200, 230, 265, 298, 332), 1.03, 0.62, 0.16, (0.21, 0.20, -0.12), (0.32, 0.24, -0.24)), "apart": ((1.06, 0.262), (0.79, 1.0)),
        "hair": ((0, -0.075, 1.64), (0, -0.115, 1.48), (0, -0.135, 1.32), (0, -0.140, 1.18)),
        "plates": ((1, 0.13, 1.44, 0.40), (-1, 0.13, 1.44, 0.40)), "veil": True, "gown": 0.6,
    },
}


def paint_of(ob):
    """The color of each point."""
    image = next(n for n in ob.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name).image
    wide, high = image.size
    p = np.empty(len(image.pixels), np.float32)
    image.pixels.foreach_get(p)
    p = p.reshape(high, wide, 4)
    loops = len(ob.data.loops)
    uv, points = np.empty(loops * 2, np.float32), np.empty(loops, int)
    ob.data.uv_layers.active.data.foreach_get("uv", uv)
    ob.data.loops.foreach_get("vertex_index", points)
    uv = uv.reshape(-1, 2)
    tone = p[(uv[:, 1] * high).astype(int) % high, (uv[:, 0] * wide).astype(int) % wide, :3]
    out, times = np.zeros((len(ob.data.vertices), 3)), np.bincount(points, minlength=len(ob.data.vertices))
    np.add.at(out, points, tone)
    return out / np.maximum(times, 1)[:, None]


def along(p, line):
    """Distance of each point to the line, and how far along it: 2.5 is the middle of the third stretch."""
    best, at = np.full(len(p), 9.0), np.zeros(len(p))
    for i in range(len(line) - 1):
        a, b = np.array(line[i]), np.array(line[i + 1])
        t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
        far = np.linalg.norm(p - a - t[:, None] * (b - a), axis=1)
        near = far < best
        best[near], at[near] = far[near], (i + t)[near]
    return best, at


def texels(ob, points, wide, tall):
    """The spots of an image that these points of the body use."""
    mask = np.zeros((tall, wide), bool)
    uv = ob.data.uv_layers.active.data
    ob.data.calc_loop_triangles()
    for tri in ob.data.loop_triangles:
        if not all(points[v] for v in tri.vertices):
            continue
        a, b, c = (np.array(uv[i].uv) * (wide, tall) for i in tri.loops)
        steps = int(max(np.abs(b - a).max(), np.abs(c - a).max(), np.abs(c - b).max()) * 1.5) + 2
        s, t = np.meshgrid(np.linspace(0, 1, steps), np.linspace(0, 1, steps))
        inside = s + t <= 1.0001
        spots = a + s[inside][:, None] * (b - a) + t[inside][:, None] * (c - a)
        mask[spots[:, 1].astype(int) % tall, spots[:, 0].astype(int) % wide] = True
    for turn in range(2):
        mask[1:] |= mask[:-1]
        mask[:-1] |= mask[1:]
        mask[:, 1:] |= mask[:, :-1]
        mask[:, :-1] |= mask[:, 1:]
    return mask


def dye(ob, points, tone, low, high):
    """The cloth came washed out by the light of the drawing: one color again, with its folds. tone: the color at full light."""
    image = next(n for n in ob.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name).image
    wide, tall = image.size
    p = np.empty(len(image.pixels), np.float32)
    image.pixels.foreach_get(p)
    p = p.reshape(tall, wide, 4)
    mask = texels(ob, points, wide, tall)
    light = p[mask][:, :3].mean(1)
    dark, bright = np.percentile(light, (5, 95))
    share = low + (high - low) * np.clip((light - dark) / (bright - dark), 0, 1)
    p[mask, :3] = np.array(tone) * share[:, None]
    image.pixels.foreach_set(p.ravel())
    image.update()
    image.pack()


def hang(ob, look, k):
    """Takes the hair and the tails of the scarf out of the wind. Returns, for each rope, the points it has."""
    ropes = look["ropes"]
    p = heroes.points_of(ob) / k
    skull = (((p - np.array(look["skull"][0])) / np.array(look["skull"][1])) ** 2).sum(1) < 1
    tone = paint_of(ob)
    r, g, b = tone.T
    colors = {"pale": (np.minimum(np.minimum(r, g), b) > 0.22) & (r - b < 0.10), "loose": None}
    found = {name: along(p, rope[0]) for name, rope in ropes.items()}
    nearest = np.argmin([found[n][0] for n in ropes], axis=0)
    e = np.empty(len(ob.data.edges) * 2, int)
    ob.data.edges.foreach_get("vertices", e)
    a, b = e.reshape(-1, 2).T

    def loose(line, knot):
        """What hangs from the knot: with the knot taken away, the piece that has the point of the line."""
        free = np.linalg.norm(p - np.array(line[0]), axis=1) > knot
        tip = np.argmin(np.where(free, np.linalg.norm(p - np.array(line[-1]), axis=1), 9))
        got, last = np.zeros(len(p), bool), 0
        got[tip] = True
        open_ = free[a] & free[b]
        while got.sum() != last:
            last = got.sum()
            got[b[got[a] & open_]] = True
            got[a[got[b] & open_]] = True
        return got
    out, mine, whole = p.copy(), {}, np.zeros(len(p), bool)
    for i, (name, (old, new, color, thick)) in enumerate(ropes.items()):
        far, at = found[name]
        if color == "loose":
            own = loose(old, thick)
            own &= (nearest == i) | ~np.any([loose(o[0], o[3]) for n, o in ropes.items() if n != name and o[2] == "loose"], axis=0)
        else:
            own = colors[color] & (far < thick) & ((p[:, 1] < -0.035) | (p[:, 2] > 1.86) & (p[:, 0] < -0.05)) & ((tone.min(1) > 0.42) | (p[:, 2] > 1.65)) & ~skull
        moved = np.zeros_like(p)
        total = np.zeros(len(p))
        for s in range(len(old) - 1):
            start, c = Vector(old[s]), Vector(new[s])
            turn = np.array((Vector(old[s + 1]) - start).rotation_difference(Vector(new[s + 1]) - c).to_matrix())
            stretch = (Vector(new[s + 1]) - c).length / (Vector(old[s + 1]) - start).length
            way = np.array((Vector(old[s + 1]) - start).normalized())
            q = p - np.array(start)
            q = q + (q @ way)[:, None] * way * (stretch - 1)
            share = np.maximum(1 - np.abs(at - s - 0.5), 0)
            moved += (q @ turn.T + np.array(c)) * share[:, None]
            total += share
        moved /= np.maximum(total, 1e-6)[:, None]
        root = smooth(0.30 if color == "loose" else 0.0, 0.80 if color == "loose" else 0.45, at)[:, None]
        out = np.where(own[:, None], p * (1 - root) + moved * root, out)
        mine[name] = own & (at > 0.02)
        whole |= own
        print("INFO %s: %d points" % (name, own.sum()))
    torn = np.linalg.norm(out[a] - out[b], axis=1) - np.linalg.norm(p[a] - p[b], axis=1) > 0.03
    print("INFO stretched edges: %d" % torn.sum())
    for i in np.nonzero(torn)[0][::max(1, torn.sum() // 14)]:
        print("INFO   ", p[a[i]].round(2), whole[a[i]], p[b[i]].round(2), whole[b[i]], "color", tone[a[i]].round(2), tone[b[i]].round(2))
    ob.data.vertices.foreach_set("co", (out * k).ravel())
    ob.data.update()
    cloth = np.any([mine[n] for n, o in ropes.items() if o[2] == "loose"], axis=0)
    dye(ob, cloth, look["cloth"], 0.45, 1.0)
    return mine


def fit(name):
    """Only the body with the ropes hanging, to look at: no bones and no clips."""
    look = LOOKS[name]
    make_models.reset()
    ob = make_models.forge()["load"](look["source"], look["turn"], look["height"], look["faces"], 1024, look["bright"])
    k = look["height"] / 2.0
    ob.data.transform(Matrix.Translation((-look["middle"] * k, 0, 0)))
    hang(ob, look, k)
    make_models.OUT = os.environ["FIT"]
    make_models.export(name + "_fit")


def build(name):
    look = LOOKS[name]
    k = look["height"] / 2.0
    ahead = look.get("back", 0.0)
    if ahead:
        for key in ("joints",):
            look[key] = {at: (x, y - ahead, z) for at, (x, y, z) in look[key].items()}
        look["hair"] = tuple((x, y - ahead, z) for x, y, z in look["hair"])
        look["skirt"] = (*look["skirt"][:4], *((half, front - ahead, back - ahead) for half, front, back in look["skirt"][4:]))
    ours = ("middle", "ropes", "skull", "cloth", "back", "curl", "plates", "pelt", "mane", "light", "veil", "gown", "woven", "helm")
    heroes.BODIES[name] = {key: v for key, v in look.items() if key not in ours}
    forge, heat = make_models.forge, monsters.heat

    def forged():
        kit = forge()
        load = kit["load"]

        def centered(*args, **more):
            ob = load(*args, **more)
            ob.data.transform(Matrix.Translation((-look.get("middle", 0.0) * k, -ahead * k, 0)))
            if "ropes" in look:
                for rope, points in hang(ob, look, k).items():
                    ob.data.attributes.new("rope_" + rope, "FLOAT", "POINT").data.foreach_set("value", points.astype(np.float32))
            return ob
        kit["load"] = centered
        return kit

    def heated(ob, bones, apart=()):
        heat(ob, bones, apart)
        if "ropes" in look:
            follow(ob, look, k)
        else:
            rule(ob, look, k)
            grasp(ob, look, k)
            if "light" in look:
                lit(ob, name, *look["light"])
        if "woven" in look:
            woven(ob, look, k)
    make_models.forge, monsters.heat = forged, heated
    if name != "ninja":
        # what was made by hand for the body of today does not fit this one
        for one in ("stiff", "ghostly", "possessed", "loosen", "veiled"):
            setattr(heroes, one, lambda *args: None)
    out = os.path.join(HERE, "skins")
    os.makedirs(out, exist_ok=True)
    make_models.OUT = out
    arm = heroes.ALL[name](make_models)
    arm.animation_data.action = None
    make_models.export(SHEETS.get(name, name + "_v2"), True)


# The names of the files: the ones of the sources are not all v2.
SHEETS = {"reaper": "reaper_v3", "algoz": "algoz_v3"}


def woven(ob, look, k):
    """The image of the metal came with spots of steel over the cloth and spots of cloth over the plates. What hangs is cloth and the plates are steel."""
    image = next(n for n in ob.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and "ORM" in n.image.name).image
    names = [g.name for g in ob.vertex_groups]
    hangs = {i for i, name in enumerate(names) if name.startswith(("skirt", "hair"))}
    p = heroes.points_of(ob) / k
    x, y, z = p.T
    cloth = np.array([sum(g.weight for g in v.groups if g.group in hangs) > 0.35 for v in ob.data.vertices])
    for (x0, x1), (y0, y1), (z0, z1) in look["woven"]:
        cloth |= (np.abs(x) > x0) & (np.abs(x) < x1) & (y > y0) & (y < y1) & (z > z0) & (z < z1)
    plate = np.zeros(len(p), bool)
    for sign, near, low, arm in look.get("plates", ()):
        plate |= (x * sign > near + 0.03) & (z > low)
    if look.get("helm"):
        plate |= z > look["helm"]
    plate &= ~cloth
    wide, tall = image.size
    orm = generated_model.read(image)
    steel, soft = texels(ob, plate, wide, tall), texels(ob, cloth, wide, tall)
    orm[steel, 2] = np.maximum(orm[steel, 2], 0.42)
    orm[soft, 2] = 0.0
    orm[soft, 1] = np.maximum(orm[soft, 1], 0.84)
    image.pixels.foreach_set(orm.astype(np.float32).ravel())
    image.update()
    image.pack()
    print("INFO woven: %d points of cloth, %d of plate" % (cloth.sum(), plate.sum()))


def grasp(ob, look, k):
    """The hands came half closed. Three more bends, one at each joint of the fingers, around a line that goes along the palm."""
    j = {key: np.array(at) * k for key, at in look["joints"].items()}
    names = [g.name for g in ob.vertex_groups]
    p = heroes.points_of(ob)
    held = np.zeros(len(p))
    index = {names.index("hand_r"): 1, names.index("hand_l"): 1}
    for v in ob.data.vertices:
        held[v.index] = sum(g.weight for g in v.groups if g.group in index)
    long = np.linalg.norm(j["tip"] - j["knuckle"])
    for sign in (1, -1):
        flip = np.array((sign, 1, 1))
        way = (j["tip"] - j["knuckle"]) / long
        # the axis of the bends goes from the little finger to the first one
        axis = np.array((0, 1.0, 0)) - way * way[1]
        axis /= np.linalg.norm(axis)
        q = p * flip
        depth = (q - j["knuckle"]) @ way
        side = (q - j["knuckle"]) @ np.cross(axis, way)
        # the thumb is the part next to the body, above the middle of the fingers
        thumb = (side * np.sign(np.cross(axis, way)[0]) < -0.055 * k) & (depth < long * 0.75)
        own = (p[:, 0] * sign > 0) & (held > 0.5) & ~thumb
        for at, degrees in ((0.66, look["curl"][2]), (0.34, look["curl"][1]), (0.0, look["curl"][0])):
            hinge = j["knuckle"] + way * long * at
            bend = smooth(at * long - 0.010, at * long + 0.014, depth) * own
            turn = np.array(Matrix.Rotation(math.radians(degrees), 3, Vector(axis)))
            q = q * (1 - bend[:, None]) + ((q - hinge) @ turn.T + hinge) * bend[:, None]
        p = np.where(own[:, None], q * flip, p)
    ob.data.vertices.foreach_set("co", p.ravel())
    ob.data.update()


def rule(ob, look, k):
    """What the heat does not know: plates are stiff, the pelt lies on the back, the mane and the veil hang from the head."""
    if "mane" in look:
        mane(ob, look, k)
    names = [g.name for g in ob.vertex_groups]
    count = len(ob.data.vertices)
    w = np.zeros((count, len(names)))
    for v in ob.data.vertices:
        for g in v.groups:
            w[v.index, g.group] = g.weight
    p = heroes.points_of(ob) / k
    x, y, z = p.T
    at = {name: i for i, name in enumerate(names)}
    strands = [at["hair_%d" % i] for i in range(len(look.get("hair", ())) - 1)]
    w[:, strands] = 0
    lost = w.sum(1) < 0.05
    w[lost] = 0
    w[lost, at["spine"]] = 1
    w /= w.sum(1, keepdims=True)

    def give(share, **bones):
        one = np.zeros(len(names))
        for bone, value in bones.items():
            one[at[bone]] = value
        w[:] = w * (1 - share[:, None]) + one * share[:, None]
    for sign, near, low, arm in look.get("plates", ()):
        share = smooth(near, near + 0.05, x * sign) * smooth(low - 0.02, low + 0.03, z)
        give(share, **{"arm_" + ("r" if sign > 0 else "l"): arm, "spine": 1 - arm})
    if look.get("pelt"):
        # behind the back and over the left shoulder, down to the hips
        share = smooth(-0.165, -0.205, y) * smooth(0.82, 0.88, z) * (x < 0.14)
        low = 0.5 * smooth(1.25, 0.95, z)
        one = np.zeros_like(w)
        one[:, at["spine"]], one[:, at["hips"]] = 1 - low, low
        w[:] = w * (1 - share[:, None]) + one * share[:, None]
    if "gown" in look:
        # closed all around: its hem goes with the shins, or a long step comes out through it
        share = look["gown"] * smooth(0.72, 0.26, z) * smooth(0.10, 0.15, z)
        right = smooth(-0.13, 0.13, x)
        one = np.zeros_like(w)
        one[:, at["shin_r"]], one[:, at["shin_l"]] = right, 1 - right
        w[:] = w * (1 - share[:, None]) + one * share[:, None]
    joints = [spot[2] for spot in look.get("hair", ())]

    def strand():
        """Only by the height: from the head to the first bone, and then from bone to bone."""
        one = np.zeros_like(w)
        left = np.ones(count)
        for i, bone in enumerate(strands):
            enters = smooth(joints[i] + 0.04, joints[i] - 0.07, z)
            one[:, bone] = enters
            one[:, at["head"] if i == 0 else strands[i - 1]] -= enters if i else 0
            if i == 0:
                one[:, at["head"]] = left - enters
        return np.clip(one, 0, 1)
    if look.get("veil"):
        # the skull, the ring of light and what is tied to them are stiff
        head = np.maximum(smooth(1.60, 1.66, z), smooth(1.52, 1.58, z) * (y > 0.09) * (np.abs(x) < 0.09))
        give(head, head=1.0)
        # at the sides the trunk is round, so the cloth begins more ahead, and the arms start right after it
        edge = np.interp(z, (1.17, 1.30, 1.42, 1.52, 1.62, 1.72), (-0.090, -0.090, -0.078, -0.065, -0.050, -0.040))
        edge = edge + 0.030 * smooth(0.08, 0.14, np.abs(x))
        share = smooth(edge + 0.010, edge - 0.008, y) * smooth(1.10, 1.14, z) * smooth(1.76, 1.68, z) * smooth(0.235, 0.205, np.abs(x) + 0.35 * np.maximum(z - 1.36, 0))
        w[:] = w * (1 - share[:, None]) + strand() * share[:, None]
        print("INFO veil: %d points" % (share > 0.5).sum())
    if "mane" in look:
        loose = np.empty(count, np.float32)
        ob.data.attributes["mane"].data.foreach_get("value", loose)
        w[loose > 0.5] = strand()[loose > 0.5]
        ob.data.attributes.remove(ob.data.attributes["mane"])
    keep = np.sort(w, axis=1)[:, -4][:, None]
    w = np.where((w >= keep) & (w > 0.004), w, 0)
    w /= w.sum(1, keepdims=True)
    for group in ob.vertex_groups:
        group.remove(range(count))
        for i in np.nonzero(w[:, group.index])[0]:
            group.add([int(i)], float(w[i, group.index]), "REPLACE")


def mane(ob, look, k):
    """The hair and the back came as one skin. The hair becomes a sheet of two sides that only follows the head, and what is under it goes in."""
    me = bmesh.new()
    me.from_mesh(ob.data)
    mark = me.verts.layers.float.new("mane")
    highs, halves = (np.array(line) for line in zip(*look["mane"]))
    ahead = look.get("back", 0.0)
    mine = []
    for face in me.faces:
        x, y, z = face.calc_center_median() / k
        if highs[0] < z < highs[-1] and abs(x) < np.interp(z, highs, halves) and y + ahead < 0.06 and face.normal.y < 0.35:
            mine.append(face)
    own = set(mine)
    core = {v for f in mine for v in f.verts if all(n in own for n in v.link_faces)}
    print("INFO mane: %d faces" % len(mine))
    for inside in (False, True):
        made = bmesh.ops.duplicate(me, geom=mine)["geom"]
        verts = [g for g in made if isinstance(g, bmesh.types.BMVert)]
        for v in verts:
            v[mark] = 1.0
        if inside:
            normals = {v: v.normal.copy() for v in verts}
            for v in verts:
                v.co -= normals[v] * 0.012 * k
            bmesh.ops.reverse_faces(me, faces=[g for g in made if isinstance(g, bmesh.types.BMFace)])
        else:
            for v in verts:
                v.co += v.normal * 0.002 * k
    for v in core:
        v.co.y += 0.030 * k
    me.normal_update()
    me.to_mesh(ob.data)
    me.free()


def lit(ob, name, kind, strength):
    """The violet cracks and strands of the Ceifador and the green eyes and stone of the Necromante have a light of their own."""
    tree = ob.material_slots[0].material.node_tree
    source = next(n for n in tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name)
    p = generated_model.read(source.image)
    r, g, b = p[:, :, 0], p[:, :, 1], p[:, :, 2]
    most = np.maximum(p[:, :, :3].max(2), 1e-4)
    if kind == "violet":
        # the drawing had these cracks, and the paint came with only a shade of them: any violet counts
        hot = smooth(0.038, 0.110, b - g) * smooth(-0.004, 0.012, r - g)
        for turn in range(1):
            hot = np.maximum(hot, 0.6 * np.max([np.roll(hot, step, axis) for axis in (0, 1) for step in (1, -1)], axis=0))
        color = (0.42, 0.10, 1.0)
        # the paint under the light gets its color back too
        tint = np.stack([0.30 * hot, 0.10 * hot, 0.62 * hot], 2)
        p[:, :, :3] = p[:, :, :3] * (1 - 0.7 * hot[:, :, None]) + tint * 0.7
        source.image.pixels.foreach_set(p.astype(np.float32).ravel())
        source.image.update()
        source.image.pack()
    else:
        hot = smooth(0.25, 0.55, (g - np.maximum(r, b * 0.8)) / most) * smooth(0.10, 0.30, g)
        color = (0.10, 1.0, 0.42)
    print("INFO light: %.4f lit" % (hot > 0.5).mean())
    light = np.ones_like(p)
    for i in range(3):
        light[:, :, i] = hot * color[i]
    while light.shape[0] > 1024:
        light = (light[::2, ::2] + light[1::2, ::2] + light[::2, 1::2] + light[1::2, 1::2]) / 4
    image = bpy.data.images.new(name + "_emission", light.shape[1], light.shape[0])
    image.pixels.foreach_set(light.astype(np.float32).ravel())
    image.pack()
    node = tree.nodes.new("ShaderNodeTexImage")
    node.image = image
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    tree.links.new(node.outputs["Color"], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = strength


def follow(ob, look, k):
    """The hair follows only its height, from the head to the last bone; the scarf goes with the chest; nothing else feels them."""
    names = [g.name for g in ob.vertex_groups]
    count = len(ob.data.vertices)
    w = np.zeros((count, len(names)))
    for v in ob.data.vertices:
        for g in v.groups:
            w[v.index, g.group] = g.weight

    def rope(which):
        value = np.empty(count, np.float32)
        ob.data.attributes["rope_" + which].data.foreach_get("value", value)
        return value > 0.5
    z = heroes.points_of(ob)[:, 2] / k
    strands = [names.index("hair_%d" % i) for i in range(len(look["hair"]) - 1)]
    head, spine, hips = names.index("head"), names.index("spine"), names.index("hips")
    joints = [at[2] for at in look["hair"]]
    w[:, strands] = 0
    lost = w.sum(1) < 0.05
    w[lost] = 0
    w[lost, head] = z[lost] > joints[-1]
    w[lost, spine] = z[lost] <= joints[-1]
    hair = rope("hair")
    w[hair] = 0
    left = np.ones(count)
    for i, bone in enumerate(strands):
        enters = smooth(joints[i] + 0.04, joints[i] - 0.05, z)
        w[hair, bone] = enters[hair]
        before = head if i == 0 else strands[i - 1]
        w[hair, before] = (left - enters)[hair] if i == 0 else (w[hair, before] - enters[hair])
    cloth = rope("scarf") | rope("tail")
    w[cloth] = 0
    low = 0.6 * smooth(1.25, 1.0, z)
    w[cloth, spine], w[cloth, hips] = (1 - low)[cloth], low[cloth]
    w = np.clip(w, 0, None)
    keep = np.sort(w, axis=1)[:, -4][:, None]
    w = np.where((w >= keep) & (w > 0.004), w, 0)
    w /= w.sum(1, keepdims=True)
    for group in ob.vertex_groups:
        group.remove(range(count))
        for i in np.nonzero(w[:, group.index])[0]:
            group.add([int(i)], float(w[i, group.index]), "REPLACE")
    for one in [a.name for a in ob.data.attributes if a.name.startswith("rope_")]:
        ob.data.attributes.remove(ob.data.attributes[one])


if __name__ == "__main__":
    for item in sys.argv[sys.argv.index("--") + 1:]:
        (fit if "FIT" in os.environ else build)(item)
    print("SKINS DONE")
