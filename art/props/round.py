"""Rounded furniture that replaced the plain blocks: wardrobes, chairs, tables, bedside table, curtains, lockers,
mugs, kettle, pot plant, laundry cart, stairs, rails and lamps. y=0 is the floor. Everything faces -z."""
import sys; from desk import *
PI=np.pi
# ---------- building bricks
def rrect(w,d,r,n=4):
    """outline of a rounded rectangle, half sizes w and d, going round once"""
    r=max(min(r,w,d),1e-4); P=[]
    for cx,cz,a0 in ((w-r,d-r,0),(-w+r,d-r,PI/2),(-w+r,-d+r,PI),(w-r,-d+r,1.5*PI)):
        for i in range(n+1): a=a0+PI/2*i/n; P.append((cx+r*np.cos(a),cz+r*np.sin(a)))
    return np.array(P)
def orient(V,F,mid):
    g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); w=np.einsum('ij,ij->i',g,V[F].mean(1)-mid)<0; F=F.copy(); F[w]=F[w][:,::-1]; return F
class R(K):
    def loft(s,rings,m,cap=(1,1),flip=False):
        """rings: list of (n,3) outlines, joined one to the next"""
        n=len(rings[0]); V=np.vstack(rings); F=[]
        for i in range(len(rings)-1):
            for j in range(n): p,q=i*n+j,i*n+(j+1)%n; F+=[(p,q,q+n),(p,q+n,p+n)]
        F=np.array(F);
        vol=np.einsum('ij,ij->i',V[F[:,0]]-V.mean(0),np.cross(V[F[:,1]]-V.mean(0),V[F[:,2]]-V.mean(0))).sum(); F=F if vol>0 else F[:,::-1]
        if flip: F=F[:,::-1]
        s.add(V,F,m)
        for on,i,sg in ((cap[0],0,-1),(cap[1],len(rings)-1,1)):
            if not on: continue
            r=np.asarray(rings[i]); c=r.mean(0); W=np.vstack([r,c]); G=np.array([(j,(j+1)%n,n) for j in range(n)]); d=c-np.asarray(rings[1 if i==0 else -2]).mean(0); g=np.cross(W[G[0,1]]-W[G[0,0]],W[G[0,2]]-W[G[0,0]]); s.add(W,G if (g@d>0)!=flip else G[:,::-1],m)
    def slab(s,w,d,prof,m,r=.06,n=3,at=(0,0,0),cap=(1,1)):
        """a rounded rectangle carried up through prof = [(height, growth)]"""
        s.loft([np.c_[(q:=rrect(w+g,d+g,max(r+g,.004),n))[:,0]+at[0],np.full(len(q),y+at[1]),q[:,1]+at[2]] for y,g in prof],m,cap)
    def bar(s,lo,hi,m,b=.02,n=2,ax=1):
        """a box with rounded edges all round"""
        lo,hi=np.array(lo,float),np.array(hi,float); c=(lo+hi)/2; h=(hi-lo)/2; b=min(b,h.min()*.98); o=[i for i in range(3) if i!=ax]; T=np.linspace(0,PI/2,n+1); pr=[(-h[ax]+b*(1-np.sin(t)),-b*(1-np.cos(t))) for t in T[::-1]]; pr=[(-h[ax]+b-b*np.cos(t),-b+b*np.sin(t)) for t in T]+[(h[ax]-b+b*np.sin(t),-b+b*np.cos(t)) for t in T]
        rings=[]
        for y,g in pr:
            q=rrect(h[o[0]]+g,h[o[1]]+g,max(b+g,.003),n); P=np.zeros((len(q),3)); P[:,o[0]]=q[:,0]; P[:,o[1]]=q[:,1]; P[:,ax]=y; rings.append(P+c)
        s.loft(rings,m)
    def swept(s,path,sect,m,up=(0,1,0),cap=True):
        """a flat outline (x across, y up) carried along a path"""
        P=np.array(path,float); rings=[]; up=np.array(up,float)
        for i,p in enumerate(P):
            t=P[min(i+1,len(P)-1)]-P[max(i-1,0)]; t/=np.linalg.norm(t); x=np.cross(up,t); x/=np.linalg.norm(x); y=np.cross(t,x); q=np.array(sect(i/(len(P)-1)) if callable(sect) else sect,float); rings.append(p+q[:,:1]*x+q[:,1:]*y)
        s.loft(rings,m,(cap,cap))
    def move(s,i0,Rm=None,t=(0,0,0),c=(0,0,0)):
        for p in s.P[i0:]:
            v=p['v']-np.array(c); p['v']=(v@Rm.T if Rm is not None else v)+np.array(c)+np.array(t)
# ---------- looks
def wood(lo,hi,ax=1,dust=.35,wear='9a6e45',worn=None,gloss=.42,scale=1.):
    """old polished wood with the grain along ax"""
    o=[i for i in range(3) if i!=ax]
    def f(P,N,A,ao):
        Q=P*scale; off=np.floor(Q[:,o[0]]*.9+7)*3.1; u,v,w=Q[:,o[0]],Q[:,ax],Q[:,o[1]]
        g=fbm(np.stack([u*7+off,v*.8,w*7],1),1.,5); l=np.sin((u+w)*17+off+6*fbm(np.stack([u*2+off,v*.45,w],1),1.1,4)); t=np.clip(.5+.33*g+.22*l,0,1); c=srgb(lo)*(1-t[:,None])+srgb(hi)*t[:,None]
        bl=np.clip((fbm(P+9,1.5,5)-.16)*3,0,1); c=c+(srgb(wear)*.8-c)*(.22*bl)[:,None]; cr=np.clip((1-ao-.25)*1.3,0,1); c=c*(1-.5*cr)[:,None]; q=np.zeros(len(P)) if worn is None else np.clip(worn(P,N),0,1)*np.clip(.65+1.2*fbm(P,3.,4),0,1); c=c+(srgb(wear)-c)*(.70*q)[:,None]
        du=np.clip(N[:,1],0,1)**3*(dust+dust*.9*fbm(P,1.8,3)); c=c+(srgb('6a6152')-c)*np.clip(du,0,.6)[:,None]
        return c*(.32+.68*ao[:,None]),.0020*g+.0011*l,np.clip(gloss+.12*bl+.2*cr+.25*q+.4*np.clip(du,0,1),0,1)
    return f
def steel(h,rust=.0,rough=.40):
    def f(P,N,A,ao):
        d=np.clip(fbm(P,3.,5)*1.6,0,1); c=srgb(h)*(1-.28*d)[:,None]; r=np.clip((fbm(P*np.array([1,.6,1])+3,5.,5)+.5*(1-ao)-.30+rust)*4.5,0,1); c=c+(srgb('4c2f1c')*(1+.3*noise(P,30.))[:,None]-c)*(r*.85)[:,None]; return c*(.32+.68*ao[:,None]),.001*noise(P,40.)+.002*r,np.clip(rough+.25*d+.35*r,0,1)
    return f
def leather(h,seam=None):
    def f(P,N,A,ao):
        g=fbm(P,2.2,5); cr=1-np.clip(np.abs(fbm(P+5,7.,4))*7,0,1); w=np.clip((fbm(P+2,1.3,4)+.08)*2.4,0,1)*np.clip(N[:,1],0,1); c=srgb(h)*(1+.20*g)[:,None]*(1-.30*cr)[:,None]; c=c+(srgb('8a5a42')-c)*(.42*w)[:,None]; return c*(.30+.70*ao[:,None]),-.004*cr+.0012*noise(P,38.),np.clip(.42+.25*w+.2*cr,0,1)
    return f
def enamel(h,chip='201c1a',amt=0.,stain=None):
    def f(P,N,A,ao):
        g=fbm(P,2.5,4); c=srgb(h)*(1+.07*g)[:,None]; q=np.clip((fbm(P+8,5.,5)+.4*(1-ao)-.38+amt)*9,0,1); c=c+(srgb(chip)-c)*(q*.92)[:,None]; r=np.full(len(P),.18)+.5*q
        if stain is not None: s,h2=stain(P,N); c=c+(srgb(h2)-c)*np.clip(s,0,1)[:,None]; r=r+.2*np.clip(s,0,1)
        c=c*(1-.18*np.clip(fbm(P*np.array([4,.6,4.]),1.6,4),0,1))[:,None]; return c*(.36+.64*ao[:,None]),-.003*q+.0004*noise(P,30.),np.clip(r,0,1)
    return f
def ground(x=60,s=.05): return [(np.array([[-9,0,-9],[9,0,-9],[9,0,9],[-9,0,9.]])*s*20,np.array([[0,2,1],[0,3,2]]))]
OAK=dict(lo='26130b',hi='5c3420');
# ---------- wardrobe
def wardrobe(open_=False,name='Wardrobe'):
    W,H,D=2.2,7.2,1.25; k=R(); zf=-D+.16
    for x in (-1.93,1.93):
        for z in (-.96,1.0): k.rev((x,0,z),(0,1,0),[(0,0),(0,.13),(.03,.17),(.10,.215),(.17,.205),(.22,.15),(.25,.13),(.27,.17),(.30,.17),(.30,0)],14,'v')
    k.slab(W-.02,D-.02,[(.27,-.02),(.28,.02),(.33,.05),(.52,.05),(.56,.03),(.60,-.01),(.64,-.04),(.66,-.07)],'h',.07)
    # carcass: back, sides with a sunk panel, top and bottom
    b0,b1=.62,6.52
    for s in (-1,1):
        x0,x1=sorted((s*(W-.02),s*(W-.16))); k.bar((x0,b0,-D+.17),(x1,b1,D-.06),'v',.02)
        for z0,z1 in ((-D+.34,-.02),(.10,D-.20)):
            for a,b in ((b0+.30,2.85),(3.05,b1-.28)):
                q=[(z0,a),(z1,a),(z1,b),(z0,b)]
                for i in range(4): e,f_=q[i],q[(i+1)%4]; k.tube([(s*(W-.015),e[1],e[0]),(s*(W-.015),f_[1],f_[0])],.030,6,'v')
    k.box((-W+.1,b0,D-.14),(W-.1,b1,D-.08),'in'); k.box((-W+.1,b0-.02,-D+.2),(W-.1,b0+.06,D-.1),'in'); k.box((-W+.1,b1-.06,-D+.2),(W-.1,b1+.02,D-.1),'in')
    # turned columns on the corners
    for x in (-2.045,2.045): k.rev((x,b0+.02,-D+.115),(0,1,0),[(0,.095),(.10,.115),(.20,.115),(.24,.075),(.30,.105),(.38,.105),(.42,.07),(.60,.082),(3.0,.092),(5.20,.070),(5.32,.105),(5.40,.105),(5.44,.072),(5.52,.115),(5.66,.12),(5.76,.095),(5.88,.095)],12,'v')
    # cornice, and a curved crest
    k.slab(W-.02,D-.02,[(6.50,-.06),(6.53,.02),(6.60,.03),(6.64,.01),(6.70,.03),(6.76,.09),(6.80,.15),(6.83,.17),(6.90,.17),(6.93,.14),(6.95,.10)],'h',.05,cap=(1,1))
    n=26; xs=np.linspace(-1,1,n); top=6.95+.20+.34*np.cos(xs*PI/2)**2-.08*np.abs(xs); up=np.c_[xs*2.02,top]; dn=np.c_[xs[::-1]*2.02,np.full(n,6.93)]; o=np.vstack([up,dn]); mid=o.mean(0)
    k.loft([np.c_[o[:,0],o[:,1],np.full(len(o),z)] if g==0 else np.c_[mid[0]+(o[:,0]-mid[0])*(1-g),6.93+(o[:,1]-6.93)*(1-g*2.6),np.full(len(o),z)] for z,g in ((-D+.06,.018),(-D+.035,.004),(-D-.005+.05,0),(-D+.17,0),(-D+.20,.012))],'h')
    k.tube(np.c_[xs*1.98,top-.055,np.full(n,-D+.04)],.040,6,'h'); k.rev((0,7.30,-D+.05),(0,0,-1),[(0,.13),(.03,.15),(.05,.10),(.07,.12),(.10,.07),(.115,0)],14,'h')
    # doors: two sunk panels each, the upper one arched, the middle of each raised
    dw=.965
    def arch(x,y,a,b,w,rise): t=np.clip(1-(x/w)**2,0,1); top=b-rise+rise*np.sqrt(t); return np.maximum(np.maximum(np.abs(x)-w,a-y),(y-top)*.9)
    def slabf(p):
        x,y,z=p[...,0],p[...,1],p[...,2]; e=np.maximum(arch(x,y,2.62,5.45,.66,.30),-9); g=arch(x,y,.32,2.24,.66,.0); d=np.minimum(e,g)
        relief=.045*np.clip(-d/.05,0,1)-.055*np.clip((-d-.17)/.13,0,1); lip=.022*np.exp(-((d-.035)/.028)**2); q=np.maximum(np.abs(x)-dw+.03,np.maximum(-y+.03,y-5.80+.03)); edge=np.minimum(np.maximum(q,0)**2*12,.09)
        return np.maximum(np.maximum(np.abs(x)-dw,np.maximum(-y,y-5.82)),np.maximum(-(z+.075-relief+lip-edge)*.8,z-.055))
    v,f=mesh(slabf,(-1.0,-.06,-.14),(1.0,5.88,.10),.030,1500,.45)
    for s in (-1,1):
        i0=len(k.P); V=v*[1,1,1]; k.add(V+[s*(dw+.012),b0+.05,zf-.06],f,'v');
        kx=s*.13; k.rev((kx,3.55,zf-.13),(0,0,-1),[(0,.075),(.015,.085),(.03,.05),(.07,.032),(.10,.055),(.14,.078),(.18,.070),(.205,.035),(.21,0)],12,'brass'); k.box((kx-.035,3.22,zf-.152),(kx+.035,3.40,zf-.12),'brass')
        for y in (1.2,5.7): k.tube([(s*1.945,y-.10,zf-.12),(s*1.945,y+.10,zf-.12)],.028,6,'brass')
        if open_ and s==1: k.move(i0,rot('y',-67),(0,0,0),(1.95,0,zf-.06))
    if open_:
        k.tube([(-W+.15,5.9,.1),(W-.15,5.9,.1)],.04,8,'brass')
        for x,t in ((-.2,8),(.55,-14),(1.25,5)):
            c=rot('y',t+80); k.tube([(x,5.94,.1),(x,6.0,.12),(x,5.98,.16),(x,5.86,.10),(x,5.75,.10)],.012,4,'brass'); q=[np.array([-.55,-.28,0]),np.array([-.28,-.13,0]),np.array([0,-.02,0]),np.array([.28,-.13,0]),np.array([.55,-.28,0])]; k.tube([(rot('y',t)@rot('y',90)@a)+[x,5.75,.1] for a in q],.026,6,'v')
    hand=lambda P,N:.9*np.exp(-((P[:,0]/.42)**2+((P[:,1]-3.4)/.8)**2))*(P[:,2]<0)+.6*np.clip(1-P[:,1]/1.1,0,1)
    M=dict(v=wood(**OAK,worn=hand),h=wood(**OAK,ax=0,worn=lambda P,N:.35*np.clip(1-P[:,1]/.8,0,1)),brass=old_brass('8a6a34','33271a'))
    M['in']=dull('17100b',.95,.2); return {name:bake(k.P,1024,M,name,extra=ground(),ao_dist=.6)}
# ---------- chair with a carved back and a leather seat
def chair():
    k=R(); L=1.45
    for s in (-1,1):
        k.rev((s*.68,0,-.68),(0,1,0),[(0,0),(0,.05),(.03,.075),(.10,.080),(.15,.052),(.22,.050),(.70,.088),(.90,.098),(.96,.070),(1.00,.105),(1.05,.105),(1.09,.07),(1.13,.095)],12,'v'); k.bar((s*.68-.10,1.11,-.78),(s*.68+.10,1.40,-.58),'v',.02)
        # one piece: back leg, then up into the back
        y=np.array([0,.35,.75,1.15,1.45,1.9,2.4,2.9,3.35,3.62]); z=np.array([.98,.86,.76,.71,.71,.745,.81,.89,.96,.985]); x=np.array([.70,.68,.665,.66,.66,.665,.69,.70,.66,.56])
        k.swept(np.c_[s*x,y,z],lambda t:rrect(.075-.012*t,.085-.02*t,.035,2),'v',(0,0,1))
    k.bar((-.62,1.13,-.755),(.62,1.38,-.62),'h',.02); k.bar((-.62,1.13,.64),(.62,1.38,.75),'h',.02)
    for s in (-1,1): k.bar((min(s*.73,s*.61),1.13,-.60),(max(s*.73,s*.61),1.38,.64),'z',.02)
    for s in (-1,1): k.tube([(s*.68,.42,-.66),(s*.68,.44,.84)],.042,7,'z')
    k.rev((-.68,.44,.08),(1,0,0),[(0,.036),(.40,.045),(.58,.036),(.62,.062),(.68,.075),(.74,.062),(.78,.036),(.96,.045),(1.36,.036)],8,'h')
    # crest rail, bowed and dipped
    t=np.linspace(-1,1,17); k.swept(np.c_[t*.66,3.56+.10*np.cos(t*PI*1.0)*.7+.05*np.cos(t*PI/2),.965+.075*(1-t*t)],lambda u:rrect(.055,.13+.05*np.cos((u*2-1)*PI/2),.045,3),'h',(0,1,0))
    t=np.linspace(-1,1,9); k.swept(np.c_[t*.63,np.full(9,1.72),.735+.05*(1-t*t)],rrect(.035,.055,.02,2),'h')
    # vase shaped splat, with a hole in it
    def splat(p):
        x,y=np.abs(p[...,0]),p[...,1]; u=(y-1.70)/1.80; w=.13+.115*np.exp(-((u-.60)/.20)**2)+.06*np.exp(-((u-1.02)/.10)**2)+.03*np.exp(-((u-.05)/.08)**2); z0=.775+.055*u+.17*u*u; d=np.maximum((x-w)*.85,np.maximum(1.66-y,y-3.52)); hole=np.minimum(((x/.055)**2+((y-2.92)/.17)**2)**.5-1,((x/.035)**2+((y-2.42)/.10)**2)**.5-1)*.05; return np.maximum(np.maximum(d,np.abs(p[...,2]-z0)-.032),-hole)
    k.sdf(splat,(-.34,1.62,.68),(.34,3.58,1.10),.024,430,'v',.5)
    # seat: a stuffed pad, dented where people sat
    def pad(p):
        x,y,z=p[...,0],p[...,1],p[...,2]; r=np.hypot(x*1.05,(z+.08)); top=.165-.055*np.exp(-(r/.38)**2); d=((np.abs(x)/.80)**7+(np.abs(z+.005)/.79)**7)**(1/7)-1; dome=(1-np.clip(d+1,0,1)**6)*.5+.5; return np.maximum(d*.75,np.abs(y-1.42)-top*dome*np.where(y>1.42,1.,.45))
    k.sdf(pad,(-.86,1.32,-.86),(.86,1.64,.86),.036,420,'seat',.8)
    k.tube([(x_,1.40,z_) for x_,z_ in rrect(.795,.785,.12,3)]+[(.795,1.40,.665)],.020,4,'pipe',False)
    w=lambda P,N:.9*np.clip((P[:,1]-3.45)*5,0,1)+.6*np.clip(1-P[:,1]/.5,0,1)
    M=dict(v=wood(**OAK,worn=w),h=wood(**OAK,ax=0,worn=w),z=wood(**OAK,ax=2),seat=leather('4a1d16'),pipe=leather('35140f')); return {'Chair':bake(k.P,1024,M,'Chair',extra=ground(),ao_dist=.5)}
# ---------- table: a top with a moulded edge and rails under it, and one turned leg, put together to any size
def top(w,d,name,r=.16):
    k=R(); k.slab(w,d,[(-.02,-.10),(0,-.055),(.02,-.030),(.045,-.030),(.06,-.045),(.085,-.03),(.11,-.004),(.14,0),(.165,-.012),(.185,-.035),(.192,-.07)],'t',r,4)
    # planks: seams come from the picture. rails
    a,b=w-.30,d-.30
    for s in (-1,1): k.bar((-a+.05,-.42,s*b-.05),(a-.05,-.01,s*b+.05),'t',.015); k.bar((s*a-.05,-.42,-b+.05),(s*a+.05,-.01,b-.05),'z',.015)
    base=wood(**OAK,ax=0,dust=.18,worn=lambda P,N:.55*np.clip(fbm(P+3,1.1,4)*2.2,0,1)*(N[:,1]>.5)+.7*(np.maximum(np.abs(P[:,0])-w+.06,np.abs(P[:,2])-d+.06)>0),gloss=.36)
    def topw(P,N,A,ao):
        c,h,r_=base(P,N,A,ao); n=max(3,round(d*2/.62)); u=(P[:,2]+d)/(2*d)*n; e=np.abs(u-np.round(u))*(2*d/n); on=(N[:,1]>.6)&(np.round(u)>0)&(np.round(u)<n); g=np.where(on,np.clip(1-e/.012,0,1),0); tone=(noise(np.stack([np.floor(u)*5.3,np.full(len(P),2.2),np.full(len(P),4.1)],1))*.16)*(N[:,1]>.6); c=c*(1+tone)[:,None]*(1-.75*g)[:,None]
        rg=np.random.default_rng(6); ring=np.zeros(len(P))
        for _ in range(5): cx,cz=rg.uniform(-w*.8,w*.8),rg.uniform(-d*.7,d*.7); q=np.hypot(P[:,0]-cx,P[:,2]-cz); ring=np.maximum(ring,np.exp(-((q-.17)/.014)**2)*rg.uniform(.2,.5)*np.clip(.6+fbm(P,4.,3)*2,0,1))
        c=c+(srgb('b79b7c')-c)*(ring*(N[:,1]>.6)*.6)[:,None]; return c,h-.006*g,np.clip(r_+.2*ring,0,1)
    return {name:bake(k.P,1024,dict(t=topw,z=wood(**OAK,ax=2)),name,ao_dist=.5)}
def leg():
    k=R(); k.bar((-.15,2.16,-.15),(.15,2.80,.15),'v',.02)
    k.rev((0,0,0),(0,1,0),[(0,0),(0,.075),(.03,.11),(.09,.125),(.15,.11),(.19,.07),(.23,.065),(.27,.10),(.31,.10),(.35,.075),(.50,.085),(1.10,.135),(1.42,.150),(1.60,.125),(1.66,.075),(1.70,.075),(1.74,.125),(1.80,.140),(1.86,.125),(1.90,.08),(1.98,.085),(2.04,.13),(2.12,.145),(2.18,.12)],14,'v')
    return {'TableLeg':bake(k.P,512,dict(v=wood(**OAK,worn=lambda P,N:.8*np.clip(1-P[:,1]/.5,0,1))),'TableLeg',extra=ground(),ao_dist=.4)}
# ---------- bedside table
def nightstand():
    k=R(); w,d=.88,.83
    for x in (-1,1):
        for z in (-1,1):
            a=np.array([x,0,z*.95]); t=np.linspace(0,1,8); k.swept([np.array([x*.70,0,z*.66])+np.array([x,0,z])*.13*(np.sin(PI*(1-u)*1.05)**1.0*.55+(1-u)**6*.75-.15*np.sin(PI*u))+np.array([0,.50*u,0]) for u in t],lambda u:rrect(.050+.055*u**1.4,.050+.055*u**1.4,.035,2),'v',(1,0,0) if False else (0,0,1))
    k.slab(w-.06,d-.06,[(.44,-.02),(.45,.02),(.50,.03),(.53,.0),(.56,-.02)],'h',.05); k.slab(w-.08,d-.08,[(.54,0),(1.66,0)],'v',.05,cap=(0,0))
    k.slab(w,d,[(1.64,-.07),(1.66,-.02),(1.70,.0),(1.72,-.01),(1.75,.03),(1.79,.055),(1.83,.06),(1.86,.045),(1.88,.02),(1.885,-.03)],'t',.09,4)
    for a,b in ((.62,1.08),(1.14,1.58)):
        def dr(p,a=a,b=b):
            x,y,z=p[...,0],p[...,1],p[...,2]; q=np.maximum(np.abs(x)-.64,np.abs(y-(a+b)/2)-(b-a)/2); s=.03*np.clip(-q/.05,0,1)-.030*np.clip((-q-.05)/.02,0,1)+.028*np.clip((-q-.085)/.05,0,1); return np.maximum(q,np.maximum(-(z+d-.08+s),z+d-.12))
        k.sdf(dr,(-.70,a-.05,-d-.02),(.70,b+.05,-d+.16),.020,420,'h',.4)
        for x in (0,): k.rev((x,(a+b)/2,-d+.045),(0,0,-1),[(0,.05),(.015,.055),(.025,.03),(.06,.028),(.085,.055),(.11,.058),(.135,.03),(.14,0)],12,'brass')
    M=dict(v=wood(**OAK),h=wood(**OAK,ax=0),t=wood(**OAK,ax=0,dust=.2,worn=lambda P,N:.5*np.clip(fbm(P,1.4,4)*2,0,1)),brass=old_brass('8a6a34','33271a')); return {'Nightstand':bake(k.P,1024,M,'Nightstand',extra=ground(),ao_dist=.4)}
# ---------- curtain: gathered at the top, folds that wander on the way down
def curtain(w,name,folds,seed):
    k=R(); r=np.random.default_rng(seed); H=7.3; nx,ny=folds*10+1,15; ph=r.uniform(0,6.28,8); V=[];
    def pt(u,v):    # u across, v down from the top
        g=.90+.10*np.cos(v*PI)*.6+.06*np.sin(v*5+ph[0]); x=(u-.5)*w*g+.05*np.sin(v*4+ph[1])*(v>.02); fr=u*folds*2*PI+.9*np.sin(v*2.6+ph[2])*v+.5*np.sin(u*7+ph[3]); am=(.045+.085*min(v*2.2,1))*(1+.35*np.sin(u*9+ph[4])); z=am*(np.sin(fr)+.30*np.sin(2*fr+ph[5]))+.035*np.sin(v*7+u*5+ph[6])*v; y=H/2-v*H+(.05*np.sin(fr+1)+.07*np.sin(u*6+ph[7]))*max(v-.85,0)/.15; return x,y,z
    vs=np.r_[0,.02,.045,np.linspace(.09,1,ny-3)]; P=np.array([[pt(u,v) for u in np.linspace(0,1,nx)] for v in vs]); F=[]
    for i in range(len(vs)-1):
        for j in range(nx-1): a=i*nx+j; F+=[(a,a+1,a+nx+1),(a,a+nx+1,a+nx)]
    V=P.reshape(-1,3); F=np.array(F); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); F=F if g[:,2].mean()<0 else F[:,::-1]; k.add(V+[0,0,-.012],F,'cloth'); k.add(V+[0,0,.012],F[:,::-1],'cloth')
    for i in range(folds+1): x=(i/folds-.5)*w*.93; k.ring((x,H/2+.07,0),(1,0,.25),.105,.017,12,5,'brass')
    def cloth(P,N,A,ao):
        g=fbm(P*np.array([1,.25,1]),2.4,5); f=np.clip((P[:,1]+H/2)/.9,0,1); c=srgb('4d1512')*(1+.26*g)[:,None]; c=c+(srgb('6e4636')-c)*(.32*np.clip((fbm(P+4,.9,5)-.05)*3,0,1))[:,None]; c=c*(.55+.45*f)[:,None]; we=noise(P*np.array([60,8,60.]))*.5+noise(P*np.array([14,70,14.]))*.5; return c*(1+.08*we)[:,None]*(.25+.75*ao[:,None]),.0012*we,np.full(len(P),.95)
    return {name:bake(k.P,1024,dict(cloth=cloth,brass=old_brass('8a6a34','33271a')),name,ao_dist=.35)}
# ---------- steel locker, front at -z
def locker(name='Locker',ajar=0.):
    k=R(); W,D,H=1.0,.85,6.4
    k.slab(W-.012,D-.012,[(0,-.03),(.05,-.03),(.07,-.012),(.09,0),(H-.06,0),(H-.02,-.015),(H,-.05)],'paint',.055,3) if not ajar else None
    if ajar:
        for a,b in (((-W+.01,.05,-D+.05),(-W+.05,H,D-.01)),((W-.05,.05,-D+.05),(W-.01,H,D-.01)),((-W+.01,.05,D-.05),(W-.01,H,D-.01)),((-W+.01,H-.05,-D+.05),(W-.01,H,D-.01)),((-W+.01,0,-D+.05),(W-.01,.12,D-.01)),((-W+.04,5.0,-D+.12),(W-.04,5.05,D-.04))): k.bar(a,b,'paint' if a[1]!=5.0 else 'dark',.012)
        for x in (-.4,.1): k.tube([(x,4.98,.1),(x,4.80,.1),(x,4.74,.06),(x,4.80,.0)],.018,5,'steel')
    i0=len(k.P); y0,y1=.16,6.24; w=.93
    def door(p):
        x,y,z=p[...,0],p[...,1],p[...,2]; q=np.maximum(np.abs(x)-w,np.maximum(y0-y,y-y1)); s=np.sqrt(np.maximum(q+.05,0)**2)*.55; o=.0
        for c in (5.18,5.40,5.62,.62,.84): u=(y-c)/.085; o=o+.060*np.clip(1-np.abs(u-.15),0,1)**.8*np.clip((.52-np.abs(x))*14,0,1)*(np.abs(u)<1)*(u<.55)
        rib=.018*np.clip(1-np.abs(np.abs(x)-.68)/.035,0,1)*np.clip((np.minimum(y-.45,5.95-y))*8,0,1); return np.maximum(q,np.maximum(-(z+D+.030+o+rib-s)*.8,z+D-.035))
    k.sdf(door,(-1.0,.08,-D-.14),(1.0,6.32,-D+.08),.034,1150,'paint',.35)
    k.bar((.62,2.95,-D-.075),(.80,3.58,-D-.03),'steel',.02); k.tube([(.71,3.44,-D-.07),(.71,3.40,-D-.15),(.71,3.12,-D-.16),(.71,3.06,-D-.07)],.030,6,'steel'); k.bar((-.24,4.62,-D-.052),(.24,4.84,-D-.025),'plate',.01)
    for y in (1.0,3.2,5.4): k.tube([(-.955,y-.13,-D-.02),(-.955,y+.13,-D-.02)],.034,6,'steel')
    if ajar: k.move(i0,rot('y',ajar),(0,0,0),(-.955,0,-D-.02))
    M=dict(paint=rusty('46524e',-.20,.50,'8b8f88'),steel=steel('7a7a74'),plate=dull('b7a47c',.6,.1),dark=dull('151716',.9)); return {name:bake(k.P,1024,M,name,extra=ground(),ao_dist=.4)}
# ---------- mug and kettle
def mug():
    k=R(); k.rev((0,0,0),(0,1,0),[(0,0),(0,.115),(.012,.135),(.03,.142),(.06,.150),(.30,.160),(.345,.163),(.358,.158),(.355,.148),(.33,.142),(.27,.140),(.268,0)],24,'cup')
    t=np.linspace(0,1,11); k.tube([(.150+.13*np.sin(PI*u)**.8,.29-.20*u,0) for u in t],[.026 if 0<i<10 else .034 for i in range(11)],7,'cup')
    st=lambda P,N:((np.hypot(P[:,0],P[:,2])<.139)*(P[:,1]<.275)*(N[:,1]>.5)*1.+.75*np.exp(-((P[:,1]-.300)/.006)**2)*(np.hypot(P[:,0],P[:,2])<.15)+.5*np.exp(-((np.arctan2(P[:,2],P[:,0])-2.2)/.10)**2)*np.clip(P[:,1]*4-.1,0,1),'2a150b')
    return {'Mug':bake(k.P,512,dict(cup=enamel('d8cdb4','6b5b48',-.05,st)),'Mug',ao_dist=.15)}
def kettle():
    k=R(); k.rev((0,0,0),(0,1,0),[(0,0),(0,.33),(.02,.36),(.05,.385),(.14,.40),(.26,.385),(.38,.34),(.47,.27),(.50,.235),(.505,.215)],26,'pot'); k.rev((0,.49,0),(0,1,0),[(0,.235),(.015,.24),(.03,.215),(.06,.17),(.085,.09),(.095,.03),(.12,.028),(.135,.055),(.165,.062),(.19,.035),(.195,0)],20,'pot')
    k.tube([(.30,.16,0),(.42,.21,0),(.50,.32,0),(.56,.43,0),(.63,.485,0)],[.105,.085,.062,.050,.044],10,'pot')
    a=np.linspace(-.05,PI+.05,13); k.tube([(-.30*np.cos(q)*1.0,.42+.42*np.sin(q),0) for q in a],.020,6,'wire'); k.tube([(-.13,.832,0),(0,.845,0),(.13,.832,0)],[.036,.044,.036],8,'grip')
    soot=lambda P,N:(np.clip(1-P[:,1]/.16,0,1)*.9,'14110f'); return {'Kettle':bake(k.P,512,dict(pot=enamel('4f6a62','1c1815',.06,soot),wire=steel('6b6862'),grip=wood('1d0f08','44271a',0)),'Kettle',ao_dist=.25)}
# ---------- pot with a neglected cast iron plant
def plant():
    k=R(); k.rev((0,0,0),(0,1,0),[(0,0),(0,.62),(.03,.66),(.08,.70),(.11,.70),(.12,.60),(.12,0)],28,'pot')
    k.rev((0,.10,0),(0,1,0),[(0,.40),(.04,.44),(.10,.42),(.16,.46),(.45,.62),(.75,.70),(.95,.70),(1.06,.65),(1.12,.64),(1.17,.70),(1.22,.76),(1.28,.765),(1.32,.735),(1.32,.675),(1.24,.655),(1.18,.64)],32,'pot');
    for i in range(16): a=2*PI*i/16; d=np.array([np.cos(a),0,np.sin(a)]); k.tube([d*.655+[0,.60,0],d*.722+[0,.82,0],d*.722+[0,1.04,0],d*.665+[0,1.14,0]],[.02,.055,.055,.02],5,'pot')
    r=np.random.default_rng(12); k.sdf(lambda p:np.maximum(np.hypot(p[...,0],p[...,2])-.65,p[...,1]-1.32-.05*fbm(p,3.,3)-.05*np.exp(-(np.hypot(p[...,0],p[...,2])/.3)**2)),(-.7,1.20,-.7),(.7,1.48,.7),.05,260,'soil')
    n=17
    for i in range(n):
        a=2*PI*i/n*2.618*1.0+r.uniform(-.25,.25); d=np.array([np.cos(a),0,np.sin(a)]); s=np.array([-d[2],0,d[0]]); L=r.uniform(1.9,2.9); dead=r.random()<.38; lean=r.uniform(.35,.62) if i%3 else r.uniform(.12,.25); droop=r.uniform(.55,1.0)*(1.75 if dead else 1.); tw=r.uniform(-.5,.5); m=11; mid=[];wd=[]
        p=d*r.uniform(.03,.20)+[0,1.33,0]; an=PI/2-lean*.55
        for j in range(m):
            u=j/(m-1); mid.append(p.copy()); wd.append(.020+(.0 if u<.24 else .150*np.sin(PI*np.clip((u-.24)/.76,0,1)**.72)**.9)*(1-.25*dead)); an-=(.05+droop*2.1*u**1.7/m*1.6)*(1.0); p=p+(d*np.cos(an)+np.array([0,np.sin(an),0])+s*.10*np.sin(u*3+tw*4))*L/m
        mid=np.array(mid); V=[];T=np.gradient(mid,axis=0); T/=np.linalg.norm(T,axis=1)[:,None]
        for j in range(m):
            u=j/(m-1); q=s*np.cos(tw*u)+np.cross(T[j],s)*np.sin(tw*u); up=np.cross(q,T[j]); up=up if up[1]>-.2 else -up; w=wd[j]; wav=.022*np.sin(u*17+i)*(w>.05)
            for e,h in ((-1,.35),(-.5,.10),(0,0),(.5,.10),(1,.35)): V.append(mid[j]+q*w*e+up*(w*h*(1.6 if dead else .8)+wav*e))
        V=np.array(V); F=[]
        for j in range(m-1):
            for e in range(4): b=j*5+e; F+=[(b,b+1,b+6),(b,b+6,b+5)]
        F=np.array(F); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); F=F if g[:,1].mean()>0 else F[:,::-1]; A=np.repeat(np.linspace(0,1,m),5)[:,None]; E=np.tile([-1,-.5,0,.5,1.],m)[:,None]
        for off,G in ((.004,F),(-.004,F[:,::-1])): k.P.append({'v':V+[0,off,0],'f':G,'mat':'dead' if dead else 'leaf','a':np.c_[A,E]})
    def leaf(dead):
        def f(P,N,A,ao):
            u,e=A[:,0],A[:,1]; g=fbm(P,3.,4); st=.5+.5*np.sin(e*26); c=srgb('2b3b1c')*(1+.25*g)[:,None]*(.86+.14*st)[:,None]; c=c+(srgb('55602f')-c)*(.5*np.exp(-(e/.10)**2))[:,None]; dry=np.clip((u-.70)*3.2+(np.abs(e)-.70)*1.6+fbm(P+4,2.4,4)*1.6-.35,0,1); dry=np.clip(dry+.85,0,1) if dead else dry; c=c+(srgb('6e5530')*(1+.35*g)[:,None]-c)*dry[:,None]; c=c+(srgb('30200f')-c)*(np.clip((u-.90)*8,0,1)*.8)[:,None]; du=np.clip(N[:,1],0,1)**2*.22; c=c+(srgb('6d675a')-c)*du[:,None]; return c*(.35+.65*ao[:,None]),.002*st,.55+.3*dry
        return f
    glaze=lambda P,N:(np.clip(1-(P[:,1]-.1)/.5,0,1)*.45,'2a1a10'); M=dict(pot=enamel('3d5147','a08a66',-.02,glaze),soil=dull('1d140d',1.,.3,.01,14.),leaf=leaf(False),dead=leaf(True)); return {'Plant':bake(k.P,1024,M,'Plant',extra=ground(),ao_dist=.45,island=.004)}
# ---------- laundry cart
def cart():
    k=R(); W,D=1.68,.96; zt=2.92;
    k.tube([(x,zt,z) for x,z in np.vstack([rrect(W,D,.22,5),rrect(W,D,.22,5)[:1]])],.055,8,'steel',False); k.tube([(x,.62,z) for x,z in np.vstack([rrect(W-.10,D-.08,.18,4),rrect(W-.10,D-.08,.18,4)[:1]])],.050,7,'steel',False)
    for sx in (-1,1):
        for sz in (-1,1):
            k.tube([(sx*(W-.05),zt,sz*(D-.05)),(sx*(W-.12),.62,sz*(D-.10))],.042,7,'steel'); c=np.array([sx*(W-.20),0,sz*(D-.17)]); k.tube([c+[0,.62,0],c+[0,.50,0]],.05,7,'steel'); k.bar(c+[-.08,.24,-.105],c+[.08,.52,-.085],'steel',.008); k.bar(c+[-.08,.24,.085],c+[.08,.52,.105],'steel',.008); k.rev(c+[.02*sx,.225,-.075],(0,0,1),[(0,0),(0,.13),(.015,.195),(.035,.222),(.115,.222),(.135,.195),(.15,.13),(.15,0)],18,'rubber')
    k.tube([(W+.02,zt-.05,-.55),(W+.20,zt+.10,-.50),(W+.24,zt+.12,0),(W+.20,zt+.10,.50),(W+.02,zt-.05,.55)],.045,7,'steel')
    ang=lambda x,z:np.arctan2(z/D,x/W)
    def bag(p,g=0.):
        x,y,z=p[...,0],p[...,1],p[...,2]; u=np.clip((y-.52)/2.4,0,1); sag=.06*np.sin(PI*u)+.035*np.sin(ang(x,z)*11+u*2)*np.sin(PI*u)**.7-.14*(1-u)**2; w,d=W-.035+sag*1.2-g,D-.035+sag-g; e=((np.abs(x)/w)**5+(np.abs(z)/d)**5)**.2-1; return e*np.minimum(w,d)*.85
    def bagf(p): y=p[...,1]; o=np.maximum(bag(p),.50+.05*np.cos(p[...,0]*2)-y); return np.maximum(o,y-2.84)
    k.sdf(bagf,(-1.9,.40,-1.2),(1.9,3.0,1.2),.050,1500,'canvas',.6)
    k.tube([(x,zt,z) for x,z in np.vstack([rrect(W,D,.22,5),rrect(W,D,.22,5)[:1]])],[.085]*25,7,'canvas',False)
    blobs=[(-.9,2.66,-.2,.75,.42,.62),(.1,2.80,.15,.85,.50,.70),(1.0,2.64,-.1,.62,.40,.68),(-.4,2.72,.5,.6,.38,.36),(.55,2.70,-.5,.6,.40,.36)]
    def linen(p):
        o=np.full(p.shape[:-1],9.)
        for x,y,z,a,b,c in blobs: o=smin(o,ell(p,(x,y,z),(a,b,c)),.10)
        w=p+np.stack([noise(p,1.3),noise(p+3,1.3),noise(p+6,1.3)],-1)*.35; o=o+.085*np.abs(noise(w*np.array([1,1.4,1]),2.6))-.02+.030*np.abs(noise(w,6.)); return np.maximum(np.maximum(o,bag(p,.09)),2.30-p[...,1])
    k.sdf(linen,(-1.8,2.24,-1.1),(1.8,3.42,1.1),.046,1500,'linen',.6)
    # one sheet hangs over the side
    n=9; m=13; V=[]
    for j in range(m):
        t=j/(m-1)*1.75
        for i in range(n):
            u=i/(n-1)-.5; f=.045*np.sin(u*15+.6)*min(t*1.6,1); x=.55+u*(1.05-.10*t)+.05*np.sin(t*3);
            if t<.42: q=(x,2.90+.13*np.cos(t/.42*PI/2)+.03,-D+.32-t*.85)
            else: q=(x,3.01-(t-.42)*1.0+.05*np.sin(u*5)*(t>1.5),-D-.12-f-.02*np.sin(t*4))
            V.append(q)
    V=np.array(V);F=[]
    for j in range(m-1):
        for i in range(n-1): b=j*n+i; F+=[(b,b+1,b+n+1),(b,b+n+1,b+n)]
    F=np.array(F); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); F=F if g[-1,2]<0 else F[:,::-1]; k.add(V,F,'linen'); k.add(V+[0,-.012,.012],F[:,::-1],'linen')
    def canvas(P,N,A,ao):
        g=fbm(P,1.5,5); we=noise(P*np.array([26,26,26.])); c=srgb('8a7d64')*(1+.16*g+.05*we)[:,None]; st=np.clip((fbm(P+6,1.1,5)-.06)*3.2,0,1)*np.clip(1.25-P[:,1]*.4,0,1); c=c+(srgb('4a3a28')-c)*(.62*st)[:,None]; sm_=np.exp(-((np.abs(P[:,0])-.6)/.012)**2)*(np.abs(P[:,2])>.7); c=c*(1-.4*sm_)[:,None]; return c*(.28+.72*ao[:,None]),.003*we-.006*sm_,np.full(len(P),.95)
    def lin(P,N,A,ao): g=fbm(P,2.,5); s=np.clip((fbm(P+11,1.2,5)-.10)*3,0,1); c=srgb('b9ae98')*(1+.10*g)[:,None]; c=c+(srgb('7d6444')-c)*(.45*s)[:,None]; return c*(.30+.70*ao[:,None]),.0015*noise(P,34.),np.full(len(P),.96)
    return {'LaundryCart':bake(k.P,1024,dict(steel=steel('77787a',.02),canvas=canvas,linen=lin,rubber=dull('17181a',.7)),'LaundryCart',extra=ground(),ao_dist=.5)}
# ---------- a flight of 20 steps going down toward +z; the edge of the first tread is at y 0, z 0
def stairs():
    k=R(); n=20; ri,ru=.5,1.; xs=np.array([-2.5,-2.2,-1.7,-1.15,-.55,0,.55,1.15,1.7,2.2,2.5]); pr=[]
    for i in range(n):
        y,z=-i*ri,i*ru
        for dy,dz,nose in ((-.050,.055,0),(-.012,.02,0),(0,.13,0),(0,.60,.5),(0,.86,1),(-.004,.97,1),(-.030,1.045,1),(-.075,1.065,1),(-.115,1.045,.6),(-.135,.985,0),(-.40,.985,0)): pr.append((y+dy,z+dz,nose,i))
    r=np.random.default_rng(4); V=[]
    for y,z,s,i in pr:
        for x in xs: dip=.040*np.exp(-(x/1.25)**2)*s*(.8+.4*np.sin(i*2.3)); chip=.05*(r.random()<.05)*(s==1); V.append((x,y-dip-chip*.6,z-chip))
    V=np.array(V); m=len(xs); F=[]
    for j in range(len(pr)-1):
        for i in range(m-1): b=j*m+i; F+=[(b,b+1,b+m+1),(b,b+m+1,b+m)]
    F=np.array(F); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); F=F if g[:,1].sum()>0 else F[:,::-1]; k.add(V,F,'step')
    # smooth underside
    a=np.array([(-2.5,-.62,-.02),(2.5,-.62,-.02),(2.5,-10.62,20.0),(-2.5,-10.62,20.0)]); k.add(a,np.array([(0,1,2),(0,2,3)]) if np.cross(a[1]-a[0],a[2]-a[0])[1]<0 else np.array([(0,2,1),(0,3,2)]),'under')
    # skirting boards that follow the slope
    for s in (-1,1):
        sec=[(-.05,-.75),(.05,-.75),(.05,.36),(.035,.40),(.035,.44),(.0,.47),(-.05,.47)]; k.swept([(s*2.45,.14,-.05),(s*2.45,-.36-4.5,9.95),(s*2.45,-9.86,19.95)],[(q[0]*(1 if s>0 else 1),q[1]) for q in (sec if s<0 else [(-a_,b_) for a_,b_ in sec[::-1]])],'skirt')
    def step(P,N,A,ao):
        i=np.floor(P[:,2]+1e-6); u=P[:,2]-i; g=fbm(P,1.6,5); sp=noise(P,22.)*.5+noise(P,48.)*.5; c=srgb('6d695f')*(1+.16*g+.10*sp)[:,None]; tread=N[:,1]>.6; w=np.exp(-(P[:,0]/1.35)**2); c=c+(srgb('8d877a')-c)*(.50*w*tread*np.clip(.6+fbm(P+3,2.,4)*1.4,0,1))[:,None]
        gr=np.clip((np.abs(P[:,0])-1.35)/1.1,0,1)*.6+np.clip(1-u/.22,0,1)*.6*tread; c=c+(srgb('26221c')-c)*np.clip(gr*(.8+g),0,.8)[:,None]; ris=np.abs(N[:,2])>.6; c=np.where((ris&(u>.9))[:,None],c*.72,c)
        cr=np.clip(1-np.abs(fbm(P+9,.55,5))*34,0,1)*np.clip((fbm(P+21,.45,3)-.05)*5,0,1); c=c*(1-.55*cr)[:,None]; st=np.where(tread,np.maximum(np.exp(-((u-.70)/.028)**4),np.exp(-((u-.80)/.028)**4)),0)*(np.abs(P[:,0])<2.15); wo=np.clip(.75+fbm(P+1,3.,4)*2-.7*w,0,1); c=c+(srgb('17150f')-c)*(st*np.clip(wo+.25,0,1)*.85)[:,None]
        return c*(.30+.70*ao[:,None]),.005*sp+.004*g-.012*cr-.008*st,np.clip(.88-.18*w*tread,0,1)
    sk=wood('1e0f09','43261a',ax=2,dust=.5); d=bake(k.P,2048,dict(step=step,under=dull('57503f',.95,.22,.006,14.),skirt=sk),'StairFlight',ao_dist=.7,island=.003); d['normal']=d['normal'].resize((1024,1024),Image.LANCZOS); return {'StairFlight':d}
# ---------- round handrail on brackets, along z, 22.36 long; the wall is at +x
def rail():
    k=R(); L=11.18; z=np.linspace(-L+.18,L-.18,14); k.tube([(.16,-.02,-L-.0),(.06,-.0,-L+.03)]+[(0,0,q) for q in z]+[(.06,0,L-.03),(.16,-.02,L)],.105,10,'wood')
    for q in (-9.6,-4.8,0,4.8,9.6): k.tube([(0,-.08,q),(0,-.19,q),(.05,-.27,q),(.17,-.29,q)],.026,6,'iron'); k.rev((.17,-.29,q),(-1,0,0),[(0,.10),(.012,.10),(.02,.085),(.03,.04),(.05,.03)],12,'iron'); k.bar((-.045,-.10,q-.10),(.045,-.075,q+.10),'iron',.008)
    return {'StairRail':bake(k.P,1024,dict(wood=wood('26120a','5e3320',ax=2,dust=.3,wear='a87848',worn=lambda P,N:.6*np.clip(N[:,1],0,1),gloss=.30),iron=old_brass('5a4c34','241d14')),'StairRail',ao_dist=.3)}
def coping():   # sits on the middle wall, 1 wide, 24 long
    k=R(); k.swept([(0,0,z) for z in np.linspace(-12.04,12.04,9)],[(-.56,-.10),(-.60,-.07),(-.60,-.03),(-.57,.0),(-.60,.05),(-.60,.10),(-.52,.15),(-.30,.185),(0,.20),(.30,.185),(.52,.15),(.60,.10),(.60,.05),(.57,.0),(.60,-.03),(.60,-.07),(.56,-.10)],'wood')
    return {'StairCoping':bake(k.P,1024,dict(wood=wood('26120a','5e3320',ax=2,dust=.45,worn=lambda P,N:.45*np.clip(N[:,1],0,1),gloss=.36)),'StairCoping',ao_dist=.3)}
# ---------- lamps
def bulkhead():   # an oval ship's lamp behind a wire cage, on a wall at +z. The glass is its own part.
    k=R(); el=lambda a,b,z,n=26:np.array([(a*np.cos(t),b*np.sin(t),z) for t in np.linspace(0,2*PI,n,endpoint=False)])
    k.loft([el(.74,.50,.0),el(.76,.52,-.03),el(.75,.51,-.09),el(.68,.45,-.13),el(.64,.41,-.16),el(.62,.39,-.20),el(.57,.345,-.205),el(.55,.33,-.12)],'iron',(0,0)); q=el(.56,.335,-.12); k.loft([q,q*[.01,.01,1]],'white',(0,0),flip=False)
    for s in (-1,1): k.rev((s*.665,0,-.10),(0,0,-1),[(0,.05),(.035,.05),(.045,.03),(.05,0)],8,'iron')
    for x in (-.30,0,.30): h=.375*np.sqrt(1-(x/.62)**2); k.tube([(x,h*np.cos(t),-.19-.23*np.sin(t)*np.sqrt(1-(x/.66)**2)) for t in np.linspace(0,PI,11)],.017,5,'iron')
    k.tube([(.60*np.cos(t),0,-.19-.24*np.sin(t)) for t in np.linspace(0,PI,13)],.017,5,'iron')
    k.tube([(0,.48,-.06),(0,.62,-.06),(0,2.6,-.06)],.045,7,'iron',False); k.rev((0,.46,-.06),(0,1,0),[(0,.08),(.10,.08),(.12,.05)],10,'iron')
    g=R(); g.loft([el(.54,.325,-.12),el(.535,.32,-.20),el(.49,.29,-.27),el(.38,.22,-.325),el(.20,.12,-.355),el(.02,.012,-.36)],'glass',(0,0))
    gl=lambda P,N,A,ao:(srgb('ffe9c2')*(.86+.10*np.sin(P[:,0]*70))[:,None]*(.75+.25*np.clip(1-np.hypot(P[:,0]/.6,P[:,1]/.4),0,1))[:,None],.003*np.sin(P[:,0]*70),np.full(len(P),.25))
    return {'WallLampBody':bake(k.P,512,dict(iron=rusty('2d312c',-.12,.5,'6f6a5c'),white=enamel('cfc6ae')),'WallLampBody',ao_dist=.2),'WallLampGlass':bake(g.P,256,dict(glass=gl),'WallLampGlass',ao_dist=.05)}
def fixture():   # tube light housing, 3 long, hangs under y 0. The glowing tube is a part of its own at y -.19
    k=R(); a=np.linspace(0,PI,9); sec=[(.30*np.cos(t),-.13+.13*np.sin(t)**.8) for t in a][::-1]; sec=[(-.30,-.135)]+sec+[(.30,-.135),(.27,-.15),(.16,-.095),(-.16,-.095),(-.27,-.15)]; k.swept([(x,0,0) for x in (-1.42,-1.38,0,1.38,1.42)],lambda u:[(p[0]*(.94 if u in(0,1) else 1),p[1]*(.94 if u in(0,1) else 1)) for p in sec],'steel')
    for s in (-1,1): k.bar((s*1.44-.07,-.27,-.10),(s*1.44+.07,-.06,.10),'cap',.03); k.tube([(s*.8,-.01,0),(s*.8,.10,0)],.05,8,'steel')
    return {'TubeFixture':bake(k.P,512,dict(steel=enamel('77715f','3a2a1c',.10),cap=dull('2a2722',.6)),'TubeFixture',ao_dist=.2)}
KK=dict(Wardrobe=wardrobe,WardrobeOpen=lambda:wardrobe(True,'WardrobeOpen'),Chair=chair,TableTopL=lambda:top(4.,1.6,'TableTopL'),TableTopS=lambda:top(1.4,1.3,'TableTopS',.13),TableLeg=leg,Nightstand=nightstand,CurtainA=lambda:curtain(1.4,'CurtainA',5,3),CurtainB=lambda:curtain(2.2,'CurtainB',7,8),Locker=locker,LockerAjar=lambda:locker('LockerAjar',72.),Mug=mug,Kettle=kettle,Plant=plant,LaundryCart=cart,StairFlight=stairs,StairRail=rail,StairCoping=coping,WallLamp=bulkhead,TubeFixture=fixture)
CAM=dict(Wardrobe=[((5,5,-9),(0,3.7,0)),((1.2,4.6,-4.2),(.1,3.8,-1))],WardrobeOpen=[((-5,5,-9),(0,3.6,-.6))],Chair=[((2.8,3.6,-4.4),(0,1.8,0)),((-2.8,3.2,4.2),(0,1.9,.2))],TableTopL=[((5,4,-6),(0,0,0))],TableTopS=[((2.4,2.4,-3.4),(0,0,0))],TableLeg=[((2,2.4,-4.5),(0,1.4,0))],Nightstand=[((2.4,2.7,-3.6),(0,.95,0))],CurtainA=[((3,1,-10),(0,0,0))],CurtainB=[((-3,1,-10),(0,0,0))],Locker=[((4,4.6,-9),(0,3.2,0))],LockerAjar=[((3,4.6,-9),(-.3,3.2,-.6))],Mug=[((.7,.75,-.8),(.04,.17,0))],Kettle=[((.9,1.1,-1.8),(.05,.42,0))],Plant=[((3.2,4.2,-5),(0,1.9,0)),((0,5.2,-2.6),(0,2.0,0))],LaundryCart=[((4,4.8,-5.6),(0,1.7,0))],StairFlight=[((1,3.5,-3.5),(0,-3,7)),((-1.2,-3.6,12.5),(.5,-4.2,6))],StairRail=[((-2.6,1.2,-13),(0,-.1,-9.8))],StairCoping=[((-2,1.8,-15),(0,0,-10))],WallLamp=[((-1.2,.8,-2.3),(0,.1,-.1))],TubeFixture=[((1.6,-1.5,-2.6),(0,-.1,0))])
if __name__=='__main__':
    O='/mnt/user-data/outputs/round/'; import os; os.makedirs(O,exist_ok=True); os.makedirs('/tmp/rp',exist_ok=True)
    for n in sys.argv[1].split(','):
        d=KK[n](); glb(d,O+n+'.glb',90); print('##',n,{q:len(x['f']) for q,x in d.items()},flush=True); render(O+n+'.glb',CAM[n],f'/tmp/rp/{n}.png',res=(520,620),power=1.35)
