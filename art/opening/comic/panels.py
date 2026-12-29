import sys; from lib import *
RIM=(255,150,50)
def base(n,g=1.,**k): return comic(load(n+'.jpg',g),**k)
def crop(a,x0,y0,x1,y1,w): return cv2.resize(a.astype(np.float32),(w,int(w*(y1-y0)/(x1-x0))),interpolation=cv2.INTER_AREA) if 0 else a[y0:y1,x0:x1]
def runner(d,x,y,h,face,kind,seed=0,phase=0):
    """Side-on sprint. x,y is under the hips on the floor, h how tall, face 1 is right."""
    J=lambda u,v:(x+face*u*h,y-v*h)
    A=dict(hip=(0,.52),neck=(.10,.82),head=(.155,.935),k1=(.24,.50),a1=(.20,.27),t1=(.275,.245),k2=(-.10,.29),a2=(-.31,.23),t2=(-.36,.13),e1=(-.10,.68),h1=(-.03,.52),e2=(.25,.66),h2=(.37,.79)) if phase==0 else dict(hip=(0,.52),neck=(.09,.82),head=(.14,.935),k1=(.17,.36),a1=(.13,.09),t1=(.22,.045),k2=(-.03,.30),a2=(-.24,.36),t2=(-.30,.28),e1=(-.06,.63),h1=(.10,.58),e2=(.22,.70),h2=(.30,.86))
    j={k:J(*v) for k,v in A.items()}; r=lambda q:q*h
    rod(d,j['hip'],j['neck'],r(.082),r(.095)); blob(d,j['head'],r(.058),r(.074)); rod(d,j['neck'],j['head'],r(.034),r(.03))
    for a,b,c,t in (('k1','a1','t1',1),('k2','a2','t2',1)): rod(d,j['hip'],j[a],r(.086),r(.060)); rod(d,j[a],j[b],r(.060),r(.036)); rod(d,j[b],j[c],r(.03),r(.018))
    sh=J(.095,.79)
    for a,b in (('e1','h1'),('e2','h2')): rod(d,sh,j[a],r(.044),r(.034)); rod(d,j[a],j[b],r(.034),r(.022)); blob(d,j[b],r(.029),r(.027))
    if kind=='gown':   # a nightdress, blown back
        poly(d,curve([J(.02,.80),J(-.09,.62),J(-.17,.44),J(-.33,.33),J(-.27,.27),J(-.13,.29),J(-.03,.25),J(.10,.30),J(.24,.36),J(.27,.50),J(.13,.62),J(.17,.79)]))
        blob(d,J(.135,.955),r(.066),r(.070)); blob(d,J(.055,.985),r(.036),r(.034))
    elif kind=='robe': poly(d,curve([J(.0,.80),J(-.10,.60),J(-.22,.42),J(-.38,.40),J(-.27,.34),J(-.12,.38),J(.02,.40),J(.14,.44),J(.13,.60),J(.18,.80)]))
    else: blob(d,J(.143,.955),r(.066),r(.066)); poly(d,curve([J(.03,.80),J(-.05,.60),J(-.09,.47),J(.02,.45),J(.12,.50),J(.17,.80)]))
def front(d,x,y,h,step=1,arms=0):
    """Running straight at us."""
    J=lambda u,v:(x+step*u*h,y-v*h); r=lambda q:q*h
    rod(d,J(0,.52),J(0,.80),r(.088),r(.10)); blob(d,J(.01,.93),r(.06),r(.075)); rod(d,J(0,.80),J(.005,.9),r(.035),r(.032)); blob(d,J(0,.79),r(.135),r(.045))
    rod(d,J(.06,.5),J(.085,.31),r(.075),r(.058)); rod(d,J(.085,.31),J(.07,.03),r(.052),r(.03)); rod(d,J(.07,.03),J(.10,.0),r(.03),r(.026))
    rod(d,J(-.06,.5),J(-.09,.36),r(.075),r(.06)); rod(d,J(-.09,.36),J(-.075,.22),r(.056),r(.036))
    if arms==0: rod(d,J(.12,.79),J(.21,.62),r(.045),r(.034)); rod(d,J(.21,.62),J(.12,.70),r(.034),r(.026)); rod(d,J(-.12,.79),J(-.215,.63),r(.045),r(.034)); rod(d,J(-.215,.63),J(-.17,.50),r(.034),r(.026))
    else: rod(d,J(.12,.79),J(.22,.88),r(.045),r(.034)); rod(d,J(.22,.88),J(.17,1.03),r(.034),r(.024)); rod(d,J(-.12,.79),J(-.215,.63),r(.045),r(.034)); rod(d,J(-.215,.63),J(-.12,.56),r(.034),r(.026))
def speed(a,cx,cy,n,seed,r0=.55,col=(8,4,4)):
    r=np.random.default_rng(seed)
    def dr(d):
        for i in range(n):
            an=r.uniform(0,6.283); q=r.uniform(r0,r0+.35)*W*.6; w=r.uniform(.002,.007); p=lambda R,t:(cx+np.cos(t)*R,cy+np.sin(t)*R*.75); poly(d,[p(q,an),p(W*1.2,an-w),p(W*1.2,an+w)])
    m=mask(dr,.6); return a*(1-m[...,None])+np.array(col)*m[...,None]
def calm(): return label(base('calm',cut=.2,quiet=(470,155,515,205)),495,184,'13B',24,16)
def clock(n): 
    a=base(n,quiet=(478,330,1085,646)); raw=load(n+'.jpg').astype(np.float32); m=sm(90,130,raw.min(2)); w=np.zeros((H,W),np.float32); w[345:636,492:1072]=1; m*=w; return a*(1-m[...,None])+np.array((244,232,204))*m[...,None]
def outbreak():
    a=base('fire',quiet=(610,290,800,540))
    a=label(a*1.,459,100,'13D',30,30) if 0 else a
    a=fire(a,612,800,530,330,8,11); a=fire(a,560,700,560,150,5,12,.05)
    a=smoke(a,[(560,20,150),(700,50,140),(860,20,170),(1010,70,120),(420,0,120),(720,170,80),(830,195,66),(1150,10,130)],5)
    a=fire(a,845,960,575,430,5,8,-.30,34); a=fire(a,800,1060,650,260,6,15,-.22,40); a=fire(a,700,820,575,110,4,17)
    r=np.random.default_rng(3)
    def em(d):
        for _ in range(60): x,y=r.uniform(480,1250),r.uniform(40,620); blob(d,(x,y),*(r.uniform(1.6,4.4),)*2)
    m=mask(em,.8); return a*(1-m[...,None])+np.array((255,214,110))*m[...,None]
def run():
    a=base('run',.72,quiet=(560,400,850,640)); a=fire(a,680,850,556,300,8,21)
    a=smoke(a,[(620,50,130),(760,90,120),(900,50,140),(1040,10,130),(480,0,120),(700,190,60),(840,200,56)],6,edge=(170,64,22))
    a=fire(a,585,720,585,170,5,25); a=fire(a,820,960,585,180,5,28)
    a=ink(a,mask(lambda d:(front(d,700,650,225,1,1),front(d,850,668,250,-1)),1.4),RIM,(3,3))
    a=ink(a,mask(lambda d:(runner(d,1015,770,430,1,'robe',phase=1)),1.8),RIM,(-5,2))
    a=ink(a,mask(lambda d:(runner(d,500,820,530,-1,'gown'),),2),RIM,(6,2))
    a=ink(a,mask(lambda d:(runner(d,1235,900,640,1,'man'),),2.2),RIM,(-7,2)); return a
def mother():
    a=base('door',.95,quiet=(690,80,775,150)); pl=mask(lambda d:poly(d,[(676,82),(776,104),(776,152),(676,128)]),.8); a=a*(1-pl[...,None])+np.array((250,214,140))*pl[...,None]; a=label(a,727,117,'13D',42,12); x,y,h=700,905,628; J=lambda u,v:(x+u*h,y-v*h); r=lambda q:q*h
    a=fire(a,1395,1580,560,380,6,31,-.12); a=smoke(a,[(1330,50,170),(1480,120,150),(1120,10,130),(900,-30,110),(1500,260,60)],8,edge=(190,80,26)); a=fire(a,1330,1450,585,150,4,33,-.1)
    def body(d):   # a nightdress to the shins, feet braced
        poly(d,curve([J(-.12,.80),J(-.105,.70),J(-.085,.60),J(-.12,.48),J(-.165,.30),J(-.215,.17),J(-.13,.185),J(-.06,.155),J(.02,.185),J(.09,.15),J(.17,.185),J(.225,.20),J(.17,.36),J(.12,.50),J(.095,.61),J(.115,.70),J(.125,.80)]))
        rod(d,J(-.085,.20),J(-.135,.045),r(.036),r(.022)); rod(d,J(-.135,.045),J(-.185,.012),r(.027),r(.02)); rod(d,J(.09,.20),J(.155,.075),r(.036),r(.022)); rod(d,J(.155,.075),J(.165,.03),r(.024),r(.02))
        blob(d,J(0,.79),r(.138),r(.05)); rod(d,J(0,.80),J(.015,.90),r(.036),r(.034))
    def arms(d):
        rod(d,J(-.115,.79),J(-.235,.86),r(.046),r(.036)); rod(d,J(-.235,.86),J(-.165,1.02),r(.035),r(.024)); blob(d,J(-.158,1.045),r(.037),r(.040))
        rod(d,J(.12,.79),J(.235,.76),r(.046),r(.036)); rod(d,J(.235,.76),J(.205,.925),r(.035),r(.024)); blob(d,J(.203,.95),r(.037),r(.040))
    def hair(d):   # down her back, thrown to one side
        blob(d,J(.02,.945),r(.070),r(.082))
        poly(d,curve([J(.075,.99),J(.02,1.028),J(-.045,.99),J(-.07,.90),J(-.115,.80),J(-.175,.71),J(-.265,.655),J(-.345,.655),J(-.25,.625),J(-.295,.57),J(-.20,.60),J(-.195,.515),J(-.125,.585),J(-.085,.50),J(-.05,.60),J(-.005,.52),J(.02,.62),J(.065,.56),J(.06,.70),J(.09,.82),J(.092,.93)]))
    a=ink(a,mask(body,2.),RIM,(7,1)); a=ink(a,mask(arms,1.8),RIM,(6,2)); a=ink(a,mask(hair,1.4),(214,92,34),(5,-2))
    def hits(d):
        for (u,v) in ((-.158,1.05),(.203,.955)):
            cx,cy=J(u,v)
            for i,an in enumerate(np.linspace(-3.05,-.1,9)): L=(46,28)[i%2]; c,s=np.cos(an),np.sin(an); poly(d,[(cx+c*42-s*4.2,cy+s*42+c*4.2),(cx+c*42+s*4.2,cy+s*42-c*4.2),(cx+c*(42+L),cy+s*(42+L))])
    k=mask(hits,.7); return a*(1-k[...,None])+np.array((255,238,200))*k[...,None]
def building():
    """The Meridian at night, seen from the street, all thirteen floors of it."""
    r=np.random.default_rng(8); a=np.zeros((H,W,3)); g=(Y/H)[...,None]; a[:]=np.array((16,18,40))*(1-g)+np.array((92,52,44))*g
    an=np.deg2rad(38); u=(X*np.cos(an)+Y*np.sin(an))/7.5; w=(-X*np.sin(an)+Y*np.cos(an))/7.5; dot=(np.cos(2*np.pi*u)+np.cos(2*np.pi*w))/4+.5; k=sm(0,.12,dot-(.25+.75*g[...,0])); a*=1-.38*k[...,None]
    m=mask(lambda d:blob(d,(1130,170),74,74),1.); a=a*(1-m[...,None])+np.array((250,232,190))*m[...,None]
    cl=mask(lambda d:[poly(d,curve([(x0,y0),(x0+l*.25,y0-16),(x0+l*.6,y0-10),(x0+l,y0+4),(x0+l*.6,y0+14),(x0+l*.2,y0+12),(x0,y0)])) for x0,y0,l in ((990,206,330),(150,150,360),(1100,300,300),(40,330,280))],2); a=a*(1-cl[...,None])+np.array((58,40,56))*cl[...,None]
    im=Image.fromarray(a.clip(0,255).astype('uint8')).resize((W*S,H*S),Image.BICUBIC); d=ImageDraw.Draw(im); K=(10,7,10); Q=lambda *p:[(x*S,y*S) for x,y in p]; L=lambda p,q,w=4:d.line(Q(p,q),fill=K,width=int(w*S))
    x=-30
    while x<W: w_=r.uniform(90,170); h_=r.uniform(120,300); d.polygon(Q((x,H),(x,H-h_),(x+w_,H-h_),(x+w_,H)),fill=(26,18,28)); L((x,H-h_),(x+w_,H-h_),3); [d.rectangle([*Q((x+16+i*26,H-h_+20+j*36))[0],*Q((x+28+i*26,H-h_+38+j*36))[0]],fill=(206,140,60) if r.random()<.18 else (14,10,16)) for i in range(int((w_-24)//26)) for j in range(int((h_-30)//36))]; x+=w_
    # leaning over us: narrower towards the top
    T,B=78,905; cx=768; hw=lambda y:np.interp(y,(T,B),(178,272)); sx=lambda y:np.interp(y,(T,B),(70,118)); f=np.array([T+(B-T)*(i/13)**1.16 for i in range(14)])
    d.polygon(Q((cx-hw(T),T),(cx+hw(T),T),(cx+hw(B),B),(cx-hw(B),B)),fill=(150,104,64)); d.polygon(Q((cx+hw(T),T),(cx+hw(T)+sx(T),T+26),(cx+hw(B)+sx(B),B),(cx+hw(B),B)),fill=(60,34,34))
    for i in range(13):
        y0,y1=f[i],f[i+1]; q=y1-y0
        for n in range(7):
            u0,u1=-1+.11+n*.264,-1+.11+n*.264+.17; A,Bb=y0+q*.24,y0+q*.80; lit=i==0 or r.random()<.24; c=(255,206,104) if i==0 else ((236,164,72) if lit else (34,22,28)); p=[(cx+u0*hw(A),A),(cx+u1*hw(A),A),(cx+u1*hw(Bb),Bb),(cx+u0*hw(Bb),Bb)]; d.polygon(Q(*p),fill=c); [L(p[t],p[(t+1)%4],2.4) for t in range(4)]; L(((p[0][0]+p[1][0])/2,A),((p[2][0]+p[3][0])/2,Bb),1.6)
        for n in range(2): u=.2+.42*n; p=[(cx+hw(y)+sx(y)*v,y+(26*(1-(y-T)/(B-T)))*v) for v,y in ((u,y0+q*.26),(u+.24,y0+q*.26),(u+.24,y0+q*.8),(u,y0+q*.8))]; d.polygon(Q(*p),fill=(196,120,54) if i==0 else (22,14,20))
        L((cx-hw(y1),y1),(cx+hw(y1),y1),2.6)
    for p,q in (((cx-hw(T),T),(cx-hw(B),B)),((cx+hw(T),T),(cx+hw(B),B)),((cx+hw(T)+sx(T),T+26),(cx+hw(B)+sx(B),B))): L(p,q,5)
    d.polygon(Q((cx-hw(T)-14,T-20),(cx+hw(T)+8,T-20),(cx+hw(T)+sx(T)+8,T+10),(cx+hw(T)+sx(T)+4,T+30),(cx+hw(T)+6,T+4),(cx-hw(T)-14,T+4)),fill=(96,60,42),outline=K,width=4*S); d.polygon(Q((700,T-60),(836,T-60),(836,T-20),(700,T-20)),fill=(84,52,40),outline=K,width=4*S)
    a=np.asarray(im.resize((W,H),Image.LANCZOS),float); sh=sm(.25,1,(X-520)/500)*.0; g2=G(((Y>T)&(Y<f[1])&(abs(X-cx)<170)).astype(float),40)[...,None]*np.array((90,52,14)); return a+g2
P=dict(building=building,calm=calm,c12=lambda:clock('c12'),c13=lambda:clock('c13'),outbreak=outbreak,run=run,mother=mother)
for n in sys.argv[1:] or P: out(paper(P[n]()),'p_'+n)
