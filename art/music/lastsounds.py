"""Losing a life, the last life, nobody left, the note that ends floor 13, and the lift's beep. Original, by band.py and toy.py."""
from toy import *
import subprocess
R0=1050*1.3*2**(0/12)          # the note her toy piano is tuned round, a little off a real piano
def dull(x,c): return np.stack([flt(x[:,i],'lowpass',c,2) for i in (0,1)],1)
def low(m,at,f,v,d=5.,c=900,w=.5): m.add(at,dull(piano(f,v,d,.6),c),w,1.6)
def thud(m,at,v,f=48):
    u=T(.8); m.add(at,far((np.sin(2*np.pi*(f*u-.8*np.exp(-u/.03)))*np.exp(-u/.13)+flt(R.normal(0,1,len(u)),'bandpass',[80,500])*np.exp(-u/.03)*.7)*v,.5),.5)
def lost():
    m=Mix(6); thud(m,.0,.30); low(m,.01,55.,.75); low(m,.015,110.,.55); low(m,.02,164.8,.28); low(m,.03,58.27,.22); return m.room(3.2,90,1800,1.)
def last():
    m=Mix(9); thud(m,.0,.34); low(m,.01,55.,.8,6.); low(m,.02,82.4,.4,6.); low(m,.02,110.,.5,6.)
    thud(m,1.5,.26,42); low(m,1.5,51.91,.75,7.); low(m,1.52,103.8,.5,7.); low(m,1.53,110.,.3,7.); m.add(1.62,triangle(hz('Bb5'),.16),1.,.8); return m.room(4.,90,3200,1.1)
def nobody():
    m=Mix(13); low(m,.0,55.,.6,8.); low(m,.02,82.4,.32,8.)
    for at,nm,v in ((.9,'E6',.34),(2.1,'C6',.30),(3.6,'B5',.30)): m.add(at,triangle(hz(nm),v),.9)      # the waltz, without its last note
    low(m,6.2,58.27,.42,6.,700); low(m,6.22,55.,.30,6.,700); return m.room(4.4,120,4800,1.1)
def final():
    m=Mix(11); f=R0/32
    thud(m,0,.5,44)
    for k,v in ((1,.95),(2,.9),(3,.45),(4.757,.42),(4,.5)): m.add(.0+R.uniform(0,.012),piano(f*2*k/2,v,8.,.15),.6,1.5)
    for k,v in ((1.,.75),(1.0595,.42),(.5,.6),(1.1892,.30)): m.add(.01+R.uniform(0,.02),far(toy(R0*k,v),.35+.3*R.uniform()),1.,1.5)
    # and once more, far away, on the note it never came home to
    m.add(3.4,far(toy(R0*2**(-1/12),.26),.7),1.4); return m.room(5.,90,6500,1.2)
def beep():
    u=T(.32); y=(np.sin(2*np.pi*784*u)+.22*np.sin(2*np.pi*1568*u+.4)+.08*np.sin(2*np.pi*2352*u))*np.clip(u/.006,0,1)*np.where(u>.13,np.exp(-(u-.13)/.022),1); k=flt(R.normal(0,1,len(u)),'bandpass',[900,3500])*np.exp(-u/.003)*.5
    y=flt(y*.5+k*.5,'bandpass',[350,3400],1); return np.c_[y,y]
for nm,f,pk,fo in (('LifeLost',lost,.7,2.),('LastLife',last,.75,2.5),('NobodyLeft',nobody,.6,3.),('FinalNote',final,.8,3.),('LiftBeep',beep,.5,.05)):
    y=f(); y=y/np.abs(y).max()*pk; n=int(fo*SR); y[-n:]*=(np.linspace(1,0,n)**1.5)[:,None]; wavfile.write(nm+'.wav',SR,(y*32767).astype('int16')); z=y.mean(1)
    print(nm,round(len(y)/SR,1),[round(20*np.log10(np.sqrt((z[int(i*SR):int((i+1)*SR)]**2).mean())+1e-6)) for i in range(max(int(len(y)/SR),1))],'bands',[round(20*np.log10(np.sqrt((flt(z,'bandpass',b)[:2*SR]**2).mean()))) for b in ((30,150),(150,500),(500,2000),(2000,9000))])
    subprocess.run(['ffmpeg','-v','error','-y','-i',nm+'.wav','-c:a','libvorbis','-q:a','6','/mnt/user-data/outputs/'+nm+'.ogg'])
