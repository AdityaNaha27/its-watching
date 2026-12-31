"""The lift's call button: a worn brass plate, a round glass button and the light in it. The wall is z 0, it faces -z. Middle at 0."""
import sys; from round import *
from PIL import ImageDraw,ImageFont
def label():
    S=1000; im=Image.new('L',(int(.56*S),int(1.0*S)),0); d=ImageDraw.Draw(im); f=ImageFont.truetype('/home/claude/notes/f/limelight.ttf',104); d.text((280,212),'LIFT',font=f,fill=255,anchor='mm'); d.line((150,290,410,290),fill=255,width=7); d.line((150,770,410,770),fill=255,width=7)
    return np.asarray(im).astype(float)/255
def plate():
    k=R(); L=label(); br=old_brass('8a6c38','33260f')
    def rect(w,h,r,z): q=rrect(w,h,r,5); return np.c_[q,np.full(len(q),z)]
    k.loft([rect(.28,.50,.035,0),rect(.28,.50,.035,-.030),rect(.274,.494,.034,-.042),rect(.262,.482,.030,-.050),rect(.240,.460,.024,-.052),rect(.232,.452,.021,-.045),rect(.224,.444,.018,-.043),rect(.02,.03,.008,-.043)],'brass')
    for s,a in ((1,24),(-1,-61)):
        k.rev((0,s*.405,-.043),(0,0,-1),[(0,.034),(.007,.033),(.013,.027),(.016,.016),(.0165,.004)],16,'screw'); i=len(k.P); k.bar((-.030,-.0042,-.0182),(.030,.0042,-.010),'slot',.001); k.move(i,rot('z',a),(0,s*.405,-.043))
    k.rev((0,-.03,-.043),(0,0,-1),[(0,.178),(.010,.178),(.018,.170),(.022,.158),(.026,.155),(.044,.150),(.052,.143),(.054,.134),(.050,.128),(.020,.127),(.012,.126)],40,'collar')
    k.rev((0,-.03,-.046),(0,0,-1),[(0,.127),(.004,.127),(.005,.001)],24,'slot')
    def pl(P,N,A,ao):
        c,h,r=br(P,N,A,ao); j=np.clip(((.5-P[:,1])*1000).astype(int),0,999); i=np.clip(((.28-P[:,0])*1000).astype(int),0,559); e=L[j,i]*(N[:,2]<-.8); d=np.hypot(P[:,0],P[:,1]+.03); w=np.exp(-((d-.23)/.07)**2)*np.clip(.6+fbm(P*6,1.,4)*1.6,0,1); c=c+(srgb('b8964f')-c)*(.38*w)[:,None]; c=c*(1-.80*e)[:,None]; sc=np.clip(1-np.abs(fbm(P*np.array([1.2,5.,1.])+4,3.,4))*26,0,1)*.25; c=c*(1+.5*sc)[:,None]; g=np.clip((1-ao)*1.4,0,.7); c=c+(srgb('1c150c')-c)*g[:,None]
        return c,h*.3-.006*e,np.clip(r-.10*w+.25*e,0,1)
    d=bake(k.P,1024,dict(brass=pl,screw=old_brass('75603a','2a2012'),collar=old_brass('9a7a40','3a2b12'),slot=dull('0d0a07',.9)),'CallPlate',ao_dist=.06,island=.004)
    z=R(); z.rev((0,-.03,-.050),(0,0,-1),[(0,.112),(.004,.112),(.012,.104),(.019,.080),(.023,.045),(.024,.0003)],28,'lamp'); one=lambda h:(lambda P,N,A,ao:(np.tile(srgb(h),(len(P),1)),np.zeros(len(P)),np.full(len(P),.3)))
    q=R(); q.rev((0,-.03,-.052),(0,0,-1),[(0,.1265),(.012,.126),(.026,.116),(.038,.092),(.046,.055),(.048,.0003)],36,'glass')
    return {'CallPlate':d,'CallLamp':bake(z.P,64,dict(lamp=one('ffffff')),'CallLamp',ao_dist=.01,ao_samples=4),'CallGlass':bake(q.P,64,dict(glass=one('ffffff')),'CallGlass',ao_dist=.01,ao_samples=4)}
if __name__=='__main__':
    d=plate(); O='/mnt/user-data/outputs/CallButton.glb'; glb(d,O,92); print({n:len(x['f']) for n,x in d.items()})
    def ex(bpy):
        for o in bpy.data.objects:
            if o.name.startswith('CallGlass'): o.hide_render=True
            if o.name.startswith('CallLamp'): m=o.data.materials[0]; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Emission Color'].default_value=(1,.12,.04,1); b.inputs['Emission Strength'].default_value=1.2
    render(O,[((.35,.3,-1.9),(0,0,0)),((-.5,-.1,-.75),(0,-.03,-.03))],'/tmp/rp/call.png',res=(620,760),extra=ex,power=.5)
