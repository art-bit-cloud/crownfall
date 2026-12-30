"""Prepares the pieces of the swamp made in Tripo: blender -b --factory-startup --python art/vharog/swamp.py
Each one gets its size in metres, stands on the floor at its middle and has textures of 1024."""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
# name: the side that is measured (0 x, 1 y, 2 z, -1 the longest on the floor), its size, how deep it sinks, faces
PIECES = {
    "tree": (2, 11.0, .25, 24000), "idol": (2, 5.2, .15, 22000), "ruin": (-1, 6.4, .25, 9000), "ruin_low": (-1, 6.4, .25, 9000), "log": (-1, 4.6, .12, 10000),
    "cattail": (2, 1.9, .05, 5000), "lily": (-1, 2.0, 0.0, 4000), "boat": (-1, 4.4, .25, 12000), "rocks": (-1, 3.2, .2, 7000),
    "hut": (2, 7.0, .1, 14000), "willow": (2, 12.0, 1.7, 20000), "tower": (2, 26.0, 1.5, 16000), "shrine": (2, 2.8, .12, 14000), "fungus": (2, 2.4, .1, 9000), "arch": (2, 7.0, .3, 14000),
}


def half(thing, upper):
    """The picture came with two walls, one over the other."""
    heights = sorted(v.co.z for v in thing.data.vertices)
    low, high = heights[0], heights[-1]
    import bmesh
    mesh = bmesh.new()
    mesh.from_mesh(thing.data)
    bmesh.ops.remove_doubles(mesh, verts=mesh.verts, dist=1e-6)
    mesh.verts.ensure_lookup_table()
    seen, groups = set(), []
    for v in mesh.verts:
        if v in seen:
            continue
        stack, group = [v], []
        seen.add(v)
        while stack:
            a = stack.pop()
            group.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b not in seen:
                    seen.add(b)
                    stack.append(b)
        groups.append(group)
    middle = (low + high) / 2
    drop = [v for g in groups if (sum(v.co.z for v in g) / len(g) > middle) != upper for v in g]
    print("HALF", len(groups), sorted((len(g) for g in groups), reverse=True)[:6], len(drop))
    bmesh.ops.delete(mesh, geom=drop, context="VERTS")
    mesh.to_mesh(thing.data)


def flatten(thing):
    """Lies on its widest side."""
    import numpy as np
    points = np.array([v.co[:] for v in thing.data.vertices])
    _, axes = np.linalg.eigh(np.cov((points - points.mean(0)).T))
    turn = np.array([axes[:, 2], axes[:, 1], np.cross(axes[:, 2], axes[:, 1])])
    # The flower goes up, and the leaves lie on the water.
    thing.data.transform(Matrix.Diagonal((1, 1, .22, 1)) @ Matrix.Rotation(math.pi, 4, "X") @ Matrix(turn.tolist()).to_4x4())


def run():
    words = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(PIECES)
    out = os.path.join(ROOT, "assets", "models", "swamp")
    os.makedirs(out, exist_ok=True)
    for name in words:
        side, size, sink, faces = PIECES[name]
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "art", "tripo", "swamp_%s_v1.glb" % name.split("_")[0]))
        meshes = [o for o in bpy.data.objects if o.type == "MESH"]
        bpy.ops.object.select_all(action="DESELECT")
        for o in meshes:
            o.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        if len(meshes) > 1:
            bpy.ops.object.join()
        thing = bpy.context.view_layer.objects.active
        thing.data.transform(thing.matrix_world)
        thing.parent = None
        thing.matrix_world = Matrix()
        if name.startswith("ruin"):
            half(thing, name == "ruin_low")
        if name == "lily":
            flatten(thing)
        points = [v.co for v in thing.data.vertices]
        low = Vector([min(p[i] for p in points) for i in range(3)])
        high = Vector([max(p[i] for p in points) for i in range(3)])
        span = high - low
        if side == -1 and span.y > span.x:
            # the long side goes along x
            thing.data.transform(Matrix.Rotation(math.pi / 2, 4, "Z"))
            points = [v.co for v in thing.data.vertices]
            low = Vector([min(p[i] for p in points) for i in range(3)])
            high = Vector([max(p[i] for p in points) for i in range(3)])
            span = high - low
        scale = size / (max(span.x, span.y) if side == -1 else span[side])
        middle = (low + high) / 2
        thing.data.transform(Matrix.Scale(scale, 4) @ Matrix.Translation((-middle.x, -middle.y, -low.z)))
        thing.data.transform(Matrix.Translation((0, 0, -sink)))
        count = sum(len(p.vertices) - 2 for p in thing.data.polygons)
        if count > faces * 1.1:
            less = thing.modifiers.new("less", "DECIMATE")
            less.ratio = faces / count
            bpy.ops.object.modifier_apply(modifier=less.name)
        if name.startswith("ruin"):
            bpy.ops.object.select_all(action="DESELECT")
            thing.select_set(True)
            bpy.context.view_layer.objects.active = thing
            bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
        thing.name = name
        for image in bpy.data.images:
            if image.size[0] > 1024:
                image.scale(1024, 1024)
        for o in list(bpy.data.objects):
            if o != thing:
                bpy.data.objects.remove(o)
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), export_format="GLB", export_yup=True, export_animations=False)
        print("PIECE %s %d faces, %.2f x %.2f x %.2f m" % (name, sum(len(p.vertices) - 2 for p in thing.data.polygons), *(span * scale)))


run()
