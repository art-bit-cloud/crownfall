"""Pictures of a model as it came, to read the joints. blender -b --factory-startup --python art/look.py -- in.glb out.png [turn=180]
Four views with a grid each 0.1 of a body of 2 m."""
import math, sys, bpy, numpy as np
from mathutils import Matrix, Vector
a=sys.argv[sys.argv.index("--")+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
turn=float(a[2]) if len(a)>2 else 180
obs=[o for o in bpy.data.objects if o.type=="MESH"]
P=np.concatenate([np.array([(o.matrix_world@v.co)[:] for v in o.data.vertices]) for o in obs])
R=Matrix.Rotation(math.radians(turn),4,"Z")
P=P@np.array(R.to_3x3()).T; lo,hi=P.min(0),P.max(0); k=2/(hi[2]-lo[2])
M=Matrix.Scale(k,4)@Matrix.Translation((-(lo[0]+hi[0])/2,0,-lo[2]))@R
for o in obs: o.matrix_world=M@o.matrix_world
print("SIZE",(hi-lo)*k,"faces",sum(len(o.data.polygons) for o in obs),"y",lo[1]*k,hi[1]*k)
s=bpy.context.scene; w=bpy.data.worlds.new("w"); s.world=w; w.use_nodes=True
next(n for n in w.node_tree.nodes if n.type=="BACKGROUND").inputs[0].default_value=(.35,.36,.4,1)
for e,r in ((5,(50,0,30)),(5,(60,0,210)),(3,(70,0,120))):
    l=bpy.data.objects.new("l",bpy.data.lights.new("l","SUN")); l.data.energy=e; l.rotation_euler=[math.radians(x) for x in r]; s.collection.objects.link(l)
c=bpy.data.objects.new("c",bpy.data.cameras.new("c")); s.collection.objects.link(c); s.camera=c
c.data.type="ORTHO"; c.data.ortho_scale=2.2; s.render.resolution_x=900; s.render.resolution_y=1200
c.data.ortho_scale=2.2; s.view_settings.view_transform="Standard"
out=[]
for i,(d,q) in enumerate((((0,5,1),(90,0,180)),((5,0,1),(90,0,90)),((0,-5,1),(90,0,0)))):
    c.location=d; c.rotation_euler=[math.radians(x) for x in q]
    s.render.filepath=bpy.app.tempdir+"v%d.png"%i; bpy.ops.render.render(write_still=True)
    im=bpy.data.images.load(s.render.filepath); p=np.empty(len(im.pixels),"f4"); im.pixels.foreach_get(p); p=p.reshape(1200,900,4)
    ppm=1200/2.2
    for z in range(0,21):
        y=int(600+(z/10-1)*ppm)
        if 0<=y<1200: p[y,:,:3]=p[y,:,:3]*.6+np.array((1,.2,.2) if z%5==0 else (.2,.8,.2))*.4
    for x in range(-8,9):
        xx=int(450+x/10*ppm)
        if 0<=xx<900: p[:,xx,:3]=p[:,xx,:3]*.6+np.array((1,.2,.2) if x%5==0 else (.2,.8,.2))*.4
    out.append(p)
S=np.concatenate(out,1); im=bpy.data.images.new("o",S.shape[1],S.shape[0]); im.pixels.foreach_set(S.ravel()); im.filepath_raw=a[1]; im.file_format="PNG"; im.save()
