"""The masks, fitted to the face of the man and of the woman. They follow the bone of the head and do not touch the face.
Usage: blender --background --factory-startup --python art/masks.py -- scarf_female [scarf_male ...]"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import convex_hull_2d

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bodies
import generated_model as gm
import hairs
import make_models as mm
from generated_model import smooth

AROUND, HIGH = 144, 56


def measures(sex):
    points, tris = hairs.points_of("body_" + sex, ("Helm",))
    h = np.array(points)
    top = h[:, 2].max()
    skull = h[h[:, 2] > top - hairs.SKULL]
    middle = (np.percentile(skull[:, 1], 1) + np.percentile(skull[:, 1], 99)) / 2
    chin = h[(h[:, 1] > h[:, 1].max() - 0.05) & (abs(h[:, 0]) < 0.02), 2].min()
    return h, points, tris, top, middle, chin


def scarf(sex):
    """A dark cloth around the face, from the bridge of the nose to the neck. Its folds are turned from the cloth itself."""
    h, points, tris, top, middle, chin = measures(sex)
    angles = np.linspace(-math.pi, math.pi, AROUND, endpoint=False)
    front = smooth(0.0, 1.0, np.cos(angles))
    upper = chin + (top - chin) * (0.40 + 0.05 * np.maximum(np.cos(angles), 0) ** 6 - 0.10 * smooth(0.0, -1.0, np.cos(angles)))
    lower = np.full(AROUND, chin - 0.034)
    levels = np.linspace(chin - 0.042, upper.max() + 0.005, 40)
    ways = np.stack([np.sin(angles), np.cos(angles)], 1)
    hulls = []
    for z in levels:
        near = h[(abs(h[:, 2] - z) < 0.007) & (abs(h[:, 0]) < 0.098)][:, :2] - (0, middle)
        ring = near[convex_hull_2d([tuple(q) for q in near])]
        # how far the cloth, tight around the points, is in every direction
        after = np.roll(ring, -1, 0)
        far = np.zeros(AROUND)
        for a, b in zip(ring, after):
            edge = b - a
            cross = ways[:, 0] * edge[1] - ways[:, 1] * edge[0]
            with np.errstate(divide="ignore", invalid="ignore"):
                r = (a[0] * edge[1] - a[1] * edge[0]) / cross
                t = (a[0] * ways[:, 1] - a[1] * ways[:, 0]) / cross
            hit = (r > 0) & (t >= -1e-6) & (t <= 1 + 1e-6)
            far = np.where(hit, np.maximum(far, r), far)
        hulls.append(far)
    hulls = np.array(hulls)
    for i in range(len(levels) - 2, -1, -1):
        hulls[i] = np.maximum(hulls[i], hulls[i + 1] - 1.6 * (levels[1] - levels[0]))
    verts, faces = [], []
    for k in range(HIGH):
        s = k / (HIGH - 1)
        z = lower + (upper - lower) * s
        r = np.array([np.interp(z[i], levels, hulls[:, i]) for i in range(AROUND)])
        # folds that run around and sink to the front, tighter at the upper edge
        fold = np.sin(2 * math.pi * (s * 4.2 + 0.55 * np.cos(angles) + 0.12 * np.sin(3 * angles + 1.0)))
        fine = np.sin(2 * math.pi * (s * 9.0 - 0.8 * np.cos(angles + 0.6)) + 2.0)
        r = r + 0.0065 + (0.0032 * fold + 0.0012 * fine) * smooth(1.0, 0.86, s) + 0.002 * smooth(0.90, 0.97, s)
        verts += [(ways[i, 0] * r[i], middle + ways[i, 1] * r[i], z[i]) for i in range(AROUND)]
    for k in range(HIGH - 1):
        for i in range(AROUND):
            j = (i + 1) % AROUND
            faces.append((k * AROUND + i, k * AROUND + j, (k + 1) * AROUND + j, (k + 1) * AROUND + i))
    mesh = bpy.data.meshes.new("Mask")
    mesh.from_pydata(verts, [], faces)
    ob = bpy.data.objects.new("Mask", mesh)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    thick = ob.modifiers.new("Thick", "SOLIDIFY")
    thick.thickness = 0.003
    thick.offset = -1
    bpy.ops.object.modifier_apply(modifier="Thick")
    mesh.validate()
    normals_out(ob, middle)
    material = bpy.data.materials.new("cloth")
    material.use_nodes = True
    shader = next(n for n in material.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = (0.030, 0.027, 0.032, 1)
    shader.inputs["Roughness"].default_value = 0.95
    shader.inputs["Metallic"].default_value = 0.0
    mesh.materials.append(material)
    return ob


def normals_out(ob, middle):
    import bmesh
    mesh = bmesh.new()
    mesh.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
    mesh.to_mesh(ob.data)
    mesh.free()


# a hard mask from a file: turn that makes it face +Y, faces, its height as a share of the head, where its middle stays from the chin up
# (share of the head), how far it bends around the face, how far from the skin
HARD = {
    "bone": {"source": "mask_bone_v1", "turn": 90, "high": 0.66, "low": -0.05, "wide": 1.12, "gap": 0.003, "back": 0.018, "bright": 1.25, "tint": (0.76, (1.16, 1.02, 0.86))},
    "iron": {"source": "mask_iron_v1", "turn": 90, "high": 0.92, "low": -0.03, "wide": 1.0, "gap": 0.003, "back": 0.012, "bright": 1.4, "embers": 2.5, "crown": 0.80},
}


def hard(kind, sex):
    data = HARD[kind]
    h, points, tris, top, middle, chin = measures(sex)
    size = top - chin
    ob = gm.load(data["source"], data["turn"], size * data["high"], 14000, 1024, data["bright"])
    p = gm.coords(ob)
    p[:, 0] -= (p[:, 0].min() + p[:, 0].max()) / 2
    p[:, 0] *= data["wide"]
    p[:, 2] += chin + size * data["low"] - p[:, 2].min()
    skin = BVHTree.FromPolygons(points, tris)
    # the mask goes back as far as it can without the face coming through, seen from the front
    gaps = []
    for x in np.linspace(-0.055, 0.055, 15):
        for z in np.linspace(p[:, 2].min() + 0.01, p[:, 2].max() - 0.01, 15):
            mine = p[(abs(p[:, 0] - x) < 0.005) & (abs(p[:, 2] - z) < 0.005) & (p[:, 1] > np.percentile(p[:, 1], 30))]
            face = skin.ray_cast(Vector((x, 1.0, z)), Vector((0, -1, 0)))[0]
            if len(mine) and face is not None:
                gaps.append(face.y - mine[:, 1].min())
    p[:, 1] += np.percentile(gaps, 85) + data["gap"] - data["back"]
    p = hairs.lift(p, [skin], data["gap"], np.ones(len(p)))
    ob.data.vertices.foreach_set("co", p.ravel())
    if data.get("crown"):
        # the outer points of the crown would come out of the hair
        import bmesh
        mesh = bmesh.new()
        mesh.from_mesh(ob.data)
        tips = [f for f in mesh.faces if all(abs(v.co.x) > 0.042 and v.co.z > chin + size * data["crown"] for v in f.verts)]
        bmesh.ops.delete(mesh, geom=tips, context="FACES")
        mesh.to_mesh(ob.data)
        mesh.free()
    if "tint" in data:
        hairs.tint(ob, *data["tint"])
        bodies.dry(ob)
    if data.get("embers"):
        gm.add_embers(ob, data["embers"])
    return ob


def build(name):
    kind, sex = name.rsplit("_", 1)
    mm.reset()
    ob = scarf(sex) if kind == "scarf" else hard(kind, sex)
    p = gm.coords(ob)
    bodies.write(ob, p, {"head": np.ones(len(p))})
    ob.data.shade_smooth()
    ob.name = ob.data.name = "Mask"
    mm.rig(ob, joints=bodies.joints_of_hero(), cape={}, extra=mm.hero_skirt()[1])
    mm.export("mask_" + name, True)


if __name__ == "__main__":
    for item in sys.argv[sys.argv.index("--") + 1:]:
        build(item)
    print("MASKS DONE")
