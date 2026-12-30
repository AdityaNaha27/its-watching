"""Floor 12: a chord that always sinks and never gets lower, coming and going, and a toy piano that winds down. Its last notes are pulled back in. The notes are the lobby waltz's own. 168 seconds, and it joins up with its own beginning. Original, by band.py."""
import xylo
xylo.L=168
from toy import *
L=168; n=L*SR; t=np.arange(n)/SR; q=lambda f: round(f*L)/L
y=np.zeros((n,2))
for c in (0,1):
    for base in (1.,1.0595,1.498):
        for k in range(8):
            x=(k-t/21.)%8; f=27.5*base*2**x*(1+(.0015 if c else -.0015)); a=np.exp(-.5*((x-2.6)/1.)**2); y[:,c]+=a*np.sin(2*np.pi*np.cumsum(f)/SR+k+c)*(.8+.2*np.sin(2*np.pi*(.11+.03*k)*t+k))
e=np.zeros(n)
for a,b in ((1,19),(25,47),(53,77),(84,103),(110,134),(140,166)): e=np.maximum(e,np.where((t>a)&(t<b),np.sin(np.pi*np.clip((t-a)/(b-a),0,1))**1.3,0))
low=np.stack([np.sin(2*np.pi*q(55+s*.08)*t)+.4*np.sin(2*np.pi*q(82.4+s*.13)*t+1)+.18*np.sin(2*np.pi*q(58.3+s*.1)*t) for s in (-1,1)],1)*(.6+.4*np.sin(2*np.pi*t/28))[:,None]
bed=y*e[:,None]*.048+low*.03
m=Mix(L+16); b=Mix(L+8)
wrong={'A5':'Bb5','Ab6':'A6','C6':'B5','E6':'Eb6','B5':'Bb5','D6':'Db6','Bb5':'A5'}
PL=[(5.,['E6','C6','B5','A5'],.35,2),(20.,['C6','E6','A6','Ab6'],.65,2),(37.,['E6','Gb6','E6','D6','C6'],.3,2),(55.,['Bb5','D6','E6'],.6,2),(70.5,['E6','C6'],.45,1),(79.5,['B5','A5','C6','E6'],.7,2),(97.,['F6','E6','D6','C6','B5'],.3,2),(116.,['E6'],.6,1),(124.,['D6','C6','A5','Bb5'],.35,2),(143.,['E6','C6','B5'],.65,1)]
for at,ph,p,k in PL:
    x=at
    for i,nm in enumerate(ph): m.add(x,far(toy(hz(nm)*2**(-.10*i/12),.5-.02*i),p),1.); last=x; x+=.70*1.24**i
    for j,(d,nm) in enumerate(((4.2,ph[-1]),(5.6,wrong[ph[-1]]))[:k]): b.add(L+8-(last+d),far(toy(hz(nm),.62-.07*j),1-p if j==0 else p),.7)
z=thin(m.room(4.5,400,7000,1.15)); z[:len(z)-n]+=z[n:]; z=z[:n]+thin(b.room(3.4,500,7500,.9)[::-1])[:n]+bed
z=z/np.abs(z).max()*.6; wavfile.write('floor12.wav',SR,(z*32767).astype('int16')); print('join',np.abs(z[0]-z[-1]).max(),'step',np.abs(np.diff(z,axis=0)).mean(),'rms',20*np.log10(np.sqrt((z**2).mean())))
