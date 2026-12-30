"""The loops the game uses, from rooms.py: the clock (a tick at 0 s and a tock at 1 s), rain with rare far thunder, and the hum of old lights. Rain and hum join up with their own beginnings."""
from rooms import *
def ogg(nm,y,pk):
    y=y/np.abs(y).max()*pk; wavfile.write(nm+'.wav',SR,(y*32767).astype('int16')); print(nm,len(y)/SR,'join',np.abs(y[0]-y[-1]).max(),'step',np.abs(np.diff(y,axis=0)).mean(),'rms',round(20*np.log10(np.sqrt((y**2).mean())),1))
m=Mix(2.); m.add(0,far(tick(0),.5),.35); m.add(1.,far(tick(1),.5),.35); y=m.room(.9,200,4200,.8); y[int(1.96*SR):]=0; y[int(.985*SR):SR]*=np.linspace(1,0,SR-int(.985*SR))[:,None]; ogg('ClockTick',y,.7)
def seam(y,L,x):   # the last x seconds are blended over the beginning
    n=L*SR; k=x*SR; w=np.linspace(0,1,k)[:,None]; o=y[:n].copy(); o[:k]=y[:k]*np.sqrt(w)+y[n:n+k]*np.sqrt(1-w); return o
L=120; y=rain(L+3); y=seam(y,L,3)
for at,v,p in ((41.,1.,.6),(97.,.65,.35)):
    u=T(7.); e=np.clip(u/.9,0,1)**2*np.exp(-u/2.)*(.55+.45*np.abs(flt(nz(len(u)),'lowpass',2.6,1))/.004).clip(0,1.8)*np.clip((7-u)/1.,0,1); i=int(at*SR); y[i:i+len(u)]+=far(flt(nz(len(u)),'bandpass',[28,170],1)*e*.115*v,p)
y=np.tanh(y/np.sqrt((y**2).mean())*.06/.8)*.8; ogg('Rain',y,min(np.abs(y).max(),.8))
L=40; n=L*SR; t=np.arange(n)/SR; q=lambda f: round(f*L)/L; y=np.zeros((n,2))
for f,a in ((55,1.),(110,.5),(165,.16),(220,.13),(330,.05)):
    for c,s in enumerate((-1,1)): y[:,c]+=a*np.sin(2*np.pi*q(f+s*.04*f/55)*t+R.uniform(0,6))*(1+.18*np.sin(2*np.pi*q(.075+.025*c)*t+f))
y*=.030; y+=seam(loopnoise(n+3*SR,70,380)*.016+loopnoise(n+3*SR,350,1500)*.0025,L,3)
bz=sum(np.sin(2*np.pi*110*k*t+k)/k**.8 for k in range(4,22,2)); bz=flt(np.r_[bz[-SR:],bz],'bandpass',[500,2600])[SR:]; y+=far(bz*.0016*(1+.3*np.sin(2*np.pi*.4*t)),.5); ogg('OldLights',y,.25)
