"""Floor 13's showpieces: pram, bath, grand piano, generator, switch cabinet. y=0 is the floor."""
import sys; from kit import *
def srgb(h): return hexc(h)
def fix(v,f,c=None):
    c=v.mean(0) if c is None else np.array(c); return f if np.einsum('ij,ij->i',v[f[:,0]]-c,np.cross(v[f[:,1]]-c,v[f[:,2]]-c)).sum()>0 else f[:,::-1]
class K:
    def __init__(s): s.P=[]
    def add(s,v,f,m): s.P.append({'v':np.asarray(v,float),'f':np.asarray(f),'mat':m})
    def sdf(s,fn,lo,hi,h,t,m,sm=.6): v,f=mesh(fn,lo,hi,h,t,sm); s.add(v,f,m)
    def tube(s,pts,r,n,m,cap=True):
        v,f=tube(pts,r,n,cap); q=np.array(pts,float); own=np.repeat(q,n,0); own=np.r_[own,q[[0,-1]]] if cap else own
        s.add(v,f if np.einsum('ij,ij->i',v[f[:,0]]-own[f[:,0]],np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])).sum()>0 else f[:,::-1],m)
    def ring(s,c,ax,R,r,n,k,m):
        # torus round axis ax through c
        a=np.array(ax,float);a/=np.linalg.norm(a);u=np.cross(a,[0,1,0] if abs(a[1])<.9 else [1,0,0]);u/=np.linalg.norm(u);w=np.cross(a,u);v=[];f=[]
        for i in range(n):
            t=2*np.pi*i/n;d=np.cos(t)*u+np.sin(t)*w
            for j in range(k): q=2*np.pi*j/k; v.append(np.array(c)+d*(R+r*np.cos(q))+a*r*np.sin(q))
            for j in range(k): p0=i*k+j;p1=i*k+(j+1)%k;q0=((i+1)%n)*k+j;q1=((i+1)%n)*k+(j+1)%k; f+=[(p0,q0,q1),(p0,q1,p1)]
        v=np.array(v);f=np.array(f); vol=np.einsum('ij,ij->i',v[f[:,0]]-c,np.cross(v[f[:,1]]-c,v[f[:,2]]-c)).sum(); s.add(v,f if vol>0 else f[:,::-1],m)
    def rev(s,c,ax,prof,n,m):
        # turned shape: prof = [(along, radius)] about axis ax from c
        a=np.array(ax,float);a/=np.linalg.norm(a);u=np.cross(a,[0,1,0] if abs(a[1])<.9 else [1,0,0]);u/=np.linalg.norm(u);w=np.cross(a,u);v=[];f=[]
        for t,r in prof:
            for j in range(n): q=2*np.pi*j/n; v.append(np.array(c)+a*t+max(r,1e-4)*(np.cos(q)*u+np.sin(q)*w))
        for i in range(len(prof)-1):
            for j in range(n): p,q=i*n+j,i*n+(j+1)%n; f+=[(p,q,q+n),(p,q+n,p+n)]
        v=np.array(v);f=np.array(f); mid=np.array(c)+a*np.mean([p[0] for p in prof]); s.add(v,fix(v,f,mid),m)
    def box(s,lo,hi,m,b=0,R=None,c=None):
        lo=np.array(lo,float);hi=np.array(hi,float)
        if b:
            # bevelled: 24 points
            V=[];x=[lo,hi]
            import itertools
            for sx,sy,sz in itertools.product((0,1),repeat=3):
                p=np.array([x[sx][0],x[sy][1],x[sz][2]]);d=np.array([1-2*sx,1-2*sy,1-2*sz])*b
                V+= [p+d*[0,1,1],p+d*[1,0,1],p+d*[1,1,0]]
            V=np.array(V); from scipy.spatial import ConvexHull; H=ConvexHull(V); F=H.simplices.copy(); mid=V.mean(0); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); w=np.einsum('ij,ij->i',g,V[F[:,0]]-mid)<0; F[w]=F[w][:,::-1]
        else:
            V=np.array([[a,b_,c_] for a in (lo[0],hi[0]) for b_ in (lo[1],hi[1]) for c_ in (lo[2],hi[2])]); F=np.array([(0,1,3),(0,3,2),(4,6,7),(4,7,5),(0,4,5),(0,5,1),(2,3,7),(2,7,6),(0,2,6),(0,6,4),(1,5,7),(1,7,3)]); F=fix(V,F)
        if R is not None: c=np.array(c if c is not None else (lo+hi)/2); V=(V-c)@R.T+c
        # split, so flat faces stay flat
        s.add(V[F.ravel()],np.arange(len(F)*3).reshape(-1,3),m) if b==0 else s.add(V,F,m)
FL=(np.array([[-14,0,-14],[14,0,-14],[14,0,14],[-14,0,14.]]),np.array([[0,2,1],[0,3,2]]))
# ---- shared looks
def rusty(paint,amt=0.,rough=.62,chipc='8a8478'):
    def f(P,N,A,ao):
        g=.42*fbm(P,2.6,6)+.55*fbm(P*np.array([3.2,.30,3.2]),1.7,5)+.75*(1-ao)+amt-.10; r=np.clip((g-.12)*4.2,0,1); rim=np.exp(-((g-.115)/.02)**2)*.5; pit=noise(P,26.)*.6+noise(P,55.)*.4
        c=srgb(paint)*(1+.13*fbm(P,1.2,4)[:,None]); c=c*(1-.18*np.clip(fbm(P*np.array([3,.3,3.]),1.8,3),0,1))[:,None]; ru=srgb('46301f')*(1+.30*fbm(P,5.,4)[:,None]+.22*pit[:,None]); hot=np.clip((fbm(P+7,4.,4)-.15)*4,0,1)*r; ru=ru+(srgb('5e3b27')-ru)*(.45*hot)[:,None]
        c=c*(1-r[:,None])+ru*r[:,None]; c=c+(srgb(chipc)-c)*(.45*rim)[:,None]
        du=np.clip(N[:,1],0,1)**3*(.35+.35*fbm(P,1.7,4)); c=c+(srgb('6f695e')-c)*np.clip(du,0,.6)[:,None]
        return c*(.22+.78*ao[:,None]),.006*r*(1+pit)-.004*rim,rough+(.93-rough)*r
    return f
def dull(h,rough=.9,var=.14,amp=.002,fr=30.):
    def f(P,N,A,ao): n=noise(P,fr); return srgb(h)*(1+var*fbm(P,2.,4)[:,None])*(1+.06*n[:,None])*(.25+.75*ao[:,None]),amp*n,np.full(len(P),rough)
    return f
def brass(P,N,A,ao): t=np.clip(.55+fbm(P,6.,4)*1.5,0,1); return (srgb('80622f')*(1-t[:,None])+srgb('352c1d')*t[:,None])*(.35+.65*ao[:,None]),.002*noise(P,30.),.42+.4*t
# ---------------------------------------------------------------- pram
def pram(SZ):
    k=K(); 
    def tub(p,grow=0.):
        y=p[...,1]; t=np.clip((y-1.02)/1.05,0,1.2)**.55; W=.40+.43*t+grow; L=1.02+.50*t+.05*np.clip(y-1.9,0,1)+grow; x,z=p[...,0]/W,(p[...,2]-.28)/L
        d=((np.abs(x)**2.6+np.abs(z)**2.6)**(1/2.6)-1)*np.minimum(W,L)*.9; rim=2.08+.10*np.clip(np.abs(p[...,2]-.28)-.7,0,1)**1.5; return d,rim
    def body(p):
        d,rim=tub(p); y=p[...,1]; o=smin(np.maximum(d,1.02-y),np.full_like(d,9.),.01); o=np.maximum(o,y-rim); i=np.maximum(tub(p,-.075)[0],1.16-y); o=np.maximum(o,-i); return o-.012
    k.sdf(body,(-1.1,.9,-1.5),(1.1,2.4,2.1),.034,1050,'cloth')
    # leather piping round the rim
    a=np.linspace(0,2*np.pi,29); pts=[]
    for t in a:
        r=np.linspace(.3,2.,500); q=np.stack([r*np.sin(t),0*r+2.07,.28+r*np.cos(t)],1); r0=r[np.nonzero(tub(q)[0]>-.03)[0][0]]; z=.28+r0*np.cos(t); pts.append((r0*np.sin(t),2.085+.10*max(abs(z-.28)-.7,0)**1.5,z))
    k.tube(pts,.040,5,'pipe',False)
    # hood: ribs and sagging cloth between them
    PZ,PY,R0=.72,2.02,1.28
    def hood(p):
        dy,dz=p[...,1]-PY,p[...,2]-PZ; rh=np.hypot(dy,dz); an=np.degrees(np.arctan2(dy,dz)); sag=np.abs(np.sin(np.radians((an+4)*180/22.)))
        R=R0-.055*sag+.018*fbm(p,2.2,3); x=np.abs(p[...,0])/(.875-.02*sag); s=((rh/R)**3.2+x**3.2)**(1/3.2); d=np.abs((s-1)*.87)-.022; d=np.maximum(d,(an-106)*.018*np.maximum(rh,.3)); d=np.maximum(d,(-3-an)*.018*np.maximum(rh,.3)); d=np.maximum(d,.10-rh)
        tear=np.maximum(fbm(p+3.3,1.7,4)-.40,-9)*.5; return np.maximum(d,np.where(rh>.85,tear,-9)) 
    k.sdf(hood,(-1.05,1.9,-.9),(1.05,3.5,2.2),.036,1500,'hood')
    for an in (-1,40,62,84,105):
        t=np.linspace(0,np.pi,9); pts=[]
        for q in t:
            x=np.cos(q); s=np.sin(q)**(2/3.2); pts.append((np.sign(x)*abs(x)**(2/3.2)*.885,PY+np.sin(np.radians(an))*s*(R0+.015),PZ+np.cos(np.radians(an))*s*(R0+.015)))
        k.tube(pts,.024,4,'iron')
    for s in (-1,1): k.rev((s*.86,PY,PZ),(s,0,0),[(0,.0),(0,.07),(.05,.07),(.07,.0)],8,'brass')
    # inside: a thin mattress and a blanket left behind
    k.sdf(lambda p:smin(np.maximum(tub(p,-.09)[0],np.abs(p[...,1]-1.42-.05*np.cos(p[...,2]*3)-.03*fbm(p,2.4,3))-.09),ell(p,(.02,1.66,1.02),(.50,.15,.34)),.05),(-.9,1.2,-1.3),(.9,2.,1.8),.045,420,'tick')
    k.sdf(lambda p:np.maximum(tub(p,-.10)[0],np.abs(p[...,1]-1.60-.09*fbm(p,1.8,4)-.05*np.sin(p[...,0]*5+p[...,2]*2)+.12*np.clip(p[...,2]-.1,0,1))-.035)+9*(p[...,2]>.45+.12*np.sin(p[...,0]*4)),(-.9,1.2,-1.3),(.9,2.,.7),.040,420,'blanket')
    # wheels
    for z,r in ((-.72,.70),(1.28,.70)):
        for s in (-1,1):
            c=(s*.92,r+.035,z); k.ring(c,(1,0,0),r-.01,.040,20,4,'rub'); k.ring(c,(1,0,0),r-.06,.026,20,3,'iron'); k.rev((s*.80,r+.035,z),(s,0,0),[(0,.05),(.05,.10),(.14,.10),(.20,.065),(.24,.0)],7,'iron')
            for j in range(12): t=2*np.pi*j/12+.1*s; d=np.array([0,np.cos(t),np.sin(t)]); k.tube([np.array(c)+d*.07+[(-.05 if j%2 else .05),0,0],np.array(c)+d*(r-.06)],.011,3,'iron',False)
        k.tube([(-.85,r+.035,z),(.85,r+.035,z)],.035,5,'iron',False)
    # C springs and frame
    for s in (-1,1):
        k.tube([(s*.52,.735,-.72),(s*.52,.735,1.28)],.030,4,'iron',False)
        for z,q in ((-.72,-1),(1.28,1)):
            t=np.linspace(-1.35,2.0,8); k.tube([(s*.52,1.13+.38*np.sin(a_),z+q*(.04+.38*np.cos(a_))) for a_ in t],[.026,.03,.034,.034,.034,.03,.026,.03],4,'iron')
            k.tube([(s*.52,1.13+.38*np.sin(2.0),z+q*(.04+.38*np.cos(2.0))),(s*.44,1.30,z-q*.42),(s*.40,1.12,z-q*.60)],.028,4,'strap')
    # handle
    for s in (-1,1): k.tube([(s*.56,1.50,-.74),(s*.70,1.95,-1.20),(s*.76,2.60,-1.52),(s*.76,3.02,-1.74),(s*.74,3.24,-1.90)],.030,5,'iron')
    k.tube([(-.80,3.27,-1.92),(-.4,3.27,-1.92),(.4,3.27,-1.92),(.80,3.27,-1.92)],.058,7,'china')
    def cloth(P,N,A,ao):
        g=fbm(P,1.6,5); fade=np.clip(.4+g*1.2,0,1); w=np.sin(P[:,1]*120)*np.sin((P[:,0]+P[:,2])*90); c=srgb('24272c')*(1-fade[:,None])+srgb('41434a')*fade[:,None]; mo=np.clip((fbm(P+4,2.6,5)-.16)*5,0,1); c=c*(1-mo[:,None]*.55)+srgb('5a5a4c')*mo[:,None]*.40
        line=np.exp(-((P[:,1]-1.90)/.016)**2)*(np.abs(N[:,1])<.7); c=c*(1-.6*line[:,None])+srgb('8c7a4e')*.6*line[:,None]*(.5+.5*(noise(P,9.)>-.1))[:,None]; inside=(tub(P,-.055)[0]<0)&(P[:,1]>1.1); c=np.where(inside[:,None],srgb('6a5f4e')*(1+.2*g[:,None])*(1-.4*mo[:,None]),c)
        return c*(1+.06*w[:,None])*(.22+.78*ao[:,None]),.0016*w+.004*mo,np.where(inside,.95,.70)
    def hoodm(P,N,A,ao):
        g=fbm(P,1.5,5); cr=np.exp(-(np.abs(fbm(P,5.,4))/.05)**2); c=srgb('1f2023')*(1+.35*g[:,None]); c=c+(srgb('5c584f')-c)*np.clip(.30*cr+.35*np.clip(N[:,1],0,1)**3*(.6+g),0,.7)[:,None]; rh=np.hypot(P[:,1]-PY,P[:,2]-PZ); inn=(N[:,1]*(P[:,1]-PY)+N[:,2]*(P[:,2]-PZ)+N[:,0]*P[:,0])<0; c=np.where(inn[:,None],srgb('4e4638')*(1+.25*g[:,None]),c); return c*(.20+.80*ao[:,None]),-.004*cr+.002*noise(P,30.),np.where(inn,.95,.66)
    def tick(P,N,A,ao): t=(P[:,0]/.16)%1; g=fbm(P,1.8,5); c=np.where((np.abs(t-.5)<.14)[:,None],srgb('6a6058'),srgb('93866c'))*(1+.15*g[:,None]); st=np.clip((fbm(P+9,1.6,5)-.02)*4,0,1); return c*(1-.5*st[:,None]*np.array([.75,1,1.3]))*(.2+.8*ao[:,None]),.002*noise(P,40.),np.full(len(P),.95)
    def blan(P,N,A,ao): w=np.sin(P[:,0]*110+P[:,2]*20)*.6+.5*noise(P,38.); st=np.clip((fbm(P+2,1.7,5)-.05)*4,0,1); return srgb('8a8474')*(1+.12*fbm(P,2.,4)[:,None])*(1-.42*st[:,None]*np.array([.8,1,1.2]))*(1+.10*w[:,None])*(.2+.8*ao[:,None]),.005*w,np.full(len(P),.97)
    M=dict(cloth=cloth,hood=hoodm,pipe=dull('17130f',.6),iron=rusty('34322f',.06,.55),brass=brass,rub=dull('1b1917',.85,.3),strap=dull('2a1c13',.8),china=dull('8f8878',.35,.10),tick=tick,blanket=blan)
    return bake(k.P,SZ,M,'Pram',extra=[FL],ao_dist=.9)
# ---------------------------------------------------------------- bath
def bath(SZ):
    k=K(); HL,HW=2.60,1.20
    def plan(p,g,e=2.7):
        y=np.clip((p[...,1]-.42)/1.75,0,1)**.42; W=(.60+.52*y)+g; L=(1.72+.74*y)+g; return ((np.abs(p[...,0]/W)**e+np.abs(p[...,2]/L)**e)**(1/e)-1)*np.minimum(W,L)*.92
    def shell(p):
        y=p[...,1]; o=np.maximum(plan(p,0.),.42-y); o=np.maximum(o,y-2.16); i=np.maximum(plan(p,-.10),.55-y); d=np.maximum(o,-i)
        r=np.hypot(plan(p,.055),y-2.16)-.085; return smin(d,r,.05)
    k.sdf(shell,(-1.5,.3,-2.9),(1.5,2.35,2.9),.048,1700,'enam')
    for sx in (-1,1):
        for z in (-1.45,1.45):
            c=np.array([sx*.62,0,z]); q=np.sign(z)
            def paw(p): d=ell(p,(c[0]+sx*.14,.10,z+q*.06),(.15,.105,.17)); d=smin(d,cap(p,(c[0]+sx*.14,.14,z+q*.05),(c[0]+sx*.20,.38,z+q*.02),.075,.085),.05); d=smin(d,cap(p,(c[0]+sx*.20,.38,z+q*.02),(c[0]-sx*.02,.74,z-q*.04),.09,.17),.07); return np.maximum(d,.0-p[...,1])
            k.sdf(paw,(c[0]-.4,-.05,z-.4),(c[0]+.5,1.,z+.4),.036,190,'iron')
    # what is left in it
    a=np.linspace(0,2*np.pi,33)[:-1]; ring=[]
    for t in a:
        r=np.linspace(.2,3,600); q=np.stack([r*np.sin(t),0*r+1.28,r*np.cos(t)],1); r0=r[np.nonzero(plan(q,-.085)>0)[0][0]]; ring.append((r0*np.sin(t),1.28,r0*np.cos(t)))
    V=np.array([[0,1.28,0]]+[tuple(np.array(x)*[.55,1,.55]) for x in ring]+ring); n=32; F=[(0,1+i,1+(i+1)%n) for i in range(n)]; 
    for i in range(n): a0,b0=1+i,1+(i+1)%n; F+=[(a0,a0+n,b0+n),(a0,b0+n,b0)]
    F=np.array(F); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]])[:,1]; F[g<0]=F[g<0][:,::-1]; k.add(V,F,'water')
    # taps on a stand pipe at the -z end
    k.tube([(-.32,0,-2.86),(-.32,2.45,-2.86)],.055,7,'pipe'); k.tube([(.32,0,-2.86),(.32,2.45,-2.86)],.055,7,'pipe'); k.tube([(-.50,2.50,-2.86),(.50,2.50,-2.86)],.075,8,'brass')
    k.tube([(0,2.50,-2.86),(0,2.66,-2.78),(0,2.68,-2.55),(0,2.56,-2.40),(0,2.40,-2.38)],[.07,.07,.065,.065,.075],8,'brass')
    for s in (-1,1):
        k.rev((s*.40,2.56,-2.86),(0,1,0),[(0,.05),(.12,.05),(.14,.07),(.18,.07),(.20,.0)],7,'brass')
        for t in (0,90): d=rot('y',t+20*s)@np.array([.17,0,0]); c=np.array([s*.40,2.72,-2.86]); k.tube([c-d,c+d],.026,5,'brass')
    def enam(P,N,A,ao):
        inn=(plan(P,-.05)<0)&(P[:,1]>.5); g=fbm(P,1.5,5); base=np.where(inn[:,None],srgb('8d897b'),srgb('6b6a62'))*(1+.10*g[:,None]); run=np.clip(fbm(P*np.array([3.2,.28,3.2]),1.3,5)*2.2-.35+.35*(P[:,1]>1.9),0,1); c=base*(1-.55*run[:,None]*np.array([.75,1.0,1.18]))
        ln=np.exp(-((P[:,1]-1.34-.02*g)/.045)**2)*inn; c=c*(1-.55*ln[:,None]*np.array([.85,.9,1.1])); under=inn&(P[:,1]<1.34); c=np.where(under[:,None],c*np.array([.62,.60,.50]),c)
        ch=fbm(P+5,2.6,5)+.22*(P[:,1]>2.12)+.15*(1-ao)-.10*inn; r=np.clip((ch-.36)*9,0,1); rim=np.exp(-((ch-.35)/.03)**2); ru=srgb('3b2a20')*(1+.35*fbm(P,6.,4)[:,None]); c=c*(1-r[:,None])+ru*r[:,None]; c=c*(1-.35*rim[:,None]*np.array([.6,1,1.2])); return c*(.22+.78*ao[:,None]),-.007*r+.003*r*noise(P,30.),.40+.52*r+.12*run
    def water(P,N,A,ao): g=fbm(P,1.6,5); s=np.clip((g-.02)*5,0,1); return (srgb('14130e')*(1-s[:,None])+srgb('3a3626')*s[:,None])*(.5+.5*ao[:,None]),.004*s*noise(P,14.),.12+.7*s
    M=dict(enam=enam,iron=rusty('2c2a28',.12,.6),pipe=rusty('3a3733',.05,.5),brass=brass,water=water); return bake(k.P,SZ,M,'Bath',extra=[FL],ao_dist=1.)

# ---------------------------------------------------------------- grand piano. keys at -z, the straight (bass) side and the lid's hinge at +x
from scipy.interpolate import splprep, splev
def outline(n=54):
    # from the front bass corner, along the straight side, round the tail and back along the bent side
    c=np.array([(2.95,-3.05),(2.95,-1.5),(2.95,.5),(2.95,2.3),(2.72,3.45),(2.05,3.93),(1.25,3.80),(.55,3.15),(-.05,2.15),(-.85,1.35),(-1.95,.85),(-2.68,.15),(-2.95,-.9),(-2.95,-2.0),(-2.95,-3.05)])
    t,_=splprep(c.T,s=.02,k=3); u=np.linspace(0,1,n); x,z=splev(u,t); return np.stack([x,z],1)
def offs(P,d):
    t=np.gradient(P,axis=0); t/=np.linalg.norm(t,axis=1)[:,None]; return P+np.stack([-t[:,1],t[:,0]],1)*d   # inwards
def ear(poly):
    # simple triangulation of a flat outline
    import mapbox_earcut as me; return np.asarray(me.triangulate_float64(np.asarray(poly,float),np.array([len(poly)],np.uint32))).reshape(-1,3).astype(int)
def piano(SZ):
    k=K(); O=outline(); n=len(O); 
    if np.cross(np.r_[O[1]-O[0],0],np.r_[O[n//2]-O[0],0])[2]<0: inn=-1
    else: inn=1
    I=offs(O,.13*inn); Y0,Y1=2.55,3.86
    def wall(A,ya,B,yb,m,flip=False):
        V=np.r_[np.c_[A[:,0],np.full(n,ya),A[:,1]],np.c_[B[:,0],np.full(n,yb),B[:,1]]]; F=[]
        for i in range(n-1): F+=[(i,i+1,i+1+n),(i,i+1+n,i+n)]
        k.add(V,np.array(F)[:,::-1] if flip else F,m)
    def flat(A,y,m,up): 
        T=ear(A); V=np.c_[A[:,0],np.full(n,y),A[:,1]]; g=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]])[:,1]; T=T.copy(); w=(g>0)!=up; T[w]=T[w][:,::-1]; k.add(V,T,m)
    # which way does wall() face?
    a=O[0];b=O[1]; nrm=np.cross([b[0]-a[0],0,b[1]-a[1]],[0,1,0]); out=nrm@np.array([1,0,0])>0
    wall(O,Y0,O,Y1,'case',not out); wall(I,Y1-.95,I,Y1,'case',out); 
    # top of the rim
    V=np.r_[np.c_[O[:,0],np.full(n,Y1),O[:,1]],np.c_[I[:,0],np.full(n,Y1),I[:,1]]]; F=[]
    for i in range(n-1): F+=[(i,i+1,i+1+n),(i,i+1+n,i+n)]
    F=np.array(F); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]])[:,1]; F[g<0]=F[g<0][:,::-1]; k.add(V,F,'case')
    flat(O,Y0,'under',False); flat(I,Y1-.42,'plate',True)
    # iron plate struts over the strings, tuning pins
    for x0,z0,x1,z1 in ((2.3,-1.7,2.2,3.0),(1.0,-1.7,1.3,3.2),(-.4,-1.7,.1,1.75),(-1.7,-1.7,-1.6,.6)): k.tube([(x0,Y1-.34,z0),(x1,Y1-.34,z1)],.055,5,'gold')
    k.box((-2.80,Y1-.40,-2.02),(2.80,Y1-.27,-1.62),'gold',.03)
    # broken strings that have curled up
    for x,z,q in ((.5,.6,1),(.62,.9,-1),(-1.0,-.3,1),(1.7,1.2,-1),(1.85,.4,1)): t=np.linspace(0,1,9); k.tube([(x+q*.20*np.sin(a*5)*a,Y1-.38+a*.75,z+.32*a*np.cos(a*6)) for a in t],.009,3,'wire',False)
    # keyboard end: key bed, cheeks, slip, fallboard, music desk
    k.box((-2.95,2.55,-4.02),(2.95,2.86,-3.0),'case',.04); k.box((-2.95,2.86,-4.02),(-2.62,3.42,-2.9),'case',.06); k.box((2.62,2.86,-4.02),(2.95,3.42,-2.9),'case',.06); k.box((-2.95,2.80,-3.0),(2.95,3.86,-2.86),'case',.03); k.box((-2.62,2.84,-4.02),(2.62,3.02,-3.93),'case',.02)
    k.box((-2.60,3.10,-3.06),(2.60,3.62,-2.98),'case',.02,rot('x',-14),(0,3.10,-3.0))
    r=np.random.default_rng(6); W=5.2/52; gone={7,19,20,33,41}; low={3,12,26,27,38,47}
    for i in range(52):
        x=-2.6+i*W; 
        if i in gone: k.box((x+.012,2.92,-3.90),(x+W-.012,2.96,-3.06),'raw'); continue
        d=-.055 if i in low else r.uniform(-.006,.006); a=3.12+d; f=-3.92; V=np.array([[x+.006,a-.13,f],[x+W-.006,a-.13,f],[x+.006,a,f],[x+W-.006,a,f],[x+.006,a+(.0 if i not in low else .05),-3.06],[x+W-.006,a+(.0 if i not in low else .05),-3.06]])
        F=np.array([(0,2,3),(0,3,1),(2,4,5),(2,5,3)]); k.add(V[F.ravel()],np.arange(12).reshape(-1,3),'ivory')
    for i in range(51):
        if i%7 in (1,4) or i in {9,10,28,44}: continue     # no black key here
        x=-2.6+(i+1)*W; d=-.05 if i in {15,30} else 0; k.box((x-.030,3.10+d,-3.58),(x+.030,3.205+d,-3.06),'ebony',.012)
    # music desk, leaning back
    k.box((-1.25,3.86,-2.30),(1.25,4.72,-2.22),'case',.025,rot('x',16),(0,3.86,-2.26)); k.box((-1.25,3.86,-2.50),(1.25,3.92,-2.20),'case',.02)
    # lid: same outline, hinged along the bass side, propped open. The front flap is folded back on it.
    Lz=O.copy(); th=.085; an=41; Rm=rot('z',-an); H=np.array([2.97,3.90,0]); A=np.where(Lz[:,1:]<-1.75,-1.75,Lz[:,1:]); L=np.c_[Lz[:,0],A[:,0]]; keep=np.r_[True,np.linalg.norm(np.diff(L,axis=0),axis=1)>1e-3]; L=L[keep]; m=len(L); T=ear(L); V=np.r_[np.c_[L[:,0],np.zeros(m),L[:,1]],np.c_[L[:,0],np.full(m,th),L[:,1]]]
    g=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]])[:,1]; T=T.copy(); T[g<0]=T[g<0][:,::-1]; q=lambda V:(V-[2.97,0,0])@Rm.T+H
    k.add(q(V[m:]),T,'lid'); k.add(q(V[:m]),T[:,::-1],'lid'); S=[(i,(i+1)%m) for i in range(m)]; F=[]; W2=[]
    for i,j in S: o=len(W2); W2+= [V[i],V[j],V[j+m],V[i+m]]; F+=[(o,o+1,o+2),(o,o+2,o+3)]
    W2=np.array(W2);F=fix(W2,np.array(F),V.mean(0)); k.add(q(W2),F,'lid')
    B=np.array([[-2.93,th+.005,-1.72],[2.93,th+.075,-.55]]); o=len(k.P); k.box(B[0],B[1],'lid',.02); k.P[-1]['v']=q(k.P[-1]['v'])
    top=q(np.array([[-1.75,0,.20]]))[0]; k.tube([(-2.72,Y1,.10),tuple(top)],.045,6,'case')
    # turned legs, pedals
    for x,z in ((-2.45,-2.75),(2.45,-2.75),(1.35,2.75)):
        k.rev((x,0,z),(0,1,0),[(0,.0),(0,.09),(.16,.11),(.24,.06),(.27,.15),(.36,.17),(.46,.12),(.95,.15),(1.45,.22),(1.62,.27),(1.70,.20),(1.76,.30),(1.90,.30),(1.96,.24),(2.10,.34),(2.55,.36)],10,'case'); k.rev((x-.05,.09,z),(1,0,0),[(0,0),(0,.09),(.10,.09),(.10,0)],8,'brass')
    for s in (-1,1): k.tube([(s*.30,2.55,-2.2),(s*.22,1.6,-2.2),(s*.30,.75,-2.2),(s*.36,.50,-2.2)],[.06,.045,.05,.07],6,'case')
    k.box((-.55,.30,-2.42),(.55,.52,-1.98),'case',.05)
    for x in (-.26,0,.26): k.box((x-.07,.30,-2.86 if x else -2.80),(x+.07,.35,-2.40),'brass',.015)
    def lacq(P,N,A,ao,dust=1.):
        g=fbm(P*np.array([1,1,.3]),3.,5); c=srgb('1c100a')*(1+.45*g[:,None]); ck=np.exp(-(np.abs(fbm(P,7.,3))/.022)**2)*(fbm(P,1.4,3)>.05); ch=np.clip((fbm(P+3,2.9,5)+.25*(1-ao)-.33)*12,0,1); raw=srgb('4d3523')*(1+.3*fbm(P*np.array([1,6,1.]),3.,4)[:,None]); c=c*(1-ch[:,None])+raw*ch[:,None]
        rg=np.clip((fbm(P+8,1.9,5)-.10)*2.2,0,1); c=c*(1-.35*rg)[:,None]+srgb('3a342c')*(.35*rg)[:,None]; du=np.clip(N[:,1],0,1)**2*(.55+.45*fbm(P,1.1,5))*dust; c=c+(srgb('675f52')-c)*np.clip(du,0,.72)[:,None]
        return c*(1-.45*ck[:,None])*(.20+.80*ao[:,None]),-.003*ck-.004*ch,np.clip(.30+.45*ch+.55*du+.25*rg,0,.95)
    def plate(P,N,A,ao):
        # strings run down the tail; the soundboard shows between them
        s=np.sin(P[:,0]*2*np.pi/.062)*.5+.5; lo=P[:,2]>-1.62; g=fbm(P,1.5,5); c=np.where(lo[:,None],srgb('4a3420'),srgb('5a4424'))*(1+.25*g[:,None]); ln=(s>.72)&lo; c=np.where(ln[:,None],srgb('7d705c')*(1+.4*fbm(P*np.array([9,1,1.]),2.,3)[:,None]),c); pins=(~lo)&(np.sin(P[:,0]*60)>.3)&(np.sin(P[:,2]*45+P[:,0]*8)>.4); c=np.where(pins[:,None],srgb('8a8070'),c); br=np.exp(-((P[:,2]-.3-.25*P[:,0])/.05)**2); c=c*(1-.6*br[:,None]); du=np.clip(.35+.6*g,0,.7); c=c+(srgb('6a6154')-c)*(.55*du)[:,None]
        return c*(.12+.88*ao[:,None]),.012*ln+.02*pins,np.full(len(P),.75)
    def ivory(P,N,A,ao):
        i=np.floor((P[:,0]+2.6)/W); h=np.sin(i*91.7)*43.7; h=h-np.floor(h); c=(srgb('8f8468')*(1-h[:,None])+srgb('6d5f45')*h[:,None])*(1+.12*fbm(P,3.,4)[:,None]); st=np.clip((fbm(P+1,2.,5)-.1)*4,0,1); c=c*(1-.45*st[:,None]*np.array([.8,1,1.3])); chip=(h>.86)&(P[:,2]<-3.70); c=np.where(chip[:,None],srgb('4a3826'),c); return c*(.25+.75*ao[:,None]),-.006*chip,np.where(chip,.9,.48)
    M=dict(case=lacq,lid=lacq,under=dull('241810'),plate=plate,gold=brass,brass=brass,wire=dull('6a5f50',.5),raw=dull('3a2b1d'),ivory=ivory,ebony=dull('141110',.5,.3))
    return bake(k.P,SZ,M,'Piano',extra=[FL],ao_dist=1.0)
# ---------------------------------------------------------------- generator: x along the shaft, y=0 the top of its concrete bed
def genset(SZ):
    k=K(); p='paint'
    # engine: crankcase, inspection doors, block, heads
    k.box((-1.40,.30,-1.95),(5.55,1.55,1.95),p,.10); k.box((-1.55,0,-2.15),(5.70,.32,2.15),p,.06); k.box((-1.30,1.50,-1.25),(5.45,3.35,1.25),p,.09); k.box((-1.38,3.32,-1.36),(5.52,3.50,1.36),p,.03)
    for i in range(4):
        x=-.45+i*1.66
        for s in (-1,1):
            k.box((x-.62,.52,s*1.95-.05),(x+.62,1.36,s*1.95+.07),p,.05)
            for a in (-.52,.52):
                for y in (.62,1.26): k.rev((x+a,y,s*2.0),(0,0,s),[(0,.055),(.06,.055),(.08,0)],6,'iron')
            k.box((x-.55,1.80,s*1.25-.04),(x+.55,3.10,s*1.25+.05),p,.04)
        k.rev((x,3.48,0),(0,1,0),[(0,.80),(.20,.80),(.24,.72),(.42,.72),(.46,.80),(.60,.80),(.64,.72),(.82,.72),(.86,.78),(1.02,.76),(1.14,.60),(1.16,0)],14,p)
        for a in np.radians((20,70,110,160,200,250,290,340)): k.rev((x+.66*np.cos(a),4.60,.66*np.sin(a)),(0,1,0),[(0,.05),(.12,.05),(.14,0)],5,'iron')
        k.box((x-.30,4.62,-.34),(x+.30,5.0,.34),'iron',.07)
        k.tube([(x,4.72,-.34),(x,4.78,-.95),(x,4.30,-1.42),(x,3.0,-1.62),(x,2.70,-1.62)],.035,5,'brass'); k.box((x-.20,2.20,-1.80),(x+.20,2.72,-1.40),'iron',.05)
        k.tube([(x,4.1,.70),(x,4.12,1.25),(x,4.28,1.52)],[.19,.19,.21],8,'hot')
    k.box((-1.2,1.98,-1.82),(5.3,2.22,-1.38),'iron',.04)
    # exhaust along the side, then up
    k.tube([(5.15,4.30,1.55),(-.2,4.30,1.55),(-1.05,4.34,1.45),(-1.32,4.75,1.1),(-1.36,5.6,.9),(-1.36,7.9,.9)],[.27,.27,.27,.27,.27,.27],10,'hot'); k.rev((-1.36,5.5,.9),(0,1,0),[(0,.27),(.02,.42),(1.55,.42),(1.57,.27)],12,'hot')
    for x in (.5,2.2,3.9): k.ring((x,4.30,1.55),(1,0,0),.29,.05,10,4,'iron')
    # flywheel with real spokes, and a guard over half of it
    c=(6.05,3.2,0); k.rev(c,(1,0,0),[(-.28,2.30),(-.28,2.66),(.28,2.66),(.28,2.30),(-.28,2.30)],28,p); k.rev(c,(1,0,0),[(-.42,0),(-.42,.52),(.42,.52),(.42,0)],12,'iron')
    for j in range(6): a=2*np.pi*j/6+.26; d=np.array([0,np.cos(a),np.sin(a)]); k.tube([np.array(c)+d*.45,np.array(c)+d*1.4,np.array(c)+d*2.34],[.27,.20,.25],6,p)
    k.tube([(5.3,3.2,0),(7.0,3.2,0)],.24,9,'iron')
    # alternator: finned drum, bell ends, feet, junction box
    c=(6.72,3.2,0); k.rev(c,(1,0,0),[(0,0),(0,.95),(.10,1.55),(.42,2.10),(.62,2.18),(4.75,2.18),(4.95,2.10),(5.25,1.60),(5.35,.95),(5.62,.90),(5.70,.70),(5.72,0)],26,p)
    for j in range(22):
        a=2*np.pi*j/22; d=np.array([0,np.cos(a),np.sin(a)]); s=np.array([0,-np.sin(a),np.cos(a)])
        if d[1]<-.55: continue
        q=[]; 
        for x in (7.45,11.35):
            for r,w in ((2.14,-.045),(2.14,.045),(2.36,.03),(2.36,-.03)): q.append(np.array([x,3.2,0])+d*r+s*w)
        q=np.array(q);F=[(0,1,5),(0,5,4),(1,2,6),(1,6,5),(2,3,7),(2,7,6),(3,0,4),(3,4,7),(0,3,2),(0,2,1),(4,5,6),(4,6,7)]; k.add(q[np.array(F).ravel()],fix(q[np.array(F).ravel()],np.arange(36).reshape(-1,3)),p)
    for s in (-1,1): k.box((7.6,0,s*1.55-.42),(11.2,1.60,s*1.55+.42),p,.08)
    k.box((8.5,5.25,-.75),(10.4,6.05,.75),p,.07); k.box((8.62,5.36,-.83),(10.28,5.94,-.72),p,.03)
    for i in range(3): k.tube([(8.9+i*.5,5.6,.72),(8.9+i*.5,5.5,1.5),(8.9+i*.5,4.2,2.42),(8.9+i*.5+.1,1.5,2.5),(8.9+i*.5+.3,.06,2.75),(8.9+i*.5+.4,.06,3.9)],.085,6,'cable')
    # gauges on a stalk at the free end, crank, fuel pipe
    k.box((-2.05,3.2,-.95),(-1.72,4.55,.95),p,.06); k.tube([(-1.85,.3,0),(-1.85,3.3,0)],.10,7,'iron')
    for y,z in ((4.15,-.5),(4.15,.5),(3.62,0.)): k.rev((-2.05,y,z),(-1,0,0),[(0,.27),(.08,.27),(.10,.23),(.06,.22)],14,'iron'); k.rev((-2.11,y,z),(-1,0,0),[(0,.225),(.012,0)],14,'dial')
    k.rev((-1.45,1.05,-.9),(-1,0,0),[(0,.35),(.22,.32),(.26,.13),(.62,.13),(.64,0)],10,'iron'); k.tube([(-1.98,1.05,-.9),(-1.98,1.75,-1.15),(-2.42,1.75,-1.15)],.06,6,'iron')
    k.tube([(-1.2,2.1,-1.6),(-1.75,2.1,-1.7),(-1.8,.12,-1.9),(-1.8,.08,-3.4)],.055,5,'brass')
    base=rusty('323d37',.0,.55,'5f635a')
    def paint(P,N,A,ao):
        c,h,r=base(P,N,A,ao); oil=np.clip((fbm(P*np.array([2.4,.3,2.4])+2,1.1,4)-.12+.3*(P[:,1]<1.6))*2.2,0,1); c=c*(1-.62*oil)[:,None]; r=r-.32*oil*(1-np.clip(N[:,1],0,1)); return c,h,np.clip(r,.2,1)
    def dial(P,N,A,ao):
        o=np.zeros(len(P)); c=np.tile(srgb('8d846c'),(len(P),1))*(1+.12*fbm(P,5.,4)[:,None])
        for (y,z),q in zip(((4.15,-.5),(4.15,.5),(3.62,0.)),(2.4,-.6,3.6)):
            dy,dz=P[:,1]-y,P[:,2]-z; rr=np.hypot(dy,dz); a=np.arctan2(dy,dz); m=rr<.23; tick=m&(rr>.165)&(rr<.205)&(np.cos(a*18)>.72); nd=m&(np.abs(dy*np.cos(q)-dz*np.sin(q))<.012)&((dy*np.sin(q)+dz*np.cos(q))>-.04)&(rr<.18); o=np.maximum(o,(tick|nd)*1.)
        return c*(1-.85*o[:,None])*(.4+.6*ao[:,None]),0*o,np.full(len(P),.25)
    M=dict(paint=paint,iron=rusty('33312f',.06,.5),hot=rusty('3b3029',.42,.7),brass=brass,cable=dull('151413',.7),dial=dial); return bake(k.P,SZ,M,'Generator',extra=[(FL[0]*1.4,FL[1])],ao_dist=1.6)
def cabinet(SZ):
    """switch cabinet, front at -z, 3.8 wide 6.4 high 1.2 deep"""
    k=K(); k.box((-1.90,.12,-.56),(1.90,6.38,.60),'paint',.05); k.box((-1.84,0,-.50),(1.84,.14,.56),'iron'); k.box((-1.74,.34,-.66),(1.74,3.05,-.54),'paint',.035); k.box((-1.74,3.20,-.62),(1.74,6.20,-.54),'slate',.03); k.box((-1.96,6.34,-.66),(1.96,6.46,.62),'paint',.03)
    for x in (-1.1,0,1.1): k.rev((x,4.75,-.62),(0,0,-1),[(0,.46),(.12,.46),(.16,.40),(.10,.385)],18,'iron'); k.rev((x,4.75,-.715),(0,0,-1),[(0,.39),(.012,0)],18,'dial')
    for x in (-1.25,-.75,.75,1.25):
        k.rev((x,5.72,-.62),(0,0,-1),[(0,.13),(.05,.13),(.12,.085),(.15,0)],8,'glass'); 
    # knife switch
    for y in (3.45,4.05):
        for x in (-.32,.32): k.box((x-.07,y-.05,-.80),(x+.07,y+.05,-.62),'brass',.015)
    for x in (-.32,.32): k.tube([(x,3.45,-.78),(x,3.86,-1.12)],.028,4,'brass')
    k.tube([(-.42,3.88,-1.13),(.42,3.88,-1.13)],.035,5,'iron'); k.tube([(0,3.88,-1.13),(0,4.02,-1.42)],[.045,.055],7,'red')
    for x in (-1.72,1.72):
        for y in (.75,2.60): k.tube([(x*1.005,y-.14,-.64),(x*1.005,y+.14,-.64)],.045,6,'iron')
    k.rev((1.36,1.75,-.66),(0,0,-1),[(0,.09),(.10,.07),(.14,.0)],8,'brass'); k.box((1.31,1.45,-.84),(1.41,1.80,-.76),'brass',.015)
    for i in range(5): k.box((-.75,.62+i*.17,-.70),(.75,.68+i*.17,-.65),'iron',0,rot('x',25))
    def dial(P,N,A,ao):
        o=np.zeros(len(P)); c=np.tile(srgb('968c72'),(len(P),1))*(1+.12*fbm(P,4.,4)[:,None])
        for x,q in ((-1.1,2.6),(0,2.6),(1.1,.7)):
            dx,dy=P[:,0]-x,P[:,1]-4.62; rr=np.hypot(dx,dy); a=np.arctan2(dy,dx); m=np.abs(dx)<.45; tick=m&(rr>.33)&(rr<.40)&(np.cos(a*26)>.55)&(dy>.05); arc=m&(np.abs(rr-.33)<.008)&(dy>.05); nd=m&(np.abs(dx*np.sin(q)-dy*np.cos(q))<.010)&(dx*np.cos(q)+dy*np.sin(q)>0)&(rr<.36); o=np.maximum(o,(tick|nd|arc)*1.)
        return c*(1-.85*o[:,None])*(.4+.6*ao[:,None]),0*o,np.full(len(P),.25)
    M=dict(paint=rusty('3a423d',-.02,.55,'62665d'),slate=dull('24282a',.6,.25),iron=rusty('302e2c',.04,.5),brass=brass,dial=dial,red=dull('5c1d18',.45),glass=dull('3a1512',.15,.05,0)); return bake(k.P,SZ,M,'Cabinet',extra=[FL],ao_dist=.9)

KK={'Pram':lambda:pram(1024),'Bath':lambda:bath(1024),'Piano':lambda:piano(1024),'Generator':lambda:genset(2048),'Cabinet':lambda:cabinet(1024)}
CAM={'Piano':[((-7.5,7.2,-7.5),(0,2.9,-.2)),((-.6,6.4,-7.4),(0,3.1,-2)),((-8,5.6,4),(0,3,0))],'Generator':[((-6,8,-12),(4.8,3,0)),((14,8,11),(4.6,3,0)),((-6.5,5.5,-4.5),(1,3,0))],'Cabinet':[((-3.5,5.6,-7.5),(0,3.3,0)),((1.8,5.2,-3.6),(0,4.5,-.5))],'Pram':[((-4.6,4.0,-3.6),(0,1.6,.2)),((4.2,3.6,4.4),(0,1.7,.3)),((-1.2,4.6,-3.2),(0,1.7,.3))],'Bath':[((-5,4.6,5.),(0,1.1,0)),((3.6,3.2,-5.2),(0,1.4,-.8))]}
if __name__=='__main__':
    for n in sys.argv[1].split(','):
        d=KK[n](); d=d if 'v' not in d else {n:d}
        for x in d.values():
            if x['color'].size[0]>1024: x['normal']=x['normal'].resize((1024,1024),Image.LANCZOS)
        o=f'/mnt/user-data/outputs/{n}.glb'; glb(d,o)
        if len(sys.argv)<3: render(o,CAM[n],f'/tmp/{n}.png',res=(700,600),power=1.6)
