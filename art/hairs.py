"""The hairs, fitted to the head of the man and of the woman and laid over every set. They use the skeleton of the hero.
Usage: blender --background --factory-startup --python art/hairs.py -- braid_female [braid_male ...]"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bodies
import generated_model as gm
import make_models as mm
from generated_model import smooth

MODELS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models")
FACES = 20000
# source, turn that makes it face +Y, height of the whole hair in metres, tilt to the back in degrees, where the middle of the crown
# goes from the middle of the skull (ahead, up), how much wider, how much
# of what stands ahead of the face stays, how far from the middle the locks over the eyes start, how bright
HAIRS = {
    "braid": {"source": "hair_braid_v1", "turn": 90, "height": 0.46, "tilt": 0, "at": (0.0, 0.022), "wide": 1.0, "ahead": 0.80, "part": 0.028, "bright": 1.0},
    "ponytail": {"source": "hair_ponytail_v1", "turn": 125, "height": 0.40, "mannequin": True, "yaw": 12, "ragged": 0.07, "at": (0.0, 0.0), "bright": 1.3},
    "short": {"source": "hair_short_v2", "turn": 90, "height": 0.34, "mannequin": True, "chin": 0.155, "skin": 0.52, "bare_brow": True, "at": (0.0, 0.0), "bright": 1.0},
    "mohawk": {"source": "hair_mohawk_v1", "turn": 90, "height": 0.36, "mannequin": True, "long": True, "warm": 1.28, "chin": 0.205, "skin": 0.3, "bare_brow": True, "gather": 0.25, "tint": (0.25, (1.12, 1.0, 0.86)), "at": (0.0, 0.0), "bright": 1.0},
    "loose": {"source": "hair_loose_v1", "turn": 90, "height": 0.55, "mannequin": True, "long": True, "green": 0.5, "gather": 0.42, "tint": (0.40, (0.95, 1.0, 0.72)), "chin": 0.485, "at": (-0.022, -0.004), "bright": 1.2},
}
SKULL = 0.12
# the sets a long hair falls over; the others have a collar that only takes the short one
WORN = {"female": ("set_eagle_female", "set_steel_female"), "male": ("set_eagle_male", "set_steel_male")}


def points_of(name, wanted):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, name + ".glb"))
    new = [o for o in bpy.data.objects if o not in before]
    verts, tris = [], []
    for ob in new:
        if ob.type == "MESH" and ob.name.split(".")[0] in wanted:
            ob.data.calc_loop_triangles()
            tris += [tuple(i + len(verts) for i in t.vertices) for t in ob.data.loop_triangles]
            verts += [ob.matrix_world @ v.co for v in ob.data.vertices]
    for ob in new:
        bpy.data.objects.remove(ob)
    return verts, tris


def skin_faces(ob, light=0.36, green=0.0, warm=0.0):
    """Faces painted like skin: some of the generated hairs come on a mannequin."""
    image = next(n.image for n in ob.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name)
    paint = gm.read(image)
    uv = np.empty(len(ob.data.loops) * 2, np.float32)
    ob.data.uv_layers[0].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2) % 1
    seen = paint[(uv[:, 1] * (paint.shape[0] - 1)).astype(int), (uv[:, 0] * (paint.shape[1] - 1)).astype(int), :3]
    is_skin = (seen[:, 0] > light) & (seen[:, 1] > seen[:, 0] * green) & (seen[:, 0] > seen[:, 1] * warm) & (seen[:, 0] > seen[:, 2] * 1.25)
    return np.array([is_skin[list(f.loop_indices)].mean() > 0.5 for f in ob.data.polygons])


def off_the_mannequin(ob, head, data):
    """Turns the mannequin to the front, puts its face over the one of the body and takes it away. Only the hair stays."""
    skin = skin_faces(ob, data.get("skin", 0.36), data.get("green", 0.0), data.get("warm", 0.0))
    p = gm.coords(ob)
    own = np.unique([v for f, is_skin in zip(ob.data.polygons, skin) if is_skin for v in f.vertices])
    face = p[own]
    # without the bust under the chin
    face = face[face[:, 2] > p[:, 2].min() + np.ptp(p[:, 2]) * data.get("chin", 0.0)]
    center = face.mean(0) * (1, 1, 0)
    few = face[::max(1, len(face) // 1200)] - center
    best = None
    for yaw in np.arange(-90, 90, 1.5):
        turned = few @ np.array(Matrix.Rotation(math.radians(yaw), 3, "Z")).T
        tree = KDTree(len(turned))
        for i, at in enumerate(turned):
            tree.insert(at, i)
        tree.balance()
        shift = np.median(turned[:, 0])
        cost = np.mean([min(tree.find((2 * shift - x, y, z))[2], 0.03) for x, y, z in turned[::4]])
        # the face looks ahead: the skin is mostly in the front half of all that there is
        if best is None or cost < best[0]:
            best = (cost, yaw)
    turn = np.array(Matrix.Rotation(math.radians(best[1] + data.get("yaw", 0)), 3, "Z")).T
    p, face = (p - center) @ turn, (face - center) @ turn
    front = np.percentile(face[:, 1], 99.5)
    chin = face[(face[:, 1] > front - 0.12) & (abs(face[:, 0] - np.median(face[:, 0])) < 0.03), 2].min()
    cap = p[(p[:, 1] > np.median(face[:, 1]) - 0.02) & (p[:, 1] < front - 0.03), 2].max()
    our_top, our_chin = head[:, 2].max(), head[(head[:, 1] > head[:, 1].max() - 0.05) & (abs(head[:, 0]) < 0.02), 2].min()
    scale = (our_top + 0.012 - our_chin) / (cap - chin) * data.get("size", 1.0)
    brow = lambda q, low, high: q[(abs(q[:, 2] - (low + (high - low) * 0.62)) < 0.012), 1].max()
    middle = (np.percentile(face[:, 0], 1) + np.percentile(face[:, 0], 99)) / 2
    p = (p - (middle, brow(face, chin, cap), chin)) * scale + (0, brow(head, our_chin, our_top) + data["at"][0], our_chin + data["at"][1])
    if data.get("bare_brow"):
        # what is painted dark on the face is not hair
        at = np.array([p[list(f.vertices)].mean(0) for f in ob.data.polygons])
        skin = skin | ((at[:, 2] < our_top - 0.075) & (at[:, 1] > brow(head, our_chin, our_top) - 0.048)) | (at[:, 2] < our_chin - (0.01 if "long" not in data else 9))
        # nor is the beard
        skin = skin | ((at[:, 2] < our_chin + 0.45 * (our_top - our_chin)) & (at[:, 1] > brow(head, our_chin, our_top) - 0.105))
    print("MANNEQUIN yaw %.1f cost %.4f scale %.3f skin %d of %d faces" % (best[1], best[0], scale, skin.sum(), len(skin)))
    ob.data.vertices.foreach_set("co", p.ravel())
    mesh = bmesh.new()
    mesh.from_mesh(ob.data)
    mesh.faces.ensure_lookup_table()
    bmesh.ops.delete(mesh, geom=[mesh.faces[int(i)] for i in np.nonzero(skin)[0]], context="FACES")
    mesh.to_mesh(ob.data)
    mesh.free()
    less = ob.modifiers.new("Less", "DECIMATE")
    less.ratio = min(1.0, FACES / len(ob.data.polygons))
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier="Less")
    ob.data.update()


def lift(p, trees, gap, share):
    """Takes the points under a surface to the outside of it."""
    p = p.copy()
    for tree in trees:
        for i in np.nonzero(share > 0)[0]:
            near, normal, _, far = tree.find_nearest(Vector(p[i]), 0.09)
            if near is None:
                continue
            high = (Vector(p[i]) - near).dot(normal)
            if high < gap:
                p[i] = np.array(p[i]) + np.array(normal) * (gap - high) * share[i]
    return p


def hang(p, middle, name, sex):
    """The long locks: over the collar, or inside of it when it is high."""
    gather = HAIRS[name.replace("_short", "").rsplit("_", 1)[0]].get("gather", 0.0)
    p[:, 0] *= 1 - gather * (1 - smooth(1.56, 1.74, p[:, 2]))
    if not name.endswith("_short"):
        return drape(p, middle, WORN[sex])
    low = 1 - smooth(1.60, 1.76, p[:, 2])
    p[:, 0] *= 1 - low * 0.30
    p[:, 1] = middle + (p[:, 1] - middle) * (1 - low * 0.30)
    keep = min(0.75, 0.21 / (1.70 - p[:, 2].min()))
    p[:, 2] = np.where(p[:, 2] < 1.70, 1.70 + (p[:, 2] - 1.70) * keep, p[:, 2])
    return p


def drape(p, middle, sets):
    """Long locks fall over the collar, ahead and behind. The ones at the sides are shorter and end over the shoulder plates."""
    cloth = np.concatenate([np.array(points_of(name, ("Chest", "Arms"))[0]) for name in sets])
    cloth = cloth[abs(cloth[:, 0]) < 0.14]
    way = np.arctan2(p[:, 0], p[:, 1] - middle)
    side = np.sin(way) ** 2
    start = 1.70
    bottom = p[:, 2].min()
    # how low the longest lock goes in this direction
    end = np.where(np.cos(way) > 0, 1.50, 1.46) * (1 - side) + 1.625 * side
    end = np.maximum(end, bottom)
    p[:, 2] = np.where(p[:, 2] < start, start + (p[:, 2] - start) * (start - end) / (start - bottom), p[:, 2])
    p[:, 0] *= 1 - 0.22 * (1 - smooth(1.52, 1.70, p[:, 2])) * (abs(p[:, 0]) > 0.0)
    heights = np.arange(1.40, 1.72, 0.01)
    for sign in (1, -1):
        # the farthest cloth above each height, so that a lock never goes back under the collar it fell over
        out = np.array([np.percentile(np.append(sign * (cloth[(cloth[:, 2] > z) & (abs(cloth[:, 0]) < 0.10), 1] - middle), 0.0), 99) for z in heights])
        out = np.convolve(np.pad(out, 3, mode="edge"), np.ones(7) / 7, mode="valid")
        far = sign * (p[:, 1] - middle)
        need = np.interp(p[:, 2], heights, out) + 0.016
        mine = (far > 0) & (p[:, 2] < 1.70)
        # the layers keep their order, only closer to each other
        inner = np.interp(p[:, 2], heights, [np.percentile(np.append(far[mine & (abs(p[:, 2] - z) < 0.02)], 0.2), 5) for z in heights])
        put = need + np.maximum(far - inner, 0) * 0.35
        share = smooth(0.0, 0.05, far) * (1 - smooth(1.63, 1.69, p[:, 2]))
        p[mine, 1] += (sign * (np.maximum(put, far) - far) * share)[mine]
    return p


def tint(ob, grey, color):
    """Takes strength from the paint and gives it a color."""
    image = next(n.image for n in ob.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name)
    paint = gm.read(image)
    light = paint[:, :, :3].mean(2, keepdims=True)
    paint[:, :, :3] = np.clip((paint[:, :, :3] * (1 - grey) + light * grey) * np.array(color), 0, 1)
    image.pixels.foreach_set(paint.astype(np.float32).ravel())
    image.update()
    image.pack()


def finish(ob, p, name):
    data = HAIRS[name.replace("_short", "").rsplit("_", 1)[0]]
    if "tint" in data:
        tint(ob, *data["tint"])
    bodies.dry(ob)
    # behind, the head leans back over the collar when the hero runs
    behind = 0.05 * smooth(-0.04, -0.10, p[:, 1])
    trunk = 1 - smooth(1.54, 1.70, p[:, 2] - behind)
    bodies.write(ob, p, {"head": 1 - trunk, "spine": trunk})
    ob.data.shade_smooth()
    ob.name = ob.data.name = "Hair"
    mm.rig(ob, joints=bodies.joints_of_hero(), cape={}, extra=mm.hero_skirt()[1])
    mm.export("hair_" + name, True)


def build(name):
    kind, sex = name.replace("_short", "").rsplit("_", 1)
    data = HAIRS[kind]
    mm.reset()
    head, head_tris = points_of("body_" + sex, ("Helm",))
    h = np.array(head)
    top = h[:, 2].max()
    skull = h[h[:, 2] > top - SKULL]
    middle = (np.percentile(skull[:, 1], 1) + np.percentile(skull[:, 1], 99)) / 2
    ob = gm.load(data["source"], data["turn"], data["height"], FACES * (4 if "mannequin" in data else 1), 1024, data["bright"])
    if "mannequin" in data:
        off_the_mannequin(ob, h, data)
        skin = BVHTree.FromPolygons(head, head_tris)
        p = lift(gm.coords(ob), [skin], 0.004, np.ones(len(ob.data.vertices)))
        if data.get("long"):
            p = lift(hang(p, middle, name, sex), [skin], 0.004, np.ones(len(p)))
        if "ragged" in data:
            # the generated tail ends in a straight line: every lock gets a length of its own
            low, tail = p[:, 2].min(), 1.72
            lock = np.floor(p[:, 0] / 0.007) * 12.9898 + np.floor(p[:, 1] / 0.007) * 78.233
            less = np.abs(np.sin(lock) * 43758.5453) % 1 * data["ragged"]
            p[:, 2] = np.where(p[:, 2] < tail, tail + (p[:, 2] - tail) * (tail - low - less) / (tail - low), p[:, 2])
        finish(ob, p, name)
        return
    p = gm.coords(ob)
    crown = p[p[:, 2] > p[:, 2].max() - SKULL]
    p -= np.array(((np.percentile(crown[:, 0], 1) + np.percentile(crown[:, 0], 99)) / 2, (np.percentile(crown[:, 1], 1) + np.percentile(crown[:, 1], 99)) / 2, p[:, 2].max()))
    p = p @ np.array(Matrix.Rotation(math.radians(data["tilt"]), 3, "X")).T
    p[:, 0] *= data["wide"]
    p += np.array((0, middle + data["at"][0], top + data["at"][1]))
    print("HAIR %s skull half %.3f hair half %.3f" % (name, np.percentile(abs(skull[:, 0]), 99), np.percentile(abs(crown[:, 0]), 99)))
    face = (p[:, 1] > middle + 0.06) & (p[:, 2] < top - 0.07)
    skin = BVHTree.FromPolygons(head, head_tris)
    p = lift(p, [skin], 0.005, np.where(face, 0.0, 1.0))
    # the generated hair stands far ahead of the forehead
    ahead = np.maximum(p[:, 1] - middle, 0)
    p[:, 1] -= ahead * (1 - data["ahead"])
    # the locks open over the eyes and stay together at the hairline
    share = smooth(top - 0.075, top - 0.15, p[:, 2]) * smooth(middle + 0.02, middle + 0.06, p[:, 1])
    away, edge = data["part"] * share, 0.10
    inner = abs(p[:, 0]) < edge
    p[inner, 0] = (np.sign(p[:, 0]) * (away + abs(p[:, 0]) * (edge - away) / edge))[inner]
    p = lift(p, [skin], 0.004, np.where(face, 0.0, 1.0))
    p = hang(p, middle, name, sex)
    p = lift(p, [skin], 0.004, np.where(face, 0.0, 1.0))
    finish(ob, p, name)


if __name__ == "__main__":
    for item in sys.argv[sys.argv.index("--") + 1:]:
        build(item)
    print("HAIRS DONE")
