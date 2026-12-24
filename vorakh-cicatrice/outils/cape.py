# Cape de cendre : drap rouge sombre brûlé, bord en lambeaux, trous, runes incandescentes (canal bleu des normales).
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
rng=np.random.default_rng(11); W,H=768,1152
def bruit(n,o=5):
    s=np.zeros((H,W));a=1
    for i in range(o):
        k=n*2**i; g=rng.random((int(k*1.5)+2,k+1)); s+=a*np.asarray(Image.fromarray((g*255).astype('uint8')).resize((W,H),Image.BICUBIC),float)/255; a*=.5
    return (s-s.min())/(s.max()-s.min())
y,x=np.mgrid[0:H,0:W]; v=y/H; u=x/W; n1,n2,n3=bruit(5),bruit(14),bruit(40,3)
# lambeaux : profil en dents irrégulières
bas=np.zeros(W); c=0
while c<W:
    l=int(rng.integers(26,80)); h=rng.uniform(.03,.20); t=np.linspace(0,1,l); m=rng.uniform(.3,.7); d=np.where(t<m,t/m,(1-t)/(1-m))**.8; e=min(l,W-c); bas[c:c+e]=(d*h)[:e]; c+=l
bas=.80+bas+.03*np.sin(np.arange(W)/W*9); d=(bas[None,:]+(n2-.5)*.05-v)*H
tr=np.full((H,W),-9.)
for i in range(26):
    cx,cy=rng.uniform(.05,.95),.98-abs(rng.normal(0,.22)); 
    if cy<.45: continue
    rx,ry=rng.uniform(.006,.022),rng.uniform(.010,.040); tr=np.maximum(tr,1.2-np.hypot((u-cx+(n2-.5)*.03)/rx,(v-cy+(n1-.5)*.03)/ry))
bord=np.minimum(np.minimum(x+n3*14-6,W-x+n3*14-6),d); d=np.minimum(bord,-tr*18)
a=np.clip(.5+d/36,0,1); brul=np.clip(1-d/120,0,1)**1.5*np.clip((v-.35)*2,0,1); suie=np.clip((v-.45)*1.5+(n1-.5)*1.2,0,1)
trame=.92+.08*np.sin(x*1.9)*np.sin(y*1.9); base=np.array([.50,.105,.085])[None,None]*(.70+.55*n1[...,None])*trame[...,None]
sale=np.array([.17,.115,.095]); k=(suie*.62+n2*.18)[...,None]; col=base*(1-k)+sale*k; col=col*(1-.88*brul[...,None])+.022
Image.fromarray((np.dstack([col.clip(0,1),a])*255).astype('uint8'),'RGBA').save('img/cape_vaelen.webp',quality=88)
r=Image.new('L',(W*2,H*2)); D=ImageDraw.Draw(r)
G=[[(0,-1,0,1),(0,-.4,.7,-.9),(0,.2,.6,.7)],[(-.6,-1,.6,0),(.6,0,-.6,1),(0,-.5,0,.5)],[(0,-1,0,1),(-.6,-.5,.6,.1)],[(-.5,-1,-.5,1),(.5,-1,.5,1),(-.5,-.2,.5,.3)],[(0,-1,-.6,0),(-.6,0,0,1),(0,1,.6,0)],[(-.5,1,0,-1),(0,-1,.5,1),(-.3,.2,.3,.2)]]
for i in range(20):
    cx,cy,s,an=rng.uniform(.08,.92)*W*2,rng.uniform(.42,.84)*H*2,rng.uniform(24,46),rng.uniform(-.35,.35)
    for q in G[i%6]:
        p=[(cx+s*(q[j]*.6*np.cos(an)-q[j+1]*np.sin(an)),cy+s*(q[j]*.6*np.sin(an)+q[j+1]*np.cos(an))) for j in (0,2)]; D.line(p,fill=255,width=9)
r=np.asarray(r.resize((W,H),Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.2)),float)/255*np.clip(n3*2.2-.5,.15,1)
h=n1*26+n2*10+n3*3+np.sin(x*1.9)*np.sin(y*1.9)*.5+np.sin(u*46+n1*5)*3.2; gy,gx=np.gradient(h); nrm=np.dstack([np.clip(.5-gx*.42,0,1),np.clip(.5+gy*.42,0,1),r.clip(0,1)])
Image.fromarray((nrm*255).astype('uint8')).save('img/cape_vaelen_n.webp',quality=90)
