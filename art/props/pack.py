"""Joins several one-model GLB files into one: pack.py out.glb a.glb b.glb ..."""
import sys,json,struct
def read(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); m=struct.unpack('<I',b[20+n:24+n])[0]; return j,b[28+n:28+n+m]
def pack(out,files):
    G=None; blob=bytearray()
    for f in files:
        j,b=read(f)
        while len(blob)%4: blob.append(0)
        off=len(blob); blob.extend(b)
        for v in j['bufferViews']: v['byteOffset']=v.get('byteOffset',0)+off; v['buffer']=0
        if G is None: G=j; continue
        nv,na,ni,nt,nm,ns=[len(G[k]) for k in ('bufferViews','accessors','images','textures','materials','meshes')]
        for a in j['accessors']: a['bufferView']+=nv
        for i in j['images']: i['bufferView']+=nv
        for t in j['textures']: t['source']+=ni
        for m in j['materials']:
            p=m['pbrMetallicRoughness']; p['baseColorTexture']['index']+=nt; p['metallicRoughnessTexture']['index']+=nt; m['normalTexture']['index']+=nt
        for m in j['meshes']:
            for p in m['primitives']: p['indices']+=na; p['material']+=nm; p['attributes']={k:v+na for k,v in p['attributes'].items()}
        for n in j['nodes'][1:]: n['mesh']+=ns; G['nodes'].append(n); G['nodes'][0]['children'].append(len(G['nodes'])-1)
        for k in ('bufferViews','accessors','images','textures','materials','meshes'): G[k]+=j[k]
    while len(blob)%4: blob.append(0)
    G['buffers']=[{'byteLength':len(blob)}]; s=json.dumps(G).encode(); s+=b' '*(-len(s)%4)
    open(out,'wb').write(struct.pack('<III',0x46546C67,2,28+len(s)+len(blob))+struct.pack('<II',len(s),0x4E4F534A)+s+struct.pack('<II',len(blob),0x004E4942)+bytes(blob)); print(out,len(G['meshes']),round(len(blob)/1e6,2),'MB')
if __name__=='__main__': pack(sys.argv[1],sys.argv[2:])
