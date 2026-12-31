"""The hole in the staff room wall that has to be crouched through, its rubble, and the old magazine at reception.
The hole: x is the wall's thickness, z along it, y 0 the floor. The opening is z -2..2, y 0..3.9."""
import sys; from round import *
from PIL import ImageDraw,ImageFont
from show import dull
r0=np.random.default_rng(11)
CUTZ,CUTY=2.75,4.75     # what is taken out of the plain wall
def brickmat(P,N,A,ao):
    t=A[:,0]; c=srgb('5b3427')*(1-t[:,None])+srgb('7a4b36')*t[:,None]; c=c*(1+.22*fbm(P,3.,5)+.10*noise(P,26.))[:,None]
    d=np.clip((fbm(P+4,2.2,5)+.12)*2.4,0,1)*.6+.35*np.clip(N[:,1],0,1); c=c+(srgb('6f6557')-c)*np.clip(d,0,.75)[:,None]; so=np.clip((fbm(P+17,1.1,4)-.05)*3,0,1); c=c*(1-.35*so)[:,None]
    return c*(.25+.75*ao[:,None]),.006*fbm(P,9.,4)+.003*noise(P,30.),np.full(len(P),.93)
def plastermat(P,N,A,ao):
    f=A[:,0]; g=fbm(P,1.4,5); c=srgb('56503f')*(1+.16*g)[:,None]; raw=np.clip((.62-f)*6+fbm(P,7.,4)*1.6,0,1); c=c+(srgb('77705f')*(1+.14*noise(P,24.))[:,None]-c)*(raw*.85)[:,None]
    cr=np.clip(1-np.abs(fbm(P+9,.9,5))*30,0,1); c=c*(1-.55*cr)[:,None]; da=np.clip((fbm(P+3,.8,4)-.02)*3,0,1); c=c*(1-.30*da)[:,None]; c=c+(srgb('3a3125')-c)*(.35*np.clip(1-P[:,1]/.7,0,1))[:,None]
    return c*(.35+.65*ao[:,None]),.004*g-.010*cr+.002*noise(P,30.),np.full(len(P),.95)
def brick(k,c,h,m='brick',R_=None,b=.028,j=.012):
    i=len(k.P); k.bar([-q for q in h],h,m,b,1); t=r0.uniform(0,1); tilt=rot('x',r0.normal(0,1.4))@rot('y',r0.normal(0,1.2)) if R_ is None else R_
    for p in k.P[i:]:
        v=p['v']; v=v+j*np.stack([fbm(v+c[0]*7+c[2]*3+q*9,2.6,3) for q in range(3)],1); p['v']=v@tilt.T+np.array(c); p['a']=np.full((len(v),1),t)
def hole():
    k=R(); pitch=.265; L=.70
    for i in range(19):
        y=pitch*(i+.5)
        for s in (-1,1):
            if y>4.02 and s>0: break
            # each row breaks off somewhere else
            inner=2.0+[.02,.26,.10,.34,.05,.18,.30,.0][(i*5+(3 if s>0 else 0))%8]*(1. if y<3.7 else .3); 
            if y<3.95:
                z=inner; first=True
                while z<2.88:
                    ln=(L if not first or (i%2) else L*.52)*r0.uniform(.94,1.03); 
                    c=[r0.normal(0,.012),y,s*(z+ln/2)]; brick(k,c,(.40,pitch/2-.018,ln/2-.018)); z+=ln; first=False
                a=len(k.P); lo,hi=sorted((s*(inner+.05),s*3.05)); k.bar((-.355,y-pitch/2,lo),(.355,y+pitch/2,hi),'mortar',.01)
        if y>4.3:
            z=-3.05+(0 if i%2 else -.35)
            while z<3.05:
                ln=L*r0.uniform(.95,1.03); a_,b_=max(z,-3.05),min(z+ln,3.05)
                if b_-a_>.12: brick(k,[r0.normal(0,.01),y,(a_+b_)/2],(.40,pitch/2-.018,(b_-a_)/2-.018))
                z+=ln
            k.bar((-.355,y-pitch/2,-3.05),(.355,y+pitch/2,3.05),'mortar',.01)
    # an old beam over the hole, split and sagging a little
    v,f=mesh(lambda p:rbox(p+np.stack([0*p[...,0],.05*np.cos(np.clip(p[...,2]/2.8,-1,1)*1.57)-.02,0*p[...,0]],-1),(0,4.15,0),(.44,.23,2.95),.035)+.028*np.reshape(fbm(p.reshape(-1,3)*np.array([5,5,.7]),1.3,4),p.shape[:-1])+.06*np.exp(-(((p[...,1]-4.07-.05*np.sin(p[...,2]*2.1))/.022)**2))*(np.abs(p[...,0])>.30),(-.56,3.75,-3.05),(.56,4.55,3.05),.042,2200); k.add(v,f,'beam')
    # laths that still hang on, on both sides
    for s in (-1,1):
        for y,a,b in ((4.52,-2.5,1.3),(4.66,-1.1,2.6),(4.34,.9,2.7),(4.36,-2.7,-1.5)):
            n=9; z=np.linspace(a,b,n); dy=-.05*np.exp(-((z-(a+b)/2))**2)*r0.uniform(.2,1); k.swept([(s*.445,y+dy[q],z[q]) for q in range(n)],[(-.018,-.045),(.018,-.045),(.018,.045),(-.018,.045)],'lath')
    # the plaster, broken off in a ragged line and lifting where it still holds
    for s in (-1,1):
        def field(p,s=s):
            sh=p.shape[:-1]; q=p.reshape(-1,3); y,z=q[:,1],q[:,2]; Q=np.stack([0*y+s*5,y,z],1)
            dz=np.abs(z)-CUTZ; dy=y-CUTY; d=np.where((dz>0)&(dy>0),np.hypot(dz,dy),np.maximum(dz,dy))      # + is out in the wall
            n1=fbm(Q,1.5,5)+.45*fbm(Q+7,5.,4); n2=fbm(Q+31,1.1,5)
            inn=-(d+.30+.42*n1); out=d-(.34+.34*n2); t=.5+.036*np.clip(-out/.22,0,1)**.7+.012*fbm(Q+3,2.,4); bot=np.where(d<.02,.425,.46)
            x=s*q[:,0]; e=np.maximum(np.maximum(x-t,bot-x),np.maximum(inn,out)*.6); return e.reshape(sh)
        lo,hi=((.38,0.,-3.45),(.60,5.45,3.45)) if s>0 else ((-.60,0.,-3.45),(-.38,5.45,3.45))
        v,f=mesh(field,lo,hi,.036,3100,.5); dz=np.abs(v[:,2])-CUTZ; dy=v[:,1]-CUTY; d=np.where((dz>0)&(dy>0),np.hypot(dz,dy),np.maximum(dz,dy)); face=np.clip((s*v[:,0]-.47)/.03,0,1)*np.clip((d+.42)/.2,0,1); k.add(v,f,'plaster'); k.P[-1]['a']=face[:,None]
    v=np.vstack([p['v'] for p in k.P]); print('hole bounds',v.min(0).round(2),v.max(0).round(2))
    d_=bake(k.P,2048,dict(brick=brickmat,mortar=dull('5f5748',.95,.25,.006,16.),beam=wood('20140c','4b3422',ax=2,dust=.5,gloss=.75),lath=wood('3a2a1a','75593a',ax=2,dust=.4,gloss=.8),plaster=plastermat),'WallHole',ao_dist=.5,island=.003); d_['normal']=d_['normal'].resize((1024,1024),Image.LANCZOS); return {'WallHole':d_}
def chunk(k,c,s,seed,m):
    rr=np.random.default_rng(seed); D=rr.normal(size=(9,3)); D/=np.linalg.norm(D,axis=1)[:,None]; H=rr.uniform(.62,1.,9); sz=np.array(s)
    def fn(p):
        q=(p)/sz; e=np.max(q@D.T-H,-1); e=np.maximum(e,np.linalg.norm(q,axis=-1)-1.05); return e*sz.min()
    v,f=mesh(fn,-sz*1.25,sz*1.25,max(s)/9,130,.7); v=v+.10*min(s)*np.stack([fbm(v+seed+q*5,5.,3) for q in range(3)],1); v[:,1]-=v[:,1].min(); k.add(v+np.array(c),f,m); k.P[-1]['a']=np.full((len(v),1),rr.uniform(0,1))
def rubble():   # a low heap, 1.5 wide and .9 deep, against a wall at +z
    k=R(); rr=np.random.default_rng(5)
    def heap(p):
        q=p.reshape(-1,3); h=.17*np.exp(-((q[:,0]/.62)**2+((q[:,2]-.30)/.42)**2))*(1+.8*fbm(np.stack([q[:,0],0*q[:,0],q[:,2]],1),3.,5))+.02*fbm(q,11.,3)-.022; return (q[:,1]-h).reshape(p.shape[:-1])
    v,f=mesh(lambda p:np.maximum(heap(p),-.03-p[...,1]),(-1.15,-.06,-.85),(1.15,.32,1.1),.034,1500); k.add(v,f,'dust')
    for i,(x,z,a) in enumerate(((-.28,.36,20),(.33,.30,-35),(.05,.02,70),(-.62,.10,-12))): brick(k,(x,.13+.06*(i<2),z),(.17,.105,.30 if i!=2 else .20),R_=rot('y',a)@rot('x',rr.uniform(-16,16))@rot('z',rr.uniform(-12,12)))
    for i in range(24):
        a=rr.uniform(0,2*PI); q=abs(rr.normal(0,.5)); x,z=q*np.cos(a)*1.05,.18+q*np.sin(a)*.72; s=rr.uniform(.035,.13)*(1 if q<.6 else .6); chunk(k,(x,max(.0,.12*np.exp(-(x/.6)**2-((z-.3)/.4)**2)-.02),z),(s*rr.uniform(.8,1.3),s*rr.uniform(.5,.8),s),40+i,'plaster' if i%3 else 'brick')
    for x,z,a,l in ((-.35,-.25,28,.75),(.45,-.12,-50,.55)): i0=len(k.P); k.bar((-.014,.0,-l/2),(.014,.05,l/2),'lath',.006); k.move(i0,rot('y',a)@rot('x',6),(x,.05,z))
    return {'Rubble':bake(k.P,1024,dict(brick=brickmat,plaster=lambda P,N,A,ao:plastermat(P+20,N,np.full((len(P),1),.35),ao),dust=dull('5c5444',.97,.25,.008,20.),lath=wood('3a2a1a','75593a',ax=2,dust=.4,gloss=.8)),'Rubble',ao_dist=.25)}
# ---------- the magazine: 1.0 across, 1.4 long, the spine at -x, top of the cover away from the reader at -z
FO='/home/claude/notes/f/'
def cover():
    W,H=720,1008; S=2; im=Image.new('RGB',(W*S,H*S),(142,52,34)); d=ImageDraw.Draw(im); cx,cy=W*S//2,int(H*S*.70)
    for i in range(36):
        a0,a1=[math.radians(q*5) for q in (i*2,i*2+1)]; d.polygon([(cx,cy)]+[(cx+2600*math.cos(a),cy+2600*math.sin(a)) for a in (a0,a1)],fill=(176,82,44))
    d.ellipse([cx-430,cy-430,cx+430,cy+430],fill=(222,178,96)); 
    # the hotel, twelve floors
    x0,x1,y0,y1=cx-270,cx+270,cy-560,cy+340; d.rectangle([x0,y0,x1,y1],fill=(48,30,30)); d.rectangle([x0-26,y0-26,x1+26,y0+6],fill=(64,40,36))
    for r_ in range(12):
        for c_ in range(7): X=x0+34+c_*70; Y=y0+34+r_*70; d.rectangle([X,Y,X+42,Y+44],fill=(232,190,104) if (r_*7+c_*3)%5 else (86,58,46))
    d.rectangle([0,cy+340,W*S,H*S],fill=(40,28,30)); T=lambda t,f,z,y,c:d.text((cx,y),t,font=ImageFont.truetype(FO+f,z),fill=c,anchor='mm')
    T('THE MERIDIAN','limelight.ttf',176,190,(240,214,158)); T('A MAGAZINE FOR OUR GUESTS','limelight.ttf',62,330,(240,214,158)); T('TWELVE FLOORS OF COMFORT','limelight.ttf',70,H*S-190,(226,188,116)); d.rectangle([40,40,W*S-40,H*S-40],outline=(226,188,116),width=7)
    im=np.asarray(im.resize((W,H),Image.LANCZOS)).astype(float)/255; return im
def magazine():
    C=cover(); H,W=C.shape[:2]; nz=15; k=R(); u=np.linspace(0,1,13); 
    def lift(x,z,a,b): fr=np.clip((x+.5),0,1); return a*fr**3*(1+.5*np.sin(z*2.2+.6))+b*np.clip(fr+(z/.7)*.55-1.0,0,None)**1.6
    # pages: a block that swells at the spine and fans at the free edge
    Z=np.linspace(-.685,.685,nz); rings=[]
    for z in Z:
        lo=[(x,.006+lift(x,z,.012,.03)) for x in np.linspace(-.49,.475,13)]; hi=[(x,.056+.012*math.exp(-((x+.42)/.10)**2)+lift(x,z,.040,.20)) for x in np.linspace(.480,-.485,13)]; rings.append(np.array([(x,y,z) for x,y in lo+hi]))
    k.loft(rings,'pages')
    def skin(f,m,th=.005,back=False):
        X,Zg=np.meshgrid(np.linspace(-.5,.5,17),np.linspace(-.7,.7,21)); Y=f(X,Zg); rag=np.random.default_rng(3).uniform(0,.010,X.shape); X2=X.copy(); X2[:,-1]-=rag[:,-1]; Z2=Zg.copy(); Z2[0]+=rag[0]; Z2[-1]-=rag[-1]; V=np.stack([X2,Y,Z2],-1).reshape(-1,3); n=17; F=[]
        for j in range(20):
            for i in range(16): a=j*n+i; F+=[(a,a+n,a+n+1),(a,a+n+1,a+1)]
        F=np.array(F); o=len(V); E=[a for a in range(16)]+[16+n*a for a in range(20)]+[20*n+16-a for a in range(16)]+[n*(20-a) for a in range(20)]; W_=np.r_[V,V-[0,th,0]]; G=np.r_[F,F[:,::-1]+o]; s=[(a,b,b+o) for a,b in zip(E,E[1:]+E[:1])]+[(a,b+o,a+o) for a,b in zip(E,E[1:]+E[:1])]; k.add(W_,np.r_[G,np.array(s)],m)
    skin(lambda x,z:.064+.012*np.exp(-((x+.42)/.10)**2)+lift(x,z,.055,.30)-.034*np.exp(-((x+.5)/.02)**2),'cover'); skin(lambda x,z:.0065+lift(x,z,.004,.0),'back')
    def cov(P,N,A,ao):
        i=np.clip((P[:,0]+.5)*W,0,W-1).astype(int); j=np.clip((P[:,2]+.7)/1.4*H,0,H-1).astype(int); up=N[:,1]>.1; g=fbm(P,3.,5); c=C[j,i]**1.0*.72; gr=c.mean(1,keepdims=True); c=c*.80+gr*.20; c=np.where(up[:,None],c,srgb('6d6450'))
        e=np.minimum.reduce([P[:,0]+.5,.5-P[:,0],P[:,2]+.7,.7-P[:,2]]); w=np.clip((.035+.05*fbm(P+2,6.,4)-e)*30,0,1); c=c+(srgb('a59a80')-c)*(.7*w)[:,None]; fo=np.exp(-((P[:,0]+.40+.01*g)/.006)**2)+.7*np.exp(-(((P[:,0]-.5)+(P[:,2]-.7)*.8+.34)/.007)**2); c=c+(srgb('a59a80')-c)*(.55*np.clip(fo,0,1))[:,None]
        q=np.hypot(P[:,0]-.16,P[:,2]+.12); ring=np.exp(-((q-.17-.008*g)/.010)**2)*np.clip(.6+g,0,1); c=c*(1-.42*ring)[:,None]; du=np.clip((fbm(P+11,1.6,5)+.05)*1.6,0,1); c=c+(srgb('6a6152')-c)*(.22*du)[:,None]
        return c*(.45+.55*ao[:,None]),.0010*g-.0015*np.clip(fo,0,1),np.clip(.46+.3*w+.2*du,0,1)
    def pg(P,N,A,ao): l=np.sin(P[:,1]*900+3*noise(P,6.)); c=srgb('9a8e72')*(1+.10*l+.10*fbm(P,4.,4))[:,None]; return c*(.35+.65*ao[:,None]),.0008*l,np.full(len(P),.92)
    return {'Magazine':bake(k.P,1024,dict(cover=cov,back=cov,pages=pg),'Magazine',ao_dist=.12)}
W=dict(WallHole=hole,Rubble=rubble,Magazine=magazine)
SH=dict(WallHole=[((8,4.6,-3.4),(0,2.6,0)),((3.2,3.4,-1.2),(0,2.9,1.6))],Rubble=[((1.4,1.9,-2.6),(0,.05,.1))],Magazine=[((.5,1.7,1.9),(0,.0,0)),((1.6,.5,1.0),(.1,.05,0))])
if __name__=='__main__':
    O='/mnt/user-data/outputs/round/'
    for n in sys.argv[1].split(','): d=W[n](); glb(d,O+n+'.glb',90); print('##',n,{q:len(x['f']) for q,x in d.items()},flush=True); render(O+n+'.glb',SH[n],f'/tmp/rp/{n}.png',res=(700,620),power=1.35)
