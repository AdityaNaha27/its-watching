"""Samples for floors 7 and 12, to choose from. Original, made from nothing by band.py."""
from band import *
h=lambda s=.01: R.normal(0,s)
def chord(m,at,ns,vel,dur,ins=piano,wet=.4,roll=.018):
    for i,n in enumerate(ns): m.add(at+i*roll+abs(h(.005)),ins(hz(n),vel*(1-.05*i),dur),wet)
# 7A: night rounds. A bass that walks at the pace of tired feet, and a vibraphone that says the same few words
def A():
    b=60/78.; m=Mix(12*4*b+6); s0=.4
    walk=[['D2','A1','D2','F2'],['C2','G1','C2','E2'],['Bb1','D2','F2','D2'],['A1','E2','G2','Db2'],['D2','F2','A2','F2'],['G1','Bb1','D2','Bb1'],['E2','Bb1','A1','Db2'],['D2','A1','D2',None]]
    ch=[['F3','A3','C4','E4'],['E3','G3','Bb3','D4'],['D3','F3','A3','C4'],['Db3','G3','Bb3','E4'],['F3','A3','C4','E4'],['F3','Bb3','D4','A4'],['G3','Bb3','D4','E4'],['F3','A3','D4','E4']]
    mel=[(0,0,'A4',.5),(0,1.66,'D5',.42),(0,2.,'E5',.46),(0,3.,'F5',.5),(1,.66,'E5',.5),(1,3.,'C5',.4),(2,0,'D5',.5),(2,1.66,'F5',.42),(2,2.,'A5',.5),(3,.66,'G5',.48),(3,2.66,'E5',.4),
         (4,0,'A4',.5),(4,1.66,'D5',.42),(4,2.,'E5',.46),(4,3.,'F5',.5),(5,.66,'D5',.5),(5,3.,'Bb4',.4),(6,0,'G4',.48),(6,1.66,'Bb4',.42),(6,2.66,'Db5',.46),(7,0,'D5',.5)]
    for i in range(12):
        t=s0+i*4*b; k=i%8
        for j,n in enumerate(walk[k]):
            if n: m.add(t+j*b+h(),bass(hz(n),.72 if j%2==0 else .62,.92*b),.10,.5)
        chord(m,t+.66*b,ch[k][1:],.17,.5*b); chord(m,t+2.66*b,ch[k],.15,.9*b)
        for j in range(4): m.add(t+j*b,brush('swirl',.2,.9*b),.2)
        for j in (1,3): m.add(t+j*b+h(.006),brush('tap',.6),.3); m.add(t+(j+.66)*b,brush('tap',.28),.3)
        if i>=8: m.add(t+3*b,triangle(hz('A5'),.35),.6)
    for i,p,n,v in mel+[(i+8,p,n,v) for i,p,n,v in mel if i<4]: m.add(s0+(i*4+p)*b+abs(h()),vibes(hz(n),v*.95,1.6*b),.5,1.7)
    return oldradio(wow(m.room(2.2,200,4500,.9),.0011),lo=60,hi=7000,crack=.15,hiss=.0007,mono=.35)
# 7B: a small piano figure that turns round and round and never gets anywhere
def B():
    b=60/104.; bars=20; m=Mix(bars*3*b+7); s0=.4
    # six quavers to a bar, one note changes at a time
    fig=[['A3','E4','B4','C5','B4','E4'],['A3','E4','A4','C5','A4','E4'],['F3','C4','A4','C5','A4','C4'],['E3','B3','Ab4','B4','Ab4','D4'],
         ['A3','E4','B4','C5','B4','E4'],['G3','E4','A4','C5','A4','E4'],['Gb3','C4','A4','C5','A4','E4'],['F3','C4','A4','B4','A4','C4'],
         ['D3','A3','F4','C5','A4','F4'],['E3','B3','Ab4','D5','B4','Ab4']]
    lo=['A1','A1','F1','E1','A1','G1','Gb1','F1','D2','E1']
    for i in range(bars):
        t=s0+i*3*b; f=fig[i%10]
        for j,n in enumerate(f): m.add(t+j*b/2+h(.007),piano(hz(n),(.36,.24,.30,.34,.27,.22)[j]+h(.012),1.4*b,.8),.5)
        x=bass(hz(lo[i%10]),.6,2.6*b); m.add(t+h(),np.stack([flt(x[:,c],'lowpass',500) for c in (0,1)],1),.2)
        if i%10==3 or i%10==9: m.add(t+1.5*b,triangle(hz('B5' if i%10==3 else 'Ab5'),.55),.8)
        if i>=10 and i%2==0: m.add(t+.5*b,vibes(hz(['C5','A4','E5','C5','D5'][(i%10)//2]),.40,3*b),.7)
    return oldradio(wow(m.room(3.,200,4800,1.1),.0010),lo=50,hi=8500,crack=.10,hiss=.0006,mono=.25)
# 7C: cheerful hotel music from a speaker in the ceiling, in an empty corridor
def C():
    b=60/112.; m=Mix(16*4*b+6); s0=.3
    ch=[('F2','C2',['A3','C4','E4']),('F2','C2',['A3','C4','D4']),('G1','D2',['Bb3','D4','F4']),('C2','G1',['Bb3','E4','A4']),('A1','E2',['C4','E4','G4']),('D2','A1',['C4','Gb4','A4']),('G1','D2',['Bb3','D4','F4']),('C2','Gb1',['Bb3','E4','Ab4'])]
    tune=[(0,.5,[('C5',1.),('A4',.5),('C5',.5),('E5',2.4)]),(4+.0,.5,[('D5',1.),('C5',.5),('A4',1.6)]),(8,.5,[('Bb4',1.),('D5',.5),('F5',.5),('A5',2.2)]),(12,.5,[('G5',1.),('E5',.5),('C5',1.6)]),
          (16,.5,[('E5',1.),('G5',.5),('E5',.5),('C5',2.)]),(20,.5,[('D5',1.),('Gb5',.5),('A5',1.8)]),(24,.5,[('F5',1.),('D5',.5),('Bb4',.5),('A4',1.8)]),(28,.5,[('G4',1.),('Bb4',.5),('Ab4',1.9)])]
    for i in range(16):
        t=s0+i*4*b; r1,r2,c=ch[i%8]
        for p,n,v in ((0,r1,.7),(1.5,r1,.5),(2,r2,.65),(3.5,r2,.45)): m.add(t+p*b+h(.005),bass(hz(n),v,.5*b),.1)
        for p in (0,1.,2.5) if i%2==0 else (.5,2.,3.): chord(m,t+p*b,c,.30,.45*b,vibes,.35,.006)
        for j in range(8): m.add(t+j*b/2+h(.004),brush('tap',.42 if j%2 else .28),.2)
        for p in ((0,1.5,3) if i%2==0 else (1,2.5)): m.add(t+p*b,triangle(hz('C7'),.16,.05),.2)
    for r in (0,32):
        for at,d,ns in tune: m.add(s0+(r+at+d)*b,reed([(n,x*b*.95) for n,x in ns],.55),.4)
    dry=oldradio(wow(m.room(1.2,300,4000,.6),.0028),lo=380,hi=3000,crack=.3,hiss=.0016,mono=1.)
    e=Mix(len(dry)/SR+.01); e.add(0,dry,.9,.55); return e.room(3.2,300,2600,1.)
# 12: no tune. A hum that comes and goes, and people behind walls
def bells(m,kind):
    far=lambda x,pan: np.c_[x*np.cos(pan*np.pi/2),x*np.sin(pan*np.pi/2)]
    if kind=='struck':
        # little service bells on a spring, somewhere down the corridor, each a bit out of tune with the last
        def bell(f,v,d=1.9):
            u=T(d*3.2); return sum(a*np.exp(-u/(d*q))*(np.sin(2*np.pi*f*r*u+R.uniform(0,6))+.8*np.sin(2*np.pi*(f*r+w)*u+R.uniform(0,6))) for r,a,q,w in ((1,.7,1,2.1),(1.506,.32,.7,3.3),(2.31,.34,.5,4.7),(3.92,.13,.25,6.)))*np.clip(u/.003,0,1)*v
        for at,f,v,p,sh in ((5.2,2093,.050,.75,5),(13.,1975,.040,.2,3),(13.9,2093,.034,.22,2),(21.4,2217,.055,.7,6),(25.6,1975,.042,.3,3),(31.2,2093,.050,.72,5),(32.3,2217,.040,.74,4),(37.,2349,.032,.4,2)):
            for i in range(sh): m.add(at+i*.105+R.normal(0,.012),far(bell(f,v*(1-.13*i)),p),1.5,.36)
    else:
        # the rim of a bell, stroked instead of struck: thin, high notes that lean on each other
        for at,L,f,v,p in ((4.,9.,1760,.030,.3),(7.5,8.,1865,.022,.7),(17.,10.,2093,.030,.7),(20.,9.,2217,.022,.3),(29.,10.,1760,.028,.35),(31.5,8.5,1865,.024,.65),(34.,6.,2637,.013,.5)):
            u=T(L); e=np.sin(np.pi*u/L)**1.6*(.8+.2*np.sin(2*np.pi*(2.1+.05*L)*u)); x=(np.sin(2*np.pi*f*u+.8*np.sin(2*np.pi*.23*u))+.6*np.sin(2*np.pi*(f+1.7)*u)+.22*np.sin(2*np.pi*f*2.31*u)+.08*np.sin(2*np.pi*f*3.92*u))*e*v; m.add(at,far(x,p),1.3,.45)
def D(kind=None):
    L=42; n=L*SR; t=np.arange(n)/SR; y=np.zeros((n,2)); m=Mix(L)
    swell=.35+.65*np.sin(np.pi*t/21)**2
    for f,a,d in ((55,1.,.13),(82.6,.42,.21),(110.4,.30,.17),(116.2,.16,.09),(164.6,.10,.23)):
        for c,s in enumerate((-1,1)): y[:,c]+=a*np.sin(2*np.pi*(f+s*d)*t+R.uniform(0,6))*(.7+.3*np.sin(2*np.pi*d*.6*t+c))
    y*=swell[:,None]*.13
    y+=np.stack([flt(R.normal(0,1,n),'bandpass',[90,420],1) for _ in (0,1)],1)*.012*(.5+.5*swell)[:,None]
    wall=lambda x,f=420: np.stack([flt(x[:,c],'lowpass',f,2) for c in (0,1)],1)
    def thump(vel,f=70):
        u=T(.9); s=np.sin(2*np.pi*(f*u+6*np.exp(-u/.03)*-.03))*np.exp(-u/.09)+flt(R.normal(0,1,len(u)),'bandpass',[90,600])*np.exp(-u/.05)*1.4; return np.c_[s*.6,s]*vel
    # a door, far off: the latch, then the door
    for at,v in ((9.,.42),(33.,.30)): m.add(at,wall(thump(v*.38,64),500),1.6); m.add(at-.35,wall(thump(v*.25,190),900),1.2)
    # pipes: a knock that answers itself
    for at,v in ((16.,.5),(16.42,.36),(17.25,.42),(28.6,.34),(29.0,.26)):
        u=T(1.3); s=sum(a*np.sin(2*np.pi*f*u+R.uniform(0,6))*np.exp(-u/d) for f,a,d in ((311,.6,.22),(498,.5,.16),(842,.3,.09),(1270,.12,.05)))*np.clip(u/.002,0,1); m.add(at,np.c_[s,s*.45]*v*.16,1.3)
    if kind: bells(m,kind)
    z=m.room(4.2,70,6500,1.1); return y+z
def go(names):
    todo={'7A':A,'7B':B,'7C':C,'12struck':lambda:D('struck'),'12rim':lambda:D('rim')}
    for nm in names:
        save(nm+'.wav',todo[nm](),peak=.7,fade=(2. if nm[:2]=='12' else .05,2.5))
        r,z=wavfile.read(nm+'.wav'); z=(z/32768.).mean(1)
        for b in ((30,300),(1500,9000)): x=flt(z,'bandpass',b); print('  ',b,[round(20*np.log10(np.sqrt((x[i*SR:(i+3)*SR]**2).mean())+1e-6)) for i in range(0,len(z)//SR-2,3)])
import sys
if __name__=='__main__': go(sys.argv[1:] or ['7A','7B','7C','12struck','12rim'])
