from lib import *
GOLD=np.array((206,160,78.)); CREAM=np.array((240,222,176.)); OX=np.array((74,14,16.)); INK=np.array((9,6,8.))
r=np.random.default_rng(5); cx=768; T,B=212,700                     # roof line, and where the lettering begins
hw=lambda y:np.interp(y,(T-60,T,B),(214,226,430)); Q=lambda *p:[(x*S,y*S) for x,y in p]
f=[T+7+(B-T-7)*((i/12)**1.10) for i in range(13)]; g13=T-37             # twelve floors, and where another would be
def cols(y0,y1,n=9,pad=.09,w=.64):
    for i in range(n): a=-1+pad+(2-2*pad)*(i+(1-w)/2)/n; b=a+(2-2*pad)*w/n; yield i,[(cx+a*hw(y0),y0),(cx+b*hw(y0),y0),(cx+b*hw(y1),y1),(cx+a*hw(y1),y1)]
def shape(m,c,a,al=1.): return a*(1-(m*al)[...,None])+np.array(c,float)*(m*al)[...,None]
def draw(lit,alone=False):
    a=np.zeros((H,W,3)); a[:]=INK
    # rays behind the house, blood dark, brightest at its top
    an=np.arctan2(X-cx,(T+40)-Y); ray=sm(-.12,.12,np.sin(an*26)); d=np.hypot(X-cx,(Y-T-40)); fall=np.exp(-(d/560)**1.6); a+=(ray*.75+.25)[...,None]*fall[...,None]*OX*1.35
    u=(X*.79+Y*.61)/7.5; w=(-X*.61+Y*.79)/7.5; dot=(np.cos(2*np.pi*u)+np.cos(2*np.pi*w))/4+.5; a*=1-.55*sm(0,.12,dot-(.12+.95*fall))[...,None]
    # smoke still hanging over the roof
    n=.62*noise(120,3)+.42*noise(44,4)+.2*noise(17,6); band=np.exp(-((Y-118)/92)**2)*np.exp(-((X-cx)/560)**2); sk=sm(.05,.62,band*.95+.24*n-.12); a=shape(sk,(30,17,18),a,.93); e=sk-cv2.warpAffine(sk.astype(np.float32),np.float32([[1,0,0],[0,1,-6]]),(W,H)); a=shape(e.clip(0,1),(150,58,26),a,.75)
    # low town
    def town(d):
        x=-20
        while x<W: ww=r.uniform(60,130); h=r.uniform(50,170); poly(d,[(x,H),(x,B-h+40),(x+ww,B-h+40),(x+ww,H)]); x+=ww
    a=shape(mask(town,.6)*sm(B-190,B-40,Y),(12,7,9),a)
    # the house, nearly black, with an edge of gold
    wall=[(cx-hw(T),T),(cx+hw(T),T),(cx+hw(B+60),B+60),(cx-hw(B+60),B+60)]; a=shape(mask(lambda d:poly(d,wall),.6),(24,13,13),a)
    im=Image.fromarray(a.clip(0,255).astype('uint8')).resize((W*S,H*S),Image.BICUBIC); d=ImageDraw.Draw(im)
    for i in range(10):                                                # piers running all the way up
        v=-1+.045+1.91*i/9; d.line(Q((cx+v*hw(T),T),(cx+v*hw(B+60),B+60)),fill=(92,62,34),width=7); d.line(Q((cx+v*hw(T)+3,T),(cx+v*hw(B+60)+5,B+60)),fill=(6,4,5),width=5)
    dark={(r.integers(12),r.integers(9)) for _ in range(30)}
    for k in range(12):
        y0,y1=f[k],f[k+1]; q=y1-y0
        for i,p in cols(y0+q*.24,y0+q*.84):
            hot=(k,i) not in dark; c=(222,170,84) if hot else (40,22,18); d.polygon(Q(*p),fill=c,outline=(6,4,5)); d.line(Q(((p[0][0]+p[1][0])/2,p[0][1]),((p[2][0]+p[3][0])/2,p[2][1])),fill=(6,4,5),width=4)
            if hot: L=lambda s_,e_,t:(s_[0]+(e_[0]-s_[0])*t,s_[1]+(e_[1]-s_[1])*t); d.polygon(Q(p[0],p[1],L(p[1],p[2],.5),L(p[0],p[3],.5)),fill=(244,208,132)); d.line(Q(((p[0][0]+p[1][0])/2,p[0][1]),((p[2][0]+p[3][0])/2,p[2][1])),fill=(6,4,5),width=4)
        d.line(Q((cx-hw(y1),y1),(cx+hw(y1),y1)),fill=(64,42,26),width=4)
    d.line(Q((cx-hw(T),T),(cx-hw(B+60),B+60)),fill=(214,164,80),width=7); d.line(Q((cx+hw(T),T),(cx+hw(B+60),B+60)),fill=(214,164,80),width=7)
    d.polygon(Q((cx-hw(T)-16,T-13),(cx+hw(T)+16,T-13),(cx+hw(T)+8,T+6),(cx-hw(T)-8,T+6)),fill=(206,158,76),outline=(8,5,6),width=5)
    a=np.asarray(im.resize((W,H),Image.LANCZOS),float)
    # what the hotel does not mention: one more floor, only a shape in the smoke
    y0,y1=T-15,T-92; gh=mask(lambda d:poly(d,[(cx-hw(T)+6,y0),(cx+hw(T)-6,y0),(cx+hw(T)-14,y1),(cx-hw(T)+14,y1)]),2.5); show=1. if lit else .34; a=shape(gh,(17,9,11),a,.80*show)
    ed=(cv2.dilate(gh.astype(np.float32),np.ones((4,4)))-gh).clip(0,1)*(Y<T-20); a=shape(ed,(150,62,30),a,.62*show)
    for i,p in cols(T-76,T-32,pad=.10,w=.70):
        m=mask(lambda d:poly(d,p),.8)
        if lit and i==6:
            if alone: a=a*0
            hal=G(m,26); a+=hal[...,None]*np.array((255,70,24))*2.1+G(m,70)[...,None]*np.array((210,44,16))*3.2; a=shape(m,(255,122,48),a); x0=(p[0][0]+p[1][0])/2; yb=T-30
            yb=T-32
            def her(d): blob(d,(x0,yb-25.5),4.6,5.8); poly(d,curve([(x0-4.6,yb-27),(x0-5.6,yb-19),(x0-6.6,yb-13),(x0-9.6,yb-9),(x0-10.4,yb+2),(x0+10.4,yb+2),(x0+9.6,yb-9),(x0+6.6,yb-13),(x0+5.6,yb-19),(x0+4.6,yb-27),(x0,yb-31)]))
            a=shape(mask(her,.45)*m,(12,4,5),a)
        elif not alone: a=shape(m,(5,3,4),a,.85*show)
    if alone: return paper(a-4,41)
    # lettering
    fade=sm(B-60,B+26,Y); a=shape(fade,(9,6,8),a)
    def text(t,font,size,y,c,track=0,sh=True):
        nonlocal a
        ft=F(font,size*S); ws=[ft.getlength(q)+track*S for q in t]; x=cx*S-(sum(ws)-track*S)/2; q=Image.new('L',(W*S,H*S)); dd=ImageDraw.Draw(q)
        for ch,w_ in zip(t,ws): dd.text((x,y*S),ch,font=ft,fill=255,anchor='ls'); x+=w_
        m=np.asarray(q.resize((W,H),Image.LANCZOS),float)/255
        if sh: a=shape(cv2.warpAffine(m.astype(np.float32),np.float32([[1,0,4],[0,1,5]]),(W,H)),(66,14,14),a)
        c=np.array(c,float)[None,None]*(1.12-.30*sm(y-size*.75,y,Y))[...,None]; a=a*(1-m[...,None])+c*m[...,None]
    text('THE MERIDIAN','limelight',104,808,(236,190,104),6); text('TWELVE FLOORS OF COMFORT','limelight',33,862,(226,206,164),9,False)
    ln=mask(lambda d:[poly(d,[(cx-s_*470,y),(cx-s_*620,y),(cx-s_*620,y+3),(cx-s_*470,y+3)]) for s_ in (1,-1) for y in (846,853)],.5); a=shape(ln,(190,146,72),a)
    # an old print: a gold frame, worn paper, darker towards the corners
    fr=mask(lambda d:[d.rectangle([o*S,o*S,(W-o)*S,(H-o)*S],outline=255,width=int(wd*S)) for o,wd in ((22,4),(34,1.6))],.4); a=shape(fr,(176,132,64),a,.9)
    wear=sm(1.55,2.3,.8*noise(9,31)+.75*noise(60,32)); a=shape(wear,(74,48,36),a,.16); vg=1-.42*sm(.55,1.05,np.hypot((X-cx)/W*1.5,(Y-420)/H*1.35)); a*=vg[...,None]
    return paper(a,41)
out(draw(False),'p_advert'); r=np.random.default_rng(5); out(draw(True),'p_advert_lit'); r=np.random.default_rng(5); out(draw(True,True),'p_advert_window')
