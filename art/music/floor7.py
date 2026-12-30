"""Floor 7: a hum that swells, small service bells down the corridor, a far door and pipes. 126 seconds, and it joins up with its own beginning. Original, by band.py."""
from floors import *
L=126; n=L*SR; t=np.arange(n)/SR; m=Mix(L+16); far=lambda x,p: np.c_[x*np.cos(p*np.pi/2),x*np.sin(p*np.pi/2)]
wall=lambda x,f: np.stack([flt(x[:,c],'lowpass',f,2) for c in (0,1)],1)
def bell(f,v,d=1.9):
    u=T(d*3.2); return sum(a*np.exp(-u/(d*q))*(np.sin(2*np.pi*f*r*u+R.uniform(0,6))+.8*np.sin(2*np.pi*(f*r+w)*u+R.uniform(0,6))) for r,a,q,w in ((1,.7,1,2.1),(1.506,.32,.7,3.3),(2.31,.34,.5,4.7),(3.92,.13,.25,6.)))*np.clip(u/.003,0,1)*v
rings=[(5.2,2093,.050,.75,5),(13.,1975,.040,.2,3),(13.9,2093,.034,.22,2),(21.4,2217,.055,.7,6),(25.6,1975,.042,.3,3),(31.2,2093,.050,.72,5),(32.3,2217,.040,.74,4),(37.,2349,.032,.4,2),
 (47.5,1975,.044,.25,4),(53.,2093,.038,.7,2),(60.2,2217,.050,.28,5),(61.4,2349,.036,.3,3),(71.,2093,.048,.8,6),(78.5,1975,.036,.45,2),(84.,2217,.046,.2,4),(93.,2093,.050,.75,5),(94.1,1975,.040,.72,3),(102.6,2349,.036,.35,2),(108.,2093,.046,.65,4),(117.5,1975,.040,.25,3)]
for at,f,v,p,sh in rings:
    for i in range(sh): m.add(at+i*.105+R.normal(0,.012),far(bell(f,v*(1-.13*i)),p),1.5,.36)
def thump(vel,f=70):
    u=T(.9); s=np.sin(2*np.pi*(f*u+6*np.exp(-u/.03)*-.03))*np.exp(-u/.09)+flt(R.normal(0,1,len(u)),'bandpass',[90,600])*np.exp(-u/.05)*1.4; return np.c_[s*.6,s]*vel
for at,v in ((9.,.16),(33.,.11),(66.5,.15),(99.,.12)): m.add(at,wall(thump(v,64),500),1.6); m.add(at-.35,wall(thump(v*.65,190),900),1.2)
for at,v in ((16.,.5),(16.42,.36),(17.25,.42),(28.6,.34),(29.,.26),(43.,.3),(43.5,.4),(56.4,.45),(56.8,.3),(57.6,.36),(88.,.42),(88.5,.3),(112.8,.4),(113.2,.3)):
    u=T(1.3); s=sum(a*np.sin(2*np.pi*f*u+R.uniform(0,6))*np.exp(-u/d) for f,a,d in ((311,.6,.22),(498,.5,.16),(842,.3,.09),(1270,.12,.05)))*np.clip(u/.002,0,1); m.add(at,np.c_[s,s*.45]*v*.16,1.3)
y=m.room(4.2,70,6500,1.1); tail=y[n:]; y=y[:n].copy(); y[:len(tail)]+=tail
q=lambda f: round(f*L)/L; hum=np.zeros((n,2)); sw=.35+.65*np.sin(np.pi*t/21)**2
for f,a,d in ((55,1.,.13),(82.6,.42,.21),(110.4,.30,.17),(116.2,.16,.09),(164.6,.10,.23)):
    for c,s in enumerate((-1,1)): hum[:,c]+=a*np.sin(2*np.pi*q(f+s*d)*t+R.uniform(0,6))*(.7+.3*np.sin(2*np.pi*q(d*.6)*t+c))
x=R.normal(0,1,(n,2)); air=np.stack([flt(np.r_[x[-SR:,c],x[:,c]],'bandpass',[90,420],1)[SR:] for c in (0,1)],1)
z=y+(hum*.13+air*.012*(.5+.5*sw)[:,None]/sw[:,None])*sw[:,None]; z=z/np.abs(z).max()*.7
wavfile.write('floor7.wav',SR,(z*32767).astype('int16')); print('join',np.abs(z[0]-z[-1]).max(),'step',np.abs(np.diff(z,axis=0)).mean(),'rms',20*np.log10(np.sqrt((z**2).mean())))
