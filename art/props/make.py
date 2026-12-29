"""Turns the props made in Tripo (art/tripo) into light game models in assets/props, one file for each generation, one object for each prop.
Origin at the middle of the base, front to -Y (+Z in Godot). Red of the vertex color: what burns or glows.
Usage: blender --background --factory-startup --python art/props/make.py [-- name ...]
"""
import os
import sys
import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "map"))
import pieces as tools

TRIPO = tools.TRIPO
tools.OUT = os.path.join(HERE, "..", "..", "assets", "props")


def points_of(o):
    points = np.empty(len(o.data.vertices) * 3, np.float32)
    o.data.vertices.foreach_get("co", points)
    return points.reshape(-1, 3)


def burn(o, rule):
    """Red where rule(points) says so, from 0 to 1."""
    share = np.clip(rule(points_of(o)), 0.0, 1.0)
    paint = o.data.color_attributes.new("Burn", "FLOAT_COLOR", "POINT")
    colors = np.zeros((len(share), 4), np.float32)
    colors[:, 0] = share
    colors[:, 3] = 1.0
    paint.data.foreach_set("color", colors.ravel())
    o.data.color_attributes.active_color = paint


def cold(o):
    burn(o, lambda p: p[:, 0] * 0.0)


def load(file):
    tools.clean()
    bpy.ops.import_scene.gltf(filepath=os.path.join(TRIPO, file + ".glb"))
    o = tools.join(tools.meshes())
    tools.apply(o)
    # they look to +X: the front goes to -Y
    o.data.transform(Matrix.Rotation(-np.pi / 2, 4, "Z"))
    for m in o.data.materials:
        m.name = "prop"
    return o


def drop_crumbs(o, least=0.012):
    """Loose shells smaller than this share of the whole are left behind by the generator."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    size = max(o.dimensions)
    seen, gone = set(), []
    for v in bm.verts:
        if v in seen:
            continue
        shell, stack = [], [v]
        seen.add(v)
        while stack:
            w = stack.pop()
            shell.append(w)
            for e in w.link_edges:
                n = e.other_vert(w)
                if n not in seen:
                    seen.add(n)
                    stack.append(n)
        low = Vector([min(w.co[i] for w in shell) for i in range(3)])
        high = Vector([max(w.co[i] for w in shell) for i in range(3)])
        if (high - low).length < size * least:
            gone += shell
    bmesh.ops.delete(bm, geom=gone, context="VERTS")
    bm.to_mesh(o.data)
    bm.free()


def one(file, name, triangles, size, axis=2, rule=None, turn=0.0, sink=0.0):
    def build():
        o = load(file)
        tools.lighten(o, triangles)
        tools.ground(o, turn, size, axis, sink)
        o.name = name
        burn(o, rule) if rule else cold(o)
        return [o]
    return build


def coals(p):
    """The heap inside the bowl."""
    out = np.hypot(p[:, 0], p[:, 1])
    return np.clip((0.56 - out) / 0.10, 0, 1) * np.clip((p[:, 2] - 1.02) / 0.05, 0, 1)


def paint_of(o):
    """Color of the image at each vertex."""
    image = next(i for i in bpy.data.images if i.name.startswith("Color"))
    wide, high = image.size
    pixels = np.empty(wide * high * 4, np.float32)
    image.pixels.foreach_get(pixels)
    pixels = pixels.reshape(high, wide, 4)
    uv = np.empty(len(o.data.loops) * 2, np.float32)
    o.data.uv_layers.active.data.foreach_get("uv", uv)
    where = np.empty(len(o.data.loops), np.int32)
    o.data.loops.foreach_get("vertex_index", where)
    uv = uv.reshape(-1, 2) % 1.0
    colors = pixels[(uv[:, 1] * (high - 1)).astype(int), (uv[:, 0] * (wide - 1)).astype(int), :3]
    result = np.zeros((len(o.data.vertices), 3), np.float32)
    result[where] = colors
    return result


def apart(o, cuts):
    """Whole shells go to one side or the other of the cuts by their middle on X: nothing is sliced."""
    tools.pick([o])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.00001)
    bpy.ops.object.mode_set(mode="OBJECT")
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.verts.ensure_lookup_table()
    side = np.zeros(len(bm.verts), np.int32)
    seen = set()
    for v in bm.verts:
        if v in seen:
            continue
        shell, stack = [], [v]
        seen.add(v)
        while stack:
            w = stack.pop()
            shell.append(w)
            for e in w.link_edges:
                n = e.other_vert(w)
                if n not in seen:
                    seen.add(n)
                    stack.append(n)
        xs = [w.co.x for w in shell]
        if max(xs) - min(xs) > 0.45:
            print("WIDE shell", min(xs), max(xs), len(shell))
        k = int(np.searchsorted(cuts, (min(xs) + max(xs)) / 2))
        for w in shell:
            side[w.index] = k
    bm.free()
    result = []
    for k in range(len(cuts) + 1):
        part = o.copy()
        part.data = o.data.copy()
        bpy.context.collection.objects.link(part)
        bm = bmesh.new()
        bm.from_mesh(part.data)
        bm.verts.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if side[v.index] != k], context="VERTS")
        bm.to_mesh(part.data)
        bm.free()
        result.append(part)
    bpy.data.objects.remove(o)
    return result


def irons():
    torch, candles, lantern = apart(load("prop_irons_v1"), [-0.12, 0.235])
    # the arm of the torch comes out to the front; its back leans on the wall at y = 0
    tools.lighten(torch, 6500)
    tools.ground(torch, -np.pi / 2, 1.5)
    torch.data.transform(Matrix.Translation((0, -points_of(torch)[:, 1].max(), 0)))
    torch.name = "wall_torch"
    paint, at = paint_of(torch), points_of(torch)
    red = paint[:, 0] > paint[:, 2] * 1.8 + 0.04
    print("TORCH", at[red].min(0), at[red].max(0))
    burn(torch, lambda p: red * np.clip((p[:, 2] - np.percentile(p[red, 2], 45)) / 0.10, 0, 1))
    tools.lighten(candles, 10000)
    tools.ground(candles, 0.0, 1.95)
    candles.name = "candelabrum"
    paint, at = paint_of(candles), points_of(candles)
    wax = (paint.min(1) > 0.28) & (paint[:, 0] > paint[:, 2] * 1.08)
    left = at[wax & (at[:, 2] > 1.55)]
    tops = []
    while len(left):
        top = left[left[:, 2].argmax()]
        near = np.hypot(left[:, 0] - top[0], left[:, 1] - top[1]) < 0.11
        if near.sum() >= 8:
            rim = left[near & (left[:, 2] > top[2] - 0.03)]
            tops.append([round(float(v), 3) for v in (*rim[:, :2].mean(0), top[2])])
        left = left[~near]
    # in the space of Godot
    print("CANDLES", ", ".join("Vector3(%s, %s, %s)" % (x, z, -y) for x, y, z in tops))
    burn(candles, lambda p: wax * np.clip((p[:, 2] - 1.62) / 0.18, 0, 1) * 0.22)
    tools.lighten(lantern, 6500)
    tools.ground(lantern, 0.0, 2.2)
    lantern.name = "lantern_post"
    paint, at = paint_of(lantern), points_of(lantern)
    glass = (paint.min(1) > 0.27) & (at[:, 2] > 1.05) & (at[:, 2] < 1.5) & (at[:, 0] < 0.1)
    if glass.any():
        print("GLASS", glass.sum(), at[glass].min(0), at[glass].max(0))
    burn(lantern, lambda p: glass * 1.0)
    return [torch, candles, lantern]


def several(file, cuts, names, sizes, triangles):
    def build():
        result = apart(load(file), cuts)
        for part, name, size, target in zip(result, names, sizes, triangles):
            part.name = name
            tools.lighten(part, target)
            tools.ground(part, 0.0, size)
            cold(part)
        return result
    return build


def chest():
    o = one("prop_chest_v1", "gothic_chest", 8000, 1.1)()[0]
    # it came as tall as it is wide
    o.data.transform(Matrix.Diagonal((1.0, 0.92, 0.80, 1.0)))
    return [o]


PROPS = {
    "brazier": (one("brazier_v2", "brazier", 15000, 1.55, rule=coals), 2048),
    "irons": (irons, 2048),
    "knight": (one("prop_knight_v1", "broken_knight", 16000, 4.3, sink=0.03), 2048),
    "columns": (several("prop_columns_v1", [-0.204, 0.117], ["column_tall", "column_broken", "column_fallen"], [5.4, 4.4, 4.9], [8000, 7000, 10000]), 2048),
    "chest": (chest, 2048),
    "banner_stand": (one("prop_banner_v1", "banner_stand", 7000, 3.7), 2048),
    "supplies": (several("prop_supplies_v1", [-0.178, 0.124], ["old_barrel", "old_crates", "broken_crate"], [1.05, 1.35, 0.95], [4500, 7000, 8000]), 2048),
}

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(PROPS)
    for name in wanted:
        build, texture = PROPS[name]
        tools.export(name, build(), texture, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
