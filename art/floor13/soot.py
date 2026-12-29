"""Soot around flat 13D: the wall above the door, the door itself, the ceiling. Drawn from noise, black and brown only."""
import numpy as np, cv2
def pn(h,w,seed,beta=1.8,lo=1,ax=(1,1)):
    N=1024; r=np.random.RandomState(seed); f=np.fft.fft2(r.randn(N,N)); q=np.fft.fftfreq(N)*N; k=np.hypot(q[None,:]*ax[0],q[:,None]*ax[1]); k[0,0]=1; a=np.real(np.fft.ifft2(f*(k>=lo)/k**beta)); a-=a.mean(); a/=a.std()*2.6; return np.clip(a*.5+.5,0,1)[:h,:w]
S=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def save(n,al,seed,edge=0):
    h,w=al.shape; tone=pn(h,w,seed,1.3); c=np.array([15,13,12.])*(1-tone[...,None])+np.array([34,28,23.])*tone[...,None]
    thin=1-S(.15,.6,al); c=c+(np.array([58,45,33.])-c)*(thin*.75)[...,None]      # brown where the smoke was thin
    cv2.imwrite(n+'.png',np.dstack([c[...,::-1],np.clip(al,0,1)*255]).astype('uint8'))
def edgefade(h,w,l,r,t,b):
    y,x=np.mgrid[0:h,0:w].astype(float); o=np.ones((h,w))
    if l: o*=S(0,l,x)*S(0,l,w-1-x)
    if t: o*=S(0,t,y)
    if b: o*=S(0,b,h-1-y)
    return o
# 1. wall: 11 studs wide, 6 high, bottom at 183.0. pixels per stud 93
P=93; w,h=int(11*P),int(6*P); y,x=np.mgrid[0:h,0:w].astype(float); u=(x/P-5.5); v=6-y/P   # v up from 183
wob=(pn(h,w,1,1.7,2)-.5)*2.6+(pn(h,w,2,1.2,6)-.5)*1.0
top=4.9                                                                       # top of the door frame
half=2.35+np.clip(v-3.4,0,9)*.95                                              # opens like a fan
fan=S(1.5,-.9,np.abs(u)-half+wob)*S(2.4,5.2,v+wob*.5)
sides=np.exp(-np.clip(np.abs(u)-2.3,0,9)/(.20+.13*np.clip(v,0,9)))*S(.1,3.6,v+wob*.7)
roof=S(4.6,6.0,v+wob*.45)*S(5.4,2.6,np.abs(u)+wob*.5)
d=np.maximum(np.maximum(fan,sides*.95),roof*.9); st=pn(h,w,3,1.1,2,(.25,1)); d*=.70+.55*st; d*=.86+.3*pn(h,w,4,.8)
clean=S(.60,.70,pn(h,w,5,1.45,4))*.45; d*=1-clean*(1-S(4.2,5.4,v))
save('SootWall',np.clip(d*1.04,0,.95)*edgefade(h,w,60,60,0,70),6)
# 2. the door and its frame: 4.96 wide, 7.86 high. 128 px a stud
P=128; w,h=int(4.96*P),int(7.86*P); y,x=np.mgrid[0:h,0:w].astype(float); u=x/P-2.48; v=7.86-y/P
wob=(pn(h,w,11,1.6,2)-.5)*1.5+(pn(h,w,12,1.1,7)-.5)*.6
up=S(1.6,7.2,v+wob*1.5)*.82; rim=np.exp(-np.abs(np.abs(u)-2.0+(pn(h,w,16,1.4,3)-.5)*.3)/(.20+.05*v))*S(-1.5,4.2,v+wob)*.82; lint=np.exp(-np.abs(v-7.5)/.45)*.9; foot=np.exp(-v/.45)*.75
d=np.maximum.reduce([up,rim,lint,foot]); d*=.62+.7*pn(h,w,13,1.2,2,(.3,1))
# blistered paint: a net of fine cracks where it was hottest
cr=np.abs(pn(h,w,14,1.15,5)-.5); d=np.maximum(d,S(.012,.003,cr)*S(3.2,6.5,v+wob)*.95)
# where fists beat on it and palms slid down: the soot is rubbed thin, with a dark heap at the edges
rs=np.random.RandomState(7); knock=np.zeros((h,w)); heap=np.zeros((h,w)); wx=(pn(h,w,33,1.5,3)-.5)*.22; wy=(pn(h,w,34,1.5,3)-.5)*.22
for cx,cy,a,L in((-.58,5.45,5,2.3),(.55,5.25,-6,2.0),(1.2,5.95,-12,.2),(.0,4.5,8,.25),(-1.3,4.6,12,.2)):
    t=np.radians(a); X=(u-cx+wx)*np.cos(t)+(v-cy+wy)*np.sin(t); Y=-(u-cx+wx)*np.sin(t)+(v-cy+wy)*np.cos(t)
    m=np.hypot(X/.21,Y/.30); blob=S(1.25,.55,m); fin=pn(h,w,40+int(L*10),.9,3,(.05,1))
    along=np.clip(-Y/L,0,1); trail=S(.21-.0*along,.09,np.abs(X))*(Y<0)*(1-along)**.8*S(.25,.65,fin+.25*(1-along))
    k=np.maximum(blob,trail)*rs.uniform(.75,1.); knock=np.maximum(knock,k); heap=np.maximum(heap,np.exp(-((m-1.3)/.28)**2)*.45*(Y<.2))
near=S(2.6,.5,np.hypot((u+.05)/.75,(v-5.)/1.0))*.62*(.6+.7*pn(h,w,35,1.3,2)); d=np.maximum(d,near); d=np.maximum(d,heap*.9); d*=1-.82*knock*(.65+.5*pn(h,w,32,.9))
save('SootDoor',np.clip(d,0,.93)*edgefade(h,w,0,0,0,0),15)
# 3. ceiling: 8 by 14 studs, thickest along the wall (left edge)
P=73; w,h=int(8*P),int(14*P); y,x=np.mgrid[0:h,0:w].astype(float); r=x/P; z=y/P-7
wob=(pn(h,w,21,1.7,2)-.5)*4.2+(pn(h,w,22,1.2,5)-.5)*1.4; q=np.hypot(r/1.0,z/.92); d=S(6.3,.4,q+wob)**.9; ring=np.exp(-((q+wob-5.0)/.35)**2)*.28
d=np.maximum(d,ring)*(.75+.5*pn(h,w,23,1.2,3)); save('SootCeiling',np.clip(d,0,.95)*edgefade(h,w,0,0,70,70)*S(0,60,w-1-x),24)
# preview over a grey wall
def over(n,bg):
    a=cv2.imread(n+'.png',-1).astype(float); return a[...,:3]*(a[...,3:]/255)+np.array(bg)*(1-a[...,3:]/255)
A,B,C=over('SootWall',(110,118,118)),over('SootDoor',(45,62,88)),over('SootCeiling',(92,98,98)); H=1022
c=np.zeros((H,A.shape[1]+B.shape[1]+C.shape[1]+20,3)); o=0
for i in(A,B,C): c[:min(H,i.shape[0]),o:o+i.shape[1]]=i[:H]; o+=i.shape[1]+10
cv2.imwrite('prev.png',c)
