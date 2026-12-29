import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as G, distance_transform_edt as D, zoom
def fbm(rng,h,w,s0,oct=5):
    o=np.zeros((h,w))
    for i in range(oct):
        s=max(s0/2**i,.6); n=G(rng.standard_normal((h,w)),s,mode='wrap'); o+=n/n.std()*.55**i
    return o/o.std()
def make(seed,w,h,tall):
    S=2; W,H=w*S,h*S; r=np.random.default_rng(seed)
    y,x=np.mgrid[0:H,0:W]; X=(x/W-.5)*2; Y=(y/H-.5)*2
    # torn strips: several long vertical lobes joined together
    f=np.full((H,W),-9.)
    for k in range(r.integers(3,6)):
        cx=r.uniform(-.38,.38); cy=r.uniform(-.25,.25); a=r.uniform(.24,.46); b=r.uniform(.4,.66); t=r.uniform(-.12,.12)
        u=(X-cx-t*Y)/a; v=(Y-cy)/b
        f=np.maximum(f,1-(np.abs(u)**2.6+np.abs(v)**2.4))
    f=G(f.clip(-1.5,1),6*S)
    ragged=f+.21*fbm(r,H,W,60*S,3)+.08*fbm(r,H,W,10*S,4)
    edgefall=np.minimum(1-np.abs(X),1-np.abs(Y)); ragged=np.minimum(ragged,(edgefall-.03)*5)
    hole=ragged>0
    lab=hole
    d=D(hole)/S; o=D(~hole)/S
    # paper lip: white-ish torn fibre, width varies
    lip=7+5*fbm(r,H,W,40*S,3); lip=lip.clip(1.5,20)
    fib=fbm(r,H,W,3*S,3)
    paper=hole&(d<lip+1.2*fib)
    grain=fbm(r,H,W,1.2*S,2); blot=fbm(r,H,W,70*S,4)
    pl=np.array([92,83,72.])[None,None]*(1+.10*blot+.05*grain)[...,None]
    # old glue streaks and leftover paper scraps
    glue=G(r.standard_normal((H,W)),(40*S,2.2*S)); glue/=glue.std(); pl*=(1+.05*glue)[...,None]
    scr=fbm(r,H,W,22*S,5)>1.75; sd=D(scr)/S
    pl=np.where(scr[...,None],np.array([124,104,78.])*(1+.06*grain)[...,None],pl)
    # cracks
    c=fbm(r,H,W,55*S,4); cr=np.exp(-(np.abs(c)/.022)**2)*(fbm(r,H,W,80*S,2)>.2); pl*=(1-.55*G(cr,.8*S))[...,None]
    # shade under the paper edge, stronger at the top
    sh=np.exp(-np.maximum(d-lip,0)/7); gy=np.gradient(G(hole.astype(float),6*S),axis=0); gy/=np.abs(gy).max()
    pl*=(1-.5*sh*(.65+.5*gy.clip(0,1)))[...,None]
    pa=np.array([150,126,94.])[None,None]*(1+.07*grain+.08*fib)[...,None]
    pa*=(.72+.28*(1-np.clip(d/lip,0,1)))[...,None]
    rgb=np.where(paper[...,None],pa,pl)
    al=np.where(hole,1.,0.); out=np.exp(-o/3.5)*.45*(~hole)   # soft dark line on the wall outside
    rgb=np.where(hole[...,None],rgb,np.array([24,17,12.])); al=np.maximum(al,out)
    im=Image.fromarray(np.dstack([rgb.clip(0,255),al*255]).astype('uint8'),'RGBA').resize((w,h),Image.LANCZOS)
    b=im.getchannel('A').point(lambda v:255 if v>90 else 0).getbbox(); return im.crop(b)
ims=[]
for i,(s,w,h) in enumerate([(3,512,720),(8,480,820),(14,640,640),(21,820,600),(29,512,720),(37,700,760)]):
    im=make(s,w,h,0); im.save(f'torn{i+1}.png'); ims.append(im); print(i+1,im.size)
c=Image.new('RGB',(sum(i.width for i in ims)+140,860),(84,50,28)); x=20
for i in ims: c.paste(i,(x,20),i); x+=i.width+20
c.resize((c.width//2,430)).save('sheet.png')
