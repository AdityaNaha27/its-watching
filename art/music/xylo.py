"""Floor 12: the sinking chord that comes and goes, and a xylophone heard backwards. The notes are the lobby waltz's own, from waltz.py. Original, by band.py."""
from band import *
far=lambda x,p: np.c_[x*np.cos(p*np.pi/2),x*np.sin(p*np.pi/2)]
def xylo(f,vel=.5,d=.55):
    # a rosewood bar over a tube, hit with a hard mallet
    u=T(3.); d=d*(440/f)**.35; y=sum(a*np.exp(-u/(d*q))*np.sin(2*np.pi*f*r*u+R.uniform(0,.4)) for r,a,q in ((1,1.,1.),(1.003,.35,1.5),(3.0,.42,.34),(6.1,.20,.14),(10.4,.08,.06)) if f*r<15000)
    k=flt(R.normal(0,1,len(u)),'bandpass',[700,3800])*np.exp(-u/.006)*.35; return (y+k)*np.clip(u/.0012,0,1)*vel*.32
L=80; n=L*SR; t=np.arange(n)/SR
def sinking(windows,v=.048):
    y=np.zeros((n,2))
    for c in (0,1):
        for base in (1.,1.0595,1.498):
            for k in range(8):
                x=(k-t/21.)%8; f=27.5*base*2**x*(1+(.0015 if c else -.0015)); a=np.exp(-.5*((x-2.6)/1.)**2); y[:,c]+=a*np.sin(2*np.pi*np.cumsum(f)/SR+k+c)*(.8+.2*np.sin(2*np.pi*(.11+.03*k)*t+k))
    e=np.zeros(n)
    for a,b in windows: e=np.maximum(e,np.where((t>a)&(t<b),np.sin(np.pi*np.clip((t-a)/(b-a),0,1))**1.3,0))
    low=np.stack([np.sin(2*np.pi*(55+s*.08)*t)+.4*np.sin(2*np.pi*(82.4+s*.13)*t+1)+.18*np.sin(2*np.pi*(58.3+s*.1)*t) for s in (-1,1)],1)*(.6+.4*np.sin(2*np.pi*t/26))[:,None]
    return y*e[:,None]*v+low*.03
def backwards(notes,rt=2.6):
    """notes: when each one ENDS, name, loudness, where. Rendered forwards with its echo, then turned round, so the echo comes first"""
    m=Mix(L)
    for at,nm,v,p in notes: m.add(L-at,far(xylo(hz(nm),v),p),.9)
    return m.room(rt,250,5200,1.)[::-1]
def shade(x,cut=6500): return np.stack([flt(x[:,c],'lowpass',cut,1) for c in (0,1)],1)
# the waltz's first phrases, last note first
PH=[[('A5',1.),('B5',1.),('C6',1.),('D6',1.),('F6',1.8)],[('E6',1.5),('D6',1.),('Bb5',2.),('A5',1.),('C6',1.8)],[('E6',1.),('Gb6',1.),('E6',2.),('Ab6',1.8)],[('A5',1.),('E6',1.),('C6',2.),('A5',1.8)],[('B5',1.),('C6',1.),('E6',2.5)]]
def one():
    ns=[]; x=6.; b=1.05
    for i,ph in enumerate(PH):
        for j,(nm,d) in enumerate(ph): nm=nm[:-1]+str(int(nm[-1])-1); ns.append((x,nm,.55-.03*j,.3+.1*((i+j)%5))); x+=d*b
        x+=(4.5,5.5,6.,5.,0)[i]
    print('ends',round(x,1)); dry=backwards(ns); m=Mix(L); m.add(0,shade(dry),.25); return m.room(2.,250,4000,.7)+sinking([(0,18),(24,46),(52,80)])
def two():
    # a few notes are played, and then taken back
    m=Mix(L); ns=[]; fw=[]
    for at,ph,p,gap in ((4.,[('E5',0),('C5',.8),('B4',1.6),('A4',2.4)],.3,1.2),(20.,[('C5',0),('E5',.8),('A5',1.6),('Ab5',2.8)],.65,1.5),(37.,[('E5',0),('Gb5',.8),('E5',1.6),('D5',2.4),('C5',3.2)],.4,1.),(56.,[('Bb4',0),('D5',.9),('E5',1.9)],.6,2.)):
        end=ph[-1][1]
        for nm,o in ph: fw.append((at+o,nm,.46,p)); ns.append((at+end+gap+1.1+(end-o)*1.25,nm,.60,1-p))
    for at,nm in ((14.5,'A5'),(32.,'Bb5'),(50.5,'E5'),(70.,'A4')): ns.append((at,nm,.5,.5))
    for at,nm,v,p in fw: m.add(at,far(xylo(hz(nm),v),p),.8)
    m.add(0,backwards(ns),.2); return shade(m.room(2.6,250,4500,1.))+sinking([(0,16),(22,46),(52,78)])
if __name__=='__main__':
    for nm,fn in (('x1',one),('x2',two)):
        save(nm+'.wav',fn(),peak=.6,fade=(1.,4.)); r,z=wavfile.read(nm+'.wav'); z=(z/32768.).mean(1)
        for b in ((30,150),(150,350),(400,5000)): x=flt(z,'bandpass',b); print('  ',b,[round(20*np.log10(np.sqrt((x[i*SR:(i+4)*SR]**2).mean())+1e-6)) for i in range(0,L-3,4)])
