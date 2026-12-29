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
        holder.matrix_world = made["grip_r"] @ Matrix.Translation(at["grip_r"]) @ tilt @ Matrix.Translation((0, own["SLIP"], 0)) @ lie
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


def light(scene):
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (0.5, 0.5, 0.55, 1)
    for energy, way in ((4, (50, 0, 30)), (3, (60, 0, 210))):
        sun = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN"))
        sun.data.energy = energy
        sun.rotation_euler = [math.radians(a) for a in way]
        scene.collection.objects.link(sun)
    eye = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    eye.data.clip_start = 0.01
    scene.collection.objects.link(eye)
    scene.camera = eye
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = scene.render.resolution_y = 640
    scene.render.engine = "BLENDER_EEVEE"
    return eye


def stand(own, folder, wanted):
    """The same for a hero with the great sword, on a floor."""
    rig = own["rig"]
    for title, color, metal in (("glove", (0.06, 0.045, 0.035, 1), 0), ("plate", (0.25, 0.25, 0.27, 1), 1), ("trim", (0.5, 0.33, 0.12, 1), 1), ("palm", (0.10, 0.06, 0.045, 1), 0)):
        node = next(n for n in bpy.data.materials[title].node_tree.nodes if n.type == "BSDF_PRINCIPLED") if bpy.data.materials[title].node_tree else None
        if node is None:
            bpy.data.materials[title].use_nodes = True
            node = next(n for n in bpy.data.materials[title].node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        node.inputs["Base Color"].default_value = color
        node.inputs["Metallic"].default_value = metal
        node.inputs["Roughness"].default_value = 0.45
    blade = bpy.data.objects.new("blade", bpy.data.meshes.new("blade"))
    blade.hide_render = own["WHO"] != "warrior"
    import bmesh
    bm = bmesh.new()
    for size, at in (((0.12, 1.45, 0.025), (0, 0.98, 0)), ((0.5, 0.06, 0.05), (0, 0.24, 0)), ((0.035, 0.60, 0.035), (0, -0.05, 0)), ((0.07, 0.07, 0.07), (0, -0.40, 0))):
        # wide along the way of the guard
        bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(at) @ Matrix.Diagonal((size[2], size[1], size[0], 1)))
    bm.to_mesh(blade.data)
    bpy.context.collection.objects.link(blade)
    bpy.ops.mesh.primitive_plane_add(size=12)
    if own["arm"].animation_data:
        own["arm"].animation_data.action = None
    eye = light(bpy.context.scene)
    palm = [bone for bone in rig.order if bone == "hand_l"]
    number = 0
    for want in wanted.split(";"):
        second, view = want.split(":")
        made = own["pose_at"](float(second))
        print("LOOK", want, rig.strain)
        rig.write(made, None, ("hips", "grip_r"))
        blade.matrix_world = made["grip_r"] @ Matrix.Translation(rig.at["grip_r"])
        # the closed fist of the armor goes in the cuff
        for ob in own["suit"]:
            if "hand_l" in ob.vertex_groups and not ob.get("done"):
                ob["done"] = True
                group = ob.vertex_groups["hand_l"].index
                for v in ob.data.vertices:
                    share = sum(g.weight for g in v.groups if g.group == group)
                    v.co = v.co.lerp(rig.at["hand_l"], share)
        az, el, dist, x, y, z = [float(a) for a in view.split(",")]
        look = V((x, y, z))
        az, el = math.radians(az), math.radians(el)
        d = V((math.sin(az) * math.cos(el), math.cos(az) * math.cos(el), math.sin(el)))
        eye.location = look + d * dist
        eye.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        bpy.context.scene.render.filepath = os.path.join(folder, "s_%d.png" % number)
        number += 1
        bpy.ops.render.render(write_still=True)
