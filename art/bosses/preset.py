"""Reads a preset of the Tripo library (tripo_retarget_model): a skeleton whose rest is not a T pose, so the turns count from the bind pose.
Gives the same thing as take.Take: Z up, looking at -Y, 60 frames in a second, the same names of joints."""
import json
import struct
import numpy as np
from take import TURN, matrix

NAMES = {"Hips": "Pelvis", "Spine1": "Waist", "Spine2": "Spine01", "Chest": "Spine02", "Neck1": "NeckTwist01", "Neck2": "NeckTwist02", "Head": "Head"}
for a, b in (("Left", "L_"), ("Right", "R_")):
    NAMES.update({a + "Shoulder": b + "Clavicle", a + "Arm": b + "Upperarm", a + "ForeArm": b + "Forearm", a + "Hand": b + "Hand", a + "HandMiddleEnd": b + "Mid1",
                  a + "Leg": b + "Thigh", a + "Shin": b + "Calf", a + "Foot": b + "Foot", a + "ToeBase": b + "ToeBase"})


class Preset:
    def __init__(self, path, fps=60):
        b = open(path, "rb").read()
        n = struct.unpack_from("<I", b, 12)[0]
        g = json.loads(b[20:20 + n]); data = b[28 + n:]

        def read(i):
            a = g["accessors"][i]; v = g["bufferViews"][a["bufferView"]]
            k = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
            assert a["componentType"] == 5126 and "byteStride" not in v
            return np.frombuffer(data, "<f4", a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k).astype(float)
        nodes = g["nodes"]; parent = [-1] * len(nodes)
        for i, x in enumerate(nodes):
            for c in x.get("children", []):
                parent[c] = i
        anim = g["animations"][0]
        times = max((read(s["input"])[:, 0] for s in anim["samplers"]), key=len)
        self.frames = int(round(times[-1] * fps)); at = np.arange(self.frames + 1) / fps
        move = {i: np.tile(x.get("translation", [0, 0, 0]), (len(at), 1)).astype(float) for i, x in enumerate(nodes)}
        spin = {i: np.tile(x.get("rotation", [0, 0, 0, 1]), (len(at), 1)).astype(float) for i, x in enumerate(nodes)}
        for c in anim["channels"]:
            s = anim["samplers"][c["sampler"]]; t = read(s["input"])[:, 0]; v = read(s["output"]).copy(); i = c["target"]["node"]
            if c["target"]["path"] == "rotation":
                for k in range(1, len(v)):
                    if v[k] @ v[k - 1] < 0:
                        v[k] = -v[k]
                spin[i] = np.stack([np.interp(at, t, v[:, k]) for k in range(4)], 1)
            elif c["target"]["path"] == "translation":
                move[i] = np.stack([np.interp(at, t, v[:, k]) for k in range(3)], 1)
        R, P = {}, {}

        def walk(i):
            m = matrix(spin[i]); p = parent[i]
            R[i], P[i] = (m, move[i]) if p < 0 else (R[p] @ m, P[p] + np.einsum("nij,nj->ni", R[p], move[i]))
            for c in nodes[i].get("children", []):
                walk(c)
        for i in range(len(nodes)):
            if parent[i] < 0:
                walk(i)
        skin = g["skins"][0]
        bind = {j: np.linalg.inv(m.reshape(4, 4).T) for j, m in zip(skin["joints"], read(skin["inverseBindMatrices"]))}
        index = {x.get("name"): i for i, x in enumerate(nodes)}
        self.turns, self.places, self.rest = {}, {}, {}
        for ours, theirs in NAMES.items():
            i = index[theirs]; m = bind[i][:3, :3] / np.linalg.norm(bind[i][:3, :3], axis=0)
            self.turns[ours] = TURN @ (R[i] @ m.T) @ TURN.T
            self.places[ours] = P[i] @ TURN.T
            self.rest[ours] = TURN @ bind[i][:3, 3]
        low = min(self.rest[a][2] for a in ("LeftToeBase", "RightToeBase"))
        for d in (self.places, self.rest):
            for k in d:
                d[k] = d[k] - [0, 0, low]
        self.leg = np.linalg.norm(self.rest["LeftShin"] - self.rest["LeftLeg"]) + np.linalg.norm(self.rest["LeftFoot"] - self.rest["LeftShin"])
