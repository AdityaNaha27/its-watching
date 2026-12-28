# The Woman in White's hum: her toy piano tune in a closed-mouth voice, made from nothing.
import numpy as np, scipy.signal as S, wave
SR=44100; rng=np.random.default_rng(13); BASE=185.0   # F sharp 3 is "0"
# seconds, half steps, how long. The tune twice; the second time it does not finish.
A=[(0,7,.95),(.98,3,.98),(2.0,8,1.05),(3.1,7,1.35),(4.5,2,1.75),(6.35,-1,2.5)]
B=[(10.0,7,.95),(10.98,3,.98),(12.0,8,1.05),(13.1,10,1.5),(14.7,7,1.2),(16.0,2,2.6)]
N=A+B; T=20.0; n=int(T*SR); t=np.arange(n)/SR
f=np.zeros(n); amp=np.zeros(n)
# pitch glides between notes of one breath, scooping up a little into each
for ph in (A,B):
    a0=int((ph[0][0]-.05)*SR); a0=max(a0,0); e=ph[-1][0]+ph[-1][2]; a1=int(e*SR); tt=t[a0:a1]; target=np.zeros(a1-a0)
    for i,(s,p,d) in enumerate(ph): target[tt>=s-.03]=p
    b=np.exp(-np.arange(int(.35*SR))/(.052*SR)); b/=b.sum(); g=S.fftconvolve(np.r_[np.full(len(b),ph[0][1]-1.2),target],b)[len(b):len(b)+len(target)]
    env=np.zeros(len(tt))
    for i,(s,p,d) in enumerate(ph):
        x=np.clip((tt-s)/.13,0,1); y=np.clip((s+d-tt)/(.16 if i<len(ph)-1 else 1.3),0,1); w=(x*x*(3-2*x))*(y*y*(3-2*y))*(.82+.18*np.sin(np.clip((tt-s)/d,0,1)*np.pi)); env=np.maximum(env,w*(1 if i<len(ph)-1 else .85))
    env=np.maximum(env,.42*((tt>ph[0][0]+.1)&(tt<ph[-1][0]))); k=np.hanning(int(.05*SR)); env=S.fftconvolve(env,k/k.sum(),'same')
    f[a0:a1]=g; amp[a0:a1]=env
amp=np.clip(amp,0,None); f[amp==0]=0
def slow(c,s): x=S.sosfilt(S.butter(2,c,fs=SR,output='sos'),rng.standard_normal(n+SR))[SR:]; return x/x.std()*s
vib=.22*np.sin(2*np.pi*np.cumsum(4.7+slow(1.2,.25))/SR); vib*=np.clip(np.interp(t,[s+.35 for s,_,_ in N],[1]*len(N)),0,1)
semi=f+vib+slow(3,.10)+slow(25,.035); hz=BASE*2**(semi/12); ph=2*np.pi*np.cumsum(hz)/SR
# closed lips: strong low hum, a dip near 700, a little nose above
def tract(F):
    g=0
    for c,b,a in ((265,75,1.),(1020,190,.15),(2150,280,.05),(3100,380,.010)): g=g+a*b*b/((F-c)**2+b*b)
    return g*(1-.75*np.exp(-((F-700)/190)**2))+.0012
shim=1+slow(9,.05)+slow(40,.03); v=np.zeros(n)
for k in range(1,26): F=k*hz; v+=np.sin(k*ph+rng.uniform(0,6.28)*(k>1)*.35)*tract(F)*(k**-.9)*(1+slow(6,.05))
v*=amp**1.25*shim
# breath through the nose, always under it, and one clear breath in before each phrase
z=rng.standard_normal(n); air=S.sosfilt(S.butter(2,[700,5200],'band',fs=SR,output='sos'),z); air/=air.std(); v=v/np.abs(v).max(); out=v+air*.012*amp
for s0 in (9.05,19.1):
    e=np.exp(-((t-(s0+.42))/.24)**2); out+=S.sosfilt(S.butter(2,[1100,4200],'band',fs=SR,output='sos'),rng.standard_normal(n))*e*.045
# an empty corridor around her
L=int(2.6*SR); ir=rng.standard_normal((L,2))*np.exp(-np.arange(L)/(.55*SR))[:,None]; ir=S.sosfilt(S.butter(2,[180,2600],'band',fs=SR,output='sos'),ir,axis=0); ir/=np.sqrt((ir**2).sum(0)); ir=ir.mean(1)
wet=np.fft.irfft(np.fft.rfft(np.r_[out,np.zeros(L)])*np.fft.rfft(np.r_[ir,np.zeros(n)]),n+L); wet[:L]+=wet[n:]  # tail wraps, so it loops
mix=out*.8+wet[:n]*.42; mix=S.sosfiltfilt(S.butter(2,90,'high',fs=SR,output='sos'),mix); mix*=.7/np.abs(mix).max(); print('seam',mix[0],mix[-1],'rms',mix.std())
w=wave.open('hum.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix*32767).astype('<i2').tobytes()); w.close()
