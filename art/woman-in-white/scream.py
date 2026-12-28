# The Woman in White's scream: one long torn shriek, made from nothing.
import numpy as np, scipy.signal as S, wave
SR=44100; rng=np.random.default_rng(31); T=2.0; n=int(T*SR); t=np.arange(n)/SR
def slow(c,s): x=S.sosfilt(S.butter(2,c,fs=SR,output='sos'),rng.standard_normal(n+SR))[SR:]; return x/x.std()*s
def bp(x,a,b): return S.sosfilt(S.butter(2,[a,b],'band',fs=SR,output='sos'),x)
def voice(track,seed,rough,open_):
    global rng; rng=np.random.default_rng(seed)
    hz=np.interp(t,*zip(*track)); hz=S.savgol_filter(hz,2205,2); hz*=2**((slow(7,.35)+slow(40,.32)+.25*np.sin(2*np.pi*6.3*t))/12)
    ph=2*np.pi*np.cumsum(hz)/SR
    # torn folds: every other pulse weaker, and shaking between 60 and 110 times a second
    tear=1+rough*(.55*np.sin(ph/2+slow(20,.6))+.45*np.sin(2*np.pi*np.cumsum(84+slow(5,14))/SR)); y=np.zeros(n)
    F=((1250,260,1.),(2150,330,.95),(3250,420,.8),(4500,700,.35),(700,220,.45))
    for k in range(1,18):
        f=k*hz; g=sum(a*b*b/((f-c*open_)**2+b*b) for c,b,a in F)+.05; y+=np.sin(k*ph+rng.uniform(0,6.28))*g*k**-.35*(f<15000)
    y*=np.clip(tear,.05,None); return y/np.abs(y).max()
v=voice([(0,620),(.05,980),(.16,1320),(.55,1400),(.8,1290),(1.05,1460),(1.35,1180),(2,700)],1,.75,1.)
v+=.75*voice([(0,560),(.06,900),(.2,1190),(.6,1255),(.9,1170),(1.2,1300),(1.5,1010),(2,600)],2,.95,1.06)
v+=.45*voice([(0,300),(.1,440),(.5,520),(1.1,470),(2,300)],3,1.2,.92)      # a rawer throat under it
v+=.33*voice([(0,1300),(.1,2050),(.5,2500),(.9,2280),(1.3,2600),(2,1500)],4,.6,1.1) # the thin edge on top
rng=np.random.default_rng(9); air=bp(rng.standard_normal(n),2200,9000); air/=air.std(); v=v/np.abs(v).max()+air*.10*(1+.6*np.sin(2*np.pi*84*t))
env=np.interp(t,[0,.012,.05,.2,1.05,1.3,1.75,2],[0,.75,1,.95,1,.8,.18,0])*(1+slow(12,.10)); v*=env
v=np.tanh(v*2.6)/np.tanh(2.6)
# a small room so it is not dry
L=int(.9*SR); ir=rng.standard_normal(L)*np.exp(-np.arange(L)/(.18*SR)); ir=bp(ir,300,6500); ir/=np.sqrt((ir**2).sum()); w=S.fftconvolve(v,ir)[:n]
v=.86*v+.28*w*np.interp(t,[0,1.9,2],[1,1,0]); v=S.sosfilt(S.butter(2,170,'high',fs=SR,output='sos'),v); v*=.89/np.abs(v).max()
print('rms',[round(float(x.std()),2) for x in np.array_split(v,16)]); sp=np.abs(np.fft.rfft(v)); f=np.fft.rfftfreq(n,1/SR); print('centroid',(sp*f).sum()/sp.sum())
o=wave.open('scream.wav','wb'); o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((v*32767).astype('<i2').tobytes()); o.close()
