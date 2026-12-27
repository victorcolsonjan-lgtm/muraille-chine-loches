# range les plantes photographiées dans deux images ; couleur moyenne neutre, pour que chaque planète les teinte
import cv2,numpy as np; from PIL import Image
O='/home/user/muraille-chine-loches/allumeur/image/matieres/'
def lire(n,w,h,rogne=False):
    i=cv2.imread(n+'.png',-1).astype(np.float32)[...,[2,1,0,3]]; a=i[...,3]
    if rogne: ys,xs=np.where(a>60); d=int(max(xs.max()-512,512-xs.min()))+8; i=i[max(0,ys.min()-8):ys.max()+1,512-d:512+d] if d<512 else i[max(0,ys.min()-8):ys.max()+1]
    a=i[...,3:]/255; i=np.dstack([(i[...,:3]/255)**2.2*a,a]); i=cv2.resize(i,(w,h),interpolation=cv2.INTER_AREA); a=i[...,3:]; c=i[...,:3]/np.maximum(a,1e-3)
    m=(c*a).sum((0,1))/a.sum(); c=np.clip(c/m*.3,0,1); l=c.mean(2,keepdims=True); c=l+(c-l)*.75; print(n,m)
    # la couleur déborde sous le vide : pas de liseré sombre
    f=c*a; g=a.copy(); r=np.where(a>.5,c,0); ok=(a>.5).astype(np.float32)
    for k in (3,9,31,121): B=cv2.GaussianBlur(r*ok,(0,0),k); W=cv2.GaussianBlur(ok[...,0],(0,0),k)[...,None]; r=np.where(ok>.5,r,np.where(W>1e-3,B/np.maximum(W,1e-3),r)); ok=np.maximum(ok,(W>1e-3))
    c=np.where(a>.5,c,r); return np.dstack([np.clip(c,0,1)**(1/2.2),a])
def sauver(A,n): Image.fromarray((A*255).astype(np.uint8),'RGBA').save(O+n+'.webp',quality=82,method=6,exact=True)
sauver(np.vstack([np.hstack([lire('haute',512,624),lire('haute2',512,624)]),lire('basse',1024,400)]),'flore_herbe')
sauver(np.hstack([lire('feuillage',512,512),lire('fougere',512,512,True)]),'flore_feuille')
