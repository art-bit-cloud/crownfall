"""Pictures of the work: look.shots(folder, name, [(label, frame or None, azimuth, height, size)])"""
import math
import os

import bpy
from mathutils import Vector


def stage(res=(480, 480)):
    s = bpy.context.scene
    s.render.engine = "BLENDER_WORKBENCH"
    s.display.shading.light = "STUDIO"
    s.display.shading.color_type = "TEXTURE"
    s.display.shading.show_shadows = False
    s.display.shading.show_cavity = True
    s.display.render_aa = "5"
    s.view_settings.view_transform = "Standard"
    s.render.resolution_x, s.render.resolution_y = res
    s.render.image_settings.file_format = "PNG"
    if "eye" not in bpy.data.objects:
        cam = bpy.data.cameras.new("eye")
        ob = bpy.data.objects.new("eye", cam)
        s.collection.objects.link(ob)
        s.camera = ob
        cam.type = "ORTHO"
        cam.clip_start = .01
        bpy.ops.mesh.primitive_plane_add(size=12)
        floor = bpy.context.object
        floor.name = "floor"
        paint = bpy.data.materials.new("floor")
        paint.diffuse_color = (.25, .25, .27, 1)
        floor.data.materials.append(paint)
        # lines each half metre
        for i in range(-12, 13):
            for turn in (0, 1):
                bpy.ops.mesh.primitive_plane_add(size=1, location=(i * .5, 0, .001) if turn else (0, i * .5, .001))
                bpy.context.object.scale = (.008, 6, 1) if turn else (6, .008, 1)
                bpy.context.object.name = "line"


def shot(path, azimuth, size, middle=(0, 0, 1.4), high=8):
    """azimuth: 0 from the front, 90 from his right"""
    a, e = math.radians(azimuth), math.radians(high)
    way = Vector((math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)))
    eye = bpy.data.objects["eye"]
    eye.location = Vector(middle) + way * 12
    eye.rotation_euler = (-way).to_track_quat("-Z", "Y").to_euler()
    eye.data.ortho_scale = size
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
