# Refait os, grès et dalles à partir des relevés photo (roche, moellon, CC0) et range la hauteur dans l'alpha.
import numpy as np, sys, subprocess, io
from PIL import Image
from scipy.ndimage import gaussian_filter as gf, map_coordinates as mc, zoom
R=np.random.default_rng(7); n=1024
def git(f): return Image.open(io.BytesIO(subprocess.check_output(['git','show','416c97f:vorakh-cicatrice/img/'+f+'.webp']))).convert('RGB')
def im(f): return np.asarray(git(f)).astype(float)/255
g=lambda a,s: gf(a,s,mode='wrap')
def norme(a,lo=1,hi=99): p,q=np.percentile(a,[lo,hi]); return np.clip((a-p)/(q-p),0,1)
def hauteur(nr): # intègre la carte de normales
    x=nr[...,0]-nr[...,0].mean(); y=nr[...,1]-nr[...,1].mean(); z=np.maximum(nr[...,2]-.5,.15); p,q=-x/z,y/z
    u=np.fft.fftfreq(n)[None,:]*2*np.pi; v=np.fft.fftfreq(n)[:,None]*2*np.pi; d=u*u+v*v+2e-4
    return np.real(np.fft.ifft2((-1j*u*np.fft.fft2(p)-1j*v*np.fft.fft2(q))/d))
def bruit(s,sx=None): a=R.standard_normal((n,n)); a=gf(a,(s,sx or s),mode='wrap'); return a/a.std()
def normales(h,k): # h en pixels de haut
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))/2*k; dy=(np.roll(h,-1,0)-np.roll(h,1,0))/2*k; m=np.stack([-dx,dy,np.ones_like(h)],-1); return m/np.linalg.norm(m,axis=-1,keepdims=True)*.5+.5
def tord(a,dx,dy): y,x=np.mgrid[0:n,0:n].astype(float); return mc(a,[(y+dy)%n,(x+dx)%n],order=1,mode='grid-wrap')
def ecrire(f,c,h=None,q=90):
    a=np.clip(c,0,1)
    if h is not None: a=np.dstack([a,.18+.82*np.clip(h,0,1)])
    Image.fromarray((a*255+.5).astype('uint8')).save(f'img/{f}.webp',quality=q,exact=True,alpha_quality=85,method=5)
ro,ron=im('roche'),im('roche_n'); mo,mon=im('moellon'),im('moellon_n'); da=im('dalles')
hr=hauteur(ron); hr=hr-g(hr,120); hr=norme(hr); lr=ro.mean(2); fin=lr-g(lr,6); moy=g(lr,3)-g(lr,60)
hm=hauteur(mon); hm=hm-g(hm,90); lm=mo.mean(2); hm=norme(.55*norme(hm)+.45*norme(g(lm,2.5)))
ecrire('roche',ro,hr); ecrire('moellon',mo,hm)
P=lambda L,t: np.stack([np.interp(t,np.linspace(0,1,len(L)),[c[i] for c in L]) for i in range(3)],-1)
# --- os : ivoire poli, fentes longues dans le sens de la hauteur, pores, taches de terre
tx,ty=bruit(60)*3.5,bruit(60)*3.5; fibre=norme(tord(bruit(26,1.3),tx,ty)); fib2=norme(tord(bruit(60,3.5),tx,ty)); fente=np.clip((norme(np.abs(tord(bruit(85,7),tx*2,ty)),0,100)*-1+.035)/.035,0,1)*np.clip(bruit(50)*.7+.25,0,1)
r2=np.roll(np.rot90(lr),(300,120),(0,1)); d2=r2-g(r2,8); pores=np.clip((bruit(1.6)-2.0)/.8,0,1)*np.clip(bruit(45)+.1,0,1); tache=norme(bruit(70)+bruit(22)*.45+ (r2-g(r2,60))*9)
h=.55+.13*(fib2-.5)+.07*(fibre-.5)-.5*fente-.25*pores+1.3*d2+.10*bruit(55)*.5; h=np.clip(h,0,1)
t=np.clip(.80-.42*np.clip(tache-.45,0,1)*1.6+.10*(fibre-.5)+.12*(fib2-.5)+2.2*d2-.55*fente-.35*pores,0,1)
c=P([(.13,.10,.075),(.33,.27,.20),(.56,.49,.39),(.70,.645,.545),(.80,.765,.69)],t); ecrire('os',c,h); ecrire('os_n',normales(g(h,.6)*20,1.0),q=92)
# --- grès : roche photographiée, étirée en bancs irréguliers, corniches cassées
y,x=np.mgrid[0:n,0:n].astype(float); on=bruit(70)*13+bruit(18)*3.2+moy*60; Y=(y+on)%n
bords=np.sort(R.choice(np.arange(20,1010,14),19,replace=False)); prof=np.zeros(n); teinte=np.zeros(n); cur=0
lim=[0,*bords,n]
for i in range(len(lim)-1): a,b=int(lim[i]),int(lim[i+1]); prof[a:b]=R.random(); teinte[a:b]=R.random()
prof=gf(prof,2.2,mode='wrap'); teinte=gf(teinte,5,mode='wrap'); li=lambda a: np.interp(Y,np.arange(n+1),np.append(a,a[0]))
ph,te=li(prof),li(teinte); r3=np.roll(lr,(211,400),(0,1)); etir=zoom(lr,(1,1)); lam=norme(tord(bruit(1.6,34),0,on)); lam2=norme(tord(bruit(5,90),0,on)); casse=norme(hr+.35*norme(bruit(9,14)))
h=np.clip(.10+.40*ph*(.55+.6*casse)+.34*casse+.10*(lam-.5)+.14*(lam2-.5)+.9*(r3-g(r3,7)),0,1); creux=np.clip(g(h,14)-h,0,1)
t=np.clip(.46+.20*(te-.5)+.12*(lam2-.5)+.07*(lam-.5)+2.0*fin+1.0*moy-1.0*creux+.05*bruit(60),0,1)
c=P([(.17,.10,.085),(.36,.225,.18),(.56,.36,.28),(.68,.48,.375),(.80,.63,.51)],t); pale=np.clip(te*4-3.1,0,1)[...,None]; c=c*(1-pale*.5)+np.array([.70,.60,.49])*pale*.5*(.5+t[...,None]); ecrire('gres',c,h); ecrire('gres_n',normales(g(h,.7)*30,1.0),q=92)
# --- dalles : joints d'origine, dessus en pierre photographiée, chaque dalle prise ailleurs dans la photo
ld=g(da.mean(2),1.2); jo=np.clip((ld/np.maximum(g(da.mean(2),40),.05)-.55)/.28,0,1); from scipy.ndimage import label,distance_transform_edt as dte

J=np.tile(jo<=.6,(3,3)); Lj,kj=label(J); ta=np.bincount(Lj.ravel()); J=(J&(ta[Lj]>6000))[n:2*n,n:2*n]; J=g(J.astype(float),1.5); jo=1-np.clip((J-.25)/.4,0,1)
W=jo>.6; L_,k=label(W)
for i in range(n): # raccorde les bords
    for a,b in ((L_[i,0],L_[i,-1]),(L_[0,i],L_[-1,i])):
        if a and b and a!=b: L_[L_==b]=a
ids=np.unique(L_); ox=np.zeros((n,n));oy=ox.copy();niv=ox.copy();ton=ox.copy();px=ox.copy();py=ox.copy()
for i in ids:
    if not i: continue
    m=L_==i; ox[m],oy[m]=R.integers(0,n,2); niv[m]=R.random(); ton[m]=R.random(); px[m],py[m]=R.standard_normal(2)
D=dte(np.pad(jo>.5,60,mode='wrap'))[60:-60,60:-60]; us=np.clip(D/(15+7*bruit(8)),0,1); us=us*us*(3-2*us)
s=lambda a: mc(a,[(y+oy)%n,(x+ox)%n],order=1,mode='grid-wrap'); a1,h1=s(lr),s(hr); f1=s(fin)
h=np.clip(us*(.62+.16*(niv-.5)+.30*(h1-.5)+2.0*f1)+.10*bruit(3)*.15+.04,0,1); t=np.clip(.36+.24*(ton-.5)+1.5*(a1-lr.mean())+2.2*f1+.05*bruit(30),0,1)
c=P([(.13,.13,.135),(.34,.34,.345),(.52,.515,.50),(.70,.69,.66)],t)*(.30+.70*us[...,None]); ecrire('dalles',c,h); ecrire('dalles_n',normales(g(h,.8)*26,1.0),q=92)
print('dalles',k)
