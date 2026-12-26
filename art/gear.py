"""Equipment of Crownfall. The pieces in art/gear stay as they came; the game uses the copies written here in assets/gear.
In a copy the weapon points forward with the edge down and the grip at the origin, as the old swords. Both hands of a pair share the paint.
Usage: blender --background --factory-startup --python art/gear.py -- [name ...]"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "assets", "gear")


def axes(x, y, z):
    """The matrix that sends each axis of the file to these ones."""
    return Matrix((x, y, z)).transposed().to_4x4()


# the edge is on the left of the picture (-X), or on the right (+X)
EDGE_LEFT = axes((0, 0, 1), (1, 0, 0), (0, 1, 0))
EDGE_RIGHT = axes((0, 0, -1), (-1, 0, 0), (0, 1, 0))
STAFF = axes((-1, 0, 0), (0, 0, 1), (0, 1, 0))
# glove: the fingers down, the lion to the outside, the thumb ahead
GLOVE_RIGHT = axes((0, -1, 0), (-1, 0, 0), (0, 0, -1))
GLOVE_LEFT = axes((0, 1, 0), (1, 0, 0), (0, 0, -1))

# name: ([(file, name in the game, turn)], least roughness)
WEAPONS = {
    "ruin": ([("Espada_Ruina_dos_Reis", "Right", EDGE_RIGHT)], 0.38),
    "katana": ([("Katana_Ninja_D", "Right", EDGE_LEFT), ("Katana_Ninja_E", "Left", EDGE_RIGHT)], 0.30),
    "scythe": ([("Foice_Ceifador_D", "Right", EDGE_LEFT), ("Foice_Ceifador_E", "Left", EDGE_RIGHT)], 0.38),
    "fists": ([("Manopla_Lutador_D", "Right", GLOVE_RIGHT), ("Manopla_Lutador_E", "Left", GLOVE_LEFT)], 0.38),
    "staff": ([("Cajado_Necromante", "Right", STAFF)], 0.40),
}
WINGS = {"wings_fallen": ("Asas_Anjo_Caido", 0.50), "wings_bone": ("Asas_Esqueleticas", 0.50), "wings_crystal": ("Asas_Cristal", 0.28)}


def load(file, name):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "gear", file + ".glb"))
    ob = next(o for o in bpy.data.objects if o not in before and o.type == "MESH")
    world = ob.matrix_world.copy()
    ob.parent = None
    ob.matrix_world = Matrix.Identity(4)
    ob.data.transform(world)
    ob.name = ob.data.name = name
    return ob


def outward(ob):
    """How much of the surface looks out, by the volume that the faces close. Negative: the faces are inside out."""
    ob.data.calc_loop_triangles()
    p = np.array([v.co for v in ob.data.vertices])
    t = np.array([t.vertices for t in ob.data.loop_triangles])
    return float((p[t[:, 0]] * np.cross(p[t[:, 1]], p[t[:, 2]])).sum() / 6)


def calm(material, least):
    """The metal of the pictures is rough enough not to shine as glass."""
    for node in material.node_tree.nodes:
        if node.type == "TEX_IMAGE" and node.image and node.image.name.endswith("_rm"):
            image = node.image
            p = np.empty(len(image.pixels), np.float32)
            image.pixels.foreach_get(p)
            p = p.reshape(-1, 4)
            before = float(p[:, 1].mean())
            p[:, 1] = least + (1 - least) * p[:, 1]
            image.pixels.foreach_set(p.ravel())
            image.pack()
            print("INFO %s roughness %.2f -> %.2f, metal %.2f" % (image.name, before, p[:, 1].mean(), p[:, 2].mean()))


def write(name, skins=False):
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_yup=True, export_animations=False, export_skins=skins)


def weapon(name, after={}):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts, least = WEAPONS[name]
    paint = None
    for file, part, turn in parts:
        ob = load(file, part)
        ob.data.transform(after.get(part, Matrix.Identity(4)) @ turn)
        if paint is None:
            paint = ob.data.materials[0]
            calm(paint, least)
        ob.data.materials[0] = paint
        print("INFO %s %s closes %.5f m3" % (name, part, outward(ob)))
    write(name)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def wings(name):
    """One bone opens each wing at the back and two more bend its points."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    file, least = WINGS[name]
    ob = load(file, "Wings")
    calm(ob.data.materials[0], least)
    print("INFO %s closes %.5f m3" % (name, outward(ob)))
    data = bpy.data.armatures.new("Rig")
    arm = bpy.data.objects.new("Rig", data)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    bones = [("root", None, (0, 0, 0))]
    for s, sign in (("r", 1), ("l", -1)):
        bones += [("wing_" + s, "root", (0.10 * sign, 0, 0)), ("high_" + s, "wing_" + s, (0.26 * sign, -0.05, 0.22)), ("low_" + s, "wing_" + s, (0.26 * sign, -0.05, -0.22))]
    for bone, parent, head in bones:
        b = data.edit_bones.new(bone)
        b.head = head
        b.tail = Vector(head) + Vector((0, 0, 0.12))
        b.parent = data.edit_bones[parent] if parent else None
    bpy.ops.object.mode_set(mode="OBJECT")
    p = np.array([v.co for v in ob.data.vertices])
    opened = smooth(0.07, 0.17, np.abs(p[:, 0]))
    high, low = smooth(0.10, 0.55, p[:, 2]), smooth(0.10, 0.60, -p[:, 2])
    shares = {"root": 1 - opened}
    for s, sign in (("r", 1), ("l", -1)):
        side = opened * (p[:, 0] * sign > 0)
        shares.update({"wing_" + s: side * (1 - high - low), "high_" + s: side * high, "low_" + s: side * low})
    for bone, share in shares.items():
        group = ob.vertex_groups.new(name=bone)
        for i in np.nonzero(share > 0.004)[0]:
            group.add([int(i)], float(share[i]), "REPLACE")
    ob.parent = arm
    ob.modifiers.new("Armature", "ARMATURE").object = arm
    write(name, True)


if __name__ == "__main__":
    names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for item in names or [*WEAPONS, *WINGS]:
        (weapon if item in WEAPONS else wings)(item)
