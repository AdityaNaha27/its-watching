"""An old black metal flashlight. It points to -z, and the origin is where the hand holds it."""
import sys; from show import *
def metal(P,N,A,ao):
    # black paint gone to bare metal where hands and pockets rubbed it
    r=np.hypot(P[:,0],P[:,1]); z=P[:,2]; a=np.arctan2(P[:,0],P[:,1])
    grip=np.clip((.035-np.abs(np.abs(z-.13)-.30))*0+1,0,1)*((z>-.13)&(z<.42)); u,v=a*18/np.pi*1.0+z*42,a*18/np.pi*1.0-z*42
    k=np.minimum(np.abs((u%1)-.5),np.abs((v%1)-.5))*2; kn=np.clip(k*1.6,0,1)
    wear=np.clip(fbm(P,7.,5)*1.5-.12,0,1)*.55; hi=np.clip((ao-.80)*3.2,0,1)*np.clip(.25+fbm(P+5,9.,4)*2.2,0,1)
    w=np.clip(wear*.5+hi*.55+grip*np.clip(1-kn,0,0)+grip*np.clip(kn-.55,0,1)*.55,0,.75)
    c=srgb('201f20')*(1+.22*fbm(P,12.,4))[:,None]; c=c+(srgb('86827a')-c)*w[:,None]; dirt=np.clip(fbm(P+9,4.,5)*1.6,0,1); c=c+(srgb('3a2d20')-c)*(dirt*.28)[:,None]
    c=c*(1-.55*grip*(1-kn))[:,None]
    return c*(.32+.68*ao[:,None]),.0035*grip*kn+.0004*noise(P,60.),np.clip(.50-.20*w+.20*dirt,.24,.8)
def steel(P,N,A,ao):
    d=np.clip(fbm(P,8.,4)*1.6,0,1); c=srgb('8d897f')*(1-.5*d)[:,None]; return c*(.35+.65*ao[:,None]),.0006*noise(P,70.),.30+.3*d
def mirror(P,N,A,ao): d=np.clip(fbm(P,9.,3),0,1); return np.tile(srgb('c9c4b4'),(len(P),1))*(1-.3*d)[:,None]*(.6+.4*ao[:,None]),np.zeros(len(P)),.16+.2*d
M=dict(metal=metal,steel=steel,mirror=mirror,rubber=dull('191716',.92,.12,.0008,60.))
def torch():
    k=K(); Z=(0,0,-1)
    # from the tail to the front: how far along, and how thick
    body=[(0,0),(0,.085),(.018,.104),(.085,.104),(.095,.094),(.108,.094),(.118,.112),(.135,.116),
          (.155,.110),(.70,.110),(.72,.118),(.75,.118),(.765,.106),(.90,.106),(.915,.122),(.935,.122),(.945,.112),(.955,.122),(.975,.122),(.985,.112),(.995,.128),
          (1.06,.172),(1.09,.186),(1.10,.200),(1.17,.204),(1.185,.194),(1.20,.194),(1.215,.206),(1.262,.206),(1.272,.196),(1.272,.170),(1.245,.166)]
    k.rev((0,0,.60),Z,body,28,'metal')
    k.rev((0,0,-.645),(0,0,1),[(0,.166),(.05,.150),(.12,.095),(.16,.030),(.165,0)],24,'mirror')
    k.rev((0,0,.602),(0,0,1),[(0,0),(0,.05),(.012,.05),(.02,.04),(.02,0)],14,'steel')
    # the switch, under the thumb
    k.box((-.045,.098,-.255),(.045,.128,-.125),'steel',.012); k.box((-.028,.120,-.225),(.028,.150,-.160),'rubber',.012)
    # a ring for the cord
    t=np.linspace(0,2*np.pi,15); k.tube([(.055*np.sin(a),.0+.0*a,.655+.055*np.cos(a)) for a in t],.0095,6,'steel')
    return k
if __name__=='__main__':
    o={'Torch':bake(torch().P,1024,M,'Torch',ao_dist=.12)}
    glb(o,'/mnt/user-data/outputs/Torch.glb',q=92)
