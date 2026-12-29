"""Moves the guard of the great sword ahead of the belly: both hands and the sword go ahead and up, the left elbow opens.
Changes only the turns of the arms inside the clips of a ready hero.glb; meshes, times and every other bone stay as they are.
Each clip leaves the new guard before its blow and comes back after it, so the frames of the impact do not change.
The model before this step: git show guarda-original:assets/models/hero.glb (git lfs smudge).
Usage: blender -b --factory-startup --python art/guard_ahead.py -- before.glb after.glb"""
import json
import struct
import sys

import numpy as np
from mathutils import Matrix, Quaternion, Vector

# In the space of the game: the hero faces -Z.
SHIFT = Vector((0.0, 0.08, -0.08))
LEFT_ELBOW = 60.0
# Clip: (tick, share of the new guard). Between two of them the way is smooth.
SHARES = {
    "idle": [(0, 1)],
    "stop": [(7, 0), (14, 1)],
    "spin": [(0, 1), (5, 0), (16, 0), (26, 1)],
    "attack_1": [(0, 1), (6, 0)],
    "attack_2": [(28, 0), (36, 1)],
    "attack_3": [(36, 0), (47, 1)],
    "skill_2": [(0, 1), (7, 0), (44, 0), (56, 1)],
    "skill_3": [(0, 1), (8, 0), (74, 0), (87, 1)],
    "skill_3_heavy": [(0, 1), (8, 0), (36, 0), (48, 1)],
    "skill_4": [(0, 1), (14, 0), (92, 0), (108, 1)],
    "hurt": [(0, 1), (5, 0), (27, 0), (35, 1)],
    "death": [(0, 1), (6, 0)],
    "hoist": [(0, 1), (7, 0)],
    "dodge": [(0, 1), (4, 0), (22, 0), (28, 1)],
    "draw": [(13, 0), (21, 1)],
    "sheathe": [(0, 1), (6, 0)],
}


def share_at(keys, tick):
    if tick <= keys[0][0]:
        return keys[0][1]
    for (a, x), (b, y) in zip(keys, keys[1:]):
        if tick <= b:
            t = (tick - a) / (b - a)
            return x + (y - x) * t * t * (3 - 2 * t)
    return keys[-1][1]


class Model:
    def __init__(self, path):
        with open(path, "rb") as file:
            data = file.read()
        size = struct.unpack("<I", data[12:16])[0]
        self.json = json.loads(data[20:20 + size])
        self.body = bytearray(data[28 + size:])
        self.nodes = self.json["nodes"]
        self.name = {n["name"]: i for i, n in enumerate(self.nodes)}
        self.up = {c: i for i, n in enumerate(self.nodes) for c in n.get("children", [])}

    def view(self, index):
        a = self.json["accessors"][index]
        assert a["componentType"] == 5126 and "sparse" not in a
        v = self.json["bufferViews"][a["bufferView"]]
        assert "byteStride" not in v
        wide = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(self.body, np.float32, a["count"] * wide, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, wide)

    def add(self, values):
        """Another block of turns at the end of the file."""
        blob = values.astype(np.float32).tobytes()
        self.json["bufferViews"].append({"buffer": 0, "byteOffset": len(self.body), "byteLength": len(blob)})
        self.json["accessors"].append({"bufferView": len(self.json["bufferViews"]) - 1, "componentType": 5126, "count": len(values), "type": "VEC4"})
        self.body = self.body + blob
        self.json["buffers"][0]["byteLength"] = len(self.body)
        return len(self.json["accessors"]) - 1

    def save(self, path):
        text = json.dumps(self.json, separators=(",", ":"), ensure_ascii=False).encode()
        text += b" " * (-len(text) % 4)
        with open(path, "wb") as file:
            file.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(self.body)))
            file.write(struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(self.body), b"BIN\0") + self.body)


def quat(q):
    return Quaternion((q[3], q[0], q[1], q[2]))


class Clip:
    def __init__(self, model, clip):
        self.model, self.tracks = model, {}
        for channel in clip["channels"]:
            sampler = clip["samplers"][channel["sampler"]]
            key = (channel["target"]["node"], channel["target"]["path"])
            self.tracks[key] = (model.view(sampler["input"])[:, 0], model.view(sampler["output"]), sampler["output"])

    def value(self, node, path, time):
        if (node, path) not in self.tracks:
            rest = self.model.nodes[node].get(path, [0, 0, 0, 1] if path == "rotation" else [0, 0, 0])
            return quat(rest) if path == "rotation" else Vector(rest)
        times, values, _ = self.tracks[node, path]
        at = min(max(int(np.searchsorted(times, time + 1e-5)) - 1, 0), len(times) - 1)
        after = min(at + 1, len(times) - 1)
        part = 0.0 if after == at else min(max((time - times[at]) / (times[after] - times[at]), 0.0), 1.0)
        if path == "rotation":
            return quat(values[at].tolist()).slerp(quat(values[after].tolist()), part)
        return Vector(values[at].tolist()).lerp(Vector(values[after].tolist()), part)

    def place(self, name, time):
        """Turn and origin of a bone in the space of the model."""
        node, turn, way = self.model.name[name], Quaternion(), Vector()
        while node is not None:
            q, v = self.value(node, "rotation", time), self.value(node, "translation", time)
            turn, way = q @ turn, v + q @ way
            node = self.model.up.get(node)
        return turn, way


def reach(clip, side, time, share):
    """New turns of the arm, the forearm and the hand, each from its own parent. The hand keeps its turn in the space of the model."""
    (qa, a), (qf, f), (qh, h) = (clip.place(b + side, time) for b in ("arm_", "fore_", "hand_"))
    upper, fore, goal = (f - a).length, (h - f).length, h + SHIFT * share
    far = (goal - a).length
    stretch = far / (upper + fore)
    if stretch > 0.998:
        far = (upper + fore) * 0.998
        goal = a + (goal - a).normalized() * far
    axis = (goal - a) / far
    pole = (f - a) - axis * (f - a).dot(axis)
    pole.normalize()
    if side == "l":
        pole = Matrix.Rotation(np.radians(LEFT_ELBOW * share), 3, axis) @ pole
    along = (upper ** 2 - fore ** 2 + far ** 2) / (2 * far)
    elbow = a + axis * along + pole * max(upper ** 2 - along ** 2, 0) ** 0.5
    arm = (f - a).rotation_difference(elbow - a) @ qa
    forearm = (h - f).rotation_difference(goal - elbow) @ qf
    chest = clip.place("spine", time)[0]
    return {"arm_": chest.inverted() @ arm, "fore_": arm.inverted() @ forearm, "hand_": forearm.inverted() @ qh}, stretch


def main():
    before, after = sys.argv[sys.argv.index("--") + 1:]
    model = Model(before)
    asset = model.json["asset"]
    assert not asset.get("extras", {}).get("guard_ahead"), "the guard of this model is already ahead"
    ready = []
    for data in model.json["animations"]:
        keys = SHARES.get(data["name"])
        if keys is None:
            continue
        clip, new, worst = Clip(model, data), {}, [0, 0, 0]
        for side in ("r", "l"):
            times = clip.tracks[model.name["arm_" + side], "rotation"][0]
            for i, time in enumerate(times.tolist()):
                share = share_at(keys, (time - times[0]) * 60)
                if share <= 0:
                    continue
                turns, stretch = reach(clip, side, time, share)
                if stretch > worst[0]:
                    worst = [stretch, side, i]
                for bone, turn in turns.items():
                    new[bone + side, i] = turn
        for bone in sorted({b for b, _ in new}):
            node = model.name[bone]
            times = clip.tracks[model.name["arm_" + bone[-1]], "rotation"][0]
            values = np.array([(lambda q: (q.x, q.y, q.z, q.w))(new.get((bone, i)) or clip.value(node, "rotation", t)) for i, t in enumerate(times.tolist())])
            for i in range(1, len(values)):
                if values[i] @ values[i - 1] < 0:
                    values[i] *= -1
            ready.append((data, node, model.name["arm_" + bone[-1]], values))
        print("GUARD %-14s stretch %.3f %s tick %d" % (data["name"], *worst))
    # Always in new blocks: a turn that never changes has only two keys, and clips may read the same block.
    for data, node, arm, values in ready:
        inputs = {c["target"]["node"]: data["samplers"][c["sampler"]]["input"] for c in data["channels"] if c["target"]["path"] == "rotation"}
        channel = next(c for c in data["channels"] if c["target"] == {"node": node, "path": "rotation"})
        data["samplers"].append({"input": inputs[arm], "interpolation": "LINEAR", "output": model.add(values)})
        channel["sampler"] = len(data["samplers"]) - 1
    asset.setdefault("extras", {})["guard_ahead"] = True
    model.save(after)


if __name__ == "__main__":
    main()
