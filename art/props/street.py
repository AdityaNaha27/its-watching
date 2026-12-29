"""The parked car (front at -z, wheels on y=0) and the man across the street (facing -z, feet on y=0)."""
import sys; from show import *
def sq(p,c,r,n):
    q=np.abs((p-np.array(c))/np.array(r)); return ((q**n).sum(-1)**(1/n)-1)*min(r)
def r2(a,b,ca,cb,ha,hb,r):
    x=np.abs(a-ca)-(ha-r); y=np.abs(b-cb)-(hb-r); return np.hypot(np.maximum(x,0),np.maximum(y,0))+np.minimum(np.maximum(x,y),0)-r
WZ=(-4.45,4.15); WR=.98
def glassd(p):
    # below 0 inside a window
    x,y,z=p[...,0],p[...,1],p[...,2]; ax=np.abs(x)
    zz=z+.42*(y-3.1)*np.where(z<.2,-1,0)      # the front edge leans back
    side=np.minimum(r2(zz,y,-.62,3.62,.98,.50,.16),r2(z+.30*(y-3.1)*(z>2),y,1.72,3.62,1.06,.50,.22)); side=np.maximum(side,1.42-ax)
    fr=np.maximum(r2(x,y,0,3.64,1.52,.52,.2),np.maximum(z+1.35,-2.75-z)); bk=np.maximum(r2(x,y,0,3.66,1.15,.42,.32),2.9-z)
    return np.minimum(side,np.minimum(fr,bk))
def shell(p):
    q=p.copy(); y=p[...,1]; q[...,0]=p[...,0]/(1-.085*np.clip(y-2.6,0,3))
    zc=np.where(p[...,2]<.75,1-.13*np.clip(y-3,0,2),1-.16*np.clip(y-3,0,2)); q[...,2]=.75+(p[...,2]-.75)/zc
    d=sq(q,(0,2.55,.75),(2.18,2.25,3.75),3.0)
    d=smin(d,sq(p,(0,1.75,-4.3),(1.62,1.42,2.9),2.7),.28)
    d=smin(d,sq(p,(0,1.75,4.5),(1.95,1.28,2.55),2.6),.35)
    d=smin(d,rbox(p,(0,1.42,.1),(2.42,.72,5.9),.45),.30)
    ax=p.copy(); ax[...,0]=np.abs(p[...,0])
    d=smin(d,sq(ax,(2.0,1.45,-4.35),(.72,1.12,2.45),2.3),.20); d=smin(d,sq(ax,(2.02,1.42,4.15),(.68,1.10,2.45),2.3),.20)
    return d
def body(p):
    d=shell(p); d=d+.09*np.clip(.5-glassd(p)/.06,0,1)
    d=np.maximum(d,.62-p[...,1])
    for z in WZ: d=np.maximum(d,-np.maximum(np.hypot(p[...,1]-WR,p[...,2]-z)-1.16,1.45-np.abs(p[...,0])))
    return d
def paint(P,N,A,ao):
    x,y,z=P.T; g=glassd(P); gl=np.clip(.5-g/.012,0,1); rim=np.exp(-((g-.035)/.028)**2)
    seam=np.zeros(len(P)); sd=(np.abs(x)>1.5)&(y>.95)
    for z0 in (-1.78,.52,2.75): seam=np.maximum(seam,np.exp(-((z-z0-.0*(y))/.016)**2)*sd*(y<3.05))
    seam=np.maximum(seam,np.exp(-((y-1.02)/.016)**2)*sd*(z>-1.78)*(z<2.75))
    hood=(z<-1.95)&(z>-6.6)&(y>1.7); seam=np.maximum(seam,np.exp(-((np.abs(x)-1.22)/.016)**2)*hood)
    boot=(z>4.0)&(y>1.5); seam=np.maximum(seam,np.exp(-((np.abs(x)-1.35)/.016)**2)*boot)
    seam=seam*(1-gl)
    mud=np.clip((1.45-y)*.9+fbm(P,1.6,5)*1.1,0,1)*.75; dust=np.clip(fbm(P+4,.9,4)*1.2,0,1)*.18
    c=srgb('2b3a35')*(1+.10*fbm(P,.8,3))[:,None]; c=c+(srgb('4a4438')-c)*np.clip(mud+dust,0,1)[:,None]
    rust=np.clip((fbm(P+11,2.6,5)-.30)*6,0,1)*np.clip((1.9-y),0,1); c=c+(srgb('4b2a18')-c)*rust[:,None]
    c=c*(1-.85*seam)[:,None]; c=c+(srgb('8f8c84')-c)*(rim*.85)[:,None]
    gc=srgb('10151a')*(1+.25*fbm(P,.7,3))[:,None]; streak=np.clip(noise(P*np.array([6,.5,6.]),1.4)*1.3-.35,0,1)*.10; gc=gc+streak[:,None]
    c=c*(1-gl[:,None])+gc*gl[:,None]
    drop=np.clip(noise(P,11.)-.35,0,1)*(1-np.clip(mud,0,1))
    ro=np.clip(.22+.55*mud+.3*dust+.4*rust+.2*seam,0,1); ro=ro*(1-gl)+.07*gl
    return c*(.45+.55*ao[:,None]),-.02*seam+.007*drop,ro
def chrome(P,N,A,ao): d=np.clip(fbm(P,3.,5)*1.7,0,1); c=srgb('9d9b94')*(1-.5*d)[:,None]; r=np.clip((fbm(P+3,6.,4)-.35)*5,0,1); c=c+(srgb('5a3a24')-c)*(r*.7)[:,None]; return c*(.35+.65*ao[:,None]),.001*noise(P,30.),.24+.4*d
def lens(P,N,A,ao): s=.5+.5*np.sin(P[:,0]*60); return np.tile(srgb('b9b7a6'),(len(P),1))*(.75+.15*s)[:,None],.002*s,np.full(len(P),.12)
def red(P,N,A,ao): return np.tile(srgb('5e120d'),(len(P),1))*(.8+.2*np.sin(P[:,1]*70))[:,None],.002*np.sin(P[:,1]*70),np.full(len(P),.16)
def tyre(P,N,A,ao):
    r=np.minimum(np.hypot(P[:,1]-WR,P[:,2]-WZ[0]),np.hypot(P[:,1]-WR,P[:,2]-WZ[1])); a=np.arctan2(P[:,1]-WR,P[:,2]-np.where(P[:,2]<0,*WZ)); t=(np.sin(a*46)>.2)*(r>.93)
    return srgb('1c1b1a')*(1+.3*fbm(P,3.,4))[:,None]*(.4+.6*ao[:,None]),-.02*t,np.full(len(P),.85)
CM=dict(paint=paint,chrome=chrome,lens=lens,red=red,tyre=tyre,dark=dull('0d0d0d',.9),plate=dull('6d685a',.6))
def front(x,y,s):
    z=np.linspace(s*8,0,4000); q=np.stack([0*z+x,0*z+y,z],1); return z[np.nonzero(shell(q)<0)[0][0]]
def car():
    k=K(); k.sdf(body,(-3,.4,-7.6),(3,5.1,7.4),.065,9000,'paint',.7)
    k.box((-2.1,.55,-6.2),(2.1,1.1,6.2),'dark')
    for z in WZ:
        for s in (-1,1):
            k.rev((s*2.02,WR,z),(s,0,0),[(-.28,.55),(-.30,.86),(-.20,.965),(.12,.98),(.26,.95),(.30,.84),(.27,.62),(.24,.60)],26,'tyre')
            k.rev((s*2.02,WR,z),(s,0,0),[(.22,.63),(.27,.60),(.24,.50),(.26,.40),(.34,.30),(.38,.14),(.39,0)],22,'chrome')
        k.box((-2,WR-.5,z-.9),(2,WR+.55,z+.9),'dark')
    # bumpers, bent round the corners
    for s,z0 in ((-1,-7.15),(1,7.1)):
        x=np.linspace(-2.62,2.62,15); pts=[(a,1.0,z0-s*(.55*(abs(a)/2.62)**4+.02)) for a in x]; pts=[(-2.72,1.0,z0-s*1.25)]+pts+[(2.72,1.0,z0-s*1.25)]
        for dy,r in ((-.10,.10),(.03,.13),(.15,.10)): k.tube([(a,y+dy,z) for a,y,z in pts],r,7,'chrome')
        for a in (-1.05,1.05): k.tube([(a,.72,z0+s*.06),(a,1.08,z0+s*.16),(a,1.42,z0+s*.05)],[.09,.13,.07],7,'chrome')
        k.box((-.55,1.36,z0-.0-s*.10-.02),(.55,1.68,z0-s*.10+.02),'plate',.012)
    # headlamps sunk in the wings, tail lamps
    for s in (-1,1):
        c=(s*2.0,1.98,front(s*2.0,1.98,-1)); k.rev(c,(0,0,-1),[(-.60,.34),(-.22,.42),(-.02,.42),(.03,.36),(-.02,.33)],24,'chrome'); k.rev(c,(0,0,-1),[(-.04,.35),(.05,.25),(.10,0)],20,'lens')
        c=(s*2.02,1.72,front(s*2.02,1.72,1)); k.rev(c,(0,0,1),[(-.4,.24),(-.05,.27),(.08,.25),(.10,.21)],16,'chrome'); k.rev(c,(0,0,1),[(.07,.22),(.18,.15),(.23,0)],14,'red')
        # trim, handles, wing mirror
        k.tube([(s*2.50,1.94,-2.75),(s*2.47,1.94,-1.5),(s*2.47,1.94,1.5),(s*2.50,1.94,2.55)],.035,5,'chrome')
        for z in (.05,2.25): k.tube([(s*2.28,2.62,z),(s*2.40,2.63,z+.05),(s*2.40,2.63,z+.40),(s*2.28,2.62,z+.45)],.04,5,'chrome')
    k.tube([(-2.12,2.9,-1.75),(-2.42,3.12,-1.85)],.03,5,'chrome'); k.rev((-2.48,3.14,-1.86),(0,0,1),[(-.10,0),(-.06,.17),(0,.20),(.02,.18),(.02,0)],14,'chrome')
    # grille, wipers
    for i in range(8):
        w=1.02-.022*(i-2.4)**2; y=1.45+i*.135; k.tube([(a,y,front(a,y,-1)-.035) for a in np.linspace(-w,w,9)],.045,5,'chrome')
    k.tube([(0,y,front(0,y,-1)-.05) for y in np.linspace(1.35,2.9,9)],[.05]*6+[.045,.035,.02],6,'chrome')
    for a in (-.75,.55): k.tube([(a,3.08,-2.62),(a+.55,3.42,-2.44)],.018,4,'dark')
    return k
# ---- the man
HD=rot('x',-22)@rot('z',12); HC=np.array([.03,5.42,-.16])
def coat(p):
    x,y,z=p[...,0],p[...,1],p[...,2]; t=np.clip((4.3-y)/3.1,0,1)
    a=np.arctan2(x,z); fold=.045*t*np.sin(a*7+.8*np.sin(a*2)+.6*y)+.02*t*np.sin(a*13+1)
    w=np.interp(y,[1.0,1.3,2.4,3.3,4.0,4.45,4.75],[.86,.80,.66,.565,.66,.70,.55]); dp=np.interp(y,[1.0,1.3,2.4,3.3,4.0,4.5,4.75],[.62,.58,.47,.40,.45,.42,.36])
    d=(np.hypot(x/w,(z-.02)/dp)-1)*np.minimum(w,dp)*.9-fold
    d=np.maximum(np.maximum(d,1.12+.05*np.sin(a*5)-y),y-4.72)
    d=smin(d,cap(p,(-.52,4.52,.02),(.52,4.52,.02),.235,.235),.18)
    for s in (-1,1): d=smin(d,np.minimum(smin(cap(p,(s*.70,4.50,.02),(s*.90,3.25,-.02),.235,.185),cap(p,(s*.90,3.25,-.02),(s*.87,1.98,-.17),.185,.165),.06),9),.07)
    return d+.014*fbm(p*np.array([1,1.6,1]),2.6,3)
def collar(p):
    q=p-np.array([0,4.86,-.02]); r=np.hypot(q[...,0],q[...,2]*1.12); w=.33+.16*np.clip(q[...,1]+.2,0,.6); d=np.maximum(np.abs(r-w)-.03,np.abs(q[...,1])-.24-.06*np.clip(q[...,2]*2,-1,1)); return np.maximum(d,-np.maximum(np.abs(q[...,0])-.10-.3*np.clip(q[...,1]+.1,0,1),q[...,2]))
def lap(p):
    # the lapels, lying on the chest
    d=np.abs(coat(p)-.02)-.022; y=p[...,1]; ax=np.abs(p[...,0]); u=(4.72-y)/1.15; return np.maximum(np.maximum(d,p[...,2]),np.maximum(np.maximum(u-1,-u)*.6,np.maximum(ax-(.40-.30*u),.03+.05*u-ax)*.8))
def headd(p): q=(p-HC)@HD; d=ell(q,(0,.02,.0),(.37,.46,.42)); d=smin(d,ell(q,(0,-.22,-.10),(.25,.28,.27)),.12); return smin(d,ell(q,(0,-.03,-.40),(.055,.11,.07)),.07)
def hat(p):
    q=(p-HC)@HD; x,y,z=q[...,0],q[...,1]-.20,q[...,2]; r=np.hypot(x,z*.92)
    br=np.abs(y-.05-.10*np.clip((r-.45)/.35,0,1)*np.abs(x/np.maximum(r,1e-3))**2+.07*np.clip((r-.4)/.4,0,1)*np.clip(-z*2,0,1))-.018; br=np.maximum(br,r-.74)
    top=.55-.16*np.exp(-(x/.12)**2)*(z<.5)-.10*np.clip(-z,0,1); cr=np.maximum(np.hypot(x,z*.92)-(.445-.10*np.clip(y,0,.6)-.09*np.exp(-((z+.33)/.15)**2)*np.clip(y*2.5,0,1)),np.maximum(y-top,.0-y)); return np.maximum(smin(br,cr,.05),-9)
def hand(p,s):
    w=np.array([s*.865,1.98,-.18]); d=smin(cap(p,w,w+[0,-.20,-.03],.095,.10),ell(p,w+np.array([0,-.30,-.05]),(.075,.17,.12)),.05)
    for i,o in enumerate((-.085,-.03,.03,.08)): a=w+np.array([0,-.40,-.05+o]); b=a+np.array([-s*.03,-.22-.03*(i in(1,2)),-.03]); c=b+np.array([-s*.05,-.15,.0]); d=smin(d,smin(cap(p,a,b,.036,.032),cap(p,b,c,.032,.024),.01),.02)
    return smin(d,cap(p,w+np.array([-s*.02,-.22,-.12]),w+np.array([-s*.06,-.46,-.20]),.04,.03),.03)
def wool(h):
    def f(P,N,A,ao):
        n=noise(P,34.); w=np.sin(P[:,1]*120)*np.sin((P[:,0]+P[:,2])*120); wet=np.clip((P[:,1]-4.1)*1.2+fbm(P,1.8,4),0,1)*.35; seam=np.exp(-((P[:,0]-.05)/.014)**2)*(P[:,2]<-.2)*(P[:,1]<3.6)
        c=srgb(h)*(1+.20*fbm(P,1.5,4)+.09*n)[:,None]*(1-wet)[:,None]*(1-.6*seam)[:,None]; mud=np.clip((1.9-P[:,1])*.7+fbm(P+3,3.,4),0,1)*.35; c=c+(srgb('3a3024')-c)*mud[:,None]
        return c*(.22+.78*ao[:,None]),.004*n+.002*w-.01*seam,np.full(len(P),.9)
    return f
def skin(P,N,A,ao):
    q=(P-HC)@HD; face=(P[:,1]>4.8); e=np.zeros(len(P))
    for s in (-1,1): e=np.maximum(e,np.exp(-(((q[:,0]-s*.145)/.085)**2+((q[:,1]-.06)/.06)**2))*(q[:,2]<0)*face)
    c=srgb('8d8175')*(1+.12*fbm(P,4.,4))[:,None]*(1-.72*e)[:,None]; h=np.clip((q[:,2]+.10+.25*np.clip(-q[:,1]-.05,0,1))*14,0,1)*(q[:,1]>-.30)*face; c=c+(srgb('1d1916')*(1+.4*noise(P*np.array([5,.6,5]),7.))[:,None]-c)*h[:,None]; return c*(.25+.75*ao[:,None]),-.02*e+.006*h*noise(P*np.array([5,.6,5]),7.),np.full(len(P),.65)
MM=dict(coat=wool('4c4741'),lapel=wool('57514a'),trouser=wool('2a2827'),hat=wool('37332f'),band=dull('15130f',.6),skin=skin,shoe=dull('191512',.35,.2,.001),shirt=dull('6a655c',.9),button=dull('14110e',.4))
def man():
    k=K(); k.sdf(coat,(-1.4,.9,-.95),(1.4,5.0,.95),.032,3600,'coat',.5); k.sdf(collar,(-.7,4.45,-.7),(.7,5.35,.7),.024,520,'lapel'); k.sdf(lap,(-.6,3.4,-.8),(.6,4.8,0),.02,420,'lapel',.4)
    k.sdf(lambda p:cap(p,(0,4.55,.02),(0,5.15,-.08),.20,.19),(-.4,4.3,-.5),(.4,5.4,.4),.05,140,'skin'); k.sdf(lambda p:np.maximum(ell(p,(0,4.62,-.20),(.22,.30,.17)),-9),(-.4,4.2,-.5),(.4,5.,.1),.04,120,'shirt')
    k.sdf(headd,(-.6,4.7,-.9),(.6,6.1,.5),.03,900,'skin'); k.sdf(hat,(-.95,5.2,-1.2),(.95,6.5,.9),.026,1100,'hat',.4)
    t=np.linspace(0,2*np.pi,22); k.tube([HC+HD@np.array([.452*np.sin(a),.285,.452/.92*np.cos(a)]) for a in t],.038,5,'band')
    for s in (-1,1):
        k.sdf(lambda p:hand(p,s),(min(s*.6,s*1.15),1.0,-.6),(max(s*.6,s*1.15),2.15,.15),.017,420,'skin',.4)
        x=s*.27; k.sdf(lambda p:cap(p,(x,1.7,.0),(x*1.05,.30,.02),.25,.20)+.02*np.sin(p[...,1]*9),(x-.4,.2,-.4),(x+.4,1.8,.4),.04,260,'trouser')
        R=rot('y',-9*s); k.sdf(lambda p:np.maximum(smin(ell((p-np.array([x*1.05,0,0]))@R,(0,.10,-.26),(.165,.15,.34)),ell((p-np.array([x*1.05,0,0]))@R,(0,.16,.06),(.155,.21,.21)),.08),-p[...,1]),(x-.4,-.05,-.8),(x+.4,.5,.4),.028,360,'shoe')
    for y in (3.45,3.02,2.6):
        z=np.linspace(-1,-.1,400); q=np.stack([0*z+.13,0*z+y,z],1); zz=z[np.nonzero(coat(q)<0)[0][0]]; k.rev((.13,y,zz+.01),(0,0,-1),[(0,.045),(.02,.045),(.028,0)],8,'button')
    return k
if __name__=='__main__':
    w=sys.argv[1]
    if 'c' in w:
        o={'Car':bake(car().P,2048,CM,'Car',extra=[(FL[0]*1.2,FL[1])],ao_dist=1.6)}; o['Car']['normal']=o['Car']['normal'].resize((1024,1024),Image.LANCZOS); glb(o,'/mnt/user-data/outputs/Car.glb'); print(len(o['Car']['v'])//3)
        render('/mnt/user-data/outputs/Car.glb',[((-11,5,-13),(0,1.9,-.3)),((14,3.4,1),(0,1.9,0)),((9,5.5,13),(0,1.9,.5))],'/tmp/car.png',res=(760,520),power=3.)
    if 'm' in w:
        o={'Man':bake(man().P,1024,MM,'Man',extra=[(FL[0]*.5,FL[1])],ao_dist=.7)}; glb(o,'/mnt/user-data/outputs/Man.glb'); print(len(o['Man']['v'])//3)
        render('/mnt/user-data/outputs/Man.glb',[((-1.5,4.2,-9.5),(0,3.1,0)),((6.5,4.5,-6),(0,3.1,0)),((0,5.2,-3.4),(0,5.2,0)),((-2,4,9),(0,3.1,0))],'/tmp/man.png',res=(480,720),power=1.8)
