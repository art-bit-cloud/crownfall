"""How far the face of a finished body is from the one of the generated file, with both heads on the same place.
Usage: blender -b --factory-startup --python art/check_face.py -- body_male body_female"""
import os
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bodies
import check_fit as fit
import generated_model as gm
import make_models as mm

for name in sys.argv[sys.argv.index("--") + 1:]:
    mm.reset()
    raw = gm.coords(gm.load(*bodies.BODIES[name]["source"]))
    raw = raw[(raw[:, 2] > bodies.jaw(raw)) & (abs(raw[:, 0]) < 0.14)]
    mm.reset()
    bpy.ops.import_scene.gltf(filepath=os.path.join(fit.MODELS, name + ".glb"))
    helm = next(o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith("Helm"))
    done = np.array([helm.matrix_world @ v.co for v in helm.data.vertices])
    group = helm.vertex_groups["head"].index
    stiff = np.array([sum(g.weight for g in v.groups if g.group == group) for v in helm.data.vertices])
    # the top of the head says how far it was moved
    move = np.array([(done[done[:, 2] > done[:, 2].max() - 0.12].max(0) + done[done[:, 2] > done[:, 2].max() - 0.12].min(0)) / 2 - (raw[raw[:, 2] > raw[:, 2].max() - 0.12].max(0) + raw[raw[:, 2] > raw[:, 2].max() - 0.12].min(0)) / 2])[0]
    tree = KDTree(len(done))
    for i, at in enumerate(done):
        tree.insert(at, i)
    tree.balance()
    near = [tree.find(Vector(at + move)) for at in raw]
    print("FACE %s: %d points, farthest %.4f m, lowest share of the head bone %.3f" % (name, len(raw), max(n[2] for n in near), min(stiff[n[1]] for n in near)))
