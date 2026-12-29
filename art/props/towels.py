"""White hotel towels for room 1207: a folded stack, a stack of rolls, a dropped towel and a long folded one. They face -z."""
import sys; from show import *
rs=np.random.default_rng(12)
def terry(P,ao,extra=0,band=None,lines=None,damp=1.):
    # short loops all over, flat weave in the band
    n=noise(P,30.)*.6+noise(P+5,17.)*.4; b=np.zeros(len(P)) if band is None else band; l=np.zeros(len(P)) if lines is None else lines
    c=np.tile(srgb('f1efea'),(len(P),1))*(1+.05*fbm(P,1.6,4)+.075*n*(1-b))[:,None]
    st=np.clip((fbm(P+7,.9,4)-.12)*2.2,0,1)*.16*damp; c=c*(1-st)[:,None]*np.array([1,.995,.98]) # damp
    weave=.5+.5*np.sin(P[:,1]*150)*np.sin((P[:,0]+P[:,2])*150); c=c*(1-b*(.10+.05*weave))[:,None]
    c=c*(1-.45*l)[:,None]
    h=.0038*n*(1-b)-.006*b-.012*l+extra*.5
    return np.clip(c,0,1)*(.30+.70*ao[:,None]),h,np.clip(.95-.22*b,0,1)
def bandat(t,c): # one wide band with a thin one on each side
    d=np.abs(t-c); f=lambda a,w:np.clip((w-np.abs(d-a))/.012+.5,0,1); return np.maximum(f(0,.085),f(.15,.02))
def fold(L,T,D,yc,seed,nx=6,x0=0,sag=.02):
    """one folded towel: rounded folds front and back, layers showing at the ends"""
    r=np.random.default_rng(seed); X=np.linspace(-L/2,L/2,nx); h=T/2; d=D/2
    prof=[(-d+.10,h),(-d+.02,h*.72),(-d,h*.42),(-d+.055,.0),(-d,-h*.42),(-d+.02,-h*.72),(-d+.10,-h),(d-.10,-h),(d-.01,-h*.5),(d-.01,h*.5),(d-.10,h)]
    ph=r.uniform(0,6,4); dz=r.uniform(-.045,.045); sk=r.uniform(-.02,.02); V=[];A=[];F=[];m=len(prof)
    for i,x in enumerate(X):
        e=abs(2*i/(nx-1)-1); w=.016*np.sin(x*2.3+ph[0])+.012*np.sin(x*4.1+ph[1])
        for k,(z,y) in enumerate(prof):
            fr=z<0; V.append((x0+x*(1-.012*abs(y)/h)+(.02*np.sin(ph[2]+k) if e>.99 else 0),yc+y*(1-.10*e**4)+.5*w-sag*e*e*.5,z+dz+sk*x+(w if fr else -w))); A.append((0,x,y/T,z/D))
    for i in range(nx-1):
        for k in range(m): a,b=i*m+k,i*m+(k+1)%m; F+=[(a,b,b+m),(a,b+m,a+m)]
    V=np.array(V);F=np.array(F);F=fix(V,F); P=[(V,F,np.array(A,float))]
    for s in (0,nx-1):
        v=V[s*m:(s+1)*m]; c=v.mean(0)+[(.02 if s else -.02),0,0]; v=np.vstack([v,c]); f=np.array([(m,k,(k+1)%m) for k in range(m)]); n=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]).sum(0); f=f if n[0]*(1 if s else -1)>0 else f[:,::-1]
        a=np.array([(1,X[s],y/T,z/D) for z,y in prof]+[(1,X[s],0,0)],float); P.append((v,f,a))
    return P
def foldmat(bx):
    def f(P,N,A,ao):
        cap=A[:,0]>.5; y,z=A[:,2],A[:,3]
        # four layers at the ends, joined round the front and the back
        q=(y+.5)*4; ln=np.exp(-((q-np.round(q))/.085)**2)*(q>.5)*(q<3.5); mid=np.abs(q-2)<.4; ln=np.where(mid,ln*(z>-.44),ln*(np.abs(z)<.40)); ln=np.where(cap,ln,0)
        b=np.where(cap,0,bandat(A[:,1],bx(P))) ; return terry(P,ao,0,b,ln)
    return f
def add(L,parts,mat):
    for v,f,a in parts: L.append({'v':v,'f':f,'mat':mat,'a':a})
def stack():
    L=[];y=-1.5;i=0; Ts=np.array([.44,.41,.45,.42,.40,.45,.43]); Ts*=3/Ts.sum()
    for i,T in enumerate(Ts): add(L,fold(1.98+rs.uniform(-.05,.05),T*1.03,1.86+rs.uniform(-.05,.05),y+T/2,30+i,x0=rs.uniform(-.03,.03)),'fold'); y+=T
    off=rs.uniform(-.07,.07,7); return L,dict(fold=foldmat(lambda P:.52+off[np.clip(((P[:,1]+1.5)/3*7).astype(int),0,6)]))
def rolls():
    L=[];R=.338;C=[]
    for row in range(5):
        for c in range(3 if row%2==0 else 2): C.append(((c-(1 if row%2==0 else .5))*2*R*.985,-1.5+R+row*(3-2*R)/4))
    for j,(cx,cy) in enumerate(C):
        r=np.random.default_rng(60+j); n=14; ph=r.uniform(0,6.28); dz=r.uniform(-.06,.06); rr=R*1.03*np.array([1+.025*np.sin(2*q+ph) for q in np.arange(n)*2*np.pi/n]); V=[];A=[];F=[]
        ring=[(-.93,.86),(-.86,1.),(0,1.01),(.86,1.),(.93,.86)]
        for z,k in ring:
            for t in range(n): q=2*np.pi*t/n; V.append((cx+rr[t]*k*np.sin(q),cy+rr[t]*k*np.cos(q),z+dz)); A.append((0,z,j,0))
        for i in range(4):
            for t in range(n): a,b=i*n+t,i*n+(t+1)%n; F+=[(a,b,b+n),(a,b+n,a+n)]
        V=np.array(V);F=fix(V,np.array(F)); L.append({'v':V,'f':F,'mat':'side','a':np.array(A,float)})
        for s,z in ((-1,-.93),(1,.93)):
            v=[(cx+rr[t]*.86*np.sin(2*np.pi*t/n),cy+rr[t]*.86*np.cos(2*np.pi*t/n),z+dz) for t in range(n)]+[(cx,cy,z+dz-s*.05)]; f=np.array([(n,t,(t+1)%n) for t in range(n)]); v=np.array(v); nn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]).sum(0); f=f if nn[2]*s>0 else f[:,::-1]; L.append({'v':v,'f':f,'mat':'end','a':np.tile([1.,cx,cy,ph],(len(v),1))})
    def side(P,N,A,ao): return terry(P,ao,0,bandat(A[:,1],-.55))
    def end(P,N,A,ao):
        dx,dy=P[:,0]-A[:,1],P[:,1]-A[:,2]; r=np.hypot(dx,dy); th=(np.arctan2(dy,dx)+A[:,3])/(2*np.pi); k=(r/.082-th)%1; l=np.exp(-(np.minimum(k,1-k)/.13)**2); l=np.maximum(l,np.exp(-(r/.03)**2)); return terry(P,ao,.02*(1-l),None,l*.95)
    return L,dict(side=side,end=end)
def dropped():
    nx,nz=26,17; r=np.random.default_rng(3); U,W=np.meshgrid(np.linspace(-1,1,nx),np.linspace(-1,1,nz),indexing='ij')
    def H(u,w):
        q=np.stack([u*1.25,0*u+3.3,w*.8],-1); a=1-np.abs(noise(q+[.6*w[...,None][...,0].mean(),0,0],1.55)); b=1-np.abs(noise(q+11,2.7)); edge=np.clip((1-np.maximum(np.abs(u),np.abs(w)))*3.2,0,1)**.6
        ridge=.30*np.exp(-((w-.35*np.sin(u*2.2+.5))/.20)**2)+.22*np.exp(-((u*.7+w*.75-.35)/.16)**2)+.20*np.exp(-((u*.85-w*.5+.55)/.15)**2)
        return (.16*a**3+.07*b**3+ridge)*edge+.03
    h=H(U,W); X=U*1.16+.10*np.sin(W*3+1)+.05*np.sin(W*7); Z=W*.72+.09*np.sin(U*3.4)+.04*np.sin(U*8+1); gx=np.gradient(h,axis=0);gz=np.gradient(h,axis=1); X=X-gx*.5; Z=Z-gz*.5
    top=np.stack([X,h,Z],-1).reshape(-1,3); bot=top-np.array([0,.03,0]); bot[:,1]=np.maximum(bot[:,1]-.0,0); F=[]
    for i in range(nx-1):
        for j in range(nz-1): a=i*nz+j; F+=[(a,a+1,a+nz+1),(a,a+nz+1,a+nz)]
    F=np.array(F); n=np.cross(top[F[:,1]]-top[F[:,0]],top[F[:,2]]-top[F[:,0]])[:,1].sum(); F=F if n>0 else F[:,::-1]; N=len(top)
    e=[(i*nz,(i+1)*nz) for i in range(nx-1)]+[((i+1)*nz+nz-1,i*nz+nz-1) for i in range(nx-1)]+[(j+1,j) for j in range(nz-1)]+[((nx-1)*nz+j,(nx-1)*nz+j+1) for j in range(nz-1)]
    E=[]; V=np.vstack([top,bot]); cen=V.mean(0)
    for a,b in e:
        for t in ((a,b,b+N),(a,b+N,a+N)):
            nn=np.cross(V[t[1]]-V[t[0]],V[t[2]]-V[t[0]]); E.append(t if nn@(V[t[0]]-cen)>0 else t[::-1])
    A=np.c_[np.zeros(2*N),np.tile(U.reshape(-1),2)*1.16,np.zeros(2*N),np.zeros(2*N)]
    def m(P,N_,A,ao): hem=np.clip((np.abs(A[:,1])-1.09)/.02,0,1); return terry(P,ao,0,np.maximum(np.maximum(bandat(A[:,1],.80),bandat(A[:,1],-.80)),hem*.7))
    return [{'v':V,'f':np.vstack([F,F[:,::-1]+N,np.array(E)]),'mat':'t','a':A}],dict(t=m)
def long():
    L=[]; add(L,fold(5.4,.42,1.75,0,9,nx=12,sag=.03),'fold'); return L,dict(fold=foldmat(lambda P:2.1+0*P[:,0]))
if __name__=='__main__':
    o={}
    for n,fn,sz,d in (('TowelStack',stack,1024,.35),('TowelRolls',rolls,1024,.35),('TowelDropped',dropped,512,.4),('TowelLong',long,512,.4)):
        L,M=fn(); k={n:bake(L,sz,M,n,ao_dist=d)}; o.update(k); print(n,sum(len(p['f']) for p in L))
        glb(k,f'/mnt/user-data/outputs/{n}.glb')
    sys.exit()
    ims=[]
    for n,s in (('TowelStack',[((1.7,1.2,-5.2),(0,0,0))]),('TowelRolls',[((1.7,1.2,-5.2),(0,0,0))]),('TowelDropped',[((1.2,2.6,-3.2),(0,.1,0))]),('TowelLong',[((3.4,2.,-6),(0,0,0))])): render(f'/mnt/user-data/outputs/{n}.glb',s,f'/tmp/{n}.png',res=(560,620),power=1.); ims.append(Image.open(f'/tmp/{n}.png'))
    W=Image.new('RGB',(2240,620)); [W.paste(x,(i*560,0)) for i,x in enumerate(ims)]; W.save('/tmp/towels.png')
