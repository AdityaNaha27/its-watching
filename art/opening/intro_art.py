"""The still pictures of the opening: the news, and the thirteenth floor being erased. python intro_art.py news plan panel sign advert"""
import numpy as np, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter as G, map_coordinates as MC
W,H=1024,768; S=2; Y,X=np.mgrid[0:H,0:W].astype(float)
F=lambda n,s:ImageFont.truetype(f'/home/claude/notes/f/{n}.ttf',int(s))
hx=lambda s:np.array([int(s[i:i+2],16) for i in(0,2,4)],float)
def nz(s,seed,o=5):
    r=np.random.default_rng(seed); z=np.zeros((H,W))
    for i in range(o): k=max(s*.5**i,.6); q=max(1,int(k//4)); n=G(r.standard_normal((H//q+2,W//q+2)),k/q); n/=n.std(); n=np.asarray(Image.fromarray(n.astype('f')).resize((W,H),Image.BICUBIC)) if q>1 else n[:H,:W]; z+=n*.55**i
    return z/z.std()
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def big(c=(0,0,0)): return Image.new('RGB',(W*S,H*S),c)
def arr(i): return np.asarray(i.resize((W,H),Image.LANCZOS) if i.size!=(W,H) else i,float)
def save(c,n): Image.fromarray(c.clip(0,255).astype('uint8')).save(n+'.png'); print(n)
P=lambda *v:tuple(int(t*S) for t in v)
def lay(c,ink,m): return c*(1-m[...,None])+hx(ink)*m[...,None]*(.5+.5*c/225.)
# ---------------------------------------------------------------- the news
def news():
    r=np.random.default_rng(4); im=big(); d=ImageDraw.Draw(im)
    a=np.zeros((H,W,3)); g=(Y/H)[...,None]; a[:]=hx('0b0e1c')*(1-g)+hx('2a2230')*g; cl=sm(-.4,1.8,nz(130,1)); a+=cl[...,None]*np.array([26,18,20])
    # smoke rolling off the roof, lit from below
    fx,fy=560,196
    sx=X-fx-(fy-Y).clip(0,None)*.75-26*nz(60,2); wid=46+(fy-Y).clip(0,None)*.55; smoke=np.exp(-(sx/wid)**2)*sm(fy+10,fy-20,Y)*(.55+.45*nz(26,3)).clip(0,1.3)*sm(-40,170,Y); lit=np.exp(-((fy-Y)/95.).clip(0,None)); a=a*(1-.85*smoke[...,None].clip(0,1))+smoke[...,None]*(np.array([58,50,52])*(1-lit[...,None])+np.array([235,112,38])*lit[...,None])
    im=Image.fromarray(a.clip(0,255).astype('uint8')).resize((W*S,H*S),Image.BICUBIC); d=ImageDraw.Draw(im)
    # the town
    x=-10
    while x<W: w=r.uniform(50,120); h=r.uniform(70,210); d.rectangle(P(x,600-h,x+w,640),fill=(13,13,20)); [d.rectangle(P(x+9+i*15,612-h+j*21,x+15+i*15,621-h+j*21),fill=(150,122,70) if r.random()<.16 else (22,22,30)) for i in range(int((w-14)//15)) for j in range(int((h-20)//21))]; x+=w+r.uniform(-4,10)
    # the Meridian, thirteen floors
    x0,x1,top,bot=415,665,150,668; fh=(bot-top)/13.; d.rectangle(P(x0,top,x1,bot),fill=(30,28,34)); d.polygon([*P(x1,top),*P(x1+46,top+20),*P(x1+46,bot),*P(x1,bot)],fill=(17,16,21)); d.rectangle(P(x0-7,top-8,x1+7,top+1),fill=(40,36,40)); d.rectangle(P(500,top-34,580,top-8),fill=(20,18,22))
    for f in range(13):
        y=top+f*fh
        for i in range(8):
            xx=x0+14+i*28.7; hot=f==0; c=(255,int(r.uniform(150,205)),int(r.uniform(50,90))) if hot else ((190,150,86) if r.random()<.2 else (13,13,18)); d.rectangle(P(xx,y+fh*.18,xx+18,y+fh*.80),fill=c)
        d.line(P(x0,y+fh,x1,y+fh),fill=(20,18,23),width=3)
    d.rectangle(P(510,bot-fh*.8,570,bot),fill=(92,74,48)); d.rectangle(P(0,bot,W,H),fill=(10,10,14))
    for cx,wd in ((180,150),(760,170)):                               # fire engines
        d.rounded_rectangle(P(cx,bot-34,cx+wd,bot+12),8*S,fill=(74,16,14)); d.rectangle(P(cx+wd-42,bot-27,cx+wd-8,bot-10),fill=(40,48,56)); d.line(P(cx+6,bot-42,cx+wd-50,bot-48),fill=(120,120,124),width=5); [d.ellipse(P(cx+u-11,bot+2,cx+u+11,bot+24),fill=(8,8,10)) for u in (28,wd-30)]; d.ellipse(P(cx+wd-34,bot-46,cx+wd-18,bot-34),fill=(255,90,70))
    for k in range(26): u=r.uniform(20,W-20); h=r.uniform(20,27); d.ellipse(P(u-4,bot+34-h,u+4,bot+42-h),fill=(6,6,9)); d.rounded_rectangle(P(u-7,bot+41-h,u+7,bot+60),5*S,fill=(6,6,9))
    a=arr(im); glow=np.zeros((H,W)); glow[int(top):int(top+fh),x0:x1]=1; glow=G(glow,28)*1.2+G(glow,70)*2.2+.0; a+=glow[...,None]*np.array([200,84,24]); 
    for cx in (328,900): a+=(np.exp(-(((X-cx)/120.)**2+((Y-bot+40)/70.)**2))*70)[...,None]*np.array([1,.16,.12])
    haze=sm(-.2,1.6,nz(90,8))*sm(620,120,Y)*.25; a=a*(1-haze[...,None])+haze[...,None]*np.array([120,64,40]); a=G(a,(1.1,1.1,0)); save(a,'news_photo')
    # how it looks on air: caption and an old screen
    im=Image.fromarray(a.clip(0,255).astype('uint8')).resize((W*S,H*S),Image.BICUBIC); d=ImageDraw.Draw(im); o=lambda s:F('oswald',s*S)
    d.rectangle(P(0,560,W,650),fill=(120,14,18)); d.rectangle(P(0,650,W,704),fill=(18,18,26)); d.rectangle(P(0,556,W,561),fill=(230,220,200)); d.text(P(52,605),'NINE DEAD IN 13TH FLOOR FIRE',font=o(56),fill=(250,244,232),anchor='lm'); d.text(P(52,677),'AMONG THEM, A MOTHER AND HER BABY SON',font=o(30),fill=(226,216,190),anchor='lm')
    d.rectangle(P(52,48,276,100),fill=(18,18,26)); d.rectangle(P(52,48,64,100),fill=(170,24,26)); d.text(P(80,74),'NIGHT REPORT',font=o(31),fill=(240,234,220),anchor='lm'); d.text(P(W-52,74),'FIRE BEGAN AT 1:13 AM',font=o(27),fill=(240,234,220),anchor='rm'); a=arr(im)
    save(tube(a),'news'); b=a.copy(); b[651:704]=np.array([18,18,26]); save(tube(b),'news_a')
def tube(a):
    """an old television: colours apart, lines, a tired picture"""
    a=G(a,(0,1.0,0)); y=a.mean(2,keepdims=True); a=y+(np.stack([np.roll(a[...,0],3,1),a[...,1],np.roll(a[...,2],-3,1)],-1)-y)*.88; r=np.random.default_rng(1); a=a*1.06+8; a+=G(r.standard_normal((H,W)),(0.3,1.1))[...,None]*15; a*=(.86+.14*np.cos(Y*np.pi))[...,None]; a*=(1+.05*np.sin(Y/H*9+1))[...,None]
    u,v=(X/W-.5)*2,(Y/H-.5)*2; q=1+.045*(u*u+v*v); mx,my=(u*q*.5+.5)*W,(v*q*.5+.5)*H; a=np.stack([MC(a[...,k],[my,mx],order=1,cval=0) for k in range(3)],-1); a*=(1-.42*np.clip((u*u+v*v)/2,0,1)**1.4)[...,None]; e=np.maximum(np.abs(u*q),np.abs(v*q)); return a*sm(1.,.985,e)[...,None]
# ---------------------------------------------------------------- the plan
def sheet(tone,seed):
    c=np.ones((H,W,3))*hx(tone)*(1+.03*nz(170,seed)+.012*nz(2,seed+1,2))[...,None]; e=np.minimum(np.minimum(X,W-X),np.minimum(Y,H-Y)); c*=1-(.32*np.exp(-e/60.)*(.8+.3*nz(80,seed+2)).clip(.1,1.5))[...,None]*np.array([.7,1,1.35])
    for p in (W*.335,W*.67): t=X-p+2*nz(150,seed+3); c*=(1-.10*np.exp(-(t/2.)**2)-.03*np.exp(-np.abs(t)/16.)*np.sign(t))[...,None]
    return c*sm(0,3,e)[...,None]
def drawn(paint,seed,amp=1.3):
    """what paint(d) draws, in a slightly unsteady hand"""
    m=Image.new('L',(W*S,H*S)); paint(ImageDraw.Draw(m)); m=arr(m)/255.; return MC(m,[Y+amp*.5*nz(34,seed),X+amp*.5*nz(34,seed+1)],order=1)*(.80+.16*nz(3,seed+2,2)).clip(.3,1)
BX0,BX1,BT,BB=392,632,104,650; FH=(BB-BT)/13.
def house(d,a,b,win=True):
    """floors a..b-1 counted from the top"""
    for f in range(a,b):
        y=BT+f*FH; d.line(P(BX0,y,BX0,y+FH),fill=255,width=9); d.line(P(BX1,y,BX1,y+FH),fill=255,width=9); d.line(P(BX0,y+FH,BX1,y+FH),fill=240,width=5)
        if win: [(d.rectangle(P(BX0+15+i*27.6,y+FH*.2,BX0+33+i*27.6,y+FH*.78),outline=235,width=4),d.line(P(BX0+24+i*27.6,y+FH*.2,BX0+24+i*27.6,y+FH*.78),fill=170,width=2)) for i in range(8) if not (f==12 and i in (3,4))]
        n=13-f; d.line(P(BX1+14,y+FH*.5,BX1+60,y+FH*.5),fill=120,width=2); d.text(P(BX1+72,y+FH*.5),str(n),font=F('architects-daughter',29*S),fill=255,anchor='lm')
def roof(d,y): d.line(P(BX0-9,y,BX1+9,y),fill=255,width=10); d.line(P(BX0-9,y-7,BX1+9,y-7),fill=240,width=5); d.rectangle(P(476,y-34,548,y-7),outline=240,width=7)
def plan():
    c=sheet('d8cfae',20); k='2c3040'; f=lambda s:F('architects-daughter',s*S)
    def rest(d):
        house(d,1,13); d.line(P(BX0-120,BB,BX1+120,BB),fill=235,width=5); [d.line(P(u,BB+4,u-14,BB+18),fill=120,width=2) for u in range(BX0-110,BX1+120,17)]
        d.rectangle(P(484,BB-FH*.86,540,BB),outline=235,width=4); d.line(P(512,BB-FH*.86,512,BB),fill=200,width=2); d.rectangle(P(24,24,W-24,H-24),outline=170,width=3); d.line(P(24,696,W-24,696),fill=170,width=3)
        d.text(P(50,720),'THE MERIDIAN',font=f(34),fill=240,anchor='lm'); d.text(P(W-50,720),'FRONT ELEVATION   SHEET 1',font=f(23),fill=210,anchor='rm'); d.line(P(BX0-44,BT+FH,BX0-44,BB),fill=150,width=2); [d.line(P(BX0-52,y,BX0-36,y),fill=170,width=2) for y in (BT+FH,BB)]
    top=lambda d:(house(d,0,1),roof(d,BT))
    a=lay(c,k,drawn(rest,30)); b=lay(a,k,drawn(top,33)); save(b,'plan_13')
    # rubbed out: a clean pale patch, the ghost of the lines, crumbs, grey smears. A new roof one floor lower, in red
    m=drawn(top,33); u=(X-512)/178.; v=(Y-(BT+4))/52.; patch=sm(1.15,.8,np.hypot(u,v)+.13*nz(40,40)); a2=a*(1+.13*patch*(.8+.3*nz(9,41)).clip(0,1.4))[...,None]; a2=lay(a2,k,m*.20*(.6+.6*nz(14,42)).clip(0,1.3)); st=sm(.4,1.6,nz(3,44)+0*X)*0
    sw=np.zeros((H,W)); r=np.random.default_rng(6)
    for j in range(13): y0=BT-36+j*6.5; x=r.uniform(330,390); L=r.uniform(210,300); t=((X-x)/L).clip(0,1); yy=y0+7*np.sin(t*3.1)*(-1)**j; sw=np.maximum(sw,np.exp(-((Y-yy)/3.)**2)*sm(0,.1,t)*sm(1,.85,t)*r.uniform(.3,1))
    a2=lay(a2,'4a4c58',sw*.17*(.7+.5*nz(5,45)).clip(0,1.4)); q=Image.new('L',(W*S,H*S)); d=ImageDraw.Draw(q)
    for _ in range(85): x,y=r.normal(545,105),min(r.normal(172,36),260); L=r.uniform(2,8); w_=r.uniform(1.2,2.8); an=r.uniform(0,3.1); d.line(P(x,y,x+L*np.cos(an),y+L*np.sin(an)),fill=int(r.uniform(130,240)),width=int(w_*S))
    q=arr(q)/255.; sh=np.roll(q,(2,2),(0,1)); a2*=(1-.22*G(sh,1.))[...,None]; a2=a2*(1-q[...,None])+q[...,None]*np.array([150,120,116])
    save(a2,'plan_rubbed')
    red=lambda d:(roof(d,BT+FH),d.line(P(BX1+60,BT-12+FH*.5,BX1+60,BT-12+FH*.5),fill=0))
    a2=lay(a2,'a3231d',drawn(red,36)*.95); note=lambda d:(d.text(P(BX0-66,BT+FH+40),'12 FLOORS',font=f(56),fill=250,anchor='rm'),d.line(P(BX0-318,BT+FH+80,BX0-70,BT+FH+74),fill=255,width=9)); a2=lay(a2,'a3231d',drawn(note,38)*.95); save(a2,'plan_12')
# ---------------------------------------------------------------- the lift buttons
def metal(tone,seed,brush=1.):
    n=np.random.default_rng(seed).standard_normal((H,W)); st=G(n,(.7,46)); st/=st.std(); return np.ones((H,W,3))*hx(tone)*(1+.045*brush*st+.05*nz(210,seed+1)-.05*sm(.6,2.,nz(30,seed+2)))[...,None]*(1.12-.30*(Y/H))[...,None]
def bump(c,m,h=3.,w=1.6):
    """raised where m is 1, lit from above left"""
    q=G(m,w); gx,gy=np.gradient(q,axis=1),np.gradient(q,axis=0); return c*(1+np.clip(-(gx+gy)*h,-.55,.75))[...,None]
def disc(cx,cy,r,soft=1.2): return sm(r+soft,r-soft,np.hypot(X-cx,Y-cy))
def button(c,cy,t,cx=512):
    sh=G(disc(cx+7,cy+11,88),9); c=c*(1-.55*sh)[...,None]; ring=disc(cx,cy,88); c=c*(1-ring[...,None])+hx('b08a4a')*ring[...,None]*(1+.35*np.cos(np.arctan2(Y-cy,X-cx)*2+.8))[...,None]*.85; ins=disc(cx,cy,74); face=np.ones((H,W,3))*hx('e6dcc0')*(1.06-.22*np.hypot(X-cx+24,Y-cy+26)/88.)[...,None]*(1+.02*nz(24,71))[...,None]; c=c*(1-G(disc(cx,cy,77),1.5)*.6)[...,None]; c=c*(1-ins[...,None])+face*ins[...,None]
    im=Image.new('L',(W*S,H*S)); ImageDraw.Draw(im).text(P(cx,cy+2),t,font=F('oswald',74*S),fill=255,anchor='mm'); return lay(c,'1c1714',arr(im)/255.*.92)
def screw(c,cx,cy,an):
    c=c*(1-.5*G(disc(cx+2,cy+4,13),3))[...,None]; q=disc(cx,cy,12); c=c*(1-q[...,None])+hx('8f7a52')*q[...,None]*(1.2-.5*((X-cx)*.5+(Y-cy)*.8)/12.).clip(.4,1.7)[...,None]; u=(X-cx)*np.sin(an)-(Y-cy)*np.cos(an); return c*(1-.75*sm(2.6,1.4,np.abs(u))*q)[...,None]
def panel():
    c=metal('6d5836',60); e=np.minimum(np.minimum(X-262,762-X),np.minimum(Y+40,H+40-Y)); pl=sm(-1.5,1.5,e); wall=np.ones((H,W,3))*hx('2c1c12')*(1+.16*G(np.random.default_rng(5).standard_normal((H,W)),(60,1.2))/.05*.35+.05*nz(60,64))[...,None]; wall*=(1-.6*G(np.roll(pl,(6,8),(0,1)),12))[...,None]; c=wall*(1-pl[...,None])+c*pl[...,None]; c=bump(c,pl,2.4)
    base=button(button(c,386,'12'),626,'11'); full=button(base,146,'13'); save(full*light(),'panel_13')
    # taken out: a dark hole with two cut wires, paler metal where the ring kept it clean
    clean=disc(512,146,92,5); a=base*(1+.42*clean)[...,None]; ed=np.abs(np.hypot(X-512,Y-146)-92); a*=(1-.35*np.exp(-(ed/3.)**2))[...,None]; hole=disc(512,146,60); a=a*(1-hole[...,None])+np.array([9,7,6])*hole[...,None]; a=bump(a,1-hole,1.8)
    im=Image.new('RGBA',(W*S,H*S)); d=ImageDraw.Draw(im)
    for col,p in (((120,34,28),[(500,190),(490,150),(470,166),(462,222)]),((52,60,92),[(524,192),(534,140),(556,160),(560,236)])): t=np.linspace(0,1,120)[:,None]; q=[np.array(v,float) for v in p]; B=(1-t)**3*q[0]+3*(1-t)**2*t*q[1]+3*(1-t)*t*t*q[2]+t**3*q[3]; [d.ellipse(P(x-4,y-4,x+4,y+4),fill=col+(255,)) for x,y in B]; x,y=B[-1]; d.line(P(x,y,x,y+13),fill=(200,150,96,255),width=5)
    w=np.asarray(im.resize((W,H),Image.LANCZOS),float); m=w[...,3]/255.; a*=(1-.45*G(np.roll(m,(5,5),(0,1)),3))[...,None]; a=a*(1-m[...,None])+w[...,:3]*m[...,None]; save(a*light(),'panel_hole')
    # and covered up
    q=((np.abs(X-512)<104)&(np.abs(Y-146)<96)).astype(float); q=G(q,1.); b=base*(1-.55*G(np.roll(q,(7,6),(0,1)),7))[...,None]; b=b*(1-q[...,None])+metal('8b7347',66,1.3)*1.12*q[...,None]; b=bump(b,q,2.6); [b:=screw(b,512+u*86,146+v*70,an) for u,v,an in ((-1,-1,.4),(1,-1,1.9),(-1,1,2.6),(1,1,1.1))]; save(b*light(),'panel_plate')
def light(): return (.42+.78*np.exp(-(((X-470)/430.)**2+((Y-250)/420.)**2)))[...,None]*np.array([1.06,1.,.88])
# ---------------------------------------------------------------- the floor sign, as it hangs in the lobby now
ROWS=['13     Flats 13A to 13H','12     Flats 12A to 12H','11     Flats 11A to 11H','10     Flats 10A to 10H']
def sign():
    wood=np.ones((H,W,3))*hx('1f1712')*(1+.10*G(np.random.default_rng(9).standard_normal((H,W)),(1.,60))/.05*.4+.05*nz(120,80))[...,None]; fr=np.minimum(np.minimum(X-70,W-70-X),np.minimum(Y-54,H+90-Y)); fm=sm(-1,1,fr); im_=sm(-1,1,fr-26); c=np.ones((H,W,3))*hx('2a1a10'); c=c*(1-.5*0); gold=metal('8d6a34',84,.6); c=c*(1-fm[...,None])+gold*fm[...,None]; c=bump(c,fm,2.2); c=c*(1-im_[...,None])+wood*im_[...,None]; c=bump(c,1-im_,1.6)
    def row(i,extra=()):
        im=Image.new('L',(W*S,H*S)); d=ImageDraw.Draw(im); d.text(P(150,232+i*132),ROWS[i],font=F('special-elite',56*S),fill=255,anchor='lm'); return arr(im)/255.
    hd=Image.new('L',(W*S,H*S)); ImageDraw.Draw(hd).text(P(W/2,136),'THE MERIDIAN',font=F('special-elite',50*S),fill=255,anchor='mm')
    def put(c,m,t='d8b878'): c=c*(1-.6*G(np.roll(m,(3,3),(0,1)),1.6))[...,None]; c=c*(1-m[...,None])+hx(t)*m[...,None]*(1+.10*nz(30,86))[...,None]; return bump(c,m,.9,1.)
    b=put(c,arr(hd)/255.); 
    for i in (1,2,3): b=put(b,row(i))
    m=row(0); save(put(b,m)*light(),'sign_13'); gh=b*(1+(.85*G(m,1.2)*(.75+.3*nz(9,88)).clip(.1,1.3)))[...,None]                                             # paler where the letters kept the light off
    sc=np.zeros((H,W)); r=np.random.default_rng(12)
    for _ in range(64): x,y=r.uniform(140,820),r.normal(232,20); L=r.uniform(20,90); an=r.normal(.05,.22); u=(X-x)*np.cos(an)+(Y-y)*np.sin(an); v=-(X-x)*np.sin(an)+(Y-y)*np.cos(an); sc=np.maximum(sc,np.exp(-(v/1.0)**2)*sm(0,6,u)*sm(L,L-14,u)*r.uniform(.2,.9))
    bits=m*sm(1.15,1.5,nz(11,89)+.4*nz(3,90)); gh=gh+(sc*(.6+.5*nz(4,91)).clip(0,1.4))[...,None]*np.array([78,58,38]); gh=put(gh,bits); save(gh*light(),'sign_gone')
# ---------------------------------------------------------------- the advert
def advert():
    im=big(); d=ImageDraw.Draw(im); 
    for y in range(H*S): t=y/(H*S); d.line((0,y,W*S,y),fill=tuple(int(a*(1-t)+b*t) for a,b in zip((244,168,92),(250,222,166))))
    cx,cy=512,330
    for k in range(24): a0=k*np.pi/12; d.polygon([*P(cx,cy),*P(cx+1100*np.cos(a0),cy+1100*np.sin(a0)),*P(cx+1100*np.cos(a0+np.pi/24),cy+1100*np.sin(a0+np.pi/24))],fill=(247,190,116))
    d.ellipse(P(cx-190,cy-190,cx+190,cy+190),fill=(253,236,190))
    r=np.random.default_rng(3); x=-20
    while x<W: w=r.uniform(60,120); h=r.uniform(60,170); d.rectangle(P(x,560-h,x+w,600),fill=(222,132,84)); x+=w
    d.rectangle(P(0,556,W,H),fill=(28,66,70)); x0,x1,bot,n=402,622,560,12; top=130; fh=(bot-top)/n
    d.polygon([*P(x1,top),*P(x1+48,top+20),*P(x1+48,bot),*P(x1,bot)],fill=(150,60,44)); d.rectangle(P(x0,top,x1,bot),fill=(236,226,200)); d.rectangle(P(x0-12,top-14,x1+12,top),fill=(28,66,70)); d.rectangle(P(470,top-34,554,top-14),fill=(28,66,70))
    for f in range(n):
        for i in range(7): xx=x0+15+i*28.4; y=top+f*fh; d.rounded_rectangle(P(xx,y+fh*.2,xx+19,y+fh*.8),3*S,fill=(250,196,96) if (f*5+i*3)%7<2 else (64,120,124)) if f<11 else None
        d.line(P(x0,top+f*fh+fh,x1,top+f*fh+fh),fill=(206,190,158),width=3)
    y=top+11*fh; d.rectangle(P(x0,y+3,x1,bot),fill=(206,190,158)); d.polygon([*P(x0+44,y+6),*P(x1-44,y+6),*P(x1-26,y+20),*P(x0+26,y+20)],fill=(178,48,38)); d.rectangle(P(488,y+20,536,bot),fill=(60,40,30))
    for px in (330,250,712,800):                                    # round little trees
        d.rectangle(P(px-4,520,px+4,562),fill=(92,58,40)); d.ellipse(P(px-30,462,px+30,534),fill=(54,110,84)); d.ellipse(P(px-22,466,px+8,506),fill=(74,136,100))
    d.text(P(W/2,628),'The Meridian',font=F('pacifico',84*S),fill=(253,236,190),anchor='mm'); d.text(P(W/2,712),'TWELVE FLOORS OF COMFORT',font=F('limelight',42*S),fill=(247,190,116),anchor='mm')
    rb=Image.new('RGBA',(W*S,H*S)); q=ImageDraw.Draw(rb); q.ellipse(P(752,40,948,236),fill=(178,48,38,255)); q.ellipse(P(764,52,936,224),outline=(253,236,190,255),width=5); q.text(P(850,118),'NOW',font=F('limelight',46*S),fill=(253,236,190,255),anchor='mm'); q.text(P(850,164),'OPEN',font=F('limelight',46*S),fill=(253,236,190,255),anchor='mm'); rb=rb.rotate(10,Image.BICUBIC,center=P(850,138)); im.paste(rb,(0,0),rb)
    a=arr(im); a=a*(1+.035*nz(2,95,2)+.03*nz(120,96))[...,None]; w=sm(1.5,2.2,nz(5,97)+.5*nz(60,98)); a=a*(1-.35*w[...,None])+w[...,None]*.35*np.array([238,222,184]); e=np.minimum(np.minimum(X,W-X),np.minimum(Y,H-Y)); a*=(1-.25*np.exp(-e/50.))[...,None]; save(a*np.array([.97,.94,.86]),'advert')
def sprites():
    """the lift button that falls out, and the eraser"""
    a=np.asarray(Image.open('panel_13.png').convert('RGB')).astype(float); m=sm(89.5,87,np.hypot(X-512,Y-146)); o=np.dstack([a,m*255])[146-100:146+100,412:612]; Image.fromarray(o.clip(0,255).astype('uint8'),'RGBA').save('button.png')
    im=Image.new('RGBA',(400*3,220*3)); d=ImageDraw.Draw(im); q=lambda *v:tuple(int(t*3) for t in v); d.rounded_rectangle(q(30,40,370,180),26*3,fill=(206,128,126,255)); d.rounded_rectangle(q(30,40,150,180),26*3,fill=(120,104,108,255)); d.rectangle(q(128,40,300,180),fill=(44,74,112,255)); d.rectangle(q(128,40,140,180),fill=(232,222,196,255)); d.rectangle(q(288,40,300,180),fill=(232,222,196,255)); im=im.resize((400,220),Image.LANCZOS); e=np.asarray(im).astype(float); g=np.linspace(1.14,.72,220)[:,None,None]; n=G(np.random.default_rng(2).standard_normal((220,400)),1.2)[...,None]; e[...,:3]*=g*(1+.12*n); Image.fromarray(e.clip(0,255).astype('uint8'),'RGBA').rotate(-14,Image.BICUBIC,expand=True).save('eraser.png')
if __name__=='__main__':
    for n in sys.argv[1:]: globals()[n]()
