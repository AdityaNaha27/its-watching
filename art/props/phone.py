"""The wall phone on floor 13. x is across, y up, its front looks to -z. The wall is z=0."""
import sys; from show import *
def enamel(P,N,A,ao):
    chips=np.clip((.55*fbm(P,5.,5)+.75*(1-ao)-.20)*7,0,1); dust=np.clip(N[:,1],0,1)**2*(.55+.4*fbm(P,3.,4)); sc=np.clip((noise(P*np.array([1.,9.,1.]),7.)-.62)*5,0,1)*.35
    c=srgb('191716')*(1+.12*fbm(P,2.,4)[:,None]); c=c+(srgb('57493b')*(1+.3*noise(P,18.)[:,None])-c)*(chips*.85)[:,None]; c=c+(srgb('5a554c')-c)*np.clip(dust+.10+.14*fbm(P,1.6,4)+sc,0,.62)[:,None]
    return c*(.25+.75*ao[:,None]),-.004*chips+.0012*noise(P,40.),.34+.45*np.clip(chips+dust,0,1)
def bake_(P,N,A,ao):   # bakelite, where hands held it
    c=srgb('1d1613')*(1+.16*fbm(P,3.,4)[:,None]); d=np.clip(.16+.28*fbm(P,2.2,4)+.35*np.clip(N[:,1],0,1),0,.5); c=c+(srgb('5c5449')-c)*d[:,None]; return c*(.3+.7*ao[:,None]),.001*noise(P,45.),.38+.4*d
def board(P,N,A,ao):
    g=noise(P*np.array([34.,2.2,34.]),1.)*.5+fbm(P*np.array([9.,.9,9.]),1.,4)*.7; c=srgb('4a3425')*(1+.42*g[:,None]); w=np.clip(fbm(P,1.8,4)-.1,0,1); c=c+(srgb('76695a')-c)*(w*.6)[:,None]; return c*(.25+.75*ao[:,None]),.004*g,.72+.2*w
def card(P,N,A,ao): return srgb('b9aa86')*(1+.12*fbm(P,5.,4)[:,None])*(.35+.65*ao[:,None]),.0005*noise(P,40.),np.full(len(P),.85)
def bell(P,N,A,ao): t=np.clip(.35+fbm(P,5.,4)*1.5+.5*(1-ao),0,1); return (srgb('9a7a40')*(1-t[:,None])+srgb('33301f')*t[:,None])*(.35+.65*ao[:,None]),.002*noise(P,26.),.36+.45*t
def dark(P,N,A,ao): return np.tile(srgb('0b0a09'),(len(P),1)),np.zeros(len(P)),np.full(len(P),.9)
cord=dull('17130f',.82,.2,.001)
M=dict(enamel=enamel,bake=bake_,board=board,card=card,bell=bell,dark=dark,cord=cord,brass=brass)
def body():
    k=K(); k.box((-.62,-1.08,-.11),(.62,1.12,0),'board',.035); k.box((-.56,-1.02,-.135),(.56,1.06,-.10),'board',.02)
    # the box: narrower at the top, softly rounded
    def f(p):
        t=np.clip((p[...,1]+.72)/1.3,0,1); q=p.copy(); s=1-.16*t; q[...,0]=p[...,0]/s; q[...,2]=(p[...,2]+.12)/(1-.22*t)-.12
        a=rbox(q,(0,-.07,-.36),(.47,.66,.25),.10); b=rbox(p,(0,.60,-.30),(.30,.12,.13),.05); return smin(a,b,.07)*.86
    k.sdf(f,(-.58,-.82,-.68),(.58,.80,-.05),.021,3400,'enamel',.5)
    # hooks for the handset
    for s in (-1,1): k.tube([(s*.27,.62,-.36),(s*.27,.76,-.36),(s*.27,.80,-.44),(s*.27,.79,-.60),(s*.27,.88,-.65)],.034,8,'brass')
    # bells
    for s in (-1,1):
        k.rev((s*.25,.965,-.155),(0,0,-1),[(0,.0),(0,.05),(.05,.05),(.06,.205),(.09,.215),(.16,.19),(.215,.13),(.235,.05),(.235,0)],22,'bell'); k.rev((s*.25,.965,-.38),(0,0,-1),[(0,0),(0,.034),(.03,.028),(.04,0)],10,'brass')
    # dial, leaning back with the box
    R=rot('x',6.5); C=np.array((0,-.20,-.605)); ax=R@np.array((0,0,-1.)); up=R@np.array((0,1.,0)); rt=np.array((1.,0,0))
    k.rev(C,ax,[(-.02,0),(-.02,.335),(.02,.335),(.035,.32),(.035,0)],36,'enamel'); k.rev(C+ax*.036,ax,[(0,0),(0,.30),(.006,.298),(.007,0)],36,'card')
    k.ring(C+ax*.055,ax,.268,.026,40,8,'bell'); k.rev(C+ax*.045,ax,[(0,.125),(0,.0),(0,.125),(.022,.12),(.03,.10),(.03,0)],24,'bell'); k.rev(C+ax*.078,ax,[(0,0),(0,.078),(.004,.076),(.005,0)],20,'card')
    # the finger wheel: a plate between the rings with ten holes in it
    def w(p):
        q=p-C; z=q@ax; x=q@rt; y=q@up; r=np.hypot(x,y); d=np.maximum(np.maximum(r-.262,.11-r),np.abs(z-.058)-.011)
        for i in range(10): an=np.radians(-52+i*30.5); d=np.maximum(d,.036-np.hypot(x-.192*np.cos(an),y-.192*np.sin(an)))
        return d
    k.sdf(w,C-np.array((.30,.30,.16)),C+np.array((.30,.30,.08)),.0085,1900,'bell',.35)
    k.tube([C+ax*.06+rt*.235-up*.16,C+ax*.10+rt*.20-up*.13,C+ax*.095+rt*.12-up*.10],.012,6,'brass')
    k.box((-.24,-.665,-.555),(.24,-.545,-.52),'card',.008,rot('x',2)); 
    k.rev((-.40,-.55,-.34),(-1,0,0),[(0,0),(0,.05),(.03,.05),(.05,.03),(.05,0)],12,'brass')       # where the cord goes in
    for x,y in ((-.52,.98),(.52,.98),(-.52,-.94),(.52,-.94)): k.rev((x,y,-.135),(0,0,-1),[(0,0),(0,.035),(.012,.03),(.016,0)],10,'brass')
    return k
def handset():
    """Lying across, its middle at the origin, ear and mouth pieces downward."""
    k=K()
    def f(p):
        x=p[...,0]; q=p.copy(); q[...,1]=p[...,1]+.32*x*x-.055; bar=np.maximum(np.hypot(q[...,1]/1.05,q[...,2]/.92)-.062-.012*np.abs(x),np.abs(x)-.47); d=bar
        for s in (-1,1): c=np.array((s*.455,-.075,0)); d=smin(d,ell(p,c,(.125,.10,.125)),.055)
        return d*.9
    k.sdf(f,(-.63,-.24,-.17),(.63,.16,.17),.0125,2100,'bake',.5)
    for s in (-1,1):
        k.rev((s*.455,-.10,0),(0,-1,0),[(0,.0),(0,.128),(.03,.142),(.075,.142),(.09,.13),(.084,.10),(.078,0)],22,'bake')
        for i in range(6): an=i*np.pi/3; k.rev((s*.455+.055*np.cos(an),-.178,.055*np.sin(an)),(0,-1,0),[(0,0),(0,.014),(.004,.013),(.004,0)],6,'dark')
    return k
def coil(pts,R,turns,n,r,seg=5):
    p=np.array(pts,float); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; t=np.linspace(0,1,turns*n+1); c=np.stack([np.interp(t*L[-1],L,p[:,i]) for i in range(3)],1); tg=np.gradient(c,axis=0); tg/=np.linalg.norm(tg,axis=1)[:,None]; a=np.cross(tg,[0,0,1.]); a/=np.linalg.norm(a,axis=1)[:,None]; b=np.cross(tg,a); an=t*turns*2*np.pi; e=np.clip(np.minimum(t,1-t)*22,0,1); return c+(a*np.cos(an)[:,None]+b*np.sin(an)[:,None])*(R*e)[:,None]
def bez(P,n=60):
    from math import comb
    t=np.linspace(0,1,n)[:,None]; P=np.array(P,float); m=len(P)-1; return sum(comb(m,i)*t**i*(1-t)**(m-i)*P[i] for i in range(m+1))
def cord_up(): k=K(); k.tube(coil(bez([(-.45,-.55,-.34),(-.75,-.75,-.34),(-1.02,-1.55,-.30),(-1.12,-.1,-.32),(-.92,.70,-.50),(-.455,.62,-.50)]),.040,26,9,.0145),.0145,5,'cord'); return k
def cord_down(): k=K(); k.tube(coil(bez([(-.45,-.55,-.34),(-.66,-.56,-.34),(-.72,-.70,-.32),(-.72,-1.2,-.30),(-.72,-2.05,-.28)]),.036,24,9,.0145),.0145,5,'cord'); return k
if __name__=='__main__':
    o={}
    for n,fn,s in (('PhoneBody',body,2048),('PhoneHandset',handset,1024),('PhoneCordUp',cord_up,256),('PhoneCordDown',cord_down,256)): o[n]=bake(fn().P,s,M,n,ao_dist=.35 if 'Cord' not in n else .1,ao_samples=40)
    for n in ('PhoneBody',): o[n]['normal']=o[n]['normal'].resize((1024,1024),Image.LANCZOS)
    glb(o,'/mnt/user-data/outputs/WallPhone.glb',q=92)
