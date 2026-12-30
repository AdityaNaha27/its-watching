"""The lobby's waltz: a triangle has the tune. Original, made from nothing by band.py. It joins up with its own beginning."""
import band
from band import *
b=60/66.; BARS=60; L=BARS*3*b; h=lambda s=.012: R.normal(0,s)
_bass=band.bass
def softbass(f,vel,dur): y=_bass(f,vel,dur); return np.stack([flt(y[:,c],'lowpass',620) for c in (0,1)],1)*1.15
m=Mix(L+14); s0=.0
def comp(at,notes,vel,dur,roll=.02,wet=.6):
    for i,n in enumerate(notes): m.add(at+i*roll+abs(h(.006)),piano(hz(n),vel*(1-.05*i)+h(.02),dur),wet)
C=dict(Am=['C3','E3','Ab3','B3'],Am6=['C3','E3','Gb3','B3'],F=['A2','E3','Ab3','C4'],E=['Ab2','D3','F3','C4'],Eb=['Ab2','D3','F3','Bb3'],Dm=['F3','A3','C4','E4'],Bb=['D3','F3','A3','E4'],F2=['A2','E3','G3','C4'],C=['E3','G3','B3','D4'],G=['F3','B3','D4','E4'],Dd=['F3','Ab3','B3','D4'],Bm=['A2','D3','F3','B3'])
# bar: (bass, chord)
A1=[('A1','Am'),('A1',None),('F1','F'),('E1','E'),('A1','Am6'),('D2','Dm'),('Bb1','Bb'),('E1','Eb'),('A1','Am'),('F1','F'),('D2','Dm'),('E1','E'),('A1','Am'),('A1',None)]
MID=[('F1','F2'),('F1','F2'),('C2','C'),('C2','C'),('D2','Dm'),('G1','G'),('C2','C'),('A1','Am'),('F1','F2'),('G1','G'),('E1','E'),('A1','Am6'),('D2','Dm'),('B1','Bm'),('E1','E'),('E1','Eb')]
A2=[('A1','Am'),('Ab1',None),('F1','F'),('E1','E'),('A1','Am6'),('D2','Dm'),('Bb1','Bb'),('E1','Eb'),('A1','Am'),('F1','F'),('Bb1','Bb'),('E1','Eb'),('A1','Am'),('A1',None)]
END=[('D2','Dm'),('D2',None),('A1','Am'),('A1',None),('F1','F'),('E1','E'),('A1','Am6'),(None,None),(None,None),(None,None),(None,None),(None,None),(None,None),(None,None),(None,None),(None,None)]
form=A1+MID+A2+END; assert len(form)==BARS,len(form)
tune=[(0,0,'E6',.55),(0,1,'C6',.42),(0,2,'B5',.42),(1,0,'A5',.5),(1,2,'B5',.38),(2,0,'C6',.52),(2,1,'E6',.42),(2,2,'A6',.45),(3,0,'Ab6',.55),(4,0,'E6',.52),(4,1,'Gb6',.42),(4,2,'E6',.4),(5,0,'D6',.5),(5,1,'C6',.42),(5,2,'A5',.4),(6,0,'Bb5',.52),(6,2,'D6',.4),(7,0,'E6',.55),
      (8,0,'E6',.55),(8,1,'C6',.42),(8,2,'B5',.42),(9,0,'A5',.5),(9,2,'C6',.38),(10,0,'F6',.52),(10,1,'E6',.42),(10,2,'D6',.42),(11,0,'C6',.48),(11,1.5,'B5',.42),(12,.0,'A5',.5)]
tri=list(tune)
# the middle: a piano remembers better days, and the triangle only answers
pno=[(14,0,'A4',.42,2),(14,2,'C5',.34,1),(15,0,'E5',.44,2.6),(16,0,'D5',.42,1.5),(16,1.5,'B4',.34,1.4),(17,0,'G4',.40,2.8),(18,0,'F5',.44,1),(18,1,'E5',.36,1),(18,2,'D5',.36,1),(19,0,'B4',.42,2),(19,2,'D5',.32,1),(20,0,'C5',.42,3),(21,.5,'Ab4',.38,2.4),
     (22,0,'A4',.42,1),(22,1,'C5',.36,1),(22,2,'E5',.38,1),(23,0,'G5',.46,2),(23,2,'F5',.34,1),(24,0,'E5',.44,1.5),(24,1.5,'D5',.36,1.4),(25,0,'C5',.42,2.8),(26,0,'F5',.42,1),(26,1,'E5',.36,1),(26,2,'D5',.34,1),(27,0,'D5',.40,2),(27,2,'B4',.34,1),(28,0,'C5',.40,3),(29,.4,'Bb4',.38,2.6)]
tri+=[(15,1.6,'E6',.36),(17,1.55,'G6',.36),(20,1.6,'E6',.34),(21,2.1,'Ab6',.34),(25,1.55,'Gb6',.36),(28,1.6,'E6',.36),(29,2.1,'Bb5',.36)]
# the tune again. It forgets some of it
again=[(k+30,p,n,v) for k,p,n,v in tune if (k,p) not in {(1,2),(5,1),(9,0),(10,2)}]
again=[(k,p,{(32,2):'Ab6',(36,2):'Db6',(40,1):'Eb6'}.get((k,p),n),v*(1-.004*(k-30))) for k,p,n,v in again]; tri+=again
# and then goes on by itself, slower and slower
tri+=[(44,0,'F6',.42),(44,2,'E6',.36),(46,0,'E6',.42),(46,1.1,'C6',.36),(46,2.2,'B5',.34),(48,.1,'C6',.38),(49,.3,'B5',.36),(50,.5,'A5',.40),(52,.0,'E6',.36),(52,1.3,'C6',.32),(52,2.8,'B5',.31),(54,1.6,'E6',.30),(55,.6,'C6',.27),(56,1.3,'Bb5',.32)]
for i,(r,c) in enumerate(form):
    t=i*3*b
    if r: m.add(t+abs(h()),softbass(hz(r),.74 if i<44 else .55,1.9),.16)
    if c:
        lv=.19 if 14<=i<30 else .16 if i<44 else .13
        for k in (1,2):
            if not(k==2 and i%3==2): comp(t+k*b+h(.018),C[c],lv if k==1 else lv*.75,.95*b)
        m.add(t+b,brush('swirl',.17 if i<44 else .10,1.9*b),.3)
for i,p,n,v in tri: m.add((i*3+p)*b+abs(h(.012)),triangle(hz(n),v*1.5),.75)
for i,p,n,v,d in pno: m.add((i*3+p)*b+abs(h(.012)),piano(hz(n),v,d*b,.75),.6)
y=m.room(3.4,200,5200,1.05)
n=int(L*SR); tail=y[n:]; y=y[:n].copy(); y[:len(tail)]+=tail          # what still rings at the end is heard over the beginning
d=np.stack([flt(np.r_[y[-SR:,c],y[:,c],y[:SR,c]],'bandpass',[50,9500],1)[SR:-SR] for c in (0,1)],1)
t=np.arange(n)/SR; k=round(.5*L); dl=.0009*SR*(np.sin(2*np.pi*k/L*t)+.4*np.sin(2*np.pi*(2*k+5)/L*t+1)); p=(np.arange(n)+dl)%n
z=np.stack([np.interp(p,np.arange(n+1),np.r_[d[:,c],d[:1,c]]) for c in (0,1)],1)
z=np.tanh(z/np.abs(z).max()*1.1); z=z/np.abs(z).max()*.72
wavfile.write('waltz.wav',SR,(z*32767).astype('int16')); print(n/SR,'jump at the join',np.abs(z[0]-z[-1]).max(),'typical step',np.abs(np.diff(z,axis=0)).mean())
r=lambda a,e:20*np.log10(np.sqrt((z[int(a*SR):int(e*SR)]**2).mean())+1e-9); print([round(r(a,a+10),1) for a in range(0,int(L)-9,10)])
