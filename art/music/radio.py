"""What the old radio in reception plays: RadioBand, a tired hotel trio, and RadioAlone, when only the triangle is left. Both join up with their beginnings."""
from band import *
b=1.; h=lambda s=.012: abs(R.normal(0,s))
def close(m,L,rt,lo,hi,crack,hiss,wowd,name,peak):
    y=m.room(rt); n=int(L*SR); t=y[n:]; y=y[:n].copy(); y[:len(t)]+=t
    mono=y.mean(1); y=y*.25+mono[:,None]*.75; pad=SR
    y=np.stack([flt(flt(np.r_[y[-pad:,c],y[:,c],y[:pad,c]],'highpass',lo),'lowpass',hi)[pad:-pad] for c in (0,1)],1); y=y/np.abs(y).max(); y=np.tanh(1.35*y)/1.35
    q=np.arange(n)/SR; k=round(.5*L); dl=wowd*SR*(np.sin(2*np.pi*k/L*q)+.4*np.sin(2*np.pi*(2*k+3)/L*q+1)); p=(np.arange(n)+dl)%n; y=np.stack([np.interp(p,np.arange(n+1),np.r_[y[:,c],y[:1,c]]) for c in (0,1)],1)
    r=np.random.default_rng(4); c=np.zeros(n); i=r.integers(SR//10,n-SR//10,int(L*5)); c[i]=r.exponential(.05,len(i))*r.choice([-1,1],len(i)); c=flt(c,'bandpass',[900,5200])*crack; e=np.sin(np.pi*np.clip(np.minimum(q,L-q)/.05,0,1)/2); w=flt(r.normal(0,1,n),'bandpass',[700,4800])*hiss*e; y=y+(c+w)[:,None]
    y=y/np.abs(y).max()*peak; wavfile.write(name+'.wav',SR,(y*32767).astype('int16')); print(name,round(L,1),'s, join',np.abs(y[0]-y[-1]).max(),'rms',round(20*np.log10(np.sqrt((y**2).mean())),1))
def softbass(f,v,d): y=bass(f,v,d); return np.stack([flt(y[:,c],'lowpass',900) for c in (0,1)],1)
def band_():
    A=[('C2','G2',['Eb3','A3','D4','G4']),('C2','Gb2',['Eb3','B3','D4','G4']),('Ab1','Eb2',['C3','G3','Bb3','D4']),('G1','D2',['B2','F3','Ab3','Eb4']),('C2','G2',['Eb3','B3','D4','G4']),('F1','C2',['Eb3','A3','D4','G4']),('D2','Ab2',['C3','F3','Ab3','E4']),('G1','Db2',['F3','B3','Eb4','Ab4'])]
    B=[('F2','C2',['Ab3','C4','Eb4','G4']),('Bb1','F2',['Ab3','D4','G4']),('Eb2','Bb1',['G3','Bb3','D4','F4']),('Ab1','Eb2',['G3','C4','Eb4']),('D2','A1',['F3','Ab3','C4','E4']),('G1','D2',['F3','B3','Eb4']),('C2','G2',['Eb3','A3','D4']),('G1','Db2',['F3','Ab3','B3','Eb4'])]
    form=A+B+A+A; L=len(form)*4*b; m=Mix(L+9)
    T1=[(0,2.66,'G5',.40,1.6),(1,.0,'Eb5',.42,2.2),(1,3.66,'D5',.36,.6),(2,0,'C5',.44,1.2),(2,1.66,'D5',.34,.5),(2,2,'G5',.42,1.8),(3,1.0,'Ab5',.40,.8),(3,1.66,'G5',.34,.4),(3,2.33,'Eb5',.38,1.6),(4,.66,'D5',.42,2.6),(5,.0,'C5',.36,.7),(5,.66,'D5',.34,.5),(5,1.33,'Eb5',.40,.7),(5,2.,'A5',.44,2.2),(6,.66,'Ab5',.42,1.),(6,1.66,'F5',.36,.6),(6,2.33,'E5',.42,1.7),(7,.66,'Eb5',.40,3.)]
    T2=[(8,.66,'C5',.40,1),(8,1.66,'Eb5',.36,.6),(8,2.33,'G5',.42,1.8),(9,.66,'F5',.38,.6),(9,1.33,'D5',.36,.7),(9,2.33,'Bb4',.38,1.6),(10,.0,'D5',.42,2),(10,2.66,'F5',.34,.5),(10,3.33,'G5',.36,.6),(11,.0,'Eb5',.42,2.8),(12,.66,'F5',.40,.7),(12,1.33,'E5',.36,.6),(12,2.,'C5',.38,1.8),(13,.66,'B4',.38,.6),(13,1.33,'Eb5',.40,2.),(14,.66,'D5',.40,2.6),(15,1.33,'Ab5',.36,2.2)]
    # the last time round the piano loses the thread
    T4=[(24,2.66,'G5',.36,1.6),(25,.4,'Eb5',.36,2.),(26,.2,'C5',.36,1.2),(26,2.4,'Gb5',.34,1.6),(27,2.6,'Eb5',.32,1.6),(28,1.,'D5',.34,2.6),(29,2.5,'Ab5',.32,2.),(30,2.8,'E5',.30,1.6),(31,1.2,'Db5',.28,2.4)]
    mel=T1+T2+[(i+16,p,n,v,d) for i,p,n,v,d in T1]+T4
    for i,(r1,r2,c) in enumerate(form):
        t=i*4*b; last=i>=24; q=.8 if last else 1
        m.add(t+h(),softbass(hz(r1),.80*q,1.7),.10); 
        if not(last and i%2): m.add(t+2*b+h(),softbass(hz(r2),.68*q,1.3),.10)
        for k,n in enumerate(c): m.add(t+(0 if i%2==0 else .66)*b+k*.028+h(.006),piano(hz(n),.32*q*(1-.05*k)+R.normal(0,.02),3*b),.35)
        if i%2 and not last:
            for k,n in enumerate(c[1:]): m.add(t+2.66*b+k*.025+h(.006),piano(hz(n),.21,1.*b),.35)
        for k in range(4): m.add(t+k*b,brush('swirl',.30*q,.92*b),.2)
        for k in (1,3): m.add(t+k*b+h(.008),brush('tap',.42*q),.3)
    for i,p,n,v,d in mel: m.add((i*4+p)*b+.035+h(.012),piano(hz(n),v,d*b,.7),.4)
    for i,p,n,v in ((0,4.18,'G6',.5),(2,4.2,'Eb6',.5),(3,3.75,'D6',.45),(5,4.22,'B6',.5),(7,2.9,'G6',.4),(9,3.4,'D6',.4),(11,3.2,'Ab6',.42),(13,3.6,'G6',.42),(16,4.18,'G6',.5),(18,4.2,'Eb6',.5),(21,4.22,'B6',.5),(23,2.9,'Gb6',.42),(25,2.6,'G6',.5),(27,1.4,'Eb6',.48),(28,3.9,'D6',.46),(30,1.5,'C6',.46),(31,3.3,'B5',.44)): m.add((i*4+p)*b,triangle(hz(n),v),.6)
    close(m,L,1.8,170,4600,.55,.0009,.0016,'RadioBand',.72)
def alone():
    L=78.; m=Mix(L+12)
    # the piano's tune, as much of it as a triangle can remember
    for t,n,v in ((1.,'G6',.5),(3.4,'Eb6',.44),(6.1,'D6',.4),(7.2,'C6',.42),(12.6,'D6',.38),(13.7,'G6',.46),(18.9,'Ab6',.44),(20.2,'G6',.36),(22.,'Eb6',.40),(29.5,'D6',.42),(36.,'C6',.38),(37.1,'D6',.36),(38.4,'Eb6',.40),(41.9,'A6',.46),(48.8,'Ab6',.42),(51.,'F6',.36),(52.8,'E6',.42),(60.5,'Eb6',.40),(61.,'Eb6',.30),(61.5,'Eb6',.22),(69.7,'Gb6',.42)): m.add(t,triangle(hz(n),v*1.4),.8)
    close(m,L,3.2,250,5200,.30,.0045,.0022,'RadioAlone',.50)
band_(); alone()
