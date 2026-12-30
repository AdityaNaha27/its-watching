"""Pendulum clock and the bodies of the standing and wall lamps. The clock's back is at z=+.8, y=0 the floor, front -z."""
import sys; from desk import *
from PIL import ImageDraw, ImageFont, ImageFilter
from scipy.interpolate import splprep, splev
def oak(P,N,A,ao):
    lon=np.where(np.abs(N[:,1])>.8,P[:,0],P[:,1]); q=np.stack([P[:,0]*7,P[:,1]*.9,P[:,2]*7],1); g=fbm(q,1.,5); l=np.sin((P[:,0]+P[:,2])*16+5*fbm(P*np.array([2,.5,2.]),1.1,4)); t=np.clip(.5+.35*g+.22*l,0,1)
    c=srgb('2a130b')*(1-t[:,None])+srgb('5e3018')*t[:,None]; w=np.clip((1-ao-.25)*1.2,0,1); c=c*(1-.45*w)[:,None]; du=np.clip(N[:,1],0,1)**3*(.45+.5*fbm(P,1.6,4)); c=c+(srgb('6a6152')-c)*np.clip(du,0,.55)[:,None]
    ed=np.clip((fbm(P+3,3.,5)-.24)*6,0,1); c=c+(srgb('84532f')-c)*(.30*ed)[:,None]
    return c*(.28+.72*ao[:,None]),.0025*g+.001*l,np.clip(.36+.25*w+.5*np.clip(du,0,.6)+.12*ed,0,1)
def dialpic(S=1024):
    im=Image.new('RGB',(S,S),(166,150,112)); d=ImageDraw.Draw(im); C=S/2; f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf',int(S*.085)); ink=(28,22,16)
    for r,w in ((.480,5),(.445,3),(.300,3)): d.ellipse([C-r*S,C-r*S,C+r*S,C+r*S],outline=ink,width=w)
    for i in range(60):
        a=np.radians(i*6); r0=.445*S; r1=(.480 if i%5 else .462)*S; w=3 if i%5 else 9; d.line([C+r0*np.sin(a),C-r0*np.cos(a),C+(.478*S)*np.sin(a),C-(.478*S)*np.cos(a)],fill=ink,width=w)
    for i,t in enumerate(('XII','I','II','III','IIII','V','VI','VII','VIII','IX','X','XI')):
        a=i*30; b=Image.new('L',(300,160),0); e=ImageDraw.Draw(b); bb=e.textbbox((0,0),t,font=f); e.text((150-(bb[0]+bb[2])/2,80-(bb[1]+bb[3])/2),t,font=f,fill=255); b=b.resize((int(300*.86),190),Image.LANCZOS); rr=b.rotate(-a,expand=True,resample=Image.BICUBIC); x=C+.372*S*np.sin(np.radians(a)); y=C-.372*S*np.cos(np.radians(a)); im.paste(Image.new('RGB',rr.size,ink),(int(x-rr.size[0]/2),int(y-rr.size[1]/2)),rr)
    f2=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf',int(S*.026)); t='HALLOW & SONS'; bb=d.textbbox((0,0),t,font=f2); return im
DP=None
def clock():
    global DP; DP=np.asarray(dialpic()).astype(float)/255
    k=K(); B=.8 # back
    # plinth, bracket feet, base box with a raised panel
    k.box((-1.06,.22,-.90),(1.06,.42,B),'oak',.03); 
    for s in (-1,1): k.box((s*.78-.26,0,-.88),(s*.78+.26,.24,-.62),'oak',.04); k.box((s*.92-.12,0,-.88),(s*.92+.12,.24,-.40),'oak',.04); k.box((s*.92-.12,0,.4),(s*.92+.12,.24,B),'oak',.03)
    k.box((-.98,.40,-.80),(.98,1.62,B),'oak',.03); k.box((-.74,.58,-.86),(.74,1.44,-.79),'oak',.05); k.box((-.58,.72,-.885),(.58,1.30,-.85),'oak',.022)
    k.box((-1.04,1.60,-.88),(1.04,1.72,B),'oak',.04); k.box((-.92,1.70,-.76),(.92,1.80,B),'oak',.03); k.box((-.84,1.78,-.68),(.84,1.86,B),'oak',.025)
    # trunk: back, sides and a framed opening
    k.box((-.74,1.84,.55),(.74,5.92,B),'dark'); 
    for s in (-1,1): k.box((min(s*.56,s*.74),1.84,-.60),(max(s*.56,s*.74),5.92,.56),'oak',.02); k.tube([(s*.70,2.0,-.60),(s*.70,5.75,-.60)],.055,8,'oak'); [k.rev((s*.70,y,-.60),(0,1,0),[(0,.03),(.02,.085),(.08,.085),(.10,.03)],8,'brass') for y in (1.98,5.68)]
    k.box((-.58,1.84,-.66),(.58,2.22,-.50),'oak',.025); k.box((-.58,5.52,-.66),(.58,5.92,-.50),'oak',.025)
    for s in (-1,1): k.box((min(s*.46,s*.60),2.18,-.66),(max(s*.46,s*.60),5.56,-.50),'oak',.025)
    # brass slip round the glass, key plate
    k.tube([(-.455,2.23,-.64),(.455,2.23,-.64),(.455,5.51,-.64),(-.455,5.51,-.64),(-.455,2.23,-.64)],.014,4,'brass',False); k.box((-.545,3.72,-.69),(-.505,3.98,-.655),'brass',.012)
    # neck and hood
    k.box((-.84,5.90,-.68),(.84,5.99,B),'oak',.025); k.box((-.94,5.98,-.78),(.94,6.08,B),'oak',.03); k.box((-1.06,6.06,-.90),(1.06,6.20,B),'oak',.04)
    k.box((-.98,6.18,-.42),(.98,8.12,B),'oak',.02)
    # frame round the dial: a square board with a round hole
    AA=np.sort(np.r_[2*np.pi*np.arange(40)/40,[np.arctan2(y,x)%(2*np.pi) for x in (-.8,.8) for y in (-.9,.9)]]); n=len(AA); V=[];F=[]; 
    for i in range(n):
        a=AA[i]; c,s_=np.cos(a),np.sin(a); m=max(abs(c)/.80,abs(s_)/.90); V+=[(.735*c,7.12+.735*s_,-.64),(c/m,7.12+s_/m,-.64),(.735*c,7.12+.735*s_,-.42)]
    for i in range(n): a=3*i;b=3*((i+1)%n); F+=[(a,b+1,b),(a,a+1,b+1),(a,b,b+2),(a,b+2,a+2)]
    V=np.array(V);F=np.array(F); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); mid=V[F].mean(1); want=np.where((np.arange(len(F))%4<2)[:,None],np.array([[0,0,-1.]]),np.stack([-mid[:,0],7.12-mid[:,1],0*mid[:,0]],1)); fl=np.einsum('ij,ij->i',g,want)<0; F[fl]=F[fl][:,::-1]; k.add(V[F.ravel()],np.arange(len(F)*3).reshape(-1,3),'oak')
    for s in (-1,1): k.box((min(s*.78,s*.98),6.20,-.66),(max(s*.78,s*.98),8.06,-.40),'oak',.02)
    k.box((-.98,7.98,-.68),(.98,8.12,-.40),'oak',.02)
    k.ring((0,7.12,-.655),(0,0,1),.745,.035,36,6,'brass')
    for s in (-1,1): k.rev((s*.93,6.20,-.74),(0,1,0),[(0,.095),(.05,.10),(.08,.065),(.14,.075),(.9,.080),(1.66,.065),(1.72,.10),(1.80,.105),(1.86,.07)],12,'oak'); k.rev((s*.93,6.20,-.74),(0,1,0),[(.045,.06),(.06,.105),(.10,.09),(.11,.06)],12,'brass')
    k.box((-1.08,8.08,-.92),(1.08,8.22,B),'oak',.045); k.box((-1.14,8.20,-.98),(1.14,8.30,B),'oak',.04)
    # swan necks and finials
    for s in (-1,1):
        t=np.linspace(0,1,12); pts=[(s*(1.02-.80*a),8.33+.46*a**1.5*(1+.10*np.sin(a*np.pi)),-.78) for a in t]; 
        k.tube(pts,[.09-.02*a for a in t],7,'oak'); k.rev((s*.215,8.70,-.92),(0,0,1),[(0,0),(.0,.10),(.03,.13),(.22,.13),(.25,.10),(.25,0)],14,'oak'); k.rev((s*.215,8.70,-.925),(0,0,-1),[(0,.06),(.02,.055),(.035,0)],10,'brass')
        x=np.linspace(0,1,12); V=[];F=[]
        for a in x: q=(s*(1.02-.80*a),8.33+.46*a**1.5*(1+.10*np.sin(a*np.pi))); V+=[(q[0],8.28,-.74),(q[0],q[1],-.74),(q[0],8.28,-.62),(q[0],q[1],-.62)]
        for i in range(11): a=4*i;b=a+4; F+=[(a,a+1,b+1),(a,b+1,b),(a+2,b+3,a+3),(a+2,b+2,b+3)]
        V=np.array(V);F=np.array(F); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]])[:,2]; w=np.array([-1 if i%4<2 else 1 for i in range(len(F))]); F[g*w<0]=F[g*w<0][:,::-1]; k.add(V[F.ravel()],np.arange(len(F)*3).reshape(-1,3),'oak')
        k.rev((s*1.0,8.28,-.80),(0,1,0),[(0,.07),(.06,.075),(.08,.04),(.12,.08),(.20,.095),(.28,.06),(.34,.02),(.40,0)],10,'brass')
    k.box((-.11,8.28,-.86),(.11,8.52,-.66),'oak',.02); k.rev((0,8.50,-.76),(0,1,0),[(0,.07),(.05,.08),(.08,.04),(.13,.10),(.22,.12),(.31,.075),(.40,.022),(.50,0)],12,'brass')
    # weights behind the pendulum
    for x,y in ((-.27,4.05),(.27,3.55)): k.rev((x,y,.30),(0,1,0),[(0,0),(.02,.09),(.05,.115),(.80,.115),(.83,.09),(.88,.02),(.90,0)],12,'brass'); k.tube([(x,y+.88,.30),(x,5.9,.30)],.010,3,'brass',False)
    M=dict(oak=oak,dark=dull('0f0806',.9),brass=old_brass()); case=bake(k.P,2048,M,'ClockCase',extra=[(FL[0]*.4,FL[1])],ao_dist=.7); case['normal']=case['normal'].resize((1024,1024),Image.LANCZOS)
    d=K(); d.rev((0,7.12,-.44),(0,0,-1),[(0,.76),(.004,0)],40,'dial')
    # hands at 1:13
    def hand(L,ang,w,z,sp):
        a=np.radians(ang); u=np.array([-np.sin(a),np.cos(a),0]); v=np.array([u[1],-u[0],0]); o=np.array([0,7.12,z]); pr=[(-.10,w*.5),(0,w*.7),(L*.55,w*.35),(L*.68,w*sp),(L*.80,w*.35),(L,0.004)]
        P=[];F=[]
        for t,r in pr: P+=[o+u*t+v*r,o+u*t-v*r]
        for i in range(len(pr)-1): F+=[(2*i,2*i+1,2*i+3),(2*i,2*i+3,2*i+2)]
        P=np.array(P);F=np.array(F); g=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]])[:,2]; F[g>0]=F[g>0][:,::-1]; d.add(P,F,'hand')
    hand(.40,37,.075,-.475,1.35); hand(.62,78,.055,-.490,1.0); d.rev((0,7.12,-.44),(0,0,-1),[(0,.05),(.055,.05),(.065,.035),(.07,0)],12,'brass')
    def dial(P,N,A,ao):
        S=DP.shape[0]; u=np.clip(((-P[:,0])/1.50+.5)*S,0,S-1).astype(int); v=np.clip((.5-(P[:,1]-7.12)/1.50)*S,0,S-1).astype(int); c=DP[v,u].copy(); r=np.hypot(P[:,0],P[:,1]-7.12)
        st=np.clip((fbm(P+2,1.9,5)-.02)*2.5,0,1); c=c*(1-.38*st[:,None]*np.array([.75,1,1.35])); c=c*(1-.45*np.clip((r-.55)/.2,0,1)**2)[:,None]; ck=np.exp(-(np.abs(fbm(P+8,3.2,3))/.012)**2)*(fbm(P+1,1.6,3)>.02); c=c*(1-.5*ck)[:,None]; return c*(.45+.55*ao[:,None]),-.002*ck,np.full(len(P),.5)
    dl=bake(d.P,1024,dict(dial=dial,hand=dull('0f0d0c',.4,.05),brass=old_brass()),'ClockDial',ao_dist=.1)
    p=K(); p.tube([(0,0,0),(0,-2.95,0)],[.018,.018],5,'brass'); p.rev((0,-3.0,.05),(0,0,-1),[(0,0),(0,.20),(.02,.27),(.05,.285),(.08,.27),(.105,.19),(.115,.17),(.125,0)],26,'disc'); p.rev((0,-3.30,0),(0,1,0),[(-.05,0),(-.04,.035),(.02,.035),(.03,0)],8,'brass')
    pd=bake(p.P,512,dict(brass=old_brass(),disc=old_brass('c39a48','6b4e24')),'ClockPendulum',ao_dist=.1)
    return {'ClockCase':case,'ClockDial':dl,'ClockPendulum':pd}
def standbody():
    k=K(); k.rev((0,0,0),(0,1,0),[(0,0),(0,.70),(.04,.73),(.10,.72),(.13,.66),(.15,.55),(.22,.52),(.29,.40),(.34,.22),(.42,.14),(.50,.13),(.55,.20),(.64,.27),(.76,.29),(.88,.24),(.98,.14),(1.04,.10),(1.08,.15),(1.13,.15),(1.17,.09),(1.5,.075),(2.3,.095),(2.42,.10),(2.46,.16),(2.54,.19),(2.62,.16),(2.66,.10),(2.80,.085),(4.10,.060),(4.16,.12),(4.24,.13),(4.30,.07),(4.75,.055),(4.80,.10),(4.92,.105),(4.95,0)],26,'bronze')
    for i in range(8): a=2*np.pi*i/8; d=np.array([np.cos(a),0,np.sin(a)]); k.tube([d*.15+[0,.50,0],d*.28+[0,.62,0],d*.315+[0,.76,0],d*.26+[0,.90,0],d*.22+[0,.98,0]],[.02,.045,.048,.03,.012],5,'bronze')
    for i in range(4): a=2*np.pi*(i+.5)/4; d=np.array([np.cos(a),0,np.sin(a)]); k.sdf(lambda p:smin(ell(p,d*.68+[0,.08,0],(.12,.085,.12)),cap(p,d*.68+[0,.09,0],d*.48+[0,.24,0],.085,.06),.05),tuple(d*.62-.26),tuple(d*.62+.32),.028,120,'bronze')
    top=6.05; k.tube([(0,4.9,0),(0,top,0)],.020,5,'bronze'); 
    for i in range(3): a=2*np.pi*i/3+.3; d=np.array([np.cos(a),0,np.sin(a)]); k.tube([(0,top-.06,0),tuple(d*.36+[0,top-.12,0])],.016,4,'bronze')
    k.rev((0,top-.06,0),(0,1,0),[(0,.07),(.03,.07),(.05,.035),(.09,.065),(.15,.075),(.21,.05),(.25,.018),(.27,0)],12,'bronze')
    return {'StandBody':bake(k.P,512,dict(bronze=old_brass('8a6430','2a1e12')),'StandBody',extra=[(FL[0]*.2,FL[1])],ao_dist=.6)}
def wallbody():
    # the wall is z=0, y=0 the middle of the plate, out is -z
    k=K(); 
    def plate(p):
        x,y,z=p[...,0],p[...,1],p[...,2]; w=.155+.055*np.cos(y*9.5)*np.exp(-(y/.5)**2)+.02; e=((np.abs(x)/w)**2.4+(np.abs(y)/.44)**2.4)**(1/2.4)-1; return np.maximum(e*.15,np.maximum(-.055+.03*np.clip(1+e,0,1)**.5*0-z-.0,z))
    k.sdf(plate,(-.3,-.52,-.1),(.3,.52,.04),.022,420,'bronze',.4); k.rev((0,.0,-.045),(0,0,-1),[(0,.115),(.02,.12),(.04,.09),(.05,.05),(.07,.045),(.075,0)],14,'bronze')
    def sp(P,m): t,_=splprep(np.array(P,float).T,s=0,k=3); return [tuple(q) for q in np.array(splev(np.linspace(0,1,m),t)).T]
    k.tube(sp([(0,0,-.08),(0,-.10,-.20),(0,-.17,-.38),(0,-.10,-.58),(0,.06,-.65),(0,.22,-.65)],15),.032,8,'bronze')
    k.tube(sp([(0,-.16,-.30),(0,-.25,-.42),(0,-.37,-.42),(0,-.41,-.31),(0,-.34,-.24),(0,-.28,-.30),(0,-.32,-.34)],16),np.linspace(.026,.014,16),6,'bronze')
    k.rev((0,.18,-.65),(0,1,0),[(0,.03),(.02,.085),(.04,.09),(.05,.04),(.10,.045),(.16,.045),(.17,0)],12,'bronze'); top=.18+.60; k.tube([(0,.3,-.65),(0,top,-.65)],.009,4,'bronze'); k.rev((0,top-.02,-.65),(0,1,0),[(0,.03),(.01,.03),(.02,.015),(.04,.028),(.065,.030),(.09,.018),(.105,0)],8,'bronze')
    for i in range(3): a=2*np.pi*i/3+.3; d=np.array([np.cos(a),0,np.sin(a)]); k.tube([(0,top-.03,-.65),tuple(d*.135+[0,top-.05,-.65])],.007,3,'bronze')
    return {'WallBody':bake(k.P,512,dict(bronze=old_brass('8a6430','2a1e12')),'WallBody',ao_dist=.3)}
if __name__=='__main__':
    O='/mnt/user-data/outputs/'
    for n,f in (('Clock',clock),('StandBody',standbody),('WallBody',wallbody)):
        if n in sys.argv[1]: d=f(); glb(d,O+n+'.glb'); print(n,{q:len(x['f']) for q,x in d.items()})
    if 'Clock' in sys.argv[1]: render(O+'Clock.glb',[((-3.4,6.4,-11.5),(0,4.4,0)),((-.6,7.6,-4.2),(0,7.3,-.4))],'/tmp/clock.png',res=(620,1000),power=2.2)
    if 'StandBody' in sys.argv[1]: render(O+'StandBody.glb',[((-3,5,-9),(0,3.1,0))],'/tmp/stand.png',res=(420,800),power=2.); render(O+'WallBody.glb',[((-1.1,.9,-2.2),(0,.2,-.3))],'/tmp/wall.png',res=(560,560),power=2.)
