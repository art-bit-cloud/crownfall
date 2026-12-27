"""Finds how much each elbow has to open around the line from the shoulder to the wrist, so that the arms leave the chest in the pose with the
sword up. The fists do not move. The numbers go to scenes/components/resting_arms.gd (GUARD).
Usage: blender -b --factory-startup --python art/guard_elbows.py -- set side degrees,degrees,..."""
import json
import os
import sys

import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_fit as fit
from resting_arms import JOINTS


def swivel(m, bones, side, degrees):
    """The upper arm and the forearm turn around the line between the shoulder and the wrist. Above zero the elbow goes out."""
    m = m.copy()

    def where(bone, joint):
        b = bones.index(bone)
        return m[b, :3].T @ JOINTS[joint] + m[b, 3]
    start, end = where("arm_" + side, "arm_" + side), where("hand_" + side, "wrist_" + side)
    turn = np.array(Matrix.Rotation(np.radians(degrees if side == "l" else -degrees), 3, Vector(end - start)))
    for name in ("arm_" + side, "fore_" + side):
        b = bones.index(name)
        m[b, :3] = (turn @ m[b, :3].T).T
        m[b, 3] = start + turn @ (m[b, 3] - start)
    return m


def main():
    words = sys.argv[sys.argv.index("--") + 1:]
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "sword_stance.json"), encoding="utf8") as file:
        data = json.load(file)
    bones = data["bones"]
    rest = np.array(data["pose"]).reshape(-1, 4, 3)
    fit.bpy.ops.wm.read_factory_settings(use_empty=True)
    cloth = fit.joined(fit.pieces(words[0], fit.PIECES, bones))
    side = words[1]
    limb = cloth.w[:, [bones.index("fore_" + side), bones.index("hand_" + side)]].sum(1)
    arms = cloth.w[:, [bones.index(b + s) for b in ("arm_", "fore_", "hand_") for s in "lr"]].sum(1)
    trunk = cloth.tris[(arms < 0.05)[cloth.tris].all(1)].tolist()
    points = np.nonzero(limb > 0.9)[0]
    points = points[::max(1, len(points) // 1500)]
    for degrees in [float(w) for w in words[2].split(",")]:
        m = swivel(rest, bones, side, degrees)
        at = cloth.at((np.einsum("ij,bkj,lk->bil", fit.TURN, m[:, :3], fit.TURN), m[:, 3] @ fit.TURN.T))
        tree = BVHTree.FromPolygons(at.tolist(), trunk)
        far = fit.signed(tree, at[points], 0.3)
        for i in np.nonzero(np.nan_to_num(far) < -0.003)[0]:
            if not fit.inside(tree, at[points[i]]):
                far[i] = abs(far[i])
        bad = np.nan_to_num(far) < -0.003
        middle = at[points[bad]].mean(0).round(2) if bad.any() else ""
        print("ELBOW %s %s %3d deg: %.3f, %d points in %s" % (words[0], side, degrees, np.nanmin(np.append(far, 0.3)), bad.sum(), middle), flush=True)


if __name__ == "__main__":
    main()
