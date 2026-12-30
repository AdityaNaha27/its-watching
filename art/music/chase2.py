"""Room 1207: running for the door. A growling synth bass, an alarm and struck metal. Joins up with its own beginning. Original, by band.py. The violins and screeches of tension.py are not used."""
import tension
from tension import *
BARS=32; L=BARS*4*b; n=int(L*SR); m=Mix(L+4)
def clang(at,v,p,up=1.):
    # a cracked bell hit with a hammer: clashing overtones, driven until they tear
    u=T(1.5); s=sum(a*np.sin(2*np.pi*f*up*d*u+R.uniform(0,6))*np.exp(-u/t) for f,a,t in ((466,.8,.42),(497,.8,.38),(741,.7,.34),(1109,.9,.30),(1187,.8,.26),(1733,.8,.22),(2489,.8,.17),(2637,.7,.15),(3729,.6,.11),(5231,.45,.07)) for d in (1,1.006))
    s=s*(1+.6*np.sin(2*np.pi*143*u)*np.exp(-u/.25))+flt(nz(len(u)),'bandpass',[1500,9000])*np.exp(-u/.012)*3.; s=np.tanh(s*1.1)*np.exp(-u/.55)*np.clip(u/.0008,0,1); s=flt(s,'highpass',380); m.add(at,far(s*v,p),.45)
for i in range(BARS):
    t=i*4*b; x=(i%8)/8; big=i>=16; root=[41.2,41.2,43.65,41.2,41.2,46.25,43.65,38.9][i%8]
    for k in range(16): acc=k in (3,6,11,14); pulse(m,t+k*s16,root*(2 if acc else 1)*2,(.42 if k%4==0 else .30),500+2600*x**1.5+700*acc+(500 if big else 0))
    for d,f in enumerate((1244.5,1318.5,1864.7)):
        u=T(4*b); g=flt(((u/s16/2)%1<.5)*1.,'lowpass',90,1); s=np.tanh(1.5*np.sin(2*np.pi*f*2**(x/12)*u+2.2*np.sin(2*np.pi*f*.503*u))); m.add(t,far(s*g*(.045+.055*x)*np.clip((4*b-u)/.01,0,1),.3+.2*d),.35)
    hit(m,t,.6,44); hit(m,t+6*s16,.4,44); hit(m,t+10*s16,.45,44)
    if i%2: hit(m,t+14*s16,.4,52)
    if big: hit(m,t+3*s16,.34,50)
    for j,k in enumerate([(4,12),(4,12,15),(4,7,12),(4,10,12,14)][i%4] if not big else [(4,7,12),(2,4,12,15),(4,7,10,12),(4,8,10,12,14,15)][i%4]): clang(t+k*s16,.44 if k in (4,12) else .29,[.25,.75,.4,.65,.2,.8][j],1. if k in (4,12) else 1.122)
    for k in range(16): tick(m,t+k*s16,.13 if k%2==0 else .08,.3+.4*(k%2))
g=np.ones(len(m.y))
for i in (8,16,24,32): g[int((i*4*b-2*s16)*SR):int((i*4*b-.02)*SR)]=0
g=np.convolve(g,np.ones(200)/200,'same')[:,None]; g[n:]=1; m.y*=g; m.w*=g
y=m.room(.9,220,7000,.7); y[:len(y)-n]+=y[n:]; y=y[:n]; y=np.stack([flt(np.r_[y[-SR:,c],y[:,c]],'highpass',45)[SR:] for c in (0,1)],1)
y=np.tanh(y/np.sqrt((y**2).mean())*.25); y=y/np.abs(y).max()*.75; wavfile.write('chase2.wav',SR,(y*32767).astype('int16')); print('len',n/SR,'join',np.abs(y[0]-y[-1]).max(),'rms',20*np.log10(np.sqrt((y**2).mean())))
def bands(z): return [[round(20*np.log10(np.sqrt((flt(z,'bandpass',bb)[int(i*5*SR):int((i+1)*5*SR)]**2).mean())+1e-6)) for i in range(int(len(z)/SR/5))] for bb in ((30,150),(150,500),(500,2000),(2000,9000))]
for r in bands(y.mean(1)): print(r)
r,o=wavfile.read('ts.wav'); print('sample'); [print(q) for q in bands(o.mean(1)/32768.)]
r,o=wavfile.read('chase.wav'); print('old rms',20*np.log10(np.sqrt(((o/32768.)**2).mean())))
