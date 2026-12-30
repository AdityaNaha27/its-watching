"""The small sounds of the hotel: reception's clock, the rain, and the hum of the building. Original, made from nothing."""
from band import *
nz=lambda k: R.normal(0,1,k)
far=lambda x,p: np.c_[x*np.cos(p*np.pi/2),x*np.sin(p*np.pi/2)]
def wood(x,modes): # what the case does with a knock
    k=len(x); u=np.arange(k)/SR; ir=sum(a*np.sin(2*np.pi*f*u+R.uniform(0,6))*np.exp(-u/d) for f,a,d in modes)[:int(.5*SR)]; return fftconvolve(x,ir)[:k]
def tick(which,v=1.):
    u=T(.7); x=np.zeros(len(u))
    # a tooth drops on the pallet: three tiny knocks almost together
    for at,a,c in ((0,1.,7500),(.0062,.45,5200),(.0155,.28,3600)):
        i=int(at*SR); w=T(.004); x[i:i+len(w)]+=flt(nz(len(w)),'lowpass',c)*np.exp(-w/.0007)*a
    f=1. if which==0 else .84
    y=wood(x,((118*f,.55,.055),(236*f,.6,.040),(412*f,.8,.026),(705*f,.7,.016),(1330*f,.6,.010),(2480*f,.5,.006),(4100*f,.3,.003)))/9+x*.05
    y+=.025*np.sin(2*np.pi*3120*f*u)*np.exp(-u/.05)*np.abs(x).max()       # brass, just
    return y*v*R.uniform(.93,1.07)
def clock(wrong,L=24):
    m=Mix(L+2); t=.5; k=0; skips={7:'miss',14:'double',19:'late'} if wrong else {}
    while t<L-.3:
        kind=skips.get(k); at=t+(.24 if kind=='late' else 0)
        if kind!='miss': m.add(at,far(tick(k%2),.45),.35)
        if kind=='double': m.add(t+.21,far(tick(k%2,.8),.45),.35)
        t+=1.; k+=1
    return m.room(1.0,200,4200,.8)
def loopnoise(n,lo,hi,o=1): return np.stack([flt(np.r_[(x:=nz(n))[-SR:],x],'bandpass',[lo,hi],o)[SR:] for _ in (0,1)],1)
def rain(L=26,storm=False):
    n=L*SR; t=np.arange(n)/SR; g=1+.28*np.sin(2*np.pi*t/13+1)+.16*np.sin(2*np.pi*t/5.2); m=Mix(L+1)
    y=(loopnoise(n,180,1300)*.020+loopnoise(n,900,4200)*.0065)*g[:,None]                   # rain on the street and the roof, through a wall
    def add(at,x,p): i=int(at*SR); x=x[:n-i]; y[i:i+len(x)]+=far(x,p)
    # drops on the glass of the doors, one by one
    for _ in range(int(L*58)):
        at=R.uniform(0,L-.1); s=R.exponential(.5); u=T(.022); f=R.uniform(1500,5200); add(at,(np.sin(2*np.pi*f*u)*np.exp(-u/.0022)+.7*flt(nz(len(u)),'highpass',1200)*np.exp(-u/.0012))*.020*min(s,2.4)*np.clip(u/.0003,0,1),R.uniform(.15,.85))
    for _ in range(int(L*9)):                                                              # fatter ones
        at=R.uniform(0,L-.1); u=T(.05); f=R.uniform(480,1100); add(at,(np.sin(2*np.pi*(f*u+f*.7*u*u*6))*np.exp(-u/.007)+.5*flt(nz(len(u)),'bandpass',[600,3500])*np.exp(-u/.003))*.030*R.uniform(.4,1.3),R.uniform(.2,.8))
    # a gutter that leaks, never quite in time
    x=1.3
    while x<L-.3:
        u=T(.12); f=R.uniform(620,760); add(x,np.sin(2*np.pi*(f*u+900*u*u*2))*np.exp(-u/.016)*.055*R.uniform(.6,1)*np.clip(u/.001,0,1),.72); m.add(x,far(np.sin(2*np.pi*f*u)*np.exp(-u/.012)*.02,.7),1.); x+=R.uniform(.8,1.7)
    if storm:
        for at,v in ((8.,1.),(19.5,.6)):
            u=T(6.5); e=np.clip(u/.7,0,1)**2*np.exp(-u/1.9)*(.55+.45*np.abs(flt(nz(len(u)),'lowpass',2.6,1))/.004).clip(0,1.8); add(at,flt(nz(len(u)),'bandpass',[28,170],1)*e*.13*v,.55)
    return y+m.room(1.4,300,3500,.8)[:n]
def hum(L=26,kind=1):
    n=L*SR; t=np.arange(n)/SR; y=np.zeros((n,2))
    # tuned to A, so it never argues with the music
    for f,a in ((55,1.),(110,.5),(165,.16),(220,.13),(330,.05)) if kind==1 else ((55,.7),(82.5,.35),(110,.35),(220,.08)):
        for c,s in enumerate((-1,1)): y[:,c]+=a*np.sin(2*np.pi*(f+s*.04*f/55)*t+R.uniform(0,6))*(1+.18*np.sin(2*np.pi*(.07+.01*c)*t+f))
    y*=.030; y+=loopnoise(n,70,380)*.016+loopnoise(n,350,1500)*.0025
    if kind==1: # the tubes in the ceiling
        bz=sum(np.sin(2*np.pi*110*k*t+k)/k**.8 for k in range(4,22,2)); y+=far(flt(bz,'bandpass',[500,2600])*.0016*(1+.3*np.sin(2*np.pi*.4*t)),.5)
    else:       # old ducts: air that breathes, and a fan with a bent blade far below
        w=.5+.5*np.sin(2*np.pi*t/6.5-1.5); y+=loopnoise(n,160,900)*(.011*w**1.6)[:,None]; w2=np.maximum(np.sin(2*np.pi*1.37*t),0)**8; y+=loopnoise(n,90,320)*(.015*w2)[:,None]
    return y
if __name__=='__main__':
    import subprocess
    O='/home/claude/out/'
    for nm,f,pk in (('Clock 1 - Steady',lambda:clock(False),.5),('Clock 2 - Something is off',lambda:clock(True),.5),('Rain 1 - On the glass',lambda:rain(),None),('Rain 2 - With far thunder',lambda:rain(storm=True),None),('Hum 1 - Old lights',lambda:hum(),None),('Hum 2 - Breathing vents',lambda:hum(kind=2),None)):
        y=f()
        if pk is None: y=y/np.sqrt((y**2).mean())*(.055 if nm[0]=='R' else .07); pk=np.abs(y).max(); print('peak',round(pk,2))
        save('tmp.wav',y,peak=min(pk,.8),fade=(.4 if nm[0]!='C' else .01,1.)); subprocess.run(['ffmpeg','-v','error','-y','-i','tmp.wav','-b:a','192k',O+nm+'.mp3'])
        z=wavfile.read('tmp.wav')[1].mean(1)/32768.; print(nm,[round(20*np.log10(np.sqrt((flt(z,'bandpass',b)**2).mean()))) for b in ((30,150),(150,500),(500,2000),(2000,9000))])
    r,z=wavfile.read('now.wav'); z=z/32768.; 
    for a,e in ((1,7),(9.5,15)): q=z[int(a*SR):int(e*SR)]; print('now',a,[round(20*np.log10(np.sqrt((flt(q,'bandpass',b)**2).mean()))) for b in ((30,150),(150,500),(500,2000),(2000,9000))])
