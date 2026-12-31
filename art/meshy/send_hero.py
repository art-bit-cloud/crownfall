"""The body of the Guerreiro with open arms, in one piece, for Meshy to give it a skeleton.
blender -b --factory-startup --python art/meshy/send_hero.py -- hero.glb out.glb out.png"""
import sys, math, bpy, numpy as np
from mathutils import Matrix, Vector
src, out, png = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
arm.animation_data_clear()
for b in arm.pose.bones: b.matrix_basis = Matrix()
bpy.context.view_layer.update()
print("REST", {n: tuple(round(x, 2) for x in arm.matrix_world @ arm.data.bones[n].head_local) for n in ("hips", "head", "arm_r", "fore_r", "hand_r", "grip_r", "arm_l", "fore_l", "hand_l", "foot_r", "foot_l")})
for s in "rl":
    for a, b in (("arm_", "fore_"), ("fore_", "hand_")):
        p, q = arm.pose.bones[a + s], arm.pose.bones[b + s]
        way = (q.head - p.head)
        side = Vector((math.copysign(1, p.head.x), 0, 0))
        turn = way.rotation_difference(side).to_matrix().to_4x4()
        at = Matrix.Translation(p.head)
        p.matrix = at @ turn @ at.inverted() @ p.matrix
        bpy.context.view_layer.update()
dep = bpy.context.evaluated_depsgraph_get()
made = []
for o in [o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("Ico")]:
    m = bpy.data.meshes.new_from_object(o.evaluated_get(dep), preserve_all_data_layers=True, depsgraph=dep)
    n = bpy.data.objects.new("b_" + o.name, m); n.matrix_world = Matrix.Rotation(math.pi, 4, 'Z') @ o.matrix_world; made.append(n)
for o in [o for o in bpy.data.objects if o not in made]: bpy.data.objects.remove(o)
for n in made:
    bpy.context.scene.collection.objects.link(n); n.vertex_groups.clear(); n.select_set(True)
bpy.context.view_layer.objects.active = made[0]
bpy.ops.object.join()
b = bpy.context.object
v = np.array([b.matrix_world @ x.co for x in b.data.vertices]); print("SIZE", v.min(0), v.max(0), len(b.data.polygons))
for i in bpy.data.images:
    if i.size[0] > 1024: i.scale(1024, 1024)
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animations=False, export_image_format="JPEG")
s = bpy.context.scene; w = bpy.data.worlds.new("w"); s.world = w
c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(c); s.camera = c
c.data.type = "ORTHO"; c.data.ortho_scale = 2.3; c.location = (1.5, -8, 1.6); c.rotation_euler = (Vector((0, 0, 1)) - c.location).to_track_quat("-Z", "Y").to_euler()
s.render.engine = "BLENDER_WORKBENCH"; s.display.shading.color_type = "TEXTURE"
s.render.resolution_x = s.render.resolution_y = 700; s.render.filepath = png; bpy.ops.render.render(write_still=True)
