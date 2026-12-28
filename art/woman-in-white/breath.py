# The Woman in White's gasp when she sees someone, and her bare feet on boards. Made from nothing.
import numpy as np, scipy.signal as S, wave
SR=44100; rng=np.random.default_rng(5)
def bp(x,a,b,o=2): return S.sosfilt(S.butter(o,[a,b],'band',fs=SR,output='sos'),x)
def room(v,sec,wet,a,b):
    L=int(sec*SR); ir=bp(rng.standard_normal(L)*np.exp(-np.arange(L)/(sec*.22*SR)),a,b); ir/=np.sqrt((ir**2).sum()); return v+wet*S.fftconvolve(v,ir)[:len(v)]
def save(v,name,top):
    v=v/np.abs(v).max()*top; print(name,len(v)/SR,'rms',[round(float(x.std()),2) for x in np.array_split(v,10)])
    o=wave.open(name,'wb'); o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((v*32767).astype('<i2').tobytes()); o.close()
# breath drawn in fast, with a voice caught in it that climbs
n=int(1.5*SR); t=np.arange(n)/SR; k=np.clip(t/.75,0,1); air=rng.standard_normal(n)
x=np.zeros(n)
for a,b,g0,g1 in ((420,900,1,.5),(1100,1900,.9,1.1),(2400,3600,.4,1.2),(4500,8000,.1,.8)):
    y=bp(air,a,b); x+=y/y.std()*(g0+(g1-g0)*k)
hz=np.interp(t,[0,.1,.5,.75,1.5],[310,390,640,800,700])*2**(np.cumsum(rng.standard_normal(n))*0+S.sosfilt(S.butter(2,18,fs=SR,output='sos'),rng.standard_normal(n))*25*.03)
ph=2*np.pi*np.cumsum(hz)/SR; v=sum(np.sin(h*ph)*h**-1.1 for h in range(1,9))*(1+.8*np.sin(ph/2))*(1+.5*np.sin(2*np.pi*31*t))
g=x/x.std()*.55+v/v.std()*.5
g*=np.interp(t,[0,.06,.35,.68,.76,.8,1.5],[0,.35,.75,1,.9,0,0])
save(np.tanh(room(g,.8,.35,300,5000)*1.1)*np.interp(t,[0,1.3,1.5],[1,1,0]),'gasp.wav',.85)
# heel, then the slap of the sole, on hollow boards
n=int(.5*SR); t=np.arange(n)/SR
s=np.sin(2*np.pi*(78*t+14*(1-np.exp(-t*30))/30*4))*np.exp(-t*24)*1.0+.45*np.sin(2*np.pi*162*t)*np.exp(-t*34)+.22*np.sin(2*np.pi*311*t)*np.exp(-t*48)
q=np.clip(t-.028,0,None); sl=bp(rng.standard_normal(n),700,3200); s+=sl/sl.std()*.30*np.exp(-q*85)*(t>.028)
c=bp(rng.standard_normal(n),150,600); s+=c/c.std()*.16*np.exp(-t*40); s*=np.interp(t,[0,.002],[0,1])
save(np.tanh(room(s,.45,.25,90,2500)*1.5)*np.interp(t,[0,.4,.5],[1,1,0]),'step.wav',.9)
