"""The third set: everything on floor 13 that was still made of blocks. Everything faces -z."""
from hotel import *
import phone as T
ROT=dict(lo='19130e',hi='45362a',wear='6f5f4d',gloss=.72,dust=.55)
rw=lambda ax=1,**k:wood(**{**ROT,**k},ax=ax)
def grime(h,amt=.10,rust='40281a'): return enamel(h,rust,amt,lambda P,N:(.7*np.clip((fbm(P*np.array([3,.45,3.]),1.4,5)-.08)*4,0,1)*(np.abs(N[:,1])<.6)+.5*np.clip(1-P[:,1]/.6,0,1)*.6,'4b3522'))
OLDBR=lambda:old_brass('6f5a34','241c12')
def cloth(h,st='4a3d2a',fold=.0):
    def f(P,N,A,ao): g=fbm(P,1.4,5); s=np.clip((fbm(P+7,.9,5)-.05)*3,0,1); c=srgb(h)*(1+.12*g+.05*noise(P,30.))[:,None]; c=c+(srgb(st)-c)*(.6*s)[:,None]; return c*(.24+.76*ao[:,None]),.0015*noise(P,34.),np.full(len(P),.96)
    return f
def B(k,size,mats,name,ao=.4,g=True): return {name:bake(k.P,size,mats,name,extra=ground() if g else None,ao_dist=ao)}
def ring_(cx,cy,r,z,m,k,rr=.03,n=20): k.ring((cx,cy,z),(0,0,1),r,rr,n,6,m)
# ---------- washing machine 2.8 x 3.3; its middle is at x 0, z 0, front at -1.12
def washer():
    k=R()
    def f(p):
        o=rbox(p,(0,1.72,.18),(1.38,1.56,1.28),.16); h=np.maximum(np.hypot(p[...,0],p[...,1]-1.70)-.93,p[...,2]-1.0); lip=np.maximum(np.abs(np.hypot(p[...,0],p[...,1]-1.70)-1.04)-.09,np.abs(p[...,2]+1.12)-.05); return np.maximum(np.minimum(o,lip),-h)
    k.sdf(f,(-1.55,.0,-1.35),(1.55,3.45,1.62),.062,2600,'white',.5)
    for x in (-1.1,1.1):
        for z in (-.8,1.1): k.rev((x,0,z),(0,1,0),[(0,0),(0,.13),(.06,.13),(.08,.08),(.22,.08)],10,'steel')
    k.bar((-1.22,2.88,-1.17),(1.22,3.18,-1.08),'steel',.03)
    for x,r in ((-.95,.10),(-.65,.10),(.85,.14)): k.rev((x,3.03,-1.16),(0,0,-1),[(0,r),(.03,r),(.05,r*.7),(.13,r*.6),(.14,0)],14,'dark')
    k.rev((.35,3.03,-1.16),(0,0,-1),[(0,.12),(.02,.12),(.03,.10),(.03,0)],16,'card')
    return B(k,1024,dict(white=grime('8d8674',.06),steel=rusty('6a6a62',.10),dark=dull('14120f',.5),card=dull('97896a',.6)),'WasherBody',.6)
def washdoor():   # its middle at 0
    k=R(); k.rev((0,0,.08),(0,0,-1),[(0,.80),(0,1.02),(.06,1.05),(.13,1.03),(.17,.95),(.16,.80),(.12,.76)],36,'steel'); k.rev((0,0,-.03),(0,0,-1),[(-.10,.78),(-.02,.77),(.05,.70),(.11,.50),(.14,.25),(.15,0)],28,'glass')
    k.bar((-1.12,-.35,-.08),(-.92,.35,.06),'steel',.03); k.tube([(.86,-.24,-.10),(.90,-.22,-.24),(.90,.22,-.24),(.86,.24,-.10)],.05,8,'dark')
    def glass(P,N,A,ao): g=fbm(P,2.2,5); s=np.clip((fbm(P+3,1.6,5)+.1)*2,0,1); c=srgb('14150f')*(1+.4*g)[:,None]; c=c+(srgb('4c4632')-c)*(.6*s)[:,None]; return c*(.5+.5*ao[:,None]),.0*g,np.clip(.12+.5*s,0,1)
    return B(k,512,dict(steel=rusty('7a7a72',-.02,.4),glass=glass,dark=dull('17130f',.5)),'WasherDoor',.2,False)
# ---------- old rounded refrigerator, 3.1 x 5.52 x 2.32, hollow
def fridge():
    k=R()
    def f(p): o=rbox(p,(0,2.86,.02),(1.54,2.64,1.13),.34); o=np.maximum(o,-(p[...,2]+1.08)); c=rbox(p,(0,2.86,-.35),(1.32,2.38,1.20),.16); return np.maximum(o,-c)
    k.sdf(f,(-1.7,.1,-1.3),(1.7,5.65,1.35),.072,2400,'white',.45)
    for x in (-1.15,1.15):
        for z in (-.75,.85): k.rev((x,0,z),(0,1,0),[(0,0),(0,.14),(.05,.16),(.12,.10),(.30,.12)],12,'steel')
    for i in range(12): x=-1.21+i*.22; k.tube([(x,2.88,-.95),(x,2.88,.80)],.022,5,'steel')
    for z in (-.95,.80): k.tube([(-1.30,2.88,z),(1.30,2.88,z)],.030,6,'steel')
    return B(k,1024,dict(white=grime('8b8672',.10),steel=rusty('6b6a60',.08)),'FridgeBody',.7)
def fridgedoor():   # middle at 0, 3 x 5.1
    k=R(); k.sdf(lambda p:np.maximum(rbox(p,(0,0,.10),(1.50,2.56,.34),.30),p[...,2]-.10),(-1.65,-2.7,-.36),(1.65,2.7,.22),.060,1100,'white',.5)
    q=rrect(1.40,2.45,.26,5); k.tube([(a,b,.09) for a,b in np.vstack([q,q[:1]])],.05,6,'dark',False)
    k.bar((.95,-.05,-.31),(1.25,.62,-.20),'steel',.05); k.swept([(1.10,.45,-.30),(1.10,.40,-.42),(1.06,.05,-.44),(1.04,-.45,-.40)],rrect(.075,.035,.03,2),'steel',(0,0,-1))
    for y in (-1.9,1.9): k.tube([(-1.42,y-.2,-.20),(-1.42,y+.2,-.20)],.06,8,'steel')
    k.bar((-.42,1.55,-.265),(.42,1.72,-.225),'steel',.03)
    return B(k,1024,dict(white=grime('8b8672',.10),steel=rusty('77766c',.0,.4),dark=dull('1a1712')),'FridgeDoor',.3,False)
# ---------- gas cooker 3.26 x 3.25 x 2.45, hollow oven
def cooker():
    k=R()
    def f(p): o=rbox(p,(0,1.72,.02),(1.61,1.36,1.19),.10); return np.maximum(o,-rbox(p,(0,1.98,-.35),(1.27,.92,1.20),.08))
    k.sdf(f,(-1.75,.2,-1.35),(1.75,3.25,1.35),.066,2000,'white',.45)
    for x in (-1.35,1.35):
        for z in (-.9,.95): k.sdf(lambda p,x=x,z=z:smin(cap(p,(x,.45,z),(x*1.03,.12,z*1.06),.13,.07),ell(p,(x*1.05,.06,z*1.08),(.13,.06,.13)),.06),(x*1.05-.25,-.02,z*1.08-.25),(x*1.05+.25,.6,z*1.08+.25),.035,90,'steel')
    k.slab(1.60,1.18,[(3.02,.0),(3.05,.04),(3.12,.04),(3.15,.0)],'steel',.10,3)
    for x in (-.78,.78):
        for z in (-.52,.52):
            k.rev((x,3.14,z),(0,1,0),[(0,.30),(.03,.30),(.05,.22),(.08,.22),(.10,.15),(.10,0)],16,'iron'); k.ring((x,3.22,z),(0,1,0),.42,.028,20,5,'iron')
            for i in range(4): a=PI/2*i+PI/4; k.tube([(x+.12*np.cos(a),3.25,z+.12*np.sin(a)),(x+.55*np.cos(a),3.24,z+.55*np.sin(a)),(x+.57*np.cos(a),3.14,z+.57*np.sin(a))],.025,5,'iron')
    k.bar((-1.55,3.1,1.10),(1.55,3.62,1.18),'white',.03)
    for i in range(5): x=-1.2+.6*i; k.rev((x,3.0,-1.16),(0,0,-1),[(0,.11),(.04,.11),(.06,.07),(.16,.06),(.17,0)],12,'dark')
    k.bar((-1.45,.42,-1.24),(1.45,.98,-1.14),'white',.04); k.tube([(-.5,.78,-1.24),(-.5,.78,-1.32),(.5,.78,-1.32),(.5,.78,-1.24)],.032,7,'steel')
    for i in range(11): x=-1.15+.23*i; k.tube([(x,1.12,-1.0),(x,1.12,.75)],.020,4,'steel')
    return B(k,1024,dict(white=grime('8a8470',.10),steel=rusty('626158',.10),iron=rusty('26241f',.08),dark=dull('16130f',.5)),'CookerBody',.6)
def cookdoor():
    k=R(); k.bar((-1.30,-.95,-.09),(1.30,.95,.09),'white',.06,3); q=rrect(.80,.45,.12,4)
    k.loft([np.c_[rrect(.86,.51,.14,4)[:,0],rrect(.86,.51,.14,4)[:,1]-.05,np.full(20,-.085)],np.c_[rrect(.86,.51,.14,4)[:,0],rrect(.86,.51,.14,4)[:,1]-.05,np.full(20,-.12)],np.c_[q[:,0],q[:,1]-.05,np.full(20,-.12)],np.c_[q[:,0],q[:,1]-.05,np.full(20,-.10)]],'steel',(0,0)); k.box((-.82,-.52,-.104),(.82,.42,-.09),'glass')
    k.tube([(-.95,.68,-.08),(-.95,.68,-.24),(.95,.68,-.24),(.95,.68,-.08)],.048,8,'steel')
    return B(k,512,dict(white=grime('8a8470',.10),steel=rusty('6f6e64',.0,.4),glass=dull('0e0d0a',.2,.6)),'CookerDoor',.2,False)
# ---------- cast iron range 4 x 3 x 2.4 with its pipe
def range_():
    k=R(); k.bar((-1.94,.42,-1.12),(1.94,3.02,1.14),'iron',.05,3); k.slab(2.0,1.2,[(3.0,-.02),(3.03,.03),(3.12,.03),(3.16,-.02)],'iron',.08,3); k.slab(1.98,1.17,[(.36,-.02),(.38,.02),(.46,.02),(.48,-.02)],'iron',.06)
    for sx in (-1,1):
        for sz in (-1,1): c=np.array([sx*1.75,0,sz*.98]); k.tube([c+[0,.42,0],c+[sx*.10,.26,sz*.08],c+[sx*.05,.12,sz*.04],c+[sx*.14,.03,sz*.12]],[.15,.11,.07,.09],8,'iron')
    def door(x0,x1,y0,y1):
        k.bar((x0,y0,-1.20),(x1,y1,-1.10),'iron',.04,2); g=.12; k.tube([(a,b,-1.20) for a,b in ((x0+g,y0+g),(x1-g,y0+g),(x1-g,y1-g),(x0+g,y1-g),(x0+g,y0+g))],.022,5,'iron',False)
        for y in (y0+.14,y1-.14): k.tube([(x0+.02,y-.09,-1.21),(x0+.02,y+.09,-1.21)],.045,7,'iron')
        k.tube([(x1-.12,(y0+y1)/2,-1.18),(x1-.12,(y0+y1)/2,-1.32),(x1-.34,(y0+y1)/2-.03,-1.34)],[.03,.03,.038],7,'steel')
    door(-1.80,.10,.62,2.35); door(.26,1.80,1.62,2.35); door(.26,1.80,.62,1.46)
    for i in range(6): k.tube([(.45+i*.20,.78,-1.215),(.45+i*.20,1.10,-1.215)],.028,5,'dark')
    k.tube([(-1.9,2.62,-1.15),(-1.9,2.62,-1.38),(1.9,2.62,-1.38),(1.9,2.62,-1.15)],.045,8,'steel')
    for x,z,r in ((-.95,-.05,.50),(.35,-.35,.36)): k.ring((x,3.16,z),(0,1,0),r,.022,22,5,'iron'); k.ring((x,3.16,z),(0,1,0),r*.55,.018,16,5,'iron')
    # pipe, with its joints
    k.rev((1.2,3.10,.70),(0,1,0),[(0,.46),(.10,.46),(.16,.36),(1.9,.35),(1.9,.40),(2.05,.40),(2.05,.35),(3.9,.35),(3.9,.40),(4.05,.40),(4.05,.35),(5.92,.35)],18,'pipe')
    # a pot left on it
    k.rev((-.95,3.18,-.05),(0,1,0),[(0,0),(0,.52),(.06,.58),(.66,.60),(.70,.64),(.74,.64),(.74,.58),(.70,.56),(.10,.52),(.10,0)],24,'pot')
    for s in (-1,1): k.tube([(-.95+s*.60,3.70,-.18),(-.95+s*.76,3.72,-.15),(-.95+s*.76,3.72,.05),(-.95+s*.60,3.70,.08)],.030,6,'pot')
    return B(k,1024,dict(iron=rusty('24221f',.02,.55,'5a5248'),steel=rusty('6a685e',.02,.45),dark=dull('080706'),pipe=rusty('37342e',.14),pot=grime('4b5552',.14)),'RangeStove',.5)
# ---------- upright piano 6.4 x 4.6 x 3, and its lid
def upiano():
    k=R(); w=3.2
    k.bar((-w+.08,.12,-.22),(w-.08,4.56,1.46),'v',.03); 
    for s in (-1,1): k.bar((min(s*w,s*(w-.18)),.0,-.34),(max(s*w,s*(w-.18)),4.58,1.50),'v',.03); a,b=sorted((s*w,s*(w-.20))); k.swept([(s*(w-.10),2.20,-.30),(s*(w-.10),2.20,-1.20),(s*(w-.10),2.30,-1.46)],rrect(.10,.22,.05,3),'v',(0,1,0)); k.bar((a,2.40,-1.30),(b,2.86,-.30),'v',.08,3)
    k.bar((-w+.15,2.10,-1.42),(w-.15,2.42,-.20),'h',.05,3); k.bar((-w+.2,2.42,-.42),(w-.2,3.05,-.18),'h',.04)
    panel(k,-2.9,-.06,3.12,4.42,-.20,'v','h',.20,.08); panel(k,.06,2.9,3.12,4.42,-.20,'v','h',.20,.08); panel(k,-2.9,2.9,.50,2.02,-.20,'v','h',.24,.08)
    k.swept([(x,3.22+0*x,-.40) for x in (-1.2,0,1.2)],[(-.03,-.02),(.10,-.02),(.10,.04),(.02,.10),(-.03,.40)],'h')
    # legs
    for x in (-2.8,2.8): k.rev((x,0,-1.20),(0,1,0),[(0,0),(0,.13),(.05,.15),(.12,.12),(.20,.10),(.28,.14),(.36,.14),(.42,.10),(.9,.13),(1.45,.17),(1.62,.13),(1.68,.10),(1.74,.17),(1.84,.18),(1.94,.14),(2.12,.17)],14,'v'); k.bar((x-.20,0,-1.36),(x+.20,.16,1.3),'h',.04)
    # keys: white ones, a few sunk or gone, and black ones
    r=np.random.default_rng(3); n=36; W=5.70/n
    for i in range(n):
        x=-2.85+i*W
        if i in (9,22,23): continue
        s=-.045 if i in (4,15,30) else r.uniform(-.008,.004); k.box((x+.006,2.42,-1.26),(x+W-.006,2.53+s,-.42),'ivory')
        if i%7 not in (2,6) and i<n-1 and i not in (12,27): k.bar((x+W-.045,2.50,-.92),(x+W+.045,2.605,-.43),'ebony',.012,1)
    for x in (-.35,.0,.35): k.tube([(x,.30,-.20),(x,.20,-.55),(x,.17,-.80)],[.035,.04,.07],7,'brass')
    for s in (-1,1): k.tube([(s*1.7,3.75,-.29),(s*1.7,3.70,-.50),(s*1.7,3.86,-.56)],[.035,.03,.05],7,'brass'); k.rev((s*1.7,3.75,-.28),(0,0,-1),[(0,.10),(.02,.09),(.03,.04)],12,'brass')
    iv=lambda P,N,A,ao:(srgb('9c8c68')*(1+.18*fbm(P,2.,5)+.2*noise(np.stack([np.floor((P[:,0]+2.85)/W)*3.7,0*ao,0*ao],1)))[:,None]*(.25+.75*ao[:,None]),0*ao,np.full(len(P),.42))
    return B(k,1024,dict(v=rw(gloss=.5),h=rw(0,gloss=.5),ivory=iv,ebony=dull('0e0c0b',.35),brass=OLDBR()),'OldPiano',.5)
def pianolid():
    k=R(); k.slab(3.24,.98,[(-.10,-.06),(-.08,-.01),(-.03,.0),(.05,.0),(.09,-.02),(.10,-.06)],'h',.06,3); 
    for x in (-2.2,2.2): k.tube([(x-.3,-.04,.99),(x+.3,-.04,.99)],.035,6,'brass')
    return B(k,512,dict(h=rw(0,gloss=.5),brass=OLDBR()),'PianoLid',.3,False)
# ---------- chimney piece: y 0 floor, the brick face is at z .39
def fireplace():
    k=R(); k.slab(3.62,.60,[(3.80,-.14),(3.84,-.10),(3.90,-.10),(3.94,-.03),(4.0,-.02),(4.04,.03),(4.12,.05),(4.17,.03),(4.18,.0)],'h',.05,3,at=(0,0,-.12))
    k.bar((-3.35,3.02,-.22),(3.35,3.82,.50),'h',.03); k.sdf(lambda p:np.maximum(smin(smin(ell(p,(0,3.42,-.22),(.55,.26,.12)),ell(p,(-.75,3.44,-.20),(.42,.16,.08)),.12),ell(p,(.75,3.44,-.20),(.42,.16,.08)),.12)+.03*np.sin(p[...,0]*14)*np.sin(p[...,1]*17),p[...,2]+.15),(-1.35,3.1,-.42),(1.35,3.75,-.10),.035,420,'v')
    for s in (-1,1):
        x=s*2.86; k.bar((x-.44,0,-.36),(x+.44,.42,.5),'v',.03); k.bar((x-.36,.40,-.24),(x+.36,3.04,.5),'v',.03); k.bar((x-.42,2.86,-.32),(x+.42,3.06,.5),'h',.03)
        for i in range(4): xx=x-.21+.14*i; k.tube([(xx,.58,-.245),(xx,2.72,-.245)],.045,6,'v')
    # iron insert, with an arched mouth
    def ins(p): x,y,z=p[...,0],p[...,1],p[...,2]; pl=np.maximum(np.maximum(np.abs(x)-2.46,np.maximum(-y,y-3.06)),np.abs(z-.22)-.08); r=np.minimum(np.maximum(np.abs(x)-1.45,y-1.45),np.hypot(x/1.45,(y-1.45)/.95)*1.0*1.1-1.1); hole=np.where(y<1.45,np.abs(x)-1.45,(np.hypot(x/1.45,(y-1.45)/.95)-1)*.95); lip=np.maximum(np.abs(hole-.07)-.06,np.abs(z-.14)-.09); return np.maximum(np.minimum(pl,np.maximum(lip,-y)),-np.maximum(hole,-y-9))
    k.sdf(ins,(-2.55,-.05,-.02),(2.55,3.15,.36),.05,900,'iron',.4)
    k.box((-1.6,0,.30),(1.6,2.5,.36),'soot')
    k.slab(2.35,.78,[(0,.0),(.02,.02),(.14,.02),(.17,-.01)],'stone',.04,2,at=(0,0,-.72))
    # grate, ash and burnt logs
    for i in range(9): x=-.95+i*.2375; k.tube([(x,.20,-.36),(x,.62,-.40),(x,.68,-.36)],.026,5,'iron')
    for y in (.32,.58): k.tube([(-1.02,y,-.38),(1.02,y,-.38)],.030,6,'iron')
    for s in (-1,1): k.tube([(s*1.02,.0,-.38),(s*1.02,.75,-.38)],.045,7,'iron'); k.rev((s*1.02,.74,-.38),(0,1,0),[(0,.05),(.05,.08),(.10,.05),(.12,0)],10,'iron')
    k.sdf(lambda p:np.maximum(p[...,1]-.34-.16*np.exp(-((p[...,0]/.9)**2))-.09*fbm(p,3.,3),np.maximum(np.abs(p[...,0])-1.3,np.maximum(np.abs(p[...,2]+.02)-.32,.10-p[...,1]))),(-1.4,.05,-.45),(1.4,.75,.4),.055,380,'ash')
    for a,b,r in (((-.8,.50,.05),(.75,.62,-.12),.13),((-.55,.66,-.15),(.5,.52,.16),.11)): k.tube([np.array(a)+(np.array(b)-np.array(a))*t+[0,.03*np.sin(t*9),0] for t in np.linspace(0,1,6)],[r*.8,r,r*.95,r*1.05,r*.9,r*.7],8,'char')
    return B(k,1024,dict(v=rw(gloss=.6),h=rw(0,gloss=.6),iron=rusty('201e1b',.02,.6,'4d463c'),soot=dull('070605',.98),stone=STONE('4a463e','6b6455'),ash=dull('4c473f',1.,.35,.01,12.),char=dull('0d0b0a',.95,.4,.008,18.)),'Fireplace',.5)
# ---------- longcase clock 2.2 x 7.4 x 1.5, hollow body, no door
def oldclock():
    k=R(); k.slab(1.08,.70,[(0,0),(.02,.03),(.26,.03),(.30,-.01),(.33,-.05)],'h',.04); k.bar((-1.0,.30,-.62),(1.0,1.10,.70),'v',.03); panel(k,-.86,.86,.42,1.0,-.60,'v','h',.14,.06); k.slab(1.05,.68,[(1.06,-.06),(1.10,.01),(1.18,.02),(1.24,-.04),(1.28,-.12)],'h',.04)
    for s in (-1,1): k.bar((min(s*.93,s*.78),1.2,-.56),(max(s*.93,s*.78),5.26,.62),'v',.02); k.rev((s*.86,1.30,-.56),(0,1,0),[(0,.05),(.05,.08),(.12,.08),(.16,.055),(3.70,.055),(3.74,.08),(3.82,.08),(3.88,.05)],10,'v')
    k.box((-.80,1.2,.52),(.80,5.26,.60),'in')
    k.slab(1.06,.70,[(5.16,-.14),(5.20,-.06),(5.26,.0),(5.32,.04),(5.38,.02)],'h',.04)
    # hood with a round window and an arched top
    def hood(p): x,y,z=p[...,0],p[...,1],p[...,2]; top=6.90+.42*np.cos(np.clip(x/1.02,-1,1)*PI/2); o=np.maximum(np.maximum(np.abs(x)-1.02,np.maximum(5.34-y,(y-top)*.85)),np.abs(z-.02)-.68); d=np.hypot(x,y-6.28); return np.maximum(o,-np.maximum(d-.76,z+.50))
    k.sdf(hood,(-1.12,5.25,-.78),(1.12,7.45,.80),.045,1500,'v',.5)
    n=21; t=np.linspace(-1,1,n); k.swept(np.c_[t*1.06,6.92+.42*np.cos(t*PI/2),np.full(n,.0)],[(-.76,-.02),(.76,-.02),(.80,.05),(.74,.10),(-.74,.10),(-.80,.05)],'h',(0,1,0))
    k.ring((0,6.28,-.66),(0,0,1),.78,.050,34,8,'brass'); k.rev((0,6.28,-.50),(0,0,-1),[(0,.74),(.02,.74),(.02,0)],34,'dial')
    for s in (-1,1): k.rev((s*.94,5.42,-.68),(0,1,0),[(0,.07),(.05,.08),(.10,.05),(1.30,.045),(1.34,.08),(1.42,.07),(1.44,.03)],10,'v')
    k.rev((0,7.42,-.0),(0,1,0),[(0,.10),(.03,.12),(.06,.05),(.10,.09),(.17,.10),(.24,.05),(.30,.015),(.31,0)],12,'brass')
    c=np.array([0,6.28,-.535])
    for a,l,w in ((-32,.60,.030),(-78,.42,.042)): q=math.radians(a); d=np.array([-math.sin(q),math.cos(q),0]); e=np.array([d[1],-d[0],0]); V=np.array([c-d*.12-e*w*.6,c-d*.12+e*w*.6,c+d*l*.7+e*w,c+d*l,c+d*l*.7-e*w]); F=np.array([(0,1,2),(0,2,4),(4,2,3)]); F=F if np.cross(V[1]-V[0],V[2]-V[0])[2]<0 else F[:,::-1]; k.add(V,F,'dark')
    k.rev(c+[0,0,.01],(0,0,-1),[(0,.045),(.03,.03),(.035,0)],10,'brass')
    def dial(P,N,A,ao):
        x,y=P[:,0],P[:,1]-6.28; r=np.hypot(x,y); a=np.degrees(np.arctan2(x,y)); g=fbm(P,2.4,5); c_=srgb('9a8b68')*(1+.16*g)[:,None]; h=np.abs(a/30-np.round(a/30))*30; m=np.abs(a/6-np.round(a/6))*6; ink=((r>.50)&(r<.66)&(h*r<1.2)&(fbm(P,4.,3)>-.30))|((np.abs(r-.70)<.007))|((r>.68)&(r<.72)&(m*r<.45)); c_=np.where(ink[:,None],srgb('1d1712'),c_); s=np.clip((fbm(P+5,1.6,5)-.08)*3,0,1); c_=c_+(srgb('43321f')-c_)*(.6*s)[:,None]; cr=np.clip(1-np.abs(fbm(P+2,1.3,4))*40,0,1); return c_*(1-.5*cr)[:,None]*(.35+.65*ao[:,None]),-.004*cr,np.full(len(P),.6)
    return B(k,1024,dict(v=rw(gloss=.6),h=rw(0,gloss=.6),**{'in':dull('0f0b08',.95)},brass=OLDBR(),dial=dial,dark=dull('0c0a09',.6)),'OldClockBody',.45)
def clockdoor():   # 1.6 x 3.9, middle at 0
    k=R(); panel(k,-.80,.80,-1.95,1.95,.07,'v','h',.20,.14,False); k.box((-.62,-1.77,-.03),(.62,1.77,.03),'v'); k.ring((0,.95,-.035),(0,0,1),.34,.035,24,6,'brass'); k.rev((0,.95,-.03),(0,0,-1),[(0,.32),(.02,.24),(.03,0)],20,'glass'); q=rrect(.38,1.05,.05,2); k.tube([(a,b-.62,-.035) for a,b in np.vstack([q,q[:1]])],.022,5,'h',False); knob(k,.68,.1,-.07,'brass',.9)
    return B(k,512,dict(v=rw(gloss=.6),h=rw(0,gloss=.6),brass=OLDBR(),glass=dull('10100c',.15,.6)),'OldClockDoor',.2,False)
# ---------- bookcase 7.2 x 8.46 x 1.7 (front -z) and a book
def bookcase():
    k=R(); w=3.6
    for s in (-1,1): k.bar((min(s*w,s*(w-.18)),0,-.76),(max(s*w,s*(w-.18)),8.46,.74),'v',.025); k.tube([(s*(w-.09),.6,-.77),(s*(w-.09),7.9,-.77)],.045,6,'v')
    for i,y in enumerate((.13,1.77,3.41,5.05,6.69,8.33)): t=np.linspace(-1,1,9); sg=.05*(i in (2,4)); k.swept([(a*(w-.12),y-sg*(1-a*a),0) for a in t],rrect(.075 if i<5 else .09,.72,.02,2)[:, ::-1],'h',(0,1,0))
    for i in range(6): x=-w+.15+i*1.155; k.box((x,.05,.70),(x+1.14,8.4,.76),'b')
    k.slab(w-.02,.78,[(8.36,-.04),(8.40,.02),(8.46,.04),(8.54,.12),(8.60,.12),(8.62,.08)],'h',.04,2,at=(0,0,-.02)); k.slab(w-.02,.78,[(0,.04),(.16,.04),(.20,.0)],'h',.04,2,at=(0,0,-.02))
    return B(k,1024,dict(v=rw(),h=rw(0),b=rw(lo='100c09',hi='2c2219')),'OldBookcase',.6,False)
def book():   # thick .28 along x, .95 tall, .70 deep; the back of the book at -z
    k=R(); a=np.linspace(-PI/2,PI/2,7); sp=[(.14*np.sin(t),-.29-.055*np.cos(t)) for t in a]; o=np.array(sp+[(.14,.35),(.118,.35),(.118,-.28),(-.118,-.28),(-.118,.35),(-.14,.35)]); 
    V=np.array([(x,y,z) for y in (-.475,.475) for x,z in o]); n=len(o); F=[]
    for j in range(n): p,q=j,(j+1)%n; F+=[(p,q,q+n),(p,q+n,p+n)]
    F=np.array(F); ar=sum(o[j][0]*o[(j+1)%n][1]-o[(j+1)%n][0]*o[j][1] for j in range(n)); g=np.cross(V[F[0,1]]-V[F[0,0]],V[F[0,2]]-V[F[0,0]]); out=np.array([o[1][1]-o[0][1],0,-(o[1][0]-o[0][0])])*np.sign(ar); F=F if g@out>0 else F[:,::-1]; k.add(V,F,'skin')
    for y,sg in ((-.475,-1),(.475,1)):   # ends of the boards
        for x0,x1 in ((-.14,-.118),(.118,.14)): q=np.array([(x0,y,-.29),(x1,y,-.29),(x1,y,.35),(x0,y,.35)]); f=np.array([(0,1,2),(0,2,3)]); g=np.cross(q[1]-q[0],q[2]-q[0]); k.add(q,f if g[1]*sg>0 else f[:,::-1],'skin')
        q=np.array([(x,y,z) for x,z in sp]+[(0,y,-.28)]); m=len(sp); f=np.array([(i,i+1,m) for i in range(m-1)]); g=np.cross(q[1]-q[0],q[m]-q[0]); k.add(q,f if g[1]*sg>0 else f[:,::-1],'skin')
    k.box((-.117,-.45,-.27),(.117,.45,.325),'page')
    for y in (-.33,-.18,.20,.33): k.loft([np.array([(x*1.07,y+d,z-.008-(.0 if e else .010)) for x,z in sp]+[(0,y+d,-.25)]) for d,e in ((-.014,1),(0,0),(.014,1))],'gold',(1,1))
    pg=lambda P,N,A,ao:(srgb('8d7c58')*(1+.10*fbm(P,3.,4)-.16*(np.sin(P[:,0]*330)>0)*(np.abs(N[:,0])<.5))[:,None]*(.35+.65*ao[:,None]),0*ao,np.full(len(P),.95)); return B(k,256,dict(skin=leather('9a8678'),page=pg,gold=dull('7a6236',.5)),'OldBook',.15,False)
def lbox():   # 1.7 x 1.2, middle at 0
    k=R(); k.bar((-.84,-.59,-.035),(.84,.59,.03),'metal',.02,1); q=rrect(.76,.50,.05,2); k.tube([(a,b,-.038) for a,b in np.vstack([q,q[:1]])],.016,4,'metal',False)
    k.loft([np.c_[rrect(.44,.075,.03,2)+[0,.20],np.full(12,-.034)],np.c_[rrect(.44,.075,.03,2)+[0,.20],np.full(12,-.058)],np.c_[rrect(.38,.04,.02,2)+[0,.20],np.full(12,-.058)],np.c_[rrect(.38,.04,.02,2)+[0,.20],np.full(12,-.04)]],'brass',(0,0)); k.box((-.38,.16,-.041),(.38,.24,-.036),'dark')
    k.bar((-.34,-.22,-.046),(.34,-.02,-.03),'brass',.008,1); k.box((-.29,-.18,-.050),(.29,-.06,-.045),'card'); k.rev((0,-.37,-.035),(0,0,-1),[(0,.06),(.015,.055),(.018,0)],10,'brass'); k.box((-.010,-.40,-.056),(.010,-.34,-.05),'dark')
    ink=lambda P,N,A,ao:(np.where(((np.abs(P[:,1]+.12)<.022)&(np.abs(P[:,0])<.2)&(np.sin(P[:,0]*60)>-.4))[:,None],srgb('1f1813'),srgb('8f8263')*(1+.2*fbm(P,3.,4))[:,None])*(.4+.6*ao[:,None]),0*ao,np.full(len(P),.85)); return B(k,512,dict(metal=rusty('4e4c42',.10,.5),brass=OLDBR(),dark=dull('060505'),card=ink),'LetterDoor',.1,False)
# ---------- rocking horse; the head is at -z, 4.1 high
def horse():
    k=R(); 
    def f(p):
        q=p.copy(); q[...,0]=np.abs(p[...,0]); o=smin(ell(p,(0,2.22,.72),(.46,.50,.62)),ell(p,(0,2.18,-.12),(.44,.50,.62)),.35); o=smin(o,cap(p,(0,2.35,-.42),(0,3.35,-1.02),.36,.23),.18); o=smin(o,ell(p,(0,3.56,-1.22),(.21,.25,.36),rot('x',-24)),.14); o=smin(o,cap(p,(0,3.44,-1.42),(0,3.18,-1.86),.17,.125),.10); o=smin(o,cap(q,(.11,3.76,-1.04),(.14,3.98,-1.02),.06,.018),.04)
        for a,b,c in (((.24,2.05,-.42),(.44,1.20,-.90),(.52,.42,-.62)),((.24,2.05,.92),(.44,1.20,1.10),(.52,.42,1.42))): o=smin(o,cap(q,a,b,.19,.115),.10); o=smin(o,cap(q,b,c,.11,.085),.04)
        return o
    k.sdf(f,(-.75,.28,-2.1),(.75,4.05,1.75),.048,3000,'paint',.5)
    for s in (-1,1):
        z=np.linspace(-2.1,2.4,15); k.swept(np.c_[np.full(15,s*.60),.10+.085*(z-.2)**2*.9,z],rrect(.075,.12,.03,2),'wood'); k.rev((s*.17,3.62,-1.36),(s,0,-.25),[(0,.045),(.02,.04),(.035,0)],10,'eye')
    for z in (-1.1,1.6): k.bar((-.62,.20+.07*(z-.2)**2,z-.10),(.62,.32+.07*(z-.2)**2,z+.10),'wood',.02)
    k.sdf(lambda p:np.maximum(np.abs(np.hypot(p[...,0]/.50,(p[...,1]-2.24)/.56)-1.03)*.5-.035,np.maximum(np.abs(p[...,2]-.30)-.42+.12*np.clip((2.4-p[...,1]),0,1),2.05-p[...,1])),(-.7,1.9,-.25),(.7,2.95,.85),.045,420,'saddle')
    r=np.random.default_rng(4)
    for i in range(17):
        t=i/16; c=np.array([0,2.50+1.12*t,-.14-.80*t]); q=(-1)**i; e=r.uniform(.8,1.15); k.tube([c-[q*.05,0,0],c+[q*.15,.0,.03],c+[q*.27*e*(1.25-.4*t),-.20*e,.02],c+[q*.30*e*(1.2-.4*t),-.46*e,-.02]],[.075,.085,.06,.012],5,'hair')
    k.tube([(0,2.35,1.30),(0,2.42,1.52),(.04,2.05,1.72),(.08,1.45,1.74),(.02,1.15,1.68)],[.06,.10,.12,.09,.02],7,'hair')
    k.tube([(.20,3.40,-1.62),(.36,3.0,-1.1),(.44,2.7,-.55),(.0,2.86,-.12),(-.44,2.7,-.55),(-.36,3.0,-1.1),(-.20,3.40,-1.62)],.020,4,'saddle')
    def paint(P,N,A,ao): g=fbm(P,2.,5); c=srgb('8e8370')*(1+.12*g)[:,None]; sp=np.clip((fbm(P+3,1.9,4)-.16)*8,0,1); c=c+(srgb('3b352d')-c)*(.75*sp)[:,None]; ch=np.clip((fbm(P+9,4.,5)-.10)*7,0,1); c=c+(srgb('4a3625')*(1+.3*g)[:,None]-c)*ch[:,None]; return c*(.24+.76*ao[:,None]),-.004*ch,.45+.4*ch
    return B(k,1024,dict(paint=paint,wood=rw(2),eye=dull('0b0a0a',.15),saddle=leather('3d1712'),hair=dull('2b241d',.98,.4,.004,26.)),'RockingHorse',.4)
def toyblock():   # 1 x 1 x 1, middle at 0; coloured by whoever places it
    k=R(); k.bar((-.5,-.5,-.5),(.5,.5,.5),'b',.045,2)
    def b(P,N,A,ao):
        i=np.abs(N).argmax(1); o=np.array([[1,2],[0,2],[0,1]])[i]; u=P[np.arange(len(P)),o[:,0]]; v=P[np.arange(len(P)),o[:,1]]; m=np.maximum(np.abs(u),np.abs(v)); r=np.hypot(u,v); sg=np.sign(P[np.arange(len(P)),i]); s=np.where(i==0,np.where(sg>0,np.abs(r-.20)<.045,(np.abs(u)<.045)&(np.abs(v)<.25)|(np.abs(v)<.045)&(np.abs(u)<.25)),np.where(i==1,np.where(sg>0,(np.abs(np.abs(u)*1.7+v-.12)<.07)&(v>-.22)|(np.abs(v+.2)<.04)&(np.abs(u)<.25),m<.2),np.where(sg>0,(np.abs(np.abs(u)+np.abs(v)-.26)<.05),(np.abs(u+v)<.06)&(m<.24)|(np.abs(u-v)<.06)&(m<.24)))); fr=np.abs(m-.38)<.025; w=np.clip(fbm(P,5.,4)*1.6+.75,0,1); c=np.tile(srgb('b0a58f'),(len(P),1))*(1+.12*fbm(P,3.,4))[:,None]; ink=(s|fr)&(w>.35); c=np.where(ink[:,None],c*.35,c); e=np.clip((m-.45)*20,0,1)*np.clip(fbm(P+2,4.,4)*3+.5,0,1); c=c+(srgb('6a5236')-c)*(.8*e)[:,None]; return c*(.35+.65*ao[:,None]),-.006*(s|fr),np.full(len(P),.75)
    return B(k,256,dict(b=b),'ToyBlock',.2,False)
# ---------- painter's easel, and a stretched canvas
def easel():   # y 0 floor; the canvas stands at z -.81, y 4.04
    k=R(); 
    for s in (-1,1): k.swept([(s*1.30,.02,-.88),(s*.48,5.94,-.88)],rrect(.075,.095,.02,2),'v',(0,0,1))
    k.swept([(0,.02,1.36),(0,5.5,-.96)],rrect(.075,.095,.02,2),'v',(1,0,0)); k.bar((-1.40,2.30,-1.40),(1.40,2.40,-.86),'h',.025); k.bar((-1.40,2.38,-1.42),(1.40,2.50,-1.36),'h',.02); k.bar((-1.18,1.15,-.96),(1.18,1.35,-.82),'h',.025); k.bar((-.85,3.9,-.80),(.85,4.05,-.70),'h',.02)
    k.bar((-.16,5.50,-1.06),(.16,5.86,-.80),'v',.03); k.rev((0,5.55,-.80),(0,0,1),[(0,.03),(.20,.03),(.20,.09),(.24,.09),(.25,0)],10,'brass'); k.tube([(-.8,2.52,-1.26),(.1,2.53,-1.20)],[.025,.018],6,'v'); k.tube([(.35,2.52,-1.15),(1.1,2.53,-1.25)],[.022,.016],6,'v')
    return B(k,512,dict(v=rw(),h=rw(0),brass=OLDBR()),'Easel',.4)
def canvas():   # 2.8 x 3.2 x .14, middle at 0
    k=R(); k.sdf(lambda p:rbox(p,(0,0,-.025),(1.40,1.60,.045),.03)+.010*np.exp(-((p[...,0]/.9)**2+(p[...,1]/1.1)**2)),(-1.46,-1.66,-.12),(1.46,1.66,.06),.045,340,'art',.3)
    for s in (-1,1): k.bar((s*1.28-.10,-1.58,-.0),(s*1.28+.10,1.58,.075),'v',.01,1); k.bar((-1.38,s*1.48-.10,.0),(1.38,s*1.48+.10,.07),'h',.01,1)
    k.bar((-1.3,-.08,.01),(1.3,.08,.065),'h',.01,1)
    def art(P,N,A,ao):   # a landscape somebody has scrubbed out
        x,y=P[:,0],P[:,1]; g=fbm(P*np.array([1,1.6,1]),1.3,5); hz=y+.35+.18*np.sin(x*1.7)+.10*g; c=np.where((hz>0)[:,None],srgb('6b665a')*(1+.25*g)[:,None],srgb('342e24')*(1+.45*g)[:,None]); t=np.zeros(len(P))
        for cx,h in ((-.85,.9),(-.45,1.25),(.75,1.05)): t=np.maximum(t,((np.abs(x-cx+.05*np.sin(y*6))<.035)|(np.hypot((x-cx)/.28,(y-h+.55)/.38)<1+.7*fbm(P,5.,3)))*(y>-.5)*(y<h))
        c=c+(srgb('1a1713')-c)*(t*.8)[:,None]; sc=np.clip((fbm(np.stack([x*.7+y*.5,y*.4-x*.5,0*x],1)*3+4,1.4,5)-.02)*4,0,1)*np.exp(-((x-.15)**2+(y-.25)**2)/.9); c=c+(srgb('8c8067')-c)*(.85*sc)[:,None]; m=np.clip((fbm(P+8,1.2,5)-.12)*3,0,1); c=c+(srgb('3a3322')-c)*(.6*m)[:,None]; front=(N[:,2]<-.4); c=np.where(front[:,None],c,srgb('7d7259')*(1+.15*g)[:,None]); return c*(.35+.65*ao[:,None]),.0025*g+.001*noise(P,40.),.75+0*g
    return B(k,512,dict(art=art,v=rw(),h=rw(0)),'OldCanvas',.2,False)
# ---------- birdcage, middle at 0, 1.7 x 2.26, and the cloth over it
def cage():
    k=R(); k.rev((0,-1.13,0),(0,1,0),[(0,.80),(.02,.84),(.14,.84),(.17,.80),(.17,0)],28,'metal'); k.rev((0,-1.13,0),(0,1,0),[(0,0),(0,.80)],28,'metal')
    n=24; h=lambda u:(np.where(u<.62,.79,.79*np.sqrt(np.clip(1-((u-.62)/.38)**2,0,1))),-.96+1.98*u)
    for i in range(n): a=2*PI*i/n; u=np.linspace(0,1,9)**.9; r,y=h(u); k.tube(np.c_[r*np.cos(a),y,r*np.sin(a)],.013,4,'metal',False)
    for y in (-.55,.0,.27): k.ring((0,y,0),(0,1,0),.79,.018,28,5,'metal')
    k.rev((0,.98,0),(0,1,0),[(0,.10),(.05,.09),(.07,.03),(.09,.03)],10,'metal'); k.ring((0,1.10,0),(1,0,0),.06,.015,12,5,'metal'); k.tube([(-.30,.15,0),(.30,.15,0)],.022,5,'wood'); 
    for s in (-1,1): k.tube([(s*.30,.15,0),(s*.20,.85,0)],.008,4,'metal')
    k.sdf(lambda p:np.maximum(p[...,1]+.93-.05*fbm(p,4.,3),np.hypot(p[...,0],p[...,2])-.78),(-.85,-1.0,-.85),(.85,-.80,.85),.05,160,'straw')
    return B(k,512,dict(metal=old_brass('6b5732','2a2015'),wood=rw(),straw=dull('5b4c2f',1.,.4,.01,14.)),'BirdcageOld',.3,False)
def drape(name,W,H,D,rx,mat,folds=11,seed=2,flare=.16,round_=2.6,tris=1500,h=.055):
    """a cloth thrown over something, middle at 0"""
    def f(p):
        x,y,z=p[...,0],p[...,1],p[...,2]; a=np.arctan2(z/D,x/W); u=np.clip((H-y)/(2*H),0,1); g=flare*(u-.35)+.5*flare*np.sin(a*folds+seed+1.3*np.sin(a*2+seed))*np.clip(u*1.5-.25,0,1)+.03*noise(p+seed,1.7); w,d=W-flare*.55+g,D-flare*.55+g; r=(np.abs(x/w)**round_+np.abs(z/d)**round_)**(1/round_)-1; t=y-H+.10*(np.abs(x)/W)**3+.10*(np.abs(z)/D)**3+rx*np.clip(r+1,0,1)**4; return -smin(-r*np.minimum(w,d)*.8,-t,.16)
    def o(p): return np.maximum(f(p),-H+.03*np.sin(np.arctan2(p[...,2],p[...,0])*7)-p[...,1])
    k=R(); k.sdf(o,(-W-.25,-H-.08,-D-.25),(W+.25,H+.12,D+.25),h,tris,'c',.5); return B(k,1024 if W>1.2 else 512,dict(c=mat),name,.4,False)
# ---------- trunk 3.46 x 1.7 x 2.06, open at the top, and its lid
def trunk():
    k=R(); w,d,H=1.73,1.03,1.70; q=(('skin',(-w,.05,-d),(w,H,-d+.12)),('skin',(-w,.05,d-.12),(w,H,d)),('skin',(-w,.05,-d+.02),(-w+.12,H,d-.02)),('skin',(w-.12,.05,-d+.02),(w,H,d-.02)))
    for m,a,b in q: k.bar(a,b,m,.03)
    k.box((-w+.1,.05,-d+.1),(w-.1,.20,d-.1),'in'); 
    for s in (-1,1): k.box((-w+.13,.2,s*(d-.125)-.004),(w-.13,H-.04,s*(d-.125)+.004),'in'); k.box((s*(w-.125)-.004,.2,-d+.13),(s*(w-.125)+.004,H-.04,d-.13),'in')
    k.sdf(lambda p:np.maximum(p[...,1]-.60-.14*fbm(p,1.8,4)-.05*np.abs(noise(p,5.)),np.maximum(np.abs(p[...,0])-w+.13,np.maximum(np.abs(p[...,2])-d+.13,.15-p[...,1]))),(-w,.1,-d),(w,.95,d),.07,380,'linen')
    for x in (-1.10,0,1.10):
        for s in (-1,1): k.bar((x-.11,.03,s*(d+.012)-.022),(x+.11,H-.02,s*(d+.012)+.022),'slat',.012,1)
    for y in (.14,H-.10):
        for s in (-1,1): k.bar((-w-.02,y-.07,s*(d+.008)-.016),(w+.02,y+.07,s*(d+.008)+.016),'iron',.008,1); k.bar((s*(w+.008)-.016,y-.07,-d-.02),(s*(w+.008)+.016,y+.07,d+.02),'iron',.008,1)
    for sx in (-1,1):
        for sz in (-1,1):
            for y in (.12,H-.12): c=np.array([sx*(w-.09),y,sz*(d-.09)]); k.bar(c-[.13,.11,.13],c+[.13,.11,.13],'iron',.06,2)
        k.tube([(sx*(w+.02),.95,-.28),(sx*(w+.10),.93,-.24),(sx*(w+.13),.88,0),(sx*(w+.10),.93,.24),(sx*(w+.02),.95,.28)],[.03,.045,.05,.045,.03],7,'strap')
    k.bar((-.17,H-.42,-d-.06),(.17,H-.12,-d-.02),'brass',.015)
    return B(k,1024,dict(skin=leather('43301f'),slat=rw(),iron=rusty('35332d',.06),strap=leather('2a1a10'),brass=OLDBR(),linen=cloth('6d624c'),**{'in':dull('4a3f2f',.95,.3)}),'TrunkBody',.45)
def trunklid():   # sits with its rim at y -.1
    k=R(); w,d=1.76,1.06; n=13; a=np.linspace(0,PI,n); o=[(-d*np.cos(t),-.10+.12+.34*np.sin(t)**.8) for t in a]; o=np.array([(-d,-.10)]+o+[(d,-.10)]); k.loft([np.c_[np.full(len(o),x),o[:,1]*(1 if e else .97),o[:,0]] for x,e in ((-w,0),(-w+.03,1),(w-.03,1),(w,0))],'skin')
    for x in (-1.10,0,1.10): k.swept([(x,yy+.012,zz) for zz,yy in o[1:-1]],rrect(.11,.022,.01,1),'slat',(0,1,.001)); 
    for s in (-1,1): k.swept([(s*(w-.08),yy+.010,zz*1.003) for zz,yy in o[1:-1]],rrect(.10,.018,.008,1),'iron',(0,1,.001))
    for s in (-1,1): k.bar((-w-.01,-.12,s*(d+.006)-.016),(w+.01,.02,s*(d+.006)+.016),'iron',.008,1)
    k.bar((-.12,-.34,-d-.075),(.12,.10,-d-.035),'brass',.02); k.rev((0,-.20,-d-.07),(0,0,-1),[(0,.07),(.02,.06),(.03,0)],10,'brass')
    return B(k,512,dict(skin=leather('43301f'),slat=rw(2),iron=rusty('35332d',.06),brass=OLDBR()),'TrunkLid',.3,False)
def bundle():   # 1.5 x .7 x 1.1, middle at 0: folded newspapers tied with string
    k=R(); r=np.random.default_rng(7); n=6; hh=.7/n
    for i in range(n): y=-.35+i*hh; dx,dz=r.uniform(-.035,.035,2); j=len(k.P); k.bar((-.73+dx,y+.004,-.53+dz),(.73+dx,y+hh-.004,.53+dz),'news',.048,1,ax=0); k.move(j,rot('y',r.uniform(-2.5,2.5)))
    for x in (-.28,): k.tube([(x,.365,-.56),(x,.365,.56),(x,-.35,.58),(x,-.35,-.58),(x,.365,-.56)],.014,4,'string',False)
    k.tube([(-.74,.365,.05),(.74,.365,.05),(.76,-.35,.05),(-.76,-.35,.05),(-.74,.365,.05)],.014,4,'string',False); k.sdf(lambda p:ell(p,(-.28,.385,.05),(.05,.03,.05)),(-.36,.33,-.03),(-.2,.44,.13),.02,40,'string')
    def news(P,N,A,ao):
        g=fbm(P,1.8,5); lay=np.sin(P[:,1]*520+4*noise(P,3.)); side=np.abs(N[:,1])<.6; c=srgb('83765a')*(1+.13*g+.13*lay*side)[:,None]; u,v=P[:,0],P[:,2]; col=np.abs(((u+.73)*4.1)%1-.5)<.42; ln=np.abs((v*30)%1-.5)<.17; hd=(v<-.36)&(v>-.46)&(np.abs(u)<.6)&(np.sin(u*46+3*noise(P,9.))>-.35); pic=(np.abs(u-.36)<.24)&(np.abs(v-.05)<.17); t=(~side)&((ln&col&(v>-.30)&~pic&(noise(P,14.)>-.55))|hd); c=np.where(t[:,None],srgb('2a241d')*1.2,c); c=np.where((pic&~side)[:,None],srgb('4a4336')*(1+.5*fbm(P,5.,4))[:,None],c); s=np.clip((fbm(P+6,1.5,5)-.08)*3,0,1); c=c+(srgb('493a24')-c)*(.55*s)[:,None]; return c*(.28+.72*ao[:,None]),.003*lay*side,np.full(len(P),.95)
    return B(k,512,dict(news=news,string=dull('5a4a32',.95)),'PaperBundle',.2,False)
def plate():   # .95 across, underside at 0
    k=R(); k.rev((0,0,0),(0,1,0),[(0,0),(0,.24),(.02,.25),(.03,.27),(.075,.46),(.090,.475),(.092,.465),(.050,.29),(.040,.24),(.038,0)],32,'china')
    def china(P,N,A,ao): r=np.hypot(P[:,0],P[:,2]); g=fbm(P,3.,5); c=srgb('a79c84')*(1+.08*g)[:,None]; c=np.where((((np.abs(r-.425)<.008)|(np.abs(r-.30)<.004))&(g>-.25))[:,None],srgb('38445a'),c); s=np.clip((fbm(P+4,2.4,5)+.18-r*.5)*3.2,0,1)*(N[:,1]>.3); c=c+(srgb('453620')-c)*(.75*s)[:,None]; cr=np.clip(1-np.abs(P[:,0]*.8+P[:,2]*.3-.12+.05*fbm(P,4.,3))*140,0,1); return c*(1-.7*cr)[:,None]*(.4+.6*ao[:,None]),-.002*cr,.22+.6*s
    return B(k,256,dict(china=china),'OldPlate',.2,False)
def food():
    k=R(); k.sdf(lambda p:np.maximum(ell(p,(0,.03,0),(.20,.10,.17))+.035*fbm(p,9.,4),-p[...,1]),(-.27,-.02,-.24),(.27,.18,.24),.018,420,'f',.4)
    f=lambda P,N,A,ao:((lambda g,m:((srgb('3a2a18')*(1+.4*g)[:,None])*(1-m[:,None])+srgb('6f7561')*(1+.25*noise(P,60.))[:,None]*m[:,None])*(.35+.65*ao[:,None]))(fbm(P,8.,4),np.clip((fbm(P+3,5.,4)+.10)*5,0,1)),.003*noise(P,50.),np.full(len(P),.95)); return B(k,256,dict(f=f),'OldFood',.1,False)
def sheetmesh(k,W,H,nx,ny,z,m,top=None,hem=None,th=.02):
    u=np.linspace(-.5,.5,nx); v=np.linspace(0,1,ny); V=np.array([(a*W*(1-.03*b),H/2-b*H+(top(a) if top else 0)*(1-b)+(hem(a) if hem else 0)*b,z(a*W,b)) for b in v for a in u]); F=[]
    for j in range(ny-1):
        for i in range(nx-1): p=j*nx+i; F+=[(p,p+1,p+nx+1),(p,p+nx+1,p+nx)]
    F=np.array(F); g=np.cross(V[F[0,1]]-V[F[0,0]],V[F[0,2]]-V[F[0,0]]); F=F if g[2]<0 else F[:,::-1]; k.add(V-[0,0,th/2],F,m); k.add(V+[0,0,th/2],F[:,::-1],m)
def showercurtain():   # 4.6 x 5.4, middle at 0
    k=R(); z=lambda x,b:(.13+.05*b)*np.sin(x*8.2+.8*np.sin(x*1.7)+.5*b)+.05*np.sin(x*3.1+b*2)*b; sheetmesh(k,4.6,5.3,61,9,z,'c',lambda a:-.07*np.abs(np.sin(a*4.6*2.05)),lambda a:.08*np.sin(a*9))
    for i in range(10): x=-2.2+i*.489; k.ring((x,2.68,z(x,0)*.4),(1,0,0),.11,.013,12,4,'steel')
    def c(P,N,A,ao): g=fbm(P,1.4,5); c_=srgb('8c846e')*(1+.10*g)[:,None]; m=np.clip((fbm(P*np.array([1,.8,1])+5,1.6,6)+.30*np.clip(-P[:,1]/2.7,-.3,1)-.10)*4,0,1); c_=c_+(srgb('2f2b1c')*(1+.4*noise(P,12.))[:,None]-c_)*(.8*m)[:,None]; return c_*(.35+.65*ao[:,None]),.001*g,.55+.3*m
    return B(k,1024,dict(c=c,steel=rusty('6a685e',.05)),'ShowerCurtain',.3,False)
def hangsheet():   # 5.2 x 6.4, middle at 0, hung on a line
    k=R(); z=lambda x,b:(.10*np.sin(x*2.6+.6)+.07*np.sin(x*5.1+b*1.5))*(.25+b)+.10*np.sin(x*.9+1)*b; sheetmesh(k,5.2,6.4,25,8,z,'c',lambda a:-.13*np.abs(np.sin(a*3*PI)),lambda a:.10*np.sin(a*7+1)-.10*np.abs(a))
    for x in (-2.5,-.86,.86,2.5): k.bar((x-.045,3.02,-.05),(x+.045,3.34,.05),'peg',.015,1)
    return B(k,512,dict(c=cloth('857c68','4f432e'),peg=rw()),'HangingSheet',.4,False)
def stall():   # 7.4 x 6.4 x .2, middle at 0
    k=R(); k.box((-3.6,-2.75,-.03),(3.6,3.08,.03),'sheet')
    for x in (-3.62,0,3.62): k.bar((x-.075,-3.2,-.085),(x+.075,3.2,.085),'iron',.02); k.bar((x-.15,-3.2,-.15),(x+.15,-3.12,.15),'iron',.015)
    for y in (-2.75,3.10): k.tube([(-3.6,y,0),(3.6,y,0)],.075,8,'iron')
    for y in (-.9,1.1): k.tube([(-3.6,y,-.03),(3.6,y,-.03)],.035,6,'sheet')
    return B(k,1024,dict(sheet=rusty('6b6a5e',.10,.5),iron=rusty('45443c',.06)),'StallPanel',.3,False)
def lampstand():
    k=R(); k.rev((0,0,0),(0,1,0),[(0,0),(0,.62),(.04,.66),(.10,.64),(.13,.50),(.20,.36),(.26,.16),(.32,.11),(.38,.15),(.46,.16),(.54,.10),(.62,.07),(1.6,.075),(2.3,.10),(2.42,.15),(2.52,.15),(2.60,.09),(2.68,.065),(4.3,.055),(4.38,.09),(4.46,.09),(4.54,.05),(5.0,.045),(5.05,.10),(5.20,.09),(5.22,0)],18,'v'); k.tube([(.05,5.0,0),(.06,4.75,0)],.008,4,'brass')
    return B(k,512,dict(v=rw(gloss=.5),brass=OLDBR()),'LampStand',.3)
def mattress():   # 3.1 x .6 x 6, middle at 0
    k=R()
    def f(p): x,y,z=p[...,0],p[...,1],p[...,2]; q=p.copy(); q[...,1]=y+.06*np.exp(-((x/1.1)**2+((z-.4)/1.6)**2)); d=np.minimum(np.abs(((x+1.55)%.775)-.3875)*0+9,9); bt=.05*np.exp(-(((np.abs(((x+1.55)/.775)%1-.5)*.775)**2+(np.abs(((z+3)/.857)%1-.5)*.857)**2)/.012)); return rbox(q,(0,0,0),(1.55,.30,3.0),.20)+bt
    k.sdf(f,(-1.65,-.42,-3.1),(1.65,.42,3.1),.075,1700,'t',.5)
    for y in (-.20,.20): q=rrect(1.55,3.0,.20,4); k.tube([(a,y*1.05,b) for a,b in np.vstack([q,q[:1]])],.030,5,'pipe',False)
    def t(P,N,A,ao): g=fbm(P,1.3,5); st=np.abs((P[:,0]*4.2)%1-.5); c=srgb('8a806a')*(1+.10*g)[:,None]; c=np.where(((st<.10)|(np.abs(st-.22)<.02))[:,None],srgb('4b4a48'),c); s=np.clip((fbm(P+4,.8,6)-.02)*3.4,0,1); rim=np.exp(-((s-.35)/.15)**2)*.5; c=c+(srgb('54401f')-c)*(.6*s)[:,None]; c=c*(1-.25*rim)[:,None]; return c*(.28+.72*ao[:,None]),.001*noise(P,36.),np.full(len(P),.96)
    return B(k,1024,dict(t=t,pipe=cloth('6d634f')),'OldMattress',.4,False)
def smalldoor():   # 2.6 x 3.9, middle at 0
    k=R(); r=np.random.default_rng(1)
    for i in range(5): x=-1.29+i*.516; k.bar((x+.01,-1.94+r.uniform(0,.03),-.055),(x+.506,1.94-r.uniform(0,.03),.05),'v',.015)
    for y in (-1.3,1.3): k.bar((-1.22,y-.16,-.115),(1.22,y+.16,-.05),'h',.02)
    k.swept([(-1.05,-1.08,-.085),(1.05,1.08,-.085)],rrect(.13,.032,.01,1),'h',(0,0,1))
    for y in (-1.3,1.3): k.bar((-1.32,y-.05,-.135),(-.40,y+.05,-.11),'iron',.01); k.tube([(-1.32,y-.10,-.11),(-1.32,y+.10,-.11)],.04,7,'iron')
    knob(k,1.0,.0,-.055,'iron',1.7); k.bar((.90,-.22,-.075),(1.10,.22,-.05),'iron',.01)
    return B(k,512,dict(v=rw(),h=rw(0),iron=rusty('2f2d28',.06)),'PlankDoor',.2,False)
def jar():   # .45 x .7, underside at 0
    k=R(); k.rev((0,0,0),(0,1,0),[(0,0),(0,.19),(.02,.215),(.50,.215),(.55,.18),(.57,.165)],18,'glass'); k.rev((0,.55,0),(0,1,0),[(0,.17),(.0,.185),(.12,.185),(.14,.16),(.14,0)],18,'lid')
    def g(P,N,A,ao): y=P[:,1]; n=fbm(P,3.4,5); fl=y<.36+.02*n; c=np.where(fl[:,None],srgb('3d3a1c')*(1+.6*n)[:,None],srgb('4d5247')*(1+.2*n)[:,None]); s=np.clip((fbm(P+4,3.,5)-.05)*3,0,1); c=c+(srgb('6d6451')-c)*(.6*s)[:,None]; a=np.arctan2(P[:,0],-P[:,2]); lb=(np.abs(a)<.8)&(np.abs(y-.27)<.10); c=np.where((lb&(fbm(P,7.,4)>-.25))[:,None],srgb('84775a')*(1+.2*n)[:,None],c); return c*(.4+.6*ao[:,None]),0*n,np.where(lb,.9,.15+.5*s)
    return B(k,256,dict(glass=g,lid=rusty('5a564b',.08)),'OldJar',.2,False)
def tin():   # .4 x .55, underside at 0
    k=R(); k.rev((0,0,0),(0,1,0),[(0,0),(0,.19),(.015,.20),(.03,.19),(.16,.19),(.17,.182),(.19,.19),(.35,.19),(.36,.182),(.38,.19),(.52,.19),(.535,.20),(.55,.195),(.545,.18),(.10,.178),(.10,0)],18,'t'); k.rev((.0,.70,.125),(0,.45,1),[(0,0),(0,.17),(.012,.17),(.012,0)],16,'t')
    return B(k,256,dict(t=rusty('6f6a5c',.12,.45)),'OldTin',.2,False)
def linenpile():   # 1.6 x .6 x 1.4, underside at 0
    k=R(); r=np.random.default_rng(5)
    for i in range(4): y=.15*i; c=r.uniform(-.04,.04,2); j=len(k.P); k.sdf(lambda p,y=y:rbox(p,(0,y+.075,0),(.78,.078,.68),.07)+.018*noise(p+i*3,3.),(-.9,y-.04,-.8),(.9,y+.19,.8),.042,230,'c',.5); k.move(j,rot('y',r.uniform(-4,4)),(c[0],0,c[1]))
    return B(k,512,dict(c=cloth('80775f','4f432e')),'LinenPile',.25,False)
def coal():
    k=R(); k.sdf(lambda p:np.max(np.stack([np.abs(p@np.array(n))-d for n,d in (((.9,.3,.3),.40),((-.3,.85,.42),.36),((.1,-.5,.86),.42),((.6,.6,-.5),.44),((-.7,.2,.68),.45))]),0)+.03*fbm(p,3.,3),(-.7,-.7,-.7),(.7,.7,.7),.07,130,'c',.3); return B(k,128,dict(c=dull('12110f',.55,.5,.01,9.)),'CoalLump',.2,False)
def boiler():   # 14 long, 9.1 high, front -z
    k=R(); C=(0,4.0,0); r=3.42; k.rev((-7,4.0,0),(1,0,0),[(0,0),(0,r*.55),(.25,r*.80),(.62,r*.95),(1.0,r),(3.6,r),(7,r),(10.4,r),(13.0,r),(13.38,r*.95),(13.75,r*.80),(14,r*.55),(14,0)],40,'shell')
    for x in (-6,-3.4,0,3.4,6):
        k.rev((x-.16,4.0,0),(1,0,0),[(0,r-.02),(.02,r+.06),(.30,r+.06),(.32,r-.02)],40,'iron')
        for i in range(30): a=2*PI*i/30; d=np.array([0,np.cos(a),np.sin(a)]); k.rev(np.array([x,4.0,0])+d*(r+.055),d,[(0,.055),(.03,.045),(.045,0)],6,'iron')
    for x in (-4.6,4.6): k.sdf(lambda p,x=x:np.maximum(np.maximum(np.abs(p[...,0]-x)-.45,np.abs(p[...,2])-2.7),np.maximum(np.maximum(p[...,1]-2.2,-p[...,1]),r-.05-np.hypot(p[...,1]-4.0,p[...,2]))),(x-.55,-.05,-2.8),(x+.55,2.3,2.8),.10,220,'iron',.3)
    k.bar((-6.5,0,-3.0),(6.5,.32,3.0),'iron',.04)
    # fire door
    z=-3.62; k.bar((-1.35,.75,z+.02),(1.35,3.15,-1.8),'iron',.08,3); k.bar((-1.10,.98,z-.10),(1.10,2.92,z+.04),'iron',.10,3)
    for i in range(6): k.tube([(-.75+.3*i,1.25,z-.12),(-.75+.3*i,1.65,z-.12)],.05,6,'dark')
    for y in (1.35,2.55): k.bar((-1.30,y-.10,z-.17),(.2,y+.10,z-.08),'iron',.02); k.tube([(-1.27,y-.17,z-.10),(-1.27,y+.17,z-.10)],.08,8,'iron')
    k.tube([(.85,2.1,z-.08),(.85,2.1,z-.30),(.40,2.0,z-.34)],[.05,.05,.07],8,'steel')
    k.rev((-4,7.2,0),(0,1,0),[(0,.98),(.20,.98),(.26,.80),(1.9,.80)],20,'iron'); k.rev((2.2,7.35,0),(0,1,0),[(0,.45),(.12,.45),(.16,.25),(.6,.22),(.62,.34),(.74,.34),(.76,0)],16,'iron')
    k.tube([(5.2,5.8,-2.9),(5.2,5.8,-3.75),(5.2,2.6,-3.75),(5.2,1.2,-3.4)],.14,9,'pipe'); k.ring((5.2,4.4,-3.95),(0,0,1),.42,.05,20,6,'red'); k.tube([(5.2,4.4,-3.75),(5.2,4.4,-3.98)],.05,6,'red'); k.tube([(4.8,4.4,-3.95),(5.6,4.4,-3.95)],.035,5,'red'); k.tube([(5.2,4.0,-3.95),(5.2,4.8,-3.95)],.035,5,'red')
    k.rev((2.4,5.6,-2.96),(0,.35,-1),[(0,.12),(.35,.12),(.36,.42),(.52,.44),(.56,.40),(.53,.36),(.53,0)],20,'brass')
    return B(k,1024,dict(shell=rusty('4a4840',.06,.6),iron=rusty('2b2a26',.05,.6),dark=dull('070605'),steel=rusty('66645a',.0,.45),pipe=rusty('4d3a2a',.10),red=rusty('54140f',.05),brass=OLDBR()),'BigBoiler',.9)
def baluster():
    k=R(); k.bar((-.075,-1.5,-.075),(.075,-1.08,.075),'v',.012,1); k.bar((-.075,1.15,-.075),(.075,1.5,.075),'v',.012,1); k.rev((0,-1.1,0),(0,1,0),[(0,.06),(.05,.085),(.10,.085),(.14,.05),(.20,.045),(.26,.08),(.45,.10),(.65,.095),(1.0,.06),(1.55,.045),(1.75,.05),(1.80,.08),(1.86,.08),(1.90,.05),(2.05,.06),(2.2,.075),(2.26,.06)],10,'v'); return B(k,256,dict(v=rw()),'Baluster',.2,False)
def oldmirror():   # 1.7 x 2.2, middle at 0, back at z .04
    k=R(); j=len(k.P); frame(k,1.7,2.2,'f',.14,.13,.05); k.move(j,None,(0,-1.1,0)); k.box((-.78,-1.03,-.01),(.78,1.03,.03),'glass')
    # cracks run out from one blow
    def gl2(P,N,A,ao):
        g=fbm(P,1.8,5); s=np.clip((fbm(P+5,2.2,6)+.35*np.maximum(np.abs(P[:,0])/.8,np.abs(P[:,1])/1.03)**4-.12)*4,0,1); c=srgb('33352f')*(1+.35*g)[:,None]; c=c+(srgb('15120e')*(1+.4*noise(P,9.))[:,None]-c)*(.85*s)[:,None]; r=np.hypot(P[:,1]-.30,P[:,0]-.18); a=np.arctan2(P[:,1]-.30,P[:,0]-.18); cr=np.zeros(len(P))
        for t,l in ((.3,.7),(1.2,.9),(2.2,.8),(2.9,1.1),(-2.4,1.5),(-1.5,1.3),(-.7,.8)): cr=np.maximum(cr,(np.abs(np.angle(np.exp(1j*(a-t+.35*noise(np.stack([r*4+t,r*0+t,r*0],1))*np.clip(r*2,0,1)))))*r<.0045)*(r<l)*np.clip(.55+fbm(P+t,3.,3)*1.5,0,1))
        c=c+(srgb('77776c')-c)*(.6*cr)[:,None]; return c*(.5+.5*ao[:,None]),-.004*cr,np.clip(.10+.7*s,0,1)
    return B(k,1024,dict(f=rw(gloss=.8),glass=gl2),'OldMirror',.2,False)
# ---------- the four things that hide a battery. The middle of the main part at 0, front -z
def oldradio():   # 1.5 x 1.0 x .6
    k=R(); n=17; a=np.linspace(0,PI,n); o=np.vstack([[(-.75,-.46),(.75,-.46)],np.c_[.75*np.cos(a),.02+.48*np.sin(a)**.75]]); g=lambda q,z:np.c_[o[:,0]*q,(o[:,1]-.02)*q+.02,np.full(len(o),z)]
    k.loft([g(.95,.30),g(1.,.26),g(1.,-.24),g(.975,-.285),g(.94,-.30)],'v'); k.slab(.78,.31,[(-.50,-.01),(-.49,.0),(-.45,.0),(-.43,-.02)],'v',.03,2)
    q=np.vstack([np.c_[.30*np.cos(a),.12+.24*np.sin(a)],[(-.30,-.12),(.30,-.12)]]); k.loft([np.c_[q-[.30,0],np.full(len(q),-.298)],np.c_[q-[.30,0],np.full(len(q),-.306)]],'cloth',(0,1)); k.tube([(x-.30,y,-.306) for x,y in np.vstack([q,q[:1]])],.018,5,'brass',False)
    for x in (-.45,-.30,-.15): h=.12+.24*np.sqrt(max(0,1-((x+.30)/.30)**2)); k.bar((x-.014,-.12,-.322),(x+.014,h,-.30),'v',.006,1)
    k.rev((.36,.16,-.298),(0,0,-1),[(0,.185),(.02,.185),(.03,.165),(.022,.155),(.022,0)],24,'brass'); k.rev((.36,.16,-.318),(0,0,-1),[(0,0),(0,.15),(.004,.15),(.004,0)][1:],24,'dial')
    for x in (.18,.36,.54): k.rev((x,-.24,-.30),(0,0,-1),[(0,.055),(.02,.055),(.03,.04),(.07,.038),(.075,0)],12,'dark')
    def dial(P,N,A,ao): r=np.hypot(P[:,0]-.36,P[:,1]-.16); t=np.arctan2(P[:,0]-.36,P[:,1]-.16); m=np.abs(t*6/PI-np.round(t*6/PI))*r; ink=((r>.10)&(r<.135)&(m<.006*2))|(np.abs(r-.09)<.003)|((np.abs(np.angle(np.exp(1j*(t-.8))))*r<.006)&(r<.12)); c=np.where(ink[:,None],srgb('2a1d12'),srgb('a08a58')*(1+.15*fbm(P,6.,3))[:,None]); return c*(.4+.6*ao[:,None]),0*r,np.full(len(P),.35)
    cl=lambda P,N,A,ao:(srgb('6b5a3c')*(1+.25*np.sin(P[:,0]*190)*np.sin(P[:,1]*190)+.15*fbm(P,4.,4))[:,None]*(.35+.65*ao[:,None]),.002*np.sin(P[:,0]*190),np.full(len(P),.95)); return B(k,512,dict(v=wood('2a170d','6a3f24',0,scale=2.2,gloss=.4,dust=.4),brass=OLDBR(),dial=dial,cloth=cl,dark=dull('1a130e',.4)),'OldRadio',.2,False)
def alarmclock():   # .8 x .8 x .3
    k=R(); k.rev((0,-.03,.15),(0,0,-1),[(0,0),(0,.30),(.03,.33),(.24,.335),(.27,.36),(.30,.355),(.31,.32),(.285,.31)],30,'metal'); k.rev((0,-.03,-.13),(0,0,-1),[(0,.32),(.003,.32),(.003,0)],30,'dial')
    for s in (-1,1):
        k.tube([(s*.18,-.28,0),(s*.25,-.40,0)],[.028,.036],7,'metal'); d=np.array([s*.42,1,0]); d/=np.linalg.norm(d); c=np.array([s*.15,.26,0]); k.rev(c,d,[(0,.02),(.04,.02),(.045,.13),(.07,.135),(.12,.10),(.15,.05),(.155,0)],16,'metal')
    k.tube([(0,.29,0),(0,.42,0)],.012,5,'metal'); k.bar((-.05,.39,-.02),(.05,.43,.02),'metal',.01,1); t=np.linspace(0,PI,9); k.tube([(.16*np.cos(q),.36+.13*np.sin(q),.05) for q in t],.012,5,'metal'); k.rev((.0,-.1,.15),(0,0,1),[(0,.02),(.05,.02),(.05,.06),(.07,.06),(.075,0)],8,'metal')
    def dial(P,N,A,ao):
        x,y=P[:,0],P[:,1]+.03; r=np.hypot(x,y); t=np.arctan2(x,y); h=np.abs(t*6/PI-np.round(t*6/PI))*r*PI/6; q=np.round(t*6/PI)%3==0; hand=lambda an,l,w:(np.abs(x*np.cos(an)-y*np.sin(an))<w)&(x*np.sin(an)+y*np.cos(an)>-.04)&(x*np.sin(an)+y*np.cos(an)<l); ink=((r>np.where(q,.215,.245))&(r<.285)&(h<np.where(q,.011,.006)))|hand(-.52,.22,.008)|hand(-1.42,.15,.012)|(r<.02); c=srgb('ab9e7c')*(1+.15*fbm(P,6.,4))[:,None]; s=np.clip((fbm(P+3,5.,5)-.10)*4,0,1); c=c+(srgb('56421f')-c)*(.6*s)[:,None]; c=np.where(ink[:,None],srgb('15110d'),c); return c*(.45+.55*ao[:,None]),0*r,np.full(len(P),.35)
    return B(k,512,dict(metal=rusty('5e5a48',.04,.35),dial=dial),'AlarmClock',.15,False)
def lantern():   # base .8 x .5 x .8 with its middle at 0, glass above, cap on top
    k=R(); k.rev((0,-.25,0),(0,1,0),[(0,0),(0,.36),(.03,.39),(.10,.38),(.20,.33),(.32,.31),(.40,.24),(.46,.25),(.50,.25),(.50,.20)],26,'metal')
    k.rev((0,.24,0),(0,1,0),[(0,.17),(.06,.22),(.20,.265),(.34,.25),(.50,.19),(.60,.17)],20,'glass'); k.rev((0,.82,0),(0,1,0),[(0,.20),(.03,.24),(.07,.24),(.10,.17),(.17,.16),(.20,.21),(.24,.20),(.28,.10),(.29,0)],20,'metal')
    for s in (-1,1): k.tube([(s*.30,.0,0),(s*.36,.20,0),(s*.36,.80,0),(s*.24,.95,0)],[.035,.03,.03,.03],7,'metal')
    for a in (0,PI/2,PI,1.5*PI): d=np.array([np.cos(a+.78),0,np.sin(a+.78)]); k.tube([d*.24+[0,.24,0],d*.29+[0,.45,0],d*.21+[0,.80,0]],.010,4,'metal')
    k.rev((.33,-.06,0),(1,0,0),[(0,.02),(.08,.02),(.08,.06),(.11,.06),(.115,0)],10,'metal'); k.rev((-.22,.08,.14),(-.3,1,.2),[(0,.06),(.05,.06),(.06,0)],10,'metal')
    t=np.linspace(0,PI,11); k.tube([(.38*np.cos(q),.55+.0*q,.38*np.sin(q)*.9) for q in t],.012,5,'metal')
    gl=lambda P,N,A,ao:((lambda s:(srgb('39382c')*(1-s[:,None])+srgb('120f0b')*s[:,None])*(1+.3*fbm(P,4.,4))[:,None]*(.6+.4*ao[:,None]))(np.clip((P[:,1]-.45)*2.4+fbm(P,4.,4),0,1)),0*ao,np.full(len(P),.14)); return B(k,512,dict(metal=rusty('5b2219',.05,.45),glass=gl),'OldLantern',.2,False)
def toytrain():   # boiler .5 x .4 x 1.1, middle at 0, front -z
    k=R(); k.rev((0,.03,.50),(0,0,-1),[(0,0),(0,.17),(.02,.185),(.93,.185),(.95,.20),(1.0,.20),(1.03,.17),(1.05,.06),(1.06,0)],20,'red'); 
    for z in (.2,-.05,-.3): k.ring((0,.03,z),(0,0,1),.187,.010,20,5,'brass')
    k.bar((-.22,-.19,-.52),(.22,-.10,.55),'dark',.015); k.rev((0,.18,-.32),(0,1,0),[(0,.06),(.02,.05),(.16,.05),(.24,.09),(.27,.09),(.27,.05)],14,'dark'); k.rev((0,.20,-.02),(0,1,0),[(0,.07),(.05,.065),(.09,.03),(.10,0)],12,'brass')
    k.bar((-.24,-.12,.18),(.24,.36,.55),'green',.02); k.bar((-.29,.36,.12),(.29,.41,.61),'dark',.02); 
    for s in (-1,1):
        k.bar((s*.241-.006,.10,.25),(s*.241+.006,.28,.42),'dark',.004,1)
        for z,r in ((-.38,.085),(-.10,.115),(.17,.115),(.42,.115)): k.rev((s*.225,-.20-.115+r+.02,z),(s,0,0),[(0,.02),(0,r),(.01,r+.012),(.02,r),(.045,r),(.05,r*.8),(.035,r*.7),(.035,r*.3),(.055,r*.2),(.055,0)],16,'brass')
        k.bar((s*.29-.012,-.225,-.12),(s*.29+.012,-.195,.44),'steel',.006,1)
    k.loft([np.array([(-.20,-.19,-.52),(.20,-.19,-.52),(.20,-.10,-.52),(-.20,-.10,-.52)]),np.array([(-.10,-.24,-.66),(.10,-.24,-.66),(.10,-.21,-.66),(-.10,-.21,-.66)])],'red'); k.rev((0,.10,-.55),(0,0,-1),[(0,.045),(.04,.05),(.045,.03),(.04,0)],10,'brass')
    p=lambda h:enamel(h,'4a3324',.10); return B(k,512,dict(red=p('6f1d16'),green=p('2a4230'),brass=OLDBR(),dark=p('1c1a18'),steel=steel('77756c',.05)),'ToyTrain',.15,False)
KK=dict(Counter13=lambda:counter(8.1,2.3,4,.3,'Counter13',True,2.97),Counter13L=lambda:counter(14.1,2.3,7,.3,'Counter13L',True,2.97),BasinOld=lambda:basin('BasinOld',True),OldMirror=oldmirror,WasherBody=washer,WasherDoor=washdoor,FridgeBody=fridge,FridgeDoor=fridgedoor,CookerBody=cooker,CookerDoor=cookdoor,RangeStove=range_,OldPiano=upiano,PianoLid=pianolid,Fireplace=fireplace,OldClockBody=oldclock,OldClockDoor=clockdoor,OldBookcase=bookcase,OldBook=book,LetterDoor=lbox,RockingHorse=horse,ToyBlock=toyblock,Easel=easel,OldCanvas=canvas,BirdcageOld=cage,CageCloth=lambda:drape('CageCloth',.98,1.20,.98,.55,cloth('7a705a'),9,2,.16,2.0,1100,.05),DustSheet=lambda:drape('DustSheet',1.60,1.70,1.20,.12,cloth('8a8270'),13,1,.20,4.0,1700,.065),TrunkBody=trunk,TrunkLid=trunklid,PaperBundle=bundle,OldPlate=plate,OldFood=food,ShowerCurtain=showercurtain,HangingSheet=hangsheet,StallPanel=stall,LampStand=lampstand,OldMattress=mattress,PlankDoor=smalldoor,OldJar=jar,OldTin=tin,LinenPile=linenpile,CoalLump=coal,BigBoiler=boiler,Baluster=baluster,OldRadio=oldradio,AlarmClock=alarmclock,OldLantern=lantern,ToyTrain=toytrain)
c=lambda s,h:[((s*.55,h+s*.35,-s),(0,h,0))]
CAM=dict(Counter13=c(8.5,1.4),Counter13L=c(14,1.4),BasinOld=[((2.4,5.4,-4.2),(0,2.3,0))],OldMirror=c(3.4,0),WasherBody=c(6,1.7),WasherDoor=c(3.4,0),FridgeBody=c(8,2.8),FridgeDoor=c(7,0),CookerBody=c(6,1.9),CookerDoor=c(3.6,0),RangeStove=[((4,6,-9),(0,3.6,0))],OldPiano=c(8,2.2),PianoLid=c(7,0),Fireplace=c(8,2.),OldClockBody=c(10,3.7),OldClockDoor=c(5.4,0),OldBookcase=c(12,4.2),OldBook=c(1.7,0),LetterDoor=c(2.4,0),RockingHorse=[((6,4,-4),(0,2,0))],ToyBlock=c(1.9,0),Easel=c(8.5,2.8),OldCanvas=c(5,0),BirdcageOld=c(3.6,0),CageCloth=c(4,0),DustSheet=c(6,0),TrunkBody=[((2.8,4.6,-4.8),(0,.8,0))],TrunkLid=c(4.6,0),PaperBundle=c(2.4,0),OldPlate=[((.4,1.0,-1.1),(0,0,0))],OldFood=[((.3,.5,-.6),(0,.03,0))],ShowerCurtain=c(8,0),HangingSheet=c(10,0),StallPanel=c(10,0),LampStand=c(7,2.6),OldMattress=[((5,4,-7),(0,0,0))],PlankDoor=c(5.6,0),OldJar=c(1.1,.35),OldTin=c(1.1,.35),LinenPile=c(2.6,.3),CoalLump=c(1.9,0),BigBoiler=c(18,4.4),Baluster=c(4,0),OldRadio=c(2.2,0),AlarmClock=c(1.5,0),OldLantern=c(2.2,.35),ToyTrain=[((1.4,1.0,-1.5),(0,0,0))])
if __name__=='__main__': main(KK,CAM,'/mnt/user-data/outputs/f13/')
