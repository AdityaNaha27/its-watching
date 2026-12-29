import sys; from kit import *
def srgb(h): return hexc(h)
def sofa(SZ,Q=1):
    BT=[(x,y) for y,xs in ((2.05,(-2.2,-1.1,0,1.1,2.2)),(2.62,(-1.65,-.55,.55,1.65))) for x in xs]; RB=rot('x',7)
    def wr(p,a=.018,s=1.7): return a*fbm(p*np.array([1,1.4,1.]),s,4)
    def frame(p):
        d=rbox(p,(0,.86,.05),(3.25,.40,1.27),.09); return d+wr(p,.012)
    def arms(p):
        q=p*np.array([1,1,1.]); q[...,0]=np.abs(q[...,0]); zz=np.abs(q[...,2]-.0)-1.28
        out=.05*np.clip((q[...,1]-1.2),0,1)
        d=rbox(q,(3.2,1.25,0),(.27,.78,1.29),.10); r=np.hypot(q[...,0]-3.24-out,(q[...,1]-2.22)*1.06)-.345; r=np.linalg.norm(np.maximum(np.stack([r+.08,zz+.08],-1),0),axis=-1)+np.minimum(np.maximum(r+.08,zz+.08),0)-.08
        return smin(d,r,.10)+wr(p,.014)+.022*np.exp(-((q[...,1]-1.93)/.05)**2)*(q[...,2]<-1.1)
    def back(p):
        q=(p-np.array([0,.9,1.06]))@RB; arch=.16*np.cos(np.clip(p[...,0]/2.95,-1,1)*np.pi/2)
        d=rbox(q,(0,1.03,.08),(2.95,1.17+0*arch.mean(),.27),.22); r=np.hypot((q[...,1]-2.08-arch),(q[...,2]-.12)*1.0)-.27; e=np.abs(q[...,0])-2.93; r=np.linalg.norm(np.maximum(np.stack([r+.1,e+.1],-1),0),axis=-1)+np.minimum(np.maximum(r+.1,e+.1),0)-.1
        d=smin(d,r,.22); fr=p[...,2]<1.15
        for x,y in BT:
            D=np.hypot(p[...,0]-x,(p[...,1]-y)); d=d+fr*.13*np.exp(-(D/.16)**2)
        # diamond pleats between the buttons
        g=9
        for x,y in BT:
            for x2,y2 in BT:
                if y2>y and abs(abs(x2-x)-.55)<.01:
                    a=np.array([x,y]);b=np.array([x2,y2]);t=np.clip(((p[...,:2]-a)@(b-a))/((b-a)@(b-a)),0,1);g=np.minimum(g,np.linalg.norm(p[...,:2]-a-t[...,None]*(b-a),axis=-1))
        d=d+fr*.045*np.exp(-(g/.05)**2); return d+wr(p,.012)
    def cush(p,s):
        q=(p-np.array([s*1.465,1.60,-.17]))@rot('y',1.2*s)@rot('z',.8*s); u=np.clip(np.abs(q[...,0])/1.42,0,1);w=np.clip(np.abs(q[...,2])/1.10,0,1); puff=(1-u**3)*(1-w**3)
        sag=.10*np.exp(-((q[...,0]/.75)**2+((q[...,2]+.1)/.55)**2)); q2=q.copy(); q2[...,1]=np.where(q[...,1]>0,q[...,1]+sag-.03,q[...,1])/(.82+.38*puff)
        return (rbox(q2,(0,0,0),(1.43,.235,1.12),.17)*.85)+.020*fbm(p*np.array([1,1,1.]),2.6,4)*(1-.4*puff)
    P=[]
    for fn,lo,hi,h,t,m in ((frame,(-3.4,.35,-1.4),(3.4,1.4,1.5),.06,420,'body'),(arms,(-3.8,.35,-1.5),(3.8,2.75,1.5),.045,1700,'body'),(back,(-3.1,.6,.6),(3.1,3.75,1.9),.045,1900,'back'),(lambda p:cush(p,1),(-.1,1.1,-1.5),(3.1,2.2,1.1),.042,850,'seat'),(lambda p:cush(p,-1),(-3.1,1.1,-1.5),(.1,2.2,1.1),.042,850,'seat')):
        v,f=mesh(fn,lo,hi,h,int(t*Q),.7); P.append({'v':v,'f':f,'mat':m,'a':np.zeros((len(v),1))})
    # cord sewn round the cushions
    for s in (-1,1):
        R=(rot('y',1.2*s)@rot('z',.8*s)); o=np.array([s*1.465,1.60,-.17]); a0,b0,r0=1.18,.87,.10; path=[]
        for cx,cz,k in ((a0,b0,0),(-a0,b0,1),(-a0,-b0,2),(a0,-b0,3)):
            for t in (0,.5,1): an=(k+t)*np.pi/2; path.append((cx+r0*np.cos(an),cz+r0*np.sin(an),np.cos(an),np.sin(an)))
        full=[]
        for i,p0 in enumerate(path):
            p1=path[(i+1)%len(path)]; n=5 if i%3==2 else 1
            for j in range(n): t=j/n; full.append([p0[k]*(1-t)+p1[k]*t for k in range(4)])
        for sg in (1,-1):
            loop=[]
            for x,z,nx,nz in full:
                t=np.linspace(0,.7,400)[:,None]; q=np.array([x,0,z])+t*np.array([nx*.80,.60*sg,nz*.80]); w=q@R.T+o; c=cush(w,s); i=np.nonzero(c>-.004)[0][0]; loop.append(w[i])
            loop.append(loop[0]); v,f=tube(loop,.026,4,False); f=f if np.einsum('ij,ij->i',v[f[:,0]]-np.repeat(np.array(loop),4,0)[f[:,0]],np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])).sum()>0 else f[:,::-1]; P.append({'v':v,'f':f,'mat':'pipe'})
    for x,y in BT:
        z=np.linspace(.4,1.6,500); q=np.stack([0*z+x,0*z+y,z],1); zz=z[np.nonzero(back(q)<0)[0][0]]; v,f=mesh(lambda p:ell(p,(x,y,zz+.0),(.062,.062,.04)),(x-.1,y-.1,zz-.1),(x+.1,y+.1,zz+.1),.025,44); P.append({'v':v,'f':f,'mat':'btn'})
    for x in (-2.95,2.95):
        for z in (-1.02,1.02):
            v,f=lathe([(0,.0,.0,x,z),(0,.085,.085,x,z),(.10,.13,.13,x,z),(.22,.15,.15,x,z),(.32,.10,.10,x,z),(.36,.14,.14,x,z),(.55,.15,.15,x,z)],10); P.append({'v':v,'f':f[:,::-1] if np.einsum('ij,ij->i',v[f[:,0]]-[x,.2,z],np.cross(v[f[:,1]]-[x,.2,z],v[f[:,2]]-[x,.2,z])).sum()<0 else f,'mat':'wood'})
    base=srgb('502b25')
    def cloth(dark,wearfn,pipe):
        def f(P,N,A,ao):
            # weave drawn along whichever two directions lie in the surface
            n=np.abs(N); a=np.where(n[:,0]>np.maximum(n[:,1],n[:,2]),P[:,2],P[:,0]); b=np.where(n[:,1]>np.maximum(n[:,0],n[:,2]),P[:,2],P[:,1]); w=.5*np.sin(a*150)+.5*np.sin(b*150); slub=noise(np.stack([a*3,b*60,0*a],1),1.)
            c=base*dark*(1+.16*fbm(P,1.1,5)[:,None]); wear=np.clip(wearfn(P,N)*(.75+.7*fbm(P,2.6,4)),0,1); c=c*(1-wear[:,None])+srgb('7e5646')*dark**.4*wear[:,None]
            st=np.clip((fbm(P+3.1,.75,4)-.30)*5,0,1)*(N[:,1]>-.2); c=c*(1-.38*st[:,None]*np.array([.8,1,1.1])); thin=np.clip((wear-.72)*5,0,1)*(noise(P,30.)>.1); c=c*(1-.5*thin[:,None])+srgb('a08a6a')*.5*thin[:,None]
            h=.0022*w+.001*slub; pi=pipe(P,N) if pipe else 0*a; h=h+.03*np.sqrt(np.clip(1-pi**2,0,1))*(np.abs(pi)<1) if pipe else h
            if pipe: c=np.where((np.abs(pi)<1)[:,None],c*1.12,c); c=np.where(((np.abs(pi)>=1)&(np.abs(pi)<1.8))[:,None],c*.55,c)
            c=c*(1+.07*w[:,None]+.035*slub[:,None])*(.22+.78*ao[:,None]); return c,h,np.full(len(P),.95)
        return f
    def cwear(P,N): 
        x=np.abs(P[:,0])-1.465; return np.exp(-((x/.8)**2+((P[:,2]+.35)/.65)**2))*np.clip(N[:,1],0,1)*.95+.65*np.exp(-((P[:,2]+1.25)/.12)**2)
    def awear(P,N): return np.clip((np.abs(P[:,0])>2.7)*(np.exp(-((P[:,1]-2.55)/.16)**2)*(.95*np.exp(-((P[:,2]+.75)/.65)**2)))+.5*np.exp(-((P[:,1]-.5)/.08)**2),0,1)
    def bwear(P,N): return .75*np.exp(-((P[:,1]-3.28)/.16)**2)*(P[:,2]<1.5)
    def cpipe(P,N): y=(P[:,1]-1.60); return np.where(np.abs(N[:,1])<.96,np.minimum(np.abs(y-.17),np.abs(y+.17))/.028,9)
    def apipe(P,N):
        x=np.abs(P[:,0]); r=np.hypot(x-3.27,(P[:,1]-2.22)*1.06); return np.where((P[:,2]<-1.12)&(x>2.8),np.where(P[:,1]>2.0,np.abs(r-.27),np.minimum(np.abs(x-2.99),np.abs(x-3.41)))/.026,9)
    def wood(P,N,A,ao): g=np.sin(P[:,1]*14+4*fbm(P*np.array([6,1,6.]),1.)); return srgb('3a2015')*(1+.2*g[:,None])*(.35+.65*ao[:,None]),.001*g,np.full(len(P),.45)
    M={'body':cloth(1.,awear,apipe),'back':cloth(1.,bwear,None),'seat':cloth(.86,cwear,None),'pipe':cloth(1.05,lambda P,N:.35+.4*fbm(P,2.,3),None),'btn':cloth(.8,lambda P,N:0*P[:,0]+.3,None),'wood':wood}
    fl=(np.array([[-9,0,-9],[9,0,-9],[9,0,9],[-9,0,9.]]),np.array([[0,2,1],[0,3,2]]))
    return bake(P,SZ,M,'Sofa',extra=[fl],ao_dist=1.0)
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
if __name__=='__main__':
    SZ=int(sys.argv[2]); d={'sofa':sofa,'bed':bed}[sys.argv[1]](SZ,{'sofa':.8,'bed':.62}[sys.argv[1]]); glb({sys.argv[1].title():d},f'/mnt/user-data/outputs/{sys.argv[1].title()}.glb')
    if len(sys.argv)>3: pass
    else: render(f'/mnt/user-data/outputs/{sys.argv[1].title()}.glb',{'sofa':[((-4.6,4.6,-8.2),(0,1.4,0)),((6.5,3.6,7),(0,1.4,0)),((.5,3.6,-3.6),(1.6,1.6,0))],'bed':[((-6.5,5.4,-7.5),(0,1.6,0)),((7,4.2,5),(0,1.7,.4)),((-1.5,4.6,-2.4),(.2,2.2,1.6))]}[sys.argv[1]],f'/tmp/{sys.argv[1]}.png',res=(700,560))
