"""Reception's ceiling: wooden coffers, heavy beams, a cornice round the walls, capitals, plaster mouldings and a rose,
and the brass chandelier. For the ceiling x 0, z 0 is the middle of the room and y 0 the plaster. For the
chandelier y 0 is the plaster above it. Long mouldings share one wood picture that repeats along them."""
import sys; from round import *
OFF=np.array([2,16,986.5]); X0,X1,Z0,Z1=-28-2,32-2,963-986.5,1010-986.5
MX=(-14-2,14-2); MZ=(974-986.5,998-986.5); HALF=.80; LOW=-.66; CROWN=1.0; LEN=8.
def curve(a,b,c,n=7):
    """an S from a to b: first out, then up"""
    a,b=np.array(a,float),np.array(b,float); t=np.linspace(0,1,n)[:,None]; m=(a+b)/2
    q=lambda p,c_,r,t:(1-t)**2*p+2*t*(1-t)*c_+t*t*r
    c1=np.array([m[0],a[1]]) if c else np.array([a[0],m[1]]); c2=np.array([m[0],b[1]]) if c else np.array([b[0],m[1]])
    return np.vstack([q(a,c1,m,t),q(m,c2,b,t)[1:]])
def arc(a,b,bulge,n=5):
    a,b=np.array(a,float),np.array(b,float); t=np.linspace(0,1,n)[:,None]; d=b-a; k=np.array([d[1],-d[0]]); return a+d*t+k*bulge*4*t*(1-t)
S=lambda *p:np.array(p,float)
# (how far in from the edge, height): each piece is smooth in itself, with a hard corner to the next
L=LOW
COFFER=[S((0,L),(0,L+.10)),S((0,L+.10),(.05,L+.10)),curve((.05,L+.10),(.34,L+.44),False),S((.34,L+.44),(.40,L+.44)),S((.40,L+.44),(.40,L+.50)),arc((.40,L+.50),(.49,L+.58),.28),S((.49,L+.58),(.49,L+.655))]
CRWN=[S((0,-2.25),(.07,-2.25)),arc((.07,-2.25),(.07,-2.10),.35),S((.07,-2.10),(.10,-2.10),),S((.10,-2.10),(.10,-1.78)),S((.10,-1.78),(.16,-1.78)),curve((.16,-1.78),(.52,-1.28),True,8),S((.52,-1.28),(.58,-1.28)),S((.58,-1.28),(.58,-1.16)),arc((.58,-1.16),(.86,-.84),-.18,7),S((.86,-.84),(.92,-.84)),S((.92,-.84),(.92,-.72)),arc((.92,-.72),(1.0,-.655),.25)]
half=[S((HALF,-.50),(HALF,-.78)),S((HALF,-.78),(.75,-.78)),curve((.75,-.78),(.60,-.95),True,6),S((.60,-.95),(.56,-.95)),S((.56,-.95),(.56,-1.05)),S((.56,-1.05),(.42,-1.05)),arc((.42,-1.05),(.36,-.98),.25),S((.36,-.98),(0,-.98))]
CAPT=[S((0,-2.55),(.05,-2.55)),arc((.05,-2.55),(.05,-2.38),.45),S((.05,-2.38),(.02,-2.38)),S((.02,-2.38),(.02,-2.10)),S((.02,-2.10),(.08,-2.10)),curve((.08,-2.10),(.36,-1.55),False,8),S((.36,-1.55),(.42,-1.55)),S((.42,-1.55),(.42,-1.46)),arc((.42,-1.46),(.52,-1.34),.28),S((.52,-1.34),(.52,-1.04)),S((.52,-1.04),(0,-1.04))]
STRIP=.90
def length(prof): return sum(np.linalg.norm(np.diff(g,axis=0),axis=1).sum() for g in prof)
ROWS={}; at=.05
for n,l in (('coffer',length(COFFER)),('crown',length(CRWN)),('beam',length(half)),('cap',length(CAPT)),('strip',STRIP)): ROWS[n]=(at,l); at+=l+.06
TALL=at
class T:
    """mouldings with tiled pictures: u along, v across"""
    def __init__(s): s.v=[];s.uv=[];s.f=[];s.n=0
    def quad(s,A,B,ua,ub,va,vb,way):
        """A, B: two rails of points, ua/ub along each, va..vb across. way: a direction the front looks"""
        k=len(A); V=np.vstack([A,B]); U=np.r_[np.c_[ua,np.full(k,va)],np.c_[ub,np.full(k,vb)]]; F=[]
        for i in range(k-1): F+=[(i,i+1,k+i+1),(i,k+i+1,k+i)]
        return V,U,np.array(F)
    def rails(s,rails,us,vs,way):
        m,k=len(rails),len(rails[0]); V=np.vstack(rails); U=np.vstack([np.c_[us[i],np.full(k,vs[i])] for i in range(m)]); F=[]
        for i in range(m-1):
            for j in range(k-1): a,b,c,d=i*k+j,i*k+j+1,(i+1)*k+j,(i+1)*k+j+1; F+=[(a,b,d),(a,d,c)]
        F=np.array(F); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); w=way(V[F].mean(1)) if callable(way) else np.tile(np.array(way,float),(len(F),1))
        if np.einsum('ij,ij->i',g,w).sum()<0: F=F[:,::-1]
        s.v.append(V);s.uv.append(U);s.f.append(F+s.n);s.n+=len(V)
    def frame(s,rect,prof,row,out=False):
        """a moulding round a rectangle, mitred. out: round the outside of it"""
        x0,x1,z0,z1=rect; a0=ROWS[row][0]; sg=-1 if out else 1; c=np.array([(x0+x1)/2,0,(z0+z1)/2])
        for side in range(4):
            a=a0
            for g in prof:
                R=[];U=[];W=[]
                for i,(d,y) in enumerate(g):
                    if i: a+=np.linalg.norm(g[i]-g[i-1])
                    d*=sg; q=[((x0+d,z0+d),(x1-d,z0+d)),((x1-d,z0+d),(x1-d,z1-d)),((x1-d,z1-d),(x0+d,z1-d)),((x0+d,z1-d),(x0+d,z0+d))][side]
                    R.append(np.array([(q[0][0],y,q[0][1]),(q[1][0],y,q[1][1])])); U.append(np.array([q[0][side%2],q[1][side%2]])/LEN+side*.37+x0*.13+z0*.071); W.append(a)
                inw=np.array([(0,0,1),(-1,0,0),(0,0,-1),(1,0,0)][side],float)*sg; dv=g[-1]-g[0]; no=inw*abs(dv[1])+np.array([0,-1,0])*abs(dv[0])
                if out and g[0][1]==g[-1][1] and dv[0]>0: no=np.array([0,-1.,0])
                s.rails(R,U,W,no)
    def beam(s,a,b,z,ax):
        for m in (1,-1):
            v=ROWS['beam'][0]
            for g in half:
                R=[];U=[];W=[]
                for i,(d,y) in enumerate(g):
                    if i: v+=np.linalg.norm(g[i]-g[i-1])
                    p=[(t,y,z+m*d) if ax==0 else (z+m*d,y,t) for t in (a,b)]; R.append(np.array(p)); U.append(np.array([a,b])/LEN+z*.11+m*.21); W.append(v)
                dv=g[-1]-g[0]; no=np.array([0,-abs(dv[0]),m*abs(dv[1])] if ax==0 else [m*abs(dv[1]),-abs(dv[0]),0]); s.rails(R,U,W,no)
    def strip(s,x0,x1,z0,z1,y):
        ax=0 if x1-x0>z1-z0 else 1; v0=ROWS['strip'][0]; w=min(z1-z0,x1-x0); va,vb=v0+(STRIP-w)/2,v0+(STRIP+w)/2
        if ax==0: R=[np.array([(x0,y,z),(x1,y,z)]) for z in (z0,z1)]; U=[np.array([x0,x1])/LEN+z0*.17]*2
        else: R=[np.array([(x,y,z0),(x,y,z1)]) for x in (x0,x1)]; U=[np.array([z0,z1])/LEN+x0*.17]*2
        s.rails(R,U,[va,vb],(0,-1,0))
    def turned(s,c,prof,n,row='strip'):
        """a small turned boss under c: prof = [(down, radius)]"""
        R=[];U=[];W=[];v0=ROWS[row][0]
        for i,(d,r) in enumerate(prof):
            t=np.linspace(0,2*np.pi,n+1); R.append(np.c_[c[0]+r*np.cos(t),np.full(n+1,c[1]-d),c[2]+r*np.sin(t)]); U.append(t*r/LEN+c[0]*.3); W.append(v0+.1+r)
        C=np.array(c,float); s.rails(R,U,W,lambda P:np.c_[P[:,0]-C[0],np.full(len(P),-.15),P[:,2]-C[2]])
    def done(s,pic):
        V=np.vstack(s.v);F=np.vstack(s.f);U=np.vstack(s.uv); U[:,1]=1-U[:,1]/TALL
        return {'v':V,'f':F,'uv':U[F],'n':vnormals(V,F),**pic}
# ---------- the wood picture
def picture(SZ=2048):
    H,Wd=SZ,SZ; v=(np.arange(H)+.5)/H*TALL; th=(np.arange(Wd)+.5)/Wd*2*np.pi
    crease=np.zeros(H);edge=np.zeros(H)
    for nme,prof,sg in (('coffer',COFFER,1),('crown',CRWN,1),('beam',half,1),('cap',CAPT,1)):
        a=ROWS[nme][0]; pts=np.vstack([g if i==0 else g[1:] for i,g in enumerate(prof)]); d=np.diff(pts,axis=0); l=np.linalg.norm(d,axis=1); k=l>1e-6; d=d[k];l=l[k]; s_=np.r_[0,np.cumsum(l)]; an=np.arctan2(d[:,1],d[:,0]); tu=(np.diff(an)+np.pi)%(2*np.pi)-np.pi
        if nme=='beam': tu=-tu
        for p,t in zip(s_[1:-1],tu):
            g=np.exp(-((v-a-p)/.030)**2); 
            if t>0: crease=np.maximum(crease,min(1,t/1.2)*np.exp(-np.abs(v-a-p)/.045))
            else: edge=np.maximum(edge,min(1,-t/1.2)*np.exp(-((v-a-p)/.014)**2))
    YV,TH=np.meshgrid(v,th,indexing='ij'); P=lambda g,s,o=0:np.stack([np.cos(TH)*g+o,np.sin(TH)*g+o*.7,YV*s],-1)
    warp=.10*fbm(P(.9,.8),1.,3); gr=fbm(np.stack([np.cos(TH)*.9,np.sin(TH)*.9,(YV+warp)*9],-1),1.,5); fine=fbm(np.stack([np.cos(TH)*5+3,np.sin(TH)*5,(YV+warp*.6)*46],-1),1.,3); ring=.5+.5*np.sin((YV+warp*2.2+.05*gr)*34)
    t=np.clip(.45+.9*gr+.22*(ring-.5),0,1)[...,None]; c=srgb('6b3a20')*t+srgb('2f150b')*(1-t); c=c*(1+.30*fine[...,None])
    pore=np.clip((fine-.22)*5,0,1); c=c*(1-.45*pore)[...,None]
    cr=(crease[:,None]*(.75+.5*fbm(P(3.,3.),1.,3)))[...,None]; c=c*(1-.80*np.clip(cr,0,1))
    w=(edge[:,None]*np.clip(.45+1.3*fbm(P(4.,2.,5),1.,4),0,1))[...,None]; c=c+(srgb('a5744a')-c)*.62*w
    scuff=np.clip((fbm(P(6.,5.,9),1.,5)-.30)*4,0,1)*.35; c=c+(srgb('7d5636')-c)*scuff[...,None]
    du=np.clip(.15+.9*fbm(P(1.6,1.2,2),1.,4),0,1)*.22; c=c+(srgb('5d4e3e')-c)*du[...,None]
    h=-.010*pore+.004*fine-.004*ring; r=.36+.25*pore+.35*du+.3*crease[:,None]-.08*w[...,0]
    pxu,pxv=Wd/LEN,H/TALL; gx=(np.roll(h,-1,1)-np.roll(h,1,1))/2*pxu; gy=(np.roll(h,-1,0)-np.roll(h,1,0))/2*pxv; nx,ny,nz=-gx,gy,np.ones_like(gx); q=np.sqrt(nx*nx+ny*ny+1)
    I=lambda a:Image.fromarray((np.clip(a,0,1)*255+.5).astype('uint8'))
    return {'color':I(c),'normal':I(np.stack([nx/q,ny/q,nz/q],-1)*.5+.5).resize((1024,1024),Image.LANCZOS),'rough':I(r)}
# ---------- the rooms' layout
def bays():
    """edges of the coffer openings, along x and along z"""
    def split(a,b,n,w=.84): s=(b-a-w*(n-1))/n; return [(a+i*(s+w),a+i*(s+w)+s) for i in range(n)]
    m=HALF+.12
    xs=split(X0+CROWN+.10,MX[0]-m,2)+split(MX[0]+m,MX[1]-m,3)+split(MX[1]+m,X1-CROWN-.10,2)
    zs=split(Z0+CROWN+.10,MZ[0]-m,1)+split(MZ[0]+m,MZ[1]-m,3)+split(MZ[1]+m,Z1-CROWN-.10,1); return xs,zs
def ceiling():
    xs,zs=bays(); pic=picture(); a=T();b=T();cp=T(); pl=R()
    for i,(x0,x1) in enumerate(xs):
        for j,(z0,z1) in enumerate(zs):
            a.frame((x0,x1,z0,z1),COFFER,'coffer')
            d=.49+.42; rc=(x0+d,x1-d,z0+d,z1-d)
            if not (i==3 and j==2):
                g=[(0,.01),(.03,-.045),(.075,-.075),(.12,-.045),(.15,.01)]
                for q in (0,):
                    ring=[np.array([(rc[0]+e,y,rc[2]+e),(rc[1]-e,y,rc[2]+e),(rc[1]-e,y,rc[3]-e),(rc[0]+e,y,rc[3]-e)]) for e,y in g]
                    V=np.vstack(ring);F=[]
                    for k in range(len(g)-1):
                        for s in range(4): p,q_=k*4+s,k*4+(s+1)%4; F+=[(p,q_,q_+4),(p,q_+4,p+4)]
                    F=np.array(F); n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); F=F if n[:,1].sum()<0 else F[:,::-1]; pl.add(V,F,'p')
    # undersides between the openings
    ex=[X0]+[e for x in xs for e in x]+[X1]; ez=[Z0]+[e for z in zs for e in z]+[Z1]
    for i in range(0,len(ex),2): a.strip(ex[i],ex[i+1],Z0,Z1,LOW)
    for j in range(0,len(ez),2):
        for x0,x1 in xs: a.strip(x0,x1,ez[j],ez[j+1],LOW)
    near=lambda v,M:any(abs(v-m)<1.2 for m in M)
    for i in range(len(xs)-1):
        for j in range(len(zs)-1):
            cx=(xs[i][1]+xs[i+1][0])/2; cz=(zs[j][1]+zs[j+1][0])/2
            if near(cx,MX) or near(cz,MZ): continue
            a.turned((cx,LOW,cz),[(0,.36),(.05,.36),(.075,.32),(.06,.27),(.07,.20),(.12,.15),(.16,.08),(.17,.001)],16)
    for z in MZ: b.beam(X0,X1,z,0)
    for x in MX:
        for z0,z1 in ((Z0,MZ[0]-.40),(MZ[0]+.40,MZ[1]-.40),(MZ[1]+.40,Z1)): b.beam(z0,z1,x,1)
    b.frame((X0,X1,Z0,Z1),CRWN,'crown')
    h=SHAFT; cp.frame((-h,h,-h,h),CAPT,'cap',True)
    V=np.vstack([p['v'] for p in pl.P]); o=0;F=[]
    for p in pl.P: F.append(p['f']+o);o+=len(p['v'])
    F=np.vstack(F); flat=Image.new('RGB',(64,64),(150,140,120)); bead={'v':V,'f':F,'uv':np.c_[V[:,0]/8,V[:,2]/8][F],'n':vnormals(V,F),'color':flat,'normal':Image.new('RGB',(64,64),(128,128,255)),'rough':Image.new('L',(64,64),230)}
    return {'CeilingCoffers':a.done(pic)},{'CeilingBeams':b.done(pic),'ColumnCapital':cp.done(pic)},{'CeilingBeads':bead}
SHAFT=1.1
if __name__=='__main__':
    SHAFT=float(sys.argv[1]) if len(sys.argv)>1 else 1.1
    A,B,C=ceiling()
    print({n:len(d['f']) for m in (A,B,C) for n,d in m.items()},bays())
    A['CeilingCoffers']['color'].save('/tmp/trim.png')
    glb(A,'CeilA.glb',90); glb(B,'CeilB.glb',90); glb(C,'CeilC.glb',90)
