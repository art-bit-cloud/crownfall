"""Measures the samples of tools/sword_pose.gd: arms and fists against the trunk, the sword against the armour and the face, and how far each pose is from the blows.
Usage: blender -b --factory-startup --python art/sword_pose.py -- poses.json set sample.json"""
import json
import math
import os
import sys

import numpy as np
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_fit as fit
from resting_arms import JOINTS

# Clip: ticks that the way out of the pose may use before the blow, as in guard_ahead.py.
LEAVES = {"attack_1": 6, "spin": 5, "skill_2": 7, "skill_3": 8, "skill_4": 14, "hurt": 5, "dodge": 4, "sheathe": 6, "run": 8}
RETURNS = {"attack_1": (28, 36), "attack_2": (28, 36), "attack_3": (36, 47), "spin": (16, 26), "skill_2": (44, 56), "hurt": (27, 35), "dodge": (22, 28), "stop": (7, 14)}


def main():
    words = sys.argv[sys.argv.index("--") + 1:]
    clips = json.load(open(words[0], encoding="utf8"))
    data = json.load(open(words[2], encoding="utf8"))
    bones, names = clips["bones"], data["bones"]
    fit.bpy.ops.wm.read_factory_settings(use_empty=True)
    cloth = fit.joined(fit.pieces(words[1], fit.PIECES, bones))
    limb = cloth.w[:, [bones.index(b) for b in fit.ARMS]].sum(1)
    upper = cloth.w[:, [bones.index("arm_r"), bones.index("arm_l")]].sum(1)
    trunk = cloth.tris[(limb + upper < 0.05)[cloth.tris].all(1)].tolist()
    shoulders = cloth.tris[(limb < 0.05)[cloth.tris].all(1)].tolist()
    points = np.nonzero(limb > 0.9)[0]
    points = points[::max(1, len(points) // 1500)]
    left = cloth.rest[points, 0] < 0

    def place(m, order, bone, joint):
        b = order.index(bone)
        return m[b, :3].T @ JOINTS[joint] + m[b, 3]

    def blade(m, order):
        way = np.array([0, 0, -1]) @ m[order.index("grip_r"), :3]
        return way / np.linalg.norm(way)

    for pose, rows in data["clips"].items():
        m = np.array(rows[0]).reshape(-1, 4, 3)
        s = m[[names.index(b) for b in bones]]
        at = cloth.at((np.einsum("ij,bkj,lk->bil", fit.TURN, s[:, :3], fit.TURN), s[:, 3] @ fit.TURN.T))
        tree = BVHTree.FromPolygons(at.tolist(), trunk)
        far = fit.signed(tree, at[points], 0.3)
        for i in np.nonzero(np.nan_to_num(far) < -0.003)[0]:
            if not fit.inside(tree, at[points[i]]):
                far[i] = abs(far[i])
        near = [np.nanmin(np.append(far[k], 0.3)) for k in (left, ~left)]
        sword = np.array(data["swords"][pose])
        body = BVHTree.FromPolygons(at.tolist(), shoulders)
        gap = fit.signed(body, sword @ fit.TURN.T, 0.6)
        for i in np.nonzero(np.nan_to_num(gap) < -0.003)[0]:
            if not fit.inside(body, sword[i] @ fit.TURN.T):
                gap[i] = abs(gap[i])
        head = place(s, bones, "head", "head")
        level = sword[(sword[:, 1] > head[1] + 0.02) & (sword[:, 1] < head[1] + 0.32)]
        # The triangles of the long blade have few corners: cut each edge at the height of the face.
        t = sword.reshape(-1, 3, 3)
        cuts = []
        for a, b in ((0, 1), (1, 2), (2, 0)):
            for y in np.arange(head[1] + 0.02, head[1] + 0.3, 0.03):
                p, q = t[:, a], t[:, b]
                hit = (p[:, 1] - y) * (q[:, 1] - y) < 0
                k = ((y - p[hit, 1]) / (q[hit, 1] - p[hit, 1]))[:, None]
                cuts.append(p[hit] + (q[hit] - p[hit]) * k)
        cuts = np.concatenate(cuts + [level])
        span = "none" if not len(cuts) else "%.3f..%.3f" % (cuts[:, 0].min() - head[0], cuts[:, 0].max() - head[0])
        print("POSE %s arms left %.3f right %.3f sword to the armour %.3f, beside the face %s" % (pose, *near, np.nanmin(np.append(gap, 0.6)), span))
        here, order = blade(m, names), names
        fists = [place(s, bones, "hand_" + k, "hand_" + k) for k in "lr"]
        for word, table in (("to", LEAVES), ("from", RETURNS)):
            for clip, ticks in table.items():
                tick, count = (ticks, ticks) if word == "to" else (ticks[0], ticks[1] - ticks[0])
                o = np.array(clips["clips"][clip][min(tick, len(clips["clips"][clip]) - 1)]).reshape(-1, 4, 3)
                turn = math.degrees(math.acos(np.clip(here @ blade(o, bones), -1, 1)))
                go = [np.linalg.norm(place(o, bones, "hand_" + k, "hand_" + k) - f) for k, f in zip("lr", fists)]
                print("  %s %s in %d ticks: blade turns %d degrees (%.0f a tick), left fist %.2f m, right %.2f m" % (word, clip, count, turn, turn / count, *go))


if __name__ == "__main__":
    main()
