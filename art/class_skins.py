"""New looks for the classes, over the skeleton and the clips that each class already has. The bodies are the ones the owner approved in docs/ESBOCOS.md.
Nothing of the game changes: the result goes to art/skins/<name>.glb, and whoever puts it in the game copies it from there.
Usage: blender -b --factory-startup --python art/class_skins.py -- ninja"""
import os
import sys

import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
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
        "cloth": (0.42, 0.135, 0.16), "skull": ((0, 0.05, 1.785), (0.125, 0.128, 0.130)),
    },
}
held = {}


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


def dye(ob, points, tone, low, high):
    """The cloth came washed out by the light of the drawing: one color again, with its folds. tone: the color at full light."""
    image = next(n for n in ob.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name).image
    wide, tall = image.size
    p = np.empty(len(image.pixels), np.float32)
    image.pixels.foreach_get(p)
    p = p.reshape(tall, wide, 4)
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
    heroes.BODIES[name] = {key: v for key, v in look.items() if key not in ("middle", "ropes", "skull", "cloth")}
    forge, heat = make_models.forge, monsters.heat

    def forged():
        kit = forge()
        load = kit["load"]

        def centered(*args, **more):
            ob = load(*args, **more)
            ob.data.transform(Matrix.Translation((-look["middle"] * k, 0, 0)))
            mine = hang(ob, look, k)
            for rope, points in mine.items():
                ob.data.attributes.new("rope_" + rope, "FLOAT", "POINT").data.foreach_set("value", points.astype(np.float32))
            return ob
        kit["load"] = centered
        return kit

    def heated(ob, bones, apart=()):
        heat(ob, bones, apart)
        follow(ob, look, k)
    make_models.forge, monsters.heat = forged, heated
    out = os.path.join(HERE, "skins")
    os.makedirs(out, exist_ok=True)
    make_models.OUT = out
    arm = heroes.ALL[name](make_models)
    arm.animation_data.action = None
    make_models.export(name + "_v2", True)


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
