"""Finds how far the arms may come down at rest, for each body and set, before the plates or the sword on the back stop them.
The numbers go to scenes/components/resting_arms.gd, which does the same turns in the game; this file never writes a model.
Usage: blender -b --factory-startup --python art/resting_arms.py -- poses.json swords.json set clip,clip adduct,back,fore_in,flex,twist [...]"""
import json
import math
import os
import sys

import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_fit as fit

with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "hero_bones.json"), encoding="utf8") as file:
    JOINTS = {k: np.array([v[0], v[2], -v[1]]) for k, v in json.load(file).items()}


def turn(axis, degrees):
    return np.array(Matrix.Rotation(math.radians(degrees), 3, Vector(axis)))


def rested(row, bones, values):
    """row: 4x3 per bone (x, y, z of the turn, then the way), all from the rest. Everything is in the space of the game."""
    adduct, back, fore_in, flex, twist = values
    m = row.reshape(-1, 4, 3).copy()
    chest = m[bones.index("spine"), :3].T
    for side, s in (("r", 1.0), ("l", -1.0)):
        def apply(joint, names, spin):
            for name in names:
                b = bones.index(name)
                m[b, :3] = (spin @ m[b, :3].T).T
                m[b, 3] = joint + spin @ (m[b, 3] - joint)
        parts = ["arm_" + side, "fore_" + side, "hand_" + side] + (["grip_r"] if side == "r" else [])

        def where(name, joint):
            b = bones.index(name)
            return m[b, :3].T @ JOINTS[joint] + m[b, 3]
        local = turn((0, 0, 1), -s * adduct) @ turn((1, 0, 0), -back)
        apply(where("arm_" + side, "arm_" + side), parts, chest @ local @ chest.T)
        local = turn((0, 0, 1), -s * fore_in) @ turn((1, 0, 0), flex)
        apply(where("fore_" + side, "fore_" + side), parts[1:], chest @ local @ chest.T)
        elbow, wrist = where("fore_" + side, "fore_" + side), where("hand_" + side, "wrist_" + side)
        way = (wrist - elbow) / np.linalg.norm(wrist - elbow)
        apply(elbow, parts[1:], turn(way, s * twist))
    return m


def main():
    words = sys.argv[sys.argv.index("--") + 1:]
    with open(words[0], encoding="utf8") as file:
        data = json.load(file)
    with open(words[1], encoding="utf8") as file:
        swords = {k: np.array(v) for k, v in json.load(file).items()}
    bones = data["bones"]
    fit.bpy.ops.wm.read_factory_settings(use_empty=True)
    cloth = fit.joined(fit.pieces(words[2], fit.PIECES, bones))
    limb = cloth.w[:, [bones.index(b) for b in fit.ARMS]].sum(1)
    upper = cloth.w[:, [bones.index("arm_r"), bones.index("arm_l")]].sum(1)
    trunk = cloth.tris[(limb + upper < 0.05)[cloth.tris].all(1)].tolist()
    points = np.nonzero(limb > 0.9)[0]
    points = points[::max(1, len(points) // 700)]
    left = cloth.rest[points, 0] < 0
    spine = bones.index("spine")
    for values in [tuple(float(v) for v in w.split(",")) for w in words[4:]]:
        for clip in words[3].split(","):
            frames = data["clips"][clip]
            deep, near, blade, gap, bend = [0, 0], [9, 9], 9, [0, 0], [180, 0]
            for tick in range(0, len(frames), max(1, len(frames) // 12)):
                m = rested(np.array(frames[tick]), bones, values)
                at = cloth.at((np.einsum("ij,bkj,lk->bil", fit.TURN, m[:, :3], fit.TURN), m[:, 3] @ fit.TURN.T))
                tree = BVHTree.FromPolygons(at.tolist(), trunk)
                far = fit.signed(tree, at[points], 0.3)
                for i in np.nonzero(np.nan_to_num(far) < -0.003)[0]:
                    if not fit.inside(tree, at[points[i]]):
                        far[i] = abs(far[i])
                for k, side in enumerate((left, ~left)):
                    low = np.nanmin(np.append(far[side], 0.3))
                    deep[k], near[k] = max(deep[k], -low), min(near[k], low)
                for sword in swords.values():
                    moved = (sword @ m[spine, :3] + m[spine, 3]) @ fit.TURN.T
                    edge = BVHTree.FromPolygons(moved.tolist(), np.arange(len(moved)).reshape(-1, 3).tolist())
                    blade = min([blade] + [edge.find_nearest(p, 0.3)[3] or 9 for p in at[points[::3]]])
                for side in "lr":
                    p = [m[bones.index(b), :3].T @ JOINTS[j] + m[bones.index(b), 3] for b, j in (("arm_" + side, "arm_" + side), ("fore_" + side, "fore_" + side), ("hand_" + side, "wrist_" + side))]
                    a, b = p[1] - p[0], p[2] - p[1]
                    angle = math.degrees(math.acos(a @ b / np.linalg.norm(a) / np.linalg.norm(b)))
                    bend = [min(bend[0], angle), max(bend[1], angle)]
                    gap["lr".index(side)] = max(gap["lr".index(side)], abs(p[2][0] - p[0][0]))
            print("REST %s %s %s left %.3f right %.3f (below zero is inside) sword %.3f hand out %.2f %.2f elbow %d to %d" % (words[2], clip, values, *near, blade, *gap, *bend), flush=True)


if __name__ == "__main__":
    main()
