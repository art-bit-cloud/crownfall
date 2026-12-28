"""Pictures of a pose of art/dornak.py with the tools in his hands and the anvil, to judge it before the export."""
import math
import os

import bpy
from mathutils import Matrix, Vector

V = Vector


def run(own, folder, wanted):
    rig, arm, at = own["rig"], own["arm"], own["AT"]
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=own["ARGS"][1])
    tool = [o for o in bpy.data.objects if o not in before]
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(own["HERE"], "..", "assets", "models", "map", "field.glb"))
    pieces = {}
    for o in [o for o in bpy.data.objects if o not in before]:
        if o.name in ("Anvil", "Stump", "Bands", "Tongs", "Billet"):
            pieces[o.name] = o
            o.parent = None
        else:
            bpy.data.objects.remove(o)
    holder = bpy.data.objects.new("holder", None)
    bpy.context.collection.objects.link(holder)
    for o in tool:
        if o.parent is None:
            o.parent = holder
    for name in ("Stump", "Bands"):
        pieces[name].matrix_world = Matrix.Translation((0, -1.14, 0))
    pieces["Anvil"].matrix_world = Matrix.Translation((0, -1.14, 0.52))
    scene = bpy.context.scene
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (0.5, 0.5, 0.55, 1)
    for energy, way in ((4, (50, 0, 30)), (3, (60, 0, 210))):
        sun = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN"))
        sun.data.energy = energy
        sun.rotation_euler = [math.radians(a) for a in way]
        scene.collection.objects.link(sun)
    eye = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    scene.collection.objects.link(eye)
    scene.camera = eye
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = scene.render.resolution_y = 640
    scene.render.engine = "BLENDER_EEVEE"
    number = 0
    for want in wanted.split(";"):
        clip, second, *view = want.split(":")
        made = own["pose_at"](clip, float(second))
        print("LOOK", want, rig.strain)
        rig.write(made)
        # rest place of the tools in the space of the body: along the fist
        tilt = Matrix.Rotation(math.radians(own["TILT"]), 4, "X")
        # glTF tool in Blender: handle along +Z, flat face at -X
        lie = Matrix(((0, -1, 0, 0), (0, 0, -1, 0), (1, 0, 0, 0), (0, 0, 0, 1)))
        holder.matrix_world = made["grip_r"] @ Matrix.Translation(at["grip_r"]) @ tilt @ lie
        ahead = Matrix.Rotation(math.pi, 4, "Z")
        pieces["Tongs"].matrix_world = made["grip_l"] @ Matrix.Translation(at["grip_l"] + V((0, -own["SLIDE"], 0))) @ ahead
        way = own["SPOT"] - own["LEFT_GRIP"]
        pieces["Billet"].matrix_world = Matrix.Translation(own["SPOT"] - V((0, 0, 0.012))) @ Matrix.Rotation(math.atan2(-way.x, way.y), 4, "Z")
        az, el, dist, x, y, z = [float(a) for a in view[0].split(",")]
        look = V((x, y, z))
        az, el = math.radians(az), math.radians(el)
        d = V((math.sin(az) * math.cos(el), math.cos(az) * math.cos(el), math.sin(el)))
        eye.location = look + d * dist
        eye.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(folder, "s_%d.png" % number)
        number += 1
        bpy.ops.render.render(write_still=True)
