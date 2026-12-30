"""Floor 12: the sinking chord that comes and goes, with a toy piano in a big empty hall. Built to be a cousin of the one heard at floor 13's doors. The notes are the lobby waltz's own. Original, by band.py."""
from xylo import *
def toy(f,vel=.5):
    # little steel rods in a wooden box: thin, glassy, with a clack
    u=T(4.); s=(1050/f)**.4; jit=lambda: 1+R.normal(0,.0015)
    y=sum(a*np.exp(-u/(d*s))*np.sin(2*np.pi*f*r*jit()*u+R.uniform(0,6)) for r,a,d in ((1,.62,.42),(1.0016,.30,1.3),(1.055,.09,.25),(1.071,.05,.3),(2.963,.26,.16),(3.022,.13,.3),(3.155,.09,.2),(5.82,.24,.10),(5.99,.55,.13),(9.95,.10,.06)) if f*r<16000)
    k=sum(a*np.sin(2*np.pi*q*u)*np.exp(-u/.018) for q,a in ((466,.12),(825,.14),(105,.12)))+flt(R.normal(0,1,len(u)),'bandpass',[1800,8000])*np.exp(-u/.003)*.40
    return (y+k)*np.clip(u/.0006,0,1)*vel*.30
def thin(x): return np.stack([flt(x[:,c],'highpass',420,1) for c in (0,1)],1)
up=lambda nm,o=1: nm[:-1]+str(int(nm[-1])+o)
def back(notes,rt=3.4):
    m=Mix(L)
    for at,nm,v,p in notes: m.add(L-at,far(toy(hz(nm),v),p),.7)
    return m.room(rt,500,7500,.9)[::-1]
W=[(0,18),(24,46),(52,80)]
def one():
    ns=[]; x=6.; b=1.0
    for i,ph in enumerate(PH):
        for j,(nm,d) in enumerate(ph): nm=nm if nm in ('Ab6','F6') and 0 else nm; ns.append((x,nm if hz(nm)>1000 else nm,.55-.03*j,.25+.12*((i+j)%5))); x+=d*b
        x+=(4.5,5.5,6.,5.,0)[i]
    m=Mix(L); m.add(0,thin(back(ns)),.35); return m.room(4.,400,6500,.6)+sinking(W)
def two():
    # it plays, winding down like a toy, and the last note of each time is pulled back in
    m=Mix(L); bk=[]
    for at,ph,p in ((4.,['E6','C6','B5','A5'],.35),(19.,['C6','E6','A6','Ab6'],.65),(36.,['E6','Gb6','E6','D6','C6'],.3),(54.,['Bb5','D6','E6'],.6)):
        x=at
        for i,nm in enumerate(ph): m.add(x,far(toy(hz(nm)*2**(-.10*i/12),.5-.02*i),p),1.); last=x; x+=.70*1.24**i
        bk.append((last+4.2,ph[-1],.62,1-p)); bk.append((last+5.6,{'A5':'Bb5','Ab6':'A6','C6':'B5','E6':'Eb6'}[ph[-1]],.55,p))
    y=thin(m.room(4.5,400,7000,1.15)); return y+thin(back(bk))+sinking(W)
if __name__=='__main__':
    for nm,fn in (('y1',one),('y2',two)):
        save(nm+'.wav',fn(),peak=.6,fade=(1.,4.)); r,z=wavfile.read(nm+'.wav'); z=(z/32768.).mean(1)
        for b in ((30,150),(150,350),(400,2500),(2500,12000)): x=flt(z,'bandpass',b); print('  ',b,[round(20*np.log10(np.sqrt((x[i*SR:(i+4)*SR]**2).mean())+1e-6)) for i in range(0,L-3,4)])
