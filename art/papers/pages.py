"""The papers players can read, each drawn as one picture. python pages.py log letter"""
import numpy as np, sys, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter as G, map_coordinates as MC, distance_transform_edt as D
W,H=1536,2048; Y,X=np.mgrid[0:H,0:W].astype(float)
hx=lambda s:np.array([int(s[i:i+2],16) for i in(0,2,4)],float)
def nz(s,seed,o=5,rx=1.,g=.5):
    r=np.random.default_rng(seed); z=np.zeros((H,W))
    for i in range(o):
        k=max(s*g**i,.6); q=max(1,int(k//4)); h,w=H//q+2,W//q+2; n=G(r.standard_normal((h,w)),(k/q,k/q*rx)); n/=n.std()
        if q>1: n=np.asarray(Image.fromarray(n.astype('f')).resize((W,H),Image.BICUBIC))
        else: n=n[:H,:W]
        z+=n*.55**i
    return z/z.std()
def sm(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def font(n,s): return ImageFont.truetype(f'/home/claude/notes/f/{n}.ttf',int(s))
# ---- paper
def paper(tone,seed,folds=(),margin=34,rough=5,fox=.5,stain=.6,scorch=1.):
    e=np.minimum(np.minimum(X,W-1-X),np.minimum(Y,H-1-Y))-margin
    cr=np.minimum(np.minimum(np.hypot(X-margin,Y-margin),np.hypot(W-margin-X,Y-margin)),np.minimum(np.hypot(X-margin,H-margin-Y),np.hypot(W-margin-X,H-margin-Y)))
    e=e+rough*nz(70,seed)+rough*.45*nz(9,seed+1,3)-np.clip(46-cr,0,46)*.55*(1+.5*nz(60,seed+9,2))
    f=nz(260,seed+2,4); fib=nz(3,seed+3,3,3.); gr=nz(1.2,seed+4,2)
    c=hx(tone)[None,None]*(1+.045*f+.020*fib+.014*gr)[...,None]
    b=np.exp(-np.clip(e,0,None)/95.)*(.75+.35*nz(130,seed+5)).clip(.1,1.6); c*=1-.50*scorch*b[...,None]*np.array([.55,.85,1.25])*.8
    b=np.exp(-np.clip(e,0,None)/10.); c*=1-.38*scorch*b[...,None]*np.array([.7,1,1.2])
    st=nz(330,seed+6,5); m=sm(1.0,1.12,st); rim=np.exp(-((st-1.04)/.028)**2); c*=1-stain*(.15*m+.26*rim*(.7+.3*nz(40,seed+7)))[...,None]*np.array([.65,1.,1.45])
    r=np.random.default_rng(seed+8)
    for k in range(int(150*fox)):
        x,y,q=r.uniform(0,W),r.uniform(0,H),r.uniform(2,11)**1.0; x0,x1,y0,y1=[int(v) for v in (max(x-40,0),min(x+40,W),max(y-40,0),min(y+40,H))]; d=np.hypot(X[y0:y1,x0:x1]-x,Y[y0:y1,x0:x1]-y); c[y0:y1,x0:x1]*=1-(r.uniform(.1,.3)*np.exp(-(d/q)**2))[...,None]*np.array([.6,1,1.4])
    h=1.1*nz(120,seed+11,4)
    for ax,p in folds:
        t=(X if ax=='x' else Y)-p*(W if ax=='x' else H)+5*nz(200,seed+12,2); s=np.exp(-(t/3.2)**2); wear=.6*s*sm(.2,1.4,nz(26,seed+13)); c*=1-.26*(s*(.7+.3*nz(18,seed+14)))[...,None]; c+=(hx('efe4c6')-c)*(.5*wear)[...,None]; h+=9*np.exp(-np.abs(t)/60.)*(1 if p<.5 else -1)*np.sign(t+.01)
    # creases
    pts=r.uniform(0,1,(16,2))*[W,H]; dd=np.sort(np.stack([np.hypot(X-a+16*0,Y-b_) for a,b_ in pts]),0); k=np.exp(-((dd[1]-dd[0]+10*nz(40,seed+15,3))/4.)**2)*sm(-.3,.9,nz(230,seed+16,2)); c*=1-.11*k[...,None]; h+=dd[0]/75.
    gx=np.gradient(G(h,2.),axis=1); gy=np.gradient(G(h,2.),axis=0); c*=(1+np.clip(-(gx+gy)*.55,-.16,.13))[...,None]
    return c,sm(-1.,1.2,e)
def lay(p,ink,mask,k=1.):  return p*(1-(mask*k)[...,None])+hx(ink)*(mask*k)[...,None]*(.55+.45*(p/215.)) 
def soak(mask,seed,uneven=.25,bleed=.8):
    # ink takes unevenly and creeps along the fibres
    m=np.maximum(mask,.55*G(mask,bleed*1.6)); return (m*(1-uneven*sm(-.4,1.6,nz(17,seed,4)))*(1-.12*nz(2,seed+1,2))).clip(0,1)
def words(d,x,y,text,fn,r,shake=0.,gap=1.):
    """one line of handwriting, word by word; returns the end"""
    for w in text.split(' '):
        if w:
            L=d.im if hasattr(d,'im') else d; bb=fn.getbbox(w); q=Image.new('L',(bb[2]+90,int(fn.size*2.6))); ImageDraw.Draw(q).text((40,fn.size*.55),w,font=fn,fill=255); a=r.normal(0,.5+1.5*shake); q=q.rotate(a,Image.BICUBIC,center=(40,fn.size*1.3)); 
            Image.Image.paste(d,255,(int(x-40),int(y-fn.size*.55+r.normal(0,1.6+5*shake))),q); x+=fn.getlength(w)
        x+=fn.getlength(' ')*gap*r.uniform(.85,1.2)
    return x
def wrap(t,fn,w,gap=1.):
    out=[];l=''
    for q in t.split(' '):
        n=(l+' '+q).strip()
        if fn.getlength(n)+fn.getlength(' ')*(gap-1)*n.count(' ')>w and l: out.append(l); l=q
        else: l=n
    return out+[l]
def tremble(m,amp,seed):
    dx=amp*(.6*nz(9,seed,2)+.6*nz(26,seed+1,2)); dy=amp*(.7*nz(8,seed+2,2)+.5*nz(24,seed+3,2)); return MC(m,[Y+dy,X+dx],order=1)
# ---- a hand, pressed down and dragged
def capd(px,py,a,b,ra,rb):
    d=np.subtract(b,a); t=np.clip(((px-a[0])*d[0]+(py-a[1])*d[1])/(d@d),0,1); return np.hypot(px-a[0]-t*d[0],py-a[1]-t*d[1])-(ra+(rb-ra)*t),t
def elld(px,py,c,rx,ry,an):
    s,co=np.sin(an),np.cos(an); u=(px-c[0])*co+(py-c[1])*s; v=-(px-c[0])*s+(py-c[1])*co; k=np.hypot(u/rx,v/ry); return (k-1)*min(rx,ry)
def hand(cx,cy,S,tilt,seed,smear):
    """pressure 0..1 of a right hand, palm at cx,cy, S = palm width"""
    a=np.radians(tilt); jx,jy=.030*S*nz(60,seed,3),.030*S*nz(60,seed+1,3); x=((X-cx+jx)*np.cos(a)+(Y-cy+jy)*np.sin(a))/S; y=(-(X-cx+jx)*np.sin(a)+(Y-cy+jy)*np.cos(a))/S
    f=np.full((H,W),-1.); rid=np.zeros((H,W)); own=np.full((H,W),9.)
    def pad(d,soft,ph,fld):
        nonlocal f,rid,own
        p=sm(soft,-soft,d); nearer=d<own; rid=np.where(nearer,fld,rid); own=np.minimum(own,d); f=np.maximum(f,p*ph)
    # fingers: base, direction, length, width, pressure
    F=[(-.40,-.47,-99,.80,.118,.88),(-.13,-.55,-92,.93,.125,1.),(.14,-.53,-86,.86,.120,.96),(.39,-.42,-74,.66,.100,.80)]
    for bx,by,an,L,w,pr in F:
        q=np.radians(an); u=np.array([np.cos(q),np.sin(q)]); b=np.array([bx,by])
        for s0,s1,ww,pp in ((.04,.27,.96,.62),(.40,.60,.92,.80),(.76,.98,1.,1.)):
            d,t=capd(x,y,b+u*L*s0,b+u*L*s1,w*ww*.86,w*ww*.80 if s1<.9 else w*.84); tx,ty=b+u*L*.93; r=np.hypot(x-tx,(y-ty)*1.25); fl=r if s0>.7 else (x*u[0]+y*u[1])+.10*np.cos((x*-u[1]+y*u[0])*9); pad(d,.030,pp*pr,fl)
    # thumb, lying out to the side
    b=np.array([-.52,.10]); u=np.array([-.80,-.60]); 
    d,t=capd(x,y,b+u*.12,b+u*.30,.135,.125); pad(d,.035,.62,x*u[0]+y*u[1]); d,t=capd(x,y,b+u*.47,b+u*.63,.128,.118); pad(d,.032,.95,np.hypot(x-(b+u*.6)[0],(y-(b+u*.6)[1])*1.2))
    # palm: the pads under the fingers, the ball of the thumb, the outer edge; the hollow stays bare
    for c,rx,ry,an,pp in (((-.34,-.30),.17,.13,.2,.86),((-.10,-.36),.15,.12,0,.92),((.14,-.34),.15,.12,-.1,.90),((.36,-.24),.14,.14,-.4,.82)): pad(elld(x,y,c,rx,ry,an),.05,pp,np.hypot(x-c[0],(y+.9))*1.0)
    pad(elld(x,y,(-.27,.20),.235,.38,.42),.06,.95,np.hypot(x+.75,y-.15)); pad(elld(x,y,(.30,.22),.185,.42,-.12),.06,.90,np.hypot(x-1.1,y+.3)); pad(elld(x,y,(.02,.50),.33,.12,.05),.07,.70,np.hypot(x,y-1.6)); pad(elld(x,y,(.04,-.02),.24,.24,0),.10,.22,x+y)
    # creases of the palm
    for p in ([(-.50,-.12),(-.22,-.12),(-.06,.10),(-.05,.55)],[(-.50,-.14),(-.15,-.10),(.18,.06),(.42,.24)],[(.52,-.10),(.25,-.13),(-.05,-.20),(-.22,-.36)]):
        t=np.linspace(0,1,40)[:,None]; P=[np.array(v) for v in p]; q=(1-t)**3*P[0]+3*(1-t)**2*t*P[1]+3*(1-t)*t*t*P[2]+t**3*P[3]; d=np.full((H,W),9.)
        for g in q: d=np.minimum(d,np.hypot(x-g[0],y-g[1]))
        f=f*(1-.80*np.exp(-(d/.013)**2))
    f=f.clip(0,1); blot=nz(48,seed+3,5); fine=nz(7,seed+4,4); speck=nz(1.6,seed+5,2)
    ridge=.5+.5*np.sin(rid*2*np.pi/.0150+.5*nz(30,seed+6,2)); wet=(f+.20*blot*(f>.03)).clip(0,1.25)
    # heavy where it was wet, broken into skin lines where it was not
    print_=sm(.30,.62,wet)*(.30+.70*sm(.25,.75,ridge+.9*(wet-.72)+.16*speck))*sm(-2.1,-.7,fine+2.4*(wet-.55)); 
    edge=np.exp(-((wet-.42)/.075)**2)*(f>.05); dens=print_*(.56+.44*sm(.55,1.0,wet))+.20*edge*print_
    # dragged: each column pulls what it had, thinning into streaks
    col=G(np.random.default_rng(seed+9).standard_normal((1,W)),(0,1.5)); col/=col.std(); col2=G(np.random.default_rng(seed+10).standard_normal((1,W)),(0,14)); col2/=col2.std(); keep=np.clip(.99565+.0024*col2+.0013*col,.975,.99945)
    sl=.10; out=np.zeros((H,W)); cur=np.zeros(W); 
    for j in range(H):
        cur=np.roll(cur,0); src=dens[j]; cur=np.maximum(cur*keep[0],src*.80); out[j]=cur
    wob=np.clip((Y-cy+S)/(2.2*S),0,1); wx=X+wob*(16*nz(420,seed+20,2)+3.0*nz(70,seed+21,3)+1.6*nz(7,seed+22,2))+26*wob**2; out=MC(out,[Y,wx],order=1,mode='nearest'); st=MC(np.broadcast_to((.5+.5*col+.35*col2).clip(0,1.2),(H,W)),[Y,wx],order=1,mode='nearest'); trail=out*(.18+.62*sm(.15,.95,st))*sm(-1.9,.3,nz(5,seed+11,3,.12)+2.6*out); trail=trail*(1-sm(smear,smear+500,Y+90*col2))
    return np.maximum(dens,trail*.92).clip(0,1),wet*(f>.05)
def soot(c,dens,seed):
    """dry black dust: grey and grainy where thin, matt black where pressed, with a dirty haze round it"""
    gr=nz(1.7,seed,3); lump=nz(9,seed+1,4); d=dens*(1+.20*lump*(dens<.85)); T=(1-np.exp(-3.3*d))*(1-.62*sm(-.4,1.4,gr+.5*lump)*(1-sm(.55,1.0,d))); T=T.clip(0,.965)[...,None]
    haze=(.55*G(dens,16)+.45*G(dens,55))*(.75+.35*nz(60,seed+2,4)).clip(.1,1.5)*(1+.25*gr); c=c*(1-.72*haze.clip(0,1)[...,None]*np.array([.93,1.,1.05]))
    k=np.array([27,26,26.])*(1+.16*gr+.10*lump)[...,None]; return c*(1-T)+k*T
def flakes(seed,cx,cy,n):
    """crumbs of ash fallen off the hand"""
    m=np.zeros((H,W)); r=np.random.default_rng(seed)
    for _ in range(n):
        x,y=r.normal(cx,330),r.normal(cy,330); q=min(1.2*r.pareto(1.7)+1.2,13); k=int(q*3+4); x0,x1,y0,y1=int(max(x-k,0)),int(min(x+k,W)),int(max(y-k,0)),int(min(y+k,H))
        if x1<=x0 or y1<=y0: continue
        u,v=X[y0:y1,x0:x1]-x,Y[y0:y1,x0:x1]-y; th=np.arctan2(v,u); an=r.uniform(0,6); w=sum(r.normal(0,.20/j**.7)*np.cos(j*th+r.uniform(0,6)) for j in (1,2,3,4)); d=np.hypot(u*np.cos(an)+v*np.sin(an),(v*np.cos(an)-u*np.sin(an))*r.uniform(1,2.2))/(q*(1+w)); m[y0:y1,x0:x1]=np.maximum(m[y0:y1,x0:x1],sm(1.15,.8,d)*r.uniform(.45,1.))
    return m
def finish(c,a,name,mask=None):
    a=a if mask is None else a*mask; idx=D(a<.5,return_distances=False,return_indices=True) if (a<.5).any() else None; 
    if idx is not None: c=np.where((a<.5)[...,None],c[idx[0],idx[1]],c)
    im=Image.fromarray(np.dstack([c.clip(0,255),a*255]).round().astype('uint8'),'RGBA'); im.save(f'{name}.png'); return im
# ------------------------------------------------------------------ the log
LOG=[("10:05","Shift started. All six monitors working."),("11:20","Lift came down by itself. Nobody in it. Nobody called it."),("12:40","Monitor 4 went dark. Then 5. Then 6. Told the front desk. She said to leave them be."),("12:55","All back on. I did not touch them."),("1:13","Floor 7, camera B. Somebody at the end of the corridor with their back to me. Went up to look. Nobody there."),("1:13","Back in the office. The clock has not moved."),("1:13","They are closer to the camera now, and they are")]
def log():
    c,a=paper('cbb98f',40,(('y',.51),),fox=.5,stain=.7); r=np.random.default_rng(3)
    # printed form: blue rules, red margin, heading
    P=Image.new('L',(W,H)); d=ImageDraw.Draw(P); R0,RH=350,68; hd=font('old-standard-tt',74); d.text((W/2,122),'MERIDIAN HOTEL',font=font('old-standard-tt',46),fill=215,anchor='mm'); d.text((W/2,196),'SECURITY LOG',font=hd,fill=235,anchor='mm'); d.line((120,252,W-120,252),fill=220,width=5); d.line((120,263,W-120,263),fill=200,width=2); d.text((232,304),'TIME',font=font('old-standard-tt',34),fill=215,anchor='mm'); d.text((870,304),'REMARKS',font=font('old-standard-tt',34),fill=215,anchor='mm'); d.line((120,R0-20,W-120,R0-20),fill=200,width=3)
    pm=np.asarray(P)/255.*(.70+.18*nz(6,50,3)).clip(.2,1); c=lay(c,'2b2520',pm,.86)
    rl=np.zeros((H,W)); n=int((H-150-R0)//RH)
    for k in range(1,n+1): y=R0-20+k*RH; rl=np.maximum(rl,np.exp(-((Y-y-1.5*np.sin(X/300.))/1.5)**2)*(X>118)*(X<W-118))
    c=lay(c,'53666e',rl*(.6+.25*nz(30,51,3)).clip(.1,1),.55); mg=np.exp(-((X-352)/1.8)**2)*(Y>R0-105)*(Y<R0-20+n*RH); c=lay(c,'8c3b32',mg*(.7+.2*nz(30,52,3)).clip(.1,1),.65)
    fs=53; fn=font('nothing-you-could-do',fs); M=Image.new('L',(W,H)); row=0; amp=np.zeros((H,W)); rows=[]
    for i,(t,s) in enumerate(LOG):
        sh=[0,0,.05,.05,.35,.7,1.][i]; y=R0+row*RH-8; words(M,140,y,t,fn,r,sh); L=wrap(s,fn,W-396-120,1.0)
        for l in L: y=R0+row*RH-8; end=words(M,392,y,l,fn,r,sh); rows.append(y); amp[int(max(y-20,0)):int(y+RH-20)]=sh; row+=1
    amp=G(amp,(14,0)); m=np.asarray(M)/255.; m=tremble(m,.5+3.4*amp,60); m=np.maximum(m,.85*np.roll(m,1,1)); m=np.maximum(m,sm(.12,.5,G(m,1.0))*sm(.2,.9,amp)*.9)
    # the pen going off the last word: a jerk, then down and off the page
    S=Image.new('L',(W*2,H*2)); d=ImageDraw.Draw(S); y=rows[-1]+54; p=[np.array(v,float) for v in ((end-22,y-6),(end+90,y-44),(end+170,y+40),(end+120,y+230))]; q=[p[3],np.array((end+60,y+430.)),np.array((end-90,y+560.)),np.array((end-60,H+40.))]
    for A,w0,w1 in ((p,4.2,5.2),(q,5.2,2.0)):
        t=np.linspace(0,1,700)[:,None]; B=(1-t)**3*A[0]+3*(1-t)**2*t*A[1]+3*(1-t)*t*t*A[2]+t**3*A[3]; B[:,0]+=2.2*np.sin(np.linspace(0,60,700)); 
        for (px,py),w in zip(B,np.linspace(w0,w1,700)): d.ellipse((2*px-w,2*py-w,2*px+w,2*py+w),fill=235)
    sc=np.asarray(S.resize((W,H),Image.LANCZOS))/255.*(1-.75*sm(.5,1.4,nz(5,61,3,.4))*sm(y+200,y+500,Y)); m=np.maximum(m,sc)
    ink=soak(m,62,.22); c=lay(c,'1f2430',ink,.93)
    by=rows[-1]+RH; print('last row',rows[-1],'free from',by)
    dn,wt=hand(668,by+466,338,-10,70,1640)
    dens=np.maximum(dn,flakes(10,760,by+560,230)); c=soot(c,dens,71); c=lay(c,'0d0d12',ink,.55); return finish(c,a,'log')
# ------------------------------------------------------------------ the letter
LET=["Dear Ruth,","I am sorry this is late. I only meant to stay the one night.","In the morning I asked for my bill, and she said I was paid up until the end of the week. At the end of the week, she said the same.","I count the doors when I walk down this corridor. There is always one more on the way back.","I will set off tomorrow. Tell the children I will be home tomorrow.","Yours always,","Edwin","I will set off tomorrow."]
def letter():
    c,a=paper('d9cba6',140,(('y',.326),('y',.651),('x',.5)),fox=.8,stain=.95,rough=3); r=np.random.default_rng(5)
    # hotel writing paper: a small engraved heading
    P=Image.new('L',(W,H)); d=ImageDraw.Draw(P); d.text((W/2,150),'THE MERIDIAN HOTEL',font=font('old-standard-tt',52),fill=225,anchor='mm'); d.line((W/2-210,192,W/2-24,192),fill=200,width=2); d.line((W/2+24,192,W/2+210,192),fill=200,width=2); d.polygon([(W/2,184),(W/2+9,192),(W/2,200),(W/2-9,192)],fill=210); pm=np.asarray(P)/255.*(.7+.2*nz(6,150,3)).clip(.2,1); c=lay(c,'4a3626',pm,.80)
    M=Image.new('L',(W,H)); fs=53; fn=font('homemade-apple',fs); y=262; lh=88; fade=np.ones((H,W))
    for i,t in enumerate(LET):
        if i==5: y+=8
        ind=0 if i in(0,7) else (720 if i in(5,6) else 78); L=wrap(t,fn,W-2*140-(ind if i in (5,6) else 0)-30,1.45)
        if i==7: y+=52
        for k,l in enumerate(L): words(M,142+(ind if k==0 or i in (5,6) else 0)+r.normal(0,3),y+r.normal(0,2),l,fn,r,.05 if i<7 else .55,1.45); y+=lh
        y+=22 if i not in (5,) else 0
    print('letter ends',y); m=np.asarray(M)/255.; am=.5+2.6*sm(y-lh-80,y-lh-40,Y); m=tremble(m,am,160)
    # iron ink gone brown, paler as the pen ran dry
    s=soak(m,161,.40,1.0); c=lay(c,'3b2a22',s*(.86+.12*nz(120,162,3)).clip(.45,1),.92)
    # one place where the page got wet and the ink ran
    wx,wy=1120,1010; d=np.hypot((X-wx)/150.,(Y-wy)/95.)+.16*nz(70,163,4); w=sm(1.05,.85,d); run=G(m,(16,5)); c=c*(1-(w*.55*run)[...,None]*np.array([.7,.8,.7])); c*=1-(.16*np.exp(-((d-.96)/.045)**2)+.05*w)[...,None]*np.array([.7,1,1.4])
    return finish(c,a,'letter')
# ------------------------------------------------------------------ shared by the four others
def block(M,t,fn,x,y,w,lh,r,shake=0.,gap=1.):
    for l in wrap(t,fn,w,gap): end=words(M,x+r.normal(0,2),y+r.normal(0,1.5),l,fn,r,shake,gap); y+=lh
    return y,end
def arr(M): return np.asarray(M)/255.
def printed(c,P,ink,seed,k=.84): return lay(c,ink,arr(P)*(.72+.2*nz(6,seed,3)).clip(.2,1),k)
def thumb(cx,cy,S,an,seed):
    """a greasy thumb"""
    x,y=X-cx,Y-cy; u=x*np.cos(an)+y*np.sin(an); v=-x*np.sin(an)+y*np.cos(an); d=np.hypot(u/S,v/(1.32*S))+.09*nz(40,seed,3); q=np.where(v<0,np.hypot(u,v*.85),np.hypot(u*(1+.004*v),.12*v)); rid=.5+.5*np.sin(q*2*np.pi/(S*.092)+1.5*nz(34,seed+1,2)); return sm(1.02,.86,d)*(.35+.65*sm(.3,.7,rid))*sm(-1.2,.9,nz(26,seed+2,4))
def tick(M,x,y,r,w=5):
    d=ImageDraw.Draw(M); p=[(x,y+r.uniform(-3,3)),(x+14+r.uniform(-3,3),y+20),(x+50+r.uniform(-6,10),y-34+r.uniform(-8,6))]; d.line(p,fill=225,width=w,joint='curve')
# ------------------------------------------------------------------ the guest complaint
def complaint():
    c,a=paper('d6cba8',240,(('y',.5),('x',.5)),fox=.6,stain=.6,rough=3); r=np.random.default_rng(12)
    P=Image.new('L',(W,H)); d=ImageDraw.Draw(P); o=lambda s:font('old-standard-tt',s); L,R=140,W-140
    d.text((W/2,140),'MERIDIAN HOTEL',font=o(46),fill=220,anchor='mm'); d.text((W/2,222),'GUEST COMPLAINT FORM',font=o(74),fill=240,anchor='mm'); d.line((L,286,R,286),fill=220,width=5); d.line((L,297,R,297),fill=200,width=2)
    d.text((L+10,392),'ROOM:',font=o(44),fill=225,anchor='ls'); d.line((L+175,398,L+560,398),fill=170,width=2)
    d.text((L+10,496),'WHAT IS THE PROBLEM?',font=o(44),fill=225,anchor='ls'); y0,lh=580,84
    for k in range(11): 
        for x in range(L,R,11): d.ellipse((x,y0+k*lh,x+3,y0+k*lh+3),fill=190)
    b0=1560; d.rectangle((L,b0,R,b0+330),outline=225,width=5); d.rectangle((L+10,b0+10,R-10,b0+320),outline=180,width=2); d.text((L+36,b0+66),'STAFF USE ONLY',font=o(40),fill=225,anchor='ls'); c=printed(c,P,'33291f',250)
    M=Image.new('L',(W,H)); fn=font('cedarville-cursive',60); up=62
    words(M,L+215,398-up-14,'1204',font('cedarville-cursive',74),r,.05); y,_=block(M,"A baby crying in the room above mine. Every night, always at 1:13, for about ten minutes. I have asked four times for somebody to speak to the parents.",fn,L+14,y0-up-10,R-L-70,lh,r,.03,1.15); y,_=block(M,"Your receptionist tells me there are no children staying.",fn,L+14,y+lh,R-L-70,lh,r,.03,1.15); print('complaint',y,b0)
    m=tremble(arr(M),.6,251); c=lay(c,'27324c',soak(m,252,.28),.92)
    M=Image.new('L',(W,H)); fn=font('nothing-you-could-do',56); words(M,L+44,b0+112,'1204 is on the top floor.',fn,r,.1); words(M,L+44,b0+206,'There is no room above.',fn,r,.12); m=tremble(arr(M),.8,253); m=np.maximum(m,.8*np.roll(m,1,1)); c=lay(c,'211d1b',soak(m,254,.2),.92)
    # the stamp, put down crooked and short of ink
    S=Image.new('L',(620,240)); d=ImageDraw.Draw(S); d.rounded_rectangle((8,8,612,232),18,outline=255,width=10); d.rounded_rectangle((26,26,594,214),10,outline=255,width=4); d.text((310,122),'RECEIVED',font=font('special-elite',104),fill=255,anchor='mm'); S=S.rotate(8,Image.BICUBIC,expand=True); Q=Image.new('L',(W,H)); Q.paste(S,(800,330)); q=G(arr(Q),1.1); q=q*sm(-1.5,.35,nz(26,255,4)+.6*nz(3,256,2)+.5*nz(260,257,2)); c=lay(c,'4b3f7c',q,.62)
    return finish(c,a,'complaint')
# ------------------------------------------------------------------ the repair sheet
def repair():
    c,a=paper('c9c3a0',340,(('y',.36),('y',.68)),fox=.3,stain=.35,rough=3); r=np.random.default_rng(22); L,R=140,W-140
    P=Image.new('L',(W,H)); d=ImageDraw.Draw(P); o=lambda s:font('old-standard-tt',s)
    d.text((L,262),'MERIDIAN HOTEL',font=o(40),fill=215,anchor='ls'); d.text((L,340),'REPAIR SHEET',font=o(78),fill=240,anchor='ls'); d.rectangle((L,372,R,H-150),outline=225,width=4); d.line((L,482,R,482),fill=225,width=4); d.text((L+24,446),'JOB:',font=o(44),fill=225,anchor='ls')
    y0,lh=560,78
    for k in range(17): d.line((L+4,y0+k*lh,R-4,y0+k*lh),fill=120,width=2)
    c=printed(c,P,'2f3a35',350,.78)
    M=Image.new('L',(W,H)); fn=font('kalam',52); up=66; sp=lambda t,y,sh:block(M,t,fn,L+30,y,R-L-90,lh,r,sh,1.1)
    words(M,L+170,446-up+4,'Floor 7, fuse box at the far end',fn,r,.03); y=y0-up
    for t in ("Fuse blown. Replaced it.","Fuse blown again. Replaced it.","Tested the wiring from end to end. Nothing wrong with it."): y,_=sp(t,y,.04)
    y+=lh*.5; y,_=sp("The third time, I stayed to watch. I had the whole floor to myself. I heard footsteps come down the corridor and go right past me, close enough to touch. I saw nobody.",y,.10); y,_=sp("When they reached the box, the fuse blew.",y+lh*.5,.16); y,_=sp("Spare fuses are in this store. Next time, fit it yourselves.",y+lh*.5,.06)
    words(M,930,y+4,'T. Marsh',font('homemade-apple',62),r,.05); print('repair',y+90,H-150)
    # carbon copy: soft, powdery, violet blue, with the dirt a carbon leaves
    m=tremble(arr(M),.5,351); m=.72*G(m,1.0)+.5*G(m,2.6); m=m.clip(0,1)*(1-.45*sm(-.2,1.4,nz(3,352,3)))*(1-.25*sm(.2,1.6,nz(90,353,3))); c=lay(c,'262c63',m,.96)
    dirt=sm(.5,2.2,nz(130,354,5)+.35*nz(3,355,2))*.16; k=np.exp(-((Y-(1000+.12*X+18*nz(200,356,2)))/3.)**2)*sm(-.2,.9,nz(60,357,2)); c=lay(c,'333a6b',(dirt+.25*k).clip(0,1),.8)
    # oil: the paper goes dark and see-through
    oil=np.zeros((H,W))
    for x,y1,q,g in ((1190,1010,170,1.2),(1335,1170,60,.9),(300,1790,210,1.),(1010,250,55,1.)): t=np.hypot((X-x)*g,Y-y1)/q+.20*nz(90,int(360+x),4); oil=np.maximum(oil,sm(1.05,.93,t)*(.75+.25*sm(.7,1.,t)))
    c=c*(1-oil[...,None]*np.array([.17,.20,.33]))
    g=np.maximum.reduce([thumb(1310,1640,62,.5,370),.9*thumb(1230,1760,58,.35,373),.65*thumb(205,1010,60,-.6,376),.5*thumb(1360,560,56,.3,379)]); c=lay(c,'2a2015',g*.50,.85)
    # punched for the spike
    hd=np.hypot(X-W/2+4,Y-128)+1.2*nz(12,380,2); mask=sm(23,26,hd); c*=1-.34*np.exp(-np.clip(hd-25,0,None)/7.)[...,None]; return finish(c,a,'repair',mask)
# ------------------------------------------------------------------ housekeeping
HK=[("1201","Empty. Dusted.",1),("1202","Empty. Dusted.",1),("1203","Empty. Dusted.",1),("1204","Guest wants to change rooms again.",0),("1205","Empty. Dusted.",1),("1206","Empty. Would not go in alone.",0),("1207","More towels. That makes eleven this week. Leave them outside. Do not knock.",0)]
def housekeeping():
    c,a=paper('d3caae',440,(('x',.52),),fox=.5,stain=.4,rough=2.5,margin=30); r=np.random.default_rng(32); y0,lh=330,84
    rl=np.zeros((H,W))
    for k in range(20): yy=y0+k*lh; rl=np.maximum(rl,np.exp(-((Y-yy-1.2*np.sin(X/260.))/1.6)**2)*(yy<H-70))
    c=lay(c,'5b7488',rl*(.62+.25*nz(30,450,3)).clip(.1,1),.60); mg=np.exp(-((X-236)/2.)**2); c=lay(c,'93493d',mg*.7,.55)
    M=Image.new('L',(W,H)); fn=font('patrick-hand',62); up=64; words(M,262,y0-up-lh*1.62,'Housekeeping, floor 12',font('patrick-hand',82),r,.02); d=ImageDraw.Draw(M); d.line([(262+i*20,y0-lh*1.62+52+2.5*np.sin(i*.5)) for i in range(38)],fill=210,width=5); y=y0-up+lh*0
    T=Image.new('L',(W,H))
    for n,t,ok in HK:
        words(M,256,y,n,fn,r,.02)
        if ok: tick(T,158,y+48,r)
        y,_=block(M,t,fn,450,y,W-450-110,lh,r,.03 if n!='1207' else .09,1.05)
    y,_=block(M,"I checked the book. Nobody has been booked into 1207 since I started here.",fn,262,y+lh,W-262-110,lh,r,.06,1.05); y+=lh; last=y; words(M,262,y,"The towels come back wet.",fn,r,.10,1.05); print('hk',y+lh,H)
    m=tremble(arr(M),.7,451); near=np.exp(-((Y-last-45)/70.)**2)
    # wet from below: the last line has run
    wetl=last-40+45*nz(330,452,3)+14*nz(60,453,3); wt=sm(-14,14,Y-wetl); s=soak(m,454,.30); run=.55*G(m,(11,3))+.35*np.roll(G(m,(26,4)),22,0); s=(s*(1-.18*wt)+run*wt*.75).clip(0,1); c=lay(c,'26344f',s,.92)
    t=tremble(arr(T),.8,455)*(1-.55*sm(-.4,1.2,nz(3,456,3))); c=lay(c,'3a3a3c',t,.85)
    c*=1-(.13*wt+.24*np.exp(-((Y-wetl)/7.)**2)*(.6+.4*nz(40,457,2)).clip(.1,1.3))[...,None]*np.array([.75,1.,1.35])
    # where something wet was stood
    q=np.hypot(X-1160,(Y-1235))+5*nz(120,458,3); ring=(np.exp(-((q-188)/8.)**2)*.30+np.exp(-((q-176)/20.)**2)*.10+.05*(q<186))*sm(-1.9,.2,nz(200,459,3)+.2); c*=1-ring[...,None]*np.array([.75,1.,1.35])
    # torn out of a spiral notebook
    mask=np.ones((H,W)); ed=48+11*nz(26,460,3)
    for k in range(27): yy=52+k*75; hh=np.hypot(X-86,Y-yy)+1.5*nz(10,461,2); mask*=sm(15,18,hh); tear=sm(9,13,np.abs(Y-yy-6*np.sin(k*2.3))+ (X-78).clip(0,None)*2) if (k*7)%5<3 else 1; mask*=tear; c*=1-(.22*np.exp(-np.clip(hh-17,0,None)/6.))[...,None]
    mask*=sm(-2,2,X-ed); return finish(c,a,'housekeeping',mask)
# ------------------------------------------------------------------ the newspaper cutting
def tower(w,h,seed):
    """the Meridian, twelve floors, as a grey photograph"""
    S=2; im=Image.new('L',(w*S,h*S),188); d=ImageDraw.Draw(im); g=np.linspace(205,150,h*S)[:,None]*np.ones((1,w*S)); im=Image.fromarray(g.astype('uint8')); d=ImageDraw.Draw(im); q=lambda *v:tuple(int(t*S) for t in v)
    for x,ww,hh,t in ((0,120,150,128),(105,95,200,140),(w-215,110,190,134),(w-115,115,120,122)): d.rectangle(q(x,h-60-hh,x+ww,h-40),fill=t); [d.rectangle(q(x+12+i*22,h-50-hh+j*28,x+22+i*22,h-36-hh+j*28),fill=t-34) for i in range(int(ww/22)-0) for j in range(int((hh-20)/28))]
    x0,x1,top,bot=w/2-185,w/2+185,40,h-48; d.rectangle(q(x0,top,x1,bot),fill=128); d.polygon([*q(x1,top),*q(x1+34,top+16),*q(x1+34,bot),*q(x1,bot)],fill=58); d.rectangle(q(x0-8,top-9,x1+8,top+2),fill=120); d.rectangle(q(w/2-46,top-32,w/2+46,top-9),fill=78); fh=(bot-top-8)/12.
    r=np.random.default_rng(seed)
    for f in range(12):
        y=top+6+f*fh
        if f==11:
            d.rectangle(q(w/2-26,y+2,w/2+26,bot),fill=26); d.rectangle(q(w/2-40,y-2,w/2+40,y+4),fill=170); xs=[0,1,6,7]
        else: xs=range(8)
        for i in xs: x=x0+17+i*43.5; lit=(f==0 and i==5); d.rectangle(q(x,y+fh*.14,x+31,y+fh*.74),fill=250 if lit else int(r.uniform(8,26))); d.line(q(x-3,y+fh*.82,x+34,y+fh*.82),fill=190,width=2*S)
        d.line(q(x0,y+fh-1,x1,y+fh-1),fill=104,width=S)
    d.rectangle(q(0,h-48,w,h),fill=104); d.rectangle(q(0,h-52,w,h-46),fill=150)
    for x,s in ((w/2-262,1.),(w/2-238,.95)): d.ellipse(q(x-5,h-66-34*s,x+5,h-56-34*s),fill=30); d.polygon([*q(x-8,h-57-34*s),*q(x+8,h-57-34*s),*q(x+10,h-34),*q(x-10,h-34)],fill=34)
    d.rectangle(q(w/2-222,h-54,w/2-198,h-34),fill=46); im=im.filter(ImageFilter.GaussianBlur(.7*S)).resize((w,h),Image.LANCZOS); g=np.asarray(im,float)/255.; g=g+.03*G(r.standard_normal((h,w)),1.2)*3; y,x=np.mgrid[0:h,0:w]; g*=1-.25*(((x/w-.5)**2+(y/h-.5)**2)*2)
    p=5.; u=(x+y)/p/np.sqrt(2)*np.pi*2/1.; v=(x-y)/p/np.sqrt(2)*np.pi*2/1.; scr=.5+.25*(np.cos(u)+np.cos(v)); return sm(-.24,.24,scr-(g*1.12-.06))
def newspaper():
    c,a=paper('cdb682',540,(('y',.47),('x',.53)),fox=.7,stain=.6,rough=17,margin=44,scorch=.22); r=np.random.default_rng(42); L,R=138,W-138; o=lambda s:font('old-standard-tt',s)
    P=Image.new('L',(W,H)); d=ImageDraw.Draw(P); hf=o(124)
    for i,t in enumerate(('Last residents leave','the Meridian')): d.text((W/2,230+i*124),t,font=hf,fill=245,anchor='mm',stroke_width=2,stroke_fill=245)
    d.line((L,440,R,440),fill=225,width=6); d.line((L,451,R,451),fill=205,width=2)
    pw,ph=R-L,580; tw=tower(pw,ph,43); q=np.zeros((H,W)); q[480:480+ph,L:L+pw]=tw*.93; d.rectangle((L-2,478,R+2,482+ph),outline=230,width=3)
    paras=["The last two residents of the Meridian apartments moved out on Saturday. After forty years of family homes, the building is to be renovated and opened as a hotel.","\u201cYou get used to the footsteps,\u201d said Mrs. Voss, 81. \u201cIt is when they stop outside your door.\u201d","Her neighbour, Mr. Hale, was the last to hand in his key. \u201cIt was quiet,\u201d he said. \u201cIt was never empty.\u201d","The new owner promised that all twelve floors would be made as good as new."]
    f=o(53); lh=65; g=52; cw=(R-L-g)//2; lines=[]
    for p in paras:
        cur=[]; ind=34; w_=cw-ind
        for t in p.split(' '):
            if f.getlength(' '.join(cur+[t]))>w_ and cur: lines.append((cur,ind,False)); cur=[t]; ind=0; w_=cw
            else: cur=cur+[t]
        lines.append((cur,ind,True))
    half=(len(lines)+1)//2; top=1096; print('news',len(lines),top+half*lh,H)
    for i,(ws,ind,endp) in enumerate(lines):
        x=L+(i//half)*(cw+g)+ind; y=top+(i%half)*lh; tot=sum(f.getlength(t) for t in ws); sp=f.getlength(' ') if endp or len(ws)<2 else (cw-ind-tot)/(len(ws)-1); sp=min(sp,f.getlength(' ')*2.6)
        for t in ws: d.text((x,y+46),t,font=f,fill=250,anchor='ls',stroke_width=0); x+=f.getlength(t)+sp
    d.line((L+cw+g/2,top+4,L+cw+g/2,top+half*lh),fill=180,width=2); yb=top+half*lh+26; d.line((L,yb,R,yb),fill=220,width=4)
    # the next piece on the page, cut through
    for k in range(2): 
        for col in range(2): x=L+col*(cw+g); [d.text((x,yb+66+k*lh),'',font=f,fill=0)]
    m=np.maximum(arr(P),q); m=np.maximum(m,.5*G(m,1.1)); back=np.fliplr(np.roll(G(arr(P),2.2),37,0))*.07
    c=lay(c,'4a3b22',back,1.); c=lay(c,'29231c',m*(.92+.09*nz(5,550,3)+.05*nz(90,551,2)).clip(.2,1),.93); e=D(a>.5); f_=np.exp(-e/13.)*(.6+.4*nz(14,552,3)).clip(0,1); c+=(hx('e6d9b4')-c)*(.8*f_)[...,None]; return finish(c,a,'newspaper')
if __name__=='__main__':
    for n in sys.argv[1:]: globals()[n]()
