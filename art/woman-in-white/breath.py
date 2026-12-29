# The Woman in White's bare feet on boards. Made from nothing.
import numpy as np, scipy.signal as S, wave
SR=44100; rng=np.random.default_rng(5)
def bp(x,a,b,o=2): return S.sosfilt(S.butter(o,[a,b],'band',fs=SR,output='sos'),x)
def room(v,sec,wet,a,b):
    L=int(sec*SR); ir=bp(rng.standard_normal(L)*np.exp(-np.arange(L)/(sec*.22*SR)),a,b); ir/=np.sqrt((ir**2).sum()); return v+wet*S.fftconvolve(v,ir)[:len(v)]
def save(v,name,top):
    v=v/np.abs(v).max()*top; print(name,len(v)/SR,'rms',[round(float(x.std()),2) for x in np.array_split(v,10)])
    o=wave.open(name,'wb'); o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((v*32767).astype('<i2').tobytes()); o.close()
# heel, then the slap of the sole, on hollow boards
n=int(.5*SR); t=np.arange(n)/SR
s=np.sin(2*np.pi*(78*t+14*(1-np.exp(-t*30))/30*4))*np.exp(-t*24)*1.0+.45*np.sin(2*np.pi*162*t)*np.exp(-t*34)+.22*np.sin(2*np.pi*311*t)*np.exp(-t*48)
q=np.clip(t-.028,0,None); sl=bp(rng.standard_normal(n),700,3200); s+=sl/sl.std()*.30*np.exp(-q*85)*(t>.028)
c=bp(rng.standard_normal(n),150,600); s+=c/c.std()*.16*np.exp(-t*40); s*=np.interp(t,[0,.002],[0,1])
save(np.tanh(room(s,.45,.25,90,2500)*1.5)*np.interp(t,[0,.4,.5],[1,1,0]),'step.wav',.9)
