"""Reads a movement of tripo_text_to_motion: a bare skeleton whose rest is a T pose with no turns, Y up, looking at +Z.
Here everything comes out Z up, looking at -Y (Blender), 60 frames in a second."""
import json
import struct
import numpy as np

TURN = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)  # Y up to Z up: +Z there is -Y here


def matrix(q):
    x, y, z, w = np.moveaxis(np.asarray(q, float) / np.linalg.norm(q, axis=-1, keepdims=True), -1, 0)
    return np.stack([np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], -1),
                     np.stack([2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], -1),
                     np.stack([2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], -1)], -2)


class Take:
    def __init__(self, path, fps=60):
        b = open(path, "rb").read()
        n = struct.unpack_from("<I", b, 12)[0]
        g = json.loads(b[20:20 + n]); data = b[28 + n:]

        def read(i):
            a = g["accessors"][i]; v = g["bufferViews"][a["bufferView"]]
            k = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
            assert a["componentType"] == 5126 and "byteStride" not in v
            return np.frombuffer(data, "<f4", a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k).astype(float)
        nodes = g["nodes"]
        self.names = [x["name"] for x in nodes]
        self.parent = [-1] * len(nodes)
        for i, x in enumerate(nodes):
            for c in x.get("children", []):
                self.parent[c] = i
        anim = g["animations"][0]
        times = max((read(s["input"])[:, 0] for s in anim["samplers"]), key=len)
        self.frames = int(round(times[-1] * fps))
        at = np.arange(self.frames + 1) / fps
        move = {i: np.tile(x.get("translation", [0, 0, 0]), (len(at), 1)).astype(float) for i, x in enumerate(nodes)}
        turn = {i: np.tile(x.get("rotation", [0, 0, 0, 1]), (len(at), 1)).astype(float) for i, x in enumerate(nodes)}
        for c in anim["channels"]:
            s = anim["samplers"][c["sampler"]]; t = read(s["input"])[:, 0]; v = read(s["output"]); i = c["target"]["node"]
            if c["target"]["path"] == "rotation":
                for k in range(1, len(v)):
                    if v[k] @ v[k - 1] < 0:
                        v[k] = -v[k]
                turn[i] = np.stack([np.interp(at, t, v[:, k]) for k in range(4)], 1)
            elif c["target"]["path"] == "translation":
                move[i] = np.stack([np.interp(at, t, v[:, k]) for k in range(3)], 1)
        R, P, rest = {}, {}, {}
        for i in range(len(nodes)):  # parents come first
            m = matrix(turn[i]); p = self.parent[i]
            still = np.array(nodes[i].get("translation", [0, 0, 0]), float)
            if p < 0:
                R[i], P[i], rest[i] = m, move[i], np.zeros(3)
            else:
                R[i] = R[p] @ m; P[i] = P[p] + np.einsum("nij,nj->ni", R[p], move[i]); rest[i] = rest[p] + still
        # {bone: turn from the T pose}, {bone: place}, {bone: place in the T pose, hips at zero}
        self.turns = {self.names[i]: TURN @ R[i] @ TURN.T for i in R}
        self.places = {self.names[i]: P[i] @ TURN.T for i in P}
        self.rest = {self.names[i]: TURN @ rest[i] for i in rest}
        self.leg = np.linalg.norm(self.rest["LeftShin"] - self.rest["LeftLeg"]) + np.linalg.norm(self.rest["LeftFoot"] - self.rest["LeftShin"])
