"""Second set of realistic things for the hotel and the lobby. y=0 is the floor (or the underside). Everything faces -z."""
import sys; from round import *
HAND=lambda y0,y1,x=0,r=.5:(lambda P,N:.8*np.exp(-(((P[:,0]-x)/r)**2+((P[:,1]-(y0+y1)/2)/((y1-y0)/2))**2)))
def panel(k,x0,x1,y0,y1,z,mv,mh,rail=.17,t=.09,raised=True):
    """a framed door or drawer front, its face at z - t"""
    k.bar((x0,y0,z-t),(x0+rail,y1,z),mv,.018); k.bar((x1-rail,y0,z-t),(x1,y1,z),mv,.018)
    k.bar((x0+rail-.01,y0,z-t+.006),(x1-rail+.01,y0+rail,z),mh,.018); k.bar((x0+rail-.01,y1-rail,z-t+.006),(x1-rail+.01,y1,z),mh,.018)
    k.box((x0+rail-.03,y0+rail-.03,z-.035),(x1-rail+.03,y1-rail+.03,z),mv)
    if raised and x1-x0>2.6*rail and y1-y0>2.6*rail: g=rail+.05; k.bar((x0+g,y0+g,z-.07),(x1-g,y1-g,z-.02),mv,.035)
def knob(k,x,y,z,m='brass',s=1.): k.rev((x,y,z),(0,0,-1),[(0,.05*s),(.015*s,.055*s),(.025*s,.03*s),(.06*s,.028*s),(.085*s,.055*s),(.11*s,.058*s),(.135*s,.03*s),(.14*s,0)],12,m)
def cup(k,x,y,z,w=.17,m='brass'):
    """a cup pull, and a card holder above it"""
    a=np.linspace(0,PI,9); k.loft([np.array([(x+w*np.cos(t)*q,y+.10*np.sin(t)*q,z-d) for t in a]+[(x-w*q,y-.02,z-d),(x+w*q,y-.02,z-d)]) for q,d in ((1.1,0),(1.1,.015),(.98,.02),(.95,.07),(.80,.10),(.4,.112))],m)
    k.bar((x-.17,y+.20,z-.018),(x+.17,y+.40,z),m,.008); k.box((x-.13,y+.23,z-.024),(x+.13,y+.37,z-.01),'card')
def frame(k,w,h,m,d=.28,t=.24,z=0.):
    """a moulded picture frame, w and h outside, joined at 45 degrees, its back at z"""
    pr=[(0,0),(0,.55),(.10,.72),(.22,.70),(.30,.86),(.48,1.),(.62,.94),(.70,.74),(.78,.72),(.88,.62),(1.,.52),(1.,.0)]
    rings=[np.array([(sx*(w/2-u*t),h/2+sy*(h/2-u*t),z-v*d) for sx,sy in ((-1,-1),(1,-1),(1,1),(-1,1))]) for u,v in pr]
    n=len(pr); V=np.vstack(rings)
    for j in range(4):   # each side on its own, so the corners stay sharp
        a,b=j,(j+1)%4; W=np.array([p for r in rings for p in (r[a],r[b])]); F=[]
        for i in range(n-1): F+=[(2*i,2*i+1,2*i+3),(2*i,2*i+3,2*i+2)]
        F=np.array(F); mid=(rings[0][a]+rings[0][b]+rings[-1][a]+rings[-1][b])/4+[0,0,-.02]; k.add(W,orient(W,F,mid),m)
def tap(k,x,y,z,h=.75,reach=.42,m='brass'):
    k.rev((x,y,z),(0,1,0),[(0,.10),(.02,.10),(.05,.06),(.12,.05)],12,m); a=np.linspace(0,PI,9); r=reach/2
    k.tube([(x,y+.08,z),(x,y+h-r,z)]+[(x,y+h-r+r*np.sin(t),z-r+r*np.cos(t)) for t in a[1:]]+[(x,y+h-r-.10,z-reach)],[.045]*2+[.042]*8+[.050],9,m)
    for s in (-1,1):
        c=np.array([x+s*.28,y,z]); k.rev(c,(0,1,0),[(0,.075),(.03,.07),(.06,.04),(.16,.04),(.18,.055),(.21,.05),(.22,0)],10,m); k.tube([c+[-.11,.19,0],c+[.11,.19,0]],[.020]*2,6,m); k.tube([c+[0,.19,-.11],c+[0,.19,.11]],[.020]*2,6,m)
def bowl(k,x0,x1,z0,z1,y,dep,m,r=.14):
    c=((x0+x1)/2,(z0+z1)/2); w,d=(x1-x0)/2,(z1-z0)/2; R_=[]
    for yy,g in ((y+.012,.05),(y+.022,.02),(y+.012,-.01),(y-.05,-.03),(y-dep*.75,-.05),(y-dep*.95,-.10),(y-dep,-.20)): q=rrect(w+g,d+g,max(r+g*.5,.03),4); R_.append(np.c_[q[:,0]+c[0],np.full(len(q),yy),q[:,1]+c[1]])
    k.loft(R_[::-1],m,(0,0),flip=False); 
    p=k.P[-1]; mid=np.array([c[0],y-dep*.45,c[1]]); g=np.cross(p['v'][p['f'][:,1]]-p['v'][p['f'][:,0]],p['v'][p['f'][:,2]]-p['v'][p['f'][:,0]]); 
    if np.einsum('ij,ij->i',g,p['v'][p['f']].mean(1)-mid).sum()>0: p['f']=p['f'][:,::-1]
    b=R_[-1]; V=np.vstack([b,b.mean(0)]); F=np.array([(j,(j+1)%len(b),len(b)) for j in range(len(b))]); g=np.cross(V[F[0,1]]-V[F[0,0]],V[F[0,2]]-V[F[0,0]]); k.add(V,F if g[1]>0 else F[:,::-1],m); k.rev((c[0],y-dep,c[1]),(0,1,0),[(0,.09),(.012,.085),(.014,.05),(.002,.04),(.002,0)],12,'dark')
STONE=lambda h,h2:(lambda P,N,A,ao:((srgb(h)*(1+.18*fbm(P,1.8,5))[:,None]+(srgb(h2)-srgb(h))*np.clip(1-np.abs(fbm(P+4,1.6,5))*16,0,1)[:,None]*.55)*(.35+.65*ao[:,None]),.0006*noise(P,30.),np.clip(.30+.35*np.clip(fbm(P,2.2,4)*2,0,1),0,1)))
# ---------- counter with a sink let into it
def counter(W,D,n,sink,name,old=False,H=3.1):
    k=R(); w=W/2; zf=-D/2+.10; r=np.random.default_rng(5)
    k.bar((-w+.10,.0,zf+.16),(w-.10,.36,D/2),'dark',.01); k.box((-w+.06,.30,zf+.02),(w-.06,H-.22,D/2),'v')
    x0,x1=sink-1.05,sink+1.05; z0,z1=-.62,.50
    for lo,hi in (((-w,-D/2),(x0,D/2)),((x1,-D/2),(w,D/2)),((x0-.02,-D/2),(x1+.02,z0)),((x0-.02,z1),(x1+.02,D/2))): k.bar((lo[0],H-.20,lo[1]),(hi[0],H,hi[1]),'top',.03)
    bowl(k,x0+.02,x1-.02,z0+.02,z1-.02,H-.01,.62,'steel'); tap(k,sink,H,z1+.20,.85,.55)
    e=np.linspace(-w+.10,w-.10,n+1)
    for i in range(n):
        a,b=e[i]+.03,e[i+1]-.03; j=len(k.P); sk=abs((a+b)/2-sink)<(b-a)/2
        panel(k,a,b,.42,H-.98 if not sk else H-.34,zf,'v','h',.16); knob(k,b-.10 if i%2==0 else a+.10,H-1.35,zf-.09); 
        for y in (.75,H-1.35): k.bar((a-.02 if i%2==0 else b-.03,y,zf-.10),(a+.03 if i%2==0 else b+.02,y+.22,zf-.04),'brass',.01)
        if old and i in (1,): k.move(j,rot('z',-7),(0,-.06,-.02),(b,H-1.0,zf))
        if old and i==n-1: k.move(j,rot('y',-34),(0,0,0),(b,0,zf))
        if not sk: k.bar((a,H-.92,zf-.07),(b,H-.34,zf),'h',.03); cup(k,(a+b)/2,H-.76,zf-.07,.20)
    k.P=[p for p in k.P if p['mat']!='card']
    if old: v,h=wood('1a120c','3f2c1e',dust=.6,wear='6c5a45',gloss=.7),wood('1a120c','3f2c1e',ax=0,dust=.6,wear='6c5a45',gloss=.7)
    else: v,h=wood('2b160c','60381f',worn=lambda P,N:.35*np.clip(1-P[:,1]/.9,0,1)),wood('2b160c','60381f',ax=0)
    return {name:bake(k.P,1024,dict(v=v,h=h,top=STONE('34322f','6d675c') if not old else STONE('2c2a27','55503f'),steel=enamel('b3ab98' if not old else '7d705a','3a2416',.0 if not old else .26),brass=old_brass('8a6a34','33271a') if not old else rusty('4a463c',.05),dark=dull('0d0a08')),name,extra=ground(),ao_dist=.5)}
# ---------- hotel luggage cart: four brass poles that bend in and meet
def trolley():
    k=R(); w,d=2.36,1.12; y=.62
    k.slab(w,d,[(y,-.05),(y+.02,.0),(y+.10,.02),(y+.18,.02),(y+.20,-.01)],'wood',.30,5); k.slab(w-.12,d-.12,[(y+.19,.0),(y+.235,-.01),(y+.245,-.05)],'felt',.24,5)
    q=rrect(w+.05,d+.05,.32,6); k.tube([(a,y+.11,b) for a,b in np.vstack([q,q[:1]])],.062,8,'brass',False)
    for sx in (-1,1):
        for sz in (-1,1):
            b=np.array([sx*(w-.16),y+.20,sz*(d-.16)]); t=np.linspace(0,1,12); top=np.array([sx*.95,6.38,0]); pts=[b,b+[0,3.9,0]]+[ (b+[0,3.9,0])*(1-u)**2+2*u*(1-u)*(b*[1,0,1]+[0,6.55,0])+u*u*top for u in t[1:]]; k.tube(pts,.070,9,'brass')
            k.rev(b,(0,1,0),[(0,.15),(.03,.155),(.06,.12),(.10,.09),(.16,.10),(.20,.075)],14,'brass'); k.rev(b+[0,1.9,0],(0,1,0),[(-.06,.07),(-.04,.09),(0,.10),(.04,.09),(.06,.07)],10,'brass')
            c=np.array([sx*(w-.40),0,sz*(d-.34)]); k.rev(c+[0,.52,0],(0,1,0),[(0,.05),(0,.12),(.10,.12),(.11,.05)],10,'steel')
            for s in (-1,1): k.bar(c+[-.07,.24,s*.115-.012],c+[.07,.55,s*.115+.012],'steel',.008)
            k.rev(c+[.02,.27,-.085],(0,0,1),[(0,0),(0,.16),(.02,.24),(.04,.268),(.13,.268),(.15,.24),(.17,.16),(.17,0)],20,'rubber')
    k.tube([(-1.02,6.38,0),(1.02,6.38,0)],.070,9,'brass')
    for s in (-1,1): k.rev((s*.95,6.38,0),(s,0,0),[(0,.07),(.04,.11),(.09,.13),(.15,.11),(.19,.05),(.20,0)],14,'brass'); k.tube([(s*(w-.16),y+2.1,-d+.16),(s*(w-.16),y+2.1,d-.16)],.045,7,'brass')
    k.rev((0,6.40,0),(0,1,0),[(0,.07),(.03,.10),(.05,.05),(.08,.05),(.11,.10),(.17,.12),(.23,.09),(.26,.03),(.29,0)],14,'brass')
    felt=lambda P,N,A,ao:(srgb('4e1f1a')*(1+.22*fbm(P,2.,5)+.10*noise(P,40.))[:,None]*(1-.3*np.clip(fbm(P+4,1.4,4)*2,0,1))[:,None]*(.3+.7*ao[:,None]),.002*noise(P,44.),np.full(len(P),.97))
    return {'Trolley':bake(k.P,1024,dict(brass=old_brass('a07a3a','4a351c'),wood=wood(**OAK,ax=0),felt=felt,steel=steel('4d4d4b',.05),rubber=dull('151517',.7)),'Trolley',extra=ground(),ao_dist=.5)}
def suitcase(W,H,D,name,h):
    """origin at the middle"""
    k=R(); w,hh,d=W/2,H/2-.01,D/2; k.bar((-w,-hh,-d),(w,hh,d),'skin',.10,4,ax=2)
    q=rrect(w+.012,hh+.012,.11,4)
    for z in (-.03,.03): k.tube([(a,b,z) for a,b in np.vstack([q,q[:1]])],.014,5,'metal',False)
    for sx in (-1,1):
        for sy in (-1,1):
            for sz in (-1,1): c=np.array([sx*w,sy*hh,sz*d]); a=c-np.array([sx,sy,sz])*.27; b=c+np.array([sx,sy,sz])*.014; k.bar(np.minimum(a,b),np.maximum(a,b),'cap',.11,3)
        x=sx*w*.58; zz=rrect(d+.018,hh+.018,.11,3); zz=np.vstack([[0,-hh-.018],zz[12:],zz[:12],[0,-hh-.018]]); zz=zz if zz[1,0]>0 else np.vstack([zz[:1],zz[1:-1][::-1],zz[-1:]]); k.swept([(x,b,a) for a,b in zz],rrect(.012,.075,.01,1),'strap',(1,0,0),False); 
        k.bar((x-.10,hh*.30,-d-.045),(x+.10,hh*.30+.17,-d-.02),'metal',.012); k.bar((x-.055,hh*.30+.035,-d-.052),(x+.055,hh*.30+.135,-d-.03),'strap',.01)
        k.bar((sx*w*.30-.07,hh*.80,-d-.03),(sx*w*.30+.07,hh*.80+.10,-d-.005),'metal',.012)
        k.rev((sx*.24,hh,0),(0,1,0),[(0,.05),(.02,.05),(.04,.03),(.05,0)],8,'metal')
    t=np.linspace(-1,1,11); k.tube([(.26*a,hh+.035+.11*(1-np.abs(a)**3.),0) for a in t],[.030]+[.045]*9+[.030],7,'strap')
    # the ghost of an old label
    def skin(P,N,A,ao):
        c,hg,r=leather(h)(P,N,A,ao); s=np.clip((fbm(P+3,2.6,5)-.12)*4,0,1); c=c*(1-.35*s)[:,None]; g=(np.abs(P[:,0]-w*.12)<.24)&(np.abs(P[:,1]+hh*.20)<.16)&(P[:,2]<-d+.03)&(fbm(P,6.,4)>-.28); c=np.where(g[:,None],srgb('8b7c5a')*(.8+.5*fbm(P,5.,4))[:,None]*(.4+.6*ao[:,None]),c); return c,hg,r
    return {name:bake(k.P,1024 if W>2.5 else 512,dict(skin=skin,cap=leather('2c1910'),strap=leather('23140d'),metal=old_brass('8a6a34','33271a')),name,extra=None,ao_dist=.25)}
# ---------- upright tank
def tank(r,h,name,big=False):
    k=R(); n=36; lift=.42; e=r*.30
    body=[(lift,0),(lift+.01,r*.55),(lift+e*.35,r*.86),(lift+e*.75,r*.98),(lift+e,r)]; mid=[lift+e+(h-lift-2*e)*u for u in (.33,.66)]; k.rev((0,0,0),(0,1,0),body+[(y,r) for y in mid]+[(h-e,r),(h-e*.75,r*.98),(h-e*.35,r*.86),(h-.01,r*.55),(h,0)],n,'shell')
    for y in [lift+e,h-e]+mid: k.rev((0,y,0),(0,1,0),[(-.07,r-.01),(-.06,r+.030),(.06,r+.030),(.07,r-.01)],n,'shell')
    m=22 if not big else 34
    for y in (lift+e,h-e):
        for i in range(m): a=2*PI*i/m; k.rev((np.cos(a)*(r+.028),y,np.sin(a)*(r+.028)),(np.cos(a),0,np.sin(a)),[(0,.035),(.015,.030),(.025,0)],6,'shell')
    for i in range(4): a=PI/4+PI/2*i; c=np.array([np.cos(a),0,np.sin(a)])*r*.72; k.bar(c+[-.10,0,-.10],c+[.10,lift+e*.6,.10],'iron',.02); k.bar(c+[-.17,0,-.17],c+[.17,.05,.17],'iron',.015)
    k.rev((0,h-.05,0),(0,1,0),[(0,.30),(.06,.30),(.06,.24),(.10,.24),(.10,.19)],16,'iron')
    y=h*.42; k.rev((0,y,-r+.03),(0,0,-1),[(0,.30),(.05,.30),(.05,.25),(.08,.25),(.10,.22),(.10,0)],18,'iron')
    for i in range(6): a=PI*i/3; k.rev((.245*np.cos(a),y+.245*np.sin(a),-r-.02),(0,0,-1),[(0,.035),(.02,.03),(.03,0)],6,'iron')
    x=-r*.45; z=-np.sqrt(r*r-x*x); k.tube([(x,h*.60,z+.05),(x,h*.60,z-.14),(x,h*.84,z-.14),(x,h*.84,z+.05)],.030,6,'brass'); k.tube([(x,h*.63,z-.14),(x,h*.81,z-.14)],.045,8,'glass')
    x=r*.45; k.tube([(x,lift+e*1.1,z+.05),(x,lift+e*1.1,z-.20),(x,lift+e*1.1-.10,z-.22)],[.05,.05,.04],7,'brass'); k.tube([(x-.10,lift+e*1.1+.10,z-.10),(x+.10,lift+e*1.1+.10,z-.10)],.018,5,'brass')
    k.bar((r*.10,h*.66,-r-.03),(r*.10+.5,h*.66+.30,-r+.04),'plate',.01)
    return {name:bake(k.P,1024,dict(shell=rusty('5a5d54',-.04,.55),iron=rusty('34352f',.02),brass=old_brass('7d6234','2f2618'),glass=dull('4a5548',.25),plate=dull('8f8262',.6)),name,extra=ground(),ao_dist=.5)}
def gauge():   # face at z -.30, middle at 0
    k=R(); k.rev((0,0,.32),(0,0,-1),[(0,0),(0,.36),(.05,.40),(.50,.42),(.54,.45),(.60,.46),(.66,.45),(.68,.41),(.68,.375),(.625,.37)],28,'brass'); k.rev((0,0,-.30),(0,0,-1),[(0,.38),(.004,.375),(.005,0)],28,'card')
    def card(P,N,A,ao):
        r=np.hypot(P[:,0],P[:,1]); a=np.degrees(np.arctan2(P[:,0],P[:,1])); c=srgb('c9bd9c')*(1+.15*fbm(P,5.,4))[:,None]; on=(np.abs(a)<136); t=np.abs((a+135)/13.5-np.round((a+135)/13.5))*13.5; big=(np.round((a+135)/13.5)%5==0); w=np.where(big,1.6,.8)/np.maximum(r/.3,.3); ink=on&(t<w)&(r<.33)&(r>np.where(big,.23,.28)); ink|=on&(np.abs(r-.335)<.006); red=(a<-95)&(a>-136)&(np.abs(r-.30)<.018); c=np.where(ink[:,None],srgb('1a1512'),np.where(red[:,None],srgb('7c1d14'),c)); return c*(.4+.6*ao[:,None]),0*r,np.full(len(P),.45)
    return {'Gauge':bake(k.P,512,dict(brass=old_brass('8f6f38','33271a'),card=card),'Gauge',ao_dist=.12)}
def handwheel():   # middle at 0, axis z, 2.3 across
    k=R(); k.ring((0,0,0),(0,0,1),1.05,.105,40,10,'red')
    for i in range(5): a=2*PI*i/5+PI/2; d=np.array([np.cos(a),np.sin(a),0]); k.tube([d*.16+[0,0,-.02],d*.45+[0,0,.07],d*.75+[0,0,.05],d*1.02],[.095,.075,.068,.080],8,'red')
    k.rev((0,0,.16),(0,0,-1),[(0,.18),(.0,.22),(.05,.25),(.22,.25),(.28,.20),(.30,.12),(.30,0)],18,'red'); k.rev((0,0,-.13),(0,0,-1),[(0,.13),(.08,.13),(.10,.10),(.10,0)],6,'iron')
    return {'HandWheel':bake(k.P,512,dict(red=rusty('6e1410',-.10,.45,'8a5a4c'),iron=rusty('3a3a34',.05)),'HandWheel',ao_dist=.3)}
# ---------- switchgear cabinet, 4 x 7 x 2
def eleccab():
    k=R(); k.bar((-1.94,.0,-.90),(1.94,.24,.98),'dark',.02); k.bar((-1.97,.22,-.92),(1.97,6.9,1.0),'paint',.05,3); k.bar((-2.0,6.84,-1.0),(2.0,7.0,1.0),'paint',.04)
    k.bar((-1.78,.40,-1.0),(1.78,6.68,-.90),'paint',.035,3)
    q=rrect(1.62,2.98,.12,4); k.tube([(a,3.54+b,-1.0) for a,b in np.vstack([q,q[:1]])],.022,5,'paint',False)
    for y0 in (.85,5.35):
        for i in range(7): y=y0+i*.12; k.swept([(-.95,y,-1.0),(-.93,y,-1.0),(.93,y,-1.0),(.95,y,-1.0)],lambda u:[(-.0,-.035),(.055 if 0<u<1 else .004,-.028),(.030 if 0<u<1 else .003,.03),(0,.035)],'paint',(0,1,0))
    for y in (1.1,3.4,5.8): k.tube([(-1.80,y,-.985),(-1.80,y+.34,-.985)],.045,8,'steel')
    k.bar((1.30,3.20,-1.035),(1.56,3.95,-1.0),'steel',.02); k.rev((1.43,3.62,-1.03),(0,0,-1),[(0,.075),(.05,.07),(.06,.05),(.08,.05)],12,'steel'); k.bar((1.385,3.22,-1.14),(1.475,3.70,-1.08),'steel',.03); k.rev((1.43,3.38,-1.03),(0,0,-1),[(0,.035),(.015,.03),(.016,0)],8,'dark')
    k.bar((-.55,4.35,-1.03),(.55,4.85,-1.0),'plate',.012)
    for x in (-.75,-.45,-.15): k.rev((x+.45,4.02,-1.0),(0,0,-1),[(0,.085),(.02,.09),(.04,.065),(.075,.055),(.085,0)],12,'lamp')
    for x in (-1.5,1.5): k.rev((x,6.98,.2),(0,1,0),[(0,.10),(.05,.10),(.05,.07)],8,'steel')
    lines=lambda P:(np.abs(((P[:,1]-4.42)/.085)%1-.5)<.16)&(np.abs(P[:,0])<.42-.14*(np.floor((P[:,1]-4.42)/.085)%3==1))&(np.abs(P[:,1]-4.6)<.19)
    def plate(P,N,A,ao): c=srgb('a99a72')*(1+.15*fbm(P,3.,4))[:,None]; c=np.where((lines(P)&(N[:,2]<-.8))[:,None],srgb('2a231b'),c); return c*(.35+.65*ao[:,None]),0*ao,np.full(len(P),.5)
    return {'ElecCabinet':bake(k.P,1024,dict(paint=rusty('4d564c',-.22,.48,'8f938a'),steel=steel('77766d',.03),dark=dull('121311'),plate=plate,lamp=dull('3a1712',.25)),'ElecCabinet',extra=ground(),ao_dist=.35)}
def breaker():
    k=R(); k.bar((-.22,-.30,-.10),(.22,.30,.02),'bake',.035,3); k.bar((-.13,-.20,-.115),(.13,.20,-.09),'dark',.02); j=len(k.P); k.bar((-.075,-.22,-.27),(.075,.02,-.08),'lever',.03,3); k.move(j,rot('x',-14),(0,0,0),(0,0,-.09))
    for y in (-.255,.255): k.rev((0,y,-.10),(0,0,-1),[(0,.028),(.008,.024),(.01,0)],8,'steel')
    return {'Breaker':bake(k.P,256,dict(bake=dull('1f1814',.35,.2),dark=dull('0b0a09'),lever=dull('b9ab8b',.4,.2),steel=steel('8a8880')),'Breaker',ao_dist=.12)}
# ---------- shelves and boxes
def shelf():   # 10 x 7 x 2.03, boards at 2.28 4.47 6.68
    k=R(); r=np.random.default_rng(8)
    for x in (-5,5):
        for z in (-.93,.93): k.bar((x-.09,0,z-.09),(x+.09,7.0,z+.09),'v',.02)
        for y in (.35,2.12,4.31,6.52): k.bar((x-.05,y-.10,-.90),(x+.05,y+.08,.90),'z',.015)
        k.swept([(x*.985,.5,.86),(x*.985,4.2,-.86)],rrect(.03,.08,.01,1),'v',(1,0,0))
    for y in (2.355,4.545,6.755):
        for i in range(4):
            z=-.76+i*.507; t=np.linspace(-1,1,9); g=r.uniform(-.012,.012); k.swept([(a*(4.98+r.uniform(-.05,.05)),y-.075-.035*(1-a*a)+g*(i%2),z+g) for a in t],rrect(.075,.243,.018,2),'h',(0,0,1))
        k.bar((-4.9,y-.24,-.97),(4.9,y-.10,-.90),'h',.015)
    w=dict(lo='241910',hi='5b442d',wear='8a7355',gloss=.8,dust=.7); return {'StoreShelf':bake(k.P,1024,dict(v=wood(**w),h=wood(**w,ax=0),z=wood(**w,ax=2)),'StoreShelf',extra=ground(),ao_dist=.6)}
def card_(P,N,A,ao):
    f=np.sin(P[:,0]*150)*.5*(np.abs(N[:,2])>.7); g=fbm(P,2.,5); c=srgb('7d5f3c')*(1+.13*g+.03*f)[:,None]; s=np.clip((fbm(P+8,1.4,5)-.10)*3.5,0,1); c=c+(srgb('3c2c1b')-c)*(.5*s)[:,None]; e=np.clip((1-ao)*1.2-.2,0,1); c=c*(1-.3*e)[:,None]; return c*(.3+.7*ao[:,None]),.0012*f+.001*g,np.full(len(P),.95)
def tape_(P,N,A,ao): c=srgb('8f7748')*(1+.15*fbm(P,4.,4))[:,None]; return c*(.4+.6*ao[:,None]),.001*noise(P,20.),np.full(len(P),.35)
def cbox(name,open_=False):   # 1.8 x 1.5 x 1.5
    k=R(); w,h,d=.88,1.44,.73
    bulge=lambda y:.030*np.sin(PI*np.clip(y/h,0,1)); k.slab(w-.03,d-.03,[(0,-.012),(.02,0)]+[(y,bulge(y)) for y in np.linspace(.2,h-.1,6)]+[(h,0)],'card',.035,2,cap=(1,0 if open_ else 1))
    if open_:
        k.slab(w-.05,d-.05,[(h-.02,0),(h-.55,.0)],'in',.03,2,cap=(0,1)); p=k.P[-3:]
        for q in k.P[-2:]: q['f']=q['f'][:,::-1]
        fl=[((-w,h,-d),(w,h,-d),(0,.20,-.62)),((-w,h,d),(w,h,d),(0,-.18,.60)),((-w,h,-d),(-w,h,d),(-.42,.36,0)),((w,h,-d),(w,h,d),(.50,-.10,0))]
        for a,b,o in fl:
            a,b,o=map(np.array,(a,b,o)); a=a*[.97,1,.97]; b=b*[.97,1,.97]; V=np.array([a,b,(a+b)/2+(b-a)*.44+o*.5,(a+b)/2-(b-a)*.44+o*.5+[0,.02,0],(a+b)/2+(b-a)*.42+o,(a+b)/2-(b-a)*.42+o]); F=np.array([(0,1,2),(0,2,3),(3,2,4),(3,4,5)]); nn=np.cross(V[1]-V[0],V[2]-V[0]); nn/=np.linalg.norm(nn); k.add(V+nn*.012,F,'card'); k.add(V-nn*.012,F[:,::-1],'card')
        rg=np.random.default_rng(3); k.sdf(lambda p:np.maximum(rbox(p,(0,h-.45,0),(w-.07,.25,d-.07),.05)+.10*fbm(p,2.4,4)+.05*np.abs(noise(p,6.)),p[...,1]-h+.10),(-w,h-.8,-d),(w,h,d),.05,380,'paper',.4)
    else:
        for s in (-1,1): j=len(k.P); k.bar((-w+.01,h-.002,min(0,s*d)+.008*(s>0)),(w-.01,h+.022,max(0,s*d)-.008*(s<0)-.01),'card',.008,1); k.move(j,rot('x',s*-2.2),(0,0,0),(0,h,s*d))
        k.box((-w-.004,h+.030,-.09),(w+.004,h+.036,.09),'tape')
        for s in (-1,1): a,b=sorted((s*(w-.012),s*(w+.006))); k.box((a,h-.36,-.09),(b,h+.034,.09),'tape')
    lab=lambda P,N,A,ao:(np.where((((np.abs((P[:,1]*14)%1-.5)<.13)&(np.abs(P[:,0]-.1)<.22))[:,None]),srgb('241d17'),srgb('b3a582'))*(.4+.6*ao[:,None]),0*ao,np.full(len(P),.8)); k.box((-.22,.62,-d-.040),(.42,1.02,-d-.034),'label')
    return {name:bake(k.P,512,dict(card=card_,tape=tape_,label=lab,**({'in':card_},{'in':dull('241a10')})[0],paper=dull('8d8267',.95,.25)),name,extra=ground(),ao_dist=.35)}
def crate():   # 2.4 x 1.9 x 2.2
    k=R(); w,h,d=1.2,1.9,1.1; r=np.random.default_rng(2)
    k.box((-w+.10,.08,-d+.10),(w-.10,h-.06,d-.10),'dark')
    for i in range(4):
        y0,y1=.04+i*.465,.04+i*.465+.43
        for s in (-1,1): g=r.uniform(-.01,.01); k.bar((-w+.05,y0,s*(d-.075)-.035),(w-.05,y1+g,s*(d-.075)+.035),'h',.012,1); k.bar((s*(w-.075)-.035,y0,-d+.11),(s*(w-.075)+.035,y1+g,d-.11),'z',.012,1)
    for i in range(5): x=-w+.06+i*.46; k.bar((x,h-.08,-d+.02),(x+.43,h-.015+r.uniform(0,.015),d-.02),'z',.012,1)
    for s in (-1,1):
        for x in (-w+.13,w-.13): k.bar((x-.13,0,s*(d-.02)-.035),(x+.13,h-.02,s*(d-.02)+.035),'v',.014,1)
        for z in (-d+.24,d-.24): k.bar((s*(w-.02)-.035,0,z-.12),(s*(w-.02)+.035,h-.02,z+.12),'v',.014,1)
        for x in (-w+.13,w-.13):
            for y in (.15,.35,.65,.85,1.1,1.3,1.55,1.75): k.rev((x+.05*(1 if int(y*20)%2 else -1),y,s*(d+.014)),(0,0,s),[(0,.018),(.006,.015),(.008,0)],5,'nail')
    q=dict(lo='2a1d12',hi='684d31',wear='8f7a5b',gloss=.85,dust=.6); return {'Crate':bake(k.P,1024,dict(v=wood(**q),h=wood(**q,ax=0),z=wood(**q,ax=2),dark=dull('0b0806'),nail=rusty('3a3530',.1)),'Crate',extra=ground(),ao_dist=.35)}
def bucket():
    k=R(); k.rev((0,0,0),(0,1,0),[(0,0),(0,.40),(.03,.43),(.06,.43),(.10,.415),(.55,.49),(1.02,.565),(1.05,.60),(1.09,.60),(1.10,.565),(1.05,.545),(.96,.535),(.12,.40),(.12,0)],28,'zinc'); 
    for s in (-1,1): k.bar((s*.57-.03,.88,-.07),(s*.57+.05*s+.03,1.06,.07),'zinc',.02)
    a=np.linspace(0,PI,13); k.tube([(.60*np.cos(t),.97+.10*np.sin(t),-.56*np.sin(t)) for t in a],.018,5,'zinc'); k.rev((0,.93,0),(0,1,0),[(0,.53),(.002,0)],24,'water')
    # the mop leans in it
    a,b=np.array([.10,.55,.05]),np.array([.62,5.9,.80]); k.tube([a,b],[.062,.055],8,'wood'); k.tube([b-(b-a)*.004,b+(b-a)*.003],[.05,.03],8,'wood')
    r=np.random.default_rng(1); c=a+(b-a)*.12
    k.bar(c-[.16,.05,.06],c+[.16,.06,.06],'zinc',.03)
    for i in range(34): t=2*PI*i/34; q=np.array([np.cos(t),0,np.sin(t)]); e=r.uniform(.8,1.1); k.tube([c+q*[.12,0,.05],c+q*[.22,0,.18]*e+[0,-.08,0],c*[.6,1,.6]+q*[.27,0,.27]*e+[0,-.26-.1*r.random(),0],c*[.3,0,.3]+q*[.29,0,.29]*e+[0,.45+.1*r.random(),0]],[.035,.045,.045,.030],5,'string')
    water=lambda P,N,A,ao:(np.tile(srgb('2a2519'),(len(P),1)),0*ao,np.full(len(P),.08)); return {'MopBucket':bake(k.P,512,dict(zinc=rusty('6f7371',-.10,.45),water=water,wood=wood('4a3320','8a6a45',gloss=.7),string=dull('8a7f69',.98,.35)),'MopBucket',extra=ground(),ao_dist=.35)}
# ---------- office desk, 8 x 3.3 x 3.4: two banks of drawers
def desk_():
    k=R(); H=3.3; w,d=4.0,1.7
    k.slab(w-.03,d-.03,[(H-.30,-.10),(H-.27,-.05),(H-.24,-.02),(H-.21,-.05),(H-.17,-.03),(H-.13,.0),(H-.05,.03),(H-.015,.015),(H,-.03)],'t',.10,4)
    q=rrect(w-.42,d-.38,.10,3); 
    for s in (-1,1):
        x0,x1=sorted((s*(w-.12),s*(w-2.15))); k.bar((x0,.16,-d+.20),(x1,H-.28,d-.10),'v',.02); k.bar((x0-.03,0,-d+.17),(x1+.03,.20,d-.07),'h',.03)
        ys=[.30,1.22,2.06,H-.36]
        for i in range(3): a,b=ys[i]+.02,ys[i+1]-.02; panel(k,x0+.12,x1-.12,a,b,-d+.20,'v','h',.11,.07); cup(k,(x0+x1)/2,(a+b)/2-.12,-d+.14,.17)
        for z in (-.70,.55):   # sunk panels at the ends
            zz=[z-.46,z+.46]; a,b=.5,H-.6; p=[(zz[0],a),(zz[1],a),(zz[1],b),(zz[0],b),(zz[0],a)]; k.tube([(s*(w-.115),y,z_) for z_,y in p],.028,5,'v',False)
    k.bar((-w+2.1,H-.75,-d+.24),(w-2.1,H-.30,-d+.32),'h',.02); panel(k,-w+2.25,w-2.25,H-.72,H-.33,-d+.26,'v','h',.08,.05,False); 
    for x in (-.9,.9): knob(k,x,H-.525,-d+.22)
    k.box((-w+2.1,.7,d-.30),(w-2.1,H-.3,d-.22),'h')
    base=wood(**OAK,ax=0,dust=.2,gloss=.34,worn=lambda P,N:.6*(np.maximum(np.abs(P[:,0])-w+.07,np.abs(P[:,2])-d+.07)>0)+.35*np.clip(fbm(P+3,1.1,4)*2,0,1))
    def topm(P,N,A,ao):   # a leather writing surface let into the wood, with a gold line
        c,h,r=base(P,N,A,ao); e=np.maximum(np.abs(P[:,0])-(w-.40),np.abs(P[:,2])-(d-.36)); up=N[:,1]>.8; on=up&(e<0); l,lh,lr=leather('1f2b20')(P,N,A,ao); w_=np.clip(fbm(P+5,.9,4)*2.4+.1,0,1); l=l*(1+.35*w_)[:,None]; c=np.where(on[:,None],l,c); g=up&(np.abs(e+.10)<.012)&(fbm(P,8.,3)>-.25); c=np.where(g[:,None],srgb('8a6a34'),c); return c,np.where(on,lh*.6-.004,h),np.where(on,lr,r)
    hw=lambda P,N:.35*np.clip(1-P[:,1]/.6,0,1); return {'OfficeDesk':bake(k.P,1024,dict(v=wood(**OAK,worn=hw),h=wood(**OAK,ax=0,worn=hw),t=topm,brass=old_brass('8a6a34','33271a'),card=dull('a39674',.85)),'OfficeDesk',extra=ground(),ao_dist=.5)}
def cabA():   # 3.2 x 6.2 x 2.2, two doors over a drawer
    k=R(); w,d=1.6,1.1; k.slab(w-.03,d-.03,[(0,.0),(.02,.03),(.24,.03),(.28,-.01),(.30,-.05)],'h',.04); k.bar((-w+.06,.26,-d+.10),(w-.06,5.95,d),'v',.02)
    k.slab(w-.05,d-.05,[(5.86,-.05),(5.90,.0),(5.95,.01),(5.99,-.02),(6.05,.03),(6.10,.05),(6.17,.05),(6.20,.0)],'h',.05)
    panel(k,-w+.14,w-.14,.38,1.20,-d+.10,'v','h',.16,.08); [cup(k,x,.68,-d+.03,.16) for x in (-.65,.65)]
    for s in (-1,1):
        a,b=sorted((s*.015,s*(w-.14))); panel(k,a,b,1.30,3.24,-d+.10,'v','h',.18,.08); panel(k,a,b,3.235,5.78,-d+.10,'v','h',.18,.08); knob(k,s*.12,3.35,-d+.02,s=1.2)
        for y in (1.7,5.2): k.tube([(s*(w-.13),y,-d+.03),(s*(w-.13),y+.24,-d+.03)],.026,6,'brass')
        for z in (-.45,.50):
            for y0,y1 in ((.7,2.9),(3.15,5.6)): p=[(z-.36,y0),(z+.36,y0),(z+.36,y1),(z-.36,y1),(z-.36,y0)]; k.tube([(s*(w-.055),y,q) for q,y in p],.028,5,'v',False)
    return {'OfficeCupboard':bake(k.P,1024,dict(v=wood(**OAK,worn=lambda P,N:.8*np.exp(-((P[:,0]/.4)**2+((P[:,1]-3.3)/.6)**2))*(P[:,2]<0)),h=wood(**OAK,ax=0),brass=old_brass('8a6a34','33271a'),card=dull('a39674',.85)),'OfficeCupboard',extra=ground(),ao_dist=.5)}
def cabB():   # 2.8 x 4.4 x 2.2, a wooden filing cabinet
    k=R(); w,d=1.4,1.1; k.slab(w-.03,d-.03,[(0,0),(.02,.03),(.22,.03),(.26,-.01),(.28,-.05)],'h',.04); k.bar((-w+.06,.24,-d+.12),(w-.06,4.22,d),'v',.02); k.slab(w-.04,d-.04,[(4.14,-.05),(4.18,.0),(4.22,-.01),(4.26,.03),(4.33,.04),(4.38,.03),(4.40,-.01)],'t',.06)
    for i in range(3): a=.36+i*1.265; panel(k,-w+.13,w-.13,a,a+1.20,-d+.12,'v','h',.15,.09) if i!=1 else (j:=len(k.P),panel(k,-w+.13,w-.13,a,a+1.20,-d+.12,'v','h',.15,.09),k.box((-w+.18,a+.05,-d+.1),(w-.18,a+1.05,-d+.5),'dark'),cup(k,0,a+.48,-d+.03,.22),k.move(j,None,(0,0,-.14))); 
    for i in (0,2): cup(k,0,.36+i*1.265+.48,-d+.03,.22)
    for s in (-1,1): p=[(-.80,.55),(.85,.55),(.85,3.95),(-.80,3.95),(-.80,.55)]; k.tube([(s*(w-.055),y,q) for q,y in p],.030,5,'v',False)
    return {'FileCabinet':bake(k.P,1024,dict(v=wood(**OAK),h=wood(**OAK,ax=0),t=wood(**OAK,ax=0,worn=lambda P,N:.4*np.clip(fbm(P,1.4,4)*2,0,1)),brass=old_brass('8a6a34','33271a'),card=dull('a39674',.85),dark=dull('120b07')),'FileCabinet',extra=ground(),ao_dist=.45)}
# ---------- desk telephone, handset hanging off the cabinet by its cord. y=0 under it
def deskphone():
    import phone as T; k=R(); a=math.radians(12+180); c,s=math.cos(a),math.sin(a)
    def loc(p): q=np.array(p,float)-[7.7,-15.6,988.8]; return np.array([c*q[0]-s*q[2],q[1],s*q[0]+c*q[2]])
    for x in (-.40,.40):
        for z in (-.34,.32): k.rev((x,0,z),(0,1,0),[(0,.05),(.05,.06),(.08,.04)],8,'dark')
    def f(p):
        t=np.clip((p[...,1]-.05)/.55,0,1); q=p.copy(); q[...,0]=p[...,0]/(1-.34*t); q[...,2]=(p[...,2]-.10*t)/(1-.42*t); return smin(rbox(q,(0,.26,0),(.50,.21,.45),.11),rbox(p,(0,.62,.12),(.25,.10,.13),.06),.12)*.72
    k.sdf(f,(-.6,-.02,-.55),(.6,.80,.55),.026,1500,'bake',.5)
    for sg in (-1,1):   # the cradle
        x=sg*.24; k.tube([(x,.62,.12),(x,.80,.12)],.035,8,'brass'); 
        for z in (-.10,.34): k.tube([(x,.79,.12),(x,.80,z),(x,.89,z+(.03 if z>0 else -.03))],[.035,.035,.030],7,'brass')
    k.tube([(-.24,.79,.12),(.24,.79,.12)],.030,7,'brass')
    Rm=rot('x',-32+90-58+0); ax=np.array([0,np.sin(math.radians(36)),-np.cos(math.radians(36))]); C=np.array([0,.335,-.335]); up=np.array([0,np.cos(math.radians(36)),np.sin(math.radians(36))]); rt=np.array([1.,0,0])
    k.rev(C-ax*.04,ax,[(-.03,.30),(.04,.33),(.055,.32),(.06,.30),(.06,0)],28,'bake'); k.rev(C+ax*.022,ax,[(0,.29),(.006,.285),(.007,0)],28,'card')
    def wh(p):
        q=p-C; z=q@ax; x=q@rt; y=q@up; r=np.hypot(x,y); d=np.maximum(np.maximum(r-.262,-9),np.abs(z-.050)-.012)
        for i in range(10): an=np.radians(-52+i*30.5); d=np.maximum(d,.037-np.hypot(x-.192*np.cos(an),y-.192*np.sin(an)))
        return d
    k.sdf(wh,C-.32,C+.32,.0125,900,'brass',.35); k.rev(C+ax*.062,ax,[(0,.085),(.006,.08),(.007,0)],16,'card')
    # handset
    e0,e1=loc((8.76,-17.1,989.69)),loc((8.84,-18.0,989.65)); m=(e0+e1)/2; X=(e1-e0)/np.linalg.norm(e1-e0); back=loc((8.76,-17.5,989.0))-m; back-=X*(back@X); back/=np.linalg.norm(back); Z=np.cross(X,back); M=np.stack([X,back,Z],1)
    h=T.handset(); 
    for p in h.P: k.add((p['v']*1.0)@M.T+m,p['f'],{'bake':'bake','dark':'dark'}[p['mat']])
    pts=[loc(q) for q in ((8.15,-15.45,988.95),(8.45,-15.50,989.25),(8.75,-15.72,989.50),(8.80,-16.2,989.58),(8.70,-16.7,989.56),(8.76,-16.98,989.62))]; k.tube(T.coil(T.bez(pts,80),.045,26,8,.016),.016,5,'cord')
    def card(P,N,A,ao):
        q=P-C; x=q@rt; y=q@up; r=np.hypot(x,y); col=srgb('b9aa86')*(1+.12*fbm(P,5.,4))[:,None]; return col*(.35+.65*ao[:,None]),0*r,np.full(len(P),.7)
    return {'DeskPhone':bake(k.P,1024,dict(bake=T.bake_,brass=old_brass('9a7a40','33301f'),card=card,dark=dull('0c0b0a'),cord=dull('17130f',.82,.2,.001)),'DeskPhone',ao_dist=.25)}
def rackkey():   # hangs from a hook at the origin; the board is at z +.10
    k=R(); k.tube([(0,.02,.12),(0,.02,.0),(0,-.03,-.05),(0,.03,-.08)],.014,6,'brass'); k.ring((0,-.10,-.02),(0,0,1),.075,.017,18,7,'brass'); k.tube([(0,-.17,-.02),(0,-.60,-.02)],.022,7,'brass'); k.rev((0,-.21,-.02),(0,1,0),[(-.03,.022),(-.02,.036),(.02,.036),(.03,.022)],10,'brass')
    k.bar((0,-.60,-.030),(.12,-.49,-.008),'brass',.006,1); k.bar((.08,-.545,-.032),(.13,-.52,-.006),'brass',.004,1)
    j=len(k.P); k.bar((-.085,-.52,.015),(.085,-.13,.045),'fob',.012); k.tube([(0,-.10,.0),(0,-.16,.030)],.008,4,'dark'); k.move(j,rot('z',-9),(-.05,0,0),(0,-.1,0)); 
    return {'RackKey':bake(k.P,256,dict(brass=old_brass('a07c3e','3a2a18'),fob=leather('5a1c16'),dark=dull('17110c')),'RackKey',ao_dist=.1)}
def framed(w,h,name,m,d=.28,t=.24):
    k=R(); frame(k,w,h,'f',d,t)
    mm=dict(gilt=old_brass('8f7038','3c2c18'),wood=wood(**OAK,ax=1)); return {name:bake(k.P,512,dict(f=mm[m]),name,ao_dist=.2)}
# ---------- console table 5 x 2.83 x 1.9, and the open guest book
def console():
    k=R(); w,d=2.5,.95; H=2.83; k.slab(w-.02,d-.02,[(H-.17,-.08),(H-.15,-.03),(H-.12,-.01),(H-.09,-.03),(H-.05,.0),(H-.02,.0),(H,-.04)],'h',.10,4)
    k.bar((-w+.22,H-.62,-d+.16),(w-.22,H-.16,-d+.24),'h',.02); k.bar((-w+.22,H-.62,d-.24),(w-.22,H-.16,d-.16),'h',.02)
    for s in (-1,1): k.bar((s*(w-.20)-.04,H-.62,-d+.2),(s*(w-.20)+.04,H-.16,d-.2),'z',.02)
    for x0,x1 in ((-1.95,-.10),(.10,1.95)): panel(k,x0,x1,H-.58,H-.20,-d+.17,'v','h',.07,.04,False); knob(k,(x0+x1)/2,H-.39,-d+.14)
    for x in (-1,1):
        for z in (-1,1): c=(x*(w-.24),0,z*(d-.20)); k.bar((c[0]-.12,H-.68,c[2]-.12),(c[0]+.12,H-.15,c[2]+.12),'v',.02); k.rev(c,(0,1,0),[(0,0),(0,.06),(.03,.09),(.08,.10),(.13,.085),(.16,.055),(.19,.055),(.22,.08),(.26,.08),(.30,.06),(.9,.075),(1.55,.105),(1.75,.09),(1.80,.06),(1.84,.06),(1.88,.10),(1.94,.11),(2.0,.09),(2.04,.065),(2.08,.10),(2.15,.11)],14,'v')
    k.slab(w-.30,d-.26,[(.42,-.02),(.44,0),(.50,0),(.52,-.02)],'h',.05)
    return {'ConsoleTable':bake(k.P,1024,dict(v=wood(**OAK),h=wood(**OAK,ax=0,worn=lambda P,N:.4*np.clip(fbm(P,1.4,4)*2,0,1)*(N[:,1]>.5)),z=wood(**OAK,ax=2),brass=old_brass('8a6a34','33271a')),'ConsoleTable',extra=ground(),ao_dist=.5)}
def openbook():   # 2 x .2 x 1.4, y 0 is the underside of the cover
    k=R(); k.bar((-1.02,0,-.72),(1.02,.04,.72),'cover',.018); k.tube([(0,.02,-.72),(0,.02,.72)],.05,8,'cover')
    for s in (-1,1):
        n=12; xs=np.linspace(0,1,n); top=.045+.095*np.minimum(1,np.sin(np.clip(xs*2.6,0,PI/2)))-.030*xs**3; o=np.vstack([np.c_[xs*.96,top],np.c_[xs[::-1]*.96,np.full(n,.038)]]); o[:,0]*=s; k.loft([np.c_[o,np.full(len(o),z)] for z in (-.66,.66)],'page')
    k.swept([(.03,.12,-.66),(.05,.145,0),(.03,.12,.70),(.02,.02,.80),(.02,-.10,.82)],rrect(.022,.004,.002,1),'ribbon',(0,1,0))
    def page(P,N,A,ao): e=np.abs(N[:,1])<.6; g=fbm(P,2.4,5); c=srgb('b5a581')*(1+.09*g)[:,None]; c=c*(1-.25*(e&(np.sin(P[:,1]*420)>0)))[:,None]; ed=np.clip((np.abs(P[:,2])-.50)*3,0,1)*np.clip(.5+fbm(P+4,3.,4)*1.6,0,1); c=c+(srgb('6f5533')-c)*(.5*ed)[:,None]; return c*(.35+.65*ao[:,None]),.0006*noise(P,30.),np.full(len(P),.92)
    return {'OpenBook':bake(k.P,512,dict(cover=leather('3a1410'),page=page,ribbon=dull('5c1512',.7)),'OpenBook',ao_dist=.2)}
# ---------- screen in a case: 2.58 x 2.08, its glass is at z 0
def crt():
    k=R(); w,h=1.27,1.02; ow,oh=1.075,.815
    ring=lambda a,b,r,z,n=5:np.c_[rrect(a,b,r,n),np.full(4*(n+1),z)]
    k.loft([ring(w-.10,h-.10,.10,.62),ring(w-.02,h-.02,.10,.50),ring(w,h,.10,.10),ring(w,h,.10,-.06),ring(w-.03,h-.03,.10,-.11),ring(w-.09,h-.09,.12,-.13),ring(ow+.05,oh+.05,.16,-.105),ring(ow,oh,.16,-.03),ring(ow-.02,oh-.02,.16,.02)],'case',(1,0))
    for i in range(3): k.rev((w-.22-.13*i,-h+.085,-.115),(0,0,-1),[(0,.030),(.03,.028),(.04,.02),(.04,0)],10,'knob')
    k.rev((-w+.18,-h+.085,-.12),(0,0,-1),[(0,.018),(.01,.015),(.012,0)],8,'led')
    for i in range(6): k.box((-w+.10,.30-.12*i,.20),(-w+.002-.006,.34-.12*i,.45),'knob')
    return {'Monitor':bake(k.P,512,dict(case=dull('24211c',.55,.25,.002,40.),knob=dull('0f0e0d',.4),led=dull('5c0f0a',.3)),'Monitor',ao_dist=.2)}
# ---------- cast iron radiator, 3.6 x 2.25
def radiator():
    k=R()
    def sec(p):
        x,y,z=p[...,0],p[...,1],p[...,2]; o=np.full(x.shape,9.)
        for zz in (-.105,.105): o=smin(o,cap(p,(0,.36,zz),(0,2.05,zz),.078,.078)*1.0,.03)
        for yy in (.32,2.08): o=smin(o,ell(p,(0,yy,0),(.155,.15,.215)),.05)
        return o
    v,f=mesh(sec,(-.20,.12,-.26),(.20,2.28,.26),.030,430,.5)
    for i in range(9): k.add(v+[-1.68+.42*i,0,0],f,'iron')
    for y in (.32,2.08): k.tube([(-1.75,y,0),(1.75,y,0)],.075,9,'iron')
    for x in (-1.68,1.68):
        for z in (-.12,.12): k.tube([(x,.30,z),(x,.10,z*1.25),(x,.0,z*1.4)],[.075,.05,.075],7,'iron')
    k.tube([(1.72,.32,0),(1.98,.32,0),(2.02,.26,0),(2.02,-.03,0)],.05,8,'pipe'); k.rev((1.92,.32,0),(0,1,0),[(-.08,.07),(.06,.08),(.10,.05),(.18,.04),(.19,.11),(.24,.12),(.28,.10),(.29,0)],12,'brass')
    return {'Radiator':bake(k.P,1024,dict(iron=enamel('857a62','3d2415',.02),pipe=rusty('6a5a42'),brass=old_brass('8a6a34','33271a')),'Radiator',extra=ground(),ao_dist=.35)}
# ---------- toilet: the middle of the bowl at 0,0; the wall at z +2. and a basin on a foot, wall at z +.9
def ovals(k,rows,m,n=28,cap_=(1,1),flip=False): k.loft([np.array([(rx*np.cos(t),y,cz+(rf if np.sin(t)<0 else rb)*np.sin(t)) for t in np.linspace(0,2*PI,n,endpoint=False)]) for y,rx,rf,rb,cz in rows],m,cap_,flip)
def toilet():
    k=R(); ovals(k,[(0,.46,.52,.62,.12),(.05,.47,.53,.63,.12),(.10,.42,.47,.58,.12),(.35,.36,.38,.55,.14),(.62,.42,.48,.58,.10),(.95,.62,.72,.66,.04),(1.18,.72,.86,.70,.02),(1.32,.755,.90,.72,.02),(1.42,.76,.905,.72,.02),(1.45,.73,.88,.70,.02)],'white')
    k.bar((-.42,.30,.45),(.42,1.38,1.35),'white',.12,3)
    ovals(k,[(1.45,.74,.90,.72,.02),(1.47,.77,.93,.74,.02),(1.53,.77,.93,.74,.02),(1.55,.75,.91,.73,.02)],'wood'); ovals(k,[(1.555,.74,.90,.73,.02),(1.565,.76,.92,.75,.02),(1.61,.76,.92,.75,.02),(1.64,.70,.86,.70,.02),(1.65,.4,.5,.4,.02)],'wood')
    for s in (-1,1): k.rev((s*.30,1.56,.78),(s,0,0),[(-.08,.04),(.08,.04)],8,'brass')
    k.slab(.86,.42,[(1.40,-.10),(1.44,-.03),(1.60,-.01),(2.90,.0),(2.93,-.03)],'white',.12,4,at=(0,0,1.45)); k.slab(.86,.42,[(2.92,-.0),(2.94,.045),(3.02,.05),(3.06,.03),(3.09,-.06)],'white',.13,4,at=(0,0,1.45))
    k.rev((-.62,2.72,1.04),(0,0,-1),[(0,.06),(.03,.06),(.05,.03),(.08,.03)],10,'brass'); k.tube([(-.62,2.72,.97),(-.40,2.69,.95),(-.32,2.68,.95)],[.028,.030,.038],7,'brass'); k.tube([(.62,1.44,1.6),(.62,.6,1.75),(.62,.0,1.8)],.04,7,'brass')
    st=lambda P,N:(np.clip(1-P[:,1]/.4,0,1)*.45+.6*np.clip((fbm(P*np.array([3,.5,3.]),1.5,5)-.12)*4,0,1),'5a4326'); return {'Toilet':bake(k.P,1024,dict(white=enamel('b5ad99','4a3a2a',-.08,st),wood=wood(**OAK,ax=0),brass=old_brass('7d6234','2f2618')),'Toilet',extra=ground(),ao_dist=.45)}
def basin(name='Basin',rust=False):   # top at 3.15, 2.6 wide, 1.6 deep
    k=R(); ovals(k,[(0,.52,.42,.42,.25),(.05,.54,.44,.44,.25),(.12,.46,.37,.38,.25),(.5,.33,.27,.32,.25),(1.6,.30,.25,.30,.25),(2.2,.36,.30,.34,.22),(2.45,.48,.40,.40,.20)],'white',24)
    def f(p):
        x,y,z=p[...,0],p[...,1],p[...,2]; b=rbox(p,(0,2.86,.0),(1.30,.27,.80),.17); u=ell(p,(0,2.62,-.0),(1.08,.42,.66)); o=smin(b,u,.12); o=np.maximum(o,-ell(p,(0,3.20,-.14),(.96,.56,.50))); return np.maximum(o,-rbox(p,(0,3.17,.63),(1.02,.035,.10),.03))
    k.sdf(f,(-1.4,2.1,-.92),(1.4,3.6,.90),.045,1700,'white',.6); k.bar((-1.28,3.08,.62),(1.28,3.42,.80),'white',.05,3)
    if not rust: 
        for s in (-1,1): c=np.array([s*.62,3.13,.50]); k.rev(c,(0,1,0),[(0,.09),(.03,.085),(.06,.05),(.20,.05),(.24,.07),(.30,.05),(.31,0)],10,'brass'); k.tube([c+[-.12,.27,0],c+[.12,.27,0]],.022,6,'brass'); k.tube([c+[0,.27,-.12],c+[0,.27,.12]],.022,6,'brass'); k.tube([c+[0,.15,0],c+[-s*.06,.17,-.18],c+[-s*.10,.08,-.30]],[.045,.04,.035],7,'brass')
    else: tap(k,0,3.13,.55,.62,.42)
    k.rev((0,2.66,-.14),(0,1,0),[(0,.085),(.014,.08),(.016,.05),(.0,.045),(.0,0)],12,'brass'); k.tube([(0,2.2,.25),(0,1.9,.5),(0,1.9,.85)],.06,7,'brass')
    st=lambda P,N:((.60 if rust else .55)*np.clip((fbm(P*np.array([5,.35,5.]),1.5,5)-(.08 if rust else .14))*3,0,1)+.7*np.exp(-(P[:,0]/.10)**2)*(P[:,2]<.3)*(P[:,1]>2.65)*(np.abs(P[:,2]+.1)<.45),'5c3c1e'); return {name:bake(k.P,1024,dict(white=enamel('b5ad99' if not rust else '87806f','40291a' if not rust else '33241a',-.06 if not rust else .03,st),brass=old_brass('7d6234','2f2618') if not rust else rusty('4a463c',.08)),name,extra=ground(),ao_dist=.45)}
KK=dict(StaffCounter=lambda:counter(11.8,2.0,7,.3,'StaffCounter'),Trolley=trolley,SuitcaseA=lambda:suitcase(2.8,1.9,.8,'SuitcaseA','5a3318'),SuitcaseB=lambda:suitcase(2.1,1.45,.65,'SuitcaseB','33201a'),BoilerTank=lambda:tank(1.3,5.,'BoilerTank'),WaterTank=lambda:tank(2.7,7.2,'WaterTank',True),Gauge=gauge,HandWheel=handwheel,ElecCabinet=eleccab,Breaker=breaker,StoreShelf=shelf,BoxShut=lambda:cbox('BoxShut'),BoxOpen=lambda:cbox('BoxOpen',True),Crate=crate,MopBucket=bucket,OfficeDesk=desk_,OfficeCupboard=cabA,FileCabinet=cabB,DeskPhone=deskphone,RackKey=rackkey,FrameTall=lambda:framed(4.6,5.35,'FrameTall','gilt'),FrameKeys=lambda:framed(4.32,3.24,'FrameKeys','wood'),FrameMirror=lambda:framed(2.5,3.1,'FrameMirror','wood',.2,.2),ConsoleTable=console,OpenBook=openbook,Monitor=crt,Radiator=radiator,Toilet=toilet,Basin=basin)
CAM=dict(StaffCounter=[((5,5.2,-8),(0,1.6,0)),((2.2,5.4,-2.8),(.3,2.9,0))],Trolley=[((5.2,5.2,-8),(0,3.1,0))],SuitcaseA=[((2.2,1.7,-3.4),(0,0,0))],SuitcaseB=[((-1.8,1.4,-2.8),(0,0,0))],BoilerTank=[((3,4.6,-8),(0,2.5,0))],WaterTank=[((5,7,-14),(0,3.6,0))],Gauge=[((.6,.5,-1.6),(0,0,-.1))],HandWheel=[((1.8,1.,-3.4),(0,0,0))],ElecCabinet=[((5,5.5,-9.5),(0,3.5,0))],Breaker=[((.6,.4,-1.1),(0,0,0))],StoreShelf=[((6,6.5,-11.5),(0,3.5,0))],BoxShut=[((2,2.6,-3.2),(0,.7,0))],BoxOpen=[((1.6,3.6,-3.0),(0,.9,0))],Crate=[((3,3.6,-4.6),(0,.9,0))],MopBucket=[((2.4,4.4,-6.4),(.2,2.4,0)),((1,2.2,-2.2),(0,.7,0))],OfficeDesk=[((5.4,6,-8.5),(0,1.6,0))],OfficeCupboard=[((3.6,5.2,-8),(0,3.1,0))],FileCabinet=[((3.2,4.6,-6.4),(0,2.1,0))],DeskPhone=[((1.2,1.6,-2.6),(-.1,.1,0)),((-4.2,.6,-3.4),(-.6,-1.1,0))],RackKey=[((.4,.0,-1.3),(0,-.3,0))],FrameTall=[((2.4,4,-8.6),(0,2.7,0))],FrameKeys=[((1.6,2.4,-6),(0,1.6,0))],FrameMirror=[((1.4,2.2,-5),(0,1.5,0))],ConsoleTable=[((3.6,4.4,-6),(0,1.4,0))],OpenBook=[((.8,2.2,-2.0),(0,0,0))],Monitor=[((1.6,1.0,-4),(0,0,0))],Radiator=[((2.4,2.4,-4.6),(0,1.1,0))],Toilet=[((3,3.8,-4.6),(0,1.4,.5))],Basin=[((2.4,5.4,-4.2),(0,2.3,0))])
def main(KK,CAM,O):
    import os,traceback; os.makedirs(O,exist_ok=True); os.makedirs('/tmp/rp',exist_ok=True)
    for n in sys.argv[1].split(','):
        try: d=KK[n](); glb(d,O+n+'.glb',90); print('##',n,{q:len(x['f']) for q,x in d.items()},flush=True); render(O+n+'.glb',CAM[n],f'/tmp/rp/{n}.png',res=(520,520),power=1.35)
        except Exception: print('!!',n); traceback.print_exc()
if __name__=='__main__': main(KK,CAM,'/mnt/user-data/outputs/hotel/')
