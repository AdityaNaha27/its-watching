"""The page of the hotel's guest book shown after the last scene. Uses pages.py, drawn on its side.
Every name is invented."""
import os
s=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'pages.py')).read().replace("W,H=1536,2048","W,H=2048,1536").split("if __name__=='__main__'")[0]
exec(compile(s,'pages','exec'))
OLD=[("Mr. & Mrs. A. Harrow","2 March"),("Edwin Pryce","19 June"),("Miss C. Vane","30 August"),("T. Oakley, night guard","11 October"),("L. Marsh, night guard","4 November")]
def guestbook():
    c,a=paper('cdbd94',940,(),fox=.6,stain=.8,rough=2.5,margin=22); r=np.random.default_rng(77)
    P=Image.new('L',(W,H)); d=ImageDraw.Draw(P); os_=lambda s:font('old-standard-tt',s)
    d.text((W/2,112),'THE MERIDIAN HOTEL',font=os_(46),fill=215,anchor='mm'); d.text((W/2,200),'Long stay guests',font=os_(100),fill=240,anchor='mm')
    d.line((130,272,W-130,272),fill=220,width=5); d.line((130,283,W-130,283),fill=200,width=2)
    for x,t in ((480,'NAME'),(1240,'ARRIVED'),(1680,'LEFT')): d.text((x,322),t,font=os_(36),fill=215,anchor='mm')
    Y0,RH=362,104
    pm=arr(P)*(.72+.18*nz(6,950,3)).clip(.2,1); c=lay(c,'2b2018',pm,.86)
    rl=np.zeros((H,W))
    for k in range(11): y=Y0+k*RH; rl=np.maximum(rl,np.exp(-((Y-y-1.6*np.sin(X/340.))/1.6)**2)*(X>128)*(X<W-128))
    c=lay(c,'53666e',rl*(.6+.25*nz(30,951,3)).clip(.1,1),.55)
    mg=sum(np.exp(-((X-x)/1.8)**2) for x in (1010,1470))*(Y>296)*(Y<Y0+10*RH); c=lay(c,'8c3b32',mg*(.7+.2*nz(30,952,3)).clip(.1,1),.55)
    hands=[('homemade-apple',50),('homemade-apple',52),('la-belle-aurore',76),('nothing-you-could-do',58),('reenie-beanie',92)]; inks=['5a4632','5a4632','4f4a4a','3f4552','3a4058']; ks=[.50,.58,.62,.72,.80]
    for i,(n,t) in enumerate(OLD):
        M=Image.new('L',(W,H)); f,sz=hands[i]; fn=font(f,sz); asc=fn.getmetrics()[0]; y=Y0+(i+1)*RH-14-asc
        words(M,165,y,n,fn,r,.02); words(M,1050,y,t,fn,r,.02); m=soak(tremble(arr(M),.6,960+i),970+i,.38); c=lay(c,inks[i],m*(.85+.15*nz(120,980+i,3)).clip(.4,1),ks[i])
    c*=(1-.55*np.exp(-X/70.))[...,None]*np.ones(3)
    finish(c,a,'guestbook').resize((1024,768),Image.LANCZOS).save('guestbook.png')
if __name__=='__main__': guestbook()
