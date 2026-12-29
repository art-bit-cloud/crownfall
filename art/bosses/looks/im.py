import bpy,numpy as np
def load(p):
    i=bpy.data.images.load(p,check_existing=False); w,h=i.size
    a=np.empty(w*h*4,np.float32); i.pixels.foreach_get(a); return a.reshape(h,w,4)[::-1].copy()
def save(a,p,scale=1):
    h,w=a.shape[:2]; i=bpy.data.images.new("o",w,h,alpha=False); i.pixels.foreach_set(a[::-1].astype(np.float32).ravel())
    if scale!=1: i.scale(int(w*scale),int(h*scale))
    i.filepath_raw=p; i.file_format="PNG"; i.save()
