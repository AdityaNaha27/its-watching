from kit import *; import sys
from PIL import ImageDraw,ImageFont,ImageFilter
from scipy.ndimage import gaussian_filter as G, zoom
import glob
SCR=[f for f in glob.glob('/usr/share/fonts/**/*.ttf',recursive=True)]
def fb(h,w,s,seed,o=5):
    r=np.random.default_rng(seed);z=np.zeros((h,w))
    for i in range(o): n=G(r.standard_normal((h,w)),max(s*.5**i,.6)); z+=n/n.std()*.55**i
    return z/z.std()
def page(seed,kind,W=384,H=528):
    r=np.random.default_rng(seed); ink=Image.new('L',(W,H)); d=ImageDraw.Draw(ink)
    if kind=='hand':   # joined scribble that reads as faded handwriting
        y=46
        while y<H-50:
            x=36+r.uniform(-4,6); end=W-34-r.uniform(0,40); 
            if r.random()<.12: y+=20; end*=.6
            while x<end:
                L=r.uniform(18,58); n=int(L/2.2); t=np.linspace(0,1,n*3); fr=L/7.5; px=x+t*L+2.2*np.sin(t*fr*6.28+1); py=y+r.uniform(-1,1)-3.6*np.sin(t*fr*6.28)*(1+.9*(np.sin(t*37*r.uniform(.6,1.3)+r.uniform(0,6))>.75))
                d.line(list(zip(px,py)),fill=int(r.uniform(130,210)),width=1); x+=L+r.uniform(7,13)
            y+=19
    elif kind=='type':
        d.line((40,54,W*.62,54),fill=220,width=7); y=84
        while y<H-46:
            x=40; end=W-38 if r.random()>.2 else W*r.uniform(.4,.8)
            while x<end: L=r.uniform(10,44); d.rectangle((x,y,min(x+L,W-36),y+4),fill=int(r.uniform(110,190))); x+=L+6
            y+=13 if r.random()>.12 else 26
    elif kind=='form':
        d.rectangle((36,36,W-36,H-36),outline=170,width=2); d.rectangle((36,36,W-36,72),outline=170,width=2); d.rectangle((52,49,220,58),fill=190)
        for k in range(9): y=110+k*42; d.rectangle((50,y,50+r.uniform(40,90),y+4),fill=170); d.line((150,y+8,W-52,y+8),fill=120); 
        for k in range(5): y=112+int(r.integers(0,9))*42; t=np.linspace(0,1,60); d.line(list(zip(158+t*r.uniform(70,150),y-5*np.sin(t*50))),fill=190,width=1)
    elif kind=='music':
        for s in range(6):
            y0=50+s*76
            for k in range(5): d.line((30,y0+k*8,W-30,y0+k*8),fill=150)
            x=50
            while x<W-44: y=y0+int(r.integers(-1,10))*4; d.ellipse((x,y-3,x+8,y+3),fill=220); d.line((x+8,y,x+8,y-24),fill=200); x+=r.uniform(16,34)
    ik=np.asarray(ink.filter(ImageFilter.GaussianBlur(.6)))/255.; fade=np.clip(.62+.25*fb(H,W,60,seed+1,3),.15,1); ik=ik*fade
    y,x=np.mgrid[0:H,0:W]; f=fb(H,W,60,seed+2); fi=fb(H,W,2,seed+3,3)
    ed=np.minimum(np.minimum(x,W-x),np.minimum(y,H-y)); c=np.array([196,178,140.])[None,None]*(1+.05*f+.025*fi)[...,None]; c*=(1-.38*np.exp(-ed/16.)*(.8+.4*f).clip(.3,1.5))[...,None]
    st=fb(H,W,85,seed+4,4); m=1/(1+np.exp(-(st-.95)*14)); rim=np.exp(-((st-.95)/.045)**2); c*=(1-.30*m[...,None]*np.array([.6,.9,1.3])); c*=(1-.28*rim[...,None]*np.array([.6,.9,1.2]))
    h=np.zeros((H,W))
    for a,p in ((x,W*.5),(y,H/3),(y,H*2/3)) if r.random()>.35 else ((y,H*.5),): e=np.exp(-((a-p+2*f)/1.6)**2); h-=2*e; c*=(1-.24*e)[...,None]; c+=(18*np.exp(-((a-p-3)/2.)**2))[...,None]
    P=r.uniform(0,1,(26,2))*[W,H]; dd=np.sort(np.stack([np.hypot(x-a,y-b) for a,b in P]),0); cr=np.exp(-((dd[1]-dd[0])/2.2)**2); h+=1.2*(dd[0]/60)+1.4*cr*(f>0); c*=(1-.07*cr)[...,None]
    c=c*(1-ik[...,None]*np.array([.70,.74,.72])); g=.10*G(h,1.); 
    gx,gy=np.gradient(G(h,.8),axis=1),np.gradient(G(h,.8),axis=0); l=np.sqrt(gx*gx+gy*gy+1); nm=np.stack([-gx/l,gy/l,1/l],-1)*.5+.5
    return Image.fromarray((c*.80).clip(0,255).astype('uint8')),Image.fromarray((nm*255).astype('uint8'))
def sheetmesh(seed,curl,nx=7,ny=9,W=.85,L=1.15):
    r=np.random.default_rng(seed); u,v=np.meshgrid(np.linspace(0,1,nx),np.linspace(0,1,ny)); x=(u-.5)*W; z=(v-.5)*L; y=np.zeros_like(x)+.006
    for cx,cz,a in curl: s=np.clip((cx*x/W*2+cz*z/L*2)-.55,0,None); y+=a*s**1.6; x=x-cx*s**2*.18; z=z-cz*s**2*.18
    y+=.012*np.sin(u*5+seed)*np.sin(v*4+seed*2)+.010; y-=y.min()-.006
    # nibbled edge
    for k in range(nx):
        for e,sg in ((0,1),(ny-1,-1)): z[e,k]+=sg*r.uniform(0,.028)
    for k in range(ny):
        for e,sg in ((0,1),(nx-1,-1)): x[k,e]+=sg*r.uniform(0,.022)
    V=np.stack([x,y,z],-1).reshape(-1,3); uv=np.stack([u,1-v],-1).reshape(-1,2); F=[]
    for j in range(ny-1):
        for i in range(nx-1): a=j*nx+i; F+=[(a,a+nx,a+nx+1),(a,a+nx+1,a+1)]
    F=np.array(F); n=vnormals(V,F); 
    if n[:,1].mean()<0: F=F[:,::-1]; n=-n
    # underside, a hair lower
    V2=V-n*.004; o=len(V); return np.r_[V,V2],np.r_[F,F[:,::-1]+o],np.r_[uv,uv],np.r_[n,-n]
SET=[('hand',[(1,1,.10)]),('type',[(-1,.6,.08),(1,-1,.05)]),('form',[(0,1.55,.16)]),('hand',[(1.5,0,.13),(-1,-1,.06)]),('music',[(1,-1,.12)]),('type',[(-1.5,0,.10),(1,1,.09)])]
if __name__=='__main__':
    out={};ims=[]
    for i,(k,cu) in enumerate(SET):
        c,n=page(100+i*17,k); ims.append(c); V,F,uv,N=sheetmesh(i+3,cu); out[f'Paper{i+1}']={'v':V,'f':F,'uv':uv[F],'n':N,'color':c,'normal':n,'rough':Image.new('L',c.size,238)}
    # glb() makes its shine picture from the colour's width, so give it squares
    for d in out.values(): d['color']=d['color'].resize((512,512),Image.LANCZOS); d['normal']=d['normal'].resize((512,512)); d['rough']=d['rough'].resize((512,512))
    glb(out,'/mnt/user-data/outputs/Papers.glb'); w=Image.new('RGB',(384*6,528)); [w.paste(c,(i*384,0)) for i,c in enumerate(ims)]; w.save('/tmp/pap.png')
