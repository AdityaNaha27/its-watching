"""Room 1207: running for the door. Sample B of tension.py, unchanged but for its screeches, as a loop that joins up with its own beginning. Original, by band.py."""
import tension
from tension import *
BARS=32; L=BARS*4*b; n=int(L*SR); m=Mix(L+4)
tension.BARS=BARS; tension.screech=lambda *a,**k: None
synth(m)
g=np.ones(len(m.y))
for i in range(4,33,4): g[int((i*4*b-2*s16)*SR):int((i*4*b-.02)*SR)]=0
g=np.convolve(g,np.ones(200)/200,'same')[:,None]; g[n:]=1; m.y*=g; m.w*=g
y=m.room(.9,220,7000,.7); y[:len(y)-n]+=y[n:]; y=y[:n]; y=np.stack([flt(np.r_[y[-SR:,c],y[:,c]],'highpass',45)[SR:] for c in (0,1)],1)
y=np.tanh(y/np.sqrt((y**2).mean())*.255); y=y/np.abs(y).max()*.75; wavfile.write('chase3.wav',SR,(y*32767).astype('int16')); print(n/SR,'rms',20*np.log10(np.sqrt((y**2).mean())))
for q in ('chase3.wav','ts.wav','chase2.wav'):
    r,z=wavfile.read(q); z=(z/32768.).mean(1); print(q,[round(20*np.log10(np.sqrt((flt(z,'bandpass',bb)[:20*SR]**2).mean())),1) for bb in ((30,150),(150,500),(500,2000),(2000,9000))])
