"""Gives the Riok bones and moves, without any paid clip. The body wears the skeleton of our heroes. Standing, walking and running learn from the
Lutador; the blows, the dodge and the abilities are only his (riok_own.py). The six other arms have three bones each and are led by the wrist (two bones solved from the shoulder), with a spring, so
that they drag behind the body. The skirt is a small simulation of strips that the legs push. The parts come from art/riok.py.
Usage: blender -b --factory-startup --python art/riok_moves.py -- [folder for the pictures] [clip clip ...]
Result: assets/models/riok.glb. With names of clips only those are made and nothing is saved: to look at them fast."""
import math
import os
import sys
import tempfile

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
source = os.path.join(HERE, "riok.py")
sys.argv = ["blender", "--", os.path.join(tempfile.gettempdir(), "riok_still.glb")]
parts = {"__file__": source, "__name__": "riok"}
exec(compile(open(source, encoding="utf-8").read(), source, "exec"), parts)
sys.path.insert(0, HERE)
from riok_own import OWN, key_at

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

FPS = 60
SHOTS, ONLY = (ARGS[0] if ARGS else None), ARGS[1:]
scene = bpy.context.scene
scene.render.fps = FPS
V = Vector
# He was made looking to -Y; our heroes look to +Y. From here on: +X is his right, +Y the front.
TURN = Matrix.Rotation(math.pi, 4, "Z")
meshes = {o.name: o for o in bpy.data.objects if o.type == "MESH"}
for ob in meshes.values():
    ob.data.transform(TURN)
body, halo = meshes["Riok_Body"], meshes["Riok_Halo"]
LOW = parts["low"]
EXTRA = {}
for name, (_, _, points, _, _) in parts["ARMS"].items():
    EXTRA[name] = [V((-x, -y, z - LOW)) for x, y, z in points]

# --- The skeleton
HALF = {"arm": (0.255, -0.045, 1.425), "fore": (0.365, -0.035, 1.175), "hand": (0.432, 0.045, 0.935), "grip": (0.452, 0.075, 0.82),
        "leg": (0.105, -0.01, 0.93), "shin": (0.17, 0.0, 0.52), "foot": (0.225, -0.05, 0.10)}
heads = {"root": V(), "hips": V((0, -0.02, 0.98)), "spine": V((0, -0.02, 1.07)), "head": V((0, -0.03, 1.55))}
for kind, (x, y, z) in HALF.items():
    heads[kind + "_r"], heads[kind + "_l"] = V((x, y, z)), V((-x, y, z))
PARENT = {"hips": "root", "spine": "hips", "head": "spine"}
for s in "lr":
    PARENT.update({"leg_" + s: "hips", "shin_" + s: "leg_" + s, "foot_" + s: "shin_" + s, "arm_" + s: "spine", "fore_" + s: "arm_" + s, "hand_" + s: "fore_" + s, "grip_" + s: "hand_" + s})
NEXT = {"arm": "fore", "fore": "hand", "hand": "grip", "leg": "shin", "shin": "foot"}
BODY = ["root", "hips", "leg_l", "shin_l", "foot_l", "leg_r", "shin_r", "foot_r", "spine", "arm_l", "fore_l", "hand_l", "grip_l", "arm_r", "fore_r", "hand_r", "grip_r", "head"]
order = list(BODY)
for name, points in EXTRA.items():
    for i, piece in enumerate(("upper", "fore", "hand")):
        bone = f"{name}_{piece}"
        heads[bone] = points[i]
        PARENT[bone] = "spine" if i == 0 else order[-1]
        order.append(bone)
heads["halo"], PARENT["halo"] = V((0, -0.215, 0.80 - LOW)), "spine"
order.append("halo")
# The strips of the skirt: angle (0 in front, 90 at his right); at each height, half the width, the front and the back.
STRIPS = [0, 28, 58, 90, 122, 152, 180, 208, 238, 270, 302, 332]
RINGS = [(0.93, 0.20, 0.15, -0.14), (0.66, 0.285, 0.16, -0.17), (0.40, 0.335, 0.155, -0.18), (0.10, 0.37, 0.15, -0.19)]


def on_ring(k, degrees):
    z, half, front, behind = RINGS[k]
    a = math.radians(degrees)
    return V((half * math.sin(a), (front + behind) / 2 + (front - behind) / 2 * math.cos(a), z))


strip_points = [[on_ring(k, a) for k in range(4)] for a in STRIPS]
for i, points in enumerate(strip_points):
    for k in range(3):
        bone = f"robe{i}_{k}"
        heads[bone], PARENT[bone] = points[k], (f"robe{i}_{k - 1}" if k else "hips")
        order.append(bone)

before, acts = set(bpy.data.objects), set(bpy.data.actions)
bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "fighter.glb"))
new = set(bpy.data.objects) - before
teacher = next(o for o in new if o.type == "ARMATURE")
for track in list(teacher.animation_data.nla_tracks):
    teacher.animation_data.nla_tracks.remove(track)
lent = {a.name.split(".")[0]: a for a in set(bpy.data.actions) - acts}
for a in lent.values():
    a.use_fake_user = True
for ob in new - {teacher}:
    bpy.data.objects.remove(ob, do_unlink=True)
old = {b.name: b.head_local.copy() for b in teacher.data.bones}
UPRIGHT = teacher.data.bones["hips"].matrix_local.to_quaternion()
turns = {name: Quaternion() for name in heads}
for name in BODY:
    kind, _, s = name.partition("_")
    if kind in NEXT:
        turns[name] = (old[f"{NEXT[kind]}_{s}"] - old[name]).rotation_difference(heads[f"{NEXT[kind]}_{s}"] - heads[name])
for s in "lr":
    turns["grip_" + s] = turns["hand_" + s]
own = {name: turns[name] @ UPRIGHT for name in heads}

data = bpy.data.armatures.new("Rig")
rig = bpy.data.objects.new("Rig", data)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for name in order:
    bone = data.edit_bones.new(name)
    bone.tail = (0, 0, 0.1)
    bone.matrix = Matrix.Translation(heads[name]) @ own[name].to_matrix().to_4x4()
    bone.length = 0.1
    if name in PARENT:
        bone.parent = data.edit_bones[PARENT[name]]
bpy.ops.object.mode_set(mode="OBJECT")


# --- Who moves each point of the body
def smooth(a, b, x):
    x = np.clip((x - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


co = np.array([v.co[:] for v in body.data.vertices])
x, y, z = np.abs(co[:, 0]), co[:, 1], co[:, 2]
w = {name: np.zeros(len(co)) for name in order}
# The arms: beyond a line that goes down from the top of the shoulder, through the armpit, between the hand and the plates of the hip.
edge = np.interp(z, [0.68, 1.0, 1.15, 1.27, 1.36, 1.5], [0.352, 0.33, 0.28, 0.245, 0.215, 0.20])
soft = np.interp(z, [1.27, 1.34, 1.42], [0.004, 0.02, 0.055])
arm = smooth(-1, 1, (x - edge) / soft) * (z > 0.66)
# Under the armpit an arm is whatever holds together with the wrist, so no tip of a plate goes with the hand.
LINE = 1.22
_, weld = np.unique(np.round(co, 5), axis=0, return_inverse=True)
weld = weld.ravel()
edges = np.array([e.vertices[:] for e in body.data.edges])


def whole(among, spot):
    """The points of this part of the body that hold together with the one nearest to the spot, at both sides."""
    pairs = weld[edges[among[edges].all(1)]]
    island = np.arange(weld.max() + 1)
    while True:
        least = island.copy()
        np.minimum.at(least, pairs[:, 0], island[pairs[:, 1]])
        np.minimum.at(least, pairs[:, 1], island[pairs[:, 0]])
        least = least[least]
        if (least == island).all():
            break
        island = least
    found = np.zeros(len(co), bool)
    inside = np.nonzero(among)[0]
    for side in (1, -1):
        found |= island[weld] == island[weld[inside[np.argmin(((co[inside] - np.array(spot) * (side, 1, 1)) ** 2).sum(1))]]]
    return found & among


limb = whole(z < LINE, HALF["hand"])
print("ARMS points", limb.sum(), "lowest", round(z[limb].min(), 2), "innermost", round(x[limb & (z < LINE)].min(), 2))
arm = np.where(z < LINE, limb, arm)


def along(a, b):
    a, b = np.array(a), np.array(b)
    line = b - a
    points = np.c_[x, y, z]
    return (points - a) @ line / np.linalg.norm(line)


elbow = smooth(-0.055, 0.055, 0.5 * (along(HALF["arm"], HALF["fore"]) - math.dist(HALF["arm"], HALF["fore"])) + 0.5 * along(HALF["fore"], HALF["hand"]))
hand = smooth(-0.035, 0.03, along(HALF["hand"], HALF["grip"]))
right = co[:, 0] > 0
for s, mine in (("r", right), ("l", ~right)):
    w["arm_" + s] += arm * (1 - elbow) * mine
    w["fore_" + s] += arm * elbow * (1 - hand) * mine
    w["hand_" + s] += arm * elbow * hand * mine
rest_of = 1 - arm
# The hair on the back stays with the back.
neck = smooth(1.50, 1.60, z) * np.where(y < -0.075, smooth(1.60, 1.74, z), 1)
waist = smooth(1.0, 1.16, z)
w["head"] += rest_of * neck
w["spine"] += rest_of * (1 - neck) * waist
under = rest_of * (1 - neck) * (1 - waist)
# What is left is the hip: the belt with its skull stays, the skirt hangs, the feet are of the legs.
hem = 1 - smooth(0.80, 0.93, np.where((y > 0.11) & (x < 0.17), z + 0.06, z))
shin_x = np.interp(z, [0.10, 0.52], [0.225, 0.17])
shin_y = np.interp(z, [0.10, 0.52], [-0.05, 0.0])
off = np.hypot(x - shin_x, y - shin_y)
leg = whole((z < 0.105) & (off < 0.26) | (z < 0.32) & (off < 0.085), (0.225, 0.08, 0.03))
print("LEGS points", leg.sum(), "highest", round(z[leg].max(), 2))
foot = 1 - smooth(0.09, 0.15, z)
for s, mine in (("r", right), ("l", ~right)):
    w["foot_" + s] += under * leg * foot * mine
    w["shin_" + s] += under * leg * (1 - foot) * mine
cloth = under * ~leg
w["hips"] += cloth * (1 - hem)
half = np.interp(-z, [-r[0] for r in RINGS], [r[1] for r in RINGS])
middle = np.interp(-z, [-r[0] for r in RINGS], [(r[2] + r[3]) / 2 for r in RINGS])
deep = np.interp(-z, [-r[0] for r in RINGS], [(r[2] - r[3]) / 2 for r in RINGS])
angle = np.degrees(np.arctan2(co[:, 0] / half, (y - middle) / deep)) % 360
down = [1 - smooth(0.60, 0.72, z), 1 - smooth(0.34, 0.46, z)]
level = [1 - down[0], down[0] * (1 - down[1]), down[0] * down[1]]
for i, a in enumerate(STRIPS):
    b, c = STRIPS[i - 1] - (360 if i == 0 else 0), STRIPS[(i + 1) % len(STRIPS)] + (360 if i == len(STRIPS) - 1 else 0)
    at = np.where(angle > c, angle - 360, angle)
    share = np.clip(np.where(at < a, (at - b) / (a - b), (c - at) / (c - a)), 0, 1)
    for k in range(3):
        w[f"robe{i}_{k}"] += cloth * hem * share * level[k]


def bind(ob, weights):
    names = list(weights)
    table = np.array([weights[n] for n in names]).T
    least = np.sort(table, axis=1)[:, -4][:, None] if table.shape[1] > 4 else 0
    table = np.where((table >= least) & (table > 0.004), table, 0)
    table /= table.sum(1, keepdims=True)
    ob.vertex_groups.clear()
    for i, name in enumerate(names):
        group = ob.vertex_groups.new(name=name)
        for v in np.nonzero(table[:, i])[0]:
            group.add([int(v)], float(table[v, i]), "REPLACE")
    ob.parent = rig
    ob.modifiers.new("Armature", "ARMATURE").object = rig


bind(body, w)
bind(halo, {"halo": np.ones(len(halo.data.vertices))})
for name in EXTRA:
    ob = meshes["Riok_Arm_" + name]
    ob.parent = rig
    ob.modifiers.new("Armature", "ARMATURE").object = rig
for ob in meshes.values():
    ob.hide_viewport = True

# --- The moves
P = rig.pose.bones
for bone in P:
    bone.rotation_mode = "QUATERNION"
local = {b.name: ((b.parent.matrix_local.inverted() @ b.matrix_local) if b.parent else b.matrix_local.copy()) for b in data.bones}
size = heads["hips"].z / old["hips"].z
LOOPS = {"idle", "relax", "walk", "run", "walk_relax", "run_relax"}
LEN = {n: ((p[1] - p[0]).length, (p[2] - p[1]).length) for n, p in EXTRA.items()}
DARK = ("high_r", "high_l", "low_r", "low_l")
PRAY = ("pray_r", "pray_l")


def wear(who, action):
    who.animation_data_create()
    who.animation_data.action = action
    if action is not None and action.slots:
        who.animation_data.action_slot = action.slots[0]


def eased(keys, t):
    """keys: [(tick, (x, y, z), pitch of the hand)] -> the same at t. x counts outwards, y ahead, z up, from where the wrist rests."""
    if t <= keys[0][0]:
        return V(keys[0][1]), keys[0][2]
    for (a, p, m), (b, q, n) in zip(keys, keys[1:]):
        if t <= b:
            f = (t - a) / (b - a)
            f = f * f * (3 - 2 * f)
            return V(p).lerp(V(q), f), m + (n - m) * f
    return V(keys[-1][1]), keys[-1][2]


NONE = [(0, (0, 0, 0), 0)]
# How the other arms go in each clip. "all", "high", "low" and "pray" serve both sides; "near" and "far" are the side of the blow and the other.
ARMS = {
    "idle": {"high": [(0, (0.04, 0.10, -0.03), -12)], "low": [(0, (0.02, 0.14, -0.06), -15)]},
    "walk": {"high": [(0, (0.02, -0.03, -0.02), 5)], "low": [(0, (0.0, -0.03, -0.05), 5)]},
    "walk_relax": {"high": [(0, (0.0, -0.03, -0.02), 5)], "low": [(0, (0.0, -0.03, -0.03), 5)]},
    "run": {"high": [(0, (0.16, -0.38, -0.42), 40)], "low": [(0, (0.0, -0.30, -0.28), 40)]},
    "run_relax": {"high": [(0, (0.16, -0.38, -0.42), 40)], "low": [(0, (0.0, -0.30, -0.28), 40)]},
    "hurt": {"all": [(0, (0, 0, 0), 0), (5, (0.10, 0.16, -0.12), -40), (12, (0.06, 0.10, -0.10), -25), (34, (0, 0, 0), 0)],
             "pray": [(0, (0, 0, 0), 0), (5, (0.06, 0.03, -0.04), 0), (12, (0.05, 0.02, -0.04), 0), (32, (0, 0, 0), 0)]},
    "death": {"high": [(0, (0, 0, 0), 0), (12, (0.10, 0.10, 0.05), -30), (40, (0.35, 0.10, -0.60), -50)], "low": [(0, (0, 0, 0), 0), (12, (0.06, 0.10, 0.0), -30), (40, (0.18, 0.12, -0.40), -50)],
              "pray": [(0, (0, 0, 0), 0), (14, (0.06, 0.04, 0.0), 0), (40, (0.22, 0.05, -0.20), 0)]},
}
# How much the two arms of the body leave the guard of the Lutador and hang open, away from the hands in prayer: the hand of the blow, the other.
OPEN = {"idle": (1, 1), "stop": (0.9, 0.9), "draw": (0.9, 0.9), "sheathe": (0.9, 0.9), "run": (0.5, 0.5), "walk": (1, 1), "death": (0, 0), "hurt": (0.7, 0.7)}
# How much each arm sways alone, in metres.
SWAY = {"idle": 0.030, "relax": 0.045, "walk": 0.022, "walk_relax": 0.022, "run": 0.018, "run_relax": 0.018}
WIND = {"run": 5.0, "run_relax": 5.0, "walk": 1.2, "walk_relax": 1.2}


def keys_of(clip, name):
    kind = name.split("_")[0]
    table = ARMS.get(clip, {})
    for word in (kind, "all" if kind != "pray" else ""):
        if word in table:
            return table[word]
    return NONE


def solve(shoulder, wrist, bend, a, b):
    """Two bones from the shoulder to the wrist; bend says to which side the elbow goes. The elbow and where the wrist could go."""
    line = wrist - shoulder
    far = min(max(line.length, abs(a - b) + 0.02), (a + b) * 0.985)
    line.normalize()
    side = (bend - line * bend.dot(line)).normalized()
    u = (a * a - b * b + far * far) / (2 * far)
    return shoulder + line * u + side * math.sqrt(max(a * a - u * u, 0)), shoulder + line * far


def keep_off_floor(there, spun, s):
    """His arms are longer than those of the Lutador: a hand that would go into the ground stops on it, and the elbow bends."""
    arm, fore, hand = (k + s for k in ("arm_", "fore_", "hand_"))
    way = {b: spun[b] @ own[b].inverted() for b in (arm, fore, hand)}
    shoulder = there["spine"].translation + spun["spine"] @ own["spine"].inverted() @ (heads[arm] - heads["spine"])
    elbow = shoulder + way[arm] @ (heads[fore] - heads[arm])
    wrist = elbow + way[fore] @ (heads[hand] - heads[fore])
    tip = wrist + way[hand] @ ((heads["grip_" + s] - heads[hand]) * 1.9)
    under = 0.03 - min(tip.z, wrist.z - 0.05)
    if under <= 0:
        return
    goal = wrist + V((0, 0, under))
    line = goal - shoulder
    bend = elbow - shoulder
    a, b = (heads[fore] - heads[arm]).length, (heads[hand] - heads[fore]).length
    bend = bend - line * bend.dot(line) / line.length_squared + V((0.02 if s == "r" else -0.02, 0, 0.01))
    new_elbow, new_wrist = solve(shoulder, goal, bend, a, b)
    spun[arm] = (elbow - shoulder).rotation_difference(new_elbow - shoulder) @ spun[arm]
    spun[fore] = (wrist - elbow).rotation_difference(new_wrist - new_elbow) @ spun[fore]


def study(clip):
    """What the Lutador does, in the body of the Riok: for each tick, the turn of each bone and the place of the hips."""
    wear(teacher, lent[clip])
    seen = []
    for i in range(int(round(lent[clip].frame_range[1])) + 1):
        scene.frame_set(i)
        spun = {n: teacher.pose.bones[n].matrix.to_quaternion() for n in BODY}
        his = {n: teacher.pose.bones[n].matrix.translation.copy() for n in ("hips", "foot_l", "foot_r", "hand_l", "hand_r", "spine")}
        went = {n: spun[n] @ UPRIGHT.inverted() for n in BODY}
        hips = his["hips"] * size
        # The legs are not as long as his in the same measure: the lowest foot comes back to its floor.
        low = []
        for s in "lr":
            at = hips.copy()
            chain = ["hips", "leg_" + s, "shin_" + s, "foot_" + s]
            for up, bone in zip(chain, chain[1:]):
                at = at + (went[up] @ turns[up].inverted()) @ (heads[bone] - heads[up])
            low.append((at.z - heads["foot_" + s].z) - (his["foot_" + s].z - old["foot_" + s].z) * size)
        hips.z -= min(low) if min(low) < 0 else min(low)
        seen.append((spun, hips, his))
    return seen


def turned(degrees):
    """Forwards, to his left, to his right side."""
    ahead, left, aside = (math.radians(a) for a in degrees)
    return Quaternion((0, 0, 1), left) @ Quaternion((1, 0, 0), -ahead) @ Quaternion((0, 1, 0), aside)


def author(clip):
    """A move of his own, in the same form as study(): it leaves from how he stands and goes back to it, with the feet on their place."""
    global stance
    if stance is None:
        stance = study("idle")[0]
    first, home, _ = stance
    way = {b: first[b] @ own[b].inverted() for b in BODY}
    ankles = {}
    for s in "lr":
        at = home + way["hips"] @ (heads["leg_" + s] - heads["hips"])
        at = at + way["leg_" + s] @ (heads["shin_" + s] - heads["leg_" + s])
        ankles[s] = at + way["shin_" + s] @ (heads["foot_" + s] - heads["shin_" + s])
    table = OWN[clip]
    ask = lambda word, i: key_at(table[word], i) if word in table else (0, 0, 0)
    seen = []
    for i in range(table["count"] + 1):
        pelvis = turned(ask("lean", i))
        chest = pelvis @ turned(ask("chest", i))
        spun = dict(first)
        spun["hips"] = pelvis @ first["hips"]
        spun["spine"] = chest @ first["spine"]
        # The eyes stay on the fight.
        spun["head"] = Quaternion().slerp(chest, 0.4) @ turned(ask("head", i)) @ first["head"]
        hips = home + V(ask("hips", i))
        for s in "lr":
            wide = 1 if s == "r" else -1
            out, ahead, up = ask("foot_" + s, i)
            top = hips + pelvis @ way["hips"] @ (heads["leg_" + s] - heads["hips"])
            goal = ankles[s] + V((out * wide, ahead, up))
            thigh, calf = heads["shin_" + s] - heads["leg_" + s], heads["foot_" + s] - heads["shin_" + s]
            knee, ankle = solve(top, goal, V((0.25 * wide, 1, 0)), thigh.length, calf.length)
            for bone, was, now in (("leg_", thigh, knee - top), ("shin_", calf, ankle - knee)):
                old_way = way[bone + s]
                spun[bone + s] = (old_way @ was).rotation_difference(now) @ first[bone + s]
            spun["foot_" + s] = Quaternion((1, 0, 0), -min(up, 0.4) * 1.9) @ first["foot_" + s]
        seen.append((spun, hips, None))
    return seen


stance = None
# The spring comes this many ticks after the table.
LEAD = 2
# From how a hand rests to how it lies on the ground: the fingers, which point up, go ahead, and the palm, which looks ahead, goes down.
FLAT = {name: Quaternion((1, 0, 0), math.radians(-84)) for name in EXTRA}


def build(clip):
    mine = OWN.get(clip)
    seen = author(clip) if mine else study(clip)
    count = len(seen) - 1
    loops = clip in LOOPS
    action = bpy.data.actions.new(clip)
    action.use_fake_user = True
    wear(rig, action)
    cycles = max(1, round(count / FPS / 3.6))
    wrists, robes, last, ring = {}, None, {}, None
    # A loop runs twice, so that what drags behind is already in its rhythm.
    share = dict(zip("lr", (1, 1) if mine else OPEN.get(clip, (0, 0))))
    for step in range(-(count if loops else 20), count + 1):
        i = step % count if (loops and step < 0) else max(step, 0)
        spun, hips, _ = seen[i]
        there = {"root": local["root"]}

        def put(bone, turn, at=None, where=None):
            base = there[PARENT[bone]] @ local[bone]
            there[bone] = Matrix.Translation(at if at is not None else where if where is not None else base.translation) @ turn.to_matrix().to_4x4()
            basis = base.inverted() @ there[bone]
            q = basis.to_quaternion()
            if bone in last and last[bone].dot(q) < 0:
                q.negate()
            last[bone] = q
            if step >= 0:
                P[bone].rotation_quaternion = q
                P[bone].keyframe_insert("rotation_quaternion", frame=step)
                if at is not None:
                    P[bone].location = basis.translation
                    P[bone].keyframe_insert("location", frame=step)

        chest = spun["spine"] @ UPRIGHT.inverted()
        spun = dict(spun)
        for s in "lr":
            part = share[s]
            if clip == "death":
                part = 1 - min(i / 10, 1)
            wide = -1 if s == "l" else 1
            more = key_at(mine["main_" + s], i) if mine and "main_" + s in mine else (0, 0, 0)
            for kind, ahead, outwards in (("arm_", 8, 3), ("fore_", 26, 0), ("hand_", 20, 0), ("grip_", 20, 0)):
                hangs = chest @ Quaternion((0, 1, 0), math.radians(-(outwards + (more[2] if kind == "arm_" else 0)) * wide)) @ Quaternion((1, 0, 0), math.radians(ahead + more[0] + (more[1] if kind != "arm_" else 0) + math.sin(math.tau * i / count + wide) * (1.5 if loops else 0))) @ own[kind + s]
                spun[kind + s] = spun[kind + s].slerp(hangs, part)
        for bone in BODY[1:]:
            if bone.startswith("arm_"):
                keep_off_floor(there, spun, bone[-1])
            put(bone, spun[bone], hips if bone == "hips" else None)
        root = there["spine"].translation
        spot = lambda p: root + chest @ (p - heads["spine"])
        phase = math.tau * i / count * cycles
        breath = math.sin(phase) * (0.006 if loops else 0)
        for n, (name, points) in enumerate(EXTRA.items()):
            out = 1 if name.endswith("_r") else -1
            shift, pitch = eased(keys_of(clip, name), i)
            prays = name in PRAY
            sway = 0 if prays else SWAY.get(clip, 0)
            own_phase = phase + (0, 2.1, 3.9, 5.3, 0, 0)[n]
            shift = shift + V((math.sin(own_phase) * 0.9, math.cos(own_phase) * 0.7, math.sin(own_phase + 1.1) * 0.8)) * sway
            pitch += math.sin(own_phase - 0.9) * sway * 420
            grow = 1.0
            place = points[2] + V((shift.x * out, shift.y, shift.z + (breath if prays else 0)))
            if mine and name in mine:
                right, ahead, up_to, pitch, grow = key_at(mine[name], i + min(i, LEAD))
                place = V((right * out, ahead, up_to))
            goal = spot(place)
            # A hand that grew needs more room over the ground, where it lies flat.
            floor = 0.10 * grow
            goal.z = max(goal.z, floor)
            flat = min(max((floor + 0.30 - goal.z) / 0.30, 0), 1) if mine and not prays else 0
            # The spring: heavy enough to be late, never loose. The hands in prayer hardly are, or they would come apart.
            if name not in wrists:
                wrists[name] = [goal.copy(), V()]
            at, speed = wrists[name]
            stiff, rub = (5200, 130) if prays else (3400, 92) if mine else (900, 42)
            for _ in range(2):
                speed += ((goal - at) * stiff - speed * rub) / (FPS * 2)
                at += speed / (FPS * 2)
            shoulder = spot(points[0])
            line = points[2] - points[0]
            bend = points[1] - points[0]
            bend = chest @ (bend - line * bend.dot(line) / line.length_squared)
            elbow, wrist = solve(shoulder, at.copy(), bend, *(long * grow for long in LEN[name]))
            up = (chest @ (points[1] - points[0])).rotation_difference(elbow - shoulder) @ chest
            fore = (up @ (points[2] - points[1])).rotation_difference(wrist - elbow) @ up
            # In his own moves the hand goes with the forearm, unless it is in prayer.
            loose = min(max((abs(place.x) - 0.06) / 0.2, 0), 1) if prays and mine else 0
            tip = chest.slerp(fore, loose) if prays else fore if mine else fore.slerp(chest, 0.35)
            tip = tip @ Quaternion((1, 0, 0), math.radians(pitch)) @ Quaternion((0, 1, 0), math.radians(math.sin(own_phase + 0.6) * sway * 260))
            if flat > 0:
                # Fingers ahead, palm on the ground.
                tip = tip.slerp(FLAT[name], flat)
            for piece, turn, joint in (("upper", up, shoulder), ("fore", fore, elbow), ("hand", tip, wrist)):
                put(f"{name}_{piece}", turn @ UPRIGHT, where=joint)
            if step >= 0:
                P[name + "_upper"].scale = (grow, grow, grow)
                P[name + "_upper"].keyframe_insert("scale", frame=step)
        # The ring floats behind the head and comes a little after it.
        face = spun["head"] @ UPRIGHT.inverted()
        goal = there["head"].translation + face.slerp(chest, 0.5) @ (heads["halo"] - heads["head"]) + V((0, 0, math.sin(phase + 0.8) * 0.008))
        ring = goal.copy() if ring is None else ring.lerp(goal, 0.75 if mine else 0.42)
        put("halo", chest.slerp(face, 0.5) @ UPRIGHT, ring.copy())
        robes = hang(there, spun, robes, WIND.get(clip, 0), put)
    return action


def hang(there, spun, robes, wind, put):
    """One tick of the skirt: each strip has three points that fall, keep their length, want their shape back and stay out of the legs."""
    pelvis = spun["hips"] @ UPRIGHT.inverted()
    base = there["hips"].translation
    # The cloth hangs from the hips, but a hip that leans does not lift it whole.
    lean = Quaternion().slerp(pelvis, 0.55)
    joints = {s: [there[b + s].translation for b in ("leg_", "shin_", "foot_")] for s in "lr"}
    first = robes is None
    robes = robes or [[None] * 3 for _ in STRIPS]
    dt = 1 / FPS
    for i, points in enumerate(strip_points):
        top = base + pelvis @ (points[0] - heads["hips"])
        dirs = []
        above = top
        outward = lean @ V((points[2].x, points[2].y + 0.01, 0)).normalized()
        for k in range(3):
            long = (points[k + 1] - points[k]).length
            shape = above + lean @ (points[k + 1] - points[k])
            if first:
                robes[i][k] = [shape.copy(), V()]
            at, speed = robes[i][k]
            speed += ((shape - at) * (260, 170, 120)[k] + V((0, -wind * (0.5 + 0.5 * k), 0)) - speed * 13) * dt
            now = at + speed * dt
            free = now.copy()
            for legs in joints.values():
                for a, b, thick in ((legs[0], legs[1], 0.115), (legs[1], legs[2] + V((0, 0.02, -0.04)), 0.09)):
                    ab = b - a
                    f = min(max((now - a).dot(ab) / ab.length_squared, 0), 1)
                    near = a + ab * f
                    # Only what the leg pushes from inside: how far the strip stands from the limb, to its own outside.
                    side = now - near
                    side.z = 0
                    apart = side.dot(outward)
                    across = (side - outward * apart).length
                    if across < thick * 1.5 and apart < thick:
                        now += outward * min((thick - apart) * (1 - (across / (thick * 1.5)) ** 2), 0.5)
            now = above + (now - above).normalized() * long
            now.z = max(now.z, 0.025)
            # What the leg pushed goes on with little of that push: the cloth falls back on the leg.
            robes[i][k] = [now, (free - at) / dt * 0.75 + (now - at) / dt * 0.25]
            if robes[i][k][1].length > 4:
                robes[i][k][1] *= 4 / robes[i][k][1].length
            dirs.append((points[k + 1] - points[k], now - above))
            above = now
        turn = pelvis
        for k, (was, line) in enumerate(dirs):
            turn = (turn @ was).rotation_difference(line) @ turn
            put(f"robe{i}_{k}", turn @ UPRIGHT)
    return robes


CLIPS = [c for c in lent if c in ONLY] if ONLY else list(lent)
made = {clip: build(clip) for clip in sorted(CLIPS)}
for bone in P:
    bone.matrix_basis = Matrix()
for ob in meshes.values():
    ob.hide_viewport = False
rig.animation_data.action = None
for name, action in made.items():
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 0, action)
    if action.slots:
        strip.action_slot = action.slots[0]
    track.mute = True

if not ONLY:
    bpy.data.objects.remove(teacher, do_unlink=True)
    for ob in bpy.data.objects:
        ob.select_set(ob is rig or ob in meshes.values())
    out = os.path.join(ROOT, "assets", "models", "riok.glb")
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_optimize_animation_size=False)
    print("SAVED", round(os.path.getsize(out) / 1e6, 1), "MB", {n: int(a.frame_range[1]) for n, a in made.items()})

if SHOTS:
    # One picture for each clip: six moments, from the front and from behind.
    os.makedirs(SHOTS, exist_ok=True)
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light, scene.display.shading.color_type = "STUDIO", "TEXTURE"
    scene.display.shading.show_cavity = True
    scene.render.film_transparent = False
    scene.world = scene.world or bpy.data.worlds.new("w")
    scene.world.color = (0.35, 0.36, 0.38)
    scene.view_settings.view_transform, scene.view_settings.exposure = "Standard", 1.1
    camera = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    camera.data.type, camera.data.ortho_scale = "ORTHO", 12.2
    camera.location, camera.rotation_euler = (4.9, -40, -0.25), (math.pi / 2, 0, 0)
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.render.resolution_x, scene.render.resolution_y = 2000, 860
    for name, action in made.items():
        wear(rig, action)
        copies = []
        for column in range(6):
            long, hit = action.frame_range[1], OWN[name]["hit"] if name in OWN else 0
            scene.frame_set(int(round((0, hit * 0.55, hit, hit + (long - hit) * 0.2, hit + (long - hit) * 0.5, hit + (long - hit) * 0.8)[column] if hit else long * column / (6 if name in LOOPS else 5))))
            graph = bpy.context.evaluated_depsgraph_get()
            for row, spin in enumerate((math.pi - 0.55, 0.35)):
                for ob in meshes.values():
                    shot = bpy.data.objects.new("shot", bpy.data.meshes.new_from_object(ob.evaluated_get(graph), depsgraph=graph))
                    shot.matrix_world = Matrix.Translation((column * 1.95, 0, -row * 2.6)) @ Matrix.Rotation(spin, 4, "Z")
                    scene.collection.objects.link(shot)
                    copies.append(shot)
        for ob in meshes.values():
            ob.hide_render = True
        scene.render.filepath = os.path.join(os.path.abspath(SHOTS), name + ".png")
        bpy.ops.render.render(write_still=True)
        for shot in copies:
            mesh = shot.data
            bpy.data.objects.remove(shot)
            bpy.data.meshes.remove(mesh)
