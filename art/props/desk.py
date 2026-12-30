"""Reception desk: call bell, banker's lamp, fringed lamp. y=0 is the desk top. They face -z."""
import sys; from show import *
def old_brass(hi='b58a3c',lo='5a4220',worn=None):
    def f(P,N,A,ao):
        t=np.clip(.22+fbm(P,7.,4)*1.0+.9*(1-ao),0,1); c=srgb(hi)*(1-t[:,None])+srgb(lo)*t[:,None]
        sp=np.clip((fbm(P+4,22.,5)-.10)*2.2,0,1); c=c*(1-.22*sp)[:,None]; g=np.clip((fbm(P+9,9.,4)-.1)*2,0,1)*(1-ao)*1.4; c=c+(srgb('4a5a44')-c)*np.clip(g,0,.5)[:,None]
        r=.24+.34*t+.12*sp
        if worn is not None: w=worn(P); c=c+(srgb('c9a45c')-c)*(.75*w)[:,None]; r=r-.16*w
        return c*(.3+.7*ao[:,None]),.0012*noise(P,40.)-.001*sp,np.clip(r,.2,1)
    return f
black=rusty('1b1a1a',-.14,.45,'6d5a38')
def bell():
    k=K()
    k.rev((0,0,0),(0,1,0),[(0,0),(0,.350),(.012,.362),(.040,.362),(.052,.350),(.056,.315),(.080,.295),(.100,.255),(.108,.20),(.110,0)],36,'iron')
    k.rev((0,.10,0),(0,1,0),[(0,.05),(.05,.05)],10,'iron')
    t=np.linspace(0,np.pi/2,10); dome=[(.128,.262),(.120,.300),(.128,.312),(.142,.310),(.150,.296)]+[(.150+.215*np.sin(a)**.92,.292*np.cos(a)**.80) for a in t[1:-1]]+[(.366,.05),(.367,0)]
    k.rev((0,0,0),(0,1,0),dome,40,'dome')
    k.rev((0,.36,0),(0,1,0),[(0,.060),(.010,.066),(.020,.055),(.022,.026),(.058,.026),(.060,.062),(.070,.074),(.084,.070),(.096,.045),(.102,0)],18,'knob')
    M=dict(iron=black,dome=old_brass(worn=lambda P:np.clip((P[:,1]-.27)*8,0,1)*np.clip(.6+fbm(P,8.,3),0,1)),knob=old_brass('b08a45',worn=lambda P:np.clip((P[:,1]-.43)*30,0,1)))
    return {'Bell':bake(k.P,512,M,'Bell',extra=[(FL[0]*.1,FL[1])],ao_dist=.25)}
def bankers():
    k=K(); n=30
    k.rev((0,0,0),(0,1,0),[(0,0),(0,.44),(.02,.455),(.055,.455),(.075,.44),(.082,.385),(.11,.37),(.15,.30),(.19,.17),(.23,.10),(.27,.085),(.30,.12),(.335,.135),(.37,.12),(.40,.07),(.46,.052),(.72,.045),(.76,.075),(.80,.085),(.84,.075),(.88,.045),(1.02,.045),(1.05,.09),(1.09,.10),(1.13,.07),(1.15,0)],n,'brass')
    # the yoke, and what the shade turns on
    for s in (-1,1):
        q=np.linspace(0,1,13); k.tube([(s*.985*np.sin(a*np.pi/2)**.9,1.06+.54*(1-np.cos(a*np.pi/2)**.75),0) for a in q],.032,8,'brass')
        k.rev((s*.90,1.60,0),(s,0,0),[(0,.05),(.03,.075),(.06,.05),(.12,.05),(.14,.075),(.18,.07),(.215,.035),(.235,.045),(.255,.02),(.26,0)],14,'brass')
    # socket and chain
    k.tube([(-.34,1.60,0),(.34,1.60,0)],.055,10,'brass'); k.tube([(.20,1.55,-.02),(.20,1.20,-.05)],.008,4,'brass')
    for i in range(9): k.rev((.20,1.52-.036*i,-.022),(0,1,0),[(-.013,0),(0,.015),(.013,0)],6,'brass')
    k.rev((.20,1.13,-.05),(0,1,0),[(0,0),(.01,.024),(.05,.026),(.075,.012),(.08,0)],8,'brass')
    b=K(); 
    def sh(p,g=0.):
        x=np.abs(p[...,0])/(.90+g); y=(p[...,1]-1.44)/(.40+g); z=p[...,2]/(.43+g); r=np.sqrt(np.clip(y*y+z*z,1e-9,None)); return ((x**5+r**5)**(1/5)-1)*(.40+g)
    b.sdf(lambda p:np.maximum(np.maximum(sh(p),-sh(p,-.035)),1.45-p[...,1]),(-1,1.35,-.55),(1,1.95,.55),.022,1500,'glass',.5)
    def glass(P,N,A,ao):
        inn=sh(P,-.018)<0; g=fbm(P,2.2,4); hot=np.exp(-(P[:,0]/.55)**2); c=srgb('14452c')*(1+.25*g)[:,None]; c=c+(srgb('2f7a47')-c)*(.55*hot*np.clip((1.80-P[:,1])*3,0,1))[:,None]; du=np.clip(N[:,1],0,1)**3*(.30+.4*fbm(P,2.,4)); c=c+(srgb('6d6a58')-c)*np.clip(du,0,.4)[:,None]
        c=np.where(inn[:,None],srgb('ffe2a8')*(.75+.35*hot)[:,None],c); rim=(P[:,1]<1.468); c=np.where(rim[:,None]&~inn[:,None],srgb('5d8a5a'),c); return c*(.6+.4*ao[:,None]),0*g,np.where(inn,.6,.16+.5*np.clip(du,0,.4))
    bl=K(); bl.rev((-.27,1.60,0),(1,0,0),[(0,0),(.01,.055),(.12,.075),(.42,.075),(.53,.055),(.54,0)],12,'bulb')
    return {'LampABody':bake(k.P,512,dict(brass=old_brass()),'LampABody',extra=[(FL[0]*.1,FL[1])],ao_dist=.4),'LampAShade':bake(b.P,512,dict(glass=glass),'LampAShade',ao_dist=.3),'LampABulb':bake(bl.P,128,dict(bulb=dull('ffd9a0',.5,.02)),'LampABulb',ao_dist=.1)}
def fringed():
    k=K()
    k.rev((0,0,0),(0,1,0),[(0,0),(0,.42),(.025,.44),(.06,.435),(.075,.40),(.085,.34),(.13,.33),(.17,.26),(.20,.15),(.24,.10),(.28,.095),(.31,.15),(.36,.215),(.44,.245),(.52,.225),(.60,.15),(.66,.085),(.70,.075),(.73,.11),(.76,.12),(.79,.085),(.84,.055),(1.00,.045),(1.04,.075),(1.08,.075),(1.12,.045),(1.34,.04),(1.36,.075),(1.46,.08),(1.48,0)],30,'bronze')
    # leaves round the belly and claw feet
    for i in range(8):
        a=2*np.pi*i/8; d=np.array([np.cos(a),0,np.sin(a)]); k.tube([d*.12+[0,.30,0],d*.225+[0,.37,0],d*.262+[0,.46,0],d*.215+[0,.55,0],d*.20+[0,.60,0]],[.018,.034,.036,.024,.010],5,'bronze')
    for i in range(4):
        a=2*np.pi*(i+.5)/4; d=np.array([np.cos(a),0,np.sin(a)]); k.sdf(lambda p:smin(ell(p,d*.40+[0,.045,0],(.075,.05,.075)),cap(p,d*.40+[0,.05,0],d*.30+[0,.12,0],.05,.035),.03),tuple(d*.38-.17),tuple(d*.38+.2),.016,110,'bronze')
    # what carries the shade
    for i in range(3): a=2*np.pi*i/3+.3; d=np.array([np.cos(a),0,np.sin(a)]); k.tube([(0,2.13,0),tuple(d*.24+[0,2.09,0])],.010,4,'bronze')
    k.tube([(0,1.46,0),(0,2.16,0)],.014,5,'bronze'); k.rev((0,2.12,0),(0,1,0),[(0,.05),(.02,.05),(.035,.025),(.06,.045),(.10,.052),(.14,.035),(.17,.012),(.18,0)],12,'bronze')
    b=K(); n=96; prof=[(0.,.80),(.10,.775),(.22,.70),(.38,.575),(.54,.45),(.68,.35),(.80,.29),(.86,.275)]; Y=1.27; V=[];F=[]
    for i,(y,r) in enumerate(prof):
        for j in range(n):
            t=2*np.pi*j/n; pl=1+.020*np.cos(48*t)*(1 if 0<i<7 else .3)+.045*np.abs(np.cos(4*t))**3*(1-y/.86); dy=-.055*np.abs(np.sin(4*t))**1.3*(1-min(y/.35,1)); V.append((r*pl*np.cos(t),Y+y+dy,r*pl*np.sin(t)))
    for i in range(len(prof)-1):
        for j in range(n): p,q=i*n+j,i*n+(j+1)%n; F+=[(p,q+n,q),(p,p+n,q+n)]
    V=np.array(V);F=np.array(F); g=np.cross(V[F[0][1]]-V[F[0][0]],V[F[0][2]]-V[F[0][0]]); F=F if g@np.array([1,0,0])>0 else F[:,::-1]; b.add(V,F,'silk'); b.add(V*[.985,1,.985]+[0,-.002,0],F[:,::-1],'lining')
    b.tube([tuple(V[(j*2)%n]) for j in range(n//2+1)],.017,4,'braid',False); o=(len(prof)-1)*n; b.tube([tuple(V[o+(j*4)%n]) for j in range(n//4+1)],.015,4,'braid',False)
    r=np.random.default_rng(2)
    for j in range(112):
        t=2*np.pi*j/112; q=np.array(V[int(j*n/112)%n]); d=np.array([np.cos(t),0,np.sin(t)]); L=.17+r.uniform(-.02,.02)-(.09 if r.random()<.05 else 0); q=np.array([d[0]*np.hypot(q[0],q[2]),q[1],d[2]*np.hypot(q[0],q[2])]); b.tube([q,q-[0,L*.45,0]+d*.008,q-[0,L,0]+d*r.uniform(-.01,.012)],[.011,.009,.013],3,'fringe')
    def silk(P,N,A,ao):
        t=np.arctan2(P[:,2],P[:,0]); y=(P[:,1]-Y)/.86; g=fbm(P,2.4,5); hot=np.exp(-((y-.30)/.42)**2); pl=.5+.5*np.cos(48*t); c=srgb('a8642c')*(1-hot[:,None])+srgb('f0b562')*hot[:,None]; c=c*(1+.12*g)[:,None]*(.80+.20*pl)[:,None]
        st=np.clip((fbm(P+3,1.7,5)-.08)*4,0,1); c=c*(1-.40*st[:,None]*np.array([.7,1,1.3])); return c*(.75+.25*ao[:,None]),.002*noise(P,40.),np.full(len(P),.9)
    M=dict(silk=silk,lining=dull('ffd593',.95,.05),braid=dull('6b3f1e',.8),fringe=dull('8c5526',.85,.4))
    return {'LampBBody':bake(k.P,512,dict(bronze=old_brass('8a6430','2a1e12')),'LampBBody',extra=[(FL[0]*.1,FL[1])],ao_dist=.4),'LampBShade':bake(b.P,1024,M,'LampBShade',ao_dist=.15)}
def scene(items,out,eye,at,res=(1500,820),lens=50):
    import bpy; from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
    for path,x,glow in items:
        old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=path); new=set(bpy.data.objects)-old
        for o in new:
            if o.parent is None: o.location.x+=x
            for m in ([s.material for s in o.material_slots] if o.type=='MESH' else []):
                e=[v for k_,v in glow.items() if k_ in m.name]
                if e:
                    b=[q for q in m.node_tree.nodes if q.type=='BSDF_PRINCIPLED'][0]; m.node_tree.links.new(b.inputs['Base Color'].links[0].from_socket,b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=float(e[0])
        if glow: l=bpy.data.objects.new('p',bpy.data.lights.new('p','POINT')); l.data.energy=22; l.data.color=(1,.66,.34); l.data.shadow_soft_size=.05; l.location=(x,0,1.42 if 'LampA' in path else 1.7); sc.collection.objects.link(l)
    bpy.ops.mesh.primitive_plane_add(size=60); w=bpy.data.materials.new('wood'); w.use_nodes=True; nt=w.node_tree; b=nt.nodes['Principled BSDF']; n=nt.nodes.new('ShaderNodeTexNoise'); mp=nt.nodes.new('ShaderNodeMapping'); tc=nt.nodes.new('ShaderNodeTexCoord'); r=nt.nodes.new('ShaderNodeValToRGB'); mp.inputs['Scale'].default_value=(.5,9,1); n.inputs['Scale'].default_value=1.6; n.inputs['Detail'].default_value=9; nt.links.new(tc.outputs['Object'],mp.inputs[0]); nt.links.new(mp.outputs[0],n.inputs['Vector']); nt.links.new(n.outputs['Fac'],r.inputs[0]); nt.links.new(r.outputs[0],b.inputs['Base Color']); r.color_ramp.elements[0].color=(.018,.007,.004,1); r.color_ramp.elements[1].color=(.10,.04,.018,1); b.inputs['Roughness'].default_value=.38; bpy.context.object.data.materials.append(w)
    bpy.ops.mesh.primitive_plane_add(size=60,location=(0,-4.5,0),rotation=(math.pi/2,0,0)); q=bpy.data.materials.new('wall'); q.use_nodes=True; q.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.10,.045,.02,1); bpy.context.object.data.materials.append(q)
    sc.render.engine='CYCLES'; sc.cycles.samples=36; sc.cycles.use_denoising=True; sc.render.resolution_x,sc.render.resolution_y=res; wd=bpy.data.worlds.new('w'); sc.world=wd; wd.use_nodes=True; wd.node_tree.nodes['Background'].inputs[0].default_value=(1,.75,.5,1); wd.node_tree.nodes['Background'].inputs[1].default_value=.10
    lt=bpy.data.objects.new('l',bpy.data.lights.new('l','AREA')); sc.collection.objects.link(lt); lt.data.energy=260; lt.data.size=2; lt.data.color=(1,.82,.6); lt.location=(-3,4,5); lt.rotation_euler=(Vector((0,0,.5))-lt.location).to_track_quat('-Z','Y').to_euler()
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.lens=lens; c=lambda p:Vector((p[0],-p[2],p[1])); cam.location=c(eye); cam.rotation_euler=(c(at)-c(eye)).to_track_quat('-Z','Y').to_euler(); sc.view_settings.view_transform='Standard'; sc.render.filepath=out; bpy.ops.render.render(write_still=True)
if __name__=='__main__':
    O='/mnt/user-data/outputs/'
    for n,f in (('DeskBell',bell),('LampA',bankers),('LampB',fringed)):
        if n in sys.argv[1]: d=f(); glb(d,O+n+'.glb'); print(n,{q:len(x['f']) for q,x in d.items()})
