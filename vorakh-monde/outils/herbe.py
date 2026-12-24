# Sol herbeux, rameau de sapin : dessinés brin par brin, raccordables.
import numpy as np, colorsys
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as gf
R=np.random.default_rng(5); n=1024; S=2; N=n*S
im=Image.new('RGB',(N,N),(34,30,20)); hh=Image.new('L',(N,N),20); d=ImageDraw.Draw(im); e=ImageDraw.Draw(hh)
def bruit(s): a=gf(R.standard_normal((256,256)),s,mode='wrap'); return a/a.std()
b1,b2=bruit(14),bruit(30)
for i in range(52000):
    x,y=R.random(2)*N; k=i/52000; L=R.uniform(26,86)*S*.55; a=R.normal(b2[int(y/N*256)%256,int(x/N*256)%256]*1.6,1.1); c=R.normal(0,.5); sec=np.clip(b1[int(y/N*256)%256,int(x/N*256)%256]*.35+.35+R.normal(0,.22),0,1)
    v=.45+.55*k+R.normal(0,.09); co=np.array([70,86,38])*(1-sec)+np.array([148,128,74])*sec; co=tuple(int(np.clip(q*v,0,255)) for q in co); w=int(R.uniform(2,5)); P=[(x+np.cos(a+c*t)*L*t,y+np.sin(a+c*t)*L*t) for t in (0,.35,.7,1)]
    for ox in (-N,0,N):
        for oy in (-N,0,N):
            if not (-200<x+ox<N+200 and -200<y+oy<N+200): continue
            Q=[(p+ox,q+oy) for p,q in P]; d.line(Q,fill=co,width=w); e.line(Q,fill=int(40+190*k),width=w)
c=np.asarray(im.resize((n,n),Image.LANCZOS)).astype(float)/255; h=np.asarray(hh.resize((n,n),Image.LANCZOS)).astype(float)/255; h=gf(h,.8,mode='wrap'); oc=np.clip(1-(gf(h,9,mode='wrap')-h)*1.8,.35,1.15); c=np.clip(c*oc[...,None],0,1)
Image.fromarray((np.dstack([c,.18+.82*h])*255).astype('uint8')).save('../img/herbe.webp',quality=86,exact=True)
dx=(np.roll(h,-1,1)-np.roll(h,1,1))*7; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*7; m=np.dstack([-dx,dy,np.ones_like(h)]); m/=np.linalg.norm(m,axis=2,keepdims=True); Image.fromarray(((m*.5+.5)*255).astype('uint8')).save('../img/herbe_n.webp',quality=88)
# rameau : tige, rameaux secondaires, aiguilles ; base en bas
W,H=512*2,1024*2; a=Image.new('RGBA',(W,H),(38,48,30,0)); d=ImageDraw.Draw(a)
def aig(x,y,an,l,v):
    co=np.array([46,66,40])*v; d.line([(x,y),(x+np.cos(an)*l,y-np.sin(an)*l)],fill=(*[int(np.clip(q,0,255)) for q in co],255),width=int(R.integers(4,7)))
def tige(x,y,an,L,ep,niv):
    m=int(L/7); X,Y=x,y
    for i in range(m):
        t=i/m; an2=an+np.sin(t*2)*.12; X2,Y2=X+np.cos(an2)*7,Y-np.sin(an2)*7; d.line([(X,Y),(X2,Y2)],fill=(66,50,34,255),width=max(3,int(ep*(1-t*.8))))
        for s in (1,-1):
            for _ in range(2): aig(X,Y,an2+s*R.uniform(.45,1.0),R.uniform(34,58)*(1-.45*t),R.uniform(.55,1.45)*(1+.3*t))
        if niv and i%13==6 and t<.93:
            for s in (1,-1): tige(X,Y,an2+s*R.uniform(.75,.95),W*.47*(1-t)**.8*R.uniform(.8,1.05)+40,ep*.5,0)
        X,Y=X2,Y2
tige(W/2,H-10,np.pi/2,H*.96,20,1); a=a.resize((W//4,H//4),Image.LANCZOS); a.save('../img/rameau.webp',quality=88,exact=True,alpha_quality=90); print(a.size)
