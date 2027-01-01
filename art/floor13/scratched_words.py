# SHE KNOWS IF YOU STAY, scratched into old wood with a nail: one word for each of
# four boards, read downwards. White strokes on nothing, coloured in the game.
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
r=np.random.default_rng(13)
L={'S':[[(1,.1),(.5,0),(.05,.2),(.2,.45),(.8,.55),(.98,.8),(.5,1),(0,.88)]],'H':[[(0,0),(.05,1)],[(.95,0),(1,1)],[(0,.52),(1,.45)]],'E':[[(.05,0),(0,1)],[(0,.03),(.95,0)],[(0,.5),(.75,.48)],[(0,1),(1,.96)]],
'K':[[(0,0),(.04,1)],[(.95,0),(.05,.55)],[(.2,.45),(1,1)]],'N':[[(0,1),(.03,0)],[(.03,0),(.95,1)],[(.95,1),(1,0)]],'O':[[(.5,0),(.05,.25),(0,.7),(.45,1),(.95,.75),(1,.3),(.55,.02)]],'W':[[(0,0),(.25,1)],[(.25,1),(.5,.3)],[(.5,.3),(.78,1)],[(.78,1),(1,0)]],
'I':[[(.5,0),(.48,1)]],'F':[[(.05,0),(0,1)],[(0,.03),(1,0)],[(0,.5),(.8,.46)]],'Y':[[(0,0),(.5,.5)],[(1,0),(.5,.5)],[(.5,.5),(.46,1)]],'U':[[(0,0),(.04,.75),(.45,1),(.95,.8),(1,0)]],'T':[[(0,.04),(1,0)],[(.5,.02),(.47,1)]],'A':[[(0,1),(.5,0)],[(.5,0),(1,1)],[(.2,.62),(.85,.58)]]}
S=4; W,H=512*S,128*S
def word(t):
    im=Image.new('L',(W,H)); d=ImageDraw.Draw(im); n=len(t); adv=min(96,470/n); x=(512-adv*n)/2
    for c in t:
        if c!=' ':
            w=adv*(.3 if c=='I' else .68); ox,oy=x+(adv-w)/2+r.normal(0,2.5),22+r.normal(0,4); h=84+r.normal(0,5)
            for st in L[c]:
                for k in range(3 if r.random()<.6 else 2):
                    p=np.array(st,float)*[w,h]+[ox,oy]+r.normal(0,1.6,2); q=[]
                    if len(p)==2: e=(p[1]-p[0]); p=np.array([p[0]-e*r.uniform(0,.06),p[1]+e*r.uniform(0,.14)])
                    for a,b in zip(p[:-1],p[1:]):
                        m=14
                        for i in range(m): q.append(a+(b-a)*i/m+r.normal(0,.45,2))
                    q.append(p[-1]); q=np.array(q)*S; N=len(q); v=int(r.uniform(150,255))
                    for i in range(N-1):
                        s=i/N; ww=(2.6*np.sin(np.pi*min(s*1.25+.12,1))**.5+.5)*S*(1 if k==0 else .55)
                        if r.random()<.05: continue
                        d.line([tuple(q[i]),tuple(q[i+1])],fill=v,width=max(int(ww),1)); d.ellipse([q[i+1][0]-ww/2,q[i+1][1]-ww/2,q[i+1][0]+ww/2,q[i+1][1]+ww/2],fill=v)
        x+=adv
    return im.resize((512,128),Image.LANCZOS)
out=Image.new('RGBA',(512,512),(255,255,255,0))
for i,t in enumerate(['SHE','KNOWS','IF YOU','STAY']):
    a=word(t).rotate(-90,expand=True); c=Image.new('RGBA',a.size,(255,255,255,0)); c.putalpha(a); out.paste(c,(i*128,0))
out.save('ScratchedWords.png'); b=Image.new('RGB',(512,512),(30,22,16)); b.paste(Image.new('RGB',(512,512),(180,160,130)),mask=out.split()[3]); b.save('sp.png')
