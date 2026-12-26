"""Dresses the skeleton of the hero with pieces of several files and measures, tick by tick in every clip, what goes through what.
The poses come from Godot: godot --headless --path . -s res://tools/dump_poses.gd -- res://assets/models/hero.glb poses.json
Usage: blender -b --factory-startup --python art/check_fit.py -- poses.json body set [bare pieces, comma separated]
The bare pieces are the ones the set leaves out, where the body is seen (Helm: the face).
ARMS: how deep a hand or a forearm goes into the trunk, the hips and the legs. SKIN: points of the body that come out of the armour."""
import json
import os
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

MODELS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models")
PIECES = ("Helm", "Chest", "Arms", "Belt", "Legs")
ARMS = ("fore_r", "hand_r", "fore_l", "hand_l")
SEEN = 0.004
# Godot looks along -Z with Y up; here the hero looks along +Y with Z up
TURN = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)


class Skin:
    def __init__(self, ob, bones):
        mesh = ob.data
        n = len(mesh.vertices)
        co = np.empty(n * 3)
        mesh.vertices.foreach_get("co", co)
        world = np.array(ob.matrix_world)
        self.rest = co.reshape(-1, 3) @ world[:3, :3].T + world[:3, 3]
        self.w = np.zeros((n, len(bones)))
        names = {g.index: g.name for g in ob.vertex_groups}
        for v in mesh.vertices:
            for g in v.groups:
                if names[g.group] in bones:
                    self.w[v.index, bones.index(names[g.group])] = g.weight
        self.w /= np.maximum(self.w.sum(1, keepdims=True), 1e-6)
        mesh.calc_loop_triangles()
        self.tris = np.array([t.vertices for t in mesh.loop_triangles])

    def at(self, moves):
        turn, way = moves
        return np.einsum("nb,bij,nj->ni", self.w, turn, self.rest, optimize=True) + self.w @ way


def pieces(name, wanted, bones):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, name + ".glb"))
    return [Skin(o, bones) for o in bpy.data.objects if o not in before and o.type == "MESH" and o.name.split(".")[0] in wanted]


def joined(skins):
    s = object.__new__(Skin)
    s.rest = np.concatenate([k.rest for k in skins])
    s.w = np.concatenate([k.w for k in skins])
    base = np.cumsum([0] + [len(k.rest) for k in skins])
    s.tris = np.concatenate([k.tris + b for k, b in zip(skins, base)])
    return s


def signed(tree, points, reach):
    """Below zero is under the surface. Far points count as nan."""
    out = np.full(len(points), np.nan)
    for i, p in enumerate(points):
        near, normal, _, far = tree.find_nearest(p, reach)
        if near is not None:
            out[i] = far if (np.array(p) - np.array(near)) @ np.array(normal) > 0 else -far
    return out


RAYS = [Vector(d).normalized() for d in ((1, 0.1, 0.2), (-1, 0.2, 0.1), (0.1, 1, 0.2), (0.2, -1, -0.1), (0.1, 0.2, 1), (0.2, -0.1, -1))]


def inside(tree, point):
    """The pieces are open at the cuts, so the nearest face can lie: most ways out have to cross the back of a face."""
    out = 0
    for way in RAYS:
        _, normal, _, _ = tree.ray_cast(point, way)
        out += normal is not None and normal.dot(way) > 0
    return out >= 5


def main():
    words = sys.argv[sys.argv.index("--") + 1:]
    with open(words[0], encoding="utf8") as file:
        data = json.load(file)
    bones = data["bones"]
    bare = [p for p in words[3].split(",") if p in PIECES] if len(words) > 3 else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cloth = joined(pieces(words[2], [p for p in PIECES if p not in bare], bones))
    print("FIT %s %s bare=%s height %.3f" % (words[1], words[2], bare, cloth.rest[:, 2].max()))
    arm = cloth.w[:, [bones.index(b) for b in ARMS]].sum(1)
    limbs = np.nonzero(arm > 0.9)[0]
    limbs = limbs[::max(1, len(limbs) // 500)]
    whole = arm < 0.05
    upper = cloth.w[:, [bones.index("arm_r"), bones.index("arm_l")]].sum(1) > 0.3
    trunk = cloth.tris[(whole & ~upper)[cloth.tris].all(1)].tolist()
    if bare:
        skin = joined(pieces(words[1], bare, bones))
        rest = signed(BVHTree.FromPolygons(cloth.rest.tolist(), cloth.tris.tolist()), skin.rest, 0.08)
        under = np.nonzero(rest < -0.001)[0]
        under = under[::max(1, len(under) // 600)]
        print("REST skin under the armour: %d of %d points, deepest %.3f" % (len(under), len(rest), np.nanmin(rest)))
    total = [0, 0]
    for clip, frames in sorted(data["clips"].items()):
        arms, seen, bad, step = (0.0, 0, ""), (0.0, 0, 0), 0, 1 if len(frames) < 70 and not bare else 3 if len(frames) < 150 else 12
        for tick in range(0, len(frames), step):
            m = np.array(frames[tick]).reshape(-1, 4, 3)
            turn = np.einsum("ij,bkj,lk->bil", TURN, m[:, :3], TURN)
            points = cloth.at((turn, m[:, 3] @ TURN.T))
            tree = BVHTree.FromPolygons(points.tolist(), trunk)
            far = signed(tree, points[limbs], 0.15)
            for i in np.nonzero(np.nan_to_num(far) < -0.005)[0]:
                if not inside(tree, points[limbs[i]]):
                    far[i] = np.nan
            deep = -np.nanmin(np.append(far, 0))
            if deep > arms[0]:
                worst = limbs[np.nanargmin(far)]
                arms = (deep, tick, bones[int(cloth.w[worst].argmax())])
            if bare:
                out = signed(BVHTree.FromPolygons(points.tolist(), cloth.tris.tolist()), skin.at((turn, m[:, 3] @ TURN.T))[under], 0.05)
                through = np.nan_to_num(out) > SEEN
                bad += bool(through.any()) * step
                if through.any() and np.nanmax(out) > seen[0]:
                    seen = (float(np.nanmax(out)), tick, int(through.sum()))
        print("CLIP %-14s ARMS %.3f m tick %d %s%s" % (clip, *arms, " | SKIN %d of %d ticks, worst %.3f m tick %d, %d points" % (bad, len(frames), *seen) if bare else ""), flush=True)
    print("DONE")


if __name__ == "__main__":
    main()
