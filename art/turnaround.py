"""Fotografa um .glb de quatro lados: blender -b --factory-startup --python art/turnaround.py -- modelo.glb saida.png"""
import bpy,sys,math
from mathutils import Vector
src,out=sys.argv[sys.argv.index("--")+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ms=[o for o in bpy.data.objects if o.type=="MESH"]
pts=[o.matrix_world@Vector(c) for o in ms for c in o.bound_box]
lo=Vector(min(p[i] for p in pts) for i in range(3)); hi=Vector(max(p[i] for p in pts) for i in range(3)); H=hi.z-lo.z; c=(lo+hi)/2
print("SIZE",[round(v,2) for v in hi-lo])
piv=bpy.data.objects.new("piv",None); s=bpy.context.scene; s.collection.objects.link(piv)
roots=[o for o in bpy.data.objects if o.parent is None and o is not piv]
W=H*.92
for k in range(4):
    e=bpy.data.objects.new(f"v{k}",None); s.collection.objects.link(e); e.location=((k-1.5)*W,0,0); e.rotation_euler.z=math.radians((0,90,180,-90)[k])
    for m in ms:
        d=m.copy(); s.collection.objects.link(d); d.parent=e; d.matrix_parent_inverse.identity(); from_=m.matrix_world.copy(); from_.translation-=Vector((c.x,c.y,c.z)); d.matrix_basis=from_
for o in roots: o.hide_render=True
for m in ms: m.hide_render=True
cam=bpy.data.cameras.new("c"); cam.type="ORTHO"; cam.ortho_scale=4*W; co=bpy.data.objects.new("c",cam); s.collection.objects.link(co); co.location=(0,-8*H,0); co.rotation_euler=(math.pi/2,0,0); cam.clip_end=100*H; s.camera=co
for r,e in (((55,0,-35),3.2),((60,0,50),1.6),((70,0,180),1.2)):
    l=bpy.data.lights.new("s","SUN"); l.energy=e; o=bpy.data.objects.new("s",l); s.collection.objects.link(o); o.rotation_euler=[math.radians(a) for a in r]
w=bpy.data.worlds.new("w"); s.world=w; w.use_nodes=True
bg=next(n for n in w.node_tree.nodes if n.type=="BACKGROUND"); bg.inputs[0].default_value=(.35,.36,.38,1); bg.inputs[1].default_value=1
for e in ("BLENDER_EEVEE","BLENDER_EEVEE_NEXT"):
    try: s.render.engine=e; break
    except TypeError: pass
try: s.eevee.taa_render_samples=16
except Exception: pass
s.view_settings.view_transform="Standard"
s.render.resolution_x=2200; s.render.resolution_y=620; s.render.filepath=out; bpy.ops.render.render(write_still=True)
