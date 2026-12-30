"""Room 1207, harsher: samples of high violins and synth. Original, by band.py."""
from band import *
far=lambda x,p: np.c_[x*np.cos(p*np.pi/2),x*np.sin(p*np.pi/2)]
nz=lambda k: R.normal(0,1,k)
b=60/184.; s16=b/4; BARS=18; L=BARS*4*b
def bp(x,f,w): return flt(x,'bandpass',[f*(1-w),f*(1+w)],1)
def violin(f0,dur,v,p,f1=None,trem=0.,harsh=1.,att=.015,vib=.25):
    """one player. Slides from f0 to f1. trem: bow strokes a second. harsh: how close to the bridge"""
    u=T(dur+.12); k=len(u); f1=f1 or f0; x=np.clip(u/dur,0,1); f=f0*(f1/f0)**(x**1.3)*2**((R.normal(0,.10)+vib*np.clip(u/.3,0,1)*np.sin(2*np.pi*R.uniform(5.6,7.2)*u+R.uniform(0,6))+.10*flt(nz(k),'lowpass',30,1)/.03*.3)/12)
    ph=np.cumsum(f)/SR+R.uniform(0,1); s=np.zeros(k)
    for h in range(1,24):
        if f0*h>15000: break
        s+=np.sin(2*np.pi*h*ph+h*.3)/h**(1.25-.62*harsh)*(np.where(f*h<16000,1,0))
    s=s*(1+.35*harsh*flt(nz(k),'lowpass',260,1)/.1)+.55*harsh*bp(nz(k),3600,.6)      # the bow scrapes
    s=.35*s+1.1*bp(s,2900,.3)+.6*bp(s,1150,.3)+.7*bp(s,5200,.25)*harsh
    e=np.clip(u/att,0,1)*np.where(u>dur,np.exp(-(u-dur)/.025),1)
    if trem: q=(u*trem*R.uniform(.96,1.04)+R.uniform(0,1))%1; e=e*(.25+.75*np.minimum(q/.12,1)*np.exp(-q*1.3))
    return far(s*e*v,p)
def section(m,at,fs,dur,v,players=3,to=None,**k):
    for i,f in enumerate(fs):
        for j in range(players): m.add(at+abs(R.normal(0,.008)),violin(f*2**(R.normal(0,.12)/12),dur,v/np.sqrt(players*len(fs)),R.uniform(.15,.85),f1=(to[i] if to else None),**k),k.get('w',.35) if False else .35)
def hit(m,at,v,f=46):
    u=T(1.1); s=np.sin(2*np.pi*(f*u-1.6*np.exp(-u/.03)))*np.exp(-u/.28)+flt(nz(len(u)),'bandpass',[90,2600])*np.exp(-u/.03)*.8; m.add(at,far(np.tanh(s*2.2)*v,.5),.4)
def tick(m,at,v,p): u=T(.12); m.add(at,far(flt(nz(len(u)),'bandpass',[1800,6500])*np.exp(-u/.009)*v,p),.3)
def metal(m,at,v):
    u=T(1.6); s=sum(np.sin(2*np.pi*f*u+R.uniform(0,6))*np.exp(-u/d) for f,d in ((523,.5),(787,.4),(1141,.35),(1693,.25),(2377,.2),(3310,.13))); m.add(at,far(np.tanh((s+flt(nz(len(u)),'highpass',900)*np.exp(-u/.02))*.8)*v,R.uniform(.2,.8)),.7)
E5,F5,Bb5,B5,E6,F6,Bb6,B6=[hz(x) for x in ('E5','F5','Bb5','B5','E6','F6','Bb6','B6')]
def saw(ph): return 2*(ph%1)-1
def pulse(m,at,f,v,cut):
    u=T(s16*.95+.03); s=sum(saw(f*d*u+R.uniform(0,1)) for d in (1,1.012,.5)); s=np.tanh(s*2.4); s=flt(s,'lowpass',cut,2)*np.exp(-u/.075)*np.clip(u/.002,0,1)*np.clip((u[-1]-u)/.01,0,1); m.add(at,far(s*v,.5),.08)
def screech(m,at,dur,f0,f1,v,p):
    # two saws fighting each other through a ring modulator
    u=T(dur); f=f0*(f1/f0)**((u/dur)**2); ph=np.cumsum(f)/SR; s=saw(ph)+saw(ph*1.0595+.3)+.8*saw(ph*1.414); s=s*np.sin(2*np.pi*(37+30*u/dur)*u); s=np.tanh(flt(s,'bandpass',[700,7000],2)*2.5); m.add(at,far(s*np.clip(u/.06,0,1)*np.clip((dur-u)/.02,0,1)*v,p),.5)
def rise(i): return (i%8)/8
def violins(m,v=1.,hits=True):
    for i in range(BARS):
        t=i*4*b; up=2**((i//4)*1/12); x=rise(i)
        # shaking cluster that creeps upward and never lands
        section(m,t,[E5*up,F5*up,Bb5*up],4*b,(.10+.10*x)*v,3,to=[E5*up*1.03,F5*up*1.05,Bb5*up*1.04],trem=1/s16/2*1.,harsh=1.,vib=.1)
        if i%4>=2 or i>=8: section(m,t,[B5*up,E6*up*1.03],4*b,(.08+.12*x)*v,3,to=[B5*up*1.06,E6*up*1.12],trem=1/s16,harsh=1.1,vib=.5)
        # digging strokes, never where you expect them
        pat=[(0,3,6,10,13),(0,2,7,10,11,14),(0,3,6,8,11,14),(0,1,2,6,9,12,13,14)][i%4]
        for k in pat: section(m,t+k*s16,[hz('E3')*up,hz('F3')*up,hz('B3')*up],s16*.8,.95*v,3,harsh=.9,att=.004,vib=0)
        if i%4==3: section(m,t+2*b,[F6,Bb6,B6],2*b,.26*v,4,to=[F6*1.5,Bb6*1.35,B6*1.42],trem=0,harsh=1.2,att=.25,vib=.8)
        if hits:
            hit(m,t,.8); hit(m,t+6*s16,.55); 
            if i%2: hit(m,t+13*s16,.42,54)
            if i>=8: hit(m,t+10*s16,.38,50)
            for k in range(16):
                if k not in pat: tick(m,t+k*s16,.10+.06*(k%4==2),.3+.4*(k%2))
def synth(m,v=1.,hits=True):
    for i in range(BARS):
        t=i*4*b; x=rise(i); root=[41.2,41.2,43.65,41.2,41.2,46.25,43.65,38.9][i%8]
        for k in range(16): pulse(m,t+k*s16,root*(2 if k in (3,6,11,14) else 1)*2,(.42 if k%4==0 else .30)*v,500+2600*x**1.5+700*(k in (3,6,11,14)))
        if i%2==0: screech(m,t+(2 if i%4==0 else 0)*b,(2 if i%4==0 else 4)*b,620*2**(i%8/12),1250*2**(i%8/12),.16*v,.25 if i%4==0 else .75)
        for d,f in enumerate((1244.5,1318.5,1864.7)):          # an alarm nobody turned off
            u=T(4*b); g=((u/s16/2)%1<.5)*1.; g=flt(g,'lowpass',90,1); s=np.tanh(1.5*np.sin(2*np.pi*f*2**(x/12)*u+2.2*np.sin(2*np.pi*f*.503*u))); m.add(t,far(s*g*(.05+.06*x)*v,.3+.2*d),.35)
        if hits:
            hit(m,t,.6,44); hit(m,t+6*s16,.4,44); hit(m,t+10*s16,.45,44)
            if i%2: hit(m,t+14*s16,.4,52)
            for k in (4,12): metal(m,t+k*s16,.13)
            for k in range(16): tick(m,t+k*s16,.13 if k%2==0 else .08,.3+.4*(k%2))
def fin(m,rt,drive=1.5):
    # a breath of nothing before every eighth bar
    for i in (4,8,12,16): a,e=int((i*4*b-2*s16)*SR),int((i*4*b-.02)*SR); g=np.ones(len(m.y)); g[a:e]=.0; g=np.convolve(g,np.ones(200)/200,'same')[:,None]; m.y*=g; m.w*=g
    y=m.room(rt,220,7000,.7); y=np.stack([flt(y[:,c],'highpass',45) for c in (0,1)],1); y=y/np.sqrt((y**2).mean())*.17*drive; return np.tanh(y)
def make(which):
    m=Mix(L+2.5)
    if which=='v': violins(m)
    elif which=='s': synth(m)
    else:
        violins(m,.62,False); synth(m,.95)
        for i in range(0,BARS,2): metal(m,i*4*b+12*s16,.12)
    return fin(m,1.3 if which=='v' else .9)
if __name__=='__main__':
    for k,nm in (('v','tv'),('s','ts'),('b','tb')):
        save(nm+'.wav',make(k),peak=.75,fade=(.02,1.6)); r,z=wavfile.read(nm+'.wav'); z=(z/32768.).mean(1)
        for bb in ((30,150),(150,500),(500,2000),(2000,9000)): x=flt(z,'bandpass',bb); print('  ',bb,[round(20*np.log10(np.sqrt((x[int(i*3*SR):int((i+1)*3*SR)]**2).mean())+1e-6)) for i in range(int(L/3))])
