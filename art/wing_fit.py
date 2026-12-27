"""Measures the dumps of tools/wing_fit.gd: how far the root of the wings is from the back, and how much of them goes into the body, the hair and the weapon.
Usage: blender -b --factory-startup --python art/wing_fit.py -- dump_without_ending ..."""
import json
import os
import sys

import numpy as np
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_fit as fit


def load(path):
    raw = np.fromfile(path + ".bin", np.uint8)
    moments = {}
    for moment, what, at, count in json.load(open(path + ".json")):
        points = np.frombuffer(raw[at:at + count * 12].tobytes(), np.float32).reshape(-1, 3)
        moments.setdefault(moment, {}).setdefault(what, []).append(points)
    return {m: {k: np.concatenate(v) for k, v in parts.items()} for m, parts in moments.items()}


def tree(points):
    return BVHTree.FromPolygons(points.tolist(), np.arange(len(points)).reshape(-1, 3).tolist())


def group(what):
    if what in ("wing", "weapon"):
        return what
    return "head" if "Hair" in what or "Mask" in what or "Helm" in what else "body"


def main():
    for path in sys.argv[sys.argv.index("--") + 1:]:
        root = None
        for moment, parts in load(path).items():
            groups = {}
            for what, points in parts.items():
                groups.setdefault(group(what), []).append(points)
            groups = {k: np.concatenate(v) for k, v in groups.items()}
            wing = groups["wing"]
            # The game draws no triangle inside out: glTF winds them the other way around.
            if root is None:
                middle = np.abs(wing[:, 0]) < 0.07
                root = np.nonzero(middle)[0]
            some = np.unique(np.round(wing, 3), axis=0)
            some = some[::max(1, len(some) // 5000)]
            words = []
            for name in ("body", "head", "weapon"):
                if name not in groups:
                    continue
                shape = tree(groups[name][:, :])
                flipped = groups[name].reshape(-1, 3, 3)[:, ::-1].reshape(-1, 3)
                shape = tree(flipped)
                far = fit.signed(shape, some, 0.5)
                for i in np.nonzero(np.nan_to_num(far) < -0.003)[0]:
                    if not fit.inside(shape, some[i]):
                        far[i] = abs(far[i])
                deep = np.nan_to_num(far) < -0.003
                words.append("%s %.3f (%d in%s)" % (name, np.nanmin(np.append(far, 0.5)), deep.sum(), " at y %.2f..%.2f x %.2f..%.2f" % (some[deep, 1].min(), some[deep, 1].max(), some[deep, 0].min(), some[deep, 0].max()) if deep.any() else ""))
                if name == "body":
                    gap = np.nanmin(np.append(np.abs(fit.signed(shape, wing[root][::5], 0.8)), 0.8))
            r = wing[root]
            line = "WING %s %-14s root gap %.3f z %.2f..%.2f y %.2f..%.2f | %s" % (os.path.basename(path)[5:], moment, gap, r[:, 2].min(), r[:, 2].max(), r[:, 1].min(), r[:, 1].max(), " | ".join(words))
            if "weapon" in groups and moment.split(":")[0].endswith("+"):
                line += " | weapon z %.2f..%.2f" % (groups["weapon"][:, 2].min(), groups["weapon"][:, 2].max())
            if moment.startswith("relax"):
                body = groups["body"]
                line += " | back z " + " ".join("%.1f:%.2f" % (y, body[(np.abs(body[:, 0]) < 0.12) & (np.abs(body[:, 1] - y) < 0.05), 2].max()) for y in (1.2, 1.3, 1.4, 1.5, 1.6))
            print(line, flush=True)


if __name__ == "__main__":
    main()
