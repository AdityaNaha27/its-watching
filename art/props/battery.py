"""An old dry battery and the rack that feeds the generator. y=0 is the bottom of each. Front looks to -z."""
import sys; from show import *
rub=lambda P,N,A,ao: (lambda d:( (srgb('1c1a19')*(1+.18*fbm(P,4.,4)[:,None])+(srgb('655d50')-srgb('1c1a19'))*d[:,None])*(.28+.72*ao[:,None]),.0015*noise(P,50.),.55+.35*d))(np.clip(.10+.34*fbm(P,3.,4)+.5*np.clip(N[:,1],0,1)**2,0,.62))
def label(P,N,A,ao):
    # faded red and cream paper, with bands instead of any words
    y=P[:,1]; c=np.tile(srgb('b3a07a'),(len(P),1)); red=((y>.50)|(y<.27)); c[red]=srgb('6d2f25'); line=(np.abs(y-.50)<.012)|(np.abs(y-.27)<.012); c[line]=srgb('2a211b')
    x=np.abs(P[:,0]); plus=((np.abs(np.abs(P[:,0])-.24)<.012)&(np.abs(y-.385)<.05)&(P[:,0]<0))|((np.abs(y-.385)<.012)&(np.abs(x-.24)<.05)); c[plus]=srgb('2a211b'); bolt=np.abs(P[:,0]-(y-.385)*.55*np.where(y>.385,1,1)-np.where(y>.385,-.035,.035))<.022; c[bolt&(np.abs(y-.385)<.085)]=srgb('2a211b')
    w=np.clip((fbm(P,5.,5)+.05)*2.2,0,1); c=c*(1+.12*noise(P,14.)[:,None]); c=c+(srgb('4a4034')-c)*(w*.75)[:,None]; tear=fbm(P+3,7.,4)>.36; c[tear]=srgb('28231f'); return c*(.35+.65*ao[:,None]),.0008*noise(P,40.)-.003*tear,np.full(len(P),.88)
strap=dull('4b3a28',.9,.25,.0015,60.)
wood=lambda P,N,A,ao: (lambda g:( (srgb('4b3828')*(1+.45*g[:,None])+(srgb('7d7263')-srgb('4b3828'))*(np.clip(N[:,1],0,1)*.45)[:,None])*(.25+.75*ao[:,None]),.004*g,np.full(len(P),.82)))(noise(P*np.array([2.,26.,26.]),1.)*.5+fbm(P*np.array([1.,8.,8.]),1.,4)*.6)
M=dict(rub=rub,label=label,strap=strap,brass=brass,wood=wood,iron=rusty('3d4540',.02),panel=rusty('4a5550',-.05),wire=dull('221c18',.8,.2),wirer=dull('5b2a20',.8,.25),dark=dull('0c0b0a',.95,.05),card=dull('b7a988',.85,.12))
def battery():
    k=K()
    def f(p):
        d=rbox(p,(0,.42,0),(.44,.42,.28),.045); r=np.abs(((p[...,1]-.42)+.40)%.10-.05)-.028; rib=np.maximum(d-.012,r); return np.minimum(d,np.where(np.abs(p[...,0])<.40,np.minimum(d,rib+.02),rib))
    k.sdf(f,(-.5,-.05,-.36),(.5,.92,.36),.0165,1500,'rub',.4)
    k.box((-.36,.17,-.293),(.36,.60,-.276),'label'); k.box((-.36,.17,.276),(.36,.60,.293),'label')
    k.box((-.41,.83,-.25),(.41,.87,.25),'dark',.012)
    for x in(-.27,.27): k.rev((x,.86,0),(0,1,0),[(0,0),(0,.075),(.03,.075),(.035,.045),(.10,.045),(.105,.085),(.15,.085),(.165,.06),(.165,0)],12,'brass')
    k.tube([(-.415,.60,0),(-.455,.78,0),(-.36,1.0,0),(-.15,1.10,0),(.15,1.10,0),(.36,1.0,0),(.455,.78,0),(.415,.60,0)],.032,7,'strap')
    return k
def rack():
    k=K()
    for x in(-2.15,2.15):
        for z in(-.52,.52): k.box((x-.06,0,z-.06),(x+.06,2.5 if z<0 else 4.75,z+.06),'iron',.012)
        k.box((x-.045,.55,-.5),(x+.045,.67,.5),'iron'); 
    k.box((-2.15,.55,-.56),(2.15,.67,-.48),'iron'); k.box((-2.15,.55,.48),(2.15,.67,.56),'iron')
    k.box((-2.28,2.40,-.64),(2.28,2.55,.60),'wood',.02); k.box((-2.1,.67,-.5),(2.1,.74,.5),'wood',.012); k.box((-2.28,2.55,-.64),(2.28,2.64,-.58),'iron',.01)
    for i in range(5): k.box((-2.05+i*1.025-.03,2.55,-.55),(-2.05+i*1.025+.03,2.74,.42),'wood',.01)
    k.box((-2.22,2.95,.44),(2.22,4.85,.56),'panel',.03)
    for i in range(4):
        x=-1.5375+i*1.025; k.rev((x,4.42,.44),(0,0,-1),[(0,0),(0,.19),(.05,.19),(.075,.165),(.075,.13)],20,'brass')     # lamp ring
        k.rev((x,3.86,.44),(0,0,-1),[(0,0),(0,.13),(.06,.13),(.09,.09),(.09,0)],16,'dark'); k.tube([(x,3.86,.33),(x+.10,3.98,.28)],.028,6,'brass')
        for s,m in((-1,'wire'),(1,'wirer')): k.tube([(x+s*.10,3.72,.40),(x+s*.15,3.5,.25),(x+s*.27,3.45,.12),(x+s*.30,3.3,.16)],.026,6,m); k.box((x+s*.30-.05,3.19,.09),(x+s*.30+.05,3.33,.23),'brass',.012)
        k.rev((x,3.16,.44),(0,0,-1),[(0,0),(0,.035),(.02,.03),(.025,0)],8,'brass')
    k.tube([(1.9,3.1,.5),(1.95,3.0,.75),(1.9,1.6,.95),(1.7,.5,1.2),(1.5,.30,1.9),(1.5,.8,2.55)],.075,8,'wire'); k.tube([(1.65,3.1,.5),(1.70,3.0,.72),(1.7,1.7,.88),(1.45,.45,1.1),(1.2,.28,1.8),(1.2,.8,2.55)],.075,8,'wirer')
    return k
if __name__=='__main__':
    o={}
    o['Battery']=bake(battery().P,1024,M,'Battery',ao_dist=.3); o['BatteryRack']=bake(rack().P,2048,M,'BatteryRack',ao_dist=.6)
    o['BatteryRack']['normal']=o['BatteryRack']['normal'].resize((1024,1024),Image.LANCZOS)
    glb(o,'/mnt/user-data/outputs/BatteryRack.glb',q=92)
