import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter as G, map_coordinates, distance_transform_edt as D
rng=np.random.default_rng(12); O='/mnt/user-data/outputs/surf/'
import os; os.makedirs(O,exist_ok=True)
def fbm(h,w,s0,oct=5,g=.55,rx=1,seed=None):
    r=np.random.default_rng(seed) if seed is not None else rng; o=np.zeros((h,w))
    for i in range(oct):
        s=max(s0*g**i,.6); n=G(r.standard_normal((h,w)),(s,s*rx),mode='wrap'); o+=n/n.std()*.55**i
    return o/o.std()
def normal(h,k): gx=(np.roll(h,-1,1)-np.roll(h,1,1))/2*k; gy=(np.roll(h,-1,0)-np.roll(h,1,0))/2*k; l=np.sqrt(gx*gx+gy*gy+1); return Image.fromarray(((np.stack([-gx/l,gy/l,1/l],-1)*.5+.5)*255).astype('uint8'))
img=lambda a:Image.fromarray(a.clip(0,255).astype('uint8'))
hx=lambda s:np.array([int(s[i:i+2],16) for i in(0,2,4)],float)
# ---- carved panel: one tile = one panel, 1024 = 3.1 studs
S=1024; y,x=np.mgrid[0:S,0:S]; u=np.abs(x-S/2); 
top,bot=120,S-215; cy=(top+bot)/2; hh=(bot-top)/2; hw=S/2-105
d=np.minimum(hw-u,hh-np.abs(y-cy))      # distance inside the opening
H=np.full((S,S),30.); 
def ramp(d,a,b): t=np.clip((d-a)/(b-a),0,1); return t*t*(3-2*t)
H+=7*np.exp(-((d+16)/9.)**2)            # bead round the frame
H-=34*ramp(d,0,22); H+=9*np.exp(-((d-34)/8.)**2); H+=25*ramp(d,62,128); H-=3*ramp(d,128,134)
st=np.abs(x-0); st=np.minimum(x,S-x); H-=5*np.exp(-(st/2.2)**2)  # joint between panels
rail=(np.abs(y-top+16+0)<0); 
def grain(vert,seed):
    r=np.random.default_rng(seed); n=r.standard_normal((S,S)); a=G(n,(60,1.6),mode='wrap'); b=G(r.standard_normal((S,S)),(140,9),mode='wrap'); a=a/a.std()*.6+b/b.std()*.7
    w=G(r.standard_normal((S,S)),90,mode='wrap'); w/=w.std(); a=map_coordinates(a,[y,(x+18*w)%S],order=1,mode='grid-wrap'); return a if vert else a.T
gv,gh=grain(1,1),grain(0,2); horiz=(d<0)&(u<S/2-88)
g=np.where(horiz,gh,gv); fine=G(rng.standard_normal((S,S)),(5,.7)); fine/=fine.std(); g=g*.8+.35*(fine if 1 else 0)
H+=.7*g
# wear, scratches, chips
wear=np.clip(fbm(S,S,120,5)*.8-.6,0,1); edge=np.clip((H-G(H,7))/5,0,1); scr=np.zeros((S,S)); im=Image.new('L',(S,S)); dr=ImageDraw.Draw(im)
for k in range(46):
    a,b=rng.uniform(0,S,2); L=rng.uniform(30,190); t=rng.normal(0,.35); dr.line([(a,b),(a+L*np.cos(t),b+L*np.sin(t))],fill=int(rng.uniform(60,200)),width=1)
scr=np.asarray(im.filter(ImageFilter.GaussianBlur(.7)))/255.; H-=2.2*scr
cav=np.clip((G(H,12)-H)/9,0,1)
base=hx('4a2817'); c=base[None,None]*(1+.24*g+.13*fbm(S,S,170,3))[...,None]
c=c*(1-.55*cav[...,None]); c=c+(hx('8a5c3a')-c)*(np.clip(.55*edge+.35*wear*edge+.10*wear+.4*scr,0,.8))[...,None]
low=np.clip((y-(S-330))/330,0,1)**1.6*(.75+.3*fbm(S,S,40,4)); c*=(1-.38*low.clip(0,1))[...,None]
drip=np.clip(fbm(S,S,60,4,rx=.12)-1.3,0,1); c*=(1-.35*drip)[...,None]
img(c).save(O+'panel.png'); normal(G(H,.7),.42).save(O+'panel_n.png'); img(np.repeat((118+60*cav+45*low+22*wear-20*edge)[...,None],3,-1)).convert('L').save(O+'panel_r.png')
# rotten grey version for floor 13
L=c.mean(-1); m=np.clip(fbm(S,S,110,6)*.6-.25,0,1); peel=ramp(fbm(S,S,24,6,rx=.35,seed=4)*(.8+.3*fbm(S,S,150,2,seed=8)),1.25,1.5); gr=(L*1.25+8)[...,None]*np.array([1.03,1.0,.96]); gr=gr*(1-.55*m[...,None]); gr=gr+(np.array([92,88,81.])*(1+.14*g)[...,None]-gr)*peel[...,None]*.75
crack=np.exp(-(np.abs(gv+.8*fbm(S,S,60,3))/.028)**2)*(fbm(S,S,90,2)>.3); gr*=(1-.6*crack)[...,None]
img(gr).save(O+'panel_old.png'); normal(G(H-2.5*peel-3*crack,.7),.42).save(O+'panel_old_n.png')
# ---- old metal with patchy rust, seamless, 6 studs
a=fbm(S,S,150,7,seed=21); b=fbm(S,S,45,6,seed=22); pit=fbm(S,S,7,4,seed=23); run=fbm(S,S,60,4,rx=.10,seed=24)
ru=a*.42+b*.62+.42*run+.12*pit; r1=ramp(ru,.15,.75); r2=ramp(ru,1.0,1.7)
bare=np.array([112,108,102.])*(1+.09*fbm(S,S,90,5,seed=25)+.05*pit)[...,None]; bare*=(1-.22*np.clip(run-.4,0,1))[...,None]
dark=np.array([66,46,36.])*(1+.16*b+.16*pit)[...,None]; mid=np.array([84,54,38.])*(1+.20*pit+.12*b)[...,None]
rim=np.exp(-((ru-.15)/.09)**2); c=bare+(dark-bare)*r1[...,None]; c=c+(mid-c)*(r2*(.35+.35*(pit>.2)))[...,None]; c*=(1-.28*rim)[...,None]
fl=ramp(fbm(S,S,16,4,seed=27)+ru*.4,1.9,2.1); c=c+(np.array([128,122,112.])-c)*(fl*.35)[...,None]
h=r1*(3+2.2*pit+1.6*fbm(S,S,14,3,seed=26))-2*fl
img(c*1.12).save(O+'metal.png'); normal(G(h,.8),.32).save(O+'metal_n.png'); img(np.repeat((150+85*r1)[...,None],3,-1)).convert('L').save(O+'metal_r.png')
w=Image.new('RGB',(512*4,1024)); 
t=Image.open(O+'panel.png').resize((512,512)); w.paste(t,(0,0)); w.paste(t,(512,0)); t=Image.open(O+'panel_old.png').resize((512,512)); w.paste(t,(1024,0)); w.paste(t,(1536,0)); t=Image.open(O+'metal.png').resize((512,512)); w.paste(t,(0,512)); w.paste(t,(512,512)); w.paste(Image.open(O+'panel_n.png').resize((512,512)),(1024,512)); w.paste(Image.open(O+'metal_n.png').resize((512,512)),(1536,512)); w.save('/tmp/surf.png')
