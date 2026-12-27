"""How far the left elbow may open: turns the arm around the line from the shoulder to the wrist, so the hand and the sword stay where
they are, and measures the arm inside the trunk for each angle. Positive opens the elbow away from the body, up and ahead.
Usage: blender -b --factory-startup --python art/swing_elbow.py -- poses.json set clip:tick ..."""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.argv.append("--quiet")
import check_fit as fit
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree


def swung(moves, bones, joints, angle):
    """The same moves with the left elbow turned; the hand does not move."""
    turn, way = moves[0].copy(), moves[1].copy()
    a, f = bones.index("arm_l"), bones.index("fore_l")
    shoulder, wrist = turn[a] @ joints["arm_l"] + way[a], turn[f] @ joints["wrist_l"] + way[f]
    axis = Vector(wrist - shoulder).normalized()
    r = np.array(Matrix.Rotation(np.radians(angle), 3, axis))
    for b in (a, f):
        way[b] = r @ (way[b] - shoulder) + shoulder
        turn[b] = r @ turn[b]
    return turn, way


def reach(moves, bones, joints):
    turn, way = moves
    a, f = bones.index("arm_l"), bones.index("fore_l")
    shoulder, elbow, wrist = turn[a] @ joints["arm_l"] + way[a], turn[f] @ joints["fore_l"] + way[f], turn[f] @ joints["wrist_l"] + way[f]
    return np.linalg.norm(wrist - shoulder) / (np.linalg.norm(elbow - shoulder) + np.linalg.norm(wrist - elbow))


if __name__ == "__main__":
    words = sys.argv[sys.argv.index("--") + 1:-1]
    with open(words[0], encoding="utf8") as file:
        data = json.load(file)
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "hero_bones.json"), encoding="utf8") as file:
        joints = {k: np.array(v) for k, v in json.load(file).items()}
    bones = data["bones"]
    fit.bpy.ops.wm.read_factory_settings(use_empty=True)
    cloth = fit.joined(fit.pieces(words[1], fit.PIECES, bones))
    arm = cloth.w[:, [bones.index(b) for b in fit.ARMS]].sum(1)
    upper = cloth.w[:, [bones.index("arm_r"), bones.index("arm_l")]].sum(1)
    trunk = cloth.tris[((arm < 0.05) & (upper < 0.3))[cloth.tris].all(1)].tolist()
    parts = {}
    for name in ("fore_l", "hand_l"):
        found = np.nonzero(cloth.w[:, bones.index(name)] > 0.8)[0]
        parts[name] = found[::max(1, len(found) // 250)]
    for word in words[2:]:
        clip, tick = word.split(":")
        m = np.array(data["clips"][clip][int(tick)]).reshape(-1, 4, 3)
        moves = (np.einsum("ij,bkj,lk->bil", fit.TURN, m[:, :3], fit.TURN), m[:, 3] @ fit.TURN.T)
        tree = BVHTree.FromPolygons(cloth.at(moves).tolist(), trunk)
        line = []
        for angle in range(-90, 181, 15):
            points = cloth.at(swung(moves, bones, joints, angle))
            deep = []
            for part in parts.values():
                far = fit.signed(tree, points[part], 0.2)
                deep.append(max([-far[i] for i in np.nonzero(np.nan_to_num(far) < -0.005)[0] if fit.inside(tree, points[part[i]])] or [0]))
            line.append("%d:%.0f/%.0f" % (angle, deep[0] * 100, deep[1] * 100))
        print("SWING %-14s t%-3s reach %.2f  fore/hand cm  %s" % (clip, tick, reach(moves, bones, joints), " ".join(line)), flush=True)
    print("DONE")
