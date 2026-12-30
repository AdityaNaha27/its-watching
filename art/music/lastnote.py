"""The last note as the lift doors shut: the waltz's own triangle on A, where its tune ends. Fits over every chord of it."""
from band import *
m=Mix(9.5); m.add(.0,triangle(hz('A5'),.9),.9); y=m.room(4.2,200,5200,1.2); y=np.stack([flt(y[:,c],'lowpass',9500,1) for c in (0,1)],1); y=y/np.abs(y).max()*.5
n=int(1.8*SR); y[-n:]*=(np.linspace(1,0,n)**1.5)[:,None]; wavfile.write('lastnote.wav',SR,(y*32767).astype('int16')); a=np.abs(y).max(1); print('loudest at',a.argmax()/SR,[round(20*np.log10(np.sqrt((y[i*SR:(i+1)*SR]**2).mean())+1e-9)) for i in range(9)])
