# The sounds of the Woman in White taking someone out of a hiding place. All made
# from noise and ringing bodies, nothing recorded.
# WomanJoints: three joints giving way as her head comes round (0, 1.05 and 2.1 s).
# TornOpen: a wooden door torn off its hinges, splinters, and the bits landing.
import numpy as np, scipy.signal as S, wave
SR=44100
rng=np.random.default_rng(7)
def ring(x,modes):
    y=np.zeros(len(x))
    for f,q,g in modes:
        b,a=S.iirpeak(f,q,fs=SR); y+=g*S.lfilter(b,a,x)
    return y
def band(x,lo,hi):
    return S.sosfilt(S.butter(2,[lo,hi],'band',fs=SR,output='sos'),x)
def verb(x,sec,wet,lo=150,hi=3500):
    n=int(sec*SR); ir=rng.standard_normal(n)*np.exp(-6.9*np.arange(n)/n); ir=band(ir,lo,hi); ir/=np.sqrt((ir**2).sum())
    w=S.fftconvolve(x,ir)[:len(x)]; return x+wet*w
def save(name,y,peak=.85):
    y=y/abs(y).max()*peak; w=wave.open(name,'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y*32767).astype('<i2').tobytes()); w.close(); return y

BONE=[(210,6,1.0),(390,9,.9),(640,11,.7),(1050,14,.45),(1720,16,.22),(2600,14,.1)]
def creak(sec,r0,r1,tune=1,seed=0):
    # Stick and slip: a slip every few hundredths of a second, never quite even.
    r=np.random.default_rng(seed); n=int((sec+.5)*SR); x=np.zeros(n); t=0.0
    while t<sec:
        p=t/sec; rate=r0+(r1-r0)*p**1.3
        i=int(t*SR); amp=(np.sin(np.pi*min(p*1.05,1))**.6)*r.uniform(.45,1)
        L=int(SR*r.uniform(.0008,.0022)); x[i:i+L]+=amp*r.standard_normal(L)*np.hanning(L)
        t+=max(r.normal(1,.28),.25)/rate
    return ring(x,[(f*tune,q,g) for f,q,g in BONE])
def crack(tune=1,seed=0):
    r=np.random.default_rng(seed); n=int(.5*SR); x=np.zeros(n)
    for d,a in [(0,.5),(.021,.35),(.043,1.0),(.062,.3)]:
        i=int(d*SR); L=int(.0016*SR); x[i:i+L]+=a*r.standard_normal(L)*np.hanning(L)
    y=ring(x,[(f*tune,q*.8,g) for f,q,g in BONE]+[(95,2,1.6)])
    return y
def joints():
    n=int(3.2*SR); y=np.zeros(n)
    def put(at,s,g):
        i=int(at*SR); s=s/abs(s).max()*g; m=min(len(s),n-i); y[i:i+m]+=s[:m]
    put(0,creak(.62,16,34,.95,1),.55)
    put(1.05,creak(.72,13,42,.86,2),.7)
    put(2.1,creak(.26,30,60,.8,5),.5); put(2.34,crack(.78,4),1.0)
    y=verb(y,.9,.22); y=S.sosfilt(S.butter(2,5200,'low',fs=SR,output='sos'),y)
    return y
def torn():
    n=int(2.9*SR); y=np.zeros(n); t=np.arange(n)/SR
    def put(at,s,g):
        i=int(at*SR); s=s/abs(s).max()*g; m=min(len(s),n-i); y[i:i+m]+=s[:m]
    # The blow.
    k=int(.5*SR); tt=np.arange(k)/SR
    thump=np.sin(2*np.pi*(52*tt+34*(1-np.exp(-tt*26))/26*1.6))*np.exp(-tt*9)
    put(0,thump,1.0)
    hit=rng.standard_normal(k)*np.exp(-tt*38); put(0,band(hit,90,5200),.95)
    WOOD=[(128,5,1.1),(235,7,1),(410,9,.9),(690,10,.7),(1120,11,.5),(1900,10,.35),(3100,8,.25)]
    # Splinters: thick at first, and then the last fibres.
    x=np.zeros(n); r=np.random.default_rng(21)
    for _ in range(190):
        a=r.exponential(.13); 
        if a>.62: continue
        i=int(a*SR); L=int(r.uniform(.001,.005)*SR); x[i:i+L]+=r.exponential(.5)*np.exp(-a*2.2)*r.standard_normal(L)*np.hanning(L)
    put(.004,ring(x,WOOD)+.35*band(x,2200,8000),1.0)
    # Hinges shriek as they bend.
    m=int(.34*SR); s=np.arange(m)/m; f=880+520*s-260*s**3; ph=2*np.pi*np.cumsum(f*(1+.02*np.repeat(r.standard_normal(m//200+1),200)[:m]))/SR
    sq=S.sawtooth(ph)*np.sin(np.pi*s)**.7*(.6+.4*np.abs(r.standard_normal(m))); put(.03,band(sq,700,5200),.34)
    # It lands, and bits after it.
    for a,g,tn in [(.62,.62,.8),(.79,.3,1.0),(.93,.2,1.15)]:
        h=np.zeros(int(.6*SR)); h[:int(.004*SR)]=r.standard_normal(int(.004*SR)); put(a,ring(h,[(f*tn,q,g2) for f,q,g2 in WOOD]),g)
    for _ in range(16):
        a=.75+r.exponential(.35); h=np.zeros(int(.2*SR)); h[:40]=r.standard_normal(40)
        if a<2.4: put(a,ring(h,[(f*r.uniform(1.6,3),q,g2) for f,q,g2 in WOOD]),r.uniform(.03,.12))
    y=np.tanh(1.5*y); return verb(y,1.3,.3)
if __name__=='__main__':
    j=save('WomanJoints.wav',joints(),.8); b=save('TornOpen.wav',torn(),.95)
