import cv2,numpy as np
S='/mnt/user-data/uploads/its-watching/art/floor13/'
def g(n,keep,tint,mean,contrast,lo=0):
    a=cv2.imread(S+n+'.png').astype(np.float32)/255; L=a@np.array([.114,.587,.299],np.float32); m=L.mean()
    # colour kept only as a whisper; grey tinted cool; darker, so she is the brightest thing
    k=np.clip((L-m)*contrast+mean,lo,1)
    out=k[...,None]*(1+ (a/np.maximum(L,.02)[...,None]-1)*keep)*np.array(tint[::-1],np.float32)
    out=np.clip(out*255+.5,0,255).astype(np.uint8); cv2.imwrite(f'{n}_grey.png',out); print(n,a.shape,round(float(m),3)); return cv2.imread(S+n+'.png'),out
r=[]
for x in (('wallpaper',.14,(.97,1,1.03),.30,.85,.03),('boards',.12,(.99,1,1.02),.215,.95,.02),('ceiling',.16,(.98,1,1.02),.27,.80,.03),('tiles',.2,(.98,1,1.02),.30,.85,.03)):
    a,b=g(*x); r.append(np.vstack([cv2.resize(a,(420,420),interpolation=3),cv2.resize(b,(420,420),interpolation=3)]))
cv2.imwrite('/tmp/g.jpg',np.hstack(r))
