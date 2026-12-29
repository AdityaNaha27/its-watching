import numpy as np, cv2, subprocess, sys
from PIL import Image, ImageDraw, ImageFont
from scipy.io import wavfile
F=lambda n,s:ImageFont.truetype(f'/home/claude/notes/f/{n}.ttf',int(s)); sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
PW,PH=1920,1080; CREAM=(240,226,192)
def panel(n,poly,cx,cy,z):
    """A picture cut to a slanted shape, with a cream edge."""
    im=Image.open(f'p_{n}.png'); w,h=im.size; xs=[p[0] for p in poly]; ys=[p[1] for p in poly]; mx,my=(min(xs)+max(xs))/2,(min(ys)+max(ys))/2
    pic=Image.new('RGB',(PW,PH)); r=im.resize((int(w*z),int(h*z)),Image.LANCZOS); ox=int(np.clip(mx-cx*z,max(xs)-w*z,min(xs))); oy=int(np.clip(my-cy*z,max(ys)-h*z,min(ys))); pic.paste(r,(ox,oy))
    m=Image.new('L',(PW*2,PH*2)); ImageDraw.Draw(m).polygon([(x*2,y*2) for x,y in poly],fill=255); m=m.resize((PW,PH),Image.LANCZOS)
    e=Image.new('L',(PW*2,PH*2)); d=ImageDraw.Draw(e); q=[(x*2,y*2) for x,y in poly]; d.line(q+q[:2],fill=255,width=14,joint='curve'); e=e.resize((PW,PH),Image.LANCZOS); pic.paste(CREAM,(0,0),e)
    a=np.maximum(np.asarray(m),np.asarray(e)); return np.dstack([np.asarray(pic),a]).astype(np.float32),(mx,my),(ox,oy,z)
def caption(t,x,y,size,ang=-1.5,hot=False):
    f=F('special-elite',size); b=f.getbbox(t); w,h=b[2]-b[0]+size*1.1,size*1.75; im=Image.new('RGBA',(int(w)+40,int(h)+40)); d=ImageDraw.Draw(im); d.rectangle((24,24,20+w+4,20+h+4),fill=(0,0,0,170)); d.rectangle((16,16,16+w,16+h),fill=(*CREAM,255),outline=(14,9,8,255),width=5); d.text((16+w/2,16+h/2+size*.08),t,font=f,fill=(120,14,12,255) if hot else (22,14,12,255),anchor='mm'); im=im.rotate(ang*-1,Image.BICUBIC,expand=True)
    o=Image.new('RGBA',(PW,PH)); o.paste(im,(int(x-im.width/2),int(y-im.height/2))); return np.asarray(o).astype(np.float32),(x,y),None
g=26
A=panel('building',[(40,40),(700,40),(610,1040),(40,1040)],800,455,1.12)
B=panel('calm',[(700+g,40),(1880,40),(1880,498),(700+g-47,556)],640,390,.80)
C12=panel('c12',[(676,584),(1880,524),(1880,1040),(610+g,1040)],760,520,.86); C13=panel('c13',[(676,584),(1880,524),(1880,1040),(610+g,1040)],760,520,.86)
D=panel('outbreak',[(40,40),(1020,40),(958,500),(40,556)],760,400,.78)
E=panel('run',[(40,584),(954,528),(886,1040),(40,1040)],790,620,.68)
M=panel('mother',[(1020+g,40),(1880,40),(1880,1040),(886+g,1040)],760,470,1.12)
P1=[(.72,A),(1.5,caption('The Meridian, many years ago.',318,962,33)),(2.26,B),(3.02,caption('The thirteenth floor.',1610,104,36,1.2)),(3.82,C12)]
P2=[(8.42,D),(10.74,E),(12.86,M),(13.12,caption('"My baby!"',1610,930,72,-3,True))]
def put(base,item,t,at):
    img,(mx,my),_=item; u=t-at
    if u<0: return base
    k=np.exp(-u*17); z=1+.16*k; an=1.2*k
    if k>.004: M_=cv2.getRotationMatrix2D((mx,my),an,z); img=cv2.warpAffine(img,M_,(PW,PH),flags=cv2.INTER_LINEAR)
    a=img[...,3:]/255*min(1,u/.05+.35); return base*(1-a)+img[...,:3]*a
cache={}
def page(items,t,key):
    done=tuple(i for i,(at,_) in enumerate(items) if t-at>.35); k=(key,done)
    if k not in cache:
        b=np.zeros((PH,PW,3),np.float32); b[:]=(9,7,8)
        for i in done: b=put(b,items[i][1],99,0)
        cache[k]=b
    b=cache[k]
    for i,(at,it) in enumerate(items):
        if i not in done: b=put(b,it,t,at)
    return b
def view(b,cx,cy,z,OW=1280,OH=720): s=OW/PW*z; M_=np.float32([[s,0,OW/2-cx*s],[0,s,OH/2-cy*s]]); return cv2.warpAffine(b,M_,(OW,OH),flags=cv2.INTER_AREA if z<1.05 else cv2.INTER_CUBIC)
NEWS,FPS=16.3,30
def frame(t,lift):
    if t<.72: return lift*(1-sm(.05,.6,t))
    jolt=lambda hits,amp:sum(amp*np.exp(-(t-h)*15)*np.sin((t-h)*70) for h in hits if t>=h)
    if t<8.42:
        items=P1[:4]+[(3.82,C13 if t>=7.05 else C12)]; b=page(items,t,'1b' if t>=7.05 else '1'); u=sm(5.75,6.75,t); z=.955+.006*t; cx,cy=960,540; ox,oy,k=C12[2]; tx,ty=ox+782*k,oy+490*k
        return view(b,cx+(tx-cx)*u,cy+(ty-cy)*u+jolt([.72,2.26,3.82],7),z+(2.0-z+.05*max(t-6.7,0))*u)
    b=page(P2,t,'2'); u=sm(14.1,16.4,t); z=.965+.005*(t-8.4); return view(b,960+(1190-960)*u,540+25*u+jolt([8.42,10.74,12.86],7)+jolt([13.44,14.18,14.76],5),z+.27*u)*(1-sm(15.45,16.2,t))
if __name__=='__main__':
    if sys.argv[1:]:
        L=np.zeros((720,1280,3)); fs=[Image.fromarray(frame(float(t),L).clip(0,255).astype('uint8')) for t in sys.argv[1:]]; o=Image.new('RGB',(1290*2,730*((len(fs)+1)//2))); [o.paste(f,((i%2)*1290,(i//2)*730)) for i,f in enumerate(fs)]; o.save('t.png')
