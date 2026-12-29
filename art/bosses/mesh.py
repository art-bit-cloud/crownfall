"""Shared by the two bosses: opens a painted model standing 1 high on the floor, looking at -Y, and works on its skin."""
import math
import bmesh
import bpy
import numpy as np
from mathutils import Matrix


def step(v, a, b):
    return np.clip((np.asarray(v, float) - a) / (b - a), 0, 1)


def smooth(v, a, b):
    t = step(v, a, b)
    return t * t * (3 - 2 * t)


def points(me):
    p = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", p)
    return p.reshape(-1, 3)


def edges(me):
    e = np.empty(len(me.edges) * 2, int)
    me.edges.foreach_get("vertices", e)
    return e.reshape(-1, 2)


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    o = next(o for o in bpy.data.objects if o.type == "MESH")
    me = o.data
    me.transform(Matrix.Rotation(-math.pi / 2, 4, "Z") @ o.matrix_world)
    o.parent = None
    o.matrix_world = Matrix()
    for x in [x for x in bpy.data.objects if x != o]:
        bpy.data.objects.remove(x)
    z = points(me)[:, 2]
    me.transform(Matrix.Scale(1 / (z.max() - z.min()), 4) @ Matrix.Translation((0, 0, -z.min())))
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    if me.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.to_mesh(me); bm.free()
    for p in me.polygons:
        p.use_smooth = True
    return o


def image(me, word):
    for n in me.materials[0].node_tree.nodes:
        if n.type == "TEX_IMAGE" and n.image and word in n.image.name:
            i = n.image
            a = np.empty(i.size[0] * i.size[1] * 4, np.float32)
            i.pixels.foreach_get(a)
            return a.reshape(i.size[1], i.size[0], 4)


def colors(me, word="Color"):
    """The paint under each point."""
    a = image(me, word)
    n = len(me.loops)
    uv = np.empty(n * 2, np.float32); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
    lv = np.empty(n, np.int32); me.loops.foreach_get("vertex_index", lv)
    px = np.clip((uv * a.shape[0]).astype(int), 0, a.shape[0] - 1)
    c = np.zeros((len(me.vertices), 3))
    np.add.at(c, lv, a[px[:, 1], px[:, 0], :3])
    return c / np.maximum(np.bincount(lv, minlength=len(c)), 1)[:, None]


def soften(v, e, times):
    """Spreads values along the skin."""
    v = np.asarray(v, float)
    one = v.ndim == 1
    v = v.reshape(len(v), -1)
    n = len(v)
    deg = np.bincount(e.ravel(), minlength=n)[:, None] + 1.0
    for _ in range(times):
        s = np.stack([np.bincount(e[:, 0], v[e[:, 1], k], n) + np.bincount(e[:, 1], v[e[:, 0], k], n) for k in range(v.shape[1])], 1)
        v = (v + s) / deg
    return v[:, 0] if one else v


def islands(e, n, keep):
    label = np.where(keep, np.arange(n), -1)
    e = e[keep[e].all(1)]
    while True:
        low = np.minimum(label[e[:, 0]], label[e[:, 1]])
        new = label.copy()
        np.minimum.at(new, e[:, 0], low); np.minimum.at(new, e[:, 1], low)
        new = np.where(new >= 0, new[new], -1)
        if (new == label).all():
            return label
        label = new


def tidy(mask, e, least):
    """Small patches take the side of what is around them."""
    mask = mask.copy()
    for side in (True, False):
        lab = islands(e, len(mask), mask == side)
        u, c = np.unique(lab[lab >= 0], return_counts=True)
        mask[np.isin(lab, u[c < least])] = not side
    return mask


def split(o, mask, name):
    """The faces whose points are mostly in the mask leave for an object of their own."""
    me = o.data
    bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
    go = [sum(mask[v.index] for v in f.verts) * 2 > len(f.verts) for f in bm.faces]
    other = bm.copy(); other.faces.ensure_lookup_table(); bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f, g in zip(bm.faces, go) if g], context="FACES")
    bmesh.ops.delete(other, geom=[f for f, g in zip(other.faces, go) if not g], context="FACES")
    new = o.copy(); new.data = me.copy(); new.name = name; new.data.name = name
    bpy.context.scene.collection.objects.link(new)
    bm.to_mesh(me); other.to_mesh(new.data); bm.free(); other.free()
    return new


def thin(o, faces):
    m = o.modifiers.new("thin", "DECIMATE")
    m.ratio = min(1, faces / len(o.data.polygons))
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.modifier_apply(modifier="thin")
