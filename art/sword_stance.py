"""Puts the standing pose with the sword up inside the clips of a ready hero.glb: the left hand near the guard of the sword, the right one below it.
The pose comes from tools/sword_pose.gd (art/sword_stance.json: the move of each bone from its rest). It is the whole idle, with a slow breath,
and the beginning and the end of the clips that leave it and come back to it. On the way the left hand slides down the handle, to
where the blows have it. Between the two ends of SHARES the clips are not touched, so times, reach and impacts stay as they were.
The model before this step: git show guarda-a-frente:assets/models/hero.glb (git lfs smudge).
Usage: blender -b --factory-startup --python art/sword_stance.py -- before.glb after.glb"""
import json
import math
import os
import sys

import numpy as np
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from guard_ahead import Clip, Model, share_at

# Clip: (tick, share of the pose). Between two of them the way is smooth.
SHARES = {
    "idle": [(0, 1)],
    "stop": [(5, 0), (16, 1)],
    "spin": [(0, 1), (6, 0), (15, 0), (30, 1)],
    "attack_1": [(0, 1), (6, 0)],
    "attack_2": [(25, 0), (37, 1)],
    "attack_3": [(33, 0), (49, 1)],
    "skill_2": [(0, 1), (8, 0), (41, 0), (57, 1)],
    "skill_3": [(0, 1), (9, 0), (72, 0), (89, 1)],
    "skill_3_heavy": [(0, 1), (9, 0), (36, 0), (54, 1)],
    "skill_4": [(0, 1), (14, 0), (90, 0), (110, 1)],
    "hurt": [(0, 1), (9, 0), (23, 0), (36, 1)],
    "death": [(0, 1), (9, 0)],
    "hoist": [(0, 1), (9, 0)],
    "dodge": [(0, 1), (9, 0), (17, 0), (28, 1)],
    "draw": [(12, 0), (22, 1)],
    "sheathe": [(0, 1), (7, 0)],
}
# The left hand lets go of the handle while it slides.
OPEN = 0.05
# A breath in the time of the idle: metres of the fists, degrees of the trunk and of the blade.
BREATH = (0.012, 0.9, 1.3)
LIMBS = [("arm_", "fore_", "hand_"), ("leg_", "shin_", "foot_")]


def matrix(turn, way):
    return Matrix.Translation(way) @ turn.to_matrix().to_4x4()


def mix(a, b, share):
    return matrix(a.to_quaternion().slerp(b.to_quaternion(), share), a.translation.lerp(b.translation, share))


class Body:
    def __init__(self, model):
        self.model = model
        self.order = []
        todo = [model.name["root"]]
        while todo:
            node = todo.pop(0)
            self.order.append(node)
            todo += model.nodes[node].get("children", [])
        self.names = [model.nodes[n]["name"] for n in self.order]
        self.up = {model.nodes[n]["name"]: model.nodes[model.up[n]]["name"] for n in self.order[1:]}

    def globals_of(self, local):
        out = {}
        for name in self.names:
            out[name] = out[self.up[name]] @ local[name] if name in self.up else local[name].copy()
        return out

    def rest(self):
        return {n: matrix(Quaternion((r[3], *r[:3])), Vector(t)) for n, t, r in ((n, self.model.nodes[i].get("translation", [0, 0, 0]), self.model.nodes[i].get("rotation", [0, 0, 0, 1])) for n, i in zip(self.names, self.order))}

    def at(self, clip, time):
        return {n: matrix(clip.value(i, "rotation", time), clip.value(i, "translation", time)) for n, i in zip(self.names, self.order)}


def locals_of(body, places):
    return {n: places[body.up[n]].inverted() @ places[n] if n in body.up else places[n].copy() for n in body.names}


def point(places, chain, goal, pole, turns):
    """Two bones to a place with the joint on the side of the pole. turns: the wanted turns of the two, that only swing to the new ways."""
    a, b, c = (places[n].translation.copy() for n in chain)
    first, second = (b - a).length, (c - b).length
    far = min((goal - a).length, (first + second) * 0.999)
    axis = (goal - a).normalized()
    side = pole - axis * pole.dot(axis)
    side.normalize()
    along = (first ** 2 - second ** 2 + far ** 2) / (2 * far)
    joint = a + axis * along + side * max(first ** 2 - along ** 2, 0) ** 0.5
    end = a + axis * far
    for name, start, stop, child in ((chain[0], a, joint, chain[1]), (chain[1], joint, end, chain[2])):
        bone = turns["rest"][child]  # the way of the bone in its own space
        now = turns[name] @ bone
        places[name] = matrix(now.rotation_difference(stop - start) @ turns[name], start)
    places[chain[2]] = matrix(places[chain[2]].to_quaternion(), end)
    return (goal - end).length


def breathe(places, phase):
    lift, trunk, blade = BREATH
    out = {n: m.copy() for n, m in places.items()}
    wave = math.sin(phase)
    late = math.sin(phase - 0.5) + math.sin(0.5)
    chest = out["spine"].translation.copy()
    spin = Matrix.Translation(chest) @ Matrix.Rotation(math.radians(-trunk * wave * 0.5), 4, "X") @ Matrix.Translation(-chest)
    for name in out:
        if name in ("spine", "head", "arm_l", "arm_r", "fore_l", "fore_r"):
            out[name] = spin @ out[name]
    fist = out["grip_r"].translation.copy()
    sway = Matrix.Translation(Vector((0, -lift * late, 0))) @ Matrix.Translation(fist) @ Matrix.Rotation(math.radians(-blade * late), 4, "X") @ Matrix.Translation(-fist)
    for name in ("grip_r", "hand_l", "hand_r"):
        out[name] = sway @ out[name]
    return out


def blended(body, before, pose, share, rest):
    """before and pose: places of every bone. Everything of the arms is taken from the trunk, so that they follow it in a roll."""
    a, b = locals_of(body, before), locals_of(body, pose)
    out = body.globals_of({n: mix(a[n], b[n], share) for n in body.names})
    ways = {n: rest[n].translation for n in body.names}
    miss = 0
    for side in "lr":
        chain = [n + side for n in LIMBS[1]]
        goal = mix(before[chain[2]], pose[chain[2]], share)
        knee = out[chain[1]].translation - (out[chain[0]].translation + goal.translation) / 2
        turns = {n: out[n].to_quaternion() for n in chain}
        point(out, chain, goal.translation, knee, {"rest": ways, **turns})
        out[chain[2]] = matrix(goal.to_quaternion(), out[chain[2]].translation)
    old, new, chest = before["spine"].inverted(), pose["spine"].inverted(), out["spine"]
    sword = chest @ mix(old @ before["grip_r"], new @ pose["grip_r"], share)
    for side in "lr":
        chain = [n + side for n in LIMBS[0]]
        held = mix(before["grip_r"].inverted() @ before[chain[2]], pose["grip_r"].inverted() @ pose[chain[2]], share)
        if side == "l":
            # Away from the handle, that goes along Z.
            off = Vector((held.translation.x, held.translation.y, 0))
            held.translation += off.normalized() * OPEN * math.sin(math.pi * share) ** 2
        hand = sword @ held
        poles = []
        for places, home in ((before, old), (pose, new)):
            p = [home @ places[n].translation for n in chain]
            line = (p[2] - p[0]).normalized()
            poles.append(((p[1] - p[0]) - line * (p[1] - p[0]).dot(line)).normalized())
        pole = chest.to_quaternion() @ poles[0].slerp(poles[1], share, poles[0])
        turns = {n: (chest @ mix(old @ before[n], new @ pose[n], share)).to_quaternion() for n in chain[:2]}
        miss = max(miss, point(out, chain, hand.translation, pole, {"rest": ways, **turns}))
        out[chain[2]] = matrix(hand.to_quaternion(), out[chain[2]].translation)
    out["grip_r"] = sword
    return out, miss


def main():
    source, target = sys.argv[sys.argv.index("--") + 1:][:2]
    model = Model(source)
    extras = model.json["asset"].setdefault("extras", {})
    assert not extras.get("sword_stance"), "this model already has the pose"
    body = Body(model)
    rest = body.rest()
    places = body.globals_of(rest)
    with open(os.path.join(HERE, "sword_stance.json"), encoding="utf8") as file:
        data = json.load(file)
    pose = {}
    for i, name in enumerate(data["bones"]):
        r = data["pose"][i * 12:i * 12 + 12]
        pose[name] = Matrix(((r[0], r[3], r[6], r[9]), (r[1], r[4], r[7], r[10]), (r[2], r[5], r[8], r[11]), (0, 0, 0, 1))) @ places[name]
    print("STANCE fists %s sword %s" % ([tuple(round(v, 3) for v in pose[n].translation) for n in ("hand_l", "hand_r")], tuple(round(v, 3) for v in pose["grip_r"].translation)))
    ready = []
    for data in model.json["animations"]:
        keys = SHARES.get(data["name"])
        if keys is None:
            continue
        clip = Clip(model, data)
        times = clip.tracks[model.name["arm_r"], "rotation"][0]
        rows, worst = [], (0, 0)
        for i, time in enumerate(times.tolist()):
            share = share_at(keys, (time - times[0]) * 60)
            local = body.at(clip, time)
            if share > 0:
                goal = breathe(pose, math.tau * i / (len(times) - 1)) if data["name"] == "idle" else pose
                new, miss = blended(body, body.globals_of(local), goal, share, rest)
                worst = max(worst, (miss, i))
                local = locals_of(body, new)
            rows.append(local)
        for name, node in zip(body.names, body.order):
            turns = np.array([(lambda q: (q.x, q.y, q.z, q.w))(row[name].to_quaternion()) for row in rows])
            for i in range(1, len(turns)):
                if turns[i] @ turns[i - 1] < 0:
                    turns[i] *= -1
            ready.append((data, node, "rotation", turns))
            if name in ("root", "hips", "grip_r"):
                ready.append((data, node, "translation", np.array([tuple(row[name].translation) for row in rows])))
        print("STANCE %-14s out of reach %.3f tick %d" % (data["name"], *worst))
    # Always in new blocks: clips may read the same block.
    arm = model.name["arm_r"]
    inputs = {id(d): d["samplers"][next(c["sampler"] for c in d["channels"] if c["target"] == {"node": arm, "path": "rotation"})]["input"] for d in model.json["animations"]}
    for data, node, path, values in ready:
        channel = next(c for c in data["channels"] if c["target"] == {"node": node, "path": path})
        index = model.add(values)
        if path == "translation":
            model.json["accessors"][index]["type"] = "VEC3"
        data["samplers"].append({"input": inputs[id(data)], "interpolation": "LINEAR", "output": index})
        channel["sampler"] = len(data["samplers"]) - 1
    extras["sword_stance"] = True
    model.save(target)


if __name__ == "__main__":
    main()
