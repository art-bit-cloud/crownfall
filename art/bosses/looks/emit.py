# flat views of color / metal / rough
import bpy,sys,math,os
sys.path.insert(0,os.path.dirname(__file__)); from im import *
src,out,turn=sys.argv[-3:]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src); sc=bpy.context.scene
o=next(o for o in bpy.data.objects if o.type=="MESH"); r=bpy.data.objects.new("r",None); sc.collection.objects.link(r); o.parent=r; r.rotation_euler[2]=math.radians(float(turn))
m=o.data.materials[0]; n=m.node_tree; im={k:next(x for x in n.nodes if x.type=="TEX_IMAGE" and x.image and x.image.name.startswith(k)) for k in ("Color","ORM")}
outn=next(x for x in n.nodes if x.type=="OUTPUT_MATERIAL"); e=n.nodes.new("ShaderNodeEmission"); n.links.new(e.outputs[0],outn.inputs[0]); sp=n.nodes.new("ShaderNodeSeparateColor"); n.links.new(im["ORM"].outputs[0],sp.inputs[0])
sc.render.engine="CYCLES"; sc.cycles.samples=4; sc.view_settings.view_transform="Standard"; sc.render.resolution_x,sc.render.resolution_y=600,1000
c=bpy.data.cameras.new("c"); c.type="ORTHO"; c.ortho_scale=1.05; cam=bpy.data.objects.new("c",c); sc.collection.objects.link(cam); sc.camera=cam; L=[]
for az in (0,180):
    a=math.radians(az); cam.location=(5*math.sin(a),-5*math.cos(a),0); cam.rotation_euler=(math.pi/2,0,a)
    for s in (im["Color"].outputs[0],sp.outputs[2],sp.outputs[1]):
        n.links.new(s,e.inputs[0]); f=os.path.join(os.path.dirname(__file__),"e.png"); sc.render.filepath=f; bpy.ops.render.render(write_still=True); L.append(load(f))
save(np.concatenate(L,1),out)
