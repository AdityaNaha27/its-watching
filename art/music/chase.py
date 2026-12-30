"""Room 1207: running for the door. The lobby waltz's notes at four times the speed, over drums and grinding strings. Joins up with its own beginning. Original, by band.py."""
from toy import *
b=60/176.; BARS=32; L=BARS*4*b; n=int(L*SR); s16=b/4; m=Mix(L+8); h=lambda s=.004: abs(R.normal(0,s))
nz=lambda k: R.normal(0,1,k)
def drum(v,f=52,d=.16):
    u=T(.7); s=np.sin(2*np.pi*(f*u-1.1*np.exp(-u/.022)))*np.exp(-u/d)+flt(nz(len(u)),'bandpass',[120,1400])*np.exp(-u/.018)*.6; return far(np.tanh(s*1.6)*v,.5)
def rim(v,p):
    u=T(.25); return far((flt(nz(len(u)),'bandpass',[1100,4200])*np.exp(-u/.012)+.5*np.sin(2*np.pi*415*u)*np.exp(-u/.02))*v,p)
def bowed(ns,dur,v,trem=True,slide=0.,cut=3200):
    # a few cellos and violins, digging in, each a little out of tune
    u=T(dur+.25); y=np.zeros((len(u),2))
    for i,nm in enumerate(ns):
        for c in (0,1):
            f=hz(nm)*2**((R.normal(0,.09)+slide*np.clip(u/dur,0,1)**1.6)/12); ph=np.cumsum(f)/SR+R.uniform(0,1); y[:,c]+=2*(ph%1)-1+.12*flt(nz(len(u)),'bandpass',[1500,6000])
    y=np.stack([flt(flt(y[:,c],'lowpass',cut),'highpass',110) for c in (0,1)],1)/len(ns)**.7
    e=np.clip(u/.012,0,1)*np.where(u>dur,np.exp(-(u-dur)/.05),1)
    if trem: e=e*(.30+.70*np.abs(np.sin(np.pi*u/s16*.5))**.7*0+.70*np.exp(-((u%s16)/s16)*2.2))
    return y*e[:,None]*v
R4=['A1','A1','A1','A1','F1','F1','E1','E1','A1','A1','Bb1','Bb1','F1','E1','Eb1','E1']; roots=R4*2
CH={'A1':['A3','C4','E4'],'F1':['A3','C4','F4'],'E1':['Ab3','D4','F4'],'Bb1':['Bb3','D4','F4'],'Eb1':['A3','Eb4','Gb4']}
RUN={'A1':['E6','C6','B5','A5','B5','C6','E6','A6'],'F1':['C6','E6','A6','F6','E6','C6','A5','C6'],'E1':['Ab6','F6','D6','B5','D6','F6','E6','D6'],'Bb1':['Bb5','D6','F6','E6','D6','Bb5','A5','Bb5'],'Eb1':['Eb6','A5','Gb6','Eb6','C6','A5','Gb5','A5']}
for i in range(BARS):
    t0=i*4*b; r=roots[i]; half=i%16; big=i>=16
    for k in range(8):                                   # engine
        acc=k in (0,3,6); x=bass(hz(r)*(2 if k==7 else 1),.95 if acc else .62,.42*b); m.add(t0+k*b/2+h(),x,.06,.42)
        if acc or (big and k==5): m.add(t0+k*b/2,drum(.62 if k==0 else .46,54 if k==0 else 60),.25,.62)
        m.add(t0+k*b/2+h(),piano(hz(r[:-1]+'2'),.62 if acc else .34,.35*b,.2),.15,.9)
    for k in range(16):
        if k%4!=0: m.add(t0+k*s16+h(.002),rim((.10 if k%2==0 else .06)*(2.4 if big else 1.8),.3+.4*(k%2)),.2)
    m.add(t0,bowed([r[:-1]+'2',r[:-1]+'3'],4*b,.17),.2)
    if half>=2 or big: m.add(t0,bowed(CH[r],4*b,.20+.06*(half/16)+(.04 if big else 0)),.3)
    if half in (3,7,11) : m.add(t0+3*b,bowed(['E5','F5','Bb5'],.42*b,.40,False,0,4800),.6); m.add(t0+3.5*b,bowed(['E5','F5','Bb5'],.25*b,.32,False,0,4800),.6)
    if half in (14,15): m.add(t0,bowed(['E4','F4','B4'],4*b,.20+.09*(half-14),True,1. ,3800),.5)
    if 4<=half or big:                                   # the waltz, running
        for k in range(16):
            if (k*5+i)%11==0: continue
            nm=RUN[r][k%8]; m.add(t0+k*s16+h(.003),far(toy(hz(nm)*(1.0595 if half>=12 and k%8==5 else 1),.42 if k%4==0 else .27)[:int(.9*SR)],.3+.4*((k//2)%2)),.45,1.5)
    if half==0:
        for d,nm in enumerate(('A1','A2','Bb2')): m.add(t0,piano(hz(nm),.9,3*b,.1),.5,1.2)
y=m.room(1.6,150,5500,.8); y[:len(y)-n]+=y[n:]; y=y[:n]
y=np.stack([flt(np.r_[y[-SR:,c],y[:,c]],'highpass',38)[SR:] for c in (0,1)],1); y=np.tanh(y/np.abs(y).max()*1.7); y=y/np.abs(y).max()*.72
wavfile.write('chase.wav',SR,(y*32767).astype('int16')); print('len',n/SR,'join',np.abs(y[0]-y[-1]).max(),'step',np.abs(np.diff(y,axis=0)).mean())
z=y.mean(1)
for bb in ((30,150),(150,500),(500,2000),(2000,9000)): x=flt(z,'bandpass',bb); print('  ',bb,[round(20*np.log10(np.sqrt((x[int(i*4*4*b*SR):int((i+1)*4*4*b*SR)]**2).mean())+1e-6)) for i in range(8)])
