# shot.py -- in.glb out.png turn views(az,el,cx,cy,cz,size;...)  Cycles, studio light, reflections
import bpy,sys,math,os
from mathutils import Vector
sys.path.insert(0,os.path.dirname(__file__)); from im import *
a=sys.argv[sys.argv.index("--")+1:]; src,out,turn=a[0],a[1],float(a[2]); views=[tuple(map(float,v.split(","))) for v in a[3].split(";")]
W,H=(int(x) for x in (a[4] if len(a)>4 else "700x1000").split("x"))
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src)
root=bpy.data.objects.new("root",None); sc=bpy.context.scene; sc.collection.objects.link(root)
for o in list(bpy.data.objects):
    if o.parent is None and o is not root: o.parent=root
root.rotation_euler[2]=math.radians(turn); bpy.context.view_layer.update()
sc.render.engine="CYCLES"; sc.cycles.samples=48; sc.cycles.use_denoising=True
try:
    p=bpy.context.preferences.addons["cycles"].preferences; p.compute_device_type="OPTIX"; p.get_devices()
    for d in p.devices: d.use=True
    sc.cycles.device="GPU"
except Exception as e: print(e)
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True; n=w.node_tree; b=next(x for x in n.nodes if x.type=="BACKGROUND")
g=n.nodes.new("ShaderNodeTexGradient"); t=n.nodes.new("ShaderNodeTexCoord"); mp=n.nodes.new("ShaderNodeMapping"); mp.inputs["Rotation"].default_value[1]=math.pi/2
r=n.nodes.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].color=(.10,.09,.085,1); r.color_ramp.elements[1].color=(1.1,1.12,1.2,1)
n.links.new(t.outputs["Generated"],mp.inputs[0]); n.links.new(mp.outputs[0],g.inputs[0]); n.links.new(g.outputs[0],r.inputs[0]); n.links.new(r.outputs[0],b.inputs[0]); b.inputs[1].default_value=.7
def area(p,e,s,c):
    l=bpy.data.lights.new("a","AREA"); l.energy=e; l.size=s; l.color=c; o=bpy.data.objects.new("a",l); sc.collection.objects.link(o); o.location=p; o.rotation_euler=(Vector((0,0,0))-Vector(p)).to_track_quat("-Z","Y").to_euler(); return o
rig=bpy.data.objects.new("rig",None); sc.collection.objects.link(rig)
for l in (area((-1.6,-2,1.6),45,.8,(1,.95,.88)),area((2.2,-1,.6),14,1.2,(.8,.88,1)),area((.6,2,1.6),40,.7,(1,1,1))): l.parent=rig
c=bpy.data.cameras.new("c"); c.type="ORTHO"; cam=bpy.data.objects.new("c",c); sc.collection.objects.link(cam); sc.camera=cam

for p_,e_,sx,sy in (((-2.6,-1.2,.3),30,.9,2.6),((2.4,-1.6,.3),22,.7,2.6),((0,-3.2,2.2),18,2.5,.8)):
    l=area(p_,e_,1,(1,1,1)); l.data.shape="RECTANGLE"; l.data.size=sx; l.data.size_y=sy; l.parent=rig
sc.view_settings.exposure=-0.5
sc.render.resolution_x,sc.render.resolution_y=W,H; sc.view_settings.view_transform="Standard"
L=[]
for k,v in enumerate(views):
    az,el,cx,cy,cz,size=v; az,el=math.radians(az),math.radians(el)
    d=Vector((math.sin(az)*math.cos(el),-math.cos(az)*math.cos(el),math.sin(el))); q=Vector((cx,cy,cz))
    cam.location=q+d*5; cam.rotation_euler=(-d).to_track_quat("-Z","Y").to_euler(); c.ortho_scale=size; rig.rotation_euler[2]=az
    f=os.path.join(os.path.dirname(__file__),"v%d.png"%k); sc.render.filepath=f; bpy.ops.render.render(write_still=True); L.append(load(f))
save(np.concatenate(L,1),out)
