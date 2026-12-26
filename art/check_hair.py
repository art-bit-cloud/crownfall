"""Counts, tick by tick, the points of the hair and of the face that go inside the armour, with the poses of tools/dump_poses.gd.
Usage: blender -b --factory-startup --python art/check_hair.py -- poses.json sex hair set [clip ...]"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_fit as fit
from mathutils.bvhtree import BVHTree

words = sys.argv[sys.argv.index("--") + 1:]
with open(words[0], encoding="utf8") as file:
    data = json.load(file)
bones = data["bones"]
fit.bpy.ops.wm.read_factory_settings(use_empty=True)
cloth = fit.joined(fit.pieces(words[3], ("Chest", "Arms"), bones))
hair = fit.joined(fit.pieces("hair_%s_%s" % (words[2], words[1]), ("Hair",), bones))
face = fit.joined(fit.pieces("body_" + words[1].replace("_short", ""), ("Helm",), bones))
tris = cloth.tris.tolist()
for clip in words[4:] or sorted(data["clips"]):
    frames, worst, bad = data["clips"][clip], [(0, 0), (0, 0)], [0, 0]
    ticks = range(0, len(frames), max(1, len(frames) // 24))
    for tick in ticks:
        m = np.array(frames[tick]).reshape(-1, 4, 3)
        moves = (np.einsum("ij,bkj,lk->bil", fit.TURN, m[:, :3], fit.TURN), m[:, 3] @ fit.TURN.T)
        tree = BVHTree.FromPolygons(cloth.at(moves).tolist(), tris)
        for i, (skin, over) in enumerate(((hair, 0.0), (face, 1.67))):
            pick = np.nonzero(skin.rest[:, 2] > over)[0]
            pick = pick[::max(1, len(pick) // 500)]
            points = skin.at(moves)[pick]
            share = 100 * np.mean([fit.inside(tree, fit.Vector(p)) for p in points])
            bad[i] += share > 1
            worst[i] = max(worst[i], (share, tick))
    print("HAIR %s %s %-13s hair inside %.1f%% t%d (%d of %d) | face %.1f%% t%d (%d)" % (words[1], words[3], clip, *worst[0], bad[0], len(ticks), *worst[1], bad[1]), flush=True)
print("DONE")
