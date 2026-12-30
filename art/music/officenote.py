"""The office's waltz breaks off on this: the lobby's last note gone wrong. The same triangle A, another half a step above it, and a low piano under both."""
from band import *
m=Mix(8.); m.add(0,triangle(hz('A5'),.9),.9); m.add(.03,triangle(hz('Bb5'),.42),.9); m.add(.0,piano(hz('A2'),.42,5.,.9),.8); m.add(.02,piano(hz('Bb2'),.30,5.,.9),.8); m.add(.0,piano(hz('E3'),.20,5.,.9),.8)
y=m.room(4.2,120,5200,1.2); y=np.stack([flt(y[:,c],'lowpass',9000,1) for c in (0,1)],1); y=y/np.abs(y).max()*.5; n=int(2.6*SR); y[-n:]*=(np.linspace(1,0,n)**1.5)[:,None]; wavfile.write('officenote.wav',SR,(y*32767).astype('int16')); print([round(20*np.log10(np.sqrt((y[i*SR:(i+1)*SR]**2).mean())+1e-9)) for i in range(8)])
