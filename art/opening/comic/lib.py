import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter as G
F=lambda n,s:ImageFont.truetype(f'/home/claude/notes/f/{n}.ttf',int(s))
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
W,H=1536,910
def load(n,g=1.): return (lambda q:((q/255.)**g*255).astype(np.uint8) if g!=1 else q)(cv2.resize(cv2.imread(n)[:,:,::-1],(W,H),interpolation=cv2.INTER_CUBIC))
def noise(s,seed):
    r=np.random.default_rng(seed); n=G(r.standard_normal((H//4+8,W//4+8)),max(s/4,.6)); n/=n.std(); return cv2.resize(n,(W+32,H+32))[:H,:W]
Y,X=np.mgrid[0:H,0:W].astype(np.float32)
def comic(a,quiet=None,levels=(0,.07,.17,.32,.52,.76,1.0),line=1.0,cut=.17,seed=3):
    """A picture of our own corridor, as an ink drawing: few tones, black lines, dots."""
    b=a.astype(np.uint8)
    for _ in range(4): b=cv2.bilateralFilter(b,9,38,9)
    f=b.astype(np.float32)/255; v=f.max(2); lv=np.array(levels); q=np.zeros_like(v); idx=np.zeros(v.shape,int)
    vv=G(v,4)*.75+v*.25+.006*noise(30,seed)
    for i in range(len(lv)-1): m=vv>=lv[i]; idx[m]=i
    mids=np.array([0,.10,.25,.46,.72,1.0][:len(lv)-1]); q=mids[idx]
    out=f/np.maximum(v,.02)[...,None]*q[...,None]; g=out.mean(2,keepdims=True); out=(g+(out-g)*.92)
    # dots inside the darker half of each tone
    an=np.deg2rad(38); u=(X*np.cos(an)+Y*np.sin(an))/7.5; w=(-X*np.sin(an)+Y*np.cos(an))/7.5; dot=(np.cos(2*np.pi*u)+np.cos(2*np.pi*w))/4+.5
    lo=lv[idx]; hi=lv[np.minimum(idx+1,len(lv)-1)]; part=np.clip((v-lo)/np.maximum(hi-lo,.01),0,1); below=mids[np.maximum(idx-1,0)]
    d=sm(.0,.12,dot-(.30+.95*part))*(idx>=1); out=out*(1-d[...,None]*(1-(below/np.maximum(q,.05))[...,None])*.6)
    # ink lines, wobbling a little
    e=np.zeros((H,W),np.float32); 
    for c in range(3):
        k=G(f[...,c],1.1); gx,gy=cv2.Sobel(k,cv2.CV_32F,1,0),cv2.Sobel(k,cv2.CV_32F,0,1); m0=np.hypot(gx,gy); k2=G(f[...,c],3.6); m1=np.hypot(cv2.Sobel(k2,cv2.CV_32F,1,0),cv2.Sobel(k2,cv2.CV_32F,0,1)); e=np.maximum(e,m0/(k*.8+.16)*sm(1.25,1.8,m0/(m1+.004)))
    e=cv2.remap(e,X+1.3*noise(26,seed+1).astype(np.float32),Y+1.3*noise(26,seed+2).astype(np.float32),cv2.INTER_LINEAR)
    e=cv2.dilate((e>cut).astype(np.uint8),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(3,3))).astype(np.float32)
    if quiet: x0,y0,x1,y1=quiet; e[y0:y1,x0:x1]=0
    n,lab,st,_=cv2.connectedComponentsWithStats((e>0).astype(np.uint8),connectivity=8); keep=st[:,4]>110; keep[0]=False; e=G(keep[lab].astype(np.float32),.8)*line
    return np.clip(out*(1-e[...,None].clip(0,1)),0,1)*255
def paper(a,seed=9): 
    g=1+.035*noise(3,seed)+.03*noise(60,seed+1); return (a*g[...,None]+4).clip(0,255)
S=2
def mask(draw,soft=2.2):
    """Shapes drawn on a big sheet, melted together so limbs join like one body."""
    im=Image.new('L',(W*S,H*S)); draw(ImageDraw.Draw(im)); m=np.asarray(im,np.float32)/255; m=cv2.resize(m,(W,H),interpolation=cv2.INTER_AREA); m=G(m,soft); return sm(.38,.62,m)
def rod(d,p,q,r0,r1):
    p,q=np.array(p,float)*S,np.array(q,float)*S; r0*=S; r1*=S; v=q-p; L=max(np.hypot(*v),1e-3); n=np.array([-v[1],v[0]])/L
    d.polygon([tuple(p+n*r0),tuple(q+n*r1),tuple(q-n*r1),tuple(p-n*r0)],fill=255)
    for c,r in ((p,r0),(q,r1)): d.ellipse([*(c-r),*(c+r)],fill=255)
def blob(d,c,rx,ry): d.ellipse([(c[0]-rx)*S,(c[1]-ry)*S,(c[0]+rx)*S,(c[1]+ry)*S],fill=255)
def poly(d,pts): d.polygon([(x*S,y*S) for x,y in pts],fill=255)
def curve(pts,n=14):
    """A smooth line through the points."""
    p=np.array(pts,float); p=np.vstack([2*p[0]-p[1],p,2*p[-1]-p[-2]]); o=[]
    for i in range(1,len(p)-2):
        t=np.linspace(0,1,n,endpoint=False)[:,None]; a,b,c,e=p[i-1:i+3]; o.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-e)*t**2+(-a+3*b-3*c+e)*t**3))
    return [tuple(v) for v in np.vstack(o+[p[-2:-1]])]
def ink(a,m,rim=None,way=(6,-3),fill=(9,5,6)):
    """A dark figure, with the fire catching one edge of it."""
    o=a*(1-m[...,None])+np.array(fill)*m[...,None]
    if rim is not None:
        s=cv2.warpAffine(m.astype(np.float32),np.float32([[1,0,-way[0]],[0,1,-way[1]]]),(W,H)); e=(m*(1-s)).clip(0,1); e=e*sm(-.5,.5,noise(16,77)); o=o*(1-e[...,None])+np.array(rim)*e[...,None]
    return o
def tongue(d,x,b,w,k,s,lean):
    """One flame: round below, twisting to a point."""
    l=curve([(x,b+w*.30),(x-w*.62,b+w*.12),(x-w*.98,b-k*.16),(x-w*.72,b-k*.36),(x-w*.30+s*.5+lean*k*.35,b-k*.60),(x+s*.35+lean*k*.62,b-k*.80),(x+s*1.1+lean*k,b-k)])
    R=curve([(x+s*1.1+lean*k,b-k),(x+w*.30+s*.85+lean*k*.62,b-k*.74),(x+w*.62+s*.35+lean*k*.35,b-k*.52),(x+w*.98,b-k*.24),(x+w*.72,b+w*.06),(x,b+w*.30)]); poly(d,l+R)
def fire(a,x0,x1,base,h,n,seed,lean=0.,slope=0.):
    """slope: how much lower the right end of its foot is than the left."""
    r=np.random.default_rng(seed); T=[]
    for i in range(n): u=(i+.5+r.uniform(-.3,.3))/n; mid=1-.55*abs(2*u-1)**1.5; w=(x1-x0)/n*r.uniform(.72,1.15); T.append((x0+(x1-x0)*u,base+slope*(u-.5)+r.uniform(-5,9),w,h*mid*r.uniform(.6,1.12),r.choice([-1,1])*w*r.uniform(.3,.9)))
    for f,c,o in ((1.,(186,30,14),0),(.80,(236,96,18),1),(.58,(255,176,38),2),(.36,(255,238,172),3)):
        m=mask(lambda d:[tongue(d,x,b-(1-f)*w*.22,w*(.42+.58*f),k*f,s*f,lean) for x,b,w,k,s in T],1.1)
        if o==0:
            g=G(m,34); a=a*(1-.0)+g[...,None]*np.array((120,46,8)); k=cv2.dilate(m,np.ones((5,5))); a=a*(1-k[...,None])+np.array((24,7,4))*k[...,None]
        a=a*(1-m[...,None])+np.array(c)*m[...,None]
    return a
def smoke(a,pts,seed,tone=(26,16,16),edge=(120,48,22)):
    r=np.random.default_rng(seed)
    def dr(d):
        for x,y,s in pts:
            for _ in range(9): an=r.uniform(0,6.28); q=s*r.uniform(.3,.75); blob(d,(x+np.cos(an)*s*.7,y+np.sin(an)*s*.45),q,q*.85)
    m=mask(dr,1.5); s=cv2.warpAffine(m.astype(np.float32),np.float32([[1,0,0],[0,1,-7]]),(W,H)); e=(m*(1-s)).clip(0,1); a=a*(1-m[...,None])+np.array(tone)*m[...,None]; return a*(1-e[...,None])+np.array(edge)*e[...,None]
def out(a,n): Image.fromarray(a.clip(0,255).astype('uint8')).save(n+'.png')

def lift(a,g): return ((a/255.)**g)*255
def label(a,x,y,t,size,ang,col=(24,12,8)):
    q=Image.new('L',(400,200)); ImageDraw.Draw(q).text((200,100),t,font=F('special-elite',size),fill=255,anchor='mm'); q=np.asarray(q.rotate(-ang,Image.BICUBIC),float)/255; m=np.zeros((H,W)); m[y-100:y+100,x-200:x+200]=q[max(0,100-y)*0:,:]; return a*(1-m[...,None])+np.array(col)*m[...,None]
