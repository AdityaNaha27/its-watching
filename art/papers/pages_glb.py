"""The six readable papers as they lie in the hotel: one curled sheet each, wearing its own page."""
import sys,io,numpy as np,trimesh; from PIL import Image
sys.argv=['x']; src=open('papers.py').read(); i=src.index('def sheetmesh'); j=src.find('\ndef ',i+5); body=src[i:j if j>0 else None]
from kit import *
import re
body=body.replace('**2*.18','**2*.05')
exec(body[:body.index('return np.r_')]+body[body.index('return np.r_'):].split(chr(10))[0])
s=trimesh.Scene()
C={'LogPage':('log',3,[(1,1,.05)]),'LetterPage':('letter',8,[(-1,1,.04),(1,-1,.05)]),'ComplaintPage':('complaint',12,[(1,-1,.05)]),'RepairPage':('repair',17,[(-1,-1,.06),(1,1,.03)]),'HousekeepingPage':('housekeeping',23,[(1,1,.07)]),'NewspaperPage':('newspaper',29,[(-1,1,.06),(1,-1,.04)])}
for k,(n,(f,seed,curl)) in enumerate(C.items()):
    V,F,uv,_=sheetmesh(seed,curl)
    uv=np.stack([.03+.94*uv[:,0],.024+.952*uv[:,1]],1)
    im=Image.open(f'/home/claude/notes/{f}.png').convert('RGB').resize((1024,1024),Image.LANCZOS).point(lambda v:int(v*.93-11.5) if v>13 else 0); q=io.BytesIO(); im.save(q,'JPEG',quality=88); im=Image.open(q); im.load()
    m=trimesh.visual.material.PBRMaterial(name=n,baseColorTexture=im,metallicFactor=0.,roughnessFactor=.95,doubleSided=True); g=trimesh.Trimesh(V,F,process=False,visual=trimesh.visual.TextureVisuals(uv=uv,material=m)); T=np.eye(4); T[0,3]=k*1.2; s.add_geometry(g,node_name=n,geom_name=n,transform=T); print(n,len(F),g.bounds.round(3).tolist(),g.face_normals[:,1].mean().round(2))
b=s.export(file_type='glb'); open('/mnt/user-data/outputs/notes/Papers6.glb','wb').write(b); print(len(b))
