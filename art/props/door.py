"""Hotel room door, both sides. Centre at 0, 3.96 wide (x), 7.44 high, .24 thick. Hinges at -x, knob at +x 1.60, y -.30."""
import sys; from clock import *
W,H,T=1.98,3.72,.12
LAY={'A':dict(rows=[(-3.72+.62,-.98),(-.32,3.72-.46)],cols=[(-1.36,1.36)]),
     'B':dict(rows=[(-3.72+.62,-1.02),(-.36,2.02),(2.42,3.72-.42)],cols=[(-1.44,-.19),(.19,1.44)])}
def door(k_):
    k=K(); L=LAY[k_]; rows,cols=L['rows'],L['cols']; x0,x1=cols[0][0],cols[-1][1]
    k.box((-W+.02,-H+.02,-.05),(W-.02,H-.02,.05),'core')
    k.box((-W,-H,-T),(x0,H,T),'v',.012); k.box((x1,-H,-T),(W,H,T),'v',.012)
    ys=[-H]+[y for r in rows for y in r]+[H]
    for i in range(0,len(ys),2): k.box((x0-.004,ys[i],-T+.002),(x1+.004,ys[i+1],T-.002),'h',.010)
    for i in range(len(cols)-1):
        for a,b in rows: k.box((cols[i][1],a-.004,-T+.003),(cols[i+1][0],b+.004,T-.003),'v',.010)
    for a,b in rows:
        for c,d in cols:
            for s in (-1,1):
                # raised field: a flat middle with sloping edges
                m=.13; q=.20 if k_=='B' else .30; z0,z1=s*.055,s*.125; O=[(c+m*.4,a+m*.4),(d-m*.4,a+m*.4),(d-m*.4,b-m*.4),(c+m*.4,b-m*.4)]; I=[(c+m+q,a+m+q),(d-m-q,a+m+q),(d-m-q,b-m-q),(c+m+q,b-m-q)]; I2=[(x+(.03 if x>(c+d)/2 else -.03),y+(.03 if y>(a+b)/2 else -.03)) for x,y in I]
                V=[];F=[]
                for A,za,B,zb in ((O,z0,I2,s*.098),(I2,z1-s*.012,I,z1)):
                    for i in range(4): j=(i+1)%4; o=len(V); V+=[(*A[i],za),(*A[j],za),(*B[j],zb),(*B[i],zb)]; F+=[(o,o+1,o+2),(o,o+2,o+3)]
                for A,za,B,zb in ((I2,s*.098,I2,z1-s*.012),):
                    for i in range(4): j=(i+1)%4; o=len(V); V+=[(*A[i],za),(*A[j],za),(*B[j],zb),(*B[i],zb)]; F+=[(o,o+1,o+2),(o,o+2,o+3)]
                o=len(V); V+=[(*p,z1) for p in I]; F+=[(o,o+1,o+2),(o,o+2,o+3)]
                V=np.array(V,float);F=np.array(F); mid=V[F].mean(1); g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); out=np.stack([(mid[:,0]-(c+d)/2)*.3,(mid[:,1]-(a+b)/2)*.3,np.full(len(F),s*2.)],1); w=np.einsum('ij,ij->i',g,out)<0; F[w]=F[w][:,::-1]; k.add(V[F.ravel()],np.arange(len(F)*3).reshape(-1,3),'v')
                # moulding round the opening
                for r,off,z in ((.050,.012,.118),(.028,.075,.085)):
                    p=[(c+off,a+off),(d-off,a+off),(d-off,b-off),(c+off,b-off)]
                    for i in range(4): e,f_=p[i],p[(i+1)%4]; k.tube([(*e,s*z),(*f_,s*z)],r,8,'h' if e[1]==f_[1] else 'v')
    # plate, keyhole and knob
    for s in (-1,1):
        def plate(p):
            x,y,z=np.abs(p[...,0]-1.60),p[...,1]+.42,s*p[...,2]; w=.125+.03*np.cos(np.clip(y/.58,-1,1)*np.pi*2)*(np.abs(y)<.6); e=((x/w)**3+(np.abs(y)/.60)**5)**.25-1; hole=np.minimum(np.hypot(p[...,0]-1.60,y+.20)-.032,np.maximum(np.abs(p[...,0]-1.60)-.016,np.maximum(y+.20,-.32-y))); return np.maximum(np.maximum(e*.12,np.abs(z-.128)-.020),-hole)
        k.sdf(plate,(1.38,-1.06,min(s*.08,s*.18)),(1.82,.22,max(s*.08,s*.18)),.0165,620,'brass',.4); k.rev((1.60,-.30,s*.125),(0,0,s),[(0,.0),(.0,.10),(.03,.115),(.05,.10),(.065,.055),(.13,.045),(.16,.075),(.19,.13),(.235,.165),(.285,.165),(.32,.13),(.338,.07),(.342,0)],18,'knob')
        k.box((1.55,-.70,min(s*.10,s*.13)),(1.65,-.52,max(s*.10,s*.13)),'hole')
    def wood(hor):
        def f(P,N,A,ao):
            Q=P[:,[1,0,2]] if hor else P; off=np.floor((P[:,1] if hor else P[:,0])*1.7+3)*3.7; g=fbm(np.stack([Q[:,0]*7+off,Q[:,1]*.8,Q[:,2]*7],1),1.,5); l=np.sin((Q[:,0]+Q[:,2])*20+off+6*fbm(np.stack([Q[:,0]*2+off,Q[:,1]*.45,Q[:,2]],1),1.1,4)); t=np.clip(.5+.33*g+.24*l,0,1)
            c=srgb('24120b')*(1-t[:,None])+srgb('58301c')*t[:,None]; gr=np.clip(fbm(P*np.array([2.2,.35,2.2])+4,1.2,5)*1.6-.05,0,1); c=c*(1-.42*gr)[:,None]; bl=np.clip((fbm(P+9,1.5,5)-.14)*3.2,0,1); c=c+(srgb('7d6048')-c)*(.24*bl)[:,None]; crev=np.clip((1-ao-.22)*1.3,0,1); c=c*(1-.5*crev)[:,None]
            # worn where hands and feet touch it
            hand=np.exp(-(((P[:,0]-1.45)/.42)**2+((P[:,1]+.15)/.8)**2)); foot=np.clip(1-(P[:,1]+H)/.9,0,1)**1.4; wear=np.clip(.55*hand+.75*foot+.35*(1-np.abs(P[:,0])/W<.02),0,1)*np.clip(.65+1.2*fbm(P,3.,4),0,1); c=c+(srgb('93663f')-c)*(.72*wear)[:,None]; c=c*(1-.35*foot*np.clip(.5+fbm(P+6,2.2,4),0,1))[:,None]
            r=np.zeros(len(P)); rg=np.random.default_rng(5)
            for i in range(70):   # keys that missed, and bags at the bottom
                if i<18: cx,cy=1.60+rg.normal(0,.10),-.62+rg.normal(0,.16); an=rg.uniform(-.9,.9); ln=rg.uniform(.04,.13)
                elif i<50: cx,cy=rg.uniform(-1.8,1.8),-H+rg.uniform(.15,1.0); an=rg.uniform(-.35,.35); ln=rg.uniform(.10,.42)
                else: cx,cy=rg.uniform(-1.8,1.8),rg.uniform(-2.6,3.2); an=rg.uniform(.9,2.2); ln=rg.uniform(.08,.30)
                sd=1 if rg.random()<.5 else -1; dx,dy=P[:,0]-cx,P[:,1]-cy; u=dx*np.cos(an)+dy*np.sin(an); v=-dx*np.sin(an)+dy*np.cos(an)+.02*np.sin(u*9); r=np.maximum(r,(np.exp(-(v/.0065)**2)*np.clip((ln-np.abs(u))*30,0,1))*(P[:,2]*sd>.06)*rg.uniform(.4,1.))
            c=c+(srgb('a57a52')-c)*(.90*r)[:,None]; du=np.clip(N[:,1],0,1)**2*(.6+.5*fbm(P,2.,3)); c=c+(srgb('6a6152')-c)*np.clip(du,0,.6)[:,None]
            return c*(.30+.70*ao[:,None]),.0022*g+.0012*l-.005*r,np.clip(.44+.12*bl+.22*crev+.25*wear+.35*r+.4*np.clip(du,0,1),0,1)
        return f
    M=dict(v=wood(False),h=wood(True),core=wood(False),brass=old_brass('8a6a34','33271a'),knob=old_brass('967339','3d2e1c',worn=lambda P:np.clip((np.abs(P[:,2])-.36)*10,0,1)),hole=dull('050403',1.))
    d=bake(k.P,2048,M,'Door'+k_,ao_dist=.35); d['normal']=d['normal'].resize((1024,1024),Image.LANCZOS); return {'Door'+k_:d}
if __name__=='__main__':
    O='/mnt/user-data/outputs/'
    for a in sys.argv[1]:
        d=door(a); glb(d,O+'Door'+a+'.glb'); print(a,{q:len(x['f']) for q,x in d.items()})
        render(O+'Door'+a+'.glb',[((1.6,1.0,-11.5),(0,0,0)),((.2,.5,-2.6),(1.25,-.35,0))],f'/tmp/door{a}.png',res=(620,900),power=1.35)
