"""Looks for harmful flashing in a recording of the game.
A flash is a pair of opposite changes in relative luminance of 10% or more, with the darker side below 0.8 (WCAG 2.3.1), or a pair to and from strong red.
Fails: more than three in any one second, over a big enough area. Prints the worst second for the whole screen (limit 20%, Xbox guideline 118) and for the worst third-by-third patch of it (limit 25%, WCAG)."""
import sys,json,subprocess,numpy as np
W,H=152,90; ROOT=__import__('os').environ.get('CLIPS','/mnt/user-data/uploads/mcp')
def frames(p,pts):
    a=subprocess.run(['ffmpeg','-v','error','-i',p,'-vsync','passthrough','-vf',f'scale={W}:{H}:flags=area','-f','rawvideo','-pix_fmt','rgb24','-'],capture_output=True).stdout
    f=np.frombuffer(a,np.uint8).reshape(-1,H,W,3); t=np.array([x['pts'] for x in json.load(open(pts))])/90000; n=min(len(f),len(t)); return f[:n],t[:n]
def turns(v,step,ok=None):
    """For every cell, the moments its value has swung by `step` the other way."""
    hi=v[0].copy(); lo=v[0].copy(); d=np.zeros(v[0].shape,int); out=np.zeros(v.shape,bool)
    for i in range(1,len(v)):
        x=v[i]; hi=np.where(d>=0,np.maximum(hi,x),hi); lo=np.where(d<=0,np.minimum(lo,x),lo)
        dn=(d>=0)&(hi-x>=step)&(x<.8 if ok is None else True); up=(d<=0)&(x-lo>=step)&(lo<.8 if ok is None else True); up&=~dn
        out[i]=dn|up; d=np.where(dn,-1,np.where(up,1,d)); lo=np.where(dn|up,x,lo); hi=np.where(dn|up,x,hi)
    return out
def worst(ev,t):
    c=np.cumsum(ev.astype(np.int32),0); best=(0,0,0); big=(0,0); mx=0; per=np.zeros(len(t))
    for i in range(len(t)):
        j=np.searchsorted(t,t[i]-1.0); n=c[i]-(c[j-1] if j>0 else 0); bad=(n>6).astype(float); area=bad.mean(); q=np.pad(bad.cumsum(0).cumsum(1),((1,0),(1,0))); h,w=H//3,W//3; local=((q[h:,w:]-q[:-h,w:]-q[h:,:-w]+q[:-h,:-w])/(h*w)).max(); per[i]=area
        if area>best[0]: best=(area,t[i],0)
        if local>big[0]: big=(local,t[i])
        # how many flashes a fifth of the screen shares
        k=np.sort(n.ravel())[::-1][int(.2*n.size)]//2; mx=max(mx,k)
    return best,big,mx,per
def run(p,pts,name,cap=.8):
    f,t=frames(p,pts); s=f/255.; lin=np.where(s<=.04045,s/12.92,((s+.055)/1.055)**2.4); Y=lin@np.array([.2126,.7152,.0722]); b=worst(turns(Y,.1),t)
    # red, the older way: strong red whose (R-G-B)x320 swings by more than 20
    red=(lin[...,0]/(lin.sum(3)+1e-6)>=.8)&(s[...,0]>.1); v=(lin[...,0]-lin[...,1]-lin[...,2]).clip(0,1)*red; r=worst(turns(v,20/320,1),t)
    # (the colour of near-black is only noise, so it counts for less the darker it is)
    # red, as WCAG 2.2 has it: to or from strong red, with the colour itself moving by more than 0.2 in u'v'
    M=np.array([[.4124,.3576,.1805],[.2126,.7152,.0722],[.0193,.1192,.9505]]); x=lin@M.T; d=x[...,0]+15*x[...,1]+3*x[...,2]+1e-9; u=.1978+(4*x[...,0]/d-.1978)*(s.max(3)/.3).clip(0,1); q=worst(turns(np.where(red,u,np.minimum(u,.4)),.2,1),t)
    print(f'{name:18s} {t[-1]:5.1f}s {len(t)/t[-1]:3.0f}fps | light: screen {b[0][0]*100:5.1f}% patch {b[1][0]*100:5.1f}% at {b[1][1]:4.1f}s | red old: screen {r[0][0]*100:5.1f}% patch {r[1][0]*100:5.1f}% at {r[1][1]:4.1f}s | red 2.2: {q[0][0]*100:4.1f}% patch {q[1][0]*100:4.1f}%'); return b,r,q
if __name__=='__main__':
    import glob
    for n,d in (x.split('=') for x in sys.argv[1:]): q=glob.glob(f'{ROOT}/{d}*/'); run(glob.glob(q[0]+'*.mp4')[0],q[0]+'pts.json',n)
