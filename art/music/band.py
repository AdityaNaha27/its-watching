"""A small band made from nothing: piano, plucked bass, brushes, vibraphone, reed and triangle. Original, no samples."""
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve, lfilter
from scipy.io import wavfile
SR=44100; R=np.random.default_rng(13)
NAMES={'C':0,'Db':1,'D':2,'Eb':3,'E':4,'F':5,'Gb':6,'G':7,'Ab':8,'A':9,'Bb':10,'B':11}
def hz(n): 
    p,o=(n[:-1],int(n[-1])); return 440*2**((NAMES[p]+12*(o+1)-69)/12)
def flt(x,kind,f,o=2): return sosfilt(butter(o,np.array(f)/(SR/2),kind,output='sos'),x)
def T(s): return np.arange(int(s*SR))/SR
def piano(f,vel=.6,dur=4.,soft=.5):
    t=T(dur+1.2); y=np.zeros((len(t),2)); B=.00035*(f/220)**1.1; N=min(int(9000/f),26); tau0=6.5*(220/f)**.45
    for k in range(1,N+1):
        fk=f*k*np.sqrt(1+B*k*k); a=vel*np.exp(-(k-1)*(.42+.55*soft*(1-vel)))/(1+.02*k*k)*(.35+.65*abs(np.sin(np.pi*k*.127))+.1)
        for d,g in ((-.00035,.5),(.00045,.5)):
            ph=R.uniform(0,6.28); e=.72*np.exp(-t/(tau0/(1+.35*k)))+.28*np.exp(-t/(tau0*2.2/(1+.2*k))); s=a*g*e*np.sin(2*np.pi*fk*(1+d)*t+ph); pan=.5+.22*np.log2(f/262)/3+.08*np.sign(d); pan=np.clip(pan,.15,.85); y[:,0]+=s*np.cos(pan*np.pi/2); y[:,1]+=s*np.sin(pan*np.pi/2)
    th=flt(R.normal(0,1,len(t)),'lowpass',420)*np.exp(-t/.018)*.9*vel; y+=th[:,None]*.35
    at=np.clip(t/.004,0,1); rel=np.where(t>dur,np.exp(-(t-dur)/.16),1); return y*(at*rel)[:,None]*.30
def bass(f,vel=.8,dur=1.2):
    t=T(dur+.35); y=np.zeros(len(t))
    for k in range(1,15):
        a=np.sin(np.pi*k*.21)/k**1.05; y+=a*np.exp(-t*(1.1+.55*k**1.35))*np.sin(2*np.pi*f*k*np.sqrt(1+.00012*k*k)*t*(1)+.3*k)
    f0=np.exp(-t/.03)*.012; y+=.35*np.sin(2*np.pi*(f*t+f*np.cumsum(f0)/SR))*np.exp(-t/1.1)
    kn=flt(R.normal(0,1,len(t)),'bandpass',[700,2600])*np.exp(-t/.007)*.35; y=(y+kn)*np.clip(t/.005,0,1)*np.where(t>dur,np.exp(-(t-dur)/.07),1); y=np.tanh(y*1.2)*vel*.52; return np.c_[y,y]
def vibes(f,vel=.5,dur=4.,rate=4.6):
    t=T(dur+1.5); y=.9*np.sin(2*np.pi*f*t)*np.exp(-t/2.6)+.20*np.sin(2*np.pi*f*3.99*t)*np.exp(-t/.55)+.06*np.sin(2*np.pi*f*9.9*t)*np.exp(-t/.09); y*=np.clip(t/.003,0,1)*np.where(t>dur,np.exp(-(t-dur)/.35),1)*vel*.26; tr=.5+.5*np.sin(2*np.pi*rate*t); return np.c_[y*(.62+.38*tr),y*(.62+.38*(1-tr))]
def triangle(f,vel=.4,choke=None):
    # a bent steel rod: its overtones are not in tune, and each is two that beat
    t=T(6.5); y=np.zeros((len(t),2))
    for r,a,tau,b in ((1,.85,2.6,.9),(2.0,.10,1.7,1.6),(2.756,.42,1.6,2.3),(3.72,.13,1.0,3.1),(5.404,.16,.75,4.1),(6.31,.06,.5,5.),(8.933,.05,.3,6.)):
        if f*r>17000: continue
        for i,s in enumerate((-1,1)): y[:,i]+=a*np.exp(-t/tau)*(np.sin(2*np.pi*(f*r+s*b*.5)*t+R.uniform(0,6))+.7*np.sin(2*np.pi*(f*r-s*b*.32)*t+R.uniform(0,6)))
    ck=flt(R.normal(0,1,len(t)),'highpass',6500)*np.exp(-t/.0022)*.5; y+=ck[:,None]; e=np.clip(t/.0012,0,1)
    if choke: e=e*np.where(t>choke,np.exp(-(t-choke)/.02),1)
    return y*e[:,None]*vel*.13
def reed(notes,vel=.5):
    """one breath: [(name, seconds)], notes slide into each other"""
    L=sum(d for _,d in notes); t=T(L+.35); f=np.zeros(len(t)); i=0
    for n,d in notes: j=i+int(d*SR); f[i:j]=np.log(hz(n)); i=j
    f[i:]=np.log(hz(notes[-1][0])); g=np.exp(-np.arange(int(.09*SR))/(.018*SR)); g/=g.sum(); f=np.exp(fftconvolve(np.r_[np.full(len(g),f[0]-.03),f],g)[len(g):len(g)+len(f)])
    q=np.zeros(len(t)); i=0
    for n,d in notes: j=min(i+int(d*SR),len(t)); u=np.arange(j-i)/SR; q[i:j]=np.clip((u-.28)/.5,0,1); i=j
    f=f*(1+.0065*q*np.sin(2*np.pi*4.9*t+.6*np.sin(.7*t))); ph=2*np.pi*np.cumsum(f)/SR; env=np.clip(t/.11,0,1)**1.5*np.clip((L+.3-t)/.3,0,1)*(.75+.25*np.sin(np.pi*np.clip(t/L,0,1)))
    y=np.zeros(len(t))
    for k,a in ((1,1),(2,.09),(3,.50),(4,.05),(5,.26),(6,.05),(7,.13),(8,.03),(9,.06),(11,.025)): y+=a*env**(1+.22*k)*np.sin(k*ph)
    y+=.055*flt(R.normal(0,1,len(t)),'bandpass',[900,5200])*env; y=flt(y,'lowpass',3400)*vel*.30; return np.c_[y*.95,y*.78]
def brush(kind,vel=.3,dur=.5):
    t=T(dur+.1); n=R.normal(0,1,(len(t),2)); n=np.stack([flt(n[:,i],'bandpass',[1500,7500]) for i in (0,1)],1)
    e=np.sin(np.pi*np.clip(t/dur,0,1))**1.3*(.8+.2*np.sin(2*np.pi*11*t)) if kind=='swirl' else np.exp(-t/.045)+.25*np.exp(-t/.2)
    return n*e[:,None]*vel*.10
class Mix:
    def __init__(s,sec): s.y=np.zeros((int(sec*SR),2)); s.w=np.zeros_like(s.y)
    def add(s,at,x,wet=.25,g=1.):
        i=int(max(at,0)*SR); x=x[:len(s.y)-i]; s.y[i:i+len(x)]+=x*g; s.w[i:i+len(x)]+=x*g*wet
    def room(s,rt=2.2,lo=250,hi=4200,g=1.):
        t=T(rt*1.3); out=np.zeros_like(s.y)
        for c in (0,1): ir=flt(R.normal(0,1,len(t)),'bandpass',[lo,hi])*np.exp(-6.9*t/rt)*np.clip(t/.03,0,1); ir/=np.sqrt((ir**2).sum()); out[:,c]=fftconvolve(s.w[:,c],ir)[:len(s.y)]
        return s.y+out*g
def wow(y,depth=.0016,seed=1):
    r=np.random.default_rng(seed); t=np.arange(len(y))/SR; d=depth*SR*(np.sin(2*np.pi*.55*t+r.uniform(0,6))+.45*np.sin(2*np.pi*1.31*t+r.uniform(0,6))+.12*np.sin(2*np.pi*6.1*t)); p=np.clip(np.arange(len(y))+d,0,len(y)-1); return np.stack([np.interp(p,np.arange(len(y)),y[:,c]) for c in (0,1)],1)
def oldradio(y,lo=230,hi=3900,crack=.5,hiss=.0022,mono=.8,width=1.):
    m=y.mean(1,keepdims=True); y=y*(1-mono)+m*mono; y=np.stack([flt(flt(y[:,c],'highpass',lo),'lowpass',hi) for c in (0,1)],1); y=np.tanh(y*1.7)/1.7
    n=len(y); r=np.random.default_rng(4); c=np.zeros(n); k=r.integers(0,n,int(n/SR*7*crack)); c[k]=r.exponential(.05,len(k))*r.choice([-1,1],len(k)); c=flt(c,'bandpass',[900,6500])*2.4; h=flt(r.normal(0,1,n),'bandpass',[700,6000])*hiss*(1+.4*np.sin(2*np.pi*np.arange(n)/SR*1.3)); return y+(c+h)[:,None]
def save(name,y,peak=.80,fade=(.05,2.5)):
    y=y-y.mean(0); y=y/np.abs(y).max()*peak; a,b=int(fade[0]*SR),int(fade[1]*SR); y[:a]*=np.linspace(0,1,a)[:,None]; y[-b:]*=np.linspace(1,0,b)[:,None]**1.5; wavfile.write(name,SR,(y*32767).astype('int16')); rms=20*np.log10(np.sqrt((y**2).mean())); print(name,'%.1fs rms %.1f dB'%(len(y)/SR,rms))
