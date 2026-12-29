import sys,os; S=os.path.dirname(__file__); sys.path.insert(0,S); from im import *
R="A:/Jogos/rpg-acao-chefes/art/bosses/ref/"; H=1400
def fit(p,h=H):
    i=bpy.data.images.load(p); w,k=i.size; i.scale(int(w*h/k),h); a=np.empty(i.size[0]*h*4,np.float32); i.pixels.foreach_get(a); return a.reshape(h,-1,4)[::-1]
for n,sheet in (("wax_bishop","s3.png"),("mirror_duelist","s1.png")):
    m=fit(S+"/"+sheet); w=m.shape[1]//4
    save(np.concatenate([fit(R+n+"_front.png"),m[:,:w],fit(R+n+"_back.png"),m[:,w:2*w]],1),S+"/"+n+"_ao_lado.png")
    save(m[:,2*w:],S+"/"+n+"_de_perto.png")
