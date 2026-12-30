import sys; from kit import *
def srgb(h): return hexc(h)
def sofa(SZ,Q=1,hw=3.2,nc=2,old=False,name='Sofa',wing=False):
    TY=1.36 if wing else 1.; up=lambda y:.9+(y-.9)*TY
    inn=hw-.30; cw=inn/nc-.035; CX=[(-inn+(2*i+1)*inn/nc) for i in range(nc)]; bw=hw-.25
    BT=[(x,y) for y,xs in ((2.05,(-2.2,-1.1,0,1.1,2.2) if nc>1 else ((-.55,.55) if wing else (-1.1,0,1.1))),(2.62,(-1.65,-.55,.55,1.65) if nc>1 else ((0,) if wing else (-.55,.55)))) for x in xs]; RB=rot('x',7)
    def wr(p,a=.018,s=1.7): return a*fbm(p*np.array([1,1.4,1.]),s,4)
    def frame(p):
        d=rbox(p,(0,.86,.05),(hw+.05,.40,1.27),.09); return d+wr(p,.012)
    def arms(p):
        q=p*np.array([1,1,1.]); q[...,0]=np.abs(q[...,0]); zz=np.abs(q[...,2]-.0)-1.28
        out=.05*np.clip((q[...,1]-1.2),0,1)
        d=rbox(q,(hw,1.25,0),(.27,.78,1.29),.10); r=np.hypot(q[...,0]-hw-.04-out,(q[...,1]-2.22)*1.06)-.345; r=np.linalg.norm(np.maximum(np.stack([r+.08,zz+.08],-1),0),axis=-1)+np.minimum(np.maximum(r+.08,zz+.08),0)-.08
        return smin(d,r,.10)+wr(p,.014)+.022*np.exp(-((q[...,1]-1.93)/.05)**2)*(q[...,2]<-1.1)
    def back(p):
        p0=p
        if wing: p=p.copy(); p[...,1]=.9+(p[...,1]-.9)/TY
        q=(p-np.array([0,.9,1.06]))@RB; arch=.16*np.cos(np.clip(p[...,0]/bw,-1,1)*np.pi/2)
        d=rbox(q,(0,1.03,.08),(bw,1.17+0*arch.mean(),.27),.22); r=np.hypot((q[...,1]-2.08-arch),(q[...,2]-.12)*1.0)-.27; e=np.abs(q[...,0])-bw+.02; r=np.linalg.norm(np.maximum(np.stack([r+.1,e+.1],-1),0),axis=-1)+np.minimum(np.maximum(r+.1,e+.1),0)-.1
        d=smin(d,r,.22); fr=p[...,2]<1.15
        for x,y in BT:
            D=np.hypot(p[...,0]-x,(p[...,1]-y)); d=d+fr*.13*np.exp(-(D/.16)**2)
        # diamond pleats between the buttons
        g=9
        for x,y in BT:
            for x2,y2 in BT:
                if y2>y and abs(abs(x2-x)-.55)<.01:
                    a=np.array([x,y]);b=np.array([x2,y2]);t=np.clip(((p[...,:2]-a)@(b-a))/((b-a)@(b-a)),0,1);g=np.minimum(g,np.linalg.norm(p[...,:2]-a-t[...,None]*(b-a),axis=-1))
        d=d+fr*.045*np.exp(-(g/.05)**2)
        if wing:
            w=(p0-np.array([0,.9,1.06]))@RB; ax=np.abs(w[...,0]); y,z=w[...,1],w[...,2]; f=-.95+.34*np.clip((y-1.5)/1.6,0,1)**1.6+.30*np.exp(-((y-1.35)/.30)**2)
            e=rbox(np.stack([ax-.05*np.clip(-z,0,1),y,(z-.2)/np.maximum((.2-f),.2)],-1),(hw-.10,2.05,-.5),(.135,1.02,.5),.12); roll=np.hypot(ax-(hw-.07),z-f-.02)-.165; roll=np.maximum(roll,np.maximum(1.05-y,y-3.03)); d=smin(d,smin(e,roll,.08),.13)
        return d+wr(p0,.012)
    def cush(p,c):
        s=1 if c>=0 else -1; q=(p-np.array([c,1.60,-.17]))@rot('y',1.2*s)@rot('z',.8*s); u=np.clip(np.abs(q[...,0])/(cw-.01),0,1);w=np.clip(np.abs(q[...,2])/1.10,0,1); puff=(1-u**3)*(1-w**3)
        sag=.10*np.exp(-((q[...,0]/.75)**2+((q[...,2]+.1)/.55)**2)); q2=q.copy(); q2[...,1]=np.where(q[...,1]>0,q[...,1]+sag-.03,q[...,1])/(.82+.38*puff)
        return (rbox(q2,(0,0,0),(cw,.235,1.12),.17)*.85)+.020*fbm(p*np.array([1,1,1.]),2.6,4)*(1-.4*puff)
    P=[]
    for fn,lo,hi,h,t,m in ((frame,(-hw-.2,.35,-1.4),(hw+.2,1.4,1.5),.06,420,'body'),(arms,(-hw-.6,.35,-1.5),(hw+.6,2.75,1.5),.045,1700,'body'),((back,(-hw-.35,.6,-.5),(hw+.35,4.75,2.1),.05,3000,'back') if wing else (back,(-bw-.15,.6,.6),(bw+.15,3.75,1.9),.045,1900,'back')),)+tuple(((lambda p,c=c:cush(p,c)),(c-cw-.2,1.1,-1.5),(c+cw+.2,2.2,1.1),.042,850,'seat') for c in CX):
        v,f=mesh(fn,lo,hi,h,int(t*Q),.7); P.append({'v':v,'f':f,'mat':m,'a':np.zeros((len(v),1))})
    # cord sewn round the cushions
    for c0 in CX:
        s=1 if c0>=0 else -1; R=(rot('y',1.2*s)@rot('z',.8*s)); o=np.array([c0,1.60,-.17]); a0,b0,r0=cw-.25,.87,.10; path=[]
        for cx,cz,k in ((a0,b0,0),(-a0,b0,1),(-a0,-b0,2),(a0,-b0,3)):
            for t in (0,.5,1): an=(k+t)*np.pi/2; path.append((cx+r0*np.cos(an),cz+r0*np.sin(an),np.cos(an),np.sin(an)))
        full=[]
        for i,p0 in enumerate(path):
            p1=path[(i+1)%len(path)]; n=5 if i%3==2 else 1
            for j in range(n): t=j/n; full.append([p0[k]*(1-t)+p1[k]*t for k in range(4)])
        for sg in (1,-1):
            loop=[]
            for x,z,nx,nz in full:
                t=np.linspace(0,.7,400)[:,None]; q=np.array([x,0,z])+t*np.array([nx*.80,.60*sg,nz*.80]); w=q@R.T+o; c=cush(w,c0); i=np.nonzero(c>-.004)[0][0]; loop.append(w[i])
            loop.append(loop[0]); v,f=tube(loop,.026,4,False); f=f if np.einsum('ij,ij->i',v[f[:,0]]-np.repeat(np.array(loop),4,0)[f[:,0]],np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])).sum()>0 else f[:,::-1]; P.append({'v':v,'f':f,'mat':'pipe'})
    for x,y in BT:
        y=up(y); z=np.linspace(.4,1.8,560); q=np.stack([0*z+x,0*z+y,z],1); zz=z[np.nonzero(back(q)<0)[0][0]]; v,f=mesh(lambda p:ell(p,(x,y,zz+.0),(.062,.062,.04)),(x-.1,y-.1,zz-.1),(x+.1,y+.1,zz+.1),.025,44); P.append({'v':v,'f':f,'mat':'btn'})
    for x in (-hw+.25,hw-.25):
        for z in (-1.02,1.02):
            v,f=lathe([(0,.0,.0,x,z),(0,.085,.085,x,z),(.10,.13,.13,x,z),(.22,.15,.15,x,z),(.32,.10,.10,x,z),(.36,.14,.14,x,z),(.55,.15,.15,x,z)],10); P.append({'v':v,'f':f[:,::-1] if np.einsum('ij,ij->i',v[f[:,0]]-[x,.2,z],np.cross(v[f[:,1]]-[x,.2,z],v[f[:,2]]-[x,.2,z])).sum()<0 else f,'mat':'wood'})
    base=srgb('4b453b' if old else '502b25')
    def cloth(dark,wearfn,pipe):
        def f(P,N,A,ao):
            # weave drawn along whichever two directions lie in the surface
            n=np.abs(N); a=np.where(n[:,0]>np.maximum(n[:,1],n[:,2]),P[:,2],P[:,0]); b=np.where(n[:,1]>np.maximum(n[:,0],n[:,2]),P[:,2],P[:,1]); w=.5*np.sin(a*150)+.5*np.sin(b*150); slub=noise(np.stack([a*3,b*60,0*a],1),1.)
            c=base*dark*(1+.16*fbm(P,1.1,5)[:,None]); wear=np.clip(wearfn(P,N)*(.75+.7*fbm(P,2.6,4)),0,1); c=c*(1-wear[:,None])+srgb('6a6353' if old else '7e5646')*dark**.4*wear[:,None]
            st=np.clip((fbm(P+3.1,.75,4)-(.12 if old else .30))*(4 if old else 5),0,1)*(N[:,1]>-.2); c=c*(1-.38*st[:,None]*np.array([.8,1,1.1])); thin=np.clip((wear-.72)*5,0,1)*(noise(P,30.)>.1); c=c*(1-.5*thin[:,None])+srgb('a08a6a')*.5*thin[:,None]
            h=.0022*w+.001*slub; pi=pipe(P,N) if pipe else 0*a; h=h+.03*np.sqrt(np.clip(1-pi**2,0,1))*(np.abs(pi)<1) if pipe else h
            if pipe: c=np.where((np.abs(pi)<1)[:,None],c*1.12,c); c=np.where(((np.abs(pi)>=1)&(np.abs(pi)<1.8))[:,None],c*.55,c)
            if old:
                g=fbm(P+17.,1.5,5); tr=np.clip((g-.36)*14,0,1); rim=np.exp(-((g-.355)/.02)**2); bat=srgb('8d8571')*(1+.25*fbm(P,14.,3)[:,None]); c=c*(1-tr[:,None])+bat*tr[:,None]; c=c*(1-.55*rim[:,None]); h=h*(1-tr)-.012*tr+.006*tr*noise(P,26.); c=c*(1-.35*np.clip(1.2-P[:,1],0,1)[:,None])
            c=c*(1+.07*w[:,None]+.035*slub[:,None])*(.22+.78*ao[:,None]); return c,h,np.full(len(P),.95)
        return f
    def cwear(P,N): 
        x=np.min([np.abs(P[:,0]-c) for c in CX],axis=0); return np.exp(-((x/.8)**2+((P[:,2]+.35)/.65)**2))*np.clip(N[:,1],0,1)*.95+.65*np.exp(-((P[:,2]+1.25)/.12)**2)
    def awear(P,N): return np.clip((np.abs(P[:,0])>hw-.5)*(np.exp(-((P[:,1]-2.55)/.16)**2)*(.95*np.exp(-((P[:,2]+.75)/.65)**2)))+.5*np.exp(-((P[:,1]-.5)/.08)**2),0,1)
    def bwear(P,N): return .75*np.exp(-((P[:,1]-up(3.28))/.16)**2)*(P[:,2]<1.5)
    def cpipe(P,N): y=(P[:,1]-1.60); return np.where(np.abs(N[:,1])<.96,np.minimum(np.abs(y-.17),np.abs(y+.17))/.028,9)
    def apipe(P,N):
        x=np.abs(P[:,0]); r=np.hypot(x-hw-.07,(P[:,1]-2.22)*1.06); return np.where((P[:,2]<-1.12)&(x>hw-.4),np.where(P[:,1]>2.0,np.abs(r-.27),np.minimum(np.abs(x-hw+.21),np.abs(x-hw-.21)))/.026,9)
    def wood(P,N,A,ao): g=np.sin(P[:,1]*14+4*fbm(P*np.array([6,1,6.]),1.)); return srgb('3a2015')*(1+.2*g[:,None])*(.35+.65*ao[:,None]),.001*g,np.full(len(P),.45)
    M={'body':cloth(1.,awear,apipe),'back':cloth(1.,bwear,None),'seat':cloth(.86,cwear,None),'pipe':cloth(1.05,lambda P,N:.35+.4*fbm(P,2.,3),None),'btn':cloth(.8,lambda P,N:0*P[:,0]+.3,None),'wood':wood}
    fl=(np.array([[-9,0,-9],[9,0,-9],[9,0,9],[-9,0,9.]]),np.array([[0,2,1],[0,3,2]]))
    return bake(P,SZ,M,name,extra=[fl],ao_dist=1.0)
def sheet(SZ,Q=1,hw=3.2,name='Sheet'):
    def solid(p):
        q=p.copy(); y=p[...,1]
        d=smin(rbox(p,(0,.7,-.05),(hw+.1,1.22,1.30),.16),rbox(p*np.array([1,1,1.]),(0,1.35,1.12),(hw-.05,2.18,.34),.22),.42)
        x=np.abs(p[...,0]); q=np.stack([x,p[...,1],p[...,2]],-1); d=smin(d,rbox(q,(hw+.02,.95,-.02),(.33,1.62,1.30),.26),.30); return d
    def fn(p):
        y=p[...,1]; dn=np.clip((2.4-y)/2.4,0,1); st=np.array([2.3,.16,2.3]); fo=noise(p*st+3.,1.)+.55*noise(p*st+9.,2.3); side=np.clip(-(solid(p+np.array([0,.25,0]))-solid(p))*4,0,1)
        d=solid(p)-.05-dn**1.6*(.13+.15*fo)-.03*fbm(p@rot('y',30)*np.array([1,1,2.2]),1.3,4)-.10*np.exp(-(y/.10)**2)*(1+fo)
        return np.maximum(d,.0-y)*.8
    v,f=mesh(fn,(-hw-1.1,-.1,-2.1),(hw+1.1,3.95,2.3),.055,int((2600+900*hw)*Q),.8)
    def cloth(P,N,A,ao):
        n=np.abs(N); a=np.where(n[:,0]>np.maximum(n[:,1],n[:,2]),P[:,2],P[:,0]); b=np.where(n[:,1]>np.maximum(n[:,0],n[:,2]),P[:,2],P[:,1]); w=.5*np.sin(a*170)+.5*np.sin(b*170)
        c=srgb('8a8371')*(1+.13*fbm(P,1.2,5)[:,None]); g=fbm(P*np.array([1,.35,1.])+5,.7,5); m=np.clip((g-.10)*4,0,1); rim=np.exp(-((g-.11)/.02)**2); c=c*(1-.42*m[:,None]*np.array([.8,1.,1.25]))*(1-.16*rim[:,None])
        gr=np.exp(-P[:,1]/.45)*(.8+.5*fbm(P,3.,3)); c=c*(1-.6*np.clip(gr,0,1)[:,None]); du=np.clip(N[:,1],0,1)**3*(.5+.5*fbm(P,2.,4)); c=c*(1+.10*du[:,None])
        cr=np.minimum(np.abs((P[:,0]/1.45+.5)%1-.5)*1.45,np.abs((np.where(n[:,1]>.6,P[:,2],P[:,1])/1.2+.3)%1-.5)*1.2); k=np.exp(-(cr/.018)**2); mo=np.clip((noise(P*1.,9.)*.6+noise(P,23.)*.5-.62)*6,0,1); c=c*(1-.35*mo[:,None])
        return c*(1+.05*w[:,None])*(1-.07*k[:,None])*(.18+.82*ao[:,None]),.0016*w+.006*k+.010*fbm(P,4.,3),np.full(len(P),.97)
    fl=(np.array([[-9,0,-9],[9,0,-9],[9,0,9],[-9,0,9.]]),np.array([[0,2,1],[0,3,2]]))
    return bake([{'v':v,'f':f,'mat':'c'}],SZ,{'c':cloth},name,extra=[fl],ao_dist=1.2)
def hotelbed(SZ,Q=1):
    """length along z, head at +z, 5 wide, 7 long, mattress top at 2.1"""
    W=2.5; P=[]
    def add(fn,lo,hi,h,t,m,L=None): v,f=mesh(fn,lo,hi,h,int(t*Q),.6); (P if L is None else L).append({'v':v,'f':f,'mat':m})
    def board(w,y0,top,z0,z1,n,m='wood'):
        xs=np.linspace(-w,w,n); V=[];F=[]
        def strip(A,B,out):
            o=len(V); V.extend(A); V.extend(B); k=len(A)
            for i in range(k-1):
                q=[(o+i,o+i+1,o+k+i+1),(o+i,o+k+i+1,o+k+i)]
                g=np.cross(np.array(V[q[0][1]])-V[q[0][0]],np.array(V[q[0][2]])-V[q[0][0]]); F.extend(q if g@np.array(out)>0 else [t[::-1] for t in q])
        T=[top(x) for x in xs]
        for z,o in ((z0,-1),(z1,1)):
            for t0,t1 in ((0,.5),(.5,1)): strip([(x,y0+(t-y0)*t0,z) for x,t in zip(xs,T)],[(x,y0+(t-y0)*t1,z) for x,t in zip(xs,T)],(0,0,o))
        strip([(x,t,z0) for x,t in zip(xs,T)],[(x,t,z1) for x,t in zip(xs,T)],(0,1,0)); strip([(x,y0,z0) for x in xs],[(x,y0,z1) for x in xs],(0,-1,0))
        for x,t in ((-w,T[0]),(w,T[-1])): strip([(x,y0,z0),(x,t,z0)],[(x,y0,z1),(x,t,z1)],(x,0,0))
        P.append({'v':np.array(V,float),'f':np.array(F),'mat':m})
    hr=lambda x:3.76+.42*np.cos(np.clip(x/2.7,-1,1)*np.pi/2)**.8
    board(2.62,.33,hr,3.55,3.73,15); xs=np.linspace(-2.60,2.60,15); v,f=tube([(x,hr(x)+.03,3.63) for x in xs],.115,7); f=f if np.einsum('ij,ij->i',v[f[:,0]]-np.r_[np.repeat(np.array([(x,hr(x)+.03,3.63) for x in xs]),7,0),[(xs[0],hr(xs[0])+.03,3.63),(xs[-1],hr(xs[-1])+.03,3.63)]][f[:,0]],np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])).sum()>0 else f[:,::-1]; P.append({'v':v,'f':f,'mat':'wood'})
    for cx,hx in ((-1.62,.70),(0,.74),(1.62,.70)):
        t=.30*(cx==0); add(lambda p:smin(rbox(p,(cx,2.75+t/2,3.545),(hx,.62+t/2,.035),.02),rbox(p,(cx,2.75+t/2,3.52),(hx-.14,.48+t/2,.05),.045),.01),(cx-hx-.1,1.9,3.4),(cx+hx+.1,3.85,3.65),.025,170,'wood')
    board(2.5,.48,lambda x:1.72,-3.53,-3.39,3); xs=np.linspace(-2.5,2.5,3); v,f=tube([(x,1.76,-3.46) for x in xs],.095,8); f=f if np.einsum('ij,ij->i',v[f[:,0]]-np.array([0,1.76,-3.46]),np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])).sum()>0 else f[:,::-1]; P.append({'v':v,'f':f,'mat':'wood'})
    for cx in (-1.25,1.25): add(lambda p:smin(rbox(p,(cx,1.12,-3.535),(1.04,.38,.03),.02),rbox(p,(cx,1.12,-3.555),(.90,.25,.04),.035),.01),(cx-1.2,.6,-3.7),(cx+1.2,1.65,-3.42),.025,150,'wood')
    for s in (-1,1):
        lo=np.array([s*2.47-.06,.53,-3.42]);hi=np.array([s*2.47+.06,1.37,3.58]);V=[];F=[]
        for ax in range(3):
            for sg in (0,1):
                a,b=[k for k in range(3) if k!=ax]; o=len(V)
                for u,w in ((0,0),(1,0),(1,1),(0,1)): c=np.zeros(3); c[ax]=(lo,hi)[sg][ax]; c[a]=(lo,hi)[u][a]; c[b]=(lo,hi)[w][b]; V.append(c)
                t=[(o,o+1,o+2),(o,o+2,o+3)]; g=np.cross(V[o+1]-V[o],V[o+2]-V[o])[ax]; F+=t if (g>0)==(sg==1) else [q[::-1] for q in t]
        P.append({'v':np.array(V),'f':np.array(F),'mat':'wood'})
        for z,t in ((-3.46,1.98),(3.62,3.72)):
            x=s*2.58; pr=[(0,.001),(0,.075),(.10,.12),(.24,.13),(.34,.085),(.42,.13),(1.2,.13),(1.35,.13),(t-.22,.125),(t-.17,.085),(t-.10,.13),(t,.135),(t+.10,.10),(t+.15,.001)]; v,f=lathe([(y,r,r,x,z) for y,r in pr],10); f=f if np.einsum('ij,ij->i',v[f[:,0]]-[x,1,z],np.cross(v[f[:,1]]-[x,1,z],v[f[:,2]]-[x,1,z])).sum()>0 else f[:,::-1]; P.append({'v':v,'f':f,'mat':'wood'})
    TB=[(x,z) for x in (-1.6,-.55,.55,1.6) for z in (-2.6,-1.55,-.5,.55,1.6,2.65)]
    def matt(p):
        q=p.copy(); q[...,1]=q[...,1]+.09*np.exp(-((p[...,0]/1.3)**2+((p[...,2]-.2)/1.8)**2)); D=9.
        for x,z in TB: D=np.minimum(D,np.hypot(p[...,0]-x,p[...,2]-z))
        return rbox(q,(0,1.70,.08),(2.38,.42,3.32),.15)+.035*np.exp(-(D/.13)**2)*(p[...,1]>1.7)+.014*fbm(p,1.7,4)
    add(matt,(-2.6,1.0,-3.4),(2.6,2.4,3.6),.05,1300,'tick')
    PL=[];CV=[];MS=[]
    for cx,ry,sd in ((-1.17,4,0.),(1.17,-5,7.)):
        def pil(p):
            q=(p-np.array([cx,2.37,2.72]))@rot('y',ry)@rot('x',-14); u=np.clip(np.abs(q[...,0])/1.08,0,1);w=np.clip(np.abs(q[...,2])/.70,0,1); th=.05+.30*((1-u**2.6)*(1-w**2.6))**.55; dent=.10*np.exp(-((q[...,0]+.1)/.42)**2-(q[...,2]/.35)**2)*(q[...,1]>0); pin=1+.09*(u*w)**2; o=np.maximum(np.abs(q[...,0])-1.06*pin,np.abs(q[...,2])-.68*pin); return np.maximum((np.abs(q[...,1])+dent-th)*.7,o)+.020*fbm(p*np.array([1,1,1.6])+sd,2.6,4)
        add(pil,(cx-1.4,1.85,1.7),(cx+1.4,3.0,3.55),.042,620,'pillow',PL)
    def cover(edge,drop,wrk,yaw):
        def fn(p):
            base=rbox(p,(0,1.72,-.22),(2.44,.42,3.12),.17); down=np.clip(2.0-p[...,1],0,1.4); fo=.06*np.sin((np.where(np.abs(p[...,0])>2.3,p[...,2],p[...,0]))*5.0+1.4*np.sin(p[...,2]*1.6+p[...,0]))*np.clip(down*1.5,0,1)
            off=base-.075-fo-.07*np.clip(down,0,1)*(np.abs(p[...,0])>2.2)+wrk*fbm(p@rot('y',35)*np.array([1,.6,2.4]),1.1,4)+wrk*.35*fbm(p,3.4,3); d=np.abs(off)-.044; d=np.maximum(d,p[...,2]-edge(p)); d=np.maximum(d,drop(p)-p[...,1]); d=np.maximum(d,-3.30-p[...,2])
            rl=np.hypot(p[...,1]-2.24,(p[...,2]-edge(p)+.17)*.60)-(.10+.02*noise(p,2.1)); rl=np.maximum(rl,np.abs(p[...,0])-2.46); return smin(d,rl+wrk*.4*fbm(p,2.,3),.05)*.85
        return fn
    made=cover(lambda p:1.62+.03*noise(p,1.2),lambda p:.62+.05*noise(p,1.3),.030,0); add(made,(-3.0,.4,-3.6),(3.0,2.8,2.1),.045,2500,'cover',CV)
    e2=lambda p:.75+.42*p[...,0]*.55+.15*np.sin(p[...,0]*1.7)+.10*noise(p,1.6)
    messy=cover(e2,lambda p:np.where(p[...,0]<0,.30,1.15)+.10*np.sin(p[...,2]*1.9),.085,0); add(messy,(-3.1,.1,-3.6),(3.1,2.9,2.6),.045,2700,'cover',MS)
    def wood(P,N,A,ao):
        al=np.where((np.abs(P[:,2])>3.3)[:,None],P[:,[1,0,2]],P[:,[0,2,1]]) if False else P
        v=(np.abs(P[:,0])>2.3)&(np.abs(P[:,2])<3.3); u=np.where(v,P[:,2],P[:,0]); w=np.where(v,P[:,1],P[:,1]); g=np.sin(w*26+5*fbm(np.stack([u*.35,w*2.2,P[:,2]*.3],1),1.,4))*.5+.5*fbm(np.stack([u*1.1,w*22,P[:,2]],1),1.,3)
        wr=np.clip((1-ao)*0+fbm(P,4.,4)*2.2-.75,0,1); c=srgb('452817')*(1+.26*g[:,None])*(1+.10*fbm(P,1.2,3)[:,None]); c=c*(1-.4*wr[:,None])+srgb('7a5638')*.4*wr[:,None]; return c*(.25+.75*ao[:,None]),.0016*g,.42+.25*wr
    def stains(P,s,c,k):
        a=fbm(P*np.array([1,.3,1.])+s,.55,5); m=np.clip((a-.22)*4,0,1); rim=np.exp(-((a-.23)/.018)**2); return c*(1-k*m[:,None]*np.array([.75,1.0,1.35]))*(1-.14*rim[:,None])
    def tick(P,N,A,ao):
        side=np.abs(N[:,0])>.75; u=np.where(side,P[:,1],P[:,0]); t=(u/.34)%1; s=(np.abs(t-.5)<.09)|(np.abs(t-.30)<.025)|(np.abs(t-.70)<.025); c=np.where(s[:,None],srgb('7d6058'),srgb('9c917a'))*(1+.10*fbm(P,1.5,4)[:,None]); c=stains(P,4.,c,.45); w=np.sin(P[:,0]*130)*np.sin(P[:,2]*130+P[:,1]*130); D=np.full(len(P),9.)
        for x,z in TB: D=np.minimum(D,np.hypot(P[:,0]-x,P[:,2]-z))
        b=(D<.05)&(N[:,1]>.3); c=np.where(b[:,None],srgb('6e6250'),c); return c*(1+.05*w[:,None])*(.22+.78*ao[:,None]),.0022*w+.018*np.sqrt(np.clip(1-(D/.05)**2,0,1))*b,np.full(len(P),.94)
    def pillow(P,N,A,ao): w=np.sin(P[:,0]*140)*np.sin(P[:,2]*140); return stains(P,11.,srgb('a49a84')*(1+.09*fbm(P,2.,4)[:,None]),.30)*(1+.04*w[:,None])*(.25+.75*ao[:,None]),.002*w+.005*fbm(P,9.,3),np.full(len(P),.94)
    def coverm(P,N,A,ao):
        n=np.abs(N); sd=(n[:,0]>.65)|(np.abs(P[:,0])>2.52); u=np.where(sd,P[:,1]+.4,np.abs(P[:,0])); z=P[:,2]; rib=np.abs(np.sin(z*np.pi/.085)); tuf=np.sqrt(np.clip(rib,0,1)); lat=(u/.62+z/.62)%1; lat2=(u/.62-z/.62)%1; dia=(np.minimum(np.abs(lat-.5),np.abs(lat2-.5))<.055); h=np.where(dia,.35,tuf)
        c=srgb('54262a')*(1+.17*fbm(P,1.2,5)[:,None]); wear=np.clip(fbm(P+3,1.1,5)*1.6-.15,0,1)*np.clip(N[:,1],0,1); c=c*(1-.45*wear[:,None])+srgb('7d5850')*.45*wear[:,None]; c=np.where(dia[:,None],c*.72,c); c=stains(P,20.,c,.35)
        return c*(.62+.38*h[:,None])*(1+.07*noise(P,34.)[:,None])*(.20+.80*ao[:,None]),.007*h+.002*noise(P,34.),np.full(len(P),.97)
    M=dict(wood=wood,tick=tick,pillow=pillow,cover=coverm); fl=(np.array([[-9,0,-9],[9,0,-9],[9,0,9],[-9,0,9.]]),np.array([[0,2,1],[0,3,2]])); mat=(P[-1]['v'],P[-1]['f']); hd=(P[0]['v'],P[0]['f'])
    return {'Frame':bake(P,SZ,M,'Frame',extra=[fl],ao_dist=1.),'Pillows':bake(PL,SZ//2,M,'Pillows',extra=[mat,hd],ao_dist=.8),'Cover':bake(CV,SZ,M,'Cover',extra=[mat]+[(q['v'],q['f']) for q in PL],ao_dist=.8),'CoverMessy':bake(MS,SZ,M,'CoverMessy',extra=[mat],ao_dist=.8)}
def bed(SZ,Q=1):
    P=[]; W=2.0
    def T(pts,r,seg=8,mat='iron'): v,f=tube(pts,r,seg); f=f if np.einsum('ij,ij->i',v[f[:,0]]-v.mean(0),np.cross(v[f[:,1]]-v.mean(0),v[f[:,2]]-v.mean(0))).sum()>0 else f[:,::-1]; P.append({'v':v,'f':f,'mat':mat})
    def ball(c,r,n=60,mat='iron'): v,f=mesh(lambda p:ell(p,c,(r,r*1.05,r)),np.array(c)-r*1.4,np.array(c)+r*1.4,r/3,n); P.append({'v':v,'f':f,'mat':mat})
    for z,top,arch,low,ns in ((3.42,3.55,.72,1.85,5),(-3.42,2.35,.42,1.70,5)):
        for s in (-1,1):
            T([(s*W,.16,z),(s*W,.4,z),(s*W,1.5,z),(s*W,top,z)],[.055,.085,.085,.08],7); ball((s*W,top+.10,z),.135,70,'brass'); T([(s*W,top-.03,z),(s*W,top+.03,z)],.115,9,'brass'); T([(s*W-.045,.085,z),(s*W+.045,.085,z)],.085,10,'rub')
        ar=lambda x:top-.12+arch*(1-(abs(x)/W)**2.2)
        xs=np.linspace(-W,W,11); T([(x,ar(x),z) for x in xs],.065,6); T([(-W,low,z),(0,low,z),(W,low,z)],.05,7)
        for x in np.linspace(-W,W,ns+2)[1:-1]:
            T([(x,low,z),(x,(low+ar(x))/2,z),(x,ar(x),z)],.038,5); ball((x,(low+ar(x))/2,z),.075,28,'brass')
    for s in (-1,1):
        v,f=mesh(lambda p:rbox(p,(s*(W-.02),1.58,0),(.045,.13,3.4),.02),(s*(W-.02)-.09,1.4,-3.5),(s*(W-.02)+.09,1.8,3.5),.045,60); P.append({'v':v,'f':f,'mat':'iron'})
    for z in np.linspace(-2.9,2.9,7): v,f=mesh(lambda p:rbox(p,(0,1.60,z),(1.95,.03,.13),.015),(-2.05,1.5,z-.2),(2.05,1.7,z+.2),.03,28); P.append({'v':v,'f':f,'mat':'iron'})
    TB=[(x,z) for x in (-1.15,0,1.15) for z in (-2.5,-1.5,-.5,.5,1.5,2.5)]
    def matt(p):
        q=p.copy(); q[...,1]=q[...,1]+.13*np.exp(-((p[...,0]/1.1)**2+((p[...,2]+.2)/1.7)**2)); d=rbox(q,(0,2.0,0),(1.92,.33,3.28),.17)
        D=9.
        for x,z in TB: D=np.minimum(D,np.hypot(p[...,0]-x,p[...,2]-z))
        return d*.95+.055*np.exp(-(D/.15)**2)*(p[...,1]>2)+.022*fbm(p,1.7,4)-.03*np.exp(-((np.abs(p[...,1]-2.0)-.27)/.03)**2)*(np.maximum(np.abs(p[...,0])/1.92,np.abs(p[...,2])/3.28)>.93)
    v,f=mesh(matt,(-2.15,1.5,-3.5),(2.15,2.6,3.5),.05,int(2100*Q)); P.append({'v':v,'f':f,'mat':'tick'})
    def pil(p):
        q=(p-np.array([.12,2.56,2.42]))@rot('y',7)@rot('x',-9); u=np.clip(np.abs(q[...,0])/1.30,0,1);w=np.clip(np.abs(q[...,2])/.78,0,1); th=.05+.30*((1-u**2.6)*(1-w**2.6))**.55; dent=.13*np.exp(-((q[...,0]+.15)/.5)**2-(q[...,2]/.4)**2)*(q[...,1]>0); pin=1+.10*(u*w)**2
        o=np.maximum(np.abs(q[...,0])-1.28*pin,np.abs(q[...,2])-.76*pin); d=np.maximum((np.abs(q[...,1])+dent-th)*.7,o); return d+.022*fbm(p*np.array([1,1,1.6]),2.6,4)
    v,f=mesh(pil,(-1.5,2.0,1.3),(1.7,3.2,3.4),.042,int(950*Q),.8); P.append({'v':v,'f':f,'mat':'pillow'})
    # the blanket: thrown back, hanging further down on one side
    def edge(p): return .05+.30*np.sin(p[...,0]*1.1+.6)+.12*noise(p,1.6)
    def drop(p): return np.where(p[...,0]>0,.98,1.42)+.12*np.sin(p[...,2]*1.9)+.08*noise(p,1.3)
    def blk(p):
        q=p.copy(); base=rbox(q,(0,2.02,-.4),(2.0,.36,3.02),.20); down=np.clip(2.2-p[...,1],0,1.2); side=np.abs(p[...,0])>1.7
        fo=.055*np.sin(p[...,2]*5.2+1.5*np.sin(p[...,2]*1.7))*np.clip(down*1.6,0,1); wr=.085*fbm(p@rot('y',35)*np.array([1,.6,2.4]),1.1,4)+.02*fbm(p,3.4,3); off=base-.09-fo-.10*np.clip(down,0,1)*side+wr*1.1
        d=np.abs(off)-.034; d=np.maximum(d,p[...,2]-edge(p)); d=np.maximum(d,drop(p)-p[...,1]); d=np.maximum(d,-3.30-p[...,2]); rl=np.hypot(p[...,1]-2.50+.10*np.exp(-(p[...,0]/1.)**2),(p[...,2]-edge(p)+.16)*.62)-(.13+.03*noise(p,2.1)); rl=np.maximum(rl,np.abs(p[...,0])-2.02+.06*noise(p,3.)); return smin(d,rl+wr*.4,.05)*.85
    v,f=mesh(blk,(-2.6,.7,-3.6),(2.6,3.0,1.0),.040,int(4600*Q),.7); P.append({'v':v,'f':f,'mat':'wool'})
    def iron(P,N,A,ao):
        r=np.clip((fbm(P,3.2,5)-.02)*4,0,1); chip=np.clip((fbm(P+9,6.,4)-.22)*9,0,1); c=srgb('36332f')*(1+.15*fbm(P,9.)[:,None]); c=c*(1-r[:,None]*.75)+srgb('5e3a22')*(1+.3*noise(P,25.)[:,None])*r[:,None]*.75; c=c*(1-chip[:,None]*.6)+srgb('7a7266')*chip[:,None]*.6*(1-r[:,None]); return c*(.3+.7*ao[:,None]),.004*r*noise(P,30.)-.003*chip,.62+.3*r
    def brass(P,N,A,ao): t=np.clip(.5+fbm(P,7.,4)*1.4,0,1); return (srgb('7c5f2e')*(1-t[:,None])+srgb('3c3322')*t[:,None])*(.4+.6*ao[:,None]),.002*noise(P,30.),.38+.4*t
    def rub(P,N,A,ao): return np.tile(srgb('191715'),(len(P),1))*(.4+.6*ao[:,None]),0*P[:,0],np.full(len(P),.8)
    def stains(P,s,c,k):
        a=fbm(P*np.array([1,.3,1.])+s,.55,5); m=np.clip((a-.16)*4,0,1); rim=np.exp(-((a-.17)/.018)**2); return c*(1-k*m[:,None]*np.array([.75,1.0,1.35]))*(1-.2*rim[:,None]*np.array([.7,1,1.2]))
    def tick(P,N,A,ao):
        side=np.abs(N[:,0])>.75; u=np.where(side,P[:,1]*1.,P[:,0]); u=np.where(np.abs(N[:,2])>.75,P[:,0],u); t=(u/.30)%1; s=((np.abs(t-.5)<.13)|(np.abs(t-.22)<.03)|(np.abs(t-.78)<.03)); c=np.where(s[:,None],srgb('5c6068'),srgb('a69a80'))*(1+.12*fbm(P,1.5,4)[:,None]); c=stains(P,4.,c,.55)
        w=np.sin(P[:,0]*130)*np.sin(P[:,2]*130+P[:,1]*130); D=np.full(len(P),9.)
        for x,z in TB: D=np.minimum(D,np.hypot(P[:,0]-x,P[:,2]-z))
        b=(D<.055)&(N[:,1]>.3); c=np.where(b[:,None],srgb('6e6250'),c); return c*(1+.05*w[:,None])*(.25+.75*ao[:,None]),.0025*w+.02*np.sqrt(np.clip(1-(D/.055)**2,0,1))*b,np.full(len(P),.94)
    def pillow(P,N,A,ao): w=np.sin(P[:,0]*140)*np.sin(P[:,2]*140); return stains(P,11.,srgb('a89c84')*(1+.10*fbm(P,2.,4)[:,None]),.5)*(1+.04*w[:,None])*(.25+.75*ao[:,None]),.0022*w+.004*fbm(P,9.,3),np.full(len(P),.94)
    def wool(P,N,A,ao):
        n=np.abs(N); u=np.where(n[:,0]>.7,P[:,1],P[:,0]); w=np.sin(u*105+P[:,2]*105)*.6+.5*noise(P,34.); z=P[:,2]+.03*noise(P,3.); st=(np.abs(z+2.55)<.13)|(np.abs(z+2.15)<.05)|(np.abs(z-edge(P)+.42)<.07); c=np.where(st[:,None],srgb('7a4a38'),srgb('5c5442'))*(1+.18*fbm(P,1.3,5)[:,None]); c=stains(P,20.,c,.35); return c*(1+.10*w[:,None])*(.22+.78*ao[:,None]),.0045*w,np.full(len(P),.97)
    M=dict(iron=iron,brass=brass,rub=rub,tick=tick,pillow=pillow,wool=wool)
    fl=(np.array([[-9,0,-9],[9,0,-9],[9,0,9],[-9,0,9.]]),np.array([[0,2,1],[0,3,2]]))
    return bake(P,SZ,M,'Bed',extra=[fl],ao_dist=1.0)

K={'Sofa':lambda:sofa(2048,.8),'Bed':lambda:bed(2048,.62),'OldSofa':lambda:sofa(2048,.8,old=True,name='OldSofa'),'OldChair':lambda:sofa(1024,.62,hw=1.735,nc=1,old=True,name='OldChair'),'SheetSofa':lambda:sheet(1024,.8,name='SheetSofa'),'SheetChair':lambda:sheet(1024,.8,hw=1.735,name='SheetChair'),'HotelBed':lambda:hotelbed(1024,1.),'Wingback':lambda:sofa(1024,.62,hw=1.27,nc=1,name='Wingback',wing=True)}
CAM={'Wingback':[((-4.2,4.0,-6.6),(0,2.1,0)),((4.6,4.2,5.2),(0,2.1,0))],'Sofa':[((-4.6,4.6,-8.2),(0,1.4,0)),((.5,3.6,-3.6),(1.6,1.6,0))],'Bed':[((-6.5,5.4,-7.5),(0,1.6,0))],'HotelBed':[((-6.8,5.8,-7.5),(0,1.5,0)),((6.5,4.5,-3.5),(0,1.5,1))]}
if __name__=='__main__':
    import copy
    for n in sys.argv[1].split(','):
        d=K[n](); d=d if 'v' not in d else {n:d}
        for x in d.values():
            if x['color'].size[0]>1024: x['normal']=x['normal'].resize((1024,1024),Image.LANCZOS)
        o=f'/mnt/user-data/outputs/{n}.glb'; glb(d,o)
        if len(sys.argv)<3:
            def hide(bpy):
                for ob in list(bpy.data.objects):
                    if ob.name.startswith('CoverMessy'): bpy.data.objects.remove(ob)
            render(o,CAM.get(n,CAM['Sofa'][:1]),f'/tmp/{n}.png',res=(760,600),extra=hide)
