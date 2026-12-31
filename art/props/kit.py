import numpy as np, json, struct, io, math, os
TMP=f'/tmp/_r{os.getpid()}.png'
from PIL import Image
from skimage.measure import marching_cubes
from scipy.ndimage import gaussian_filter, distance_transform_edt
import fast_simplification as fs
# ---------- shapes
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def ell(p,c,r,R=None):
    q=p-np.array(c); 
    if R is not None: q=q@R
    r=np.array(r); k0=np.linalg.norm(q/r,axis=-1); k1=np.linalg.norm(q/(r*r),axis=-1); return k0*(k0-1)/np.maximum(k1,1e-9)
def cap(p,a,b,ra,rb):
    a=np.array(a,float); b=np.array(b,float); d=b-a; t=np.clip(((p-a)@d)/(d@d),0,1); return np.linalg.norm(p-a-t[...,None]*d,axis=-1)-(ra+(rb-ra)*t)
def rbox(p,c,h,r,R=None):
    q=p-np.array(c)
    if R is not None: q=q@R
    q=np.abs(q)-(np.array(h)-r); return np.linalg.norm(np.maximum(q,0),axis=-1)+np.minimum(q.max(-1),0)-r
def rot(ax,deg):
    a=math.radians(deg); c,s=math.cos(a),math.sin(a); return np.array({'x':[[1,0,0],[0,c,-s],[0,s,c]],'y':[[c,0,s],[0,1,0],[-s,0,c]],'z':[[c,-s,0],[s,c,0],[0,0,1]]}[ax],float)
def mesh(fn,lo,hi,h,tris,smooth=.6):
    lo=np.array(lo,float); hi=np.array(hi,float); n=np.ceil((hi-lo)/h).astype(int)+1
    ax=[lo[i]+np.arange(n[i])*h for i in range(3)]; vol=np.empty(n,np.float32)
    for i in range(n[0]):
        Y,Z=np.meshgrid(ax[1],ax[2],indexing='ij'); vol[i]=fn(np.stack([np.full_like(Y,ax[0][i]),Y,Z],-1))
    if smooth: vol=gaussian_filter(vol,smooth)
    v,f,_,_=marching_cubes(vol,0,spacing=(h,)*3); v+=lo; f=f[:,::-1]
    if tris and len(f)>tris:
        v,f=fs.simplify(v.astype(np.float32),f.astype(np.int32),target_count=tris,agg=3)
        for g in (4,5,6,7,8):
            if len(f)>tris*1.12: v,f=fs.simplify(v,f,target_count=tris,agg=g)
    v=np.asarray(v,float); f=np.asarray(f,int)
    # outward check
    if np.einsum('ij,ij->i',v[f[:,0]],np.cross(v[f[:,1]],v[f[:,2]])).sum()<0: f=f[:,::-1]
    return v,f
def lathe(prof,seg,sq=None):
    # prof: list of (y,rx,rz,cx,cz)
    v=[];n=len(prof)
    for y,rx,rz,cx,cz in prof:
        for k in range(seg): a=2*np.pi*k/seg; v.append((cx+rx*np.sin(a),y,cz+rz*np.cos(a)))
    f=[]
    for i in range(n-1):
        for k in range(seg): a,b=i*seg+k,i*seg+(k+1)%seg; f+= [(a,b,b+seg),(a,b+seg,a+seg)]
    v=np.array(v,float); f=np.array(f)
    return v,f
def tube(pts,r,seg=6,capped=True):
    pts=np.array(pts,float); r=np.broadcast_to(r,len(pts)); v=[];f=[]; prev=None
    for i,p in enumerate(pts):
        t=pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]; t/=np.linalg.norm(t)
        if prev is None: u=np.cross(t,[0,0,1.] if abs(t[2])<.9 else [1.,0,0])
        else: u=prev-t*(prev@t)
        u/=np.linalg.norm(u); prev=u; w=np.cross(t,u)
        for k in range(seg): a=2*np.pi*k/seg; v.append(p+r[i]*(np.cos(a)*u+np.sin(a)*w))
    n=len(pts)
    for i in range(n-1):
        for k in range(seg): a,b=i*seg+k,i*seg+(k+1)%seg; f+=[(a,b,b+seg),(a,b+seg,a+seg)]
    if capped:
        for i,s in ((0,-1),(n-1,1)):
            c=len(v); v.append(pts[i]); 
            for k in range(seg): a,b=i*seg+k,i*seg+(k+1)%seg; f.append((a,b,c) if s>0 else (b,a,c))
    return np.array(v),np.array(f)
def vnormals(v,f):
    n=np.zeros_like(v); fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
    for k in range(3): np.add.at(n,f[:,k],fn)
    return n/np.maximum(np.linalg.norm(n,axis=1),1e-12)[:,None]
# ---------- noise
def _lat(seed):
    r=np.random.default_rng(seed); return r.random((32,32,32))
_L=_lat(5)
def noise(p,s=1.):
    q=p*s; i=np.floor(q).astype(int); f=q-i; f=f*f*(3-2*f); o=0
    for a in (0,1):
        for b in (0,1):
            for c in (0,1): o=o+_L[(i[...,0]+a)%32,(i[...,1]+b)%32,(i[...,2]+c)%32]*np.where(a,f[...,0],1-f[...,0])*np.where(b,f[...,1],1-f[...,1])*np.where(c,f[...,2],1-f[...,2])
    return o*2-1
def fbm(p,s,o=4):
    t=0;a=1;n=0
    for k in range(o): t=t+a*noise(p+k*7.3,s*2**k); n+=a; a*=.5
    return t/n
def hexc(h): return np.array([int(h[i:i+2],16) for i in (0,2,4)],float)/255
# ---------- objects: list of dict(v,f,mat,attr) -> atlas
def bake(parts,size,mats,name,ao_dist=.6,ao_samples=48,extra=None,island=.006,texel=None):
    """parts: [{'v','f','mat','a'(n,k),'smooth'}]; returns dict with flattened mesh+images. extra: meshes that only cast shade"""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    V=[];F=[];M=[];A=[];o=0;k=max([p['a'].shape[1] for p in parts if p.get('a') is not None]+[1])
    for i,p in enumerate(parts):
        a=p.get('a'); a=np.zeros((len(p['v']),k)) if a is None else np.pad(a,((0,0),(0,k-a.shape[1])))
        V.append(p['v']);F.append(p['f']+o);M+= [i]*len(p['f']);A.append(a);o+=len(p['v'])
    V=np.vstack(V);F=np.vstack(F);M=np.array(M);A=np.vstack(A)
    # Blender is z up: (x,-z,y)
    B=lambda v:np.stack([v[:,0],-v[:,2],v[:,1]],1)
    def add(nm,v,f):
        me=bpy.data.meshes.new(nm); me.from_pydata(B(v).tolist(),[],f.tolist()); me.update(); ob=bpy.data.objects.new(nm,me); bpy.context.collection.objects.link(ob); return ob
    ob=add('low',V,F); assert len(ob.data.polygons)==len(F)
    for e in (extra or []): add('x',*e)
    bpy.context.view_layer.objects.active=ob; ob.select_set(True)
    ob.data.polygons.foreach_set('use_smooth',[True]*len(F))
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=island,area_weight=.3); 
    bpy.ops.uv.average_islands_scale(); 
    try: bpy.ops.uv.pack_islands(margin=island,rotate=True)
    except Exception as e: print(e)
    bpy.ops.object.mode_set(mode='OBJECT')
    L=np.empty(len(F)*6,np.float32); ob.data.uv_layers.active.data.foreach_get('uv',L); UV=L.reshape(-1,3,2).astype(float)
    # AO
    sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=ao_samples; sc.cycles.use_denoising=False
    w=bpy.data.worlds.new('w'); sc.world=w; w.light_settings.distance=ao_dist
    im=bpy.data.images.new('ao',size//2,size//2); mt=bpy.data.materials.new('m'); mt.use_nodes=True; nd=mt.node_tree.nodes.new('ShaderNodeTexImage'); nd.image=im; mt.node_tree.nodes.active=nd; ob.data.materials.append(mt)
    bpy.ops.object.bake(type='AO',margin=8); ao=np.array(im.pixels[:]).reshape(size//2,size//2,4)[::-1,:,0]
    ao=np.asarray(Image.fromarray((ao*255).astype('uint8')).resize((size,size),Image.BICUBIC))/255.
    # raster
    N=vnormals(V,F); S=size; tri=np.full((S,S),-1); bc=np.zeros((S,S,3))
    P2=UV.copy(); P2[...,0]*=S; P2[...,1]=(1-P2[...,1])*S
    for t in range(len(F)):
        a,b,c=P2[t]; x0,y0=np.maximum(np.floor(P2[t].min(0)-1).astype(int),0); x1,y1=np.minimum(np.ceil(P2[t].max(0)+1).astype(int),S)
        if x1<=x0 or y1<=y0: continue
        d=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(d)<1e-9: continue
        X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5)
        u=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/d; w2=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/d; u0=1-u-w2; ok=(u0>-1e-4)&(u>-1e-4)&(w2>-1e-4)
        ys,xs=np.nonzero(ok); tri[ys+y0,xs+x0]=t; bc[ys+y0,xs+x0]=np.stack([u0,u,w2],-1)[ys,xs]
    m=tri>=0; T=tri[m]; W=bc[m]; ip=lambda X:np.einsum('ij,ijk->ik',W,X[F[T]])
    P=ip(V); Nn=ip(N); Nn/=np.linalg.norm(Nn,axis=1)[:,None]; At=ip(A)
    col=np.zeros((S,S,3)); hgt=np.zeros((S,S)); rg=np.ones((S,S))*.9
    c_=np.zeros((len(T),3));h_=np.zeros(len(T));r_=np.ones(len(T))*.9; pi=M[T]; aov=ao[m]
    for i,p in enumerate(parts):
        s=pi==i
        if s.any(): c_[s],h_[s],r_[s]=mats[p['mat']](P[s],Nn[s],At[s],aov[s])
    col[m]=c_;hgt[m]=h_;rg[m]=r_
    # normal from height, world units per texel along u and v
    e1=V[F[:,1]]-V[F[:,0]];e2=V[F[:,2]]-V[F[:,0]];d1=P2[:,1]-P2[:,0];d2=P2[:,2]-P2[:,0]; det=d1[:,0]*d2[:,1]-d2[:,0]*d1[:,1]; det=np.where(np.abs(det)<1e-9,1e-9,det)
    du=np.linalg.norm((e1*d2[:,1:]-e2*d1[:,1:])/det[:,None],axis=1); dv=np.linalg.norm((e2*d1[:,:1]-e1*d2[:,:1])/det[:,None],axis=1)
    def grad(ax):
        g=np.zeros((S,S)); r=np.roll(hgt,-1,ax);l=np.roll(hgt,1,ax);
        sm=lambda q:m&(np.roll(m,q,ax))
        # same material only
        pm=np.full((S,S),-1);pm[m]=pi; okr=sm(-1)&(np.roll(pm,-1,ax)==pm); okl=sm(1)&(np.roll(pm,1,ax)==pm)
        g=np.where(okr&okl,(r-l)/2,np.where(okr,r-hgt,np.where(okl,hgt-l,0))); return g[m]
    gx=grad(1)/np.maximum(du[T],1e-6); gy=grad(0)/np.maximum(dv[T],1e-6)   # gy: downwards in picture
    nx,ny=-gx,gy; nz=np.ones_like(nx); l=np.sqrt(nx*nx+ny*ny+1); nm=np.zeros((S,S,3)); nm[...,2]=1; nm[m]=np.stack([nx/l,ny/l,nz/l],1)
    # bleed colours outwards
    idx=distance_transform_edt(~m,return_distances=False,return_indices=True); 
    out={'v':V,'f':F,'uv':UV,'n':N,'part':M,'color':Image.fromarray((np.clip(col[idx[0],idx[1]],0,1)*255+.5).astype('uint8')),'normal':Image.fromarray(((nm[idx[0],idx[1]]*.5+.5)*255+.5).astype('uint8')),'rough':Image.fromarray((np.clip(rg[idx[0],idx[1]],0,1)*255).astype('uint8')),'fill':m.mean(),'texel':1/np.median(du)}
    print(name,len(F),'tris fill %.2f'%out['fill'],'px/stud %.0f'%out['texel']); return out
# ---------- glb
def glb(meshes,path,q=93,sizes=None):
    blob=bytearray();views=[];acc=[];images=[];tex=[];mats=[];ms=[]
    def view(b,t=None):
        while len(blob)%4: blob.append(0)
        v={'buffer':0,'byteOffset':len(blob),'byteLength':len(b)}
        if t: v['target']=t
        views.append(v);blob.extend(b);return len(views)-1
    def access(a,ct,ty,t=None,mm=False):
        x={'bufferView':view(a.tobytes(),t),'componentType':ct,'count':len(a),'type':ty}
        if mm: x['min']=a.min(0).tolist();x['max']=a.max(0).tolist()
        acc.append(x);return len(acc)-1
    def image(im,n):
        b=io.BytesIO();im.save(b,'JPEG',quality=q,subsampling=0);images.append({'bufferView':view(b.getvalue()),'mimeType':'image/jpeg','name':n});tex.append({'source':len(images)-1});return len(tex)-1
    for n,d in meshes.items():
        key=np.c_[d['f'].ravel(),np.round(d['uv'].reshape(-1,2)*65536).astype(int)];u,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True);inv=inv.ravel();vi=u[:,0]
        U=d['uv'].reshape(-1,2)[first].astype(np.float32);U[:,1]=1-U[:,1]
        at={'POSITION':access(d['v'][vi].astype(np.float32),5126,'VEC3',34962,True),'NORMAL':access(d['n'][vi].astype(np.float32),5126,'VEC3',34962),'TEXCOORD_0':access(U,5126,'VEC2',34962)}
        z=Image.new('L',d['rough'].size,0); s=d['color'].size[0]
        m={'name':n+'Mat','pbrMetallicRoughness':{'baseColorTexture':{'index':image(d['color'],n+'Color')},'metallicRoughnessTexture':{'index':image(Image.merge('RGB',(z,d['rough'],d.get('metal',z))).resize((s//2,s//2)),n+'Rough')},'metallicFactor':1,'roughnessFactor':1},'normalTexture':{'index':image(d['normal'],n+'Normal')}}
        mats.append(m);ms.append({'name':n,'primitives':[{'attributes':at,'indices':access(inv.astype(np.uint32),5125,'SCALAR',34963),'material':len(mats)-1}]})
    nodes=[{'name':'Root','children':list(range(1,len(ms)+1))}]+[{'name':n,'mesh':i} for i,n in enumerate(meshes)]
    g={'asset':{'version':'2.0','generator':'its-watching'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':nodes,'meshes':ms,'materials':mats,'textures':tex,'images':images,'accessors':acc,'bufferViews':views}
    while len(blob)%4: blob.append(0)
    g['buffers']=[{'byteLength':len(blob)}];j=json.dumps(g).encode();j+=b' '*(-len(j)%4)
    open(path,'wb').write(struct.pack('<III',0x46546C67,2,12+8+len(j)+8+len(blob))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(blob),0x004E4942)+bytes(blob));print(path,round((len(blob)+len(j))/1e6,2),'MB')
# ---------- preview
def render(path_glb,shots,out,res=(620,620),bg=.03,extra=None,power=1.):
    import bpy
    from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=path_glb)
    if extra: extra(bpy)
    sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=40;sc.cycles.use_denoising=True;sc.render.resolution_x,sc.render.resolution_y=res
    w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.5,.42,.35,1);w.node_tree.nodes['Background'].inputs[1].default_value=.35*power
    sc.view_settings.view_transform='Standard'
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c'));sc.collection.objects.link(cam);sc.camera=cam;cam.data.lens=50
    ims=[]
    lt=bpy.data.objects.new('l',bpy.data.lights.new('l','AREA'));sc.collection.objects.link(lt);lt.data.energy=420*power;lt.data.size=2;lt.data.color=(1,.86,.7)
    for eye,at in shots:
        c=lambda p:Vector((p[0],-p[2],p[1])); e,a=c(eye),c(at); cam.location=e; cam.rotation_euler=(a-e).to_track_quat('-Z','Y').to_euler()
        side=(a-e).cross(Vector((0,0,1))).normalized(); lt.location=e+side*-3+Vector((0,0,3.5)); lt.rotation_euler=(a-lt.location).to_track_quat('-Z','Y').to_euler()
        sc.render.filepath=TMP; bpy.ops.render.render(write_still=True); ims.append(Image.open(TMP).convert('RGB').copy())
    c=Image.new('RGB',(res[0]*len(ims),res[1]))
    for i,x in enumerate(ims): c.paste(x,(i*res[0],0))
    c.save(out)
