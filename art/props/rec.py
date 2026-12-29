import sys; from kit import *
Q=float(sys.argv[1]) if len(sys.argv)>1 else 1; SZ=int(sys.argv[2]) if len(sys.argv)>2 else 1024
wa=np.array([0,-.552,0]); Lm=rot('x',-14)   # her stoop
C=np.array([0,0,-.2])
def torso(p,k=.22):
    d=ell(p,(0,.05,-.14),(.80,.95,.56)); d=smin(d,ell(p,(0,.46,-.12),(.70,.50,.50)),k); d=smin(d,ell(p,(0,.08,-.44),(.56,.36,.34)),k); d=smin(d,ell(p,(0,-.42,-.12),(.80,.55,.64)),k)
    return smin(d,cap(p,(-.62,.5,-.22),(.62,.5,-.22),.27,.27),.2)
SH=np.array([.74,.47,-.25]);EL=np.array([1.0,.14,-.82]);WR=np.array([.44,.655,-1.80])
mir=np.array([-1,1,1])
def arm(p,s): m=mir if s<0 else 1; return smin(cap(p,SH*m,EL*m,.30,.245),cap(p,EL*m,WR*m,.245,.165),.08)
def folds(p): return .018*fbm(p*np.array([1,2.2,1.]),2.2,3)
def card(p):
    d=np.minimum(torso(p),1e9); a=np.minimum(arm(p,1),arm(p,-1)); d=smin(d,a,.13)+folds(p)
    d=d-.03*np.exp(-((p[...,1]+.80)/.09)**2)           # ribbed band round the bottom
    d=np.maximum(d,-.90-p[...,1])
    neck=ell(p,(0,.98,-.44),(.36,.34,.34)); return np.maximum(d,-neck)
def frame(v):
    # which bit of the cardigan, and where round it
    out=np.zeros((len(v),4)); dt=torso(v); th=np.arctan2(v[:,0],v[:,2]-C[2]); out[:,0]=np.sin(th);out[:,1]=np.cos(th);out[:,2]=v[:,1];out[:,3]=0
    for s in (1,-1):
        m=mir if s<0 else np.ones(3); da=arm(v,s); on=(da<dt-.02)&(da<=arm(v,-s))
        S,E,W=SH*m,EL*m,WR*m; l1=np.linalg.norm(E-S)
        d1=cap(v,S,E,.3,.245);d2=cap(v,E,W,.245,.165); lo=d2<d1
        for sel,a,b,o in ((on&~lo,S,E,0),(on&lo,E,W,l1)):
            t=(b-a)/np.linalg.norm(b-a);u=np.cross(t,[0,1,0]);u/=np.linalg.norm(u);w=np.cross(t,u);q=v[sel]-a;x,y=q@u,q@w;r=np.maximum(np.hypot(x,y),1e-6)
            out[sel,0]=x/r;out[sel,1]=y/r;out[sel,2]=q@t+o;out[sel,3]=1
    return out
def theta(p): return np.arctan2(p[...,0],p[...,2]-C[2])
def hem(p):
    a=np.abs(theta(p))/np.pi; b=np.interp(a,[0,.12,.3,.5,.62,.8,1],[-.66,-.55,-.22,-.06,-.02,-.10,-.30]); return b+.035*np.cos(theta(p)*9)
def cloak(p):
    b=torso(p,.3); 
    for m in (1,mir): b=smin(b,cap(p,SH*m,(SH*.25+EL*.75)*m,.31,.27),.26)
    hd=np.clip(p[...,1]-hem(p),0,1.5); fall=np.clip(1-hd/.9,0,1)
    return b-.075-.03*fall*(1+np.cos(theta(p)*11+2*noise(p,1.3)))-.012*fbm(p,2.5,2)
def shawl(p):
    c=cloak(p); d=np.abs(c)-.030; d=np.maximum(d,hem(p)-p[...,1])
    d=np.maximum(d,-ell(p,(0,1.02,-.46),(.40,.40,.40)))
    y=p[...,1]; fr=p[...,2]<-.35
    v1=np.where(fr&(y>.40),np.abs(p[...,0])-(.015+.62*(y-.40)),1.); v2=np.where(fr&(y<=.40),np.abs(p[...,0]-.02)-(.015+.30*(.40-y)),1.)
    return np.maximum(d,-np.minimum(v1,v2))
def srgb(h): return hexc(h)
def knit(n,rows,amp,base,dark=.55):
    def f(P,N,A,ao):
        A=frame(P); nn=np.where(A[:,3]>.5,n*.36//1,n); a=(np.arctan2(A[:,0],A[:,1])/(2*np.pi)*nn)%1; s=np.abs(a-.5)*2; r=(A[:,2]/rows+.75*s)%1
        h=np.sqrt(np.clip(np.sin(np.pi*r),0,1))*np.sqrt(np.clip(np.sin(np.pi*np.clip(.12+.88*(1-np.abs(2*s-1)),0,1)/2*1.0),0,1))
        band=(A[:,3]<.5)&(P[:,1]<-.70)|(A[:,3]>.5)&(A[:,2]>CUFF); rib=.5+.5*np.sin(2*np.pi*a*1.0); h=np.where(band,rib,h)
        c=srgb(base)*(1+.16*fbm(P,1.6,4)[:,None]); c=np.where(band[:,None],c*.86,c); fuzz=noise(P,38.)
        c=c*(dark+(1-dark)*h[:,None])*(1+.10*fuzz[:,None])*(.35+.65*ao[:,None]); return c,h*amp+.0015*fuzz,np.full(len(P),.97)
    return f
l1=np.linalg.norm(EL-SH); CUFF=l1+np.linalg.norm(WR-EL)-.20
def shawlmat(P,N,A,ao):
    hd=np.where(np.abs(A[:,2]-.03)<1e-4,.03,P[:,1]-hem(P)); th=theta(P); r=(hd/.062+.12*np.sin(th*40))%1; c1=(th/(2*np.pi)*64)%1
    h=np.sin(np.pi*r)**.7*(.45+.55*np.abs(np.sin(np.pi*c1))); hole=(np.sin(2*np.pi*c1*1.)>.72)&(((hd/.248)%1)<.25); h=np.where(hole,-.5,h)
    b=srgb('5a4c43'); band=((hd>.10)&(hd<.16))|((hd>.21)&(hd<.24)); c=np.where(band[:,None],srgb('8a7a68'),b)*(1+.18*fbm(P,1.8,4)[:,None])*(1+.10*noise(P,40.)[:,None])
    c=c*(.5+.5*np.clip(h,0,1)[:,None])*(.30+.70*ao[:,None]); return c,h*.011,np.full(len(P),.97)
def plain(hexs,rough=.9,var=.12,amp=.002,fr=30.):
    def f(P,N,A,ao): n=noise(P,fr); return srgb(hexs)*(1+var*fbm(P,2.,4)[:,None])*(1+.05*n[:,None])*(.35+.65*ao[:,None]),amp*n,np.full(len(P),rough)
    return f
def skin(P,N,A,ao):
    w=np.abs(fbm(P,9.,3)); c=srgb('b0927c')*(1+.10*fbm(P,3.,3)[:,None]); c=c*(1-.10*(noise(P,14.)>.62)[:,None]); c=c*np.array([1.0,.97,.96])*(.42+.58*ao[:,None]); return c,-.004*np.exp(-(w/.06)**2),np.full(len(P),.72)
def lace(P,N,A,ao): 
    n=np.sin(P[:,0]*70)*np.sin(P[:,1]*70)*np.sin(P[:,2]*70); return srgb('aaa08c')*(1+.1*fbm(P,3.)[:,None])*(.45+.55*ao[:,None])*(1-.2*(n>.2)[:,None]),.003*n,np.full(len(P),.95)
def skirtm(P,N,A,ao):
    w=np.sin(P[:,1]*150)*.5+np.sin(np.arctan2(P[:,0],P[:,2])*160)*.5; return srgb('3a3032')*(1+.2*fbm(P,1.4,4)[:,None])*(1+.10*w[:,None])*(.4+.6*ao[:,None]),.0016*w,np.full(len(P),.96)
def hairm(P,N,A,ao):
    # strands run along the attribute: A0 = across the strands, A1 = where
    x=np.where(A[:,1]>.5,A[:,0],attr_h(P)); g=.5*np.sin(x*62+3*noise(P,3.))+.3*np.sin(x*137+4*noise(P,6.))+.2*np.sin(x*290)
    c=srgb('a09c94')*(1+.13*g[:,None])*(1+.12*fbm(P,2.4,4)[:,None])*(.30+.70*ao[:,None]); return c,.010*g,np.full(len(P),.78)
def gold(P,N,A,ao): return srgb('8a6a34')*(.4+.6*ao[:,None])*(1+.2*fbm(P,20.)[:,None]),.002*noise(P,40.),np.full(len(P),.45)
def stone(P,N,A,ao): return np.tile(srgb('4a1216'),(len(P),1)),0*P[:,0],np.full(len(P),.18)
MAT={'card':knit(52,.074,.012,'5e4a57'),'shawl':shawlmat,'skin':skin,'lace':lace,'skirt':skirtm,'hair':hairm,'gold':gold,'stone':stone,'stock':plain('5c4a40',.9,.1,.0015),'shoe':plain('1d1614',.5,.15,.001),'under':plain('0c0a0a'),'wood':plain('3c2c1e',.6)}
T=lambda n:int(n*Q)
h=.032
P={}
# cardigan
v,f=mesh(card,(-1.4,-1.0,-2.1),(1.4,1.05,.7),h*.9,T(5200)); up=[{'v':v,'f':f,'mat':'card','a':frame(v)}]
v,f=mesh(shawl,(-1.5,-.85,-1.4),(1.5,1.1,.8),.021,T(5600),.5); th=theta(v); up.append({'v':v,'f':f,'mat':'shawl','a':np.c_[np.sin(th),np.cos(th),v[:,1]-hem(v)]})
# fringe along the hem
rs=np.random.default_rng(4)
for k in range(66):
    a=(k+.5)/66*2*np.pi-np.pi
    if abs(abs(a)-np.pi)<.16: continue
    r=np.linspace(.3,1.6,400); q=np.stack([r*np.sin(a),np.zeros(400),C[2]+r*np.cos(a)],1); q[:,1]=hem(q)+.03; s=np.nonzero(cloak(q)>0)[0]
    if len(s)==0: continue
    b=q[s[0]]; L=rs.uniform(.15,.21); d=np.array([np.sin(a),0,np.cos(a)]); v,f=tube([b,b+[0,-L*.5,0]+d*.012,b+[rs.uniform(-.02,.02),-L,0]+d*.0],[.017,.020,.010],4,False); up.append({'v':v,'f':f,'mat':'shawl','a':np.c_[np.full(len(v),np.sin(a)),np.full(len(v),np.cos(a)),np.full(len(v),.03)]})
# neck, collar
def neck(p): return cap(p,(0,.55,-.30),(0,1.25,-.50),.30,.27)
v,f=mesh(neck,(-.5,.4,-1),(.5,1.4,.1),.04,T(260)); up.append({'v':v,'f':f,'mat':'skin'})
Rn=rot('x',-20)
def collar(p):
    q=(p-np.array([0,.90,-.42]))@Rn; r=np.hypot(q[...,0],q[...,2]*1.04); w=.33+.10*np.clip(-(q[...,1])/.12,-.3,1.2); d=np.maximum(np.abs(r-w)-.022,np.abs(q[...,1])-.13-.02*np.cos(np.arctan2(q[...,0],q[...,2])*12)); sl=np.where(q[...,2]<0,np.abs(q[...,0])-.02-.35*np.clip(-q[...,1]+.02,0,1),1.); return np.maximum(d,-sl)
v,f=mesh(collar,(-.65,.55,-1.1),(.65,1.25,.25),.018,T(620)); up.append({'v':v,'f':f,'mat':'lace'})
# brooch, sitting on the shawl
z=np.linspace(-1.4,-.4,500); q=np.stack([0*z+.09,0*z+.40,z],1); zb=z[np.nonzero(cloak(q)<.03)[0][0]]; print('brooch z',zb)
br=lambda p,r,t:ell(p,(0,.40,zb-.005),(r*.84,r,t))
v,f=mesh(lambda p:br(p,.135,.045),(-.2,.2,zb-.1),(.2,.6,zb+.1),.02,T(150)); up.append({'v':v,'f':f,'mat':'gold'})
v,f=mesh(lambda p:br(p,.10,.065),(-.2,.2,zb-.1),(.2,.6,zb+.1),.02,T(130)); up.append({'v':v,'f':f,'mat':'stone'})
# hands, folded on the desk
def hand(p,s,y):
    m=mir if s<0 else np.ones(3); w=np.array([.46,.65,-1.78])*m; kn=np.array([.13,y+.012,-2.10])*m
    d=smin(cap(p,w,w*.45+kn*.55,.115,.115),ell(p,(w*.25+kn*.75),(.165,.075,.14),rot('y',38*s)),.07)
    dirv=np.array([-.86,-.03,-.36])*m; side=np.array([.40,0,-.92])*m
    for i,(o,L) in enumerate(((-.105,.27),(-.035,.31),(.035,.29),(.10,.22))):
        a=kn+side*o; b=a+dirv*L*.55+np.array([0,.022,0]); c=a+dirv*L+np.array([0,-.035,0]); d=smin(d,smin(cap(p,a,b,.045,.041),cap(p,b,c,.041,.033),.012),.028)
    a=w*.35+kn*.65+np.array([0,0,.12]); b=a+np.array([-.16,.02,.02])*m; return smin(d,smin(cap(p,a,b,.052,.044),cap(p,b,b+np.array([-.10,-.01,-.05])*m,.044,.034),.01),.04)
for s,y in ((-1,.505),(1,.60)):
    v,f=mesh(lambda p:hand(p,s,y),(-.7,.35,-2.45),(.7,.9,-1.6),.0135,T(1150),.45); up.append({'v':v,'f':f,'mat':'skin'})
# ---- below: skirt, legs, shoes
prof=[];SG=56
ys=[-.42,-.60,-.85,-1.2,-1.6,-2.0,-2.4,-2.72,-2.80]; vs=[];
for i,y in enumerate(ys):
    t=(y+.42)/-2.38
    for k in range(SG):
        a=2*np.pi*k/SG; fo=.045*t*np.sin(a*9+1.1*np.sin(a*2))+.02*t*np.sin(a*17+2); r=1+0*a; vs.append(((.72+.20*t**.8+fo)*np.sin(a),y+(.02*np.sin(a*5) if i>6 else 0),-.05+(.58+.26*t**.8+fo)*np.cos(a)))
fs_=[]
for i in range(len(ys)-1):
    for k in range(SG): a,b=i*SG+k,i*SG+(k+1)%SG; fs_+=[(b,a,a+SG),(b,a+SG,b+SG)]
vs=np.array(vs);fs_=np.array(fs_)
lowp=[{'v':vs,'f':fs_[:,::-1] if np.einsum('ij,ij->i',vs[fs_[:,0]],np.cross(vs[fs_[:,1]],vs[fs_[:,2]])).sum()<0 else fs_,'mat':'skirt'}]
cv=np.vstack([vs[-SG:],[[0,-2.6,-.05]]]);cf=np.array([(SG,(k+1)%SG,k) for k in range(SG)]); 
if np.cross(cv[cf[0,1]]-cv[cf[0,0]],cv[cf[0,2]]-cv[cf[0,0]])[1]>0: cf=cf[:,::-1]
lowp.append({'v':cv,'f':cf,'mat':'under'})
for s in (-1,1):
    v,f=tube([(s*.27,-2.5,0),(s*.27,-2.8,0),(s*.27,-3.04,-.01)],[.15,.125,.115],9); lowp.append({'v':v,'f':f,'mat':'stock'})
    def shoe(p): 
        d=smin(ell(p,(s*.27,-3.075,-.22),(.145,.10,.24)),ell(p,(s*.27,-3.06,.03),(.13,.13,.17)),.07); return np.maximum(np.maximum(d,-3.155-p[...,1]),ell(p,(s*.27,-2.93,-.04),(.115,.10,.15))*-1)
    v,f=mesh(shoe,(s*.27-.25,-3.25,-.6),(s*.27+.25,-2.8,.3),.02,T(330)); lowp.append({'v':v,'f':f,'mat':'shoe'})
# ---- hair, in the head's resting place
def E(p,c,sz,r=None): return ell(p,c,np.array(sz)/2,r)
def Rxyz(x,y,z): return rot('x',x)@rot('y',y)@rot('z',z)
BUN=np.array([0,2.04,.66])
def hairs(p):
    d=E(p,(0,1.746,.13),(1.27,.96,1.26)); d=smin(d,E(p,(0,1.50,.30),(1.27,1.10,.92)),.12)
    for s in (-1,1):
        d=smin(d,E(p,(s*.33,1.936,-.30),(.80,.50,.62),Rxyz(-14.3,14.3*s,-28.6*s)),.07); d=smin(d,E(p,(s*.565,1.54,-.10),(.30,.92,.66),rot('z',4.6*s)),.09)
    d=smin(d,np.maximum(ell(p,(0,1.56,.02),(.665,.690,.665)),-ell(p,(0,1.36,-.66),(.70,.66,.52))),.08)
    d=smin(d,E(p,(0,1.22,.27),(1.04,.62,.66)),.14)
    for s in (-1,1): d=smin(d,E(p,(s*.50,1.30,.14),(.30,.50,.52)),.10)
    d=np.maximum(d,-(ell(p,(.66,1.45,.02),(.09,.135,.09)))); d=np.maximum(d,-(ell(p,(-.66,1.45,.02),(.09,.135,.09))))
    x=attr_h(p); return d-.012*np.sin(x*23)
def attr_h(p):
    # angle round a line from the parting to the bun: strands sweep back into it
    q=p-np.array([0,1.62,0]); a=np.arctan2(q[...,0],q[...,1]+.25-np.clip(p[...,2]+.35,0,1.2)*.60)*1.0; return a
def bun(p):
    q=p-BUN; r=np.linalg.norm(q*np.array([1,1.05,1.05]),axis=-1); th=np.arctan2(q[...,1],q[...,0]); ph=np.arccos(np.clip(q[...,2]/np.maximum(r,1e-6),-1,1)); return (r-.31-.022*np.sin(th*2+ph*7.5))*.8
def cut(p): return np.maximum(hairs(p),-ell(p,(0,1.47,-.60),(.52,.62,.50)))
hp=[]
v,f=mesh(hairs,(-.95,.8,-.85),(.95,2.4,1.0),.026,T(2600)); hp.append({'v':v,'f':f,'mat':'hair','a':np.c_[attr_h(v),np.zeros(len(v))]})
v,f=mesh(bun,(-.45,1.6,.2),(.45,2.5,1.1),.026,T(800)); q=v-BUN; hp.append({'v':v,'f':f,'mat':'hair','a':np.c_[np.arccos(np.clip(q[:,2]/np.linalg.norm(q,axis=1),-1,1))*1.1,np.ones(len(q))]})
for s,an in ((1,22.9),(1,-30)):
    d=rot('z',an)@np.array([.44,0,0]); v,f=tube([BUN-d+[0,0,.03],BUN+d+[0,0,.03]],.022,6); hp.append({'v':v,'f':f,'mat':'wood'})
    v,f=mesh(lambda p:ell(p,BUN+d+[0,0,.03],(.045,)*3),BUN+d-.08,BUN+d+.12,.025,60); hp.append({'v':v,'f':f,'mat':'wood'})
if __name__=='__main__':
    head=mesh(lambda p:ell(p,(0,1.51,0),(.598,.6,.598)),(-.7,.8,-.7),(.7,2.2,.7),.05,900)
    pose=lambda v:(v-wa)@Lm.T+wa; un=lambda v:(v-wa)@Lm+wa
    # below the desk edge gives her shade
    U=bake(up,SZ*2,MAT,'Upper',extra=[(pose(head[0]),head[1]),(lowp[0]['v'],lowp[0]['f'])],island=.004)
    D=bake(lowp,SZ,MAT,'Lower',extra=[(up[0]['v'],up[0]['f'])]); Hh=bake(hp,SZ,MAT,'Hair',extra=[head])
    U['v']=un(U['v']); U['n']=U['n']@Lm
    U['normal']=U['normal'].resize((SZ,SZ),Image.LANCZOS)
    glb({'Upper':U,'Lower':D,'Hair':Hh},'/mnt/user-data/outputs/Receptionist.glb')
