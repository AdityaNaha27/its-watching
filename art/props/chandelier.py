"""Reception's chandelier and the plaster rose it hangs from. y 0 is the plaster, everything hangs below it. Middle at x 0, z 0."""
import sys; from ceiling import *
ARMS,R_=8,2.45
def bez(P,n):
    P=[np.array(p,float) for p in P]; t=np.linspace(0,1,n)[:,None]; o=[]
    for i in range(0,len(P)-1,3): a,b,c,d=P[i:i+4]; q=(1-t)**3*a+3*t*(1-t)**2*b+3*t*t*(1-t)*c+t**3*d; o.append(q if not o else q[1:])
    return np.vstack(o)
def way(i,n=ARMS,o=0): a=2*np.pi*(i+o)/n; return np.array([np.cos(a),0,np.sin(a)])
UP=np.array([0,1.,0]); PAN=-4.72   # where the candles' pans are
def chandelier():
    k=R(); w=R(); g=R(); rng=np.random.default_rng(11)
    rv=lambda y,prof,n=20,m='brass':k.rev((0,y,0),(0,1,0),prof,n,m)
    # cup at the ceiling, hook, chain
    rv(-.42,[(0,.02),(.02,.10),(.05,.13),(.09,.11),(.12,.16),(.18,.30),(.27,.40),(.33,.42),(.36,.40),(.38,.44),(.42,.45)],28)
    n=11; top,bot=-.44,-2.66; st=(top-bot)/n
    for i in range(n):
        y=top-st*(i+.5); turn=i%2; h=st*.66; r=.055; u=np.array([1,0,0]) if turn else np.array([0,0,1.]); P=[]
        for t in np.linspace(0,2*np.pi,15)[:-1]: P.append(u*r*np.sign(np.cos(t))*abs(np.cos(t))**.7+UP*(y+h*np.sin(t)))
        P.append(P[0]); k.tube(P,.020,5,'brass',False)
    # the turned middle
    rv(-5.95,[(0,.001),(.02,.05),(.07,.08),(.12,.06),(.15,.035),(.18,.05),(.21,.13),(.29,.27),(.42,.36),(.55,.34),(.64,.22),(.69,.13),(.72,.12),(.74,.20),(.78,.235),(.84,.235),(.88,.20),(.90,.12),(1.0,.085),(1.12,.10),(1.26,.17),(1.44,.255),(1.62,.265),(1.78,.20),(1.90,.11),(1.98,.085),(2.02,.14),(2.07,.16),(2.12,.13),(2.16,.075),(2.45,.060),(2.62,.065),(2.66,.14),(2.70,.20),(2.76,.22),(2.82,.17),(2.86,.09),(2.95,.07),(3.02,.10),(3.08,.10),(3.14,.06),(3.28,.05),(3.31,0)],26)
    for i in range(12):   # ribs on the two bulbs
        d=way(i,12); k.tube([d*.20+UP*-5.70,d*.335+UP*-5.60,d*.375+UP*-5.50,d*.35+UP*-5.38,d*.20+UP*-5.28],[.012,.03,.034,.028,.010],5,'brass')
        k.tube([d*.11+UP*-4.80,d*.19+UP*-4.66,d*.275+UP*-4.45,d*.275+UP*-4.33,d*.17+UP*-4.12],[.010,.022,.026,.022,.008],5,'brass')
    pans=[]
    for i in range(ARMS):
        d=way(i,ARMS,.5); q=lambda r,y:d*r+UP*y
        arm=bez([q(.20,-5.12),q(.55,-5.02),q(.72,-5.62),q(1.22,-5.66),q(1.75,-5.70),q(R_+.14,-5.55),q(R_,PAN-.10)],11); k.tube(arm,np.interp(np.linspace(0,1,len(arm)),[0,.2,.55,1],[.060,.050,.046,.040]),8,'brass')
        # scrolls above and below, and a leaf where they meet
        def curl(c,r0,a0,turns,s=1,rad=.030):
            t=np.linspace(0,1,15); P=[q(c[0]+r0*(1-.80*x)*np.cos(a0+s*turns*2*np.pi*x),c[1]+r0*(1-.80*x)*np.sin(a0+s*turns*2*np.pi*x)) for x in t]; k.tube(P,rad*(1-.35*t),5,'brass')
        curl((1.05,-5.30),.34,-PI/2,1.15,-1); curl((1.72,-5.30),.27,-PI/2,1.10,1,.026)
        k.tube([q(1.30,-5.62),q(1.40,-5.50),q(1.43,-5.36),q(1.40,-5.27)],[.030,.055,.035,.006],5,'brass')
        k.tube([q(R_-.08,PAN-.42),q(R_+.10,PAN-.34),q(R_+.20,PAN-.20),q(R_+.18,PAN-.10)],[.012,.030,.020,.006],5,'brass')
        p=q(R_,0); pans.append(p)
        k.rev(p+UP*(PAN-.14),(0,1,0),[(0,.03),(.02,.075),(.05,.06),(.08,.085),(.10,.17),(.125,.27),(.16,.325),(.185,.335),(.19,.32),(.165,.25),(.15,.12),(.15,.11),(.20,.115),(.27,.125),(.30,.140),(.325,.140),(.33,.118)],18,'brass')
        # a candle that has run
        h=.58; lean=rng.normal(0,.015,2)
        k2=[(0,.090),(.03,.088)]+[(x,.082+.004*np.sin(x*23+i)) for x in np.linspace(.10,h-.05,4)]+[(h-.01,.078),(h,.062),(h+.003,.001)]
        w.rev(p+UP*(PAN+.18),(lean[0],1,lean[1]),k2,12,'wax')
        for j in range(4):
            a=rng.uniform(0,6.28); e=np.array([np.cos(a),0,np.sin(a)]); l=rng.uniform(.12,.42); y=PAN+.18+h-.02; w.tube([p+e*.070+UP*y,p+e*.084+UP*(y-l*.5),p+e*.088+UP*(y-l)],[.014,.016,.022],5,'wax')
    # upper crown
    tips=[]
    for i in range(ARMS):
        d=way(i,ARMS,.5); q=lambda r,y:d*r+UP*y; P=bez([q(.14,-3.20),q(.42,-3.34),q(.66,-3.30),q(.70,-3.08),q(.73,-2.92),q(.60,-2.84),q(.55,-2.95)],8); k.tube(P,np.linspace(.036,.018,len(P)),6,'brass'); tips.append(q(.69,-3.20))
    # glass: strings of beads from the crown to the pans, drops under pans and arms
    def drop(c,s,n=6):
        g.rev(c+UP*-s*1.0,(0,1,0),[(0,.001),(s*.28,s*.20),(s*.62,s*.13),(s*.93,s*.03),(s*1.0,.001)],n,'glass')
    def bead(c,r): g.rev(c-UP*r,(0,1,0),[(0,.001),(r*.55,r*.85),(r*1.45,r*.85),(r*2,.001)],6,'glass')
    def swag(a,b,sag,m,r,gap=()):
        for j in range(m):
            t=(j+.5)/m
            if j in gap: continue
            bead(a+(b-a)*t-UP*sag*4*t*(1-t),r*(1+.35*np.sin(np.pi*t)))
    for i in range(ARMS):
        d=way(i,ARMS,.5); p=pans[i]+UP*(PAN+.03); tip=tips[i]
        if i!=3: swag(tip,pans[i]-d*.30+UP*(PAN+.05),.55,20,.042)
        else: swag(tip,tip+UP*-1.5+d*.05,0,13,.042)      # one has come loose and hangs
        if i!=5: swag(p+d*0,pans[(i+1)%ARMS]+UP*(PAN+.03),.42,15,.040)
        for j in range(8):
            if rng.random()<.22: continue
            a=2*np.pi*j/8; e=np.array([np.cos(a),0,np.sin(a)]); c=pans[i]+e*.315+UP*(PAN+.015); bead(c-UP*.05,.026); drop(c-UP*.08,.25)
        c=d*1.24+UP*-5.72; bead(c-UP*.05,.035); drop(c-UP*.09,.36)
    for i in range(10): d=way(i,10); c=d*.335+UP*-5.56; (bead(c-UP*.05,.026),drop(c-UP*.09,.26))
    bead(UP*-6.00,.06); drop(UP*-6.06,.46,8)
    br=old_brass('a67c34','4a3318',worn=lambda P:np.clip((fbm(P,6.,3)-.15)*2,0,.8))
    def wax(P,N,A,ao): d=np.clip(fbm(P*np.array([6,1.5,6]),1.,4)*.8+.2,0,1); c=srgb('cdbb92')*(1-.35*d)[:,None]; c=c+(srgb('7a6a4e')-c)*np.clip((PAN+.45-P[:,1])*1.2,0,.5)[:,None]; return c*(.45+.55*ao[:,None]),.002*noise(P,30.),np.full(len(P),.55)
    flat=lambda P,N,A,ao:(np.full((len(P),3),.9),0*ao,np.full(len(P),.1))
    fl=R(); fl.rev((0,0,0),(0,1,0),[(0,.040),(.05,.045),(.06,.055),(.10,.085),(.16,.098),(.23,.085),(.31,.052),(.38,.022),(.42,.001)],16,'g')
    one=lambda P,N,A,ao:(np.ones((len(P),3)),0*ao,np.full(len(P),.3))
    print({'brass':sum(len(p['f']) for p in k.P),'glass':sum(len(p['f']) for p in g.P)})
    G=bake(g.P,64,dict(glass=flat),'ChandelierGlass',ao_samples=2,ao_dist=.01); 
    a=g.P; V=[];F=[];o=0
    for p in a: V.append(p['v'][p['f']].reshape(-1,3)); F.append(np.arange(len(p['f'])*3).reshape(-1,3)+o); o+=len(p['f'])*3
    V=np.vstack(V);F=np.vstack(F); G={**G,'v':V,'f':F,'n':vnormals(V,F),'uv':np.zeros((len(F),3,2))+.5+np.array([[0,0],[.1,0],[0,.1]])}   # cut facets, not smooth
    return {'ChandelierBody':bake(k.P,1024,dict(brass=br),'ChandelierBody',ao_dist=.35,island=.003),'ChandelierWax':bake(w.P,512,dict(wax=wax),'ChandelierWax',ao_dist=.2),'ChandelierGlass':G,'ChandelierFlame':bake(fl.P,64,dict(g=one),'ChandelierFlame',ao_samples=2)}
def rose():
    k=R(); N=144; prof=[(0,2.05),(.03,2.06),(.07,2.02),(.085,1.95),(.06,1.90),(.05,1.86),(.05,1.60),(.07,1.56),(.13,1.50),(.15,1.42),(.11,1.36),(.10,1.32),(.10,.78),(.13,.74),(.19,.66),(.20,.56),(.17,.50),(.17,.46),(.17,.02)]
    # finer, so that the leaves have something to bend
    P=[];
    for (a,b) in zip(prof[:-1],prof[1:]): m=max(1,int(abs(a[1]-b[1])/.05)); P+=[(a[0]+(b[0]-a[0])*i/m,a[1]+(b[1]-a[1])*i/m) for i in range(m)]
    P.append(prof[-1]); V=[];F=[]
    for dy,r in P:
        t=np.arange(N)/N*2*np.pi; y=np.full(N,dy)
        if .78<r<1.32:   # twelve big leaves with small ones behind
            u=(r-.78)/.54; c=np.cos(6*t)**2; wd=np.sin(np.pi*np.clip(u*.92+.05,0,1))**.7; l=np.clip((c-(1-wd*.82))/.3,0,1); vein=np.exp(-((np.abs(((t*6/np.pi+.0)%1)-.0)*1.).clip(0,1)/.03)**2); c2=np.sin(6*t)**2; l2=np.clip((c2-(1-wd*.45))/.3,0,1)*.55; y=y+.10*np.maximum(l,l2)*(1+.25*np.cos(36*t)*u)-.03*vein
        if 1.60<r<1.86: u=(r-1.60)/.26; y=y+.055*np.sqrt(np.clip(1-((((t*36/(2*np.pi))%1)-.5)/.42)**2-((u-.5)/.45)**2,0,1))
        if .50<r<.74: y=y+.02*np.cos(24*t)
        V.append(np.c_[r*np.cos(t),-y,r*np.sin(t)])
    V=np.vstack(V)
    for i in range(len(P)-1):
        for j in range(N): p,q=i*N+j,i*N+(j+1)%N; F+=[(p,q,q+N),(p,q+N,p+N)]
    F=np.array(F); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); F=F if g[:,1].sum()<0 else F[:,::-1]
    import fast_simplification as fs; v,f=fs.simplify(V.astype(np.float32),F.astype(np.int32),target_count=7000,agg=3); k.add(v,f,'p')
    def pla(P,N_,A,ao):
        g=fbm(P,2.,5); c=srgb('b9a98c')*(1+.18*g)[:,None]; d=np.clip((1-ao)*2.2,0,1); c=c+(srgb('3a2c20')-c)*(.85*d)[:,None]; st=np.clip((fbm(P+3,1.1,4)-.12)*3,0,1); c=c+(srgb('7a6040')-c)*(.5*st)[:,None]; gi=np.exp(-((np.hypot(P[:,0],P[:,2])-1.45)/.10)**2)*np.clip(.5+fbm(P,5.,3),0,1); c=c+(srgb('8a6a34')-c)*(.5*gi)[:,None]; return c,.003*noise(P,18.),np.full(len(P),.9)
    return {'CeilingRose':bake(k.P,1024,dict(p=pla),'CeilingRose',ao_dist=.22)}
if __name__=='__main__':
    d=chandelier(); glb(d,'Chandelier.glb',92); r=rose(); glb(r,'Rose.glb',90); print({n:len(x['f']) for m in (d,r) for n,x in m.items()})
