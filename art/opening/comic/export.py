# the panels as separate pictures, cut to their slanted shapes, and where each goes on a 1920 by 1080 page
from film import *; import json, os
os.makedirs('up',exist_ok=True); pos={}
for n,it in dict(Building=A,Corridor=B,ClockTwelve=C12,ClockThirteen=C13,Fire=D,Running=E,Mother=M).items():
    a=it[0]; m=a[...,3]>2; ys=np.flatnonzero(m.any(1)); xs=np.flatnonzero(m.any(0)); x0,x1,y0,y1=xs[0]-1,xs[-1]+2,ys[0]-1,ys[-1]+2
    im=Image.fromarray(a[y0:y1,x0:x1].clip(0,255).astype('uint8'),'RGBA'); w,h=im.size; k=min(1,1024/max(w,h))
    # no dark fringe: colour under the clear corners is the edge's own cream
    q=np.asarray(im).copy(); q[q[...,3]==0,:3]=CREAM; im=Image.fromarray(q,'RGBA')
    if k<1: im=im.resize((round(w*k),round(h*k)),Image.LANCZOS)
    im.save(f'up/comic_{n}.png'); pos[n]=(int(x0),int(y0),int(w),int(h)); print(n,pos[n],im.size)
Image.open('p_advert.png').convert('RGB').resize((1024,607),Image.LANCZOS).save('up/comic_Poster.png'); json.dump(pos,open('pos.json','w')); print({n:(C12[2] if n=='c' else 0) for n in 'c'})
