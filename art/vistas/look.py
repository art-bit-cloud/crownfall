"""Four sides of each model made in Tripo, to judge it: blender -b --factory-startup --python art/vistas/look.py -- out.png a.glb b.glb"""
import math, os, sys, tempfile
import bpy, numpy as np
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]; rows = []
for path in a[1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    ms = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    P = np.array([o.matrix_world @ v.co for o in ms for v in o.data.vertices]); lo, hi = P.min(0), P.max(0); mid = Vector((lo + hi) / 2); r = float(np.linalg.norm(hi - lo)) / 2
    print("SIZE", os.path.basename(path), np.round(hi - lo, 2), "tris", sum(len(o.data.polygons) for o in ms), "low", round(float(lo[2]), 3))
    s = bpy.context.scene; s.render.engine = "BLENDER_WORKBENCH"; s.display.shading.light = "STUDIO"; s.display.shading.color_type = "TEXTURE"; s.display.shading.show_cavity = True
    s.render.resolution_x = s.render.resolution_y = 480; s.view_settings.view_transform = "Standard"
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = r * 2.05; cam.data.clip_end = 100
    row = []
    for g in (0, 90, 180, 270):
        d = Vector((math.cos(math.radians(g)), math.sin(math.radians(g)), .3)).normalized(); cam.location = mid + d * r * 4; cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
        f = os.path.join(tempfile.gettempdir(), "look_%d.png" % g); s.render.filepath = f; bpy.ops.render.render(write_still=True)
        i = bpy.data.images.load(f, check_existing=False); x = np.empty(480 * 480 * 4, np.float32); i.pixels.foreach_get(x); row.append(x.reshape(480, 480, 4)[::-1])
    rows.append(np.concatenate(row, 1))
o = np.concatenate(rows, 0); i = bpy.data.images.new("o", o.shape[1], o.shape[0]); i.pixels.foreach_set(o[::-1].ravel()); i.filepath_raw = a[0]; i.file_format = "PNG"; i.save()
