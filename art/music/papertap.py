"""A finger on a sheet of old paper, lying on wood. Original, by band.py."""
from band import *
u=T(.22); nz=lambda: R.normal(0,1,len(u))
pad=np.sin(2*np.pi*(165*u-.25*np.exp(-u/.012)))*np.exp(-u/.020)*.55+flt(nz(),'bandpass',[140,700])*np.exp(-u/.012)*.8
sheet=flt(nz(),'bandpass',[1400,5200])*np.exp(-u/.007)*.55
rustle=np.zeros(len(u))
for at,a in ((.018,.5),(.031,.34),(.047,.42),(.071,.2),(.094,.12)):
    i=int(at*SR); w=T(.012); rustle[i:i+len(w)]+=flt(R.normal(0,1,len(w)),'bandpass',[1800,6000])*np.exp(-w/.0028)*a
y=(pad+sheet+rustle*.55)*np.clip(u/.0008,0,1)*np.clip((.22-u)/.03,0,1); y=y/np.abs(y).max()*.6; wavfile.write('PaperTap.wav',SR,(np.c_[y,y]*32767).astype('int16'))
print([round(20*np.log10(np.sqrt((flt(y,'bandpass',b)**2).mean()))) for b in ((100,400),(400,1500),(1500,6000))])
