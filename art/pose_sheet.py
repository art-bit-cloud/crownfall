"""Poses of the clips on one picture: a row for each clip, from the front side and from the other one.
blender -b --factory-startup --python art/pose_sheet.py -- model.glb out.png clip:frame,frame,... [clip:...] [view=35] [wide=3.0]"""
import math, sys, bpy, numpy as np
from mathutils import Vector
a=sys.argv[sys.argv.index("--")+1:]
opt=dict(w.split("=") for w in a[2:] if "=" in w); rows=[w for w in a[2:] if "=" not in w]
bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.render.fps=60
bpy.ops.import_scene.gltf(filepath=a[0])
arm=next(o for o in bpy.data.objects if o.type=="ARMATURE")
for o in bpy.data.objects:
    if o.name.startswith("Ico"): o.hide_render=True
w=bpy.data.worlds.new("w"); s.world=w; w.use_nodes=True
next(n for n in w.node_tree.nodes if n.type=="BACKGROUND").inputs[0].default_value=(.45,.47,.52,1)
for e,r in ((4,(50,0,150)),(4,(60,0,-40)),(2,(70,0,60))):
    l=bpy.data.objects.new("l",bpy.data.lights.new("l","SUN")); l.data.energy=e; l.rotation_euler=[math.radians(x) for x in r]; s.collection.objects.link(l)
bpy.ops.mesh.primitive_plane_add(size=30); g=bpy.context.object; m=bpy.data.materials.new("g"); m.diffuse_color=(.3,.3,.3,1); g.data.materials.append(m)
c=bpy.data.objects.new("c",bpy.data.cameras.new("c")); s.collection.objects.link(c); s.camera=c; c.data.type="ORTHO"; wide=float(opt.get("wide",2.6)); c.data.ortho_scale=wide
R=int(opt.get("size",300)); s.render.resolution_x=s.render.resolution_y=R; s.view_settings.view_transform="Standard"
views=[float(v) for v in opt.get("view","35").split(",")]
out=[]
for row in rows:
    clip,fr=row.split(":"); act=bpy.data.actions[clip]; arm.animation_data_create(); arm.animation_data.action=act; arm.animation_data.action_slot=act.slots[0]
    for v in views:
        line=[]
        for f in fr.split(","):
            s.frame_set(int(f)); d=math.radians(v); at=Vector((0,.25,wide*.42)); way=Vector((math.sin(d),math.cos(d),.12)).normalized()
            c.location=at+way*12; c.rotation_euler=(-way).to_track_quat("-Z","Y").to_euler()
            s.render.filepath=bpy.app.tempdir+"p.png"; bpy.ops.render.render(write_still=True)
            im=bpy.data.images.load(s.render.filepath,check_existing=False); p=np.empty(R*R*4,"f4"); im.pixels.foreach_get(p); bpy.data.images.remove(im); p=p.reshape(R,R,4); p[:, :2]=0; line.append(p)
        out.append(np.concatenate(line,1))
n=max(o.shape[1] for o in out); out=[np.pad(o,((0,0),(0,n-o.shape[1]),(0,0))) for o in out]
S=np.concatenate(out[::-1],0); S[...,3]=1; im=bpy.data.images.new("o",S.shape[1],S.shape[0]); im.pixels.foreach_set(S.ravel()); im.filepath_raw=a[1]; im.file_format="PNG"; im.save()
