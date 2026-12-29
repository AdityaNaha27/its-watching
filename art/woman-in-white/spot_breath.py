# The breath the Woman in White draws in when she sees someone. A breath without a
# voice is only shaped air, so this is noise given an outline: when it is loud,
# and how bright. The outline is of a woman's breath out, slowed and turned round.
# envelope.npy holds it (rows 0 to 22050 Hz, columns 128 samples apart at 44100 Hz).
import numpy as np, scipy.signal as S, wave
SR=44100; M=np.load('envelope.npy').astype(float); n=(M.shape[1]-1)*128
r=np.random.default_rng(12).standard_normal(n+4096); Q=S.stft(r,SR,nperseg=1024,noverlap=896)[2][:,8:8+M.shape[1]]
y=S.istft(M*Q,SR,nperseg=1024,noverlap=896)[1]; y=S.sosfilt(S.butter(2,150,'high',fs=SR,output='sos'),y)
q=int(.03*SR); y[:q]*=np.linspace(0,1,q); y[-q:]*=np.linspace(1,0,q); y*=.8/abs(y).max()
o=wave.open('spot_breath.wav','wb'); o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((y*32767).astype('<i2').tobytes()); o.close()
