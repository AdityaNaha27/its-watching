"""The old radio in reception: an arched wooden case, cloth behind cut-out wood, a lit dial and three knobs. Front -z, y=0 the counter."""
import sys; from clock import *
W,H,D=.74,1.72,.42; YC=H-W   # the arch is a half circle on top of the sides
def arch(p,g=0.): x,y=p[...,0],p[...,1]; return np.where(y>YC,np.hypot(x,(y-YC))-(W+g),np.maximum(np.abs(x)-(W+g),-y))
def radio():
    k=K()
    k.sdf(lambda p:np.maximum(smin(np.maximum(arch(p),np.abs(p[...,2])-D),np.full(p.shape[:-1],9.),.01),.09-p[...,1]),(-.9,0,-.6),(.9,1.9,.6),.034,1500,'oak',.35)
    # a raised rib round the front edge, and a plinth
    t=np.linspace(0,np.pi,25); P=[(W-.03,.12,-D-.005)]+[((W-.03)*np.cos(a),YC+(W-.03)*np.sin(a),-D-.005) for a in t]+[(-W+.03,.12,-D-.005)]; k.tube(P,.040,8,'oak'); P2=[(W-.0,.12,D-.05)]+[((W-.0)*np.cos(a),YC+W*np.sin(a),D-.05) for a in t]+[(-W,.12,D-.05)]; k.tube(P2,.026,6,'oak')
    k.box((-W-.09,.05,-D-.10),(W+.09,.15,D+.05),'oak',.03); k.box((-W-.04,0,-D-.05),(W+.04,.07,D+.02),'oak',.02)
    # cloth, a round-topped opening with fretwork over it
    n=26; O=[(-.50,.80)]+[(-.50*np.cos(a),1.02+.50*np.sin(a)) for a in np.linspace(0,np.pi,n)]+[(.50,.80)]; V=np.array([(0,1.0,-D-.012)]+[(x,y,-D-.012) for x,y in O]); F=np.array([(0,i,i+1) for i in range(1,len(O))]+[(0,len(O),1)]); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]])[:,2]; F[g>0]=F[g>0][:,::-1]; k.add(V,F,'cloth')
    k.tube([(x,y,-D-.015) for x,y in O]+[(-.50,.80,-D-.015)],.030,7,'oak',False)
    for x in (-.25,0,.25): k.box((x-.026,.80,-D-.045),(x+.026,1.02+np.sqrt(.25-x*x)-.01,-D-.008),'oak',.010)
    for s in (-1,1): k.tube([(s*a_[0],a_[1],-D-.030) for a_ in ((.02,1.44),(.14,1.30),(.25,1.12),(.38,1.02),(.49,1.00))],.022,6,'oak',False)
    k.rev((0,1.12,-D-.03),(0,0,-1),[(0,.0),(0,.10),(.02,.105),(.035,.08),(.04,0)],16,'oak')
    # dial, brass rim, knobs
    q=np.linspace(0,2*np.pi,25); k.tube([(.25*np.cos(a),.565+.115*np.sin(a),-D-.012) for a in q],.020,6,'brass',False)
    V=np.array([(0,.565,-D-.016)]+[(.245*np.cos(a),.565+.11*np.sin(a),-D-.016) for a in q[:-1]]); F=np.array([(0,i,i%24+1) for i in range(1,25)]); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]])[:,2]; F[g>0]=F[g>0][:,::-1]; k.add(V,F,'dial')
    for x,r in ((-.36,.075),(0,.095),(.36,.075)): k.rev((x,.305,-D+.0),(0,0,-1),[(0,r*1.25),(.012,r*1.25),(.018,r*1.0),(.09,r*.92),(.105,r*.72),(.108,0)],16,'knob')
    def cloth(P,N,A,ao): w=np.sin(P[:,0]*230)*np.sin(P[:,1]*230); z=np.abs(((P[:,0]*7+P[:,1]*7)%1)-.5)+np.abs(((P[:,0]*7-P[:,1]*7)%1)-.5); c=srgb('6b5534')*(1+.16*fbm(P,3.,4)+.16*w+.18*(z>.62))[:,None]; st=np.clip((fbm(P+5,3.2,4)-.05)*4,0,1); return c*(1-.45*st)[:,None]*(.3+.7*ao[:,None]),.002*w,np.full(len(P),.95)
    def dial(P,N,A,ao):
        x,y=P[:,0],P[:,1]-.565; r=np.hypot(x/.245,y/.11); a=np.arctan2(y+.09,x); c=np.tile(srgb('d9a24a'),(len(P),1))*(1.15-.45*r)[:,None]; tick=(np.abs(np.hypot(x,(y+.09)*1.0)-.135)<.013)&(np.cos(a*44)>.55)&(y>-.03); arc=np.abs(np.hypot(x,y+.09)-.118)<.0025; nd=(np.abs(x*np.sin(1.95)-(y+.09)*np.cos(1.95))<.0035)&(y>-.07); c=np.where((tick|arc)[:,None],srgb('241505'),c); c=np.where(nd[:,None],srgb('7a150c'),c); return c,0*x,np.full(len(P),.25)
    M=dict(oak=oak,cloth=cloth,dial=dial,brass=old_brass(),knob=dull('1b110b',.35,.15)); d=bake(k.P,1024,M,'Radio',extra=[(FL[0]*.2,FL[1])],ao_dist=.35); return d
if __name__=='__main__':
    O='/mnt/user-data/outputs/'; d=radio(); glb({'Radio':d},O+'Radio.glb'); print(len(d['f']))
    # only the dial glows: the brightest warm part of the picture
    c=np.asarray(d['color']).astype(float)/255; m=((c[...,0]>.42)&(c[...,0]-c[...,2]>.22)&(c[...,0]>c[...,1]*1.12)).astype(float); np.save('/tmp/m.npy',m); print('glow part',m.mean())
    render(O+'Radio.glb',[((-1.5,1.7,-4.2),(0,.85,0)),((2.6,2.2,-3.2),(0,.85,0))],'/tmp/radio.png',res=(700,700),power=1.6); d['color'].save('/tmp/radioc.png')
