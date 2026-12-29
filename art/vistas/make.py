"""Turns the pieces of the places of the two bosses, made in Tripo (art/tripo/vista_*), into game models in assets/models/bosses/place.
Every piece is one metre high (the parapet and the palace, one metre long), with its base at 0 and its front to +Z in Godot. The tops of the
candles go to scenes/areas/bosses/wicks.gd. Usage: blender -b --factory-startup --python art/vistas/make.py"""
import os, sys
import bmesh, bpy, numpy as np
from mathutils import Matrix
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE)); sys.path.insert(0, os.path.join(ROOT, "art", "map"))
import pieces as tools
tools.OUT = os.path.join(ROOT, "assets", "models", "bosses", "place")
# name: turn in degrees that takes the front to -Y, triangles, size, axis of the size, texture
PIECES = {"cathedral": (-90, 60000, 1, 2, 2048), "tower": (-90, 14000, 1, 2, 2048), "pilgrim": (-90, 7000, 1, 2, 1024), "waxedge": (-90, 7000, 1, 0, 2048),
          "palace": (180, 60000, 1, 0, 2048), "mirror": (-90, 14000, 1, 2, 2048), "chandelier": (-90, 24000, 1, 2, 1024), "stairs": (-90, 18000, 1, 2, 2048)}


def points(o):
    p = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("co", p); return p.reshape(-1, 3)


def shells(bm):
    left = set(bm.verts)
    while left:
        stack = [left.pop()]; piece = [stack[0]]
        while stack:
            for e in stack.pop().link_edges:
                for v in e.verts:
                    if v in left:
                        left.discard(v); stack.append(v); piece.append(v)
        yield piece


def tops(p, low, wide):
    """The highest point of each thing that stands up."""
    out = []; q = p[p[:, 2] > low]; q = q[np.argsort(-q[:, 2])]
    for v in q:
        near = p[(np.hypot(p[:, 0] - v[0], p[:, 1] - v[1]) < wide)]
        if near[:, 2].max() <= v[2] + 1e-6 and all(np.hypot(v[0] - u[0], v[1] - u[1]) > wide for u in out):
            out.append(v)
    return [[round(float(v[0]), 3), round(float(v[2]), 3), round(float(-v[1]), 3)] for v in out]


wicks = {}
for name in sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else PIECES:
    turn, many, size, axis, texture = PIECES[name]
    tools.clean(); bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "art", "tripo", "vista_%s_v1.glb" % name))
    o = tools.join(tools.meshes()); tools.apply(o); o.data.transform(Matrix.Rotation(np.radians(turn), 4, "Z"))
    if name == "mirror":  # the corner that was broken off hangs in the air
        bm = bmesh.new(); bm.from_mesh(o.data); parts = sorted(shells(bm), key=len)
        gone = [v for part in parts[:-1] if min(w.co.z for w in part) > .5 and np.mean([w.co.x for w in part]) > .1 for v in part]
        print("GONE", len(gone), [len(x) for x in parts][-6:]); bmesh.ops.delete(bm, geom=gone, context="VERTS"); bm.to_mesh(o.data); bm.free()
    p = points(o); lo, hi = p.min(0), p.max(0); s = size / (hi - lo)[axis]
    o.data.transform(Matrix.Scale(s, 4) @ Matrix.Translation((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2])))
    p = points(o)
    if name == "tower": wicks[name] = tops(p, .4, .05)
    if name == "waxedge": wicks[name] = tops(p, .272, .022)
    if name == "pilgrim":
        f = p[(p[:, 1] < p[:, 1].min() + .30) & (p[:, 2] > .6) & (p[:, 2] < .75) & (abs(p[:, 0]) < .1)]; v = f[f[:, 2].argmax()]; wicks[name] = [[round(float(v[0]), 3), round(float(v[2]), 3), round(float(-v[1]), 3)]]
    tools.lighten(o, many); o.name = name
    tools.export(name, [o], texture)
if len(wicks) == 3:
    with open(os.path.join(ROOT, "scenes", "areas", "bosses", "wicks.gd"), "w", newline="\n") as f:
        f.write("class_name Wicks\nextends RefCounted\n## Written by art/vistas/make.py: the tops of the candles of each piece.\n\n")
        for n, v in wicks.items():
            f.write("const %s: Array[Vector3] = [%s]\n" % (n.upper(), ", ".join("Vector3(%s, %s, %s)" % tuple(x) for x in v)))
