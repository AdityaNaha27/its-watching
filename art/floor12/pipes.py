# The pictures of the pipe puzzle in the hydro room, made from nothing. 256 squares.
import numpy as np, cv2
N=256; rng=np.random.default_rng(11)
def noise(n,cells,seed,tile=False):
    r=np.random.default_rng(seed); o=np.zeros((n,n),'f4'); a=1.
    for c in cells:
        t=r.random((c,c)).astype('f4'); t=np.tile(t,(3,3)); o+=a*cv2.resize(t,(3*n,3*n),interpolation=cv2.INTER_CUBIC)[n:2*n,n:2*n]; a*=.6
    return (o-o.min())/(o.max()-o.min())
def lerp(a,b,t): return a+(b-a)*t[...,None]
RUST=np.array([.46,.21,.09]); DARK=np.array([.13,.10,.09]); STEEL=np.array([.34,.33,.31]); ORANGE=np.array([.62,.30,.10])
yy,xx=np.mgrid[0:N,0:N].astype('f4'); c=(N-1)/2
def save(name,rgb,a): 
    im=np.dstack([np.clip(rgb,0,1)[...,::-1],np.clip(a,0,1)]); cv2.imwrite(name,(im*255).astype('uint8'))
def sm(e0,e1,x): t=np.clip((x-e0)/(e1-e0),0,1); return t*t*(3-2*t)
# distance from the pipe's middle line, how far along it, for each shape
def straight(): return np.abs(yy-c), xx, (yy-c)
def elbow(): # joins the top and the right, turning about the top right corner
    r=np.hypot(xx-(N-1),yy); return np.abs(r-c), np.arctan2(yy,(N-1)-xx)/(np.pi/2)*N, (c-r)
R=52.; W=21. # half width of the pipe, and of its glass
def pipe(shape,seed):
    d,along,side=shape; n=noise(N,(5,11,23,60,120),seed); g=noise(N,(90,128),seed+7)
    h=np.sqrt(np.clip(1-(d/R)**2,0,1)); lit=.28+.95*np.clip(h*.75-side/R*.45,0,1)     # round, lit from above
    base=lerp(STEEL*.75,RUST,sm(.35,.62,n)); base=lerp(base,ORANGE,sm(.68,.86,n)*.8); base=lerp(base,DARK,sm(.55,.2,n)*.55)
    col=base*lit[...,None]*(.82+.36*g[...,None]); a=1-sm(R-1.6,R,d)
    # collars at both ends
    for s in (along,N-along):
        k=(s<24)|(s>N+10); cd=np.clip(1-(d/(R+9))**2,0,1)**.5; cl=.25+.9*np.clip(cd*.75-side/(R+9)*.45,0,1)
        cc=lerp(DARK*1.7,RUST*.9,sm(.45,.75,noise(N,(9,30,90),seed+3)))*cl[...,None]*(.85+.3*g[...,None]); e=1-.55*sm(17,24,s)-.35*sm(4,0,s)
        m=(s<24)*(1-sm(R+7.4,R+9,d)); col=col*(1-m[...,None])+cc*e[...,None]*m[...,None]; a=np.maximum(a,m)
        sh=sm(38,24,s)*(s>=24)*.5; col*=1-sh[...,None]
        for off in (-1,1):   # bolt heads
            bd=np.hypot(s-12,side-off*(R-3)); bm=1-sm(5,6.5,bd); col=col*(1-bm[...,None])+(STEEL*(.55+.5*sm(6,0,np.hypot(s-10,side-off*(R-3)-2))[...,None]))*bm[...,None]
    # the glass strip: a dark, dirty window with a rim
    ends=sm(26,32,along)*sm(26,32,N-along); w=(1-sm(W-1.5,W,d))*ends; rim=(1-sm(W+4,W+5.5,d))*sm(23,28,along)*sm(23,28,N-along)*(1-w)
    col=col*(1-rim[...,None])+DARK*.75*rim[...,None]; glass=np.array([.035,.045,.05])*(1+.8*n[...,None])
    col=col*(1-w[...,None])+glass*w[...,None]
    return col,a,w
def water(shape,seed):
    d,along,side=shape; s=np.sin(along/N*2*np.pi*2+side/W*1.4+2*noise(N,(4,8),seed)*3); r=noise(N,(12,30,70),seed+1)
    v=.62+.16*s+.22*r; hl=sm(.55,.75,-side/W)*(1-sm(.75,.95,-side/W)); col=np.dstack([v*.62+hl*.35,v*.88+hl*.3,v*.95+hl*.28])
    a=(1-sm(W-3,W-.5,d))*sm(27,33,along)*sm(27,33,N-along); return col,a*.96
for nm,sh in (('straight',straight()),('elbow',elbow())):
    col,a,w=pipe(sh,5 if nm=='straight' else 9); save(nm+'.png',col,a); wc,wa=water(sh,21); save(nm+'_water.png',wc,wa)
    # dirt on the glass goes over the water
    dirt=sm(.55,.85,noise(N,(7,19,50),40))*.55; m=w*dirt; hl=w*(1-sm(1.5,4,np.abs(sh[2]+W*.55)))*.28
    save(nm+'_glass.png',np.ones((N,N,3))*(hl/(hl+m+1e-4))[...,None]*.9,np.clip(m+hl,0,1))
def plate(seed,rusty):
    n=noise(N,(4,9,21,60),seed); g=noise(N,(100,128),seed+1); sc=np.zeros((N,N),'f4'); r=np.random.default_rng(seed)
    for _ in range(26):
        x,y=r.integers(0,N,2); L=r.integers(15,80); t=r.uniform(-.5,.5); cv2.line(sc,(int(x),int(y)),(int(x+L*np.cos(t)),int(y+L*np.sin(t))),float(r.uniform(.2,.8)),1,cv2.LINE_AA)
    col=lerp(np.array([.150,.150,.148]),RUST*(.95 if rusty else .5),sm(.30,.6,n) if rusty else sm(.62,.9,n)*.7)
    if rusty: col=lerp(col,ORANGE*1.05,sm(.55,.8,n)*.85)
    col=col*(.8+.4*g[...,None])+sc[...,None]*.05; e=np.minimum(np.minimum(xx,N-1-xx),np.minimum(yy,N-1-yy)); col*=(.35+.65*sm(0,9,e))[...,None]
    up=np.minimum(xx,yy); col+=((1-sm(5,8,up))*sm(2,4,up)*.07)[...,None]
    if rusty:
        for bx in (30,N-31):
            for by in (30,N-31):
                bd=np.hypot(xx-bx,yy-by); sh=1-sm(17,24,np.hypot(xx-bx-3,yy-by-4)); col*=(1-.55*sh)[...,None]
                an=np.arctan2(yy-by,xx-bx); hexr=16*np.cos(np.pi/6)/np.cos((an%(np.pi/3))-np.pi/6); m=1-sm(-1,1,bd-hexr); tone=(.55+.5*sm(12,-12,(xx-bx)+(yy-by)))[...,None]
                col=col*(1-m[...,None])+lerp(STEEL,ORANGE,sm(.35,.7,n))*tone*m[...,None]
    return col
save('plate.png',plate(31,False),np.ones((N,N))); save('plate_stuck.png',plate(37,True),np.ones((N,N)))
# the box the pieces sit in
M=1024; n=noise(M,(5,11,29,80),50); g=noise(M,(300,400),51); Y,X=np.mgrid[0:M,0:M]; e=np.minimum(np.minimum(X,M-1-X),np.minimum(Y,M-1-Y))
col=lerp(np.array([.20,.205,.19]),RUST*.75,sm(.5,.8,n)*.9)*(.8+.4*g[...,None]); st=noise(M,(60,140),52); st=cv2.resize(st[:40],(M,M)); col*=(1-.35*sm(.55,.85,st)*sm(M*.1,M,Y))[...,None]; col*=(.3+.7*sm(0,26,e))[...,None]; col+=((1-sm(20,30,np.minimum(X,Y)))*sm(6,14,np.minimum(X,Y))*.06)[...,None]
cv2.imwrite('box.png',(np.clip(col,0,1)[...,::-1]*255).astype('uint8'))
# the wheel, as a stamp
a=np.zeros((N,N),'f4'); r=np.hypot(xx-c,yy-c); a=np.maximum(a,(1-sm(100,103,r))*sm(76,79,r)); a=np.maximum(a,1-sm(24,27,r))
for t in (0,np.pi/2): a=np.maximum(a,(np.abs((xx-c)*np.sin(t)+(yy-c)*np.cos(t))<9)*(r<90)*1.)
a*=.65+.35*sm(.25,.4,noise(N,(20,60,128),60)); save('wheel.png',np.ones((N,N,3)),a)
